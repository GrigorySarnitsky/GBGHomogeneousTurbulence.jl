# To GBGCodingTools: RULE.TEX.NO_HSCROLL names its target width, and says what it forbids

Status: approved by the owner on 2026-12-16 and sent to the GBGCodingTools session the same day.
Answered by GBGCodingTools 2.8.1 the same day: items 1 and 3 in the rule's text; item 2 not built.

## How it was found

HT's documentation review 2026-12-14-02 filed finding 02-140 under `RULE.TEX.NO_HSCROLL` against five
display formulas: two that join a pair of equations with `\qquad`, and three that set a pair side by
side in the two columns of `aligned`. The reader agent's own wording conceded that each pair "fits at
desktop width" and argued that it "scrolls on a narrow viewport". The rule names no width, so the
agent chose one. The owner ruled that the GBG sites target the desktop only.

## What is asked

1. **The rule names its target.** The statement says what "no horizontal scroll" is measured
   against: the desktop page, at a stated window width, and below that width a scroll is out of
   scope. The width is a number, not a phrase. One measurement already exists: HT finding 01-051,
   in headless Chromium, found that a 1400 px window gives an 816 px article, whose code column holds
   about 91 monospace characters. Every GBG site that uses the same Documenter theme shares it.

2. **A program check in place of the reader.** That same finding's agent did the mechanical
   version: load each built page at the stated width and flag every code block or display whose
   `scrollWidth` exceeds its `clientWidth`. With it, the rule is decided by measurement, it reports
   a stated denominator ("CLEAN over N blocks on M pages"), and no reader can bring its own
   viewport into it again.

3. **The `\quad` sentence says exactly what it forbids.** The `why` reads "Never pack several
   equations on one line behind `\quad`." The owner reads it literally: `\quad` is named, `\qquad`
   is not, so two equations joined by `\qquad` that fit the desktop width are allowed. If the
   sentence means to forbid `\qquad` as well, or any packing at all, it has to say so explicitly;
   if it means only that packing must not cause a scroll, item 2 already covers that, and the
   sentence can say that instead.

## What HT did

Under 2.8.1, measured in headless Chromium at a 1400 px window, none of the five displays of
finding 02-140 scrolls (the widest, `ABM`'s, is 429 px of a 788 px column). The owner answered the
finding "not a defect" on 2026-12-16.
