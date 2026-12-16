# Work queue

## From the last review


## API shaped by the tests (review of 2026-11-14)

Pieces of the package that a run through `Simulation` never needs and only the tests exercise.
Each needs a ruling: remove it, or name the real use it serves.

- `VarianceController`'s fallback turnover time, from a placeholder value, reached only when the
  controller is built directly on a domain (`src/Forcing.jl:853`).
- `new_tensor_field_spectral`: exported, called by nothing but three tests.

## Code the owner asked for













