# Animation guide: how a paper doll moves

How to write, look at and judge an animation (PLAN §2.2, §3.3). The game draws exactly what the tools draw: `view/doll_anim.gd` and `tools/art/doll.py` do the same maths and a test compares them.

## Where animations live

`art/anims/<library>/*.json`, each file `{"_note": "...", "anims": {name: anim}}`. A library is every file in its folder; a name may appear once per library.

| Library | Holds | Drawn with |
|---|---|---|
| `<warrior>` (15 of them) | his own `idle`, `walk`, `run`, `taunt`, `victory` and the 15 attacks of his weapon class, in his own fighting style | that warrior |
| `shared` | movement and reactions every warrior does the same way (`art/anims/timings.json`: `shared_anims`) | any warrior |
| `grab` | `grab`, `pummel`, four throws | any warrior |
| `abilities` | generic special-move bodies (`ability_anims`) | any warrior |
| `_example` | three worked examples: read `art/anims/_example/example.json` first | the Gladiator |

A warrior holding another class's weapon plays that class's lead warrior's attacks (gladiator short_sword, ronin katana, knight longsword, huscarl great_axe, hoplite spear, jaguar mace) and keeps his own idle, walk, run, taunt and victory.

**Timings are fixed per weapon class** in `art/anims/timings.json`: each attack's `len`, `active` windows and smash `charge` frame. Use those numbers exactly, so one set of hitbox data fits every warrior of the class. Style lives in the poses, never in the timing.

## The format

```json
"fsmash": {"len": 46, "active": [[14, 17]], "charge": 6, "keys": [
  {"f": 0, "ease": "out", "pose": {}},
  {"f": 6, "ease": "inout", "root": [-4, 1], "pose": {"torso": -12, "uarm_b": 138, "farm_b": -30, "main": -24}},
  {"f": 45, "pose": {"uarm_b": 360}}
]}
```

- `len`: frames at 60 a second, numbered from 0. `loop`: true for cycles (the last key eases back to key 0). `air`: true for aerials and anything done off the ground. `active`: `[[first, last], ...]` hit frames. `trail`: frames that draw the weapon streak (default: the active frames). `charge`: the frame a smash holds while the player charges; the game adds the shake.
- `keys`: in frame order, the first at `f` 0. A key's `pose` is `{joint: degrees}`; **a joint left out of a key is at rest in that key** (0), so repeat a joint in every key where it should stay turned. `root` `[x, y]` moves the whole body in px (x forward, y down; default 0, 0). `ease` shapes the move from this key to the next: `linear`, `in` (starts slow), `out` (ends slow), `inout`, `snap` (most of the move in the first quarter), `in3` (very slow start, whip at the end), `hold` (stay on this key, then jump). `hide`: item slots hidden until the next key (`["main"]` while a thrown spear is away). `shake`: 1 jitters the body 1 px until the next key.
- `two_hand`: true and the near arm (`uarm_f`, `farm_f`) is not keyed: every frame it is solved so the near hand holds the weapon's second grip. `"elbow": -1` bends that elbow the other way. When the grip is out of the near arm's reach (18 px from the near shoulder) the arm points at it, so bring the weapon in front of the chest for two-handed poses.

Joints (15): `pelvis` (turns the whole body about the hips), `torso`, `head`, `uarm_b`, `farm_b` (far arm: the weapon arm), `main` (the weapon, turning in the far hand), `uarm_f`, `farm_f` (near arm), `off` (the shield or off-hand item, turning in the near hand), `thigh_b`, `shin_b`, `foot_b` (far leg), `thigh_f`, `shin_f`, `foot_f` (near leg). The feet do not follow their shins: read "Legs and feet" below before you key a leg.

**Angles** are degrees clockwise on screen, relative to the rest pose and to the parent. The fighter faces right, so clockwise carries a point at the top of the body forward. For a limb hanging down: negative swings it forward, positive swings it back. Torso and head: positive leans forward. Thighs: negative lifts the leg forward. Shins: positive bends the knee. Feet: positive points the toe down (heel up), negative lifts the toe. Angles are not wrapped: between two keys a joint goes the way the numbers go. An overhead chop goes from 150 (arm up and back) through 200 to 265 (arm forward and low), not from 150 to -95, which would swing backwards through the legs. A move may end at 360 where rest is 0.

