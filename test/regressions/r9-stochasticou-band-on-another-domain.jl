# `StochasticOU` checked its band against the dealias cutoff only in its constructor, on the domain
# given there. Built on a finer domain and handed to a run on a coarser one, it was accepted, and its
# force filled modes the dealiasing holds empty; the checkpoint written could not be read back.
# Found by the source audits of 2026-12-25. The run's own domain is now checked where the forcing
# state is started, which `Simulation` always does, and at each step, which a run assembled by hand
# reaches first.
#
# The oracle is the documented contract — an `ArgumentError` for a band past the cutoff — by hand:
# N = 16 under the 2/3 rule keeps |κ| ≤ 16/3, shells 1–6 reach 6.5, and shells 1–2 reach 2.5.
using Test, GBGHomogeneousTurbulence, Random
using GBGHomogeneousTurbulence.Forcing: initial_forcing_state, prepare_forcing!
using GBGPeriodicFields: field_data

make_domain(grid_points_per_axis) =
  FixedDomain(; grid_points_per_axis, side_length = 2π, element_type = Float64,
              array_family = Array, dealiasing = TwoThirds())

const FINE, COARSE = make_domain(48), make_domain(16)

forcing(domain, highest_shell) =
  StochasticOU(domain; forcing_variance = 1.0, correlation_time = 0.5, highest_shell, seed = 1)

make_run(velocity_forcing; scalar = nothing) =
  Simulation(COARSE; viscosity = 0.05, velocity_forcing, scalar, rng = MersenneTwister(1))

refusal(f) = try f(); nothing catch e; e end
names_the_cutoff(e) = e isa ArgumentError && occursin("past the dealias cutoff", e.msg)

@testset "a StochasticOU band past the run's own cutoff is refused, wherever it was built" begin
  too_high = forcing(FINE, 6)
  @test names_the_cutoff(refusal(() -> make_run(too_high)))
  @test names_the_cutoff(refusal(() -> make_run(NoForcing(); scalar = PassiveScalar(forcing = too_high))))

  # A run assembled by hand may carry a state started on another domain, and reaches the step with it.
  velocity = make_run(NoForcing()).state.velocity_spectral
  started = initial_forcing_state(too_high, velocity, FINE)
  @test names_the_cutoff(refusal(() -> prepare_forcing!(too_high, started, velocity, COARSE, 0.01)))
end

@testset "a StochasticOU whose band the run's domain retains runs as one built on it" begin
  elsewhere, here = make_run(forcing(FINE, 2)), make_run(forcing(COARSE, 2))
  for _ in 1:5
    advance!(elsewhere; dt = 0.01)
    advance!(here; dt = 0.01)
  end
  @test field_data(elsewhere.state.velocity_spectral) == field_data(here.state.velocity_spectral)
end
