# Stages v2: hand-off to Game

Branch `ui-tempest`. The art is made by `tools/art/stages/build_stages_v2.py`, and its run writes `art/stages/<id>/`. It uses the same format as `docs/handoff/stages-wiring.md`. This is art only, apart from the causeway's geometry (see below).

| id | name | geometry main (world px) | main.png at | lift |
|---|---|---|---|---|
| causeway (new) | The Drowned Causeway | **[0,200,480,240]**, ledges [[0,200],[480,200]] | [0, 373] | 27 |
| colosseum | Colosseum at Sunset | [90,200,390,240] (unchanged) | [180, 389] | 11 |
| fjord | Frozen Fjord | unchanged | [180, 379] | 21 |
| temple | Temple of the Sun | unchanged | [180, 381] | 19 |
| castle | Castle of Blossoms | unchanged | [180, 385] | 15 |
| pyramid | Serpent Pyramid | unchanged | [180, 390] | 10 |

For Game to do:
- **The layers:** far.png (the whole painting, platform included), then the particle tile, then main.png (the platform cut from the same painting, so it covers the far exactly). Read them in order from each stage.json. There is no mist layer any more.
- **The platform's top has depth.** main.png starts `lift` px above the collision line, so the fighters stand mid-deck. The `at` values above already include it.
- **The causeway is new.** Add `causeway` to StageView.IDS.
- **The causeway is a walk-off map.** Its floor runs to both screen edges, and it is the only one: the owner wants it "for variety". The colosseum, fjord, temple, castle and pyramid keep their ledges at [90,200,390,240]. This is a rule change for Game to wire. Its geometry is in its stage.json; the blast zones and the edge ledges are Game's call.
- **Leftovers:** near.png in the old stage folders is no longer referenced and can be deleted. Godot will create the .import files for the new PNGs.