**The body in numbers** (px from the ground under the pelvis; x forward, y down, so up is negative): pelvis joint (0, -34), head top about y = -90, far shoulder (-9, -56), near shoulder (10, -54), weapon hand at rest (-16, -31), near hand at rest (17, -39). Near leg: hip (7, -31), knee (9, -18), ankle (11, -5). Far leg: hip (-6, -30), knee (-10, -15), ankle (-13, -5). The weapon arm reaches 27 px from its shoulder, the near arm 18 px, a leg 26 px from its hip to its ankle (near thigh 13 + shin 13, far thigh 15.5 + shin 10.5).

**Layers, front to back:** off-hand item, near arm, head, far arm, weapon, pelvis, near leg (foot over shin over thigh), torso, far leg (foot over shin over thigh). So a shield covers whatever passes behind it: swing the near arm aside (turn `uarm_f`, `off`) when a strike must read, or strike over or under the shield. The weapon passes behind the head and the near arm. The near leg passes in front of the far leg, and the far leg is drawn darker so the two read apart.

The parts only turn. Nothing scales, flips or bends, and the body always shows its three-quarter right side. A spin in the air is the `pelvis` turning 0 to 360 with the limbs tucked. A back attack keeps the body facing right and throws the weapon arm behind. A roll is the pelvis turning with `root` moving.

## Legs and feet

A leg is a thigh, a shin and a foot, each a part with round ends so a bent knee or ankle stays closed. **Today only the Gladiator's body has foot parts** (`tools/art/legs.py` makes them after his cut). On the other 14 warriors the foot is still painted into the shin part and turns with the shin, and a keyed `foot_f` or `foot_b` draws nothing there. Key the feet anyway: the shared libraries play on every body, and each warrior gets his feet when his legs are rebuilt.

**The foot rule.** A foot sits at the end of its shin (the ankle) and takes its turn from the **pelvis**, not from the shin.

- Pelvis upright (0) and no foot key: the foot lies level on the ground whatever the thigh and the shin do. A crouch, a lunge, a deep knee bend, a step need no foot key to stay flat.
- The pelvis turns: the feet turn with it. In a roll, a tumble or a spin (`pelvis` 0 to 360) the feet stay in line with the body with no foot key.
- A key's `foot_f` / `foot_b` is the pitch from there. Above 0 = toe down, heel up: the push-off of a step (20 to 35), a foot trailing or hanging in the air (30 to 60), kneeling on the toes (60), a pointed kick. Below 0 = toe up: a heel strike (-10 to -20), a braced front foot.
- A leaning pelvis tips a standing foot by the same angle: key the foot to minus the pelvis angle to keep it flat. `pose_tool.py --foot-f / --foot-b` writes that for you.
- Like every joint, a foot left out of a key is at 0 in that key: repeat the pitch in each key where the foot should stay tipped.

**Reach.** The legs are straight at rest: hip to ankle is the full 26 px. So with both feet down the body cannot rise (`root` y below 0 pulls the feet off the ground), and any step, lunge or wide stance needs the body to sink first. Ground points a foot can reach (rest: x = 11 near, x = -13 far): `root` y 0: 13 and -14; y 2: 18 and -19; y 4: 22 and -22; y 6: 24 and -24. Sinking bends the knees fast: 1 px about 30 degrees, 2 px 45, 4 px 63, 8 px 90. Sink only as far as the pose needs, or a stance turns into a squat. The far shin is short (10 px under a 15 px thigh), so a high far knee looks stubby: lift the near knee when a move lets you choose.

**The ground.** A foot target's y = 0 stands the foot as at rest, where the near sole is 1 px above the ground line and the far sole 1 px below it (the style key's stance). Use y = 0 for a planted foot. For feet that travel over the ground (walk, run, a crossing step) use y = 1 near and y = -1 far: both soles then run on one line.

**Two legs, not one.** The near hip is 13 px ahead of the far hip (the body is three-quarter on), so each foot has its own track around its own hip: in the walk the near foot goes from x = 1 to 20 and the far foot from x = -21 to -2, so the near foot is always ahead of the far foot. A far foot sent ahead of the near foot hides behind the near leg; a near foot sent behind the far foot makes an X. As the near foot leaves the ground it kicks up high, knee forward, so it passes over the far leg instead of through it. When the legs must cross (a turn, a crossover step), do it in 2 or 3 frames, with the passing knee lifted so a gap shows between the legs.

## Tools

Work out a pose instead of guessing angles:

```
python tools/art/pose_tool.py ronin --torso=12 --head=-6 --hand=20,-58 --blade=-30 --foot-f=18,0 --foot-b=-14,0 --root=4,2 --two-hand --out art/previews/anims/ronin/_pose.png --ref ronin_ground:6
python tools/art/pose_tool.py gladiator --torso=6 --root=2,3 --foot-f=18,0,-15 --foot-b=-16,0,30 --out art/previews/anims/gladiator/_pose.png
```

