# The Knight: moveset

The third fighter. A medieval knight in a great helm, mail and plate, with a two-handed longsword and no shield.
Weapon class `longsword` (already named in `art/anims/timings.json`). Data to build: `content/moves/longsword.json`,
`content/fighters/knight.json`. Design: 2026-12-15. **The data is built (2026-12-18) and he is a draft: his numbers below are in the two files and run in the sim, but he is not in the fighter select until his drawings exist. The numbers were then tuned in the sim to this design's own targets: "Tuning pass 1" at the end lists every value that differs from the text below, and those values are the ones in the files.**

The owner (by voice): "I want all of the main attacks to be wide-reaching movements, and every time you prompt them,
they should be exaggerated and, you know, thematically styled. Look into other characters who swing a large sword in
video games to use them as examples."
And: "Keep in mind that his main attacks are gonna be slow, do a lot of damage, should have a wide reach. His
walking animations and idles should all, you know, keep in mind that he's gonna be a slow, heavy character."

His look is the original Knight art from early development (the owner's pick): `art/reference/raw/warrior_knight.png`
(and `native/`, `sheet_warriors.png` "warrior_knight"), the pose sheets `art/reference/poses/knight_*.png` and
`art/reference/knight/3d/`. Great helm with a breathing grille, mail coif, cream surcoat and brown belt, plate
pauldrons, arms and legs, one straight longsword with a plain crossguard. No shield, no cape, no heraldry.

## In one minute

**His idea: the whole arc hits.** The Gladiator chops and the Ronin flicks the tip. The Knight swings a big sword
through a big arc, and the arc is the hitbox. Every main attack:

1. **Starts wide.** The sword winds up far behind or above him, a pose you can read from across the stage.
2. **Sweeps a half circle or more.** The hitboxes follow the blade along the whole arc, so he covers the front and
   the space above or behind him at once.
3. **Has a strong outer half.** The outer half of the blade (the "edge") is the strong hit; the part near his hands
   (the "haft") is a weak shove. The edge is big and easy to land, unlike the Ronin's small tip: the Knight is
   rewarded for the right *distance*, not a perfect one.
4. **Ends heavy.** Smashes and the dash attack end with the blade hitting the ground (a late, weaker hit), then a
   long recovery. He pays for every miss.

| | Gladiator | Ronin | Knight |
|---|---|---|---|
| Style | Brawler behind a shield, chops from above | Spacer, quick cuts, tip hits | Heavy, sweeping arcs that cover a whole side of him |
| Walk speed | 2.4 px a frame | 2.9 px a frame | 1.8 px a frame (slowest) |
| Run speed | 3.7 px a frame | 4.4 px a frame | 3.0 px a frame (slowest) |
| Weight | 100 | 90 | 130 (the heaviest of all, 25 Dec 2026; 118 before, which the numbers below still use) |
| Jump height | shared | shared | about 77 % of theirs, falls faster |
| Reach, forward tilt | 43 px | 58 px | 68 px |
| Reach, forward smash | 47 px | 61 px | 78 px (plus a step) |
| Jab | Hits on frame 4 | 5 | 6 (Ganondorf's and Bowser's speed) |
| Forward smash | Frame 15 | 14 | 22 |
| After a ground move | | 1 to 4 frames later than the Gladiator | 4 to 15 frames later than the Gladiator |

**Good at:** walling the stage with long arcs, hitting people above and behind him with the same swing, KO'ing early
(forward smash edge: 23 %, target KO about 90 %, the earliest in the game), surviving (heaviest by far), and landing hits that the
others would miss by a few pixels.

**Bad at:** speed. Everything starts later and ends later; a whiffed smash is a free punish; his jab is the slowest;
he walks, runs, jumps and turns slowest and falls fastest, so he is easy to juggle and to
chase off the stage. His jab is long but slow-ish: it trades reach for damage. A fast fighter inside his reach beats him.

## The moves in plain words, and their medieval names

German longsword fencing (Liechtenauer's school, Joachim Meyer's book of 1570) names the cuts. They give each move a
real look:

- **Zornhau** (wrath strike): a full-power diagonal cut from over the shoulder.
- **Oberhau / Unterhau**: a cut from above, or a rising cut from below.
- **Zwerchhau** (cross strike): a horizontal cut with the hands held high, the blade sweeping level.
- **Mittelhau** (middle cut): a level cut at waist height. **Kron** (crown): the hilt thrown up above the head.
- **Schielhau** (squinting cut): a backhand cut with the short edge.
- **Scheitelhau** (crown strike): a straight vertical cut down onto the head, with the longest reach of all.
- **Mordschlag / Mordhau** (murder-stroke): he grips the blade and hits with the pommel and crossguard like a hammer.
- **Halbschwert** (half-sword): one hand on the blade, for thrusts and close work in armour.
- **Ringen** (wrestling): throws in armour.

| Move | What he does | What it is for |
|---|---|---|
| Jab 1 | A quick level slash at chest height, feet planted, elbows in: a snap, not a lunge (the owner, 2026-12-18: "His jabs should be slashes"; the string is modelled on Ike's sword jab in Ultimate) | His fastest move (frame 6). Long for a jab, 2.5 % |
| Jab 2 | The backhand return slash, same feet, the blade ending 30 degrees above level in front of his helm | Links into jab 3. 2.5 % |
| Jab 3 | A half step in and a diagonal cut from high on his off side down to knee height; no turn | A light launcher: 4 %, sends away |
| Up tilt | **Kronhau** (the crown): the hilt thrown straight up over his helm, the blade vertical, then falling behind | Anti-air above and a little behind |
| Down tilt | A low kneeling sweep along the floor | Long, low, sends at a low angle. Shin-cutter |
| Dash attack | A running leap into a **Scheitelhau**: the sword comes straight down ahead of him and hits the floor | A long reach (50 px, and the lunge carries it). Very punishable |
| Forward smash | **Zornhau**: the sword goes back over his shoulder, then down through a huge diagonal arc into the ground in front | His finisher. Edge 23 %, haft 16 %, and the ground hit 13 % |
| Up smash | A two-handed overhead **Oberhau** in reverse: the sword sweeps from the floor in front, up over his head, down behind | Covers above and both sides; best against landings |
| Down smash | A low sweep in front, then he turns and sweeps behind (the second is stronger) | Covers both sides, like Ike's |
| Neutral air | A full spin, the sword held out level at arm's length: a whole circle | Covers everything around him; his safest air move |
| Forward air | An overhead arc in front, from above his head to under his feet | His main air poke; long reach in front |
| Back air | A backhand sweep behind him, turning his shoulders | His fastest aerial (frame 10) and an air finisher |
| Up air | **Half-sword thrust** upward: one gauntlet on the blade, the point driven straight up | Juggles; his only straight thrust |
| Down air | The sword swings in an arc under him, front to back; the bottom of the arc spikes | Meteor at the arc's lowest point |
| Getup attack | A low sweep behind, then in front (shared timing) | Game rule |

## Reach on the drawn blade (2026-12-18, after the hitbox review of 2026-12-23)

Every hitbox sits on the drawn sword (or his hands and body, for the close ones), drawing by drawing. Damage, knockback, angles and frames are as before. Game px from
his feet, hitbox radius included; the getup attack and all others from `content/moves/longsword.json`:

| Move | Front before | Front now | Behind before | Behind now | Up before | Up now |
|---|---|---|---|---|---|---|
| jab1 | 41 | 35 | 1 | 1 | 33 | 30 |
| jab2 | 51 | 40 | 0 | 0 | 45 | 37 |
| jab3 | 57 | 38 | 3 | 3 | 53 | 33 |
| ftilt | 68 | 37 | 1 | 3 | 48 | 35 |
| utilt | 55 | 25 | 53 | 22 | 77 | 55 |
| dtilt | 65 | 41 | 0 | -2 | 14 | 16 |
| dash_attack | 96 | 43 | 0 | 1 | 70 | 31 |
| fsmash | 83 | 44 | 10 | 6 | 87 | 40 |
| usmash | 61 | 32 | 57 | 18 | 87 | 60 |
| dsmash | 67 | 36 | 69 | 32 | 16 | 33 |
| nair | 61 | 46 | 61 | 35 | 89 | 50 |
| fair | 70 | 40 | 2 | 4 | 90 | 29 |
| bair | 3 | 4 | 72 | 34 | 64 | 39 |
| uair | 17 | 18 | 8 | 9 | 101 | 72 |
| dair | 49 | 20 | 48 | 22 | 20 | 34 |
| getup_attack | 45 | 39 | 46 | 34 | 31 | 24 |

## Specials (in the game now: the owner's four clips of 22 Dec)

Numbers: `content/moves/longsword.json`, "specials". Damage is by the ticks he has held the sword up (60 = 1 second).

- **Neutral special, the burning sword:** 15 frames to lift it, held up to 135 more, 11 to bring it down (blow 23 to 27,
  80 in all). Steel to tick 17: 15 %. Red from 18: 21 %. Flames from 45: 26 %. Hot from 90: 30 % (the owner, 29 Dec: it was
  too weak). From the flames on, the fire on the floor strikes too, frames 26 to 28, to 60 units before him, hot to 66. The
  hotter, the steeper it throws up. Its fire: `view/sword_fire.gd`. At the longest hold it falls by itself. Any hit stops it; no armour. A shield stops the blow, and nothing hits behind him.
  The stick the other way turns him round, as often as he likes, 4 frames apart, up to the last frame before the blow; what he
  has charged and his flight go on (the owner, 23 Dec: "turn the neutral B of the knight around. During the attack").
  A longer hold always launches harder. The owner, 23 Dec: two full charges from 0 % finish nobody, three may (near the edge; at the
  centre it takes four). On a foe above 100 % the flames and the hot step hurt a quarter more (`over`).
- **Up special, the corkscrew:** 16 frames to start, then he turns round his sword up to 65 units high: 3 %, four times 1 %,
  3 % and off. A second press near the top, once, brings the blade down: about 5 % and hard down for one still on his sword, 8 % for one before him, 4 % on the floor, 47
  frames open. Helpless after it; he takes the edge from frame 39.
- **Down special, the landing:** gathers 10, hops 12, hangs 8, then shoots down on his feet (from the air it starts with the
  hang, 14). 20 % for whoever he lands on, 6 % and a small push beside him, never both; 46 frames open. Off the stage he
  falls to his end and takes no edge.
- **Side special on the floor, the chain of slashes (29 Dec, the owner: "one prominent step per slash. So it could be like bam, step,
  slash, bam, step, slash"):** up to four presses, each one step and one slash back and forth over his head. Since 29 Dec
  slower and heavier (the owner: "it should be a slower power move"): 4 %, 4 %, 6 %, 11 %, hits on 18, 16, 16 and 22 (24 for the one
  behind him), slow to start, then it snaps out; before the last he swings the sword high over his head and back. The next press counts
  from two ticks earlier if the slash struck. The first three push a foe just as far at any % and hold him until the next one can land
  (`stun`). The last goes where the stick is held: ahead (also with the stick at rest), behind him, up (10.5 %) or down (10.5 %); from
  the middle it finishes the Jarl from about 130 %, the Shaolin from about 115 %. From the step to the blow a small hit does not stop
  him (`armour`; in the last from its third tick to the strike). He goes 126 px in all, by the drawn steps; after each of the first three
  blows his weight carries him 6 of them on, slower and slower. He stops at the edge of the floor. The blade burns from the first slash
  to the end, hotter the nearer the blow is, with a thin dark trail as he draws it back, and leaves its swing in flames with a red trail,
  each larger than the last (`view/sword_fire.gd`). The thrust in the air burns the same way.
- **Side special in the air, the rising thrust:** draws the sword back 12 frames, held up to 30 more, then thrusts low and flies up
  behind the blade for 9: 37 forward and 32 up on a short press, 54 and 46 at the longest hold; the point (last fifth of the blade) 11 % to 17 %, the rest 6 % to 10 %, one blow
  at 45 degrees. Helpless until he lands, and 16 frames after it. In the air he sinks slowly while he holds it, once until
  he lands; he takes the edge from frame 26.

## Not in this version of the game (design only)

- **Trait, Plate:** heavy armour. During the wind-up of his smashes he does not flinch from hits under 4 %
  (super armour, like Sephiroth's wing on his up and down smash, or Guts' armour). He still takes the damage.
  Needs a small engine change (Game).

## Grab and throws (in the game now, so these are real)

He grabs with his left gauntlet while the sword rests on his right shoulder. Slower than the others; he is a
swordsman in armour, not a wrestler. The throws use medieval armoured wrestling (Ringen) and the murder-stroke.

| | Hits on | Free on | Notes |
|---|---|---|---|
| Standing grab | 8 | 37 | Ike and Sephiroth: 7 (36) |
| Dash grab | 11 | 45 | Ike: 10 (44) |
| Pivot grab | 12 | 40 | Ike: 11 (39) |
| Pummel | | | A pommel punch to the helm. 1.5 %, len 7 |
| Forward throw | release 14, len 34 | | **Shoulder charge**: he drives his pauldron into them. 7 %, angle 40, 70/60 |
| Back throw | release 20, len 42 | | **Hip throw**: he steps across and throws them over his hip. Kill throw: 10 %, angle 135, 75/68 |
| Up throw | release 16, len 40 | | **Heave**: he lifts them overhead with both hands. 7 %, angle 90, 70/60 |
| Down throw | release 24, len 46 | | **Mordschlag**: he drops them and hammers down with the pommel. 6 %, angle 75, 70/45 (a juggle starter) |

Grab box (game px, from his feet): standing x 9 to 20, y -18, r 8; dash x 9 to 24, y -16, r 7; pivot x -9 to -33,
y -16, r 8 (about the Ronin's, plus 1 px).

## Who he is, and why pick him

His fighting style, signature tells and the style rules for the art are in [knight_prompts.md](knight_prompts.md).
In short: a disciplined armoured knight using the real longsword art (Zornhau, Zwerchhau, half-swording, the
murder-stroke, the guards Vom Tag, Alber and Nebenhut). Every attack starts from a guard and commits to one huge line.
Playing him should feel like patience, then a hammer.

| | Gladiator | Ronin | Knight |
|---|---|---|---|
| Fantasy | The arena brawler: shield up, gladius in, never stops pushing | The wandering swordsman: one draw, one cut, gone | The armoured knight: plate, a longsword and the masters' art |
| Game plan | Get in, stay in: fast safe pokes and aerials, win the scramble up close | Hold the space at exactly sword's length and punish anything that enters it with the tip | Wall the stage with long arcs, read one approach, and end the stock with one clean cut |
| Strengths | Fastest safe pressure (down tilt and jab can't be punished by the other two), all-round, best close-up | Fastest on the ground, the tip's damage, safe spaced pokes, best edgeguarder in the air | Longest reach, heaviest, earliest KOs, his arcs cover above and behind at once |
| Weaknesses | Shortest reach, gets walled out | Light (dies early), weak up close, misses cost a lot | Slowest everywhere, easy to juggle and to land on, short recovery, punished hard on shield |
| Why pick him | You like pressure, mix-ups and staying in the opponent's face | You like spacing, precision and big rewards for perfect distance | You like reads, patience and one hit that decides the exchange |

Each one beats a habit of another: the Gladiator's close pressure gets under the Knight's long, slow swings; the
Knight's reach walls out the Gladiator's approach; the Ronin's speed and tip spacing whiff-punish the Knight's
commitments; the Gladiator's speed up close beats the Ronin's weak blade.

---

# Balance

All numbers come from the move files on master (`content/moves/short_sword.json`, `katana.json`), this doc's Knight
data and the game's own rules (`core/combat.gd`). Ultimate numbers are from ultimateframedata.com (Ganondorf, Bowser,
King K. Rool, Ike) and SmashWiki (KO % only). Frames below are counted from 1, as Ultimate's are.

## 1. Next to Ultimate's heavyweights

| | Knight | Ganondorf | Bowser | K. Rool | Ike |
|---|---|---|---|---|---|
| Weight | 118 | 118 | 135 | 133 | 107 |
| Air speed (u) | 1.00 | 0.83 | 1.155 | 0.945 | 1.134 |
| Run speed (u) | 1.45 | 1.34 | 1.971 | 1.485 | 1.507 |
| Jab 1: hits on / on shield | 7 / -16 | 7 / -8 | 7 / -13 | 4 / -16 | 4 / -15 |
| Forward tilt: hits on, free on, % / on shield | 12, 40, 13.5 / -17 | 10, 39, 14 / -16 | 10, 37, 13 / -15 | 12, 42, 13 / -18 | 12, 41, 12.5 / -17 |
| Down tilt | 9, 30, 11 / -12 | 10, 35, 14 / -12 | 10, 45, 8 / -22 | 13, 42, 13 / -17 | 7, 28, 8 / -13 |
| Dash attack | 15, 50, 15 / -22 | 10, 37, 15 / -13 | 11, 55, 12 / -33 | 7, 60, 15 / -38 | 15, 47, 14 / -17 |
| Forward smash | 22, 68, 23 / -32 | 29, 69, 24 / -24 | 22, 69, 23 / -32 | 19, 61, 19 / -29 | 31, 83, 22 / -36 |
| Up smash | 17, 62, 19.5 / -33 | 20, 61, 24 / -25 | 16, 57, 22 / -27 | 6, 71, 17 / -55 | 25, 70, 17 / -34 |
| Down smash (2nd hit) | 22, 64, 19 / -30 | 35, 59, 15 / -13 | 28, 72, 15 / -34 | 22, 63, 18 / -29 | 32, 70, 19 / -25 |
| Back air | 10, 46, 15 / -4 | 10, 35, 18.5 / -4 | 9, 44, 19 / -17 | 18, 49, 19 / -7 | 7, 54, 14 / -6 |
| Forward air | 12, 46, 14 / -4 | 14, 44, 17 / -7 | 11, 41, 13 / -9 | 11, 54, 15.5 / -5 | 11, 51, 13 / -9 |
| Neutral air | 9, 48, 11 / -5 | 7, 40, 12 / -5 | 8, 47, 6 / -12 | 7, 45, 12 / -4 | 10, 59, 7.5 / -5 |
| Fastest out of shield | grab 9, neutral air 12 | neutral air 10 | up special 6 | up smash 6 | back air 10 |
| Recovery | jump, air dodge and the corkscrew (65 units up) | among the worst | good | very good | poor, linear |

His on-shield numbers are worked out with the game's formula: shieldstun = 0.8 × damage + 2 frames for a ground
move, × 0.725 more for a smash, × 0.33 for an aerial (then the aerial's landing lag counts). The Ultimate on-shield
values are the pages' own.

**Where he sits:** Ganondorf's weight, Ike's speed, Bowser's smash timing. His tilts and smashes land right inside
the heavies' band on startup, endlag and on-shield. His back air is Ganondorf's (fast, safe, kills). He is less
extreme than any of them in one way each: no armour (Bowser, K. Rool), a faster forward smash than Ganondorf or Ike,
and he lacks Bowser's and K. Rool's 6-frame escape out of shield, so pressure on his shield is safer than against
them. That is on purpose: he is the roster's heavy, and his corkscrew climbs straight up
and starts slowly, so his recovery and his out-of-shield options stay honest.

KO %: Ultimate's heavies KO with an uncharged forward smash at about 56 to 65 % (Ganondorf) and 75 % (Ike) at the
centre of Final Destination (SmashWiki). This game KOs later overall (the Ronin's best forward smash: 105 %, the
Gladiator's: 120 %), so the Knight's target keeps the Ultimate ratio rather than the number: about 90 % at the centre,
about 15 % earlier than the Ronin's tip and 25 % earlier than the Gladiator. At the ledge the blast line is 150 px
away instead of 300, so every KO comes much sooner; the check tool measures the centre, and the sim test plan below
measures both.

## 2. Strengths, weaknesses, and the counter each one has

| His strength | Numbers | The counter the others really have |
|---|---|---|
| Reach | Forward tilt 68 px, forward smash 78, dash attack 96, against 43 to 58 for theirs | His forward tilt starts on frame 12. A Ronin running at 4.4 px a frame covers 48 px in that time. A whiffed forward tilt is free for 25 frames: the Ronin's dash attack (88 px, hits on 13) and the Gladiator's (75 px, 13) punish it from outside his reach. Jumping over the level cut also works |
| Spaced forward tilt is safe on shield | -17, but at 68 px nothing of theirs reaches in time: shield grabs reach 23 to 26 px, neutral airs about 45 | Don't block it, avoid it: jump, or stand just outside 68 px and punish the whiff. Up close the haft is in grab range and is punished |
| Kill power | Forward smash 23 % edge, target KO 90 % | It starts on frame 22 and is -32 on shield: a shield drop (11 frames) plus their own forward smash (14 to 15) still lands. Rolling behind him also works: everything ends with the blade in front |
| Survival | Weight 118: the same hit sends him about 8 % less far than the Gladiator and 13 % less than the Ronin (the 200 / (weight + 100) part of the knockback formula) | He falls fast (1010) and is big: the easiest fighter to juggle. The Gladiator's up air (hits on 7) and the Ronin's (6) chain on him. His landing lag is the longest (3 / 6 frames) |
| Back air: fast, safe, kills | Hits on 10, -4 on shield, 15 % | Same as the others' safe aerials: it must be spaced, and it is his only quick kill move |

| His weakness | Numbers |
|---|---|
| Losing to speed up close | Jab 1 hits on 7 against their 5 and 6, and is -16 on shield (their shield grab on frame 6 punishes it) |
| Out of shield | Fastest options: shield grab on frame 9 (theirs: 6), neutral air on 12 (theirs: 9). The Gladiator's down tilt (-8) and jab (-11) are safe against him; so are both fighters' aerials (-3 to -9) and the Ronin's tip forward tilt (-12 at 58 px, just outside his neutral air) |
| Landing | Falls 12 % faster, 21 % more gravity, heavy landing lag 6. His up special leaves him helpless |
| Recovery | Double jump rises 61 px against their 76 (-20 %); comes back toward the ledge at 2.1 px a frame against 2.5 and 2.3 |
| Everything is slow to finish | Free on 40 (forward tilt), 50 (dash attack), 68 (forward smash): 6 to 16 frames later than theirs |

## 3. Matchups

Out-of-shield maths, both ways. A move at -N on shield is punished by an answer that comes out in N frames or less
and reaches. Answers are the shield grab (no drop), a jump-cancelled aerial (3 frames of jumpsquat first), the up
smash out of shield, or a shield drop (11 frames) then any move.

| Their move on the Knight's shield | On shield | His fastest answer that reaches | Result |
|---|---|---|---|
| Gladiator jab 1 (37 px) | -11 | grab 9 (28 px) | safe if spaced past 28 px, punished up close |
| Gladiator down tilt | -8 | none in 8 | safe: his best pressure tool against the Knight |
| Gladiator forward tilt (43 px) | -17 | neutral air on 12 (about 50 px around him) | punished |
| Gladiator forward smash | -28 | drop + dash attack = 26 | punished |
| Gladiator aerials | -3 to -6 | none | safe |
| Ronin jab 1 | -12 | grab 9 | safe only past 28 px |
| Ronin forward tilt tip (58 px) | -12 | neutral air 12, but it reaches about 50 | safe at the tip; the blade (-15, nearer) is punished |
| Ronin down tilt | -7 | none | safe |
| Ronin forward smash | -28 | drop + dash attack = 26 | punished |
| Ronin aerials | -4 to -9 | grab 9 only up close | safe when spaced |

| The Knight's move on their shield | On shield | Their fastest answer that reaches | Result |
|---|---|---|---|
| Jab 1 (up close) | -16 | grab 6 | punished |
| Forward tilt, edge (68 px) | -17 | none reaches: grab 23 to 26 px, neutral air about 45, drop + dash attack 24 | safe at full reach |
| Forward tilt, haft (about 30 px) | -17 | grab 6 | punished |
| Down tilt (65 px) | -12 | drop + dash attack 24 | safe at the tip, punished by grab up close |
| Dash attack | -22 | drop + dash attack 24 at 75 to 88 px, grab up close | punished up close, borderline at full reach |
| Forward smash | -32 | drop + forward smash 25 to 26 | punished |
| Up / down smash | -30 to -43 | drop + anything | punished |
| Aerials | -4 to -5 | none | safe |

**Against the Gladiator (target 50).** Neutral: the Knight walls him out with forward and down tilt; the Gladiator
must get in with a jump or a dash and then stay in, where his down tilt, jab and aerials are safe and the Knight's are
not. Punish: the Knight's punishes do 20 % or a stock; the Gladiator's chain more hits. Edgeguarding: the Knight's
reach covers the ledge from the stage (forward smash, down tilt along the floor, the late ground hits catch getups);
the Gladiator chases deeper (better air speed). Survival: the Knight lives about 10 % longer. Expected: even, a
little in the Knight's favour at low skill and the Gladiator's at high skill.

**Against the Ronin (target 45 to 50, the one to watch).** Neutral: the two spacers. The Knight's 68 px beats the
Ronin's 58, but the Ronin starts his forward tilt 3 frames sooner, runs 47 % faster and punishes every whiff from 88 px
with his dash attack. Punish: the Knight KOs the light Ronin very early (90 against 118 weight); this is the biggest
risk in the roster. Edgeguarding: the Ronin has the best air game and a spiking back air against the Knight's short,
straight recovery; the Knight edgeguards from the stage only. Survival: the Knight lives about 15 % longer. If the
sim says the Knight wins more than 55 %, the first knob is the Knight's kill power (below), not the Ronin.

**Nothing made obsolete, checked move by move:**
- Jab: the Knight's is the slowest (7) and the least safe (-16). No overlap.
- Tilts: the Knight's forward tilt out-ranges the Ronin's, but the Ronin's starts sooner (9 against 12), ends sooner
  (31 against 40) and runs at the range. The Gladiator's down tilt is the safest move in the game against both. Each
  keeps a job.
- Smashes: the Knight's forward smash KOs earliest but starts 8 to 9 frames later and is 4 frames less safe than
  theirs. The extra risk is real.
- Aerials: his are safe like theirs, but come out later (9 to 12 against 5 to 8). The Gladiator and the Ronin keep
  the fast air game.
- Movement: the Knight is slowest in every column; nobody is out-run by him.

**Flagged: his spaced forward tilt is safe on shield.** Good for his identity (the wall), but it is a stronger
version of the Ronin's tip poke. If the sim shows the Ronin losing the poke war, the knob is the Knight's forward tilt
end: free on 40 to 44 (-21 on shield), or the reach down from 68 to 62 px.

## 4. The two known risks, with numbers

**Recovery.** Every stage has the same 300 px main platform with a ledge at each top corner (the causeway is a
walk-off: there is no ledge to reach there, only the floor); the side KO lines are 150 px past each ledge and the
bottom one 130 px below the floor. A model of the game's air rules (drift, one double jump, one air dodge with a
direction, the ledge grab box; `D:/RelicBrawl-work/scratch/knight/recovery.py`) says:

| | Gladiator | Ronin | Knight |
|---|---|---|---|
| Double jump rise | 76 px | 76 px | 61 px |
| Speed back toward the ledge | 2.5 px a frame | 2.3 | 2.1 |
| From rest anywhere above the bottom line, up to 110 px out | reaches the ledge | reaches the ledge | reaches the ledge |

So he can always reach the ledge from a stop. The danger is a launch: hitstun carries him out and down, he falls
faster, and he has 15 px less rise and 17 % less sideways speed to come back with, all against the Ronin's air game.
Expected: he loses more stocks to edgeguards than the others, which is a fair weakness, as long as it is not most of
his stocks. **Knob:** `air_jump` 1373 → 1430 (rise 61 → 66 px) first, then `air_speed` 536 → 560. Measure "stocks
lost below or beside the stage without being hit near the blast line" in the sim (below); the target is under 25 %
of his stocks lost.

**Early KOs.** His strong hits do more damage than anything else in the game, and that damage feeds the knockback
twice (the hit and the percent). Target at the centre, against the Gladiator: forward smash 90 %, back air 115 %,
up smash 105 %, down smash back 110 %. Against the light Ronin each comes about 10 % sooner. **Knob:** the knockback
growth (kbg) of the edge hitboxes only: forward smash 85, up smash 100, down smash 90 / 95, back air 90. Near KO
percents the knockback is almost proportional to kbg, so 10 % less kbg moves a KO about 10 % later (forward smash
85 → 77: about 90 → 99 %). Damage stays, so he still "does a lot of damage" (the owner); only the launch changes.
Second knob, if the sim still says he KOs too early: weight 118 → 112.

## 5. Test plan once he runs in the sim

The sim is deterministic, so every run is repeatable from its seed. Tuning goes through `content/moves/longsword.json`,
`content/fighters/knight.json` and the tuning panel, never code.

1. **File checks:** `test_content.gd` passes on day one (every value above sits inside its bands);
   `fighter_check.py knight gladiator` and `knight ronin` with `--matches 0`: reach, KO % at the centre, on-hit and
   on-shield safety, the jab chain, short-hop aerials.
2. **Matches:** headless CPU against CPU, every pair (Knight-Gladiator, Knight-Ronin, and the Gladiator-Ronin
   baseline), both sides, every stage (the five ledge stages and the causeway) and every CPU level, 3 stocks, fixed
   seeds 1 to 50 per cell. About 2 × 3 × 6 × levels × 50 games; they run headless at many times real speed.
3. **What to record per game:** winner, stocks left, every KO with its percent, the move, centre or ledge, and the
   blast line it crossed; for each stock lost, whether the fighter was last hit within 60 frames (a KO) or fell
   without being hit (a failed recovery).
4. **Pass marks:** each matchup's win rate 45 to 55 % over all stages and levels, and no single stage above 60 %;
   the Knight's average KO percent taken (when he dies) at least 10 % above the others'; his average KO percent
   given (when he kills) no more than 15 % below theirs; failed recoveries under 25 % of his stocks lost; the
   Gladiator-Ronin baseline unchanged from today's 20 to 20.
5. **Order of knobs when a mark fails:** kill power (kbg on edges) → weight → forward tilt endlag and reach →
   recovery (air_jump, then air_speed) → smash endlag. One knob at a time, rerun the same seeds.
6. **One caveat to fix first:** the game's CPU only attacks from 34 px or nearer (the Ronin's report), which hides
   the Knight's whole reach game. The spacing CPU from the Ronin's check (attacks from its own best range) should be
   used for every row, or the Knight will look much weaker in the numbers than with a person playing him.


---

# The data

Frames count from 0 (Ultimate's lists count from 1, so "hits on 6" here is Ultimate's 7). Damage in %. px = game
pixels (art is 2 art px to 1); x forward, y negative is up, measured from his feet. "Free on" = iasa + 1. Every move
below sits inside `tests/core/test_content.gd` BANDS (first hit, free-on, damage, bkb, kbg, hitlag, radius, angles,
charge), so the file tests pass on day one; `fighter_check` is the real test.

## Body: a true heavyweight

Speeds are sub-pixels a frame (256 = 1 px); u = Ultimate's units (1 u = 2.092 px = 535 sub-px). The Gladiator's
body is Mario's (run 1.76 u, fall 1.5), so the Knight's numbers are Ultimate's heavies scaled the same way. He sits
between Ganondorf and King K. Rool, with Ike's dash.

| | Gladiator | Ronin | Knight | Ganondorf | Bowser | K. Rool | Ike |
|---|---|---|---|---|---|---|---|
| Weight | 100 | 90 | **118** | 118 | 135 | 133 | 107 |
| Walk speed | 618 (1.15 u) | 750 | **455** (0.85 u) | 0.767 | 0.901 | 0.903 | 0.912 |
| Dash (first burst) | 1037 | 1205 | **990** (1.85 u) | 1.87 | 2.255 | 1.936 | 1.815 |
| Run speed | 943 (1.76 u) | 1125 | **777** (1.45 u) | 1.34 | 1.971 | 1.485 | 1.507 |
| Air speed | 647 (1.21 u) | 589 | **536** (1.00 u) | 0.83 | 1.155 | 0.945 | 1.134 |
| Gravity | 52 (Mario 0.087) | shared | **63** (0.105) | 0.108 | 0.125 | 0.105 | 0.092 |
| Fall speed | 900 (1.5) | shared | **1010** (1.68) | 1.65 | 1.77 | 1.7 | 1.65 |
| Fast-fall speed | 1440 (2.4) | shared | **1615** (2.69) | 2.64 | 2.832 | 2.72 | 2.64 |
| Full hop height | 100 % (Mario 36.3) | shared | **about 77 %** (28) | 25.5 | 33 | 33 | 29.9 |
| Short hop height | 100 % (17.5) | shared | **about 77 %** (13.5) | 12.2 | 15.7 | 13.5 | 16 |
| Double jump height | 100 % (36.3) | shared | **about 80 %** (29) | 26 | 32.6 | 32.6 | 31 |
| Landing lag, light / heavy | 2 / 4 | shared | **3 / 6** | 5 (heavy) | 6 | 6 | 4 |
| Standing turn | 4 frames | shared | **6** | | | | |
| Grip (traction) | 55 | shared | **48** (his skid slides a little further) | | | | |
| Walk acceleration (base / extra) | 56 / 80 | shared | **40 / 60** | | | | |
| Run acceleration (base / extra) | 24 / 59 | shared | **18 / 45** | | | | |
| Air control (extra) | 37 | shared | **30** | | | | |
| Jumpsquat | 3 | shared | 3 (universal in Ultimate) | 3 | 3 | 3 | 3 |

Jump strengths to give those heights with his heavier gravity (height goes with speed² / gravity): short hop 943,
full hop boost 2392 and rise 911, double jump 1373. Starting values: measure the real heights in the sim and trim.

`content/fighters/knight.json` tuning: `{"weight": 118, "walk_speed": 455, "dash_speed": 990, "run_speed": 777,
"air_speed": 536, "gravity": 63, "fall_max": 1010, "fast_fall": 1615, "short_hop": 943, "full_hop_boost": 2392,
"full_hop_rise": 911, "air_jump": 1373, "landing_frames": 3, "heavy_landing_frames": 6, "turn_frames": 6,
"traction": 48, "walk_accel_base": 40, "walk_accel_add": 60, "run_accel_base": 18, "run_accel_add": 45,
"air_accel_add": 30}`. Every key is in `Tuning.KEYS` and inside `content/tuning.json`'s limits (weight max 150).

What this means in play: he is the easiest fighter to combo and juggle (falls fast, heavy) but the hardest to KO;
off-stage he has the weakest recovery (low jumps, slow air speed, an up special that goes straight up), so the stage must stay
recoverable for him. Check: his double jump plus air speed must still reach the ledge from where the others can.

### How the movement looks (heavy)

| Anim | Pose and timing |
|---|---|
| idle | The pose from the original sheet: wide stance, knees bent, sword held low across his body, point forward. A slow, deep breath (about 1.5 s): shoulders and helm rise and sink 1 to 2 px, the plate shifting; the sword tip dips with it. Nothing bounces |
| walk | A slow armoured march: a full heel-to-toe step, the body sinks on each footfall, the sword resting on his right shoulder as on the sheet. Long cycle (about 1 s for two steps) |
| dash / run | A lumbering run, not a sprint: leaning forward, the sword carried at the shoulder, short heavy strides with the body dropping on each one, the surcoat swinging late. The run start (dash) is a hard push off the back foot |
| skid / turn | He plants and slides (low grip), then turns over 6 frames with the sword swinging round |
| jumpsquat / jump | A deep crouch, then a heavy, low jump: knees tucked, the sword up |
| double jump | A heave, not a flip: legs kick, the sword swung up to pull him |
| fall | Arms out, the sword trailing above him: he drops |
| landing | A hard landing: deep knee bend, one hand down, dust at his feet (subtle), and a 1 or 2 frame stagger on heavy landings |
| shield / roll / dodge | Braced and low; rolls are a shoulder roll in armour, slow to get up from |

## Frame data

Hitbox 0 is always the **edge** (outer half of the blade, strong) and 1 the **haft** (inner half, weak); 2 is a
late hit (the blade hitting the floor, or the arc's tail). Lowest id wins when two touch.

**Slower swings, 2026-12-22.** The owner: "His reach is insane, but I think we can leave it as long as we make him slower. He needs to be slower because he does so much damage." The wind-ups are 1 to 5 frames longer (held on the drawing with the sword drawn back; the swing itself is as quick as before) and the recoveries about 15 % longer, landings too, jabs excepted. The table is the current one; frame numbers in the text elsewhere are the older ones.

| Move | len | Hits on | Free on | Charge | Landing lag | Damage % (edge / haft / late) | Launch (angle, bkb/kbg): edge; haft; late |
|---|---|---|---|---|---|---|---|
| jab1 | 24 | 6-7 | 22 | | | 2.5 | 361, 15/10 (edge and haft) |
| jab2 | 24 | 6-8 | 22 | | | 2.5 | 361, 25/20 (haft: 361, 25/15) |
| jab3 | 38 | 7-10 | 35 | | | 4 / 3 | 361, 60/80; 361, 55/60 |
| ftilt | 45 | 12-15 | 41 | | | 13.5 / 9.5 | 361, 40/80; 361, 35/60 |
| utilt | 45 | 10-16 | 41 | | | 13 / 8.5 / 7.5 (behind, late) | 95, 45/90; 90, 40/70; 100, 40/70 |
| dtilt | 30 | 10-12 | 27 | | | 11 / 7.5 | 30, 40/70; 30, 35/50 |
| dash_attack | 59 | 16-22 | 55 | | | 15 / 10.5 / 8 (ground) | 50, 70/80; 50, 60/60; 60, 50/60 |
| fsmash | 72 | 25-31 | 66 | 9 | | 23 / 16 / 13 (ground) | 361, 45/85; 361, 50/60; 45, 60/55 |
| usmash | 73 | 19-25 | 70 | 7 | | 19.5 / 13 | 88, 40/100; 85, 45/80 |
| dsmash | 77 | 15-17, 26-28 | 74 | 6 | | 17 front / 19 back / 12 haft | 30, 40/90; 30, 40/95 (back); 30, 50/60 |
| nair | 57 | 10-19 | 53 | | 10 | 11 / 7.5 | 361, 40/70; 361, 30/60 |
| fair | 48 | 13-16 | 45 | | 10 | 14 / 10 | 361, 35/80; 361, 30/60 |
| bair | 48 | 12-14 | 45 | | 10 | 15 / 10.5 | 361, 35/90; 361, 30/70 |
| uair | 53 | 11-15 | 49 | | 9 | 13 / 9 | 80, 35/90; 80, 30/70 |
| dair | 65 | 17-21 | 61 | | 12 | 17 (meteor, f16-17 only) / 12.5 / 9.5 | 270, 20/85; 60, 30/70; 60, 30/60 |
| getup_attack | 45 | 18-19, 23-24 | 45 | | | 7 | 48, 80/48 (the shared rule) |

Damage and knockback above are the first draft; `content/moves/longsword.json` holds the current numbers (lengths, hit frames and first free
frames are copied from it, 2026-12-18).

Hitlag: 100 everywhere, 150 on the edge of fsmash, dsmash, fair and bair, 130 on the ftilt edge (its band stops at
130): the heavy freeze sells the weight.
Auto-cancel (lands with no lag if he touches down before `autocancel_before` or from `autocancel_from`): nair 3 / 40,
fair 3 / 44, bair 3 / 42, uair 4 / 42, dair 5 / 56.
iasa_hit (free sooner on hit, as the others): ftilt 36, dash 44, fsmash 60, usmash 56, dsmash 58.

Movement: jab3 takes a half step in (vx 512 on frames 1 to 5, about 5 px); ftilt steps 8 px on frames 4 to 10 (vx 300); dash attack leaps, vx 900 on frames 0
to 13, then 0 (he plants); fsmash steps 10 px on frames 12 to 19 (vx 320), then 0.

### Ultimate next to the Knight (frames counted from 1, from ultimateframedata.com)

| Move | Ike: hits on, free on, damage | Sephiroth | Knight (hits on from 1; free on as the bands count it) |
|---|---|---|---|
| Jab 1 | 4, 23, 2.5 | 5, 28, 2.5 | 7, 26, 2.5 |
| Forward tilt | 12, 41, 12.5 | 14, 37, 12 | 12, 40, 13.5 |
| Up tilt | 11, 39, 12 | 10, 37, 14 | 11, 40, 13 |
| Down tilt | 7, 28, 8 | 9, 42, 8 | 9, 30, 11 |
| Dash attack | 15, 47, 14 | 14, 46, 13 | 15, 50, 15 |
| Forward smash | 31, 83, 22 | 24, 67, 20 | 22, 68, 23 |
| Up smash | 25, 70, 17 | 23, 63, 17 | 17, 62, 19.5 |
| Down smash | 13 and 32, 70, 19 | 21, 53, 16.5 | 11 and 22, 64, 19 |
| Neutral air | 10, 59, 7.5 | 9, 33, 8.5 | 9, 48, 11 |
| Forward air | 11, 51, 13 | 13, 41, 11 | 12, 46, 14 |
| Back air | 7, 54, 14 | 15, 46, 14.5 | 10, 46, 15 |
| Up air | 13, 56, 11 | 16, 53, 11 | 11, 46, 13 |
| Down air | 16, 54, 15 | 19, 61, 15 | 17, 60, 17 |
| Standing grab | 7, 36 | 7, 36 | 9, 37 |

He is a little faster than Ike on smashes, because our sword bands stop forward smash at frame 31 and up smash at 25
and those are Ike's exact numbers; slower than the Gladiator and the Ronin everywhere.

## Hitboxes

Each line is one hitbox: frames, then a circle (x, y, r) or a capsule (x, y to x2, y2, r). On a sweeping cut the
blade is a capsule per frame, haft from the hands to mid-blade, edge from mid-blade to the point. Design values:
they move onto the drawn blade once the drawings exist (`hitfit.py`), as the Ronin's did.

**jab1** (level slash at chest height): f6-7, edge (20, -28)-(36, -28) r 5; haft (4, -28)-(18, -28) r 5.
**jab2** (backhand return, the blade rising in front of him): f5-7, edge (22, -30)-(46, -40) r 5; haft (5, -26)-(18, -29) r 5.
**jab3** (half step, diagonal finisher from high to knee height): f6 edge (22, -46)-(40, -38) r 7; f7 edge (30, -32)-(50, -22) r 7; f8-9 edge
(30, -18)-(48, -10) r 7 (the tip at knee height); haft f6-9 (4, -30)-(26, -26) r 7.

**ftilt** (Zwerchhau with a step): f11 edge (12, -40)-(42, -38) r 8 (sword over his shoulder, coming round);
f12-13 edge (34, -32)-(60, -30) r 8 (level, full reach); f14 edge (30, -24)-(54, -18) r 8; haft f11-14
(6, -30)-(32, -30) r 7. Reach 68.

**utilt** (Kronhau: rising in front, vertical overhead, falling behind): f10 edge (30, -8)-(46, -22) r 9 (in front, low); f11-12 edge (14, -48)-(30, -62)
r 9; f13 edge (-6, -62)-(6, -68) r 9 (straight up); f14-15 late (-30, -52)-(-44, -36) r 9 (behind); haft f10-15
(0, -30)-(14, -46) r 8.

**dtilt** (kneeling floor sweep): f8 edge (30, -4)-(50, -2) r 7; f9-10 edge (38, -4)-(58, -2) r 7; haft f8-10
(10, -8)-(34, -4) r 6. Reach 65. Low enough to hit a crouching or lying opponent.

**dash_attack** (leap into a Scheitelhau): f14 edge (26, -60)-(46, -50) r 10 (sword above, coming down);
f15-16 edge (40, -40)-(70, -12) r 10; haft f14-16 (14, -40)-(38, -30) r 8; f17-20 late, ground (56, -4)-(86, -2)
r 10. Reach 96 with the leap.

**fsmash** (Zornhau): f21 edge (8, -70)-(28, -76) r 11 (sword straight up, the arc starting); f22 edge
(40, -58)-(62, -48) r 12; f23 edge (48, -32)-(70, -14) r 12; haft f21-23 (0, -44)-(36, -40) r 10;
f24-27 late, the blade in the floor (40, -6)-(72, -2) r 11. Charge on frame 9 (sword drawn back over his shoulder).
Reach 78 with the step.

**usmash** (front floor to over the head to behind): f16-17 edge (30, -6)-(50, -14) r 11 (front, low);
f18-19 edge (14, -56)-(24, -76) r 11 (overhead); f20 edge (-6, -72)-(-20, -58) r 11; f21-22 edge (-26, -40)-(-46, -18)
r 11 (behind, low); haft f16-22 (0, -40)-(12, -54) r 9. Charge on frame 7 (sword low in front, both hands).

**dsmash** (front, then turn and back): f10-12 edge (34, -6)-(58, -4) r 9; haft (10, -8)-(34, -6) r 8;
f21-23 back edge (-34, -6)-(-60, -4) r 9; haft (-10, -8)-(-34, -6) r 8. Charge on frame 6 (sword drawn back
low behind him).

**nair** (full circle at arm's length): the edge goes round once over frames 8 to 17: f8-9 front (34, -30)-(52, -28);
f10-11 above (6, -64)-(10, -80); f12-13 behind (-34, -30)-(-52, -28); f14-15 below (6, 4)-(10, 20); f16-17 front
again (34, -26)-(50, -24); all r 9. Haft a circle (0, -28) r 22, f8-17.

**fair** (overhead arc in front): f11 edge (16, -66)-(30, -80) r 10; f12 edge (40, -50)-(58, -40) r 10;
f13 edge (44, -20)-(60, -10) r 10; f14 edge (22, 0)-(34, 12) r 10 (under him); haft f11-14 (6, -36)-(30, -36) r 8.
Reach 66.

**bair** (backhand sweep): f9 edge (-20, -50)-(-36, -54) r 10; f10-11 edge (-38, -30)-(-62, -28) r 10; haft f9-11
(-6, -30)-(-34, -30) r 9. Reach 66 behind.

**uair** (half-sword thrust straight up): f10-14 edge (4, -62)-(8, -92) r 9 (the point); haft f10-14 (0, -40)-(4, -62)
r 8. A line, not an arc: reach 92 px above his feet.

**dair** (an arc under him): f16 edge (30, -10)-(40, 10) r 9 (front); f17-18 edge, **meteor** (6, 14)-(10, 32) r 9
(straight under him); f19-20 late (-30, -10)-(-40, 10) r 8 (behind); haft f16-20 (0, -12)-(6, 10) r 8.

**getup_attack**: the shared rule (behind f18-19, front f23-24, 7 %, 48 80/48); hitboxes at the Ronin's points +6 px
out (his sword is longer).

## Design targets for fighter_check (it measures the real ones)

| Move | Reach target | KO % target (edge / haft), against the Gladiator | Shield, defender's advantage at the edge |
|---|---|---|---|
| Forward tilt | 68 px | 150 / none | about 16: punishable by anything |
| Dash attack | 96 px | 140 / 190 | about 24 |
| Forward smash | 78 px | 90 / 130 | about 30 |
| Up smash | 50 px above | 105 / 140 | about 28 |
| Down smash (front, back) | 64 px both sides | 120 / back 110 | about 30 |
| Back air | 66 px | 115 / 160 | about 8 |
| Forward air | 66 px | 140 / none | about 9 |

He must still pass every rule the other two pass; no ground move punishable on hit (iasa_hit handles the smashes);
and CPU matches against both should land near even. If he is too strong: first trim the edge damage, then the
weight; if too weak: shorten the smash endlag by 2 to 4 frames before anything else.

---

# Research: big swords in other games, and what to take from each

| Source | What it does | What the Knight takes |
|---|---|---|
| **Ganondorf, Bowser, King K. Rool** (Ultimate; ultimateframedata.com/stats and each fighter's page) | The heavyweights: weight 118 to 135, jab on frame 7, forward tilt 10-12 for 11 to 14 %, forward smash 19 to 29 for 19 to 24 %, slow walks (0.77 to 0.90 u), fast falls, low jumps, 5 to 6 frames of heavy landing lag | His body: weight, walk, run, gravity, fall speed, jump heights and landing lag (see Body). Their damage: his hits do 13.5 % (tilt) to 23 % (smash) |
| **Ike** (Smash Ultimate; ultimateframedata.com/ike) | The heaviest swordsman (107). Forward smash hits on frame 31, lasts 83 frames, does 22 %. Down smash hits front at 13, back at 32. Huge ending lag everywhere | The rhythm: slow wind-up, one huge hit, long recovery. The front-then-back down smash. Weight about 107 |
| **Sephiroth** (Ultimate; ultimateframedata.com/sephiroth) | The longest blade in Smash. Forward smash at 24 for 20 %. His up and down smash carry armour (the wing) | The reach: hitboxes far out along the blade. The armour idea becomes the Knight's trait |
| **Cloud** (Ultimate) | A buster sword swung in big, fast, flat arcs; up air and forward air sweep half circles | Big arcs that still read in a few frames; the up air half circle |
| **Hero** (Ultimate) | A knight with a sword and shield; his smashes can land a critical hit | Knightly bearing and a clean, upright silhouette (not his randomness) |
| **Siegfried** (Soulcalibur) | Zweihänder fighter with stances; the sword rests on his shoulder in "Chief Stance"; huge horizontal sweeps | The shoulder rest for the grab and the counter; the wide horizontal Zwerchhau as his poke |
| **Nightmare** (Soulcalibur) | The same style, heavier and more brutal: long-reaching downward chops, strong armoured moves | The exaggeration: a pause at the top of the swing, then a violent fall; the ground hit |
| **Guts** (Berserk and the Band of the Hawk, 2016) | The Dragonslayer: a sword so heavy every swing turns his whole body and clears a crowd; the Berserker armour ignores hits | Whole-body swings (hips turn before the arms); smears and dust on the ground hit; the armour trait |
| **Monster Hunter's Great Sword** (World and Rise) | Charged slashes in three levels, ending in the True Charged Slash; a shoulder tackle that keeps the charge going | The neutral special's three charge stages and the reward for committing; the forward throw's shoulder charge |
| **Greatswords and colossal swords** (Dark Souls, Elden Ring) | Slow heavy attacks with poise (you are not knocked out of them), charged heavies, jumping attacks that crash down | The leap into the dash attack; armour during smash wind-ups; the "committed" feel |
| **Warden** (For Honor) | A longsword knight: a shoulder bash and half-sword thrusts | The half-sword lunge (side special) and the shoulder charge |
| **Kingdom Come: Deliverance** | Historical longsword combat: master strikes, half-swording, the pommel strike | Real names and real body mechanics for every pose |

The real art behind it: Liechtenauer's master strikes (Zornhau, Zwerchhau, Scheitelhau, Krumphau, Schielhau) and
Joachim Meyer's 1570 book, which shows wide, whole-body longsword cuts, half-swording and the murder-stroke. Those
poses are what the Knight's drawings should look like: knees bent deep, hips turning, the sword far from the body.

---

# The art: rig poses and pose lines

The Knight is drawn locally in ComfyUI from 3D rig poses (`D:\RelicBrawl-work\localart`). His master still comes from
`previews/knight_kit` (WastelandTheme). The rig itself has to be built first (`docs/pipeline/NEW_FIGHTER.md`, step 3);
the anims go in `tools/art/model3d/fighters/knight_anims.py` (copy `ronin_anims.py`).

**Rules for every pose (the owner: "wide-reaching", "exaggerated", "thematically styled"):**

- The silhouette must read in black: the sword never hides behind his body; it is drawn far from him, at full arm's
  length.
- Wind-ups go further back than real life: the sword behind his back, his chest turned away from the opponent.
- The hips lead, then the chest, then the arms, then the sword (the NEW_FIGHTER.md "motion" rule). He leans into
  every cut; knees bent deep; the back heel off the floor.
- At the contact frame the blade is in a straight line with his arms, the edge leading.
- Follow-through overshoots: the sword ends past where it hit (in the floor, behind him), and he holds it there a
  beat before recovering. That pause is what makes him heavy.
- Both hands on the hilt for every main attack, the jabs included (they are slashes now), except the grab.
- Effects (only if wanted, and subtle, the owner's rule): a smear on the arc's fastest two frames, dust on the ground
  hits.

Drawings per move: about one per 2 game frames on the active frames, one per 3 or 4 elsewhere (the Ronin's density).

| Move | Rig poses (in order) | Drawings | The pose line for the art step |
|---|---|---|---|
| idle | low guard as in `poses/knight_ground.png` IDLE (hilt at the hip, the sword angled down and forward), breath in, breath out | 10-12 | A heavy knight in a wide low guard, knees bent, longsword held low across his body, breathing slowly |
| jab1 | guard, sword drawn a little to his sword side, level slash across at chest height | 6 | Upright stance, feet planted, the blade level at chest height pointing forward, fists in front of his chest, elbows tucked: a fast snap, not a lunge |
| jab2 | slash ended, wrists crossing, backhand cut back and up, held | 6 | Same feet. The blade pointing up and forward 30 degrees above level, fists at his off shoulder with the wrists crossed; the blade stays in front of and above the helm, the eye slit clear |
| jab3 | sword lifted high on his off side, half step, diagonal cut down through the front, tip at knee height, recover | 10 | A half step forward, front knee bent, back leg straight; the blade pointing forward and down 30 degrees, tip at knee height, fists in front of his belt, torso leaning into the cut |
| ftilt | shoulder load (sword back over his right shoulder), step, level cut at full reach, overshoot, recover | 12 | A stepping Zwerchhau: a level head-height cut, arms straight out, the blade a long flat line ahead of him |
| utilt | dip, blade rising in front, hilt thrown straight up (blade vertical), point falls behind, recover | 12 | The Kron: both arms locked straight up, the blade vertical above his helm like a crown |
| dtilt | drop to one knee, the blade along the floor, sweep, recover | 9 | Down on one knee, the longsword sweeping flat along the floor at full length |
| dash_attack | run, leap with the sword raised high behind his head, Scheitelhau down, blade in the floor, pull it out | 14 | A leaping crown-strike, the sword raised over his head, then smashed straight down into the ground far ahead |
| fsmash | wind-up (sword far behind over his shoulder, back arched; the charge pose), sword overhead, diagonal down, blade in the ground, hold, pull out | 18 | A Zornhau: the longsword raised behind his head, then brought down in a huge diagonal arc into the ground in front, body leaning hard into it |
| usmash | squat with the sword low in front (the charge pose), rising, overhead, behind, recover | 16 | A huge overhead arc from the floor in front, over his head, to the floor behind, arms fully extended |
| dsmash | low crouch with the sword back (charge), front sweep, turn, back sweep, recover | 16 | A low sweep in front along the floor, then a full turn and a sweep behind |
| nair | sword out level, quarter turns x4, recover | 12 | Spinning in the air, the sword held out at arm's length all the way round |
| fair | sword overhead, front arc, under his feet, recover | 12 | In the air, a big overhead chop in front of him that swings down past his feet |
| bair | look over the shoulder, backhand sweep behind, recover | 10 | In the air, a backhand sweep behind him, shoulders turned, the blade a long line behind |
| uair | sword drawn down along his body, left hand onto the blade, thrust straight up, recover | 10 | In the air, a half-sword thrust straight up, one gauntlet on the hilt and one on the blade |
| dair | sword raised in front, arc under him (meteor pose: point straight down), behind, recover | 14 | In the air, the sword swinging in a half circle under his feet, point straight down at the bottom |
| getup_attack | lying, low sweep behind, low sweep in front, up | 12 | Rising from the floor with a low sweep behind and then in front |
| grab family | grab wind-up, reach (left gauntlet out, sword on the right shoulder), miss, dash grab lunge, hold | 5 | Reaching out with the left gauntlet, the longsword resting on his right shoulder (Siegfried's Chief Stance) |
| pummel | pommel punch to the helm | 1 | The pommel driven forward into someone's helm, blade back over his shoulder |
| throws | f: shoulder load, shoulder charge; b: step across, hip throw, follow; u: crouch, heave overhead, follow; d: lift, drop, Mordschlag (gripping the blade, pommel hammered down) | 10 | Armoured wrestling and the murder-stroke; not a sword swing |
| victim and footstool | grabbed, hit while held, thrown, stepped on (ground), stepped on (air), footstool jump | 6 | As the other two fighters' sets |
| movement and shared | walk, run, skid, crouch, jumpsquat, jump, fall, double jump, land, tumble, ledge set, shield, rolls, dodges, hit, knockdown, getups, dizzy, teeter, shield break, victory | as the Ronin's, but walk and idle get more drawings (slower cycles: idle 10-12, walk 12) | Heavy: see "How the movement looks". Match the original sheets (`poses/knight_move.png`): sword on the shoulder for walk and run, deep crouch for jumpsquat and landing |

The per-animation prompts, his style brief and the style rules are in [knight_prompts.md](knight_prompts.md).

Not decided here (the owner's call): his colours and the surcoat (cream, from the kit), and whether his smashes get
a subtle effect.

## What I would like the owner to judge

1. Is "the whole arc hits, strong at the outer half" the right idea for him, next to the Ronin's tip?
2. Is he slow enough to feel heavy and fair (forward smash on frame 22; Ike's is 31)?
3. The medieval names and the throws (shoulder charge, hip throw, heave, murder-stroke): right flavour?

## Not certain

- All numbers are design values, not measured. Build `content/moves/longsword.json` from this, run
  `python tools/art/fighter_check/check.py knight gladiator --matches 40` and `... knight ronin`, and tune.
- `art/anims/timings.json`'s `longsword` class holds older placeholder numbers; it must be set to these when the
  move file is built (test_content compares them).
- The heavier body (gravity, fall speed, jumps) breaks the Ronin's "jumps shared" rule: the stage's platforms and
  ledges must be checked for him (`multi_fighter_proposal.md`), and fighter_check needs his own tuning loaded.
- Damage went up for the owner's "a lot of damage"; the KO targets may come out too early. First knob: knockback
  growth on the edge hits.
- The trait needs engine work.
- Ultimate numbers are from ultimateframedata.com (Ike and Sephiroth read today); Cloud, Hero and the other games are
  cited for their style, not their numbers.

## Tuning pass 1 (2026-12-18): the values in the files that differ from the text above

Measured with `tools/art/fighter_check/check.py knight gladiator --matches 0`, which now ends `CHECK OK`. With the
values as first written he KO'd far too early (forward smash edge at 29 %), the jab chain dropped jab2, and the
short-hop forward and back air missed a standing fighter. Each change below answers one line of this design. Damage,
frame data, reach and angles are as written unless a row says otherwise.

| Value | As written | Now | The line it answers | Measured |
|---|---|---|---|---|
| Forward smash edge, kbg | 85 | 43 | target KO 90 % ("Early KOs"; the targets table) | 91 % |
| Forward smash haft, kbg | 60 | 44 | target 130 % | 130 % |
| Forward tilt edge, kbg | 80 | 50 | target 150 % | 152 % |
| Dash attack edge, bkb / kbg | 70 / 80 | 53 / 50 | target 140 % | 139 % |
| Dash attack haft, bkb / kbg | 60 / 60 | 57 / 50 | target 190 % | 191 % |
| Dash attack haft, first frame | 14 | 15 | "edge 15 %": the haft was out with the edge and nearer, so the edge never landed first | edge first from 74 px |
| Up smash edge, bkb / kbg | 40 / 100 | 30 / 75 | target 105 % | 106 % |
| **Up smash edge, damage** | **19.5 %** | **17.5 %** | target 105 %; "if he is too strong: first trim the edge damage" | 106 % |
| Up smash haft, bkb / kbg | 45 / 80 | 35 / 75 | target 140 % | 142 % |
| Down smash front, bkb / kbg | 40 / 90 | 32 / 50 | target 120 % | 121 % |
| Down smash back, bkb / kbg | 40 / 95 | 29 / 50 | target 110 % | 109 % |
| Forward air edge, kbg | 80 | 55 | target 140 % | 139 % |
| Back air edge, kbg | 90 | 60 | target 115 % | 115 % |
| Back air haft, kbg | 70 | 65 | target 160 % | 161 % |
| Forward air haft, height | y -36 | y -20 | "short-hop aerials" (step 2 of the check): must touch a standing fighter on 2 frames | passes |
| Back air haft, height | y -30 | y -20 | the same | passes |
| jab1 and jab2 haft, angle | 180 | 361 | "the jab chain": 180 pulled a touching fighter behind him, where jab2 cannot reach | 36 of 36 cases |
| iasa_hit: jab1, jab2, jab3 | none | 14, 19, 35 | "no ground move punishable on hit" | none punished |
| iasa_hit: forward tilt, up tilt | 36, none | 34, 35 | the same | none punished |
| iasa_hit: forward, up, down smash | 60, 56, 58 | 55, 42, 34 | the same ("iasa_hit handles the smashes") | none punished |
| full_hop_boost | 2392 | 1830 | "about 77 %"; "measure the real heights in the sim and trim" | 77 % (short hop 76, double jump 79) |
| jab3, hitlag | 100 | 150 | every move sits in the bands; jab3's hitlag band starts at 150 | |

What this pass could not settle from the text, for the designer:

- **"Knob: the kbg of the edge hitboxes only" and "Damage stays" could not both hold with the targets.** The bands
  stop kbg at 75 for the up smash and at 50 for the down smash and the dash attack, so those also lost base knockback,
  and the up smash lost 2 % of damage (with 19.5 % and the band's lowest launch it KO'd at 92 %). Either the up smash's
  damage, its target, or its band has to give; the target was kept.
- **The rule of thumb "10 % less kbg moves a KO about 10 % later" is far off here**: the forward smash needed kbg
  85 to 43 to move from 29 % to 91 %.
- **The on-hit endings are much earlier than written** (down smash 58 to 34). With the lower launch a hit at 0 to 60 %
  leaves the other fighter close and free first. The other way to pass the rule is more base knockback, which moves
  the KO percents. A miss is as slow as written; only a hit ends sooner.
- **"Against the light Ronin each comes about 10 % sooner": measured 2 to 6 % sooner** (not re-measured after tuning).
- **The jabs are a sword-jab string after Ike's in Ultimate (the owner, 2026-12-18: "His jabs should be slashes";
  the details are the supervisor's call).** Poses: the art audit's A3 to A5. What changed in the data, against the
  pommel strike, hook and turn first written:
  - Frames: none. Start on frame 6, the same lengths and endings, so a miss is as punishable as before.
  - Reach (centre to centre): jab1 47 px (26), jab2 55 px (42), jab3 77 px (72). The audit's "about 45 px" is jab1.
  - Damage: 2.5 / 2.5 / **4** (the finisher was 7, its haft 5 and now 3). The string does 9 %, not 12.
  - jab1's launch: 15/10 (was 25/20), so jab2 still reaches a fighter hit at jab1's tip.
  - jab1 `iasa_hit` 14 (was 20): with the lower launch he was punished on hit.
  - jab2 no longer steps; jab3 takes the half step instead.
  - jab3 still launches 60/80, but with 4 % it KOs at 190 % at the centre (122 before): a light launcher.
  - **One limit found:** with jab1 reaching 51 px, the Knight's jab punished the Gladiator's down smash on hit at
    0 %, so jab1 stops at 47. Any longer needs that looked at first.
  - Still -16 on shield; a shield grab (28 px) only reaches him up close. The comparison rows in sections 2 and 3
    that give jab 1's reach as 26 are for the old pommel strike and were not recalculated.
- The reach targets in the table are from his own position to the tip; the check measures centre to centre and
  reports more (forward smash 98, forward tilt 85). Not changed.

## Tuning pass 2 (2026-12-18, the owner after playing him: "he does so much damege maybe less ko potential on his jab")

The files win over every damage, bkb and kbg above. Every move but the jabs now deals 1.1 to 1.25 times the Gladiator's
damage (it was up to 2 times). kbg was solved from the knockback formula so the smashes KO where they did and the tilts and
aerials about 10 % later. Frames, reach and angles are unchanged. Measured, sweetspots, on the Gladiator at the centre:

| Move | Damage was | Now | KO % was | Now |
|---|---|---|---|---|
| jab3 | 4.0 | 4.0 | 190 | none |
| Forward tilt | 13.5 | 11.0 | 152 | 167 |
| Up tilt | 13.0 | 8.0 | 103 | 127 |
| Down tilt | 11.0 | 7.5 | 115 | 132 |
| Dash attack | 15.0 | 11.0 | 139 | 154 |
| Forward smash | 23.0 | 18.5 | 91 | 92 |
| Up smash | 17.5 | 16.0 | 106 | 107 |
| Down smash front / back | 17.0 / 19.0 | 13.5 / 14.5 | 121 / 109 | 122 / 110 |
| Neutral air | 11.0 | 10.0 | 125 | 137 |
| Forward air | 14.0 | 11.5 | 139 | 153 |
| Back air | 15.0 | 13.5 | 115 | 127 |
| Down air | 17.0 | 14.5 | 124 | 136 |

The jab3 haft has bkb 58, not 50: at 50 the Gladiator could punish it on hit at 0 %.
