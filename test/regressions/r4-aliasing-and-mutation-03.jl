# Witness: `ResolvedGenerator`'s `scalar` keyword must mean the same thing under every dealiasing
# strategy — and a mismatch against the state must not surface as a dependency-internal MethodError.
#
# A generator built with `scalar = false` and stepped on a state that carries a scalar once advanced it
# under `TwoThirds` and `HouLi`, and under `PhaseShift` died in `convolve!(::Nothing, …)` inside
# GBGPeriodicFields, naming nothing a caller could act on: `step!` takes `has_scalar` from the state,
# not from the generator. `PhaseShift` was given a refusal that names the keyword. Since decision 132
# a scalar-free generator holds no array for the scalar flux under a mask either, so all three
# strategies refuse the mismatch alike.

using Test, Random
using GBGHomogeneousTurbulence
using GBGHomogeneousTurbulence.Propagator: deposit!
using GBGPeriodicFields: field_data


# One scalar-carrying run whose generator is built with the given `scalar` flag, stepped once.
# Returns the post-step scalar field in spectral representation, or the exception thrown.
function step_once(dealiasing, generator_scalar::Bool)
  domain = FixedDomain(; grid_points_per_axis = 8, side_length = 2π, dealiasing,
                       element_type = Float64, array_family = Array)
  conditions = FlowConditions(; viscosity = 0.05, schmidt = 1.0,
                              velocity_forcing = NoForcing(), scalar_forcing = NoForcing())
  state = ResolvedFields(domain; scalar = true)
  rng = MersenneTwister(20260821)
  random_solenoidal_velocity_spectral!(state.velocity_spectral, domain, 1.5; peak_shell = 2, rng)
  random_scalar_spectral!(state.scalar_spectral, domain, 1.0; peak_shell = 2, rng)
  scheme = IFLowStorageRK3()
  buffers = allocate_buffers(scheme, domain; scalar = true)
  cache = ObservablesCache(domain; scalar = true)
  deposit!(cache, state, domain, buffers)
  generator = ResolvedGenerator(domain, conditions; scalar = generator_scalar)
  try
    step!(scheme, state, generator, domain, buffers, cache, 1e-3)
    return copy(field_data(state.scalar_spectral))
  catch err
    return err
  end
end


@testset "the generator's `scalar` keyword means the same under every dealiasing strategy" begin
  for dealiasing in (TwoThirds(), HouLi(), PhaseShift())
    @test step_once(dealiasing, true) isa AbstractArray
    # A Bool, not the exception itself: a bare `outcome isa ArgumentError` prints the whole captured
    # field as the failure's evidence, which buries the one-line claim under a screenful of numbers.
    outcome = step_once(dealiasing, false)
    refused = outcome isa ArgumentError
    @test refused
    names_the_flag = refused && occursin("`scalar = false`", outcome.msg) && occursin("`scalar = true`", outcome.msg)
    @test names_the_flag
  end
end
