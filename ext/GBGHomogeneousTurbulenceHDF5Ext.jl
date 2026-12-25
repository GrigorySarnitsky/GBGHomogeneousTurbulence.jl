# The HDF5 persistence extension: the methods behind the write/read pairs whose generics and
# docstrings live in the core modules. Loaded automatically when both GBGHomogeneousTurbulence and
# HDF5 are present (a Julia package extension). The design (decision 75) composes the field
# library's own persistence — `write_field`/`write_points`/`write_scheme` groups as the leaves —
# and stores nothing derivable: physical representations, the current velocity sample, kernels, plans and
# every register are recomputed on read. Each group is self-describing (a type tag and a schema
# version, checked on read), the file is opened and closed by the caller, and the storage backend
# is the READER's choice — a checkpoint written on one backend loads on any other.
module GBGHomogeneousTurbulenceHDF5Ext

using HDF5
using GBGPeriodicFields: write_field, read_field, read_field!, write_points, read_points, write_scheme,
                         read_scheme, adapt, adapt!, field_grid, field_tensor_order,
                         npoints, point_value_tensor_order, PointSet
using GBGHomogeneousTurbulence.SimulationDomain: FixedDomain, TwoThirds, HouLi, PhaseShift,
                                               _real_type
import GBGHomogeneousTurbulence.SimulationDomain: write_domain, read_domain
using GBGHomogeneousTurbulence.State: ResolvedFields
import GBGHomogeneousTurbulence.State: write_state, read_state
using GBGHomogeneousTurbulence.Particles: Tracers, ParticleTrail, new_scalar_point_values,
                                        new_vector_point_values, _capacity, _push!
import GBGHomogeneousTurbulence.Particles: write_tracers, read_tracers, write_trail, read_trail
using GBGHomogeneousTurbulence.ParticlePropagator: ABM, AB, _steps
using GBGHomogeneousTurbulence.Cache: velocity_at_particles_trail, reset_velocity_at_particles!,
                                    restore_velocity_at_particles!
using GBGHomogeneousTurbulence.Propagator: deposit!
using GBGHomogeneousTurbulence.Forcing: AbstractForcing, DeferredForcing, NoForcing, Linear,
                                      ConstantPower, VarianceRescaling, VarianceController,
                                      StochasticOU, StochasticOUState
import GBGHomogeneousTurbulence.Forcing: write_forcing, read_forcing
using GBGHomogeneousTurbulence.Propagator: IFLowStorageRK3, IFLowStorageRK4, IFSSPRK3, IFHeun
using GBGHomogeneousTurbulence.SimulationRun: Simulation, PassiveScalar, ParticleTracking
import GBGHomogeneousTurbulence.SimulationRun: write_simulation, read_simulation

# Version 3 (0.3): the velocity at the particles is stored as a trail, each sample with its time.
const SCHEMA_VERSION = 3


# ————————————————————————————————————————————————————————————————————————————————————————————————
# Shared validation: a reader trusts nothing it did not check. The attributes are redundant with
# the data by design, which is exactly why a disagreement means the file is not what it claims.

function _require_group(parent, name::AbstractString, who::String)
  haskey(parent, name) ||
    throw(ArgumentError("$who: no object named \"$name\" under the given parent"))
  g = parent[name]
  g isa HDF5.Group ||
    throw(ArgumentError("$who: \"$name\" is a dataset, not a group"))
  return g
end

# A file written before the package was renamed (2026-09-18) carries the old name in its `type`
# attributes, and those files are still readable: a stored tag is normalized to the current spelling
# before it is compared or dispatched on. Nothing re-writes them — a tag names what wrote the group.
_current_tag(stored::AbstractString) =
  replace(stored, "GBGIsotropicTurbulence." => "GBGHomogeneousTurbulence.")

function _require_tag(g, name::AbstractString, who::String, tag::String)
  a = attrs(g)
  haskey(a, "type") || throw(ArgumentError(
    "$who: group \"$name\" has no `type` attribute — it was not written by this pair's writer"))
  _current_tag(a["type"]) == tag || throw(ArgumentError(
    "$who: group \"$name\" holds a \"$(a["type"])\", not a \"$tag\""))
  if haskey(a, "version")
    v = Int(a["version"])
    v <= SCHEMA_VERSION || throw(ArgumentError(
      "$who: group \"$name\" declares schema version $v, but this package understands up to " *
      "$SCHEMA_VERSION — the file was written by a newer version"))
  end
  return a
