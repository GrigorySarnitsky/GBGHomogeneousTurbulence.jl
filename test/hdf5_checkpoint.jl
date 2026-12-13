# The HDF5 checkpoint slice (decision 75): each writer/reader pair round-trips its object through
# one self-describing group, and a restored run continues bitwise where the checkpointed one left
# off. The leaves are the field library's own persistence (write_field / write_points /
# write_scheme); nothing derivable is stored, so the reads below also exercise the re-deposit and
# the restore of the trail of the velocity at the particles.
using Test, Random, HDF5
using GBGHomogeneousTurbulence
using GBGPeriodicFields: CatmullRom, LalescuSpline, PointSet, point_positions, point_values,
                         field_data, npoints


make_domain(; T = Float64, dealiasing = TwoThirds()) =
  FixedDomain(; grid_points_per_axis = 8, side_length = 2π, element_type = T,
              array_family = Array, dealiasing)


@testset "write_domain / read_domain round-trip the defining parameters" begin
  path = tempname() * ".h5"
  for dealiasing in (TwoThirds(), HouLi(order = 20, strength = 0.5),
                    HouLi(order = 20, strength = 0.5, materialized = true), PhaseShift())
    domain = make_domain(; T = Float32, dealiasing)
    h5open(io -> (io["d"] = domain), path, "w")
    back = h5open(io -> read_domain(io, "d"), path, "r")
    @test back.grid.grid_size == domain.grid.grid_size
    @test back.grid.domain_size == domain.grid.domain_size
    @test back.dealiasing === dealiasing
    @test eltype(field_data(new_scalar_field_physical(back))) == Float32
  end
  # A dataset, a missing name, and a foreign group are each refused with a named error.
  h5open(path, "w") do io
    io["plain"] = [1.0, 2.0]
    create_group(io, "foreign")
  end
  h5open(path, "r") do io
    @test_throws ArgumentError read_domain(io, "absent")
    @test_throws ArgumentError read_domain(io, "plain")
    @test_throws ArgumentError read_domain(io, "foreign")
  end
end


@testset "write_state / read_state are bitwise, and refuse a mismatched domain" begin
  path = tempname() * ".h5"
  domain = make_domain()
  state = GBGHomogeneousTurbulence.State.ResolvedFields(domain; scalar = true)
  rng = MersenneTwister(3)
  copyto!(field_data(state.velocity_spectral),
          randn(rng, ComplexF64, size(field_data(state.velocity_spectral))))
  copyto!(field_data(state.scalar_spectral),
          randn(rng, ComplexF64, size(field_data(state.scalar_spectral))))
  h5open(io -> write_state(io, "s", state), path, "w")
  back = h5open(io -> read_state(io, "s", domain), path, "r")
  @test field_data(back.velocity_spectral) == field_data(state.velocity_spectral)
  @test field_data(back.scalar_spectral) == field_data(state.scalar_spectral)
  bigger = FixedDomain(grid_points_per_axis = 16, side_length = 2π, element_type = Float64,
                       array_family = Array, dealiasing = TwoThirds())
  h5open(path, "r") do io
    @test_throws ArgumentError read_state(io, "s", bigger)
  end
end


@testset "write_tracers / read_tracers keep positions, scheme, and the unwrapped record" begin
  path = tempname() * ".h5"
  domain = make_domain()
  tracers = Tracers(domain; number_of_particles = 5, interpolation_scheme = LalescuSpline(6; smoothness = 1),
                    unwrapped = true, rng = MersenneTwister(4))
  h5open(io -> (io["t"] = tracers), path, "w")
  back = h5open(io -> read_tracers(io, "t", domain), path, "r")
  @test point_positions(back.positions) == point_positions(tracers.positions)
  @test back.interpolation_scheme === tracers.interpolation_scheme
  @test point_positions(unwrapped_positions(back)) ==
        point_positions(unwrapped_positions(tracers))
  # An untracked set stays untracked through the round trip.
  plain = Tracers(domain; number_of_particles = 3, interpolation_scheme = CatmullRom)
  h5open(io -> write_tracers(io, "p", plain), path, "w")
  back2 = h5open(io -> read_tracers(io, "p", domain), path, "r")
  @test_throws ArgumentError unwrapped_positions(back2)
