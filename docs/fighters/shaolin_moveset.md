# The Shaolin: moveset

A light monk with one long staff. Data: `content/moves/staff.json`, `content/fighters/monk.json`.

**His idea: the staff has two ends.** When a tilt lands, press Attack again and the other end follows. His hits start slowly and
then snap out. He is light (84) and flies early.

| Press | Move | Hits on frame | Damage |
|---|---|---|---|
| Attack, three times | palm, staff's low end, thrust | 5, 6, 7 | 2, 2, 5 |
| Forward tilt, then Attack | thrust, then the other end | 10, then 7 | 7 to 8, then 6 |
| Up tilt, then Attack | turn overhead, then the other end | 7, then 7 | 6, then 7 |
| Down tilt, then Attack | low sweep, then a lift | 6, then 8 | 5, then 6 |
| Attack while running | flying kick | 10 | 10, late 6 |
| Forward smash | the staff comes down | 17 | 11, the end 17 |
| Up smash | handstand kick on the staff | 14 | 15 |
| Down smash | seated, both ends | 12 | 12 |
| Neutral air | the staff turns round him | 7, 12, 17 | 3, 3, 5 |
| Forward, back, up, down air | | 10, 11, 8, 15 | 9; a kick, 12, late 8; 8; 12 |
| Throws: forward, back, up, down | | | 7, 8, 7, 6 |

**Special: the Golden Whirl.** Hold to gather, let go to whirl: 8.5 % at once, 16.5 % full (a second and a half). He is steered, a press
lifts him a little and makes it last longer, four times at most. Small blows keep the foe with him, the last throws up and out; steering
away takes the foe out of it. Then he is open for nearly a second. Five in each life; gathering costs none, shield or a roll gives it up.

**Side Special: the Golden Ghosts.** He stays where he is and thrusts his palm: four golden ghosts step out in front of him and the last one
shoves, 13 % at its palms and 10 % closer in, low and far. At the palms a shield slides far back. In the air it draws him a little forward, once
until he lands, and he can take the ledge.

**Chi Aura.** From 170 % damage until that life ends he deals double knockback and takes double knockback (`aura_from`, `aura_launch` in his
file). Two auras do not add up. Throws and what he throws count too. Blows that lead into the next (jabs, the first half of a tilt, by
whoever strikes) and moves with a fixed knockback, which only hold a foe for the next hit, stay as they are; so do damage, shields and shield pushes. None in a decider or a stamina match. Gold light circles him while it lasts.

**Up Special.** The staff spins overhead like a fan and lifts him. Hold Special to sink slowly. He can do nothing more until he lands.

**Down Special: the Slide.** Feet first along the floor, a third of the deck, 6 %, under what flies at his head; it always stops at the edge.
Press again for a flying kick with both feet, 8 %, which can carry him over the edge. In the air he dives down ahead, foot first, 9 %: he
bounces off whom he hits, and has it once until he lands or is hit. Off the stage it ends by itself and leaves him his jump and his staff.
