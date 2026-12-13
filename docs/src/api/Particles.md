# Particles

```@autodocs
Modules = [GBGHomogeneousTurbulence.Particles]
Order   = [:module]
```


## The tracer set

A tracer set holds the tracer positions and a selectable interpolation scheme, trajectory *state*
only; an accessor reads its unwrapped positions.

```@docs
Tracers
```

```@docs
unwrapped_positions
```

## Sampling at the particles

Read any physical field at the particle positions, for the Lagrangian statistics.

```@docs
interpolate_at_particles!
```

## Point-value buffers

Allocate the point-value `out` for [`interpolate_at_particles!`](@ref GBGHomogeneousTurbulence.Particles.interpolate_at_particles!) — a
[`VectorPointValues`](@extref GBGPeriodicFields GBGPeriodicFields.Points.VectorPointValues) for the
velocity, a [`ScalarPointValues`](@extref GBGPeriodicFields GBGPeriodicFields.Points.ScalarPointValues)
for the scalar.

```@docs
new_vector_point_values
new_scalar_point_values
```

## The trail of a quantity

A trail keeps the last few samples of one quantity at the particles, with their times, for its
time derivative along the trajectories. A run keeps one for the velocity, read through
[`velocity_at_particles_trail`](@ref GBGHomogeneousTurbulence.Cache.velocity_at_particles_trail); a
caller keeps one for any other quantity.

```@docs
ParticleTrail
```

```@docs
time_derivative!
time_derivative
```

## The traversal order

A traversal order is the order, chosen for memory locality, in which sampling visits the tracers;
the sampled values are bit-identical with or without it. A run
builds and refreshes it for you (the `traversal_mode` of a [`ParticleTracking`](@ref GBGHomogeneousTurbulence.SimulationRun.ParticleTracking)); the type and
its rebuild verb are here for a caller refreshing on a chosen
cadence from a [`run!`](@ref GBGHomogeneousTurbulence.SimulationRun.run!) callback.

```@docs
ParticleTraversal
```

```@docs
rebuild_traversal!
```

## Wiring tracers into a run

Give [`Simulation`](@ref GBGHomogeneousTurbulence.SimulationRun.Simulation) a [`ParticleTracking`](@ref GBGHomogeneousTurbulence.SimulationRun.ParticleTracking)
and the run carries a tracer set: [`advance!`](@ref GBGHomogeneousTurbulence.SimulationRun.advance!) moves it every iteration and records the velocity
there, so the reads below are current between iterations.

```julia
sim = Simulation(grid_points_per_axis = 64,
                 particles = ParticleTracking(number_of_particles = 4096))
warmup!(sim)
advance!(sim)

point_positions(sim.tracers.positions)     # one row per tracer, via GBGPeriodicFields
trail = velocity_at_particles_trail(sim.cache)   # throws if the tracers moved since it was stored
trail[0].value                             # the velocity at each tracer at the newest sample's time, trail[0].time
out = new_vector_point_values(sim.tracers)   # allocate once, then reuse
interpolate_at_particles!(out, velocity_physical(sim.cache), sim.tracers)
```

## Persistence

These functions persist a tracer set and a trail in HDF5, each as one self-describing group, once `HDF5` is loaded.

```@docs
write_tracers
read_tracers
```

```@docs
write_trail
read_trail
```