end


@testset "write_forcing / read_forcing rebuild each strategy from its parameters" begin
  path = tempname() * ".h5"
  domain = make_domain()
  built = (NoForcing(),
           GBGHomogeneousTurbulence.Forcing.Linear(domain; rate = 0.3, lowest_shell = 2,
                                                 highest_shell = 3),
           ConstantPower(domain; injection_rate = 0.1),
           VarianceRescaling(domain; target = 0.5, over = :band),
           VarianceController(domain; target = 1.2, gain = 2.0),
           VarianceController(domain; target = 1.2, highest_shell = Inf),   # every mode, stored as Inf
           StochasticOU(domain; forcing_variance = 1.0, correlation_time = 0.3))
  h5open(path, "w") do io
    for (i, f) in enumerate(built)
      io["f$i"] = f
    end
    # A deferred (operator-free) form is a constructor, not a built strategy.
    @test_throws ArgumentError write_forcing(io, "deferred",
                                             ConstantPower(injection_rate = 0.1))
  end
  h5open(path, "r") do io
    for (i, f) in enumerate(built)
      back = read_forcing(io, "f$i", domain)
      @test nameof(typeof(back)) == nameof(typeof(f))
      for p in (:rate, :injection_rate, :target, :gain, :turnover_time, :turnover_time_derived,
                :over, :variance, :correlation_time, :lowest_shell, :highest_shell)
        hasproperty(f, p) && @test getproperty(back, p) == getproperty(f, p)
      end
    end
  end
end


@testset "a restored run continues the checkpointed one bitwise" begin
  path = tempname() * ".h5"
  # A multistep tracer scheme past its bootstrap, a scalar, and the unwrapped record: the
  # configuration where every stored piece — state, positions, unwrapped record, and the earlier
  # samples of the velocity at the particles — is load-bearing for the continuation below.
  sim = Simulation(grid_points_per_axis = 16, viscosity = 0.05, scalar = PassiveScalar(),
                   particles = ParticleTracking(number_of_particles = 6,
                                                unwrapped = true, particle_integration_scheme = AB(2)),
                   rng = MersenneTwister(7))
  for _ in 1:4
    advance!(sim; dt = 0.01)
  end
  h5open(io -> (io["run"] = sim), path, "w")
  sim2 = h5open(io -> read_simulation(io, "run"), path, "r")

  @test current_time(sim2) == current_time(sim)
  @test current_step(sim2) == current_step(sim)
  @test field_data(sim2.state.velocity_spectral) == field_data(sim.state.velocity_spectral)
  @test field_data(sim2.state.scalar_spectral) == field_data(sim.state.scalar_spectral)
  @test point_positions(sim2.tracers.positions) == point_positions(sim.tracers.positions)
  @test point_positions(unwrapped_positions(sim2.tracers)) ==
        point_positions(unwrapped_positions(sim.tracers))
  # The trail: the same samples at the same times. The earlier ones were stored; the newest was
  # measured again at the restored positions, and carries the restored clock.
  trail, trail2 = velocity_at_particles_trail(sim.cache), velocity_at_particles_trail(sim2.cache)
  @test length(trail2) == length(trail) == 2
  @test [sample.time for sample in trail2] == [sample.time for sample in trail]
  @test trail2[0].time === current_time(sim2) === current_time(sim)
  for (stored, original) in zip(trail2, trail)
    @test point_values(stored.value) == point_values(original.value)
  end
  h5open(path, "r") do io
    @test length(read(attributes(io["run/velocity_at_particles_trail"])["times"])) == 1   # the newest is not stored
  end
  # The re-deposited observables equal the originals: nothing derivable was stored, so this pins
  # the restore's recomputation, not a copy.
  @test field_data(velocity_physical(sim2.cache)) == field_data(velocity_physical(sim.cache))

  # Continuation: 4 + 3 steps in one run equals 4 steps, a checkpoint, and 3 more — bitwise, the
  # default deterministic forcing making the comparison exact.
  for _ in 1:3
    advance!(sim; dt = 0.01)
    advance!(sim2; dt = 0.01)
  end
  @test field_data(sim2.state.velocity_spectral) == field_data(sim.state.velocity_spectral)
  @test field_data(sim2.state.scalar_spectral) == field_data(sim.state.scalar_spectral)
  @test point_positions(sim2.tracers.positions) == point_positions(sim.tracers.positions)
  @test point_positions(unwrapped_positions(sim2.tracers)) ==
        point_positions(unwrapped_positions(sim.tracers))

  # The traversal order is derived, not state (decision 86): nothing of it is stored, the restored
  # run rebuilds it under the reader's setting, and the continuation is bitwise under any of them.
  h5open(path, "r") do io
    @test !haskey(io["run"], "particle_traversal")
    @test !haskey(attributes(io["run"]), "traversal_mode")
  end
  @test sim2.particle_traversal isa ParticleTraversal && sim2.particle_traversal.automatic
  manual = h5open(io -> read_simulation(io, "run"; traversal_mode = :manual), path, "r")
  off = h5open(io -> read_simulation(io, "run"; traversal_mode = :none), path, "r")
  @test !manual.particle_traversal.automatic
  @test off.particle_traversal === nothing
  for _ in 1:3
    advance!(manual; dt = 0.01)
    advance!(off; dt = 0.01)
  end
  @test point_positions(manual.tracers.positions) == point_positions(sim.tracers.positions)
  @test point_positions(off.tracers.positions) == point_positions(sim.tracers.positions)
