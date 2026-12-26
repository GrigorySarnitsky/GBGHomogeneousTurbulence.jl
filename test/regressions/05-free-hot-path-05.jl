# Witness: `_scalar_flux_divergence!`'s `α` must scale the result, whatever the kernel.
#
# `α` is the sign that turns the flux divergence ∇·(uφ) into the advection term −∇·(uφ). The helper
# once took no kernel as well, and on that branch `α` was accepted and discarded. The branch is gone
# (decision 130); the claim is held for the dealias kernel and for the unit weight, which cuts nothing.

using Test
using GBGHomogeneousTurbulence
using GBGHomogeneousTurbulence.Generator: _scalar_flux_divergence!
using GBGPeriodicFields: field_data
using Random


@testset "_scalar_flux_divergence! honours α" begin
  N = 8
  domain = FixedDomain(grid_points_per_axis = N, side_length = 2π, element_type = Float64,
                       dealiasing = TwoThirds(), array_family = Array)

  # A fixed physical velocity and scalar; the velocity is CONSUMED by the flux, so rebuild it.
  rng = MersenneTwister(11)
  u_reference = rand(rng, Float64, N, N, N, 3)
  φ_values    = rand(rng, Float64, N, N, N)

  φ = new_scalar_field_physical(domain)
  copyto!(field_data(φ), φ_values)

  function flux_divergence(kernel, α)
    u = new_vector_field_physical(domain)
    copyto!(field_data(u), u_reference)
    scratch = new_vector_field_spectral(domain)
    out = new_scalar_field_spectral(domain)
    _scalar_flux_divergence!(out, u, φ, domain, scratch, kernel, α)
    return copy(field_data(out))
  end

  # `sign_error` is 0 when α = −1 negated the result and 2 when α was ignored entirely.
  sign_error(kernel) = (plus = flux_divergence(kernel, 1); minus = flux_divergence(kernel, -1);
                        maximum(abs, minus .+ plus) / maximum(abs, plus))

  @test sign_error(domain.dealias) < 1e-12
  @test sign_error(domain.unit_kernel) < 1e-12
end
