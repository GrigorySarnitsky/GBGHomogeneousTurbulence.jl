# Documentation Review — 2026-12-14-documentation-review-02

!!! info "Written by AI, not regularly reviewed"
    This page is written by AI and is not reviewed regularly by a human.

Run `2026-12-14-documentation-review-02` of `GBGHomogeneousTurbulence`, by GBGCodingTools 2.7.0, from commit `6002e5fe`.

It ran to the end. It launched 43 agent(s), with the bound readers, and made 1 of 1 fix pass(es). 43 line(s) went to the work queue, under the heading the end-of-turn hook does not count.

| Stage | Pass | Agents | Cache write | Cache read | Input | Output |
|---|---|---|---|---|---|---|
| find | 0 | 13 | 1179154 | 12496454 | 204 | 144986 |
| verify | 1 | 30 | 1635134 | 8466327 | 336 | 88241 |

Tokens, summed from each agent's transcript by `gbg run cost`.

## Not judged — 1

No reader of this package was given what these need. Nothing below says anything about them.

- RULE.DOC.COORD_FREE needs a differential_geometry reader and GBGHomogeneousTurbulence declares none, so nobody judges it

## Findings — 176

### 2026-10-04-documentation-review-01-004  The notation page reserves κ_max for the resolved-band edge and κ_max^ret for the retained edge, but some docstrings write bare κ_max for the retained edge, and others introduce synonyms (κ_max^res, κ_eff) for the resolved edge.

Rule: `RULE.DOC.ONE_NOTATION`.  
Reported by `full`, decided by an agent; carried over from an earlier run, which left it open.

notation.md rows: κ_max^ret 'retained-band edge ... prices the advective-CFL step'; κ_max 'resolved-band edge ... equals the retained edge for the sharp strategies, 4/5 of Nyquist for HouLi'. kinetic_energy's alias condition and recommended_cfl's 1/κ_max scaling are about the retained band (HouLi 'out to the Nyquist'), where retained ≠ resolved.

**Fix.** Write κ_max^ret where the retained edge is meant (alias condition, CFL scaling); use bare κ_max, not κ_max^res or κ_eff, for the resolved edge.

- `src/Observables.jl`:75  (kinetic_energy)
- `src/Propagator.jl`:848  (recommended_cfl)
- `src/SimulationDomain.jl`:430  (max_resolved_wavenumber)
- `docs/src/validation.md`:41  (Validation — code-to-code comparison against TurTLE / The physics point)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-005  Symbols and terms the notation page binds are reused for another concept or replaced by a synonym: τ also names the autocorrelation lag; N also counts registers; f also names the Nyquist fraction; the tracer position is written x instead of X; the injection rate is both ε_inj and ε_target on one page; and 'iteration' is defined as 'a step plus the deposit', not the vocabulary row's timestep choice + step + deposit + tracer push.

Rule: `RULE.DOC.ONE_NOTATION`.  
Reported by `full`, decided by an agent; carried over from an earlier run, which left it open.

notation.md: τ = eddy-turnover time (and RK substep, already flagged as a double use); N = grid points per side; f = body forcing; X(t) = tracer position, 'capitalised, to keep it distinct from the Eulerian coordinate x'; ε_target = the injection rate a ConstantPower holds; Vocabulary 'iteration' includes the tracer push and is 'wider than a step'.

**Fix.** Use a fresh glyph for the lag (e.g. s or Δ), for the register count and for the fraction (f_res, as max_resolved_wavenumber does); write X for tracer positions; use ε_target throughout; define iteration only by reference to the vocabulary row.

- `docs/src/validation.md`:122  (Validation — code-to-code comparison against TurTLE / Results / Lagrangian velocity autocorrelation, ``\rho_u(s)``)
- `src/Propagator.jl`:255  (IFLowStorageRK3)
- `src/SimulationRun.jl`:320  (Simulation)
- `docs/ARCHITECTURE.md`:490  (Architecture / 4. Modules / 4.6 `Particles` and `ParticlePropagator` — Lagrangian instruments)
- `docs/src/validation.md`:33  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/src/validation.md`:152  (Validation — code-to-code comparison against TurTLE / Results / Robustness across forcings: the Linear (Lundgren) pair)
- `src/State.jl`:89  (ResolvedFields)
- `src/Observables.jl`:279  (max_speed)
- `docs/src/validation.md`:127  (Validation — code-to-code comparison against TurTLE / Results / Lagrangian velocity autocorrelation, ``\rho_u(s)``)
- `docs/ARCHITECTURE.md`:473  (Architecture / 4. Modules / 4.5 `Propagator` — the map that advances the state in time)
- `docs/ARCHITECTURE.md`:473  (Architecture / 4. Modules / 4.5 `Propagator` — the map that advances the state in time)
- `docs/ARCHITECTURE.md`:473  (Architecture / 4. Modules / 4.5 `Propagator` — the map that advances the state in time)
- `docs/ARCHITECTURE.md`:473  (Architecture / 4. Modules / 4.5 `Propagator` — the map that advances the state in time)
- `docs/src/notation.md`:19  (Notation / Conventions)
- `docs/src/notation.md`:20  (Notation / Conventions)
- `docs/src/notation.md`:40  (Notation / Physical variables)
- `docs/src/notation.md`:41  (Notation / Physical variables)
- `docs/src/notation.md`:113  (Notation / Numerics)
- `docs/src/observables_cache.md`:101  (The observables cache / 1. The design / 1.2 What the cache holds)
- `docs/src/observables_cache.md`:358  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/src/observables_cache.md`:383  (The observables cache / 2. The system / 2.5 Three points the table alone does not settle)
- `docs/src/observables_cache.md`:383  (The observables cache / 2. The system / 2.5 Three points the table alone does not settle)
- `src/Forcing.jl`:1147  (StochasticOU)
- `src/Forcing.jl`:1258  (StochasticOUState)
- `src/Observables.jl`:271  (max_speed)
- `src/Observables.jl`:552  (integral_length)
- `src/Propagator.jl`:821  (recommended_cfl)
- `docs/src/observables_cache.md`:383  (The observables cache / 2. The system / 2.5 Three points the table alone does not settle)
- `src/Observables.jl`:190  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:190  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:190  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:198  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:198  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:198  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:199  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:200  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:201  (kinetic_energy_and_dissipation_below_scale)
- `docs/src/observables_cache.md`:384  (The observables cache / 2. The system / 2.5 Three points the table alone does not settle)
- `src/Observables.jl`:191  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:192  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:202  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:203  (kinetic_energy_and_dissipation_below_scale)
- pass 1: verifier `NOT_FIXED` — the verifier said MADE_WORSE, but its quote is not in the text; read as NOT_FIXED

### 2026-10-04-documentation-review-01-006  The per-scheme update formulas of the particle schemes Heun and AdamsBashforth are homed in the generic advect! docstring, and the scheme docstrings defer to it. The rule puts per-scheme specifics in the scheme's own docstring, and the field side does that: IFLowStorageRK3/IFHeun/IFSSPRK3 carry their own formulas, step! none.

Rule: `RULE.DOC.ONE_HOME`.  
Reported by `full`, decided by an agent; carried over from an earlier run, which left it open.

Heun: 'the formula is given with advect!'; AdamsBashforth: 'the update formula is given with advect!'; advect! carries both display formulas ('Under Heun ...', 'Under AdamsBashforth ...'). step! carries no scheme formula; each AbstractIntegrator docstring carries its own.

**Fix.** Move the Heun display formula into Heun's docstring and the Adams–Bashforth update into AdamsBashforth's, and have advect! link to the scheme docstrings as step! does.

- `src/Particles.jl`:291  (interpolate_at_particles!)
- `src/Particles.jl`:388  (ParticleTrail)
- `src/Particles.jl`:502  (Particles)
- pass 1: verifier `NOT_FIXED` — the verifier said FIXED, but its quote is not in the text; read as NOT_FIXED

### 2026-10-04-documentation-review-01-009  Some home docstrings are out of the identity → when-to-use → arguments → formula → citation → caveats order. Tracers opens with an implementation remark (keyword dispatch) before its identity sentence. dissipation puts its when-to-use guidance after # Arguments. VarianceController places the thermostat-analogy rationale and its inline citations ahead of # Arguments.

Rule: `RULE.DOC.HOME_ORDER`.  
Reported by `full`, decided by an agent; carried over from an earlier run, which left it open.

Tracers line 1 of the docstring body is the parenthetical about one method / keywords not dispatching, and the identity 'A set of Lagrangian tracers' follows. dissipation: '# Arguments' list, then 'Two routes reach the same rate; take the one whose input is already in hand.' VarianceController: Berendsen et al. 1984 / Nosé 1984 / Hoover 1985 discussion precedes '# Arguments'. That discussion is design rationale, which HOME_ORDER excludes.

**Fix.** Lead Tracers with its identity and move the dispatch remark to a # comment; move dissipation's route guidance above # Arguments; move VarianceController's thermostat analogy to ARCHITECTURE (or after the arguments as a citation-backed note).

- `src/Particles.jl`:52  (Tracers)
- `src/Observables.jl`:117  (dissipation)
- `src/Forcing.jl`:740  (VarianceController)  — **the text here has moved and was not found again**
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-014  The page contradicts itself about what `using GBGHomogeneousTurbulence` brings into scope, and it never says how to reach the Phenomenology module. It states that the umbrella brings 'everything' into scope, but it also states that Phenomenology is not re-exported, and its only hint is 'reach it opt-in'.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api`, decided by an agent; carried over from an earlier run, which left it open.

The intro says Phenomenology 'is not re-exported (reach it opt-in)'. Two sentences later it says '`using GBGHomogeneousTurbulence` brings everything into scope'. The Phenomenology entry repeats 'opt-in' and 'not re-exported by the umbrella', and no sentence on the page shows the statement that loads it.

**Fix.** Change 'everything' to 'the public surface of the listed submodules'. State how to load Phenomenology once, for example by naming the `using` statement that brings it into scope.

- `docs/src/api.md`:3  (API overview)
- `docs/src/api.md`:3  (API overview)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-016  The module docstring uses the package terms 'epochs', 'deposit' and 'tracer push' in its opening list and contract paragraphs before it says what any of them is; epoch is defined only three paragraphs later, the push never on the module map.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Cache`, decided by an agent; carried over from an earlier run, which left it open.

A cold reader meets 'epochs' and 'the next deposit' in the operations list; the sentence 'The cache keeps one epoch counter per dynamical factor' and 'The field slots are filled by deposit!' come after. 'Push' is never glossed on the page as the tracer advance by advect!.

**Fix.** Define epoch and deposit in the module docstring's identity paragraph (or reorder so the epoch paragraph precedes the list), and gloss the push as the tracer advance at first use.

- `src/Cache.jl`:13  (Cache)
- `src/Cache.jl`:16  (Cache)
- `src/Cache.jl`:33  (Cache)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-017  Several package-internal nouns are used and never defined anywhere on the page: 'point-value section', 'stage recoveries', 'the clock', 'the statistics', 'sanctioned push', 'history-keeping announcement'.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Cache`, decided by an agent; carried over from an earlier run, which left it open.

None of these nouns is glossed in a clause or linked to a definition; each assumes the reader knows the module's internals (what a section is, what a stage recovery is, which clock, which statistics).

**Fix.** Replace each with plain words (an M-by-3 array of point values; the intermediate physical-space fields of each stage; the run's step counter; the caller's statistics) or link a definition.

- `src/Cache.jl`:83  (ObservablesCache)
- `src/Cache.jl`:108  (ObservablesCache)
- `src/Cache.jl`:33  (Cache)
- `src/Cache.jl`:248  (velocity_at_particles_trail)
- `src/Cache.jl`:421  (Cache)
- `docs/ARCHITECTURE.md`:2260  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2775  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3309  (Architecture / 11. Decision log)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-018  Symbols are used without a plain-language binding at first use: $t_n$ and $\boldsymbol{X}$ in both docstrings that write the particle velocity, and $M$ in the ObservablesCache docstring.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-Cache`, decided by an agent; carried over from an earlier run, which left it open.

Neither docstring says that $\boldsymbol{X}$ is the tracer position or that $t_n$ is the current time instant; in ObservablesCache $M$ is never tied to number_of_particles (velocity_at_particles binds M, but only later and in another docstring).

**Fix.** Bind each at first use: 'at the tracer positions $\boldsymbol{X}$ at the current time $t_n$', and '$M$ = number_of_particles'.

- `src/Cache.jl`:67  (ObservablesCache)
- `src/Cache.jl`:83  (ObservablesCache)
- `src/Cache.jl`:248  (velocity_at_particles_trail)
- `docs/ARCHITECTURE.md`:236  (Architecture / 4. Modules / 4.1 `State` and `SimulationDomain` — the field and the frame it lives on)
- `docs/ARCHITECTURE.md`:236  (Architecture / 4. Modules / 4.1 `State` and `SimulationDomain` — the field and the frame it lives on)
- `docs/ARCHITECTURE.md`:1718  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2257  (Architecture / 11. Decision log)
- `docs/src/notation.md`:42  (Notation / Physical variables)
- `docs/src/observables_cache.md`:329  (The observables cache / 2. The system / 2.3 Transforms and arrays)
- `docs/src/observables_cache.md`:356  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/src/observables_cache.md`:356  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/ARCHITECTURE.md`:2260  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2775  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3309  (Architecture / 11. Decision log)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-019  A verbless noun phrase serves as a label before a colon, and an appositive hangs off a clause it does not describe.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@api-Cache`, decided by an agent; carried over from an earlier run, which left it open.

'The checked read of ... slot:' has no verb (a label-colon tag); 'a history-keeping announcement' is in apposition to 'the particles epoch' grammatically, but is meant to describe the push.

**Fix.** 'This is the checked read of ... slot: it serves ...'; 'advect! moves the particles epoch itself, and, unlike this verb, its announcement keeps the history: the push extends it.'

- `src/Cache.jl`:248  (velocity_at_particles_trail)
- `src/Cache.jl`:421  (Cache)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-021  Symbols appear in formulas before the page binds them: VarianceController's display formula uses k_infinity, G and t_ell, which are bound only later in its Arguments list; Linear uses k_band in its rate formula without saying what it is (first defined later, in ConstantPower and band_energy_fraction).

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-Forcing`, decided by an agent; carried over from an earlier run, which left it open.

Line order in the page: the VarianceController display formula 'G[k(t) - k_\infty]/t_\ell' comes before '`target` — the whole-field variance $k_\infty$', '`gain = 1` — the dimensionless gain $G$' and the turnover_time entry. Linear's 'A = \varepsilon/(2 k_{\mathrm{band}})' is the page's first k_band and is not glossed there.

**Fix.** Bind k_infinity, G and t_ell in a clause right after the display formula; in Linear say 'with k_band the kinetic energy held in the forced band'.

- `src/Forcing.jl`:740  (VarianceController)
- `src/Forcing.jl`:616  (Linear)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-024  The package's term 'field sampling' is used without saying where the field is sampled; a cold reader cannot tell whether it means sampling at the Lagrangian particle positions, at fixed probes, or on sub-grids, and the follow-up 'the values sampled from it' does not resolve it.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-GBGHomogeneousTurbulence`, decided by an agent; carried over from an earlier run, which left it open.

Nothing on the page binds what is sampled or at which points; the sentence that follows refers back to 'the values sampled from it' without saying where.

**Fix.** Say where: 'with Lagrangian particle tracking and sampling of the fields along the particle trajectories.'

- `docs/src/api/GBGHomogeneousTurbulence.md`  — **the text here has moved and was not found again**
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-025  Several package terms of art are used without a defining clause or link on this page; a cold reader cannot tell what they mean: the 'deposit' at which the iteration closes, the observables cache with its 'vorticity slot' and 'velocity slot', 'assembly scratch', and 'stage hooks'.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Generator`, decided by an agent; carried over from an earlier run, which left it open.

Nothing on the page says what 'the deposit' is or when it happens. 'Observables cache' and its 'slots' are named in the ResolvedGenerator docstring, but neither is defined or linked there. 'Assembly scratch' gets its first gloss only in the ResolvedGenerator docstring, after the module map has used it.

**Fix.** Define each term in a clause at its first use (e.g. 'the deposit, where the step's observables are written to the cache'), or @ref-link it to its definition.

- `src/Generator.jl`:27  (Generator)
- `src/Generator.jl`:237  (ResolvedGenerator)
- `src/Generator.jl`:20  (Generator)
- `src/Generator.jl`:287  (ResolvedGenerator)
- `docs/ARCHITECTURE.md`:1760  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2114  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2988  (Architecture / 11. Decision log)
- `docs/src/notation.md`:35  (Notation / Physical variables)
- `docs/src/observables_cache.md`:304  (The observables cache / 2. The system / 2.3 Transforms and arrays)
- `docs/src/observables_cache.md`:361  (The observables cache / 2. The system / 2.4 What it caches)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-027  Some symbols are used without being bound: $N$ in the resident $N^{3}$ cost, the bold forcing $\boldsymbol{f}$ in the momentum equation, and $L$ (and $u'$) in the Reynolds-number formula. The text calls $L$ only 'the shipped' value and never says which length it is.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-Generator`, decided by an agent; carried over from an earlier run, which left it open.

Nowhere on the page is N said to be the grid points per axis, f the forcing per unit mass, or L the box side.

**Fix.** Bind each symbol in a clause at its first use: 'N the grid points per axis', 'f the forcing', 'L the box side'.

- `src/Generator.jl`:477  (velocity_rhs!)
- `docs/ARCHITECTURE.md`:280  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `src/Generator.jl`:49  (FlowConditions)
- `docs/ARCHITECTURE.md`:266  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/src/notation.md`:52  (Notation / Parameters)
- `docs/ARCHITECTURE.md`:1102  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1102  (Architecture / 11. Decision log)
- `docs/src/validation.md`:31  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/ARCHITECTURE.md`:3470  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3477  (Architecture / 11. Decision log)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-028  Several identity and section-intro sentences have no main verb. They are noun phrases followed by a dash or comma.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@api-Generator`, decided by an agent; carried over from an earlier run, which left it open.

Read aloud, none of these is a sentence. 'X as Y' and 'X — list' carry no finite main verb.

**Fix.** Give each one a subject and a verb, e.g. 'Holds the flow's generator as one value a scheme can hold' or 'Returns the parameters of the velocity's exact linear subflow over a substep τ'.

- `src/Generator.jl`:228  (ResolvedGenerator)
- `src/Generator.jl`:542  (velocity_integrating_factor)
- `src/Generator.jl`:575  (scalar_integrating_factor)
- `docs/src/api/Generator.md`:19  (Generator / The generator as one value)
- `docs/src/api/Generator.md`:10  (Generator / Flow conditions)
- `src/Generator.jl`:14  (Generator)
- `docs/src/api/Generator.md`:28  (Generator / The generator protocol)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-031  Package-internal implementation jargon stands unexplained in user-facing argument and method prose: 'lazy reduction weights', 'fused mapped mean', 'pure representation recovery', 'preservation copy', 'traversal'.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Observables`, decided by an agent; carried over from an earlier run, which left it open.

Nothing on the page says what a 'representation recovery' is or why it would need a 'preservation copy'; 'lazy reduction weights' names machinery, not physics.

**Fix.** Say what the reader needs (e.g. 'the domain supplies the |κ|² weights'; 'û is left unchanged'), or move the mechanism to a # comment.

- `src/Observables.jl`:166  (kinetic_energy_and_dissipation)
- `src/Observables.jl`:321  (vorticity_physical!)
- `src/Observables.jl`:437  (derivative_skewness)
- `docs/ARCHITECTURE.md`:360  (Architecture / 4. Modules / 4.3 `Observables` — the measured functions of the state)
- `docs/ARCHITECTURE.md`:1076  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1652  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3316  (Architecture / 11. Decision log)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-033  'Box units' and the symbols built on it are unbound: $\tilde{k}$ appears with no definition, $\tilde{\nu}$ is glossed only as 'the viscosity in box units', and 'box units' themselves (the scaling by L and ε) are never stated.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-Observables`, decided by an agent; carried over from an earlier run, which left it open.

The relation Re_λ = k̃√((20/3)Re_box) is uncheckable without k̃ = k/(εL)^{2/3}; the page never gives it.

**Fix.** Bind the box units once: lengths in L, velocities in (εL)^{1/3}, so ν̃ = ν/(ε^{1/3}L^{4/3}), k̃ = k/(εL)^{2/3}.

- `src/Observables.jl`:600  (reynolds_box)
- `src/Observables.jl`:599  (reynolds_box)
- `src/Observables.jl`:636  (reynolds_taylor)
- `docs/ARCHITECTURE.md`:44  (Architecture / 1. Identity)
- `docs/ARCHITECTURE.md`:46  (Architecture / 1. Identity)
- `docs/ARCHITECTURE.md`:434  (Architecture / 4. Modules / 4.4 `Forcing` — the source)
- `docs/ARCHITECTURE.md`:573  (Architecture / 4. Modules / 4.7 `SimulationRun` — the front door)
- `docs/ARCHITECTURE.md`:916  (Architecture / 9. Invariants — the deliberate absences)
- `docs/ARCHITECTURE.md`:3204  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3204  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3204  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3204  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3204  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3204  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3204  (Architecture / 11. Decision log)
- `docs/src/api/Forcing.md`:40  (Forcing / The stationary-state model)
- `docs/src/notation.md`:21  (Notation / Conventions)
- `docs/src/notation.md`:98  (Notation / Derived scales)
- `src/Forcing.jl`:66  (Forcing)
- `src/Forcing.jl`:774  (VarianceController)
- `src/Forcing.jl`:968  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:968  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:968  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:1029  (band_energy_fraction)
- `src/Forcing.jl`:1029  (band_energy_fraction)
- `src/Observables.jl`:601  (reynolds_box)
- `src/Observables.jl`:637  (reynolds_taylor)
- `src/SimulationRun.jl`:302  (Simulation)
- `src/SimulationRun.jl`:302  (Simulation)
- `src/SimulationRun.jl`:302  (Simulation)
- `src/SimulationRun.jl`:302  (Simulation)
- `src/SimulationRun.jl`:328  (Simulation)
- `src/SimulationRun.jl`:328  (Simulation)
- `src/SimulationRun.jl`:582  (predicted_stationary_state)
- `src/SimulationRun.jl`:582  (predicted_stationary_state)
- `docs/ARCHITECTURE.md`:3217  (Architecture / 11. Decision log)
- `docs/src/notation.md`:99  (Notation / Derived scales)
- `docs/ARCHITECTURE.md`:3210  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3215  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3255  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3258  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3262  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3268  (Architecture / 11. Decision log)
- `src/Forcing.jl`:968  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:968  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:1029  (band_energy_fraction)
- `src/Observables.jl`:637  (reynolds_taylor)
- `src/SimulationRun.jl`:302  (Simulation)
- `src/SimulationRun.jl`:302  (Simulation)
- `src/SimulationRun.jl`:321  (Simulation)
- `src/SimulationRun.jl`:392  (Simulation)
- `src/SimulationRun.jl`:471  (Simulation)
- `src/SimulationRun.jl`:478  (Simulation)
- `src/SimulationRun.jl`:608  (predicted_stationary_state)
- `src/Forcing.jl`:972  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:973  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:1030  (band_energy_fraction)
- `src/Observables.jl`:638  (reynolds_taylor)
- `src/SimulationRun.jl`:304  (Simulation)
- `src/SimulationRun.jl`:305  (Simulation)

### 2026-10-04-documentation-review-01-034  Symbols used in a docstring before (or without) being bound there: $\kappa_{\max}$, $N$ and $L$ in kinetic_energy's alias condition; $\kappa_{\max}\eta$ in reynolds_box; $L$ and $\kappa_n$ in energy_spectrum's shell width.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-Observables`, decided by an agent; carried over from an earlier run, which left it open.

κ_max (the retained cutoff wavenumber), N (grid points per side) and L (box side) are first bound only further down the page in a different docstring (kinetic_energy_and_dissipation_below_scale), if at all; κ_max is never bound.

**Fix.** Bind at first use: 'with N grid points per side of a box of side L and κ_max the largest retained wavenumber'.

- `src/Observables.jl`:75  (kinetic_energy)
- `src/Observables.jl`:602  (reynolds_box)
- `src/Observables.jl`:501  (energy_spectrum)
- `docs/ARCHITECTURE.md`:1115  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1115  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1954  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2524  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2712  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3029  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3029  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3029  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3029  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3029  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3082  (Architecture / 11. Decision log)
- `docs/src/api/SimulationDomain.md`:32  (SimulationDomain / Dealiasing strategies)
- `docs/src/notation.md`:99  (Notation / Derived scales)
- `docs/src/notation.md`:117  (Notation / Numerics)
- `docs/src/notation.md`:154  (Notation / Vocabulary)
- `docs/src/validation.md`:41  (Validation — code-to-code comparison against TurTLE / The physics point)
- `src/SimulationDomain.jl`:436  (SimulationDomain)
- `docs/ARCHITECTURE.md`:3268  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1102  (Architecture / 11. Decision log)
- `docs/src/notation.md`:78  (Notation / Diagnostics)
- `docs/ARCHITECTURE.md`:1127  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3032  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3037  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3078  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3267  (Architecture / 11. Decision log)
- `docs/src/examples/two_peak_scalar_mixing.md`:21  (Two-peak scalar mixing / Preparing the velocity field)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-036  'The eddy-turnover clock' is used in the module map and a section intro before it is defined (it is first given as Δt ε/k only inside kinetic_energy_and_dissipation).

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Observables`, decided by an agent; carried over from an earlier run, which left it open.

A reader of the module map does not know the clock is the accumulated Δt ε/k; 'normalizes the clock' is opaque.

**Fix.** Gloss at first use: 'the eddy-turnover clock (elapsed time in units of k/ε)'.

- `src/Observables.jl`:40  (Observables)
- `docs/src/api/Observables.md`:29  (Observables / The fused energy–dissipation pairs)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-037  The module map names two forcing kinds by package-internal labels ('constant-energy forcing', 'fixed-injection forcing') and an unexplained 'truncating dealiasing band'/'sharp truncations' without saying which strategies they are.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Observables`, decided by an agent; carried over from an earlier run, which left it open.

No forcing is linked or named on the page; the reader cannot map these labels to any type.

**Fix.** Link the forcing types meant, or describe them physically ('a forcing that holds k fixed', 'a forcing injecting a fixed power').

- `src/Observables.jl`:40  (Observables)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-041  Several docstrings use symbols they never bind: the tracer count M (bound only inside the Tracers fields list, used bare in other docstrings), the box side L, the position X, the grid count N, and kappa_max eta in the Heun caveat.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-Particles`, decided by an agent; carried over from an earlier run, which left it open.

advect! writes positions as X and wraps into [0, L) without saying X is the tracer positions or L the box side; ParticleIntegratorBuffers and the point-value allocators use M with no binding in their own docstrings; Heun's caveat measures at N = 16-32 and N = 128 without saying N is grid points per axis, then asks to read N as kappa_max eta, neither bound.

**Fix.** Bind each at first use in its docstring: X the tracer positions, L the box side length, M the number of tracers, N the grid points per axis, kappa_max the largest resolved wavenumber and eta the Kolmogorov length.

- `src/Particles.jl`:530  (Base.iterate)
- `src/Particles.jl`:379  (ParticleIntegratorBuffers)  — **the text here has moved and was not found again**
- `src/Particles.jl`:650  (time_derivative)
- `src/Particles.jl`:291  (interpolate_at_particles!)
- `src/Particles.jl`:291  (interpolate_at_particles!)
- `src/Particles.jl`:601  (time_derivative!)
- `docs/ARCHITECTURE.md`:2227  (Architecture / 11. Decision log)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-042  Verbless fragments stand as sentences in running prose.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@api-Particles`, decided by an agent; carried over from an earlier run, which left it open.

Each quoted unit ends with a full stop or colon and has no finite verb; the Heun parenthetical strings noun phrases ('floor ... against time error ...') without a verb.

**Fix.** Give each a subject and verb: 'The module tracks Lagrangian particles; today it provides the massless tracer:', 'The one value has two consumers:', 'The family has two members today:', 'at N = 128 the floor is ... against a time error of ...'.

- `src/Particles.jl`:15  (Particles)
- `src/Particles.jl`:19  (Particles)
- `src/Particles.jl`:276  (interpolate_at_particles!)
- `src/Particles.jl`:291  (interpolate_at_particles!)
- `src/Particles.jl`:291  (interpolate_at_particles!)
- `src/Particles.jl`:291  (interpolate_at_particles!)
- `src/Particles.jl`:392  (ParticleTrail)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-044  Section introductions and some docstring openings are verbless noun phrases, not sentences.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@api-Propagator`, decided by an agent; carried over from an earlier run, which left it open.

Each has no finite verb; the page heads three of its four sections with such a fragment.

**Fix.** Give each a subject and verb, e.g. 'This section documents one in-place step ... and the deposit that closes the iteration.'

- `docs/src/api/Propagator.md`:39  (Propagator / Time stepping)
- `docs/src/api/Propagator.md`:49  (Propagator / Timestep ceiling)
- `docs/src/api/Propagator.md`:26  (Propagator / Step scratch)
- `docs/src/api/Propagator.md`:10  (Propagator / Integrator schemes)
- `src/Propagator.jl`:26  (Propagator)
- `src/Propagator.jl`:437  (IFHeun)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-045  The IFLowStorageRK4 cost paragraph is one run-on sentence chained by dashes and a colon, starting as a fragment hanging off the display.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@api-Propagator`, decided by an agent; carried over from an earlier run, which left it open.

The span from 'a factor 1.93' through 'as its docstring records' carries five clauses joined by dashes; 'at 5/3 the nonlinear evaluations' has no verb and the claim of 16% more time per compute is buried mid-run.

**Fix.** Rewrite as three or four sentences: the stability gain, the measured cost, the net gain, the accuracy consequence for tracers.

- `src/Propagator.jl`:291  (IFLowStorageRK4)
- `docs/ARCHITECTURE.md`:2585  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2585  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2963  (Architecture / 11. Decision log)
- `docs/src/notation.md`:119  (Notation / Numerics)
- `src/Propagator.jl`:226  (IFLowStorageRK3)
- `src/Propagator.jl`:533  (IFSSPRK3)
- `src/Propagator.jl`:843  (recommended_cfl)
- `src/Propagator.jl`:843  (recommended_cfl)
- `docs/ARCHITECTURE.md`:2597  (Architecture / 11. Decision log)
- `src/Propagator.jl`:839  (recommended_cfl)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-046  Symbols N, L and kappa are used unbound, and N is bound to two different meanings on the same page.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-Propagator`, decided by an agent; carried over from an earlier run, which left it open.

N is bound once as a register count, then reused unbound as grid points per axis; L (box side) is never named; kappa and kappa_max (wavenumber magnitude, largest retained wavenumber) are never bound on the page; widehat N additionally denotes the right-hand side.

**Fix.** Bind N as grid points per axis and L as box side at first grid use; write the 2N count without reusing N (or say 'Williamson's 2N-storage label'); bind kappa as wavenumber magnitude and kappa_max as the largest retained one.

- `src/Propagator.jl`:255  (IFLowStorageRK3)
- `src/Propagator.jl`:768  (deposit!)
- `src/Propagator.jl`:822  (recommended_cfl)
- `src/Propagator.jl`:563  (IFSSPRK3)
- `docs/ARCHITECTURE.md`:2260  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2775  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3309  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2502  (Architecture / 11. Decision log)
- `src/SimulationRun.jl`:323  (Simulation)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-054  Package terms of art are used without definition on this page: 'the generator' (twice), 'the sharp strategies' (the page defined mask/shift families, and 'sharp' cuts across them: HouLi is a mask but not sharp, PhaseShift is a shift and sharp), 'pass', 'resident complex spectral scalar', 'the random-seed spectrum', 'the empty-shell warnings of the forcing layer'.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-SimulationDomain`, decided by an agent; carried over from an earlier run, which left it open.