end

function _element_type(a, name::AbstractString, who::String)
  tag = a["eltype"]
  tag == "Float64" && return Float64
  tag == "Float32" && return Float32
  throw(ArgumentError("$who: group \"$name\" records element type \"$tag\", which this package " *
                      "does not build runs on"))
end

# Read a stored field straight into the (possibly device-resident) one the domain built: PF's
# `read_field!` (decision 93) reads a host destination directly and fills a device one a component at
# a time, so no host copy of the field is made. It refuses any mismatch — type, element type, grid,
# layout, tensor order — before writing anything; the checkpoint's context is put in front.
function _load_field!(dest, g, name::AbstractString, who::String)
  try
    read_field!(dest, g, name)
  catch refusal
    refusal isa ArgumentError || rethrow()
    throw(ArgumentError("$who: the stored field \"$name\" does not fit the run the domain builds " *
                        "— the checkpoint belongs to a different run. $(refusal.msg)"))
  end
  return dest
end

# Move a stored point set onto the domain's backend, as a fresh PointSet of the domain's element type.
# The field library's typed copy does the moving, and refuses a change of precision with its reason.
function _points_on_backend(domain::FixedDomain, host_points)
  T = _real_type(domain)
  points = PointSet(domain.array_family{T}(undef, npoints(host_points), 3))
  try
    adapt!(points, host_points)
  catch refusal
    refusal isa ArgumentError || rethrow()
    throw(ArgumentError("the stored positions cannot be moved onto the domain, whose element type " *
                        "is $T. $(refusal.msg)"))
  end
  return points
end


# ————————————————————————————————————————————————————————————————————————————————————————————————
# The domain: its defining parameters; plans, multipliers and kernels rebuild.

_dealiasing_tag(::TwoThirds) = "TwoThirds"
_dealiasing_tag(::HouLi) = "HouLi"
_dealiasing_tag(::PhaseShift) = "PhaseShift"

function write_domain(parent::HDF5.H5DataStore, name::AbstractString, domain::FixedDomain)
  g = create_group(parent, name)
  a = attrs(g)
  a["type"] = "GBGHomogeneousTurbulence.FixedDomain"
  a["version"] = SCHEMA_VERSION
  a["grid_points_per_axis"] = Int(domain.grid.grid_size[1])
  a["side_length"] = Float64(domain.grid.domain_size[1])
  a["eltype"] = string(_real_type(domain))
  d = domain.dealiasing
  a["dealiasing"] = _dealiasing_tag(d)
  if d isa HouLi
    a["dealiasing_order"] = d.order
    d.strength === nothing || (a["dealiasing_strength"] = d.strength)
    # Written only when set: an absent attribute reads back as the default `false`, so files
    # from before the flag existed stay readable unchanged.
    d.materialized && (a["dealiasing_materialized"] = true)
  end
  return g
end

function read_domain(parent::HDF5.H5DataStore, name::AbstractString; array_family = Array)
  g = _require_group(parent, name, "read_domain")
  a = _require_tag(g, name, "read_domain", "GBGHomogeneousTurbulence.FixedDomain")
  tag = a["dealiasing"]
  dealiasing = tag == "TwoThirds" ? TwoThirds() :
               tag == "PhaseShift" ? PhaseShift() :
               tag == "HouLi" ? HouLi(order = Int(a["dealiasing_order"]),
                                      strength = haskey(a, "dealiasing_strength") ?
                                                 a["dealiasing_strength"] : nothing,
                                      materialized = haskey(a, "dealiasing_materialized") ?
                                                     Bool(a["dealiasing_materialized"]) : false) :
               throw(ArgumentError("read_domain: unrecognized dealiasing tag \"$tag\" in group " *
                                   "\"$name\""))
  return FixedDomain(; grid_points_per_axis = Int(a["grid_points_per_axis"]),
                     side_length = a["side_length"],
                     element_type = _element_type(a, name, "read_domain"),
                     array_family, dealiasing)
end


# ————————————————————————————————————————————————————————————————————————————————————————————————
# The state: the spectral fields, the single source of truth, and each forcing's evolving state;
# nothing physical is stored.

# Each forcing state's field in the record, the group it is written to, and the group a file of
# schema 2 or earlier kept it in, which is still read so that such a file continues its forcing.
const FORCING_STATE_GROUPS =
  ((:velocity_forcing_state, "velocity_forcing_state", "modeled_velocity_forcing"),
   (:scalar_forcing_state, "scalar_forcing_state", "modeled_scalar_forcing"))