It starts from the angles you give (`--torso`, `--pelvis`, `--head`, `--pose '{...}'`), then solves the limbs: `--hand` puts the weapon hand at a point, `--blade` aims the weapon in the world (0 forward, -90 straight up, 90 down, 180 back), `--off-hand` places the near hand, `--shield` keeps the off-hand item at an angle whatever the arm does (0 = upright as at rest), `--foot-f` and `--foot-b` put the feet down, `--root` shifts the body (crouch: `--root=0,8` with both feet solved back to y = 0). `--near '{previous key pose}'` picks the full turn closest to the previous key. It prints the key (`root` and `pose`) and how far any target is out of reach, and with `--out` draws the pose, with `--ref sheet:panel` beside the reference panel. Write every value with `=`.

`--foot-f=x,y[,pitch]` (near foot) and `--foot-b=x,y[,pitch]` (far foot): x, y is the ground point under the ankle. y = 0 stands the foot as at rest, negative lifts it; the first line the tool prints gives the rest points (`foot-f (11, 0)  foot-b (-13, 0)`). The leg is solved so the ankle sits over that point and the foot comes out flat on the ground, whatever the knee and the pelvis do. `pitch` tips the foot: above 0 onto its toe (heel up, the toe stays where it was), below 0 onto its heel (toe up, the heel stays). The second line above is a stride: the near foot lands heel first, the far foot pushes off its toe. To keep a foot planted through a move, give it the same x, y in every key and change only `--root` and the body. The tool prints `foot_f` / `foot_b` out of reach in px when a leg is too short for the target: sink the root or bring the foot in.

Walk and run are generated, not keyed by hand:

```
python tools/art/gait.py gladiator --out art/previews/rig         # rewrites "walk" and "run" in art/anims/gladiator/stance.json; draws walk.gif, run.gif, walk_strip.png, run_strip.png
python tools/art/gait.py gladiator --out art/previews/rig --dry   # the same pictures without writing the file
python tools/art/gait.py gladiator --out art/previews/rig --game  # also walk_game_speed.gif and run_game_speed.gif: the ground at the game's speed
```

Each foot follows a step path: heel strike, flat while the body passes over it, toe-off, swing. The numbers for a warrior (stride, lift and kick, body drop and bob, arm swing) are one line per cycle in `GAITS` at the top of `tools/art/gait.py`; a new warrior gets his own entry there. How long a foot is down is worked out so the cycle covers the game's own full speed (`core/fighter.gd` `WALK_SPEED` and `RUN_SPEED`, times the view's 2): the Gladiator's 20-frame walk covers 4.83 px a frame and his 14-frame run 7.37, and when those speeds change, running the script again is all it takes. It prints that ground speed, how far a planted foot slides and leaves the ground (keep both under 0.5 px) and whether a leg is out of reach (keep 0). The weapon and the shield hold the angles of key 0 of his `idle`. The game plays the cycles at the fighter's speed: see "Playback speed" below.

Legs 26 px long put at most about 24 px of ground under a planted foot, so at 4.83 px a frame a foot is down 5 frames at most (4 in the Gladiator's walk): the full-speed walk is a jog, with both feet off the ground between steps (`anim_preview.py` notes it). A walk that always has a foot down covers about 1.5 px a frame at most, at a brisk 4 steps a second.

After a new cut of the Gladiator's body, `python tools/art/legs.py` rebuilds his legs with feet and puts the foot bones back into `art/rig.json` (`--undo` restores the first cut's legs; `art/previews/rig/stress.png` shows the legs in eight extreme poses).

Look at an animation:

```
python tools/art/anim_preview.py ronin --out art/previews/anims/ronin [--anims fsmash jab1] [--gif] [--every 2]
python tools/art/anim_preview.py shared --warrior huscarl --out art/previews/anims/shared_huscarl
python tools/art/anim_preview.py ronin --match fsmash:6=ronin_ground:10 fsmash:15=ronin_ground:11 --out art/previews/anims/ronin/_match.png
```

It writes one strip per animation (every frame; red bar = active, blue = the charge frame, yellow dot = a key) and `qa.json`, and prints the problems: a missing animation, a `len`, `active` or `charge` that differs from the class timings, the body sinking below the ground, an attack that starts or ends more than 30 degrees off the warrior's idle stance, a weapon tip that moves less than 5 px a frame while active. With `--anims` it draws and checks only those animations, so you can get one move to 0 problems while the rest of the library is still unwritten. `--match` puts frames beside reference panels. Read the strips with the Read tool; they are the only way to know what an animation looks like.

