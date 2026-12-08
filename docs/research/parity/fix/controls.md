# Fix: controls (MVP §2.1, §2.2, §2.3, §2.5, §4.5; the input rows of §4.4; `InputFrame`; the input tuning; the input tests)

Proposer: controls. Written 2026-12-08 for the editor who applies every part's file to `docs/MVP.md`.

**Sources.** 01 = `docs/research/parity/01_controls_input.md`, 03 = `03_shield_dodges.md`, 06 = `06_ledge.md`, 07 = `07_movement_specials.md`, ME = `melee_engine.md`. Inside them: W = SmashWiki, P = Ultimate's own parameter table, R = vanilla code rebuilt in mods, C = mod changelogs. **Confidence** as in 01: SURE, LIKELY, UNSURE. **unverified** = an Ultimate value or rule nobody has found; we use a starting value and say so. **ours** = a project rule, not an Ultimate one (device mapping, debug keys).

**What changes, in one paragraph.** The gamepad gets Ultimate's layout and its right stick. The keyboard's Smash key becomes the keyboard's right stick, and Shift becomes a modifier at 86. Stick jump (tap jump) arrives, on for gamepads and off for keyboards. Two jump buttons give a short hop. Every stick action gets Ultimate's own threshold and window, and a used flick is spent. The chord rule goes. The buffer becomes Ultimate's hold buffer, and button ages grow during hitlag. The dash and the run get Ultimate's attack rules. Holding Attack continues the jab. A full charge can be held 120 frames more. No existing test changes.

---

## A. The subsections I own

Each block below replaces the old subsection whole.

### A.1 §2.1 Who plays whom (new text)

```markdown
### 2.1 Who plays whom

| Player | Driven by |
|---|---|
| 1 | Keyboard 1 and the first gamepad, both at once (either works) |
| 2 | Keyboard 2 and the second gamepad, both at once. Or the CPU (F6) |
| 3, 4 | Third and fourth gamepad. Without a gamepad the CPU plays them |

This replaces today's rule in `view/input_reader.gd` ("pads first, then the keyboard"). Reason: the owner is always player 1, whatever he holds. When both devices give input, buttons are OR-ed and the left stick with the larger push wins. The right stick works the same way: the gamepad's right stick if it is pushed, otherwise the keyboard's Smash key. `TAP_JUMP` is set when the device whose left stick won has stick jump on (a tie goes to the gamepad). `JUMP_BOTH` is set when one gamepad holds both of its jump buttons.

A match has 2 fighters by default. F7 changes it to 3 or 4.
```

### A.2 §2.2 Keys and buttons (new text)

```markdown
### 2.2 Keys and buttons

The gamepad follows Ultimate's default Pro Controller layout, by button position (SURE). Godot names face buttons by position: `JOY_BUTTON_B` is the right one (Switch A, Xbox B), `JOY_BUTTON_A` the bottom one (Switch B, Xbox A), `JOY_BUTTON_X` the left one, `JOY_BUTTON_Y` the top one. So a Switch Pro Controller gives exactly Ultimate's layout, and an Xbox pad gives the same positions.

| Action | Keyboard 1 | Keyboard 2 | Gamepad |
|---|---|---|---|
| Move | A, D | Left, Right | Left stick |
| Up, down (aim, crouch, fast fall, drop through) | W, S | Up, Down | Left stick |
| Modifier: the stick at 86 of 127 on both axes (walk, tilts, crouch without dropping) | Shift | Ctrl | Push the stick part-way |
| Jump | Space | Numpad 0 | The top and left face buttons (`JOY_BUTTON_Y`, `JOY_BUTTON_X`). Both together = a short hop. Up on the left stick too (stick jump) |
| Attack | J | Numpad 1 | The right face button (`JOY_BUTTON_B`) |
| Smash (the right stick) | U, aimed with W A S D | Numpad 4, aimed with the arrows | Right stick |
| Shield | L | Numpad 3 | The triggers, past half (`JOY_AXIS_TRIGGER_LEFT`, `JOY_AXIS_TRIGGER_RIGHT`) |
| Special (does nothing yet) | K | Numpad 2 | The bottom face button (`JOY_BUTTON_A`) |
| Grab (does nothing yet) | I | Numpad 5 | The bumpers (`JOY_BUTTON_LEFT_SHOULDER`, `JOY_BUTTON_RIGHT_SHOULDER`) |
| Taunt (does nothing yet) | T | none | D-pad, any direction |
| Stick jump | Off | Off | On. F9 turns it off or on for every gamepad |

Notes for Track D:
- **Modifier.** Shift (Ctrl on keyboard 2) sets **both** axes to 86 instead of 127. Today Shift gives 90, and only on x. 86 is past Ultimate's crouch and fast fall (84) and under its platform drop (87), roll, spot dodge and stick jump (89), up and down smash (91), run (95) and dash (108) (§2.3). So Shift + S crouches without dropping, and Shift + a direction + J is always a tilt.
- **The Smash key is the keyboard's right stick.** While U is held, `SMASH` is on and its direction comes from the move keys: W up, S down, otherwise A left, D right, otherwise none. W and S then only aim: while U is held the left stick's y reads 0, so U + S on a thin platform is a down smash, not a drop. A and D still move the fighter as well. Keyboard 2 does the same with Numpad 4 and the arrows.
- **The right stick** counts as pushed past 64 (0.5; Ultimate's own value is unverified). Its direction is its larger axis; a tie is up or down. `SMASH` is on while it is pushed.
- **Stick jump.** Set `TAP_JUMP` on every frame for a player whose left stick came from a gamepad with stick jump on. Gamepads start on (Ultimate's own default is unverified; remembered as on). Keyboards are off (per-player layouts, wave 2, may change that). `main.gd` keeps the gamepad flag, F9 flips it, and it is passed to `InputReader.read(player, pad_stick_jump)`.
- **Two jump buttons.** Set `JUMP_BOTH` while both jump buttons of one gamepad are held.
- Keyboard 2 needs a number pad. A laptop without one uses a gamepad or the CPU for player 2.
```

### A.3 §2.3 How each move is entered (new text)