# A forcing state is stored whole, which is what makes a stochastic run continue exactly (decision
# 90): a `StochasticOU` state is its process — a field on the forcing's companion grid, written through
# the field library's own field persistence — and its draw count, which with the forcing's stored seed
# fixes every later draw. The amplitudes are physical, so nothing stored depends on either grid's size.
_write_forcing_state(g, key, ::Nothing) = nothing

function _write_forcing_state(g, key, state::StochasticOUState)
  sg = create_group(g, key)
  a = attrs(sg)
  a["type"] = "GBGHomogeneousTurbulence.StochasticOUState"
  a["version"] = SCHEMA_VERSION
  a["draws"] = state.draws
  write_field(sg, "process", state.process)
  return sg
end

# Absent from a file written before forcing states were stored (schema 1): `nothing`, which a run
# reads as "start the forcing afresh" — exactly what such a file restored to. `read_field` returns a
# host field, so the process is moved onto the domain's backend, where the fields it forces live.
function _read_forcing_state(g, key, earlier_key, domain::FixedDomain, who)
  haskey(g, key) || (key = earlier_key)
  haskey(g, key) || return nothing
  sg = g[key]
  a = _require_tag(sg, key, who, "GBGHomogeneousTurbulence.StochasticOUState")
  process = adapt(domain.array_family, read_field(sg, "process"))
  return StochasticOUState(process, Int(a["draws"]))
end

function write_state(parent::HDF5.H5DataStore, name::AbstractString, state::ResolvedFields)
  g = create_group(parent, name)
  a = attrs(g)
  a["type"] = "GBGHomogeneousTurbulence.ResolvedFields"
  a["version"] = SCHEMA_VERSION
  a["scalar"] = state.scalar_spectral !== nothing
  write_field(g, "velocity_spectral", state.velocity_spectral)
  state.scalar_spectral === nothing || write_field(g, "scalar_spectral", state.scalar_spectral)
  for (entry, key, _) in FORCING_STATE_GROUPS
    _write_forcing_state(g, key, getfield(state, entry))
  end
  return g
end

function read_state(parent::HDF5.H5DataStore, name::AbstractString, domain::FixedDomain)
  g = _require_group(parent, name, "read_state")
  a = _require_tag(g, name, "read_state", "GBGHomogeneousTurbulence.ResolvedFields")
  scalar = Bool(a["scalar"])
  fields = ResolvedFields(domain; scalar)
  _load_field!(fields.velocity_spectral, g, "velocity_spectral", "read_state")
  scalar && _load_field!(fields.scalar_spectral, g, "scalar_spectral", "read_state")
  forcing_states = (_read_forcing_state(g, key, earlier_key, domain, "read_state")
                    for (_, key, earlier_key) in FORCING_STATE_GROUPS)
  return ResolvedFields(fields.velocity_spectral, fields.scalar_spectral, forcing_states...)
end


# ————————————————————————————————————————————————————————————————————————————————————————————————
# The tracer set: positions (and the unwrapped record when tracked) through the field library's
# point persistence, the interpolation scheme through its scheme persistence (PF decision 75).

function write_tracers(parent::HDF5.H5DataStore, name::AbstractString, tracers::Tracers)
  g = create_group(parent, name)
  a = attrs(g)
  a["type"] = "GBGHomogeneousTurbulence.Tracers"
  a["version"] = SCHEMA_VERSION
  write_points(g, "positions", tracers.positions)
  write_scheme(g, "interpolation_scheme", tracers.interpolation_scheme)
  tracers.unwrapped_positions === nothing ||
    write_points(g, "unwrapped_positions", tracers.unwrapped_positions)
  return g
end

function read_tracers(parent::HDF5.H5DataStore, name::AbstractString, domain::FixedDomain)
  g = _require_group(parent, name, "read_tracers")
  _require_tag(g, name, "read_tracers", "GBGHomogeneousTurbulence.Tracers")
  positions = _points_on_backend(domain, read_points(g, "positions"))
  scheme = read_scheme(g, "interpolation_scheme")
  unwrapped = haskey(g, "unwrapped_positions") ?
              _points_on_backend(domain, read_points(g, "unwrapped_positions")) : nothing
  return Tracers(positions, scheme, unwrapped)
