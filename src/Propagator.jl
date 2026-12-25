# Propagator — the interchangeable time-marching schemes, as concrete `AbstractIntegrator` subtypes
# dispatched by `step!`. All schemes are of the integrating-factor family: the stiff diffusive part
# is advanced exactly through exp(-diffusivity·|κ|²Δt), and the nonlinear term is advanced explicitly
# by a Runge–Kutta stage combination. A scheme consumes the physics only through the ResolvedGenerator
# protocol (prepare!/velocity_rhs!/scalar_rhs!/velocity_integrating_factor/scalar_integrating_factor/finalize!) — it does
# stage arithmetic and stage-state recoveries, never assembling the right-hand side itself.
#
# `step!` advances the velocity û and the passive scalar φ̂ *together* through the same RK stages: the
# scalar is passive, so the only time-accurate coupling is to evaluate both nonlinear terms at each
# stage's state — the velocity rotated by its viscous integrating factor E_ν, the scalar by its
# diffusive one E_ϰ (ϰ = ν/Sc), both reaching the same lab time each substep. Advancing velocity
# fully and then the scalar would drop the substage velocities and degrade the coupling to first order.
#
# IFLowStorageRK3 (Williamson 2N) is the general-purpose workhorse; IFLowStorageRK4 is its
# fourth-order sibling in the same two registers; IFSSPRK3 is the third-order scheme in TurTLE's
# stage arrangement, for a code-to-code comparison; IFHeun is the two-stage option, cheaper in
# transforms in the same two registers, and imaginary-axis unstable for advection (see its
# docstring). Each `step!` reads the deposited velocity and vorticity from the `ObservablesCache`
# (deposited by the previous iteration's closing `deposit!`, nothing recomputed), takes the same slots
# as its stage recovery registers from stage 2 on, and advances the cache's fields epoch on
# completion; the caller closes the iteration with `deposit!`.

"""
    Propagator

This module holds the interchangeable time-marching schemes, concrete `AbstractIntegrator` subtypes; a run chooses one as
the `field_integration_scheme` of its [`Simulation`](@ref GBGHomogeneousTurbulence.SimulationRun.Simulation). All
are of the integrating-factor family: the stiff diffusive part
is advanced exactly and the nonlinear term explicitly by a Runge–Kutta stage combination.

- [`AbstractIntegrator`](@ref) — the scheme supertype a run's `field_integration_scheme` is chosen from.
- [`IFLowStorageRK3`](@ref), [`IFLowStorageRK4`](@ref), [`IFSSPRK3`](@ref), [`IFHeun`](@ref) — the
  schemes (RK3 low-storage, the workhorse; the Carpenter–Kennedy fourth-order sibling at the same
  two field-sized [registers](@ref IntegratorBuffers), for stability-limited runs; the Shu–Osher SSPRK3 as arranged in the
  DNS code TurTLE, for
  code-to-code comparison; IFHeun a two-stage Heun — cheaper in transforms, in the same registers,
  and imaginary-axis unstable).
- [`IntegratorBuffers`](@ref), [`allocate_buffers`](@ref) — the preallocated per-step scratch.
- [`step!`](@ref) — advance the coupled velocity and passive scalar one timestep.
- [`deposit!`](@ref) — close the iteration: recover the advanced state's observables into the run's
  cache.
- [`recommended_cfl`](@ref) — a scheme's advective-CFL ceiling.
"""
module Propagator

using GBGPeriodicFields
using ..SimulationDomain: FixedDomain, _retained_nyquist_fraction,
                          new_vector_field_spectral, new_vector_field_physical, new_scalar_field_spectral, new_scalar_field_physical
using ..Generator: ResolvedGenerator, prepare!, finalize!,
                   velocity_rhs!, scalar_rhs!, velocity_integrating_factor, scalar_integrating_factor
using ..State: ResolvedFields
using ..Cache: ObservablesCache, velocity_physical, vorticity_physical, scalar_physical,
               advance_fields_epoch!,
               take_velocity!, take_vorticity!, take_scalar!,
               deposit_velocity!, deposit_vorticity!, deposit_scalar!, deposit_max_speed!
using ..Observables: max_speed, vorticity_physical!

export AbstractIntegrator, IFHeun, IFLowStorageRK3, IFLowStorageRK4, IFSSPRK3, IntegratorBuffers,
       allocate_buffers, step!,
       deposit!, recommended_cfl


"""
    AbstractIntegrator

This is the supertype of the time-marching schemes: [`IFLowStorageRK3`](@ref) (the default),
[`IFLowStorageRK4`](@ref), [`IFSSPRK3`](@ref) and [`IFHeun`](@ref). A scheme implements
[`step!(scheme, state, generator, domain, buffers, cache, dt)`](@ref GBGHomogeneousTurbulence.Propagator.step!), advancing the `state`'s
velocity ``\\hat{\\boldsymbol{u}}`` and scalar ``\\hat\\varphi`` (both in spectral representation) by one
timestep in place, and may specialize
[`recommended_cfl`](@ref).
"""
abstract type AbstractIntegrator end


# The passive-scalar step buffers — held by `IntegratorBuffers` only when a scalar is evolved,
# `nothing` otherwise (so a velocity-only run allocates none of them).
struct ScalarBuffers{SS}
  stage1::SS
  nonlinear::SS
end


"""
    IntegratorBuffers

This is the preallocated per-step scratch the scheme writes into, sized so a step allocates no field-sized
memory. It is built by [`allocate_buffers(scheme, domain; scalar)`](@ref GBGHomogeneousTurbulence.Propagator.allocate_buffers), which allocates
exactly the scheme's working set: the same two arrays per field for every scheme.

Each such array is a *register*: storage a scheme computes one stage into and overwrites at the
next, holding nothing a caller should read between steps.

The buffers hold only the scheme's spectral stage registers: the stages' fields in physical
representation use the slots of the run's
[`ObservablesCache`](@ref GBGHomogeneousTurbulence.Cache.ObservablesCache), and the assembly scratch
lives on the [`ResolvedGenerator`](@ref GBGHomogeneousTurbulence.Generator.ResolvedGenerator).

# Fields
- `stage1` — the Runge–Kutta stage register: the accumulator for
  [`IFLowStorageRK3`](@ref) and [`IFLowStorageRK4`](@ref), the stage state for [`IFSSPRK3`](@ref)
  and [`IFHeun`](@ref).
- `nonlinear` — the assembled right-hand side.
- `scalar` — a `ScalarBuffers` (an internal record; this entry is its full description) for the
  passive scalar ``\\varphi`` when `scalar = true`, else `nothing`;
  when `nothing`, the run evolves no scalar and none of its field-sized buffers are allocated. Its
  fields are the same `stage1` and `nonlinear`, sized to the scalar.

"""
struct IntegratorBuffers{VS, SB}
  stage1::VS
  nonlinear::VS
  scalar::SB                     # ScalarBuffers, or nothing when no passive scalar is evolved
