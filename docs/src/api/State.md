# State

```@autodocs
Modules = [GBGHomogeneousTurbulence.State]
Order   = [:module]
```

## The state

The state holds the evolving fields a run advances, in spectral representation (the single source of
truth) and the evolving state of any forcing that carries one. The physical representations are recovered from it with the source-preserving four-argument form of
[`to_physical!`](@extref GBGPeriodicFields GBGPeriodicFields.Fields.to_physical!), and the vorticity
with [`vorticity_physical!`](@ref) — see [Observables](Observables.md).

```@docs
ResolvedFields
```

## Random initial conditions

Seed a large-scale-peaked, dealiased, rescaled random solenoidal velocity, or a mean-zero scalar.

```@docs
random_solenoidal_velocity_spectral!
random_scalar_spectral!
```

## Persistence

The state persists to HDF5 as one self-describing group holding the fields in spectral representation and the forcing states, available once `HDF5` is loaded.

```@docs
write_state
read_state
```
