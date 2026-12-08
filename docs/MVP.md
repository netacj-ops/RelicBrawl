# MVP: the first playable fight

This is the building specification for the minimum viable product. Five developers build it in parallel and cannot talk to each other, so this file is the contract. Where it gives a name, a number or an order, use exactly that. Where it differs from `docs/PLAN.md` or `docs/COMBAT.md`, this file wins for the MVP and the difference is listed in §1.3.

Words used: **sim** = the simulation in `core/`. **view** = everything in `view/`. **sub-pixel** = 1/256 of a pixel. **frame** = 1/60 of a second.

---

## 1. Scope

### 1.1 In

- One fighter for every player: the Gladiator, weapon class `short_sword`.
- All 15 normal attacks, from data: `jab1`, `jab2`, `jab3`, `ftilt`, `utilt`, `dtilt`, `dash_attack`, `fsmash`, `usmash`, `dsmash` (with charge), `nair`, `fair`, `bair`, `uair`, `dair` (with landing lag and auto-cancel).
- Smash attacks by Ultimate's flick rule, plus a smash key and a 3-frame "chord" rule so a keyboard is comfortable (§2.3).
- Damage %, Ultimate's knockback formula, launch with decay, hitlag for both fighters, hitstun, tumble, knockdown and getup, DI, the Sakurai angle.
- Shield: hold, 50 HP, drain and regrow, shield damage, shieldstun, pushback, shield drop, shield break and stun.
- Roll forward and back, spot dodge, air dodge.
- KO at the blast zones, Lives, a winner when one fighter is left, restart.
- A simple CPU opponent that is also the training dummy (stand still, hold shield, or fight: §9).
- HUD: each player's % and Lives, an arrow at the screen edge for a fighter who is off screen but not yet KO'd, and a key hint (§2.5). Hit sparks and screen shake drawn by code.
- Tuning from two data files with a reload key, and an in-game tuning panel.
- A debug overlay that shows hitboxes and hurtboxes.

### 1.2 Out (later)