end


# The two shapes the fused exponential serves in a stage: the update applies the factor to a weighted
# combination — dest ← E ⊙ (α a + β b) — and the accumulation adds a transported field to what the
# destination holds — dest ← α E ⊙ field + β dest. A combination of two terms under different factors
# is one of each. Both evaluate
# E = exp(coefficient·|κ|² [+ offset_scale·A(κ)]) per mode from the wavenumber arrays, the bracket only
# when a linear forcing rate A(κ) is present (the factor's `offset`, else `nothing`); no kernel field
# exists.
function _exponential_update!(dest, α, a, β, b, domain::FixedDomain, ℰ)
  exponential_convolve!(dest, α, a, β, b, domain.multipliers;
                        coefficient = ℰ.coefficient, offset = ℰ.offset, offset_scale = ℰ.offset_scale)
  return dest
end

function _exponential_accumulate!(dest, α, field, β, domain::FixedDomain, ℰ)
  exponential_convolve!(dest, field, domain.multipliers, α, β;
                        coefficient = ℰ.coefficient, offset = ℰ.offset, offset_scale = ℰ.offset_scale)
  return dest
end

"""
    allocate_buffers(scheme, domain; scalar = false) -> IntegratorBuffers

Allocate the per-step [registers](@ref IntegratorBuffers) a scheme needs, dispatching on the concrete scheme so it allocates
exactly its working set — never a register another scheme would use. A scheme with no method
here is a hard error; there is no over-allocating fallback. The constructor of
a [`Simulation`](@ref GBGHomogeneousTurbulence.SimulationRun.Simulation) calls this for you.

# Arguments
- `scheme` — the concrete scheme dispatched on, an [`AbstractIntegrator`](@ref).
- `domain` — the [`FixedDomain`](@ref), which fixes the grid, precision, and storage
  backend of every register.
- `scalar = false` — `true` adds the nested `ScalarBuffers`, likewise sized to the
  scheme.

It builds the [`IntegratorBuffers`](@ref) the scheme needs: `stage1` and `nonlinear` for each of
the four schemes. The
evolving state holds no scheme's scratch. A particle integration scheme has no registers of its
own: it works on the positions and on the samples the observables cache keeps.
"""
function allocate_buffers end


"""
    step!(scheme, state, generator, domain, buffers, cache, dt)

Advance the velocity ``\\hat{\\boldsymbol{u}}`` and passive scalar ``\\hat\\varphi`` held in `state`
by one timestep `dt` in place. The call dispatches on the concrete `scheme` type (the schemes are
catalogued under [`AbstractIntegrator`](@ref)).

# Arguments
- `scheme` — the stateless dispatch tag naming the scheme.
- `state` — the [`ResolvedFields`](@ref GBGHomogeneousTurbulence.State.ResolvedFields) this call
  mutates: the fields in spectral representation.
- `generator` — the [`ResolvedGenerator`](@ref GBGHomogeneousTurbulence.Generator.ResolvedGenerator):
  the equations of motion, their conditions, and their assembly scratch.
- `domain` — the [`FixedDomain`](@ref).
- `buffers` — the scheme's [`IntegratorBuffers`](@ref).
- `cache` — the run's [`ObservablesCache`](@ref GBGHomogeneousTurbulence.Cache.ObservablesCache).
- `dt` — the timestep.

A scheme does only stage arithmetic: it opens the step with the generator's
[`prepare!`](@ref GBGHomogeneousTurbulence.Generator.prepare!), evaluates the right-hand sides and
exact linear factors through the generator's [`velocity_rhs!`](@ref GBGHomogeneousTurbulence.Generator.velocity_rhs!), [`scalar_rhs!`](@ref GBGHomogeneousTurbulence.Generator.scalar_rhs!) and integrating-factor
methods at each stage, and closes with the generator's
[`finalize!`](@ref GBGHomogeneousTurbulence.Generator.finalize!) — it never assembles the physics
itself.

The first stage reads the deposited velocity, vorticity, and scalar in physical representation from
`cache` — the values of the instant between iterations, deposited by the previous iteration's
[`deposit!`](@ref); nothing is recomputed on a read. The later stages write their own
physical-representation fields into that same storage, so the step allocates nothing and occupies no storage beyond its own spectral
stage registers. The cache's fields epoch — the freshness counter every new deposit is recorded
at — is advanced when the step completes.

Returns `state`.

!!! note "A step alone leaves the cache mid-iteration"
    A `step!` alone leaves the cache mid-iteration (its storage taken as scratch): the caller closes
    the iteration with `deposit!`, which refills it, at the new epoch, from the advanced
    state — a hand-run loop is `step!` then `deposit!`, and the run's [`advance!`](@ref GBGHomogeneousTurbulence.SimulationRun.advance!) does both.
"""
function step! end
# The two calls of a hand-run loop align: `step!` leads with the dispatch tag and mutates its second
# argument, while `deposit!` leads with `cache`, the object it mutates; after that first argument,
# the shared trio `state`, `domain`, `buffers` appears in the same relative order in both.


"""
    IFLowStorageRK3()

This is the integrating-factor third-order low-storage Runge–Kutta of the Williamson (1980) 2N-array family. It
is the general-purpose workhorse, third-order and stable on the imaginary axis (limit ``\\sqrt{3}``),
unlike [`IFHeun`](@ref).

The diffusive integrating factor ``\\mathcal{E}_D(\\delta t)`` over a substep interval ``\\delta t``
(``D = \\nu`` for the velocity, ``D = \\varkappa = \\nu/\\mathrm{Sc}``, the scalar diffusivity, for the scalar) takes its
parameters from the [generator](@ref GBGHomogeneousTurbulence.Generator.ResolvedGenerator), the assembled equations of motion, through
[`velocity_integrating_factor`](@ref GBGHomogeneousTurbulence.Generator.velocity_integrating_factor) /
[`scalar_integrating_factor`](@ref GBGHomogeneousTurbulence.Generator.scalar_integrating_factor) and
is applied per mode by [`GBGPeriodicFields`](https://grigorysarnitsky.github.io/GBGPeriodicFields.jl/)' fused exponential convolution,
[`exponential_convolve!`](@extref GBGPeriodicFields GBGPeriodicFields.Convolution.exponential_convolve!), never built as a field. With
``\\widehat{\\boldsymbol{N}}`` each field's right-hand side, the step carries a state ``\\hat q``
and a single accumulator ``\\boldsymbol{h}`` through three stages ``i = 1,2,3`` of a step of length ``\\Delta t``,

```math
\\begin{aligned}
\\boldsymbol{h} &\\leftarrow a_i \\boldsymbol{h} + \\Delta t \\widehat{\\boldsymbol{N}}(\\hat q), \\\\
\\hat q &\\leftarrow \\hat q + b_i \\boldsymbol{h}, \\\\
\\hat q &\\leftarrow \\mathcal{E}_D(d_i\\Delta t) \\hat q, \\\\
\\boldsymbol{h} &\\leftarrow \\mathcal{E}_D(d_i\\Delta t) \\boldsymbol{h},
\\end{aligned}
```

(the accumulator's transport by the integrating factor is skipped at the last stage, where nothing
reads it again),

with stage coefficients ``a_i = (0, -5/9, -153/128)``, ``b_i = (1/3, 15/16, 8/15)``, and node
increments ``d = (1/3, 5/12, 1/4)`` (abscissae ``c = (0, 1/3, 3/4)``). The velocity and scalar are
advanced in lockstep (the same ``a_i, b_i, d_i``), each with its own diffusivity, and any forcing's post-step
projection ([`project_forcing!`](@ref GBGHomogeneousTurbulence.Forcing.project_forcing!)) is applied after the third stage.

The cost is three nonlinear evaluations per step and — in Williamson's 2N-storage count, whose
label is unrelated to the grid's ``N`` — two [registers](@ref IntegratorBuffers) per field: the state's own array plus one accumulator
(`stage1`). The [`IntegratorBuffers`](@ref) a run allocates also holds `nonlinear`, the register the
right-hand-side assembly and its dealiasing pass write through: the 2N count measures the scheme,
not the solver it is embedded in.

# References
- Williamson, J. H. (1980). [*Low-storage Runge–Kutta schemes*](https://doi.org/10.1016/0021-9991%2880%2990033-9). *J. Comput. Phys.* 35, 48–56.
"""
struct IFLowStorageRK3 <: AbstractIntegrator end