A cold reader of this page alone has no referent for 'the generator', 'pass', 'spectral scalar' as a memory unit, 'random-seed spectrum' or 'forcing layer'; none is glossed or @ref-linked. 'Sharp strategies' is introduced only implicitly (TwoThirds and PhaseShift) and conflicts with the defined mask/shift split.

**Fix.** Gloss each in a clause or link it ('the Navier–Stokes right-hand-side assembly', 'every traversal of the spectral array', 'one complex array of one spectral-mode size', 'the sharp-cutoff strategies, TwoThirds and PhaseShift'), or link the generator / initial-condition / forcing objects.

- `docs/src/api/SimulationDomain.md`:57  (SimulationDomain / Band truncation)
- `docs/src/api/SimulationDomain.md`:33  (SimulationDomain / Dealiasing strategies)
- `src/SimulationDomain.jl`:102  (HouLi)
- `src/SimulationDomain.jl`:409  (max_retained_wavenumber)
- `src/SimulationDomain.jl`:534  (truncate_to_band!)
- `docs/ARCHITECTURE.md`:2569  (Architecture / 11. Decision log)
- `src/SimulationDomain.jl`:102  (HouLi)
- `src/SimulationDomain.jl`:103  (HouLi)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-055  Symbols are used without being bound: h_a and Δx_a in the PhaseShift caveat; η in the HouLi caveat and in the band-edge intro, before max_resolved_wavenumber binds it lower on the page; f in the unit_kernel field.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-SimulationDomain`, decided by an agent; carried over from an earlier run, which left it open.

h_a (the displacement along axis a) and Δx_a (the grid spacing along axis a) appear nowhere else; η is first glossed as 'the Kolmogorov (dissipation) microscale' only in max_resolved_wavenumber, after two uses; f and the bracket ⟨·,·⟩ are not bound.

**Fix.** Bind h_a and Δx_a in the caveat ('a displacement h_a along axis a, with grid spacing Δx_a = L/N'); gloss η as the Kolmogorov microscale at its first use; say 'for a field f'.

- `src/SimulationDomain.jl`:168  (PhaseShift)
- `src/SimulationDomain.jl`:118  (HouLi)
- `docs/src/api/SimulationDomain.md`:32  (SimulationDomain / Dealiasing strategies)
- `src/SimulationDomain.jl`:267  (FixedDomain)
- `docs/ARCHITECTURE.md`:1115  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1115  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1954  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2524  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2712  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3029  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3029  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3029  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3029  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3029  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3082  (Architecture / 11. Decision log)
- `docs/src/notation.md`:99  (Notation / Derived scales)
- `docs/src/notation.md`:117  (Notation / Numerics)
- `docs/src/notation.md`:154  (Notation / Vocabulary)
- `docs/src/validation.md`:41  (Validation — code-to-code comparison against TurTLE / The physics point)
- `src/SimulationDomain.jl`:436  (SimulationDomain)
- `docs/ARCHITECTURE.md`:1115  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1115  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1244  (Architecture / 11. Decision log)
- `docs/src/notation.md`:116  (Notation / Numerics)
- `docs/ARCHITECTURE.md`:1127  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3032  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3037  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3078  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3267  (Architecture / 11. Decision log)
- `docs/src/examples/two_peak_scalar_mixing.md`:21  (Two-peak scalar mixing / Preparing the velocity field)
- `docs/ARCHITECTURE.md`:1129  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1131  (Architecture / 11. Decision log)
- `docs/src/validation.md`:43  (Validation — code-to-code comparison against TurTLE / The physics point)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-058  Symbols in formulas are used without being bound anywhere on the page.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-SimulationRun`, decided by an agent; carried over from an earlier run, which left it open.

$\kappa_{\mathrm{Ny}}$ (Nyquist wavenumber) appears only in the HouLi cutoff; $C$ and $u_{\max}$ in the advective rule are never tied to `cfl` and the maximum speed; $\Delta x$ is never called the grid spacing $L/N$; $M$ in the shape `(M, 3)` is never said to be the tracer count; $S$ appears after 'velocity-derivative skewness' without the binding.

**Fix.** Bind each at first use: "$\kappa_{\mathrm{Ny}} = N\pi/L$ the Nyquist wavenumber", "with $C$ the `cfl` coefficient and $u_{\max}$ the maximum speed", "$\Delta x = L/N$ the grid spacing", "the $M\times 3$ positions of the $M$ tracers", "the velocity-derivative skewness $S$".

- `src/SimulationRun.jl`:339  (Simulation)
- `src/SimulationRun.jl`:417  (Simulation)
- `src/SimulationRun.jl`:320  (Simulation)
- `src/SimulationRun.jl`:428  (Simulation)
- `src/SimulationRun.jl`:1521  (StationarityCriterion)

### 2026-10-04-documentation-review-01-059  The cache's vocabulary — 'deposit/deposited', 'Lagrangian sample history', 'epoch', 'fields epoch', 'announced out-of-band mutation', 'seeding deposit' — is used as if known; none is defined on the page before use.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-SimulationRun`, decided by an agent; carried over from an earlier run, which left it open.

The module map reads the run 'through sim.cache' as 'deposited observables' and speaks of 'the cache's Lagrangian sample history'; current_step contrasts the step count with 'the observables cache's epoch' and an 'announced out-of-band mutation' without saying what announcing is or what the epoch is attached to.

**Fix.** Define once in a clause where first used: deposited = the observables the step stores in the cache at its end; sample history = the tracer velocities at earlier steps a multistep particle scheme needs; an announced mutation = a change to the state reported with `fields_modified!` (linked).

- `docs/src/api/SimulationRun.md`  — **the text here has moved and was not found again**
- `src/SimulationRun.jl`:25  (SimulationRun)
- `src/SimulationRun.jl`:929  (current_step)  — **the text here has moved and was not found again**
- `src/SimulationRun.jl`:931  (current_step)  — **the text here has moved and was not found again**
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-061  Tracer- and seeding-machinery terms are used undefined: 'tile count', 'bootstrap', 'fill-aware', 'pre-rescale seed', 'the mask', 'the frame', 'the generator's conditions', 'observation-first loop'.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-SimulationRun`, decided by an agent; carried over from an earlier run, which left it open.

'two of the tile count' assumes a tiling the page never mentions; 'starts from its bootstrap' and 'fill-aware' assume knowledge of how a multistep scheme starts; 'build the frame yourself' calls the domain by an alias the page never introduces; flow_parameters reads ν 'from the generator's conditions' without saying what they are.

**Fix.** Replace each with its plain meaning or define it in a clause: 'the number of spatial tiles the traversal sorts tracers into', 'starts with lower-order steps until its history fills', 'build the domain yourself', 'read from the run's `FlowConditions`'.

- `src/SimulationRun.jl`:428  (Simulation)
- `src/SimulationRun.jl`:311  (Simulation)  — **the text here has moved and was not found again**
- `src/SimulationRun.jl`:1702  (read_simulation)
- `src/SimulationRun.jl`:395  (Simulation)
- `src/SimulationRun.jl`:462  (Simulation)
- `src/SimulationRun.jl`:898  (flow_parameters)  — **the text here has moved and was not found again**
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-062  Mathematical symbols for the fields are set as code spans instead of math, where the same docstring writes them as math elsewhere.

Rule: `RULE.TEX.CODE_SPAN_JULIA`.  
Reported by `withheld@api-SimulationRun`, decided by an agent; carried over from an earlier run, which left it open.

The Fields entry writes `û`, `φ̂` in backticks, while the opening of the same Simulation docstring sets them as $\hat{\boldsymbol{u}}$ and $\hat\varphi$; a bare Unicode ν also appears in running prose outside math.

**Fix.** Write "the evolving $\hat{\boldsymbol{u}}$, $\hat\varphi$" and "under a derived $\nu$".

