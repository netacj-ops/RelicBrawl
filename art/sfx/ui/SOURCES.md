# UI and match-flow sound sources

Made by tools/art/sfx/make_ui_sfx.py: tones synthesised in numpy (drums, gongs, crowd, room tail; no source) layered with these CC0 samples (https://creativecommons.org/publicdomain/zero/1.0/), the same packs as art/sfx/SOURCES.md.

| sound | pack | file | licence |
|---|---|---|---|
| ui/chip_blocked | Kenney Impact Sounds (kenney.nl) | impactWood_light_001.ogg | CC0 1.0 |
| ui/chip_blocked | Kenney Impact Sounds (kenney.nl) | impactWood_light_003.ogg | CC0 1.0 |
| ui/chip_drop | Kenney Impact Sounds (kenney.nl) | impactMining_001.ogg | CC0 1.0 |
| ui/chip_drop | Kenney Impact Sounds (kenney.nl) | impactPlate_light_004.ogg | CC0 1.0 |
| ui/chip_lift | Kenney RPG Audio (kenney.nl) | handleCoins.ogg | CC0 1.0 |
| ui/game | Kenney Impact Sounds (kenney.nl) | impactBell_heavy_001.ogg | CC0 1.0 |
| ui/ko_glint | RPG Sound Pack, artisticdude (opengameart.org/content/rpg-sound-pack) | metal-ringing.wav | CC0 1.0 |
| ui/menu_back | Kenney Impact Sounds (kenney.nl) | impactWood_light_002.ogg | CC0 1.0 |
| ui/pause_out | Kenney Impact Sounds (kenney.nl) | impactPlate_light_002.ogg | CC0 1.0 |
| ui/ready | Kenney RPG Audio (kenney.nl) | drawKnife2.ogg | CC0 1.0 |
| ui/stock_pop | Kenney Impact Sounds (kenney.nl) | impactPlate_light_000.ogg | CC0 1.0 |
| ui/versus_slam | Kenney Impact Sounds (kenney.nl) | impactMining_003.ogg | CC0 1.0 |

`storm_pass.ogg` and `storm_drift.ogg` (the cloud transitions, view/transition.gd) use no sample: band-passed noise made in numpy by `tools/art/sfx/make_storm_sfx.py`.

`camp_*.ogg` (the night at the select's camp, view/camp_sound.gd), by `tools/art/sfx/make_camp_sfx.py`: `camp_night` nri-Cricket.mp3 and `camp_owl` nri-SpottedOwlYOSE.mp3
(US National Park Service, public domain), `camp_clink` Kenney RPG Audio metalPot1.ogg and metalPot3.ogg (CC0 1.0), `camp_voices` lines spoken by Kokoro (Apache 2.0), muffled;
`camp_fire`, `camp_horse`, `camp_whoosh` and the wind in `camp_night` use no sample.
