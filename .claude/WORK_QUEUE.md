# Work queue

## From the last review

- [ ] 2026-10-04-documentation-review-01-005 Symbols and terms the notation page binds are reused for another concept or replaced by a synonym: τ also names the autocorrelation lag; N also counts registers; f also names the Nyquist fraction; the tracer position is written x instead of X; the injection rate is both ε_inj and ε_target on one page; and 'iteration' is defined as 'a step plus the deposit', not the vocabulary row's timestep choice + step + deposit + tracer push. — `docs/src/validation.md` (Validation — code-to-code comparison against TurTLE / Results / Lagrangian velocity autocorrelation, ``\rho_u(s)``) "### Lagrangian velocity autocorrelation, ``\rho_u(\tau)``"
- [ ] 2026-10-04-documentation-review-01-006 The per-scheme update formulas of the particle schemes Heun and AdamsBashforth are homed in the generic advect! docstring, and the scheme docstrings defer to it. The rule puts per-scheme specifics in the scheme's own docstring, and the field side does that: IFLowStorageRK3/IFHeun/IFSSPRK3 carry their own formulas, step! none. — `src/Particles.jl` (interpolate_at_particles!) "([`ParticleIntegratorBuffers`](@ref)); the formula is given with [`advect!`](@ref)."
- [ ] 2026-12-14-documentation-review-01-051 Code blocks on three built pages carry lines too long for the content column, so the block scrolls sideways even at the widest layout. Measured in headless Chromium at a 1400 px window, where the article is 816 px wide: the code element's scrollWidth exceeds its clientWidth (965/812, 898/812, 898/812 and 1267/812 on the example page, and 830/812 on the Particles API page and on the observables-cache page). Lines of about 94 characters or more overflow. — `docs/src/examples/two_peak_scalar_mixing.md` (Two-peak scalar mixing / Preparing the velocity field) "function write_stationary_run(; file_name_write, grid_points_per_axis, element_type, array_family)"
- [ ] 2026-12-14-documentation-review-02-130 Glyphs that the notation page binds to one quantity are reused for another in docstrings, without a local rebinding: k (turbulent kinetic energy) as the Adams step count, lambda (Taylor microscale) as a compression rate, and kappa_p as both a shell index and a wavenumber. — `src/ParticlePropagator.jl` (ABM) "The ``k``-step Adams–Bashforth–Moulton predictor–corrector advances the tracer positions to order" — waits on the owner's answer: `gbg answer 2026-12-14-documentation-review-02-130-code "<option>"`
- [ ] 2026-12-14-documentation-review-02-131 Docstrings carry design rationale and implementation internals that belong in comments or ARCHITECTURE.md, ahead of or in place of what the user needs. — `src/Observables.jl` (max_speed) "!!! note "Why this observable alone has a cached form"" — waits on the owner's answer: `gbg answer 2026-12-14-documentation-review-02-131-code "<option>"`
- [ ] 2026-12-14-documentation-review-02-132 Module docstrings carry prose beyond the map, restating facts whose homes are the member docstrings. In Observables the restatement conflicts with the home. — `src/Observables.jl` (Observables) "None dealiases first: the quadratic reductions are exactly alias-free when the dealiasing leaves" — waits on the owner's answer: `gbg answer 2026-12-14-documentation-review-02-132-code "<option>"`
- [ ] 2026-12-14-documentation-review-02-137 The validation page's window length in turnovers doesn't match the stated time units and mean k/epsilon. — `docs/src/validation.md` (Validation — code-to-code comparison against TurTLE / The physics point) "18,400 steps = 36.8 time units ≈ 14.9 ``k/\varepsilon``" — waits on the owner's answer: `gbg answer 2026-12-14-documentation-review-02-137-code "<option>"`
- [ ] 2026-12-14-documentation-review-02-138 These code lines are longer than the rendered code column, which holds about 91 monospace characters on a page body. They scroll horizontally on a desktop-width page. In the example page, the trailing comments, the long call arguments and the ffmpeg line can all be hand-wrapped. — `docs/src/api/Particles.md` (Particles / Wiring tracers into a run) "trail = velocity_at_particles_trail(sim.cache)   # throws if the tracers moved since it was stored"
- [ ] 2026-12-14-documentation-review-02-140 These display formulas put two equations on one line, either behind \qquad or in a second aligned column. That is the packing the rule names: a display block does not wrap, so a pair that fits at desktop width scrolls on a narrow viewport. Writing each equation on its own row (in aligned or gathered) removes the risk. — `src/Forcing.jl` (StochasticOU) "\\qquad \\alpha = e^{-\\Delta t / T_{\\mathrm{L}}}," — waits on the owner's answer: `gbg answer 2026-12-14-documentation-review-02-140-code "<option>"`
- [ ] 2026-12-14-documentation-review-02-149 The wavenumber symbol is never bound on the page. Its first appearance is as an argument of the forcing rate, and later uses write the magnitude kappa and the mode kappa = 0, but no sentence says that boldsymbol kappa is the wavenumber vector and kappa its magnitude. The velocity, vorticity and scalar symbols are likewise introduced only by context (u x omega 'over the cached vorticity', the flux u varphi), never bound in words. — `src/Generator.jl` (ResolvedGenerator) "`velocity_rate`, `scalar_rate` — each field's steady linear forcing rate $A(\boldsymbol{\kappa})$, as its forcing's" — waits on the owner's answer: `gbg answer 2026-12-14-documentation-review-02-149-code "<option>"`
- [ ] 2026-12-14-documentation-review-02-161 The page uses 'iteration' and 'step' (including 'particle step') as package terms of the run's time loop without defining either or saying whether they differ. A cold reader cannot tell whether an iteration is one time step, and so cannot tell when the 'current between iterations' reads hold. — `src/Particles.jl` (Tracers) "then advances them with the fields and records the Lagrangian velocity each iteration, so both reads below are current between iterations"
- [ ] 2026-12-14-documentation-review-02-166 In the IFLowStorageRK3 and IFSSPRK3 docstrings, the substep interval δt is bound in plain language, but the step Δt used in the displayed formulas is bound nowhere. A reader is left to guess how δt and Δt relate. Only IFHeun binds Δt ('over the step Δt'). — `src/Propagator.jl` (IFLowStorageRK3) "over a substep interval $\delta t$" — waits on the owner's answer: `gbg answer 2026-12-14-documentation-review-02-166-code "<option>"`

## API shaped by the tests (review of 2026-11-14)

Pieces of the package that a run through `Simulation` never needs and only the tests exercise.
Each needs a ruling: remove it, or name the real use it serves.

- `VarianceController`'s fallback turnover time, from a placeholder value, reached only when the
  controller is built directly on a domain (`src/Forcing.jl:853`).
- The check for a scalar missing from the buffers or the cache (`src/Propagator.jl:791`).
- The checks for a state lacking the forcing's part (`src/Forcing.jl:1201`, `:1390`).
- `new_tensor_field_spectral`: exported, called by nothing but three tests.

Behind the middle two: whether assembling a run piece by piece and driving it by hand is a
supported use at all. Only `Simulation` and the tests do it today.

## Code the owner asked for