```markdown
### 2.3 How each move is entered

The sim decides the move on the frame an Attack or Smash press is used (§4.5). "Stick" means the left stick after the dead zone (24). Stick values are out of 127, y is positive downward, and "past N" means N or more. `x_age` and `y_age` are the frames since that axis left neutral (1 on the first pushed frame; they exist today).

**How the stick is read.** Each action has Ultimate's own threshold. An action that needs a flick also has a window: the stick must be past the threshold while that axis's age is at most the window. Each number is Ultimate's value (out of 1) × 127, rounded. This is the one table for every part: §2.4 and the movement code take their rows from here.

| Action | Stick | Within (frames) | Ultimate's name | Conf. |
|---|---|---|---|---|
| Walk | sideways past 23 (0.18) | | `walk_stick_x` | LIKELY |
| Dash | sideways past 108 (0.85) | 2 | `dash_stick_x`, `dash_flick_x` | LIKELY |
| Keep running | sideways past 95 (0.75) | | `run_stick_x` | LIKELY |
| Turn while standing | back past 25 (0.2) | | `turn_stick_x` | LIKELY |
| Turn a run around | back past 76 (0.6) | | `turn_run_stick_x` | LIKELY |
| Crouch | down past 84 (0.66) | | `squat_stick_y` | SURE |
| Stick jump (only with `TAP_JUMP`) | up past 89 (0.7) | 3 | `jump_stick_y`, `jump_flick_y` | SURE |
| A stick jump stays a full hop | up past 95 (0.75) at take-off | | `jump_neutral_y` | LIKELY |
| Fast fall (falling, the stick moving down) | down past 84 (0.66) | 4 | `dive_cont_value`, `dive_flick_frame_value` | SURE |
| Fast fall just after a ledge drop | down past 108 (0.85) | 2 | `cliff_dive_cont_value`, `cliff_dive_flick_frame_value` | LIKELY |
| Drop through a thin platform | down past 87 (0.6875) | 6 | `pass_stick_y`, `pass_flick_y` | SURE |
| Ledge grab refused | down past 84 (0.66) | | `cliff_catch_cancel_stick_y` | SURE |
| Roll | sideways past 89 (0.7) | 4 | `escape_fb_stick_x`, `escape_fb_flick_x` | SURE |
| Spot dodge | down past 89 (0.7) | 4 | `escape_stick_y`, `escape_flick_y` | SURE |
| Air dodge with a direction | past 84 (0.66), any angle | | `escape_air_slide_stick` | LIKELY |
| Tilts (side, up, down) | past 32 (0.25) | | `attack_s3_stick_x`, `attack_hi3_stick_y`, `attack_lw3_stick_y` | SURE |
| Up and down smash | up or down past 91 (0.72) | `smash_window_updown` (4) | `attack_hi4_stick_y`, `attack_hi4_flick_y`, and the same for `lw4` | SURE |
| Forward smash | sideways past `fsmash_stick` (102) | `smash_window_side` (6) | `dash_s4_frame` (the window) | window SURE, threshold unverified |
| Neutral air | inside 51 (0.4) on both axes | | `attack_air_neutral_x`, `attack_air_neutral_y` | LIKELY |

- **A flick is spent when it is used.** When a rule with a window fires, set that axis's age to `AGE_CAP` (`x_age` for sideways, `y_age` for up and down). It stays spent until the axis goes back to neutral or crosses to the other side (`_stick_age()` already does this). So one flick never gives two actions: a drop through a platform is not also a fast fall. This is Ultimate's `reset_flick_x` and `reset_flick_y` (LIKELY). It replaces today's "first frame at HARD" test. `HARD` and `FLICK` are no longer used by any rule.
- The window counts the frame the axis left neutral as 1. So "within 6" means the action may come on that frame or up to 5 frames later. (Ultimate's own compare, < or ≤, is unverified.)
- **Diagonals:** up or down wins when it is at least as far as sideways (|y| ≥ |x|). Ultimate's split is unverified.

**The right stick** (Ultimate's default mode: smash attacks). On a gamepad the right stick, and on a keyboard the Smash key, hold the `SMASH` bit on while pushed and give a direction: up, down, left, right, or none (the Smash key alone). A **Smash press** is the frame `SMASH` comes on. It:
- is never used on its own frame: a right-stick smash comes out 1 frame later than flick + Attack (SURE);
- gives the smash of its direction on the ground and the aerial of its direction in the air. The aerial does not turn the fighter and does not change his drift (SURE);
- charges while `SMASH` stays held, as Attack does (SURE);
- keeps its direction in `smash_dir` (§7): set on the frame of the press, and again on every later frame `SMASH` is still held with a direction. So a tap let go before it is used keeps its direction, and the keyboard's Smash key may get its direction a frame after the key;
- "No direction" means forward.

**On the ground** (IDLE, WALK, CROUCH, RUN_TURN, and the step a landing ends). First rule that fits wins:

| # | Input | Move |
|---|---|---|
| 1 | Smash press, up or down | `usmash` / `dsmash` |
| 2 | Smash press, left or right | `fsmash`, facing that side |
| 3 | Smash press, no direction | `fsmash`, forward |
| 4 | Attack press, stick up or down past 91, `y_age` ≤ `smash_window_updown` | `usmash` / `dsmash` |
| 5 | Attack press, stick sideways past `fsmash_stick`, `x_age` ≤ `smash_window_side` | `fsmash`, facing the stick |
| 6 | Attack press, stick up or down past 32 | `utilt` / `dtilt` |
| 7 | Attack press, stick sideways past 32 | `ftilt`, facing the stick |
| 8 | Attack press, anything else | `jab1` |

Rules 4 and 6 need |y| ≥ |x|. Rules 4 and 5 spend their axis.

**In DASH** (Ultimate's initial dash, 07 N1). First rule that fits wins:

| # | Input | Move |
|---|---|---|
| 1 | Smash press up, or Attack with the stick up past 91 and `y_age` ≤ `smash_window_updown` | `usmash`, on any dash frame |
| 2 | Smash press down, or Attack with the stick down past 91 and `y_age` ≤ `smash_window_updown` | Nothing yet: the press waits (§4.5). No down smash in the initial dash (LIKELY) |
| 3 | `state_frame` 0 to 5: Attack, or a Smash press left, right or with no direction | `fsmash`, facing the dash (a Smash press: facing its side). The dash stops (`vx = 0`) |
| 4 | `state_frame` 6 on: Attack with the stick toward the dash past 23, or a Smash press toward the dash or with no direction | `dash_attack`, facing the dash |
| 5 | `state_frame` 12 on: the ground table | |
| 6 | Anything else (a tilt, Attack with the stick at rest after frame 5) | Nothing yet: the press waits |

Ultimate: forward smash only in the dash's first 6 frames (`dash_s4_frame` 6; SURE that it exists, LIKELY for the exact gate); no tilts in the initial dash (SURE); every ground attack from its 13th frame (`dash_enable_attack_frame` 13, LIKELY); no dash attack once the stick drops under the walk threshold (LIKELY). With `dash_frames` 10 the dash ends first, so rule 5 only matters if the dash is tuned longer.

**In RUN** (07 N2). First rule that fits wins:

| # | Input | Move |
|---|---|---|
| 1 | Smash press up, or Attack with the stick up past 91 and `y_age` ≤ `smash_window_updown` | `usmash` |
| 2 | Attack (anything else), or a Smash press toward the run or with no direction | `dash_attack` |
| 3 | Smash press down, or away from the run | `dsmash`, or `fsmash` facing back |

The jab and the tilts come out of a run by letting go of the stick: the run slides into IDLE (today's code), and the ground table works there. Ultimate: any ground attack can come out of a run (SURE); it gets them through its skid (07 N2, N3, LIKELY). Rule 3's route is unverified.

**Jab combo:** during `jab1`, from move frame `next_from` (8), a waiting Attack or Smash press (§4.5), or Attack held, starts `jab2`. During `jab2` the same starts `jab3`. So J, J, J and holding J both give the whole combo (Ultimate: a press in the window or holding attack, SURE; a smash press also continues a jab, LIKELY). Starting the next jab uses up the waiting press. After `jab3`, a held Attack starts nothing: its press was used.

**Charge:** hold Attack, or keep `SMASH` held. A smash waits on its charge frame while either is held, for at most `charge_max` + `charge_hold` frames (60 + 120). Full charge (×1.4 damage) comes at `charge_max`; the frames after it add nothing. Then the smash goes off by itself. (Ultimate: full at 60, then 2 s more for no gain, SURE; the release at the end, LIKELY.)

**In the air** (AIR, and TUMBLE once hitstun is over). First rule that fits wins:

| Input | Move |
|---|---|
| Smash press up / down | `uair` / `dair` |
| Smash press toward the facing, or no direction | `fair` |
| Smash press away from the facing | `bair` |
| Attack, stick inside 51 on both axes | `nair` |
| Attack, stick up or down (|y| ≥ |x|) | `uair` / `dair` |
| Attack, stick toward the facing | `fair` |
| Attack, stick away from the facing | `bair` |

A Smash press never turns the fighter and never changes the drift or the fast fall: those read only the left stick, as today.

**Jumps.**
- A Jump press starts JUMPSQUAT (3 frames), as today.
- **Stick jump.** With `TAP_JUMP` set in the input, the stick up past 89 with `y_age` ≤ 3 is a jump too: JUMPSQUAT on the ground, the double jump in the air. It spends the flick. It sits in the order where a Jump press does (§4.4), so up + Attack on one frame is still an up smash. It is not buffered: its 3-frame window is all the slack it has (unverified).
- **Take-off** (the step `state_frame` reaches `jumpsquat_frames`): a full hop if `JUMP_BOTH` is not held and either Jump is held or (`TAP_JUMP` is set and the stick is up past 95); otherwise a short hop. In code: `_take_off(not held(JUMP_BOTH) and (held(JUMP) or (held(TAP_JUMP) and _sy <= -95)))`. So letting go during jumpsquat gives a short hop (SURE), and both jump buttons give a short hop (Ultimate 2.0.0, SURE; its window `jump_mini_button_frame` 2 is unverified, so we look at the take-off step only).

**Short-hop aerial:** press Jump and Attack together (Ultimate's "short hop attack", SURE). Exactly: when a Jump press and an Attack press (or a usable Smash press) both wait on a free ground frame, use the Jump and start JUMPSQUAT; the attack press stays (§4.4, order 1). On the take-off step, look at the buffer **before** `_take_off()`. If an Attack press or a usable Smash press waits, call `_take_off(false)` (always a short hop, even with Jump held: SURE), use the press, and enter AIR_ATTACK with `state_frame` 0 on that same step. The aerial is chosen by the **left** stick (the Attack rows of the air table), also for a Smash press: in Ultimate a right-stick aerial pressed in jumpsquat takes the left stick's direction (SURE). An Attack pressed during jumpsquat does the same. Without moves (`moves` is null) this check is skipped, so today's jumps do not change.

**Several buttons on one frame** (Ultimate, SURE): Jump + Attack = short-hop aerial. Both jump buttons = short hop. Shield + Attack = grab (wave 2; in wave 1 the order of §4.4 gives the attack). Attack + Special = a smash only with Ultimate's A+B option (wave 2).

**So, on a keyboard:**

| Want | Do |
|---|---|
| Jab combo | J, J, J. Or hold J |
| Side tilt | Hold Shift, hold A or D, press J |
| Up or down tilt | Hold W or S for 4 frames or more, then J. Or Shift + W or S + J |
| Smash | U with a direction (U alone = forward smash). Or a direction, then J within 5 frames (3 for up or down). Hold to charge |
| Dash attack | Run (hold A or D), press J |
| Aerials | Jump, then J alone or with a direction. Or U with a direction: it does not turn you or change your drift |
| Short-hop aerial (the main way in) | Space and J together, with a direction if you want one |
| Fast fall | Tap S while falling |
| Shield | Hold L |
| Roll | Hold L, tap A or D |
| Spot dodge | Hold L, tap S |
| Air dodge | L in the air, with a direction to move |

**On a gamepad:** Ultimate's layout (§2.2). Tilt the left stick part-way + Attack = tilt. Flick it + Attack = smash. The right stick = smash on the ground, aerial in the air; hold it to charge. Up on the left stick jumps (stick jump; F9 turns it off for every gamepad).

**What a keyboard player should know** (Track E writes this into `HOW_TO_TWEAK.md`):
- A key is all or nothing, so A or D alone always starts a dash. That gives three things without Shift: **J alone = jab, a direction then J = smash, J while running = dash attack.** The side tilt is the only move that needs Shift.
- The direction must come first: it may lead J by up to 5 frames (3 for up or down). J and then a direction is a jab, as in Ultimate. U is the sure smash: it takes its direction up to a frame after U.
- On a thin platform a tap of S drops you through it (Ultimate). For a down tilt up there, hold Shift first: Shift + S is a crouch, not a drop. For a down smash up there, press U + S.
- If smashes come out when a tilt was meant, set `smash_window_side` to 5 and `smash_window_updown` to 3 (Ultimate's "low" stick sensitivity) on the tuning panel (F4, group Input). Or use Shift.
```

