# In Float32 the sharp dealiasing masks could drop the modes lying exactly on the cutoff, which the
# closed ball keeps: |κ|² was compared with the squared cutoff, each rounded on its own. PhaseShift
# lost them at L = 2π on every grid divisible by 3 that was tried, TwoThirds at other box sides.
# Found by the source audits of 2026-12-25. The mask's edge now lies between two lattice shells.
#
# The oracle is integer arithmetic: in units of 2π/L a mode is an integer vector n, and the ball
# |κ| ≤ f·(N/2)·(2π/L) is |n|² ≤ N²/9 for TwoThirds (f = 2/3) and 2N²/9 for PhaseShift (f = 2√2/3).
using Test, GBGHomogeneousTurbulence
using GBGPeriodicFields: field_data

in_ball(::TwoThirds, n², N) = 9n² <= N^2
in_ball(::PhaseShift, n², N) = 9n² <= 2N^2

signed(i, N) = i - 1 <= N ÷ 2 ? i - 1 : i - 1 - N

# The number of stored modes the domain's mask treats otherwise than the integer rule.
function misjudged_modes(dealiasing, N, side_length, element_type)
  domain = FixedDomain(; grid_points_per_axis = N, side_length, dealiasing, element_type,
                       array_family = Array)
  f̂ = new_scalar_field_spectral(domain)
  field_data(f̂) .= 1
  truncate_to_band!(f̂, domain)
  return count(CartesianIndices(field_data(f̂))) do mode
    n² = (mode[1] - 1)^2 + signed(mode[2], N)^2 + signed(mode[3], N)^2
    !iszero(field_data(f̂)[mode]) != in_ball(dealiasing, n², N)
  end
end

@testset "a sharp dealiasing mask keeps the closed ball exactly" begin
  @testset "$(nameof(typeof(dealiasing))), $element_type" for
      dealiasing in (TwoThirds(), PhaseShift()), element_type in (Float32, Float64)
    for N in (12, 16, 24, 32, 48, 96), side_length in (2π, 1.0, 0.7, 0.1, 10.0, 123.4)
      @test misjudged_modes(dealiasing, N, side_length, element_type) == 0
    end
  end
end
