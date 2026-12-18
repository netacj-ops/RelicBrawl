# The Ronin: moveset

The second fighter. A wandering samurai with one long katana held in both hands, and no shield.
Data: `content/moves/katana.json`, `content/fighters/ronin.json`. Test report: `docs/fighters/ronin_check.md`.

## In one minute

**His idea: the tip of the blade.** Every cut has two parts. The blade (close to him) is a light hit. The tip
(the last part of the sword) is a heavy hit: more damage, a longer freeze, and it sends far. The tip only lands
when the blade does not touch, so he wants his opponent at exactly sword's length: too close and his hits are
weak, too far and he misses.

| | Gladiator | Ronin |
|---|---|---|
| Style | Brawler behind a shield, chops down from above | Spacer, low two-handed cuts that sweep and rise |
| Run speed | 3.7 px a frame | 4.4 px a frame (19 % faster) |
| Weight | 100 | 90 (a finishing hit knocks him out about 7 % earlier) |
| Reach of the main poke (forward tilt) | 43 px | 59 px |
| Reach of the forward smash | 47 px | 62 px (he also steps in) |
| Hit up close | Strong everywhere | 10 to 25 % weaker than the Gladiator's |
| Hit at the tip | (no tip) | A third to a half more damage than his blade; 5 to 30 % more than the Gladiator |
| Jab | Hits on frame 4 | Hits on frame 5, but reaches 17 px further |
| After a ground move | Free a little sooner | Free 1 to 4 frames later (his down smash is the one exception) |

