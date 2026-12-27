# SimulationRun — the ergonomic run layer. A `Simulation` bundles the domain, buffers, the
# generator (the equations of motion with their conditions and assembly scratch), the scheme, the
# spectral state (û, φ̂), the observables cache, and any tracers;
# `advance!`/`run!`/`warmup!` own the time loop (CFL-adaptive, or fixed-step via `dt`). It holds no physics or numerics of its
# own — it wires the pieces of SimulationDomain/Observables/State/Particles/Cache/Forcing/Generator/
# Propagator/ParticlePropagator so a case is a few lines to set up and run, warm-up included, while every piece stays reachable for a
# hand-run loop.
#
# The observables cache is deposit-driven (no recompute anywhere): `advance!` runs `step!`, then the
# closing `deposit!` recovers the iteration's observables into the cache at the new epoch, and the deposit-
# completeness check closes the iteration. The timestep choice reads the cached maximum speed — scalar
# arithmetic, no grid pass. The tracer advance integrates over the samples of the velocity at the
# particles that earlier closing deposits left in the cache's trail, may interpolate the just-deposited
# u(tₙ₊₁) at the positions it predicts, and the new sample is recorded at the new positions from the
# same field, completing the iteration's deposits; only M-sized point values are held, never a second field copy.

"""
    SimulationRun

This module holds the run layer:

- [`Simulation`](@ref) — everything the next iteration needs, in one value: the domain, the
  fields at the current instant, the observables cache, the equations of motion with their
  forcing, the integration schemes with their scratch, any tracers, and the clock — built with
  defaults from a few numbers. It holds the present instant, and its cache also keeps the earlier
  tracer velocities the particle scheme works from. An earlier state survives only where the
  caller records it between iterations.
- [`PassiveScalar`](@ref) — the passive scalar a run carries, with its Schmidt number, variance
  and forcing, as `Simulation`'s `scalar` setting.
- [`ParticleTracking`](@ref) — the Lagrangian tracking a run carries: the tracer set, seeded or
  taken from an existing set, its integration scheme and the order the tracers are visited in, as `Simulation`'s `particles` setting.
- [`predicted_stationary_state`](@ref) — the stationary state a forced run is set up for.
- [`advance!`](@ref), [`run!`](@ref) — advance one iteration; advance until the *stopping
  criterion* returns `false`, the criterion being any function of the run, called at the start and
  after every iteration.
- [`StationarityCriterion`](@ref), [`warmup!`](@ref) — the packaged stopping criterion, which ends a
  spin-up once the flow is statistically stationary, and its one-line shorthand.
- [`current_time`](@ref), [`current_step`](@ref) — the elapsed time and step count;
  [`every_steps`](@ref), [`every_time`](@ref) — tests for acting every so many steps or every
  interval of simulation time.
- [`write_simulation`](@ref) / [`read_simulation`](@ref) — checkpoint and restore: the restartable
  run as one self-describing HDF5 group (available once `HDF5` is loaded).

Read a run's state through `sim.state` and the observables each iteration
[deposits](@ref GBGHomogeneousTurbulence.Propagator.deposit!) through `sim.cache`, with the
observables and cache accessors that own them; the run layer adds no forwarding methods.
"""
module SimulationRun

using GBGPeriodicFields
using Random
using ..SimulationDomain: FixedDomain, new_vector_field_spectral, new_scalar_field_spectral, new_vector_field_physical,
                          DealiasingStrategy, TwoThirds, max_resolved_wavenumber, _real_type
using ..State: ResolvedFields, random_solenoidal_velocity_spectral!, random_scalar_spectral!,
                  DEFAULT_PEAK_SHELL
using ..Cache: ObservablesCache, check_deposits, max_speed, velocity_at_particles_trail,
               trail_between_iterations
using ..Observables: kinetic_energy, dissipation, kinetic_energy_and_dissipation, scalar_variance,
                     scalar_dissipation, energy_spectrum, derivative_skewness,
                     reynolds_box, reynolds_taylor, kolmogorov_length
using ..Forcing: AbstractForcing, DeferredForcing, NoForcing, ConstantPower, VarianceRescaling,
                 VarianceController, StochasticOU, StochasticOUState, initial_forcing_state,
                 kinetic_energy_in_box_units, band_energy_fraction, _uncovered_reason, _stated_state,
                 _takes_design
using ..Generator: FlowConditions, ResolvedGenerator, scalar_diffusivity
using ..Propagator: AbstractIntegrator, IntegratorBuffers, allocate_buffers, step!, deposit!,
                    recommended_cfl, IFLowStorageRK3
using ..Particles: Tracers, ParticleTraversal
import ..Particles: rebuild_traversal!
using ..ParticlePropagator: AbstractParticleIntegrator, ABM, advect!, _steps, _order_of_accuracy

export Simulation, advance!, run!, warmup!, StationarityCriterion,
       current_time, current_step, every_steps, every_time,
       predicted_stationary_state


# `carry` is what rounding added to `time` beyond the sum of the steps taken, subtracted from the next
# step whose addition rounds (compensated summation): the reading stays within an ulp or so of the
# exact sum however long the run, where a plain sum drifts with every step (decisions 126 and 136).
mutable struct Clock
  time::Float64
  step::Int
  carry::Float64
end

# The time and the carry after a step Δt; the clock itself is left as it is. A step whose addition is
# exact is added as it stands and the carry waits: a step of T - time, given to end the run at T, was
# computed from the reading, and taking the carry off it would move the clock off T.
function _time_after(clock::Clock, Δt::Float64)
  t = clock.time + Δt
  (t - clock.time == Δt && t - Δt == clock.time) && return t, clock.carry
  increment = Δt - clock.carry
  t = clock.time + increment
  return t, (t - clock.time) - increment
end


"""
    PassiveScalar(; schmidt = 1.0, variance = 1.0, forcing = NoForcing())

The passive scalar ``\\varphi`` a run carries, given as the `scalar` setting of
[`Simulation`](@ref): the run then advects a mean-zero scalar beside the velocity. A run built
with `scalar = nothing` carries none, and no scalar setting can be given to it.

# Arguments
- `schmidt = 1.0` — the Schmidt number ``\\mathrm{Sc}`` (scalar diffusivity
  ``\\varkappa = \\nu/\\mathrm{Sc}``). The run's resolution criterion covers the velocity, not the
  scalar, whose cutoff at ``\\mathrm{Sc} > 1`` is the finer Batchelor scale
  ``\\eta_{\\mathrm{B}} = \\eta/\\sqrt{\\mathrm{Sc}}`` — under-resolved by ``\\sqrt{\\mathrm{Sc}}`` on the same
  grid, with [`scalar_dissipation`](@ref GBGHomogeneousTurbulence.Observables.scalar_dissipation)
  then measuring a truncated field. The package targets ``\\mathrm{Sc} = O(1)``, with no
  Batchelor-range machinery. `Simulation` warns when the run's ``\\kappa_{\\max}\\eta_{\\mathrm{B}}`` falls
  below the ``1.5`` well-resolved floor — in either viscosity mode, since the check reads the
  resolved ``\\nu`` however obtained — a warning, not an error, so a deliberately
  under-resolved scalar stays reachable but not silent; the remedy is `κ_max_η` raised by
  ``\\sqrt{\\mathrm{Sc}}``, or `viscosity` set by hand.

- `variance = 1.0` — the scalar variance ``\\langle\\varphi^{2}\\rangle``: the value the scalar is
  seeded at, and the target a `forcing` holding the whole field's variance takes when its own is
  left out — a [`VarianceController`](@ref GBGHomogeneousTurbulence.Forcing.VarianceController)
  or a `VarianceRescaling(over = :total)` — as the run's kinetic energy ``k`` fills the
  velocity's forcing (see [`DeferredForcing`](@ref GBGHomogeneousTurbulence.Forcing.DeferredForcing)).
  An adopted `state` keeps the variance it holds.

- `forcing = NoForcing()` — the scalar's forcing, an [`AbstractForcing`](@ref) or a
  `DeferredForcing`; the velocity and the scalar are forced independently. No scalar stationary
  state is modelled, so a forcing needing one — a `VarianceRescaling(over = :band)` target, a
  [`Linear`](@ref GBGHomogeneousTurbulence.Forcing.Linear) rate, a
  [`StochasticOU`](@ref GBGHomogeneousTurbulence.Forcing.StochasticOU) variance — must be given
  its own. From the flow's stationary state a deferred forcing takes only what is the flow's: a `VarianceController` its
  omitted `turnover_time`, the large-eddy time ``2k/(3\\varepsilon)``, and a `StochasticOU` the time
  unit ``(L^{2}/\\varepsilon)^{1/3}`` that converts a correlation time given in box units.

# Fields
- `schmidt`, `variance`, `forcing` — the settings above.
"""
struct PassiveScalar{F}
  schmidt::Float64
  variance::Float64
  forcing::F
end

function PassiveScalar(; schmidt::Real = 1.0, variance::Real = 1.0, forcing = NoForcing())
  # Both are checked where they are named: the diffusivity is ν/Sc, and the seeder scales the draw
  # by √(variance/current), so a bad value would otherwise surface as a DomainError far downstream.
  schmidt > 0 ||
    throw(ArgumentError("`schmidt` must be positive, got $schmidt: the scalar diffusivity is ν/Sc"))
  variance >= 0 ||
    throw(ArgumentError("`variance` must be non-negative, got $variance: it is ⟨φ²⟩"))
  return PassiveScalar(Float64(schmidt), Float64(variance), forcing)
end

# Display (the convention is stated once, at `SimulationDomain`'s display section): the
# round-tripping constructor call, the forcing through its own display.
Base.show(io::IO, scalar::PassiveScalar) =
  print(io, "PassiveScalar(schmidt = ", scalar.schmidt, ", variance = ", scalar.variance,
        ", forcing = ", scalar.forcing, ")")


"""
    ParticleTracking(; number_of_particles, interpolation_scheme = LalescuSpline(6),
                       unwrapped = false, particle_integration_scheme = ABM(2),
                       shortened_first_steps = false, traversal_mode = :automatic)
    ParticleTracking(tracers; particle_integration_scheme = ABM(2),
                     shortened_first_steps = false, traversal_mode = :automatic)

The Lagrangian tracking a run carries, given as the `particles` setting of [`Simulation`](@ref):
the run then advects a tracer set every iteration and records the Lagrangian velocity sample. The
first form seeds `number_of_particles` tracers uniformly at random in the box, from the run's
`rng`; the second adopts an existing [`Tracers`](@ref GBGHomogeneousTurbulence.Particles.Tracers)
set, whose interpolation scheme and unwrapped record are its own
and are not given again. A run built with `particles = nothing` carries no tracers.

# Arguments
- `number_of_particles` — how many tracers to seed.

- `interpolation_scheme = LalescuSpline(6)` — the spatial scheme that evaluates a field at the
  tracer positions, a [`GBGPeriodicFields`](https://grigorysarnitsky.github.io/GBGPeriodicFields.jl/)
  spline scheme; forwarded to `Tracers`, whose docstring compares the schemes.

- `unwrapped = false` — whether to also track the winding-preserving unwrapped positions (read
  with [`unwrapped_positions`](@ref GBGHomogeneousTurbulence.Particles.unwrapped_positions) —
  what a mean-square-displacement diagnostic needs).

- `tracers` — the tracer set to adopt, in the second form. Its arrays become the run's own and
  are not copied, so two runs must not adopt one set, and it must live on the domain's storage
  backend. The run starts a new
  [trail](@ref GBGHomogeneousTurbulence.Cache.velocity_at_particles_trail) of the velocity at them,
  the samples a multistep scheme works from; restoring a stored one alongside
  the positions is [`read_simulation`](@ref)'s job.

- `particle_integration_scheme = ABM(2)` — the scheme that advances the trajectories in time, an
  [`AbstractParticleIntegrator`](@ref GBGHomogeneousTurbulence.ParticlePropagator.AbstractParticleIntegrator).

  The defaults keep the third order of the third-order field schemes. For fourth order under
  [`IFLowStorageRK4`](@ref GBGHomogeneousTurbulence.Propagator.IFLowStorageRK4), give `ABM(3)` (or
  [`AB(4)`](@ref GBGHomogeneousTurbulence.ParticlePropagator.AB)), `shortened_first_steps = true`,
  and an interpolation scheme that is ``C^2`` or smoother and reproduces cubics; whether the fourth
  order shows is set by the interpolation scheme (see the warning below).

- `shortened_first_steps = false` — whether the run shortens its first timesteps, the fields'
  included, so that the lower-order steps a multistep scheme starts with are as accurate as its
  later ones; a one-step scheme
  ([`Heun`](@ref GBGHomogeneousTurbulence.ParticlePropagator.Heun), `AB(1)`) is unaffected. The first step is sized from the
  dissipation rate, measured once, and the step then grows back by a bounded factor per
  iteration, its growth limit for the rest of the run. Under a multistep scheme a fixed `dt` is then
  an `ArgumentError`.

- `traversal_mode = :automatic` — whether the gathers at the tracers (the velocity for the
  advance and the Lagrangian sample, and any field the caller samples) visit them in the
  memory-locality order of a
  [`ParticleTraversal`](@ref GBGHomogeneousTurbulence.Particles.ParticleTraversal), which changes
  no value, only the time the gathers take. `:automatic` builds the order at seeding and rebuilds
  it from the start-of-step positions every iteration; `:manual` builds it and leaves every rebuild to the caller, through
  [`rebuild_traversal!`](@ref GBGHomogeneousTurbulence.Particles.rebuild_traversal!) in the `run!`
  callback ([`every_steps`](@ref) / [`every_time`](@ref) set the cadence); `:none` holds no order
  and gathers in tracer order. The order is never persisted; a restored run rebuilds it.

!!! warning "Interpolation sets the floor"
    Interpolating the velocity at the tracers makes an error that does not shrink with the
    timestep, so it sets a floor under the trajectory error. A more accurate time scheme pays only
    while its own error is above that floor.

    The floor depends on the dealiasing. The interpolation scheme that brings it down to the time
    error at the run's own step:
    - `TwoThirds`: `LalescuSpline(6)`, the default, with
      [`IFLowStorageRK3`](@ref GBGHomogeneousTurbulence.Propagator.IFLowStorageRK3) and `ABM(2)`;
      `LalescuSpline(8)` with `IFLowStorageRK4` and `ABM(3)`.
    - `HouLi`: no width reaches it. `LalescuSpline(12)` and `LalescuSpline(14)` come within a
      factor of 2 of the third-order time error.
    - `PhaseShift`: no width reaches it. Even `LalescuSpline(14)` stays three to five times above
      the time error.

    Under `HouLi` and `PhaseShift`, a fourth-order particle scheme therefore buys nothing, and
    `ABM(2)` is enough.

# Fields
- `tracers` — the set to adopt, or the seeding request (the count, the interpolation scheme and
  whether to keep the unwrapped record) the run builds one from.
- `particle_integration_scheme`, `shortened_first_steps`, `traversal_mode` — the settings above.
"""
struct ParticleTracking{T, P <: AbstractParticleIntegrator}
  tracers::T
  particle_integration_scheme::P
  shortened_first_steps::Bool
  traversal_mode::Symbol
