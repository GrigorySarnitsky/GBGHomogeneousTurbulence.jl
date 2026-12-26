# Witness: the right-hand side at a state depends on that state alone, never on what the generator
# evaluated before.
#
# Under `PhaseShift` the velocity recovered on the displaced grid serves both nonlinear terms. While
# the velocity's and the scalar's right-hand sides were two calls, the generator kept it between them,
# and recognised it by a flag, then by the identity of the `û` it was taken of. Both were wrong for a
# caller that paired the calls at different states, or updated one `û` in place between them: the
# scalar's right-hand side came out from the earlier velocity, with no error and no NaN. Since decision
# 133 one call evaluates both and nothing is kept.
#
# Two generators evaluate the same state: one straight after building, one that has already evaluated
# another state held in the very same containers. The results must be identical.

using Test
using Random
using GBGHomogeneousTurbulence
using GBGPeriodicFields: field_data, to_physical!

@testset "rhs! depends on its arguments alone, not on an earlier evaluation" begin
  function right_hand_sides(dealiasing; evaluated_before::Bool)
    domain = FixedDomain(grid_points_per_axis = 12, side_length = 2π, element_type = Float64,
                         dealiasing = dealiasing, array_family = Array)
    conditions = FlowConditions(viscosity = 0.05, schmidt = 1.0,
                                velocity_forcing = NoForcing(), scalar_forcing = NoForcing())
    generator = ResolvedGenerator(domain, conditions; scalar = true)
    û, φ̂ = new_vector_field_spectral(domain), new_scalar_field_spectral(domain)
    N̂_u, N̂_φ = new_vector_field_spectral(domain), new_scalar_field_spectral(domain)
    # Fill the SAME containers with the state of `seed` and evaluate there.
    function evaluate!(seed)
      random_solenoidal_velocity_spectral!(û, domain, 0.5; peak_shell = 2.0, rng = MersenneTwister(seed))
      random_scalar_spectral!(φ̂, domain, 1.0; peak_shell = 2.0, rng = MersenneTwister(seed + 1))
      u, ω, φ = new_vector_field_physical(domain), new_vector_field_physical(domain), new_scalar_field_physical(domain)
      to_physical!(u, û, domain.transform_plans, new_vector_field_spectral(domain))
      vorticity_physical!(ω, û, domain, new_vector_field_spectral(domain))
      to_physical!(φ, φ̂, domain.transform_plans, new_scalar_field_spectral(domain))
      rhs!(N̂_u, N̂_φ, generator, û, φ̂, u, ω, φ, domain)
      return copy(field_data(N̂_u)), copy(field_data(N̂_φ))
    end
    earlier = evaluated_before ? evaluate!(11) : nothing
    return evaluate!(22), earlier
  end

  for dealiasing in (TwoThirds(), HouLi(), PhaseShift())
    fresh, _ = right_hand_sides(dealiasing; evaluated_before = false)
    used, earlier = right_hand_sides(dealiasing; evaluated_before = true)
    @test used[1] == fresh[1]
    @test used[2] == fresh[2]
    # The two states differ, so an evaluation left over from the first would show.
    @test maximum(abs, earlier[2] .- fresh[2]) > 1e-2 * maximum(abs, fresh[2])
  end
end