**Good at:** keeping you out, running you down, ending a stock early with a tip hit (forward smash tip: KO
at 105 %; the Gladiator's best forward smash: 120 %), poking a shield safely with the tip of his forward tilt.

**Bad at:** fighting chest to chest (his near hits KO very late: forward smash 138 %), taking hits (light),
missing (longer recovery), and his smashes are easier to punish on shield than the Gladiator's.

**Balance today:** 40 CPU matches against the Gladiator ended 7 to 33. With a test CPU that also stands at
tip range: 19 to 21. Every rule the Gladiator's moves must pass, the Ronin's pass too, but for the four below.

## His moves in plain words

| Move | What he does | What it is for |
|---|---|---|
| Jab (3 hits) | Two short cuts, then a thrust | The third hit's tip knocks away (6 %); the first two set it up |
| Forward tilt | A step and a level cut | His main poke. Blade 8 %, tip 11.5 % and safe on shield |
| Up tilt | An arc from in front, over his head, to behind | Stops jumps. The tip is high above him, so it only hits someone in the air |
| Down tilt | A fast low cut at the shins | His quickest safe move, sends low and away |
| Dash attack | A running draw cut that carries him forward | Catches landings from far. The tip is at the far end |
| Forward smash | He steps in and cuts through | His finisher. Blade 12 %, tip 16 %. The longest reach in the game so far |
| Up smash | A rising cut from the ground to straight up | Tip KOs at 102 %. Best against someone falling onto him |
| Down smash | A low sweep in front, then behind | The fastest smash (frame 7). The back hit is the stronger one |
| Neutral air | Two quick cuts, front then back | Covers both sides while he jumps in or out |
| Forward air | A falling cut in front of him | His main air poke, tip 11 % |
| Back air | A downward cut behind him | The tip spikes (meteor, angle 280, frames 8-9); the blade sends at 40 |
| Up air | An arc above his head | Keeps a launched fighter in the air |
| Down air | A stab straight down | Slow. The very tip, on its first two frames, spikes downward |
| Getup attack | A cut behind, then in front, as he rises | Same timing as the Gladiator's (a shared rule) |

Getting up, both getup rolls, the ledge moves, shield, rolls and dodges use the same timings as the Gladiator
(they are game rules, not per fighter). He gets his own drawings for all of them.

## Grab and throws

In `katana.json` under `grab`: Marth's grab timing and pummel, the boxes a little longer than the Gladiator's.
The up throw is his combo throw (a low, near-vertical launch an up air can follow).

| Grab | Grabs on frames | Length |
|---|---|---|
| Standing | 5-6 | 34 |
| Dash | 8-9 | 42 |
| Pivot | 9-10 | 37 |

Pummel: 1.3 %, 6 frames.

| Throw | Damage % | Released on | Length | Launch (angle, base/growth) |
|---|---|---|---|---|
| Forward | 6 | 13 | 32 | 40, 70/55 |
| Back | 7 | 15 | 38 | 135, 75/60 |
| Up | 5 | 11 | 32 | 88, 60/45 |
| Down | 4 | 17 | 40 | 80, 60/50 |

The parry (drop the shield just as a hit lands on it) is a game rule, the same for both fighters.

## Not in this version of the game (design only, for wave 2)

He has no specials and no trait yet. So that his kit is planned as a whole:

- **Trait, Iaijutsu:** a parry lets his next cut come out sheathed and faster. Reward for reading the
  opponent, fits a counter-fighter.
- **Neutral special, Draw cut:** hold to charge with the sword sheathed, release for one long cut. Tip only at
  full charge.
- **Side special, Flash step:** a short dash through the opponent with a cut. His way in and his way back.
- **Up special, Rising cut:** a climbing slash. Goes high, not far sideways.
- **Down special, Counter stance:** he waits; if hit, he answers.

## What I would like the owner to judge

1. Is "weak up close, strong at the tip" the feel you want for him? It is the main idea; everything else follows.
2. The sample GIF (next step): does he move like a samurai, and not like the Gladiator with a longer sword?

---

# The data

Frames count from 0 (Ultimate's own lists count from 1). Damage in percent. px = game pixels (the art is drawn
at 2 art px to 1).

## Body

| | Gladiator | Ronin | Ultimate reference |
|---|---|---|---|
| Weight | 100 | 90 | Marth 90, Roy 95, Ike 107, Sephiroth 79 |
| Walk speed | 618 (1.15 u) | 750 (1.40 u) | Marth 1.575 u |
| Dash (first burst) | 1037 (1.94 u) | 1205 (2.25 u) | Marth 2.255 u |
| Run speed | 943 (1.76 u) | 1125 (2.10 u) | Marth 1.964 u |
| Air speed | 647 (1.21 u) | 589 (1.10 u) | Marth 1.071 u |
| Jumps, gravity, fall speed | shared | shared | kept the same so the stage's platforms work for both |

Speeds are sub-pixels a frame (256 = 1 px); u = Ultimate's units (1 u = 2.092 px). He is faster than the
Gladiator on the ground and a little slower in the air, like Ultimate's sword fighters next to Mario.

## Moves

On every sword cut the blade is hitbox 0 and the tip hitbox 1; the lowest number wins when both touch.
"Free to act on" = the first frame he can do something else. Launch = angle (361 = the usual low angle),
then base knockback / growth with damage.

| Move | Hits on frames | Free to act on | Landing lag | Damage % | Launch (angle, base/growth) | Gladiator: hits, free, damage |
|---|---|---|---|---|---|---|
| jab1 | 5-6 | 19 |  | 2 | 361, 25/15; 180, 25/15 | 4-5; 18; 2.5 |
| jab2 | 5-6 | 19 |  | 2 | 361, 25/15; 180, 25/15 | 4-5; 18; 2.5 |
| jab3 | 6-7 | 34 |  | 4.5 / 6 (sweetspot) | 361, 50/50; 361, 55/75 | 5-7; 30; 5 |
| ftilt | 8-9 | 30 |  | 8 / 11.5 (sweetspot) | 361, 45/40; 361, 40/58 | 8-10; 26; 9 |
| utilt | 6-7, 6-9, 8-9 | 28 |  | 6 / 5 (late) / 9 (sweetspot) | 95, 45/55; 95, 40/55; 88, 40/85 | 6-10, 6-8; 25; 6.5 / 6.5 |
| dtilt | 6-7 | 20 |  | 5.5 / 8.5 (sweetspot) | 30, 35/40; 30, 35/60 | 6-8; 19; 6 |
| dash_attack | 12-14, 12-13 | 37 |  | 8 / 11 (sweetspot) | 50, 60/50; 45, 55/56 | 8-9, 10-11; 34; 9 / 6 (late) |
| fsmash | 13-14 | 47 |  | 12 (sourspot) / 16 (sweetspot) | 361, 60/48; 361, 40/58 | 14-17; 44; 15 (sweetspot) / 12 (sourspot) |
| usmash | 11-11, 12-13 | 45 |  | 10 (sourspot) / 14.5 (sweetspot) | 88, 55/75; 88, 45/82 | 11-15, 11-13; 42; 13 (sweetspot) / 11 (sourspot) |
| dsmash | 7-8, 14-15 | 41 |  | 8.5 (sourspot) / 12.5 (sweetspot) / 9.5 (back sourspot) / 13.5 (back sweetspot) | 30, 60/55; 30, 40/59 | 8-10, 16-18; 42; 11 / 12 (back) |
| nair | 5-7, 9-11 | 36 | 8 | 6 / 5 (late) / 8.5 (sweetspot) / 7.5 (late sweetspot) | 361, 35/50; 361, 30/50; 361, 30/72 | 5-8, 9-20; 38; 8 / 5 (late) |
| fair | 6-8 | 33 | 10 | 7.5 / 11 (sweetspot) | 361, 35/55; 361, 30/70 | 7-10; 34; 9.5 |
| bair | 8-10, 11-12 | 37 | 13 | 8 (sourspot) / 11 (meteor sweetspot, 8-9) / 8 (late tip, 10) / 6 (late) | 40, 35/60; 280, 20/80 | 8-11; 34; 11 |
| uair | 5-8 | 32 | 9 | 7.5 / 11 (sweetspot) | 80, 35/62; 85, 30/80 | 6-10; 30; 8 |
| dair | 11-12, 11-14 | 46 | 14 | 9.5 / 13 (meteor sweetspot) | 60, 30/68; 270, 20/85 | 12-16, 12-13; 44; 12 (meteor) / 9 |
| getup_attack | 18-19, 23-24 | 45 |  | 7 (back) / 7 | 48, 80/48 | 18-19, 23-24; 45; 7 (back) / 7 |

Steps: jab2 and jab3 slide him forward a little; the forward tilt steps on frames 4 to 7; the forward smash
steps about 10 px on frames 9 to 12, then stops for the cut; the dash attack carries him on frames 0 to 12.
Smash charge frames: forward 5, up 5, down 3.

## Reach and KO percent, against each other

Measured by the check tool in the real rules: the opponent stands at centre stage and does not steer the launch.

| Move | Ronin: reach | Ronin: KO % (blade / tip) | Gladiator: reach | Gladiator: KO % |
|---|---|---|---|---|
| Jab 1 | 54 px | | 37 px | |
| Jab 3 | 59 px | none / 163 | 47 px | none |
| Forward tilt | 59 px | none / 150 | 43 px | 191 |
| Down tilt | 39 px | none / 189 | 41 px | none |
| Dash attack | 93 px | 236 / 150 | 75 px | 223 |
| Forward smash | 62 px | 138 / 105 | 47 px | 178 near / 120 |
| Up smash | 22 px | 152 / (the tip only hits above him) | 31 px | 146 / 117 |
| Down smash (front, back) | 39 px, 39 px | 148 / 125, back 133 / 115 | 39 px | 137, back 131 |
| Forward air | 45 px | 250 / 140 | 44 px | 167 |
| Back air | 48 px | 219 / 236 (meteor) | 44 px | 128 |
| Getup attack | 46 px | 201 | 41 px | 190 |

The Ronin's KO numbers are against the Gladiator's weight (100) and the Gladiator's against the Ronin's (90):
that is how the two meet in a match.

On shield (frames the defender is free first; 5 or more means a jab punishes): his forward tilt is 2 at the
blade and safe at the tip, his down tilt is safe, his jab 3 is 11 / 9, his forward smash 14 to 17, up smash
24 to 27, down smash 19 to 29.

## Where the numbers come from

- Ultimate (ultimateframedata.com, frames counted from 1): Marth jab 5 (free on 25), forward tilt 8 (33),
  forward smash 10 (51), down smash 6 and 21 (55), forward air 6 (37, landing lag 10), back air 7 (39);
  his tipper does about a third to a half more damage than his blade. The Ronin keeps those proportions inside
  this game's own bands for sword moves (the same bands the Gladiator's moves are tested against), which sit
  a frame or two slower than Marth.
