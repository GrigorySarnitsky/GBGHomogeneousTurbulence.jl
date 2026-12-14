# The traffic audit (RULE.TEST.PASS_AUDIT): how many times each in-place operation actually reads and
# writes each field-shaped array, measured and pinned exactly.
#
# The package DECLARES the audit to GBGCodingTools: `CountingArray`, `Traffic`, `counting`, `audit`
# and the completeness check at the foot are the tool's engines, `GBGCodingTools.TestHarness`. A
# `CountingArray` wraps a plain `Array` and counts every element read and write; each row asserts an
# array's exact `(reads, writes)`, with the FUSED IDEAL beside it (each needed element read once, each
# output written once), and a count above its ideal must carry a named holder.
#
# The operations that transform are not measured here and are exempted below: FFT plans reject wrapped
# storage. Their traffic is the compute audit's (`test/compute_audit.jl`), which prices the whole
# iteration — transforms, passes and fusion bounds per scheme and dealiasing — from the op model in
# `test/audit_ops.jl`, and each exemption names the row that holds it. The two audits measure
# different units and both stay: this one counts elements per operation, that one field-scale passes
# per iteration.
#
# UNITS. Counts are absolute element touches, from the shapes: P the entries of a vector field in
# spectral representation, S of a scalar one, B the stored entries of the forcing band, and a tracer
# gather's M points × w³ stencil entries × 3 components, w the run's default stencil width (6).
# REGENERATION. PASS_AUDIT_PRINT=1 prints every measured count; review each change against its ideal —
# a raised count is a fusion regression unless a new holder justifies it — then freeze it in the same
# commit, with the reason.
using Test
using GBGHomogeneousTurbulence
using GBGPeriodicFields: VectorFieldSpectral, VectorFieldPhysical, ScalarFieldSpectral, field_data,
                         materialize_kernel, spectral_band
using Random
import GBGPeriodicFields
using Logging
import KernelAbstractions
import GBGCodingTools
using GBGCodingTools.TestHarness: CountingArray, Traffic, counting, audit
using GBGHomogeneousTurbulence.Forcing: add_forcing_source!, project_forcing!, prepare_forcing!
using GBGHomogeneousTurbulence.Generator: prepare!, finalize!
using GBGHomogeneousTurbulence.Particles: new_vector_point_values
using GBGHomogeneousTurbulence.ParticlePropagator: advect!
using GBGHomogeneousTurbulence.Propagator: deposit!

# The tool does not depend on KernelAbstractions, so a consumer names the backend a counting array
# lives on (the tool's instruction).
KernelAbstractions.get_backend(a::CountingArray) = KernelAbstractions.get_backend(a.data)

const HT = GBGHomogeneousTurbulence
const OWNED_MODULES = [HT.SimulationDomain, HT.Observables, HT.State, HT.Particles, HT.Cache, HT.Forcing,
                       HT.Generator, HT.Propagator, HT.ParticlePropagator, HT.SimulationRun]
include("cache_counters.jl")
const PRINT_COUNTS = get(ENV, "PASS_AUDIT_PRINT", "0") == "1"

const DOMAIN = FixedDomain(grid_points_per_axis = 16, side_length = 2π, dealiasing = TwoThirds(),
                           element_type = Float64, array_family = Array)
quiet(f) = with_logger(f, NullLogger())
const RUN = quiet(() -> Simulation(DOMAIN; viscosity = 0.05, particles = ParticleTracking(number_of_particles = 8),
                                   velocity_forcing = ConstantPower(injection_rate = 0.1), rng = MersenneTwister(1)))
const OU_RUN = quiet(() -> Simulation(DOMAIN; viscosity = 0.05,
                                      velocity_forcing = StochasticOU(forcing_variance = 0.5,
                                                                      correlation_time_in_box_units = 0.3),
                                      rng = MersenneTwister(2)))

counting_spectral(f) = VectorFieldSpectral(counting(copy(field_data(f))), DOMAIN.grid; layout = DOMAIN.layout)
counting_physical(f) = VectorFieldPhysical(counting(copy(field_data(f))), DOMAIN.grid; layout = DOMAIN.layout)

const Û = counting_spectral(RUN.state.velocity_spectral)
const N̂ = counting_spectral(new_vector_field_spectral(DOMAIN))
const U = counting_physical(velocity_physical(RUN.cache))
const SAMPLES = new_vector_point_values(RUN.tracers)
# A trail of three samples, for the time derivative.
const TRAIL = let trail = ParticleTrail(new_vector_point_values, RUN.tracers, 3)
  for t in (0.0, 0.1, 0.25)
    push!(value -> fill!(GBGPeriodicFields.point_values(value), t), trail, t)
  end
  trail
