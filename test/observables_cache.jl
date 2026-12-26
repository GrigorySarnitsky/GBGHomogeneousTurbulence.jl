# ObservablesCache tests — the no-recompute contract: a read serves the deposited value or throws
# (never rebuilds); slots double as the step's registers (taken mid-iteration, re-deposited at the
# end); the completeness check refuses an iteration that left a slot undeposited.

using GBGHomogeneousTurbulence
using GBGHomogeneousTurbulence.Cache: take_velocity!, check_deposits
using GBGPeriodicFields: field_data, to_physical!
using Random
using Test


# A forcing that adds nothing and notes, at every stage, which cached fields can be read.
struct CacheProbe{C} <: AbstractForcing
  cache::C
  readable::Vector{Bool}
end
function GBGHomogeneousTurbulence.add_forcing_source!(probe::CacheProbe, forcing_state, N̂, field, domain::FixedDomain,
                                                      diffusivity::Real)
  reads = (velocity_physical, vorticity_physical, scalar_physical)
  for read in (probe.cache.scalar_physical === nothing ? reads[1:2] : reads)
    push!(probe.readable, try read(probe.cache); true catch; false end)
  end
  return N̂
end


@testset "observables cache" begin
  N = 16
  L = 2π
  domain = FixedDomain(grid_points_per_axis = N, side_length = L, element_type = Float64, dealiasing = TwoThirds(), array_family = Array)
  û = new_vector_field_spectral(domain)
  random_solenoidal_velocity_spectral!(û, domain, 0.5; peak_shell = 2.0, rng = MersenneTwister(1))
  state = ResolvedFields(û, nothing)
  buffers = allocate_buffers(IFLowStorageRK3(), domain; scalar = false)

  @testset "a read before any deposit throws; the deposit serves it" begin
    cache = ObservablesCache(domain)
    @test_throws "the cached velocity was never deposited" velocity_physical(cache)
    @test_throws "the cached vorticity was never deposited" vorticity_physical(cache)
    @test_throws "the cached maximum speed was never deposited" max_speed(cache)
    deposit!(cache, state, domain, buffers)
    u = velocity_physical(cache)
    u_reference = new_vector_field_physical(domain)
    to_physical!(u_reference, û, domain.transform_plans, new_vector_field_spectral(domain))
    @test field_data(u) == field_data(u_reference)                 # the deposit is the recovery
    @test velocity_physical(cache) === u                         # second read: same storage, no work
    ω_reference = new_vector_field_physical(domain)
    vorticity_physical!(ω_reference, û, domain, new_vector_field_spectral(domain))
    @test field_data(vorticity_physical(cache)) == field_data(ω_reference)
    @test max_speed(cache) == max_speed(u_reference)             # the cached number is the reduction
  end

  @testset "a taken slot refuses reads until re-deposited" begin
    cache = ObservablesCache(domain)
    deposit!(cache, state, domain, buffers)
    take_velocity!(cache)                                        # a producer claims the register
    @test_throws "in use as a producer's scratch" velocity_physical(cache)
    @test field_data(vorticity_physical(cache)) isa Any          # the other slot is untouched
    deposit!(cache, state, domain, buffers)
    @test velocity_physical(cache) isa Any
  end

  @testset "a scalar-free cache has no scalar slot" begin
    cache = ObservablesCache(domain)
    @test_throws ArgumentError scalar_physical(cache)
    with_scalar = ObservablesCache(domain; scalar = true)
    @test with_scalar.scalar_physical !== nothing
  end

  @testset "step! leaves the cache mid-iteration; deposit! closes it" begin
    cache = ObservablesCache(domain)
    deposit!(cache, state, domain, buffers)
    conditions = FlowConditions(viscosity = 0.1, schmidt = 1.0,
                                velocity_forcing = NoForcing(), scalar_forcing = NoForcing())
    generator = ResolvedGenerator(domain, conditions)
    epoch0 = cache.fields_epoch
    u_before = copy(field_data(velocity_physical(cache)))
    step!(IFLowStorageRK3(), state, generator, domain, buffers, cache, 0.01)
    @test cache.fields_epoch == epoch0 + 1
    @test_throws "in use as a producer's scratch" velocity_physical(cache)         # taken as a stage register
    @test_throws "with the velocity slot undeposited" check_deposits(cache)            # the iteration is not closed
    deposit!(cache, state, domain, buffers)
    @test check_deposits(cache) === cache
    @test field_data(velocity_physical(cache)) != u_before       # the advanced state's recovery
  end

  @testset "no cached field is readable during a stage, the first included" begin
    # rhs! works in the arrays it is given, and `PhaseShift` leaves displaced fields in all three. A
    # forcing's source is evaluated at the end of rhs!, so one that reads the cache sees each stage.
    for dealiasing in (TwoThirds(), PhaseShift()), scalar in (false, true),
        scheme in (IFLowStorageRK3(), IFLowStorageRK4(), IFSSPRK3(), IFHeun())
      small = FixedDomain(grid_points_per_axis = 8, side_length = L, element_type = Float64, dealiasing = dealiasing,
                          array_family = Array)
      cache = ObservablesCache(small; scalar)
      probe = CacheProbe(cache, Bool[])
      conditions = FlowConditions(viscosity = 0.1, schmidt = 1.0, velocity_forcing = probe, scalar_forcing = NoForcing())
      stage_state = ResolvedFields(small; scalar)
      stage_buffers = allocate_buffers(scheme, small; scalar)
      deposit!(cache, stage_state, small, stage_buffers)
      step!(scheme, stage_state, ResolvedGenerator(small, conditions; scalar), small, stage_buffers, cache, 0.01)
      @test length(probe.readable) >= 2 * (scalar ? 3 : 2)
      @test !any(probe.readable)
    end
  end
end
