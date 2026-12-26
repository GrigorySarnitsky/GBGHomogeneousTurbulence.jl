using Test, Random
using GBGHomogeneousTurbulence
using GBGHomogeneousTurbulence.SimulationDomain: new_scalar_field_spectral
using Test: collect_test_logs

# A run designed at κ_max·η = 1.5 stands exactly on the floor of the scalar's resolution check at
# Sc = 1. ν is derived from the criterion and the check recomputes the criterion from ν, so roundoff
# put it at 1.4999999… and the run warned "κ_max·η_B = 1.5 against the well-resolved floor of 1.5".
@testset "a scalar at κ_max·η_B = 1.5 is not reported under-resolved" begin
  warns(build) = any(l -> occursin("under-resolved", l.message),
                     first(collect_test_logs(build; min_level = Base.CoreLogging.Warn)))

  for grid_points_per_axis in (16, 24, 32), element_type in (Float32, Float64),
      dealiasing in (TwoThirds(), PhaseShift())
    design(κ_max_η; scalar) = Simulation(; grid_points_per_axis, element_type, dealiasing, κ_max_η,
                                           scalar, rng = MersenneTwister(1))
    # The scalar added to a finished velocity run, whose ν is passed on as a number.
    continued(κ_max_η) = begin
      run = design(κ_max_η; scalar = nothing)
      state = ResolvedFields(run.state.velocity_spectral, new_scalar_field_spectral(run.domain))
      Simulation(run.domain; viscosity = run.generator.conditions.viscosity, state,
                 scalar = PassiveScalar())
    end

    @test !warns(() -> design(1.5; scalar = PassiveScalar()))
    @test !warns(() -> continued(1.5))
    # Just under the floor by a margin roundoff cannot make: still reported.
    @test warns(() -> design(1.499; scalar = PassiveScalar()))
    @test warns(() -> continued(1.499))
  end
end
