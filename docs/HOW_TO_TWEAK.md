# How to play and tweak Relic Brawl

No programming needed. Every number you may change sits in two text files in `content/`. The game reads them when it starts and when you press F5. The tuning panel (F4) changes the ones in `tuning.json` while you play.

## 1. Start the game

- **Double-click `play.cmd`** in the project folder. A black window opens next to the game and shows Godot's messages. It closes with the game; if the game cannot start, it stays open so you can read why. It needs Godot 4.7.2 (`winget install GodotEngine.GodotEngine`).
- **Or open the project in Godot** and press **F5** (Run Project). Inside the game window F5 means "reload the data" instead (section 4).

**Local play** opens the stage select, as in Smash: fourteen stages and Random. The Drowned Causeway is the walk-off: its floor runs to both edges of the screen with no ledge to hang on, and you walk or run off its ends. Move with the arrows, WASD, the d-pad or the stick, fight with Enter, a click, a keyboard's Attack key or the gamepad's right face button, go back with Esc or Special. After a win, Enter is a rematch on the same stage and Esc goes back to the stage select. During a fight, Esc (or a gamepad's Start) pauses it. **Host online** opens the stage select too, then a room that fights on your pick: the screen shows its code for up to three friends (in a browser, C copies a link to send them), and Enter starts the match once they are in. **Join**: type a friend's code in the box next to it, then press Enter or click Join. Online, Esc leaves the room: press it twice, as the screen asks. **Controls**, on the menu and on that pause panel, changes your keys and buttons (section 3).

**Options.** Open a command window in the project folder (type `cmd` in Explorer's address bar and press Enter) and put words after `--`:

```
play.cmd -- cpu=1,2 lives=1 overlay=1
```

| Word | Does |
|---|---|
| `cpu=1,2` | These players are played by the CPU, in fight mode. Players count from 1, so `cpu=1,2` lets you watch two CPUs |
| `players=3` | Number of fighters, 2 to 8 |
| `lives=1` | Lives per player |
| `seed=7` | The match's random seed |
| `overlay=1` | Start with the hitbox overlay on, as if you had pressed F1 |
| `stage=fjord` | Fight on that stage, skipping the menu: `swamp`, `causeway`, `colosseum`, `fjord`, `temple`, `pyramid` or `castle` |

## 2. Who plays whom

| Player | Played with |
|---|---|
| 1 (you) | Keyboard 1 and the first gamepad to join, both at once: use either |
| 2 | The second gamepad to join, or keyboard 2 (press F6 until the CPU is off). Without a gamepad the CPU plays player 2 (fight mode). F6 changes its mode |
| 3, 4 | The third and fourth gamepad to join (the match restarts with one more fighter). Without one, the CPU plays them |

**A gamepad joins when you press any button on it.** The first to press is player 1, the next player 2, and so on; the top bar says who holds which. Unplugging one moves nobody else: plug it back in and press a button to get the seat back. Start pauses a fight, and after a win it is a rematch. In a browser, click the game first: a browser only shows a gamepad to the page after a button press.

A match has 2 fighters. F7 makes it 3 or 4.

**Use gamepads for more than one human.** Two players on one keyboard lose key presses: most keyboards cannot report many keys held at once. Keyboard 2 is the arrows and the number pad; without a number pad N attacks, M is Special, J smashes, H shields, L grabs and the up arrow jumps.

## 3. Controls

| Action | Keyboard 1 | Keyboard 2 | Gamepad (Ultimate's layout) |
|---|---|---|---|
| Move | A, D | Left, Right | Left stick |
| Up, down (aim, crouch, fast fall, drop through) | W, S | Up, Down | Left stick |
| Part-way push (walk, tilts, crouch without dropping) | hold Shift | hold Numpad Add | Push the stick part-way |
| Jump | W: a tap is a short hop, held a full hop | Numpad 0 | Top or left face button (X or Y on a Switch pad, Y or X on an Xbox pad). Both together = short hop. Up on the left stick too (stick jump) |
| Attack | Left mouse button (LMB) | Numpad 1 | Right face button (A on Switch, B on Xbox) |
| Smash (the right stick) | Right mouse button (RMB), aimed with W A S D | Numpad 4, aimed with the arrows | Right stick |
| Shield, and with a direction a dodge | Space | Numpad 3 | Either trigger, past half |
| Special (the getup attack while lying; nothing else yet) | E, the middle mouse button (MMB) or K | Numpad 2 | Bottom face button (B on Switch, A on Xbox) |
| Grab (nothing yet) | Q or I | Numpad 5 | Either bumper |
| Taunt (nothing yet) | T | | D-pad |
| Stick jump (up jumps) | on | off | on. **F9** turns it off or on for every gamepad; the screen says which |
| Light attack (Attack never smashes) | on | off | off |

Keyboard 1 is the owner's own layout. These are the defaults: change them on the Controls screen (the end of this section).

**On a gamepad:** tilt the left stick part-way + Attack = tilt. Flick it + Attack = smash. The right stick = a smash on the ground, an aerial in the air (it never turns you or changes your drift); hold it to charge.

**On keyboard 1:**

| Want | Do |
|---|---|
| Jab combo | Hold LMB, or click it again and again. Three single clicks work only when they are 11 to 25 frames apart (a fifth to two fifths of a second) and the jabs hit |
| Side tilt | A or D and LMB on the same frame, or LMB while walking (Shift + A or D) |
| Up or down tilt | W or S and LMB on the same frame. S held first works too (you crouch). W first jumps and LMB first is a jab, so for an up tilt at any timing hold Shift + W, then press LMB |
| Smash | RMB with a direction (RMB alone = forward smash). Hold to charge. Up smash: RMB on the same frame as W or just before it (W first starts a jump; RMB two or more frames first is a forward smash) |
| Dash attack | Run (hold A or D), then LMB |
| Aerials | Jump, then LMB alone or with a direction (W + LMB = up air). Or RMB with a direction: it does not turn you. RMB alone keeps your drift; RMB with A or D drifts that way |
| Short-hop aerial | Tap W, then LMB a moment later |
| Full hop | Hold W until you leave the ground |
| Fast fall | Tap S while falling |
| Shield | Hold Space |
| Roll | Space with A or D, together or Space first |
| Spot dodge | Space with S, together or Space first |
| Air dodge | In the air, a direction then Space, or both on the same frame. Space a frame before the direction is a dodge in place |

**What a keyboard player should know:**
- **LMB never smashes** (light attack; unless `fsmash_stick` on the tuning panel is set to 86 or less, from its 102): while LMB is held, and for the few frames after a click that the game may still keep it, the move keys count as a part-way push, as with Shift (a click made while you cannot act yet still comes out as a tilt). So LMB alone = jab, a direction + LMB = tilt, LMB while running = dash attack. Smashes are RMB. One exception, Ultimate's: A or D alone starts a dash, and LMB in the dash's first 6 frames is a forward smash.
- **W is up and jump** (Ultimate's tap jump). So an up tilt needs W and LMB on the same frame (or Shift + W first, then LMB), and an up smash needs RMB on the same frame as W or one frame before it.
- **Let go of LMB to jump.** While LMB is held (and for a few frames after a click), W does not jump or double jump, Space + A or D does not roll, A or D walks instead of dashing, S does not drop through a platform, and you walk and drift at about two thirds of the speed.
- No stage has a thin platform now. On one, a tap of S would drop you through it: for a down tilt up there, S and LMB on the same frame, or Shift + S first; for a down smash, RMB + S.
- While RMB is held, W and S only aim it, so RMB + W or RMB + S during the jump's first 3 frames gives a neutral air; RMB aims aerials after take-off.
- **Air dodge: the direction first,** or on the same frame as Space. The dodge's first frame decides, so Space a frame early is a dodge in place.
- A held button keeps waiting until it can act (Ultimate's hold buffer): a shield held through hitstun air-dodges the moment the hitstun ends, and a held LMB attacks the moment you let go of a ledge.
- **On the ledge** LMB does nothing yet (Ultimate's ledge attack is not in the game): a held LMB or RMB comes out after you climb or drop, and W within a few frames of an LMB click climbs instead of jumping. After a double jump up to the ledge, let go of W, then tap W (ledge jump) or A or D toward the stage (climb) once you hang. A Jump key bound on the controls screen can be pressed early; W cannot.
- **Knocked down:** click LMB late in the bounce, or hold LMB, A, D or W until he gets up; a click early in the bounce, or an A, D or W let go before he can act, is lost. For the getup attack with RMB, press it before or with A or D: A or D first rolls (an RMB click in the roll's first steps is then ignored, so no smash comes after it).
- Falling past a ledge with S held does not grab it (Ultimate): let go of S near the ledge.

**On keyboard 2** (and keyboard 1 with light attack off) Attack can smash, as a flicked stick does: Numpad 1 alone = jab, an arrow then Numpad 1 within 5 frames (3 for up or down) = smash, Numpad 1 while running = dash attack. A key is all or nothing, so an arrow alone starts a dash: for a side tilt hold Numpad Add first, then the arrow, then Numpad 1 (an arrow before Numpad Add has started a dash, and Numpad 1 in its first 6 frames is a forward smash). Up or down tilt: hold the arrow for 4 frames or more, then Numpad 1. Numpad 0 and Numpad 1 on the same frame = short-hop aerial; with Up held, Numpad 1 a frame or two after Numpad 0 is an up smash on the ground instead (Ultimate's up smash out of a jump). If smashes come out when you meant a tilt, set `smash_window_side` to 5 and `smash_window_updown` to 3 on the panel (F4, group Input): Ultimate's "low" stick sensitivity. Or use Numpad Add.

### Your own controls

**Controls** is on the main menu, and on the pause panel (Esc, or a gamepad's Start, during a fight; Resume goes back to the fight, Menu to the main menu).

- Pick the player (P1 to P4) and the device: **Keyboard & mouse** (players 1 and 2) or **Gamepad**. Click an action, or move to it and press Enter or the gamepad's right face button, then press its new key, mouse button, gamepad button or trigger, or push a stick one way. That one input replaces the action's old ones. Esc (a gamepad's Back) cancels.
- An input that another action already had swaps: that action takes your action's old input, and the screen says "Swapped with ...". A key that the other keyboard player uses is allowed, with a warning: both players would act on it.
- Not allowed, because they run the game: Esc, Enter, the period key, F1 to F12, and a gamepad's Start, Back and Guide.
- A gamepad's left stick moves and its right stick smashes, until one of their directions is given another action. A gamepad button made Smash aims with the left stick or whatever moves.
- **Left stick: Off** and **Right stick: Off** (page 2, Gamepad) are for playing with the D-pad alone: that stick then does nothing, in the menus neither. On controls nobody changed, the D-pad moves, the left bumper is held to walk (and to tilt, or to crouch on a platform), the left trigger with a direction smashes, and the taunt goes to the left stick's press. All of it can be changed.
- **Smash up, down, left, right** and a **Pause** button of your own are on page 3. Start and Esc always pause too.
- **Tap jump** (up jumps) and **Light attack** (Attack never smashes) are switches for the device shown.
- **Reset to defaults** puts back that player's keyboard and gamepad. Back (or Esc, or a gamepad's Back or bottom face button) leaves the screen.
- **Every change is saved at once**, in `user://controls_2.json`. On Windows that is `%APPDATA%\Godot\app_userdata\Relic Brawl\controls_2.json`; in a browser, the browser's storage for the page. To put every player back to the defaults, close the game and delete that file and `controls.json` beside it (the older versions' file: read until the first change, never written). If the file cannot be read (after a hand edit, say), the game says so for 5 seconds, plays with the defaults, and the next change saves a good file over it. F9 is saved there too.
- Online, the other player sees the same moves whatever keys you use: your controls stay on your machine.

## 4. Debug keys

| Key | Does |
|---|---|
| F1 | Hitbox overlay on or off: hitboxes and hurtboxes (blue = intangible, green = invincible) |
| F2 | Freeze or resume (the debug pause, no panel, for stepping with .). A rematch, a new stage or going online runs again |
| . (period) | Step one frame (pauses first) |
| F3 | Drawn frames or the paper doll |
| F4 | Tuning panel on or off |
| F5 | Read both data files again and restart the match. In a browser F5 refreshes the page |
| F6 | CPU mode: off, stand, shield, fight. The screen shows it next to "CPU" |
| F7 | Number of fighters: 2, 3, 4 (restarts) |
| F9 | Stick jump on or off for every gamepad (saved with your controls) |
| Enter | A rematch on the same stage, once someone has won (a gamepad's Start too) |
| Esc | During a fight: the pause panel, with Resume, Controls and Menu (a gamepad's Start too). Once someone has won: back to the stage select (a gamepad's Back too). Online: leave the room (a gamepad's Back too), pressed twice as the screen asks |
| F11 | Full screen on or off, on every screen (the menu too). In a browser the game fills the window |

The keys are also written at the top of the screen for the first 10 seconds of fighting and whenever the game is paused. The first line shows keyboard 1's keys as they are now, so it follows your changes.

## 5. What changed from M1

Everything here is Ultimate's rule.

| Before (M1) | Now |
|---|---|
| The walk reached full speed at a push of 90, and Shift + A or D gave 90 | The walk follows the stick: full walk speed (`walk_speed` 618, 2.4 game px a frame) only at a full push. Shift gives 86, a walk at 418 (1.6 px a frame), about two thirds of M1's. For the full walk on keys, hold Shift, press A or D, then let go of Shift and keep A or D held; A or D pressed alone starts a dash |
| Instant turns | Turning while standing takes 4 frames (`turn_frames`) |
| A dash that moved at once and restarted on any back flick | A dash stands still for 1 frame. A dash back stands still for 3, and works only in the dash's first 6 frames (or right at its end) |
| Letting go of a run stopped you at once | You skid. Attacks, shield and dodges open on skid frame 3, a new dash on frame 6 |
| Crouch at a light push, also out of a run; drops from a run | Crouch needs the stick 84 of 127 down. Neither a crouch nor a platform drop comes out of a dash or run: let go first (you skid) |
| Holding down landed on thin platforms | A quick flick down (87 of 127, within 6 frames) drops through. Holding down while falling also falls through (`fall_through_stick`). No stage has a thin platform now, so this cannot be tried |
| Walking off every edge | Walking into an edge teeters. You walk off only with the stick past 95 (`teeter_stick`). A run still flies off, and far |
| Up on the ledge climbed | A tap up (or Jump) is a ledge jump; a slower push up or toward the stage climbs. Climbs and drops are no longer buffered from the grab |
| Respawn in 0.5 to 5 s, then intangible (hits pass through) | Respawn takes 2 to 6 s: 1 s gone, 1 s for the platform to come down, then leave it (move or press anything) or drop at 6 s. The press acts as you leave: Jump jumps and you keep your double jump (the owner's pick), Attack is an aerial, Shield your air dodge. After it you are invincible for 2 s if you left within 2 s, then less the longer you waited, down to 1 s: hits connect and freeze the attacker but do nothing to you |
| Gamepad: shield on the bumpers, Attack on the bottom button | Ultimate's layout (section 3), the right stick, stick jump |
| A fixed screen that showed the whole stage | The camera follows the fight as Ultimate's does: it zooms in, up to 1.5 ×, when the fighters are close, out to the whole stage when they are far apart, and glides between. Its widest view is the old screen. A fighter above the top or past a side still gets an arrow |

## 6. Two ways to tweak

### The panel (F4)

Press F4 during a match. A column opens on the right with one section per group; click a title to open it. Each row shows a number's name and value, then **−**, a slider, **+** and **Reset**.

- A change works at once and the game keeps running. It also works while paused (F2), so you can pause, change, then step with ".".
- It is mouse only: no game key ever moves a slider, so you can play with it open. A click on the panel is not an attack: keyboard 1's mouse buttons count only when you click the fight itself.
- Hover over a slider to see the number's name in the file and its range.
- Sliders move in steps (often 8). Some defaults sit between two steps, because they are Ultimate's exact numbers: dragging snaps to the steps, **+** and **−** move one step from the exact value, and **Reset** gives it back exactly.
- A value the game refuses (a weight of 0, say) is not taken. The panel says why.

| Button | Does |
|---|---|
| **Save** | Writes the values the game uses now into `content/tuning.json`. Only the number after each `"value"` changes; everything else in the file stays as it is |
| **Reset all** | Every value back to its default (the shipped value). Press Save to keep that |
| **Reload** | Reads the file's names, ranges and groups again. F5 also reads its values |

Changes you do not save last until F5 or until you close the game. **F5 throws them away**, because it reads the file again.

**Try it:** press F4, open Air, drag Gravity to about half (52 to 26) and jump: it floats at once. Press its Reset. Change something, press Save, close the game and start it again: the value is kept.

### A text editor and F5

1. Open `content/tuning.json` or `content/moves/short_sword.json` in Notepad (or any text editor).
2. Change a number and save the file.
3. Press F5 in the game. Both files are read again and the match restarts.

In `tuning.json`, change only `value`. `default` is the shipped value that Reset uses: never edit it by hand. `min` and `max` are the slider's ends, `step` its step. In both files every number is whole (no `12.5`), and a field whose name starts with `_` is a note. After editing a file by hand, press F5 before you use the panel's Save, or Save writes the game's older values over your edits.

### What the panel shows

| `unit` | Shown as | Example |
|---|---|---|
| `subpx` | Pixels per frame, then the number in the file (256 sub-pixels = 1 px) | `1.00 px/frame (256)` |
| `frames` | Frames (60 a second) | `10 frames` |
| `px` | Pixels | `66 px` |
| `percent` | Percent (100 = normal) | `100 %` |
| `x1000` | The number ÷ 1000 | `16.067` |
| `hp` | Shield points (the number ÷ 1000) | `50.0 HP` |
| `x100` | The number ÷ 100 | `1.19` |
| `stick` | Out of 127, a full push | `95 of 127` |
| `count` | As it is | `3` |

## 7. The tuning groups

| Group | What it changes |
|---|---|
| Ground | Walking, dashing, running, turning and skidding; grip; walking into an edge |
| Jump | The crouch before a jump, short hop, full hop and double jump, how much sideways speed a jump keeps, landing lag |
| Air | Gravity, falling and fast-fall speed, sideways speed and control in the air, falling through thin platforms (no stage has one now) |
| Ledge | How far to push the stick to climb or drop, and the wait after a ledge jump before you can grab again |
| Body | Weight: heavier fighters are launched less. Body push: how wide each fighter blocks (`push_front`, `push_back`), how hard he shoves (`push_weight`) and how fast two on one spot slide apart (`push_speed`, 0 turns it off) |
| Input | How early a press still counts (the buffer), and how quickly direction + Attack must come for a smash |
| Launch | How far and how fast hits send fighters, hitstun, the freeze on hit, how much the victim can bend a launch, bounces |
| Smash | How long a smash charges, how long a full charge can be held, and how much stronger it hits |
| Shield | Shield strength, drain, regrowth, the damage hits do to it, its size, shieldstun, pushback, and what a shield break does |
| Dodge | Rolls (and the roll out of a dash) and air dodges: length, distance, speed, the speed an air dodge carries on after its slide, landing lag |
| Knockdown | Lying on the floor after a tumble: how long before getting up, the bounce when hit there, the getup and its safe frames. `down_frames` is only for a fighter who presses nothing, and counts after the 25-frame bound: from frame 26 Attack, Special or Smash is the getup attack, a sideways push a getup roll, up the getup |
| Match | Lives |
| Stage | Where the four KO lines are. On the causeway the side ones sit 90 px further out, with its longer floor |

**The camera** has no group. Its numbers are at the top of `view/fight_camera.gd`: change one, save, and start the game again (F5 reads only the data files). `MAX_ZOOM` is how near it comes: at 1.5 its nearest view is two thirds of the old screen's width. `ROOM` is the room it keeps round each fighter, in game px from his middle (left, top, width, height). `BODY` is the part of him the view widens to keep in, and `CATCH_UP` how far (game px) an edge may move in a frame to do it: 12 keeps up with most launches, and the fastest leave with their arrow; a big number would make the view jump. `FOLLOW` is how quickly it moves: 0.08 goes 8 % of the way each frame, 1 jumps at once. They change only what you see, never the fight. How far each picture of a stage follows the camera is its `parallax` in `art/stages/<id>/stage.json`: 1 moves with the stage, 0 stays on the screen.

## 8. Reading a move

`content/moves/short_sword.json` has the 16 moves of the short sword: the 15 attacks and the getup attack. Here is the forward smash:

```json
"fsmash": {
  "kind": "smash", "len": 46, "iasa": 44, "charge": 6,
  "hitboxes": [
    {"id": 0, "from": 14, "to": 17, "x": 32, "y": -22, "r": 9, "damage": 150, "angle": 361, "bkb": 30, "kbg": 58, "hitlag": 100, "flip": "F", "tags": ["sweetspot"]},
    {"id": 1, "from": 14, "to": 17, "x": 15, "y": -22, "r": 9, "damage": 120, "angle": 361, "bkb": 45, "kbg": 44, "hitlag": 100, "flip": "F", "tags": ["sourspot"]}
  ]
}
```

In words: the move lasts 46 frames. It waits on frame 6 while you charge. On frames 14 to 17 two circles hit. You can act again on frame 44.

**Where a hitbox is.** Picture the fighter facing right with his feet on the point (0, 0). `x` counts pixels forward, in front of him (it flips when he faces left). `y` counts pixels down, so `-22` is 22 px above his feet, about chest height on a 40 px fighter. `r` is the circle's radius. So id 0 is a circle of radius 9 px, its centre 32 px in front at chest height: the sword's tip. Id 1 is the same circle 15 px in front: near the hilt. A hitbox with `x2` and `y2` is stretched: it covers everything within `r` of the line from (`x`, `y`) to (`x2`, `y2`), like a sausage. That is Ultimate's stretched hitbox; the getup attack's two kicks use one each.

| Field | Means |
|---|---|
| `kind` | `jab`, `tilt`, `dash`, `smash`, `aerial` or `getup` |
| `len` | Frames the move lasts. Frames count from 0, so `len` 46 shows frames 0 to 45. Ultimate counts from 1: our frame 14 is its frame 15 |
| `iasa` | The first frame you can act again. Ultimate's "first actionable frame" (FAF) is `iasa` + 1 |
| `charge` | Smashes: the frame the move waits on while you charge |
| `next`, `next_from`, `next_from_whiff` | Jabs: the next jab, and the frame from which Attack starts it after a hit. `next_from_whiff` is that frame when the jab has hit nothing: Ultimate opens the combo later after a miss |
| `landing_lag`, `autocancel_before`, `autocancel_from` | Aerials: the lag when you land during the move. Landing before the first frame, or from the second on, gives only a plain landing (`heavy_landing_frames`, 4) |
| `movement` | Frames on which the fighter slides forward at `vx` (256 = 1 px a frame) |
| `id` | 0 to 7. When several hitboxes touch one fighter on the same frame, the lowest `id` wins. Repeat an `id` on later frames for a late hit: the same hitbox, changed (usually weaker) |
| `from`, `to` | The first and last frame the hitbox is out |
| `damage` | Tenths of a percent: 150 = 15.0 % |
| `angle` | The launch direction in degrees: 0 forward, 90 up, 180 back, 270 down. 361 is Ultimate's "Sakurai angle": 38° up against someone in the air; flat along the floor on weak hits against someone standing, rising to 38° on strong ones |
| `bkb` | Base knockback. **bkb moves every launch**, at any % |
| `kbg` | Knockback growth. **kbg moves launches at high %**: it decides from what % the move KOs |
| `hitlag` | The freeze when it hits, in hundredths: 100 = normal |
| `flip` | Which way "forward" is for `angle`. `F`: the way the attacker faces. `B`: the other way. `POS`: away from the attacker, by where the two stand |
| `tags` | Words for the pictures only (`sweetspot`, `late`, ...). The fight ignores them |

**Stay inside the sword bands.** Every number sits inside the range of Ultimate's 20 sword fighters for that move (the table "The bands" in `docs/MVP.md`, section 10). The test `test_moves_sit_in_the_sword_bands` fails if one leaves, and names the move and the number.

**Leave the timings alone.** The animations were drawn to `art/anims/timings.json`, so three things must match it: `len`, the frames the hitboxes cover all together (their `from` to `to`), and `charge`. The test `test_every_move_agrees_with_timings_json` checks this. You may split a hit into an early and a late part (same `id`) as long as together they cover the same frames. The numbers to play with are `damage`, `angle`, `bkb`, `kbg`, `hitlag`, `x`, `y`, `r` and `iasa`, inside the bands (`iasa` stays after the last hitbox frame and at most `len`).

**Running the tests.** In the project folder, in PowerShell: `.\run_tests.ps1`. Or in a command window: `play.cmd --headless -s res://addons/gut/gut_cmdln.gd`. The last lines count what passed; a failing test prints its name and why. Your tweaks can make some tests in `tests/core/test_content.gd` fail: that is their job. They are the alarms for the targets (a forward smash KOs between 90 and 140 %, the jab combo connects, and so on).

## 9. When the game shows an error

If a file has a mistake, the game keeps playing with the last good numbers and shows a message on screen. The message names the file, the move or key, and the field. When `tuning.json` is the broken one, the tuning panel shows the same message instead of its sliders. Fix the file, save it, and press F5. (The panel's Reload brings its sliders back too, but only F5 gives the game the fixed numbers.)

| Message (examples) | Means |
|---|---|
| `tuning.json, line 33: Expected ','` | A typo: here a missing comma; often a quote or bracket. Look at that line and the lines just before and after it |
| `tuning.json: "gravity": value must be a whole number (it is 12.5).` | Whole numbers only |
| `tuning.json: "gravity" is 500, outside its own range 10 to 200.` | Keep `value` between `min` and `max` |
| `fsmash, hitbox 2: "flip" must be "F", "B" or "POS".` | A word that is not allowed there |
| `res://content/tuning.json was not found.` | The file was moved or renamed (`res://` is the project folder) |

## 10. Six recipes

Change one thing at a time, play, then Save or Reset. Turn on F1 and set the CPU to stand (F6) to see exactly what happens.

| Problem | Try |
|---|---|
| **KOs come too early or too late** | `launch_rate` (Launch) changes how far every hit launches. Or move the KO lines (Stage) out or in. For one move only: its `kbg`, then its `bkb`, inside its band |
| **The fight feels floaty or heavy** | `gravity`, `fall_max` and `fast_fall` (Air): lower is floatier. Jump heights are in Jump (`short_hop`, `full_hop_rise`, `air_jump`). Gravity also changes when fighters die |
| **Hits feel weak** | `hitlag_scale` (Launch) makes every hit freeze longer. For one move: its `hitlag`, `damage` or `kbg`, inside its band |
| **Shields are too strong** | `shield_damage` up (119 to 150), `shield_regen` down, `shield_drain` up (all in Shield) |
| **A move is too good** | Lower its `damage`, `bkb`, `kbg` or `r`, or raise its `iasa` (more ending lag), inside its band |
| **Combos drop** | The first hit sends too far: lower its `kbg` or `bkb`, or turn its `angle` toward 90 (straight up keeps the target near you). `hitstun_factor` (Launch) changes the stun after every hit. For the jab combo: `next_from` and `next_from_whiff` |

## 11. Where things are

| Where | What |
|---|---|
| `content/` | The numbers: `tuning.json` (the panel's numbers) and `moves/short_sword.json` (the moves) |
| `art/` | The pictures: drawn frames, the paper doll, and `anims/timings.json` (when each animation hits) |
| `docs/` | The plan and the guides: `MVP.md` (this build's plan), `COMBAT.md`, `PLAN.md`, and this file |
| `core/` | The fight rules (code) |
| `view/` | What you see, the controls, the CPU and the tuning panel (code) |
| `tests/` | The automatic checks; `run_tests.ps1` runs them |
| `play.cmd` | Starts the game |