- The knockback numbers were set by hand calculation with the game's own launch formula, then measured.

## How it was checked, and what is not certain yet

`python tools/art/fighter_check/check.py ronin gladiator --matches 40` runs both fighters through the real rules
(a scratch copy with three one-line changes so each fighter reads his own moves and weight; the game itself
cannot load a second fighter yet, see `docs/pipeline/multi_fighter_proposal.md`). It checks the move file
against the timing bands, reach, KO percent, that no ground move is punished on hit, shield safety, the jab
chain, short-hop aerials, and plays CPU matches. Last run: 5 checks fail (bair's
280 meteor angle and the getup attack's radius 12 are outside the bands the tool was written with; a short-hop fair at 40 px touches on 1 frame, because frames 6-7 draw the
sword still raised; and the Gladiator's down smash sourspot is punished on hit by the Ronin).

Not certain:

1. **The game's CPU only attacks from 34 px or nearer**, where the Ronin is the weaker fighter. The 7 to 33
   result therefore says he loses clearly when he fights badly spaced; the 19 to 21 row uses a simple test CPU
   of mine that also attacks from his tip range. A person who spaces well may do better than both. The first
   knobs to turn if he is too strong in real play: tip damage, then weight.
2. **Hitbox positions follow the drawings.** Every hitbox centre sits on the drawn blade or its slash
   (`tools/art/model3d/hitfit.py ronin content/moves/katana.json`: 0 off), and every tip lands on its own over
   4 px or more of spacing.
3. KO percents are without the victim steering the launch (DI), at centre stage.
4. Specials and the trait are ideas only: no data, no tests.
