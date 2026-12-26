# A run assembled by hand could be written whole — state, tracers and the trail of the velocity at
# them — but not continued from it: `ObservablesCache` took no trail, so the restarted particle
# scheme began again on its lower-order first steps, and the trajectories left those of the
# uninterrupted run. Found by the source audits of 2026-12-25. The cache now takes the trail through
# its `velocity_at_particles_trail` keyword, and the continuation is bitwise.
#
# The oracle is the uninterrupted run. A GPU is hardware: with no functional backend the GPU half is
# recorded as a visible skip, never a pass.
using Test, GBGHomogeneousTurbulence, HDF5, Random
using GBGPeriodicFields: field_data, point_positions, point_values, LalescuSpline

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

const DT = 0.01
const FIELD_SCHEME = IFLowStorageRK3()

make_domain(array_family, T = Float64) =
  FixedDomain(; grid_points_per_axis = 16, side_length = 2π, element_type = T, array_family,
              dealiasing = TwoThirds())

make_tracers(domain; number_of_particles = 20) =
  Tracers(domain; number_of_particles, interpolation_scheme = LalescuSpline(6), rng = Xoshiro(2))

make_state(domain) =
  Simulation(domain; viscosity = 0.02, velocity_forcing = NoForcing(), rng = Xoshiro(1)).state

conditions() = FlowConditions(viscosity = 0.02, schmidt = 1.0, velocity_forcing = NoForcing(),
                              scalar_forcing = NoForcing())

# The loop a caller writes: fields, deposit, tracers, deposit.
function iterate!(state, tracers, cache, domain, scheme, t, steps)
  generator, buffers = ResolvedGenerator(domain, conditions()), allocate_buffers(FIELD_SCHEME, domain)
  for _ in 1:steps
    step!(FIELD_SCHEME, state, generator, domain, buffers, cache, DT)
    deposit!(cache, state, domain, buffers)
    advect!(scheme, tracers, domain, cache, DT)
    t += DT
    deposit!(cache, tracers, t)
  end
  return t
end

function started(domain, scheme)
  state, tracers = make_state(domain), make_tracers(domain)
  cache = ObservablesCache(domain; tracers, particle_integration_scheme = scheme)
  deposit!(cache, state, domain, allocate_buffers(FIELD_SCHEME, domain))
  deposit!(cache, tracers, 0.0)
  return state, tracers, cache
end

samples(cache) = [(sample.time, Array(point_values(sample.value))) for sample in velocity_at_particles_trail(cache)]
host(tracers) = Array(point_positions(tracers.positions))

# The uninterrupted run against the one written after `before` steps and continued from the file.
# With `before` below the scheme's own number of samples, the restart falls inside its first steps.
function compare(domain, scheme, before)
  state, tracers, cache = started(domain, scheme)
  t = iterate!(state, tracers, cache, domain, scheme, 0.0, before)
  path = tempname() * ".h5"
  h5open(path, "w") do io
    write_state(io, "state", state)
    write_tracers(io, "tracers", tracers)
    write_trail(io, "trail", velocity_at_particles_trail(cache))
  end
  iterate!(state, tracers, cache, domain, scheme, t, 4)

  state′, tracers′, trail = h5open(path, "r") do io
    tracers′ = read_tracers(io, "tracers", domain)
    read_state(io, "state", domain), tracers′, read_trail(io, "trail", tracers′)
  end
  cache′ = ObservablesCache(domain; tracers = tracers′, particle_integration_scheme = scheme,
                            velocity_at_particles_trail = trail)
  deposit!(cache′, state′, domain, allocate_buffers(FIELD_SCHEME, domain))
  @test trail[0].time == t
  iterate!(state′, tracers′, cache′, domain, scheme, trail[0].time, 4)

  @test Array(field_data(state′.velocity_spectral)) == Array(field_data(state.velocity_spectral))
  @test host(tracers′) == host(tracers)
  @test samples(cache′) == samples(cache)

  # The control: the same restart without the trail starts the scheme again, and must come out
  # different, or the equalities above would hold whatever the keyword did.
  if before == 5 && !(scheme isa Heun)
    state″, tracers″ = h5open(io -> (read_state(io, "state", domain), read_tracers(io, "tracers", domain)), path, "r")
    cache″ = ObservablesCache(domain; tracers = tracers″, particle_integration_scheme = scheme)
    deposit!(cache″, state″, domain, allocate_buffers(FIELD_SCHEME, domain))
    deposit!(cache″, tracers″, t)
    iterate!(state″, tracers″, cache″, domain, scheme, t, 4)
    @test host(tracers″) != host(tracers)
  end
  rm(path)
end

@testset "a run assembled by hand continues bitwise from its written trail" begin
  for scheme in (Heun(), ABM(2), AB(3)), before in (1, 5)
    compare(make_domain(Array), scheme, before)
  end
  if DEVICE_ARRAY === nothing
    @test_skip "no functional GPU"
  else
    for (scheme, T) in ((ABM(2), Float64), (AB(3), Float32))
      compare(make_domain(DEVICE_ARRAY, T), scheme, 5)
    end
  end
end

@testset "the samples are copied, the newest being the current one" begin
  domain, scheme = make_domain(Array), ABM(2)      # three samples
  state, tracers, cache = started(domain, scheme)
  t = iterate!(state, tracers, cache, domain, scheme, 0.0, 4)
  trail, kept = velocity_at_particles_trail(cache), samples(cache)
  from(trail; scheme = scheme) =
    ObservablesCache(domain; tracers, particle_integration_scheme = scheme, velocity_at_particles_trail = trail)

  taken = from(trail)                                       # a live run's own trail serves too
  @test samples(taken) == kept
  @test length(kept) == 3
  # A scheme that works from fewer samples takes the newest; one that works from more, all of them.
  @test samples(from(trail; scheme = AB(2))) == kept[end-1:end]
  @test samples(from(trail; scheme = AB(4))) == kept
  # The newest sample is already there, so a second one at these positions is refused.
  deposit!(taken, state, domain, allocate_buffers(FIELD_SCHEME, domain))
  @test_throws ArgumentError deposit!(taken, tracers, t)
  @test_throws "already sampled at these positions" deposit!(taken, tracers, t + DT)
  # The two runs share no storage: advancing one leaves the other's samples alone.
  iterate!(state, tracers, taken, domain, scheme, t, 2)
  @test samples(cache) == kept
end

@testset "a trail that cannot be continued is refused" begin
  domain, scheme = make_domain(Array), ABM(2)
  _, tracers, cache = started(domain, scheme)
  trail = velocity_at_particles_trail(cache)
  build(tracers, trail; domain = domain) =
    ObservablesCache(domain; tracers, particle_integration_scheme = scheme, velocity_at_particles_trail = trail)
  @test_throws "holds no sample" build(tracers, ParticleTrail(new_vector_point_values, tracers, 2))
  @test_throws "do not fit" build(make_tracers(domain; number_of_particles = 3), trail)
  scalar_trail = ParticleTrail(new_scalar_point_values, tracers, 2)
  push!(value -> (point_values(value) .= 0), scalar_trail, 0.0)
  @test_throws "do not fit" build(tracers, scalar_trail)
  single = make_domain(Array, Float32)
  @test_throws "do not fit" build(make_tracers(single), trail; domain = single)
  @test_throws "without `tracers`" ObservablesCache(domain; velocity_at_particles_trail = trail)
end