end


# ————————————————————————————————————————————————————————————————————————————————————————————————
# A trail: its capacity, the tensor order of its values, and the samples it holds from the oldest to
# the newest — each value through the field library's point persistence, the times as one attribute.
# `skip_newest` serves the checkpoint, whose newest sample is recomputed on read.

function _write_trail(parent, name::AbstractString, trail::ParticleTrail; skip_newest::Bool = false)
  g = create_group(parent, name)
  a = attrs(g)
  a["type"] = "GBGHomogeneousTurbulence.ParticleTrail"
  a["version"] = SCHEMA_VERSION
  a["capacity"] = _capacity(trail)
  a["tensor_order"] = point_value_tensor_order(trail.values[1])
  stored = collect(trail)[1:(length(trail) - (skip_newest && !isempty(trail) ? 1 : 0))]
  a["times"] = Float64[sample.time for sample in stored]
  for (j, sample) in enumerate(stored)
    write_points(g, "sample$j", sample.value)
  end
  return g
end

write_trail(parent::HDF5.H5DataStore, name::AbstractString, trail::ParticleTrail) =
  _write_trail(parent, name, trail)

# Put each stored sample back through `add_sample!(fill!, t)`, oldest first; the values are moved
# onto the destination's backend by the field library's typed copy, which refuses a mismatch in
# count, element type or tensor order with its reason.
function _restore_samples!(add_sample!, g, who::String)
  times = attrs(g)["times"]
  for (j, t) in enumerate(times)
    stored = read_points(g, "sample$j")
    try
      add_sample!(value -> adapt!(value, stored), t)
    catch refusal
      refusal isa Union{ArgumentError, DimensionMismatch} || rethrow()
      throw(ArgumentError("$who: the stored sample $j does not fit the trail it is read into. " *
                          sprint(showerror, refusal)))
    end
  end
  return nothing
end

function read_trail(parent::HDF5.H5DataStore, name::AbstractString, tracers::Tracers)
  g = _require_group(parent, name, "read_trail")
  a = _require_tag(g, name, "read_trail", "GBGHomogeneousTurbulence.ParticleTrail")
  order = Int(a["tensor_order"])
  allocator = order == 0 ? new_scalar_point_values :
              order == 1 ? new_vector_point_values :
              throw(ArgumentError("read_trail: group \"$name\" stores values of tensor order " *
                                  "$order, and a trail holds scalars or vectors"))
  trail = ParticleTrail(allocator, tracers, Int(a["capacity"]))
  _restore_samples!((fill!, t) -> _push!(fill!, trail, t), g, "read_trail")
  return trail
end


# ————————————————————————————————————————————————————————————————————————————————————————————————
# The forcings: a strategy IS its parameters (the shell bounds included, stored on the struct for
# exactly this reason); the band kernel is rebuilt by the ordinary constructor. The
# stochastic forcing's process is state, not a parameter: it is stored with the run's state.

function _forcing_group(parent, name, tag)
  g = create_group(parent, name)
  a = attrs(g)
  a["type"] = "GBGHomogeneousTurbulence.$tag"
  a["version"] = SCHEMA_VERSION
  return g, a
end

write_forcing(parent::HDF5.H5DataStore, name::AbstractString, ::NoForcing) =
  first(_forcing_group(parent, name, "NoForcing"))

function write_forcing(parent::HDF5.H5DataStore, name::AbstractString, forcing::Linear)
  g, a = _forcing_group(parent, name, "Linear")
  a["rate"] = forcing.rate
  a["lowest_shell"] = forcing.lowest_shell
  a["highest_shell"] = forcing.highest_shell
  return g
end

function write_forcing(parent::HDF5.H5DataStore, name::AbstractString, forcing::ConstantPower)
  g, a = _forcing_group(parent, name, "ConstantPower")
  a["injection_rate"] = forcing.injection_rate
  a["lowest_shell"] = forcing.lowest_shell
  a["highest_shell"] = forcing.highest_shell
  return g
end

function write_forcing(parent::HDF5.H5DataStore, name::AbstractString, forcing::VarianceRescaling)
  g, a = _forcing_group(parent, name, "VarianceRescaling")
  a["target"] = forcing.target
  a["over"] = string(forcing.over)
  a["lowest_shell"] = forcing.lowest_shell
  a["highest_shell"] = forcing.highest_shell
  return g
end