| Left out | PLAN milestone |
|---|---|
| Grabs, pummel, throws, grab release | M2 (rules), M4 (the Gladiator's own) |
| Parry, clanking and rebound, stale moves, rage, SDI, LSI, teching, tech rolls, jab lock, crouch cancel | M2 |
| Balloon knockback, the gravity boost in launches, wall and ceiling bounces, the meteor blast line | M2 |
| Per-body-part hurtboxes, hit zones (head, torso, legs), armour plating | M2 (boxes), M6 (armour) |
| Hitbox sweep between frames, capsule shapes, multi-hit moves, set knockback | M2 |
| Short-hop ×0.85, the 2-player ×1.2 damage rule, the 4-player hitlag factor, hitstun cancel, dodge staling | M2 |
| Ledge attack, getup attack, getup roll, up smash out of shield, footstool, teeter | M2 |
| Specials and the 4 ability slots | M4 (default Leap), M6 (abilities) |
| Rollback netcode, online play, SyncTest | M3 |
| Match timer, KO credit, Gold, results screen, lobby, a real bot | M5 |
| Loot, relics, more weapon classes, the Armoury | M5 (thin loop), M6, M7 |
| More warriors, real stages, hazards | M5, M8, M9 |
| Move editor, replay files, training speeds, per-player control layouts, right-stick smash | M2, M5, M10 |
| Sound and music. The MVP is silent: hits are carried by the freeze, the sparks and the shake | M4 (feel checklist, PLAN §3.7) |
| A camera that follows the fight, the magnifier bubble for off-screen fighters | M8 (real stages). The MVP has a fixed screen and edge arrows |
| A key to set a fighter's % for testing | M2 (training mode). Until then: hit the standing dummy up to the % you want |

### 1.3 Decisions that differ from the other docs

| Decision | Why |
|---|---|
| Knockback is kept in thousandths, angles in whole degrees, trig in a ×10000 table (PLAN §12.2 says 16 fractional bits) | Simpler, exact, and the worked examples are readable |
| Move data is a flat list of hitboxes with `from` and `to` frames (PLAN §12.4 says windows) | The animations are already timed by `art/anims/timings.json`; windows add nothing yet |
| Hitlag is a counter on the fighter, not a state (COMBAT §3 lists it as a state) | The attacker must come back to the same frame of his attack |
| A new input bit, `SMASH` | A keyboard has no analogue stick; see §2.3 |
| Tuning is not part of the saved state | It is fixed during a match online; live changes are a local debug tool |
| `dodged` holds 0, 1 or 2 (2 = an air dodge with a direction) | The sim must know which kind of air dodge is running, and nothing else stored it |
| Once the match is decided, a KO no longer takes a Life (§5 step 6) | So `winner()` can never change after the banner is up, and no new saved field is needed |
| `hitlag_scale` multiplies the finished hitlag (§6.5) | So 0 on the slider really means no freeze |

### 1.4 Done means

The owner can do all of this without reading code:

1. Start the game and fight a CPU with the keyboard or a gamepad.
2. Plug in gamepads and play 2 to 4 players on one PC.
3. Use every attack, shield, roll, dodge and jump. See % and Lives. KO and be KO'd. See a winner. Restart.
4. Press F4, move a slider, and feel the change at once. Save it.
5. Edit a number in `content/moves/short_sword.json` or `content/tuning.json`, press F5, and see it in the game.
6. Press F1 and see every hitbox and hurtbox. Press F2 and step frame by frame.
7. Read `docs/HOW_TO_TWEAK.md` and know what each number does.
8. Know the keys without opening a file: the key hint is on screen when the game starts and whenever it is paused (§2.5).
9. Press J three times next to the CPU and see all three jabs land. Press Jump and J together and see the aerial hit a standing fighter. Hold U, let go, and see a charged smash.
10. Always know where his fighter is: an arrow in the player's colour sits at the screen edge while that fighter is off screen.
11. Set the CPU to stand still or to hold its shield (F6) and practise on it; set it to fight and finish a 3-Life match in about 2 to 4 minutes.

The playtest numbers that say whether it is **fun** are in §14.

All tests pass, including the 46 that exist today (34 in `tests/core/`, which Track A keeps green at every step, and 12 in `tests/view/`, which are Track C's).

---

## 2. Controls

### 2.1 Who plays whom

| Player | Driven by |
|---|---|
| 1 | Keyboard 1 and the first gamepad, both at once (either works) |
| 2 | Keyboard 2 and the second gamepad, both at once. Or the CPU (F6) |
| 3, 4 | Third and fourth gamepad. Without a gamepad the CPU plays them |

This replaces today's rule in `view/input_reader.gd` ("pads first, then the keyboard"). Reason: the owner is always player 1, whatever he holds. When both devices give input, buttons are OR-ed and the stick with the larger push wins.

A match has 2 fighters by default. F7 changes it to 3 or 4.

### 2.2 Keys and buttons

| Action | Keyboard 1 | Keyboard 2 | Gamepad |
|---|---|---|---|
| Move | A, D | Left, Right | Left stick |
| Up, down (aim, crouch, fast fall, drop through) | W, S | Up, Down | Left stick |
| Gentle stick (walk and tilt, stick at 90 of 127 on both axes) | Shift | Ctrl | Tilt the stick part-way |
| Jump | Space | Numpad 0 | X, Y |
| Attack | J | Numpad 1 | A |
| Smash | U | Numpad 4 | (flick + A) |
| Shield | L | Numpad 3 | LB, RB |
| Special (does nothing yet) | K | Numpad 2 | B |
| Grab (does nothing yet) | I | Numpad 5 | LT, RT |
| Taunt (does nothing yet) | T | none | D-pad up |

Notes for Track D:
- Shift now sets **both** axes to 90. Today it only changes left and right.
- Keyboard 2 needs a number pad. A laptop without one uses a gamepad or the CPU for player 2.

### 2.3 How each move is entered

The sim decides the move on the frame an Attack or Smash press is used. "Stick" means the stick after the dead zone (24). HARD = 100, PUSH = 64, both out of 127. `x_age` and `y_age` are the frames since that axis left neutral (they exist today).

**On the ground** (first rule that fits wins):

| # | Input | Move |
|---|---|---|
| 1 | Smash pressed, stick up or down past PUSH (and at least as far as sideways) | `usmash` / `dsmash` |
| 2 | Smash pressed, anything else | `fsmash`, facing the stick's side if it is pushed |
| 3 | Attack pressed, stick up or down at HARD and `y_age` ≤ 4 | `usmash` / `dsmash` (Ultimate's flick rule) |
| 4 | Attack pressed, stick sideways at HARD and `x_age` ≤ 6 | `fsmash`, facing the stick. Works in the first frames of a dash too, and then stops the dash (`vx = 0`) |
| 5 | Attack pressed, stick up or down past PUSH (and at least as far as sideways) | `utilt` / `dtilt` |
| 6 | Attack pressed while in DASH or RUN | `dash_attack` |
| 7 | Attack pressed, stick sideways (any push) | `ftilt`, facing the stick |
| 8 | Attack pressed, stick neutral | `jab1` |

The windows in rules 3 and 4 are `smash_window_updown` and `smash_window_side` in tuning.

**Jab combo:** during `jab1`, an Attack press from move frame 8 starts `jab2`. During `jab2`, the same starts `jab3`. The press can come up to 9 frames early (the buffer). Holding the button does not repeat.

**Charge:** hold Attack or Smash. A smash waits on its charge frame while either is held, for at most 60 frames. Full charge = ×1.4 damage. At 60 frames it releases by itself (Ultimate lets you hold 2 s more for no gain; we do not).

**In the air:**

| Input (Attack or Smash pressed) | Move |
|---|---|
| Stick up or down past PUSH (and at least as far as sideways) | `uair` / `dair` |
| Stick toward your facing | `fair` |
| Stick away from your facing | `bair` |
| Stick neutral | `nair` |

**Short-hop aerial:** press Jump and Attack together. If an Attack or Smash press is waiting in the buffer when the jumpsquat ends, the jump is a short hop and the aerial starts on the first airborne frame. Exactly: on the take-off step (`state_frame` reaches `jumpsquat_frames`), look at the buffer **before** `_take_off()`. If a Smash or Attack press waits, call `_take_off(false)`, use the press, and enter AIR_ATTACK with `state_frame` 0 on that same step. Without moves (`moves` is null) this check is skipped, so today's jumps do not change.

**The chord rule (keyboard comfort):** two keys pressed "together" arrive in either order, a frame or two apart. So for the first 3 frames (`chord_frames`) of some actions, a stick push that **began after the action started** changes the action. The new action starts again from frame 0.

Exactly: the check runs once per step, first thing in the state's own logic, after `state_frame += 1`. It needs `1 <= state_frame <= chord_frames`, `hit_mask == 0` and `charge == 0` (a move that has hit, or a smash that is charging, is never restarted). When a row below fits, the new action replaces the old one with `state_frame = 0`, `charge = 0`, `hit_mask = 0`. Write the frame test before any `_use()` call, so a press is only used up when the action really changes.

| Playing | New push | Becomes |
|---|---|---|
| `jab1` | any | whatever rules 3, 4, 5 and 7 give now |
| `fsmash` with Smash still held | up or down past PUSH | `usmash` / `dsmash` |
| `fsmash` with Smash still held | the other side | `fsmash` facing the other way |
| `nair` | any | the aerial that direction gives |
| DASH, and Shield was pressed | (none needed) | forward roll (ROLL_F) in the dash direction |
| neutral air dodge | any past PUSH | directional air dodge |

"Began after the action started" is tested as `x_age <= state_frame + 1` (or `y_age`), the same test `_hang()` uses today.

**So, on a keyboard:**

| Want | Do |
|---|---|
| Jab combo | J, J, J |
| Side tilt | Hold Shift, hold A or D, press J |
| Up or down tilt | Hold W or S a moment, then J. Or Shift + W or S + J |
| Smash | Direction and J together. Or U with a direction (U alone = forward smash). Hold to charge |
| Dash attack | Run (hold A or D), press J |
| Aerials | Jump, then J alone or with a direction |
| Short-hop aerial (the main way in) | Space and J together, with a direction if you want one |
| Fast fall | Tap S while falling |
| Shield | Hold L |
| Roll | Hold L, tap A or D |
| Spot dodge | Hold L, tap S |
| Air dodge | L in the air, with a direction to move |

**On a gamepad:** tilt the stick gently + A = tilt. Flick the stick + A = smash. The rest is the same.

**What a keyboard player should know** (Track E writes this into `HOW_TO_TWEAK.md`):
- A key is all or nothing, so A or D alone always starts a dash. That gives three things without Shift: **J alone = jab, direction and J together = smash, J while running = dash attack.** The side tilt is the only move that needs Shift.
- "Together" is forgiving: the direction may come up to 5 frames before J (3 for up and down) or up to 3 frames after it (the chord rule). Holding a direction longer than that before J gives the tilt (up, down) or the dash attack (sideways).
- On a thin platform a tap of S drops you through it (it does today, as in Ultimate). For a down tilt up there, hold Shift first: Shift + S is a crouch, not a drop.
- If smashes come out when a tilt was meant, set `smash_window_side` and `smash_window_updown` to 0 on the tuning panel (F4, group Input). Then J never smashes and U is the only smash key. `x_age` is 1 on the first pushed frame, so a window of 0 can never be met: no code is needed for this.

### 2.4 Shield and dodge inputs

- **Shield** is held, not pressed. It comes up on the first frame you are free and holding Shield.
- **When the shield comes up** from IDLE, WALK, CROUCH, RUN_TURN or the end of a landing: stick sideways at HARD = roll instead. Stick down at HARD = spot dodge instead. From RUN it is always the shield.
- **In the shield:** a new push to HARD sideways = roll. A new push to HARD down = spot dodge. "New" = at HARD this frame and not at HARD on that side last frame. Jump = jump out of shield, no drop lag.
- **Forward or back** is relative to your facing.
- **No shield during the DASH state** (Ultimate), except the chord rule above.
- **Air dodge:** a Shield press (buffered) in the air, once per airtime.

**Why a shield is not unbeatable without grabs.** Grabs are out (§1.2), and in Ultimate the grab is what beats a shield. The MVP keeps Ultimate's shield numbers and stays honest through the six things below. The figures come from the reference model with the moves of §3.2; §14 turns them into targets.

| What | Numbers |
|---|---|
| Every blocked hit eats the shield | Of 50 HP: a jab 3.0, the jab combo 11.9, `ftilt` 10.7, `fair` 11.3, `bair` 13.1, `dsmash` 13.1 or 14.3, `usmash` 15.5, `fsmash` 17.9, a full-charge `fsmash` 25.0 |
| Holding it eats it too | 0.15 a frame: a full shield lasts 5.6 s untouched, and about 2 to 2.5 s under steady tilts, jab combos or landing aerials |
| It comes back slowly | 0.08 a frame: 10 s from empty to full. Pressure adds up over a whole Life |
| A break is a disaster | Popped up, then dizzy for 400 − % frames (at least 60): a free full-charge smash |
| Blocking gives little back | Out of shield there is only jump (3 frames of jumpsquat, so a `nair` lands 9 frames after shieldstun ends), roll, spot dodge, or the 11-frame drop. Tilts, and aerials that hit just before landing, are safe on shield: the attacker is free 1 to 8 frames **before** a defender who drops his shield, and (except after `dair`) by the frame a jump into `nair` would land. Only smashes, `dash_attack` and `jab3` can be punished after a drop (the defender is free 5 to 13 frames first; a jab needs 5) |
| Dodges have a tail | A roll can be hit on its last 14 (forward) or 18 (back) frames, a spot dodge on its last 8 |

So the answer to a turtle is to keep hitting the shield with safe moves. The levers, if playtests still find shields too strong: `shield_damage` up (119 to 150), `shield_regen` down, `shield_drain` up. All three are on the panel.

### 2.5 Debug keys

| Key | Does | Clash check |
|---|---|---|
| F1 | Debug overlay on or off (exists today; now also draws hitboxes and hurtboxes) | Already F1 |
| F2 | Pause or resume | Free |
| . (period) | Step one frame (pauses first if running) | Free in the game. `view/move_viewer.tscn` uses it too, but that is another scene |
| F3 | Drawn frames or the paper doll | Free |
| F4 | Tuning panel on or off | Free |
| F5 | Reload both data files and restart the match | Free. (In the Godot editor F5 starts the game; inside the game window it is ours) |
| F6 | CPU mode: off, stand, shield, fight (§9). The HUD shows the mode next to "CPU" | Free |
| F7 | Number of fighters: 2, 3, 4 (restarts) | Free |
| Enter | Restart, when someone has won | Free |
| F11 | Fullscreen (exists today) | Already F11 |

Keys used by the game today: W A S D, Space, J K L I T, Shift, F1, F11. None of the new keys clash.

**Key hint** (Track D, drawn with the HUD, no key of its own). Two lines of small text at the top of the screen, shown for the first 10 seconds after the game starts and whenever the game is paused (F2):

```
Move A D   Jump Space   Attack J   Smash U   Shield L   Tilt: hold Shift   Fast fall: tap S
F1 boxes   F2 pause   . step   F4 tuning   F5 reload   F6 CPU   F7 players   Enter restart
```

**Off-screen arrows** (Track D, with the HUD). The blast zones are 60 to 70 px beyond the 480 × 270 screen, so a launched fighter is often off screen and still alive. While a fighter who is not OUT is outside the screen, draw a small triangle in his colour at the nearest point of the screen edge, pointing at him. Without it a player cannot steer his way back.

---

## 3. Data formats

Rules for both files:
- Every number is a whole number. A fraction is an error.
- A key starting with `_` is a note and is ignored.
- If a file is missing or wrong, the loader reports what is wrong and where. The game shows the message on screen and keeps the last good data.

### 3.1 `content/moves/short_sword.json`

| Field | Where | Meaning |
|---|---|---|
| `class` | top | `"short_sword"` |
| `version` | top | `1` |
| `moves` | top | One entry per move name. Exactly the 15 names in §1.1 |
| `kind` | move | `"jab"`, `"tilt"`, `"dash"`, `"smash"` or `"aerial"`. Decides ground or air, and the shieldstun factor |
| `len` | move | Total frames. The move shows frames 0 to `len − 1` |
| `iasa` | move | The first frame on which you can act instead. After the last hitbox frame, at most `len` |
| `hitboxes` | move | A list. A hitbox's place in the list is its id; the lowest id wins when several touch |
| `charge` | smash only | The frame the move waits on while charging. Before the first hitbox frame |
| `next`, `next_from` | jab1, jab2 | The move an Attack press starts, and from which frame |
| `landing_lag` | aerial only | Landing lag in frames when you land during the move |
| `autocancel_before`, `autocancel_from` | aerial only | Landing on a frame below the first, or at or above the second, gives normal landing lag |
| `movement` | optional | A list of `{from, to, vx}`. On those frames the fighter's ground speed is set to `vx` forward, in sub-pixels per frame (256 = 1 px per frame). After the last of them the fighter slows by traction, as in any attack |

| Hitbox field | Meaning |
|---|---|
| `from`, `to` | First and last frame it is out, counting from 0 |
| `x`, `y`, `r` | Centre and radius in whole pixels, from the fighter's feet. `x` is forward (mirrored when facing left). `y` is negative upward |
| `damage` | Tenths of a percent. 150 = 15.0 % |
| `angle` | Degrees, relative to the attacker's facing: 0 forward, 90 up, 180 backward, 270 down. 361 = the Sakurai angle |
| `bkb`, `kbg` | Base knockback and knockback growth, as in Ultimate |
| `hitlag` | Hitlag multiplier in hundredths. 100 = ×1 |
| `tags` | Words for the view only (`sweetspot`, `sourspot`, `late`, `meteor`, `back`). The sim ignores them |

**The file must agree with `art/anims/timings.json`** for `classes.short_sword`, because the animations were made to those numbers:
- `len` is the same.
- The frames covered by the hitboxes, joined together, are exactly the `active` windows.
- `charge` is the same.

`tests/core/test_content.gd` checks this for every move (§10). To change a timing, change `timings.json` first, then this file, then the animation.

Frame numbers count from 0. Ultimate counts from 1. So `"from": 14` is "frame 15" in Ultimate's words.

**Full example** (four moves written out; they show every field):

```json
{
  "class": "short_sword",
  "version": 1,
  "_note": "Frames count from 0. Damage in tenths of a percent. x forward, y up is negative, whole pixels from the feet. Must agree with art/anims/timings.json.",
  "moves": {
    "jab1": {
      "kind": "jab", "len": 18, "iasa": 16, "next": "jab2", "next_from": 8,
      "hitboxes": [
        {"from": 4, "to": 5, "x": 12, "y": -24, "r": 8, "damage": 25, "angle": 80, "bkb": 30, "kbg": 15, "hitlag": 100, "tags": []},
        {"from": 4, "to": 5, "x": 22, "y": -24, "r": 7, "damage": 25, "angle": 80, "bkb": 30, "kbg": 15, "hitlag": 100, "tags": []}
      ]
    },
    "dash_attack": {
      "kind": "dash", "len": 36, "iasa": 34,
      "movement": [{"from": 0, "to": 9, "vx": 900}],
      "hitboxes": [
        {"from": 8, "to": 9, "x": 18, "y": -20, "r": 10, "damage": 90, "angle": 55, "bkb": 60, "kbg": 50, "hitlag": 100, "tags": []},
        {"from": 10, "to": 11, "x": 18, "y": -20, "r": 9, "damage": 60, "angle": 60, "bkb": 40, "kbg": 45, "hitlag": 100, "tags": ["late"]}
      ]
    },
    "fsmash": {
      "kind": "smash", "len": 46, "iasa": 44, "charge": 6,
      "hitboxes": [
        {"from": 14, "to": 17, "x": 30, "y": -22, "r": 9, "damage": 150, "angle": 361, "bkb": 30, "kbg": 58, "hitlag": 100, "tags": ["sweetspot"]},
        {"from": 14, "to": 17, "x": 15, "y": -22, "r": 9, "damage": 120, "angle": 361, "bkb": 45, "kbg": 44, "hitlag": 100, "tags": ["sourspot"]}
      ]
    },
    "nair": {
      "kind": "aerial", "len": 40, "iasa": 38, "landing_lag": 7, "autocancel_before": 4, "autocancel_from": 30,
      "hitboxes": [
        {"from": 5, "to": 8, "x": 0, "y": -20, "r": 16, "damage": 80, "angle": 361, "bkb": 30, "kbg": 60, "hitlag": 100, "tags": []},
        {"from": 9, "to": 20, "x": 0, "y": -20, "r": 14, "damage": 50, "angle": 361, "bkb": 20, "kbg": 50, "hitlag": 100, "tags": ["late"]}
      ]
    }
  }
}
```

### 3.2 The short sword's numbers (Track B writes exactly these)

All are **starting values, invented** inside Ultimate's sword-fighter bands (PLAN §3.6). The class is fast, short and light-hitting (PLAN §5.2).

| Move | kind | len | iasa | charge | next / next_from | landing_lag | autocancel before / from | Hits on (Ultimate's count) |
|---|---|---|---|---|---|---|---|---|
| jab1 | jab | 18 | 16 | | jab2 / 8 | | | 5 |
| jab2 | jab | 20 | 18 | | jab3 / 8 | | | 5 |
| jab3 | jab | 30 | 28 | | | | | 6 |
| ftilt | tilt | 30 | 26 | | | | | 9 |
| utilt | tilt | 28 | 22 | | | | | 7 |
| dtilt | tilt | 24 | 19 | | | | | 7 |
| dash_attack | dash | 36 | 34 | | | | | 9 |
| fsmash | smash | 46 | 44 | 6 | | | | 15 |
| usmash | smash | 44 | 40 | 5 | | | | 12 |
| dsmash | smash | 46 | 41 | 4 | | | | 9 |
| nair | aerial | 40 | 38 | | | 7 | 4 / 30 | 6 |
| fair | aerial | 36 | 34 | | | 9 | 5 / 28 | 8 |
| bair | aerial | 36 | 34 | | | 10 | 6 / 28 | 9 |
| uair | aerial | 34 | 30 | | | 8 | 4 / 26 | 7 |
| dair | aerial | 46 | 44 | | | 14 | 6 / 36 | 13 |

`movement`, three moves:
- `dash_attack`: `[{"from": 0, "to": 9, "vx": 900}]` (the slide).
- `jab2`: `[{"from": 0, "to": 2, "vx": 256}]` and `jab3`: `[{"from": 0, "to": 3, "vx": 256}]` (a small step in, 3 and 4 px, so the combo follows the target).

`iasa` of `usmash` is 40 and of `dsmash` 41, not 42 and 44: with the longer tail a smash that **landed** on a fresh fighter left the attacker open to the fighter he had just hit (`usmash`), or one frame away from it (`dsmash`); see "No hit is punishable on hit" in §14. That still leaves 25 and 23 frames after the last hitbox frame, so a missed smash stays punishable, and on a shield even the back hit of `dsmash` leaves the defender the 5 frames a jab needs (§14, target 7).

Hitboxes, in id order. `hitlag` is 100 for all. The last two columns are for information, from the reference model: knockback on a weight-100 fighter at 0, 50 and 100 % before the hit, and the lowest % that KOs with no input from the victim (hit at centre stage / hit 5 px in from the ledge, toward the near blast zone).

| Move | id | from-to | x | y | r | damage | angle | bkb | kbg | tags | KB at 0 / 50 / 100 % | KO % centre / ledge |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| jab1 | 0 | 4-5 | 12 | -24 | 8 | 25 | 80 | 30 | 15 | | 32 / 35 / 37 | never |
| jab1 | 1 | 4-5 | 22 | -24 | 7 | 25 | 80 | 30 | 15 | | 32 / 35 / 37 | never |
| jab2 | 0 | 4-5 | 9 | -24 | 10 | 25 | 80 | 30 | 15 | | 32 / 35 / 37 | never |
| jab2 | 1 | 4-5 | 20 | -24 | 8 | 25 | 80 | 30 | 15 | | 32 / 35 / 37 | never |
| jab3 | 0 | 5-7 | 10 | -24 | 10 | 50 | 361 | 45 | 55 | | 56 / 69 / 83 | 319 / 170 |
| jab3 | 1 | 5-7 | 25 | -24 | 8 | 50 | 361 | 45 | 55 | | 56 / 69 / 83 | 319 / 170 |
| ftilt | 0 | 8-10 | 27 | -22 | 8 | 90 | 361 | 40 | 55 | | 53 / 74 / 96 | 209 / 114 |
| ftilt | 1 | 8-10 | 13 | -22 | 8 | 90 | 361 | 40 | 55 | | 53 / 74 / 96 | 209 / 114 |
| utilt | 0 | 6-10 | 4 | -46 | 10 | 65 | 88 | 42 | 70 | | 57 / 78 / 98 | 256 (top) |
| utilt | 1 | 6-8 | 14 | -32 | 8 | 65 | 88 | 42 | 70 | | 57 / 78 / 98 | 256 (top) |
| dtilt | 0 | 6-8 | 13 | -6 | 7 | 60 | 70 | 40 | 60 | | 52 / 69 / 86 | 351 / 305 |
| dtilt | 1 | 6-8 | 26 | -5 | 7 | 60 | 70 | 40 | 60 | | 52 / 69 / 86 | 351 / 305 |
| dash_attack | 0 | 8-9 | 18 | -20 | 10 | 90 | 55 | 60 | 50 | | 72 / 91 / 110 | 245 / 123 |
| dash_attack | 1 | 10-11 | 18 | -20 | 9 | 60 | 60 | 40 | 45 | late | 49 / 62 / 74 | never / 312 |
| fsmash | 0 | 14-17 | 30 | -22 | 9 | 150 | 361 | 30 | 58 | sweetspot | 50 / 85 / 119 | **133 / 75** |
| fsmash | 1 | 14-17 | 15 | -22 | 9 | 120 | 361 | 45 | 44 | sourspot | 58 / 79 / 101 | 195 / 102 |
| usmash | 0 | 11-15 | 5 | -46 | 13 | 130 | 88 | 35 | 80 | sweetspot | 60 / 102 / 144 | **124 (top, anywhere)** |
| usmash | 1 | 11-13 | 16 | -28 | 9 | 110 | 80 | 45 | 66 | sourspot | 63 / 93 / 123 | 170 (top) |
| dsmash | 0 | 8-10 | 22 | -6 | 9 | 110 | 30 | 50 | 52 | | 64 / 88 / 111 | 150 / 69 |
| dsmash | 1 | 16-18 | -22 | -6 | 9 | 120 | 150 | 50 | 50 | back | 64 / 89 / 113 | 144 / 66 |
| nair | 0 | 5-8 | 0 | -20 | 16 | 80 | 361 | 30 | 60 | | 44 / 65 / 86 | 234 / 138 |
| nair | 1 | 9-20 | 0 | -20 | 14 | 50 | 361 | 20 | 50 | late | 30 / 42 / 54 | never / 293 |
| fair | 0 | 7-10 | 24 | -16 | 11 | 95 | 361 | 30 | 65 | | 46 / 72 / 98 | 183 / 106 |
| fair | 1 | 7-10 | 11 | -22 | 9 | 95 | 361 | 30 | 65 | | 46 / 72 / 98 | 183 / 106 |
| bair | 0 | 8-11 | -24 | -15 | 11 | 110 | 142 | 30 | 72 | | 50 / 82 / 115 | 141 / 79 |
| bair | 1 | 8-11 | -11 | -22 | 9 | 110 | 142 | 30 | 72 | | 50 / 82 / 115 | 141 / 79 |
| uair | 0 | 6-10 | 2 | -48 | 11 | 80 | 85 | 30 | 75 | | 47 / 73 / 100 | 222 (top) |
| dair | 0 | 12-13 | 4 | 6 | 9 | 120 | 270 | 20 | 80 | meteor | 43 / 83 / 122 | spikes off stage from about 40 |
| dair | 1 | 12-16 | 4 | -2 | 9 | 90 | 60 | 30 | 70 | | 47 / 74 / 101 | 244 / 150 |

What this gives in play (every figure is from the reference model; §14 lists the ones a playtest checks):
- **Jabs.** `jab1` and `jab2` pop the target a few pixels **up** (angle 80) instead of sliding him away, and `jab2` and `jab3` step in. So J, J, J lands all three hits from every distance at which the first jab touches (0 to 36 px), at 0 to 180 %. The first draft used the Sakurai angle for all three: the target slid 11 to 16 px per jab and the combo only connected when the first jab landed within 16 px (7 px at 120 %).
- **Tilts** pop the target up a little. `dtilt` leaves you free 8 frames before the target at 0 %, 12 at 30 %, 16 at 60 %; `utilt` 6, 11 and 16; and by then the hit has carried the target less than 20 px sideways. So `dtilt` → jab or `utilt`, `utilt` → `utilt`, and from 30 % `utilt` → jump → `uair` are real combos. `utilt` and `usmash` reach a fighter standing on a low platform.
- **Aerials** are the main way in. `nair` is out on frame 6 and lasts, `fair` reaches furthest, `bair` is the strong one, `uair` juggles, `dair` spikes on its first two frames. The `fair` and `bair` hitboxes sit **low** (centre 16 px above the feet, radius 11) so that a rising short-hop aerial, the thing Jump + Attack gives, hits a standing fighter on all of its active frames. In the first draft they sat 24 px up and a short-hop `fair` passed over a standing fighter's head.
- **Smashes** are the KO moves and cost 23 or more frames if they miss. `usmash`'s sweetspot is wide enough to catch a standing fighter up to 23 px in front; further out the sourspot hits.
- **Low %.** No hit leaves the attacker open to the fighter he just hit. The worst cases on a fresh fighter: `fsmash` sweetspot (free 10 frames after the target, who has slid 42 px further away, so 56 px or more apart), `fsmash` sourspot (7 frames, 56 px), `dsmash` front (8 frames, 64 px), and the `usmash` sweetspot and the late hit of `dash_attack` (5 frames, the target in the air beside you, and his fastest aerial needs 6). In the first draft the `fsmash` sourspot, `dsmash` and `usmash` all lost to a jab or a `nair` from the fighter they had just hit.

**About KO %.** With no input from the victim:

| Move | Centre stage | 5 px from the ledge | With the best DI |
|---|---|---|---|
| `fsmash` sweetspot | 133 | 75 | 150 / 87 |
| `fsmash` sweetspot, full charge | 88 | 45 | |
| `usmash` sweetspot (off the top) | 124 from the floor, 110 from a low platform, 94 from the top platform | same | 126 |
| `dsmash` front / back | 150 / 144 | 69 / 66 | 168 / 162 and 82 / 79 |
| `bair` | 141 | 79 | 159 / 93 |
| `dair` spike on a fighter off stage | from about 40 (under 20 he can still jump back) | | |

The CPU and a new player do not DI, so the first columns are what the owner will see: a Life usually ends between 70 and 145 %, about 110 on average. `docs/COMBAT.md` §7 asks for 100 to 150 % "sideways from the ledge" too. On this stage that cannot hold together with the centre: the ledge is half as far from the blast zone as the centre, so a ledge KO always comes at a bit over half of the centre's %. The centre is the one this spec meets (and what the test of §10 checks). To make every KO later, lower `launch_rate` or move the blast zones out, both on the panel; the off-screen arrows (§2.5) keep a fighter readable out there.

**Example 2 of §6.8** uses a hitbox with angle 361, bkb 25, kbg 20. That was `jab1` in the first draft. It is still a correct example of a weak Sakurai-angle hit that slides, but it is **no longer a shipped hitbox**. A test that needs it (`test_jab_slide_matches_example_2`) builds it in the test: copy the fixture's dictionary and give `jab1`'s hitboxes those three numbers. Examples 1, 3 and 4 still use shipped hitboxes (`fsmash` id 0, `usmash` id 0).

### 3.3 `content/tuning.json`

Every number the owner may tweak. One entry per number:

| Field | Meaning |
|---|---|
| `key` | The name the sim uses. Lower case |
| `value` | What the game uses. The owner changes this |
| `default` | The value this spec ships. The panel's Reset uses it. Never edited by hand |
| `min`, `max`, `step` | The slider's range and step. `min ≤ value ≤ max` |
| `label` | Plain English, shown on the panel |
| `group` | The panel's section |
| `unit` | `subpx` (sub-pixels per frame, 256 = 1 px per frame), `frames`, `px`, `percent`, `x1000` (thousandths), `x100` (hundredths), `count`, `degrees`, `hp` (thousandths of a shield point) |

**Example** (three entries; the rest follow the table below, in that order):

```json
{
  "version": 1,
  "_note": "value is what the game uses. default is the shipped value. Whole numbers only. F5 in the game reloads this file.",
  "entries": [
    {"key": "walk_speed", "value": 618, "default": 618, "min": 200, "max": 1500, "step": 8, "unit": "subpx", "group": "Ground", "label": "Walk speed"},
    {"key": "launch_rate", "value": 100, "default": 100, "min": 50, "max": 200, "step": 5, "unit": "percent", "group": "Launch", "label": "How far every hit launches (100 = normal)"},
    {"key": "blast_right", "value": 540, "default": 540, "min": 480, "max": 900, "step": 5, "unit": "px", "group": "Stage", "label": "Right KO line"}
  ]
}
```

**All 64 entries.** Source: E = today's constant in `core/fighter.gd` or `core/stage.gd`. U = Ultimate's value. I = invented starting value.

| group | key | default | min | max | step | unit | label | src |
|---|---|---|---|---|---|---|---|---|
| Ground | walk_speed | 618 | 200 | 1500 | 8 | subpx | Walk speed | E |
| Ground | walk_accel | 51 | 5 | 300 | 1 | subpx | Walk acceleration | E |
| Ground | dash_speed | 1037 | 300 | 2500 | 8 | subpx | Dash speed (the first burst) | E |
| Ground | run_speed | 943 | 300 | 2500 | 8 | subpx | Run speed | E |
| Ground | traction | 55 | 5 | 300 | 1 | subpx | Grip: how fast you stop | E |
| Ground | dash_frames | 10 | 4 | 20 | 1 | frames | Dash length before it becomes a run | E |
| Jump | jumpsquat_frames | 3 | 1 | 10 | 1 | frames | Crouch before a jump | E |
| Jump | short_hop | 963 | 300 | 2500 | 8 | subpx | Short hop strength | E |
| Jump | full_hop_boost | 2675 | 500 | 5000 | 8 | subpx | Full hop: speed of its fast start | E |
| Jump | boost_frames | 4 | 0 | 10 | 1 | frames | Full hop: length of its fast start | E |
| Jump | full_hop_rise | 930 | 300 | 2500 | 8 | subpx | Full hop: speed after the fast start | E |
| Jump | air_jump | 1376 | 300 | 3000 | 8 | subpx | Double jump strength | E |
| Jump | air_jumps | 1 | 0 | 5 | 1 | count | Jumps in the air | E |
| Jump | landing_frames | 2 | 1 | 12 | 1 | frames | Normal landing lag | E |
| Air | gravity | 47 | 10 | 200 | 1 | subpx | Gravity | E |
| Air | fall_max | 803 | 200 | 2500 | 8 | subpx | Top falling speed | E |
| Air | fast_fall | 1285 | 300 | 4000 | 8 | subpx | Fast-fall speed | E |
| Air | air_speed | 647 | 100 | 2000 | 8 | subpx | Top sideways speed in the air | E |
| Air | air_accel_base | 5 | 0 | 60 | 1 | subpx | Air control: base | E |
| Air | air_accel_add | 37 | 0 | 200 | 1 | subpx | Air control: extra at full stick | E |
| Air | air_friction | 5 | 0 | 60 | 1 | subpx | Air slowdown with the stick at rest | E |
| Body | weight | 100 | 50 | 150 | 1 | count | Weight (heavier = launched less) | U |
| Input | buffer | 9 | 1 | 14 | 1 | frames | How early a press still counts | E |
| Input | flick | 3 | 1 | 10 | 1 | frames | Stick flick window (dash, fast fall, drop) | E |
| Input | smash_window_side | 6 | 0 | 15 | 1 | frames | Direction + Attack this close together = forward smash (0 = Smash key only) | U |
| Input | smash_window_updown | 4 | 0 | 15 | 1 | frames | Direction + Attack this close together = up or down smash (0 = Smash key only) | U |
| Input | chord_frames | 3 | 0 | 8 | 1 | frames | How late a direction can follow the attack key | I |
| Launch | launch_rate | 100 | 50 | 200 | 5 | percent | How far every hit launches (100 = normal) | U |
| Launch | launch_speed | 16067 | 5000 | 40000 | 100 | x1000 | Launch speed per point of knockback | U |
| Launch | launch_decay | 27 | 5 | 100 | 1 | subpx | How fast a launch slows down | U |
| Launch | hitstun_factor | 400 | 100 | 800 | 10 | x1000 | Hitstun per point of knockback | U |
| Launch | tumble_frames | 32 | 10 | 80 | 1 | frames | Hitstun needed to tumble | U |
| Launch | hitlag_scale | 100 | 0 | 300 | 5 | percent | Freeze on hit (100 = normal) | U |
| Launch | di_max | 10 | 0 | 30 | 1 | degrees | How much the victim can bend a launch | U |
| Launch | ground_bounce | 800 | 0 | 1000 | 50 | x1000 | Speed kept when hit down into the floor | U |
| Smash | charge_max | 60 | 10 | 180 | 1 | frames | Longest smash charge | U |
| Smash | charge_mult | 1400 | 1000 | 2500 | 50 | x1000 | Damage at full charge | U |
| Shield | shield_max | 50000 | 10000 | 150000 | 1000 | hp | Shield strength | U |
| Shield | shield_drain | 150 | 0 | 1000 | 10 | hp | Shield lost per frame held | U |
| Shield | shield_regen | 80 | 0 | 1000 | 10 | hp | Shield regained per frame | U |
| Shield | shield_damage | 119 | 0 | 400 | 1 | x100 | Damage attacks do to a shield | U |
| Shield | shield_reset | 37500 | 1000 | 150000 | 500 | hp | Shield strength after a break | U |
| Shield | shieldstun_factor | 800 | 0 | 2000 | 50 | x1000 | Shieldstun per % of damage | U |
| Shield | shield_push | 48 | 0 | 200 | 1 | subpx | Pushback per frame of shieldstun | U |
| Shield | shield_push_max | 696 | 0 | 2000 | 8 | subpx | Largest pushback | U |
| Shield | shield_break_pop | 1400 | 300 | 3000 | 8 | subpx | How high a shield break throws you | I |
| Shield | dizzy_frames | 400 | 30 | 600 | 10 | frames | Stun after a shield break (minus your %) | U |
| Shield | dizzy_min | 60 | 10 | 300 | 5 | frames | Shortest stun after a shield break | I |
| Dodge | roll_speed | 768 | 100 | 2000 | 8 | subpx | Roll speed | I |
| Dodge | airdodge_speed | 762 | 0 | 2500 | 8 | subpx | Air dodge push | I |
| Dodge | airdodge_frames | 52 | 20 | 120 | 1 | frames | Air dodge length (no direction) | I |
| Dodge | airdodge_invuln | 27 | 0 | 60 | 1 | frames | Air dodge safe frames (no direction) | I |
| Dodge | airdodge_dir_frames | 76 | 20 | 140 | 1 | frames | Air dodge length (with a direction) | I |
| Dodge | airdodge_dir_invuln | 19 | 0 | 60 | 1 | frames | Air dodge safe frames (with a direction) | I |
| Dodge | airdodge_land_lag | 10 | 2 | 40 | 1 | frames | Landing lag after an air dodge (no direction) | U |
| Dodge | airdodge_dir_land_lag | 15 | 2 | 40 | 1 | frames | Landing lag after an air dodge (with a direction) | I |
| Knockdown | knockdown_frames | 20 | 5 | 120 | 1 | frames | Time lying down | I |
| Knockdown | getup_frames | 30 | 10 | 90 | 1 | frames | Getup length | I |
| Knockdown | getup_invuln | 30 | 0 | 90 | 1 | frames | Getup safe frames (30 = the whole getup) | I |
| Match | lives | 3 | 1 | 99 | 1 | count | Lives per player | I |
| Stage | blast_left | -60 | -400 | 0 | 5 | px | Left KO line | E |
| Stage | blast_right | 540 | 480 | 900 | 5 | px | Right KO line | E |
| Stage | blast_top | -70 | -500 | 0 | 5 | px | Top KO line | E |
| Stage | blast_bottom | 330 | 270 | 700 | 5 | px | Bottom KO line | E |

Notes on invented values:
- The air dodge lengths (52 and 76, safe frames 3 to 29 and 3 to 21 in Ultimate's count) are Ultimate's as remembered for an average fighter. They are not in `docs/research/smash_ultimate.md`, so they count as invented until looked up.
- `airdodge_speed` 762 moves you about 42 px, Ultimate's 20 units.
- `di_max` is Ultimate's 9.74°, rounded to whole degrees.
- `smash_window_side` and `smash_window_updown` may be 0. Then rules 3 and 4 of §2.3 never fit (the stick's age is 1 on its first pushed frame), Attack always gives a tilt, a jab or a dash attack, and the Smash key is the only way to smash. This is the switch for a keyboard player who keeps smashing by accident.
- `getup_invuln` is 30, the whole getup, and not the 23 of Ultimate's floor getup. In Ultimate the last 7 frames can be hit, and the fighter on the floor answers that by teching, or by choosing when and how to get up (in place, a roll either way, a getup attack). None of that is in the MVP (§1.2). With 23, every knockdown would hand out a free, timed hit on a fighter who has no choice to make: `fsmash` at 46 to 58 % and `dsmash` from 38 % knock down, the attacker has time to walk over and smash again, and `dsmash` would loop into itself to the ledge (COMBAT §2 asks for no infinites). A fighter can still be hit during the 20 frames he lies on the floor, and he gets up next to an attacker who had time to charge: that is the reward. Put it back to 23 when teching and the getup options arrive (M2). Wherever §10 and §12.1 say "safe for 23", this number is meant.
- The first numbers to reach for when the fight feels wrong, in this order (COMBAT §9): `launch_rate` (KOs too early or too late), `hitlag_scale` (hits feel weak or sticky), `gravity` and `fall_max` (floaty or heavy), `shield_damage` and `shield_regen` (shields too strong), `knockdown_frames` (lying down too long), `lives` (matches too long).
- `launch_speed` 16067 = 0.03 units × 2.092 px × 256 × 1000. `launch_decay` 27 = 0.051 × 2.092 × 256, rounded.
- `buffer` cannot pass 14: button ages are stored in 4 bits. It cannot be 0 either: a press counts while its age is **below** `buffer`, so 0 would mean no press ever counts.
- **Hard limits.** `Tuning` keeps these in code, whatever `min` and `max` the file says, because breaking them breaks the sim and not just the feel: every value is 0 or more except `blast_left` and `blast_top`; `buffer` is 1 to 14; `charge_max`, `weight`, `shield_max`, `jumpsquat_frames`, `landing_frames`, `dash_frames` and `getup_frames` are 1 or more. `set_value()` and the loader refuse a value outside them (the old value stays, an error is pushed). `charge_max` and `weight + 100` are the only tunables the sim divides by.

**Not tunable** (Ultimate's fixed rules, constants in `core/`): the Sakurai angle's 60, 88 and 38; the hitlag formula's numbers; the shieldstun factors 0.725 and 0.33; roll and spot dodge frames; shield minimum 3 and drop 11; every ledge and respawn number; the stick thresholds; the body size.

### 3.4 How today's constants become tunable without changing anything

1. `core/tuning.gd` is a new class, `Tuning`. It has one typed `int` variable per key above. Each default is written as the literal number in the table.
2. In `core/fighter.gd`, every **use** of a constant that is in the table changes from `WALK_SPEED` to `_t.walk_speed`. `_t` is the fighter's `Tuning`.
3. The **constants stay declared** in `fighter.gd`, with the same values. The tests and the view read `Fighter.WALK_SPEED`, `Fighter.JUMPSQUAT_FRAMES`, `Fighter.LANDING_FRAMES`, `Fighter.BUFFER`, `Fighter.AIR_JUMPS`, `Fighter.FAST_FALL` and more. They now mean "the default".
4. `Sim.new(players, seed, lives)` with no tuning makes `Tuning.new()`: the defaults in code. It never reads the file. So the 34 old core tests run on today's numbers, whatever the owner has put in `tuning.json`.
5. The game (the view) loads `content/tuning.json` and passes it in.
6. The blast zones stay in `Stage`. `Sim.apply_tuning()` copies the four `blast_*` values into the stage (× 256). The Sim calls it once when it is made; the panel calls it after a change.
7. Two tests lock this (§10): every tunable default equals its `Fighter` or `Stage` constant, and every `default` in `tuning.json` equals `Tuning.new()`.

One trap: `tests/core/test_sim.gd` compares every `Fighter` variable that does not start with `_`. So **every new variable on `Fighter` is either in `FIELDS` or starts with `_`**. The tuning and moves references are `_t` and `_moves`.

More traps in the swap:
- The Sim sets `f._t` and `f._moves` **before** it calls `f.spawn()`, because `spawn()` now reads `_t` (`air_jumps`, `shield_max`, `landing_frames`). A `Fighter` made by hand gets `_t = Tuning.new()` in `_init()`, so it never holds null.
- After the swap, each of the 23 swapped `Fighter` constants appears in `core/fighter.gd` only on its own `const` line (and `AIR_JUMPS` once more, in `var jumps_left := AIR_JUMPS`). Search for each name as a whole word to prove it (`AIR_JUMP` is not `AIR_JUMPS`, `BUFFER` is not `BUFFER_EMPTY`). A use left behind is a number the panel cannot move.
- The two `static` functions (`ledge_intangibility`, `respawn_intangibility`) use only constants that are not tunable. They stay static.
- `state_frame >= LANDING_FRAMES` becomes `state_frame >= land_lag`. Every landing sets `land_lag` (§4.3), so a plain landing still lasts `landing_frames`.
- Keep each formula's order and its divisions. `clampi(_sx, -FULL_TILT, FULL_TILT) * _t.walk_speed / FULL_TILT` stays one multiplication, then one division.

---

## 4. The fighter state machine

### 4.1 Frame counting (read this first)

- `state_frame` is 0 on the frame a state is entered. That is the frame the view first shows it. It is "frame 1" in Ultimate's words.
- A state that lasts N frames shows `state_frame` 0 to N − 1. On the step where `state_frame` reaches N the fighter leaves **and acts on that same step**. This is how `_getup()` works today.
- In ATTACK and AIR_ATTACK, `state_frame` is the move's frame. A hitbox with `from` 14 is out when `state_frame` is 14.
- While `hitlag > 0` the fighter is frozen: `state_frame` and every timer stand still (`invuln`, `ledge_cooldown`, `airtime`, `stun`, `charge`, the shield's regrowth, the launch's decay). §4.6 says exactly what a frozen step does.
- **The `stun` counter** (HITSTUN, TUMBLE, SHIELD_STUN, DIZZY) does not use `state_frame`. On each step that is not frozen: if `stun == 0` the stun is over **now** and the fighter acts on this same step; otherwise `stun -= 1` and he has no control. So `stun = S` gives exactly S steps without control, and the fighter acts on the step after them. This is the timing table of §5.

### 4.2 New states

Add to the end of `Fighter.State`, in this order, after `OUT`: `ATTACK, AIR_ATTACK, SHIELD, SHIELD_STUN, SHIELD_DROP, SHIELD_BREAK, DIZZY, ROLL_F, ROLL_B, SPOT_DODGE, AIR_DODGE, HITSTUN, TUMBLE, KNOCKDOWN, GETUP`. Do not reorder the old ones.

"Free ground states" below = IDLE, WALK, CROUCH, RUN, RUN_TURN, and DASH where noted. Safe = intangible (cannot be hit). Frames are `state_frame` values; Ultimate's count is one higher.

| State | Entered | Lasts | Leaves to | Safe frames |
|---|---|---|---|---|
| ATTACK | An Attack or Smash press in a free ground state (DASH too), §2.3 | The move's `len` | IDLE at `len`. From `iasa`: any action. From `next_from`: the next jab. AIR if it slides off an edge (the move ends) | none |
| AIR_ATTACK | The press in AIR, in TUMBLE once hitstun is over, or waiting at take-off | The move's `len` | AIR at `len`. From `iasa`: any air action. LANDING on landing | none |
| LANDING (exists) | Any landing | `land_lag` frames (new field, §7) | IDLE | none |
| SHIELD | Shield held in IDLE, WALK, CROUCH, RUN, RUN_TURN; after SHIELD_STUN | While held, at least 3 frames | SHIELD_DROP on release. JUMPSQUAT on a Jump press. ROLL_F, ROLL_B, SPOT_DODGE (§2.4). SHIELD_BREAK at 0 HP. SHIELD_STUN when hit | none (the shield blocks) |
| SHIELD_STUN | A hit on the shield | `stun` frames | SHIELD, with `state_frame` set to 3 so it can drop at once | none (the shield blocks) |
| SHIELD_DROP | Shield released | 11 | IDLE | none |
| SHIELD_BREAK | Shield HP reaches 0 | Until landing | DIZZY. No control, no ledge grab | all |
| DIZZY | Landing from SHIELD_BREAK | `stun` = max(`dizzy_frames` − whole %, `dizzy_min`) | IDLE. A hit ends it | none |
| ROLL_F | §2.4 | 29 | IDLE, **facing turned around** | 3 to 14 |
| ROLL_B | §2.4 | 34 | IDLE | 4 to 15 |
| SPOT_DODGE | §2.4 | 25 | IDLE | 2 to 16 |
| AIR_DODGE | Shield press in AIR, or in TUMBLE once hitstun is over, if `dodged` is 0. Sets `dodged` to 1 (no direction) or 2 (with a direction) | `airdodge_frames` when `dodged` is 1, `airdodge_dir_frames` when it is 2 | AIR (never helpless). LANDING on landing. No ledge grab | `state_frame` 2 to 1 + `airdodge_invuln` (`dodged` 1) or 2 to 1 + `airdodge_dir_invuln` (`dodged` 2) |
| HITSTUN | A hit with hitstun under `tumble_frames`, and **every ground slide** (§6.3) whatever its hitstun | `stun` frames | IDLE (on the ground) or AIR | none |
| TUMBLE | A hit with hitstun of `tumble_frames` or more that leaves the target in the air. TUMBLE is always airborne | `stun` frames with no control; then it lasts until you act or land | AIR by Jump (only if a jump is left), a sideways flick, an aerial or an air dodge. KNOCKDOWN on landing. LEDGE_HANG | none |
| KNOCKDOWN | Landing in TUMBLE | `knockdown_frames` | GETUP, by itself | none |
| GETUP | After KNOCKDOWN | `getup_frames` | IDLE | 0 to `getup_invuln` − 1 |

Roll, spot dodge, shield minimum and shield drop frames are Ultimate's (COMBAT §4.8). Name the new roll constants `DODGE_ROLL_F_FRAMES` and so on: `ROLL_FRAMES` already means the ledge roll.

### 4.3 What each state does each frame

| State | Movement |
|---|---|
| ATTACK | `vx` slows by traction, except on a `movement` frame, where `vx = facing × that vx`. Then ground physics. `facing` does not change |
| AIR_ATTACK | Normal air drift and fast fall. No air jump before `iasa`. No ledge grab. Normal air physics |
| SHIELD | `vx` slows by traction. Shield HP drops by `shield_drain` |
| SHIELD_STUN | `vx` starts at the pushback (§6.6) and slows by traction. Sliding off an edge = you fall (AIR) |
| SHIELD_DROP, SPOT_DODGE, DIZZY, KNOCKDOWN, GETUP | `vx` slows by traction |
| SHIELD_BREAK | At the break: `vx = 0`, `vy = −shield_break_pop`, off the ground. Then gravity only |
| ROLL_F, ROLL_B | `vx = direction × roll_speed` while `state_frame < 20`, then 0. A roll stops at an edge: if the next step would leave the surface, `vx = 0` |
| AIR_DODGE, no direction | Keeps its speed. Normal gravity. No drift, no fast fall |
| AIR_DODGE, with a direction (`dodged` 2) | At the start `vx = 0`, `vy = 0`, `fast_fall = 0`, `boost = 0`, `kb_speed = airdodge_speed`, `kb_angle` = one of 8 directions. An axis counts when the stick is past PUSH on it. Right is 0, up (`sy <= -PUSH`) is 90: so 0, 45, 90, 135, 180, 225, 270, 315. Neither axis past PUSH = no direction (`dodged` 1). While `kb_speed > 0`: no gravity (`vy` stays 0). Then normal gravity. No drift, no fast fall |
| HITSTUN, TUMBLE while `stun > 0` | No control. In the air: `vx` slows by air friction, gravity as normal, no fast fall. On the ground: `vx` slows by traction. The launch (§6.3) moves the fighter on top |
| TUMBLE with `stun` 0 | Normal air drift. Can grab a ledge |

The launch (`kb_speed`) is added in **every** state while it is above 0, and slows every frame (§6.3). It is 0 in normal play, so movement does not change.

**Landing:**

| Landing in | Result |
|---|---|
| AIR, TRUMPED, LEDGE_JUMP | LANDING, `land_lag = landing_frames` (as today) |
| AIR_ATTACK | LANDING, `land_lag` = the move's `landing_lag`, or `landing_frames` inside an auto-cancel window |
| AIR_DODGE | LANDING, `land_lag` = `airdodge_land_lag` or `airdodge_dir_land_lag` |
| TUMBLE | KNOCKDOWN, `vx = 0` |
| HITSTUN | Stays HITSTUN, on the ground. The launch keeps only its sideways part (§6.3) |
| SHIELD_BREAK | DIZZY |

Every landing also does what a landing does today (jumps back, `ledge_grabs = 0`, `airtime = 0`), sets `dodged = 0` (read it for the landing lag first), and sets `kb_speed = 0` except the HITSTUN case. Landing is tested with the frame's **total** movement (own speed plus launch): the test runs when `y - py >= 0`, where `py` is `y` before this step's move. Today's code tests `vy >= 0`. The two are the same whenever `kb_speed` is 0, so plain movement does not change.

**Other rules:**
- Being pushed out of the main platform's side or underside sets `kb_speed = 0`. No bounces yet.
- Sliding off an edge in HITSTUN keeps HITSTUN, now in the air. Sliding off in any other ground state gives AIR, as today (the attack, shield, dizziness, knockdown or getup ends). Only a roll stops at the edge.
- The ledge grab test changes from `state == AIR` to `state == AIR or (state == TUMBLE and stun == 0)`. It also needs the launch not to be carrying the fighter upward on this step (`ldy <= 0`, §4.6; always true when `kb_speed` is 0).
- **A ledge grab sets `kb_speed = 0` and `dodged = 0`.** Without this a leftover launch would drag a hanging fighter off the ledge.
- A shield break sets `kb_speed = 0`.
- `ledge_intangibility()` now gets the real %: `percent / 10`.
- `intangible()` also returns true for the safe frames in §4.2.

### 4.4 Who can do what

| State | Attack | Shield | Dodge | Jump |
|---|---|---|---|---|
| IDLE, WALK, CROUCH, RUN_TURN | yes | yes | roll, spot dodge | yes |
| RUN | yes (tilts up and down, dash attack, smashes) | yes | from the shield | yes |
| DASH | yes (same as RUN) | no | roll in its first 3 frames (chord rule) | yes |
| JUMPSQUAT | a press waits and becomes a short-hop aerial | no | no | |
| AIR, TUMBLE after hitstun | aerials | | air dodge, once | if a jump is left |
| ATTACK, AIR_ATTACK | the next jab; anything from `iasa` | from `iasa` | from `iasa` | from `iasa` |
| SHIELD | no | | roll, spot dodge | yes |
| LEDGE_HANG | no (ledge attack is later) | roll (exists) | | yes (exists) |
| Everything else | no | no | no | no |

Order when several inputs are ready on the same free ground frame: **Jump, then Shield, then Smash, then Attack, then platform drop, then movement.** Jump stays first, as today. In the air: Jump, then Shield (air dodge), then Smash or Attack, then fast fall and drift.

"Any action" at `iasa` means: a waiting Jump, Attack or Smash press, Shield held, or the stick out of its dead zone. With none of those the move plays to `len`.

### 4.5 The buffer

- It works as today: a **press** counts for `buffer` frames (9). Holding does not re-press.
- It now has 7 buttons. `SMASH` is the 7th. `BUFFER_EMPTY` becomes `0xFFFFFFF` and the loop runs 7 times.
- Presses made in any state wait. So a press in the last 9 frames of an attack, a landing, hitstun, a roll or a getup comes out on the first free frame.
- During hitlag, new presses are recorded but ages do not grow. Nothing is lost in a freeze. The stick ages `x_age` and `y_age` run as normal in a freeze: they describe the stick, not the fighter.
- Call `_use()` only at the point where the action is then certain to happen. `_use()` eats the press even if the code afterwards decides not to act.
- Used through the buffer: Jump, Attack, Smash, and Shield for the air dodge and the ledge roll. The ground shield and the smash charge read **held** buttons.

### 4.6 One fighter's step, in order

`Fighter.step(input, stage)` does exactly this. The order matters: two developers who order it differently build two different games.

**A. OUT:** `prev_input = input`. Nothing else.

**B. Frozen** (`hitlag > 0` when the step starts):
1. Read the input as in §4.5: stick, stick ages and flicks as normal; a new press sets its age to 0; the other ages stay.
2. `hitlag -= 1`.
3. If `hitlag` is now 0, the state is HITSTUN or TUMBLE, `state_frame == 0` and `ground == -1`: apply DI with this step's stick (§6.7).
4. `prev_input = input`. Nothing else changes: no timer, no movement, no shield regrowth, no launch decay.

**C. Otherwise:**
1. `state_frame += 1`; `invuln` and `ledge_cooldown` count down; `airtime` counts up (as today).
2. If the state is not SHIELD and not SHIELD_STUN: `shield_hp = min(shield_hp + shield_regen, shield_max)`.
3. Read the input (as today, with 7 buttons).
4. The state's own logic: the chord check, the `stun` counter, the charge, the exits, and the control of `vx` and `vy`. It may change the state.
5. The launch for this step, from the values as they are now: `ldx = kb_speed * icos(kb_angle) / 10000`, `ldy = kb_speed * isin(kb_angle) / 10000`. Both are 0 when `kb_speed` is 0.
6. Physics, by the state the fighter is in **after** step 4:
   - **Air physics** for AIR, TRUMPED, LEDGE_JUMP (as today) and for AIR_ATTACK, AIR_DODGE, SHIELD_BREAK, TUMBLE, and HITSTUN with `ground == -1`. In this order:
     1. `vy`: the boost, the fast fall or gravity, as today. No gravity at all in AIR_DODGE with `dodged == 2` while `kb_speed > 0`.
     2. `px = x`, `py = y`.
     3. `x += vx + ldx`, `y += vy - ldy`.
     4. The boost's bookkeeping, as today.
     5. The landing test, if `y - py >= 0`. A landing follows the table of §4.3 and ends the physics for this step (today's `return`).
     6. The push out of the main platform, as today, with `px` and `py`. If it moved the fighter, `kb_speed = 0`.
     7. The ledge grab test (§4.3).
   - **Ground physics** for every other state with `ground >= 0`: `x += vx + ldx`, then the edge test, as today (§4.3 says what leaving the edge does).
   - **No physics** for LEDGE_HANG, LEDGE_CLIMB, LEDGE_ROLL and RESPAWN. `kb_speed` is always 0 there.
7. `kb_speed = max(kb_speed - launch_decay, 0)`. Once per step, after moving, also on the step of a landing.
8. `prev_input = input`.

A variable whose name starts with `_` is scratch: it is written in a step before it is read in that step. Nothing carries over from one step to the next except `FIELDS`.

---

## 5. Hit resolution, step by step

`Sim.step(inputs)` runs in this order every frame:

1. **Clear** `events`.
2. **Step every fighter**, player 1 first. Fighters do not touch each other here, so the order changes nothing.
   - A fighter with `hitlag > 0` only reads input (so presses buffer and the stick is known) and counts `hitlag` down by 1. If that makes it 0, and he is in HITSTUN or TUMBLE with `state_frame == 0` and off the ground, DI is applied now with this frame's stick (§6.7). Nothing else moves.
   - Otherwise he steps as normal.
   - §4.6 gives both cases line by line.
3. **Ledges** (exists).
4. **Find hits.** Nothing is changed in this pass. For each attacker A, player 1 first:
   - A must be in ATTACK or AIR_ATTACK. A frozen attacker's hitboxes stay out.
   - For each other fighter T (never A himself), player 1 first:
     - Skip if A's `hit_mask` already has T's bit (one hit per target per move).
     - Skip if T is OUT or RESPAWN, or `T.intangible()`.
     - Take A's hitboxes that are out on A's `state_frame`, lowest id first. The first whose circle overlaps T's hurtbox is the hit. At most one per pair per frame.
     - **Record everything the hit needs from A, now**: A's number, T's number, the hitbox, the damage after charge (§6.1), A's `facing`, A's `x`, the move's id and kind, and the touch point. A may be hit himself before his record is applied (a trade), and then his `move` and `charge` are gone. Applying reads the record, never A.
5. **Apply hits**, in the order found (by attacker's number, then by target's number).
   - Because all hits were found first, **two fighters who hit each other on the same frame both get hit** (a trade).
   - Everything about **T** is read from T as he is at that moment, so after the earlier records of this frame.
   - **If T is in SHIELD_BREAK** (an earlier record of this frame broke his shield): nothing happens to T, nobody gets hitlag, no event. Only A's mask bit is set.
   - **Shield:** if T is in SHIELD or SHIELD_STUN, the hit lands on the shield (§6.6). The shield covers the whole body. SHIELD_DROP does not block.
   - **Otherwise** it is a real hit:
     1. Damage (§6.1) is added to `T.percent`.
     2. Knockback, angle, launch speed, hitstun and hitlag are worked out (§6). "On the ground" means `T.ground >= 0` at this moment.
     3. `A.hitlag` and `T.hitlag` are each set to the larger of what they have and the new hitlag.
     4. **T's state changes now**: HITSTUN or TUMBLE, `state_frame` 0, `stun` = hitstun, the launch stored in `kb_speed` and `kb_angle`. T's attack, charge, shield, dodge or ledge hold ends. He stays frozen in the new state until hitlag ends, then flies.
     5. Also on T: `vx = 0`, `vy = 0`, `fast_fall = 0`, `boost = 0`, `move = −1`, `charge = 0`, `invuln = 0`, `dodged = 0`, `ledge_grabs = 0`. If he was on a ledge: `ledge = −1`, `ledge_cooldown = 30` (Ultimate's regrab time after a hit). `jumps_left` is kept.
     6. If T was already really hit this frame by someone else: the damage still counts (step 1) and the hitlag still counts (step 3). Steps 4 and 5 are done again **only if this knockback is larger** than the largest that has hit T this frame. Equal or smaller: the earlier launch stays, so a tie goes to the lower player number. The Sim keeps "the largest knockback on each target this frame" in a local variable of `step()`. It is not state.
   - A's bit for T is set in `A.hit_mask`, hit or shield.
   - An event is added (§8.2).
6. **KO check** (exists). First work out `decided = winner() != -1`, once, before looking at anybody. Then, player 1 first: a fighter outside the blast zone who is not OUT and not in RESPAWN is KO'd. If `decided` is false he loses a Life, as today. If it is true he goes back to his respawn point with his Lives unchanged. A `ko` event is added either way, with his position before the respawn. So two fighters KO'd on the same frame both lose a Life (a draw is possible), and once the match is decided `winner()` never changes.
7. `frame += 1`.

**A hit on a fighter who is still frozen** from an earlier frame's hit: the same steps. The new launch replaces the old one, `state_frame` is 0 again, and his hitlag is the larger of what is left and the new one. DI is read when that freeze ends.

**Hurtbox:** one box per fighter, the body: 14 px wide, 40 px tall, from the feet up. The same in every state.

**Overlap test, in sub-pixels:** hitbox centre `cx = A.x + A.facing × x × 256`, `cy = A.y + y × 256`, radius `R = r × 256`. Take the point of T's box nearest to the centre (clamp `cx` and `cy` into the box). Hit if `dx × dx + dy × dy <= R × R`.

**Timing of one hit**, with hitlag H, found on frame N:

| Frame | Attacker | Victim |
|---|---|---|
| N | Move frame m. Hit found | Enters HITSTUN or TUMBLE, frame 0 |
| N+1 to N+H | Frozen on frame m | Frozen. On frame N+H his stick sets the DI |
| N+H+1 | Move frame m+1 | First frame of flight. `stun` counts down |
| N+H+S+1 | | First free frame (S = hitstun) |

---

## 6. The maths, in integers

Rules for all of it:
- Integers only. `/` is GDScript's integer division: it **cuts toward zero**, also for negative numbers. That keeps left and right exact mirrors.
- Do each formula in the order written. Do not reorder multiplications and divisions.
- No `float`, no `sin()`, no `sqrt()`, no `randf()` anywhere in `core/`.
- Never divide with `>>`. On a negative number it rounds down, not toward zero (`-7 >> 1` is −4, `-7 / 2` is −3), and left and right stop mirroring.
- `%` keeps the sign of the left number. Use `posmod()` for angles.
- `Vector2i`, `Vector3i` and `Rect2i` hold 32-bit numbers and wrap without a warning. Use them to hand geometry to the view. Do sums, products and squares in plain `int` variables (64 bits).
- With the loader's limits (§8.3) and the tuning ranges (§3.3) the largest product in this section is about 6 × 10¹², far inside 64 bits. An overflow would wrap silently, so keep those limits.

Scales: damage and % in **tenths**. Knockback in **thousandths** ("KB" below is always thousandths). Speeds in **sub-pixels per frame**. Angles in **whole degrees**, 0 = right, 90 = up, world space. Trig in **ten-thousandths**.

### 6.1 Damage

```
D = hitbox.damage
if the move is a smash:
    D = D * (charge_max * 1000 + charge * (charge_mult - 1000)) / (charge_max * 1000)
percent = min(percent + D, 9990)
```

Full charge on 150: `150 × (60000 + 60 × 400) / 60000` = **210**. Half charge (30 frames): **180**.

### 6.2 Knockback

Ultimate's formula with p = % after the hit, d = damage, w = weight, and rage = 1:

```
inner = P * (D + 20) * 140 / (weight + 100)        # P = percent after the hit, tenths
KB    = (inner + 18000) * kbg / 100 + bkb * 1000
KB    = KB * launch_rate / 100
```

Why `140`: `(p/10 + p×d/20) × 200/(w+100) × 1.4` with p = P/10 and d = D/10 is `P × (D + 20) × 0.14 / (w + 100)`; × 1000 for thousandths.

### 6.3 Launch

**The Sakurai angle** (hitbox angle 361), decided by the victim:

```
in the air (ground == -1):      38
on the ground, KB <= 60000:     0
on the ground, KB >= 88000:     38
on the ground, between:         (KB - 60000) * 38 / 28000
```

**To world space:** `angle` stays if the attacker faces right. Facing left it becomes `posmod(180 − angle, 360)`.

**Speed:** `kb_speed = KB * launch_speed / 1000000`.

**A victim on the ground** (`ground >= 0` when the hit is applied):
- World angle pointing down (181 to 359): he bounces. `angle = 360 − angle`, `kb_speed = kb_speed * ground_bounce / 1000`, and he leaves the ground (`ground = −1`).
- World angle exactly 0 or 180: he stays on the ground and slides. No DI. **A slide is always HITSTUN, never TUMBLE**, whatever its hitstun (Ultimate's rule, and TUMBLE means nothing on the ground).
- Anything else: he leaves the ground (`ground = −1`). His `y` does not change; the first moving frame decides whether he rises or lands again.

A victim in the air keeps the angle as it is, also when it points down.

**Every frame the fighter is not frozen, in any state, while `kb_speed > 0`:**

```
x += kb_speed * icos(kb_angle) / 10000
y -= kb_speed * isin(kb_angle) / 10000       # on the ground: x only
kb_speed = max(kb_speed - launch_decay, 0)   # after moving
```

The fighter's own `vx` and `vy`, with gravity, are added in the same step (§4.3). The launch outlives hitstun, as in Ultimate. §4.6 fixes the order inside the step: gravity first, then one move by own speed plus launch, then the landing test, then the decay. The numbers of Example 1 only come out in that order.

**Landing in HITSTUN:** `c = kb_speed * COS[kb_angle] / 10000`. Then `kb_speed = abs(c)` and `kb_angle = 0 if c > 0 else 180`.

### 6.4 The trig table

`core/fixed.gd` holds `SIN`, 91 literal integers: `SIN[d] = round(sin(d°) × 10000)` for d = 0 to 90. Copy exactly:

```
0, 175, 349, 523, 698, 872, 1045, 1219, 1392, 1564,
1736, 1908, 2079, 2250, 2419, 2588, 2756, 2924, 3090, 3256,
3420, 3584, 3746, 3907, 4067, 4226, 4384, 4540, 4695, 4848,
5000, 5150, 5299, 5446, 5592, 5736, 5878, 6018, 6157, 6293,
6428, 6561, 6691, 6820, 6947, 7071, 7193, 7314, 7431, 7547,
7660, 7771, 7880, 7986, 8090, 8192, 8290, 8387, 8480, 8572,
8660, 8746, 8829, 8910, 8988, 9063, 9135, 9205, 9272, 9336,
9397, 9455, 9511, 9563, 9613, 9659, 9703, 9744, 9781, 9816,
9848, 9877, 9903, 9925, 9945, 9962, 9976, 9986, 9994, 9998,
10000
```

```
isin(a):  a = posmod(a, 360)
          a <= 90:  SIN[a]      a <= 180:  SIN[180 - a]
          a <= 270: -SIN[a - 180]          else: -SIN[360 - a]
icos(a):  isin(a + 90)
```

### 6.5 Hitstun and hitlag

```
hitstun = max(KB * hitstun_factor / 1000000 - 1, 0)
tumble  = hitstun >= tumble_frames
```

The victim cannot act for `hitstun` moving frames and acts on the next one. (Ultimate's "at least 4 frames of flinch" is not applied: every hit in our data gives 10 or more.)

```
h = (D * 65 + 6000) * hitbox.hitlag / 100      # thousandths of a frame
if on shield: h = h * 67 / 100
if h > 15000: h = h * 3 / 10 + 10500
hitlag = clamp(h / 1000, 5, 30) * hitlag_scale / 100
```

Checks from COMBAT §4.5: 15.0 % gives 15 frames. 30.0 % gives 18. `hitlag_scale` comes last, after Ultimate's own rule. So 0 gives no freeze at all (and then no DI, because DI is read on the last frozen frame), and 200 gives twice Ultimate's.

### 6.6 Shield

```
shield_hp -= D * shield_damage                 # 150 * 119 = 17850 of 50000
if shield_hp <= 0: shield break (below)
t = 725 for a smash, 330 for an aerial, 1000 otherwise
stun = D * shieldstun_factor * t / 10000000 + 2
push = min((stun + 1) * shield_push, shield_push_max)
vx   = push * side         # side = sign(T.x - A.x); A.facing if they are equal
```

- `D` is the damage after charge, from the hit's record (§5).
- Both fighters get the shield hitlag (§6.5): each `hitlag` becomes the larger of what it has and the new one. This also holds when the hit breaks the shield.
- T enters SHIELD_STUN with `state_frame` 0, and `stun` and `vx` as above. If he is already in SHIELD_STUN, the same: `state_frame`, `stun` and `vx` are replaced by the new hit's.
- Every step that is not frozen, in any state but SHIELD and SHIELD_STUN: `shield_hp = min(shield_hp + shield_regen, shield_max)` (§4.6, step C2).
- Every step that is not frozen, in SHIELD: `shield_hp -= shield_drain`, then the break test.
- **Shield break** (from a hit or from holding): `shield_hp = shield_reset`, `kb_speed = 0`, `stun = 0`, `ground = −1`, `vx = 0`, `vy = −shield_break_pop`, enter SHIELD_BREAK (§4.3). No damage. A `shield_break` event is added, and no `shield_hit` event for that hit. Other records against him on the same frame do nothing (§5).

### 6.7 DI

Read once, on the last frozen frame (§5). `sx` and `sy` are the victim's stick after the dead zone; `sy` is positive downward.

```
cross = (icos(kb_angle) * (-sy) - isin(kb_angle) * sx) / 10000
cross = clamp(cross, -127, 127)
kb_angle = posmod(kb_angle + di_max * cross / 127, 360)
```

The stick at a right angle to the launch bends it the full `di_max`. Along the launch it does nothing. Not applied to a ground slide (§4.6 tests `ground == -1`).

Because the steps are whole numbers, only a `cross` of exactly ±127 gives the full `di_max`. That happens when the launch lies along an axis and the stick is fully on the other one (launch 90, stick full left: 100; stick full right: 80). At 38 with the stick exactly at a right angle the bend is 9. Left and right still mirror exactly: for the mirrored launch `180 − a` and the mirrored stick `−sx`, `cross` is exactly the negative.

### 6.8 Worked examples (tests assert these)

**Example 1: forward smash sweetspot on a 60 % fighter.** Hitbox: damage 150, angle 361, bkb 30, kbg 58, hitlag 100. Victim: weight 100, 60.0 %, standing, attacker faces right. Default tuning, no charge, stick neutral.

| Step | Sum | Result |
|---|---|---|
| % after | 600 + 150 | 750 (75.0 %) |
| inner | 750 × 170 × 140 / 200 | 89 250 |
| KB | (89 250 + 18 000) × 58 / 100 + 30 000 | **92 205** (92.2) |
| Angle | on the ground, KB ≥ 88 000 | **38** |
| Launch speed | 92 205 × 16 067 / 1 000 000 | **1481** (5.79 px per frame) |
| Hitstun | 92 205 × 400 / 1 000 000 − 1 = 36 − 1 | **35**, so TUMBLE |
| Hitlag | (150 × 65 + 6000) × 100 / 100 = 15 750 | **15**, both fighters |
| First moving frame | dx = 1481 × 7880 / 10 000; dy = 1481 × 6157 / 10 000; gravity 47 | x **+1167**, y **−864** (911 up, 47 down); `kb_speed` 1454 |
| After 3 moving frames | | x **+3436**, y **−2402**, `kb_speed` **1400** |

With the stick held straight up for the DI: `cross = (7880 × 127 − 6157 × 0) / 10 000 = 100`, change `10 × 100 / 127 = 7`, angle **45**.

**Example 2: jab1 on a fresh fighter.** Hitbox: damage 25, angle 361, bkb 25, kbg 20. Victim: weight 100, 0 %, standing, attacker faces right.

| Step | Sum | Result |
|---|---|---|
| % after | 0 + 25 | 25 (2.5 %) |
| inner | 25 × 45 × 140 / 200 | 787 |
| KB | (787 + 18 000) × 20 / 100 + 25 000 | **28 757** |
| Angle | on the ground, KB ≤ 60 000 | **0**: he slides, stays on the ground |
| Launch speed | 28 757 × 16 067 / 1 000 000 | **462** |
| Hitstun | 11 − 1 | **10**, so HITSTUN |
| Hitlag | (25 × 65 + 6000) = 7625 | **7** |
| Slide | 462 + 435 + … + 3 (18 frames) | x **+4185** sub-pixels (16 px), then still |

**Example 3: the same forward smash on a full shield.** Shield damage 150 × 119 = 17 850, so **32 150** HP left (before drain). Shieldstun `150 × 800 × 725 / 10 000 000 + 2` = **10**. Hitlag `15 750 × 67 / 100 = 10 552`, so **10**. Pushback `min(11 × 48, 696)` = **528**.

**Example 4: up smash sweetspot at 100 %.** Damage 130, angle 88, bkb 35, kbg 80. % after 1130. inner `1130 × 150 × 140 / 200` = 118 650. KB `(118 650 + 18 000) × 80 / 100 + 35 000` = **144 320**. Speed **2318**. Hitstun **56**. Hitlag **14**.

---

## 7. New state fields

Append to `Fighter.FIELDS`, in this order, after `prev_input`. All are integers.

| Field | Start | Holds |
|---|---|---|
| `percent` | 0 | Damage in tenths of a %. 0 to 9990 |
| `move` | −1 | The id of the move in ATTACK or AIR_ATTACK (§8.3). −1 otherwise. `_enter()` sets −1 for every other state |
| `charge` | 0 | Frames this smash has charged, 0 to `charge_max`. Kept until the move ends, for the damage |
| `hit_mask` | 0 | One bit per player this move has already hit. 0 when a move starts (also `jab2`, `jab3`) |
| `hitlag` | 0 | Frozen frames left |
| `stun` | 0 | Frames left of hitstun (HITSTUN, TUMBLE), shieldstun (SHIELD_STUN) or dizziness (DIZZY) |
| `kb_speed` | 0 | Launch speed along `kb_angle`. Also the push of a directional air dodge |
| `kb_angle` | 0 | Launch direction, world degrees, 0 to 359 |
| `shield_hp` | 50000 | Shield strength in thousandths |
| `dodged` | 0 | 0 = no air dodge used. 1 = a plain air dodge, 2 = one with a direction. Kept until landing, a ledge grab or being hit. In AIR_DODGE it says which kind is running |
| `land_lag` | 2 | How long the current LANDING lasts |

- `spawn()` resets all 11 to the start values (`shield_hp` to `shield_max`, `land_lag` to `landing_frames`). So a KO clears the %, the freeze and the launch. A test that wants a damaged fighter sets `percent` after `spawn()`.
- The declared defaults are literals (`var shield_hp := 50000`, `var land_lag := 2`); `spawn()` then sets them from the tuning.
- `stun`, `charge`, `hit_mask` and `kb_angle` may hold an old value while they mean nothing (for example `stun` after sliding off an edge while dizzy, or `hit_mask` after a trade). That is allowed: they are saved, so both peers hold the same old value, and every state that reads one sets it on entry.
- The smash charge: while in ATTACK with a `charge` frame C, if `state_frame` has just become C + 1, Attack or Smash is held and `charge < charge_max`: set `state_frame = C` and `charge += 1`. So an uncharged smash shows frame C once.
- `Sim.save_state()` needs no change: it writes `FIELDS`.
- `Sim.events`, `Sim.tuning` and `Sim.moves` are **not** saved. Tuning and moves are settings, like the stage. A saved state only means the same thing in a sim with the same tuning, moves and player count.
- `Sim.load_state()` also empties `events`.
- The Sim holds no other state: `frame`, `rng`, `stage`, `fighters`, `events`, `tuning`, `moves`, and nothing else. No caches, and no `static var` anywhere in `core/`.

---

## 8. What the view reads

The view only reads. It never writes to a fighter, and it calls nothing on the sim except what is listed here.

### 8.1 `Fighter`

| Name | Type | Meaning |
|---|---|---|
| `x`, `y`, `vx`, `vy`, `facing`, `state`, `state_frame`, `lives`, `ground`, `jumps_left` | int | As today |
| `percent` | int | Tenths of a % |
| `move` | int | Move id or −1 |
| `charge`, `hitlag`, `stun`, `kb_speed`, `kb_angle`, `shield_hp` | int | §7 |
| `intangible()` | bool | Exists; now also true in the safe frames of §4.2 |
| `shielding()` | bool | In SHIELD or SHIELD_STUN |
| `attacking()` | bool | In ATTACK or AIR_ATTACK |
| `charging()` | bool | A smash is waiting on its charge frame right now: in ATTACK, the move has a `charge` frame, `state_frame` equals it and `charge > 0`. Worked out from saved fields only |
| `hurtbox()` | Rect2i | The body box in sub-pixels, world space: position `(x − HALF_W, y − HEIGHT)`, size `(2 × HALF_W, HEIGHT)`. The same box in every state |
| `State` | enum | Old values unchanged; the 15 new ones after `OUT` (§4.2) |

### 8.2 `Sim`

| Name | Type | Meaning |
|---|---|---|
| `Sim.new(player_count := 4, seed_value := 1, lives := 2, tuning: Tuning = null, moves: Moves = null)` | | `null` tuning = the defaults in code. `null` moves, or moves with errors (`is_empty()`), = no moves: Attack and Smash presses do nothing at all, so the old tests see today's game |
| `tuning` | Tuning | The live object. The panel changes it between steps |
| `moves` | Moves | |
| `apply_tuning()` | void | Copies the blast zones into the stage. Call after changing one |
| `events` | Array[Dictionary] | This step's events, in order. Cleared at the start of each step. Not saved |
| `hitboxes(i: int)` | Array[Vector3i] | Fighter i's hitboxes that are out now: (x, y, radius) in sub-pixels, world space. Empty if none. Hit resolution uses this same function |
| `winner()` | int | −1 = still fighting (always −1 with one fighter). 0 to 3 = the last fighter with Lives. −2 = nobody left (a draw). Worked out from the fighters' Lives, not stored. Once it is not −1 it never changes (§5 step 6). The sim keeps stepping after that, so the winner can still move |
| `frame`, `stage`, `fighters`, `step()`, `save_state()`, `load_state()`, `checksum()` | | As today |

Events are for the view only. Nothing in `core/` reads `events` back: they are not saved, so a sim that read them would go wrong after a load.

Events. Positions are sub-pixels. `x`, `y` of a hit = the hitbox centre moved into the target's box (the touch point).

| `type` | Other keys |
|---|---|
| `"hit"` | `attacker`, `target` (player numbers from 0), `x`, `y`, `damage` (tenths), `kb` (whole points), `angle` (world), `hitlag`, `tumble` (bool), `move` (id), `tags` (PackedStringArray) |
| `"shield_hit"` | `attacker`, `target`, `x`, `y`, `damage`, `hitlag` |
| `"shield_break"` | `target`, `x`, `y` |
| `"ko"` | `player`, `x`, `y`, `lives` (left) |

### 8.3 `Moves` (`core/moves.gd`)

```gdscript
class_name Moves
const PATH := "res://content/moves/short_sword.json"
const NAMES: PackedStringArray = ["jab1", "jab2", "jab3", "ftilt", "utilt", "dtilt", "dash_attack",
    "fsmash", "usmash", "dsmash", "nair", "fair", "bair", "uair", "dair"]   # the index is the move id
enum Kind { JAB, TILT, DASH, SMASH, AERIAL }

var list: Array[Move]             # 15 moves by id, or empty
var errors: PackedStringArray     # empty = good

static func from_file(path: String = PATH) -> Moves    # never crashes; problems go in errors
static func from_dict(data: Dictionary) -> Moves       # the parsed JSON; tests use this
static func id_of(move_name: String) -> int            # -1 if unknown
func is_empty() -> bool
func get_move(id: int) -> Move

class Move:
    var id: int; var name: String; var kind: int; var len: int; var iasa: int
    var charge: int             # -1 if none
    var next: int               # move id, -1 if none
    var next_from: int
    var landing_lag: int; var autocancel_before: int; var autocancel_from: int
    var hitboxes: Array[Hitbox]
    var movement: Array[Vector3i]   # (from, to, vx)

class Hitbox:
    var first: int; var last: int   # "from" and "to" in the JSON
    var x: int; var y: int; var r: int
    var damage: int; var angle: int; var bkb: int; var kbg: int; var hitlag: int
    var tags: PackedStringArray
```

The loader checks, and names the move and field in each error: all 15 names and no others; whole numbers; `0 ≤ from ≤ to < len`; last hitbox frame `< iasa ≤ len`; `angle` 0 to 359 or 361; `charge` before the first hitbox; aerials have the three landing fields; `next` is a known move and `next_from < iasa`. If `errors` is not empty, `list` is empty.

It also keeps every number inside these limits, so no formula of §6 can overflow or divide by zero, whatever the owner types: `len` 1 to 300; `damage` 0 to 999; `bkb` 0 to 300; `kbg` 0 to 300; `hitlag` 0 to 300; `x` and `y` −200 to 200; `r` 1 to 100; `landing_lag` 1 to 60; `movement` `vx` −4000 to 4000.

A `Moves` object never changes after it is loaded. Several sims may share one.

### 8.4 `Tuning` (`core/tuning.gd`)

```gdscript
class_name Tuning
const PATH := "res://content/tuning.json"
const KEYS: Array[StringName]     # the 64 keys, in the table's order
var walk_speed: int = 618         # ... one int per key, default written as a literal
var errors: PackedStringArray

static func from_file(path: String = PATH) -> Tuning    # defaults for anything missing or wrong; problems in errors
func load_file(path: String = PATH) -> bool             # reads into THIS object; on any error changes nothing, returns false
func get_value(key: StringName) -> int
func set_value(key: StringName, value: int) -> void     # unknown key: ignored, with an error pushed
```

The loader takes only `key` and `value` from each entry. It reports an unknown key, a missing key, a fraction, or a value outside `min` to `max`.

Both loaders are the only place a JSON number is turned into an `int` (Godot 4.7 hands every JSON number over as a float, also `150`). That happens at load time, never during `step()`. Use this test for "a whole number"; it needs none of the words that `test_core_uses_no_floats` bans (§10):

```gdscript
static func _whole(v: Variant) -> bool:
    return typeof(v) == TYPE_INT or (typeof(v) == TYPE_FLOAT and v == int(v))
```

Then store `int(v)`. `set_value()` and the loader also keep the hard limits of §3.3.

### 8.5 `Combat` and `Fixed` (for tests and tools)

```gdscript
class_name Fixed          # core/fixed.gd
static func isin(deg: int) -> int
static func icos(deg: int) -> int

class_name Combat         # core/combat.gd; every formula of §6, no state
static func charged(damage: int, charge: int, t: Tuning) -> int
static func knockback(percent_after: int, damage: int, kbg: int, bkb: int, t: Tuning) -> int
static func sakurai(kb: int, grounded: bool) -> int
static func world_angle(angle: int, facing: int) -> int
static func launch_speed(kb: int, t: Tuning) -> int
static func hitstun(kb: int, t: Tuning) -> int
static func hitlag(damage: int, mult: int, on_shield: bool, t: Tuning) -> int
static func shieldstun(damage: int, kind: int, t: Tuning) -> int
static func di(angle: int, sx: int, sy: int, t: Tuning) -> int
```

### 8.6 State to animation

Names are from `art/anims/timings.json` (`warrior_anims`, `shared_anims`). The frame to show is `state_frame` unless noted. A missing animation shows the rest pose, as today.

| State | Animation | Note |
|---|---|---|
| IDLE | `idle` | `victory` instead when `sim.winner()` is this fighter |
| WALK | `walk` | |
| DASH, RUN | `run` | |
| RUN_TURN | `skid` | |
| CROUCH | `crouch` | |
| JUMPSQUAT | `jumpsquat` | |
| AIR | `jump` rising, `fall` falling | `double_jump` when rising with no air jump left |
| LANDING | `land` | |
| TRUMPED | `tumble` | |
| LEDGE_HANG | `ledge_hang` | |
| LEDGE_CLIMB | `ledge_climb` | |
| LEDGE_ROLL | `ledge_roll` | |
| LEDGE_JUMP | `jump` | |
| RESPAWN | `idle` | |
| OUT | (hidden) | |
| ATTACK, AIR_ATTACK | `Moves.NAMES[f.move]` | Pass `f.charging()` as the players' `charging` argument |
| SHIELD, SHIELD_STUN | `shield` | Plus the shield bubble (§11, Track D) |
| SHIELD_DROP | `idle` | |
| SHIELD_BREAK | `tumble` | |
| DIZZY | `dizzy` | |
| ROLL_F | `roll_f` | |
| ROLL_B | `roll_b` | |
| SPOT_DODGE | `spot_dodge` | |
| AIR_DODGE | `air_dodge` | |
| HITSTUN | `hit` | While `hitlag > 0`, shake the sprite 1 px side to side |
| TUMBLE | `tumble` | Same shake |
| KNOCKDOWN | `crouch` | Held on its last frame. A real `knockdown` animation is wanted later |
| GETUP | `land` | Frame = `state_frame × 8 / getup_frames`. A real `getup` animation is wanted later |

The 15 move names are `jab1 jab2 jab3 ftilt utilt dtilt dash_attack fsmash usmash dsmash nair fair bair uair dair`.

---

## 9. The CPU

It lives in `view/bot.gd`. It reads the sim and returns one packed input. It never writes to the sim and never uses the sim's `rng`.

```gdscript
class_name Bot
enum Mode { OFF, STAND, SHIELD, FIGHT }
static func think(sim: Sim, me: int, mode: int) -> int
```

- It is a **pure function**: the same sim state gives the same input. It keeps no memory.
- For "random" choices it uses a dice from the frame number. It changes every 16 frames:

  ```gdscript
  var h: int = (sim.frame / 16) * 73856093 + me * 19349663
  h = (h ^ (h >> 13)) & 0xFFFFF
  h = (h * 1274126177) & 0x7FFFFFFF
  var dice: int = (h ^ (h >> 16)) % 100
  ```

  The two mixing lines matter. Without them the dice only steps by 7 from one window to the next (63, 56, 49, 42, ...), and the CPU does the same thing five windows in a row, in the same order, for ever: shield for 80 frames, then jab, then tilt. With them a choice lasts 1.5 windows on average and the order does not repeat.
- Because only presses count, it presses buttons only on **even** frames (`sim.frame % 2 == 0`) and lets go on odd ones. "Push the stick fresh" means: push only when `sim.frame % 8 < 4`. "Hold" means every frame.
- **To run** the stick must be flicked from neutral. So "run toward" means: in DASH or RUN, hold the stick fully toward. In any other state, push it fresh (neutral on 4 frames of every 8). Holding a full stick out of a walk never starts a dash.

Who the CPU plays: fighter 2 unless the mode is OFF; fighters 3 and 4 when they have no gamepad. It starts in FIGHT, or in OFF when a second gamepad is plugged in. F6 cycles OFF, STAND, SHIELD, FIGHT.

What each mode is for:

| Mode | Does | The owner uses it to |
|---|---|---|
| OFF | Nothing: a human plays that fighter | Play with a friend |
| STAND | Stands still, and comes back to the stage when launched | Practise combos, look at hitboxes, find the % a move KOs at |
| SHIELD | Holds its shield whenever it stands on the ground | Tune shield damage, pushback, the break and the dizzy time |
| FIGHT | Walks in, pokes, shields about a third of the attacks it sees, smashes from 80 %, punishes a broken shield, and pauses now and then | Play a match alone |

FIGHT is a sparring partner, not an opponent to beat the owner: it never rolls, never dodges, never charges a smash, never uses DI and never chases off stage. A real bot is M5.

`target` = the nearest other fighter that is not OUT (sideways distance; a tie goes to the lower number). `dx`, `dy` = target minus me, in pixels. "Toward" = the sign of `dx`. Rules, first that fits:

| # | When | Input |
|---|---|---|
| 1 | Mode OFF, or I am OUT, or there is no target | Neutral |
| 2 | RESPAWN | Stick toward centre stage (x 240) |
| 3 | LEDGE_HANG | A fresh push toward the stage (climb) |
| 4 | In the air, and off the main platform sideways or below its top | Stick fully toward centre stage, never down. Jump when falling with a jump left |
| 5 | TUMBLE with `stun` 0 | Jump if one is left, else a fresh sideways push toward centre |
| 6 | Mode STAND | Neutral. (So the dummy stands still but comes back when launched) |
| 7 | Mode SHIELD | On the ground: hold Shield, stick neutral. In the air: neutral. (After a break it is dizzy, then shields again) |
| 8 | On the ground, target is DIZZY, `abs(dx) <= 40`, `abs(dy) <= 30` | Smash + stick fully toward (`fsmash`): a broken shield is punished |
| 9 | On the ground, target is attacking, `abs(dx) < 60`, `abs(dy) < 40`, dice < 35 | Hold Shield |
| 10 | On the ground, target is above (`dy < −30`) and `abs(dx) < 30` | dice < 50: Smash + stick fully up (`usmash`) if the target's % is 90.0 or more, else stick up at 80 + Attack (`utilt`). dice 50 or more: Jump, and while in JUMPSQUAT hold Jump on every frame. Held, it is a full hop (76 px), and with rule 12 the CPU reaches a fighter on any platform. A tapped Jump is a short hop (37 px): the CPU would hop under the top platform for ever |
| 11 | On the ground, `abs(dx) <= 34`, `abs(dy) <= 30` | dice 0 to 34: Attack, stick neutral (jab; keeps pressing for the combo). 35 to 54: stick toward at 60 + Attack (`ftilt`). 55 to 64: stick down at 80 + Attack (`dtilt`). 65 to 84: if the target's % is 80.0 or more, Smash + stick fully toward (`fsmash`); else jab. **85 to 99: neutral. It waits.** This pause is the opening a new player needs; without it the CPU jabs on the first possible frame, for ever. If I face away from the target, the three attack bands all give the `ftilt` |
| 12 | In the air over the stage, `abs(dx) <= 34`, `abs(dy) <= 34` | Attack with the stick toward the target (`fair` or `bair`; `nair` when `dx` is 0) |
| 13 | On the ground, target is off the stage, and I am within 16 px of that edge | Neutral (wait at the edge; never walk off) |
| 14 | Standing on a thin platform (`ground > 0`), target is lower (`dy > 30`) | A fresh push fully down: it drops through the platform. Without this rule a CPU on a platform stands over a target under it for ever, and two CPUs can stall a match |
| 15 | On the ground and not in JUMPSQUAT, `40 <= abs(dx) <= 80`, `abs(dy) <= 30`, dice 75 or more | Jump + Attack on the same frame, stick fully toward: a short-hop `fair`. It gives the player something to shield or to hit out of the air |
| 16 | Otherwise | Toward the target: run (see above) when `abs(dx) > 120`, stick at 80 (walk) when nearer |

Ranges, so the numbers above make sense: a jab reaches 36 px, `ftilt` 42, `dtilt` 40, `fsmash` 46, a short-hop `fair` 41 plus about 20 px of drift.

---

## 10. Tests

All in GUT, run by the command at the top of the brief. The 46 existing tests are not edited.

**Rule:** tests in `tests/core/` never read `content/`, except `test_content.gd`. They use `Tuning.new()` and a small moveset built in the test with `Moves.from_dict()`. So the owner's tweaks cannot break them. The shared moveset lives in `tests/core/combat_fixture.gd` (no `test_` prefix, so GUT skips it); it holds **all 15 moves** as a dictionary written out in GDScript, a frozen copy of §3.2, and gives them out through `static func moves() -> Moves`. (The loader refuses a set with a move missing, and the input tests need every move.) Nobody keeps it in step with `content/` afterwards: that is the point.

### Track A

| File | Test | Proves |
|---|---|---|
| test_tuning.gd | `test_default_tuning_equals_todays_constants` | Each of the 27 "E" keys equals its `Fighter` or `Stage` constant |
| | `test_changing_a_value_changes_the_game` | Doubling `walk_speed` doubles the walk; the default does not |
| | `test_blast_zones_follow_tuning` | `apply_tuning()` moves the KO lines |
| | `test_core_uses_no_floats` | Reads every `core/*.gd`, removes comments and string literals, then finds none of these as **whole words** (regex `\b`, case kept, so `isin`, `icos`, `floor_y`, `InputFrame` and `TYPE_FLOAT` pass): `float`, `randf`, `randi`, `randomize`, `sin`, `cos`, `tan`, `atan`, `atan2`, `sqrt`, `pow`, `lerp`, `round`, `floor`, `ceil`, `abs`, `sign`, `min`, `max`, `clamp`, `Vector2`, `Vector3`, `Rect2`, `Time`, `OS`, `Engine`, `Input`. Also no decimal literal (`\d\.\d`) and no `static var`. The integer forms are fine: `absi`, `signi`, `mini`, `maxi`, `clampi`, `posmod`, `Vector2i`, `Vector3i`, `Rect2i` |
| test_combat_math.gd | `test_trig_table` | `isin(0, 30, 90, 180, 270)`, `icos(0, 60, 90)`; `isin(-a) == -isin(a)`; `icos(180 - a) == -icos(a)` for every degree |
| | `test_knockback_example_fsmash_at_60` | Example 1: 92205, 38, 1481, 35, 15 |
| | `test_knockback_example_jab_at_0` | Example 2: 28757, 0, 462, 10, 7 |
| | `test_example_usmash_at_100` | Example 4: 144320, 2318, 56, 14 |
| | `test_sakurai_angle` | 0 at 60000, 38 at 88000, 19 at 74000, 38 in the air |
| | `test_hitlag_matches_ultimate` | 15.0 % gives 15; 30.0 % gives 18; never under 5 |
| | `test_shield_example` | Example 3: 17850, 10, 10, 528 |
| | `test_charge_damage` | 150 gives 150, 180, 210 at 0, 30, 60 frames |
| | `test_di_bends_at_most_di_max` | 38 with the stick up gives 45; along the launch gives 38; launch 90 with the stick full left gives 100, full right 80; launch 0 with the stick full up gives 10; no stick position bends more than `di_max`; left and right mirror (142 with the stick up gives 135) |
| test_attacks.gd | `test_each_input_starts_its_move` | The 8 ground rules and 5 air rules of §2.3, one case each |
| | `test_flick_rule_windows` | Side flick + Attack at `x_age` 6 = `fsmash`, at 7 = `dash_attack`; up at `y_age` 4 = `usmash`, at 5 = `utilt` |
| | `test_attack_then_direction_within_3_frames_is_still_a_smash` | The chord rule; and at 4 frames it stays a jab |
| | `test_jab_combo_by_pressing_three_times` | jab1, jab2, jab3; holding does not chain |
| | `test_move_lasts_len_and_frees_at_iasa` | Acts on `iasa` with an input; ends on `len` without |
| | `test_smash_charge_holds_the_frame_and_caps_at_60` | `state_frame` stays on the charge frame; released at 60; `charge` right |
| | `test_short_hop_aerial_from_jump_and_attack` | Short hop; aerial on the first airborne frame |
| | `test_aerial_landing_lag_and_autocancel` | Lag frames mid-move; normal lag in each auto-cancel window |
| | `test_dash_attack_slides` | It moves forward by its `movement` |
| | `test_presses_buffer_through_an_attack` | A press 8 frames before `iasa` comes out; one 10 frames before does not |
| test_hits.gd | `test_hit_lands_on_the_first_active_frame_only_in_reach` | Hit on `from`, not before; no hit out of reach |
| | `test_one_hit_per_target_per_move` | A 4-frame hitbox hits once; `jab2` hits again |
| | `test_lowest_hitbox_id_wins` | Sweetspot and sourspot both touch: sweetspot's damage |
| | `test_hitlag_freezes_both_then_the_victim_flies` | The timing table of §5, frame by frame |
| | `test_launch_frames_match_example_1` | x +1167 and y −864 on the first moving frame; +3436, −2402, 1400 after three |
| | `test_jab_slide_matches_example_2` | Stays on the ground; stops 4185 sub-pixels on |
| | `test_trade_both_get_hit` | Two fighters hit each other on the same frame; both take damage and fly. The second one's hit uses his charge and facing from before he was hit |
| | `test_two_attackers_one_target_on_the_same_frame` | Both damages count; the larger knockback's launch stays; with equal knockback the lower player's stays |
| | `test_a_hit_during_hitlag_restarts_the_freeze` | A third fighter hits a frozen victim: new launch, `state_frame` 0, hitlag the larger of the two, DI read at the new end |
| | `test_intangible_fighters_are_not_hit` | Respawn, ledge, roll, spot dodge, air dodge and getup safe frames: no hit, no hitlag, no mask bit |
| | `test_facing_left_mirrors_everything` | The same hit mirrored gives the mirrored position, to the sub-pixel |
| | `test_di_changes_where_you_go` | Stick up on the last frozen frame gives 45; a frame earlier or later does nothing |
| | `test_tumble_lands_in_knockdown_then_gets_up` | 20 frames down, 30 getup, safe for 23, then IDLE |
| | `test_weak_hit_landing_stays_in_hitstun` | No knockdown under `tumble_frames` |
| | `test_spike_bounces_off_the_ground` | Angle 270 on a standing target sends him up at ×0.8 |
| | `test_tumble_can_grab_a_ledge_and_act_after_hitstun` | |
| test_defence.gd | `test_shield_blocks_and_takes_shield_damage` | No %, HP down by 17850, both frozen 10 |
| | `test_shieldstun_then_shield_drop_takes_11_frames` | |
| | `test_shield_drains_and_regrows` | 150 a frame held, 80 a frame released, never above the maximum |
| | `test_shield_breaks_into_dizzy` | Pops up, cannot be hit in the air, dizzy 400 − %, HP 37500 |
| | `test_rolls_take_ultimates_frames` | Forward 29, safe 3 to 14, turns around; back 34, safe 4 to 15; stops at an edge |
| | `test_spot_dodge_takes_ultimates_frames` | 25, safe 2 to 16 |
| | `test_air_dodge_once_per_airtime` | Second press does nothing; back after landing and after being hit |
| | `test_directional_air_dodge_moves_and_has_more_landing_lag` | About 42 px; 15 frames against 10 |
| | `test_jump_out_of_shield` | |
| test_match.gd | `test_a_ko_takes_a_life_and_clears_percent` | Also a `ko` event with the old position. `hitlag`, `kb_speed` and `stun` are 0 after it |
| | `test_last_fighter_standing_wins` | `winner()` is −1, then the survivor; −2 on a double KO; −1 forever with one fighter |
| | `test_the_winner_stays_the_winner` | After the match is decided the winner walks off the stage: he respawns, keeps his Lives, and `winner()` does not change |
| | `test_events_are_cleared_every_step_and_not_saved` | |
| | `test_replay_with_attacks_gives_the_same_checksum_twice` | 1800 frames of seeded random inputs on **all 7 buttons** and both sticks, 4 fighters, the fixture moveset, run twice: same checksum and state. The four start within 40 px of each other, and the test first asserts that the script really fights: at least 10 `hit` events, 1 `shield_hit` and 1 `ko` (choose the seed and the press rates so it does). This is "the fight script" below |
| | `test_rollback_on_every_frame` | The fight script, 600 frames. Every frame: save, step, note the checksum, load, step again with the same input: the same checksum. This is rollback at its worst |
| | `test_a_fresh_sim_loaded_mid_fight_stays_in_step` | The fight script. Every 97 frames: make a **new** `Sim` with the same tuning and moves, `load_state()` into it, step both for 60 frames with the same inputs, compare the checksum every frame. A new object has no leftovers, so this catches state kept outside `FIELDS` (an `_` variable or a Sim variable that carries over), which loading into the same object hides |
| | `test_every_public_fighter_variable_is_a_saved_field` | Every script variable of `Fighter` whose name does not start with `_` is in `FIELDS`, by name. (The old round-trip test misses a variable that never changes during its run) |
| | `test_save_and_load_mid_combo` | Save between `jab1` and `jab2` landing (both frozen), run on, load, run again: same checksum. Then the rollback test of `test_sim.gd` with the random attack script |
| | `test_every_new_field_survives_save_and_load` | The check of `test_sim.gd`, after a fight |
| | `test_step_with_fighting_fits_the_budget` | Under 1 ms a step, 4 fighters attacking |
| | `test_movement_tests_still_pass_with_default_tuning` | Not a new test: the 34 old core tests, run unchanged. Listed so nobody forgets |

### Track B

| File | Test | Proves |
|---|---|---|
| test_content.gd | `test_moves_file_loads_without_errors` | |
| | `test_every_move_agrees_with_timings_json` | For all 15: same `len`; hitbox frames joined = `active`; same `charge` |
| | `test_every_move_is_well_formed` | The loader's checks of §8.3, plus `kind` right for each name and aerials only in the `air` list of `timings.json` |
| | `test_moves_sit_in_the_sword_bands` | First hit (Ultimate's count): jabs 4 to 6, tilts 6 to 12, smashes 6 to 31, aerials 5 to 16; landing lag 7 to 14 |
| | `test_tuning_file_has_every_key_once` | The 64 keys of `Tuning.KEYS`, no others; every field present; `min ≤ value ≤ max`, `min ≤ default ≤ max` |
| | `test_tuning_defaults_equal_the_code` | Each `default` = `Tuning.new()`'s value |
| | `test_forward_smash_kos_between_90_and_140_at_centre_stage` | See below |
| | `test_a_missed_smash_can_be_punished` | Every smash has `iasa` − last hitbox frame ≥ 20 |

The KO test, exactly: 2 fighters, `Tuning.from_file()`, `Moves.from_file()`, Lives 9. Spawn the attacker at (215, 200) and the victim at (240, 200). Run 10 neutral frames so both stand. Then set the victim's `percent` to p × 10 (after the spawn, because `spawn()` clears it). The attacker presses Smash with the stick fully right for one frame, then nothing. The victim gets neutral input. Run 300 frames. It counts as a KO if a `ko` event for the victim has `x` beyond the right blast zone or `y` above the top one. Falling off the bottom does not count. Find the lowest p from 50 to 200. Assert `90 ≤ p ≤ 140`. With the numbers of §3.2 the model gives 133.

### Track D

| File | Test | Proves |
|---|---|---|
| tests/view/test_bot.gd | `test_the_same_state_gives_the_same_input` | Two sims in the same state: same input; and `think()` leaves the checksum unchanged |
| | `test_stand_mode_does_nothing_on_stage` | 600 frames: fighter 2 never leaves IDLE |
| | `test_fight_mode_hits_a_standing_dummy` | Within 900 frames the dummy's % is above 0 |
| | `test_the_bot_does_not_walk_off_the_stage` | 3600 frames against a standing dummy: no Life lost |
| | `test_the_bot_comes_back_from_off_stage` | Spawned off the edge, it is back on the platform or the ledge within 240 frames |
| | `test_a_bot_match_ends_with_a_winner` | Two FIGHT bots, Lives 1: `winner()` is 0 or 1 within 3 minutes of frames |

`tests/view/test_bot.gd` uses `Tuning.new()` and the fixture moveset too (`preload("res://tests/core/combat_fixture.gd").moves()`), so the owner's tweaks cannot break it.

Track E has no automated test; its check list is in §11.

---

## 11. Who owns which files

Nobody edits a file outside his list. Everybody codes against §8 and nothing else.

Files that **nobody** edits in the MVP: `art/anims/timings.json`, `project.godot`, `.gutconfig.json` (it already runs every `test_*.gd` under `tests/`, sub-folders too), `run_tests.ps1`, the tests that exist today, and this file. Track C's files are `view/doll.gd`, `view/doll_anim.gd`, `view/doll_player.gd`, `view/frame_player.gd`, `view/move_viewer.*` and everything under `art/`. Track D calls `DollPlayer.show(anim, t, charging)` and `FramePlayer.play(anim, t, charging)` as they are today and does not edit them. `tests/core/combat_fixture.gd` is Track A's; Track D only reads it.

### Track A: the simulation

**Files:** `core/fighter.gd`, `core/sim.gd`, `core/stage.gd`, `core/input_frame.gd`, new `core/tuning.gd`, `core/moves.gd`, `core/fixed.gd`, `core/combat.gd`; `tests/core/test_tuning.gd`, `test_combat_math.gd`, `test_attacks.gd`, `test_hits.gd`, `test_defence.gd`, `test_match.gd`, `combat_fixture.gd`. Not `tests/core/test_content.gd`.

**Delivers:**
1. `InputFrame.SMASH := 64` and the 7-button buffer (§4.5).
2. `Tuning` and the swap of constants (§3.4, §8.4). The 34 old core tests pass after this step alone.
3. `Moves`, `Fixed`, `Combat` (§6, §8.3, §8.5).
4. The new fields and states (§4, §7), the input rules (§2.3, §2.4), hit resolution (§5), events, `hitboxes()`, `winner()`, `apply_tuning()` (§8.2).
5. Every Track A test of §10.

**Rules:** the hard rules at the top of §6. `fighter.gd` may be split into more files in `core/` if that keeps it readable; the names in §8 must not change.

### Track B: the data

**Files:** `content/moves/short_sword.json`, `content/tuning.json`, `tests/core/test_content.gd`.

**Delivers:** both files exactly as §3 says (the 15 moves of §3.2 in the format of §3.1; the 64 entries of §3.3 in table order), and the Track B tests. The loader tests pass as soon as Track A's step 3 exists. The KO test passes once Track A is finished.

### Track C: the rig and the animations

Handled separately. The view needs only the animation names of §8.6.

### Track D: the game view

**Files:** `view/main.gd`, `view/main.tscn`, new `view/hud.gd`, `view/effects.gd`, `view/bot.gd`; `view/input_reader.gd`; `tests/view/test_bot.gd`.

**Delivers:**

| Part | What |
|---|---|
| `input_reader.gd` | §2.1 and §2.2: the merged devices, keyboard 2, Smash, Shift on both axes. `InputReader.read(player)` and `device_name(player)` keep their names |
| `main.gd`: start | Load `Tuning.from_file()` and `Moves.from_file()` once. Make `Sim.new(count, 12345, tuning.lives, tuning, moves)`. Keep the same `Tuning` object for every restart, so the panel stays bound |
| `main.gd`: keys | §2.5. F5: `tuning.load_file()`, a fresh `Moves.from_file()`, `panel.refresh()`, then restart. If either has errors: keep the old data and show the errors on screen until the next F5 |
| `main.gd`: loop | Each physics frame, unless paused: read inputs (CPU via `Bot.think` for its fighters), `sim.step()`, give `sim.events` to the effects, place the fighters |
| `main.gd`: animation | The table of §8.6 |
| `main.gd`: overlay (F1) | Hurtboxes from `hurtbox()` (blue when intangible). Hitboxes from `sim.hitboxes(i)` as red circles. The shield state. Per fighter: device, state, frame, %, move name, hitlag, stun, shield HP, launch speed |
| Shield bubble | A circle at the body's centre in the player's colour, radius `26 px × (shield_hp × 85 / shield_max + 15) / 100`, while `shielding()` |
| `hud.gd` | Per fighter, bottom of the screen, on its own CanvasLayer so it does not shake: the player's colour, "P1" or "CPU", the % as `75.0%` turning from white to red as it rises, the Lives as dots. A banner "PLAYER 2 WINS - press Enter" from `sim.winner()`, or "DRAW" |
| `effects.gd` | From events, drawn in code only: a spark burst at each `hit` (bigger with `kb`; a different shape for `meteor`), a ring at each `shield_hit`, a flash at `shield_break`, a burst in the player's colour at each `ko`. Screen shake: none under 60 kb, 2 px for 6 frames from 60, 5 px for 12 frames from 120, a 2-frame white flash from 150; a KO shakes 6 px for 18 frames. The view may use floats and `randf()` |
| `bot.gd` | §9 |
| Panel hook | Make a `TuningPanel`, call `bind(tuning)`, toggle it with F4, and on `value_changed` call `sim.apply_tuning()` |

### Track E: tweaking

**Files:** new `view/tuning_panel.gd`, new `docs/HOW_TO_TWEAK.md`.

**Delivers the panel:**

```gdscript
class_name TuningPanel
extends CanvasLayer
signal value_changed(key: StringName, value: int)
func bind(tuning: Tuning, path: String = Tuning.PATH) -> void   # reads labels, ranges and groups from the file; builds the rows
func refresh() -> void                                          # reads the file again and shows the tuning object's values
```

- Built in code, no scene file. A column on the right, about 300 px wide, that scrolls. Hidden at the start.
- One foldable section per `group`, in file order. One row per entry: the `label`, a slider (`min`, `max`, `step`), "−" and "+" buttons, the value, a reset button.
- Show the value in the owner's terms by `unit`: `subpx` also as px per frame (value / 256, two decimals); `x1000` and `hp` divided by 1000; `x100` divided by 100; the rest as they are.
- A change calls `tuning.set_value()` at once and emits `value_changed`. The game keeps running.
- Buttons at the top: **Save** (writes every `value` back to the file, keeping all other fields and the order), **Reset all** (every value to its `default`), **Reload** (same as `refresh()`).
- Every control has `focus_mode = FOCUS_NONE`: mouse only. Game keys must never move a slider.
- If the file is missing or broken: show the error text in the panel and no rows.

**Check list** (by hand): open with F4 during a match; halve Gravity and see floaty jumps at once; Reset; Save, close the game, open it, the value is kept; play with the panel open and no key moves a slider.

**Delivers `docs/HOW_TO_TWEAK.md`**, for a reader who does not program: how to start the game; the controls of §2 as one table; the debug keys; the two ways to tweak (the panel, and a text editor plus F5); what every tuning group does in a sentence; how to read one move in `short_sword.json` with a picture in words of `x`, `y`, `r`, and what `damage`, `angle`, `bkb`, `kbg` do ("bkb moves every launch, kbg moves launches at high %"); the rule that `len`, hitbox frames and `charge` must match `timings.json`; what the on-screen error means; and six recipes: KOs come too early or too late, the fight feels floaty or heavy, hits feel weak, shields are too strong, a move is too good, combos drop.

---

## 12. Risks, and the order to put it together

### 12.1 Risks

| Risk | What we do |
|---|---|
| The tuning swap changes movement by accident | It is Track A's first step, alone. The 34 old core tests run before anything else is added, and again after every new state |
| A float slips into `core/` | `test_core_uses_no_floats` |
| A new fighter variable is not saved, so rollback breaks later | The `_` rule of §3.4, and the round-trip test |
| `fighter.gd` grows past what one person can hold | Track A may split it. Each state keeps one function with all its exits |
| KOs at the ledge come early (75 % with no DI) | Explained in §3.2. The levers are `launch_rate` and the blast zones. The owner decides after playing |
| Shields are too strong with no grabs to beat them | `shield_drain` and `shield_damage` are on the panel. Grabs come next (M2) |
| Knockdown with no tech feels harsh | 20 frames down, a getup that is safe for 23. Both on the panel |
| Launch angles move in whole degrees, so DI has 21 steps, and only a launch along an axis bends the full 10° | Good enough to feel. Finer angles come with the M2 fixed-point work |
| A hidden variable carries state from one frame to the next, so rollback breaks in M3 | §4.6's rule for `_` variables, `test_a_fresh_sim_loaded_mid_fight_stays_in_step`, and the checklist of §13 |
| A replay or an online match runs with different tuning or moves on each side | Not a problem yet (no replays, no netcode). For M3: both peers compare a hash of the tuning and the moves before frame 0, and a replay file stores both |
| The air dodge frame counts are from memory | Marked invented, on the panel, on the research list |
| The owner breaks a JSON file | The error is shown on screen with the move and field; the game keeps the last good data |
| The owner's tweaks make tests fail | Core tests never read `content/`. Only the KO band test can fail, and it should: it is the alarm |
| Two players on one keyboard lose key presses (a hardware limit) | Said in `HOW_TO_TWEAK.md`: use gamepads for more than one human |
| The four tracks disagree on a name | §8 is the only interface. Nothing outside it may be used across tracks |
| Events fire twice when rollback re-runs frames | Not a problem yet. Written here for M3: the view must skip events of re-run frames |

### 12.2 Order

1. **Track A, step "contract":** `InputFrame.SMASH`, `Tuning` with the swap, `Moves`, `Fixed`, `Combat`, the new fields and state names, `Sim`'s new signature, `events`, `hitboxes()`, `winner()`, `apply_tuning()`. Behaviour may still be missing. Check: the 34 old core tests pass; `test_tuning.gd` and `test_combat_math.gd` pass.
2. **Track B** on top: both data files and `test_content.gd`. Check: every Track B test passes except the KO band.
3. **Track A, step "behaviour"**, in this order, tests green after each: attacks and charge; hits, launch, hitstun, DI; knockdown and getup; shield; dodges; KO reset and winner; the replay and save tests. Check: every Track A test, and now Track B's KO band.
4. **Track D** on top. Check: `test_bot.gd`; then by hand, a match against the CPU from start to "PLAYER 1 WINS" and a restart.
5. **Track E** last (it only needs `Tuning` from step 1, so it can be written any time). Check: its list in §11.
6. **Everything together:** the whole test suite; then the owner's list in §1.4.

Tracks B, D and E can all be written while Track A works, because they only use §8. They can only be **run** in the order above.

---

## 13. Determinism checklist (Track A ticks every line before handing over)

Rollback and replays (PLAN §8.3, M3) only work if the same state and the same inputs always give the same next state, on every machine. Each line below is a way this has broken in other games.

**Numbers**
- [ ] No `float` anywhere in `core/`: no decimal literal, no `sin`, `cos`, `sqrt`, `pow`, `lerp`, `randf`, no `Vector2`, `Vector3` or `Rect2` (the `i` forms are fine). `test_core_uses_no_floats` passes.
- [ ] Every division is `int / int`, written in the order §6 gives. No `>>` used as a division (today's two uses, the button buffer and `checksum()`, are bit work and stay). `posmod()` for every angle.
- [ ] `mini`, `maxi`, `clampi`, `absi`, `signi` only. Never the untyped `min`, `max`, `clamp`, `abs`, `sign`.
- [ ] Trig only through `Fixed.isin()` and `Fixed.icos()`. The table in `core/fixed.gd` is the 91 literals of §6.4, checked by `test_trig_table`.
- [ ] Products and squares are done in plain `int`, never inside a `Vector2i`, `Vector3i` or `Rect2i` (32 bits, silent wrap).
- [ ] The sim divides by two tunables only, `charge_max` and `weight + 100`. `Tuning` refuses 0 for both (§3.3, hard limits).
- [ ] The move loader enforces the limits of §8.3.
- [ ] Every formula of §6 gives the numbers of §6.8. The four examples, the trig table, the knockback columns and the KO % columns of §3.2 were recomputed in a separate integer model when this checklist was written: all agree (the "ledge" column is a hit 5 px in from the edge).

**State**
- [ ] Every `Fighter` variable is in `FIELDS` or starts with `_`. `test_every_public_fighter_variable_is_a_saved_field` passes.
- [ ] Every `_` variable is written in a step before it is read in that step. None carries anything to the next step.
- [ ] `Sim` has no variables beyond `frame`, `rng`, `stage`, `fighters`, `events`, `tuning`, `moves`. No `static var` in `core/`.
- [ ] Nothing in `core/` reads `events`. `load_state()` empties them.
- [ ] `step()` reads `Tuning` and `Moves` and never writes to them.
- [ ] `spawn()` resets all 11 new fields. `_enter()` sets `move = -1` for every state but ATTACK and AIR_ATTACK.
- [ ] A ledge grab, a landing (except in HITSTUN), a shield break and a push out of the platform each set `kb_speed = 0`.
- [ ] `dodged` is 1 or 2 during an air dodge, and nothing else says which kind it is.
- [ ] `test_rollback_on_every_frame` and `test_a_fresh_sim_loaded_mid_fight_stays_in_step` pass, and their script really fights (the hit, shield and KO counts are asserted).

**Order**
- [ ] `Fighter.step()` follows §4.6 line by line: frozen or not; then timers, regrowth, input, state logic, launch, physics, decay.
- [ ] `Sim.step()` follows §5: clear events, step fighters, ledges, find **all** hits, then apply them, KO check, `frame += 1`.
- [ ] Every loop over fighters runs by index, 0 first. No loop over a `Dictionary` decides anything. No `sort()` (Godot's is not stable).
- [ ] Finding hits changes nothing. Applying a hit reads the attacker's side from the record, never from the attacker (he may have been hit a moment before).
- [ ] Two hits on one target in one frame: both damages, the larger knockback's launch, the lower player on a tie.
- [ ] "Is the match decided" is worked out once per frame, before the first KO of that frame.
- [ ] `_use()` is called only where the action then certainly happens.

**Outside world**
- [ ] `core/` never touches `Input`, `Time`, `OS`, `Engine`, the scene tree, a `Node`, a signal, `await`, a file (except the two loaders, at load time), an animation or anything in `view/`.
- [ ] No `randi()` or `randf()`. Combat uses no randomness at all. If it ever needs some: `sim.rng` only.
- [ ] No Godot physics: no `move_and_slide`, no `Area2D`, no collision shapes.
- [ ] The bot and the tuning panel live in `view/`. They change the sim only through inputs, and through `Tuning` between steps.

**Nothing old changed**
- [ ] Before the first edit, run the suite and write down how many tests pass. The same tests pass, unedited, after the tuning swap alone, after every new state, and at the end.
- [ ] `Sim.new(n, seed, lives)` with no tuning and no moves never reads a file, and an Attack or Smash press does nothing in it.
- [ ] Each of the 23 swapped `Fighter` constants appears in `fighter.gd` only where it is declared (§3.4).
- [ ] With `kb_speed == 0`, the new landing test (`y - py >= 0`) and the new ledge test (`ldy <= 0`) decide exactly as today's code does.

**Left and right**
- [ ] `test_facing_left_mirrors_everything` passes to the sub-pixel. Division cuts toward zero everywhere, and `isin` and `icos` are exact mirrors.
- [ ] The only things that do not mirror are the tie-breaks by player number (§5, and today's ledge trump) and the one centre-line case in `_push_out_of_main_platform` that exists today.

---

## 14. Feel targets

The tests of §10 prove the rules are built right. These ten targets say whether the fight is **fun and readable in its first minute**. Each has a number, a way to check it, and what the reference model gives with the data of §3 (weight 100, default tuning, no DI unless said). If a target fails, change the data (§3.2, §3.3), not the rules.

How each is checked:
- **A** = automated. Track B adds it to `tests/core/test_content.gd`, next to the KO test. Like the KO test it reads `content/`, so it is also the alarm when the owner's tweaks break a target.
- **P** = playtest, by the owner, with the standing dummy (F6) and the overlay (F1). Ten tries each unless said.

| # | Target | Check | The model gives |
|---|---|---|---|
| 1 | **The jab combo is reliable.** J, J, J lands all three hits on a standing fighter from every distance at which the first jab touches, at 0, 60, 120 and 180 % | A: `test_jab_combo_connects_at_every_range` (distances 0 to 36 px in steps of 4). P: 10 of 10 | All three hit from 0 to 36 px at every %. Holding the stick away or toward (DI) escapes only at the last 3 px of reach or when the two fighters stand inside each other |
| 2 | **Jump + Attack hits.** A rising short-hop `nair`, `fair` and `bair` (Jump and Attack pressed on the same frame) hit a fighter standing in front (behind for `bair`) on at least 2 of their active frames | A: `test_short_hop_aerials_hit_a_standing_fighter` (`nair` at 0 and 20 px, `fair` at 10, 25 and 40 px, `bair` at 10, 25 and 40 px behind). P: 9 of 10 | `nair` within 22 px either side, `fair` 0 to 41 px, `bair` 7 to 41 px behind |
| 3 | **The keyboard gives the move you meant.** On a keyboard the owner gets the right move 9 times in 10 for each of: the jab combo; Shift + direction + J (side tilt); direction and J together (smash); U (smash); hold W, then J (up tilt); Space and J together (short-hop aerial); L then a direction (roll) | P, reading the move name on the overlay | By the rules of §2.3: the direction may lead J by 5 frames (3 up or down) or follow it by 3. If the smash row fails, widen `chord_frames`; if tilts turn into smashes, set the smash windows to 0 (§3.3) |
| 4 | **No hit is punishable on hit.** After any ground attack hits a fresh fighter (0 %) at the closest distance that hitbox reaches, the fighter who was hit cannot land an attack before the attacker is free again. Counted as: from where he is on his first free frame, the victim dashes in at once (4 px a frame) and jabs (5th frame, 36 px reach), or uses his fastest aerial (6th frame) if he is in the air. That is a stand-in for his real fastest answers (a dash into a short-hop `fair`, or the dash attack once the smash window has passed), which are no quicker | A: `test_no_ground_attack_is_punishable_on_hit` | Worst cases: `fsmash` sweetspot free 10 frames late, 56 px apart (needs 11). `fsmash` sourspot 7 late, 56 px (needs 10). `dsmash` front 8 late, 64 px (needs 13). `usmash` sweetspot and the late hit of `dash_attack` 5 late, target in the air beside the attacker (needs 6). Everything else is 4 late or better. Nothing is punishable at any % from 0 to 150 |
| 5 | **Low % has combos.** At 0 to 60 % `dtilt` and `utilt` leave the attacker free at least 6 frames before the target, and by then the hit has carried the target less than 20 px sideways (so a tilt landed from close up leaves him in reach). `dtilt` → jab, `dtilt` → `utilt` and `utilt` → `utilt` work at 0 to 30 %; `utilt` → jump → `uair` works at 30 to 80 % | A: `test_tilts_start_combos` (the frame advantage, and how far the hit has carried the target when the attacker is free, at 0, 30 and 60 %). P: 8 of 10 for each of the four combos | `dtilt` +8, +12, +16 frames at 0, 30, 60 % (target 12 to 18 px further, 16 to 32 px up). `utilt` +6, +11, +16 (target straight above, 20 to 45 px up). |
| 6 | **KOs come around 100 to 130 %.** With no DI, from centre stage: `fsmash` 125 to 140, `usmash` 115 to 130, `dsmash` and `bair` 135 to 155. Nothing but a charged smash or a spike KOs under 60 % anywhere. Over 10 matches the middle KO is between 90 and 130 %, at least 4 different moves take a Life, and a 3-Life match of two lasts 2 to 4 minutes | A: the KO test of §10, and the same test for `usmash`, `dsmash` and `bair`. P: note the % and the move of every KO for 10 matches | Centre / 5 px from the ledge: `fsmash` 133 / 75, `usmash` 124 / 124, `dsmash` 150 / 69 and 144 / 66, `bair` 141 / 79. With the best DI about 17 higher. Full-charge `fsmash` 88 / 45. Spike off stage from about 40 |
| 7 | **A missed or blocked smash is punished.** Every smash leaves at least 20 frames between its last hitbox frame and `iasa`. On a shield, a defender who lets go of his shield is free at least 5 frames before the attacker (what a jab needs) for every uncharged smash, `dash_attack` and `jab3`. Tilts, and aerials that hit just before landing, are safe on shield | A: `test_a_missed_smash_can_be_punished` (§10) and `test_a_blocked_smash_can_be_punished` (from the data, for each hitbox of each smash, of `dash_attack` and of `jab3`: `iasa` − its first frame − its shieldstun − 12 ≥ 5. The 12 is the frame after shieldstun plus the 11 frames of the drop) | Missed: `fsmash` 27, `usmash` 25, `dsmash` 23 frames. Blocked: `fsmash` 8, `usmash` 8, `dsmash` 13 (front) and 5 (back), `dash_attack` 5, `jab3` 5. A full-charge `fsmash` leaves 4: more damage is more shieldstun, as in Ultimate, and a jump into an aerial still punishes it. Tilts leave the attacker free 3 to 5 frames **before** a defender who drops his shield; `nair`, `fair`, `bair` and `uair` that hit on their last frame in the air, 5 to 8 |
| 8 | **Shields are honest without grabs.** A fighter who only holds his shield against steady attacks loses it in under 3 seconds, and the break is long enough for a full-charge `fsmash`. Shielding everything is never the best plan | P: CPU on SHIELD (F6); attack it with `ftilt` only, then jab combos only, then landing `fair` only, and time the break. A: `test_a_held_shield_breaks_under_pressure` (9.0 % on the shield every 32 frames breaks it within 150 frames) | Break after 120 frames of `ftilt`s, 150 of jab combos, 135 of landing `fair`s; 334 frames (5.6 s) untouched. Dizzy 400 − % frames, at least 60; a full charge needs 75 |
| 9 | **Getting hit is not the end.** A fighter with his air jump gets back to the stage or the ledge from anywhere inside the side blast zones that is no lower than 40 px under the ledge. After a launch steeper than 50° he can always act (jump, aerial, air dodge) before he comes back down to the floor. A knocked-down fighter cannot be hit from the frame he starts to get up until he can act | A: `test_the_bot_comes_back_from_off_stage` (§10), run from two more starts: 5 px inside the side blast zone at ledge height, and 100 px out and 40 px under the ledge. A: `test_getup_gives_no_free_hit` (the shipped `getup_invuln` is at least `getup_frames`). P: the owner, launched by the CPU's `fsmash` at 60 to 100 %, gets back 8 times in 10 | Back from 149 px out at ledge height and from 140 px out at 80 px under it (a rough model of drift and the air jump, not the real sim: trust the test). A launch moves for 0.6 frames per point of knockback and hitstun is 0.4, so the last third of a steep flight is free: every launch steeper than 50° that tumbles leaves at least 10 free frames before the floor (17 after `dash_attack` at 60 %, 16 after `dtilt` at 90 %). A platform in the way can still catch a tumbling fighter before he is free: that is a knockdown, as in Ultimate when the tech is missed. Flat launches land first and knock down, each in its own band: `fsmash` at 46 to 58 %, `ftilt` at 68 to 88 %, `fair` at 69 to 85 %, `dsmash` from 38 % up. That is their reward |
| 10 | **Hits are heavy and readable.** Both fighters freeze 7 frames on a jab, 11 on `ftilt`, 15 on `fsmash`, 16 on a full charge. In a blind test with `hitlag_scale` at 100 and then at 0, the tester prefers 100 and says why. In 9 of 10 KOs the player who lost the Life can name the move that did it. No fighter is ever both alive and invisible (the off-screen arrows) | A: `test_hitlag_matches_ultimate` (§10). P: the blind A/B; "what hit you?" after each KO for 10 matches | 7, 11, 15, 16 |

What to do when a target fails, in order (COMBAT §9): compare with Ultimate first; then one number at a time on the panel: movement, `hitlag_scale` and the shake, landing lags, `launch_rate` against the blast zones, the shield numbers. Write the playtest up in `docs/playtests/`, as COMBAT §7 asks.