### A.4 §2.5 Debug keys (new text)

```markdown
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
| F9 | Stick jump on or off for every gamepad (starts on, §2.2). The HUD shows "Stick jump on" or "Stick jump off" for 2 seconds | Free |
| Enter | Restart, when someone has won | Free |
| F11 | Fullscreen (exists today) | Already F11 |

Keys used by the game today: W A S D, Space, J K L I T, Shift, F1, F11. None of the new keys clash.

**Key hint** (Track D, drawn with the HUD, no key of its own). Two lines of small text at the top of the screen, shown for the first 10 seconds after the game starts and whenever the game is paused (F2):

    Move A D   Jump Space   Attack J   Smash U + direction   Shield L   Tilt: hold Shift   Fast fall: tap S
    F1 boxes   F2 pause   . step   F4 tuning   F5 reload   F6 CPU   F7 players   F9 pad stick jump   Enter restart

**Off-screen arrows** (Track D, with the HUD). The blast zones are 60 to 70 px beyond the 480 × 270 screen, so a launched fighter is often off screen and still alive. While a fighter who is not OUT is outside the screen, draw a small triangle in his colour at the nearest point of the screen edge, pointing at him. Without it a player cannot steer his way back.
```

(The key hint goes back in a fenced block when pasted; it is indented here only because this file nests it.)

### A.5 §4.4 Who can do what (new text: the input rows and the order)

The SHIELD, DASH-roll and RUN_TURN-shield cells are inputs, so they are written here. If the defence part's file says otherwise for them, take the defence part's.

```markdown
### 4.4 Who can do what

| State | Attack (Attack or Smash) | Shield | Dodge | Jump |
|---|---|---|---|---|
| IDLE, WALK, CROUCH | yes (§2.3, ground table) | yes | roll, spot dodge (§2.4) | yes |
| RUN_TURN | yes (ground table) | no: Shield is ignored (Ultimate) | no | yes |
| RUN | §2.3, RUN table | yes | from the shield | yes |
| DASH | §2.3, DASH table | no | forward roll: Shield in `state_frame` 0 to 4 | yes |
| JUMPSQUAT | a press waits and becomes a short-hop aerial at take-off (§2.3) | no | no | |
| AIR, TUMBLE after hitstun | aerials (§2.3, air table) | | air dodge, once | if a jump is left (the stick jump too) |
| ATTACK, AIR_ATTACK | the next jab (§2.3); anything from `iasa` | from `iasa` | from `iasa` | from `iasa` |
| SHIELD | no (the shield grab and the up smash out of shield are wave 2, §2.4) | | roll, spot dodge | yes |
| LEDGE_HANG | no (ledge attack is wave 2) | roll (exists) | | yes (exists) |
| Everything else | no | no | no | no |

Order when several inputs are ready on the same frame. First that fits wins:
- **Standing** (IDLE, WALK, CROUCH, RUN_TURN, the step a landing ends, ATTACK from `iasa`): 1. A Jump press and an Attack press (or a usable Smash press) both waiting: short-hop aerial (§2.3). 2. Dodge (§2.4). 3. Attack: a usable Smash press, then an Attack press. 4. Jump: a Jump press, then the stick jump. 5. Shield. 6. Platform drop, then movement. This is Ultimate's standing check with its item, grab and special slots left out until wave 2 (01 §1.8, LIKELY).
- **DASH** (07 N1, LIKELY): jump and attack together; the forward roll; the DASH table; dash back and a new dash (movement); jump; run.
- **RUN** (07 N2, LIKELY): jump and attack together; shield; the RUN table; jump; the run turnaround; with the stick let go, the slide into IDLE.
- **In the air** (AIR, AIR_ATTACK from `iasa`, TUMBLE after hitstun): 1. Air dodge. 2. Aerial: a usable Smash press, then an Attack press. 3. Jump: a Jump press, then the stick jump. 4. Fast fall and drift. This is Smash 4's buffer order (special, shield, attack, jump, stick), which Ultimate largely keeps (01 §1.4, LIKELY). Ultimate's own air order is unverified.

Jump is no longer first. Both of Ultimate's orders put an attack ahead of a lone jump.

"Any action" at `iasa` means: a waiting Jump, Attack or Smash press (a held one counts, §4.5), the stick jump, Shield held, or the stick out of its dead zone. With none of those the move plays to `len`.
```

### A.6 §4.5 The buffer (new text)