end

# The seeding a `ParticleTracking` asks the run for when it adopts no set; private to the run layer.
struct TracerSeeding{S}
  number_of_particles::Int
  interpolation_scheme::S
  unwrapped::Bool
end

function ParticleTracking(; number_of_particles::Integer, interpolation_scheme = LalescuSpline(6),
                          unwrapped::Bool = false,
                          particle_integration_scheme::AbstractParticleIntegrator = ABM(2),
                          shortened_first_steps::Bool = false,
                          traversal_mode::Symbol = :automatic)
  number_of_particles > 0 ||
    throw(ArgumentError("`number_of_particles` must be positive, got $number_of_particles: a run " *
                        "without tracers is built without `particles`"))
  _check_traversal_mode(traversal_mode)
  return ParticleTracking(TracerSeeding(Int(number_of_particles), interpolation_scheme, unwrapped),
                          particle_integration_scheme, shortened_first_steps, traversal_mode)
end

function ParticleTracking(tracers::Tracers;
                          particle_integration_scheme::AbstractParticleIntegrator = ABM(2),
                          shortened_first_steps::Bool = false,
                          traversal_mode::Symbol = :automatic)
  _check_traversal_mode(traversal_mode)
  return ParticleTracking(tracers, particle_integration_scheme, shortened_first_steps, traversal_mode)
end

# Checked where it is named: a typo would otherwise be read as a mode, silently.
_check_traversal_mode(mode::Symbol) =
  mode in (:automatic, :manual, :none) ||
    throw(ArgumentError("`traversal_mode` must be `:automatic`, `:manual` or `:none`; got $(repr(mode))"))

# Display (the convention is stated once, at `SimulationDomain`'s display section): the
# round-tripping constructor call of each form.
function Base.show(io::IO, particles::ParticleTracking)
  print(io, "ParticleTracking(")
  if particles.tracers isa TracerSeeding
    print(io, "number_of_particles = ", particles.tracers.number_of_particles,
          ", interpolation_scheme = ", particles.tracers.interpolation_scheme,
          ", unwrapped = ", particles.tracers.unwrapped, ", ")
  else
    print(io, particles.tracers, "; ")
  end
  print(io, "particle_integration_scheme = ", particles.particle_integration_scheme,
        ", shortened_first_steps = ", particles.shortened_first_steps,
        ", traversal_mode = ", repr(particles.traversal_mode), ")")
end
Base.show(io::IO, seeding::TracerSeeding) =
  print(io, "TracerSeeding(", seeding.number_of_particles, ", ", seeding.interpolation_scheme,
        seeding.unwrapped ? ", unwrapped" : ", wrapped", ")")


