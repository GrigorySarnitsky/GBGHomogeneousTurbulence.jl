# The clock was a plain Float64 sum of steps, whose roundoff grows with the run, and `every_time`
# compared it exactly with a multiple of the period. With a fixed step dividing the period the clock
# could read just under the multiple it stood on: the predicate fired a step late, fired twice for one
# multiple, or skipped one, and a run stopped by `current_time(s) < T` took a step too many.
# Found by the source audits of 2026-12-25. The clock now carries the roundoff of each addition into
# the next, and the predicate allows for the few units in the last place that remain (decision 126).
#
# The oracle is the step count, exact in integers: at `m` steps per period the multiples are the steps
# 0, m, 2m, …, and a run of n steps of size T/n reaches T at step n.
using Test, GBGHomogeneousTurbulence, HDF5, Random

make_run(; kw...) = Simulation(; grid_points_per_axis = 8, viscosity = 0.1, rng = MersenneTwister(1), kw...)

function firing_steps(period, steps_per_period, periods)
  fires = every_time(period)
  fired = Int[]
  run!(make_run(); dt = period / steps_per_period) do s
    fires(s) && push!(fired, current_step(s))
    current_step(s) < periods * steps_per_period
  end
  return fired
end

@testset "roundoff of the clock moves neither a firing nor a stop" begin
  @testset "every_time($period) at $m steps per period fires on the multiples" for
      (period, m) in ((0.1, 1), (0.25, 2), (0.3, 2), (1.1, 2), (0.7, 7), (0.05, 5), (0.1, 10))
    @test firing_steps(period, m, 100) == 0:m:100m
  end

  @testset "a run stopped at t = $T with dt = $dt takes $steps steps" for
      (T, dt, steps) in ((5.0, 0.01, 500), (0.8, 0.1, 8), (1.0, 0.1, 10), (2.5, 0.005, 500))
    sim = make_run()
    run!(s -> current_time(s) < T, sim; dt)
    @test current_step(sim) == steps
  end

  @testset "a restored run's clock continues bitwise" begin
    uninterrupted = make_run()
    for _ in 1:37
      advance!(uninterrupted; dt = 0.01)
    end
    path = tempname() * ".h5"
    h5open(io -> write_simulation(io, "run", uninterrupted), path, "w")
    restored = h5open(io -> read_simulation(io, "run"), path, "r")
    # A file written before the carry was stored reads with none.
    h5open(io -> delete_attribute(io["run"], "time_carry"), path, "r+")
    earlier = h5open(io -> read_simulation(io, "run"), path, "r")
    @test current_time(earlier) === current_time(uninterrupted)
    rm(path)
    same = map(1:200) do _
      advance!(uninterrupted; dt = 0.01)
      advance!(restored; dt = 0.01)
      current_time(restored) === current_time(uninterrupted)
    end
    @test all(same)
  end
end