function write_forcing(parent::HDF5.H5DataStore, name::AbstractString, forcing::VarianceController)
  g, a = _forcing_group(parent, name, "VarianceController")
  a["target"] = forcing.target
  a["gain"] = forcing.gain
  a["turnover_time"] = forcing.turnover_time
  a["turnover_time_derived"] = forcing.turnover_time_derived
  a["lowest_shell"] = forcing.lowest_shell
  a["highest_shell"] = forcing.highest_shell
  return g
end

function write_forcing(parent::HDF5.H5DataStore, name::AbstractString, forcing::StochasticOU)
  g, a = _forcing_group(parent, name, "StochasticOU")
  a["forcing_variance"] = forcing.forcing_variance
  a["correlation_time"] = forcing.correlation_time
  # The seed is a defining parameter (it fixes the stream, so a forced run is reproducible). The
  # process's evolving amplitudes and its position in the stream are state, not parameters: they
  # live in the run's state and are stored with it (`write_state`).
  a["seed"] = forcing.seed
  a["lowest_shell"] = forcing.lowest_shell
  a["highest_shell"] = forcing.highest_shell
  return g
end

write_forcing(::HDF5.H5DataStore, ::AbstractString, ::DeferredForcing) =
  throw(ArgumentError("write_forcing: a DeferredForcing is a constructor, not a built strategy — " *
                      "resolve it on a domain first (a Simulation's conditions hold the built form)"))

function read_forcing(parent::HDF5.H5DataStore, name::AbstractString, domain::FixedDomain)
  g = _require_group(parent, name, "read_forcing")
  a = attrs(g)
  haskey(a, "type") || throw(ArgumentError(
    "read_forcing: group \"$name\" has no `type` attribute — it was not written by write_forcing"))
  tag = _current_tag(a["type"])
  _require_tag(g, name, "read_forcing", tag)          # version check under the group's own tag
  tag == "GBGHomogeneousTurbulence.NoForcing" && return NoForcing()
  lo = haskey(a, "lowest_shell") ? Int(a["lowest_shell"]) : 1
  hi = haskey(a, "highest_shell") ? a["highest_shell"] : 2     # an integer, or Inf: the constructor checks
  if tag == "GBGHomogeneousTurbulence.Linear"
    return Linear(domain; rate = a["rate"], lowest_shell = lo, highest_shell = hi)
  elseif tag == "GBGHomogeneousTurbulence.ConstantPower"
    return ConstantPower(domain; injection_rate = a["injection_rate"],
                         lowest_shell = lo, highest_shell = hi)
  elseif tag == "GBGHomogeneousTurbulence.VarianceRescaling"
    return VarianceRescaling(domain; target = a["target"], over = Symbol(a["over"]),
                             lowest_shell = lo, highest_shell = hi)
  elseif tag == "GBGHomogeneousTurbulence.VarianceController"
    # A derived settling time is reconstructed by re-deriving (turnover_time = nothing): the
    # default is a pure function of the stored target, the stored upper shell of the band (through
    # the model's k̃) and the box side, so the value is
    # bit-identical — and the provenance survives the round-trip, which the scalar-binding guard
    # of decision 77 reads. A file written before the flag existed reads as explicit, exactly
    # what such a file restored to.
    derived = haskey(a, "turnover_time_derived") ? Bool(a["turnover_time_derived"]) : false
    return VarianceController(domain; target = a["target"], gain = a["gain"],
                              turnover_time = derived ? nothing : a["turnover_time"],
                              lowest_shell = lo, highest_shell = hi)
  elseif tag == "GBGHomogeneousTurbulence.StochasticOU"
    return StochasticOU(domain;
                        # A schema-1 file spells it `variance`, the name this keyword had before the
                        # owner's 2026-09-18 ruling; both are the same σ².
                        forcing_variance = haskey(a, "forcing_variance") ? a["forcing_variance"] : a["variance"],
                        correlation_time = a["correlation_time"],
                        # A checkpoint written before the seed was persisted carries no attribute.
                        # The fallback is the constructor default OF THAT TIME, not today's: it must
                        # reproduce what such a file restored to, and the default has since changed.
                        seed = haskey(a, "seed") ? a["seed"] : 0,
                        lowest_shell = lo, highest_shell = hi)
  else
    throw(ArgumentError("read_forcing: unrecognized forcing tag \"$tag\" in group \"$name\""))
  end
end