end


@testset "a tracer-free, scalar-free run checkpoints and continues too" begin
  path = tempname() * ".h5"
  sim = Simulation(grid_points_per_axis = 8, viscosity = 0.05, rng = MersenneTwister(9),
                   velocity_forcing = ConstantPower(injection_rate = 0.1))
  advance!(sim; dt = 0.01)
  h5open(io -> write_simulation(io, "run", sim), path, "w")
  sim2 = h5open(io -> read_simulation(io, "run"), path, "r")
  @test sim2.tracers === nothing
  @test sim2.state.scalar_spectral === nothing
  advance!(sim; dt = 0.01)
  advance!(sim2; dt = 0.01)
  @test field_data(sim2.state.velocity_spectral) == field_data(sim.state.velocity_spectral)
end


# Decision 80: the third field scheme round-trips by tag like the other two, and the restored run
# continues bitwise — the checkpoint contract is scheme-blind, so a new scheme must not silently
# restore as the default.
@testset "an IFSSPRK3 run checkpoints, restores its scheme, and continues bitwise" begin
  path = tempname() * ".h5"
  sim = Simulation(grid_points_per_axis = 8, viscosity = 0.05, rng = MersenneTwister(11),
                   field_integration_scheme = IFSSPRK3(),
                   velocity_forcing = ConstantPower(injection_rate = 0.1))
  advance!(sim; dt = 0.01)
  h5open(io -> write_simulation(io, "run", sim), path, "w")
  sim2 = h5open(io -> read_simulation(io, "run"), path, "r")
  @test sim2.field_integration_scheme isa IFSSPRK3
  advance!(sim; dt = 0.01)
  advance!(sim2; dt = 0.01)
  @test field_data(sim2.state.velocity_spectral) == field_data(sim.state.velocity_spectral)
  rm(path)
end


# Bitwise only under a one-step scheme: a multistep scheme's samples are its trail, which adoption does
# not carry, so the adopting run repeats the scheme's start. A full checkpoint carries it (above).
@testset "an adopted state and tracer set continue a one-step run bitwise (decision 83)" begin
  path = tempname() * ".h5"
  sim = Simulation(grid_points_per_axis = 16, viscosity = 0.05, scalar = PassiveScalar(),
                   particles = ParticleTracking(number_of_particles = 5, particle_integration_scheme = Heun()),
                   rng = MersenneTwister(21))
  for _ in 1:3
    advance!(sim; dt = 0.01)
  end
  h5open(path, "w") do io
    io["s"] = sim.state
    io["t"] = sim.tracers
  end
  st = h5open(io -> read_state(io, "s", sim.domain), path, "r")
  tr = h5open(io -> read_tracers(io, "t", sim.domain), path, "r")
  # Same physics settings, the evolved state and positions ADOPTED: from here the two runs are the
  # same discrete system, so three more steps must agree bitwise (deterministic default forcing).
  sim2 = Simulation(sim.domain; viscosity = 0.05, scalar = PassiveScalar(), state = st,
                    particles = ParticleTracking(tr; particle_integration_scheme = Heun()))
  for _ in 1:3
    advance!(sim; dt = 0.01)
    advance!(sim2; dt = 0.01)
  end
  @test field_data(sim2.state.velocity_spectral) == field_data(sim.state.velocity_spectral)
  @test field_data(sim2.state.scalar_spectral) == field_data(sim.state.scalar_spectral)
  @test point_positions(sim2.tracers.positions) == point_positions(sim.tracers.positions)
  rm(path)
