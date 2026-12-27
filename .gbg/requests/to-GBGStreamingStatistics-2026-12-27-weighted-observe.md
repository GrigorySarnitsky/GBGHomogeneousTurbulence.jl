# To GBGStreamingStatistics: `observe!` takes a `weight`

Status: approved by the owner on 2026-12-27 and sent to the GBGStreamingStatistics session the same day.

## What is asked

A keyword `weight = 1` on `observe!(summary::Histogram1D, batch)`: one number for the whole batch,
which adds `weight` instead of 1 to a sample's bin count, and `weight` times each power of its offset
from the bin center to the power-sums. In the terms of SS's own docstrings, it folds the batch in as
the scaled summary that a weighted `merge!` adds, without a second summary:

    observe!(pdf, values; weight = Δt)

A weight other than 1 needs a summary built with `count_type = Float64`, as `scale!` and a weighted
`merge!` already do.

## Why

The owner wants time-averaged PDFs of the velocity, acceleration and hyperacceleration along
Lagrangian trajectories, filled at every step of a simulation. The step is adaptive, so each step's
batch has to count in proportion to the time it represents. Observing every step without weights
biases the PDF, because steps are shorter when the flow is fast: on two 128³ runs the second moment
of the acceleration came out 0.6 and 0.8% too high, and its fourth moment 1.1 and 2.1%.

## What works today, in SS 0.1.2

    scale!(pdf, 1 / Δt)
    observe!(pdf, values)
    scale!(pdf, Δt)

This is correct. Over 5000 batches of 3×10⁶ `Float32` samples on an RTX 5070 Ti it agrees with a
weighted `merge!` of a second summary to 8e-15 in the counts and 2e-9 in the power-sums (largest
difference over largest value), and the two `scale!` calls add about 2% to the time of one `observe!`
with 30 000 bins. So the request is about the call saying what it does, not about speed, and nothing
in HT waits for it.

## For SS to decide

- **The sample size.** The total count is then the summed weight, not a number of samples, and the
  automatic bandwidths read it as `n`. This is already so after `scale!` or a weighted `merge!`; a
  weighted `observe!` makes it easier to meet, so its docstring may need to say it.
- **`observe_pairs!`.** The same keyword would fit there. HT has no use for it now and does not ask
  for it.