# ————————————————————————————————————————————————————————————————————————————————————————————————
# The checkpoint: composition of the pairs above, plus the three things only the run layer holds —
# the scheme and timestep settings (attributes), the earlier samples of the velocity at the
# particles (the one cache content a restart cannot recompute), and the clock.

_field_scheme_tag(::IFLowStorageRK3) = "IFLowStorageRK3"
_field_scheme_tag(::IFHeun) = "IFHeun"
_field_scheme_tag(::IFSSPRK3) = "IFSSPRK3"
_field_scheme_tag(::IFLowStorageRK4) = "IFLowStorageRK4"
_particle_scheme_tag(::ABM) = "ABM"
_particle_scheme_tag(::AB) = "AB"

function write_simulation(parent::HDF5.H5DataStore, name::AbstractString, sim::Simulation)
  g = create_group(parent, name)
  a = attrs(g)
  a["type"] = "GBGHomogeneousTurbulence.Simulation"
  a["version"] = SCHEMA_VERSION
  a["time"] = sim.clock.time
  a["time_carry"] = sim.clock.carry
  a["step"] = sim.clock.step
  conditions = sim.generator.conditions
  a["viscosity"] = conditions.viscosity
  a["schmidt"] = conditions.schmidt
  a["cfl"] = sim.cfl
  a["max_dt"] = sim.max_dt
  a["scalar"] = sim.state.scalar_spectral !== nothing
  a["field_integration_scheme"] = _field_scheme_tag(sim.field_integration_scheme)
  a["array_family"] = string(nameof(sim.domain.array_family))   # informational, never read back
  write_domain(g, "domain", sim.domain)
  write_state(g, "state", sim.state)
  write_forcing(g, "velocity_forcing", conditions.velocity_forcing)
  write_forcing(g, "scalar_forcing", conditions.scalar_forcing)
  if sim.tracers !== nothing
    a["particle_integration_scheme"] = _particle_scheme_tag(sim.particle_integration_scheme)
    a["particle_scheme_steps"] = _steps(sim.particle_integration_scheme)
    a["shortened_first_steps"] = sim.shortened_first_steps
    write_tracers(g, "tracers", sim.tracers)
    # The newest sample is the velocity at the stored positions, which the restored run measures
    # again; the earlier ones cannot be recomputed and are stored, with their times.
    _write_trail(g, "velocity_at_particles_trail", velocity_at_particles_trail(sim.cache);
                 skip_newest = true)
  end
  return g
end

