# Audit op model — the step as a straight-line program, the single source of truth two audits project
# (ARCHITECTURE decisions 33 and 34):
#
#   * test/memory_audit.jl  — the REGISTER projection: the fewest registers per shape class in which
#     the operations can run, in any order their data dependencies allow.
#   * test/compute_audit.jl — the COST projection: the per-step transform counts and memory-pass
#     counts (the frozen compute ledger, its minimality bounds, and the fusion gap register).
#   * test/optimality_audit.jl — the FLOOR projection (decision 35): the synchronization ledger and
#     the floors, which need the same cost model the compute audit projects.
#
# Three things beyond the op lists live here because more than one audit needs them: the class
# decomposition with its reflective counter (immediately below — it is the operational definition of
# CLASSES, and all three audits measure residency through it), the gap register every audit claims
# its gaps from (`Holder`, before the cost model), and the cost model at the foot of the file
# (OP_COST and the transform / pass / fusion-bound projections, shared by the latter two).
#
# Every op is transcribed from the step! bodies and the generator protocol (src/Propagator.jl,
# src/Generator.jl, the recovery calls — PF's preserving to_physical! arity and
# Observables.vorticity_physical! — and the forcing calls of src/Forcing.jl) — re-derive on any change
# there; a frozen table failing is the reminder. Ops act on SYMBOLIC values (VALUE_CLASS types them);
# an op's NAME keys its cost entry (compute_audit.jl's OP_COST), so a renamed or added op must get a
# cost entry in the same commit.
#
# All three audits share the file by `include` into their own wrapper modules, so each stays
# runnable on its own (`julia --project=. test/<audit>.jl`).

using Random     # the reflective counter below skips a random stream's O(1) internal state
using GBGCodingTools.TestHarness: field_threshold

const CLASSES = (:spectral_vector, :physical_vector, :spectral_scalar, :physical_scalar, :real_spectral_scalar)

const ZERO = NamedTuple{CLASSES}((0, 0, 0, 0, 0))
_add(a, b) = NamedTuple{CLASSES}(Tuple(getproperty(a, c) + getproperty(b, c) for c in CLASSES))


# ---------------------------------------------------------------- the class decomposition, applied

# Which class an array belongs to, and the reflective walk that counts a value's field-scale storage
# by class. This is the operational definition of CLASSES above — the residency measurements of both
# the working-set ledger and the frame ledger (memory_audit.jl) and the frame floor
# (optimality_audit.jl) run through it — so it lives beside the class list rather than in one audit.
shape_class(a::AbstractArray, N) =
  eltype(a) <: Complex ? (ndims(a) == 4 ? :spectral_vector : :spectral_scalar) :
                         (ndims(a) == 4 ? :physical_vector :
                          (size(a, 1) == N ? :physical_scalar : :real_spectral_scalar))

# Is this array one of the run's own field-scale arrays? The test is the EXACT shape a field on this
# grid takes, not a threshold: a forcing may hold fields of its own on a coarser grid over the same box
# (`StochasticOU`'s companion, decision 90), whose size is set by its band rather than by N, and a
# threshold read those as residency at the tiny N these audits run at while ignoring them at any real
# one. They are priced as what they are — constant in N — beside the ledger instead.
_is_field_scale(a, N) = length(a) in (N^3, 3 * N^3, N^2 * (N ÷ 2 + 1), 3 * N^2 * (N ÷ 2 + 1))

# The identity of an array's STORAGE, not of the array object: a reshape or a view of a whole array
# is a new object over the same memory, so keying on `objectid` counted one buffer twice. The data
# identifiers name the memory and the pointer names where in it the array starts, so disjoint slices
# of one buffer stay distinct. Hashed, so the walk's `seen` set keeps one element type.
_storage_key(a::AbstractArray) = hash((Base.dataids(a), UInt(pointer(a))))

# Recursively collect every distinct field-sized array reachable from `x`, each counted once by its
# storage — aliasing IS a legitimate footprint optimization. A random stream's internal state is
# O(1) constant memory, not field-scale working memory — skipped, so the audit's tiny N does not
# misread it as a buffer.
#
# What the walk reaches, and why each case is here (the blind spots of the first walk, each pinned
# by a fixture in memory_audit.jl): a struct's fields; a closure's captures, which are its fields —
# a reassigned capture sits in a `Core.Box`, itself a struct; and the elements of an array whose
# element type is not a number, which is how a `Vector` of structs and a `Dict`'s values hold their
# arrays. An array of numbers is a leaf, so a device array is never indexed element by element.
# `keep` decides what counts as storage worth collecting; the default is the run's own field shapes.
# The particle ledgers pass their own, since an (M, 3) array is storage of a different kind.
function collect_field_arrays!(acc, x, seen, N; keep = a -> _is_field_scale(a, N))
  x === nothing && return acc
  x isa Random.AbstractRNG && return acc
  (x isa Type || x isa Module) && return acc
  if x isa AbstractArray
    if eltype(x) <: Number
      key = _storage_key(x)
      if keep(x) && !(key in seen)
        push!(seen, key)
        push!(acc, x)
      end
    else
      objectid(x) in seen && return acc
      push!(seen, objectid(x))
      for i in eachindex(x)
        isassigned(x, i) && collect_field_arrays!(acc, x[i], seen, N; keep)
      end
    end
  elseif isstructtype(typeof(x))
    objectid(x) in seen && return acc
    push!(seen, objectid(x))
    for name in fieldnames(typeof(x))
      isdefined(x, name) && collect_field_arrays!(acc, getfield(x, name), seen, N; keep)
    end
  end
  return acc
end

_counts(owners, N) = begin
  acc = AbstractArray[]
  seen = Set{UInt}()
  for owner in owners
    collect_field_arrays!(acc, owner, seen, N)
  end
  counts = Dict(class => 0 for class in CLASSES)
  for a in acc
    counts[shape_class(a, N)] += 1
  end
  NamedTuple{CLASSES}(Tuple(counts[class] for class in CLASSES))
end


# One primitive field operation of a step: what it reads, what it writes.
struct Op
  name::String
  reads::Vector{Symbol}
  writes::Vector{Symbol}
end

