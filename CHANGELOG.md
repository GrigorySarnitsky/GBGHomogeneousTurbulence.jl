# Changelog

## 0.4.2 — 2026-12-27

Documentation only; the code is that of 0.4.1.

- The two-peak mixing example stopped its preparatory run at the first time past `20 * k / ε`, with
  `k` and `ε` measured at that moment. That favours moments when `k / ε` is low, so the saved flow was
  not a typical one. The example now fixes the end time about halfway through the run.

## 0.4.1 — 2026-12-27

Two fixes to steps given by hand. A run whose steps come from the CFL rule is affected only in the
last digit of its clock.

- Fixed: after `advance!(sim; dt = T - current_time(sim))` the clock could read a rounding error off
  `T`, since 0.4.0, and a loop on `current_time(sim) < T` then took one step more. A last step
  shorter than about half of `T` now ends on it exactly.
- Fixed: a step many orders of magnitude shorter than the one before it silently ruined the tracers of
  a multistep particle scheme, and the time derivatives along their trajectories. With such a scheme
  `advance!` now refuses a step below `sqrt(eps(T))` of the last, `T` being the run's element type:
  about 3e-4 in Float32 and 1.5e-8 in Float64.

## 0.4.0 — 2026-12-26

A run takes less memory, most of all under `PhaseShift`, and its steps make fewer passes over the
fields. Several defects in restarts, clocks and Float32 masks are fixed. Two changes break code: the
time derivatives of a trail return their time with the value, and `rhs!` replaces the two separate
right-hand sides.

- Fixed: `read_state` on a GPU returned the state of a `StochasticOU` forcing on the CPU, so
  `Simulation` refused to continue a run from it. The forcing state now comes back on the domain's
  backend with the fields. Checkpoints read with `read_simulation` were not affected.
- Fixed: a `StochasticOU` built on one domain and run on a coarser one was not checked against the
  run's dealiasing cutoff, and could fill modes the dealiasing holds empty. It is now refused.
- Fixed: in Float32 the `TwoThirds` and `PhaseShift` masks could drop the modes lying exactly on the
  dealiasing cutoff. They are kept, as in Float64; a Float32 run they were missing from does not
  repeat its earlier results bitwise.
- Fixed: `StationarityCriterion` and `warmup!` could detect stationarity tens of turnovers late, or
  not at all, when one timestep takes more than about a tenth of a turnover, as in very viscous flow.
- Fixed: with a fixed timestep that divides the period, `every_time` could fire a step late, twice for
  one multiple, or not at all, and a run stopped by `current_time(sim) < T` could take a step too
  many. The clock now carries the roundoff of each step into the next, and a checkpoint stores it;
  earlier files still read. Tracer positions can differ at roundoff from those of 0.3.0.
- Fixed: a run with a scalar at exactly `κ_max_η = 1.5` could warn that the scalar is under-resolved,
  "1.5 against the well-resolved floor of 1.5", because of roundoff.
- A forcing state on another storage backend than the domain is now refused for that reason.
- Faster steps: every field integration scheme makes fewer passes over the fields. The equations and
  coefficients are unchanged, but a run differs from an earlier one at roundoff.
- `IFHeun` holds one velocity and one scalar field less, so all four schemes now need the same
  memory. `IntegratorBuffers` lost the fields `stage2` and `velocity_predictor_spectral`, which only
  `IFHeun` used.
- `time_derivative!` and `time_derivative` take `at`, the sample of the trail at whose time to
  differentiate: its offset, or `:middle`. The default is the newest sample, as before.
- Breaking: both now return the pair `(time, value)`, as reading a trail does. Code that used the
  returned derivative directly takes its `.value`.
- `trail[:middle]` reads the middle sample of a `ParticleTrail`.
- `ObservablesCache` takes `velocity_at_particles_trail`, the trail of an earlier run, so that a run
  assembled by hand continues bitwise from its files. Before, its particle scheme started over.
  `write_simulation` and `read_simulation` already continued exactly.
- `PhaseShift` holds three velocity fields less, and with a scalar three scalar fields less: 144
  bytes per grid point instead of 216 in Float64, 176 instead of 272 with a scalar, and half of each
  in Float32. Its steps make fewer passes over the fields, and a `PhaseShift` run differs from an
  earlier one at roundoff.
- A run under `TwoThirds` or `HouLi` holds one velocity field less: 120 bytes per grid point instead
  of 144 in Float64, 60 instead of 72 in Float32, and with a scalar 152 instead of 176, 76 instead of
  88. Its results are the same bitwise.
- Breaking: `rhs!(N̂_u, N̂_φ, generator, û, φ̂, u, ω, φ, domain)` replaces `velocity_rhs!` and
  `scalar_rhs!`, evaluating both right-hand sides in one call; without a scalar, `N̂_φ`, `φ̂` and `φ`
  are `nothing`. The keyword `displaced_velocity_current` is gone, since nothing is left to promise.
  The evaluation works in `u`, `ω` and `φ`, so none of them may be read afterwards.
- `ResolvedGenerator` lost the fields `product_spectral` and `displaced_velocity_source` and gained
  `scalar`. One built with `scalar = false` refuses a scalar's right-hand side under every dealiasing
  strategy, where only `PhaseShift` did.

## 0.3.0 — 2026-12-22

The velocity at the particles is kept as a public trail of time-labelled samples, from which the
Lagrangian acceleration is one call, and the particle integration schemes are the Adams family with
a predictor–corrector member. Several names and the file format change.

- New: `ParticleTrail`, the last few samples of one quantity at the particles, each with its time.
  It is read by offset from the newest sample, `trail[0]`, `trail[-1]`, each a pair `(time, value)`;
  filled with `push!(trail, t) do value … end`; and differentiated in time along the trajectories
  with `time_derivative!` and `time_derivative`. `write_trail` and `read_trail` store one.
