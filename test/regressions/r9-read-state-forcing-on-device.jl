# `read_state` returned a `StochasticOU` forcing's process on the CPU whatever backend the domain
# lives on, though its docstring puts the whole state on the domain's. On a GPU the run could not be
# continued from the state read: `Simulation` refused it, blaming the forcing, band or precision.
# Found by the source audits of 2026-12-25. A run built from the state read now continues bitwise,
# and a forcing state that does live on another backend is refused with that as the reason.
#
# The oracle is the uninterrupted run. A GPU is hardware: with no functional backend the GPU half is
# recorded as a visible skip, never a pass.
using Test, GBGHomogeneousTurbulence, HDF5, Random
using GBGPeriodicFields: field_data

# Resolved at include time: a backend loaded inside a function is invisible to its world age.
const DEVICE_ARRAY = let found = nothing
  for (mod, arr) in (("CUDA", :CuArray), ("AMDGPU", :ROCArray))
    id = Base.identify_package(mod)
    id === nothing && continue
    m = try Base.require(id) catch; nothing end
    m === nothing && continue
    ok = try Base.invokelatest(getproperty(m, :functional)) catch; false end
    if ok
      found = getproperty(m, arr)
      break
    end
  end
  found
end

make_domain(array_family) =
  FixedDomain(; grid_points_per_axis = 16, side_length = 2π, element_type = Float64,
              array_family, dealiasing = TwoThirds())

# The forcings are built once and shared by the two runs, as `read_forcing` would rebuild them.
velocity_forcing(domain) = StochasticOU(domain; forcing_variance = 1.0, correlation_time = 0.5, seed = 2)
scalar_forcing(domain) = StochasticOU(domain; forcing_variance = 0.5, correlation_time = 0.5, seed = 3)

make_run(domain; state = nothing) =
  Simulation(domain; viscosity = 0.05, state, rng = MersenneTwister(4),
             velocity_forcing = velocity_forcing(domain),
             scalar = PassiveScalar(forcing = scalar_forcing(domain)))

function written_and_read(state, domain)
  path = tempname() * ".h5"
  h5open(io -> write_state(io, "s", state), path, "w")
  back = h5open(io -> read_state(io, "s", domain), path, "r")
  rm(path)
  return back
end

host(field) = Array(field_data(field))

function continues_bitwise(array_family)
  domain = make_domain(array_family)
  uninterrupted = make_run(domain)
  for _ in 1:3
    advance!(uninterrupted; dt = 0.01)
  end
  continued = make_run(domain; state = written_and_read(uninterrupted.state, domain))
  for _ in 1:3
    advance!(uninterrupted; dt = 0.01)
    advance!(continued; dt = 0.01)
  end
  a, b = uninterrupted.state, continued.state
  return host(a.velocity_spectral) == host(b.velocity_spectral) &&
         host(a.scalar_spectral) == host(b.scalar_spectral) &&
         host(a.velocity_forcing_state.process) == host(b.velocity_forcing_state.process) &&
         host(a.scalar_forcing_state.process) == host(b.scalar_forcing_state.process)
end

@testset "a run built from a state read back continues bitwise, its forcing included" begin
  @test continues_bitwise(Array)
  DEVICE_ARRAY === nothing ? (@test_skip "no functional GPU") : @test continues_bitwise(DEVICE_ARRAY)
end

@testset "a forcing state on another backend is refused for that reason" begin
  if DEVICE_ARRAY === nothing
    @test_skip "no functional GPU"
  else
    on_host, on_device = make_run(make_domain(Array)).state, make_domain(DEVICE_ARRAY)
    fields = make_run(on_device).state
    for (velocity, scalar, name) in
        ((on_host.velocity_forcing_state, fields.scalar_forcing_state, "velocity_forcing"),
         (fields.velocity_forcing_state, on_host.scalar_forcing_state, "scalar_forcing"))
      state = ResolvedFields(fields.velocity_spectral, fields.scalar_spectral, velocity, scalar)
      refusal = try make_run(on_device; state); nothing catch e; e end
      @test refusal isa ArgumentError
      @test occursin(name, refusal.msg) && occursin("storage backend", refusal.msg)
    end
  end
end
