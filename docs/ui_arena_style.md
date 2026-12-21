# Arena style (ui-tempest, 2026-12-18): the shared look for menus, panels and plaques

Status: **owner-approved (2026-12-18: "It looks good"). The shared style for all menus.** He first asked for
"more colisium sand greek rome theme"; this is that pass. Reference screen: `select16_arena.png`.

Source: `tools/art/ui/arena_art.py` draws every piece (PIL, no image model) into `art/ui/arena/`.
Screen: 960 x 540, nearest-neighbour scaling only. Everything is drawn at 1x; no blur, no soft gradients (tones step by 5-6).

## Freeform scenes (the owner, 2026-12-18; this comes before any rule below that disagrees)
"to many compartments it should look more freeform and unique to this game"; "Don't use those frames anymore"; "just use
the 3d causeway map for the select"; "Make the field more like a glow from the ground"; of the select built on these: "Yes".

- **No frames, cards, gates, arches or pillars on any screen.** The fight's own stage is the scene (`StageView`), and
  what is live sits straight on it. No painted backdrop, no second set of plates.
- **A fighter stands on the stage's floor** in `Tempest.field(on, feet, colour, t, since, big, front)`: a ring cut in the
  stone, his colour pooled in it, a dithered glow rising round him and fading by his head, his shadow. Call it twice,
  behind him and (motes) in front. Dim (40%) while he is choosing, full when locked in, up in a quarter second.
- **Colour means who:** the player's colour, or the team's in a team match. A CPU is pale steel, `Tempest.CPU_LIGHT`.
- **His name** is on a plaque under his feet, `Tempest.plaque(on, r, ready)`: bronze when ready, bare stone while choosing,
  his coin on its left end. Status under it is plain outlined pixel text, never a boxed tag.
- **Rosters and lists float on the scene:** busts cut out with no tile behind them, names under them in the 5x7 font.
  Every fighter is in full colour, in the game or not yet (the owner, 2026-12-21: "Put them in full color"). One not in
  the game yet has a paler name, says SOON under a chip and refuses it (the chip shakes its head). Text over the sky keeps 4.5:1 and a 1 px dark shadow.
- The pieces are baked by `tools/art/ui/causeway_art.py`. Reference: the fighter select (`view/fighter_select.gd`).

## Palette
Darkened 2026-12-18 (the owner: "the characters selection and stuff should be put in darker colours"): the stone sits at
dusk, deep and a little plum, like the causeway and the archway side plates. Bronze, gold, crimson and the player
colours are unchanged, so they carry the light. Text on stone is cream or gilt, 4.5:1 or better; never dark ink.