In the engine: `godot --path . res://view/move_viewer.tscn` plays everything at game speed (keys on screen).

## Playback speed

A walk or run cycle plants its feet only while the stage passes under the fighter as fast as the cycle's own ground. So the game view does not play these cycles one animation frame per game frame. Like Smash Ultimate, whose walk plays faster or slower with the walk speed, each game frame it advances

animation frames = the fighter's ground speed / the cycle's ground distance per animation frame

The ground speed is `abs(vx)` in view px a frame (`abs(vx) / 256 * 2`: sub-pixels to world px, times `VIEW_SCALE`). The view keeps the frame as a float per fighter, starts it at 0 when the cycle begins (from DASH into RUN it carries on, as both play `run`), adds the advance every game frame (the speed changes while he speeds up and slows down) and wraps it at the cycle's `len` (docs/MVP.md §8.6).

| State | Cycle | Ground per animation frame | Advance per game frame |
|---|---|---|---|
| WALK | `walk`, 20 frames | 4.83 px (`WALK_SPEED` 618 sub-px) | `abs(vx) / 618`: 1.00 at full tilt, 0.50 at half tilt |
| RUN | `run`, 14 frames | 7.37 px (`RUN_SPEED` 943) | `abs(vx) / 943`: 1.00 |
| DASH | `run` | 7.37 px | `abs(vx) / 943`: 1.10 at `DASH_SPEED` 1037 |

`gait.py` makes each cycle cover its full speed, so the divisor is the `Fighter` constant (the default), not the tuned value from `content/tuning.json`: a walk tuned faster plays faster and still plants. The script prints each cycle's ground per frame.

The table is for the paper doll. Drawn frames (`art/frames/<warrior>/`), which the game shows first, give a walk or run cycle's ground per animation frame as `"ground"` in the warrior's manifest, in the frame's own px (the view draws frames 1:1), and the view divides by that. A drawn cycle without `"ground"` plays one frame per game frame, and its feet slide.

## The pose references

`art/reference/poses/<warrior>_<sheet>.png`: Higgsfield key-pose sheets of each warrior in his own style, five per warrior. They are references to match by eye, never traced and never shipped. Panels count left to right, top to bottom.

| Sheet | Grid | Panels |
|---|---|---|
| `ground` | 4 x 3 | 1 IDLE, 2 JAB 1, 3 JAB 2, 4 JAB 3, 5 F-TILT WINDUP, 6 F-TILT STRIKE, 7 U-TILT, 8 D-TILT, 9 DASH ATTACK, 10 F-SMASH CHARGE, 11 F-SMASH STRIKE, 12 U-SMASH STRIKE |
| `air` | 4 x 3 | 1 U-SMASH CHARGE, 2 D-SMASH CHARGE, 3 D-SMASH FRONT (spear class: D-SMASH THROW), 4 D-SMASH BACK, 5 N-AIR, 6 F-AIR, 7 B-AIR, 8 U-AIR, 9 D-AIR, 10 GRAB, 11 PUMMEL, 12 THROW |
| `move` | 4 x 4 | 1 WALK, 2 RUN, 3 SKID TURN, 4 JUMP SQUAT, 5 JUMP, 6 DOUBLE JUMP, 7 FALL, 8 LANDING, 9 CROUCH, 10 SHIELD, 11 DODGE ROLL, 12 HIT, 13 TUMBLE, 14 LEDGE HANG, 15 TAUNT, 16 VICTORY |
| `flow` | 4 x 4 | 1 JAB 3 WINDUP, 2 F-TILT FOLLOW-THROUGH, 3 U-TILT WINDUP, 4 U-TILT FOLLOW-THROUGH, 5 DASH ATTACK WINDUP, 6 DASH ATTACK FOLLOW-THROUGH, 7 F-SMASH FOLLOW-THROUGH, 8 U-SMASH FOLLOW-THROUGH, 9 D-SMASH FOLLOW-THROUGH, 10 F-AIR WINDUP, 11 B-AIR WINDUP, 12 U-AIR WINDUP, 13 D-AIR WINDUP, 14 BACK THROW, 15 UP THROW, 16 DOWN THROW |
| `guard` | 4 x 4 | 1 SPOT DODGE, 2 AIR DODGE, 3 LEDGE CLIMB, 4 LEDGE ROLL, 5 HELPLESS FALL, 6 DIZZY, 7 TEETER, 8 GRABBED, 9 SPECIAL THROW WINDUP, 10 SPECIAL THROW RELEASE, 11 SPECIAL DASH STRIKE, 12 SPECIAL COUNTER STANCE, 13 SPECIAL COUNTER STRIKE, 14 SPECIAL CHARGE, 15 SPECIAL LEAP, 16 SPECIAL POWER UP |