"""
    Simulation(; grid_points_per_axis, κ_max_η = nothing, kinetic_energy = nothing,
                 dissipation = nothing, side_length = 2π, dealiasing = TwoThirds(),
                 element_type = Float64, array_family = Array, kwargs...)
    Simulation(domain; κ_max_η = nothing, kinetic_energy = nothing, dissipation = nothing,
               kwargs...)

A `Simulation` bundles everything the next iteration needs: the [`FixedDomain`](@ref), the [`IntegratorBuffers`](@ref), the
[`ResolvedGenerator`](@ref) (the equations of motion, carrying the [`FlowConditions`](@ref) and the
assembly scratch), the chosen field integration scheme, the [`ResolvedFields`](@ref) state (the velocity
``\\hat{\\boldsymbol{u}}`` and passive scalar ``\\hat\\varphi`` in spectral representation), the
[`ObservablesCache`](@ref) holding what the last iteration deposited, any [`Tracers`](@ref) with
their integration scheme and the memory-locality order they are visited in, the timestep settings,
and a clock.

Its two forms differ only in where the `FixedDomain` comes from. The *domain-building* form,
from `grid_points_per_axis` and `side_length`, builds the domain and every piece above it, seeds a
divergence-free velocity (and, given a `scalar`, a mean-zero scalar ``\\varphi``), and returns a
`Simulation` at ``t = 0``. The *domain-taking* form is the same assembly on a `FixedDomain` you
built yourself.

Advance it with [`advance!`](@ref) / [`run!`](@ref) / [`warmup!`](@ref). Read its measured state by
applying the observables to `sim.state` (e.g. `kinetic_energy(sim.state.velocity_spectral)`) or
through the cache's deposited observables (`velocity_physical(sim.cache)`), and track its progress
with [`current_time`](@ref) / [`current_step`](@ref).

# Setting the Reynolds number

By default the run is forced and stationary, set up for the stationary state it is predicted to
settle in: the kinetic energy ``k`` and the dissipation rate ``\\varepsilon``.

Give one of the two — as `kinetic_energy`, as `dissipation`, or as the target of a velocity forcing
that holds one of them — and the other is predicted. Giving two is an `ArgumentError`, and giving
none means ``k = 1.5``. The prediction is made by [`predicted_stationary_state`](@ref) from the
forcing's kinetic energy in box units, ``\\tilde{k} = k/(\\varepsilon L)^{2/3}`` with ``L`` the box
side ([`kinetic_energy_in_box_units`](@ref GBGHomogeneousTurbulence.Forcing.kinetic_energy_in_box_units)).
Giving ``k`` yields ``\\varepsilon = (k/\\tilde{k})^{3/2}/L``, and giving ``\\varepsilon`` yields
``k = \\tilde{k}(\\varepsilon L)^{2/3}``.

A velocity forcing whose strength is left out takes it from that stationary state (see
[`DeferredForcing`](@ref GBGHomogeneousTurbulence.Forcing.DeferredForcing)). One that holds its
band's energy takes the band's share of ``k``,
[`band_energy_fraction`](@ref GBGHomogeneousTurbulence.Forcing.band_energy_fraction). The default,
[`ConstantPower`](@ref GBGHomogeneousTurbulence.Forcing.ConstantPower) with its injection rate filled
so, holds ``\\varepsilon``. The viscosity is derived from the grid, or supplied:

  * When no `viscosity` is passed, the viscosity is derived: ``\\nu`` is set so that
    ``\\kappa_{\\max}\\eta`` equals `κ_max_η`, with ``\\kappa_{\\max}`` the
    [`max_resolved_wavenumber`](@ref) and ``\\eta = (\\nu^{3}/\\varepsilon)^{1/4}`` the Kolmogorov
    length.

    The resolution fixes ``\\eta``, hence the box Reynolds number
    ``\\mathrm{Re}_{\\mathrm{box}} = (L/\\eta)^{4/3}`` — the highest the grid resolves to that
    criterion — at which ``\\tilde{k}`` is read, and then
    ``\\nu = \\varepsilon^{1/3}\\eta^{4/3}``. Since ``\\kappa_{\\max}\\eta = f_{\\mathrm{res}}\\pi\\eta/\\Delta x`` with ``f_{\\mathrm{res}}`` the
    fraction of the Nyquist wavenumber the dealiasing strategy resolves, and ``\\Delta x = L/N`` the spacing of ``N`` grid points per side, `κ_max_η = 2` gives ``\\Delta x \\approx \\eta`` under the default
    ``2/3`` rule. The chosen ``\\nu``, ``k``, ``\\varepsilon`` and ``\\mathrm{Re}_\\lambda`` are logged, with what
    the forcing guarantees.

    What is guaranteed follows what the forcing holds. A forcing holding ``\\varepsilon``, as the
    default does, meets `κ_max_η` in the stationary mean whatever ``\\tilde{k}`` is, and leaves
    ``k`` the prediction. One holding ``k`` makes ``\\varepsilon``, and with it the resolution, the
    prediction. One holding neither, given its own strength — a [`Linear`](@ref GBGHomogeneousTurbulence.Forcing.Linear) rate, a [`StochasticOU`](@ref GBGHomogeneousTurbulence.Forcing.StochasticOU)
    variance, a `VarianceRescaling(over = :band)` target — draws a warning, since ``\\nu`` then
    describes a stationary state the run may not reach.

    A forcing the prediction does not cover has no stationary state to derive ``\\nu`` from and is
    refused with an `ArgumentError`: an unforced run (`velocity_forcing = NoForcing()`), a forcing
    that forces no band of shells, and a band that does not start at shell 1 or ends at shell 1.

    !!! note "The criterion measures the resolved band, dealiasing strategy by strategy"
        ``\\kappa_{\\max}`` here is each dealiasing strategy's resolved cutoff — for
        [`HouLi`](@ref GBGHomogeneousTurbulence.SimulationDomain.HouLi) that is
        ``\\tfrac{4}{5}\\kappa_{\\mathrm{Ny}}``, with ``\\kappa_{\\mathrm{Ny}} = N\\pi/L`` the Nyquist
        wavenumber, where its per-step damping overtakes viscosity,
        not the Nyquist its energetic band reaches — so equal `κ_max_η` means equally trusted
        dynamics across strategies. Strategies still reach different Reynolds numbers on one grid,
        because their resolved bands differ: with
        ``\\nu \\propto f_{\\mathrm{res}}^{-4/3}``, `HouLi` (``f_{\\mathrm{res}} = 4/5``) gives ``\\mathrm{Re}_\\lambda``
        about 13% and [`PhaseShift`](@ref GBGHomogeneousTurbulence.SimulationDomain.PhaseShift)
        (``2\\sqrt{2}/3``) about 26% above the ``2/3`` rule (``f_{\\mathrm{res}} = 2/3``).

  * When `viscosity` is supplied, it is used directly; the two are alternatives, and
    passing both raises an `ArgumentError`. A covered forcing's stationary state is still predicted, at the
    ``\\mathrm{Re}_{\\mathrm{box}} = \\varepsilon^{1/3}L^{4/3}/\\nu`` the given ``\\nu`` gives. For a run the prediction
    does not cover, nothing is predicted: the velocity is seeded at the given ``k``, and an unforced
    run may be given ``\\varepsilon`` as well, since a decaying initial state has no balance tying the two.

# Arguments

Every argument is a keyword except `domain`, the one positional argument of the domain-taking
form. The keywords split as the forms do: the *domain group* is consumed by the domain-building
form, and the domain-taking form replaces the whole group with `domain`; the *run group* is accepted
by both.

The domain group:

- `domain` — a pre-built `FixedDomain`: the positional argument of the domain-taking form,
  standing in for every other keyword of this group.
- `grid_points_per_axis` — the number of grid points ``N`` along each side; required.
- `side_length = 2π` — the domain side ``L``.
- `dealiasing = TwoThirds()` — the [`DealiasingStrategy`](@ref) (``2/3`` sharp, `HouLi` smooth, or
  `PhaseShift`); it sets the retained band, the modes it keeps energetic (hence the CFL step), and
  the resolved band, those whose dynamics is genuine Navier–Stokes (hence the ``\\kappa_{\\max}`` of `κ_max_η`).
- `element_type = Float64`, `array_family = Array` — the real element type and storage backend
  ([Memory footprint on a GPU](@ref) sizes a run).
- `fft_flags = nothing`, `fft_timelimit = Inf` — the FFT planner request, forwarded to the
  `FixedDomain` being built (pass `FFTW.MEASURE` for a long CPU run — the planner note
  there explains why; inert on a GPU backend).

The run group, `kwargs...` in both signatures
([keyword arguments](https://docs.julialang.org/en/v1/manual/functions/#Keyword-Arguments)):

- `κ_max_η` — the resolution criterion ``\\kappa_{\\max}\\eta`` a derived ``\\nu`` is set from;
  ``\\ge 1.5`` is well-resolved, higher trades Reynolds number for margin. It defaults to `nothing`
  and the derivation then uses `2`; the sentinel is what lets the constructor tell an omitted keyword from
  an explicit one, so that giving both it and `viscosity` is an error rather than a silent drop.
- `viscosity` — the kinematic viscosity ``\\nu``; omit it to derive ``\\nu`` from the grid. The run
  takes no Reynolds number: its Reynolds numbers follow from ``\\nu`` and the flow, and
  [`reynolds_box`](@ref GBGHomogeneousTurbulence.Observables.reynolds_box) and
  [`reynolds_taylor`](@ref GBGHomogeneousTurbulence.Observables.reynolds_taylor) compute them.
- `kinetic_energy = nothing`, `dissipation = nothing` — the run's stationary state, as its kinetic
  energy ``k`` or its dissipation rate ``\\varepsilon``. Give at most one, or neither when the
  velocity forcing's target gives it; with no source at all ``k = 1.5``, an r.m.s. velocity
  ``u' = \\sqrt{2k/3} = 1``. The member not given is predicted through ``\\tilde{k}``. An unforced run
  may give both, as its initial condition. The velocity is seeded at that ``k``; to start from
  another energy, adopt a `state`.
- `scalar = nothing` — the passive scalar the run carries, a [`PassiveScalar`](@ref) with its
  Schmidt number, seeded variance and forcing; `nothing` carries none, and no scalar setting can
  then be given.
- `velocity_forcing = ConstantPower()` — the velocity forcing, an [`AbstractForcing`](@ref) (or a
  `DeferredForcing`, a forcing named by its keywords before the domain exists); the default injects
  the stationary state's ``\\varepsilon``. A deferred forcing may leave its strength out for the run
  to fill. A target given to the forcing already gives the stationary state, so giving
  `kinetic_energy` or `dissipation` beside it is refused; under a derived ``\\nu``, a forcing that holds neither quantity draws the
  warning above.
- `peak_shell = 2.0` — the wavenumber ``\\kappa_{\\mathrm{p}}`` at which the random seed's spectrum peaks,
  in units of the domain's fundamental ``2\\pi/L`` as the forcing bands are, for the velocity and the
  scalar alike. Keep ``\\kappa_{\\mathrm{p}}`` well below the dealias cutoff: a peak near or above
  it concentrates the seed, before its energy rescale, in shells the dealiasing holds empty, and the
  constructor warns when the peak reaches the cutoff. The seed's shape is deliberately the
  only one offered: the initial condition this package vouches for is the state the warm-up has
  brought to stationarity, not the seed, and a seed shaped to a reference spectrum is a research
  question of its own, outside this package.
- `field_integration_scheme = IFLowStorageRK3()`, `cfl = recommended_cfl(field_integration_scheme, domain)` — the
  [`AbstractIntegrator`](@ref) scheme (its docstring catalogues the alternatives) and its
  advective-CFL ceiling (adapts to `dealiasing`).
- `max_dt = Inf` — a further ceiling on the adaptive timestep, stated in the run's own time units,
  and off unless set. The adaptive step is the smallest of three bounds:
  the advective rule ``\\Delta t = C_{\\mathrm{CFL}}\\Delta x / u_{\\max}`` (``C_{\\mathrm{CFL}}`` the `cfl` coefficient, ``u_{\\max}``
  the fastest flow speed on the grid), the longest mode's diffusive-decay
  time ``1/(D\\kappa_{\\min}^{2})`` — with ``\\kappa_{\\min} = 2\\pi/L`` the domain's fundamental
  wavenumber and ``D`` the larger of the run's diffusivities (``\\nu``,
  and ``\\varkappa = \\nu/\\mathrm{Sc}`` when a scalar rides), since the faster-diffusing field
  decays first — and this. The advective
  rule alone diverges as a decaying flow approaches rest — past some step the integrating factor
  annihilates every mode and the clock advances by a number that means nothing — and it is the
  diffusive-decay bound that stops that, needing no constant from the caller. The `max_dt`
  setting is for a ceiling only the caller knows, since any *default* constant would be a claim about the velocity
  scale they happened to choose.
- `particles = nothing` — the Lagrangian tracking the run carries, a [`ParticleTracking`](@ref)
  with its tracer set (seeded, or adopted), its particle integration scheme and its traversal
  mode; `nothing` carries none, and no tracking setting can then be given.
- `rng` — the random stream for the initial condition, the tracer seeding, and the seed of a
  `StochasticOU` forcing named without one (defaults to `Random.default_rng()`).
- `state = nothing` — an existing `ResolvedFields` to adopt as the run's state in place of the
  random seed, which is how a run continues from a stored or externally imported field. Its arrays
  become the run's own and are not copied, so two runs must not adopt one state object. Three rules
  apply to it:
    - it must live on the domain's grid and storage backend, agree with `scalar`, and hold the
      spectrum of a real field; an `ArgumentError` refuses a violation or a mismatched forcing entry;
    - a forcing state it carries, as a `StochasticOU` checkpoint does,
      continues where it left off, while a forcing whose state is absent starts a fresh one;
    - with a derived ``\\nu``, the constructor measures the adopted state's kinetic energy and warns
      when it is far from the run's stationary ``k``. Adopting a state is how a run
      starts from an energy other than the one it will hold.

# Examples
The domain-building and domain-taking forms, with the viscosity derived or supplied:

```julia
# Derived viscosity — a 128³ forced-stationary run,
# ν set from the resolution criterion:
sim = Simulation(grid_points_per_axis = 128)

# The same, given its dissipation rate, or held at k by a controller
# taking k from the stationary state:
sim = Simulation(grid_points_per_axis = 128, dissipation = 0.4)
sim = Simulation(grid_points_per_axis = 128, velocity_forcing = VarianceController())

# Supplied viscosity — set ν directly, carry a passive scalar,
# force at constant power:
sim = Simulation(grid_points_per_axis = 128, viscosity = 1e-2;
                 scalar = PassiveScalar(),
                 velocity_forcing = ConstantPower(injection_rate = 0.1))

# Domain-taking — build the domain yourself, then hand it over:
domain = FixedDomain(; grid_points_per_axis = 128, side_length = 2π,
                       dealiasing = HouLi(), element_type = Float64,
                       array_family = Array)
sim = Simulation(domain; viscosity = 1e-2)
```

!!! note "The default holds the injection rate, so the kinetic energy is free"
    `ConstantPower` injects the stationary state's ``\\varepsilon`` at every stage and never measures ``k``,
    which settles where the true ``\\tilde{k}`` puts it and fluctuates with the cascade. It was chosen as the
    default because it has no gain or settling time to choose. To hold ``k`` instead, force with a
    [`VarianceController`](@ref GBGHomogeneousTurbulence.Forcing.VarianceController) whose target is
    left out: it takes the target from the stationary state and restores ``k`` exponentially, its gain setting
    the fluctuation it leaves.

!!! warning "The prediction rests on placeholder values"
    ``\\tilde{k}`` and the band's share of ``k`` are provisional, the same for every forcing strategy,
    and not yet dependent on the Reynolds number; the values per band are listed at
    `kinetic_energy_in_box_units`. A forcing that holds ``k`` or ``\\varepsilon`` exactly meets that
    member; the rest of the stationary state, and a filled strength, are as good as these placeholders.

# Fields
Three of these are what a user reads — `state`, `cache`, and `tracers`. The rest are the run's
settings — the domain, the schemes, `cfl`, `max_dt`, the clock — and the working storage the step
runs on, which holds partial values while a step is in flight and is read only between steps.

- `state` — the `ResolvedFields` (the evolving ``\\hat{\\boldsymbol{u}}``, ``\\hat\\varphi``).
- `cache` — the `ObservablesCache`: the observables the iteration deposits at its end.
- `domain`, `buffers`, `generator`, `field_integration_scheme` — the `FixedDomain`, `IntegratorBuffers`,
  the `ResolvedGenerator` (whose `conditions` field is the run's `FlowConditions`), and
  the chosen scheme.
- `tracers`, `particle_integration_scheme`, `shortened_first_steps`, `particle_traversal` — the
  `Tracers` being advected along with the fields, the scheme advancing them along their
  trajectories, whether the first timesteps are shortened for it, and the
  [`ParticleTraversal`](@ref GBGHomogeneousTurbulence.Particles.ParticleTraversal), the order the
  interpolations at the tracers visit them in (`nothing` under `traversal_mode = :none`). They are
  `nothing`, and `false`, when the run carries no tracers.
- `cfl`, `max_dt`, `clock` — the advective-CFL coefficient, the caller's ceiling on the adaptive
  step in the run's own time units (`Inf` when none), and the time/step counter.
"""
struct Simulation{DOM, FB, IG, GN<:ResolvedGenerator, RF, DF, TR, PI, PT}
  domain::DOM
  buffers::FB
  generator::GN            # ResolvedGenerator: the equations of motion + conditions + assembly scratch
  field_integration_scheme::IG
  state::RF                # ResolvedFields: the evolving (û, φ̂), the single source of truth
  cache::DF                # ObservablesCache: what the last iteration deposited, read between iterations
  tracers::TR              # Tracers, or nothing — trajectory STATE only
  particle_integration_scheme::PI  # AbstractParticleIntegrator, or nothing
  shortened_first_steps::Bool      # shorten the first timesteps while that scheme's trail fills
  particle_traversal::PT   # ParticleTraversal — the gathers' memory-locality order — or nothing (decision 86)
  cfl::Float64
  max_dt::Float64          # a ceiling on the adaptive step, in the caller's own units; Inf = none
  clock::Clock
end


# A forcing may be given ready-built (an `AbstractForcing`), deferred (a `DeferredForcing`, which may
# take its target from the run's stationary state `design`), or as a factory `domain -> AbstractForcing`
# — the last two let a banded forcing be named before the domain exists, since a forcing precomputes
# its band from `domain`.
_materialize_forcing(f::AbstractForcing, ::FixedDomain, design) = f
_materialize_forcing(f::DeferredForcing, domain::FixedDomain, design) = f(domain, design)
_materialize_forcing(f, domain::FixedDomain, design) = f(domain)

# A deferred `StochasticOU` named without a seed takes one from the run's `rng`, so that one stream
# varies or repeats the whole run — the fields, the tracers and the forcing together (decision 107).
_seeded(spec, rng) = spec
_seeded(d::DeferredForcing{StochasticOU}, rng) =
  d.parameters.seed === nothing ?
    DeferredForcing{StochasticOU}(merge(d.parameters, (; seed = rand(rng, Int)))) : d


# The member of the stationary state the velocity forcing holds exactly — whether it is given it or
# takes it from that state: `:dissipation`, `:kinetic_energy`, or `nothing`.
_held_quantity(spec) = let stated = _stated_state(spec)
  stated !== nothing ? only(keys(stated)) :
  spec isa DeferredForcing{ConstantPower} && _takes_design(spec) ? :dissipation :
  (spec isa DeferredForcing{VarianceController} || spec isa DeferredForcing{VarianceRescaling}) &&
    _takes_design(spec) ? :kinetic_energy : nothing
end


# How many times a quantity was stated; a forced run's balance ties k to ε, so it may state one.
function _state_sources(kinetic_energy, dissipation, stated)
  sources = String[]
  kinetic_energy === nothing || push!(sources, "`kinetic_energy`")
  dissipation === nothing || push!(sources, "`dissipation`")
  stated === nothing || push!(sources, "the velocity forcing's own target")
  return sources
end

function _require_one_source(sources)
  length(sources) <= 1 ||
    throw(ArgumentError("the run's stationary state is given twice, by " * join(sources, " and ") *
                        ". Give it once — the kinetic energy k, the dissipation rate ε, or the " *
                        "forcing's target — and the other quantity is predicted from it; leave the " *
                        "forcing's target out to have it filled from the stationary state."))
  return nothing
end

function _positive(value, name, meaning)
  (isfinite(value) && value > 0) ||
    throw(ArgumentError("$name must be positive and finite, got $value: $meaning"))
  return Float64(value)
end


