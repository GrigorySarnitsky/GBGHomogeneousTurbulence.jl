# The clock took its carried roundoff off every step (decision 126), including a last step computed
# from the clock's own reading as `T - current_time(sim)`. The run then ended a unit in the last place
# off T, and when below it, a loop on `current_time(sim) < T` took one step more.
# Reported by GBGCloudPhysics, 2026-12-27; fixed the same day (decision 136).
#
# The oracle is T itself. About one landing in seventy missed before the fix.
using Test, GBGHomogeneousTurbulence, Random

@testset "a run whose last step is T - current_time ends exactly on T" begin
  rng = MersenneTwister(1)
  missed = 0
  for T in (0.3, 1.0, 7.0, 10.0), _ in 1:250
    sim = Simulation(; grid_points_per_axis = 8, viscosity = 0.1, rng = MersenneTwister(1))
    while true
      dt = rand(rng) * T / 10
      current_time(sim) + dt < T || break
      dt > 0 && advance!(sim; dt)
    end
    advance!(sim; dt = T - current_time(sim))
    missed += current_time(sim) != T
  end
  @test missed == 0
end
