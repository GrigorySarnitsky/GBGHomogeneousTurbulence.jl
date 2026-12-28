# To GBGPeriodicFields: no allocating error path in the point kernels

Status: approved by the owner on 2026-12-28 and sent to the GBGPeriodicFields session the same day.

## What is asked

`_locate` in `src/Interpolation.jl` calls `floor(Int, continuous_index)`. Replace it with a conversion
that cannot throw, for example:

    cell = floor(continuous_index)
    return unsafe_trunc(Int, cell), continuous_index - cell

## Why

`floor(Int, x)` can throw an `InexactError`, and constructing it allocates. When a kernel contains an
allocation, AMDGPU.jl prints "Global hostcalls detected!" and starts a permanent host task, which polls
and sleeps 10 ms between polls with `Libc.systemsleep`, blocking its thread. Julia starts with one
default worker thread, and `AMDGPU.synchronize` spawns tasks on the same pool, so its longer waits are
held up behind the sleep while the GPU is idle.

The owner's Lagrangian measurement at 128³ with 10⁶ tracers and `LalescuSpline(6)`, on the RX 7900 XTX,
took 945 s started with plain `julia` and 156 s with `julia -t 4`.

## What was checked, and what was not

On the CUDA machine, without an AMD card, by compiling for `gfx1100` with AMDGPU 2.8.0 and PF 0.1.1:

- `_interpolate_kernel!` and `_anterpolate_kernel!` both contain the allocation; with the lines above
  neither does. In the first, the emitted code shows it inside the constructor of `InexactError`.
- `floor(Int, x)` alone contains it; `unsafe_trunc`, `mod`, `÷` and `_axis_weights` do not.
- Old and new lines agree bitwise on 10⁷ random finite coordinates in each of `Float32` and `Float64`.
- With such a polling task running, spawning a task and waiting for it took 10.1 ms with plain `julia`
  and 0.002 ms with `-t 2`.

Nothing was run on an AMD card with the change. That the polling is what costs the time is inferred from
the source, the CPU measurement and the effect of `-t 4`.

## What to test on the AMD machine

In a fresh session started with plain `julia` (one default worker thread), time repeated `interpolate!`
calls, each followed by a `synchronize`, at 10⁶ points, before and after the change. After it the warning
should be gone and the time should match that of `julia -t 4`. A session in which any kernel has already
started the polling task stays slow, so each case needs its own process.

## For PF to decide

- **Non-finite coordinates.** Today they raise an error. With the lines above a gather returns `NaN` for
  that point, and a scatter writes `NaN` into some nodes of the field, both silently. For HT this means a
  diverged tracer would no longer stop a run.
- **The same pattern elsewhere.** `_spectral_shell_bin_kernel!` and `_physical_shell_bin_kernel!` in
  `src/Reductions.jl` use `round(Int, …)`, which on its own compiles to the same allocation; the two
  kernels were not compiled whole. The two window kernels that also call `_locate` were not compiled
  either.