"""
    predicted_stationary_state(domain; velocity_forcing = ConstantPower(),
                               kinetic_energy = nothing, dissipation = nothing,
                               κ_max_η = nothing, viscosity = nothing)

The stationary state a forced run on `domain` is predicted to settle in: the kinetic energy ``k``,
the dissipation rate ``\\varepsilon``, the energy ``k_{\\mathrm{band}}`` held in the forced band, the
viscosity ``\\nu`` and the two Reynolds numbers. It is what [`Simulation`](@ref) sets a run up for, so
calling it first shows what a run will be given, and it serves the planning of studies. The
prediction goes through the kinetic energy in box units — lengths in the domain side ``L``,
velocities in ``(\\varepsilon L)^{1/3}`` —
([`kinetic_energy_in_box_units`](@ref GBGHomogeneousTurbulence.Forcing.kinetic_energy_in_box_units)),
``k = \\tilde{k} (\\varepsilon L)^{2/3}``, and the band's share of it
([`band_energy_fraction`](@ref GBGHomogeneousTurbulence.Forcing.band_energy_fraction)), both taken at
the run's box Reynolds number ``\\mathrm{Re}_{\\mathrm{box}} = \\varepsilon^{1/3}L^{4/3}/\\nu``.

# Arguments
- `domain` — the [`FixedDomain`](@ref GBGHomogeneousTurbulence.SimulationDomain.FixedDomain), which fixes
  the domain side ``L`` and the largest resolved wavenumber ``\\kappa_{\\max}``.
- `velocity_forcing` — the velocity forcing, built, or named before its domain exists as a
  [`DeferredForcing`](@ref GBGHomogeneousTurbulence.Forcing.DeferredForcing). A forcing that
  is given its own target (a [`ConstantPower`](@ref GBGHomogeneousTurbulence.Forcing.ConstantPower) injection rate, a [`VarianceController`](@ref GBGHomogeneousTurbulence.Forcing.VarianceController) or
  `VarianceRescaling(over = :total)` target) gives the stationary state through it.
- `kinetic_energy`, `dissipation` — the stationary state, given once: ``k``, ``\\varepsilon``, or
  neither when the forcing gives it. With none of the three, ``k = 1.5``.
- `κ_max_η`, `viscosity` — at most one. A resolution ``\\kappa_{\\max}\\eta`` (default 2) fixes the
  Kolmogorov length ``\\eta``, hence ``\\mathrm{Re}_{\\mathrm{box}} = (L/\\eta)^{4/3}``, and ``\\nu`` follows
  from ``\\varepsilon`` as ``\\nu = \\varepsilon^{1/3}\\eta^{4/3}``. A given `viscosity` is kept, and
  ``\\kappa_{\\max}\\eta`` follows instead.

Returns a named tuple `(; kinetic_energy, dissipation, band_kinetic_energy, viscosity, reynolds_box,
reynolds_taylor, kinetic_energy_in_box_units, κ_max_η)` in the domain's element type. It throws an
`ArgumentError` for a forcing it does not cover (an unforced run, a forcing acting on no band of
shells, a band not starting at shell 1 or ending there), a stationary state given twice,
both `κ_max_η` and `viscosity`, or a given `viscosity` with no ``\\varepsilon`` within a factor
``10^{6}`` of ``k^{3/2}/L`` that gives ``k``.

!!! warning "A prediction, not a measurement"
    The values rest on the placeholder fits of ``\\tilde{k}`` and ``k_{\\mathrm{band}}/k``, which are
    provisional and do not yet depend on the Reynolds number. A forcing that holds ``\\varepsilon`` or
    ``k`` exactly meets that member in the stationary mean; the rest is as good as those fits.
"""
function predicted_stationary_state(domain::FixedDomain; velocity_forcing = ConstantPower(),
                                    kinetic_energy = nothing, dissipation = nothing,
                                    κ_max_η = nothing, viscosity = nothing)
  prediction = _predicted_stationary_state(domain; velocity_forcing, kinetic_energy, dissipation,
                                           κ_max_η, viscosity)
  return map(_real_type(domain), prediction)
end

# The prediction in Float64, whatever the domain's precision: `Simulation` sets ν from it, and a
# Float32 run's ν must not be the Float64 value rounded through Float32.
function _predicted_stationary_state(domain::FixedDomain; velocity_forcing = ConstantPower(),
                                     kinetic_energy = nothing, dissipation = nothing,
                                     κ_max_η = nothing, viscosity = nothing)
  reason = _uncovered_reason(velocity_forcing)
  reason === nothing || throw(ArgumentError("predicted_stationary_state: $reason"))
  stated = _stated_state(velocity_forcing)
  sources = _state_sources(kinetic_energy, dissipation, stated)
  _require_one_source(sources)
  viscosity === nothing || κ_max_η === nothing ||
    throw(ArgumentError("`viscosity` and `κ_max_η` are two ways to set ν — `viscosity` fixes it " *
                        "directly, `κ_max_η` derives it from the grid. Pass one, not both."))
  source = isempty(sources) ? "the default kinetic energy" :
           only(sources) == "the velocity forcing's own target" ? "the velocity forcing's target" :
           only(sources)
  ε_stated = dissipation !== nothing ? dissipation :
             stated !== nothing && haskey(stated, :dissipation) ? stated.dissipation : nothing
  k_stated = kinetic_energy !== nothing ? kinetic_energy :
             stated !== nothing && haskey(stated, :kinetic_energy) ? stated.kinetic_energy : nothing
  ε_stated === nothing ||
    (ε_stated = _positive(ε_stated, source, "it is the dissipation rate ε = ν⟨|ω|²⟩ the run holds"))
  ε_stated === nothing &&
    (k_stated = _positive(k_stated === nothing ? 1.5 : k_stated, source,
                          "it is the kinetic energy k = ½⟨|u|²⟩, and a zero-energy field has no spectrum"))
  L = Float64(domain.grid.domain_size[1])
  κ_max = Float64(max_resolved_wavenumber(domain))
  k̃_at(re) = kinetic_energy_in_box_units(velocity_forcing; reynolds_box = re)

  if viscosity === nothing
    resolution = _positive(κ_max_η === nothing ? 2 : κ_max_η, "`κ_max_η`",
                           "it is the resolution criterion κ_max·η, from which the viscosity is solved")
    η = resolution / κ_max
    re = (L / η)^(4 / 3)
    k̃ = k̃_at(re)
    ε = ε_stated !== nothing ? ε_stated : (k_stated / k̃)^(3 / 2) / L
    k = ε_stated !== nothing ? k̃ * (ε * L)^(2 / 3) : k_stated
    ν = cbrt(ε) * η^(4 / 3)
  else
    ν = _positive(viscosity, "`viscosity`", "it is the kinematic viscosity ν")
    if ε_stated !== nothing
      ε = ε_stated
    else
      # k = k̃(Re_box(ε)) (εL)^{2/3}, solved for ε by bisection in log ε: the right side increases with
      # ε whenever d ln k̃/d ln Re_box > −2, far beyond any measured slope. The bracket is six decades
      # either side of the dimensional estimate k^{3/2}/L, so it holds in every unit system, and a
      # root outside it is refused rather than returned as the bracket's edge.
      energy(log_ε) = k̃_at(reynolds_box(L, exp(log_ε), ν)) * (exp(log_ε) * L)^(2 / 3)
      estimate = log(k_stated^(3 / 2) / L)
      low, high = estimate - 6 * log(10), estimate + 6 * log(10)
      energy(low) <= k_stated <= energy(high) ||
        throw(ArgumentError("no dissipation rate within six decades of k^{3/2}/L gives the stationary " *
                            "kinetic energy k = $k_stated at ν = $ν; state `dissipation` instead"))
      for _ in 1:300
        middle = (low + high) / 2
        energy(middle) < k_stated ? (low = middle) : (high = middle)
        high - low < 1e-13 && break
      end
      ε = exp((low + high) / 2)
    end
    re = reynolds_box(L, ε, ν)
    k̃ = k̃_at(re)
    k = ε_stated !== nothing ? k̃ * (ε * L)^(2 / 3) : k_stated
    resolution = κ_max * (ν^3 / ε)^(1 / 4)
  end
  band = band_energy_fraction(velocity_forcing; reynolds_box = re) * k
  return (; kinetic_energy = k, dissipation = ε, band_kinetic_energy = band, viscosity = ν,
          reynolds_box = re, reynolds_taylor = reynolds_taylor(k, ε, ν),
          kinetic_energy_in_box_units = k̃, κ_max_η = resolution)
end


# The state an UNCOVERED run is set up with (decision 105): nothing is predicted, and a derived ν is
# refused before this is reached. The seed takes the stated k (default 1.5); ε is kept only when
# stated. An unforced run may state both, since a decaying initial state has no balance tying them.
function _unmodelled_state(kinetic_energy, dissipation, stated, forcing)
  sources = _state_sources(kinetic_energy, dissipation, stated)
  forcing isa NoForcing || forcing isa DeferredForcing{NoForcing} || _require_one_source(sources)
  ε = dissipation !== nothing ? dissipation :
      stated !== nothing && haskey(stated, :dissipation) ? stated.dissipation : nothing
  k = kinetic_energy !== nothing ? kinetic_energy :
      stated !== nothing && haskey(stated, :kinetic_energy) ? stated.kinetic_energy : 1.5
  ε === nothing || (ε = _positive(ε, "`dissipation`", "it is the dissipation rate ε = ν⟨|ω|²⟩"))
  k = _positive(k, "`kinetic_energy`", "it is the kinetic energy k = ½⟨|u|²⟩, and a zero-energy field has no spectrum")
  return (; kinetic_energy = k, dissipation = ε, band_kinetic_energy = nothing, box_time = nothing)
end


# At module scope, so the `dissipation` keyword of `Simulation` cannot shadow the reduction.
_seeded_dissipation(state, domain, ν) = dissipation(state.velocity_spectral, domain, ν)

# The flow's large-eddy turnover time 2k/(3ε), Bassenne's convention, which a `VarianceController`
# left without one takes whichever field it drives; `nothing` where no ε is known.
_turnover_time(k, ε) = (k === nothing || ε === nothing) ? nothing : 2 * k / (3 * ε)


# The adopted-state sibling of the forcing check below: ν was derived assuming k =
# `kinetic_energy`, and an injected state may hold something else entirely. Measured (one
# reduction at construction, module scope so the `kinetic_energy` KEYWORD cannot shadow the
# reduction), never trusted; the 10% tolerance leaves stationary fluctuations silent.
function _warn_adopted_state_energy_mismatch(state::ResolvedFields, target)
  k_state = kinetic_energy(state.velocity_spectral)
  abs(k_state - target) <= 0.1 * target ||
    @warn "Simulation (derived viscosity): ν was calibrated for k = $target (`kinetic_energy`), " *
          "but the adopted `state` holds k = $(round(k_state, sigdigits = 4)). κ_max·η / Re_λ " *
          "will not match the calibration. Pass the state's energy as `kinetic_energy`, or set " *
          "`viscosity` yourself."
  return nothing
end


# A derived ν is solved from the run's stationary ε. A forcing that holds k or ε, or takes its strength
# from that state, agrees with it by construction (a second, conflicting statement is refused by
# `_require_one_source`); one that holds neither — a band, a fixed rate, a stated stochastic strength —
# leaves ν calibrated against a state the run may not reach, and this names it at construction.
_warn_derived_viscosity_forcing_mismatch(vf::VarianceRescaling, design) =
  (@warn "Simulation (derived viscosity): ν was calibrated for the whole-field stationary state " *
         "(k ≈ $(round(design.kinetic_energy, sigdigits = 4)), ε ≈ $(round(design.dissipation, sigdigits = 4))), " *
         "but this `VarianceRescaling(over = :band)` holds only the band and lets both settle " *
         "elsewhere. Use `over = :total`, or set `viscosity` yourself.";
   nothing)

_warn_derived_viscosity_forcing_mismatch(vf::AbstractForcing, design) =
  (@warn "Simulation (derived viscosity): ν was calibrated for the stationary state (k ≈ " *
         "$(round(design.kinetic_energy, sigdigits = 4)), ε ≈ $(round(design.dissipation, sigdigits = 4))), " *
         "which a $(nameof(typeof(vf))) given its own strength does not hold (k and ε settle " *
         "wherever its balance puts them). The κ_max·η / Re_λ the constructor reports are then " *
         "estimates for a state the run may not reach; set `viscosity` yourself for a calibrated " *
         "run.";
   nothing)


