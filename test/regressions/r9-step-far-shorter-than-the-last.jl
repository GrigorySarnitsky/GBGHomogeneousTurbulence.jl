# A multistep particle scheme divides differences of the sampled velocity by the time between the
# samples, so a step far shorter than the one before magnified their roundoff without bound: one step
# of 2e-16 after steps of 0.01 moved Float32 tracers by thousands of box sides, and nothing said so.
# Found while judging the clock's landings, 2026-12-27; fixed the same day (decision 136).
using Test, GBGHomogeneousTurbulence, GBGPeriodicFields, Random

const dt = 0.01

function started_run(element_type, scheme)
  particles = scheme === nothing ? nothing :
              ParticleTracking(; number_of_particles = 20, particle_integration_scheme = scheme)
  sim = Simulation(; grid_points_per_axis = 8, viscosity = 0.1, element_type, particles, rng = MersenneTwister(1))
  for _ in 1:5
    advance!(sim; dt)
  end
  return sim
end

positions(sim) = copy(point_positions(sim.tracers.positions))

@testset "a step far shorter than the last: $element_type" for element_type in (Float32, Float64)
  limit = sqrt(Float64(eps(element_type))) * dt

  @testset "refused whole with $scheme" for scheme in (ABM(2), AB(4))
    sim = started_run(element_type, scheme)
    before = (current_time(sim), current_step(sim), positions(sim), copy(field_data(sim.state.velocity_spectral)))
    @test_throws "too short after the last one" advance!(sim; dt = limit / 2)
    @test before == (current_time(sim), current_step(sim), positions(sim), field_data(sim.state.velocity_spectral))
    advance!(sim; dt)                                    # and the run goes on
    @test current_step(sim) == 6
  end

  @testset "a step just above the limit leaves the tracers where one normal run has them" begin
    plain, stepped = started_run(element_type, ABM(2)), started_run(element_type, ABM(2))
    advance!(stepped; dt = 2limit)
    for sim in (plain, stepped), _ in 1:5
      advance!(sim; dt)
    end
    side = 2π
    shift = positions(stepped) .- positions(plain)
    # The tracers move by the extra time at a speed of a few units, and the uneven samples change the
    # scheme's own error, of order dt³ whatever the ratio. Magnified roundoff would exceed both.
    speed = 10
    @test maximum(abs, shift .- side .* round.(shift ./ side)) <
          speed * 2limit + dt^3
  end

  @testset "taken where no difference is formed: $(scheme === nothing ? "no tracers" : scheme)" for
      scheme in (nothing, Heun())
    sim = started_run(element_type, scheme)
    advance!(sim; dt = limit / 2)
    @test current_step(sim) == 6
  end
end
