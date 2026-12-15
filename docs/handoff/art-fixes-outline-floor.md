# Art fixes: the Gladiator's grab outline, and lying poses in the floor (2026-12-15)

Two pre-approved bug fixes (the owner: "any fixes just make then no ask"). 0 credits, no new drawings, no code in
core/ or view/. Patch: `D:/RelicBrawl-work/scratch/art-fixes/art-fixes.patch` (git diff --binary against 145a78b;
`git apply --check` passes on cb883de).

## 1. The Gladiator's grab and throw cells had no dark outline

Cause: his grab drawings are on black. `redraw.cut` flood-fills the background from the border at tolerance 40, so
his near-black outline went with the background (edge brightness 116-132; his jab and fsmash: 36).

Fix:
- `redraw.cut(im, tol=40, holes=False)`: the tolerance is now a parameter, and `holes=True` also cuts background-colour
  blobs at least 7 px thick that the figure encloses (the gap between arm and body). The defaults are unchanged.
- The 23 cells in `art/reference/gladiator/grab_a/` and `grab_b/` were re-cut at tol 20 with holes on, at the same
  scale and place as before (both cuts measured in drawing px; every box within 1 art px of the old one, feet on the
  same row). `grab_b/draw_18` has its own alpha and was left as it was.
- Strips repacked with `grabstrips.py`. Edge brightness now 49-86.
- The Ronin's grab set was checked: edges 33-72, already outlined, unchanged (his strips come out byte for byte the same).

## 2. Lying poses sank into the floor

Cause: knees, backs and feet in the lying drawings were drawn 2 to 16 art px below the floor row.

Fix: `strips.lift(strip)` raises each cell whose drawing reaches below the floor until its lowest pixel is on the
standing feet's row (box bottom 143). Raise only: a cell already above the floor stays where it is. It runs for
`strips.LIE` = knockdown, down_wait, getup, getup_attack, getup_roll_f, getup_roll_b in `strips.py`, and for
`stooled` in `grabstrips.py`, so a later repack keeps the fix. The shipped strips were lifted in place with the same
function (not repacked: the cells in art/reference no longer match every shipped strip). Worst sink before:
Gladiator 12 px (getup_attack, stooled), Ronin 16 (getup_roll_f, stooled). After: 0 for every cell.

Not Grok's frames: only the current strips' cells are moved; no drawing is added or changed.

## Proof

`D:/RelicBrawl-work/scratch/art-fixes/`:
- `gladiator_grab_before_after_1.png`, `_2.png`: each grab cell, old left, new right.
- `holes_check.png`: three drawings next to their new cells on green (the cut holes show green).
- `lying_before_after_gladiator.png`, `lying_before_after_ronin.png`: every lying strip before and after on the floor line.
- `tests.log`: the full test run on 145a78b + this patch: 588/588 passing.

Not changed: rolls (roll_f, roll_b), held, and dsmash cells that dip a few px; manifests (`<fighter>.json`); timings.