function Simulation(domain::FixedDomain;
                    kinetic_energy::Union{Nothing, Real} = nothing,
                    dissipation::Union{Nothing, Real} = nothing,
                    κ_max_η = nothing, viscosity = nothing,
                    velocity_forcing = ConstantPower(),
                    field_integration_scheme::AbstractIntegrator = IFLowStorageRK3(),
                    cfl::Real = recommended_cfl(field_integration_scheme, domain), max_dt::Real = Inf,
                    scalar::Union{Nothing, PassiveScalar} = nothing,
                    peak_shell::Real = DEFAULT_PEAK_SHELL,
                    state::Union{Nothing, ResolvedFields} = nothing,
                    particles::Union{Nothing, ParticleTracking} = nothing,
                    rng = Random.default_rng())
  # The scalar's settings travel as one value, so a run without a scalar can be given none of them;
  # a scalar-free run's conditions carry the inert Sc = 1 and no scalar forcing.
  carries_scalar = scalar !== nothing
  schmidt = carries_scalar ? scalar.schmidt : 1.0
  # The injection door (decision 83): an existing state or tracer set is ADOPTED — its arrays
  # become the run's own, no copy — so a continuation or an external import skips the seeding.
  # Validated here, before anything is built from the settings the adoption overrides.
  if state !== nothing
    (state.scalar_spectral !== nothing) == carries_scalar ||
      throw(ArgumentError(carries_scalar ?
        "`scalar` was given but the given `state` carries no scalar: the run would advect a " *
        "scalar the state does not hold. Build the state with a scalar, or drop `scalar`." :
        "the given `state` carries a scalar but no `scalar` was given: the run would silently " *
        "ignore it. Give `scalar = PassiveScalar()`, or hand over a velocity-only state."))
    field_grid(state.velocity_spectral) == domain.grid ||
      throw(ArgumentError("the given `state` lives on a different grid than `domain`: grid " *
                          "size, box size, and element type must all agree for the state to be " *
                          "adopted."))
    field_data(state.velocity_spectral) isa domain.array_family ||
      throw(ArgumentError("the given `state` lives on a different storage backend than " *
                          "`domain`: move it, or build the domain, on the matching backend."))
    # An imported or hand-built spectrum must be that of a real field. Nothing downstream would
    # say so: the spectral diagnostics count an anti-Hermitian part the physical fields never see,
    # and the first step's projection removes it, so the run would evolve a field it was not given.
    _check_reality(state.velocity_spectral, "velocity")
    state.scalar_spectral === nothing || _check_reality(state.scalar_spectral, "scalar")
  end
  # The tracking's settings travel as one value too; an adopted set must already live where the
  # run does, since its arrays become the run's own.
  particles !== nothing && particles.tracers isa Tracers &&
    !(point_positions(particles.tracers.positions) isa domain.array_family) &&
    throw(ArgumentError("the given `tracers` live on a different storage backend than " *
                        "`domain`: move them, or build the domain, on the matching backend."))
  max_dt > 0 ||
    throw(ArgumentError("`max_dt` must be positive, got $max_dt"))
  cfl > 0 ||
    throw(ArgumentError("`cfl` must be positive, got $cfl: it scales the advective timestep " *
                        "Δt = cfl·Δx/u_max, so a non-positive value stops or reverses the clock"))
  side_length = domain.grid.domain_size[1]
  # A forcing given as a function of the domain is built now, so the model can read the strategy it
  # returns; a built strategy states its own strength.
  velocity_spec = velocity_forcing isa Union{AbstractForcing, DeferredForcing} ? velocity_forcing :
                  velocity_forcing(domain)
  velocity_spec = _seeded(velocity_spec, rng)
  # Both arguments set ν, by different routes, so accepting both would silently honour one of them.
  if !isnothing(viscosity) && !isnothing(κ_max_η)
    throw(ArgumentError("`viscosity` and `κ_max_η` are two ways to set ν — `viscosity` fixes it \
directly, `κ_max_η` derives it from the grid. Pass one, not both."))
  end
  uncovered = _uncovered_reason(velocity_spec)
  if uncovered === nothing
    # The model covers this forcing: the state is predicted, and a derived ν is solved from it.
    prediction = _predicted_stationary_state(domain; velocity_forcing = velocity_spec, kinetic_energy,
                                             dissipation, κ_max_η, viscosity)
    ν = prediction.viscosity
    design = (; prediction.kinetic_energy, prediction.dissipation, prediction.band_kinetic_energy,
              box_time = cbrt(side_length^2 / prediction.dissipation))
    if isnothing(viscosity)
      # ν is SET here from the predicted ε. Which member of (k, ε) is guaranteed depends on what the
      # forcing holds, so the line says so. Nothing here is a measurement — the observables measure.
      resolution = prediction.κ_max_η
      held = _held_quantity(velocity_spec)
      guarantee = held === :dissipation ?
        "the forcing holds ε, so κ_max·η = $(resolution) holds in the stationary mean; k is predicted" :
        held === :kinetic_energy ?
        "the forcing holds k; ε, and with it κ_max·η ≈ $(resolution), is predicted" :
        "the forcing holds neither k nor ε; both, and κ_max·η ≈ $(resolution), are predicted"
      @info "Simulation: ν is set from ε; $guarantee (k̃ = $(prediction.kinetic_energy_in_box_units), placeholder)" viscosity=ν kinetic_energy=prediction.kinetic_energy dissipation=prediction.dissipation expected_Re_λ=prediction.reynolds_taylor
    end
  else
    # No stationary state to predict: a derived ν has nothing to be solved from, and is refused.
    isnothing(viscosity) &&
      throw(ArgumentError("Simulation: a derived viscosity is solved from the predicted stationary " *
                          "state, and there is none here: $uncovered. Set `viscosity`."))
    ν = Float64(viscosity)
    design = _unmodelled_state(kinetic_energy, dissipation, _stated_state(velocity_spec), velocity_spec)
  end
  k_design, ε = design.kinetic_energy, design.dissipation
  # An adopted state can void the derived-ν calibration the same way a hand-built forcing can:
  # the stationary estimate assumed k = `kinetic_energy`, and the state handed over may hold
  # something else. Measured, not trusted; explicit-ν runs stay silent.
  viscosity === nothing && state !== nothing &&
    _warn_adopted_state_energy_mismatch(state, k_design)

  buffers = allocate_buffers(field_integration_scheme, domain; scalar = carries_scalar)
  # The velocity forcing is built against the run's predicted state, filling an omitted strength from
  # it. The scalar has no modelled state: its forcing takes an omitted whole-field target from the
  # stated `variance`, and from the velocity's state only the box time a correlation time in box
  # units is converted with. A derived ν warns only for a forcing that neither holds a member of
  # the state nor takes its strength from it (owner-ruled 2026-08-24).
  design = merge(design, (; variance = design.kinetic_energy,
                            turnover_time = _turnover_time(design.kinetic_energy, design.dissipation)))
  vf = _materialize_forcing(velocity_spec, domain, design)
  viscosity === nothing && _held_quantity(velocity_spec) === nothing && !_takes_design(velocity_spec) &&
    _warn_derived_viscosity_forcing_mismatch(vf, design)
  conditions = FlowConditions(; viscosity = ν, schmidt,
                    velocity_forcing = vf,
                    scalar_forcing = carries_scalar ?
                      _materialize_forcing(_seeded(scalar.forcing, rng), domain,
                                           (; variance = scalar.variance, design.turnover_time,
                                              box_time = design.box_time)) :
                      NoForcing())
  if state === nothing
    state = ResolvedFields(domain; scalar = carries_scalar)
    random_solenoidal_velocity_spectral!(state.velocity_spectral, domain, k_design;
                                         peak_shell, rng)
    carries_scalar &&
      random_scalar_spectral!(state.scalar_spectral, domain, scalar.variance; peak_shell, rng)
  end
  state = _with_forcing_states(state, conditions, domain)
  # The scalar's resolution check — AFTER `FlowConditions`, whose guard validates `schmidt > 0`
  # first (the √Sc below would turn a negative Sc into an unnamed DomainError otherwise).
  # The velocity's criterion does not cover it. ν was derived or supplied
  # against the VELOCITY cutoff κ_max·η, but a scalar at Sc > 1 lives
  # down to the finer Batchelor scale η_B = η/√Sc, so the same grid resolves it worse by √Sc and
  # `scalar_dissipation` then measures a truncated field. ν and an ε are known here, so the actual
  # κ_max·η_B is computable and is CHECKED rather than left to a
  # docstring bullet the reader may skip. The floor is the same 1.5 the docstring calls
  # well-resolved for the velocity — below it the scalar is clearly under-resolved, and the warning
  # carries the measured numbers and the remedies. A warning, never an error: the value stays legal
  # (a deliberately under-resolved scalar is a legitimate experiment), it just cannot be silent.
  if carries_scalar
    # The predicted stationary ε where there is one; the seeded field's own ε where nothing is predicted.
    ε_check = ε !== nothing ? ε : _seeded_dissipation(state, domain, ν)
    κ_max_η = max_resolved_wavenumber(domain) * kolmogorov_length(ε_check, ν)
    κ_max_η_B = κ_max_η / sqrt(schmidt)
    # A run designed AT the floor (`κ_max_η = 1.5`) can recompute to 1.4999999…, since ν came from
    # the inverse relation. The margin covers that roundoff, in Float32 too, and is far below any
    # difference in resolution that matters.
    resolution_floor = 1.5 * (1 - 1e-6)
    if κ_max_η_B < resolution_floor
      # The velocity clause must agree with the number it quotes: claim resolution only when the
      # velocity actually clears the same floor the sentence applies to the scalar.
      velocity_clause = κ_max_η >= resolution_floor ?
        "The grid resolves the velocity (κ_max·η = $(round(κ_max_η, digits = 2))), but at " *
        "Sc = $(schmidt) the scalar's Batchelor scale η_B = η/√Sc is finer by √Sc, and " :
        "The velocity is under-resolved too (κ_max·η = $(round(κ_max_η, digits = 2)) against " *
        "the same floor), the scalar's Batchelor scale η_B = η/√Sc being no coarser, so "
      @warn "Simulation: the scalar is under-resolved — κ_max·η_B = $(round(κ_max_η_B, digits = 2)) " *
            "against the well-resolved floor of 1.5. " * velocity_clause *
            "`scalar_dissipation` will measure a truncated field. Raise `κ_max_η` by √Sc, lower " *
            "`schmidt`, or set `viscosity` yourself if the truncation is deliberate. (η here uses " *
            (ε !== nothing ? "the run's stationary dissipation rate; a decaying run resolves better " *
            "than this as it decays.)" : "the seeded field's dissipation rate.)")
    end
  end


  # The tracer set is adopted, or seeded from the run's `rng` as the tracking asks.
  pscheme = particles === nothing ? nothing : particles.particle_integration_scheme
  tracers = particles === nothing ? nothing :
            particles.tracers isa Tracers ? particles.tracers :
            Tracers(domain; particles.tracers.number_of_particles,
                    particles.tracers.interpolation_scheme, particles.tracers.unwrapped, rng)
  # The cache builds the trail of the velocity at the particles from the tracers, which size it, and
  # the scheme, which fixes how many samples it keeps.
  cache = ObservablesCache(domain; scalar = carries_scalar, tracers,
                           particle_integration_scheme = pscheme)
  # The traversal order is on by default (decision 86): a value-preserving accelerator whose
  # every-iteration rebuild costs a small fraction of the gather it speeds up. `:manual` keeps it
  # resident and leaves the rebuild cadence to the caller's callback; `:none` allocates nothing.
  particle_traversal = (tracers === nothing || particles.traversal_mode === :none) ? nothing :
                       ParticleTraversal(domain, tracers; automatic = particles.traversal_mode === :automatic)
  deposit!(cache, state, domain, buffers)        # the seeding deposit: the first instant the stopping criterion reads is t₀
  # The trail's first sample, at the clock's starting time.
  tracers === nothing || deposit!(cache, tracers, 0.0; traversal = particle_traversal)
  return Simulation(domain, buffers, ResolvedGenerator(domain, conditions; scalar = carries_scalar),
                    field_integration_scheme, state, cache,
                    tracers, pscheme, particles !== nothing && particles.shortened_first_steps,
                    particle_traversal,
                    Float64(cfl), Float64(max_dt), Clock(0.0, 0, 0.0))
end


# The run's state carries each forcing's evolving state (decision 23(c)). A fresh one is given the
# state its forcing starts; an adopted one keeps the state it carries when that state fits the forcing
# — the continuation a checkpoint exists for — and is refused by name when it does not, since a
# process silently restarted or silently misapplied is a different run. The fields are never copied.
function _with_forcing_states(state::ResolvedFields, conditions::FlowConditions, domain::FixedDomain)
  velocity = _forcing_state(conditions.velocity_forcing, state.velocity_forcing_state,
                            state.velocity_spectral, domain, "velocity_forcing")
  scalar = state.scalar_spectral === nothing ? state.scalar_forcing_state :
           _forcing_state(conditions.scalar_forcing, state.scalar_forcing_state,
                          state.scalar_spectral, domain, "scalar_forcing")
  velocity === state.velocity_forcing_state && scalar === state.scalar_forcing_state && return state
  return ResolvedFields(state.velocity_spectral, state.scalar_spectral, velocity, scalar)
end

function _forcing_state(forcing, carried, field, domain, name)
  started = initial_forcing_state(forcing, field, domain)
  carried === nothing && return started
  _fits(started, carried) && return carried
  _on_another_backend(started, carried) &&
    throw(ArgumentError("the adopted state's `$name` state lives on a different storage backend " *
                        "than `domain`: move it, or build the domain, on the matching backend."))
  throw(ArgumentError("the adopted state carries a $(nameof(typeof(carried))) for `$name`, which " *
                      "does not fit the $(nameof(typeof(forcing))) given: " *
                      (started === nothing ? "that strategy evolves no state. " :
                       "it belongs to a different forcing, band, or precision. ") *
                      "Adopt `ResolvedFields(state.velocity_spectral, state.scalar_spectral)` to " *
                      "start the forcing afresh."))
end

_fits(started, carried) = typeof(started) === typeof(carried)
_fits(started::StochasticOUState, carried::StochasticOUState) =
  typeof(started) === typeof(carried) &&
  field_grid(started.process).grid_size == field_grid(carried.process).grid_size

# Agreeing in grid, tensor order and precision while differing in type leaves only the array the
# process is stored in, so a misplaced state is told apart from one that belongs to another forcing.
_on_another_backend(started, carried) = false
_on_another_backend(started::StochasticOUState, carried::StochasticOUState) =
  typeof(started) !== typeof(carried) &&
  field_grid(started.process) == field_grid(carried.process) &&
  field_tensor_order(started.process) == field_tensor_order(carried.process) &&
  field_scalar_type(started.process) == field_scalar_type(carried.process)


function Simulation(; grid_points_per_axis::Integer, side_length::Real = 2π,
                    dealiasing::DealiasingStrategy = TwoThirds(),
                    element_type::Type = Float64, array_family = Array,
                    fft_flags = nothing, fft_timelimit::Real = Inf, kwargs...)
  return Simulation(FixedDomain(; grid_points_per_axis, side_length, dealiasing, element_type,
                                  array_family, fft_flags, fft_timelimit); kwargs...)
end


# A `Simulation` is a container, not a reading surface: it holds the state, the cache, and the run
# machinery, and the user reads each of those directly — `kinetic_energy(sim.state.velocity_spectral)`
# for a state observable, `velocity_physical(sim.cache)` for a deposited one. The run layer adds no
# forwarding methods, so there is exactly one way to reach each quantity and no second docstring to
# drift from the first.


"""
    current_time(sim)

The elapsed simulation time of `sim`.
"""
current_time(sim::Simulation) = sim.clock.time

"""
    current_step(sim)

The number of steps `sim` has taken — how far the run has gone.
"""
current_step(sim::Simulation) = sim.clock.step


