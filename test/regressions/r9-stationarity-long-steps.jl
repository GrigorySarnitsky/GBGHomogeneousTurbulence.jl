# `StationarityCriterion` judges flatness only once its samples reach back over the whole trailing
# window, but it discarded every sample older than the window plus a fortieth of it. With samples
# further apart than that, as when one step takes more than about a tenth of a turnover, usually none
# was left at the window's start, and a stationary run went on for tens of turnovers or to the cap.
# Found by the source audits of 2026-12-25. The newest sample at or before the window's start is kept.
#
# The oracle is the same flow advanced in short steps: when a flow has settled is a property of the
# flow, so the step may move the detection by the coarser sampling, a step or two, and no more.
using Test, GBGHomogeneousTurbulence, Random

# A flow so viscous that the dissipation settles within a few turnovers and the adaptive step, bounded
# by advection alone, is about one turnover long. Returns the turnovers taken and those per step.
function detected_at(dt, seed)
  sim = Simulation(; grid_points_per_axis = 16, viscosity = 1.0, rng = MersenneTwister(seed),
                   velocity_forcing = ConstantPower(injection_rate = 0.05))
  criterion = StationarityCriterion()
  run!(criterion, sim; dt)
  return criterion.elapsed_turn, criterion.elapsed_turn / current_step(sim)
end

# Whether a run was caught depends on how its samples fall against the window's start. A step of 0.3 is
# 0.6 of a turnover here: seven of them reach 4.2 turnovers back, past the 4.1 that were kept, so every
# such run went to the cap. The adaptive step (`nothing`) varies, and seed 2 is one that did.
@testset "stationarity is detected in long steps when it is in short ones, seed $seed" for seed in 1:4
  reference, short_step = detected_at(0.01, seed)
  @test short_step < 0.05
  @test reference < 10                    # the flow does settle
  for dt in (0.3, nothing)
    detected, long_step = detected_at(dt, seed)
    @test long_step > 0.5
    @test abs(detected - reference) <= 2long_step
  end
end