const VALUE_CLASS = Dict(
  :û => :spectral_vector, :ps => :spectral_vector,
  :hu => :spectral_vector, :nl => :spectral_vector,
  :s => :spectral_vector, :sb_s => :spectral_scalar,
  :chart_u => :physical_vector, :chart_ω => :physical_vector,
  :ushift => :physical_vector, :ωshift => :physical_vector,
  :φ̂ => :spectral_scalar,
  :sb_nl => :spectral_scalar, :sb_h => :spectral_scalar, :sshift => :spectral_scalar,
  :chart_φ => :physical_scalar, :pshift => :physical_scalar,
)
# Values live at the ENDS of the op list — because the DYNAMICS of the iteration says so: the state
# persists between steps, and the cache slots hold the deposited observables the NEXT iteration's first
# stage reads, so their closing deposits survive the list's end just as their previous deposits
# precede its start. That is all the set states. Between its ends a value of this set is live only
# where the op list needs it, like any other: the charts are stage registers there (decision 40), and
# a chart spent by the first stage's cross product holds nothing until the next recovery refills it.
#
# (History: decision 37 split a CHART_CONTRACT_LIVE choice out of this set — the charts then survived
# the step UNTOUCHED beside separate substage registers, an assumption that had turned the bound into
# a tautology. The slot=register merge (decision 40) dissolved the choice, but the extension stayed
# applied across the WHOLE list, the same assumption in a smaller form: the bound then counted a spent
# chart beside PhaseShift's displaced registers, and every scratch register from its first use to its
# last through the spans it held nothing, so it rose to what the code stores and hid the gaps the
# register now claims (2026-10-19).)
const DYNAMICS_LIVE = Set([:û, :φ̂, :chart_u, :chart_ω, :chart_φ])

# The traffic model asks the same question of the same set: a value written and still needed after a
# segment must reach memory.
const CONTRACT_LIVE = DYNAMICS_LIVE

# Whether the value `v` holds after op `j` is still needed: its next access is a read, or there is
# none and the value lives past the list's end. A value overwritten before it is read is dead, however
# often the array is read again later.
function _needed_after(ops, v, j)
  for k in (j + 1):length(ops)
    v in ops[k].reads && return true
    v in ops[k].writes && return false
  end
  return v in DYNAMICS_LIVE
end


# The closing deposit (deposit! in src/Propagator.jl): the iteration closes by recovering its
# observables into the cache slots — the next iteration's first-stage recoveries moved to the iteration's end —
# and reducing the maximum speed from the just-deposited velocity (the number the next timestep
# choice reads; the once-per-iteration host readback). The spectral working space is `nl` (`sb_nl` for
# the scalar's copy), dead once the step closes.
function _closing_deposit(scalar; scratch, sscratch)
  ops = [
    Op("copy û",           [:û],       [scratch]),
    Op("u chart recovery", [scratch],  [:chart_u]),
    Op("curl û",           [:û],       [scratch]),
    Op("ω chart recovery", [scratch],  [:chart_ω]),
  ]
  scalar && append!(ops, [
    Op("copy φ̂",          [:φ̂],      [sscratch]),
    Op("φ chart recovery", [sscratch], [:chart_φ]),
  ])
  push!(ops, Op("max speed", [:chart_u], Symbol[]))
  return ops
end


# The right-hand side at a stage (rhs! in src/Generator.jl), reading the physical u, ω and φ and
# writing the two assembled terms into `out` and `sout`. Each product forms IN PLACE over an operand's
# register (decision 41 — the alias-safe cross and multiply), so the evaluation consumes ω, and u with
# a scalar, and owns no physical product array. The primary evaluation owns no spectral one either: the
# flux passes through `out` on its way to `sout`, and the velocity's product follows and is projected
# there in place (decisions 132 and 133). A mask strategy (TwoThirds / HouLi) stops at that;
# PhaseShift also reads the stage's SPECTRAL fields `uspec` and `φspec` for the half-cell-displaced
# evaluation, whose vector work in spectral representation all runs through one scratch field, and
# averages the two grids and truncates spherically inside the displaced terms' own passes
# (decision 128). `source` appends the additive forcing's per-stage write (the OU's
# add_forcing_source!, a band-sized write into the assembled term); `stage_source` the source of a
# forcing that measures the stage field and adds a multiple of its band (ConstantPower,
# VarianceController), which keeps `uspec` and `φspec` needed to the evaluation's end.
function _rhs_assembly(uspec, φspec, out, sout; scalar = false, source = false, stage_source = false, phase_shift = false)
  ops = [Op("cross u×ω", [:chart_u, :chart_ω], [:chart_ω])]
  scalar && append!(ops, [
    Op("flux uφ",          [:chart_u, :chart_φ], [:chart_u]),
    Op("flux→spectral",    [:chart_u],     [out]),
    Op("divergence",       [out],          [sout]),
  ])
  append!(ops, [
    Op("flux→spectral",    [:chart_ω],     [out]),
    Op("Leray projection", [out],          [out]),
  ])
  if phase_shift
    append!(ops, [
      Op("shift û",               [uspec],            [:ps]),
      Op("shifted u recovery",    [:ps],              [:ushift]),
      Op("curl û",                [uspec],            [:ps]),
      Op("shift ω̂",               [:ps],              [:ps]),
      Op("shifted ω recovery",    [:ps],              [:ωshift]),
      Op("cross u×ω",             [:ushift, :ωshift], [:ωshift]),
    ])
    scalar && append!(ops, [
      Op("shift φ̂",               [φspec],            [:sshift]),
      Op("shifted φ recovery",    [:sshift],          [:pshift]),
      Op("flux uφ",               [:ushift, :pshift], [:ushift]),
      Op("flux→spectral",         [:ushift],          [:ps]),
      Op("averaging divergence",  [sout, :ps],        [sout]),
    ])
    append!(ops, [
      Op("flux→spectral",         [:ωshift],          [:ps]),
      Op("averaging projection",  [out, :ps],         [out]),
    ])
  end
  # No separate dealias op: a mask strategy folds the kernel into the last pass of each term, and
  # PhaseShift's truncation rides the primary terms and the composed shift-back kernel
  # (decision 39) — the kernels are compressed symbols, no field-scale configuration read either way.
  source && push!(ops, Op("add OU source", [out], [out]))
  stage_source && push!(ops, Op("add stage-field source", [out, uspec], [out]))
  stage_source && scalar && push!(ops, Op("add stage-field source", [sout, φspec], [sout]))
  return ops
end