# The REPL / notebook display of a run. Every row is spelled as a callback would type it: first
# where each part of the run lives — the domain, the flow conditions the viscosity and forcings are
# stored in, the schemes, the step settings, the clock with its values — each part through its own
# display; then what a `run!` callback may read WITHOUT computation: the state's representations of
# record, the cache's deposited reads (served as the closing deposit left them, never recomputed),
# and the tracer positions. Nothing that would compute (an observable) is listed,
# and a run without a scalar or without particles shows no row about them. Names only: nothing here
# touches a device array, and nothing reads a cache slot (a checked read could throw on a stale slot;
# the display must never).
function Base.show(io::IO, ::MIME"text/plain", sim::Simulation)
  conditions = sim.generator.conditions
  has_scalar = !isnothing(sim.state.scalar_spectral)
  has_tracers = !isnothing(sim.tracers)
  has_unwrapped = has_tracers && !isnothing(sim.tracers.unwrapped_positions)
  row(name, value) = print(io, "\n  ", rpad(name, 43), value)
  print(io, "Simulation")
  row("sim.domain", sim.domain)
  row("sim.generator.conditions.viscosity", conditions.viscosity)
  has_scalar && row("sim.generator.conditions.schmidt", conditions.schmidt)
  row("sim.generator.conditions.velocity_forcing", conditions.velocity_forcing)
  has_scalar && row("sim.generator.conditions.scalar_forcing", conditions.scalar_forcing)
  row("sim.field_integration_scheme", sim.field_integration_scheme)
  row("sim.cfl", sim.cfl)
  row("sim.max_dt", sim.max_dt)
  has_tracers && row("sim.tracers", sim.tracers)
  has_tracers && row("sim.particle_integration_scheme", sim.particle_integration_scheme)
  has_tracers && row("sim.shortened_first_steps", sim.shortened_first_steps)
  row("current_time(sim), current_step(sim)", "$(current_time(sim)), $(current_step(sim))")
  print(io, "\nReadable in a `run!` callback (its argument named `sim`) without computation:")
  row("sim.state.velocity_spectral", "û — the velocity in spectral representation, the source of truth")
  has_scalar && row("sim.state.scalar_spectral", "φ̂ — the scalar, likewise")
  row("velocity_physical(sim.cache)", "u — the velocity, as deposited at the end of the last iteration")
  row("vorticity_physical(sim.cache)", "ω — the vorticity, likewise")
  has_scalar && row("scalar_physical(sim.cache)", "φ — the scalar, likewise")
  row("max_speed(sim.cache)", "maxᵢ|uᵢ| over the box, a host number, likewise")
  has_tracers && row("velocity_at_particles_trail(sim.cache)", "u at the tracers, its last few samples, likewise")
  has_tracers && row("sim.tracers.positions", "the tracers' positions, a PointSet (read via point_positions)")
  has_unwrapped && row("unwrapped_positions(sim.tracers)", "the unwrapped positions, a PointSet")
end

# The one line: the grid in the field library's spelling, and the clock — what distinguishes two
# runs a caller could confuse in a container.
function Base.show(io::IO, sim::Simulation)
  print(io, "Simulation(")
  join(io, field_physical_shape(sim.domain.grid, Val(0)), "×")
  print(io, " grid, time $(current_time(sim)), step $(current_step(sim)))")
end


# The advective-CFL timestep Δt = C·Δx/maxᵢ|uᵢ| for the current velocity (the integrating factor
# makes diffusion exact, so only the advective limit applies). The maximum speed is the cache's
# deposited number — the previous closing deposit measured it — so choosing Δt is scalar arithmetic, not a pass.
function cfl_timestep(sim::Simulation)
  grid = sim.domain.grid
  Δx = minimum(Float64.(grid.domain_size) ./ grid.grid_size)
  speed = max_speed(sim.cache)
  # Kept for a direct `cfl_timestep(sim)` call; `advance!` guards its own path independently, since
  # a hand-fixed `dt` never reaches here.
  isfinite(speed) || error("non-finite velocity at step $(sim.clock.step): the run appears to have blown up")
  # Three bounds, and the step is the smallest.
  #
  # ADVECTIVE — the documented rule, Δt = C·Δx/u_max. It is a CONSTRAINT, not a target: it answers
  # "how far can I step before advection carries information across a cell?" As a decaying flow
  # approaches rest that answer becomes "no limit at all", which is true and useless, and the step
  # runs away — measured reaching ~1e15, at which point the integrating factor annihilates every
  # mode, the state stops moving, and the clock advances by a number that means nothing. Worse, the
  # annihilated state has a smaller u_max still, so the runaway feeds itself.
  #
  # RESOLUTION — the missing term, and it is not a stability limit: diffusion is advanced EXACTLY by
  # the integrating factor, so it constrains nothing. It is a statement about what a step can still
  # resolve. The slowest thing the box holds is the decay of its longest mode, κ_min = 2π/L, at rate
  # D·κ_min²; a step longer than 1/(D·κ_min²) decays that mode by more than a factor e in ONE step,
  # which is the precise sense in which the state "stops moving". `D` is the largest diffusivity the
  # run carries — ν for the velocity, ν/Sc for the scalar — so a scalar with Sc < 1 diffuses faster
  # than the velocity and sets the tighter bound.
  #
  # It is permissive where it should be. The ratio to the advective step is (N/4π²C)·Re_L with
  # Re_L = L·u_max/ν, so it grows with resolution AND Reynolds number: measured 53x at N = 16,
  # Re_L = 65, and 8e4 at N = 256, Re_L = 6283. It binds only below Re_L ≈ 1, which is not
  # turbulence — exactly the dying flow the runaway comes from.
  #
  # Other codes solve this differently and neither derives a bound: hit3d nudges Δt multiplicatively
  # with a 1% growth limiter and a hard `min(DT, 0.01)`, and fluidsim caps at a `deltat_max`
  # parameter (default 0.2) with its zero-velocity branch returning that cap outright. A dimensionless
  # growth limiter would also bound the runaway without asserting anything about units; this route was
  # taken instead because it needs no constant at all — ν and L are already the run's own.
  #
  # MAX_DT — the caller's own ceiling, in their own units. `Inf` by default: nothing is imposed that
  # the run's parameters do not already imply.
  advective = speed > 0 ? sim.cfl * Δx / speed : sim.cfl * Δx
  conditions = sim.generator.conditions
  diffusivity = sim.state.scalar_spectral === nothing ? conditions.viscosity :
                max(conditions.viscosity, scalar_diffusivity(conditions))
  κ_min = 2π / Float64(sim.domain.grid.domain_size[1])
  resolution = 1 / (diffusivity * κ_min^2)
  return min(_startup_bound(sim, min(advective, resolution, sim.max_dt)), advective, resolution,
             sim.max_dt)
end


# START-UP — the fourth bound, active only under `shortened_first_steps` and only for a particle
# scheme that integrates over more than one sample. Such a scheme of order p starts with the
# lower-order steps ABM(1), ABM(2), …, and the first, of local error (h/τ)³, dominates: τ is the time
# over which the velocity changes along a trajectory — the Kolmogorov time √(ν/ε), the time scale of
# the Lagrangian acceleration. For that error to be no larger than the full scheme's global error
# (Δt/τ)^p at the step Δt the other bounds give, the first step is τ·(Δt/τ)^(p/3).
#
# From there the step may grow by no more than a fixed factor per iteration, back up to Δt. The
# samples the scheme integrates over then sit at unevenly spaced times, and the polynomial through
# unevenly spaced samples magnifies the errors they carry — the more so the higher the order. The
# factors are measured, not derived (2026-11-15, a tracer in a linear straining flow with a known
# trajectory): ×2 reaches the full order through order 5 and no further, ×1.5 through order 7, ×1.25
# at order 8; they cost 2, 6–8 and 17 additional iterations.
#
# ε is measured from the state at the run's first step alone, and every later bound is read off the
# trail's own times, so nothing is stored and a checkpoint taken mid-start-up continues it exactly.
# The first-step rule ignores the error constants, so it holds to an order of magnitude.
_startup_growth(order::Int) = order <= 5 ? 2.0 : order <= 7 ? 1.5 : 1.25

function _startup_bound(sim::Simulation, Δt::Float64)
  (sim.shortened_first_steps && _steps(sim.particle_integration_scheme) > 1) || return Inf
  order = _order_of_accuracy(sim.particle_integration_scheme)
  trail = velocity_at_particles_trail(sim.cache)
  length(trail) > 1 && return _startup_growth(order) * (trail[0].time - trail[-1].time)
  ν = sim.generator.conditions.viscosity
  ε = Float64(_seeded_dissipation(sim.state, sim.domain, ν))
  τ = sqrt(ν / ε)
  # A flow at rest has no dissipation and no time scale: its velocity does not change along a
  # trajectory, so there is nothing for a shorter step to resolve, and the bound is absent.
  return (isfinite(τ) && τ > 0) ? τ * (Δt / τ)^(order / 3) : Inf
end


# A multistep particle scheme divides differences of the samples in its trail by the time between
# them. Each sample carries roundoff of relative size ϵ, and a step shorter than the last by a factor
# r magnifies it to ϵ / r, without bound and without an error: one step of 2e-16 threw Float32
# tracers thousands of box sides away. At r = √ϵ half of the digits are left (decision 136). The
# first step has none before it to be compared with.
function _check_step_ratio(trail, Δt::Float64)
  length(trail) > 1 || return nothing
  previous = trail[0].time - trail[-1].time
  smallest = sqrt(Float64(eps(eltype(trail[0].value)))) * previous
  Δt >= smallest ||
    throw(ArgumentError("the timestep $Δt is too short after the last one, $previous: the particle " *
                        "scheme divides differences of the sampled velocity by the time between the " *
                        "samples, and below $smallest their roundoff would spoil the trajectories"))
  return nothing
end


"""
    advance!(sim; dt = nothing)

Advance `sim` by one iteration in place: the timestep choice, the step, the closing
[`deposit!`](@ref GBGHomogeneousTurbulence.Propagator.deposit!) that makes the cache readable, the
tracer advance — after rebuilding the
[`ParticleTraversal`](@ref GBGHomogeneousTurbulence.Particles.ParticleTraversal) from the
start-of-step positions under `traversal_mode = :automatic` — closed by its own deposit, and the
clock's advance.

# Arguments
- `sim` — the [`Simulation`](@ref) to advance.
- `dt = nothing` — a fixed step, or `nothing` for the adaptive one: the smallest of the
  `Simulation` docstring's bounds and, under `shortened_first_steps`, that setting's. An `ArgumentError`
  refuses a step not positive and finite, too small to move the clock or, with a multistep scheme,
  below `sqrt(eps(element_type))` of the last or fixed under that setting.

Tracers and fields left at different times are an `ErrorException`, before anything moves.
A velocity or scalar the step has made non-finite is an error naming the step, after the
closing deposit.

Returns `sim`.
"""
function advance!(sim::Simulation; dt = nothing)
  # A fixed step and the shortened start are two rules for the same steps, and silently honouring
  # one of them would leave the other a setting that did nothing.
  dt === nothing || !sim.shortened_first_steps || _steps(sim.particle_integration_scheme) == 1 ||
    throw(ArgumentError("this run was built with `shortened_first_steps = true`, which chooses " *
                        "the timestep itself while the particle scheme starts, and a fixed `dt` " *
                        "was given: drop `dt`, or build the run without `shortened_first_steps`"))
  Δt = dt === nothing ? cfl_timestep(sim) : Float64(dt)
  # A step must be positive whichever route set it: the particle step already refuses a non-positive
  # one, and the fields would silently no-op on `dt = 0` and integrate backwards on a negative one,
  # so `advance!` checks it for every run. The adaptive route needs it as much as an explicit `dt`:
  # a negative `cfl` yields a negative Δt every step, and the integrating factor and the RK stages
  # are algebraically fine with it, so nothing throws, nothing goes NaN, and the run marches
  # BACKWARDS in time. A zero `cfl` freezes the clock while the step counter keeps climbing, so a
  # loop gated on the step count runs forever accumulating no simulated time.
  (isfinite(Δt) && Δt > 0) ||
    throw(ArgumentError("the timestep must be positive and finite, got $Δt" *
                        (dt === nothing ? " from the adaptive CFL rule (check `cfl`)" : "")))

  # The checked read at the iteration's start. The particle step and its deposit check for
  # themselves that the samples, the positions and the fields belong together, but they run after
  # the field step: a refusal there would leave the fields advanced and the tracers not. Asked here,
  # a run whose last tracer push was never closed, or whose fields were stepped alone, is refused
  # whole, before anything has moved.
  if sim.tracers !== nothing
    trail = trail_between_iterations(sim.cache)
    _steps(sim.particle_integration_scheme) > 1 && _check_step_ratio(trail, Δt)
  end

  # Computed once: the clock takes this number, and the new velocity sample is labelled with it, so
  # the trail's newest time IS the clock's reading, bit for bit. A step too small to move the clock
  # is refused here for the same reason as above: the new sample could not be told from the last.
  t_new, carry = _time_after(sim.clock, Δt)
  t_new > sim.clock.time ||
    throw(ArgumentError("the timestep $Δt is too small to advance the clock, which reads " *
                        "$(sim.clock.time)"))

  step!(sim.field_integration_scheme, sim.state, sim.generator, sim.domain, sim.buffers, sim.cache, Δt)

  # The closing deposit: fill every slot, at the new epoch, from the state the step just produced; the tracer
  # push then integrates over the samples in the cache's trail, interpolating the just-deposited
  # u(tₙ₊₁) at the positions it predicts when its scheme corrects, and the new sample is recorded at the new
  # positions from the same deposited field, completing the iteration's deposits. The push checks for
  # itself that the fields are exactly one step ahead of the positions.
  deposit!(sim.cache, sim.state, sim.domain, sim.buffers)
  if sim.tracers !== nothing
    # The traversal order is rebuilt from the START-of-step positions, before the push: the
    # predictor gather and the closing deposit at the pushed positions both read it, and a step's
    # displacement stays inside the tiles it groups. Under `:manual` the callback owns the cadence.
    traversal = sim.particle_traversal
    (traversal !== nothing && traversal.automatic) && rebuild_traversal!(traversal, sim.domain, sim.tracers)
    advect!(sim.particle_integration_scheme, sim.tracers, sim.domain, sim.cache, Δt; traversal)
    # `advect!` advanced the particles epoch itself (decision 76), so the trail already reads
    # stale; the closing particle deposit adds the sample at the new positions.
    deposit!(sim.cache, sim.tracers, t_new; traversal)
  end
  check_deposits(sim.cache)

  # The blow-up guard belongs to the ADVANCE, and it belongs AFTER the closing deposit. It lived only
  # inside `cfl_timestep`, so a run driven with a hand-fixed `dt` — the documented way to take a fixed
  # step — never reached it at all. Checking on entry is not enough either: the step that first
  # produces a non-finite field deposits it and returns normally, and only the NEXT call would notice.
  # Here the iteration refuses to report success on a state it has just made non-finite.
  isfinite(max_speed(sim.cache)) ||
    error("non-finite velocity at step $(sim.clock.step + 1): the run appears to have blown up")
  # The state is the PAIR (û, φ̂), and the speed reduces the velocity alone. A passive scalar cannot
  # feed back into the velocity, so a scalar that has gone non-finite leaves the guarded quantity
  # perfectly finite and the iteration reports success on a ruined field. This costs one extra
  # reduction and one readback, and only on a run that carries a scalar.
  sim.state.scalar_spectral === nothing ||
    isfinite(scalar_variance(sim.state.scalar_spectral)) ||
    error("non-finite scalar at step $(sim.clock.step + 1): the run appears to have blown up")

  sim.clock.time = t_new
  sim.clock.carry = carry
  sim.clock.step += 1
  return sim