The references are freer than the rig: they turn the body, foreshorten and bend. Take from each panel the line of the body, where the weight is, where the hands and the weapon are and where the weapon points; build that with the rig's turns. Each warrior's style is in `art/warriors.json` (`style`): every pose should show it.

## What makes it good

A fighting-game attack is three beats, and each has a job.

1. **Anticipation (startup).** The body coils the other way first: weight to the back foot, shoulders turned away, weapon drawn back. Short for a jab (2 or 3 frames), long and deep for a smash. Ease `out` into the coil so it settles. The charge frame of a smash is the deepest readable coil.
2. **The strike.** It crosses most of its arc in 1 to 3 frames and the weapon is at full extension on the first active frame. Put a key on the last startup frame (still coiled) and a key on the first active frame (extended) with `linear` or `in3` between them: the blur between two keys is the snap. A strike that eases into its hit looks soft. Through the active frames keep moving a little in the same direction (follow the arc) so the trail draws.
3. **Follow-through and recovery.** Overshoot past the hit pose for 2 to 4 frames (`out`), hold the committed pose a moment for big moves, then return (`inout`) to the stance. Heavy weapons recover slowly and drag the body; light ones flick back.

And through all three:

- **The whole body strikes.** Hips and torso lead, the arm follows, the weapon last. Step or lunge with `root` and the legs; lean the torso into it; let the head stay on the target (turn the head against the torso lean).
- **Feet stay planted** unless the move is a step, hop or lunge. When the root moves or drops, solve the feet back to their ground points with `--foot-f` and `--foot-b` (the same x, y in every key); a lunge moves the front foot forward once and keeps the back foot where it was. A foot that steps leaves from its toe (pitch 20 to 35 on the key before it lifts) and lands on its heel (pitch -10 to -20), then goes flat: a foot that slides flat along the ground reads as skating. The example `fsmash` shows all of it: both feet on their rest points through the coil (`--foot-f=11,0 --foot-b=-13,0` with the root going back), the near foot in the air on the first active frame (`--foot-f=15,-3,-12`), down at x = 22 for the lunge while the far foot rolls onto its toe because that leg has run out of length (`--foot-f=22,0 --foot-b=-13,0,40`), and a step back at frame 39. Its key 17 is `python tools/art/pose_tool.py gladiator --pose '{"torso": 24, "head": -16, "uarm_b": 262, "farm_b": 14, "main": 22, "uarm_f": 30, "farm_f": 6, "off": -22}' --root=9,3 --foot-f=22,0 --foot-b=-13,0,40 --near '{"uarm_b": 206}'`.
- **Clear silhouette.** At the hit frame the weapon should stick out of the body's outline, not lie across it.
- **Arcs, not lines.** Hands and weapon tips travel on curves. Add a key in the middle of a big swing rather than letting one long interpolation cut the corner.
- **Offset the parts.** Not everything arrives on the same frame: the off-hand, the head and the back leg settle a frame or two after the weapon.
- **Start and end at the warrior's own stance** (key 0 of his `idle`), so moves chain without a pop. The game crossfades 3 frames between animations.
- **Idle breathes, walks and runs cycle.** Loops must close: the last key flows back into key 0 at the same speed. In a walk or run the feet alternate, the body bobs once per step, the arms counter the legs, and the weapon keeps its guard. Make them with `gait.py` (above): a planted foot must move back at one steady speed, which hand-set angles do not give. In an idle both feet stay on their rest points: breathe with the root (1 px) and solve the feet back each key.

Aerials: `air` true, root near (0, 0) (the game moves the fighter), legs tucked or trailing, never standing. A flat level foot in the air reads as standing on something: point the toes down (`foot_f`, `foot_b` 30 to 60). They start and end in a loose airborne pose close to the stance.

## Done means

1. `anim_preview.py` prints 0 problems for the library.
2. You have read every strip, frame by frame, and at the first active frame the pose reads as the reference panel's strike (`--match` beside the panel).
3. No frame shows a broken body: an arm through the torso, a hand off the weapon in a two-handed move, a foot under the ground or floating in a planted move, a planted foot that slides or tips, the two legs swapping sides without one visibly passing the other, a limb bent backwards, a shield hiding the whole strike.
4. A person who has never seen the move could name it from the strip, and could tell which warrior it is by how he moves.