```markdown
### 4.5 The buffer

- A **press** waits `buffer` frames (9: Ultimate's `precede` 7 + `precede_extension` 2, SURE). Each button keeps its age in 4 bits of `buffer`, as today: 0 on the frame of the press, one more each frame after, `NO_PRESS` (15) = nothing waiting. A press counts while its age is below `buffer`.
- **Hold buffer** (Ultimate, SURE; PLAN §3 asks for it). A press waits as long as its button stays held. Each step, after the ages grow: for each button that is held and whose press still counts (age below `buffer`), `age = mini(age, maxi(buffer - HOLD_LIFE, 0))`, with `HOLD_LIFE := 2`. So a held press never runs out, and once the button is let go it lasts about one frame more (vanilla keeps a held command's lifetime at 2, LIKELY; what happens after the release is unverified). No cap: the 24-frame cap of one mod is not vanilla.
- **A used press is never pressed again by holding.** `_use()` sets the age to `NO_PRESS`, and the hold rule leaves it there. So holding Jump through a full hop gives no double jump, as today, and holding Attack after `jab3` starts nothing.
- **Every action started by a button uses up that button's waiting press**, also when the action itself reads the held button: the ground shield (§2.4) and a jab continued by holding Attack. Otherwise a shield held on the ground would air-dodge the moment you jump out of it. (In Ultimate a status that starts from a command uses that command, LIKELY.)
- 7 buttons are buffered: the 6 of today and `SMASH` (bits 0 to 6). `JUMP_BOTH` and `TAP_JUMP` are not. `BUFFER_EMPTY` becomes `0xFFFFFFF` and the loop runs 7 times.
- **A Smash press cannot be used on its own frame:** `_use(SMASH)` fails while `InputFrame.pressed(input, prev_input, SMASH)` is true. So it counts from 1 to `buffer` − 1 frames after the press (the right stick is 1 frame slower, §2.3).
- `_waiting(button)` makes the same test as `_use()` without using the press. The short-hop rules use it.
- Presses made in any state wait. A tapped press in the last 9 frames of an attack, a landing, hitstun, a roll or a getup comes out on the first free frame. A held one comes out however early it was pressed: a smash held through a fall starts charging on landing (Ultimate's own example).
- **During hitlag the ages grow as on any other step** (Ultimate: taps keep aging in hitlag, LIKELY). A held button keeps its press, as always. The stick ages `x_age` and `y_age` run as normal in a freeze.
- Call `_use()` only at the point where the action is then certain to happen. `_use()` eats the press even if the code afterwards decides not to act.
- Used through the buffer: Jump, Attack, Smash, and Shield (the air dodge, the ledge roll, and the ground shield, which uses the press as it comes up). The stick jump is not buffered (§2.3). The smash charge and the jab continued by holding read held buttons.
```

---

## B. Additions to shared parts (mergeable)

### B.1 §1 Scope

**§1.1**, replace the third bullet with:
- `Smash attacks by Ultimate's flick rule and Ultimate's right stick. On a keyboard the Smash key works as the right stick (§2.3).`

**§1.2**, remove "right-stick smash" from the row "Move editor, replay files, training speeds, per-player control layouts, right-stick smash". Add these rows (one each):

| Left out | |
|---|---|
| Grab button and the grab inputs: Grab = Shield + Attack together, Attack in the shield = shield grab, a grab press also continues a jab, the run-turnaround grab = a 1-frame attack | wave 2, docs/PARITY.md |
| Special inputs: neutral, side, up and down special; up special out of the dash, the shield and the jumpsquat; smash-input side specials (7, 8 or 9 frames by stick sensitivity) | wave 2, docs/PARITY.md |
| Up smash out of jumpsquat (Attack with the stick up, no flick needed) | wave 2, docs/PARITY.md |
| Up smash out of shield (up flick + Attack, or the right stick up), unless the defence part keeps it in wave 1 | wave 2, docs/PARITY.md |
| Three taunts by D-pad direction (up, side, down) | wave 2, docs/PARITY.md |
| The A+B smash option | wave 2, docs/PARITY.md |
| Right stick in tilt mode or special mode, and its 10-frame lockout | wave 2, docs/PARITY.md |
| Per-player control layouts: remapping, stick jump per player, stick sensitivity per player, saved per profile (PLAN §3.6, §8.5) | wave 2, docs/PARITY.md |
| Angled side tilt and side smash (stick past ±36, 0.28) | wave 2, docs/PARITY.md |
| A short-hop aerial with Attack a frame before Jump (`attack_jump_mini_attack_enable_frame` 1, `jump_mini_attack_enable_frame` 2; meaning unverified) | wave 2, docs/PARITY.md |
| Shield lock and shield tilt (Special or a second shield held; a slow push tilts) | wave 2, docs/PARITY.md |
| Parry's longer buffer (`just_shield_precede_extension` 20, UNSURE) | wave 2, docs/PARITY.md |
| Ledge attack by Attack or Special; ledge jump by a tap up even with stick jump off | wave 2, docs/PARITY.md (unless the movement-ledge part takes it) |

**§1.3**, replace the row "A new input bit, `SMASH`" with these rows:

| Decision | Why |
|---|---|
| Input bits `SMASH` (right stick or Smash key), `JUMP_BOTH`, `TAP_JUMP` and a 3-bit right-stick direction (§8.7) | Ultimate's right stick, its two-jump-button short hop and its per-device stick jump. A keyboard maps onto them (§2.2) |
| The stick uses Ultimate's threshold and window per action, and a used flick is spent (COMBAT §4 and today's code: one flick, HARD 100 within 3, first frame at HARD) | Ultimate's own values (01 §1.3). Built behaviour changes in `_read()`, the dash, the drop and the fast fall. No existing test changes: they push sticks from 0 to ±127 in one frame, past every threshold inside every window, and the slow push of `test_walk_speed_follows_the_stick` (40, 70, 95, 127) reaches 108 on its 4th frame, outside the dash's 2 |
| The buffer keeps a held button's press (COMBAT §0 and PLAN §3.6 say presses only; PLAN §3 asks for the hold buffer) | Ultimate's hold buffer (01 §1.4). Built behaviour changes in `_read()`. No existing test changes: every held Jump in them is a press a jump has already used, and a used press is never pressed again |
| Button ages grow during hitlag | Ultimate (01 §1.4, LIKELY). Nothing has hitlag today, so no test changes |
| Gamepad: Ultimate's Pro Controller layout (shield on the triggers, grab on the bumpers, Attack on the right face button), the right stick, stick jump on (today: shield on the bumpers, grab on the triggers, Attack on the bottom button) | Ultimate (01 §1.1, §1.2). View only. No test reads `input_reader.gd` |
| No chord rule | Ultimate has none (01 Part 2). PLAN §3 rules out stand-ins |

**§1.4** (optional, scope part): add "On a gamepad, push the right stick and see a smash; tap up on the left stick and see a jump (F9 turns it off)."

### B.2 §3 Data formats

**§3.1**, the `next`, `next_from` row: "The move an Attack press starts, and from which frame" → "The move a waiting Attack or Smash press, or Attack held, starts, and from which frame".