end
# The particle step and deposit read the velocity from the cache they are given, so their traffic is
# counted on a cache assembled around the counting field `U`: the run's own slots beside it, and a
# trail of its own, sized for the run's scheme, with one sample to start from.
const COUNTED = let cache = RUN.cache,
                    trail = HT.Particles._new_trail(new_vector_point_values, RUN.tracers,
                                                    HT.Particles.trail_capacity(RUN.particle_integration_scheme), true)
  counted = HT.Cache.ObservablesCache(U, counting_physical(cache.vorticity_physical), cache.scalar_physical, trail,
                                      1, HT.Cache.NEVER_DEPOSITED, HT.Cache.NEVER_DEPOSITED,
                                      cache.max_speed, HT.Cache.NEVER_DEPOSITED,
                                      HT.Cache.NEVER_DEPOSITED, 1, 1)
  deposit!(counted, RUN.tracers, 0.0)
  counted
end
const OU_Û = counting_spectral(OU_RUN.state.velocity_spectral)
const OU_STATE = ResolvedFields(OU_Û, nothing; velocity_forcing_state = OU_RUN.state.velocity_forcing_state)

const P = length(field_data(Û))
const GATHER = 8 * 6^3 * 3                       # M tracers × the 6³ LalescuSpline(6) stencil × 3 components
# The stored entries of the default forcing band, shells 1–2: the modes the stochastic source changes.
const B = 3 * count(!iszero, field_data(materialize_kernel(spectral_band(DOMAIN.multipliers, 0.5, 2.5)).field))
# The entries the default dealias mask keeps, sharp at 2/3: the rest are the ones truncation zeroes.
const KEPT = 3 * count(!iszero, field_data(materialize_kernel(DOMAIN.dealias).field))
# The modes it actually touches: every mode of its companion grid below that grid's Nyquist frequency,
# n/2 × (n − 1)² per component, the companion being the smallest even grid above the band, n = 2(2 + 1).
const COMPANION = let n = 2 * (2 + 1); 3 * (n ÷ 2) * (n - 1)^2 end

# A holder names why the counted accesses exceed the ideal. The counter counts element loads, not
# trips to memory, so a load of an element the same iteration has just loaded is counted twice though
# it is served from cache; each holder says which kind it is. The timings are 256³ on an RTX 5070 Ti,
# 2026-09-30.
const ACCUMULATE_READ = "the accumulating `convolve!(field, field, band, α, 1)` loads its destination beside " *
                        "its source, one array, in one pass. A non-accumulating kernel of symbol 1 + (s − 1)χ " *
                        "loads once and ran 11% faster in Float32, no faster in Float64; it would state the " *
                        "band edges a second time, beside `spectral_band`"
# A row's ideal is what the operation needs, stated from that, never copied from the count (GBGCodingTools
# rc.84, on HT's request of 2026-10-19). The zero rows and the gathers state the pair twice: their frozen
# count is itself derived as the ideal, zero traffic and the stencil count. Before rc.84 the three-part
# form set the ideal to the frozen pair, and until 2026-10-19 the band forcings and the truncation
# were written that way, so they could not fail however much they swept.
const BAND_SWEEP = "the band kernel is a lazy symbol PF applies over every stored mode, so the band " *
                   "reduction and the band `convolve!` read the whole field and the convolve writes it, " *
                   "where the forcing needs only the band's B entries; a band-only gather and scatter, as " *
                   "PF's `embed_modes!` gives the stochastic forcing, would touch B. Shells 1–2 are about " *
                   "10⁻⁵ of a 256³ field"
const WHOLE_FIELD_GUARD = "the empty-band guard compares the band against the whole field, read in the same " *
                          "fused reduction, which a band-only forcing does not otherwise need"
const SHARP_MASK_MULTIPLY = "a sharp mask is applied as a coefficientwise multiply over every mode: the kept " *
                            "modes are read and rewritten unchanged, and the removed ones read before being " *
                            "zeroed. Zeroing the removed modes alone reads nothing"
const WHOLE_COMPANION = "the source is PF's `embed_modes!`, which copies every mode of the companion grid " *
                        "below its Nyquist frequency, zeros outside the band included. The companion is the " *
                        "smallest grid holding the band, so the excess is a few hundred modes, independent " *
                        "of N; the whole-cube copy is contiguous, and a band-only copy is not known to be faster"