- New: `ABM(k)`, the Adams–Bashforth–Moulton predictor–corrector of order k + 1, for k from 1 to 7.
  `ABM(1)` is `Heun`.
- New: `shortened_first_steps` on `ParticleTracking`. A multistep scheme starts on lower-order steps,
  which leave an error of third order behind; with this setting the run shortens its first timesteps
  so that the scheme's full order holds from the start.
- Breaking: a run's tracers default to `ABM(2)` with `LalescuSpline(6)`, in place of `Heun` with
  `CatmullRom`, so their trajectories keep the third order of the default field scheme. A tracer
  costs 61 bytes in Float32 and 109 in Float64, against 49 and 85. A run that adopts a state and a
  tracer set without their trail now repeats the scheme's start and no longer continues bitwise; a
  full checkpoint still does. `ParticleTracking` says what keeps fourth order under
  `IFLowStorageRK4`.
- Breaking: `AdamsBashforth(order = k)` is now `AB(k)`. The order has no default: `AdamsBashforth()`
  was order 4, and `AB()` is an error.
- Breaking: `velocity_at_particles(cache)` is removed. `velocity_at_particles_trail(cache)` returns
  the run's trail of the velocity at the particles; the current sample is `trail[0].value`, a
  `VectorPointValues`, where the old read returned its bare array.
- Breaking: `ParticleIntegratorBuffers`, `history_depth` and the particle form of `allocate_buffers`
  are removed: a particle scheme owns no storage. `ObservablesCache` is built with `tracers` and
  `particle_integration_scheme` in place of `number_of_particles` and `history_depth`.
- Breaking, for a hand-written loop: `advect!(scheme, tracers, domain, cache, dt)` and
  `deposit!(cache, tracers, t)` take no velocity field, since they read the cache's own, and the
  deposit takes the time of the new sample. Both refuse a field and positions that belong to
  different times.
- Breaking: a checkpoint with tracers written by 0.2 is refused by `read_simulation`, because it
  stored the earlier velocity samples without their times; its state and tracers are still read by
  `read_state` and `read_tracers`. A checkpoint without tracers loads as before.
- Breaking: every group a checkpoint writes now carries schema version 3, so 0.2 refuses any file
  written by this version, with or without tracers.
- Breaking: the forcing states of `ResolvedFields` are two fields, `velocity_forcing_state` and
  `scalar_forcing_state`, where they were the pair `modeled`. The constructor that wraps
  existing fields takes them as keywords of those names. A checkpoint written by 0.2 still continues
  its forcing.
- `velocity_at_particles_trail` is stale only once the positions have moved. The old
  `velocity_at_particles` was stale also after a field step; a sample is the velocity at the time
  the positions were taken, which a later field step does not change.
- `Tracers` refuses the field library's `DirectDFT` and `NUFFT` as its interpolation scheme and names
  the spline schemes it takes; before, it accepted them and the run failed at its first sampling.
- `advance!` refuses a step that is infinite, or too small to move the clock, for every run; before,
  only a step that was not positive was refused.
- A run with tracers under the `Heun` scheme holds one array of the tracers' size fewer,
  and one under a multistep scheme two fewer. Trajectories agree with 0.2 to round-off, not bit for
  bit: the corrector is applied as a correction to the predicted positions.
- The modules are split: `Particles` holds the tracers and what is measured at them,
  `ParticlePropagator` the schemes and the step.

## 0.2.0 — 2026-11-07

Three changes break 0.1 code: the seed is set by its spectrum's peak shell, a run is changed by
building a new `Simulation` that adopts its state, and an adopted state must be the spectrum of a
real field.

- Breaking: the random seed is set by the shell at which its spectrum peaks, in units of the box's
  fundamental 2π/L. The keyword `envelope_wavenumber` of `Simulation`,
  `random_solenoidal_velocity_spectral!` and `random_scalar_spectral!` is now `peak_shell`,
  default 2. The old default peaked at shell √2 on a box of side 2π and in the wrong shells on any
  other box, and it threw on a box much smaller than 1.
- With a given viscosity and kinetic energy, the predicted dissipation rate is no longer limited to
  [1e-30, 1e30] in the user's units, a root outside which was returned as that limit without an
  error. The warm-up's stationarity test no longer calls any series with a mean below 1e-30 flat.
- Breaking: `fields_modified!`, `particles_modified!`, `restart!` and the `deposit!(sim)` method are
  removed. A run is changed (a new viscosity, a reseeded field, moved tracers) by building a new
  `Simulation` that adopts its state and tracers:
  `Simulation(domain; state, particles = ParticleTracking(tracers; …))` takes the arrays without
  copying, measures them, and starts its clock at zero.
- Breaking: a `state` given to `Simulation` must hold the spectrum of a real field. One whose
  conjugate pairs disagree is refused with an `ArgumentError` that names `reality_projection!` as the
  repair; before, it was accepted, and the first step projected the violation away.

## 0.1.1 — 2026-11-02

The two-peak scalar mixing example now includes a 512³ run and its video, GH200 Grace Hopper
timings for the 192³ runs, and the call that releases GPU memory under CUDA. The package itself is
unchanged.

## 0.1.0 — 2026-10-22

The first release: a pseudospectral direct numerical simulation of homogeneous isotropic turbulence
on a triple-periodic box, with one incompressible velocity field and one passive scalar, each
optionally forced; interchangeable integrating-factor time stepping; Lagrangian tracers with field
sampling along their trajectories; HDF5 checkpoints; and CPU, CUDA and ROCm backends through
GBGPeriodicFields. It is installed by name from the fleet's registry, GBGRegistry, which brings
GBGPeriodicFields with it.