# The substage recoveries (PF's preserving to_physical! arity / Observables.vorticity_physical!) from the
# spectral stage state `src` — û itself for the in-place IFLowStorageRK3 stages, the spectral
# predictor for IFHeun's stage 2 — into the cache slots taken as the stage registers, through the
# scheme's dead spectral register `scratch`. The plain recovery
# copies first (the in-place inverse transform consumes its spectral source); the curl fuses that
# copy into its derivative multiply. With a scalar, its spectral stage state `ssrc` follows through its
# own dead register `sscratch`.
function _recoveries(src, ssrc; scratch, sscratch, scalar)
  ops = [
    Op("copy û",       [src],      [scratch]),
    Op("u recovery",   [scratch],  [:chart_u]),
    Op("curl û",       [src],      [scratch]),
    Op("ω recovery",   [scratch],  [:chart_ω]),
  ]
  scalar && append!(ops, [
    Op("copy φ̂",       [ssrc],     [sscratch]),
    Op("φ recovery",   [sscratch], [:chart_φ]),
  ])
  return ops
end


# The low-storage stage update, faithful to step!: the accumulator is written over the right-hand side
# `rhs`, h ← N̂ + a E h_old, in one pass that also carries the old one's transport, and the state then
# takes its fused update from it. At the first stage a₁ = 0 and the right-hand side is the accumulator,
# so nothing is moved. The two registers trade roles every stage, which the callers follow.
# E is evaluated per mode from the O(N) wavenumber arrays (plus, when a linear forcing is present, a
# radial symbol), so no factor is built, stored, or read (decision 39).
function _velocity_update(rhs, old; first = false)
  ops = first ? Op[] : [Op("accumulate hu", [rhs, old], [rhs])]
  return push!(ops, Op("û ← E(û+B·hu)", [:û, rhs], [:û]))
end
function _scalar_update(rhs, old; first = false)
  ops = first ? Op[] : [Op("accumulate hφ", [rhs, old], [rhs])]
  return push!(ops, Op("φ̂ ← E(φ̂+B·hφ)", [:φ̂, rhs], [:φ̂]))
end

# The OU forcing has NO field-scale prepare phase (decision 90): its process lives on the band's M
# conjugate mode pairs, is advanced on the host, and is uploaded as an (M, NC) array once per step, so
# nothing it does before the stages touches a field. What remains is the per-stage additive write
# (`source` in the assembly above). The dense form it replaced drew, transformed, band-limited,
# projected and normalized a field of noise every step: three transforms, eight slot-shaped passes and
# one physical write per step, with a spectral and a physical noise vector resident.


# IFLowStorageRK3 as one ITERATION: stage 1 reads the deposited observables the previous closing deposit
# deposited (the charts are live-in), stages 2–3 take the chart slots and recover the stage states
# into them, and the closing deposit closes the iteration (`closing = true`; off for a bare-`step!`
# analysis). `phase_shift` switches the assemblies to the displaced-evaluation form; `ou` adds the
# forcing's prepare phase and per-stage source.
rk3_ops(scalar::Bool; kw...) = _low_storage_ops(3, scalar; kw...)

# IFLowStorageRK4 (decision 85): the SAME 2N iteration as IFLowStorageRK3 — the shared
# `_low_storage_2n_step!` loop in `step!` — carried to five stages with Carpenter–Kennedy's
# coefficients. Two more stage bodies, nothing else.
rk4_ops(scalar::Bool; kw...) = _low_storage_ops(5, scalar; kw...)

function _low_storage_ops(stages, scalar::Bool; ou::Bool = false, stage_source::Bool = false,
                          phase_shift::Bool = false, closing::Bool = true)
  ops = Op[]
  nl, hu, sb_nl, sb_h = :nl, :hu, :sb_nl, :sb_h
  for i in 1:stages
    first = i == 1
    first || append!(ops, _recoveries(:û, :φ̂; scratch = nl, sscratch = sb_nl, scalar))
    append!(ops, _rhs_assembly(:û, :φ̂, nl, sb_nl; scalar, source = ou, stage_source, phase_shift))
    append!(ops, _velocity_update(nl, hu; first))
    scalar && append!(ops, _scalar_update(sb_nl, sb_h; first))
    nl, hu, sb_nl, sb_h = hu, nl, sb_h, sb_nl
  end
  push!(ops, Op("finalize", [:û], [:û]))
  # The advanced state's re-projection (decision 61): one in-place pointwise pass pinning the
  # state's divergence at roundoff — the stage tendencies are projected, the state was not, and its
  # residue compounds in Float32 (measured ×120 per 1500 steps before the pin).
  push!(ops, Op("state re-projection", [:û], [:û]))
  push!(ops, Op("reality projection", [:û], [:û]))
  scalar && push!(ops, Op("scalar reality projection", [:φ̂], [:φ̂]))
  closing && append!(ops, _closing_deposit(scalar; scratch = :nl, sscratch = :sb_nl))
  return ops
end


# IFSSPRK3 (Shu–Osher, TurTLE's arrangement) as one iteration: the state û holds t_n until the
# final combination, the stage register `s` carries q⁽¹⁾ then q⁽²⁾, and `nl` doubles as the
# right-hand-side register and (spent) recovery scratch — the same two registers as IFLowStorageRK3,
# with the accumulator's role played by the state itself. The combinations of stages 2 and 3 hold terms
# under DIFFERENT integrating factors, so each is two passes, as RK3's stages 2 and 3 are: 5 per
# field and step for both schemes.
function ssprk3_ops(scalar::Bool; stage_source::Bool = false, phase_shift::Bool = false, closing::Bool = true)
  ops = Op[]
  # stage 1 — RHS at the deposited state; q⁽¹⁾ into `s`, û untouched
  append!(ops, _rhs_assembly(:û, :φ̂, :nl, :sb_nl; scalar, stage_source, phase_shift))
  push!(ops, Op("s ← E(û+Δt·N̂)", [:û, :nl], [:s]))
  scalar && push!(ops, Op("sφ ← E(φ̂+Δt·N̂)", [:φ̂, :sb_nl], [:sb_s]))
  for i in 2:3
    append!(ops, _recoveries(:s, :sb_s; scratch = :nl, sscratch = :sb_nl, scalar))
    append!(ops, _rhs_assembly(:s, :sb_s, :nl, :sb_nl; scalar, stage_source, phase_shift))
    if i == 2   # q⁽²⁾ = ¾ E(Δt/2) û + ¼ E(−Δt/2)(q⁽¹⁾ + Δt N̂)
      push!(ops, Op("s ← E⁻(s+Δt·N̂)", [:s, :nl], [:s]))
      push!(ops, Op("s ← ¾E·û+¼s", [:û, :s], [:s]))
      scalar && append!(ops, [
        Op("sφ ← E⁻(sφ+Δt·N̂)", [:sb_s, :sb_nl], [:sb_s]),
        Op("sφ ← ¾E·φ̂+¼sφ", [:φ̂, :sb_s], [:sb_s]),
      ])
    else        # û ← E(Δt/2)[⅓ E(Δt/2) û + ⅔ Δt N̂ + ⅔ q⁽²⁾]
      push!(ops, Op("nl ← ⅓E·û+⅔Δt·nl", [:û, :nl], [:nl]))
      push!(ops, Op("û ← E(nl+⅔s)", [:nl, :s], [:û]))
      scalar && append!(ops, [
        Op("sb_nl ← ⅓E·φ̂+⅔Δt·sb_nl", [:φ̂, :sb_nl], [:sb_nl]),
        Op("φ̂ ← E(sb_nl+⅔sφ)", [:sb_nl, :sb_s], [:φ̂]),
      ])
    end
  end
  push!(ops, Op("finalize", [:û], [:û]))
  # The advanced state's re-projection (decision 61), identical to the other schemes.
  push!(ops, Op("state re-projection", [:û], [:û]))
  push!(ops, Op("reality projection", [:û], [:û]))
  scalar && push!(ops, Op("scalar reality projection", [:φ̂], [:φ̂]))
  closing && append!(ops, _closing_deposit(scalar; scratch = :nl, sscratch = :sb_nl))
  return ops
