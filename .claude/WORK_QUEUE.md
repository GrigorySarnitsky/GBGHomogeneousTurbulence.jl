# Work queue

## From the last review

- [ ] 2026-10-04-documentation-review-01-006 The per-scheme update formulas of the particle schemes Heun and AdamsBashforth are homed in the generic advect! docstring, and the scheme docstrings defer to it. The rule puts per-scheme specifics in the scheme's own docstring, and the field side does that: IFLowStorageRK3/IFHeun/IFSSPRK3 carry their own formulas, step! none. — `src/Particles.jl` (interpolate_at_particles!) "([`ParticleIntegratorBuffers`](@ref)); the formula is given with [`advect!`](@ref)."
- [ ] 2026-12-14-documentation-review-01-051 Code blocks on three built pages carry lines too long for the content column, so the block scrolls sideways even at the widest layout. Measured in headless Chromium at a 1400 px window, where the article is 816 px wide: the code element's scrollWidth exceeds its clientWidth (965/812, 898/812, 898/812 and 1267/812 on the example page, and 830/812 on the Particles API page and on the observables-cache page). Lines of about 94 characters or more overflow. — `docs/src/examples/two_peak_scalar_mixing.md` (Two-peak scalar mixing / Preparing the velocity field) "function write_stationary_run(; file_name_write, grid_points_per_axis, element_type, array_family)"
- [ ] 2026-12-14-documentation-review-02-138 These code lines are longer than the rendered code column, which holds about 91 monospace characters on a page body. They scroll horizontally on a desktop-width page. In the example page, the trailing comments, the long call arguments and the ffmpeg line can all be hand-wrapped. — `docs/src/api/Particles.md` (Particles / Wiring tracers into a run) "trail = velocity_at_particles_trail(sim.cache)   # throws if the tracers moved since it was stored"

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