function read_simulation(parent::HDF5.H5DataStore, name::AbstractString; array_family = Array,
                         traversal_mode = :automatic)
  g = _require_group(parent, name, "read_simulation")
  a = _require_tag(g, name, "read_simulation", "GBGHomogeneousTurbulence.Simulation")
  domain = read_domain(g, "domain"; array_family)
  carries_scalar = Bool(a["scalar"])
  velocity_forcing = read_forcing(g, "velocity_forcing", domain)
  # The state is adopted below, so the stored scalar's variance is its own; the settings carry
  # what the run needs beside it, the Schmidt number and the forcing.
  scalar = carries_scalar ?
    PassiveScalar(schmidt = a["schmidt"], forcing = read_forcing(g, "scalar_forcing", domain)) :
    nothing
  ftag = a["field_integration_scheme"]
  field_integration_scheme = ftag == "IFLowStorageRK3" ? IFLowStorageRK3() :
                             ftag == "IFHeun" ? IFHeun() :
                             ftag == "IFLowStorageRK4" ? IFLowStorageRK4() :
                             ftag == "IFSSPRK3" ? IFSSPRK3() :
                             throw(ArgumentError("read_simulation: unrecognized field scheme tag " *
                                                 "\"$ftag\" in group \"$name\""))
  # The stored state is read first and ADOPTED by the constructor, which then seeds nothing: building
  # a seeded run and overwriting its state cost a seeded field's worth of temporaries for values never
  # used (2026-10-01).
  sg = _require_group(g, "state", "read_simulation")
  _require_tag(sg, "state", "read_simulation", "GBGHomogeneousTurbulence.ResolvedFields")
  state = ResolvedFields(domain; scalar = carries_scalar)
  _load_field!(state.velocity_spectral, sg, "velocity_spectral", "read_simulation")
  carries_scalar && _load_field!(state.scalar_spectral, sg, "scalar_spectral", "read_simulation")
  has_tracers = haskey(g, "tracers")
  if has_tracers
    # The stored set is read onto the run's backend and ADOPTED, positions and unwrapped record
    # alike, so nothing is seeded only to be overwritten.
    # A checkpoint written before version 0.3 stored its samples without their times, so the run
    # cannot be continued from it as it was; restarting the trail silently would change the
    # trajectories against the uninterrupted run.
    haskey(g, "velocity_at_particles_trail") ||
      throw(ArgumentError("read_simulation: group \"$name\" carries tracers and was written " *
                          "before version 0.3, without the times of its velocity samples, so " *
                          "the run cannot be continued from it. Read its state and tracers with " *
                          "`read_state` and `read_tracers`, and build a new `Simulation` from them."))
    ptag = a["particle_integration_scheme"]
    particle_integration_scheme =
      ptag == "ABM" ? ABM(Int(a["particle_scheme_steps"])) :
      ptag == "AB" ? AB(Int(a["particle_scheme_steps"])) :
      throw(ArgumentError("read_simulation: unrecognized particle scheme tag \"$ptag\" in " *
                          "group \"$name\""))
    particles = ParticleTracking(read_tracers(g, "tracers", domain);
                                 particle_integration_scheme, traversal_mode,
                                 shortened_first_steps = Bool(a["shortened_first_steps"]))
  else
    # A traversal setting on a tracer-free file has nothing to apply to, and is refused by name
    # rather than silently dropped; the default is the one value that asks for nothing.
    traversal_mode === :automatic ||
      throw(ArgumentError("read_simulation: `traversal_mode = $(repr(traversal_mode))` was given, " *
                          "but group \"$name\" stores no tracers to order the gathers over"))
    particles = nothing
  end
  sim = Simulation(domain; viscosity = a["viscosity"], scalar, velocity_forcing,
                   field_integration_scheme, cfl = a["cfl"], max_dt = a["max_dt"], particles, state)
  # The forcing states continue where they were written. The constructor started fresh ones on the
  # stored forcings; each is overwritten in place, so the run's record keeps its own objects.
  for (entry, key, earlier_key) in FORCING_STATE_GROUPS
    stored = _read_forcing_state(sg, key, earlier_key, domain, "read_simulation")
    stored === nothing && continue            # a schema-1 file: the fresh start stands, as it did then
    current = getfield(sim.state, entry)
    (current isa StochasticOUState &&
     field_grid(current.process).grid_size == field_grid(stored.process).grid_size &&
     field_tensor_order(current.process) == field_tensor_order(stored.process)) ||
      throw(ArgumentError("read_simulation: group \"$name\" stores a forcing state for " *
                          "`$entry` that does not fit its stored forcing"))
    adapt!(current.process, stored.process)
    current.draws = stored.draws
  end
  sim.clock.time = a["time"]
  sim.clock.carry = haskey(a, "time_carry") ? a["time_carry"] : 0.0   # absent before decision 126
  sim.clock.step = Int(a["step"])
  # The constructor started a new trail at time zero. The stored one takes its place: the earlier
  # samples go back in time order, and the ordinary particle deposit then measures the newest again
  # at the stored positions, labelled with the stored clock.
  if has_tracers
    tg = _require_group(g, "velocity_at_particles_trail", "read_simulation")
    _require_tag(tg, "velocity_at_particles_trail", "read_simulation",
                 "GBGHomogeneousTurbulence.ParticleTrail")
    reset_velocity_at_particles!(sim.cache)
    _restore_samples!((fill!, t) -> restore_velocity_at_particles!(fill!, sim.cache, t), tg,
                      "read_simulation")
    deposit!(sim.cache, sim.tracers, sim.clock.time; traversal = sim.particle_traversal)
  end
  return sim
end


# The sugar, matching the field library's: `parent[name] = object` for each persisted type. The
# concrete parent types keep these strictly more specific than HDF5's own dataset-writing
# `setindex!`, never ambiguous with it.
for (T, writer) in ((:FixedDomain, :write_domain), (:ResolvedFields, :write_state),
                    (:Tracers, :write_tracers), (:ParticleTrail, :write_trail),
                    (:AbstractForcing, :write_forcing), (:Simulation, :write_simulation))
  @eval function Base.setindex!(parent::Union{HDF5.File, HDF5.Group}, object::$T,
                                name::AbstractString)
    $writer(parent, name, object)
    return parent
  end
end

end # module GBGHomogeneousTurbulenceHDF5Ext