end


# IFHeun (Heun) as one iteration: stage 1 through the deposited observables, the predictor into the
# stage register `s` and the corrector's first half straight into the state, which spends `nl` for the
# stage-2 assembly at the predictor state (recovered into the taken chart slots), the corrector's
# second half, then the closing deposit.
function rk2_ops(scalar::Bool; stage_source::Bool = false, phase_shift::Bool = false, closing::Bool = true)
  ops = Op[]
  append!(ops, _rhs_assembly(:û, :φ̂, :nl, :sb_nl; scalar, stage_source, phase_shift))          # N̂₁
  append!(ops, [
    Op("s ← E(û+Δt·N̂)",  [:û, :nl], [:s]),
    Op("û ← E(û+½Δt·N̂)", [:û, :nl], [:û]),
  ])
  scalar && append!(ops, [
    Op("sφ ← E(φ̂+Δt·N̂)", [:φ̂, :sb_nl], [:sb_s]),
    Op("φ̂ ← E(φ̂+½Δt·N̂)", [:φ̂, :sb_nl], [:φ̂]),
  ])
  append!(ops, _recoveries(:s, :sb_s; scratch = :nl, sscratch = :sb_nl, scalar))
  append!(ops, _rhs_assembly(:s, :sb_s, :nl, :sb_nl; scalar, stage_source, phase_shift))       # N̂₂
  push!(ops, Op("û ← û+½Δt·N̂", [:û, :nl], [:û]))
  scalar && push!(ops, Op("φ̂ ← φ̂+½Δt·N̂", [:φ̂, :sb_nl], [:φ̂]))
  push!(ops, Op("finalize", [:û], [:û]))
  # The advanced state's re-projection (decision 61): one in-place pointwise pass pinning the
  # state's divergence at roundoff — the stage tendencies are projected, the state was not, and its
  # residue compounds in Float32 (measured ×120 per 1500 steps before the pin).
  push!(ops, Op("state re-projection", [:û], [:û]))
  push!(ops, Op("reality projection", [:û], [:û]))
  scalar && push!(ops, Op("scalar reality projection", [:φ̂], [:φ̂]))
  closing && append!(ops, _closing_deposit(scalar; scratch = :nl, sscratch = :sb_nl))
  return ops
end


# The register floor: the fewest arrays of each shape class in which the step's operations can run, in
# ANY order their data dependencies allow, whatever order step! runs them in and whatever arrays it
# keeps. Two assumptions of the code used to enter the bound this replaces (decision 134), and neither
# does now:
#
#   the arrays — every write makes a new value, whatever symbol the op list gives it, and a value holds
#     a register from the op that writes it to the last op that reads it. An op may write over an input
#     it is the last to read, if both are of one class: every such op here is a pointwise or per-mode
#     kernel, which reads all it needs at a point before it writes there. A transform or a divergence
#     changes the class, so its input and its output hold a register each.
#   the order — an op may run as soon as the values it reads exist.
#
# What the floor still takes from the code is the set of operations. Another algorithm, or an
# operation PF does not have, can lie below it. It also covers one iteration: the values of
# DYNAMICS_LIVE are held at both ends, and no op moves across them.

# The op list in values instead of symbols: which values each op reads and writes, and for every value
# its class, the op that writes it (0 when the previous iteration left it), its readers, and whether the
# next iteration reads it.
function _value_program(ops)
  current = Dict{Symbol, Int}()                       # the value a symbol holds now
  class, writer = Symbol[], Int[]
  new_value!(symbol, op) = (push!(class, VALUE_CLASS[symbol]); push!(writer, op); current[symbol] = length(class))
  reads, writes = Vector{Int}[], Vector{Int}[]
  for (i, op) in enumerate(ops)
    for symbol in op.reads
      haskey(current, symbol) || symbol in DYNAMICS_LIVE || error("op list reads $symbol before any op writes it")
      haskey(current, symbol) || new_value!(symbol, 0)
    end
    push!(reads, unique(current[symbol] for symbol in op.reads))
    push!(writes, [new_value!(symbol, i) for symbol in op.writes])
  end
  readers = [findall(values -> v in values, reads) for v in eachindex(class)]
  kept = [current[symbol] for symbol in DYNAMICS_LIVE if haskey(current, symbol)]
  return (; class, writer, reads, writes, readers, kept = [v in kept for v in eachindex(class)])
end