**§3.3**, the `unit` line: add `stick` (a stick value out of 127, the scale of §2.3's table).

**§3.3 rows.** Remove `flick` and `chord_frames`. Replace the two smash-window rows. Add `fsmash_stick` after them and `charge_hold` after `charge_max`. `buffer` is unchanged. Net for this part: −2 + 2, so the count of entries does not change because of controls.

| group | key | default | min | max | step | unit | label | src |
|---|---|---|---|---|---|---|---|---|
| Input | buffer | 9 | 1 | 14 | 1 | frames | How early a press still counts (a held button keeps it longer) | E |
| Input | smash_window_side | 6 | 5 | 7 | 1 | frames | Direction then Attack within this many frames = forward smash (stick sensitivity: 5 low, 6 medium, 7 high) | U |
| Input | smash_window_updown | 4 | 3 | 5 | 1 | frames | Up or down then Attack within this many frames = up or down smash (3 low, 4 medium, 5 high) | U |
| Input | fsmash_stick | 102 | 64 | 127 | 1 | stick | How far sideways the stick must be for a forward smash (unverified) | I |
| Smash | charge_max | 60 | 10 | 180 | 1 | frames | Longest smash charge | U |
| Smash | charge_hold | 120 | 0 | 300 | 1 | frames | How long a full charge can still be held before it goes off | U |

**§3.3 notes.** Replace the note "`smash_window_side` and `smash_window_updown` may be 0 ..." with:
- `smash_window_side` and `smash_window_updown` are Ultimate's stick sensitivity setting: 5 and 3 (low), 6 and 4 (medium, the default), 7 and 5 (high). Low makes a smash harder to get by accident. Ultimate has no setting that turns flick smashes off, so neither do we.

Replace the `buffer` note with:
- `buffer` cannot pass 14: button ages are stored in 4 bits. It cannot be 0 either: a press counts while its age is **below** `buffer`. A held press is kept at age `buffer` − 2 (§4.5).

In "Not tunable", replace "the stick thresholds" with "the stick table of §2.3 (except `fsmash_stick`) and `HOLD_LIFE`".

Add this subsection after the notes (the other parts add their own lines to it):

```markdown
**Still unverified** (a starting value until someone finds Ultimate's):
- `fsmash_stick` 102 (0.8). Ultimate's forward smash x threshold is not among the named values; P has unnamed 0.8 entries beside the dash values.
- Stick jump on by default for gamepads (Ultimate's default remembered as on, not confirmed). View setting, F9.
- The right stick counts as pushed past 64 (0.5). View constant.
- A held press lasts about one frame after its button is let go (`HOLD_LIFE` 2).
- The stick jump is not buffered and not kept by holding the stick.
- Diagonals: up or down wins when |y| ≥ |x|, for tilts, smashes, aerials and the right stick.
- A flick's window counts the frame it left neutral as 1 (Ultimate's < or ≤ not known).
- Two jump buttons: we only look at the take-off step (Ultimate's `jump_mini_button_frame` 2 not decoded).
- Whether a status change clears the other waiting presses (we keep them).
- Whether a buffered Attack keeps the stick of its press frame (we read the stick when it is used).
- A Smash press counts 8 frames (1 to 8 after the press).
- The forward roll out of a dash: `state_frame` 0 to 4 (the off-by-one of `dash_escape_frame` 5 not checked).
- How a run gives each ground attack (RUN table, rule 3).
- The air order (we use Smash 4's).
```

**§3.4** counts, for this part: `flick` leaves the tunables, so "the 23 swapped constants" loses `FLICK` (−1) and "the 27 E keys" loses `flick` (−1). `FLICK` and `HARD` are no longer used by any rule; Track A deletes them unless another part keeps them.

### B.3 §4.2, §4.3, §4.6

- §4.2: no new state. §4.3: no new row.
- §4.6 **B.1**, new text: "Read the input exactly as on any other step (§4.5): the stick, the stick ages, the button ages (they grow), the hold rule, `smash_dir`."
- §4.6 **C.3**, new text: "Read the input (§4.5: 7 buttons, the hold rule, `smash_dir`)."
- §4.6 **C.4**: remove "the chord check, ".

### B.4 §7 New state fields

Add (after the other parts' fields; order as the editor merges them):

| Field | Start | Holds |
|---|---|---|
| `smash_dir` | 0 | Direction of the last Smash press: 0 none (forward), 1 up, 2 down, 3 left, 4 right (`InputFrame.C_*`). Set on the frame of a Smash press, and on every later frame `SMASH` is still held with a direction |

Changes to §7's text:
- `charge` holds 0 to `charge_max` + `charge_hold`. The damage uses `mini(charge, charge_max)` (§6.1, hits part).
- The smash charge line: "and `charge < charge_max`" → "and `charge < charge_max + charge_hold`".
- `spawn()` also resets `smash_dir` to 0 (the "all 11" count grows by one).

### B.5 §8.7 `InputFrame` (new subsection)

```markdown
### 8.7 `InputFrame` (`core/input_frame.gd`): what the view writes

    class_name InputFrame
    const ATTACK := 1
    const SPECIAL := 2
    const JUMP := 4
    const SHIELD := 8
    const GRAB := 16
    const TAUNT := 32
    const SMASH := 64            # the right stick (or the keyboard's Smash key) is pushed
    const JUMP_BOTH := 128       # two jump buttons are held: a short hop
    const TAP_JUMP := 1 << 27    # this player's stick jump is on
    const C_NONE := 0            # right-stick direction, bits 24 to 26
    const C_UP := 1
    const C_DOWN := 2
    const C_LEFT := 3
    const C_RIGHT := 4
    const NEUTRAL := (128 << 8) | (128 << 16)

    static func pack(buttons: int, stick_x: int, stick_y: int, c_dir: int = C_NONE, tap_jump: bool = false) -> int
    static func c_dir(frame: int) -> int    # (frame >> 24) & 7
    # buttons(), stick_x(), stick_y(), held(), pressed() as today. held(frame, TAP_JUMP) reads the flag.

Bits 0 to 7: buttons. 8 to 15: stick x + 128. 16 to 23: stick y + 128. 24 to 26: right-stick direction. 27: `TAP_JUMP`. 28 to 31 stay 0, so a frame is always a positive int in a `PackedInt32Array`. `pack()` with three arguments gives what it gives today, so every old call keeps its meaning.
```

(The code goes in a fenced `gdscript` block when pasted.)

### B.6 §9 The CPU (scope part)

- "Because only presses count, it presses buttons only on **even** frames ..." → "It presses buttons only on **even** frames (`sim.frame % 2 == 0`) and lets go on odd ones, so every press is a tap and the hold buffer (§4.5) never keeps one alive."
- Rule 8: "Smash + stick fully toward (`fsmash`)" → "Smash with the right stick toward the target (`C_LEFT` or `C_RIGHT`), left stick neutral (`fsmash`, one frame after the press)".
- Rule 10: "Smash + stick fully up (`usmash`)" → "Smash with the right stick up (`C_UP`) (`usmash`)".
- Rule 11: "Smash + stick fully toward (`fsmash`)" → as rule 8.
- Add: "It never sets `TAP_JUMP` or `JUMP_BOTH`."
- No other rule changes: its tilts (stick at 60 or 80) sit between Ultimate's tilt (32) and smash (91, 102) thresholds, its runs start from neutral to 127 in one frame (dash: 108 within 2), and its drop is a fresh full push down (87 within 6).

### B.7 §10 Tests

**Changed tests** (Track A, `test_attacks.gd` unless named):

| Test | New text |
|---|---|
| `test_each_input_starts_its_move` | Every row of §2.3's ground, DASH, RUN and air tables, one case each |
| `test_flick_rule_windows` → `test_flick_windows_match_ultimate` | Standing, stick 0 → 105 (no dash) held: Attack at `x_age` 6 = `fsmash`, at 7 = `ftilt`. Stick 0 → 127 (a dash): Attack at dash `state_frame` 5 = `fsmash`, at 6 = `dash_attack`. Stick 0 → −127 (no stick jump): Attack at `y_age` 4 = `usmash`, at 5 = `utilt`. Stick 0 → 127 down on the main platform: Attack at `y_age` 4 = `dsmash`, at 5 = `dtilt`. With `smash_window_side` 5 and `smash_window_updown` 3: 105 at `x_age` 6 = `ftilt`, −127 at `y_age` 4 = `utilt` |
| `test_attack_then_direction_within_3_frames_is_still_a_smash` → `test_attack_then_direction_is_a_jab` | Attack with the stick at rest on frame 1, stick (127, 0) on frame 2: `move` is `jab1` on frames 2 to 4. The same with (0, −127). (No chord rule) |
| `test_jab_combo_by_pressing_three_times` → `test_jab_combo_by_pressing_or_holding` | J pressed three times (each at the jab's `next_from`): `jab1`, `jab2`, `jab3`. J held 90 frames: `jab1`, `jab2`, `jab3`, then IDLE, never a fourth jab. A Smash press (`C_RIGHT`) at `jab1`'s `next_from`: `jab2`, not `fsmash` |
| `test_smash_charge_holds_the_frame_and_caps_at_60` → `test_smash_charge_holds_120_more_frames_then_releases` | `fsmash` with Attack held, a standing dummy in reach: `state_frame` equals the charge frame C on 181 steps in a row (`charge` 0, then 1 to 180), then C + 1; the `hit` event's damage is `Combat.charged(d, 60, t)`. Let go at `charge` 30: `Combat.charged(d, 30, t)` |
| `test_presses_buffer_through_an_attack` | A tapped press 8 frames before `iasa` comes out; a tapped one 10 frames before does not; one pressed 30 frames before and held comes out |
| `test_dash_attack_slides` | Setup note: press Attack in RUN, or at dash `state_frame` 6 or later. Earlier gives `fsmash` |
| `test_replay_with_attacks_gives_the_same_checksum_twice` | Random inputs on **every button bit** (`JUMP_BOTH` included), both sticks, the right-stick direction, and `TAP_JUMP` on for fighters 0 and 2 |
| `test_default_tuning_equals_todays_constants` (`test_tuning.gd`) | One "E" key fewer (`flick`) |
| Track B KO test | "presses Smash with the stick fully right" → "presses Smash with the right stick right (`C_RIGHT`, left stick neutral) for one frame, then nothing. The smash starts on the next frame" |

**New tests.** New file `tests/core/test_input.gd` (Track A) unless named:

| Test | Setup | Asserts |
|---|---|---|
| `test_input_frame_round_trip_with_the_new_bits` | `f = pack(ATTACK \| SMASH \| JUMP_BOTH, -127, 127, C_LEFT, true)` | `buttons(f) == 193`; `stick_x(f) == -127`; `stick_y(f) == 127`; `c_dir(f) == C_LEFT`; `held(f, TAP_JUMP)`; `0 < f < (1 << 28)`; `PackedInt32Array([f])[0] == f`; `c_dir(pack(0, 0, 0, c)) == c` for c 0 to 4; `pack(JUMP, 5, -5) == pack(JUMP, 5, -5, C_NONE, false)` |
| `test_stick_table_thresholds` | Fixture moves, standing, facing right, 10 neutral frames before each case | y −32 held 10 frames, then Attack: `utilt`; −31: `jab1`. y 0 → −91 with Attack on that frame: `usmash`; −90: `utilt`. x 0 → 102 with Attack: `fsmash`; 101: `ftilt`. In the air: Attack at (50, 50) `nair`, (51, 0) `fair`, (0, −51) `uair`, (−51, 0) `bair`, (60, 60) `dair`. `TAP_JUMP` on, y 0 → −89: JUMPSQUAT; −88: not. `TAP_JUMP` off, −127: not |
| `test_one_flick_gives_one_action` | No moves. Standing on a thin platform; stick (0, 127) held 5 frames | Frame 1: AIR (dropped). Frames 2 to 5: `fast_fall == 0` although `vy >= 0`. Then 1 neutral frame and (0, 127) again: `fast_fall == 1` |
| `test_right_stick_smash_comes_out_one_frame_later` (`test_attacks.gd`) | Standing, facing right | Attack + stick 0 → 127 on frame 1: `fsmash` after frame 1. `SMASH` + `C_RIGHT` (left stick neutral) on frame 1: IDLE after frame 1, `fsmash` facing 1 after frame 2. `C_LEFT`: `fsmash` facing −1. `C_UP`: `usmash`. `C_DOWN`: `dsmash`. `C_NONE` while facing −1: `fsmash` facing −1. `SMASH` + `C_NONE` on frame 1, `SMASH` + `C_LEFT` on frame 2, facing 1: `fsmash` facing −1. The `C_RIGHT` case mirrored (fighter facing −1, `C_LEFT`) gives the mirrored `x` to the sub-pixel |
| `test_right_stick_aerial_keeps_facing_and_drift` (`test_attacks.gd`) | In AIR facing 1, left stick (127, 0) held 5 frames. Each case from this same start | `SMASH` + `C_LEFT` with the left stick still (127, 0): one frame after the press `move == bair`, `facing == 1`, `vx` not lower than before. `C_UP` `uair`, `C_DOWN` `dair` with `fast_fall == 0`, `C_RIGHT` `fair`, `C_NONE` `fair` |
| `test_smash_press_in_jumpsquat_takes_the_left_stick` (`test_attacks.gd`) | Standing, facing 1 | Jump on frame 1; `SMASH` + `C_LEFT` with the left stick neutral on frame 2: at take-off `move == nair`, `boost == 0` (short hop). With the left stick (127, 0) at take-off: `fair` |
| `test_stick_jump_follows_the_tap_jump_bit` | No moves, centre stage | `TAP_JUMP` on, y 0 → −127 held 10 frames: JUMPSQUAT on frame 1, rise 74 to 78 px. Held 1 frame then neutral: rise 35 to 38 px. `TAP_JUMP` off, −127 held 10 frames: stays IDLE. `TAP_JUMP` on, y −40, −60, −80, −100 on four frames: no jump. In the air with a jump left, `TAP_JUMP` on, a fresh push to −127: `jumps_left` drops by 1 |
| `test_two_jump_buttons_give_a_short_hop` | No moves, centre stage | `JUMP \| JUMP_BOTH` held 10 frames: rise 35 to 38 px. `JUMP` alone held 10 frames: 74 to 78 px |
| `test_hold_buffer_keeps_an_unused_press_while_held` | As `test_jump_pressed_just_before_landing_comes_out_after_landing_lag`, with `early` = 20 | Jump pressed 20 frames before landing and held for `early + LANDING_FRAMES + 1` frames: JUMPSQUAT. Held 10 frames, then neutral: not JUMPSQUAT. Tapped: not JUMPSQUAT. While held, the Jump age `(f.buffer >> 8) & 15` is `mini(k, 7)` k frames after the press |
| `test_holding_never_presses_again` | No moves, centre stage | Jump held 60 frames: one full hop, `jumps_left == AIR_JUMPS` on every airborne frame |
| `test_ground_shield_uses_its_press` | Fixture moves; standing | Shield pressed and held: SHIELD. 5 frames later Jump pressed, Shield still held: JUMPSQUAT, then AIR; for 20 airborne frames `state != AIR_DODGE` and `dodged == 0` |
| `test_a_shield_held_through_hitstun_air_dodges_when_it_ends` (`test_hits.gd`) | Fixture moves; A's `fsmash` hits B at 100.0 % (B tumbles); B presses Shield on his first frozen step and holds it | B is in AIR_DODGE on the first step he has control, `dodged` 1 or 2 |
| `test_presses_age_during_hitlag` (`test_hits.gd`) | A's `fsmash` hits a standing B (both frozen 15) | A taps Jump on his first frozen step: 5 frozen steps later A's Jump age `(buffer >> 8) & 15` is 5. Held instead: it is 7 after 10 frozen steps |
| `test_ground_and_air_order` | Fixture moves | During `ftilt`, Jump pressed 3 frames before `iasa` and Attack 2 frames before: at `iasa` JUMPSQUAT, at take-off AIR_ATTACK `nair`. During `ftilt`, Jump pressed 2 frames before `iasa` with Shield held: JUMPSQUAT at `iasa`. In `nair`, Shield and Attack pressed before `iasa`, both still counting: AIR_DODGE at `iasa`. In AIR with a jump left, Jump and Attack on one frame: AIR_ATTACK, `jumps_left` unchanged on that step |
| `test_dash_allows_only_ultimates_attacks` (`test_attacks.gd`) | Fixture moves; a dash (stick 0 → 127) | Attack at `state_frame` 3: `fsmash`. Attack at `state_frame` 6 with the stick still (127, 0): `dash_attack`. Stick (0, −127) + Attack at `state_frame` 2: `usmash`. `SMASH` + `C_DOWN` at `state_frame` 1: still DASH through `state_frame` 5. Stick at rest from `state_frame` 6 and Attack at 7: still DASH. Stick (0, 50) + Attack at `state_frame` 7: still DASH. In RUN_TURN with Shield held: never SHIELD while RUN_TURN lasts |

### B.8 §11 Who owns which files

- **Track A files:** add `tests/core/test_input.gd`.
- **Track A, deliverable 1:** "`InputFrame.SMASH := 64` and the 7-button buffer (§4.5)" → "`InputFrame`'s new bits and `pack()`'s two new arguments (§8.7); the 7-button hold buffer, `_waiting()` and `smash_dir` (§4.5, §7)."
- **Track D, `input_reader.gd`:** "§2.1 and §2.2: the merged devices, keyboard 2, Smash, Shift on both axes" → "§2.1 and §2.2: the merged devices, keyboard 2, Ultimate's gamepad layout (shield on the triggers, grab on the bumpers, Attack on the right face button), the right stick, U and Numpad 4 as the keyboard's right stick, Shift and Ctrl at 86 on both axes, `JUMP_BOTH`, `TAP_JUMP` (gamepads on, keyboards off). `InputReader.read(player, pad_stick_jump := true)` and `device_name(player)` keep their names."
- **Track D, `main.gd`: keys:** add F9 (§2.5), and the 2-second "Stick jump on/off" text.
- **Track E, `HOW_TO_TWEAK.md`:** the controls table includes the gamepad layout, the right stick, stick jump and F9.

### B.9 §12 Risks and order

New rows for §12.1:

| Risk | What we do |
|---|---|
| The hold buffer fires a held button long after it was pressed: a shield held through hitstun air-dodges the frame it ends, a held Attack fires off a ledge | That is Ultimate (01 §1.4, a known complaint). Not capped: the 24-frame cap is a mod's. Two tests lock it (§10) |
| Keyboard: J a frame before the direction gives a jab (the chord rule is gone) | U is the keyboard's sure smash; it takes its direction a frame late. `HOW_TO_TWEAK.md` says "direction first" |
| Ultimate's pad layout moves Attack to the right face button | The owner decides (controls fix, D). It is one line in `input_reader.gd` |
| Stick jump on by default surprises a pad player | F9 turns it off; the HUD says which |
| The forward-smash threshold is not Ultimate's confirmed value | `fsmash_stick` is on the panel (Input), marked unverified |

§12.2, step 1: "`InputFrame.SMASH`" → "`InputFrame`'s new bits (§8.7)".

### B.10 §13 Determinism checklist

Add:
- [ ] A packed input never sets bits 28 to 31: `pack()` builds every frame, so it stays a positive int in a `PackedInt32Array` and `>> 24` reads the right-stick direction right.
- [ ] Stick jump and the two-button short hop read only `TAP_JUMP` and `JUMP_BOTH` from the input. Nothing in `core/` reads a device or a setting.
- [ ] A flick is spent only by writing `AGE_CAP` into `x_age` or `y_age`, which are saved. Nothing else remembers it.
- [ ] The hold rule runs inside `_read()`, after the ages grow and before any `_use()` of the step, on frozen steps too.
- [ ] `smash_dir` is in `FIELDS`, and `spawn()` resets it.
- [ ] The right-stick direction is left or right in world terms. Forward and back come from `facing`, as for the left stick, so a mirrored input gives the mirrored move.

### B.11 §14 Feel targets, target 3 (scope part)

New text for row 3:

| 3 | **The keyboard gives the move you meant.** On a keyboard the owner gets the right move 9 times in 10 for each of: the jab combo (J J J, or hold J); Shift + direction + J (side tilt); a direction then J (smash); U with a direction (smash); hold W, then J (up tilt); Space and J together (short-hop aerial); L then a direction (roll) | P, reading the move name on the overlay | By the rules of §2.3: J may follow the direction by up to 5 frames (3 up or down); U takes its direction up to 1 frame late. If tilts turn into smashes, use Shift, or the smash windows' low setting (5 and 3) |

---

## C. Change log

| # | Old → new | Source | Conf. |
|---|---|---|---|
| 1 | §1.1: a smash key and a 3-frame chord rule → Ultimate's flick rule and right stick; the Smash key is the keyboard's right stick | 01 §1.2, Part 2 | SURE |
| 2 | §1.2: right-stick smash "later" → wave 1 | 01 §1.1, §1.2 | SURE |
| 3 | §1.3: one new bit `SMASH` → `SMASH`, `JUMP_BOTH`, `TAP_JUMP`, a 3-bit right-stick direction | 01 §1.1, §1.5 | SURE |
| 4 | §2.1: the merge rule → also covers the right stick, `TAP_JUMP`, `JUMP_BOTH` | ours | n/a |
| 5 | §2.2: shield on the bumpers → on the triggers (ZL, ZR) | 01 §1.1 (W Pro Controller) | SURE |
| 6 | §2.2: grab on the triggers → on the bumpers (L, R) | 01 §1.1 | SURE |
| 7 | §2.2: Attack on the bottom face button, Special on the right → Attack right, Special bottom (by position) | 01 §1.1 | SURE (layout); owner decision |
| 8 | §2.2: gamepad smash = flick + A only → also the right stick | 01 §1.2 (W C-Stick) | SURE |
| 9 | §2.2: U = its own Smash button → the keyboard's right stick, aimed by W A S D; W and S only aim while U is held | ours (keyboard mapping) | n/a |
| 10 | §2.2: Shift = 90 (x only in today's code) → 86 on both axes | 01 Part 2 (arithmetic on P values) | SURE (arithmetic); 86 our pick |
| 11 | §2.2: no stick jump → stick jump up past 89 within 3, gamepads on, keyboards off, F9 | 01 §1.3 (P `jump_stick_y`, `jump_flick_y`) | SURE; pad default unverified |
| 12 | §2.2, §2.3: two jump buttons, no rule → both = short hop (`JUMP_BOTH`) | 01 §1.5 (W Short_hop, 2.0.0) | SURE; window unverified |
| 13 | §2.2: taunt on D-pad up → any D-pad direction (three taunts are wave 2) | 01 §1.1 | LIKELY |
| 14 | §2.3: up and down tilts past 64, side tilt on any push → every tilt past 32 | 01 §1.3 (P `attack_*3_stick_*`) | SURE |
| 15 | §2.3: up and down smash at HARD 100 within 4 → past 91 within 4 | 01 §1.3 (P `attack_hi4_*`, `attack_lw4_*`) | SURE |
| 16 | §2.3: forward smash at HARD 100 within 6 → `fsmash_stick` 102 within 6 | 01 §1.3, Part 3 | window SURE; threshold unverified |
| 17 | §2.3: up and down aerials past 64, side on any push → neutral air inside 51 on both axes, else the direction | 01 §1.3 (P `attack_air_neutral_*`) | LIKELY |
| 18 | §2.3: one flick for everything (HARD within 3, first frame at HARD) → Ultimate's threshold and window per action, and a used flick is spent | 01 §1.3, §1.9 note 1; ME N5 | SURE values; LIKELY mechanism |
| 19 | §2.3: a Smash press takes its direction from the left stick → from the right stick (`smash_dir`) | 01 §1.2 | SURE |
| 20 | §2.3: a Smash press acts on its own frame → 1 frame later | 01 §1.2 (W C-Stick) | SURE |
| 21 | §2.3: aerial from a Smash press by the left stick → by the right stick, no turn, no drift change | 01 §1.2 | SURE |
| 22 | §2.3: DASH attacks "same as RUN" → Ultimate's initial dash: `fsmash` in frames 0 to 5, `usmash` any frame, `dash_attack` from frame 6 (not with the stick at rest), no tilts, no jab and no down smash before frame 12 | 01 §1.7; 07 N1 | SURE (no tilts) / LIKELY |
| 23 | §2.3: RUN gives up and down tilts, dash attack and smashes → `usmash` and `dash_attack`; the rest by letting go (the slide) | 01 §1.7; 07 N2, N3 | SURE (any ground attack) / LIKELY; route unverified |
| 24 | §2.3: jab continues by a press only, holding does not → a press or Attack held; a Smash press too | 01 §1.6 (W Neutral_attack; C) | SURE / LIKELY |
| 25 | §2.3: the charge releases itself at 60 → held up to 60 + 120 (`charge_hold`), then it goes off | 01 §1.6 (W Smash_attack) | SURE; release LIKELY |
| 26 | §2.3: a Smash press waiting at take-off → its aerial is chosen by the left stick (Ultimate's jumpsquat behaviour) | 01 §1.2 (W C-Stick; R) | SURE / LIKELY |
| 27 | §2.3: the chord rule (3 frames, 6 cases) → removed | 01 Part 2; PLAN §3 | UNSURE (absence: none found in Ultimate) |
| 28 | §2.3: — → a stick jump stays a full hop with the stick up past 95 at take-off | 07 (`jump_neutral_y`) | LIKELY |
| 29 | §2.3: keyboard advice "set the smash windows to 0" → Ultimate's low sensitivity 5 and 3 | 01 §1.2 (P, D) | SURE |
| 30 | §2.3: keyboard advice "the direction may follow J by 3" → the direction comes first; U takes it a frame late | follows 20, 27 | n/a |
| 31 | §2.5: — → F9: stick jump for every gamepad; key hint gets "Smash U + direction" and "F9 pad stick jump" | ours | n/a |
| 32 | §3.3: `flick` 3 (E) → removed (the stick table) | 01 §1.3 | SURE |
| 33 | §3.3: `chord_frames` 3 (I) → removed | 01 Part 2 | n/a |
| 34 | §3.3: `smash_window_side` 6, range 0 to 15 → 6, range 5 to 7 | 01 §1.2 (P `dash_s4_frame` 6, `_easy` 7, `_hard` 5) | SURE |
| 35 | §3.3: `smash_window_updown` 4, range 0 to 15 → 4, range 3 to 5 | 01 §1.2 (P `attack_hi4_flick_y` 4, 5, 3) | SURE |
| 36 | §3.3: — → `charge_hold` 120 | 01 §1.6 | SURE |
| 37 | §3.3: — → `fsmash_stick` 102, unit `stick` | 01 Part 3 (P unnamed 0.8) | unverified |
| 38 | §4.4: ground order Jump, Shield, Smash, Attack, drop, movement → jump + attack, dodge, attack, jump, shield, drop and movement | 01 §1.8 (R, vanilla standing check) | LIKELY |
| 39 | §4.4: DASH and RUN use the standing order → their own orders | 07 §1.14 N1, N2 | LIKELY |
| 40 | §4.4: air order Jump, Shield, attack, fast fall → air dodge, aerial, jump, fast fall and drift | 01 §1.4, §1.8 (Smash 4 buffer order) | LIKELY |
| 41 | §4.4: RUN_TURN can shield → Shield is ignored there | 01 §1.7 (W Run) | SURE |
| 42 | §4.4: DASH roll in the first 3 frames (chord rule) → Shield in `state_frame` 0 to 4 | 01 §1.7 (P `dash_escape_frame` 5) | LIKELY |
| 43 | §4.5: presses only → the hold buffer (`HOLD_LIFE` 2, no cap) | 01 §1.4 (W Buffer; R) | SURE; lifetime LIKELY |
| 44 | §4.5: ages frozen in hitlag → they grow | 01 §1.4 (R, C) | LIKELY |
| 45 | §4.5: the ground shield reads the held button only → it also uses up the waiting Shield press | 01 §1.9 note 2 | LIKELY |
| 46 | §4.5: a Smash press usable at once → not on its own frame | 01 §1.2 | SURE |
| 47 | §4.6 B.1, C.3, C.4: wording for 27, 43, 44 | follows | n/a |
| 48 | §7: — → `smash_dir`; `charge` runs to `charge_max + charge_hold` | follows 19, 25 | n/a |
| 49 | §8: — → §8.7 `InputFrame` | ours | n/a |
| 50 | §9: "Smash + stick fully toward/up" → Smash with the right-stick direction; the CPU never sets `TAP_JUMP` or `JUMP_BOTH` | follows 19 | n/a |
| 51 | §10: 10 tests changed, 15 added (B.7) | follows | n/a |
| 52 | §14 target 3: `chord_frames` and "windows to 0" → the new keyboard rules | follows 27, 29 | n/a |

---

## D. Questions for other parts, and owner decisions

**Movement-ledge part**
1. Please apply the movement rows of the stick table (§2.3): walk 23, dash 108 within 2, keep running 95, standing turn 25, run turn 76, crouch 84, fast fall 84 within 4 with the stick moving down, fast fall after a ledge drop 108 within 2, platform drop 87 within 6 (from standing, walking and crouching only), ledge grab refused at 84. Spend the flick (`AGE_CAP`) when a windowed rule fires. Keep one copy of the table, in §2.3.
2. `FULL_TILT` is 90 and the keyboard modifier is now 86: with today's walk formula Shift walks at 86/90 of full speed. If you move to Ultimate's walk formula (full speed only at 127), say what Shift walks at, and whether `test_walk_speed_follows_the_stick` changes (it asserts `WALK_SPEED * 45 / FULL_TILT`).
3. Ledge: a tap up is a ledge jump even with stick jump off (06, LIKELY). Use the stick-jump check (up past 89, `y_age` ≤ 3) without `TAP_JUMP`, or put it in wave 2. Climb and drop are not buffered (06).
4. The DASH table covers attacks only. Dash back, re-dash and their windows (`turn_dash_frame`, `retry_turn_dash_frame`, `re_dash_frame`) are yours.
5. My RUN table needs "let go of the stick = slide into IDLE" to stay true (Ultimate's skid). Tell me if RUN gets a skid state.
6. The dead zone stays 24, so the walk's 23 never shows. Keep or change?
7. The take-off condition (`JUMP_BOTH`, stick jump at 95) is written in my §2.3. It touches `_ground_control`; tell me if you rewrite JUMPSQUAT.

**Defence part**
1. §2.4: roll and spot dodge by flick (89 within 4), from standing with Shield and in SHIELD, spending the flick. Replace "HARD" and "a new push".
2. DASH: Shield in `state_frame` 0 to 4 gives a forward roll (LIKELY; off-by-one unverified); back roll in the dash-back windows. RUN_TURN ignores Shield (SURE). My §4.4 writes these; yours wins if it differs.
3. Air dodge direction: past 84 on any angle (LIKELY), not 8 directions past 64.
4. Please say in §2.4 that the ground shield uses up a waiting Shield press when it comes up (§4.5).
5. Up smash out of shield (SURE) and the shield grab: wave 1 or wave 2? My §4.4 SHIELD row and the §1.2 lines say wave 2. The shield-balance text of §2.4 depends on it.
6. The "Dodge" slot (order 2, standing) is yours to define.

**Hits part**
1. The ×0.85 short-hop rule needs to know an aerial is in a short hop. The take-off step knows (§2.3). The saved flag is yours (§7).
2. `charge` now runs to `charge_max + charge_hold` (180). `Combat.charged()` must use `mini(charge, charge_max)`. Add "180 gives 210" to `test_charge_damage`.
3. SDI (0.7 within 4), DI (24 and 120) and LSI read the stick. They should not spend `x_age` or `y_age` (tell me if Ultimate does).
4. §4.6 B.1: ages now grow in hitlag. Please take my B.3 line.
5. `test_a_shield_held_through_hitstun_air_dodges_when_it_ends` and `test_presses_age_during_hitlag` need your hit setup; they live in `test_hits.gd`.

**Boxes-data part**
1. §3.3 for controls: `flick` and `chord_frames` go; `fsmash_stick` and `charge_hold` come. New unit `stick`.
2. Angled side tilt and side smash (past ±36) need angled hitboxes: listed as wave 2.
3. §3.1's `next_from` row wording (B.2).

**Scope-rest part (and the CPU)**
1. §9 lines in B.6. §1.1, §1.2, §1.3 lines in B.1. §14 target 3 in B.11. §12.2 step 1 in B.9.
2. §1.4 item 9 still holds. The optional right-stick and stick-jump line is in B.1.

**Only the owner can decide**
1. Stick jump on by default for gamepads (proposed). Ultimate's own default is not confirmed (remembered as on). Keyboards stay off, as you asked.
2. Attack moves from the bottom face button to the right one (Ultimate's layout by position). Anyone used to today's layout will notice.
3. Keep Ultimate's jumpsquat behaviour: a right-stick aerial pressed in jumpsquat uses the left stick's direction (often a neutral air). Proposed: keep it (it is Ultimate, and the simplest code).
4. Shift = 86 (only 84, 85 and 86 sit between Ultimate's 84 and 87).
5. The keyboard's Smash key: W and S only aim while U is held; A and D aim and still move; U alone = forward smash.
6. The hold buffer with no cap, side effects included.
7. F9 turns stick jump on or off for every gamepad at once (per-player layouts are wave 2).
8. With the chord rule gone, J a frame before the direction is a jab on a keyboard.
9. `fsmash_stick` 102 (0.8) until Ultimate's value is found.