end


@testset "the injection door refuses conflicting or mismatched settings by name" begin
  domain = make_domain()
  st = ResolvedFields(domain)
  st_scalar = ResolvedFields(domain; scalar = true)
  tr = Tracers(domain; number_of_particles = 3, interpolation_scheme = CatmullRom,
               rng = MersenneTwister(5))
  # A `scalar` setting disagreeing with the adopted state's contents:
  @test_throws ArgumentError Simulation(domain; viscosity = 0.05, state = st, scalar = PassiveScalar())
  @test_throws ArgumentError Simulation(domain; viscosity = 0.05, state = st_scalar)
  # An adopted set's interpolation scheme and unwrapped record are its own: `ParticleTracking`'s
  # adoption form has no keyword for either, and the old `tracers` door is gone.
  @test_throws MethodError ParticleTracking(tr; interpolation_scheme = CatmullRom)
  @test_throws MethodError ParticleTracking(tr; unwrapped = true)
  @test_throws MethodError Simulation(domain; viscosity = 0.05, tracers = tr)
  # A state from a different grid is refused before anything is built from it.
  bigger = FixedDomain(; grid_points_per_axis = 16, side_length = 2π, element_type = Float64,
                       array_family = Array, dealiasing = TwoThirds())
  @test_throws ArgumentError Simulation(bigger; viscosity = 0.05, state = st)
  # Derived ν + an adopted state whose energy is not the calibration's: warned, not silent.
  seeded = Simulation(domain; viscosity = 0.05, rng = MersenneTwister(6))   # k = 1.5 by default
  @test_logs (:warn, r"adopted `state` holds k") match_mode = :any Simulation(
    domain; state = seeded.state, kinetic_energy = 15.0)
end


@testset "an IFLowStorageRK4 run checkpoints, restores its scheme, and continues bitwise" begin
  path = tempname() * ".h5"
  sim = Simulation(grid_points_per_axis = 16, viscosity = 0.05,
                   field_integration_scheme = IFLowStorageRK4(),
                   rng = MersenneTwister(61))
  for _ in 1:3
    advance!(sim; dt = 0.01)
  end
  h5open(io -> (io["run"] = sim), path, "w")
  sim2 = h5open(io -> read_simulation(io, "run"), path, "r")
  @test sim2.field_integration_scheme isa IFLowStorageRK4
  for _ in 1:3
    advance!(sim; dt = 0.01)
    advance!(sim2; dt = 0.01)
  end
  @test field_data(sim2.state.velocity_spectral) == field_data(sim.state.velocity_spectral)
  rm(path)
end