# Whether some order of `ops` runs within `capacity`, a count of registers per class. A depth-first
# search over the sets of ops already run: what is live depends on that set alone, not on the order
# that reached it, so each set is visited once. An op that raises the count of no class is run at once,
# without trying the alternatives: moving it earlier in any order raises no count at any later point.
function runs_within(ops, capacity)
  program = _value_program(ops)
  slot = Dict(class => k for (k, class) in enumerate(CLASSES))
  class = [slot[c] for c in program.class]
  limit = collect(Int, capacity)
  spent(v, done) = !program.kept[v] && all(i -> done[i], program.readers[v])
  ready(i, done) = !done[i] && all(v -> program.writer[v] == 0 || done[program.writer[v]], program.reads[i])

  live = zeros(Int, length(CLASSES))
  for v in eachindex(class)
    program.writer[v] == 0 && (live[class[v]] += 1)
  end
  all(live .<= limit) || return false
  seen = Set{BitVector}()
  pending = [(falses(length(ops)), live)]
  while !isempty(pending)
    done, live = pop!(pending)
    branches = empty(pending)
    advanced = true
    while advanced
      done in seen && (empty!(branches); break)
      push!(seen, done)
      all(done) && return true
      advanced = false
      empty!(branches)
      for i in eachindex(ops)
        ready(i, done) || continue
        after = copy(done)
        after[i] = true
        held = copy(live)                             # the registers in use as op i writes
        for v in program.reads[i]
          spent(v, after) && (held[class[v]] -= 1)
        end
        for v in program.writes[i]
          held[class[v]] += 1
        end
        all(held .<= limit) || continue
        free = all(held .<= live)
        for v in program.writes[i]
          spent(v, after) && (held[class[v]] -= 1)    # written and never read
        end
        if free
          done, live, advanced = after, held, true
          break
        end
        push!(branches, (after, held))
      end
    end
    append!(pending, branches)
  end
  return false
end

# The floor of each class with the other classes unlimited. One order need not reach all of them at
# once, so the memory audit also asks for an order that does: with it, the floors are one step's
# footprint and not a list of separate ones.
function register_floor(ops)
  used = [count(==(class), _value_program(ops).class) for class in CLASSES]
  return NamedTuple{CLASSES}(ntuple(length(CLASSES)) do k
    findfirst(m -> runs_within(ops, Base.setindex(Tuple(used), m, k)), 0:used[k]) - 1
  end)
end


# ---------------------------------------------------------------- the gap register

# ONE register for every audit (2026-10-01). Each audit holds a cost against a floor, and every gap
# above a floor must be claimed by a `Holder`; a holder whose gap has gone fails too. The compute
# audit's transform and fusion registers, the memory audit's liveness register and the optimality
# audit's synchronization ledger all claim with these objects, so a gap is listed once whichever
# audit finds it. (The traffic audit's holders are GBGCodingTools's `Traffic` strings, and join
# when the register becomes an engine there.)
#
# The dispositions:
#   :FIX      — a local win, kept on the frozen OPEN_LOCAL_WINS list until taken, retired in the
#               commit that takes it;
#   :PF_RAISE — a recorded request against a backend; the gap is not ours to close;
#   :DESIGN   — a cost the owner adopted, citing its decision, and carrying BOTH measured sides:
#               `cost`, what it costs and where the audit measures it, and `gain`, what it buys — a
#               measured time, or a named property. A trade is legitimate (memory for speed, a
#               crossing for the impossibility of a stale read); an unmeasured one is not a
#               disposition.
struct Holder
  name::String
  disposition::Symbol
  what::String
  cost::String
  gain::String
end
Holder(name, disposition, what) = Holder(name, disposition, what, "", "")

# The register's admission rule, one function so a planted holder exercises the rule itself: a known
# disposition, a cause and not just a label, and for a trade both priced sides and the decision that
# adopted it; a holder that is not a trade carries neither side.
holder_admissible(h::Holder) =
  h.disposition in (:FIX, :PF_RAISE, :DESIGN) && !isempty(h.name) && length(h.what) > 40 &&
  (h.disposition === :DESIGN ?
     occursin("decision", h.what) && !isempty(h.cost) && !isempty(h.gain) :
     isempty(h.cost) && isempty(h.gain))

const UNUSED_FUSION = Holder(
  "UNFUSED STAGE PIPELINE", :PF_RAISE,
  "Between two transforms the projection, the scheme's one or two updates and the copy the next " *
  "recovery consumes run as one kernel each, where one fused per-mode kernel could read every input " *
  "once and write every result once. The updates themselves are single passes (decision 127); joining " *
  "them needs a kernel that writes two fields, which no PF operation does. With a scalar the cross " *
  "product and the flux, adjacent since decision 133, each read the physical velocity, one read per " *
  "evaluation that the same kind of kernel would save. PF records it as held " *
  "until HT sends the count with the fused exponentials wired in (PF decision 35).")

# MATERIALIZED PER-MODE SYMBOLS — RETIRED 2026-08-06 (decisions 38/39), both claims closed by the
# PF adoption: the residency claim when the de-alias mask, the phase-shift translation kernels, and
# |κ|² became lazy kernels (the frame ledger is zero field-scale arrays — 322.5 MiB retired at
# 256³ / Float64), and the traffic claim when the fused exponential replaced the integrating-factor
# register (the pass floor's second tier collapsed onto the fused bound: bound == floor in every
# cell, asserted below). The lazy per-mode symbol apply this holder requested of the backend was
# delivered in full.

const HOST_SIDE_FORCING_SCALARS = Holder(
  "HOST-SIDE FORCING SCALARS", :PF_RAISE,
  "A forcing reduces its band observable to a Julia scalar, branches on it, " *
  "and feeds it back to a kernel as a coefficient — a full round trip for a number that never " *
  "needed to leave the device. Closing it needs a reduction into a device-resident scalar and " *
  "kernels that accept one as a coefficient; the guard branch folds into the same kernel.")

const UNFUSED_QUADRATIC_REDUCTIONS = Holder(
  "UNFUSED QUADRATIC REDUCTIONS", :PF_RAISE,
  "WHAT REMAINS after the multi-weight fused reduction shipped (PF decision 72, requested " *
  "2026-08-23, wired the same day): the scalar variance the stationarity gate samples, and the " *
  "advance! NaN-guard's per-iteration scalar variance, are each a " *
  "traversal of a DIFFERENT operand — φ̂ where the turnover pair sweeps û — and the delivered " *
  "reduction fuses n weights over ONE field, so the φ² crossing cannot join the pair's barrier. " *
  "Closing it needs a cross-FIELD fused reduction (one barrier answering weighted sums over " *
  "several fields at once), a further and much smaller backend ask, deliberately not yet raised. " *
  "The derivative skewness never joins: a cubic reduction over a different operand, its own pass. " *
  "THE FORMER DOMINANT INSTANCE — VarianceController's three same-field reductions per stage, " *
  "nine of the default run's ten crossings — is CLOSED: one fused weighted_inner(f, (1, band, " *
  "|κ|²)) per stage took the default row from ten crossings to four, and the turnover clock's " *
  "(k, ε) pair fused the same way in kinetic_energy_and_dissipation.")

# CHART CONTRACT — RETIRED 2026-08-06 (decision 40), by exactly the closing refresh its text
# prescribed: the iteration now deposits the charts at its end and the step takes the same slots as
# its substage recovery registers, so a chart and its register are one array and every unforced cell
# sits AT its liveness bound (the two physical vectors — 768 MiB at 256³ / Float64 — banked; the
# memory audit asserts the equality).

