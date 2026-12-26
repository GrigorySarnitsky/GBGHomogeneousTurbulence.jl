# Witness: the scalar's right-hand side carries the minus sign of −∇·(uφ), whatever the kernel.
#
# The sign rides the divergence's own pass. A helper that took it as an argument also accepted no
# kernel, and on that branch the sign was accepted and discarded. The branch went with decision 130 and
# the helper with decision 133; the claim is held for the dealias kernel and for the unit weight,
# which cuts nothing.
#
# The oracle is analytic: for u = (sin y, 0, 0) and φ = cos x, −∇·(uφ) = sin x sin y.

using Test
using GBGHomogeneousTurbulence
using GBGHomogeneousTurbulence.Generator: _form_products!, _assemble_terms!
using GBGPeriodicFields: field_data, to_physical!


@testset "the scalar's right-hand side is −∇·(uφ), sign included" begin
  N = 16
  domain = FixedDomain(grid_points_per_axis = N, side_length = 2π, element_type = Float64,
                       dealiasing = TwoThirds(), array_family = Array)
  x = [2π * (i - 1) / N for i in 1:N]
  expected = [sin(x[i]) * sin(x[j]) for i in 1:N, j in 1:N, _ in 1:N]

  for kernel in (domain.dealias, domain.unit_kernel)
    u, ω, φ = new_vector_field_physical(domain), new_vector_field_physical(domain), new_scalar_field_physical(domain)
    for k in 1:N, j in 1:N, i in 1:N
      field_data(u)[i, j, k, 1] = sin(x[j])
      field_data(ω)[i, j, k, 3] = -cos(x[j])
      field_data(φ)[i, j, k] = cos(x[i])
    end
    N̂_φ = new_scalar_field_spectral(domain)
    _form_products!(u, ω, φ)
    _assemble_terms!(new_vector_field_spectral(domain), N̂_φ, u, ω, domain, kernel)
    result = new_scalar_field_physical(domain)
    to_physical!(result, N̂_φ, domain.transform_plans)
    @test maximum(abs, field_data(result) .- expected) < 1e-12
  end
end