end


# The tolerance is scale-aware: a spectrum produced by another solver's transform, or written through
# a different order of operations, disagrees with its conjugate partner at roundoff, which is not a
# violation; an O(1) inconsistency is. `reality_residual` sweeps only the folded axis's self-mirrored
# planes — O(N²), once, at construction.
function _check_reality(field, name)
  residual = reality_residual(field)
  scale = maximum(abs, field_data(field))
  T = field_scalar_type(field)
  residual <= sqrt(eps(T)) * scale ||
    throw(ArgumentError("Simulation: the given `state`'s $name coefficients are not the spectrum " *
                        "of a real field — the conjugate-symmetry residual is $residual against a " *
                        "field scale of $scale. On the real-to-complex layout the folded axis's zero " *
                        "plane (and its Nyquist plane, for an even grid) stores both members of each " *
                        "conjugate pair, so the coefficients must satisfy f̂(-κ) = conj(f̂(κ)) there; " *
                        "a violation makes every spectral diagnostic disagree with the physical " *
                        "field, and the first step would project it away. Repair with " *
                        "`reality_projection!` — the field library's projector onto the nearest " *
                        "real field's spectrum — or fix the conversion that produced the coefficients."))
  return nothing
end


# The run form of the rebuild verb (the docstring is the generic's, in `Particles`): the callback's
# handle under `traversal_mode = :manual`. A run without an order refuses by name rather than
# silently doing nothing — the caller asked for a cadence the run cannot honour.
function rebuild_traversal!(sim::Simulation)
  sim.particle_traversal === nothing &&
    throw(ArgumentError("this run carries no particle traversal order to rebuild: it was built " *
                        (sim.tracers === nothing ? "without tracers" :
                         "with `traversal_mode = :none`") *
                        ". Build it with `traversal_mode = :manual` to rebuild by hand, or leave " *
                        "the default, which rebuilds every iteration."))
  rebuild_traversal!(sim.particle_traversal, sim.domain, sim.tracers)
  return sim
end


"""
    every_steps(n)

A predicate on a run that is `true` on every `n`-th step — the cadence test a
[`run!`](@ref) callback uses to do something periodically: rebuild the tracer traversal order under
`traversal_mode = :manual`, record a spectrum, write a checkpoint.

The argument `n` is the period in steps, a positive integer; the returned function `fires(sim)` is
`true` when [`current_step(sim)`](@ref GBGHomogeneousTurbulence.SimulationRun.current_step) is a multiple of `n` — including at step `0`, the seeded
state. For a cadence in simulation time use [`every_time`](@ref). The example
passes the callback as a
[`do` block](https://docs.julialang.org/en/v1/manual/functions/#Do-Block-Syntax-for-Function-Arguments).

```julia
rebuild = every_steps(50)
run!(sim) do s
    rebuild(s) && rebuild_traversal!(s)
    current_time(s) < 5.0
end
```
"""
function every_steps(n::Integer)
  n >= 1 || throw(ArgumentError("`every_steps` needs a positive period in steps, got $n"))
  period = Int(n)
  return sim -> current_step(sim) % period == 0
end


"""
    every_time(period)

A predicate on a run that is `true` once each time the run crosses a multiple of `period` in
simulation time — the cadence test a [`run!`](@ref) callback uses to do something at (roughly)
fixed intervals of time under the adaptive step: sample a Lagrangian statistic every so much time,
record a spectrum, rebuild the tracer traversal order under `traversal_mode = :manual`.

The argument `period` is the interval in simulation time, positive. The returned function
`fires(sim)` is `true` at the first instant at or past each multiple
``0, \\Delta T, 2\\Delta T, \\ldots`` of the period ``\\Delta T`` — at the seeded state first, since
it lies on ``0`` — so each firing lands within one step past its multiple, to the clock's
rounding. A step that jumps over two multiples fires once, not twice, and the next firing is at
the next multiple ahead.

The predicate carries its own record of the next multiple to fire on, so it serves one run: make
a fresh one per run. For a cadence in steps use [`every_steps`](@ref). The example passes the
callback as a
[`do` block](https://docs.julialang.org/en/v1/manual/functions/#Do-Block-Syntax-for-Function-Arguments).

```julia
record = every_time(0.25)
run!(sim) do s
    record(s) && push!(spectra, energy_spectrum(s.state.velocity_spectral, s.domain))
    current_time(s) < 5.0
end
```
"""
function every_time(period::Real)
  period > 0 || throw(ArgumentError("`every_time` needs a positive period in simulation time, got $period"))
  return EveryTime(Float64(period), 0.0)
end

# Stateful on purpose: the clock knows only the current time, so "did the run cross a multiple
# since I last fired?" needs a record the predicate keeps itself. `next` counts periods: the smallest
# multiple not yet fired on. After firing it is one past the multiple the clock has reached, so a step
# over several multiples fires once. A Float64 holding a whole number, so no short period overflows it.
mutable struct EveryTime
  period::Float64
  next::Float64
end

function (fires::EveryTime)(sim::Simulation)
  t = current_time(sim)
  # A clock standing on a multiple may read a few ulps under it: its own rounding, that of `dt` and
  # that of the quotient. The allowance is in ulps of the reading, since `advance!` keeps it to those.
  multiple = floor((t + 4eps(t)) / fires.period)
  multiple >= fires.next || return false
  fires.next = multiple + 1
  return true
end


"""
    run!(callback, sim; dt = nothing)
    run!(sim; dt = nothing) do sim … end

Advance `sim` until `callback` returns `false`. A *callback* is a function `run!` calls at fixed
points of its loop: once at the seeded initial state, and after every iteration. It reads the state
and the cached observables, records what it wants, and returns `true` to continue or `false` to
stop, so it is also the run's stopping criterion. Any other return throws an `ArgumentError`. The
second form passes the callback as a
[`do` block](https://docs.julialang.org/en/v1/manual/functions/#Do-Block-Syntax-for-Function-Arguments).

After a `true`, the next iteration runs: the timestep from the cached maximum speed, the step, the
closing deposit, and the tracer advance closed by its own deposit. A run of ``n`` iterations therefore calls the callback
``n + 1`` times, and the last call reads the final state before the stop.

Stopping is the callback's decision on observables, never a run option. A span of simulation
time compares [`current_time`](@ref) against a target; a step budget compares
[`current_step`](@ref); an eddy-turnover budget accumulates ``\\Delta t \\varepsilon/k`` over each timestep ``\\Delta t`` from the
observables it computes; spin-up to stationarity is the packaged [`StationarityCriterion`](@ref).
Whatever the callback needs beyond the cached observables it computes itself, as often as it
chooses, with the exported reductions and recoveries; [`every_steps`](@ref) and
[`every_time`](@ref) decide how often.

# Arguments
- `callback` — a function of the run, called as `callback(sim)`; returns `true` to continue,
  `false` to stop.
- `sim` — the [`Simulation`](@ref) to advance.
- `dt = nothing` — pass a value to force that fixed timestep on every iteration (a code-to-code
  comparison, a convergence study); `nothing` keeps the adaptive step, chosen anew each iteration.

# Examples
```julia
run!(sim) do s
    current_time(s) < 5.0                        # a span of simulation time
end

# record k every iteration; stop at 200 steps
history = Float64[]
run!(sim) do s
    push!(history, kinetic_energy(s.state.velocity_spectral))
    current_step(s) < 200
end

run!(StationarityCriterion(), sim)               # spin up to statistical stationarity
```

Returns `sim`.
"""
function run!(callback, sim::Simulation; dt = nothing)
  while true
    keep = callback(sim)
    keep isa Bool ||
      throw(ArgumentError("the stopping criterion must return a Bool — true to continue the " *
                          "run, false to stop it; it returned a $(typeof(keep))"))
    keep || break
    advance!(sim; dt)
  end
  return sim
end


# Stationarity detector. Warm-up completes when the running dissipation ε(t) — and, for a forced
# scalar, the scalar variance ⟨φ²⟩(t) — stop drifting. ε (equivalently enstrophy) is used rather
# than the kinetic energy k(t), which is clamped flat by constant-energy forcing and under
# fixed-injection forcing overshoots, then wanders slowly about its mean. The small scales settle
# last, so a flat ε is the stricter indicator. Flatness is a two-half-window mean comparison over a
# trailing window in eddy-turnover units. The optional further gate is the velocity-derivative
# skewness S(t) (≈0 for a random-phase field, →−0.5 for a developed cascade): a flat S with
# |S| ≥ skewness_floor marks real turbulence. The transform-heavy skewness is sampled only at the
# storage cadence.
mutable struct StationarityMonitor
  min_turnovers::Float64        # do not test before this (past the start-up overshoot)
  window_turnovers::Float64     # trailing window for the flatness test
  tolerance::Float64                  # relative-drift threshold
  gate_scalar::Bool             # also require ⟨φ²⟩ to be flat
  gate_skewness::Bool               # also require S to have plateaued (and |S| ≥ skewness_floor)
  skewness_floor::Float64           # minimum |S| for a plateau to count as developed turbulence
  sample_gap::Float64           # min turnover spacing between stored samples
  turn::Vector{Float64}
  eps::Vector{Float64}
  phi2::Vector{Float64}
  skew::Vector{Float64}
  converged::Bool
end

StationarityMonitor(; min_turnovers, window_turnovers, tolerance, gate_scalar, gate_skewness, skewness_floor) =
  StationarityMonitor(Float64(min_turnovers), Float64(window_turnovers), Float64(tolerance),
                      gate_scalar, gate_skewness, Float64(skewness_floor), Float64(window_turnovers) / 40,
                      Float64[], Float64[], Float64[], Float64[], false)

# No net drift of the series y(turn) across the trailing window [now−W, now]:
# |mean(2nd half) − mean(1st half)| ≤ tolerance·|mean|. Multiplied out rather than divided, it needs
# no floor in the series' own units, and a series identically zero is flat.
function _is_flat(turn, y, now, W, tolerance)
  mid = now - W / 2
  s1 = 0.0; n1 = 0; s2 = 0.0; n2 = 0
  @inbounds for i in eachindex(turn)
    turn[i] < now - W && continue
    if turn[i] < mid
      s1 += y[i]; n1 += 1
    else
      s2 += y[i]; n2 += 1
    end
  end
  (n1 == 0 || n2 == 0) && return false
  mean_all = (s1 + s2) / (n1 + n2)
  return abs(s2 / n2 - s1 / n1) <= tolerance * abs(mean_all)
end

# Mean of the series `y(turn)` over the trailing window `[now-W, now]`.
function _window_mean(turn, y, now, W)
  s = 0.0; n = 0
  @inbounds for i in eachindex(turn)
    turn[i] < now - W && continue
    s += y[i]; n += 1
  end
  return n == 0 ? 0.0 : s / n
end

# Downsample-store the signals at `elapsed_turn` and report whether warm-up is complete (the testable
# core — takes precomputed signals).
function _push_and_test!(m::StationarityMonitor, elapsed_turn, ε, φ2, S)
  if isempty(m.turn) || elapsed_turn - m.turn[end] ≥ m.sample_gap
    push!(m.turn, elapsed_turn); push!(m.eps, ε); push!(m.phi2, φ2); push!(m.skew, S)
    # The newest sample at or before the window's start stays, however far back it lies: the coverage
    # test below needs one, and the samples may be further apart than `sample_gap` when steps are long.
    while length(m.turn) > 1 && m.turn[2] ≤ elapsed_turn - m.window_turnovers
      popfirst!(m.turn); popfirst!(m.eps); popfirst!(m.phi2); popfirst!(m.skew)
    end
  end
  elapsed_turn ≥ m.min_turnovers || return false
  m.turn[1] ≤ elapsed_turn - m.window_turnovers || return false
  flat_v = _is_flat(m.turn, m.eps, elapsed_turn, m.window_turnovers, m.tolerance)
  flat_s = !m.gate_scalar || _is_flat(m.turn, m.phi2, elapsed_turn, m.window_turnovers, m.tolerance)
  flat_k = !m.gate_skewness ||
           (_is_flat(m.turn, m.skew, elapsed_turn, m.window_turnovers, m.tolerance) &&
            abs(_window_mean(m.turn, m.skew, elapsed_turn, m.window_turnovers)) ≥ m.skewness_floor)
  m.converged = flat_v && flat_s && flat_k
  return m.converged