const UNIFORM_DEPOSIT_SCHEDULE = Holder(
  "UNIFORM DEPOSIT SCHEDULE", :DESIGN,
  "The observables cache deposits every slot at every iteration's end — the schedule is fixed at construction " *
  "and identical on every iteration (decision 40, the no-recompute design the user adopted) — so " *
  "an iteration advanced with a hand-fixed Δt still reduces the maximum speed and reads it back, " *
  "one crossing above that path's zero floor. The uniform schedule is what makes stale reads " *
  "impossible and the frozen ledgers exact; a configuration-dependent deposit set would trade this " *
  "one number for a schedule that varies with how the run is driven.",
  "one host crossing per iteration on a fixed-Δt path, above that path's zero floor — the " *
  "synchronization ledger's fixed-Δt rows",
  "no slot can be read stale, since every slot is deposited at every iteration's end, and the " *
  "frozen ledgers stay exact (a named property, not a time)")

# RESIDENT LINEAR RATE — RETIRED 2026-10-01 (decision 106, on PF decision 92): Linear's steady rate is a
# radial symbol the integrating factor evaluates per mode, so it is stored nowhere. RATE PROBE retired
# in the same commit: a `steady_linear_rate` handed no field is steady by construction, so nothing is probed.

# The temporary ledger's field-scale rows (test/temporary_audit.jl, 2026-10-01). Each is listed, not
# judged: the dispositions are provisional, the remedies candidates, and each is the owner's to decide.
# Fixed 2026-10-01 and retired: DOMAIN CONSTRUCTION TEMPLATES (an unused vector field and a vector
# template, −6.1 N³ reals), SEEDING DOUBLE DRAW (the host copy of the noise on the CPU, −3), and
# RESTORE REBUILDS A SEEDED RUN (read_simulation now hands the stored state to the constructor, which
# seeds nothing, −14 in all). CHECKPOINT STAGING COPY retired the same day on PF decision 93: a host
# field is written as it stands, and read_field! reads into the run's own storage. What remains is below.
const TRANSFORM_PLANNING = Holder(
  "TRANSFORM PLANNING", :DESIGN,
  "Building a FixedDomain allocates planning memory it does not keep: two one-component arrays " *
  "PF's planner hands FFTW, and one inside FFTW.jl's inverse planner. PF ruled it what planning " *
  "needs and beyond its reach, and the owner accepted it as the floor (decision 109). read_domain " *
  "and read_simulation inherit it.",
  "about 3.1 N³ reals once per construction on the CPU, 2.0 N³ elements on a GPU — the temporary " *
  "ledger's FixedDomain row and its device column",
  "transform plans, which cannot be made without arrays to plan on (a named property)")
const SEEDING_NOISE_FIELD = Holder(
  "SEEDING NOISE FIELD", :DESIGN,
  "Seeding the velocity holds a full physical noise vector before transforming it. Drawing and " *
  "transforming one component at a time would assemble a field outside PF's whole-field " *
  "operations, so the owner kept it (decision 108).",
  "about 3 N³ reals (4 with a scalar), once per construction; on a GPU the same in device memory, " *
  "with the host draw beside it — the temporary ledger's Simulation rows and their device column",
  "seeding stays one whole-field PF transform, no component-wise assembly in HT (a named property)")
const FULL_STRAIN_TENSORS = Holder(
  "FULL STRAIN TENSORS", :DESIGN,
  "derivative_skewness holds the strain rate as a full tensor, in spectral and in physical " *
  "representation, for one reduction, ⟨det S⟩. Symmetric storage and forming one component at a " *
  "time are both ruled out by the owner, the second as assembly outside PF's whole-field " *
  "operations (decision 108). The call is occasional and its gate is off by default.",
  "about 18 N³ reals per call — the temporary ledger's derivative_skewness row",
  "the strain formed by PF's whole-field symmetric_gradient, no component-wise assembly in HT (a named property)")

# The device frame (memory_audit.jl's DEVICE_FRAME): on a GPU the transform plans' wrapper holds a
# spectral-sized buffer per plan, and the CPU frame floor of zero is not held against them there.
const DEVICE_PLAN_BUFFERS = Holder(
  "DEVICE PLAN BUFFERS", :DESIGN,
  "On a GPU, CUDA.jl's FFT wrapper allocates a spectral-sized buffer inside each of the domain's two " *
  "plans. The forward plan's is never used, and the inverse plan's duplicates the preserving copy " *
  "PF already makes. The owner ruled on both as PF decision 96: the first deferred until a run " *
  "meets its device-memory limit (768³ the likely case, where one buffer is about 1.8 GB), the " *
  "second declined, since removing it means calling the vendor libraries beneath their wrappers.",
  "two spectral scalars resident on a GPU, about 135 MiB at 256³ / Float32, and every inverse " *
  "transform copying twice (14.7% slower, measured 2026-08-26) — the memory audit's DEVICE_FRAME",
  "no reliance on how the vendor FFT wrappers allocate or on their internals (a named property)")
# TRACER SEEDING COPIES — RETIRED 2026-10-03, the day it was found: the positions are drawn into the
# kept array (on a device, one host array) and the traversal order is built in place with the kept
# scratch. The tracer-count rows of the temporary ledger hold `Tracers` below tracer scale.
const TRAVERSAL_ORDER_CHECK = Holder(
  "TRAVERSAL ORDER CHECK", :DESIGN,
  "Building a run's traversal order starts from the identity permutation, and PF's order " *
  "constructor checks it with marks it allocates itself, since it takes no caller-held marks as the " *
  "in-place rebuild does. The owner left it as is rather than raise it with PF (decision of " *
  "2026-10-03).",
  "one byte per tracer, once per run construction, on the CPU and the device — about 1 MB for a " *
  "million tracers; the temporary ledger's tracer-count rows and their device column",
  "the order is built only through PF's public constructor and rebuild, with no request to PF for " *
  "a one-off byte per tracer (a named property)")
