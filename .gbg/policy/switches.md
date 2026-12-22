<!-- gbg:managed begin v2.9.1 — rewritten by `gbg sync`; do not edit -->
# What GBGHomogeneousTurbulence has switched off

Each entry names a rule this package does not hold itself to, and why. A rule listed
here is read as the entry states it.

- `RULE.GIT.TRACKED` — the TurTLE reproduction scripts the Validation page points at, so a reader of the published comparison can rerun it from the repository (the owner, 2026-10-05 and 2026-10-08) (`validation/**`)
- `RULE.GIT.TRACKED` — the parked reference-law module Phenomenology — its source, tests and pages kept whole, loaded and built by nothing, in the layout of the standalone package it becomes when extracted (the owner, 2026-10-16, decision 113) (`parked/**`)
- `RULE.GIT.TRACKED` — leaves the validation folder out of GitHub's language count (the owner, 2026-10-20) (`.gitattributes`)
- `RULE.GIT.TRACKED` — builds the documentation as one PDF on demand, from the pages and setup of docs/make.jl, which nothing else calls (the owner, 2026-12-18) (`docs/make_pdf.jl`)
- `RULE.DOC.JULIA_MANUAL` — the owner's own worked example, which uses `do` blocks without the manual link (the owner, 2026-10-20) (`docs/src/examples/two_peak_scalar_mixing.md`)
- `RULE.TEX.SPACING` — the owner's own worked example, whose plot title is a LaTeX string in Julia code that the page never renders as mathematics (the owner, 2026-10-21) (`docs/src/examples/two_peak_scalar_mixing.md`)
- `RULE.TEX.NO_HSCROLL` — the owner's own worked example, maintained by hand: its code is the code the owner runs, kept in the owner's layout even where a line scrolls (the owner, 2026-12-16) (`docs/src/examples/two_peak_scalar_mixing.md`)

Rules this package adds for itself, which are nobody else's:

- `lamb_sign` — The Lamb vector is ω × u; u × ω is its negation.

<!-- gbg:managed end -->