function step!(::IFLowStorageRK3, state::ResolvedFields, generator::ResolvedGenerator,
               domain::FixedDomain, buffers::IntegratorBuffers, cache::ObservablesCache, dt::Real)
  T = field_scalar_type(state.velocity_spectral)
  a = (zero(T), T(-5 // 9), T(-153 // 128))
  b = (T(1 // 3), T(15 // 16), T(8 // 15))
  d = (T(1 // 3), T(5 // 12), T(1 // 4))
  return _low_storage_2n_step!(a, b, d, state, generator, domain, buffers, cache, dt)
end


"""
    IFLowStorageRK4()

This is the integrating-factor fourth-order low-storage Runge–Kutta of Carpenter & Kennedy (1994): five stages in the same
Williamson 2N form as [`IFLowStorageRK3`](@ref), with its two [registers](@ref IntegratorBuffers) per field and its stage
loop, and exact rational coefficients (abscissae ``c \\approx (0, 0.1497, 0.3704, 0.6223, 0.9583)``).

Use it when the run is stability-limited and the transforms dominate: its stability function is
``R(z) = \\sum_{k \\le 4} z^{k}/k! + z^{5}/200``, whose imaginary-axis stability limit is

```math
y_{\\mathrm{s}} = \\sqrt{\\tfrac{5(\\sqrt{2041} - 5)}{18}} \\approx 3.3407,
```

a factor ``1.93`` above the ``\\sqrt{3}`` of `IFLowStorageRK3`. A step of five stages costs
``5/3`` as much as one of three, so a stability-limited run advances
``1.93/(5/3) \\approx 1.16`` times the physical time per unit compute. Lagrangian tracers a run carries
keep its fourth order with `ABM(3)` and shortened first steps, as
[`ParticleTracking`](@ref GBGHomogeneousTurbulence.SimulationRun.ParticleTracking) states.

# References
- Carpenter, M. H. & Kennedy, C. A. (1994). [*Fourth-order 2N-storage Runge–Kutta schemes.*](https://ntrs.nasa.gov/citations/19940028444) NASA TM-109112. *(No DOI.)*
"""
struct IFLowStorageRK4 <: AbstractIntegrator end


function step!(::IFLowStorageRK4, state::ResolvedFields, generator::ResolvedGenerator,
               domain::FixedDomain, buffers::IntegratorBuffers, cache::ObservablesCache, dt::Real)
  T = field_scalar_type(state.velocity_spectral)
  # Carpenter & Kennedy's exact rationals; the node increments d are differences of the abscissae
  # c = (0, B₁, …), rounded to T only after the exact subtraction is set up.
  a = (zero(T), T(-567301805773 // 1357537059087), T(-2404267990393 // 2016746695238),
       T(-3550918686646 // 2091501179385), T(-1275806237668 // 842570457699))
  b = (T(1432997174477 // 9575080441755), T(5161836677717 // 13612068292357),
       T(1720146321549 // 2090206949498), T(3134564353537 // 4481467310338),
       T(2277821191437 // 14882151754819))
  c₂ = T(1432997174477 // 9575080441755)
  c₃ = T(2526269341429 // 6820363962896)
  c₄ = T(2006345519317 // 3224310063776)
  c₅ = T(2802321613138 // 2924317926251)
  d = (c₂, c₃ - c₂, c₄ - c₃, c₅ - c₄, one(T) - c₅)
  return _low_storage_2n_step!(a, b, d, state, generator, domain, buffers, cache, dt)
end


# The shared 2N (Williamson-form) loop both low-storage schemes instantiate: S stages over one
# accumulator h, kept in units of the right-hand side (Δt rides the state's update). Its transport
# over a stage is applied where the next stage reads it, so transporting and accumulating are one
# pass, h ← N̂ + aᵢ E h, written over N̂. The two registers therefore trade roles every stage: the new
# accumulator is where N̂ was assembled, and the old one, read for the last time, is the next stage's
# scratch and assembly register. The rate in E is fixed for the run, so E is the same in either stage.
function _low_storage_2n_step!(a::NTuple{S, T}, b::NTuple{S, T}, d::NTuple{S, T},
                               state::ResolvedFields, generator::ResolvedGenerator,
                               domain::FixedDomain, buffers::IntegratorBuffers,
                               cache::ObservablesCache, dt::Real) where {S, T}
  û, φ̂ = state.velocity_spectral, state.scalar_spectral
  dt_T = T(dt)
  sb = buffers.scalar                                                             # ScalarBuffers, or nothing
  has_scalar = φ̂ !== nothing
  # The accumulator of the previous stage, and the register this stage's right-hand side goes to.
  hu, nu = buffers.stage1, buffers.nonlinear
  hφ, nφ = has_scalar ? (sb.stage1, sb.nonlinear) : (nothing, nothing)

  prepare!(generator, state, domain, dt)          # per-step forcing state advance

  for i in 1:S
    if i == 1
      u = velocity_physical(cache)                     # the deposited observables, deposited by the
      ω = vorticity_physical(cache)                    # previous iteration's closing deposit (never recomputed)
      take_vorticity!(cache)                           # the assembly forms u×ω, the negated Lamb vector, in ω's register
      has_scalar && take_velocity!(cache)              # …and, with a scalar, the flux in u's register
    else
      # From stage 2 on the cache slots ARE the recovery registers: take them (their epochs go to
      # scratch, so a mid-iteration read throws) and recover the stage state into them. The spectral
      # scratch is `nu`, dead here: the accumulator before last, which the previous stage consumed.
      u, ω = take_velocity!(cache), take_vorticity!(cache)
      to_physical!(u, û, domain.transform_plans, nu)
      vorticity_physical!(ω, û, domain, nu)
    end

    # BOTH right-hand sides are evaluated at the stage state before either field is updated: the
    # PhaseShift displaced evaluations read û (and φ̂), so an assembly after the velocity update
    # would pair u at the next stage with φ at this one — breaking the alias cancellation and
    # degrading the scalar's coupling to first order (caught by the convergence-matrix test).
    velocity_rhs!(nu, generator, û, u, ω, domain)                                 # N̂_u
    if has_scalar
      if i == 1
        φ = scalar_physical(cache)                                             # the deposited scalar
      else
        φ = take_scalar!(cache)
        to_physical!(φ, φ̂, domain.transform_plans, nφ)                                    # φ at the stage state
      end
      scalar_rhs!(nφ, generator, û, φ̂, u, φ, domain;                             # N̂_φ (N̂_u already banked)
                  displaced_velocity_current = true)
    end

    # E is evaluated per mode from the factor's parameters — nothing built, stored, or swept. At the
    # first stage a₁ = 0: the right-hand side is the accumulator as it stands.
    i > 1 && _exponential_accumulate!(nu, a[i], hu, one(T), domain,               # h ← N̂_u + aᵢ E_ν h
                                      velocity_integrating_factor(generator, d[i - 1] * dt))
    _exponential_update!(û, one(T), û, b[i] * dt_T, nu, domain,                   # ûᵢ ← E_ν (ûᵢ + bᵢ Δt h)
                         velocity_integrating_factor(generator, d[i] * dt))
    hu, nu = nu, hu

    # The passive scalar rides the same stages (skipped, with its buffers unallocated, when absent).
    if has_scalar
      i > 1 && _exponential_accumulate!(nφ, a[i], hφ, one(T), domain,             # h ← N̂_φ + aᵢ E_ϰ h
                                        scalar_integrating_factor(generator, d[i - 1] * dt))
      _exponential_update!(φ̂, one(T), φ̂, b[i] * dt_T, nφ, domain,                 # φ̂ᵢ ← E_ϰ (φ̂ᵢ + bᵢ Δt h)
                           scalar_integrating_factor(generator, d[i] * dt))
      hφ, nφ = nφ, hφ
    end
  end

  finalize!(generator, state, domain)             # post-step forcing projections (e.g. VarianceRescaling)
  # Re-project the advanced STATE. Every stage's tendency is projected, but the state's own
  # divergence — injected at roundoff by the stage combinations — is damped only by exp(−νκ²Δt),
  # nearly nothing at the largest scales, and it compounds: measured in Float32 at 32³, |∇·u| grew
  # ×120 per 1500 steps, reaching 800×eps by step 2000. One in-place pointwise pass (the backend's
  # projection may alias destination and source) pins it at roundoff every step. Placed AFTER
  # finalize! so whatever a post-step forcing did to the state is covered too.
  helmholtz_projection!(û, û, domain.multipliers)
  # …and onto real-field spectra (decision 88, the twin of decision 61 for the second linear
  # constraint the discretisation does not hold by construction). The rfft layout stores both
  # members of a conjugate pair on the folded axis's zero plane. Their anti-Hermitian part is
  # invisible to the inverse real transform (so the nonlinear term neither sees nor feeds it), is
  # damped only by νκ² at κ ≈ 1, and is AMPLIFIED by every forcing proportional to the field with
  # the same coefficient as the physical modes. From the transform's round-off floor it grew at
  # ≈ 0.26 per time unit and held all of k by t ≈ 70 while the physical field died (six Float32 seeds
  # at 96³). One O(N²) pass on one or two planes per field pins it at exactly zero every step; the
  # nonlinear term is decoupled from it, so once per step suffices and a stage-wise pass buys nothing.
  reality_projection!(û)
  has_scalar && reality_projection!(φ̂)
  advance_fields_epoch!(cache)                # the step advanced the fields — the cache goes stale
  return state                                # the in-place convention: the advanced state itself
end


"""
    IFHeun()

This is the integrating-factor Heun scheme, the two-stage, second-order Runge–Kutta. With the velocity and scalar integrating
factors ``\\mathcal{E}_\\nu`` and ``\\mathcal{E}_\\varkappa`` (the generator's
[`velocity_integrating_factor`](@ref GBGHomogeneousTurbulence.Generator.velocity_integrating_factor) /
[`scalar_integrating_factor`](@ref GBGHomogeneousTurbulence.Generator.scalar_integrating_factor) at ``D = \\nu`` and
``D = \\varkappa = \\nu/\\mathrm{Sc}`` over the step
``\\Delta t``) and ``\\widehat{\\boldsymbol{N}}`` each field's right-hand side, one step of a
field ``\\hat q`` with
integrating factor ``\\mathcal{E}`` is

```math
\\begin{aligned}
\\hat q^{*} &= \\mathcal{E} (\\hat q_n + \\Delta t \\widehat{\\boldsymbol{N}}_1), \\\\
\\hat q_{n+1} &= \\mathcal{E} \\hat q_n + \\tfrac{\\Delta t}{2}(\\mathcal{E} \\widehat{\\boldsymbol{N}}_1 + \\widehat{\\boldsymbol{N}}_2),
\\end{aligned}
```

with ``\\widehat{\\boldsymbol{N}}_1`` at ``\\hat q_n`` and ``\\widehat{\\boldsymbol{N}}_2`` at the predictor
``\\hat q^{*}``; velocity and scalar use ``\\mathcal{E}_\\nu`` and ``\\mathcal{E}_\\varkappa``
respectively, then the forcings are applied. A step costs two nonlinear evaluations.

!!! note "Unstable on the imaginary axis without viscous damping"
    Every second-order two-stage explicit Runge–Kutta has stability function
    ``R(z) = 1 + z + z^{2}/2``, for which ``\\lvert R(\\mathrm{i}y)\\rvert^{2} = 1 + y^{4}/4 > 1``: the
    scheme is unstable on the imaginary axis, so it is stable only where the viscous damping of the
    integrating factor dominates. It is adequate
    for well-resolved, modest-Reynolds-number runs — prefer
    [`IFLowStorageRK3`](@ref) for high Reynolds number or marginal resolution.
"""
struct IFHeun <: AbstractIntegrator end


function step!(::IFHeun, state::ResolvedFields, generator::ResolvedGenerator,
               domain::FixedDomain, buffers::IntegratorBuffers, cache::ObservablesCache, dt::Real)
  û, φ̂ = state.velocity_spectral, state.scalar_spectral
  T = field_scalar_type(û)
  dt_T = T(dt)
  half = dt_T / 2
  # `stage1` holds the predictor state; `nonlinear` each stage's right-hand side in turn.
  s = buffers.stage1
  nl = buffers.nonlinear
  sb = buffers.scalar                                                            # ScalarBuffers, or nothing
  has_scalar = φ̂ !== nothing

  prepare!(generator, state, domain, dt)          # per-step forcing state advance

  # stage 1 — right-hand sides at the state between iterations, read from the cache (deposited by the previous
  # iteration's closing deposit; never recomputed). The assemblies consume the cache's slots as
  # registers — the negated Lamb vector u×ω forms in the vorticity's, and the scalar flux in the
  # velocity's — so those slots are taken first.
  u = velocity_physical(cache)
  ω = vorticity_physical(cache)
  take_vorticity!(cache)
  has_scalar && take_velocity!(cache)
  velocity_rhs!(nl, generator, û, u, ω, domain)                                  # N̂_u,1
  if has_scalar
    scalar_rhs!(sb.nonlinear, generator, û, φ̂, u, scalar_physical(cache), domain;  # N̂_φ,1
                displaced_velocity_current = true)
  end

  # The predictor, then the first half of the corrector straight into the state: both apply the one
  # factor E(Δt) to a combination of q̂ₙ and N̂₁, so each is one pass. Neither q̂ₙ nor N̂₁ is read
  # again — the stage-2 assembly works off the predictor — which frees N̂₁'s register for N̂₂.
  ℰ = velocity_integrating_factor(generator, dt)                                 # E_ν parameters
  _exponential_update!(s, one(T), û, dt_T, nl, domain, ℰ)                        # û* ← E_ν(ûₙ + Δt N̂_u,1)
  _exponential_update!(û, one(T), û, half, nl, domain, ℰ)                        # û ← E_ν(ûₙ + (Δt/2) N̂_u,1)
  if has_scalar
    ℰφ = scalar_integrating_factor(generator, dt)                                # E_ϰ parameters
    _exponential_update!(sb.stage1, one(T), φ̂, dt_T, sb.nonlinear, domain, ℰφ)   # φ̂* ← E_ϰ(φ̂ₙ + Δt N̂_φ,1)
    _exponential_update!(φ̂, one(T), φ̂, half, sb.nonlinear, domain, ℰφ)           # φ̂ ← E_ϰ(φ̂ₙ + (Δt/2) N̂_φ,1)
  end

  # stage 2 — right-hand sides at the predictor state. The cache slots are taken as the recovery
  # registers (epochs to scratch); `nonlinear` is spent, so it is the spectral scratch.
  u, ω = take_velocity!(cache), take_vorticity!(cache)
  to_physical!(u, s, domain.transform_plans, nl)
  vorticity_physical!(ω, s, domain, nl)
  velocity_rhs!(nl, generator, s, u, ω, domain)                                  # N̂_u,2
  if has_scalar
    φ = take_scalar!(cache)
    to_physical!(φ, sb.stage1, domain.transform_plans, sb.nonlinear)
    scalar_rhs!(sb.nonlinear, generator, s, sb.stage1, u, φ, domain; displaced_velocity_current = true)  # N̂_φ,2
  end

  # The second half of the corrector, at tₙ₊₁ already: q̂ₙ₊₁ = E(q̂ₙ + (Δt/2) N̂₁) + (Δt/2) N̂₂.
  combine!(û, one(T), û, half, nl)
  has_scalar && combine!(φ̂, one(T), φ̂, half, sb.nonlinear)

  finalize!(generator, state, domain)             # post-step forcing projections (e.g. VarianceRescaling)
  # The two exit projections of the low-storage loop, for the reasons given there: divergence-free
  # (decision 61) and real-field spectra (decision 88).
  helmholtz_projection!(û, û, domain.multipliers)
  reality_projection!(û)
  has_scalar && reality_projection!(φ̂)
  advance_fields_epoch!(cache)                # the step advanced the fields — the cache goes stale
  return state                                # the in-place convention: the advanced state itself
end


"""
    IFSSPRK3()

This is the integrating-factor strong-stability-preserving third-order Runge–Kutta of Shu & Osher (1988), the SSPRK3 tableau, in exactly the stage arrangement of
TurTLE, the reference pseudospectral solver, so a code-to-code comparison against it shares the time
discretization. Choose it for that comparison; for everything else it and [`IFLowStorageRK3`](@ref)
are interchangeable — same order, same three right-hand-side evaluations, same two
[registers](@ref IntegratorBuffers) per field, and the same linear stability (every three-stage third-order explicit Runge–Kutta has
stability function ``R(z) = 1 + z + z^2/2 + z^3/6``, imaginary-axis limit ``\\sqrt{3}``), differing
only in the nonlinear error constants.

With ``\\mathcal{E}(\\delta t)`` the diffusive integrating factor over a span ``\\delta t`` (from the generator's
[`velocity_integrating_factor`](@ref GBGHomogeneousTurbulence.Generator.velocity_integrating_factor) /
[`scalar_integrating_factor`](@ref GBGHomogeneousTurbulence.Generator.scalar_integrating_factor);
applied per mode by the fused exponential convolution, never built as a field) and
``\\widehat{\\boldsymbol{N}}`` each field's right-hand side, one step of a field ``\\hat q`` over ``\\Delta t`` is the
Shu–Osher convex-combination form, each term transported to its stage's time:

```math
\\begin{aligned}
\\hat q^{(1)} &= \\mathcal{E}(\\Delta t)\\bigl[\\hat q_n + \\Delta t \\widehat{\\boldsymbol{N}}(\\hat q_n)\\bigr], \\\\
\\hat q^{(2)} &= \\tfrac{3}{4} \\mathcal{E}(\\tfrac{\\Delta t}{2}) \\hat q_n
  + \\tfrac{1}{4} \\mathcal{E}(-\\tfrac{\\Delta t}{2})\\bigl[\\hat q^{(1)} + \\Delta t \\widehat{\\boldsymbol{N}}(\\hat q^{(1)})\\bigr], \\\\
\\hat q_{n+1} &= \\tfrac{1}{3} \\mathcal{E}(\\Delta t) \\hat q_n
  + \\tfrac{2}{3} \\mathcal{E}(\\tfrac{\\Delta t}{2})\\bigl[\\hat q^{(2)} + \\Delta t \\widehat{\\boldsymbol{N}}(\\hat q^{(2)})\\bigr],
\\end{aligned}
```

with abscissae ``c = (0, 1, \\tfrac{1}{2})``: the stages step forward to ``t_{n+1}``, back to the
midpoint, forward again. The velocity and scalar are advanced in lockstep, each with its own
diffusivity, and any forcing's post-step projection
([`project_forcing!`](@ref GBGHomogeneousTurbulence.Forcing.project_forcing!)) is applied after the third stage.

The cost is three nonlinear evaluations per step and two registers per field — the state's own array
and the stage state (`stage1`) — counted as for `IFLowStorageRK3`, whose second is its accumulator;
both also write through `nonlinear`.

!!! note "The midpoint stage transports backward"
    At wavenumber magnitude ``\\kappa``, the ``\\mathcal{E}(-\\Delta t/2)`` factor is
    ``\\mathrm{e}^{+\\nu\\kappa^{2}\\Delta t/2}`` — a growing
    exponential, exact but amplifying at large ``\\nu\\kappa^{2}\\Delta t`` before the convex
    combination cancels it. Under an advective CFL step this exponent is small and the loss is
    roundoff-level; a run driven with a hand-fixed ``\\Delta t \\gg`` the advective step would
    amplify high-wavenumber roundoff instead. `IFLowStorageRK3`'s stages only ever transport
    forward and carry no such term.

# References
- Shu, C.-W. & Osher, S. (1988). [*Efficient implementation of essentially non-oscillatory shock-capturing schemes*](https://doi.org/10.1016/0021-9991%2888%2990177-5). *J. Comput. Phys.* 77, 439–471.
"""
struct IFSSPRK3 <: AbstractIntegrator end


function step!(::IFSSPRK3, state::ResolvedFields, generator::ResolvedGenerator,
               domain::FixedDomain, buffers::IntegratorBuffers, cache::ObservablesCache, dt::Real)
  û, φ̂ = state.velocity_spectral, state.scalar_spectral
  T = field_scalar_type(û)
  dt_T = T(dt)
  # `stage1` holds the STAGE STATE q⁽¹⁾, then q⁽²⁾, where IFLowStorageRK3 accumulates; û stays at
  # t_n until stage 3 combines it.
  s = buffers.stage1
  nl = buffers.nonlinear
  sb = buffers.scalar
  has_scalar = φ̂ !== nothing

  prepare!(generator, state, domain, dt)          # per-step forcing state advance

  # ---- stage 1: N̂ at the deposited state; q⁽¹⁾ = E(Δt)(û + Δt N̂) ----
  u = velocity_physical(cache)                     # the deposited observables, deposited by the
  ω = vorticity_physical(cache)                    # previous iteration's closing deposit
  take_vorticity!(cache)                           # the assembly forms u×ω, the negated Lamb vector, in ω's register
  has_scalar && take_velocity!(cache)              # …and, with a scalar, the flux in u's register
  velocity_rhs!(nl, generator, û, u, ω, domain)
  if has_scalar
    φ = scalar_physical(cache)
    scalar_rhs!(sb.nonlinear, generator, û, φ̂, u, φ, domain; displaced_velocity_current = true)
  end
  ℰ_full = velocity_integrating_factor(generator, dt)
  _exponential_update!(s, one(T), û, dt_T, nl, domain, ℰ_full)                    # q⁽¹⁾, û untouched
  if has_scalar
    ℰφ_full = scalar_integrating_factor(generator, dt)
    _exponential_update!(sb.stage1, one(T), φ̂, dt_T, sb.nonlinear, domain, ℰφ_full)
  end

  # ---- stage 2: N̂ at q⁽¹⁾ (t_{n+1}); q⁽²⁾ = ¾ E(Δt/2) û + ¼ E(−Δt/2)(q⁽¹⁾ + Δt N̂) ----
  u, ω = take_velocity!(cache), take_vorticity!(cache)
  to_physical!(u, s, domain.transform_plans, nl)          # nl is spent — the preserving scratch
  vorticity_physical!(ω, s, domain, nl)
  velocity_rhs!(nl, generator, s, u, ω, domain)
  if has_scalar
    φ = take_scalar!(cache)
    to_physical!(φ, sb.stage1, domain.transform_plans, sb.nonlinear)
    scalar_rhs!(sb.nonlinear, generator, s, sb.stage1, u, φ, domain; displaced_velocity_current = true)
  end
  # The two terms carry DIFFERENT factors, so the combination is two passes: transport the stage
  # term back a half step in place, then accumulate the transported t_n term onto it.
  ℰ_back = velocity_integrating_factor(generator, -dt / 2)
  ℰ_half = velocity_integrating_factor(generator, dt / 2)
  _exponential_update!(s, one(T), s, dt_T, nl, domain, ℰ_back)                    # E(−Δt/2)(q⁽¹⁾+Δt N̂)
  _exponential_accumulate!(s, T(3 // 4), û, T(1 // 4), domain, ℰ_half)            # q⁽²⁾ ← ¾ E(Δt/2) û + ¼ s
  if has_scalar
    ℰφ_back = scalar_integrating_factor(generator, -dt / 2)
    ℰφ_half = scalar_integrating_factor(generator, dt / 2)
    _exponential_update!(sb.stage1, one(T), sb.stage1, dt_T, sb.nonlinear, domain, ℰφ_back)
    _exponential_accumulate!(sb.stage1, T(3 // 4), φ̂, T(1 // 4), domain, ℰφ_half)
  end

  # ---- stage 3: N̂ at q⁽²⁾ (the midpoint); û ← ⅓ E(Δt) û + ⅔ E(Δt/2)(q⁽²⁾ + Δt N̂) ----
  u, ω = take_velocity!(cache), take_vorticity!(cache)
  to_physical!(u, s, domain.transform_plans, nl)
  vorticity_physical!(ω, s, domain, nl)
  velocity_rhs!(nl, generator, s, u, ω, domain)
  if has_scalar
    φ = take_scalar!(cache)
    to_physical!(φ, sb.stage1, domain.transform_plans, sb.nonlinear)
    scalar_rhs!(sb.nonlinear, generator, s, sb.stage1, u, φ, domain; displaced_velocity_current = true)
  end
  # E(Δt) = E(Δt/2)², so the t_n term takes its first half step into nl and the second with q⁽²⁾.
  _exponential_accumulate!(nl, T(1 // 3), û, T(2 // 3) * dt_T, domain, ℰ_half)    # ⅓ E(Δt/2) û + ⅔ Δt N̂
  _exponential_update!(û, one(T), nl, T(2 // 3), s, domain, ℰ_half)               # û ← E(Δt/2)(nl + ⅔ q⁽²⁾)
  if has_scalar
    ℰφ_half = scalar_integrating_factor(generator, dt / 2)
    _exponential_accumulate!(sb.nonlinear, T(1 // 3), φ̂, T(2 // 3) * dt_T, domain, ℰφ_half)
    _exponential_update!(φ̂, one(T), sb.nonlinear, T(2 // 3), sb.stage1, domain, ℰφ_half)
  end

  finalize!(generator, state, domain)             # post-step forcing projections (e.g. VarianceRescaling)
  # The two exit projections of the low-storage loop, for the reasons given there: divergence-free
  # (decision 61) and real-field spectra (decision 88).
  helmholtz_projection!(û, û, domain.multipliers)
  reality_projection!(û)
  has_scalar && reality_projection!(φ̂)
  advance_fields_epoch!(cache)                # the step advanced the fields — the cache goes stale
  return state                                # the in-place convention: the advanced state itself
end


# The scratch of the four schemes is one shape: a stage register and the assembled right-hand side per
# field. There is no `::AbstractIntegrator` fallback, so a scheme with no method here is a hard error,
# never a guess at the registers it needs.
const _TwoRegisterScheme = Union{IFLowStorageRK3, IFLowStorageRK4, IFSSPRK3, IFHeun}

allocate_buffers(::_TwoRegisterScheme, domain::FixedDomain; scalar::Bool = false) = IntegratorBuffers(
  new_vector_field_spectral(domain),                                # stage1
  new_vector_field_spectral(domain),                                # nonlinear
  scalar ? ScalarBuffers(new_scalar_field_spectral(domain), new_scalar_field_spectral(domain)) : nothing,
)


"""
    deposit!(cache, state, domain, buffers)
    deposit!(cache, tracers, t; traversal = nothing)

Close an advance of the fields or of the tracers by depositing the observables it has
just made measurable: compute them from the arguments, write each into its slot of `cache` (an
[`ObservablesCache`](@ref GBGHomogeneousTurbulence.Cache.ObservablesCache), whose slots store one
observable each), and record it at the current epoch (the cache's freshness counter). One generic
serves both because each advance is followed by its own deposit, so an iteration closes as `step!` then `deposit!`, then
[`advect!`](@ref GBGHomogeneousTurbulence.ParticlePropagator.advect!) then `deposit!` again.

# Arguments
- `cache` — every form's destination: the cache whose slots receive the deposits.
- `state` — field form: the [`ResolvedFields`](@ref GBGHomogeneousTurbulence.State.ResolvedFields)
  the step has just produced.
- `domain` — field form: the [`FixedDomain`](@ref) whose plans transform the fields to physical representation.
- `buffers` — field form: the scheme's [`IntegratorBuffers`](@ref), one spectral stage register of
  which — dead at the iteration's end — is the recovery scratch.
- `tracers` — particle form: the [`Tracers`](@ref GBGHomogeneousTurbulence.Particles.Tracers) whose
  current positions are sampled, with the set's own interpolation scheme.
- `t` — particle form: the simulation time the new sample belongs to, later than the previous
  sample's.
- `traversal = nothing` — particle form: a
  [`ParticleTraversal`](@ref GBGHomogeneousTurbulence.Particles.ParticleTraversal)
  for interpolating the field at the particle positions, or `nothing` for the tracers' own order; the values are identical either
  way.

The field form deposits the field-derived slots — the velocity, vorticity and, when the run
carries one, scalar recoveries in physical representation, then the maximum-speed reduction over
the just-deposited velocity — from the state the step has just produced. Every recovery
is work the next iteration's first stage would have done anyway, so closing the iteration costs no
extra transforms — one extra pass only, the maximum-speed reduction, which runs every iteration
even under a hand-fixed ``\\Delta t`` that never reads it.

The particle form adds one sample to the
[trail](@ref GBGHomogeneousTurbulence.Cache.velocity_at_particles_trail) of the velocity at the
particles, its last few time-labelled samples: it interpolates
the cache's own velocity at the tracer
set's current positions and labels the sample with `t`. It therefore runs after the tracer
advance, which itself consumed the field form's deposit, and it refuses, with an `ErrorException`, a
field and positions that belong to different times — the fields having taken a step the tracers
have not — and a second sample at the same positions. The first sample of a trail is exempt, so
the fields may be stepped alone before tracking starts. A time `t` that is not finite, or not later
than the previous sample's, is an `ArgumentError`, as is a cache built without tracers.

The deposited values serve twice: they are
the Lagrangian velocity a caller accumulates, and what the next `advect!`
integrates over — ``M \\times 3`` values for ``M`` tracers, where keeping the endpoint field would cost
``N^{3} \\times 3`` on a grid of ``N`` points per axis.

Every iteration ends with these deposits: the run's
[`advance!`](@ref GBGHomogeneousTurbulence.SimulationRun.advance!) performs them for you, and the
[`Simulation`](@ref GBGHomogeneousTurbulence.SimulationRun.Simulation) constructor makes the first
deposits so the first iteration finds the initial state's observables.

Returns `cache`.
"""
function deposit!(cache::ObservablesCache, state::ResolvedFields, domain::FixedDomain,
                  buffers::IntegratorBuffers)
  # A scalar-carrying state paired with a scalar-less cache used to deposit the velocity and the
  # vorticity and simply SKIP the scalar — leaving no slot to read, no error, and a run whose scalar
  # is never observed. The pairing is a construction mistake, so it is named here rather than
  # discovered later as a missing-slot throw from an accessor.
  # Only this direction is checked. The reverse — a cache slot no state fills — is already caught
  # when the iteration closes, as an undeposited slot; this one is the silent one, because a skipped
  # deposit leaves nothing behind to notice.
  state.scalar_spectral === nothing || cache.scalar_physical !== nothing ||
    throw(ArgumentError("this state carries a passive scalar but the cache has no scalar slot to " *
                        "receive it, so the scalar would be evolved and never observed. Build the " *
                        "cache with `scalar = true`."))
  # …and the same mispairing on the buffers leg: `allocate_buffers` defaults to `scalar = false`,
  # so the hand-assembled route reaches the scalar recovery with no scalar scratch and used to die
  # as a MethodError inside a private helper, naming nothing the caller typed.
  state.scalar_spectral === nothing || cache.scalar_physical === nothing || buffers.scalar !== nothing ||
    throw(ArgumentError("this state and cache carry a passive scalar but the `IntegratorBuffers` " *
                        "were built without one, so the scalar cannot be recovered for the " *
                        "deposit. Build the buffers with `allocate_buffers(scheme, domain; " *
                        "scalar = true)`."))
  u = take_velocity!(cache)
  to_physical!(u, state.velocity_spectral, domain.transform_plans, buffers.nonlinear)   # spent: every step has consumed it
  deposit_velocity!(cache)
  ω = take_vorticity!(cache)
  vorticity_physical!(ω, state.velocity_spectral, domain, buffers.nonlinear)
  deposit_vorticity!(cache)
  if state.scalar_spectral !== nothing && cache.scalar_physical !== nothing
    φ = take_scalar!(cache)
    to_physical!(φ, state.scalar_spectral, domain.transform_plans, buffers.scalar.nonlinear)
    deposit_scalar!(cache)
  end
  deposit_max_speed!(cache, max_speed(u))
  return cache
end


"""
    recommended_cfl(scheme, domain)

The function returns a conservative advective-CFL (Courant–Friedrichs–Lewy) ceiling ``C_{\\mathrm{CFL}}`` for the scheme
`scheme` on the [`FixedDomain`](@ref) `domain`, for a timestep
``\\Delta t = C_{\\mathrm{CFL}} \\Delta x / \\max_{\\boldsymbol{x}}\\lvert\\boldsymbol{u}\\rvert``,
with ``\\Delta x = L/N`` the grid spacing, ``L`` the domain side and ``N`` the grid points per
axis.

The advective eigenvalues of the dealiased system are imaginary, of magnitude up to
``\\kappa_{\\max}^{\\mathrm{ret}}\\sup\\lvert\\boldsymbol{u}\\rvert``, with ``\\kappa_{\\max}^{\\mathrm{ret}}`` the highest
wavenumber the dealiasing keeps — a rate. Stability needs that rate times the
step, which once ``\\Delta t`` is substituted is ``C_{\\mathrm{CFL}} \\kappa_{\\max}^{\\mathrm{ret}}\\Delta x``, to
stay inside the scheme's imaginary-axis stability limit ``y_{\\mathrm{s}}``, a pure number.

Two loosenesses sit in that estimate and they pull in opposite directions. The speed in the
denominator is [`max_speed`](@ref GBGHomogeneousTurbulence.Observables.max_speed), a maximum over grid
points, so the continuum supremum between them can be larger — making the computed step too long.
Against it, the eigenvalue bound over-estimates the true spectral radius, since not every mode
carries the peak speed — making the ceiling too small. They are independent, so the second is not
guaranteed to cover the first, which is why the base ceiling carries a margin.

That base is calibrated for the ``2/3`` rule, where ``\\kappa_{\\max}^{\\mathrm{ret}}\\Delta x = 2\\pi/3 \\approx 2.09``.
For [`IFLowStorageRK3`](@ref) the limit ``y_{\\mathrm{s}} = \\sqrt{3}`` gives
``C_{\\mathrm{CFL}} \\lesssim 0.83``, taken conservatively as ``0.5``; [`IFSSPRK3`](@ref) shares
that ``0.5`` exactly, every three-stage third-order explicit scheme having the same stability
function; [`IFLowStorageRK4`](@ref) scales it by the ratio of imaginary-axis extents,
``y_{\\mathrm{s}} \\approx 3.34`` against ``\\sqrt{3}``, rounded down to ``0.96``.
[`IFHeun`](@ref) is imaginary-axis unstable (``y_{\\mathrm{s}} = 0``, relying on viscous
damping), which makes the formula degenerate: its ``0.25`` is an empirical margin rather than a
computed limit.

The base is then scaled by the domain's dealiasing: a strategy that keeps modes to a higher
``\\kappa_{\\max}^{\\mathrm{ret}}`` (e.g. [`HouLi`](@ref GBGHomogeneousTurbulence.SimulationDomain.HouLi), out to the
Nyquist wavenumber) takes a proportionally smaller step,
``C_{\\mathrm{CFL}} \\propto 1/\\kappa_{\\max}^{\\mathrm{ret}}``. That scaling applies to every scheme's base,
`IFHeun`'s empirical one included: for a computed base it is the geometry of the retained band; for
the empirical base it is an extrapolation in the same proportion, not a derived limit — and the
scaled value is only as trustworthy as its base. This is the value [`Simulation`](@ref GBGHomogeneousTurbulence.SimulationRun.Simulation) uses;
override `cfl` for a specific run.

!!! warning "The IFHeun margin does not know the viscosity"
    `IFHeun`'s margin is the one value that depends on a quantity this function cannot see.
    The same `0.25` is returned at every Reynolds number while the viscous damping it rests on
    weakens as ``\\nu`` falls. The practical course at high Reynolds number is to prefer
    `IFLowStorageRK3`, whose ceiling has no such dependence, or to pass an explicit `cfl` and
    verify stability directly: the run's energy must stay bounded over a trial stretch.
"""
function recommended_cfl end
# It takes no viscosity, and there is no guard on IFHeun at high Reynolds number: a CFL ceiling is a
# property of the scheme and the grid, and a guard would give it a physics argument.

# The base (2/3-calibrated) advective-CFL ceiling per scheme — internal; the public `recommended_cfl`
# corrects it for the domain's dealiasing band.
#
# NO `::AbstractIntegrator` FALLBACK, matching `allocate_buffers` on the same supertype: a scheme
# that has not declared its stability limit gets a hard error, not a number. The fallback that stood
# here returned 0.3, which is not a conservative choice — it sits ABOVE `IFHeun`'s 0.25 — so a new
# scheme with a tighter limit would have been handed too large a timestep silently, and 0.3 appeared
# in no docstring or doc page a reader could check it against. A stability limit is a property of the
# scheme, so the scheme states it or the run refuses to guess.
_base_cfl(::IFHeun) = 0.25
_base_cfl(::IFLowStorageRK3) = 0.5
# Same 0.5 as IFLowStorageRK3, and not by coincidence: every three-stage third-order explicit RK has
# the SAME stability function R(z) = 1 + z + z²/2 + z³/6, so the imaginary-axis limit √3 is shared
# and the advective ceiling with it.
_base_cfl(::IFSSPRK3) = 0.5
# Scaled from RK3's 0.5 by the imaginary-axis extents: 0.5 · y_s(CK)/√3 = 0.5 · 3.3407/1.7321,
# rounded DOWN — the ceiling stays conservative the same way the others are.
_base_cfl(::IFLowStorageRK4) = 0.96

# Scale the base ceiling by the active dealiasing: factor = (2/3)/f, f the retained Nyquist fraction
# (2/3 for TwoThirds ⇒ unchanged, 1 for HouLi ⇒ ×2/3, since it keeps modes to Nyquist, and 2√2/3 for
# PhaseShift ⇒ ×1/√2).
recommended_cfl(scheme::AbstractIntegrator, domain::FixedDomain) =
  _base_cfl(scheme) * (2 // 3) / _retained_nyquist_fraction(domain.dealiasing)


# ————————————————————————————————————————————————————————————————————————————————————————————————
# Display (the convention is stated once, at `SimulationDomain`'s display section). A register set
# is its leading register through the field library's `show` (grid, element type, storage) and the
# scalar set riding along, through its own display, or `no scalar` — the closing deposit refuses a
# scalar state whose buffers carry none.

Base.show(io::IO, buffers::ScalarBuffers) = print(io, "ScalarBuffers(", buffers.stage1, ")")

function Base.show(io::IO, buffers::IntegratorBuffers)
  print(io, "IntegratorBuffers(", buffers.stage1)
  isnothing(buffers.scalar) ? print(io, ", no scalar") : print(io, ", scalar ", buffers.scalar)
  print(io, ")")
end


end # module Propagator