# The liveness gap the value-level bound opened (2026-10-19), when the bound stopped counting an array
# as live through the spans it holds nothing. It is open for study, not accepted: it claims registers
# the operation order does not need, and taking it changes what an operation may overwrite, so it is
# the owner's to decide.
const DISPLACED_BESIDE_SPENT_CHARTS = Holder(
  "DISPLACED EVALUATION BESIDE SPENT CHARTS", :FIX,
  "PhaseShift keeps its displaced-grid u and ω, and φ with a scalar, in resident arrays of their own, " *
  "while the cache's u, ω and φ arrays hold nothing needed during the displaced evaluation: by then the " *
  "primary terms are in spectral representation. Two physical vectors, 768 MiB at 256³ / Float64. With a " *
  "scalar also a physical scalar and, if φ̂ is shifted through its right-hand side's array before that is " *
  "written, a spectral one. Taking it means the displaced recoveries write over the stage's " *
  "physical fields, of which rhs! now leaves φ intact, and u in a velocity-only run.")
const PREDICTOR_AFTER_ITS_LAST_READ = Holder(
  "IFHEUN PREDICTOR AFTER ITS LAST READ", :FIX,
  "In IFHeun's second stage under PhaseShift the predictor velocity is spent by the displaced recovery " *
  "of the vorticity, so its array could serve the displaced products and the generator's spectral working " *
  "field would go: one spectral vector, 387 MiB at 256³ / Float64. ConstantPower and VarianceController " *
  "add a multiple of the predictor's band after the products, so with them the array is needed. Found by " *
  "the search over orders (decision 134), and checked by a prototype to give the same results bitwise " *
  "under no forcing, Linear and StochasticOU.")
const ALL_HOLDERS = (UNUSED_FUSION, DEVICE_PLAN_BUFFERS, DISPLACED_BESIDE_SPENT_CHARTS,
                     PREDICTOR_AFTER_ITS_LAST_READ,
                     TRANSFORM_PLANNING, SEEDING_NOISE_FIELD, FULL_STRAIN_TENSORS,
                     HOST_SIDE_FORCING_SCALARS, UNFUSED_QUADRATIC_REDUCTIONS,
                     UNIFORM_DEPOSIT_SCHEDULE, TRAVERSAL_ORDER_CHECK)

# A `:FIX` holder is a local win recorded as OPEN, never as accepted. The set is frozen so one
# cannot be added silently, and taking the win means deleting the entry in the same commit.
# (The temporary ledger's local wins of 2026-10-01 were taken, or kept by decision 108, and the tracer
# seeding copies found on 2026-10-03 were taken the same day. The first below is open for study, the
# owner's word of 2026-10-19; its twin, IFHeun's spare register, went with decisions 127, 132 and 133.
# The second was found on 2026-12-26.)
const OPEN_LOCAL_WINS = ("DISPLACED EVALUATION BESIDE SPENT CHARTS", "IFHEUN PREDICTOR AFTER ITS LAST READ")

# Named holders for the fusion gaps, by shape class (the causes are configuration-independent).
# The physical-scalar and configuration classes sit AT their bounds in every cell, and the
# physical-vector class in every scalar-free one. Every gap is a PF-kernel-granularity artifact of the numpy model: the
# passes above the fused ideal are re-reads and re-writes between the op-per-kernel boundaries,
# including the write of a value the next op of the same segment consumes and nothing reads again:
#   physical_vector — the velocity, read by the cross product and again by the scalar flux;
#   spectral_vector / spectral_scalar — UNFUSED STAGE PIPELINE: projection⊙dealias → accumulate →
#     fused-exponential update, one kernel each. FACTOR MATERIALIZATION is RETIRED (decision 39): the
#     fused exponential computes the factor in register. The rotations of the accumulator, IFHeun's
#     state and IFSSPRK3's terms, which had passes of their own, went with decision 127: PF's
#     accumulating exponential had covered them since 2026-07-19, and this register went on calling
#     the whole gap PF's. A :PF_RAISE entry is checked against PF's current methods, not its age.
# Claimed by the register's holder above, and named by the compute audit's fusion test and the
# optimality audit's pass floor alike, so the gap is one entry on the list, not two.
const FUSION_GAP_HOLDERS = Dict(
  :spectral_vector => UNUSED_FUSION,
  :physical_vector => UNUSED_FUSION,
  :spectral_scalar => UNUSED_FUSION,
)


# The task state a THREADED run pays per transform execution — FFTW's worker callback, and the
# threaded CPU kernels' task setup — which no single-threaded run pays. It is the allocation audit's
# per-thread term (`field_threshold`'s), and zero at one thread, so every hand-written allocation
# bound keeps its strict single-threaded value (a true zero stays zero) and widens only on a threaded
# lane. Measured 2026-10-09: a step of a 32³ run allocates 1.7 KB at one thread and a flat ~190 KB
# at four, the same at 64³, so it is bookkeeping, not field scale.
thread_allowance(transforms) =
  Threads.nthreads() == 1 ? 0 : field_threshold(0; components = transforms)


# ---------------------------------------------------------------- the op cost model

# One cost entry per op NAME: its kind (:transform / :reduction / :pointwise / :noop), its
# scalar-equivalent transform counts, and the field-scale configuration arrays it reads beyond its
# symbolic operands (`extra`, by shape class): the dealias kernel and the translation kernels are
# complex scalar-shaped fields (spectral_scalar), |κ|² and the forcing-rate arrays are real
# spectral-shaped (real_spectral_scalar). O(N) configuration (the axis multipliers, shell vectors)
# is ignored, as in
# the memory ledger. A transform's own input/output traffic lives inside the transform count — the
# FFT's internal passes are FFTW's, not this schedule's.
_ex(; kw...) = merge(ZERO, NamedTuple(kw))
_cost(kind; c2r = 0, r2c = 0, extra = ZERO) = (kind = kind, c2r = c2r, r2c = r2c, extra = extra)