@testset "a stochastically forced run continues the same realization bitwise (decision 90)" begin
  path = tempname() * ".h5"
  build() = Simulation(make_domain(); viscosity = 0.05,
                       scalar = PassiveScalar(forcing = StochasticOU(forcing_variance = 0.5, correlation_time_in_box_units = 0.3, seed = 2)),
                       rng = MersenneTwister(4),
                       velocity_forcing = StochasticOU(forcing_variance = 1.0, correlation_time_in_box_units = 0.3, seed = 2))
  uninterrupted = build()
  checkpointed = build()
  for _ in 1:4
    advance!(uninterrupted); advance!(checkpointed)
  end
  h5open(io -> write_simulation(io, "run", checkpointed), path, "w")
  restored = h5open(io -> read_simulation(io, "run"), path, "r")
  for _ in 1:3
    advance!(uninterrupted); advance!(restored)
  end
  @test field_data(restored.state.velocity_spectral) == field_data(uninterrupted.state.velocity_spectral)
  @test field_data(restored.state.scalar_spectral) == field_data(uninterrupted.state.scalar_spectral)
  @test field_data(restored.state.velocity_forcing_state.process) ==
        field_data(uninterrupted.state.velocity_forcing_state.process)
  @test restored.state.scalar_forcing_state.draws == uninterrupted.state.scalar_forcing_state.draws == 8

  # write_state / read_state carry the forcing states too, and adopting the read record continues.
  h5open(io -> write_state(io, "state", checkpointed.state), path, "w")
  record = h5open(io -> read_state(io, "state", checkpointed.domain), path, "r")
  @test field_data(record.velocity_forcing_state.process) ==
        field_data(checkpointed.state.velocity_forcing_state.process)
  @test record.velocity_forcing_state.draws == checkpointed.state.velocity_forcing_state.draws

  # A file written before forcing states were stored has no such group; it still restores, with the
  # forcing started afresh — what that file restored to when it was written.
  h5open(path, "w") do io
    write_simulation(io, "run", checkpointed)
    delete_object(io["run"]["state"], "velocity_forcing_state")
    delete_object(io["run"]["state"], "scalar_forcing_state")
  end
  old = h5open(io -> read_simulation(io, "run"), path, "r")
  @test old.state.velocity_forcing_state.draws == 1
  @test field_data(old.state.velocity_spectral) == field_data(checkpointed.state.velocity_spectral)
  rm(path)

  # A file of schema 2 kept the forcing states in groups of another name; its forcing continues.
  h5open(path, "w") do io
    write_simulation(io, "run", checkpointed)
    HDF5.move_link(io["run"]["state"], "velocity_forcing_state", io["run"]["state"], "modeled_velocity_forcing")
    HDF5.move_link(io["run"]["state"], "scalar_forcing_state", io["run"]["state"], "modeled_scalar_forcing")
  end
  earlier = h5open(io -> read_simulation(io, "run"), path, "r")
  @test earlier.state.velocity_forcing_state.draws == checkpointed.state.velocity_forcing_state.draws
  @test field_data(earlier.state.velocity_forcing_state.process) ==
        field_data(checkpointed.state.velocity_forcing_state.process)
  @test earlier.state.scalar_forcing_state.draws == checkpointed.state.scalar_forcing_state.draws
  rm(path)
end


@testset "an adopted record's forcing state continues, and one that does not fit is refused" begin
  domain = make_domain()
  ou = StochasticOU(domain; forcing_variance = 1.0, correlation_time = 0.3, seed = 5)
  sim = Simulation(domain; viscosity = 0.05, velocity_forcing = ou, rng = MersenneTwister(1))
  advance!(sim)
  carried = sim.state.velocity_forcing_state
  # the carried state continues: adopted as is, not restarted
  adopted = Simulation(domain; viscosity = 0.05, velocity_forcing = ou, state = sim.state)
  @test adopted.state.velocity_forcing_state === carried
  # a record without a forcing state starts one
  bare = ResolvedFields(sim.state.velocity_spectral, sim.state.scalar_spectral)
  fresh = Simulation(domain; viscosity = 0.05, velocity_forcing = ou, state = bare)
  @test fresh.state.velocity_forcing_state.draws == 1
  @test field_data(fresh.state.velocity_spectral) === field_data(sim.state.velocity_spectral)   # no copy
  # a state the forcing does not use, or one of another band, is refused by name
  @test_throws ArgumentError Simulation(domain; viscosity = 0.05, velocity_forcing = NoForcing(),
                                        state = sim.state)
  other_band = StochasticOU(domain; forcing_variance = 1.0, correlation_time = 0.3, lowest_shell = 1, highest_shell = 1)
  @test_throws ArgumentError Simulation(domain; viscosity = 0.05, velocity_forcing = other_band,
                                        state = sim.state)
end