| Use | Hex |
|---|---|
| Dusk stone, the face of cards and panels | `#3e3032` |
| Stone highlight (arch rings, where torchlight catches) | `#624e48` |
| Title lintel stone | `#382a2d` |
| Arena wall, dark (behind grids and lists) | `#1e171c` |
| Inactive / empty panel | `#261e21` |
| Sealed block (locked) | `#2a2124` |
| Marble relief (until 2026-12-21, a fighter not in the game yet): dark to light | `#2c2629` to `#7c736e` |
| Bronze trim, bright / dark | `#be863a` / `#543618` |
| Bronze plaque face | `#785024` |
| Plaque lettering (gilt) | `#fadc96`, shadow `#28180c` |
| Gold (focus, held, READY) | `#ecc46e` |
| Crimson cloth | `#7c1c20`, fold `#62141a`, lit edge `#a02c2c` |
| Title on the lintel | gilt `#fadc96`, shadow `#140c0c` (9:1 on the slab) |
| Arena sand | `#96764e` |
| Torch glow (added, never flat) | `#ff963c` at up to 34% |
| Text on dark / quiet text | cream `#efe6d6` / muted `#b3a8b8` (the game's Tempest.CREAM, MUTED) |
| Backdrop | the game's menu plate, unchanged (plum dusk) |

## Fonts (the game's own)
- Cinzel Bold: titles 22, card names 19, buttons 16, seals and READY 10-11, tile names 8.
- Alegreya: hints 13, sub-lines 14.
- Carved text: the letter in its ink, plus the same letter 1 px down-right in the highlight (on stone) or shadow (on bronze).

## Rules
- **Stone:** low blotch, fine grain, stepped tones. Bevel: 1 px lighter on top and left, 2 px darker on bottom and right.
  Ashlar joints every 20-22 px, verticals staggered every 48 px, at 74-78% of the stone. A few hairline cracks; none behind text.
- **Panel** (settings and dialogs only, never round a fighter): a sandstone slab with joints and a 1 px bronze outline (bright if active, dark if not), 1 px near-black outside it.
  Lists and grids sit on the dark wall panel instead.
- **Plaque:** bronze face, 1 px dark bronze edge, an inner 1 px lighter line (only when taller than 14 px), gilt carved lettering.
  Names and labels go on plaques; never plain text on busy stone.
- **Button:** unfocused is dark stone `#4a3a30` with a dark bronze edge and cream carved text. Focused is a plaque with a gold outline.
  No glow, no flash; the focus sweep the menus already have is enough.
- **Greek key:** a 7 px strip (6 px repeat), bronze on dark. Use under the title and at a panel's foot, nowhere behind text.
- **Laurel:** a small gilt wreath, open at the top. Radius 13 beside titles, 7 beside a sub-line, 10 on a banner. At most two per panel.
- **Banner:** crimson swallowtail on a bronze rod, two fold lines, one gilt laurel. Only in empty margins, never over content.
- **Seat / showcase:** no gate any more: the fighter on the stage in his own light (Freeform scenes, above).
- **Seal:** the player's colour as a wax blob with his tag pressed in (P1, CPU), top-left of his panel.
- **Coin / token:** beaded bronze rim, player-colour enamel, struck number. Radius 11 at rest, 15 with a drop shadow when held.
- **Not in the game yet:** full colour, a paler name, SOON under a chip (Freeform scenes, above). **Locked:** travertine block with a carved "?".
- Keep effects subtle: nothing animates loudly, no spokes, no props beyond the banners.

## Motion (owner, 2026-12-18: "No use the pixleFX skill so it's pixel type transitions")

All UI motion is pixel motion. The transitions spec (`overhaul/samples/TR/TRANSITIONS_SPEC.md`) uses the same terms.

1. **Effects are real pixelfx frames**, not code that imitates them: pixelfx (patch-gg/pixelfx, MIT) rendered by
   agent-sprite-forge's `fx_pixelfx.py`, cut and recoloured to this palette's ramps (sand `#4e4436..#efe4c8`, gold
   `#6a4a18..#ffffff`, ember `#6e1a1a..#ffffff`). Its CREDITS file ships beside the sheets.
2. **Held drawings.** A drawing lasts `TICKS = 2` game frames (30 a second). No Tween, no curve, no easing between pixels.
3. **Whole pixels at integer scale.** Positions come from a table (8 px: 8, 5, 3, 1, 0; 6 px: 6, 4, 2, 1, 0; 4 px: 4, 2,
   1, 0). Nothing scales or rotates.
4. **No fades or blur.** Things appear by an ordered (Bayer) dither in held steps (keep 0.25, 0.5, 0.75, 1) or by a
   hard cut. Light changes by swapping between dithered levels, never by alpha.
5. **Subtle, no flashes.** White first frames of an effect are cut. Idle motion is a torch level change every 4 frames
   and a few embers; nothing blinks.

Motion tokens (frames at 60 fps; `Tempest.Motion`): `TICKS 2`, `PRESS 6`, `PANEL_IN 8`, `PANEL_OUT 6`, `CARD 12`,
`DITHER 8`, `BLOCKS 24`, `IRIS 32`, `SHAKE [3, -3, 2, -2, 1, -1]` px (a refusal, one drawing each).

On the select (`art/ui/arena/fx`, built by `tools/art/ui/arena_fx.py`):

| Moment | Frames | Source |
|---|---|---|
| Chip drops on a tile | `chip_drop` 9 cells of 52 px: a ring of sparkles; the chip reaches its dock in 3 held steps | pixelfx pickups/collect-burst, gold, flash cut |
| Chip lifts | the first 4 cells of `chip_drop`; in the hand it rides 1 px up and down, half a second each | same |
| Fighter appears on the causeway, or is picked | `gate_dust` 12 cells of 135 x 40 at his feet | pixelfx impacts/heavy-landing, sand, white cut |
| Embers | `motes` 40 cells at 2x, 6 frames each | pixelfx weather/fireflies, ember, night keyed out |
| Fighter locked in | `field`: 5 cells bring the glow up (3 frames each), then 12 cells loop, 5 frames each | code-drawn (`causeway_art.py`) |
| Drop refused ("coming soon") | the chip shakes `SHAKE`, whole pixels | code (positions only) |
| READY TO FIGHT | a crimson cloth unrolls in ten 43 px folds, one a drawing; then the words, cut in | code (positions only) |

## In code later
The game's shared UI file is `view/tempest.gd` (ui-tempest owns it). When the owner approves, the palette and the
panel/plaque/button boxes go there as constants and StyleBoxes, so every screen reads one file.