const VELOCITY_FORCING = RUN.generator.conditions.velocity_forcing
const CONTROLLER = VarianceController(DOMAIN; target = 1.5)
const TOTAL = VarianceRescaling(DOMAIN; target = 1.5, over = :total)
const BAND = VarianceRescaling(DOMAIN; target = 0.5, over = :band)
const OU = OU_RUN.generator.conditions.velocity_forcing
const OU_PROCESS = OU_RUN.state.velocity_forcing_state

# Warm each call once, so compilation and first-touch never meet a counter.
for warm in (() -> add_forcing_source!(VELOCITY_FORCING, nothing, N̂, Û, DOMAIN, 0.05),
             () -> add_forcing_source!(CONTROLLER, nothing, N̂, Û, DOMAIN, 0.05),
             () -> project_forcing!(TOTAL, Û, DOMAIN), () -> project_forcing!(BAND, Û, DOMAIN),
             () -> truncate_to_band!(Û, DOMAIN),
             () -> interpolate_at_particles!(SAMPLES, U, RUN.tracers),
             () -> advect!(RUN.particle_integration_scheme, RUN.tracers, DOMAIN, ready_for_particle_step!(COUNTED), 1e-3),
             () -> deposit!(ready_for_particle_deposit!(COUNTED), RUN.tracers, later()),
             () -> time_derivative!(SAMPLES, TRAIL),
             () -> push!(value -> interpolate_at_particles!(value, U, RUN.tracers), TRAIL, later()),
             () -> prepare_forcing!(OU, OU_PROCESS, OU_Û, DOMAIN, 1e-3),
             () -> add_forcing_source!(OU, OU_PROCESS, N̂, OU_Û, DOMAIN, 0.05),
             () -> prepare!(OU_RUN.generator, OU_STATE, DOMAIN, 1e-3), () -> finalize!(OU_RUN.generator, OU_STATE, DOMAIN))
  warm()
end


@testset "traffic audit: every measurable in-place operation, element by element" begin
  @testset "forcing calls" begin
    # The ideals: the band observable needs the band's entries, read again after the reduction's
    # barrier to add the source into the band of the destination. The controller also holds the whole
    # field's variance and dissipation, so its reduction reads every entry once.
    audit(() -> add_forcing_source!(VELOCITY_FORCING, nothing, N̂, Û, DOMAIN, 0.05),
          "add_forcing_source!(ConstantPower)",
          Traffic("dest", field_data(N̂), (P, P), (B, B), BAND_SWEEP),
          Traffic("source", field_data(Û), (2P, 0), (2B, 0), BAND_SWEEP * "; and " * WHOLE_FIELD_GUARD);
          print = PRINT_COUNTS)
    audit(() -> add_forcing_source!(CONTROLLER, nothing, N̂, Û, DOMAIN, 0.05),
          "add_forcing_source!(VarianceController)",
          Traffic("dest", field_data(N̂), (P, P), (B, B), BAND_SWEEP),
          Traffic("source", field_data(Û), (2P, 0), (P + B, 0), BAND_SWEEP); print = PRINT_COUNTS)
    audit(() -> add_forcing_source!(OU, OU_PROCESS, N̂, OU_Û, DOMAIN, 0.05),
          "add_forcing_source!(StochasticOU)",
          Traffic("dest", field_data(N̂), (COMPANION, COMPANION), (B, B), WHOLE_COMPANION),
          Traffic("source", field_data(OU_Û), (0, 0), (0, 0)); print = PRINT_COUNTS)
    # The ideals: `:total` reads every entry once for the whole field's variance, then rescales the
    # band in place; `:band` needs the band alone, read for its variance and again to rescale it.
    audit(() -> project_forcing!(TOTAL, Û, DOMAIN), "project_forcing!(VarianceRescaling :total)",
          Traffic("field", field_data(Û), (3P, P), (P + B, B), ACCUMULATE_READ * "; and " * BAND_SWEEP);
          print = PRINT_COUNTS)
    audit(() -> project_forcing!(BAND, Û, DOMAIN), "project_forcing!(VarianceRescaling :band)",
          Traffic("field", field_data(Û), (3P, P), (2B, B),
                  ACCUMULATE_READ * "; " * BAND_SWEEP * "; and " * WHOLE_FIELD_GUARD);
          print = PRINT_COUNTS)
    audit(() -> prepare_forcing!(OU, OU_PROCESS, OU_Û, DOMAIN, 1e-3), "prepare_forcing!(StochasticOU)",
          Traffic("field", field_data(OU_Û), (0, 0), (0, 0)); print = PRINT_COUNTS)
  end

  @testset "the generator's opening and closing, and the band truncation" begin
    audit(() -> prepare!(OU_RUN.generator, OU_STATE, DOMAIN, 1e-3), "prepare!",
          Traffic("state", field_data(OU_Û), (0, 0), (0, 0)); print = PRINT_COUNTS)
    audit(() -> finalize!(OU_RUN.generator, OU_STATE, DOMAIN), "finalize!",
          Traffic("state", field_data(OU_Û), (0, 0), (0, 0)); print = PRINT_COUNTS)
    audit(() -> truncate_to_band!(Û, DOMAIN), "truncate_to_band!",
          Traffic("field", field_data(Û), (P, P), (0, P - KEPT), SHARP_MASK_MULTIPLY); print = PRINT_COUNTS)
  end

  @testset "the tracer gathers: the stencil entries each point needs, once" begin
    audit(() -> interpolate_at_particles!(SAMPLES, U, RUN.tracers), "interpolate_at_particles!",
          Traffic("field", field_data(U), (GATHER, 0), (GATHER, 0)); print = PRINT_COUNTS)
    audit(() -> advect!(RUN.particle_integration_scheme, RUN.tracers, DOMAIN, ready_for_particle_step!(COUNTED), 1e-3),
          "advect!($(RUN.particle_integration_scheme))", Traffic("velocity", field_data(U), (GATHER, 0), (GATHER, 0)); print = PRINT_COUNTS)
    audit(() -> deposit!(ready_for_particle_deposit!(COUNTED), RUN.tracers, later()), "deposit!(the tracer sample)",
          Traffic("velocity", field_data(U), (GATHER, 0), (GATHER, 0)); print = PRINT_COUNTS)
    # A time derivative combines the trail's samples, particle values alone: no field is touched.
    audit(() -> time_derivative!(SAMPLES, TRAIL), "time_derivative!",
          Traffic("velocity", field_data(U), (0, 0), (0, 0)); print = PRINT_COUNTS)
    # A caller's `push!` costs what its own measurement costs: here one gather.
    audit(() -> push!(value -> interpolate_at_particles!(value, U, RUN.tracers), TRAIL, later()), "push!(a trail)",
          Traffic("field", field_data(U), (GATHER, 0), (GATHER, 0)); print = PRINT_COUNTS)
  end