@testset "every particle scheme continues bitwise from a checkpoint, mid-start-up included" begin
  path = tempname() * ".h5"
  # Written after two iterations: `AB(4)` and `ABM(4)` are still starting up, on the adaptive step
  # and with shortened first steps, so the restored run must pick the start-up up where it stood —
  # which it can, since the start-up reads nothing but the trail's own times.
  for scheme in (Heun(), AB(1), AB(4), ABM(4)), shortened in (false, true)
    sim = Simulation(grid_points_per_axis = 16, viscosity = 0.05, rng = MersenneTwister(31),
                     particles = ParticleTracking(number_of_particles = 6, particle_integration_scheme = scheme,
                                                  shortened_first_steps = shortened))
    advance!(sim); advance!(sim)
    h5open(io -> write_simulation(io, "run", sim), path, "w")
    sim2 = h5open(io -> read_simulation(io, "run"), path, "r")
    @test sim2.particle_integration_scheme === scheme
    @test sim2.shortened_first_steps == shortened
    @test length(velocity_at_particles_trail(sim2.cache)) == length(velocity_at_particles_trail(sim.cache))
    for _ in 1:6
      advance!(sim); advance!(sim2)
    end
    @test current_time(sim2) === current_time(sim)
    @test point_positions(sim2.tracers.positions) == point_positions(sim.tracers.positions)
    @test all(point_values(a.value) == point_values(b.value) && a.time === b.time
              for (a, b) in zip(velocity_at_particles_trail(sim2.cache), velocity_at_particles_trail(sim.cache)))
  end
  rm(path)
end


@testset "a checkpoint with tracers written before the trail carried times is refused" begin
  # Version 0.2 stored the earlier samples without their times. Such a file is told apart by the
  # absence of the trail's group; here one is made by removing it.
  path = tempname() * ".h5"
  sim = Simulation(grid_points_per_axis = 8, viscosity = 0.05, rng = MersenneTwister(5),
                   particles = ParticleTracking(number_of_particles = 4))
  advance!(sim)
  h5open(path, "w") do io
    write_simulation(io, "run", sim)
    HDF5.delete_object(io["run"], "velocity_at_particles_trail")
  end
  refusal = try h5open(io -> read_simulation(io, "run"), path, "r") catch e; e end
  @test refusal isa ArgumentError
  @test occursin("before version 0.3", refusal.msg) && occursin("read_tracers", refusal.msg)
  # Its state and tracers are still readable, which is the way on the message names.
  @test h5open(io -> read_tracers(io["run"], "tracers", sim.domain), path, "r") isa Tracers
  rm(path)
end


@testset "write_trail / read_trail round-trip a caller's trail" begin
  path = tempname() * ".h5"
  domain = make_domain()
  tracers = Tracers(domain; number_of_particles = 5, interpolation_scheme = CatmullRom, rng = MersenneTwister(3))
  for (allocator, capacity, count) in ((new_scalar_point_values, 4, 6), (new_vector_point_values, 3, 2),
                                       (new_vector_point_values, 2, 0))
    trail = ParticleTrail(allocator, tracers, capacity)
    for n in 1:count
      push!(value -> (point_values(value) .= n .+ rand(size(point_values(value))...)), trail, 0.1n^2)
    end
    h5open(io -> (io["trail"] = trail), path, "w")                 # the `parent[name] = object` sugar
    back = h5open(io -> read_trail(io, "trail", tracers), path, "r")
    @test typeof(back) === typeof(trail)
    @test length(back) == length(trail) == min(count, capacity)
    @test [sample.time for sample in back] == [sample.time for sample in trail]
    @test all(point_values(a.value) == point_values(b.value) for (a, b) in zip(back, trail))
    # The capacity came back too: the restored trail drops its oldest sample exactly when the original would.
    push!(value -> (point_values(value) .= 0), back, 1.0e3); push!(value -> (point_values(value) .= 0), trail, 1.0e3)
    @test length(back) == length(trail)
  end
  # A trail is read onto the tracers it is given, and one that does not fit them is refused.
  trail = ParticleTrail(new_vector_point_values, tracers, 2)
  push!(value -> (point_values(value) .= 1), trail, 0.5)
  h5open(io -> write_trail(io, "trail", trail), path, "w")
  fewer = Tracers(domain; number_of_particles = 3, interpolation_scheme = CatmullRom, rng = MersenneTwister(3))
  @test_throws ArgumentError h5open(io -> read_trail(io, "trail", fewer), path, "r")
  single = Tracers(make_domain(; T = Float32); number_of_particles = 5, interpolation_scheme = CatmullRom)
  @test_throws ArgumentError h5open(io -> read_trail(io, "trail", single), path, "r")
  @test_throws ArgumentError h5open(io -> read_trail(io, "absent", tracers), path, "r")
  rm(path)
end