const OP_COST = Dict(
  # transforms — the FFT currency
  "flux→spectral"      => _cost(:transform; r2c = 3),
  "u recovery"         => _cost(:transform; c2r = 3),
  "ω recovery"         => _cost(:transform; c2r = 3),
  "u chart recovery"   => _cost(:transform; c2r = 3),
  "ω chart recovery"   => _cost(:transform; c2r = 3),
  "shifted u recovery" => _cost(:transform; c2r = 3),
  "shifted ω recovery" => _cost(:transform; c2r = 3),
  "φ recovery"         => _cost(:transform; c2r = 1),
  "φ chart recovery"   => _cost(:transform; c2r = 1),
  "shifted φ recovery" => _cost(:transform; c2r = 1),
  # reductions — a fusion barrier like a transform (the scalar result gates the next kernel), but
  # the read passes are real and irreducible
  "max speed"          => _cost(:reduction),
  # Since the PF adoption (decisions 38/39) every kernel a base op applies is a compressed symbol —
  # a radial closure or O(N) per-axis factors — so no op reads a field-scale configuration array and
  # the `extra` column of this table is empty: the pass ledger IS the physical floor.
  # the unforced finalize is a no-op (the forcing deltas price the real forcing calls)
  "finalize"           => _cost(:noop),
  "state re-projection" => _cost(:pointwise),
  # The reality projection (decision 88) touches the folded axis's one or two self-conjugate planes
  # per component — O(N²), 1/N of a field pass — and this ledger counts traffic in N³ units at
  # leading order in 1/N, so it is priced below the ledger's resolution, like the O(1) mean-mode pin
  # and the tracers' M×3 reads. It stays in the op lists because it is a real in-place read and
  # write of the state (the liveness model sees it) and because a renamed or dropped op must fail
  # here, not vanish. The pass count itself is pinned in the field library's pass audit: each stored
  # plane element read once and written once, both arities.
  "reality projection"        => _cost(:noop),
  "scalar reality projection" => _cost(:noop),
  # The OU source (decision 90) writes the band's M conjugate mode pairs into the assembled term — an
  # O(M) indexed write, below the ledger's resolution like the reality projection above. It stays in
  # the op list for the same two reasons.
  "add OU source"             => _cost(:noop),
  "add stage-field source"    => _cost(:pointwise),
)
# Plain pointwise ops — passes are their symbolic reads and writes alone.
for name in ("copy û", "copy φ̂", "curl û",
             "cross u×ω", "Leray projection", "divergence", "flux uφ",
             "shift û", "shift ω̂", "shift φ̂", "averaging projection", "averaging divergence",
             "accumulate hu", "accumulate hφ", "û ← E(û+B·hu)", "φ̂ ← E(φ̂+B·hφ)",
             "s ← E(û+Δt·N̂)", "sφ ← E(φ̂+Δt·N̂)", "s ← E⁻(s+Δt·N̂)", "sφ ← E⁻(sφ+Δt·N̂)",
             "s ← ¾E·û+¼s", "sφ ← ¾E·φ̂+¼sφ", "nl ← ⅓E·û+⅔Δt·nl", "sb_nl ← ⅓E·φ̂+⅔Δt·sb_nl",
             "û ← E(nl+⅔s)", "φ̂ ← E(sb_nl+⅔sφ)",
             "û ← E(û+½Δt·N̂)", "φ̂ ← E(φ̂+½Δt·N̂)", "û ← û+½Δt·N̂", "φ̂ ← φ̂+½Δt·N̂")
  OP_COST[name] = _cost(:pointwise)
end

_op_cost(op) = get(OP_COST, op.name) do
  error("unpriced op \"$(op.name)\" — a new or renamed op needs an OP_COST entry in the same commit")
end


function _transforms(ops)
  c2r = 0
  r2c = 0
  for op in ops
    cost = _op_cost(op)
    c2r += cost.c2r
    r2c += cost.r2c
  end
  return (c2r = c2r, r2c = r2c)
end

function _passes(ops)
  acc = Dict(class => 0 for class in CLASSES)
  for op in ops
    cost = _op_cost(op)
    (cost.kind === :transform || cost.kind === :noop) && continue
    for v in Iterators.flatten((op.reads, op.writes))
      acc[VALUE_CLASS[v]] += 1
    end
    for class in CLASSES
      acc[class] += getproperty(cost.extra, class)
    end
  end
  return NamedTuple{CLASSES}(Tuple(acc[class] for class in CLASSES))
end

# The fused ideal per between-barriers segment: live-in values read once, live-out values written
# once, each distinct configuration array read once; pure intermediates cost nothing. A live-out value
# is one the rest of the list reads before overwriting it, or one carried past the list's end; a value
# the segment leaves and the list overwrites unread is an intermediate too. A reduction
# contributes its (irreducible) read passes and breaks the segment.
# `materialize_symbols = false` gives the PHYSICAL FLOOR rather than the fused ideal: it drops the
# field-scale configuration reads (the dealias mask, the translation kernels, the |κ|² the factor
# build sweeps) on the grounds that a per-mode symbol evaluated IN REGISTER from the O(N) axis
# multipliers moves no field-scale memory at all. The difference between the two is therefore
# exactly the traffic that exists only because those symbols are materialized as N³ arrays.
function _fusion_bound(ops; materialize_symbols::Bool = true)
  barrier(op) = (kind = _op_cost(op).kind; kind === :transform || kind === :reduction)
  acc = Dict(class => 0 for class in CLASSES)
  n = length(ops)
  i = 1
  while i <= n
    if barrier(ops[i])
      if _op_cost(ops[i]).kind === :reduction
        for v in ops[i].reads
          acc[VALUE_CLASS[v]] += 1
        end
      end
      i += 1
      continue
    end
    j = i
    while j < n && !barrier(ops[j + 1])
      j += 1
    end
    live_in = Set{Symbol}()
    written = Set{Symbol}()
    extras = Dict{String, NamedTuple}()
    for k in i:j
      op = ops[k]
      cost = _op_cost(op)
      cost.kind === :noop && continue
      for v in op.reads
        v in written || push!(live_in, v)
      end
      for v in op.writes
        push!(written, v)
      end
      materialize_symbols && cost.extra !== ZERO && (extras[op.name] = cost.extra)
    end
    for v in live_in
      acc[VALUE_CLASS[v]] += 1
    end
    for v in written
      _needed_after(ops, v, j) && (acc[VALUE_CLASS[v]] += 1)   # a value overwritten unread never reaches memory
    end
    for extra in values(extras), class in CLASSES
      acc[class] += getproperty(extra, class)
    end
    i = j + 1
  end
  return NamedTuple{CLASSES}(Tuple(acc[class] for class in CLASSES))
end


# The audited configuration space, and the op list each cell projects.
const DEALIASINGS = (:TwoThirds, :HouLi, :PhaseShift)

_ops(scheme, dealiasing, scalar; ou = false, stage_source = false) =
  scheme === :RK3 ? rk3_ops(scalar; ou, stage_source, phase_shift = dealiasing === :PhaseShift) :
  scheme === :RK4 ? rk4_ops(scalar; ou, stage_source, phase_shift = dealiasing === :PhaseShift) :
  scheme === :SSPRK3 ? ssprk3_ops(scalar; stage_source, phase_shift = dealiasing === :PhaseShift) :
  rk2_ops(scalar; stage_source, phase_shift = dealiasing === :PhaseShift)

_evals(scheme)  = scheme === :RK2 ? 2 : scheme === :RK4 ? 5 : 3     # right-hand-side evaluations per step