end

# Compute the signals from `sim` (only when a sample is due — the skewness inverse-transforms a
# NINE-component rank-2 field, and is the only measurement here that does) and test.
function _observe_and_test!(m::StationarityMonitor, sim, elapsed_turn, ε)
  (isempty(m.turn) || elapsed_turn - m.turn[end] ≥ m.sample_gap) || return false
  φ2 = m.gate_scalar ? (sim.state.scalar_spectral === nothing ? NaN : scalar_variance(sim.state.scalar_spectral)) : 0.0
  S = m.gate_skewness ? derivative_skewness(sim.state.velocity_spectral, sim.domain) : 0.0
  return _push_and_test!(m, elapsed_turn, ε, φ2, S)
end

_scalar_forced(sim::Simulation) = sim.state.scalar_spectral !== nothing && !(sim.generator.conditions.scalar_forcing isa NoForcing)


"""
    StationarityCriterion(; gate_scalar = true, gate_skewness = false,
                            min_turnovers = 5, window_turnovers = 4, tolerance = 0.05,
                            skewness_floor = 0.1, max_turnovers = 60)

The packaged spin-up stopping criterion for [`run!`](@ref): it watches the run settle into
statistical stationarity and stops it there — `run!(StationarityCriterion(), sim)` is the detecting
spin-up, and [`warmup!`](@ref) is the one-line shorthand for exactly that call. Use it before measurement on any freshly
seeded forced run. A freely decaying run (`NoForcing()`) has no stationary state to detect — its
``\\varepsilon`` never plateaus — so the criterion can only run to `max_turnovers` and warn; give a
decaying run a fixed-length loop instead, which is a three-line callback (see `run!`).

At each iteration it measures the dissipation ``\\varepsilon`` and the kinetic energy ``k`` and
accumulates the eddy-turnover clock ``\\Delta t \\varepsilon/k`` over the timestep ``\\Delta t``. Once
per sample — one per fortieth of the trailing window of `window_turnovers` turnover times — it banks its signals and tests ``\\varepsilon`` for flatness over that window; it stops the run when
every gate holds, or gives up with a warning at `max_turnovers`. The velocity gate reads
``\\varepsilon``, not ``k``: the small scales settle last, so a flat ``\\varepsilon`` is the strict
indicator. A rescale or a controller holds ``k``, whose flatness would
then certify the forcing; under fixed injection ``k`` overshoots, then wanders slowly, and a drift
test passes only by chance.

# Arguments
- `gate_scalar` — when the run's scalar is forced, also require the scalar variance
  ``\\langle\\varphi^2\\rangle`` to be flat (the scalar settles after the velocity; an unforced
  scalar has no stationary state and is never gated).
- `gate_skewness` — also require the velocity-derivative skewness ``S`` to have plateaued and reached
  ``\\lvert S\\rvert \\ge \\texttt{skewness\\_floor}`` — the "real turbulence yet" signal, exactly as
  strict as its floor (see `skewness_floor` below): a
  random-phase field starts at ``S \\approx 0`` and only a developed cascade reaches
  ``S \\approx -0.5``. It is off by default, and turning it on is the stricter spin-up: the
  ``\\varepsilon`` gate alone can be satisfied by a field whose cascade is not yet developed, so a
  run whose measurement depends on the small scales should set it. The cost is why it is not the
  default — the skewness is the only measurement here that transforms a rank-2 field, nine
  component transforms and a per-call tensor allocation larger than the resident working set (see
  [`derivative_skewness`](@ref GBGHomogeneousTurbulence.Observables.derivative_skewness)). When it
  is on, the skewness is measured once per sample, not every iteration.
- `min_turnovers`, `window_turnovers`, `tolerance` — do not test before `min_turnovers` eddy-turnover
  times (past the start-up overshoot); flatness is a two-half-window mean comparison over the
  trailing `window_turnovers`, relative drift below `tolerance`.
- `skewness_floor` — the minimum ``\\lvert S\\rvert`` for a plateau to count as developed turbulence.
  The default `0.1` is a floor against a random-phase field, which starts at ``S \\approx 0``; it
  is a fifth of the ``\\lvert S\\rvert \\approx 0.5`` of a developed cascade, so clearing it means
  "no longer Gaussian", not "fully developed". Raise it toward `0.4` when the run's statistics
  depend on the cascade being mature.
- `max_turnovers` — the give-up cap: reaching it stops the run with a warning rather than spinning
  forever.

The criterion carries its own state (the sampled signals and the turnover clock), so
build a fresh one per run.

# Fields
The fields are not the keywords: `gate_skewness`, `min_turnovers`, `window_turnovers`, `tolerance` and
`skewness_floor` all live inside `monitor`, which holds the sampled series together with the thresholds
that judge them. Build one through the keyword constructor above.
- `monitor` — the sampled signal series (``\\varepsilon``, the scalar variance, the skewness — not
  ``k``, which this criterion deliberately never gates on), each recorded against the turnover
  clock's readings, and the gate settings and tolerances that test them.
- `max_turnovers` — the give-up cap.
- `gate_scalar` — the requested scalar gate (applied only when the run's scalar is forced).
- `elapsed_turn`, `last_time`, `started` — the turnover clock itself: the accumulated turnovers,
  the instant last read, and whether the clock has started.
"""
mutable struct StationarityCriterion
  const monitor::StationarityMonitor
  const max_turnovers::Float64
  const gate_scalar::Bool
  elapsed_turn::Float64
  last_time::Float64
  started::Bool
end

function StationarityCriterion(; gate_scalar::Bool = true, gate_skewness::Bool = false,
                               min_turnovers::Real = 5, window_turnovers::Real = 4,
                               tolerance::Real = 0.05, skewness_floor::Real = 0.1,
                               max_turnovers::Real = 60)
  monitor = StationarityMonitor(; min_turnovers, window_turnovers, tolerance,
                                gate_scalar, gate_skewness = gate_skewness, skewness_floor)
  return StationarityCriterion(monitor, Float64(max_turnovers), gate_scalar, 0.0, NaN, false)
end

# Display (the convention is stated once, at `SimulationDomain`'s display section). The monitor's
# sample histories grow with the run, so it prints its settings and the count of samples banked,
# never the series; the criterion nests it and adds its own cap and progress.
function Base.show(io::IO, monitor::StationarityMonitor)
  print(io, "StationarityMonitor(min_turnovers ", monitor.min_turnovers, ", window_turnovers ",
        monitor.window_turnovers, ", tolerance ", monitor.tolerance, ", gate_scalar ", monitor.gate_scalar,
        ", gate_skewness ", monitor.gate_skewness, ", skewness_floor ", monitor.skewness_floor,
        ", ", length(monitor.turn), " samples", monitor.converged ? ", converged" : "", ")")
end

function Base.show(io::IO, criterion::StationarityCriterion)
  print(io, "StationarityCriterion(", criterion.monitor, ", max_turnovers ", criterion.max_turnovers)
  print(io, criterion.started ? ", elapsed_turnovers $(criterion.elapsed_turn)" : ", not started", ")")
end

function (criterion::StationarityCriterion)(sim::Simulation)
  if !criterion.started
    # The scalar gate binds only when the run's scalar is forced — resolved at the criterion's first
    # call, where it first sees the run.
    criterion.monitor.gate_scalar = criterion.gate_scalar && _scalar_forced(sim)
    criterion.last_time = current_time(sim)
    criterion.started = true
  end
  # The clock's pair (k, ε) rides ONE fused traversal — one device readback per iteration, not two.
  k, ε = kinetic_energy_and_dissipation(sim.state.velocity_spectral, sim.domain,
                                        sim.generator.conditions.viscosity)
  Δt = current_time(sim) - criterion.last_time
  criterion.last_time = current_time(sim)
  if ε > 0
    criterion.elapsed_turn += Δt * ε / Float64(k)
  else
    # No dissipation means no eddy-turnover clock, and `max_turnovers` is denominated in exactly the
    # units that have stopped advancing — so the give-up cap below could never be reached and the
    # loop would run forever. A run that is not dissipating also cannot reach the developed cascade
    # this criterion tests for, so the honest outcome is to stop and say why.
    @warn "StationarityCriterion: the dissipation rate is not positive (ε = $ε), so the " *
          "eddy-turnover clock cannot advance and stationarity can never be detected — " *
          "stopping. A run with no dissipation has no cascade to become stationary."
    return false
  end
  _observe_and_test!(criterion.monitor, sim, criterion.elapsed_turn, ε) && return false
  if criterion.elapsed_turn ≥ criterion.max_turnovers
    @warn "StationarityCriterion: hit the max_turnovers = $(criterion.max_turnovers) cap without detecting stationarity"
    return false
  end
  return true
end


"""
    warmup!(sim; dt = nothing, kwargs...)

A one-line shorthand, and nothing more: `warmup!(sim; dt, kwargs...)` is exactly

```julia
run!(StationarityCriterion(; kwargs...), sim; dt)
```

— it spins `sim` up to a statistically stationary state before measurement and returns it, by
running `run!`'s loop, which hands the seeded state and then each completed iteration to the
packaged stationarity criterion. For a fixed spin-up budget, write the three-line budget criterion
instead (see [`run!`](@ref)).

# Arguments
- `sim` — the run.
- `dt = nothing` — `run!`'s: a value forces that fixed timestep, `nothing` keeps the adaptive step.
- `kwargs...` — every other keyword, passed through to [`StationarityCriterion`](@ref) untouched
  ([keyword arguments](https://docs.julialang.org/en/v1/manual/functions/#Keyword-Arguments)); its
  docstring is the home for what is detected (the flat dissipation, the scalar-variance and
  derivative-skewness gates, the give-up cap) and for every option.

# Examples
```julia
warmup!(sim)                         # detect stationarity on the ε-plateau gate
# also require a developed cascade (stricter, and costlier)
warmup!(sim; gate_skewness = true)
```

Returns `sim`.
"""
warmup!(sim::Simulation; dt = nothing, kwargs...) =
  run!(StationarityCriterion(; kwargs...), sim; dt)




# ————————————————————————————————————————————————————————————————————————————————————————————————
# HDF5 persistence. The bare generics live here so the docstrings and the docs build work without
# HDF5 in the environment; the methods live in the `GBGHomogeneousTurbulenceHDF5Ext` weak-dependency
# extension, loaded automatically alongside the HDF5 package (the arrangement the field library's
# persistence pairs established).

export write_simulation, read_simulation


"""
    write_simulation(parent::HDF5.H5DataStore, name::AbstractString, sim::Simulation)

Checkpoint the run: write everything needed to restore `sim` (a [`Simulation`](@ref)) as one
self-describing HDF5 group — the domain's parameters, the state in spectral representation, the
tracer set, both forcing strategies, the viscosity and the Schmidt number, the earlier samples of
the velocity at the particles, the scheme and timestep settings,
and the clock. Nothing derivable is stored: the physical-representation observables, the current
velocity sample, and every per-step buffer and transform plan are recomputed on read. A stochastic
forcing's evolving state is part of the run's state and is stored with it, so continuation is exact
for every forcing.

Available once the `HDF5` package is loaded; opening and closing the file is the caller's job,
and `parent[name] = sim` is equivalent sugar.

# Arguments
- `parent` — the open HDF5 file or group to write under.
- `name` — the created group's name.
- `sim` — the run to checkpoint.

Returns the created group. Restore with [`read_simulation`](@ref).
"""
function write_simulation end


"""
    read_simulation(parent::HDF5.H5DataStore, name::AbstractString;
                    array_family = Array, traversal_mode = :automatic) -> Simulation

Restore a run from the group [`write_simulation`](@ref) wrote. The [`Simulation`](@ref) is rebuilt
through its own constructor from the recorded parameters, adopting the stored state rather than
seeding one; the positions, the deposited observables, the
[trail](@ref GBGHomogeneousTurbulence.Cache.velocity_at_particles_trail) of the velocity at the
particles and the clock follow. The
next [`advance!`](@ref) continues the run, a stochastic forcing's realization included.

A group not written by `write_simulation`, written by a newer schema version, or written with
tracers before package version 0.3 (it lacks the samples' times), is refused with an
`ArgumentError`. Available once the `HDF5` package is loaded.

# Arguments
- `parent` — the open HDF5 file or group holding the checkpoint group.
- `name` — the group's name.
- `array_family = Array` — the storage backend the restored run lives on; the reader names it, so a
  checkpoint written on one backend loads on any other.
- `traversal_mode = :automatic` — the traversal mode of the restored run's
  [`ParticleTracking`](@ref). The order is a derived accelerator, not state: nothing of it is
  stored, and the restored run rebuilds it from the restored positions under whatever mode the
  reader names. A mode other than the default given for a file without tracers is refused by name.
"""
function read_simulation end


end # module SimulationRun