- `src/SimulationRun.jl`:488  (Simulation)
- `src/SimulationRun.jl`:395  (Simulation)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-064  The noun 'deposit' (the package's end-of-iteration step that fills the observables cache) is used as a term of art before the page defines it or links it; the deposit! link arrives only later, in the admonition.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-State`, decided by an agent; carried over from an earlier run, which left it open.

On a cold read, 'the deposit' is a package concept (what is deposited, when, by whom), and the ResolvedFields gloss of 'iteration' leans on it without defining it.

**Fix.** Bind it at first use, e.g. 'the deposit — the end-of-step write of the observables into the cache, see deposit! —', or link deposit! there.

- `src/State.jl`:89  (ResolvedFields)
- `src/State.jl`:202  (random_solenoidal_velocity_spectral!)  — **the text here has moved and was not found again**
- `src/State.jl`:261  (random_scalar_spectral!)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-078  The Phenomenology entry uses package-structure terms nowhere defined on the page: 'the umbrella', 'include order', 'dependency-light leaf'.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@home`, decided by an agent; carried over from an earlier run, which left it open.

'Umbrella' (the top-level module) and 'leaf' are never introduced, and 'include order' is distinct from the 'build order' named earlier but is not explained.

**Fix.** Say 'not re-exported by the top-level GBGHomogeneousTurbulence module; load it with using …', and drop or explain the include-order remark.

- `docs/src/index.md`:134  (GBGHomogeneousTurbulence.jl / Components)
- `docs/src/index.md`:134  (GBGHomogeneousTurbulence.jl / Components)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-079  Symbols are used before (or without ever) being bound on the page: d_i appears in the integrating-factor row but is bound only later in the Numerics table; Delta x appears in the CFL row and is bound nowhere; kappa_max is used in the Re_box row before the Numerics table defines it; Omega is used in the inner-product row before the spatial-average row binds it; Re_lambda is used in the Re row before its own row.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@notation`, decided by an agent; carried over from an earlier run, which left it open.

The integrating-factor row reads 'a Runge-Kutta stage substep $d_i\Delta t$' long before the row '$A_i, B_i, d_i$ the low-storage Runge-Kutta stage coefficients'; the CFL formula uses $\Delta x$ and no row binds the grid spacing.

**Fix.** Bind each symbol where first used (e.g. 'Delta x = L/N the grid spacing' in the CFL row; 'd_i the stage node increment' in the integrating-factor row), or add rows for Delta x and move first uses after their rows.

- `docs/src/notation.md`:67  (Notation / Spectral representation and operators)
- `docs/src/notation.md`:113  (Notation / Numerics)
- `docs/src/notation.md`:93  (Notation / Derived scales)
- `docs/src/notation.md`:18  (Notation / Conventions)
- `docs/ARCHITECTURE.md`:299  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/ARCHITECTURE.md`:473  (Architecture / 4. Modules / 4.5 `Propagator` — the map that advances the state in time)
- `docs/ARCHITECTURE.md`:473  (Architecture / 4. Modules / 4.5 `Propagator` — the map that advances the state in time)
- `docs/ARCHITECTURE.md`:525  (Architecture / 4. Modules / 4.6 `Particles` and `ParticlePropagator` — Lagrangian instruments)
- `docs/ARCHITECTURE.md`:579  (Architecture / 4. Modules / 4.7 `SimulationRun` — the front door)
- `docs/ARCHITECTURE.md`:579  (Architecture / 4. Modules / 4.7 `SimulationRun` — the front door)
- `docs/ARCHITECTURE.md`:1278  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1679  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1735  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1808  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2022  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2022  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2022  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2133  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2133  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2494  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2494  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2494  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2502  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2502  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2503  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2850  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3178  (Architecture / 11. Decision log)
- `docs/src/notation.md`:112  (Notation / Numerics)
- `docs/src/notation.md`:112  (Notation / Numerics)
- `docs/src/notation.md`:130  (Notation / Forcing)
- `docs/src/observables_cache.md`:69  (The observables cache / 1. The design / 1.2 What the cache holds)
- `docs/src/observables_cache.md`:77  (The observables cache / 1. The design / 1.2 What the cache holds)
- `docs/src/observables_cache.md`:78  (The observables cache / 1. The design / 1.2 What the cache holds)
- `docs/src/observables_cache.md`:148  (The observables cache / 1. The design / 1.3 When a cached value is valid)
- `docs/src/observables_cache.md`:199  (The observables cache / 1. The design / 1.4 What caching costs)
- `docs/src/observables_cache.md`:199  (The observables cache / 1. The design / 1.4 What caching costs)
- `docs/src/observables_cache.md`:234  (The observables cache / 2. The system)
- `docs/src/observables_cache.md`:369  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/src/observables_cache.md`:369  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/src/observables_cache.md`:369  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/src/validation.md`:37  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/src/validation.md`:190  (Validation — code-to-code comparison against TurTLE / Results / Robustness across integrators: `IFLowStorageRK4` at its adaptive step)
- `src/Forcing.jl`:526  (VarianceRescaling)
- `src/Forcing.jl`:1155  (StochasticOU)
- `src/Forcing.jl`:1155  (StochasticOU)
- `src/Observables.jl`:294  (max_speed)
- `src/Observables.jl`:294  (max_speed)
- `src/Particles.jl`:592  (time_derivative!)
- `src/Particles.jl`:592  (time_derivative!)
- `src/Particles.jl`:592  (time_derivative!)
- `src/Particles.jl`:592  (time_derivative!)
- `src/Particles.jl`:592  (time_derivative!)
- `src/Particles.jl`:592  (time_derivative!)
- `src/Particles.jl`:592  (time_derivative!)
- `src/Particles.jl`:592  (time_derivative!)
- `src/Propagator.jl`:243  (IFLowStorageRK3)
- `src/Propagator.jl`:243  (IFLowStorageRK3)
- `src/Propagator.jl`:243  (IFLowStorageRK3)
- `src/Propagator.jl`:431  (IFHeun)
- `src/Propagator.jl`:431  (IFHeun)
- `src/Propagator.jl`:431  (IFHeun)
- `src/Propagator.jl`:567  (IFSSPRK3)
- `src/Propagator.jl`:567  (IFSSPRK3)
- `src/Propagator.jl`:567  (IFSSPRK3)
- `src/Propagator.jl`:567  (IFSSPRK3)
- `src/Propagator.jl`:567  (IFSSPRK3)
- `src/Propagator.jl`:567  (IFSSPRK3)
- `src/Propagator.jl`:567  (IFSSPRK3)
- `src/Propagator.jl`:567  (IFSSPRK3)
- `src/Propagator.jl`:754  (deposit!)
- `src/Propagator.jl`:828  (recommended_cfl)
- `src/Propagator.jl`:828  (recommended_cfl)
- `src/SimulationDomain.jl`:114  (HouLi)
- `src/SimulationDomain.jl`:440  (max_resolved_wavenumber)
- `src/SimulationDomain.jl`:440  (max_resolved_wavenumber)
- `src/SimulationRun.jl`:417  (Simulation)
- `src/SimulationRun.jl`:1361  (run!)
- `src/SimulationRun.jl`:1508  (StationarityCriterion)
- `docs/ARCHITECTURE.md`:1115  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1115  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1954  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2524  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2712  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3029  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3029  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3029  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3029  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3029  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3082  (Architecture / 11. Decision log)
- `docs/src/api/SimulationDomain.md`:32  (SimulationDomain / Dealiasing strategies)
- `docs/src/notation.md`:117  (Notation / Numerics)
- `docs/src/notation.md`:154  (Notation / Vocabulary)
- `docs/src/validation.md`:41  (Validation — code-to-code comparison against TurTLE / The physics point)
- `src/SimulationDomain.jl`:436  (SimulationDomain)
- `docs/ARCHITECTURE.md`:3268  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:474  (Architecture / 4. Modules / 4.5 `Propagator` — the map that advances the state in time)
- `docs/ARCHITECTURE.md`:589  (Architecture / 4. Modules / 4.7 `SimulationRun` — the front door)
- `docs/ARCHITECTURE.md`:2031  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2049  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2181  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2526  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2528  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2530  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3553  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3616  (Architecture / 11. Decision log)
- `docs/src/observables_cache.md`:194  (The observables cache / 1. The design / 1.4 What caching costs)
- `docs/src/observables_cache.md`:369  (The observables cache / 2. The system / 2.4 What it caches)
- `src/Forcing.jl`:1155  (StochasticOU)
- `src/ParticlePropagator.jl`:131  (Heun)
- `src/ParticlePropagator.jl`:136  (Heun)
- `src/ParticlePropagator.jl`:138  (Heun)
- `src/ParticlePropagator.jl`:181  (AB)
- `src/ParticlePropagator.jl`:188  (AB)
- `src/ParticlePropagator.jl`:311  (advect!)
- `src/Propagator.jl`:242  (IFLowStorageRK3)
- `src/Propagator.jl`:243  (IFLowStorageRK3)
- `src/Propagator.jl`:424  (IFHeun)
- `src/Propagator.jl`:431  (IFHeun)
- `src/Propagator.jl`:547  (IFSSPRK3)
- `src/Propagator.jl`:548  (IFSSPRK3)
- `src/Propagator.jl`:549  (IFSSPRK3)
- `src/Propagator.jl`:549  (IFSSPRK3)
- `src/Propagator.jl`:549  (IFSSPRK3)
- `src/Propagator.jl`:565  (IFSSPRK3)
- `src/Propagator.jl`:565  (IFSSPRK3)
- `src/Propagator.jl`:567  (IFSSPRK3)
- `src/Propagator.jl`:821  (recommended_cfl)
- `src/SimulationDomain.jl`:115  (HouLi)
- `src/SimulationDomain.jl`:449  (max_resolved_wavenumber)
- `docs/ARCHITECTURE.md`:1127  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3032  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3037  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3078  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3267  (Architecture / 11. Decision log)
- `docs/src/examples/two_peak_scalar_mixing.md`:21  (Two-peak scalar mixing / Preparing the velocity field)
- `docs/src/notation.md`:99  (Notation / Derived scales)
- `docs/src/notation.md`:19  (Notation / Conventions)
- `docs/src/observables_cache.md`:371  (The observables cache / 2. The system / 2.4 What it caches)
- `src/Forcing.jl`:1159  (StochasticOU)
- `src/Propagator.jl`:240  (IFLowStorageRK3)
- `src/Propagator.jl`:430  (IFHeun)
- `src/Propagator.jl`:545  (IFSSPRK3)
- `src/Propagator.jl`:546  (IFSSPRK3)
- `src/Propagator.jl`:563  (IFSSPRK3)
- `src/Propagator.jl`:564  (IFSSPRK3)
- `src/SimulationDomain.jl`:442  (max_resolved_wavenumber)

### 2026-10-04-documentation-review-01-080  The 'front door' entry sends the reader to documents the page withholds (the decision log, the architecture's section 4.7) and depends on them for its meaning; a user-facing page cites a design-document section number.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@notation`, decided by an agent; carried over from an earlier run, which left it open.

The row's meaning (where the term is used and in what wider sense) is carried by references to 'the decision log' and 'The architecture's §4.7 heading', neither of which the reader has.

**Fix.** State the meaning on the page itself (the name formerly used for the domain-building Simulation constructor) and drop the decision-log and section-number references.

- `docs/src/notation.md`:140  (Notation / Vocabulary)
- `docs/src/notation.md`:140  (Notation / Vocabulary)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-083  The Code column names package objects that are neither defined nor linked, so a cold reader cannot tell what they are: `conditions`, `domain`, `tracers`, `scalar_forcing`, `element_type`, `envelope_wavenumber`, `HouLi`, `PhaseShift`, `FlowParameters`, `ResolvedFields`; and 'the velocity state' / 'the scalar state' are given as code names though the column promises 'the name each symbol carries in the package'.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@notation`, decided by an agent; carried over from an earlier run, which left it open.

`conditions.viscosity`, `domain.squared_wavenumber_kernel`, `tracers.positions` presuppose objects named conditions, domain and tracers that the page never introduces; HouLi and PhaseShift appear as dealiasing strategies with no gloss or link.

**Fix.** Link each to its API entry (or name its owning type, e.g. 'the FlowConditions field viscosity'), and give the actual storage names for the velocity and scalar state.

- `docs/src/notation.md`:49  (Notation / Parameters)
- `docs/src/notation.md`:63  (Notation / Spectral representation and operators)
- `docs/src/notation.md`:33  (Notation / Physical variables)
- `docs/src/notation.md`:116  (Notation / Numerics)
- `src/Observables.jl`:120  (dissipation)
- `src/Observables.jl`:367  (scalar_dissipation)
- `docs/ARCHITECTURE.md`:318  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/ARCHITECTURE.md`:805  (Architecture / 7. Deliberately deferred)
- `docs/ARCHITECTURE.md`:1244  (Architecture / 11. Decision log)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-086  Package-internal terms of art appear with no defining clause and no link anywhere on the page: the cost-accounting 'ledger' (frozen ledgers), the 'cleared sentinel', the 'slot=register merge', the 'budget vocabulary', the 'skewness gate', a 'fused mapped mean', a 'transform axis' (the page defined only arithmetic, traffic and memory axes), and the 'class' the ledger is bounded in. A cold reader cannot tell what any of them names.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@observables_cache`, decided by an agent; carried over from an earlier run, which left it open.

**Fix.** Define each in a clause at first use (e.g. 'the audit ledger, the suite's frozen per-iteration count of transforms and passes'), or link it, or drop the term where it is history (budget vocabulary, slot=register merge).

- `docs/src/observables_cache.md`:126  (The observables cache / 1. The design / 1.3 When a cached value is valid)
- `docs/src/observables_cache.md`:178  (The observables cache / 1. The design / 1.3 When a cached value is valid)
- `docs/src/observables_cache.md`:434  (The observables cache / 3. The code / 3.2 Coverage — the page against the code)
- `docs/src/observables_cache.md`:435  (The observables cache / 3. The code / 3.2 Coverage — the page against the code)
- `docs/src/observables_cache.md`:365  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/src/observables_cache.md`:365  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/src/observables_cache.md`:194  (The observables cache / 1. The design / 1.4 What caching costs)
- `docs/src/observables_cache.md`:223  (The observables cache / 1. The design / 1.4 What caching costs)
- `docs/ARCHITECTURE.md`:360  (Architecture / 4. Modules / 4.3 `Observables` — the measured functions of the state)
- `docs/ARCHITECTURE.md`:360  (Architecture / 4. Modules / 4.3 `Observables` — the measured functions of the state)
- `docs/ARCHITECTURE.md`:958  (Architecture / 10. Conventions)
- `docs/ARCHITECTURE.md`:1076  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1482  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1652  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3316  (Architecture / 11. Decision log)
- `src/Observables.jl`:417  (derivative_skewness)
- `src/Observables.jl`:417  (derivative_skewness)
- `src/Observables.jl`:417  (derivative_skewness)
- `src/Observables.jl`:417  (derivative_skewness)
- `src/Observables.jl`:417  (derivative_skewness)
- `src/Observables.jl`:417  (derivative_skewness)
- `src/Observables.jl`:417  (derivative_skewness)
- `src/Observables.jl`:417  (derivative_skewness)
- `src/Observables.jl`:417  (derivative_skewness)
- `src/Observables.jl`:417  (derivative_skewness)
- `src/Observables.jl`:417  (derivative_skewness)
- `docs/ARCHITECTURE.md`:359  (Architecture / 4. Modules / 4.3 `Observables` — the measured functions of the state)
- `src/Observables.jl`:417  (derivative_skewness)
- `src/Observables.jl`:418  (derivative_skewness)
- `src/Observables.jl`:418  (derivative_skewness)
- `src/Observables.jl`:423  (derivative_skewness)
- `src/Observables.jl`:423  (derivative_skewness)
- `src/Observables.jl`:428  (derivative_skewness)
- `src/Observables.jl`:428  (derivative_skewness)
- `src/Observables.jl`:439  (derivative_skewness)
- `src/Observables.jl`:439  (derivative_skewness)
- `src/Observables.jl`:443  (derivative_skewness)
- `src/Observables.jl`:722  (kolmogorov_time)
- `src/Observables.jl`:422  (derivative_skewness)
- `src/Observables.jl`:429  (derivative_skewness)
- `src/Observables.jl`:431  (derivative_skewness)
- `src/Observables.jl`:432  (derivative_skewness)
- `src/Observables.jl`:445  (derivative_skewness)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-088  Symbols are used without being bound: M (the number of particles), N (grid points per axis), the wavenumber vector and magnitude (bold kappa, kappa, kappa_n), the strain-rate tensor S and S_ij, and the f in the Runge-Kutta stage formula, which is the right-hand side there but is bound two sections later as the forcing.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@observables_cache`, decided by an agent; carried over from an earlier run, which left it open.

**Fix.** Bind M as the number of tracer particles and N as grid points per axis at first use; bind bold kappa as the wavenumber vector, kappa_n as the n-th shell; bind S as the strain-rate tensor; use a different letter (e.g. the right-hand side R) in the stage formula.

- `docs/src/observables_cache.md`:328  (The observables cache / 2. The system / 2.3 Transforms and arrays)
- `docs/src/observables_cache.md`:212  (The observables cache / 1. The design / 1.4 What caching costs)
- `docs/src/observables_cache.md`:269  (The observables cache / 2. The system / 2.1 The equations)
- `docs/src/observables_cache.md`:363  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/src/observables_cache.md`:365  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/src/observables_cache.md`:382  (The observables cache / 2. The system / 2.5 Three points the table alone does not settle)
- `docs/src/observables_cache.md`:77  (The observables cache / 1. The design / 1.2 What the cache holds)
- `docs/ARCHITECTURE.md`:518  (Architecture / 4. Modules / 4.6 `Particles` and `ParticlePropagator` — Lagrangian instruments)
- `docs/ARCHITECTURE.md`:1518  (Architecture / 11. Decision log)
- `docs/src/observables_cache.md`:338  (The observables cache / 2. The system / 2.3 Transforms and arrays)
- `docs/src/observables_cache.md`:372  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/src/observables_cache.md`:372  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/src/observables_cache.md`:372  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/src/observables_cache.md`:270  (The observables cache / 2. The system / 2.1 The equations)
- `docs/ARCHITECTURE.md`:1101  (Architecture / 11. Decision log)
- `docs/src/notation.md`:78  (Notation / Diagnostics)
- `docs/ARCHITECTURE.md`:360  (Architecture / 4. Modules / 4.3 `Observables` — the measured functions of the state)
- `docs/ARCHITECTURE.md`:360  (Architecture / 4. Modules / 4.3 `Observables` — the measured functions of the state)
- `docs/ARCHITECTURE.md`:958  (Architecture / 10. Conventions)
- `docs/ARCHITECTURE.md`:1076  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1482  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1652  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3316  (Architecture / 11. Decision log)
- `src/Observables.jl`:417  (derivative_skewness)
- `src/Observables.jl`:417  (derivative_skewness)
- `src/Observables.jl`:417  (derivative_skewness)
- `src/Observables.jl`:417  (derivative_skewness)
- `src/Observables.jl`:417  (derivative_skewness)
- `src/Observables.jl`:417  (derivative_skewness)
- `src/Observables.jl`:417  (derivative_skewness)
- `src/Observables.jl`:417  (derivative_skewness)
- `src/Observables.jl`:417  (derivative_skewness)
- `src/Observables.jl`:417  (derivative_skewness)
- `src/Observables.jl`:417  (derivative_skewness)
- `docs/src/observables_cache.md`:383  (The observables cache / 2. The system / 2.5 Three points the table alone does not settle)
- `docs/ARCHITECTURE.md`:299  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/ARCHITECTURE.md`:473  (Architecture / 4. Modules / 4.5 `Propagator` — the map that advances the state in time)
- `docs/ARCHITECTURE.md`:473  (Architecture / 4. Modules / 4.5 `Propagator` — the map that advances the state in time)
- `docs/ARCHITECTURE.md`:525  (Architecture / 4. Modules / 4.6 `Particles` and `ParticlePropagator` — Lagrangian instruments)
- `docs/ARCHITECTURE.md`:579  (Architecture / 4. Modules / 4.7 `SimulationRun` — the front door)
- `docs/ARCHITECTURE.md`:579  (Architecture / 4. Modules / 4.7 `SimulationRun` — the front door)
- `docs/ARCHITECTURE.md`:1278  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1679  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1735  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1808  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2022  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2022  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2022  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2133  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2133  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2494  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2494  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2494  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2502  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2502  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2503  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2850  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3178  (Architecture / 11. Decision log)
- `docs/src/notation.md`:67  (Notation / Spectral representation and operators)
- `docs/src/notation.md`:112  (Notation / Numerics)
- `docs/src/notation.md`:112  (Notation / Numerics)
- `docs/src/notation.md`:113  (Notation / Numerics)
- `docs/src/notation.md`:130  (Notation / Forcing)
- `docs/src/observables_cache.md`:69  (The observables cache / 1. The design / 1.2 What the cache holds)
- `docs/src/observables_cache.md`:78  (The observables cache / 1. The design / 1.2 What the cache holds)
- `docs/src/observables_cache.md`:148  (The observables cache / 1. The design / 1.3 When a cached value is valid)
- `docs/src/observables_cache.md`:199  (The observables cache / 1. The design / 1.4 What caching costs)
- `docs/src/observables_cache.md`:199  (The observables cache / 1. The design / 1.4 What caching costs)
- `docs/src/observables_cache.md`:234  (The observables cache / 2. The system)
- `docs/src/observables_cache.md`:369  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/src/observables_cache.md`:369  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/src/observables_cache.md`:369  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/src/validation.md`:37  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/src/validation.md`:190  (Validation — code-to-code comparison against TurTLE / Results / Robustness across integrators: `IFLowStorageRK4` at its adaptive step)
- `src/Forcing.jl`:526  (VarianceRescaling)
- `src/Forcing.jl`:1155  (StochasticOU)
- `src/Forcing.jl`:1155  (StochasticOU)
- `src/Observables.jl`:294  (max_speed)
- `src/Observables.jl`:294  (max_speed)
- `src/Particles.jl`:592  (time_derivative!)
- `src/Particles.jl`:592  (time_derivative!)
- `src/Particles.jl`:592  (time_derivative!)
- `src/Particles.jl`:592  (time_derivative!)
- `src/Particles.jl`:592  (time_derivative!)
- `src/Particles.jl`:592  (time_derivative!)
- `src/Particles.jl`:592  (time_derivative!)
- `src/Particles.jl`:592  (time_derivative!)
- `src/Propagator.jl`:243  (IFLowStorageRK3)
- `src/Propagator.jl`:243  (IFLowStorageRK3)
- `src/Propagator.jl`:243  (IFLowStorageRK3)
- `src/Propagator.jl`:431  (IFHeun)
- `src/Propagator.jl`:431  (IFHeun)
- `src/Propagator.jl`:431  (IFHeun)
- `src/Propagator.jl`:567  (IFSSPRK3)
- `src/Propagator.jl`:567  (IFSSPRK3)
- `src/Propagator.jl`:567  (IFSSPRK3)
- `src/Propagator.jl`:567  (IFSSPRK3)
- `src/Propagator.jl`:567  (IFSSPRK3)
- `src/Propagator.jl`:567  (IFSSPRK3)
- `src/Propagator.jl`:567  (IFSSPRK3)
- `src/Propagator.jl`:567  (IFSSPRK3)
- `src/Propagator.jl`:754  (deposit!)
- `src/Propagator.jl`:828  (recommended_cfl)
- `src/Propagator.jl`:828  (recommended_cfl)
- `src/SimulationDomain.jl`:114  (HouLi)
- `src/SimulationDomain.jl`:440  (max_resolved_wavenumber)
- `src/SimulationDomain.jl`:440  (max_resolved_wavenumber)
- `src/SimulationRun.jl`:417  (Simulation)
- `src/SimulationRun.jl`:1361  (run!)
- `src/SimulationRun.jl`:1508  (StationarityCriterion)
- `docs/src/observables_cache.md`:356  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/src/observables_cache.md`:356  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/ARCHITECTURE.md`:359  (Architecture / 4. Modules / 4.3 `Observables` — the measured functions of the state)
- `src/Observables.jl`:417  (derivative_skewness)
- `src/Observables.jl`:418  (derivative_skewness)
- `src/Observables.jl`:418  (derivative_skewness)
- `src/Observables.jl`:423  (derivative_skewness)
- `src/Observables.jl`:423  (derivative_skewness)
- `src/Observables.jl`:428  (derivative_skewness)
- `src/Observables.jl`:428  (derivative_skewness)
- `src/Observables.jl`:439  (derivative_skewness)
- `src/Observables.jl`:439  (derivative_skewness)
- `src/Observables.jl`:443  (derivative_skewness)
- `src/Observables.jl`:722  (kolmogorov_time)
- `docs/ARCHITECTURE.md`:474  (Architecture / 4. Modules / 4.5 `Propagator` — the map that advances the state in time)
- `docs/ARCHITECTURE.md`:589  (Architecture / 4. Modules / 4.7 `SimulationRun` — the front door)
- `docs/ARCHITECTURE.md`:2031  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2049  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2181  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2526  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2528  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2530  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3553  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3616  (Architecture / 11. Decision log)
- `docs/src/observables_cache.md`:194  (The observables cache / 1. The design / 1.4 What caching costs)
- `docs/src/observables_cache.md`:369  (The observables cache / 2. The system / 2.4 What it caches)
- `src/Forcing.jl`:1155  (StochasticOU)
- `src/ParticlePropagator.jl`:131  (Heun)
- `src/ParticlePropagator.jl`:136  (Heun)
- `src/ParticlePropagator.jl`:138  (Heun)
- `src/ParticlePropagator.jl`:181  (AB)
- `src/ParticlePropagator.jl`:188  (AB)
- `src/ParticlePropagator.jl`:311  (advect!)
- `src/Propagator.jl`:242  (IFLowStorageRK3)
- `src/Propagator.jl`:243  (IFLowStorageRK3)
- `src/Propagator.jl`:424  (IFHeun)
- `src/Propagator.jl`:431  (IFHeun)
- `src/Propagator.jl`:547  (IFSSPRK3)
- `src/Propagator.jl`:548  (IFSSPRK3)
- `src/Propagator.jl`:549  (IFSSPRK3)
- `src/Propagator.jl`:549  (IFSSPRK3)
- `src/Propagator.jl`:549  (IFSSPRK3)
- `src/Propagator.jl`:565  (IFSSPRK3)
- `src/Propagator.jl`:565  (IFSSPRK3)
- `src/Propagator.jl`:567  (IFSSPRK3)
- `src/Propagator.jl`:821  (recommended_cfl)
- `src/SimulationDomain.jl`:115  (HouLi)
- `src/SimulationDomain.jl`:449  (max_resolved_wavenumber)
- `docs/src/observables_cache.md`:357  (The observables cache / 2. The system / 2.4 What it caches)
- `src/Observables.jl`:422  (derivative_skewness)
- `src/Observables.jl`:429  (derivative_skewness)
- `src/Observables.jl`:431  (derivative_skewness)
- `src/Observables.jl`:432  (derivative_skewness)
- `src/Observables.jl`:445  (derivative_skewness)
- `docs/src/observables_cache.md`:371  (The observables cache / 2. The system / 2.4 What it caches)
- `src/Forcing.jl`:1159  (StochasticOU)
- `src/Propagator.jl`:240  (IFLowStorageRK3)
- `src/Propagator.jl`:430  (IFHeun)
- `src/Propagator.jl`:545  (IFSSPRK3)
- `src/Propagator.jl`:546  (IFSSPRK3)
- `src/Propagator.jl`:563  (IFSSPRK3)
- `src/Propagator.jl`:564  (IFSSPRK3)
- `src/SimulationDomain.jl`:442  (max_resolved_wavenumber)

### 2026-10-04-documentation-review-01-089  Verbless label fragments stand as sentences: the four cache tests open with a bare participle and a dash, and section 2.2 uses label-colon fragments with no verb.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@observables_cache`, decided by an agent; carried over from an earlier run, which left it open.

**Fix.** Write each as a sentence: 'Is it computed? Some component must produce it anyway.'; 'The quadratic terms ... are evaluated as fields.'; 'The viscous terms are never formed.'

- `docs/src/observables_cache.md`:84  (The observables cache / 1. The design / 1.2 What the cache holds)
- `docs/src/observables_cache.md`:98  (The observables cache / 1. The design / 1.2 What the cache holds)
- `docs/src/observables_cache.md`:106  (The observables cache / 1. The design / 1.2 What the cache holds)
- `docs/src/observables_cache.md`:275  (The observables cache / 2. The system / 2.2 How a step treats each term)
- `docs/src/observables_cache.md`:276  (The observables cache / 2. The system / 2.2 How a step treats each term)
- `docs/ARCHITECTURE.md`:3007  (Architecture / 11. Decision log)
- `docs/src/observables_cache.md`:257  (The observables cache / 2. The system / 2.1 The equations)
- `docs/src/observables_cache.md`:359  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/ARCHITECTURE.md`:317  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/ARCHITECTURE.md`:1761  (Architecture / 11. Decision log)
- `docs/src/observables_cache.md`:260  (The observables cache / 2. The system / 2.1 The equations)
- `docs/src/observables_cache.md`:276  (The observables cache / 2. The system / 2.2 How a step treats each term)
- `docs/src/observables_cache.md`:360  (The observables cache / 2. The system / 2.4 What it caches)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-090  Verbless fragments stand as sentences and as label-colon tags: run-in lead-ins to the findings paragraphs, a bare count label, and a version label.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@validation`, decided by an agent; carried over from an earlier run, which left it open.

None of the quoted units has a finite verb; 'Same agreement structure.' and 'Three findings:' are labels, and the version line is a label-colon tag.

**Fix.** Give each a verb, e.g. 'The agreement has the same structure.' and 'The comparison used TurTLE 8.2.1, its current release at the time.' and 'The repetition gave three findings.'

- `docs/src/validation.md`:159  (Validation — code-to-code comparison against TurTLE / Results / Robustness across forcings: the Linear (Lundgren) pair)
- `docs/src/validation.md`:159  (Validation — code-to-code comparison against TurTLE / Results / Robustness across forcings: the Linear (Lundgren) pair)
- `docs/src/validation.md`:194  (Validation — code-to-code comparison against TurTLE / Results / Robustness across integrators: `IFLowStorageRK4` at its adaptive step)
- `docs/src/validation.md`:23  (Validation — code-to-code comparison against TurTLE)
- pass 1: verifier `FIXED`

### 2026-10-04-documentation-review-01-092  Terms of art from the package or the comparison's vocabulary are used before (or without) a definition: 'handoff state' appears in the table before the section that explains it; 'registers', 'observation callback', 'anchored forcings', 'I4O3', 'AB4' and the scheme name `IFSSPRK3` are never defined or linked at first use.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@validation`, decided by an agent; carried over from an earlier run, which left it open.

The 'handoff' is explained only in the next section ('was frozen as handoff_initial_state_iter100.h5'); 'registers' and 'observation callback' are package nouns; 'anchored' is only inferable by contrast; I4O3 (TurTLE's interpolation order) is never expanded; AB4 is expanded only in the following section; `IFSSPRK3` is neither linked nor glossed while `IFLowStorageRK4` later is linked.

**Fix.** Define in a clause or @ref-link at first use: e.g. 'the frozen handoff state (the shared initial state described below)', 'AB4 (fourth-order Adams–Bashforth)', link `IFSSPRK3` to its API entry, gloss I4O3 as TurTLE's interpolation kernel, gloss 'anchored' as a forcing that reads the state to pin the injection rate, and replace 'registers' with 'stored sample history'.

- `docs/src/validation.md`:39  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/src/validation.md`:76  (Validation — code-to-code comparison against TurTLE / The shared initial state, and the import witnesses)
- `docs/src/validation.md`:131  (Validation — code-to-code comparison against TurTLE / Results / Lagrangian velocity autocorrelation, ``\rho_u(s)``)
- `docs/src/validation.md`:172  (Validation — code-to-code comparison against TurTLE / Results / Robustness across forcings: the Linear (Lundgren) pair)
- `docs/src/validation.md`:84  (Validation — code-to-code comparison against TurTLE / The shared initial state, and the import witnesses)
- `docs/src/validation.md`:38  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/src/validation.md`:36  (Validation — code-to-code comparison against TurTLE / The physics point)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-041  The notation page's tau row says that in the integrating-factor row tau is the Runge-Kutta stage substep and the argument of the integrating-factor functions. That row, and the code, use delta t: the row's factor is exp((A - D|kappa|^2) delta t), and the functions are velocity_integrating_factor(generator, δt) / scalar_integrating_factor(generator, δt). The cross-reference is stale, so tau no longer has a second meaning, and the stated clash points at a symbol that is not there.

Rule: `RULE.DOC.VERIFIED`.  
Reported by `full`, decided by an agent; carried over from an earlier run, which left it open.

src/Generator.jl: `velocity_integrating_factor(generator::ResolvedGenerator, δt::Real) = (coefficient = -generator.conditions.viscosity * δt, offset_scale = δt, ...)`. notation.md integrating-factor row: `\exp\bigl((A(\boldsymbol{\kappa})-D\lvert\boldsymbol{\kappa}\rvert^2)\delta t\bigr)`.

**Fix.** Delete the sentence 'Two unrelated quantities wear this glyph: ...' from the tau row, or name delta t correctly.

- `docs/src/notation.md`:101  (Notation / Derived scales)
- `docs/src/notation.md`:67  (Notation / Spectral representation and operators)
- `src/Generator.jl`:540  (velocity_integrating_factor)
- `docs/ARCHITECTURE.md`:297  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/ARCHITECTURE.md`:298  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/src/observables_cache.md`:279  (The observables cache / 2. The system / 2.2 How a step treats each term)
- `docs/src/observables_cache.md`:279  (The observables cache / 2. The system / 2.2 How a step treats each term)
- `src/Generator.jl`:542  (velocity_integrating_factor)
- `src/Generator.jl`:552  (velocity_integrating_factor)
- `src/Generator.jl`:563  (velocity_integrating_factor)
- `src/Generator.jl`:563  (velocity_integrating_factor)
- `src/Propagator.jl`:229  (IFLowStorageRK3)
- `src/Propagator.jl`:536  (IFSSPRK3)
- `docs/src/observables_cache.md`:281  (The observables cache / 2. The system / 2.2 How a step treats each term)
- `src/Generator.jl`:564  (velocity_integrating_factor)

### 2026-12-14-documentation-review-01-042  Some glyphs and named terms are used for a second concept that conflicts with the notation page. lambda is the Taylor microscale but appears as a compression rate in AB. C_CFL is the CFL ceiling but appears as a bare C in Simulation, beside C_S for the skewness constant. A(kappa) is the linear forcing rate and A_i is also the Runge-Kutta stage coefficients; the notation page itself records both, so one glyph has two meanings. 'Kolmogorov velocity' is u_eta = (epsilon nu)^{1/4} but names (epsilon L)^{1/3} in reynolds_box.

Rule: `RULE.DOC.ONE_NOTATION`.  
Reported by `full`, decided by an agent; carried over from an earlier run, which left it open.

notation.md: '``\lambda`` | Taylor microscale'; '``C_{\mathrm{CFL}}`` | advective-CFL ... ceiling'; '``u_\eta`` | Kolmogorov velocity, ``(\varepsilon\nu)^{1/4}``'; '``A(\boldsymbol{\kappa})`` | per-mode linear forcing rate' and '``A_i, B_i, d_i`` | the low-storage Runge–Kutta stage coefficients'.

**Fix.** Use a free glyph for the AB compression rate (e.g. sigma is taken; gamma or s). Write C_CFL in Simulation's max_dt bullet. Rename the RK coefficients (e.g. a_i, b_i, as the code does) or the forcing rate. In reynolds_box call (epsilon L)^{1/3} the velocity of a box-sized inertial-range eddy (or the box-unit velocity), not the Kolmogorov velocity.

- `src/ParticlePropagator.jl`:181  (AB)
- `src/SimulationRun.jl`:417  (Simulation)
- `src/Propagator.jl`:250  (IFLowStorageRK3)
- `docs/src/notation.md`:118  (Notation / Numerics)
- `src/Observables.jl`:592  (reynolds_box)
- `src/Forcing.jl`:509  (VarianceRescaling)
- `src/Forcing.jl`:981  (kinetic_energy_in_box_units)
- `src/Observables.jl`:627  (reynolds_taylor)
- `src/Observables.jl`:627  (reynolds_taylor)
- `src/Observables.jl`:627  (reynolds_taylor)
- `src/Observables.jl`:632  (reynolds_taylor)
- `src/Observables.jl`:663  (taylor_length)
- `src/Observables.jl`:663  (taylor_length)
- `src/Observables.jl`:667  (taylor_length)
- `src/Observables.jl`:667  (taylor_length)
- `src/SimulationRun.jl`:324  (Simulation)
- `src/SimulationRun.jl`:346  (Simulation)
- `src/Observables.jl`:592  (reynolds_box)
- `src/Observables.jl`:596  (reynolds_box)
- `src/SimulationRun.jl`:580  (predicted_stationary_state)
- `src/Observables.jl`:629  (reynolds_taylor)
- `src/Observables.jl`:638  (reynolds_taylor)
- `src/Observables.jl`:671  (taylor_length)
- `src/Observables.jl`:673  (taylor_length)
- `src/Observables.jl`:600  (reynolds_box)

### 2026-12-14-documentation-review-01-043  The notation page binds kappa_max to the resolved-band edge and kappa_max^ret to the retained-band edge. The TwoThirds and PhaseShift docstrings write bare kappa_max for the truncation (retained) edge and call it 'the dealiased maximum'. The values happen to coincide for these two strategies, but the concept they name is the retained edge, which the notation page gives its own symbol. recommended_cfl and kinetic_energy write kappa_max^ret for the same edge.

Rule: `RULE.DOC.ONE_NOTATION`.  
Reported by `full`, decided by an agent; carried over from an earlier run, which left it open.

notation.md: '``\kappa_{\max}^{\mathrm{ret}}`` | retained-band edge ... the highest wavenumber the `dealiasing` strategy keeps energetic' vs '``\kappa_{\max}`` | resolved-band edge'. SimulationDomain.jl: `_retained_nyquist_fraction(::TwoThirds) = 2 // 3`, `_retained_nyquist_fraction(::PhaseShift) = 2 * sqrt(2) / 3`.

**Fix.** Write kappa_max^ret in the TwoThirds and PhaseShift docstrings (and say where it equals the resolved edge).

- `src/SimulationDomain.jl`:66  (TwoThirds)
- `src/SimulationDomain.jl`:147  (PhaseShift)

### 2026-12-14-documentation-review-01-045  The notation page's T_L row says the mean injection is close to sigma^2 T_L, for the term the sigma^2 row says drives either the velocity or the scalar. For the scalar this is off by a factor of two. d<phi^2>/dt = 2<f phi> ~ 2 sigma^2 T_L, which is what StochasticOU's docstring states, whereas into k = 1/2<|u|^2> it is sigma^2 T_L. The row also says 'eddy-turnover time tau', but the docstring's condition is the large-eddy turnover time.

Rule: `RULE.DOC.VERIFIED`.  
Reported by `full`, decided by an agent; carried over from an earlier run, which left it open.

src/Forcing.jl StochasticOU: 'the mean injection rate is close to ``\sigma^{2} T_{\mathrm{L}}`` into the kinetic energy ``k``, and to ``2\sigma^{2} T_{\mathrm{L}}`` into the scalar variance'.

**Fix.** State both: sigma^2 T_L into k, 2 sigma^2 T_L into <phi^2>.

- `docs/src/notation.md`:130  (Notation / Forcing)
- `src/Forcing.jl`:1169  (StochasticOU)
- `docs/ARCHITECTURE.md`:2863  (Architecture / 11. Decision log)
- `src/Forcing.jl`:487  (VarianceRescaling)
- `src/Forcing.jl`:729  (VarianceController)
- `src/Forcing.jl`:765  (VarianceController)
- `src/Observables.jl`:343  (scalar_variance)
- `src/Observables.jl`:381  (scalar_variance_and_dissipation)
- `src/Observables.jl`:390  (scalar_variance_and_dissipation)
- `src/SimulationRun.jl`:103  (PassiveScalar)
- `src/State.jl`:240  (random_scalar_spectral!)

### 2026-12-14-documentation-review-01-046  time_derivative! has an allocating sibling, time_derivative, but does not carry the in-place steer sentence. It is the only ! form in the package with an allocating sibling, and no docstring under src/ contains the template.

Rule: `RULE.DOC.STEER`.  
Reported by `full`, decided by an agent; carried over from an earlier run, which left it open.

src/Particles.jl exports both `time_derivative!` and `time_derivative`; `grep 'already allocated' src/` returns nothing.

**Fix.** Add to time_derivative!: 'Use this in-place form when `out` is already allocated; the allocating [`time_derivative`](@ref) returns a fresh result instead.'

- `src/Particles.jl`:581  (time_derivative!)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-048  Two in-text citations of published works omit the year: Eswaran & Pope in the Forcing module map, and Bassenne et al. on the notation page. Both are cited works, not eponymous method names, and neither surface cites them with a year elsewhere.

Rule: `RULE.CIT.STYLE`.  
Reported by `full`, decided by an agent; carried over from an earlier run, which left it open.

Forcing.jl's StochasticOU docstring cites 'Eswaran & Pope (1988)'; Forcing.jl's VarianceController cites 'Bassenne et al. (2016)'.

**Fix.** Write 'Eswaran & Pope (1988)' and 'Bassenne et al.'s (2016) convention'.

- `src/Forcing.jl`:61  (Forcing)
- `docs/src/notation.md`:102  (Notation / Derived scales)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-050  The Cache module docstring defines the epoch as a single number raised by one with each step and each tracer push. The code keeps two counters, and its own later paragraph says so: a tracer push does not raise the fields epoch, and a step does not raise the particles epoch.

Rule: `RULE.DOC.VERIFIED`.  
Reported by `full`, decided by an agent; carried over from an earlier run, which left it open.

src/Cache.jl uses separate `cache.fields_epoch` and `cache.particles_epoch` (e.g. 'the fields have taken $(cache.fields_epoch - cache.particles_epoch) step(s)'); the same docstring later says 'The cache keeps one epoch counter per dynamical factor'.

**Fix.** Say that the epoch is the value of the counter of the factor it depends on, raised by one with each step (fields) or each tracer push (positions).

- `src/Cache.jl`:13  (Cache)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-051  Code blocks on three built pages carry lines too long for the content column, so the block scrolls sideways even at the widest layout. Measured in headless Chromium at a 1400 px window, where the article is 816 px wide: the code element's scrollWidth exceeds its clientWidth (965/812, 898/812, 898/812 and 1267/812 on the example page, and 830/812 on the Particles API page and on the observables-cache page). Lines of about 94 characters or more overflow.

Rule: `RULE.TEX.NO_HSCROLL`.  
Reported by `rendered`, decided by an agent; carried over from an earlier run, which left it open.

Chromium probe of scrollWidth > clientWidth on every article pre/code/.katex-display/table over all 18 assigned pages. Only these three pages overflow, and no display-math block overflows at that width.

**Fix.** Hand-wrap each listed line: break the keyword lists and calls after a comma with a hanging indent, move the trailing comment in the Particles example onto its own line, and split the ffmpeg command with backslash continuations.

- `docs/src/examples/two_peak_scalar_mixing.md`:32  (Two-peak scalar mixing / Preparing the velocity field)
- `docs/src/examples/two_peak_scalar_mixing.md`:43  (Two-peak scalar mixing / Preparing the velocity field)
- `docs/src/examples/two_peak_scalar_mixing.md`:79  (Two-peak scalar mixing / Releasing the scalar)
- `docs/src/examples/two_peak_scalar_mixing.md`:111  (Two-peak scalar mixing / Releasing the scalar)
- `docs/src/examples/two_peak_scalar_mixing.md`:213  (Two-peak scalar mixing / Plotting the results)
- `docs/src/examples/two_peak_scalar_mixing.md`:231  (Two-peak scalar mixing / Plotting the results)
- `docs/src/api/Particles.md`:86  (Particles / Wiring tracers into a run)
- `docs/src/observables_cache.md`:426  (The observables cache / 3. The code / 3.1 The calls)
- pass 1: verifier `LINE_ONLY`  (commit `e47405e8`)

### 2026-12-14-documentation-review-01-052  The identifier `sim` is used as if the reader already holds a value by that name. Nothing on the page binds it to a `Simulation`, so the cold reader has to guess what `sim.state` and `sim.cache` are fields of.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api`, decided by an agent; carried over from an earlier run, which left it open.

This is the only mention of `sim` on the page, and no sentence before it names a variable.

**Fix.** Bind it in the sentence, for example: "Given a `Simulation` `sim`, read the run's state through `sim.state` ...".

- `docs/src/api.md`:8  (API overview)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-053  The particle schemes are named only by the abbreviations `AB` and `ABM`. These are never expanded (Adams–Bashforth, Adams–Bashforth–Moulton), and the argument in `ABM(2)` is bound nowhere, so the reader cannot tell what the 2 is: an order or a number of steps.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api`, decided by an agent; carried over from an earlier run, which left it open.

The Propagator entry on the previous line glosses its own scheme names ('the Shu–Osher IFSSPRK3', 'IFHeun (Heun)'). The ParticlePropagator entry glosses none of its names.

**Fix.** Expand the abbreviations once and say what the argument means, e.g. "Adams–Bashforth `AB` and its Adams–Bashforth–Moulton corrected form `ABM`, of order two (`ABM(2)`) by default".

- `docs/src/api.md`:16  (API overview)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-054  Several package nouns are used on this page as though the reader already knows the package. 'a scheme' appears in the Generator entry before the next entry introduces the time-stepping schemes. 'the vorticity recovery' is named as an observable without saying what it is recovered from. 'checked reads' and 'the deposited value' carry the cache's own vocabulary. 'the ergonomic run layer' names an architectural layer the page never introduces.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api`, decided by an agent; carried over from an earlier run, which left it open.

On a cold read of this page alone, each of these nouns depends on context that the page withholds. The cache sentence also stacks 'read through checked reads', and 'never recomputed' dangles between the two verbs 'serve' and 'throw'.

**Fix.** Say each thing plainly at the place it is used: 'which a time-stepping scheme (see Propagator) consumes'; 'the vorticity, recovered from the velocity in spectral representation'; 'read through accessors that return the stored value, never recompute it, and throw if it is absent or stale'; 'the layer a user runs a simulation through'.

- `docs/src/api.md`:16  (API overview)
- `docs/src/api.md`:11  (API overview)
- `docs/src/api.md`:14  (API overview)
- `docs/src/api.md`:8  (API overview)
- `docs/src/index.md`:116  (GBGHomogeneousTurbulence.jl / Components)
- `docs/src/index.md`:108  (GBGHomogeneousTurbulence.jl / Components)
- `src/GBGHomogeneousTurbulence.jl`:35
- `src/SimulationRun.jl`:1
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-055  The sentence says the user 'builds' SimulationRun, which is a module. What a user builds first is a `Simulation`, so the sentence makes the module the object of 'builds', and a reader of the page alone cannot tell what is being built.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@api`, decided by an agent; carried over from an earlier run, which left it open.

The SimulationRun entry two lines later calls the module 'the ergonomic run layer' and names `Simulation` as the object within it.

**Fix.** "The pages below start from `SimulationRun`, whose `Simulation` is the first thing a user builds;"

- `docs/src/api.md`:3  (API overview)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-056  The module docstring uses the package's own nouns before it defines them: 'the two counters' appears in the operations list, while what the counters are comes only in the closing paragraph. 'Slots', 'tracer push' and 'resolved fields' also appear before any clause binds them. A cold reader meets 'the two counters' after a definition of the epoch as a single number raised by both steps and pushes, so cannot tell what the two are.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Cache`, decided by an agent; carried over from an earlier run, which left it open.

On this page, the definition of the two counters (one per dynamical factor) comes after the list that cites them. 'Slot' is never defined in a clause, and 'resolved fields' is never glossed.

**Fix.** Define the slot (one stored observable with its epoch) and the two counters (the fields counter, raised by each step, and the particles counter, raised by each tracer advance) where the epoch is first defined, before the operations list.

- `src/Cache.jl`:13  (Cache)
- `src/Cache.jl`:13  (Cache)
- `src/Cache.jl`:33  (Cache)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-057  Several phrases are the language of the implementation or the docs rulebook, not of the reader's field, and the page leaves them undefined: 'one generic with the field reduction', 'whose docstring is the home', 'the same generic's particle form' and 'the scheme's scratch'. No scheme has been named on the page at that point.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Cache`, decided by an agent; carried over from an earlier run, which left it open.

A physicist does not know what a docstring 'home' or a generic's 'particle form' is. 'The scheme' has no antecedent in the module docstring.

**Fix.** Say it plainly: max_speed is one function that measures the field and also reads the cached value, and it is documented with Observables. The trail is filled by the particle method of deposit!. Deposit! needs the time-integration scheme's working arrays.

- `src/Cache.jl`:26  (Cache)
- `src/Cache.jl`:33  (Cache)
- `src/Cache.jl`:32  (Cache)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-058  The module docstring introduces its operations list with a verbless label fragment.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@api-Cache`, decided by an agent; carried over from an earlier run, which left it open.

This line has no verb, and it renders as a paragraph of its own above the list.

**Fix.** Give the lead-in a verb, for example 'The cache provides these operations:'.

- `src/Cache.jl`:13  (Cache)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-059  The velocity_at_particles_trail docstring indexes a variable 'trail' that its signature and prose never bind. The signature takes only 'cache', and the docstring never says that 'trail' names the returned value.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-Cache`, decided by an agent; carried over from an earlier run, which left it open.

The signature is 'velocity_at_particles_trail(cache)'. 'trail' appears first inside the code span, with no binding sentence.

**Fix.** Bind it first, for example 'For trail = velocity_at_particles_trail(cache), trail[0].value is ...'.

- `src/Cache.jl`:254  (velocity_at_particles_trail)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-060  The page leans on the package's own architectural nouns -- 'the generator' (and the `Generator` record), and 'the run layer' -- without ever saying what they are. A cold reader in turbulence knows an integrating factor and Runge-Kutta stages, but not what object 'the generator' is, when it is 'built', or what 'the run layer' and its 'eddy-turnover unit' denote.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Forcing`, decided by an agent; carried over from an earlier run, which left it open.

'generator' first appears in the module map's first bullet and recurs in AbstractForcing, steady_linear_rate and add_forcing_source!; no clause or link on the page defines it. 'run layer' appears once in VarianceController's turnover_time entry, undefined.

**Fix.** Bind 'the generator' at first use in a clause (the object assembling the right-hand side and the integrating factor of the equations of motion) or link it, and replace 'the run layer's eddy-turnover unit' with the plain quantity k/epsilon.

- `src/Forcing.jl`:42  (Forcing)
- `src/Forcing.jl`:121  (AbstractForcing)
- `src/Forcing.jl`:77  (Forcing)
- `src/Forcing.jl`:771  (VarianceController)
- `docs/src/notation.md`:102  (Notation / Derived scales)
- `docs/src/notation.md`:116  (Notation / Numerics)
- `src/Observables.jl`:558  (integral_length)
- `src/Propagator.jl`:549  (IFSSPRK3)
- `src/SimulationDomain.jl`:66  (TwoThirds)
- `src/SimulationDomain.jl`:156  (PhaseShift)
- `docs/ARCHITECTURE.md`:3430  (Architecture / 11. Decision log)
- `docs/src/api/Observables.md`:30  (Observables / The fused energy–dissipation pairs)
- `docs/src/examples/two_peak_scalar_mixing.md`:23  (Two-peak scalar mixing / Preparing the velocity field)
- `docs/src/examples/two_peak_scalar_mixing.md`:68  (Two-peak scalar mixing / Releasing the scalar)
- `docs/src/notation.md`:101  (Notation / Derived scales)
- `docs/src/notation.md`:104  (Notation / Derived scales)
- `docs/src/validation.md`:39  (Validation — code-to-code comparison against TurTLE / The physics point)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-061  Code tokens belonging to another object -- the run's `variance` and the run's `rng` -- are used as if already known. Nothing on the page says they are keywords of Simulation (or of anything), so the reader cannot tell what 'the scalar's `variance`' or 'the run's `rng`' refers to.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-Forcing`, decided by an agent; carried over from an earlier run, which left it open.

`variance` appears only in DeferredForcing's list and closing paragraph; `rng` only in StochasticOU's seed entry and DeferredForcing. Neither is bound on the page.

**Fix.** Say at first use which object carries them, e.g. 'the scalar variance the Simulation is given (its `variance` keyword)' and 'the Simulation's random-number generator (`rng`)'.

- `src/Forcing.jl`:195  (DeferredForcing)
- `src/Forcing.jl`:1191  (StochasticOU)
- `src/Forcing.jl`:209  (DeferredForcing)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-062  Symbols are used before they are bound: $L$ (the box side) appears in the strategy docstrings from Linear onward but is first bound only in kinetic_energy_in_box_units, far down the page; $\varepsilon_\infty$ in VarianceController is never bound at all (only $k_\infty$ is).

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-Forcing`, decided by an agent; carried over from an earlier run, which left it open.

Linear: 'in units of the box's fundamental $2\pi/L$' with no binding of L; the binding 'with $L$ the box side' comes only in kinetic_energy_in_box_units. VarianceController binds $k_\infty$ as the target, but $\varepsilon_\infty$ appears unbound in the turnover_time formula.

**Fix.** Bind L in a clause at its first use in each docstring (e.g. 'with L the box side'), and bind epsilon_infinity as the stationary dissipation rate where t_ell is defined.

- `src/Forcing.jl`:621  (Linear)
- `src/Forcing.jl`:770  (VarianceController)
- `docs/ARCHITECTURE.md`:2424  (Architecture / 11. Decision log)

### 2026-12-14-documentation-review-01-063  The module map's lead-ins to its lists are verbless fragments, one of them spliced to a clause with a semicolon: 'The strategies; each but ...', 'The stationary state a run predicts for its forcing, from provisional values:', 'Construction and persistence:'. The list entries themselves are settled, but these lead-ins are prose lines without a verb.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@api-Forcing`, decided by an agent; carried over from an earlier run, which left it open.

Each of the three lines has no finite verb of its own; the first pairs a bare noun phrase with an independent clause via a semicolon.

**Fix.** Give each lead-in a verb, e.g. 'The strategies are these; each but NoForcing acts on a band ...', 'Two functions predict the stationary state ...', 'Two objects serve construction and persistence:'.

- `src/Forcing.jl`:51  (Forcing)
- `src/Forcing.jl`:63  (Forcing)
- `src/Forcing.jl`:68  (Forcing)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-064  The placeholder values are attributed to 'this package's first sweep', a reference the reader cannot resolve from the page: what sweep, of which runs, at what resolution and Reynolds number is not said, so the provenance of the numbers 0.72 / 0.56 / 0.47 is opaque.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-Forcing`, decided by an agent; carried over from an earlier run, which left it open.

No sweep is described or linked anywhere on the page.

**Fix.** State briefly what was measured (the forcing, band, resolution and Reynolds-number range of the runs) or drop the reference and call the values provisional measurements.

- `src/Forcing.jl`:989  (kinetic_energy_in_box_units)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-065  The page's closing sentence uses the package's build vocabulary without saying what it means. Nothing on the page defines 'umbrella module', 'include order' or 'public surface'. A physicist who is new to the package cannot tell what the include order is, or why a visitor should care. The sentence describes how the code is built and gives the reader nothing they can act on.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-GBGHomogeneousTurbulence`, decided by an agent; carried over from an earlier run, which left it open.

The page never mentions an include order anywhere else, and never says what the 'public surface' is, for example the exported names usable after `using GBGHomogeneousTurbulence`. 'Umbrella module' appears only here and is not tied to the module described at the top of the page.

**Fix.** Say what it means for the user, for example: 'Every exported name of the submodules is available after `using GBGHomogeneousTurbulence`.' Drop the include order, which is an implementation detail.

- `docs/src/api/GBGHomogeneousTurbulence.md`:8  (GBGHomogeneousTurbulence)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-066  The page's central noun 'generator' is used from its first section on without being said to mean the right-hand side of the equations of motion (the evolution operator). A cold reader meets 'the conditions the generator is built from' before any sentence says what a generator is; the module map speaks of 'equations of motion' and never uses the word.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Generator`, decided by an agent; carried over from an earlier run, which left it open.

No sentence on the page binds 'generator'; the nearest is 'The right-hand side is held as one object', which comes after the first use and does not name it.

**Fix.** Bind it at first use, e.g. in the module map: '... the equations of motion — their generator, the right-hand side that advances the state — ...'.

- `docs/src/api/Generator.md`:10  (Generator / Flow conditions)
- `src/Generator.jl`:228  (ResolvedGenerator)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-067  Several of the package's own nouns are used before anything on the page defines or links them: 'observables cache' (unlinked in the module map; ObservablesCache is linked only later), 'verbs' for the protocol functions, and 'radial kernel' for a forcing rate that is stored as nothing.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Generator`, decided by an agent; carried over from an earlier run, which left it open.

'radial kernel' is never said to be a rule evaluated per mode from the wavenumber magnitude; 'verb' is never said to mean one of the protocol's functions; 'observables cache' is first linked in the ResolvedGenerator docstring.

**Fix.** Link ObservablesCache at the module map's mention; gloss 'radial kernel' once (a function of the wavenumber magnitude evaluated per mode, not an array); say 'protocol functions' or define 'verb' where the protocol is introduced.

- `src/Generator.jl`:29  (Generator)
- `src/Generator.jl`:255  (ResolvedGenerator)
- `src/Generator.jl`:276  (ResolvedGenerator)
- `src/Generator.jl`:564  (velocity_integrating_factor)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-068  The 'displaced velocity' and the keyword displaced_velocity_current are used in the ResolvedGenerator docstring before the page says what either is; the velocity on the half-cell-shifted grid is only described in scalar_rhs!.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Generator`, decided by an agent; carried over from an earlier run, which left it open.

The preceding text speaks only of 'buffers for evaluating on the half-cell-shifted grid'; 'displaced velocity' as the velocity recovered there is never bound, and displaced_velocity_current is defined as a scalar_rhs! keyword further down the page.

**Fix.** Bind it at first use: 'the displaced velocity (the velocity recovered on the grid shifted by half a cell)', and name displaced_velocity_current as scalar_rhs!'s keyword there.

- `src/Generator.jl`:255  (ResolvedGenerator)
- `src/Generator.jl`:255  (ResolvedGenerator)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-069  Code names appear that nothing on the page binds: `ω` in velocity_rhs!, whose argument is `ω_consumed`; the field `phase_shift.u_shifted` of an undocumented scratch object; and `domain.dealias`, a field of FixedDomain glossed only as 'the low-pass'.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-Generator`, decided by an agent; carried over from an earlier run, which left it open.

The signature is velocity_rhs!(N̂, generator, û, u, ω_consumed, domain), so `ω` is not an argument; u_shifted is a field of no documented type; dealias is a field the page never lists.

**Fix.** Write `ω_consumed` (or the vorticity in math); describe the scratch in words ('the displaced-velocity buffer of phase_shift'); say 'the domain's dealiasing multiplier' at first use.

- `src/Generator.jl`:458  (velocity_rhs!)
- `src/Generator.jl`:281  (ResolvedGenerator)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-070  prepare!'s domain argument is bound to 'the rates', but the same docstring says the rates are not touched in prepare!. The binding refers to work the function does not do, so the reader has no meaning for the argument.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-Generator`, decided by an agent; carried over from an earlier run, which left it open.

Both sentences are in the prepare! docstring; one binds domain to forming the rates and the other says the rates are not formed there.

**Fix.** Bind domain to what prepare! actually uses it for (the grid over which the forcings advance their state), or drop the claim about rates.

!!! warning "The code may be what is wrong"
    The reader believed the documentation and the code disagree, and that the code is the wrong half. That is a question for the owner, not a documentation fix.

- `src/Generator.jl`:363  (prepare!)
- `src/Generator.jl`:356  (prepare!)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-071  A class of identity sentences and one section intro have no main verb: each is a bare noun phrase ending in a full stop or a colon. The reynolds_* and kolmogorov_* docstrings on the same page were rewritten to 'The function computes ...', so the verbless form survives only in the older docstrings.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@api-Observables`, decided by an agent; carried over from an earlier run, which left it open.

Each quoted sentence is subject plus modifiers with no finite verb, e.g. 'The scalar variance ⟨φ²⟩ of the scalar field φ (for a mean-zero φ).'

**Fix.** Give each a verb, as the Reynolds-number docstrings already do: 'The function computes the scalar variance ...', 'This section measures the energy spectrum ...'.

- `docs/src/api/Observables.md`:92  (Observables / Spectrum and length scale)
- `src/Observables.jl`:343  (scalar_variance)
- `src/Observables.jl`:355  (scalar_dissipation)
- `src/Observables.jl`:181  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:271  (max_speed)
- `src/Observables.jl`:92  (dissipation)
- `src/Observables.jl`:525  (integral_length)
- `src/Observables.jl`:64  (kinetic_energy)
- `docs/src/api/Observables.md`:31  (Observables / The fused energy–dissipation pairs)
- `docs/src/notation.md`:129  (Notation / Forcing)
- `docs/src/observables_cache.md`:362  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/ARCHITECTURE.md`:363  (Architecture / 4. Modules / 4.3 `Observables` — the measured functions of the state)
- `docs/ARCHITECTURE.md`:653  (Architecture / 4. Modules / 4.8 `Phenomenology` — the reference laws (extraction-bound))
- `docs/ARCHITECTURE.md`:826  (Architecture / 7. Deliberately deferred)
- `docs/ARCHITECTURE.md`:986  (Architecture / 10. Conventions)
- `docs/ARCHITECTURE.md`:987  (Architecture / 10. Conventions)
- `docs/ARCHITECTURE.md`:1101  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1319  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1803  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3239  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3360  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3412  (Architecture / 11. Decision log)
- `docs/src/notation.md`:77  (Notation / Diagnostics)
- `docs/src/notation.md`:78  (Notation / Diagnostics)
- `docs/src/validation.md`:208  (Validation — code-to-code comparison against TurTLE / Results / Deliberately not compared in this round)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-072  The page leans on the package's run vocabulary without defining it: 'the state', 'iteration' and 'each iteration's end', 'deposits', 'the run's fixed computation schedule', 'the adaptive-CFL path', 'the warm-up' and its 'skewness gate' / 'warm-up detector', and 'this per-call tensor scratch'. A cold reader learns nowhere on the page what an iteration is (a time step? a stage?), what it means for the iteration to deposit a value, or what the warm-up is before warmup! is linked much later in an admonition.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Observables`, decided by an agent; carried over from an earlier run, which left it open.

Module map: 'reads the value stored at each iteration's end'; Vorticity recovery: 'the field-valued observable the iteration deposits'; Derivative skewness intro: 'can gate the warm-up' with no link; 'this per-call tensor scratch' has no antecedent until the admonition below.

**Fix.** Bind each at first use in a clause (an iteration is one time step of the run; to deposit is to store in the observables cache), or link the first mention to its definition (warmup! at 'the warm-up', Simulation for the state).

- `src/Observables.jl`:21  (Observables)
- `docs/src/api/Observables.md`:83  (Observables / Vorticity recovery)
- `docs/src/api/Observables.md`:64  (Observables / Derivative skewness)
- `src/Observables.jl`:454  (derivative_skewness)
- `src/Observables.jl`:291  (max_speed)
- `src/Observables.jl`:291  (max_speed)
- `src/Observables.jl`:34  (Observables)
- `src/Observables.jl`:437  (derivative_skewness)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-073  Backend names appear in code spans with neither a link nor a defining clause: `VectorPointValues`, `ScalarPointValues` and `symmetric_gradient`. The point-values types carry a whole method of kinetic_energy, scalar_variance, max_speed and dissipation, yet 'the points' they average over are never said to be anything (particle positions?).

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Observables`, decided by an agent; carried over from an earlier run, which left it open.

'On `VectorPointValues` it averages over the points.' — neither the type nor the points are introduced anywhere on the page.

**Fix.** Link each to its definition in the field library's documentation, and say in a clause what the points are (field values sampled at a set of positions, such as the tracked particles).

- `src/Observables.jl`:69  (kinetic_energy)
- `src/Observables.jl`:343  (scalar_variance)
- `src/Observables.jl`:271  (max_speed)
- `src/Observables.jl`:437  (derivative_skewness)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-074  The term 'Kolmogorov velocity' is bound to two different quantities on the same page: reynolds_box calls $(\varepsilon L)^{1/3}$ the Kolmogorov velocity of a box-sized eddy, while kolmogorov_velocity defines the Kolmogorov velocity as $u_\eta = (\varepsilon\nu)^{1/4}$. A field reader knows the second meaning, so the first reads as an error.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Observables`, decided by an agent; carried over from an earlier run, which left it open.

reynolds_box: 'with the Kolmogorov velocity $(\varepsilon L)^{1/3}$ of that eddy'; kolmogorov_velocity: 'computes the Kolmogorov velocity $u_\eta = (\varepsilon\nu)^{1/4}$'.

**Fix.** Call $(\varepsilon L)^{1/3}$ 'the inertial-range velocity scale of an eddy of size L' (or the box velocity unit), keeping 'Kolmogorov velocity' for $u_\eta$.

- `src/Observables.jl`:592  (reynolds_box)
- `docs/src/notation.md`:21  (Notation / Conventions)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-075  reynolds_box presupposes a statement the page does not contain: 'the Reynolds axis the kinetic energy in box units $\tilde{k}$ is stated against' refers to some law of $\tilde k$ against $\mathrm{Re}_{\mathrm{box}}$ that a cold reader has never seen, and $\tilde k$ is given its formula only in the next docstring (reynolds_taylor).

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-Observables`, decided by an agent; carried over from an earlier run, which left it open.

The sentence uses the definite 'the Reynolds axis ... is stated against' with no antecedent on the page; $\tilde{k} = k/(\varepsilon L)^{2/3}$ first appears in reynolds_taylor.

**Fix.** Bind $\tilde k = k/(\varepsilon L)^{2/3}$ here and say plainly what is plotted against $\mathrm{Re}_{\mathrm{box}}$, or drop the clause.

- `src/Observables.jl`:600  (reynolds_box)
- `docs/ARCHITECTURE.md`:44  (Architecture / 1. Identity)
- `docs/ARCHITECTURE.md`:46  (Architecture / 1. Identity)
- `docs/ARCHITECTURE.md`:434  (Architecture / 4. Modules / 4.4 `Forcing` — the source)
- `docs/ARCHITECTURE.md`:573  (Architecture / 4. Modules / 4.7 `SimulationRun` — the front door)
- `docs/ARCHITECTURE.md`:916  (Architecture / 9. Invariants — the deliberate absences)
- `docs/ARCHITECTURE.md`:3204  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3210  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3215  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3255  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3258  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3262  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3268  (Architecture / 11. Decision log)
- `docs/src/api/Forcing.md`:40  (Forcing / The stationary-state model)
- `docs/src/notation.md`:21  (Notation / Conventions)
- `docs/src/notation.md`:98  (Notation / Derived scales)
- `src/Forcing.jl`:66  (Forcing)
- `src/Forcing.jl`:774  (VarianceController)
- `src/Forcing.jl`:968  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:968  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:968  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:1029  (band_energy_fraction)
- `src/Forcing.jl`:1029  (band_energy_fraction)
- `src/Observables.jl`:601  (reynolds_box)
- `src/Observables.jl`:637  (reynolds_taylor)
- `src/Observables.jl`:637  (reynolds_taylor)
- `src/SimulationRun.jl`:302  (Simulation)
- `src/SimulationRun.jl`:302  (Simulation)
- `src/SimulationRun.jl`:302  (Simulation)
- `src/SimulationRun.jl`:321  (Simulation)
- `src/SimulationRun.jl`:328  (Simulation)
- `src/SimulationRun.jl`:392  (Simulation)
- `src/SimulationRun.jl`:471  (Simulation)
- `src/SimulationRun.jl`:478  (Simulation)
- `src/SimulationRun.jl`:582  (predicted_stationary_state)
- `src/SimulationRun.jl`:608  (predicted_stationary_state)
- `src/Forcing.jl`:972  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:973  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:1030  (band_energy_fraction)
- `src/Observables.jl`:638  (reynolds_taylor)
- `src/SimulationRun.jl`:304  (Simulation)
- `src/SimulationRun.jl`:305  (Simulation)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-076  The identity sentences of three scheme docstrings and one section intro are noun phrases with no main verb: they name the scheme but never say what it is or does.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@api-ParticlePropagator`, decided by an agent; carried over from an earlier run, which left it open.

Read aloud, none has a finite verb: 'Second-order Heun-in-time on the velocity ... the one-step member ...'; 'The k-step ... predictor–corrector ..., of order k+1:'; 'Variable-step ... integration of order k — ... — buying accuracy ...' (a participle only); 'How the positions are advanced ... — the ... counterpart' (a subordinate clause plus apposition).

**Fix.** Give each a verb: 'Heun is the second-order ... scheme ...', 'ABM(k) is the k-step ...', 'AB(k) integrates the trajectories with the variable-step Adams–Bashforth formula of order k ...', 'A particle integration scheme advances the positions over one step ...'.

- `src/ParticlePropagator.jl`:124  (Heun)
- `src/ParticlePropagator.jl`:66  (ABM)
- `src/ParticlePropagator.jl`:152  (AB)
- `docs/src/api/ParticlePropagator.md`:11  (ParticlePropagator / The particle integration scheme)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-077  The Heun display uses X, t_n, t_{n+1} and u without binding them in words; the ABM and AB displays likewise leave X (and u) unbound. A reader has to guess that X is the tracer positions and u the Eulerian velocity field.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-ParticlePropagator`, decided by an agent; carried over from an earlier run, which left it open.

No sentence in Heun, ABM or AB says 'X the tracer positions', 'u the velocity field' or 't_n the time at the start of the step'; only Δt and L are bound ('over $\Delta t$', '$L$ the box side').

**Fix.** Bind once per docstring before the display: 'with X the tracer positions, u the velocity field and t_n, t_{n+1} the times at the two ends of the step'.

- `src/ParticlePropagator.jl`:135  (Heun)
- `src/ParticlePropagator.jl`:72  (ABM)
- `src/ParticlePropagator.jl`:164  (AB)

### 2026-12-14-documentation-review-01-078  Package terms of art are used before any definition or link: 'the trail the observables cache keeps' (module map; trail is only linked much later, observables cache only in advect!'s argument list), 'the recorded Lagrangian acceleration', and 'the field deposit'.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-ParticlePropagator`, decided by an agent; carried over from an earlier run, which left it open.

The page never says what a trail is (a short history of time-labelled samples) before using it, nor that the run records an acceleration from it; 'observables cache' is first used unlinked in the module docstring and the section intro; 'the field deposit' is a distinct form of deposit! the page never introduces.

**Fix.** Define or @ref-link each at first use: link 'trail' to velocity_at_particles_trail and 'observables cache' to ObservablesCache in the module map; say in Heun that the acceleration is the time derivative the trail records from its samples; name the field form of deposit! with a link.

- `src/ParticlePropagator.jl`:21  (ParticlePropagator)
- `src/ParticlePropagator.jl`:142  (Heun)
- `src/ParticlePropagator.jl`:308  (advect!)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-079  A quantitative claim rests on a measurement the page never describes: 'lowered the floor fifty-fold' — raised from what degree to what, for which interpolant, at what grid — is unreadable without another file.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-ParticlePropagator`, decided by an agent; carried over from an earlier run, which left it open.

The past tense reports an experiment ('lowered') whose setup appears nowhere on the page; a cold reader cannot tell which interpolants were compared.

**Fix.** State the comparison in the sentence (from which reproduction degree to which, at which smoothness) or cite its source; otherwise state the dependence without the unanchored number.

- `src/ParticlePropagator.jl`:192  (AB)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-080  TurTLE is named as if known: a reader new to the package is not told it is another pseudospectral DNS code.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-ParticlePropagator`, decided by an agent; carried over from an earlier run, which left it open.

No gloss ('the TurTLE DNS code of Lalescu et al.') accompanies the first and only mention.

**Fix.** Gloss it in the clause: 'the scheme the pseudospectral code TurTLE uses for its tracers'.

- `src/ParticlePropagator.jl`:152  (AB)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-081  Several section introductions on the page are noun phrases with no main verb, standing as the whole paragraph under their heading.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@api-Particles`, decided by an agent; carried over from an earlier run, which left it open.

Each quoted intro is a complete paragraph that ends in a full stop but has no finite main verb: 'Tracer positions plus a selectable interpolation scheme, with the accessor ...'; 'The last few samples ... and its time derivative along the trajectories.'; 'The memory-locality order the gathers visit the tracers in — a value-preserving accelerator: ...' (only the relative clause has a verb); 'The HDF5 persistence of a tracer set and of a trail, each one self-describing group, available once HDF5 is loaded.'

**Fix.** Give each intro a subject and verb, e.g. 'This section documents the tracer set: its positions, its interpolation scheme, and the accessor ...'; 'A trail keeps the last few samples ...'; 'A traversal is the memory-locality order ...'; 'Two pairs of functions persist a tracer set and a trail to HDF5 ...'.

- `docs/src/api/Particles.md`:11  (Particles / The tracer set)
- `docs/src/api/Particles.md`:44  (Particles / The trail of a quantity)
- `docs/src/api/Particles.md`:60  (Particles / The traversal order)
- `docs/src/api/Particles.md`:95  (Particles / Persistence)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-082  The Tracers docstring and its examples rely on the package's observables-cache vocabulary ('deposited observable', 'the particle form of deposit!', 'the run's observables cache', 'throws if stale') without defining any of it on the page.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Particles`, decided by an agent; carried over from an earlier run, which left it open.

A cold reader is told the velocities are 'a deposited observable' written by 'the particle form of deposit!' into 'the run's observables cache', and the example comments say the read 'throws if stale'. Nothing on the page says what a deposit or the observables cache is, what makes a value stale, or which form of deposit! is 'the particle form'. The ParticleTrail field 'cache_owned' leans on the same unstated idea.

**Fix.** Bind the idea in one clause at first use, e.g. 'the run stores the velocity at the particles once per iteration in its cache of measured quantities, and reading it after the state has moved on without a new store throws', or link each term to where it is defined.

- `src/Particles.jl`:120  (Tracers)
- `src/Particles.jl`:96  (Tracers)
- `docs/src/api/Particles.md`:86  (Particles / Wiring tracers into a run)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-083  'Push' as the name of the particle step, and 'displacement terms', are package terms used without definition.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Particles`, decided by an agent; carried over from an earlier run, which left it open.

The unwrapped_positions field is said to be 'advanced by every push with the same displacement terms'. The wiring section says advance! 'pushes it every iteration'. The page never says that a push is one time step of the particle positions, or what the displacement terms are.

**Fix.** Say 'advanced at every particle step by the same displacement as the wrapped positions' (and 'advance! moves the tracers every iteration'), or define 'push' once where it first appears.

- `src/Particles.jl`:131  (Tracers)
- `docs/src/api/Particles.md`:77  (Particles / Wiring tracers into a run)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-084  The time $t_n$ (and, in the example comments, u and X) is used without being bound in plain language where it first appears.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-Particles`, decided by an agent; carried over from an earlier run, which left it open.

time_derivative! writes '$\mathrm{d}^{m}f/\mathrm{d}t^{m}$ at $t_n$' and never says that $t_n$ is the time of the newest sample. The comment in the Tracers example, 'u(tₙ, X(tₙ))', comes before any definition of $t_n$ or $\boldsymbol{X}$ on the page (X is bound only later, in unwrapped_positions). The comment also sets mathematics in a code comment, where it will not render as mathematics.

**Fix.** In time_derivative! write 'at the newest sample's time $t_n$'. Replace the comment with words, e.g. '# the velocity at each tracer, at the newest sample time'.

- `src/Particles.jl`:584  (time_derivative!)
- `src/Particles.jl`:96  (Tracers)
- `docs/src/api/Particles.md`:86  (Particles / Wiring tracers into a run)

### 2026-12-14-documentation-review-01-085  The package's term 'register' (a field-sized array a scheme computes one stage into and overwrites at the next) is used from the module map onward, in the scheme docstrings' cost and storage statements, but is defined only later on the page, in the IntegratorBuffers docstring. A cold reader meets 'two field-sized registers' and 'dearer by one register per field' with no definition.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Propagator`, decided by an agent; carried over from an earlier run, which left it open.

First uses in the module map and the IFLowStorageRK3/IFLowStorageRK4/IFSSPRK3 docstrings; the definition 'Each such array is a register: storage a scheme computes one stage into and overwrites at the next' appears only in IntegratorBuffers, further down.

**Fix.** Define 'register' in a clause at its first use (the module map or the section intro), or link that first use to the IntegratorBuffers definition.

- `src/Propagator.jl`:33  (Propagator)
- `src/Propagator.jl`:256  (IFLowStorageRK3)
- `src/Propagator.jl`:531  (IFSSPRK3)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-086  The observables-cache vocabulary is used without a definition on the page: 'slot', 'producer', 'recovery'/'stage recoveries', 'trail of the velocity at the particles', 'the tracer push'. A cold reader cannot tell what a slot is, what produces it, what a recovery recovers, or what the trail is; 'producer' is first glossed (by example) only in deposit!, after IntegratorBuffers has already used it.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Propagator`, decided by an agent; carried over from an earlier run, which left it open.

IntegratorBuffers: 'The observables cache's slots serve the same purpose mid-iteration — the step computes its stage recoveries into them' and 'a slot IS its producer's register'; deposit!: 'The particle form adds one sample to the trail of the velocity at the particles'.

**Fix.** Bind each at first use in a clause: a slot as the cache's storage for one observable, a recovery as the transform back to physical representation, the producer as the step or tracer push that writes it, the trail as the last few time-labelled samples of the velocity at the particles; or link each first use to its definition.

- `src/Propagator.jl`:95  (IntegratorBuffers)
- `src/Propagator.jl`:95  (IntegratorBuffers)
- `src/Propagator.jl`:756  (deposit!)
- `src/Propagator.jl`:726  (deposit!)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-087  Capitals are used as emphasis ('IS'), which the rule forbids outright; the stress should be carried by word order or, if earned, italic.

Rule: `RULE.DOC.EMPHASIS_RARE`.  
Reported by `withheld@api-Propagator`, decided by an agent; carried over from an earlier run, which left it open.

The word 'IS' is set in capitals inside a sentence for stress.

**Fix.** Write 'a slot is its producer's register' and let the sentence's position carry the stress, or set 'is' in italic if the stress is earned.

- `src/Propagator.jl`:95  (IntegratorBuffers)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-088  The displayed stability limit ends with a comma, and the next line starts a new capitalised sentence, so the sentence around the display is left unterminated and the following one reads as a run-on.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@api-Propagator`, decided by an agent; carried over from an earlier run, which left it open.

'whose imaginary-axis stability limit is \[y_s = ... \approx 3.3407,\] That limit is a factor 1.93 above ...'

**Fix.** End the display with a full stop, or continue with a lowercase clause ('a factor 1.93 above ...').

- `src/Propagator.jl`:291  (IFLowStorageRK4)
- `docs/ARCHITECTURE.md`:2585  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2597  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2963  (Architecture / 11. Decision log)
- `docs/src/notation.md`:119  (Notation / Numerics)
- `src/Propagator.jl`:226  (IFLowStorageRK3)
- `src/Propagator.jl`:533  (IFSSPRK3)
- `src/Propagator.jl`:839  (recommended_cfl)
- `src/Propagator.jl`:843  (recommended_cfl)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-089  The diffusivity symbol D of the integrating factor is bound only for the velocity: the parenthesis says 'D = nu for the velocity' and then 'varkappa = nu/Sc for the scalar', which defines varkappa but never says that D takes that value for the scalar.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-Propagator`, decided by an agent; carried over from an earlier run, which left it open.

'($D = \nu$ for the velocity, $\varkappa = \nu/\mathrm{Sc}$ for the scalar)'; IFHeun later writes it correctly as 'at $D = \nu$ and $D = \varkappa = \nu/\mathrm{Sc}$'.

**Fix.** Write '$D = \varkappa = \nu/\mathrm{Sc}$ for the scalar', with varkappa named as the scalar diffusivity and Sc as the Schmidt number.

- `src/Propagator.jl`:230  (IFLowStorageRK3)
- `docs/ARCHITECTURE.md`:267  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/ARCHITECTURE.md`:300  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/src/index.md`:97  (GBGHomogeneousTurbulence.jl / What it solves)
- `docs/src/observables_cache.md`:266  (The observables cache / 2. The system / 2.1 The equations)

### 2026-12-14-documentation-review-01-090  The Nyquist wavenumber symbol kappa_Ny is used unbound in three docstrings that never define it; on the page it first appears in DealiasingStrategy, before TwoThirds binds it, and truncate_to_band! and max_resolved_wavenumber use it without binding it (max_retained_wavenumber writes the Nyquist out as N/2 2pi/L instead).

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-SimulationDomain`, decided by an agent; carried over from an earlier run, which left it open.

DealiasingStrategy: 'truncated spherically at \tfrac{2\sqrt{2}}{3}\kappa_{\mathrm{Ny}}' with no binding in that docstring; the binding 'where \kappa_{\mathrm{Ny}} = \tfrac{N}{2}\cdot\tfrac{2\pi}{L} is the Nyquist wavenumber' comes later in TwoThirds. truncate_to_band! and max_resolved_wavenumber bind N and L but not kappa_Ny.

**Fix.** Bind kappa_Ny in plain words at its first use in each of these docstrings (e.g. 'the grid Nyquist wavenumber \kappa_{\mathrm{Ny}} = \tfrac{N}{2}\tfrac{2\pi}{L}').

- `src/SimulationDomain.jl`:54  (DealiasingStrategy)
- `src/SimulationDomain.jl`:528  (truncate_to_band!)
- `src/SimulationDomain.jl`:442  (max_resolved_wavenumber)
- `docs/ARCHITECTURE.md`:2133  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2503  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2527  (Architecture / 11. Decision log)
- `docs/src/validation.md`:44  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/src/validation.md`:43  (Validation — code-to-code comparison against TurTLE / The physics point)

### 2026-12-14-documentation-review-01-091  Package terms of art are used without a defining clause or link on this page: 'the seeders' (whose warning, on what initial spectrum), a 'lazy' kernel in the module map (only explained later in FixedDomain's Fields), and the 'displaced-evaluation scratch' / the integrating factor whose exponential is per mode, which assume the reader knows how this package assembles and integrates a step.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-SimulationDomain`, decided by an agent; carried over from an earlier run, which left it open.

No sentence on the page says what a seeder is or that the run uses an integrating factor; 'lazy' is first glossed ('never materialized — evaluated per mode') in the squared_wavenumber_kernel field entry, after the module map uses it.

**Fix.** Gloss each in a clause where first used (e.g. 'the random initial-condition seeders' warning ...'), or link it to its definition.

- `src/SimulationDomain.jl`:409  (max_retained_wavenumber)
- `src/SimulationDomain.jl`:14  (SimulationDomain)
- `src/SimulationDomain.jl`:161  (PhaseShift)
- `src/SimulationDomain.jl`:109  (HouLi)
- `docs/ARCHITECTURE.md`:207  (Architecture / 4. Modules / 4.1 `State` and `SimulationDomain` — the field and the frame it lives on)
- `docs/ARCHITECTURE.md`:297  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/ARCHITECTURE.md`:303  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/ARCHITECTURE.md`:311  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/ARCHITECTURE.md`:370  (Architecture / 4. Modules / 4.3 `Observables` — the measured functions of the state)
- `docs/ARCHITECTURE.md`:1633  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2966  (Architecture / 11. Decision log)
- `docs/src/notation.md`:63  (Notation / Spectral representation and operators)
- `docs/src/notation.md`:67  (Notation / Spectral representation and operators)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-092  Several sentences, mainly section introductions and identity sentences, are noun phrases with no main verb. Each is a head noun with an appositive after a dash, so it does not read aloud as a sentence.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@api-SimulationDomain`, decided by an agent; carried over from an earlier run, which left it open.

'The reusable, read-only frame every buffer is allocated from — the FixedDomain, a fixed, unsheared periodic cube (...)': the only verb sits in the relative clause. The Dealiasing strategies intro and the FixedDomain/module identity sentences have the same shape.

**Fix.** Give each a main verb, e.g. 'The FixedDomain is the reusable, read-only frame every buffer is allocated from: ...'; 'FixedDomain takes one of these aliasing-control strategies: ...'.

- `docs/src/api/SimulationDomain.md`:10  (SimulationDomain / The discretized box)
- `docs/src/api/SimulationDomain.md`:19  (SimulationDomain / Dealiasing strategies)
- `src/SimulationDomain.jl`:13  (SimulationDomain)
- `src/SimulationDomain.jl`:203  (FixedDomain)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-093  The symbol f in the Reynolds-number scaling is bound nowhere; the nearest binding is f_res, glossed only as 'the resolved-Nyquist fraction', which the page never explains (fraction of what, and what values the strategies take).

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-SimulationRun`, decided by an agent; carried over from an earlier run, which left it open.

The 2/3-rule paragraph introduces f_res; the HouLi admonition then writes a bare f, so the reader must guess that f is f_res and cannot check the 13% and 26% figures.

**Fix.** Bind f once in plain words (the ratio of the strategy's resolved cutoff to the Nyquist wavenumber, 2/3, 4/5 or sqrt(2)/3...) and use the same symbol in both places.

- `src/SimulationRun.jl`:345  (Simulation)
- `src/SimulationRun.jl`:322  (Simulation)
- `docs/ARCHITECTURE.md`:637  (Architecture / 4. Modules / 4.8 `Phenomenology` — the reference laws (extraction-bound))
- `docs/ARCHITECTURE.md`:659  (Architecture / 4. Modules / 4.8 `Phenomenology` — the reference laws (extraction-bound))
- `docs/ARCHITECTURE.md`:669  (Architecture / 4. Modules / 4.8 `Phenomenology` — the reference laws (extraction-bound))
- `docs/ARCHITECTURE.md`:828  (Architecture / 7. Deliberately deferred)
- `docs/ARCHITECTURE.md`:1060  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3025  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3031  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3033  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3035  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3038  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3049  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3127  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3128  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3283  (Architecture / 11. Decision log)
- `docs/src/examples/two_peak_scalar_mixing.md`:21  (Two-peak scalar mixing / Preparing the velocity field)
- `docs/src/examples/two_peak_scalar_mixing.md`:68  (Two-peak scalar mixing / Releasing the scalar)
- `docs/src/examples/two_peak_scalar_mixing.md`:213  (Two-peak scalar mixing / Plotting the results)
- `docs/src/examples/two_peak_scalar_mixing.md`:236  (Two-peak scalar mixing / Mixing on a 512³ grid)
- `docs/src/notation.md`:52  (Notation / Parameters)
- `docs/src/notation.md`:103  (Notation / Derived scales)
- `docs/src/validation.md`:49  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/src/validation.md`:100  (Validation — code-to-code comparison against TurTLE / Results / Energy and dissipation, ``k(t)`` and ``\varepsilon(t)``)
- `docs/src/validation.md`:103  (Validation — code-to-code comparison against TurTLE / Results / Energy and dissipation, ``k(t)`` and ``\varepsilon(t)``)
- `docs/src/notation.md`:117  (Notation / Numerics)

### 2026-12-14-documentation-review-01-094  The page distinguishes a 'retained band' from a 'resolved band' without defining either; the reader cannot tell what separates them.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-SimulationRun`, decided by an agent; carried over from an earlier run, which left it open.

Only the HouLi admonition later hints that the resolved cutoff is where damping overtakes viscosity; 'retained band' is never explained.

**Fix.** Define both in a clause at the dealiasing keyword: the retained band is the modes the dealiasing keeps, the resolved band the modes trusted as dynamics.

- `src/SimulationRun.jl`:370  (Simulation)
- `docs/ARCHITECTURE.md`:1115  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1127  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1129  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1131  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1244  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1954  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2524  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2712  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3029  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3032  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3037  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3078  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3082  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3267  (Architecture / 11. Decision log)
- `docs/src/api/SimulationDomain.md`:32  (SimulationDomain / Dealiasing strategies)
- `docs/src/examples/two_peak_scalar_mixing.md`:21  (Two-peak scalar mixing / Preparing the velocity field)
- `docs/src/notation.md`:99  (Notation / Derived scales)
- `docs/src/notation.md`:116  (Notation / Numerics)
- `docs/src/notation.md`:117  (Notation / Numerics)
- `docs/src/notation.md`:154  (Notation / Vocabulary)
- `docs/src/validation.md`:41  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/src/validation.md`:43  (Validation — code-to-code comparison against TurTLE / The physics point)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-095  The 'gathers' and the 'traversal order' are used in the Simulation docstring before the page defines them, which happens only under ParticleTracking's traversal_mode.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-SimulationRun`, decided by an agent; carried over from an earlier run, which left it open.

A reader of the Simulation docstring meets 'the traversal order' and 'the gathers visit the tracers in' with no gloss.

**Fix.** Gloss at first use: a gather is the interpolation of a field at the tracer positions; the traversal order is the memory-locality order they are visited in.

- `src/SimulationRun.jl`:279  (Simulation)
- `src/SimulationRun.jl`:496  (Simulation)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-096  A sentence in the Simulation Fields list has no verb.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@api-SimulationRun`, decided by an agent; carried over from an earlier run, which left it open.

It reads as a fragment after the bullet's full stop.

**Fix.** Give it a verb: 'They are nothing, and false, when the run carries no tracers.'

- `src/SimulationRun.jl`:498  (Simulation)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-097  'Trail' (of the velocity at the particles) is a package term used without definition.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-SimulationRun`, decided by an agent; carried over from an earlier run, which left it open.

The page elsewhere speaks of 'earlier tracer velocities' and 'earlier samples', but never says these are what 'trail' names.

**Fix.** Define it in a clause at first use: the last few time-labelled samples of the velocity at the tracers that the multistep scheme works from.

- `src/SimulationRun.jl`:172  (ParticleTracking)
- `src/SimulationRun.jl`:1702  (read_simulation)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-098  'The model' is used as if the reader knows which model the prediction rests on; the page never names it.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-SimulationRun`, decided by an agent; carried over from an earlier run, which left it open.

Two admonitions end 'as good as the model' and 'the model's placeholder', with no prior mention of a model.

**Fix.** Say what the model is: the provisional fit of the kinetic energy in box units and of the band's share of k.

- `src/SimulationRun.jl`:481  (Simulation)
- `src/SimulationRun.jl`:608  (predicted_stationary_state)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-099  'The box time' and 'a correlation time in box units' are unexplained; the page defines box units for k only later, and never a box time.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-SimulationRun`, decided by an agent; carried over from an earlier run, which left it open.

A reader cannot tell what time scale the StochasticOU correlation time is converted with.

**Fix.** Bind the box time explicitly, e.g. L/(epsilon L)^{1/3} = L^{2/3} epsilon^{-1/3}, at this use.

- `src/SimulationRun.jl`:116  (PassiveScalar)

### 2026-12-14-documentation-review-01-100  'The seeders' are named as actors without the page saying what they are.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-SimulationRun`, decided by an agent; carried over from an earlier run, which left it open.

The page speaks of 'the random seed' and seeding, but never of seeders as objects.

**Fix.** Say 'the constructor warns' or name the seeding functions the reader would meet.

- `src/SimulationRun.jl`:407  (Simulation)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-101  'Version 0.3' is ambiguous: the sentence has just spoken of a schema version, so the reader cannot tell whether 0.3 is the schema's or the package's version.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-SimulationRun`, decided by an agent; carried over from an earlier run, which left it open.

'written by a newer schema version, or written with tracers before version 0.3' with no owner of the version.

**Fix.** Name whose version: 'before package version 0.3' or 'before schema version 0.3'.

- `src/SimulationRun.jl`:1707  (read_simulation)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-102  Three opening sentences on the page are noun phrases with no main verb: the module docstring's lead-in, the section intro of The state, and the identity sentence of ResolvedFields each name the thing and never say anything about it.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@api-State`, decided by an agent; carried over from an earlier run, which left it open.

Each one reads as a noun phrase, or a noun phrase followed by a colon and a list, so there is no predicate. For example, 'The record of what a run advances: the evolving fields in spectral representation ... and the evolving state of any forcing that carries one.' has no verb outside its relative clauses.

**Fix.** Give each one a verb, for example 'A ResolvedFields is the record of what a run advances: ...' and 'The state holds the evolving fields a run advances ...'.

- `src/State.jl`:12  (State)
- `docs/src/api/State.md`:10  (State / The state)
- `src/State.jl`:86  (ResolvedFields)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-103  The seeder docstrings use symbols the page never binds. The box side $L$ appears in the box's fundamental $2\pi/L$, and the wavevector $\boldsymbol{\kappa}$ and its magnitude $\kappa$ appear in the envelope and the shell spectrum. Nothing on the page says $L$ is the side length or that $\boldsymbol{\kappa}$ is the wavevector.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-State`, decided by an agent; carried over from an earlier run, which left it open.

$\kappa_{\mathrm{p}}$ is bound ('the wavenumber $\kappa_{\mathrm{p}}$'), but $L$ and $\boldsymbol{\kappa}$ are not. The only nearby mention, 'side length' in read_state, comes later and never names $L$.

**Fix.** Bind each one at first use, for example 'in units of the box's fundamental wavenumber $2\pi/L$, $L$ the side length of the box', and 'a Gaussian envelope on the mode amplitudes, $\boldsymbol{\kappa}$ the wavevector of a mode'.

- `src/State.jl`:189  (random_solenoidal_velocity_spectral!)
- `src/State.jl`:193  (random_solenoidal_velocity_spectral!)
- `src/State.jl`:189  (random_solenoidal_velocity_spectral!)
- `docs/ARCHITECTURE.md`:3469  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3475  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3495  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3496  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3498  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3499  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3507  (Architecture / 11. Decision log)
- `docs/src/notation.md`:115  (Notation / Numerics)

### 2026-12-14-documentation-review-01-104  Both seeders are mutators with no arrow in the signature, and each states its return only at the very end, after the caveat paragraph that tells the reader to keep $\kappa_{\mathrm{p}}$ well below the dealias cutoff and after the warm-up remark. The rule asks for the return sentence before any caveat.

Rule: `RULE.DOC.RETURNS`.  
Reported by `withheld@api-State`, decided by an agent; carried over from an earlier run, which left it open.

In each docstring, 'Returns `û`.' and 'Returns `φ̂`.' are the last lines, and 'Keep $\kappa_{\mathrm{p}}$ well below the dealias cutoff ...' comes before them.

**Fix.** Move 'Returns `û`.' and 'Returns `φ̂`.' to just after the identity sentence or the argument list, ahead of the caveat paragraph. Alternatively, give the signatures a '-> û' or '-> φ̂' arrow and drop the sentence.

- `src/State.jl`:183  (random_solenoidal_velocity_spectral!)
- `src/State.jl`:243  (random_scalar_spectral!)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-105  Two nouns assume package context the page never gives. The forcings are called 'strategies' without the page saying a forcing is a pluggable strategy. read_state refers to a format history ('a group written before forcing states were stored') that a cold reader cannot place: which version, and how is such a group recognised?

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-State`, decided by an agent; carried over from an earlier run, which left it open.

Nothing earlier on the page introduces forcing strategies or a change in the stored format.

**Fix.** Say 'every forcing but StochasticOU'. Name the earlier format concretely, for example 'a group that holds no forcing states reads with none'.

- `src/State.jl`:113  (ResolvedFields)
- `src/State.jl`:321  (read_state)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-106  The symbol $k$ is never bound on the page. It is first used in the large-eddy time $k/\varepsilon$ and later in 'the time averages of $k$ and $\varepsilon$', but nothing says that $k$ is the turbulent kinetic energy. A reader also sees $k$ beside the wavenumber $\kappa_{\max}$ and may take it for a wavenumber.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@examples-two_peak_scalar_mixing`, decided by an agent; carried over from an earlier run, which left it open.

Line 'The run is advanced for twenty large-eddy times $k/\varepsilon$ and written to an HDF5 file' is the first use of $k$; no earlier sentence defines it, and the later uses are bare too.

**Fix.** Bind $k$ at its first use, for example 'twenty large-eddy times $k/\varepsilon$, where $k$ is the turbulent kinetic energy'.

- `docs/src/examples/two_peak_scalar_mixing.md`:23  (Two-peak scalar mixing / Preparing the velocity field)
- `docs/src/examples/two_peak_scalar_mixing.md`:68  (Two-peak scalar mixing / Releasing the scalar)
- `docs/ARCHITECTURE.md`:3430  (Architecture / 11. Decision log)
- `docs/src/api/Observables.md`:30  (Observables / The fused energy–dissipation pairs)
- `docs/src/notation.md`:101  (Notation / Derived scales)
- `docs/src/notation.md`:104  (Notation / Derived scales)
- `docs/src/validation.md`:39  (Validation — code-to-code comparison against TurTLE / The physics point)

### 2026-12-14-documentation-review-01-107  The appositive 'the default ConstantPower forcing' follows 'a constant injection rate $\varepsilon$', so the sentence reads as if the rate $\varepsilon$ were the forcing. The phrase is meant to name the forcing scheme, but no noun in the sentence carries that meaning.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@examples-two_peak_scalar_mixing`, decided by an agent; carried over from an earlier run, which left it open.

'The run is forced at a constant injection rate $\varepsilon$, the default ConstantPower forcing.' Here the noun phrase is in apposition to the rate, a number, and not to a forcing.

**Fix.** Name the forcing as the subject, for example 'The run uses the default ConstantPower forcing, which injects energy at a constant rate $\varepsilon$.'

- `docs/src/examples/two_peak_scalar_mixing.md`:19  (Two-peak scalar mixing / Preparing the velocity field)
- `docs/ARCHITECTURE.md`:43  (Architecture / 1. Identity)
- `docs/ARCHITECTURE.md`:44  (Architecture / 1. Identity)
- `docs/ARCHITECTURE.md`:92  (Architecture / 2. Running a simulation)
- `docs/ARCHITECTURE.md`:348  (Architecture / 4. Modules / 4.3 `Observables` — the measured functions of the state)
- `docs/ARCHITECTURE.md`:350  (Architecture / 4. Modules / 4.3 `Observables` — the measured functions of the state)
- `docs/ARCHITECTURE.md`:367  (Architecture / 4. Modules / 4.3 `Observables` — the measured functions of the state)
- `docs/ARCHITECTURE.md`:431  (Architecture / 4. Modules / 4.4 `Forcing` — the source)
- `docs/ARCHITECTURE.md`:435  (Architecture / 4. Modules / 4.4 `Forcing` — the source)
- `docs/ARCHITECTURE.md`:586  (Architecture / 4. Modules / 4.7 `SimulationRun` — the front door)
- `docs/ARCHITECTURE.md`:587  (Architecture / 4. Modules / 4.7 `SimulationRun` — the front door)
- `docs/ARCHITECTURE.md`:589  (Architecture / 4. Modules / 4.7 `SimulationRun` — the front door)
- `docs/ARCHITECTURE.md`:654  (Architecture / 4. Modules / 4.8 `Phenomenology` — the reference laws (extraction-bound))
- `docs/ARCHITECTURE.md`:660  (Architecture / 4. Modules / 4.8 `Phenomenology` — the reference laws (extraction-bound))
- `docs/ARCHITECTURE.md`:668  (Architecture / 4. Modules / 4.8 `Phenomenology` — the reference laws (extraction-bound))
- `docs/ARCHITECTURE.md`:828  (Architecture / 7. Deliberately deferred)
- `docs/ARCHITECTURE.md`:915  (Architecture / 9. Invariants — the deliberate absences)
- `docs/ARCHITECTURE.md`:916  (Architecture / 9. Invariants — the deliberate absences)
- `docs/ARCHITECTURE.md`:963  (Architecture / 10. Conventions)
- `docs/ARCHITECTURE.md`:985  (Architecture / 10. Conventions)
- `docs/ARCHITECTURE.md`:1041  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1042  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1060  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1096  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1114  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1319  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1520  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1745  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1748  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1803  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2065  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2068  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2101  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2135  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2136  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2140  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2178  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2187  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2424  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2433  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2449  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2720  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2722  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2733  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2743  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3030  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3039  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3052  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3058  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3063  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3068  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3069  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3077  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3078  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3080  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3095  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3096  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3205  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3210  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3212  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3215  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3217  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3218  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3244  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3245  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3254  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3269  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3271  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3274  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3280  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3281  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3350  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3428  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3429  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3430  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3432  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3464  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3509  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3554  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3676  (Architecture / References)
- `docs/src/api/Observables.md`:20  (Observables / Dissipation rates)
- `docs/src/api/Observables.md`:30  (Observables / The fused energy–dissipation pairs)
- `docs/src/api/Observables.md`:31  (Observables / The fused energy–dissipation pairs)
- `docs/src/api/Observables.md`:50  (Observables / Reynolds numbers and the Taylor and Kolmogorov scales)
- `docs/src/api/SimulationRun.md`:24  (SimulationRun / The predicted stationary state)
- `docs/src/examples/two_peak_scalar_mixing.md`:23  (Two-peak scalar mixing / Preparing the velocity field)
- `docs/src/examples/two_peak_scalar_mixing.md`:68  (Two-peak scalar mixing / Releasing the scalar)
- `docs/src/examples/two_peak_scalar_mixing.md`:213  (Two-peak scalar mixing / Plotting the results)
- `docs/src/notation.md`:19  (Notation / Conventions)
- `docs/src/notation.md`:21  (Notation / Conventions)
- `docs/src/notation.md`:76  (Notation / Diagnostics)
- `docs/src/notation.md`:79  (Notation / Diagnostics)
- `docs/src/notation.md`:81  (Notation / Diagnostics)
- `docs/src/notation.md`:83  (Notation / Diagnostics)
- `docs/src/notation.md`:95  (Notation / Derived scales)
- `docs/src/notation.md`:96  (Notation / Derived scales)
- `docs/src/notation.md`:97  (Notation / Derived scales)
- `docs/src/notation.md`:98  (Notation / Derived scales)
- `docs/src/notation.md`:99  (Notation / Derived scales)
- `docs/src/notation.md`:101  (Notation / Derived scales)
- `docs/src/notation.md`:102  (Notation / Derived scales)
- `docs/src/notation.md`:103  (Notation / Derived scales)
- `docs/src/notation.md`:104  (Notation / Derived scales)
- `docs/src/notation.md`:127  (Notation / Forcing)
- `docs/src/observables_cache.md`:87  (The observables cache / 1. The design / 1.2 What the cache holds)
- `docs/src/observables_cache.md`:148  (The observables cache / 1. The design / 1.3 When a cached value is valid)
- `docs/src/observables_cache.md`:187  (The observables cache / 1. The design / 1.3 When a cached value is valid)
- `docs/src/observables_cache.md`:362  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/src/observables_cache.md`:386  (The observables cache / 2. The system / 2.5 Three points the table alone does not settle)
- `docs/src/validation.md`:34  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/src/validation.md`:39  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/src/validation.md`:45  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/src/validation.md`:48  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/src/validation.md`:82  (Validation — code-to-code comparison against TurTLE / The shared initial state, and the import witnesses)
- `docs/src/validation.md`:89  (Validation — code-to-code comparison against TurTLE / Results / Energy and dissipation, ``k(t)`` and ``\varepsilon(t)``)
- `docs/src/validation.md`:97  (Validation — code-to-code comparison against TurTLE / Results / Energy and dissipation, ``k(t)`` and ``\varepsilon(t)``)
- `docs/src/validation.md`:152  (Validation — code-to-code comparison against TurTLE / Results / Robustness across forcings: the Linear (Lundgren) pair)
- `docs/src/validation.md`:169  (Validation — code-to-code comparison against TurTLE / Results / Robustness across forcings: the Linear (Lundgren) pair)
- `docs/src/validation.md`:175  (Validation — code-to-code comparison against TurTLE / Results / Robustness across forcings: the Linear (Lundgren) pair)
- `docs/src/validation.md`:194  (Validation — code-to-code comparison against TurTLE / Results / Robustness across integrators: `IFLowStorageRK4` at its adaptive step)
- `docs/src/validation.md`:199  (Validation — code-to-code comparison against TurTLE / Results / Robustness across integrators: `IFLowStorageRK4` at its adaptive step)
- `src/Forcing.jl`:194  (DeferredForcing)
- `src/Forcing.jl`:194  (DeferredForcing)
- `src/Forcing.jl`:198  (DeferredForcing)
- `src/Forcing.jl`:198  (DeferredForcing)
- `src/Forcing.jl`:201  (DeferredForcing)
- `src/Forcing.jl`:203  (DeferredForcing)
- `src/Forcing.jl`:616  (Linear)
- `src/Forcing.jl`:673  (ConstantPower)
- `src/Forcing.jl`:673  (ConstantPower)
- `src/Forcing.jl`:673  (ConstantPower)
- `src/Forcing.jl`:690  (ConstantPower)
- `src/Forcing.jl`:736  (VarianceController)
- `src/Forcing.jl`:736  (VarianceController)
- `src/Forcing.jl`:749  (VarianceController)
- `src/Forcing.jl`:770  (VarianceController)
- `src/Forcing.jl`:770  (VarianceController)
- `src/Forcing.jl`:771  (VarianceController)
- `src/Forcing.jl`:785  (VarianceController)
- `src/Forcing.jl`:795  (VarianceController)
- `src/Forcing.jl`:968  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:968  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:968  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:968  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:969  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:970  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:980  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:1011  (band_energy_fraction)
- `src/Forcing.jl`:1026  (band_energy_fraction)
- `src/Forcing.jl`:1181  (StochasticOU)
- `src/Forcing.jl`:1181  (StochasticOU)
- `src/Forcing.jl`:1182  (StochasticOU)
- `src/Forcing.jl`:1182  (StochasticOU)
- `src/Observables.jl`:96  (dissipation)
- `src/Observables.jl`:152  (kinetic_energy_and_dissipation)
- `src/Observables.jl`:160  (kinetic_energy_and_dissipation)
- `src/Observables.jl`:186  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:200  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:213  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:219  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:225  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:225  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:242  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:356  (scalar_dissipation)
- `src/Observables.jl`:382  (scalar_variance_and_dissipation)
- `src/Observables.jl`:382  (scalar_variance_and_dissipation)
- `src/Observables.jl`:390  (scalar_variance_and_dissipation)
- `src/Observables.jl`:592  (reynolds_box)
- `src/Observables.jl`:592  (reynolds_box)
- `src/Observables.jl`:596  (reynolds_box)
- `src/Observables.jl`:600  (reynolds_box)
- `src/Observables.jl`:629  (reynolds_taylor)
- `src/Observables.jl`:629  (reynolds_taylor)
- `src/Observables.jl`:632  (reynolds_taylor)
- `src/Observables.jl`:637  (reynolds_taylor)
- `src/Observables.jl`:663  (taylor_length)
- `src/Observables.jl`:663  (taylor_length)
- `src/Observables.jl`:677  (taylor_length)
- `src/Observables.jl`:698  (kolmogorov_length)
- `src/Observables.jl`:698  (kolmogorov_length)
- `src/Observables.jl`:719  (kolmogorov_time)
- `src/Observables.jl`:719  (kolmogorov_time)
- `src/Observables.jl`:739  (kolmogorov_velocity)
- `src/Observables.jl`:739  (kolmogorov_velocity)
- `src/SimulationRun.jl`:116  (PassiveScalar)
- `src/SimulationRun.jl`:297  (Simulation)
- `src/SimulationRun.jl`:302  (Simulation)
- `src/SimulationRun.jl`:302  (Simulation)
- `src/SimulationRun.jl`:302  (Simulation)
- `src/SimulationRun.jl`:312  (Simulation)
- `src/SimulationRun.jl`:312  (Simulation)
- `src/SimulationRun.jl`:322  (Simulation)
- `src/SimulationRun.jl`:322  (Simulation)
- `src/SimulationRun.jl`:324  (Simulation)
- `src/SimulationRun.jl`:327  (Simulation)
- `src/SimulationRun.jl`:352  (Simulation)
- `src/SimulationRun.jl`:352  (Simulation)
- `src/SimulationRun.jl`:390  (Simulation)
- `src/SimulationRun.jl`:400  (Simulation)
- `src/SimulationRun.jl`:470  (Simulation)
- `src/SimulationRun.jl`:480  (Simulation)
- `src/SimulationRun.jl`:576  (predicted_stationary_state)
- `src/SimulationRun.jl`:576  (predicted_stationary_state)
- `src/SimulationRun.jl`:580  (predicted_stationary_state)
- `src/SimulationRun.jl`:582  (predicted_stationary_state)
- `src/SimulationRun.jl`:593  (predicted_stationary_state)
- `src/SimulationRun.jl`:593  (predicted_stationary_state)
- `src/SimulationRun.jl`:604  (predicted_stationary_state)
- `src/SimulationRun.jl`:609  (predicted_stationary_state)
- `src/SimulationRun.jl`:1361  (run!)
- `src/SimulationRun.jl`:1504  (StationarityCriterion)
- `src/SimulationRun.jl`:1504  (StationarityCriterion)
- `src/SimulationRun.jl`:1507  (StationarityCriterion)
- `src/SimulationRun.jl`:1508  (StationarityCriterion)
- `src/SimulationRun.jl`:1510  (StationarityCriterion)
- `src/SimulationRun.jl`:1526  (StationarityCriterion)
- `src/SimulationRun.jl`:1550  (StationarityCriterion)
- `src/Forcing.jl`:202  (DeferredForcing)
- `src/Forcing.jl`:208  (DeferredForcing)
- `src/Forcing.jl`:675  (ConstantPower)
- `src/Forcing.jl`:677  (ConstantPower)
- `src/Forcing.jl`:740  (VarianceController)
- `src/Forcing.jl`:774  (VarianceController)
- `src/Forcing.jl`:971  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:972  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:973  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:1185  (StochasticOU)
- `src/Forcing.jl`:1186  (StochasticOU)
- `src/Observables.jl`:227  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:391  (scalar_variance_and_dissipation)
- `src/Observables.jl`:607  (reynolds_box)
- `src/Observables.jl`:642  (reynolds_taylor)
- `src/Observables.jl`:667  (taylor_length)
- `src/Observables.jl`:699  (kolmogorov_length)
- `src/Observables.jl`:720  (kolmogorov_time)
- `src/Observables.jl`:740  (kolmogorov_velocity)
- `src/SimulationRun.jl`:304  (Simulation)
- `src/SimulationRun.jl`:305  (Simulation)
- `src/SimulationRun.jl`:316  (Simulation)
- `src/SimulationRun.jl`:329  (Simulation)
- `src/SimulationRun.jl`:354  (Simulation)
- `src/SimulationRun.jl`:584  (predicted_stationary_state)
- `src/SimulationRun.jl`:597  (predicted_stationary_state)
- `src/SimulationRun.jl`:1512  (StationarityCriterion)
- pass 1: verifier `FIXED`  (commit `b959ee1a`)

### 2026-12-14-documentation-review-01-108  The code comment uses 'dealias' as an adjective in a noun stack, and the prose never explains the step it labels. No sentence says that the initial scalar is truncated to the resolved band before it is released, so the reader has no prose for 'band' or for the 'low-pass kernel'.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@examples-two_peak_scalar_mixing`, decided by an agent; carried over from an earlier run, which left it open.

'truncate_to_band!(φ̂, domain) # apply dealias low-pass kernel'. The 'Releasing the scalar' prose covers the slabs and the tanh edges but does not mention this truncation.

**Fix.** Write the comment as a phrase, for example '# remove the modes outside the dealiased band'. Also add a clause to the prose saying that the initial scalar is truncated to the resolved wavenumbers.

!!! warning "The code may be what is wrong"
    The reader believed the documentation and the code disagree, and that the code is the wrong half. That is a question for the owner, not a documentation fix.

- `docs/src/examples/two_peak_scalar_mixing.md`:97  (Two-peak scalar mixing / Releasing the scalar)
- pass 1: verifier `FIXED`  (commit `5e6d35c9`)

### 2026-12-14-documentation-review-01-109  The page's one sentence on particle storage uses three package terms it never introduces: tracers appear without saying the run may carry Lagrangian particles, ABM(2) is called 'the default scheme' without saying what it integrates (nor linked), and 'each further velocity sample kept' assumes the reader knows the run keeps a history of velocity samples at the particles. A cold reader cannot tell what 61 bytes per tracer counts or what setting adds a sample.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@gpu`, decided by an agent; carried over from an earlier run, which left it open.

**Fix.** Introduce the tracers in a clause (the Lagrangian particles a run may carry), name ABM(2) as their trajectory integrator with a link to its docstring, and say what a kept velocity sample is (the velocity at the tracers retained for the multistep scheme) and what sets their number.

- `docs/src/gpu.md`:38  (Memory footprint on a GPU / What a run keeps in memory)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-110  The memory inventory names package components as if already known: 'the generator' (no gloss of what generator, unlinked), 'the domain' (unlinked, undefined), and the dealiasing options TwoThirds() and PhaseShift() appear in the table and prose unlinked while their sibling HouLi() is linked; the table's 'Scalar' column (yes/no) is not tied to the passive scalar anywhere before it.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@gpu`, decided by an agent; carried over from an earlier run, which left it open.

**Fix.** Gloss or link each: the generator as the Navier-Stokes right-hand side's assembly (link ResolvedGenerator or the module), the domain as the discretised periodic box (link FixedDomain/SimulationDomain), link TwoThirds and PhaseShift as HouLi is, and say the Scalar column is whether the run carries a passive scalar.

- `docs/src/gpu.md`:16  (Memory footprint on a GPU / What a run keeps in memory)
- `docs/src/gpu.md`:16  (Memory footprint on a GPU / What a run keeps in memory)
- `docs/src/gpu.md`:35  (Memory footprint on a GPU / What a run keeps in memory)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-111  The instruction sentence wedges a bare appositive 'a `Simulation` `sim`' between commas with no verb or preposition binding it, so it reads as a fragment inside the sentence rather than as the naming of the variable the code block uses.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@gpu`, decided by an agent; carried over from an earlier run, which left it open.

**Fix.** Rewrite as e.g. 'To confirm the setting took effect, read the memory kind of the velocity of your `Simulation`, here `sim`:'.

- `docs/src/gpu.md`:60  (Memory footprint on a GPU / Fields larger than GPU memory)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-112  The package noun 'vorticity recovery' is used as the name of an observable without saying what is recovered from what; on this page the field-valued vorticity is never tied to the state it is computed from (the State entry's 'recovered' comes after and speaks of representations).

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@home`, decided by an agent; carried over from an earlier run, which left it open.

A cold reader meets 'recovery' as a noun naming an observable; nothing earlier on the page says the vorticity field is computed (recovered) from the velocity in spectral representation.

**Fix.** Say what it is: 'and the one field-valued observable, the vorticity field computed from the velocity'.

- `docs/src/index.md`:116  (GBGHomogeneousTurbulence.jl / Components)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-113  The SimulationRun entry defers the meaning of 'iteration' to 'the notation page's vocabulary' without a link, so a reader of this page alone cannot reach the referenced definition.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@home`, decided by an agent; carried over from an earlier run, which left it open.

Every other cross-reference on the page is a link; this one names a page and leaves it unlinked.

**Fix.** Link the notation page's vocabulary section, or drop the parenthetical pointer since the gloss 'one advance of the run' already stands.

- `docs/src/index.md`:108  (GBGHomogeneousTurbulence.jl / Components)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-114  'The run layer' is used as a known term in the Components lead-in before the SimulationRun entry binds it on the next line.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@home`, decided by an agent; carried over from an earlier run, which left it open.

The first mention of 'run layer' on the page is this sentence; its gloss ('the ergonomic run layer — Simulation, and the ... adaptive loop') comes after.

**Fix.** Name the component: 'SimulationRun, the run layer, leads; the others ...'.

- `docs/src/index.md`:104  (GBGHomogeneousTurbulence.jl / Components)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-115  A one-word fragment without subject or verb stands as a sentence introducing the import line.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@home`, decided by an agent; carried over from an earlier run, which left it open.

'Then:' has no verb; the rule asks every sentence to read as a sentence aloud.

**Fix.** 'Then load it:' or 'Load it in a session with:'.

- `docs/src/index.md`:37  (GBGHomogeneousTurbulence.jl / Installation)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-116  The tau row points the reader to a symbol the page does not use: it says tau is the Runge–Kutta stage substep in the integrating-factor row, but that row names the substep delta t, and tau appears nowhere in it. A cold reader cannot resolve the reference, and the 'two quantities wear this glyph' warning describes a clash the page no longer has.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@notation`, decided by an agent; carried over from an earlier run, which left it open.

The integrating-factor row reads 'over an interval $\delta t$ — a Runge–Kutta stage substep $d_i\Delta t$'; no $\tau$ occurs in it.

**Fix.** Drop the second sentence of the tau row, or rename the integrating-factor interval to whatever the functions actually take and bind it there.

- `docs/src/notation.md`:101  (Notation / Derived scales)
- `docs/src/notation.md`:67  (Notation / Spectral representation and operators)
- `docs/ARCHITECTURE.md`:297  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/ARCHITECTURE.md`:298  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/src/observables_cache.md`:279  (The observables cache / 2. The system / 2.2 How a step treats each term)
- `docs/src/observables_cache.md`:279  (The observables cache / 2. The system / 2.2 How a step treats each term)
- `src/Generator.jl`:542  (velocity_integrating_factor)
- `src/Generator.jl`:552  (velocity_integrating_factor)
- `src/Generator.jl`:563  (velocity_integrating_factor)
- `src/Generator.jl`:563  (velocity_integrating_factor)
- `src/Propagator.jl`:229  (IFLowStorageRK3)
- `src/Propagator.jl`:536  (IFSSPRK3)
- `docs/ARCHITECTURE.md`:299  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/src/observables_cache.md`:281  (The observables cache / 2. The system / 2.2 How a step treats each term)
- `src/Generator.jl`:564  (velocity_integrating_factor)

### 2026-12-14-documentation-review-01-117  A word is set in capitals for emphasis. The rule says capitals are never emphasis, and the stress already falls at the end of the clause.

Rule: `RULE.DOC.EMPHASIS_RARE`.  
Reported by `withheld@notation`, decided by an agent; carried over from an earlier run, which left it open.

'the term a stochastic forcing ADDS'

**Fix.** Write 'adds' in roman, or in italic if the contrast with the field's own variance must be stressed.

- `docs/src/notation.md`:128  (Notation / Forcing)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-118  Vocabulary terms are used in rows that come before the rows defining them, so a top-to-bottom reader meets them undefined: 'epoch' in the slot row (defined one row later), 'push' in the deposit row (defined three rows later), 'sample' in the iteration row (defined near the end), and 'the cache' in the deposit row before the slot row links ObservablesCache.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@notation`, decided by an agent; carried over from an earlier run, which left it open.

The slot row precedes the epoch row; the deposit row precedes the push and sample rows; the iteration row precedes all of them.

**Fix.** Order the Vocabulary rows so that each term is defined before another row uses it (for example cache/slot, epoch, deposit, push, sample, iteration), or link each early use to its row.

- `docs/src/notation.md`:140  (Notation / Vocabulary)
- `docs/src/notation.md`:140  (Notation / Vocabulary)
- `docs/src/notation.md`:146  (Notation / Vocabulary)
- `docs/src/notation.md`:140  (Notation / Vocabulary)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-119  Two parameter rows name what the symbol is by a package term the page never explains. G is called the controller's 'dimensionless gain' without saying what it multiplies or scales. The k-tilde row says a run predicts its stationary state 'from provisional values per forcing band' without saying what those values are.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@notation`, decided by an agent; carried over from an earlier run, which left it open.

The G row has only the gain phrase and a dash in the Code column. The k-tilde row's 'provisional values' is not bound anywhere on the page.

**Fix.** State what G multiplies (the defining relation of the controller in one clause), and say what the provisional values are, for example provisional values of k-tilde measured per forcing band.

- `docs/src/notation.md`:100  (Notation / Derived scales)
- `docs/src/notation.md`:98  (Notation / Derived scales)

### 2026-12-14-documentation-review-01-120  Bare keyword names appear with no owner, so a cold reader cannot tell whose arguments they are: `lowest_shell` / `highest_shell` in the k_band row and `dealiasing` in the retained-band row. The other rows on the page name the owning type (for example 'a FixedDomain keyword').

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@notation`, decided by an agent; carried over from an earlier run, which left it open.

'over the shells `lowest_shell` to `highest_shell`' and 'the highest wavenumber the `dealiasing` strategy keeps energetic' each name an argument without saying which constructor takes it.

**Fix.** Name the owner the way the Numerics rows do, for example 'the forcing's `lowest_shell` to `highest_shell` keywords' and 'the `dealiasing` keyword of FixedDomain'.

- `docs/src/notation.md`:128  (Notation / Forcing)
- `docs/src/notation.md`:116  (Notation / Numerics)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-121  The test-suite rows (holder, ledger) and the scratch row rest on context the page never supplies. A ledger change cites 'its decision', with no decision record introduced anywhere. The scratch row names 'the generator's assembly scratch', but the page never defines a generator object; the only mention is the later 'resolved' row.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@notation`, decided by an agent; carried over from an earlier run, which left it open.

'citing its decision' gives no hint of what decision is meant. 'the generator' comes before ResolvedGenerator is linked, at the end of the page.

**Fix.** Say what is cited (for example 'citing the recorded design decision that justifies it'), and link the generator at its first mention to ResolvedGenerator.

- `docs/src/notation.md`:150  (Notation / Vocabulary)
- `docs/src/notation.md`:140  (Notation / Vocabulary)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-122  The Conventions table uses symbols that are bound only in tables further down, with no gloss where they first appear: $k$ and $\varepsilon$ in the inner-product row and $\nu$ in the box-units row. A reader at the top meets $k$ as a bare letter. The wavenumber-clash row two rows later explains it, and the Diagnostics table defines it.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@notation`, decided by an agent; carried over from an earlier run, which left it open.

'which is why the quadratic reductions ($k$, $\varepsilon$, the variances) take a field in either representation' comes before any binding of $k$ or $\varepsilon$. The box-units row glosses $L$ and $\varepsilon$ but uses $\nu$ bare in its example.

**Fix.** Gloss each symbol at first use ('the kinetic energy $k$, the dissipation rate $\varepsilon$', 'the viscosity $\nu$'), or point to the tables below.

- `docs/src/notation.md`:19  (Notation / Conventions)
- `docs/src/notation.md`:21  (Notation / Conventions)
- `docs/ARCHITECTURE.md`:44  (Architecture / 1. Identity)
- `docs/ARCHITECTURE.md`:916  (Architecture / 9. Invariants — the deliberate absences)
- `docs/ARCHITECTURE.md`:3210  (Architecture / 11. Decision log)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-123  The symbols $\varepsilon$ and $k$ are used from §1.2 onward but are not bound at first use. $\varepsilon$ is bound only in §2.5, as the rate $\nu\langle\lvert\boldsymbol{\omega}\rvert^{2}\rangle$, and $k$ is never named as the turbulent kinetic energy anywhere on the page.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@observables_cache`, decided by an agent; carried over from an earlier run, which left it open.

§1.2 and §1.3 treat $\varepsilon$ and $k$ as known quantities ('one reduction away', 'the whole-field $k$', '$\Delta t \varepsilon/k$'). The only binding on the page is §2.5's for $\varepsilon$; no sentence binds $k$.

**Fix.** Bind both at first use in §1.2, for example 'the dissipation rate $\varepsilon$ and the turbulent kinetic energy $k$'.

- `docs/src/observables_cache.md`:86  (The observables cache / 1. The design / 1.2 What the cache holds)
- `docs/src/observables_cache.md`:92  (The observables cache / 1. The design / 1.2 What the cache holds)
- `docs/ARCHITECTURE.md`:43  (Architecture / 1. Identity)
- `docs/ARCHITECTURE.md`:44  (Architecture / 1. Identity)
- `docs/ARCHITECTURE.md`:92  (Architecture / 2. Running a simulation)
- `docs/ARCHITECTURE.md`:348  (Architecture / 4. Modules / 4.3 `Observables` — the measured functions of the state)
- `docs/ARCHITECTURE.md`:350  (Architecture / 4. Modules / 4.3 `Observables` — the measured functions of the state)
- `docs/ARCHITECTURE.md`:367  (Architecture / 4. Modules / 4.3 `Observables` — the measured functions of the state)
- `docs/ARCHITECTURE.md`:431  (Architecture / 4. Modules / 4.4 `Forcing` — the source)
- `docs/ARCHITECTURE.md`:435  (Architecture / 4. Modules / 4.4 `Forcing` — the source)
- `docs/ARCHITECTURE.md`:586  (Architecture / 4. Modules / 4.7 `SimulationRun` — the front door)
- `docs/ARCHITECTURE.md`:587  (Architecture / 4. Modules / 4.7 `SimulationRun` — the front door)
- `docs/ARCHITECTURE.md`:589  (Architecture / 4. Modules / 4.7 `SimulationRun` — the front door)
- `docs/ARCHITECTURE.md`:654  (Architecture / 4. Modules / 4.8 `Phenomenology` — the reference laws (extraction-bound))
- `docs/ARCHITECTURE.md`:660  (Architecture / 4. Modules / 4.8 `Phenomenology` — the reference laws (extraction-bound))
- `docs/ARCHITECTURE.md`:668  (Architecture / 4. Modules / 4.8 `Phenomenology` — the reference laws (extraction-bound))
- `docs/ARCHITECTURE.md`:828  (Architecture / 7. Deliberately deferred)
- `docs/ARCHITECTURE.md`:915  (Architecture / 9. Invariants — the deliberate absences)
- `docs/ARCHITECTURE.md`:916  (Architecture / 9. Invariants — the deliberate absences)
- `docs/ARCHITECTURE.md`:963  (Architecture / 10. Conventions)
- `docs/ARCHITECTURE.md`:985  (Architecture / 10. Conventions)
- `docs/ARCHITECTURE.md`:1041  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1042  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1060  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1096  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1114  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1319  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1520  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1745  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1748  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1803  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2065  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2068  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2101  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2135  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2136  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2140  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2178  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2187  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2424  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2433  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2449  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2720  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2722  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2733  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2743  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3030  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3039  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3052  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3058  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3063  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3068  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3069  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3077  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3078  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3080  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3095  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3096  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3205  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3210  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3212  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3215  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3217  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3218  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3244  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3245  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3254  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3269  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3271  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3274  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3280  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3281  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3350  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3428  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3429  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3430  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3432  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3464  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3509  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3554  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3676  (Architecture / References)
- `docs/src/api/Observables.md`:20  (Observables / Dissipation rates)
- `docs/src/api/Observables.md`:30  (Observables / The fused energy–dissipation pairs)
- `docs/src/api/Observables.md`:31  (Observables / The fused energy–dissipation pairs)
- `docs/src/api/Observables.md`:50  (Observables / Reynolds numbers and the Taylor and Kolmogorov scales)
- `docs/src/api/SimulationRun.md`:24  (SimulationRun / The predicted stationary state)
- `docs/src/examples/two_peak_scalar_mixing.md`:19  (Two-peak scalar mixing / Preparing the velocity field)
- `docs/src/examples/two_peak_scalar_mixing.md`:23  (Two-peak scalar mixing / Preparing the velocity field)
- `docs/src/examples/two_peak_scalar_mixing.md`:68  (Two-peak scalar mixing / Releasing the scalar)
- `docs/src/examples/two_peak_scalar_mixing.md`:213  (Two-peak scalar mixing / Plotting the results)
- `docs/src/notation.md`:19  (Notation / Conventions)
- `docs/src/notation.md`:21  (Notation / Conventions)
- `docs/src/notation.md`:76  (Notation / Diagnostics)
- `docs/src/notation.md`:79  (Notation / Diagnostics)
- `docs/src/notation.md`:81  (Notation / Diagnostics)
- `docs/src/notation.md`:83  (Notation / Diagnostics)
- `docs/src/notation.md`:95  (Notation / Derived scales)
- `docs/src/notation.md`:96  (Notation / Derived scales)
- `docs/src/notation.md`:97  (Notation / Derived scales)
- `docs/src/notation.md`:98  (Notation / Derived scales)
- `docs/src/notation.md`:99  (Notation / Derived scales)
- `docs/src/notation.md`:101  (Notation / Derived scales)
- `docs/src/notation.md`:102  (Notation / Derived scales)
- `docs/src/notation.md`:103  (Notation / Derived scales)
- `docs/src/notation.md`:104  (Notation / Derived scales)
- `docs/src/notation.md`:127  (Notation / Forcing)
- `docs/src/observables_cache.md`:87  (The observables cache / 1. The design / 1.2 What the cache holds)
- `docs/src/observables_cache.md`:148  (The observables cache / 1. The design / 1.3 When a cached value is valid)
- `docs/src/observables_cache.md`:187  (The observables cache / 1. The design / 1.3 When a cached value is valid)
- `docs/src/observables_cache.md`:362  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/src/observables_cache.md`:386  (The observables cache / 2. The system / 2.5 Three points the table alone does not settle)
- `docs/src/validation.md`:34  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/src/validation.md`:39  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/src/validation.md`:45  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/src/validation.md`:48  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/src/validation.md`:82  (Validation — code-to-code comparison against TurTLE / The shared initial state, and the import witnesses)
- `docs/src/validation.md`:89  (Validation — code-to-code comparison against TurTLE / Results / Energy and dissipation, ``k(t)`` and ``\varepsilon(t)``)
- `docs/src/validation.md`:97  (Validation — code-to-code comparison against TurTLE / Results / Energy and dissipation, ``k(t)`` and ``\varepsilon(t)``)
- `docs/src/validation.md`:152  (Validation — code-to-code comparison against TurTLE / Results / Robustness across forcings: the Linear (Lundgren) pair)
- `docs/src/validation.md`:169  (Validation — code-to-code comparison against TurTLE / Results / Robustness across forcings: the Linear (Lundgren) pair)
- `docs/src/validation.md`:175  (Validation — code-to-code comparison against TurTLE / Results / Robustness across forcings: the Linear (Lundgren) pair)
- `docs/src/validation.md`:194  (Validation — code-to-code comparison against TurTLE / Results / Robustness across integrators: `IFLowStorageRK4` at its adaptive step)
- `docs/src/validation.md`:199  (Validation — code-to-code comparison against TurTLE / Results / Robustness across integrators: `IFLowStorageRK4` at its adaptive step)
- `src/Forcing.jl`:194  (DeferredForcing)
- `src/Forcing.jl`:194  (DeferredForcing)
- `src/Forcing.jl`:198  (DeferredForcing)
- `src/Forcing.jl`:198  (DeferredForcing)
- `src/Forcing.jl`:201  (DeferredForcing)
- `src/Forcing.jl`:203  (DeferredForcing)
- `src/Forcing.jl`:616  (Linear)
- `src/Forcing.jl`:673  (ConstantPower)
- `src/Forcing.jl`:673  (ConstantPower)
- `src/Forcing.jl`:673  (ConstantPower)
- `src/Forcing.jl`:690  (ConstantPower)
- `src/Forcing.jl`:736  (VarianceController)
- `src/Forcing.jl`:736  (VarianceController)
- `src/Forcing.jl`:749  (VarianceController)
- `src/Forcing.jl`:770  (VarianceController)
- `src/Forcing.jl`:770  (VarianceController)
- `src/Forcing.jl`:771  (VarianceController)
- `src/Forcing.jl`:785  (VarianceController)
- `src/Forcing.jl`:795  (VarianceController)
- `src/Forcing.jl`:968  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:968  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:968  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:968  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:969  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:970  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:980  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:1011  (band_energy_fraction)
- `src/Forcing.jl`:1026  (band_energy_fraction)
- `src/Forcing.jl`:1181  (StochasticOU)
- `src/Forcing.jl`:1181  (StochasticOU)
- `src/Forcing.jl`:1182  (StochasticOU)
- `src/Forcing.jl`:1182  (StochasticOU)
- `src/Observables.jl`:96  (dissipation)
- `src/Observables.jl`:152  (kinetic_energy_and_dissipation)
- `src/Observables.jl`:160  (kinetic_energy_and_dissipation)
- `src/Observables.jl`:186  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:200  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:213  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:219  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:225  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:225  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:242  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:356  (scalar_dissipation)
- `src/Observables.jl`:382  (scalar_variance_and_dissipation)
- `src/Observables.jl`:382  (scalar_variance_and_dissipation)
- `src/Observables.jl`:390  (scalar_variance_and_dissipation)
- `src/Observables.jl`:592  (reynolds_box)
- `src/Observables.jl`:592  (reynolds_box)
- `src/Observables.jl`:596  (reynolds_box)
- `src/Observables.jl`:600  (reynolds_box)
- `src/Observables.jl`:629  (reynolds_taylor)
- `src/Observables.jl`:629  (reynolds_taylor)
- `src/Observables.jl`:632  (reynolds_taylor)
- `src/Observables.jl`:637  (reynolds_taylor)
- `src/Observables.jl`:663  (taylor_length)
- `src/Observables.jl`:663  (taylor_length)
- `src/Observables.jl`:677  (taylor_length)
- `src/Observables.jl`:698  (kolmogorov_length)
- `src/Observables.jl`:698  (kolmogorov_length)
- `src/Observables.jl`:719  (kolmogorov_time)
- `src/Observables.jl`:719  (kolmogorov_time)
- `src/Observables.jl`:739  (kolmogorov_velocity)
- `src/Observables.jl`:739  (kolmogorov_velocity)
- `src/SimulationRun.jl`:116  (PassiveScalar)
- `src/SimulationRun.jl`:297  (Simulation)
- `src/SimulationRun.jl`:302  (Simulation)
- `src/SimulationRun.jl`:302  (Simulation)
- `src/SimulationRun.jl`:302  (Simulation)
- `src/SimulationRun.jl`:312  (Simulation)
- `src/SimulationRun.jl`:312  (Simulation)
- `src/SimulationRun.jl`:322  (Simulation)
- `src/SimulationRun.jl`:322  (Simulation)
- `src/SimulationRun.jl`:324  (Simulation)
- `src/SimulationRun.jl`:327  (Simulation)
- `src/SimulationRun.jl`:352  (Simulation)
- `src/SimulationRun.jl`:352  (Simulation)
- `src/SimulationRun.jl`:390  (Simulation)
- `src/SimulationRun.jl`:400  (Simulation)
- `src/SimulationRun.jl`:470  (Simulation)
- `src/SimulationRun.jl`:480  (Simulation)
- `src/SimulationRun.jl`:576  (predicted_stationary_state)
- `src/SimulationRun.jl`:576  (predicted_stationary_state)
- `src/SimulationRun.jl`:580  (predicted_stationary_state)
- `src/SimulationRun.jl`:582  (predicted_stationary_state)
- `src/SimulationRun.jl`:593  (predicted_stationary_state)
- `src/SimulationRun.jl`:593  (predicted_stationary_state)
- `src/SimulationRun.jl`:604  (predicted_stationary_state)
- `src/SimulationRun.jl`:609  (predicted_stationary_state)
- `src/SimulationRun.jl`:1361  (run!)
- `src/SimulationRun.jl`:1504  (StationarityCriterion)
- `src/SimulationRun.jl`:1504  (StationarityCriterion)
- `src/SimulationRun.jl`:1507  (StationarityCriterion)
- `src/SimulationRun.jl`:1508  (StationarityCriterion)
- `src/SimulationRun.jl`:1510  (StationarityCriterion)
- `src/SimulationRun.jl`:1526  (StationarityCriterion)
- `src/SimulationRun.jl`:1550  (StationarityCriterion)
- `src/Forcing.jl`:202  (DeferredForcing)
- `src/Forcing.jl`:208  (DeferredForcing)
- `src/Forcing.jl`:675  (ConstantPower)
- `src/Forcing.jl`:677  (ConstantPower)
- `src/Forcing.jl`:740  (VarianceController)
- `src/Forcing.jl`:774  (VarianceController)
- `src/Forcing.jl`:971  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:972  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:973  (kinetic_energy_in_box_units)
- `src/Forcing.jl`:1185  (StochasticOU)
- `src/Forcing.jl`:1186  (StochasticOU)
- `src/Observables.jl`:227  (kinetic_energy_and_dissipation_below_scale)
- `src/Observables.jl`:391  (scalar_variance_and_dissipation)
- `src/Observables.jl`:607  (reynolds_box)
- `src/Observables.jl`:642  (reynolds_taylor)
- `src/Observables.jl`:667  (taylor_length)
- `src/Observables.jl`:699  (kolmogorov_length)
- `src/Observables.jl`:720  (kolmogorov_time)
- `src/Observables.jl`:740  (kolmogorov_velocity)
- `src/SimulationRun.jl`:304  (Simulation)
- `src/SimulationRun.jl`:305  (Simulation)
- `src/SimulationRun.jl`:316  (Simulation)
- `src/SimulationRun.jl`:329  (Simulation)
- `src/SimulationRun.jl`:354  (Simulation)
- `src/SimulationRun.jl`:584  (predicted_stationary_state)
- `src/SimulationRun.jl`:597  (predicted_stationary_state)
- `src/SimulationRun.jl`:1512  (StationarityCriterion)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-124  Two letters are bound to two meanings on the same page. $k$ is the kinetic energy and also the step count of the multistep particle schemes. $n$ is the time index of $t_n$ and also the wavenumber-shell index of the spectrum.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@observables_cache`, decided by an agent; carried over from an earlier run, which left it open.

§2.3 gives the trail length as '$k$ for AB(k), $k + 1$ for ABM(k)' while §1.2, §1.3 and the table use $k$ for the kinetic energy. The table writes $E(\kappa_n)$ with $n$ the shell index, while $n$ indexes time ($t_n$, 'a run of $n$ iterations') everywhere else.

**Fix.** Give the scheme's step count and the shell index letters of their own, or rename them where they appear.

- `docs/src/observables_cache.md`:332  (The observables cache / 2. The system / 2.3 Transforms and arrays)
- `docs/src/observables_cache.md`:363  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/ARCHITECTURE.md`:1101  (Architecture / 11. Decision log)
- `docs/src/notation.md`:78  (Notation / Diagnostics)

### 2026-12-14-documentation-review-01-125  Package terms are used before the page defines or introduces them. The negated Lamb vector appears in §1.2, but the Lamb vector is defined only in §2.1. The stopping criterion appears in §1.1, but only §3.2 says that the caller supplies it as a callback. The tracer set and its push appear in §1.1, before tracers are introduced at the end of that section.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@observables_cache`, decided by an agent; carried over from an earlier run, which left it open.

§1.2's survival test and §1.1's iteration paragraph lean on these terms. A cold reader meets each one undefined and finds its meaning only further down the page.

**Fix.** Gloss each term at its first use in a clause, or move the definition forward. For example, write 'the stopping criterion, a function the caller passes to run!' in §1.1.

- `docs/src/observables_cache.md`:114  (The observables cache / 1. The design / 1.2 What the cache holds)
- `docs/src/observables_cache.md`:34  (The observables cache / 1. The design / 1.1 What it is for)
- `docs/src/observables_cache.md`:18  (The observables cache / 1. The design / 1.1 What it is for)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-126  Several terms are never defined on the page. 'Dynamical factor' is what an epoch counts. A slot 'cleared' is a fourth state, while the page has just listed three. 'The backend' (and the code comment's 'the field library') is never named. A point's 'fiber' is never explained. The VarianceRescaling option `over = :total` is never explained.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@observables_cache`, decided by an agent; carried over from an earlier run, which left it open.

§1.3's parenthesis defines an epoch as 'one per dynamical factor' and then says 'its factor's' without saying what the factors are. The completeness check refers to 'the value that marks it cleared', which is none of the three states just listed. §1.4 and §2.3 say 'the backend' without saying what it is. `over = :total` appears with no word on what `over` selects.

**Fix.** Name the factors (the fields and the particles), tie 'cleared' to one of the three listed states, name the backend at its first mention, gloss 'fiber' as the three components at a point, and say what `over = :total` selects.

- `docs/src/observables_cache.md`:161  (The observables cache / 1. The design / 1.3 When a cached value is valid)
- `docs/src/observables_cache.md`:178  (The observables cache / 1. The design / 1.3 When a cached value is valid)
- `docs/src/observables_cache.md`:210  (The observables cache / 1. The design / 1.4 What caching costs)
- `docs/src/observables_cache.md`:321  (The observables cache / 2. The system / 2.3 Transforms and arrays)
- `docs/src/observables_cache.md`:95  (The observables cache / 1. The design / 1.2 What the cache holds)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-127  The symbol $k$ is used from the physics-point table onward and is never bound on the page: nothing says it is the turbulent kinetic energy (one-half the mean square velocity). The table's window entry divides by it, and the witness table and the results compare it, before any plain-language gloss. The handoff instant $t_0$ is likewise used bare in the witness table before any sentence names it.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@validation`, decided by an agent; carried over from an earlier run, which left it open.

The first occurrence is the table cell "18,400 steps = 36.8 time units ≈ 14.9 $k/\varepsilon$". The next is the witness row "$k$ and $\varepsilon$ of the imported state vs TurTLE's own $t_0$ sample". No sentence on the page defines $k$ or $t_0$.

**Fix.** Bind $k$ at first use, for example "≈ 14.9 large-eddy turnover times $k/\varepsilon$, with $k$ the turbulent kinetic energy". Name $t_0$ as the handoff instant where the shared initial state is introduced.

- `docs/src/validation.md`:39  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/src/validation.md`:82  (Validation — code-to-code comparison against TurTLE / The shared initial state, and the import witnesses)
- `docs/ARCHITECTURE.md`:3430  (Architecture / 11. Decision log)
- `docs/src/api/Observables.md`:30  (Observables / The fused energy–dissipation pairs)
- `docs/src/examples/two_peak_scalar_mixing.md`:23  (Two-peak scalar mixing / Preparing the velocity field)
- `docs/src/examples/two_peak_scalar_mixing.md`:68  (Two-peak scalar mixing / Releasing the scalar)
- `docs/src/notation.md`:101  (Notation / Derived scales)
- `docs/src/notation.md`:104  (Notation / Derived scales)

### 2026-12-14-documentation-review-01-128  The page gives $s$ two meanings. It is first the Hou–Li filter strength and later the time lag of the Lagrangian autocorrelation. The second meaning is never bound in prose: the estimator section uses $\rho_u(s)$ and tables over $s$ without saying that $s$ is a lag. The only gloss sits in the closing description of the data files, after every use.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@validation`, decided by an agent; carried over from an earlier run, which left it open.

The filter section reads "choosing this package's strength as \[s = 36 \Bigl(1 - \frac{2}{N}\Bigr)^{-36},\]". The autocorrelation section uses $s$ as a lag without binding it. The gloss arrives only in "datasets `t`, `k`, `ε`, `τ` (the lag $s$, labelled τ on the plots)".

**Fix.** Bind the lag where the estimator is introduced ("at time lag $s$ after the handoff"), and give the filter strength a symbol that does not collide with it.

- `docs/src/validation.md`:124  (Validation — code-to-code comparison against TurTLE / Results / Lagrangian velocity autocorrelation, ``\rho_u(s)``)
- `docs/src/validation.md`:62  (Validation — code-to-code comparison against TurTLE / Matching the smooth filter exactly)

### 2026-12-14-documentation-review-01-129  Several terms of art are used without a defining clause or link. The "stopping criterion" in the code comment names the object the prose calls "the callback passed to run!", so a reader meets one object under two names and neither is defined. TurTLE's "I4O3-kernel" interpolation is named but not explained. "The grid-band figure" is a label of the page's own that is never defined.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@validation`, decided by an agent; carried over from an earlier run, which left it open.

The code comment reads "# a stopping criterion that records k, ε, and ρ_u online", while the prose says "This package computes it online in the callback passed to [`run!`]". The witness table reads "TurTLE's stored I4O3-kernel sample". The resolution paragraph reads "The grid-band figure is $\kappa_{\mathrm{Ny}}\eta = 1.875$".

**Fix.** Call the object by one name and say in a clause what it is. Gloss I4O3 (TurTLE's fourth-order interpolation kernel of order three). Say "the same criterion measured at the Nyquist wavenumber" instead of "grid-band figure".

- `docs/src/validation.md`:266  (Validation — code-to-code comparison against TurTLE / Reproducing the comparison)
- `docs/src/validation.md`:84  (Validation — code-to-code comparison against TurTLE / The shared initial state, and the import witnesses)
- `docs/src/validation.md`:45  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/src/validation.md`:46  (Validation — code-to-code comparison against TurTLE / The physics point)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-130  The outline of this package's leg uses names that the page never binds: `domain`, `imported_tracers`, `imported_state` and `record`. A reader cannot tell what they are or how they were built, and `record` is described only by a comment that calls it a stopping criterion.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@validation`, decided by an agent; carried over from an earlier run, which left it open.

The code reads "sim = Simulation(domain; viscosity = 9.032e-3," and "particles = ParticleTracking(imported_tracers;" and "state = imported_state)" and "run!(record, sim; dt = 0.002)". No sentence binds any of the four names.

**Fix.** Add one sentence before the block saying what each unbound name holds: the $128^3$ box of side $2\pi$, the tracers and the state read from the handoff file, and the callback.

- `docs/src/validation.md`:259  (Validation — code-to-code comparison against TurTLE / Reproducing the comparison)
- `docs/src/validation.md`:266  (Validation — code-to-code comparison against TurTLE / Reproducing the comparison)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-01-131  Two passages have no finite verb. The tail of the seed-ladder sentence after its colon is a verbless noun phrase standing as a clause. The lead-in to the download block is a label with no verb.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@validation`, decided by an agent; carried over from an earlier run, which left it open.

The first reads "same physics reached by discretizations of increasing unlikeness, separating at exactly the level each unlikeness predicts." The second reads "The six published files (release assets; verify the hashes):"

**Fix.** Give each passage a verb. For the first: "the same physics, reached by discretizations of increasing unlikeness, separates at exactly the level each unlikeness predicts." For the second: "The six published files are release assets; download them and verify their hashes:".

- `docs/src/validation.md`:197  (Validation — code-to-code comparison against TurTLE / Results / Robustness across integrators: `IFLowStorageRK4` at its adaptive step)
- `docs/src/validation.md`:219  (Validation — code-to-code comparison against TurTLE / Reproducing the comparison)
- pass 1: verifier `FIXED`

### 2026-12-14-documentation-review-02-129  The notation page's tau row asserts a second meaning that no longer exists: it says the integrating-factor row uses tau for a Runge-Kutta stage substep, but that row (and velocity_integrating_factor) writes the substep as delta t.

Rule: `RULE.DOC.VERIFIED`.  
Reported by `full`, decided by an agent.

Row 67 of notation.md defines the substep as delta t; the integrating-factor functions take δt. Nothing in the integrating-factor row uses tau.

**Fix.** Drop the 'two unrelated quantities' sentence from the tau row, or point it at wherever tau is actually reused, if that place exists.

- `docs/src/notation.md`:101  (Notation / Derived scales)
- `docs/src/notation.md`:67  (Notation / Spectral representation and operators)
- `docs/ARCHITECTURE.md`:297  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/ARCHITECTURE.md`:298  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/src/observables_cache.md`:279  (The observables cache / 2. The system / 2.2 How a step treats each term)
- `docs/src/observables_cache.md`:281  (The observables cache / 2. The system / 2.2 How a step treats each term)
- `src/Generator.jl`:542  (velocity_integrating_factor)
- `src/Generator.jl`:552  (velocity_integrating_factor)
- `src/Generator.jl`:563  (velocity_integrating_factor)
- `src/Generator.jl`:564  (velocity_integrating_factor)
- `src/Propagator.jl`:229  (IFLowStorageRK3)
- `src/Propagator.jl`:536  (IFSSPRK3)
- `docs/ARCHITECTURE.md`:299  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)

### 2026-12-14-documentation-review-02-130  Glyphs that the notation page binds to one quantity are reused for another in docstrings, without a local rebinding: k (turbulent kinetic energy) as the Adams step count, lambda (Taylor microscale) as a compression rate, and kappa_p as both a shell index and a wavenumber.

Rule: `RULE.DOC.ONE_NOTATION`.  
Reported by `full`, decided by an agent.

notation.md binds k to the turbulent kinetic energy, lambda to the Taylor microscale, L to the box side and T to the element type. ParticlePropagator uses k and lambda for other things. The notation row says kappa_p is in units of the fundamental (i.e. equal to peak_shell), but State.jl says kappa_p = peak_shell times 2pi/L. The E(kappa) row writes dimensions with L and T, which the page binds to the box side and the element type. Commit e50063ff's ruling on k covers the time and shell indices only, not these docstrings.

**Fix.** Rebind locally or choose unused symbols (e.g. the scheme's argument set as code, a rate symbol not in the glossary). State kappa_p one way on both surfaces. Write dimensions as length and time words or with distinct symbols.

- `src/ParticlePropagator.jl`:66  (ABM)
- `src/ParticlePropagator.jl`:152  (AB)
- `src/ParticlePropagator.jl`:180  (AB)
- `src/ParticlePropagator.jl`:181  (AB)
- `docs/src/notation.md`:115  (Notation / Numerics)
- `src/State.jl`:190  (random_solenoidal_velocity_spectral!)
- `docs/src/notation.md`:77  (Notation / Diagnostics)
- `docs/ARCHITECTURE.md`:3499  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3469  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3475  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3495  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3496  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3498  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3507  (Architecture / 11. Decision log)

### 2026-12-14-documentation-review-02-131  Docstrings carry design rationale and implementation internals that belong in comments or ARCHITECTURE.md, ahead of or in place of what the user needs.

Rule: `RULE.DOC.HOME_ORDER`.  
Reported by `full`, decided by an agent.

Each passage explains why the code is built the way it is (why no guard, why no registers, why argument order, how the reductions are threaded), not what the object means or how to use it.

**Fix.** Move the why-text into # comments or the decision log; keep in the docstring only what the caller acts on.

- `src/Observables.jl`:290  (max_speed)
- `src/Propagator.jl`:861  (recommended_cfl)
- `src/Propagator.jl`:208  (step!)
- `src/Observables.jl`:157  (kinetic_energy_and_dissipation)
- `src/Propagator.jl`:97  (IntegratorBuffers)
- `src/Forcing.jl`:802  (VarianceController)

### 2026-12-14-documentation-review-02-132  Module docstrings carry prose beyond the map, restating facts whose homes are the member docstrings. In Observables the restatement conflicts with the home.

Rule: `RULE.DOC.MODULE_MAP`.  
Reported by `full`, decided by an agent.

The Observables module says the skewness residual is accounted for under TwoThirds and PhaseShift. derivative_skewness's own docstring says to treat the skewness as an indicator, not an alias-controlled measurement, on every strategy. The Cache, State and Forcing passages restate the slot/epoch, recovery and hook mechanics that ObservablesCache, the recovery functions and AbstractForcing already document.

**Fix.** Reduce each module docstring to its map, and keep the aliasing statement in one home, consistent with derivative_skewness.

- `src/Observables.jl`:40  (Observables)
- `src/Observables.jl`:44  (Observables)
- `src/Cache.jl`:16  (Cache)
- `src/State.jl`:24  (State)
- `src/Forcing.jl`:40  (Forcing)

### 2026-12-14-documentation-review-02-133  Arguments that the function overwrites are described as 'consumed (see the note below)', and the overwrite itself is stated only in a later note, not in the argument bullet.

Rule: `RULE.DOC.ALIASING_BULLET`.  
Reported by `full`, decided by an agent.

The overwrite is the fact a caller needs at the argument. The bullet only says 'consumed' and defers to a note.

**Fix.** State in the bullet what the array holds on return (overwritten by the negated Lamb vector / the flux), and keep the note for the reason.

- `src/Generator.jl`:433  (velocity_rhs!)
- `src/Generator.jl`:474  (velocity_rhs!)
- `src/Generator.jl`:600  (scalar_rhs!)
- `src/Generator.jl`:644  (scalar_rhs!)
- `docs/ARCHITECTURE.md`:317  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/ARCHITECTURE.md`:1699  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1761  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2115  (Architecture / 11. Decision log)
- `docs/src/observables_cache.md`:260  (The observables cache / 2. The system / 2.1 The equations)
- `docs/src/observables_cache.md`:276  (The observables cache / 2. The system / 2.2 How a step treats each term)
- `docs/src/observables_cache.md`:360  (The observables cache / 2. The system / 2.4 What it caches)
- pass 1: verifier `FIXED`  (commit `d1e180c5`)

### 2026-12-14-documentation-review-02-134  Register counts for the low-storage schemes are worded inconsistently. IFSSPRK3 claims the same count as IFLowStorageRK3 but counts the stage state and RHS register, while RK3 counts the state's own array plus one accumulator.

Rule: `RULE.DOC.VERIFIED`.  
Reported by `full`, decided by an agent.

IFLowStorageRK3's docstring describes its storage as the state's array plus one accumulator (stage1), so the two docstrings count differently.

**Fix.** Count both schemes the same way, e.g. registers beyond the state, and check that both counts match allocate_buffers.

- `src/Propagator.jl`:559  (IFSSPRK3)
- pass 1: verifier `FIXED`  (commit `2158bac4`)

### 2026-12-14-documentation-review-02-135  The two forms of time_derivative state different preconditions on the trail's sample count.

Rule: `RULE.DOC.VARIANT_PAIR`.  
Reported by `full`, decided by an agent.

The allocating form describes only the empty-trail error. The in-place form requires order + 1 samples. Either the allocating form has the same requirement and doesn't say so, or the forms really differ.

**Fix.** Check the code path and state the same precondition in both, or say how they differ.

!!! warning "The code may be what is wrong"
    The reader believed the documentation and the code disagree, and that the code is the wrong half. That is a question for the owner, not a documentation fix.

- `src/Particles.jl`:597  (time_derivative!)
- `src/Particles.jl`:651  (time_derivative)
- pass 1: verifier `FIXED`  (commit `98ff0fc1`)

### 2026-12-14-documentation-review-02-136  max_resolved_wavenumber writes the Hou-Li parameters as upright math labels, while HouLi writes the same parameters as code.

Rule: `RULE.TEX.UPRIGHT_LABEL`.  
Reported by `full`, decided by an agent.

strength and order are keyword fields of HouLi, i.e. code identifiers, not labels. HouLi's docstring writes them as \texttt{}.

**Fix.** Use \texttt{strength} / \texttt{order} as HouLi does, or bind them to symbols.

- `src/SimulationDomain.jl`:442  (max_resolved_wavenumber)

### 2026-12-14-documentation-review-02-137  The validation page's window length in turnovers doesn't match the stated time units and mean k/epsilon.

Rule: `RULE.DOC.VERIFIED`.  
Reported by `full`, decided by an agent.

With <k>_T ≈ 2.52 and <eps>_T ≈ 1.00 from the same page, 36.8/2.52 ≈ 14.6, not 14.9. 14.9 needs k/eps ≈ 2.47, so it may come from a different k.

**Fix.** Recompute from the stated window means, or say which k/epsilon the figure divides by.

- `docs/src/validation.md`:39  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/ARCHITECTURE.md`:3430  (Architecture / 11. Decision log)
- `docs/src/api/Observables.md`:30  (Observables / The fused energy–dissipation pairs)
- `docs/src/examples/two_peak_scalar_mixing.md`:23  (Two-peak scalar mixing / Preparing the velocity field)
- `docs/src/examples/two_peak_scalar_mixing.md`:68  (Two-peak scalar mixing / Releasing the scalar)
- `docs/src/notation.md`:101  (Notation / Derived scales)
- `docs/src/notation.md`:104  (Notation / Derived scales)

### 2026-12-14-documentation-review-02-138  These code lines are longer than the rendered code column, which holds about 91 monospace characters on a page body. They scroll horizontally on a desktop-width page. In the example page, the trailing comments, the long call arguments and the ffmpeg line can all be hand-wrapped.

Rule: `RULE.TEX.NO_HSCROLL`.  
Reported by `rendered`, decided by an agent.

The line lengths, as rendered: Particles 98 and 115 characters; two_peak_scalar_mixing 98, 112, 104, 97, 104 and 148 characters. In Documenter's light theme, pre has overflow-x:auto and white-space:pre inside .docs-main, whose max-width is 52rem.

**Fix.** Move each trailing comment onto its own line above the statement. Break the long signatures and calls after a comma with a hanging indent. Split the ffmpeg command with a backslash continuation.

- `docs/src/api/Particles.md`:87  (Particles / Wiring tracers into a run)
- `docs/src/api/Particles.md`:88  (Particles / Wiring tracers into a run)
- `docs/src/examples/two_peak_scalar_mixing.md`:32  (Two-peak scalar mixing / Preparing the velocity field)
- `docs/src/examples/two_peak_scalar_mixing.md`:43  (Two-peak scalar mixing / Preparing the velocity field)
- `docs/src/examples/two_peak_scalar_mixing.md`:79  (Two-peak scalar mixing / Releasing the scalar)
- `docs/src/examples/two_peak_scalar_mixing.md`:111  (Two-peak scalar mixing / Releasing the scalar)
- `docs/src/examples/two_peak_scalar_mixing.md`:213  (Two-peak scalar mixing / Plotting the results)
- `docs/src/examples/two_peak_scalar_mixing.md`:231  (Two-peak scalar mixing / Plotting the results)
- pass 1: verifier `LINE_ONLY`  (commit `e47405e8`)

### 2026-12-14-documentation-review-02-139  These code lines in docstrings are a little longer than the column inside a rendered docstring. Its section adds about 1.25rem of padding on each side, which leaves room for about 86 monospace characters. These lines run to 87 or 88 characters, so they overflow by one or two characters and scroll. This is borderline: it depends on the font metrics.

Rule: `RULE.TEX.NO_HSCROLL`.  
Reported by `rendered`, decided by an agent.

The rendered line lengths are 87 (the kinetic_energy_in_box_units signature), 88 (the FixedDomain signature continuation), and 88 and 87 (the comment lines of the Simulation example).

**Fix.** Hand-wrap the signature after the first keyword with a hanging indent, and shorten or split the two example comments.

- `src/Forcing.jl`:965  (kinetic_energy_in_box_units)
- `src/SimulationDomain.jl`:238  (FixedDomain)
- `src/SimulationRun.jl`:449  (Simulation)
- `src/SimulationRun.jl`:457  (Simulation)
- `src/Forcing.jl`:995  (kinetic_energy_in_box_units)
- `src/SimulationRun.jl`:464  (Simulation)
- pass 1: verifier `FIXED`  (commit `cdbdf10b`)

### 2026-12-14-documentation-review-02-140  These display formulas put two equations on one line, either behind \qquad or in a second aligned column. That is the packing the rule names: a display block does not wrap, so a pair that fits at desktop width scrolls on a narrow viewport. Writing each equation on its own row (in aligned or gathered) removes the risk.

Rule: `RULE.TEX.NO_HSCROLL`.  
Reported by `rendered`, decided by an agent.

StochasticOU sets the OU update and the definition of alpha on one line, joined by \qquad. The observables_cache governing system and the landing page set the momentum equation and the divergence-free constraint side by side. The Heun and ABM docstrings set two stage equations per row in a two-column aligned.

**Fix.** Put each equation on its own row of aligned or gathered. Alternatively, move the definition of alpha into the prose: 'with alpha = e^{-Delta t/T_L}'.

- `src/Forcing.jl`:1159  (StochasticOU)
- `docs/src/observables_cache.md`:258  (The observables cache / 2. The system / 2.1 The equations)
- `docs/src/index.md`:86  (GBGHomogeneousTurbulence.jl / What it solves)
- `src/ParticlePropagator.jl`:135  (Heun)
- `src/ParticlePropagator.jl`:77  (ABM)
- `docs/src/observables_cache.md`:257  (The observables cache / 2. The system / 2.1 The equations)

### 2026-12-14-documentation-review-02-141  A sentence in the velocity_at_particles_trail docstring has no subject: it opens on the verb.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@api-Cache`, decided by an agent.

The closing sentence of the second paragraph begins with 'Throws'; every other sentence on the page has a subject (scalar_physical's equivalent reads 'it throws an ArgumentError when the run carries no scalar').

**Fix.** Give it a subject: 'It throws an ArgumentError when the run advects no tracers.'

- `src/Cache.jl`:263  (velocity_at_particles_trail)
- pass 1: verifier `FIXED`  (commit `d89c9961`)

### 2026-12-14-documentation-review-02-142  The term 'resolved fields' is a term of the package that the page uses without defining or linking it.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Cache`, decided by an agent.

The field list says the counter belongs to 'the resolved fields'. Nowhere on the page is it said what the resolved fields are, though the module docstring calls the same counter the 'fields counter' and ties it to 'the version of the state'. A cold reader cannot tell whether 'resolved' means the resolved scales, the spectral state, or something else.

**Fix.** Say what the counter counts in this page's own words (for example, 'the counter of the evolving velocity and scalar fields, advanced by every completed step'), or link the term to where it is defined.

- `src/Cache.jl`:124  (ObservablesCache)
- pass 1: verifier `FIXED`  (commit `ca752a6d`)

### 2026-12-14-documentation-review-02-143  The module docstring names other modules of the package as bare code spans. Nothing on the page says what they are, and neither is linked.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-Cache`, decided by an agent.

`Propagator` is said to own deposit! and the time-integration scheme's working arrays, and max_speed is said to be 'documented with `Observables`'. On this page alone a reader meets both as unexplained identifiers: they could be types, modules or pages. The page does link the functions themselves.

**Fix.** Bind each one on first use, for example 'the time-integration module `Propagator`', or link it to its page.

- `src/Cache.jl`:32  (Cache)
- `src/Cache.jl`:27  (Cache)
- pass 1: verifier `FIXED`  (commit `d728590d`)

### 2026-12-14-documentation-review-02-144  Two identity sentences have no main verb: each is a bare noun phrase standing as the opening sentence. The other strategies' docstrings open with 'This is ...'.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@api-Forcing`, decided by an agent.

Neither sentence has a finite verb before its dash or colon. Read aloud, each is a heading, not a sentence.

**Fix.** Supply a verb, e.g. 'This module provides the interchangeable energy-injection strategies ...' and 'This is the deterministic rescaling forcing of Sullivan, Mahalingam & Kerr (1994) ...'.

- `src/Forcing.jl`:35  (Forcing)
- `src/Forcing.jl`:473  (VarianceRescaling)
- pass 1: verifier `FIXED`  (commit `5f00b4d1`)

### 2026-12-14-documentation-review-02-145  Two strategy docstrings use the package term 'the deferred form' without defining it or linking it. ConstantPower, VarianceController and StochasticOU link the same phrase to DeferredForcing.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Forcing`, decided by an agent.

In the Linear and VarianceRescaling docstrings, nothing says what a 'deferred form' is. A reader of the docstring alone cannot tell that it means the domain-free keyword constructor.

**Fix.** Link 'deferred form' to DeferredForcing, as the sibling docstrings do, or gloss it as 'the domain-free keyword form'.

- `src/Forcing.jl`:615  (Linear)
- `src/Forcing.jl`:494  (VarianceRescaling)
- pass 1: verifier `FIXED`  (commit `8cc266ef`)

### 2026-12-14-documentation-review-02-146  'Marginal law' is used as a named term in VarianceController and never defined. It is the package's coinage, not a term of the field.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Forcing`, decided by an agent.

The phrase is given only by its formula. Nothing says why it is 'marginal', e.g. that it reinjects exactly the instantaneous dissipation and leaves k unchanged.

**Fix.** Define it in a clause at its first use, e.g. 'the rate that reinjects exactly the instantaneous dissipation (the marginal law)'.

- `src/Forcing.jl`:736  (VarianceController)
- `src/Forcing.jl`:748  (VarianceController)
- `docs/ARCHITECTURE.md`:3676  (Architecture / References)
- `docs/ARCHITECTURE.md`:433  (Architecture / 4. Modules / 4.4 `Forcing` — the source)
- `docs/ARCHITECTURE.md`:434  (Architecture / 4. Modules / 4.4 `Forcing` — the source)
- `docs/ARCHITECTURE.md`:435  (Architecture / 4. Modules / 4.4 `Forcing` — the source)
- `docs/ARCHITECTURE.md`:3220  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3236  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3239  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3241  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3258  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3264  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3271  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3272  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3508  (Architecture / 11. Decision log)
- `docs/src/notation.md`:129  (Notation / Forcing)
- `docs/src/validation.md`:152  (Validation — code-to-code comparison against TurTLE / Results / Robustness across forcings: the Linear (Lundgren) pair)
- `docs/src/validation.md`:174  (Validation — code-to-code comparison against TurTLE / Results / Robustness across forcings: the Linear (Lundgren) pair)
- `docs/src/validation.md`:175  (Validation — code-to-code comparison against TurTLE / Results / Robustness across forcings: the Linear (Lundgren) pair)
- pass 1: verifier `FIXED`  (commit `922d584f`)

### 2026-12-14-documentation-review-02-147  The symbol $\varepsilon_\infty$ appears in a formula before anything binds it. It is not the $\varepsilon(t)$ of the displayed rate, and it is never said in plain language to be the stationary dissipation rate at the target $k_\infty$.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-Forcing`, decided by an agent.

$k_\infty$ is bound as the `target`, but $\varepsilon_\infty$ appears only in this formula. It is then given a value, $\varepsilon_\infty = (k_\infty/\tilde{k})^{3/2}/L$, but never given a meaning.

**Fix.** Bind it at first use: 'with $\varepsilon_\infty$ the dissipation rate of the stationary state at $k_\infty$'.

- `src/Forcing.jl`:770  (VarianceController)
- `docs/ARCHITECTURE.md`:2424  (Architecture / 11. Decision log)

### 2026-12-14-documentation-review-02-148  Computing (GPU) jargon appears where a turbulence scientist meets it cold. 'Host readback' and 'per-stage reduction' in Linear, and 'tensor-order-generic field operators' in the module docstring, are used before anything on the page explains them. The device-to-host transfer is described only further down, under VarianceRescaling and add_forcing_source!.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Forcing`, decided by an agent.

Nothing earlier on the page says what is reduced, or what a host readback is or why it costs anything. 'Tensor-order-generic' is the package's implementation vocabulary, not the field's.

**Fix.** Say it in the reader's terms, e.g. 'no sum over the field at each stage and no blocking transfer of a number from the GPU to the CPU', and 'through operators that act alike on a vector and a scalar field'.

- `src/Forcing.jl`:611  (Linear)
- `src/Forcing.jl`:35  (Forcing)
- pass 1: verifier `FIXED`  (commit `d77b7337`)

### 2026-12-14-documentation-review-02-149  The wavenumber symbol is never bound on the page. Its first appearance is as an argument of the forcing rate, and later uses write the magnitude kappa and the mode kappa = 0, but no sentence says that boldsymbol kappa is the wavenumber vector and kappa its magnitude. The velocity, vorticity and scalar symbols are likewise introduced only by context (u x omega 'over the cached vorticity', the flux u varphi), never bound in words.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-Generator`, decided by an agent.

First use: 'each field's steady linear forcing rate $A(\boldsymbol{\kappa})$'. Later bare uses: 'The advective term's $\kappa = 0$ mode is zeroed exactly' and '- \nu\lvert\boldsymbol{\kappa}\rvert^{2}'. A reader on this page alone has to infer that kappa, not k, is the wavenumber.

**Fix.** Bind the symbol at first use, e.g. 'each field's steady linear forcing rate $A(\boldsymbol{\kappa})$ at wavenumber $\boldsymbol{\kappa}$ (magnitude $\kappa$)', and bind $\boldsymbol u$, $\boldsymbol\omega$, $\varphi$ in words at their first mention (the negated Lamb vector of the velocity $\boldsymbol u$ and vorticity $\boldsymbol\omega$).

- `src/Generator.jl`:273  (ResolvedGenerator)
- `src/Generator.jl`:467  (velocity_rhs!)
- `src/Generator.jl`:237  (ResolvedGenerator)
- `docs/ARCHITECTURE.md`:297  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/ARCHITECTURE.md`:300  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/ARCHITECTURE.md`:309  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/ARCHITECTURE.md`:387  (Architecture / 4. Modules / 4.4 `Forcing` — the source)
- `docs/src/notation.md`:67  (Notation / Spectral representation and operators)
- `docs/src/notation.md`:126  (Notation / Forcing)
- `docs/src/observables_cache.md`:279  (The observables cache / 2. The system / 2.2 How a step treats each term)
- `docs/src/observables_cache.md`:280  (The observables cache / 2. The system / 2.2 How a step treats each term)
- `docs/src/observables_cache.md`:284  (The observables cache / 2. The system / 2.2 How a step treats each term)
- `docs/src/observables_cache.md`:368  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/ARCHITECTURE.md`:2112  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2118  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3156  (Architecture / 11. Decision log)
- `src/Generator.jl`:635  (scalar_rhs!)
- `src/Observables.jl`:565  (integral_length)
- `docs/ARCHITECTURE.md`:1760  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2114  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2988  (Architecture / 11. Decision log)
- `docs/src/notation.md`:35  (Notation / Physical variables)
- `docs/src/observables_cache.md`:304  (The observables cache / 2. The system / 2.3 Transforms and arrays)
- `docs/src/observables_cache.md`:361  (The observables cache / 2. The system / 2.4 What it caches)

### 2026-12-14-documentation-review-02-150  The closing sentence of finalize! says that a name is a function: 'The name is this protocol's step-closing function'. Read aloud, the subject and the complement do not match; the intended meaning is that the name finalize! denotes the protocol's step-closing function and is unrelated to Base.finalize.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@api-Generator`, decided by an agent.

'The name is this protocol's step-closing function, unrelated to `Base.finalize`, Julia's garbage-collection finalizer vocabulary.'

**Fix.** Reword so the subject is the function, e.g. 'This `finalize!` is the protocol's step-closing function and is unrelated to `Base.finalize`, Julia's garbage-collection finalizer.'

- `src/Generator.jl`:388  (finalize!)
- pass 1: verifier `FIXED`  (commit `e9553eb0`)

### 2026-12-14-documentation-review-02-151  The fused-pair docstrings use the documentation-policy term 'home' (the docstring that holds a formula) as if the reader knew it. On this page alone, 'each formula at its own home' does not say where the formulas are.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Observables`, decided by an agent.

Neither docstring and nothing on the page defines 'home'. It is the package's internal documentation vocabulary, not a term of turbulence or numerics.

**Fix.** Say it plainly, e.g. 'each defined in its own docstring'.

- `src/Observables.jl`:156  (kinetic_energy_and_dissipation)
- `src/Observables.jl`:387  (scalar_variance_and_dissipation)
- pass 1: verifier `FIXED`  (commit `7c22e9b2`)

### 2026-12-14-documentation-review-02-152  The derivative_skewness memory admonition relies on the package's memory-audit vocabulary and run-layer terms that the page never defines: 'memory episode', 'resident working set' and 'skewness gate'.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Observables`, decided by an agent.

None of these three terms is glossed or linked before use. A cold reader cannot tell what an 'episode' or the 'working set' counts, or what the 'skewness gate' decides.

**Fix.** Gloss each in a clause, e.g. 'the most memory any one call holds at once, more than the fields the run keeps for its whole length', and 'the option that stops the spin-up once the skewness settles'.

- `src/Observables.jl`:460  (derivative_skewness)
- `src/Observables.jl`:463  (derivative_skewness)
- pass 1: verifier `FIXED`  (commit `6afa469c`)

### 2026-12-14-documentation-review-02-153  max_speed's cached form throws when the stored value 'is not current', and the page uses the term without saying what makes a cached value current or stale.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Observables`, decided by an agent.

From this page a reader cannot predict when the call throws. It might be after the state changes, before the first step, or after a manual edit.

**Fix.** Define it in a clause, e.g. 'not current, that is, when the state has changed since the step that stored it'.

- `src/Observables.jl`:280  (max_speed)
- pass 1: verifier `FIXED`  (commit `481d5749`)

### 2026-12-14-documentation-review-02-154  The first displayed formula on the page uses the symbols X, u and t_n with no plain-language binding: nothing says that X is the tracer positions, u the velocity field or t_n the time at the start of the step. The ABM and AB formulas reuse these symbols, and ABM defines f_{n-j} in terms of them.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-ParticlePropagator`, decided by an agent.

The Heun prose says 'advances the positions' and 'the end-of-step velocity field', and then the display opens on v_1 = u(t_n, X). No sentence on the page says 'X the positions' or 'u the velocity field', so a cold reader has to infer what each symbol stands for.

**Fix.** In the sentence that introduces the Heun display, bind the symbols at first use, e.g. 'with X the tracer positions, u the velocity field and t_n, t_{n+1} the times at the two ends of the step'.

- `src/ParticlePropagator.jl`:130  (Heun)
- `docs/ARCHITECTURE.md`:299  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/ARCHITECTURE.md`:473  (Architecture / 4. Modules / 4.5 `Propagator` — the map that advances the state in time)
- `docs/ARCHITECTURE.md`:474  (Architecture / 4. Modules / 4.5 `Propagator` — the map that advances the state in time)
- `docs/ARCHITECTURE.md`:525  (Architecture / 4. Modules / 4.6 `Particles` and `ParticlePropagator` — Lagrangian instruments)
- `docs/ARCHITECTURE.md`:579  (Architecture / 4. Modules / 4.7 `SimulationRun` — the front door)
- `docs/ARCHITECTURE.md`:589  (Architecture / 4. Modules / 4.7 `SimulationRun` — the front door)
- `docs/ARCHITECTURE.md`:1278  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1679  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1735  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1808  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2022  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2031  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2049  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2133  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2181  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2494  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2502  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2503  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2526  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2528  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2530  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2850  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3178  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3553  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3616  (Architecture / 11. Decision log)
- `docs/src/notation.md`:67  (Notation / Spectral representation and operators)
- `docs/src/notation.md`:112  (Notation / Numerics)
- `docs/src/notation.md`:113  (Notation / Numerics)
- `docs/src/notation.md`:130  (Notation / Forcing)
- `docs/src/observables_cache.md`:69  (The observables cache / 1. The design / 1.2 What the cache holds)
- `docs/src/observables_cache.md`:77  (The observables cache / 1. The design / 1.2 What the cache holds)
- `docs/src/observables_cache.md`:78  (The observables cache / 1. The design / 1.2 What the cache holds)
- `docs/src/observables_cache.md`:148  (The observables cache / 1. The design / 1.3 When a cached value is valid)
- `docs/src/observables_cache.md`:194  (The observables cache / 1. The design / 1.4 What caching costs)
- `docs/src/observables_cache.md`:199  (The observables cache / 1. The design / 1.4 What caching costs)
- `docs/src/observables_cache.md`:234  (The observables cache / 2. The system)
- `docs/src/observables_cache.md`:369  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/src/observables_cache.md`:371  (The observables cache / 2. The system / 2.4 What it caches)
- `docs/src/validation.md`:37  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/src/validation.md`:190  (Validation — code-to-code comparison against TurTLE / Results / Robustness across integrators: `IFLowStorageRK4` at its adaptive step)
- `src/Forcing.jl`:526  (VarianceRescaling)
- `src/Forcing.jl`:1155  (StochasticOU)
- `src/Forcing.jl`:1159  (StochasticOU)
- `src/Observables.jl`:294  (max_speed)
- `src/ParticlePropagator.jl`:131  (Heun)
- `src/ParticlePropagator.jl`:136  (Heun)
- `src/ParticlePropagator.jl`:138  (Heun)
- `src/ParticlePropagator.jl`:181  (AB)
- `src/ParticlePropagator.jl`:188  (AB)
- `src/ParticlePropagator.jl`:311  (advect!)
- `src/Particles.jl`:592  (time_derivative!)
- `src/Propagator.jl`:240  (IFLowStorageRK3)
- `src/Propagator.jl`:242  (IFLowStorageRK3)
- `src/Propagator.jl`:243  (IFLowStorageRK3)
- `src/Propagator.jl`:424  (IFHeun)
- `src/Propagator.jl`:430  (IFHeun)
- `src/Propagator.jl`:431  (IFHeun)
- `src/Propagator.jl`:545  (IFSSPRK3)
- `src/Propagator.jl`:546  (IFSSPRK3)
- `src/Propagator.jl`:547  (IFSSPRK3)
- `src/Propagator.jl`:548  (IFSSPRK3)
- `src/Propagator.jl`:549  (IFSSPRK3)
- `src/Propagator.jl`:563  (IFSSPRK3)
- `src/Propagator.jl`:564  (IFSSPRK3)
- `src/Propagator.jl`:565  (IFSSPRK3)
- `src/Propagator.jl`:567  (IFSSPRK3)
- `src/Propagator.jl`:754  (deposit!)
- `src/Propagator.jl`:821  (recommended_cfl)
- `src/Propagator.jl`:828  (recommended_cfl)
- `src/SimulationDomain.jl`:114  (HouLi)
- `src/SimulationDomain.jl`:115  (HouLi)
- `src/SimulationDomain.jl`:440  (max_resolved_wavenumber)
- `src/SimulationDomain.jl`:442  (max_resolved_wavenumber)
- `src/SimulationDomain.jl`:449  (max_resolved_wavenumber)
- `src/SimulationRun.jl`:417  (Simulation)
- `src/SimulationRun.jl`:1361  (run!)
- `src/SimulationRun.jl`:1508  (StationarityCriterion)

### 2026-12-14-documentation-review-02-155  The page calls a step 'a full one' without defining it, in both the ABM and the AB docstrings. A reader cannot tell what makes a step full: full order, the full sample count, or no shortened first step. Nor can they tell what 'every step between the trail's samples' refers to, or why the count is 2k-1 for ABM and 2k-2 for AB.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-ParticlePropagator`, decided by an agent.

The sentence 'every step between the trail's samples is a full one after $2k - 1$ iterations' appears in ABM, and the same construction with $2k - 2$ appears in AB. Neither page defines 'full step'.

**Fix.** Define the term in a clause, e.g. 'is a full one (taken at the scheme's own order from a full set of samples)', or reword so that no undefined noun is needed.

- `src/ParticlePropagator.jl`:96  (ABM)
- `src/ParticlePropagator.jl`:175  (AB)
- pass 1: verifier `FIXED`  (commit `788d4c33`)

### 2026-12-14-documentation-review-02-156  The Heun docstring refers to 'the default `ABM(2)`' without saying what it is the default of. On this page no setting, constructor or keyword is said to default to ABM(2).

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-ParticlePropagator`, decided by an agent.

The default is mentioned only in this sentence. The ParticleTracking link appears on the page, but the page never says that its particle_integration_scheme defaults to ABM(2).

**Fix.** Name the owner of the default, e.g. 'the default scheme of ParticleTracking, `ABM(2)`, keeps three'.

- `src/ParticlePropagator.jl`:144  (Heun)
- pass 1: verifier `FIXED`  (commit `37830459`)

### 2026-12-14-documentation-review-02-157  In the AB stability caveat, 'keeps' has no object that a reader can recover, so the sentence does not say what the three numbers are. The intended meaning seems to be that ABM(k-1) stays stable while lambda*Delta t is below 1.9, 1.0 and 0.58.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@api-ParticlePropagator`, decided by an agent.

The sentence before it gives thresholds below which lambda*Delta t must stay. Then 'keeps $1.9$, $1.0$ and $0.58$' follows with no noun for the numbers, such as 'stability limits' or 'bounds'.

**Fix.** Name the quantity, e.g. 'The corrected scheme of the same order, `ABM(k - 1)`, stays stable up to $1.9$, $1.0$ and $0.58$ respectively'.

- `src/ParticlePropagator.jl`:183  (AB)
- pass 1: verifier `FIXED`  (commit `4f4220a1`)

### 2026-12-14-documentation-review-02-158  The persistence docstrings say values are persisted through GBGPeriodicFields' 'own pairs' / 'own pair'. Nothing on the page says what a pair is; a cold reader has to guess that it means a write/read function pair.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Particles`, decided by an agent.

The term appears only in write_tracers and write_trail. Neither docstring nor the Persistence section intro defines it or links to it.

**Fix.** Name the pair, e.g. 'through GBGPeriodicFields' own write/read functions for point sets and interpolation schemes', or link them.

- `src/Particles.jl`:711  (write_tracers)
- `src/Particles.jl`:749  (write_trail)
- pass 1: verifier `FIXED`  (commit `59bd4851`)

### 2026-12-14-documentation-review-02-159  The symbol $t_n$ appears in time_derivative! without ever being bound. The reader can only guess that it means the time of the newest sample, and nothing defines the index n.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-Particles`, decided by an agent.

This is the only occurrence of $t_n$ on the page. The sentence binds $f$ and $m$ explicitly but not $t_n$.

**Fix.** Bind it, e.g. '... at $t_n$, the time of the newest sample, ...', or write the derivative at 'the newest sample's time' without the symbol.

- `src/Particles.jl`:584  (time_derivative!)

### 2026-12-14-documentation-review-02-160  The tracer count M is a mathematical symbol, but it is set as a code span in new_vector_point_values. Elsewhere on the page the same quantity is $M$ in math.

Rule: `RULE.TEX.CODE_SPAN_JULIA`.  
Reported by `withheld@api-Particles`, decided by an agent.

new_scalar_point_values writes 'of length $M$, the number of tracers' and the Tracers fields write 'with $M$ the tracer count'. new_vector_point_values writes `M`.

**Fix.** Write $M$ (and the shape as $(M, 3)$ or 'M-by-3') in mathematics.

- `src/Particles.jl`:330  (new_vector_point_values)
- pass 1: verifier `FIXED`  (commit `268a4678`)

### 2026-12-14-documentation-review-02-161  The page uses 'iteration' and 'step' (including 'particle step') as package terms of the run's time loop without defining either or saying whether they differ. A cold reader cannot tell whether an iteration is one time step, and so cannot tell when the 'current between iterations' reads hold.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Particles`, decided by an agent.

Tracers says 'records the Lagrangian velocity each iteration' and its fields say 'advanced at every particle step'. ParticleTraversal says 'rebuilds the order every iteration' and 'every gather of the step'. rebuild_traversal! says 'every so many steps'. Neither word is bound anywhere on the page.

**Fix.** Bind the term on first use (e.g. 'each iteration, one time step of the run, ...') or use one word throughout.

- `src/Particles.jl`:85  (Tracers)
- `src/Particles.jl`:131  (Tracers)
- pass 1: verifier `LINE_ONLY`  (commit `2b7e09c3`)

### 2026-12-14-documentation-review-02-162  ParticleTraversal relies on 'tiles' (the order is tile-by-tile, a domain's grid has tiles laid over it, the order groups tiles) without saying what a tile is: its size, or that it is a block of grid cells.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Particles`, decided by an agent.

The word first appears as 'visiting them tile-by-tile' with no definition, and it is used again in the arguments and the admonition.

**Fix.** Define it in a clause on first use, e.g. 'tile by tile (blocks of neighbouring grid cells)'.

- `src/Particles.jl`:187  (ParticleTraversal)
- `src/Particles.jl`:200  (ParticleTraversal)
- pass 1: verifier `FIXED`  (commit `bc92d666`)

### 2026-12-14-documentation-review-02-163  Several docstrings open with an identity 'sentence' that has no main verb: a noun phrase ending in a full stop. One sentence has no subject. Read aloud, none of these is a sentence.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@api-Propagator`, decided by an agent.

The type docstrings for the schemes open with 'Integrating-factor <adjective> Runge–Kutta of ...' and no verb. AbstractIntegrator opens with 'Supertype of the time-marching schemes: ...'. IntegratorBuffers opens with 'The preallocated per-step scratch the scheme writes into, sized so ...'. recommended_cfl opens with 'A conservative advective-CFL ... ceiling ... for the scheme ...'. In step!, 'Dispatches on the concrete `scheme` type' has no subject.

**Fix.** Give each opening a verb, for example 'IFLowStorageRK3 is the integrating-factor third-order low-storage Runge–Kutta ...' or 'recommended_cfl returns a conservative advective-CFL ceiling ...'. Give the step! sentence a subject: 'The call dispatches on ...'.

- `src/Propagator.jl`:225  (IFLowStorageRK3)
- `src/Propagator.jl`:280  (IFLowStorageRK4)
- `src/Propagator.jl`:419  (IFHeun)
- `src/Propagator.jl`:66  (AbstractIntegrator)
- `src/Propagator.jl`:89  (IntegratorBuffers)
- `src/Propagator.jl`:819  (recommended_cfl)
- `src/Propagator.jl`:180  (step!)
- pass 1: verifier `FIXED`  (commit `b7e69114`)

### 2026-12-14-documentation-review-02-164  The page uses package terms of art before it defines them, or never defines them: 'the generator', 'fused exponential convolution', 'the phase-shift buffers' and 'the gather'. A cold reader cannot tell what these name.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-Propagator`, decided by an agent.

'the generator's velocity_integrating_factor' appears in the IFLowStorageRK3 docstring, but the generator is bound only much later, in step!'s argument list ('the ResolvedGenerator: the equations of motion ...'). The 'fused exponential convolution' links only to the backend package's home page, and the IFSSPRK3 docstring uses the term unlinked; the word 'fused' is never explained. 'The phase-shift buffers' names a dealiasing method this page never introduces. 'for the gather' in deposit! names an operation that is never defined.

**Fix.** Bind the generator in a clause at its first use, for example 'the generator (the assembled equations of motion, ResolvedGenerator)'. Gloss the fused exponential convolution as applying the factor exp(-Dκ²δt) per mode with no stored kernel, and link to exponential_convolve! at its first use. Say what the phase-shift buffers belong to (phase-shift dealiasing), and say what 'the gather' is (interpolating the field at the particle positions).

- `src/Propagator.jl`:230  (IFLowStorageRK3)
- `src/Propagator.jl`:234  (IFLowStorageRK3)
- `src/Propagator.jl`:539  (IFSSPRK3)
- `src/Propagator.jl`:106  (IntegratorBuffers)
- `src/Propagator.jl`:746  (deposit!)
- pass 1: verifier `FIXED`  (commit `5f9f9762`)

### 2026-12-14-documentation-review-02-165  Two sentences depend on information the page does not give. The IFLowStorageRK4 docstring points at unnamed 'settings', and it uses 'the tracers' before any tracer appears on the page.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-Propagator`, decided by an agent.

'The tracers keep its fourth order with the settings ParticleTracking names.' does not say which settings these are. Tracers are first mentioned here, with no clause binding them to the Lagrangian particles of a run. Read alone, the sentence gives nothing the reader can act on.

**Fix.** Say which particle-integration setting keeps the fourth order, or drop the sentence and link it. Introduce the tracers as the Lagrangian particles a run may carry.

- `src/Propagator.jl`:293  (IFLowStorageRK4)
- pass 1: verifier `FIXED`  (commit `d8d3489a`)

### 2026-12-14-documentation-review-02-166  In the IFLowStorageRK3 and IFSSPRK3 docstrings, the substep interval δt is bound in plain language, but the step Δt used in the displayed formulas is bound nowhere. A reader is left to guess how δt and Δt relate. Only IFHeun binds Δt ('over the step Δt').

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-Propagator`, decided by an agent.

IFLowStorageRK3: '$\mathcal{E}_D(\delta t)$ over a substep interval $\delta t$' is followed by formulas in $\Delta t$ and $d_i\Delta t$, with Δt never named. IFSSPRK3: 'over a span $\delta t$' is followed by $\mathcal{E}(\Delta t)$ and $\mathcal{E}(\tfrac{\Delta t}{2})$, with Δt never named.

**Fix.** Bind Δt as the timestep at first use in each docstring, for example 'with Δt the timestep', so that the δt arguments read as fractions of it.

- `src/Propagator.jl`:229  (IFLowStorageRK3)
- `src/Propagator.jl`:536  (IFSSPRK3)
- `docs/ARCHITECTURE.md`:297  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/ARCHITECTURE.md`:298  (Architecture / 4. Modules / 4.2 `Generator` — the evolution, split reversible and irreversible)
- `docs/src/notation.md`:67  (Notation / Spectral representation and operators)
- `docs/src/observables_cache.md`:279  (The observables cache / 2. The system / 2.2 How a step treats each term)
- `docs/src/observables_cache.md`:281  (The observables cache / 2. The system / 2.2 How a step treats each term)
- `src/Generator.jl`:542  (velocity_integrating_factor)
- `src/Generator.jl`:552  (velocity_integrating_factor)
- `src/Generator.jl`:563  (velocity_integrating_factor)
- `src/Generator.jl`:564  (velocity_integrating_factor)

### 2026-12-14-documentation-review-02-167  Several docstrings use the Nyquist wavenumber symbol without binding it. DealiasingStrategy uses it before any docstring on the page has defined it; max_resolved_wavenumber and truncate_to_band! never bind it in their own text; max_resolved_wavenumber also uses Delta t, strength and order unbound. TwoThirds, HouLi and PhaseShift each bind the symbol themselves, which shows the binding is expected.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-SimulationDomain`, decided by an agent.

DealiasingStrategy is the first place the symbol appears on the page, before TwoThirds defines it. max_resolved_wavenumber's formula writes N/2 * 2pi/L without naming it, then says 'near $0.8 \kappa_{\mathrm{Ny}}$'. truncate_to_band! writes the cutoff in that symbol with no gloss.

**Fix.** Bind the Nyquist wavenumber at first use in each of these docstrings, as TwoThirds does, and in max_resolved_wavenumber bind the strength, order and step length of HouLi, or link HouLi.

- `src/SimulationDomain.jl`:54  (DealiasingStrategy)
- `src/SimulationDomain.jl`:440  (max_resolved_wavenumber)
- `src/SimulationDomain.jl`:528  (truncate_to_band!)

### 2026-12-14-documentation-review-02-168  The TwoThirds docstring and the HouLi admonition use the package's distinction between the retained band and the resolved band before the page defines it. The definition comes only in the prose ahead of max_retained_wavenumber, further down the page.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-SimulationDomain`, decided by an agent.

A cold reader meets 'the resolved-band edge, which a sharp cutoff makes the retained edge too' with neither term defined. The definition ('the retained cutoff (the highest wavenumber kept energetic ...) and the resolved cutoff ...') comes several docstrings later.

**Fix.** Define the two band edges where they are first used, or link the terms to max_retained_wavenumber and max_resolved_wavenumber at first use.

- `src/SimulationDomain.jl`:68  (TwoThirds)
- `src/SimulationDomain.jl`:112  (HouLi)
- `docs/ARCHITECTURE.md`:1115  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1127  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1129  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1131  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1244  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:1954  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2524  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2712  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3029  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3032  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3037  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3078  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3082  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3267  (Architecture / 11. Decision log)
- `docs/src/api/SimulationDomain.md`:32  (SimulationDomain / Dealiasing strategies)
- `docs/src/examples/two_peak_scalar_mixing.md`:21  (Two-peak scalar mixing / Preparing the velocity field)
- `docs/src/notation.md`:99  (Notation / Derived scales)
- `docs/src/notation.md`:116  (Notation / Numerics)
- `docs/src/notation.md`:117  (Notation / Numerics)
- `docs/src/notation.md`:154  (Notation / Vocabulary)
- `docs/src/validation.md`:41  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/src/validation.md`:43  (Validation — code-to-code comparison against TurTLE / The physics point)
- `src/SimulationDomain.jl`:406  (max_retained_wavenumber)
- pass 1: verifier `FIXED`  (commit `1007edf3`)

### 2026-12-14-documentation-review-02-169  Several package-context nouns are used as if the reader already knows them. 'stage' means a time-integration stage. 'the assembled product' means the nonlinear product. 'the random seed' means the random initial-condition routine. 'its band' means a forcing's wavenumber band. 'deferred' is design-log vocabulary.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-SimulationDomain`, decided by an agent.

PhaseShift prices itself 'per stage' with no time integrator in view. DealiasingStrategy's 'the assembled product' has no antecedent. max_retained_wavenumber names 'the random seed's warning on its spectrum's peak' and 'each forcing's check of its band against it' with no gloss. FixedDomain's section says 'a sheared frame is deferred'.

**Fix.** Gloss each noun in a clause: 'per time-integration stage', 'the assembled quadratic product', 'the random initial velocity field', 'the wavenumber band a forcing drives'. Say 'not yet supported' in place of 'deferred'.

- `src/SimulationDomain.jl`:160  (PhaseShift)
- `src/SimulationDomain.jl`:51  (DealiasingStrategy)
- `src/SimulationDomain.jl`:409  (max_retained_wavenumber)
- `src/SimulationDomain.jl`:412  (max_retained_wavenumber)
- `docs/src/api/SimulationDomain.md`:10  (SimulationDomain / The discretized box)
- pass 1: verifier `FIXED`  (commit `9a40c9c7`)

### 2026-12-14-documentation-review-02-170  The DealiasingStrategy docstring opens with a noun clause that has no main verb.

Rule: `RULE.DOC.GRAMMAR`.  
Reported by `withheld@api-SimulationDomain`, decided by an agent.

'How the aliasing of the quadratic nonlinearity is controlled.' is a subordinate clause standing alone as a sentence.

**Fix.** Give the sentence a subject and a verb, for example: 'A DealiasingStrategy says how the aliasing of the quadratic nonlinearity is controlled.'

- `src/SimulationDomain.jl`:41  (SimulationDomain)
- `src/SimulationDomain.jl`:48  (DealiasingStrategy)
- pass 1: verifier `FIXED`  (commit `99ecb639`)

### 2026-12-14-documentation-review-02-171  PhaseShift refers to 'that discarded top third', but the docstring never introduces the band the 2/3 rule discards. 'That' points back to nothing.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-SimulationDomain`, decided by an agent.

The earlier sentence compares band edges, not a discarded third, so the demonstrative has no antecedent on a cold read.

**Fix.** Name it: 'the top third of the band that the 2/3 rule discards'.

- `src/SimulationDomain.jl`:159  (PhaseShift)
- pass 1: verifier `FIXED`  (commit `a3de508d`)

### 2026-12-14-documentation-review-02-172  The symbol $f$ in the scaling of the viscosity is bound nowhere on the page; the nearest binding is $f_{\mathrm{res}}$, a different symbol, so a cold reader has to guess that the two are the same.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-SimulationRun`, decided by an agent.

Earlier: "with $f_{\mathrm{res}}$ the fraction of the Nyquist wavenumber the strategy resolves". Then, under the criterion admonition: "with $\nu \propto f^{-4/3}$, `HouLi` gives" -- bare $f$, never defined.

**Fix.** Write $\nu \propto f_{\mathrm{res}}^{-4/3}$, or bind $f$ in the sentence.

- `src/SimulationRun.jl`:345  (Simulation)
- `docs/ARCHITECTURE.md`:637  (Architecture / 4. Modules / 4.8 `Phenomenology` — the reference laws (extraction-bound))
- `docs/ARCHITECTURE.md`:659  (Architecture / 4. Modules / 4.8 `Phenomenology` — the reference laws (extraction-bound))
- `docs/ARCHITECTURE.md`:669  (Architecture / 4. Modules / 4.8 `Phenomenology` — the reference laws (extraction-bound))
- `docs/ARCHITECTURE.md`:828  (Architecture / 7. Deliberately deferred)
- `docs/ARCHITECTURE.md`:1060  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3025  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3031  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3033  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3035  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3038  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3049  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3127  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3128  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3283  (Architecture / 11. Decision log)
- `docs/src/examples/two_peak_scalar_mixing.md`:21  (Two-peak scalar mixing / Preparing the velocity field)
- `docs/src/examples/two_peak_scalar_mixing.md`:68  (Two-peak scalar mixing / Releasing the scalar)
- `docs/src/examples/two_peak_scalar_mixing.md`:213  (Two-peak scalar mixing / Plotting the results)
- `docs/src/examples/two_peak_scalar_mixing.md`:236  (Two-peak scalar mixing / Mixing on a 512³ grid)
- `docs/src/notation.md`:52  (Notation / Parameters)
- `docs/src/notation.md`:103  (Notation / Derived scales)
- `docs/src/validation.md`:49  (Validation — code-to-code comparison against TurTLE / The physics point)
- `docs/src/validation.md`:100  (Validation — code-to-code comparison against TurTLE / Results / Energy and dissipation, ``k(t)`` and ``\varepsilon(t)``)
- `docs/src/validation.md`:103  (Validation — code-to-code comparison against TurTLE / Results / Energy and dissipation, ``k(t)`` and ``\varepsilon(t)``)

### 2026-12-14-documentation-review-02-173  Several package terms are used before the page introduces them. 'The strategy' (the dealiasing strategy) first appears in the Reynolds-number section and its heading, but dealiasing strategies are introduced only later, under the `dealiasing` keyword. The module map's 'traversal mode' and 'adopted' tracer set are defined only far below in ParticleTracking.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-SimulationRun`, decided by an agent.

"$f_{\mathrm{res}}$ the fraction of the Nyquist wavenumber the strategy resolves" and the heading "The criterion measures the resolved band, strategy by strategy" come before "`dealiasing = TwoThirds()` — the DealiasingStrategy". The module map says "the tracer set, seeded or adopted, its integration scheme and its traversal mode", and traversal_mode is first explained in the ParticleTracking arguments.

**Fix.** Say 'the dealiasing strategy' (linked to DealiasingStrategy) at first use. Gloss 'traversal mode' in the map, for example 'the order the tracers are visited in', and gloss 'adopted' as 'taken from an existing set'.

- `src/SimulationRun.jl`:322  (Simulation)
- `src/SimulationRun.jl`:30  (SimulationRun)
- `docs/src/notation.md`:117  (Notation / Numerics)
- pass 1: verifier `FIXED`  (commit `9e50572b`)

### 2026-12-14-documentation-review-02-174  'The box time' in the PassiveScalar docstring is a package term defined nowhere on the page. Box units are glossed only for lengths and velocities, under predicted_stationary_state, further down. The sentence is also elliptical, with two gapped verbs and a relative clause ending in 'with', so its meaning is hard to recover.

Rule: `RULE.DOC.TERMS_DEFINED`.  
Reported by `withheld@api-SimulationRun`, decided by an agent.

"a `StochasticOU` the box time a correlation time in box units is converted with." The only gloss of box units on the page is later: "lengths in the box side $L$, velocities in $(\varepsilon L)^{1/3}$". It gives no time unit.

**Fix.** Define the box time, $L/(\varepsilon L)^{1/3} = L^{2/3}\varepsilon^{-1/3}$, in a clause, and rewrite with explicit verbs, for example 'a StochasticOU takes the box time ..., which converts a correlation time given in box units'.

- `src/SimulationRun.jl`:116  (PassiveScalar)

### 2026-12-14-documentation-review-02-175  A piece of mathematics, a fraction of the window length in turnover times, is set as a code span rather than as math.

Rule: `RULE.TEX.CODE_SPAN_JULIA`.  
Reported by `withheld@api-SimulationRun`, decided by an agent.

"Once per sample — one per `window_turnovers / 40` of turnover time, about forty across the trailing window" -- the quotient is a quantity in the prose, not input to be typed.

**Fix.** Write it as math, for example one sample per $T_{\mathrm{w}}/40$ turnover times, with $T_{\mathrm{w}}$ bound to `window_turnovers`.

!!! warning "The code may be what is wrong"
    The reader believed the documentation and the code disagree, and that the code is the wrong half. That is a question for the owner, not a documentation fix.

- `src/SimulationRun.jl`:1509  (StationarityCriterion)
- pass 1: verifier `FIXED`  (commit `ed7e0042`)

### 2026-12-14-documentation-review-02-176  The two seeders use symbols that the page never binds. $L$ appears in the fundamental wavenumber $2\pi/L$, but nothing on the page says it is the box side length; the page says 'side length' only in prose under read_state, without the symbol. The wavenumber vector $\boldsymbol{\kappa}$ and its magnitude $\kappa$ also go unglossed, and the shell-spectrum formula switches from $\lvert\boldsymbol{\kappa}\rvert$ to a bare $\kappa$ without saying that $\kappa = \lvert\boldsymbol{\kappa}\rvert$.

Rule: `RULE.DOC.SELF_CONTAINED`.  
Reported by `withheld@api-State`, decided by an agent.

The page is cold-read alone. $L$ first appears in the peak_shell entry of random_solenoidal_velocity_spectral!, and no clause anywhere on the page binds it. The Gaussian-envelope sentence uses $\lvert\boldsymbol{\kappa}\rvert$, and the next sentence uses $\kappa$; the only gloss for $\kappa$ is that $\kappa^{2}$ is the shell's mode count.

**Fix.** At first use, bind the symbols in plain words. For example: 'in units of the fundamental wavenumber $2\pi/L$, with $L$ the side length of the box'; and 'at wavenumber $\boldsymbol{\kappa}$', then 'with $\kappa = \lvert\boldsymbol{\kappa}\rvert$ the shell wavenumber'. Make the same fix in random_scalar_spectral!, whose text repeats these symbols.

- `src/State.jl`:189  (random_solenoidal_velocity_spectral!)
- `src/State.jl`:195  (random_solenoidal_velocity_spectral!)
- `src/State.jl`:255  (random_scalar_spectral!)
- `docs/ARCHITECTURE.md`:3469  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3475  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3495  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3496  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3498  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3499  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:3507  (Architecture / 11. Decision log)
- `docs/src/notation.md`:115  (Notation / Numerics)
- `docs/ARCHITECTURE.md`:826  (Architecture / 7. Deliberately deferred)
- `docs/ARCHITECTURE.md`:1853  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2133  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2503  (Architecture / 11. Decision log)
- `docs/ARCHITECTURE.md`:2527  (Architecture / 11. Decision log)
- `docs/src/validation.md`:44  (Validation — code-to-code comparison against TurTLE / The physics point)
- `src/Propagator.jl`:564  (IFSSPRK3)
- `src/Propagator.jl`:565  (IFSSPRK3)
- `src/SimulationDomain.jl`:116  (HouLi)
- `src/SimulationDomain.jl`:443  (max_resolved_wavenumber)
- `src/State.jl`:196  (random_solenoidal_velocity_spectral!)
- `src/State.jl`:197  (random_solenoidal_velocity_spectral!)
- `src/State.jl`:256  (random_scalar_spectral!)

## Locations that could not be found again — 9

The text each of these named has changed since it was read. They are named rather than
pointed at whatever now sits on the old line, and no fix was attempted at any of them.

## Questions

### 2026-12-14-documentation-review-01-106-code

This finding needs a change only you may make. Will you make it?

The ruled binding adds the math span k ("with k the turbulent kinetic energy"); the change guard counts any new formula as the owner's (clause 6).

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-01-106-code "<option>"`

### 2026-10-04-documentation-review-01-033-code

This finding needs a change only you may make. Will you make it?

Ruled: reynolds_box gains the formula k-tilde = k/(eps L)^{2/3}. The change guard counts any added or changed formula as the owner's (clause 6), so the ruled edit cannot go through docfix.

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-10-04-documentation-review-01-033-code "<option>"`

### 2026-10-04-documentation-review-01-079-code

This finding needs a change only you may make. Will you make it?

Ruled: ARCHITECTURE's irreversible-term paragraph drops d_i and writes the interval as delta t. The change guard counts any added or changed formula as the owner's (clause 6), so the ruled edit cannot go through docfix.

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-10-04-documentation-review-01-079-code "<option>"`

### 2026-10-04-documentation-review-01-088-code

This finding needs a change only you may make. Will you make it?

Ruled: observables_cache's stage value is rewritten in spectral form with N-hat, and S_ij is bound as the components of S. The change guard counts any added or changed formula as the owner's (clause 6), so the ruled edit cannot go through docfix.

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
  RULE.ASK.NO_HOUSE_TERMS       context: a word of this package's own: hat
```

Answer with: `gbg answer 2026-10-04-documentation-review-01-088-code "<option>"`

### 2026-12-14-documentation-review-01-041-code

This finding needs a change only you may make. Will you make it?

Ruled: delete the tau row's stale 'two unrelated quantities' sentence, which removes a tau formula. The change guard counts any added or changed formula as the owner's (clause 6), so the ruled edit cannot go through docfix.

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-01-041-code "<option>"`

### 2026-12-14-documentation-review-01-116-code

This finding needs a change only you may make. Will you make it?

Ruled: same deletion as 041 (the tau row's stale sentence), which removes a tau formula. The change guard counts any added or changed formula as the owner's (clause 6), so the ruled edit cannot go through docfix.

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-01-116-code "<option>"`

### 2026-12-14-documentation-review-02-129-code

This finding needs a change only you may make. Will you make it?

Same defect as 12-14-01-041/116: deleting the tau row's stale sentence removes a tau formula. The change guard counts any added or changed formula as the owner's (clause 6), so the ruled edit cannot go through docfix.

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-02-129-code "<option>"`

### 2026-12-14-documentation-review-01-042-code

This finding needs a change only you may make. Will you make it?

Ruled: lambda becomes gamma for the AB compression rate, bare C becomes C_CFL, the RK coefficients A_i, B_i become a_i, b_i. The change guard counts any added or changed formula as the owner's (clause 6), so the ruled edit cannot go through docfix.

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-01-042-code "<option>"`

### 2026-12-14-documentation-review-01-045-code

This finding needs a change only you may make. Will you make it?

Ruled: the T_L row states sigma^2 T_L into k and twice that into <phi^2>. The change guard counts any added or changed formula as the owner's (clause 6), so the ruled edit cannot go through docfix.

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-01-045-code "<option>"`

### 2026-12-14-documentation-review-01-062-code

This finding needs a change only you may make. Will you make it?

Ruled: every forcing docstring binds L ('with L the box side') and VarianceController binds eps_infinity. The change guard counts any added or changed formula as the owner's (clause 6), so the ruled edit cannot go through docfix.

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-01-062-code "<option>"`

### 2026-12-14-documentation-review-01-077-code

This finding needs a change only you may make. Will you make it?

Ruled: Heun/ABM/AB bind X, u, t_n and t_{n+1} in words before their displays. The change guard counts any added or changed formula as the owner's (clause 6), so the ruled edit cannot go through docfix.

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-01-077-code "<option>"`

### 2026-12-14-documentation-review-01-090-code

This finding needs a change only you may make. Will you make it?

Ruled: DealiasingStrategy, max_resolved_wavenumber and truncate_to_band! bind kappa_Ny = (N/2)(2pi/L). The change guard counts any added or changed formula as the owner's (clause 6), so the ruled edit cannot go through docfix.

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-01-090-code "<option>"`

### 2026-12-14-documentation-review-01-093-code

This finding needs a change only you may make. Will you make it?

Ruled: SimulationRun writes nu proportional to f_res^{-4/3} with the three f_res values. The change guard counts any added or changed formula as the owner's (clause 6), so the ruled edit cannot go through docfix.

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-01-093-code "<option>"`

### 2026-12-14-documentation-review-01-099-code

This finding needs a change only you may make. Will you make it?

Ruled: PassiveScalar names the time unit (L^2/eps)^{1/3}. The change guard counts any added or changed formula as the owner's (clause 6), so the ruled edit cannot go through docfix.

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-01-099-code "<option>"`

### 2026-12-14-documentation-review-01-103-code

This finding needs a change only you may make. Will you make it?

Ruled: both seeders bind L, the wavevector kappa and the shell magnitude kappa. The change guard counts any added or changed formula as the owner's (clause 6), so the ruled edit cannot go through docfix.

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-01-103-code "<option>"`

### 2026-12-14-documentation-review-01-119-code

This finding needs a change only you may make. Will you make it?

Ruled: the G row gains dk/dt = -G(k - k_inf)/t_l and the settling time t_l/G. The change guard counts any added or changed formula as the owner's (clause 6), so the ruled edit cannot go through docfix.

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-01-119-code "<option>"`

### 2026-12-14-documentation-review-01-124-code

This finding needs a change only you may make. Will you make it?

Ruled: the shell index n becomes m in notation, observables_cache and ARCHITECTURE. The change guard counts any added or changed formula as the owner's (clause 6), so the ruled edit cannot go through docfix.

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-01-124-code "<option>"`

### 2026-12-14-documentation-review-01-127-code

This finding needs a change only you may make. Will you make it?

Ruled: validation.md binds k ('with k the turbulent kinetic energy') and names t_0 as the handoff instant. The change guard counts any added or changed formula as the owner's (clause 6), so the ruled edit cannot go through docfix.

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
  RULE.ASK.NO_COORDINATES       context: a qualified name in the context: validation.md
```

Answer with: `gbg answer 2026-12-14-documentation-review-01-127-code "<option>"`

### 2026-12-14-documentation-review-01-128-code

This finding needs a change only you may make. Will you make it?

Ruled: the Hou-Li strength is written texttt{strength} in the formulas, and the lag s is bound. The change guard counts any added or changed formula as the owner's (clause 6), so the ruled edit cannot go through docfix.

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-01-128-code "<option>"`

### 2026-12-14-documentation-review-01-084-code

This finding needs a change only you may make. Will you make it?

Ruled: the time derivative binds t_n as the time of the newest sample, which moves the t_n formula ahead in the sentence. The change guard refuses any added, removed or moved formula (clause 6).

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-01-084-code "<option>"`

### 2026-12-14-documentation-review-02-159-code

This finding needs a change only you may make. Will you make it?

Ruled: the time derivative binds t_n as the time of the newest sample, which moves the t_n formula ahead in the sentence. The change guard refuses any added, removed or moved formula (clause 6).

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-02-159-code "<option>"`

### 2026-12-14-documentation-review-01-043-code

This finding needs a change only you may make. Will you make it?

The dealiasing docstrings would write the retained-edge symbol in place of the bare largest-wavenumber symbol. The change guard refuses any added, removed or moved formula (clause 6).

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-01-043-code "<option>"`

### 2026-10-04-documentation-review-01-058-code

This finding needs a change only you may make. Will you make it?

The run docstrings would bind the Nyquist wavenumber, the grid spacing, the CFL coefficient and the skewness with new formulas. The change guard refuses any added, removed or moved formula (clause 6).

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-10-04-documentation-review-01-058-code "<option>"`

### 2026-12-14-documentation-review-02-130-code

This finding needs a change only you may make. Will you make it?

Same class as the owner's rulings on finding 042 and 124: renaming the Adams step count, the compression rate and the peak wavenumber symbols. The change guard refuses any added, removed or moved formula (clause 6).

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-02-130-code "<option>"`

### 2026-12-14-documentation-review-02-136-code

This finding needs a change only you may make. Will you make it?

The Hou-Li parameters in a formula would change from upright labels to typewriter code names. The change guard refuses any added, removed or moved formula (clause 6).

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-02-136-code "<option>"`

### 2026-12-14-documentation-review-02-137-code

This finding needs a change only you may make. Will you make it?

The validation window length in turnover times, a number set as a formula, would be recomputed; it first needs checking against the data. The change guard refuses any added, removed or moved formula (clause 6).

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-02-137-code "<option>"`

### 2026-12-14-documentation-review-02-140-code

This finding needs a change only you may make. Will you make it?

Paired display equations would be split onto separate rows. The change guard refuses any added, removed or moved formula (clause 6).

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-02-140-code "<option>"`

### 2026-12-14-documentation-review-02-147-code

This finding needs a change only you may make. Will you make it?

Same as the owner's ruling on finding 062: binding the stationary dissipation rate in the controller. The change guard refuses any added, removed or moved formula (clause 6).

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-02-147-code "<option>"`

### 2026-12-14-documentation-review-02-149-code

This finding needs a change only you may make. Will you make it?

The generator docstrings would bind the wavevector, its magnitude, the velocity, vorticity and scalar with new formulas. The change guard refuses any added, removed or moved formula (clause 6).

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-02-149-code "<option>"`

### 2026-12-14-documentation-review-02-154-code

This finding needs a change only you may make. Will you make it?

Same as the owner's ruling on finding 077: binding the tracer positions, velocity and times before the Heun display. The change guard refuses any added, removed or moved formula (clause 6).

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-02-154-code "<option>"`

### 2026-12-14-documentation-review-02-166-code

This finding needs a change only you may make. Will you make it?

The scheme docstrings would bind the timestep as a new formula. The change guard refuses any added, removed or moved formula (clause 6).

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-02-166-code "<option>"`

### 2026-12-14-documentation-review-02-167-code

This finding needs a change only you may make. Will you make it?

Same as the owner's ruling on finding 090: binding the Nyquist wavenumber in three docstrings. The change guard refuses any added, removed or moved formula (clause 6).

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-02-167-code "<option>"`

### 2026-12-14-documentation-review-02-172-code

This finding needs a change only you may make. Will you make it?

Same as the owner's ruling on finding 093: the viscosity scaling written with the resolved fraction. The change guard refuses any added, removed or moved formula (clause 6).

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-02-172-code "<option>"`

### 2026-12-14-documentation-review-02-174-code

This finding needs a change only you may make. Will you make it?

Same as the owner's ruling on finding 099: the scalar docstring names the box time unit as a formula. The change guard refuses any added, removed or moved formula (clause 6).

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-02-174-code "<option>"`

### 2026-12-14-documentation-review-02-176-code

This finding needs a change only you may make. Will you make it?

Same as the owner's ruling on finding 103: the seeders bind the box side and the wavevector. The change guard refuses any added, removed or moved formula (clause 6).

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-02-176-code "<option>"`

### 2026-12-14-documentation-review-01-089-code

This finding needs a change only you may make. Will you make it?

The integrating-factor parenthesis would write D equal to the scalar diffusivity, nu over Sc, as a formula. The change guard refuses any added, removed or moved formula (clause 6).

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-01-089-code "<option>"`

### 2026-12-14-documentation-review-02-131-code

This finding needs a change only you may make. Will you make it?

Moving the design rationale out of six docstrings (the maximum speed, the CFL ceiling, the step, the fused pair, the integrator buffers, the controller) into comments takes formulas out of the rendered text, which the change guard refuses (clause 6).

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-02-131-code "<option>"`

### 2026-12-14-documentation-review-02-132-code

This finding needs a change only you may make. Will you make it?

Cutting four module docstrings (Observables, Cache, State, Forcing) down to their maps removes formulas and moves the aliasing statement to one home, which the change guard refuses (clause 6).

- **I make the change** (recommended) — the change is yours: the finding goes on your list, and the run leaves it
- **fix it on my ruling** — the fixer makes it as your --direction says; the finding is open again, and a verifier closes it
- **not a defect** — nothing changes, and the finding is closed

This question does not read as the rules ask:

```
  RULE.ASK.ONE_DECISION         decision: more than one sentence: This finding needs a change only you may make. Will you make it?
```

Answer with: `gbg answer 2026-12-14-documentation-review-02-132-code "<option>"`