end


# Completeness, derived from the export list. Each exemption says why the operation is not counted
# element by element here, and, for the ones that transform, which compute-audit row holds its traffic.
const IN_THE_COMPUTE_AUDIT = "transforms, and FFT plans reject wrapped storage; its traffic is the compute " *
                             "audit's, test/compute_audit.jl"
GBGCodingTools.TestHarness.traffic_completeness(HT, OWNED_MODULES;
  exempt = Dict(
    :advance!    => IN_THE_COMPUTE_AUDIT * ": the iteration's transform and pass ledgers, TRANSFORMS_BASE and PASSES_BASE",
    :run!        => IN_THE_COMPUTE_AUDIT * ": iterations of `advance!`, priced per iteration there",
    :warmup!     => IN_THE_COMPUTE_AUDIT * ": iterations of `advance!` until stationarity",
    :step!       => IN_THE_COMPUTE_AUDIT * ": the step's stages, the op lists of test/audit_ops.jl",
    :velocity_rhs! => IN_THE_COMPUTE_AUDIT * ": the velocity assembly, `_velocity_assembly` in test/audit_ops.jl",
    :scalar_rhs! => IN_THE_COMPUTE_AUDIT * ": the scalar assembly, `_scalar_assembly` in test/audit_ops.jl",
    :vorticity_physical! => IN_THE_COMPUTE_AUDIT * ": the closing deposit's vorticity recovery, `_closing_deposit`",
    :random_solenoidal_velocity_spectral! => "transforms the host draw, and FFT plans reject wrapped storage; " *
                                             "an initial-condition call, outside the iteration the compute audit prices",
    :random_scalar_spectral! => "transforms the host draw, and FFT plans reject wrapped storage; an " *
                                "initial-condition call, outside the iteration the compute audit prices",
    :rebuild_traversal!  => "a counting sort over the tracer positions through Atomix, which a wrapper array " *
                            "cannot provide (PF exempts its own `point_traversal_order!` for the same reason); " *
                            "it reads no field",
  ))
