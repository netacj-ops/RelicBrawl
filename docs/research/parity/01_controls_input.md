# Parity 01: controls and input (what Ultimate does)

Research only (2026-12-07). Stick values are Ultimate's, from −1 to 1. The number in brackets is the same value out of 127, the MVP's scale (MVP: dead zone 24 = 0.19, PUSH 64 = 0.50, HARD 100 = 0.79). Frames are counted as Ultimate counts them (first frame = 1).

**Sources**

- **W /Page**: SmashWiki, `https://www.ssbwiki.com/<Page>`. Pages used: Controls, Nintendo_Switch_Pro_Controller, Nintendo_GameCube_controller, C-Stick, Control_stick, Tap_jump, Buffer, Short_hop, Neutral_attack, Smash_attack, Dash, Run, Fast_fall, Grab, Shield, Out_of_shield, Techniques_(SSBU), Super_Smash_Bros._Ultimate.
- **P**: Ultimate's own `common` parameter table, in two community dumps that agree: 2019 (fudgepop01/amiibo_research, `research/paramDecoding/common/param/common.xml`) and game version 13.0.4 (PropaSmike/clone_pack_workbench, `clone_pack_gui/data/params/fighter_common.tsv` and `docs/fighter_common_copies_13.0.4.tsv`). Names in `code` are the game's own. The values are exact; what a value does is read from its name and from mod code that uses it.
- **R**: mod source that rebuilds or patches vanilla code. WuBor Patch (WuBoytH/The-WuBor-Patch: `fighters/common/src/status/sub_transitions.rs`, `.../movement/dash.rs`, `.../movement/jump_squat.rs`, `src/system/modules/control.rs`). HewDraw Remix (HDR-Development/HewDraw-Remix: `fighters/common/src/general_statuses/dash.rs`, which keeps the vanilla dash code beside its own, and `turn.rs`). A decompiled vanilla status script (Coolsonickirby/SSBU-Dumped-Status-Scripts, Ryu `DashBack/main_loop.c`). Only the vanilla side is used.
- **C**: the vanilla side of "old → new" lines in the mods' changelogs: [HDR](https://hdr-development.github.io/hdr-website/print.html), [WuBor](https://wuboyth.github.io/The-WuBor-Patch/print.html).
- **D**: the Ultimate decompilation in progress (sbergeron42/ssbu-decomp: `src/app/modules/ControlModule.cpp`, `src/app/modules/FighterControlModuleImpl.cpp`, `src/docs/input_handling.md`). Function names only.
- **M**: the Melee decompilation (doldecomp/melee: `src/melee/ft/fighter.c`, `src/melee/ft/types.h`, `src/melee/ft/kinds/ftCommon/ftCo_AttackS4.c`). Mechanism only. No Melee numbers are used.

**Confidence:** **SURE** = a W page states it for Ultimate, or a P value whose meaning is plain from its name or from mod code that uses it. **LIKELY** = stated for Smash 4 only, a changelog calls it vanilla, or a reading of R code. **UNSURE** = my inference.

---

## Part 1. Rules and numbers

### 1.1 Default controls

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Pro Controller | A attack, B special, X and Y jump, ZL and ZR shield, L and R grab, D-pad taunts, left stick moves, right stick does smash attacks | W /Nintendo_Switch_Pro_Controller | SURE |
| GameCube controller | A attack, B special, X and Y jump, L and R shield, Z grab, D-pad taunts, control stick moves, C-stick does smash attacks | W /Nintendo_GameCube_controller (its standard table; there is no separate Ultimate table) | LIKELY |
| Taunts | Three: up, side (left or right) and down on the D-pad | W controller pages list only "taunts" | LIKELY |
| Remapping | Any action can go on any button. Smash attacks and taunts only fit some buttons | W /Controls | SURE |
| Other settings | Rumble, A+B smash attacks, Stick Jump (tap jump), stick sensitivity (low, medium, high) | W /Controls | SURE (defaults: Part 3) |

### 1.2 The right stick and the options

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Right stick modes | Smash attacks (the default), tilt attacks ("tilt stick") or special moves | W /C-Stick | SURE |
| In the air | The aerial in that direction. It doesn't turn the fighter or change drift, so you can drift one way and attack the other | W /C-Stick | SURE |
| Charge | Holding the right stick holds the smash and charges it. A held smash input counts as a held attack | W /C-Stick | SURE |
| Speed | A right-stick smash comes out 1 frame later than flick + attack. It works by taking over the left stick for at least 1 frame, longer if held instead of tapped | W /C-Stick | SURE |
| Held up or down | In smash mode, holding it up or down leaves a slight vertical stick value while held (it changes aimed specials) | W /C-Stick | SURE |
| Buffered in jumpsquat | A right-stick aerial buffered during jumpsquat takes the left stick's direction. Vanilla can turn it into a neutral air (WuBor patches that out) | W /C-Stick; R | SURE / LIKELY |
| Tilt and special modes | They have a 10-frame right-stick lockout (WuBor removes it; what it blocks isn't described) | R | LIKELY |
| Out of shield | Right stick up = up smash (smash mode) or up special (special mode). Other directions roll or spot-dodge | W /Out_of_shield, W /C-Stick | SURE |
| A+B smash | With the option on, attack + special together give a smash attack | W /Controls, W /Smash_attack | SURE (window: Part 3) |
| Grab button | Works as shield + attack pressed together. Attack while shielding = shield grab. In a run turnaround, grab gives a 1-frame attack press, so an uncharged smash comes out | W /Grab, W /Run | SURE |
| Stick sensitivity | Moves only the smash windows: forward 5 / 6 / 7 frames, up and down 3 / 4 / 5, smash-input side specials 7 / 8 / 9 (low / medium / high). Dash, tap jump, fast fall and platform drop don't change. In P: `dash_s4_frame` 6, `_easy` 7, `_hard` 5; `attack_hi4_flick_y` and `attack_lw4_flick_y` 4, 5, 3. D shows the getter picking one of the three by the setting | W /Control_stick; P; D | SURE |

### 1.3 How the stick is read

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Flick | Each axis counts the frames since the stick left neutral. An action needs the stick past its threshold while that count is inside its window (1.9 note 1) | D (`get_flick_x`, `get_flick_y`, `reset_flick_x`, `reset_flick_y`); M; W /Control_stick ("neutral to the edge within N frames") | LIKELY |
| Dash | x past 0.85 (108) within 2 frames (`dash_stick_x`, `dash_flick_x`) | P | LIKELY |
| Run | Stick past 0.75 (95) (`run_stick_x`) | P | LIKELY |
| Turn | Back past 0.2 (25) turns a standing fighter (`turn_stick_x` −0.2). A run turns at −0.6 (76) (`turn_run_stick_x`) | P | LIKELY |
| Crouch | y ≤ −0.66 (84) (`squat_stick_y`) | P | SURE |
| Tap jump | y ≥ 0.7 (89) within 3 frames (`jump_stick_y`, `jump_flick_y`) | P | SURE |
| Fast fall | y ≤ −0.66 (84) within 4 frames, while falling and not tumbling (`dive_cont_value`, `dive_flick_frame_value`). Fall speed is set straight to fast-fall speed. An aerial cancels it back to normal max fall speed | P; W /Fast_fall | SURE |
| Fast fall from a ledge | −0.85 (108) within 2 frames (`cliff_dive_cont_value`, `cliff_dive_flick_frame_value`) | P | LIKELY |
| Platform drop | y ≤ −0.6875 (87) within 6 frames (`pass_stick_y`, `pass_flick_y`). Never from a shield in Ultimate | P; W /Out_of_shield | SURE |
| Roll | x past 0.7 (89) within 4 frames (`escape_fb_stick_x`, `escape_fb_flick_x`) | P; R (WuBor's buffer code uses them for rolls) | SURE |
| Spot dodge | y ≤ −0.7 (89) within 4 frames (`escape_stick_y`, `escape_flick_y`). HDR's changelog gives −0.75 as an old value; P's −0.7 wins | P; R; C | SURE |
| Shield shift | A slow push while shielding tilts the shield instead of dodging. Holding special or a second shield button locks the shield, so any push only tilts it | W /Shield; W /Super_Smash_Bros._Ultimate | SURE |
| Air dodge direction | Directional when the stick is past 0.66 (84) (`escape_air_slide_stick`) | P | LIKELY |
| Tilts | Side past 0.25 (32) (`attack_s3_stick_x`). Up past 0.25 (`attack_hi3_stick_y`). Down past −0.25 (`attack_lw3_stick_y`). Side tilt and side smash angle up or down past ±0.28 (36) (`attack_s3_stick_dir_hi`/`_lw`, `attack_s4_stick_dir_hi`/`_lw`) | P | SURE |
| Smash attacks | Up and down: y past ±0.72 (91) within 4 frames (`attack_hi4_stick_y`, `attack_hi4_flick_y`, same for `lw4`). Forward: within 6 frames (`dash_s4_frame`). The forward x threshold is not among the named values | P; W /Control_stick | SURE |
| Smash-input side specials | 8 frames per W. P has `special_smash_flick_x` 4, which disagrees | W /Control_stick; P | UNSURE |
| Specials | Side special past x 0.6 (76) (`special_stick_x`); up or down special past y 0.5 (64) (`special_stick_y`) | P | LIKELY |
| Aerials | Neutral air while both axes stay inside 0.4 (51) (`attack_air_neutral_x`, `_y`). Outside that, the stick picks forward, back, up or down | P | LIKELY |
| SDI | 0.7 (89) and 4 frames (`hit_stop_delay_stick`, `hit_stop_delay_flick`) | P | LIKELY |

### 1.4 The buffer

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Tap buffer | A press counts for 9 frames (Smash 4: 10). P: `precede` 7 + `precede_extension` 2. W's Ultimate overview page still says 10; W /Buffer is the specific page | W /Buffer; P | SURE |
| Hold buffer | Holding a button through the end of an action buffers it. It can be pressed as early as you like, but it must still be held when the 9-frame window starts. Example: a smash held in freefall starts charging on landing. Before Ultimate only walking and shielding worked this way | W /Buffer | SURE |
| How long a hold lasts | No limit while held: vanilla keeps setting a held command's lifetime back to 2 (WuBor's patch comment). WuBor caps the hold at 24 frames | R; C | LIKELY |
| Hitlag | Vanilla taps keep aging during hitlag. Only the command-input specials get their own hitlag handling, which WuBor gives to every command | R; C | LIKELY |
| Not buffered | A full-hop aerial. An aerial pressed in jumpsquat always gives a short-hop aerial, even with jump held | W /Buffer | SURE |
| Priority (Smash 4) | Special > shield > attack > jump > stick. A stick input and a button can't be buffered together (so a dash attack or dash grab out of shield is hard to buffer). Ultimate "largely retains" Smash 4's system | W /Buffer | LIKELY |
| Complaints | A held shield gives an air dodge the frame hitstun ends. A held shield and stick give rolls and spot dodges no longer wanted (vanilla keeps the buffered dodge after the stick returns; WuBor cancels it). A shield held for a tech. A held input firing much later (a held jab turning into a neutral air off a ledge). Mods cap or shorten the hold | C; R | LIKELY |

### 1.5 Jumps and short hops

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Jumpsquat | 3 frames for every fighter but one | W /Out_of_shield, W /Short_hop | SURE |
| Short hop | Jump (button or stick) let go during jumpsquat | W /Short_hop | SURE |
| Short-hop attack | Jump and attack pressed together give a short hop with the aerial (the official "short hop attack"). An out-of-shield aerial takes 3 frames plus the aerial's startup. ×0.85 damage (`mini_jump_attack_mul`). P has two leniency values, `attack_jump_mini_attack_enable_frame` 1 and `jump_mini_attack_enable_frame` 2; which press order each covers is not known | W /Short_hop, W /Out_of_shield; P | SURE / UNSURE (leniency) |
| Aerial in jumpsquat | Always a short-hop aerial, even with jump held | W /Buffer | SURE |
| Two jump buttons | Pressed together: a short hop with no attack (update 2.0.0). P (13.0.4) adds `jump_mini_button_frame` 2, probably its window | W /Short_hop; P | SURE / UNSURE |
| Stick jump trade-off | Players turn it off because up tilts and up aerials turn into jumps. Others keep it for up smash and up special out of shield with no jump button | W /Tap_jump | SURE |

### 1.6 Jab and smash charge

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Jab combo | The next hit comes from a press in a window just after the active frames, or from holding attack (Brawl onward) | W /Neutral_attack | SURE |
| Held jab loop | Some jabs ("consecutive") repeat hit 1 while attack is held, until it connects, then go on | W /Neutral_attack | SURE |
| Rapid jab | Started by pressing attack repeatedly during the non-final hits, kept going by holding it. Letting go plays the finisher | W /Neutral_attack | SURE |
| Other presses | In vanilla a tilt, smash or grab press during a jab also continues the jab combo | C (WuBor) | LIKELY |
| Smash charge | Hold attack (or the right stick) at the charge frame. Full charge after 60 frames = ×1.4 damage. Then it can be held 2 s (120 frames) more for no gain, and then it releases (the release is LIKELY). A few smashes: ×1.2 and a 1 s hold; some hold only 30 frames | W /Smash_attack | SURE |

### 1.7 Out of dash, run, jumpsquat and shield

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Initial dash: attacks | No tilt and no shield (W). Forward smash only in dash frames 1–6 (`dash_s4_frame` 6, through a dash-only forward-smash command). After that, attack = dash attack, but not if the stick has dropped below the walk threshold. Also open: up smash (up flick + attack), up and side specials, dash grab, pivot grab (back past 0.6 + grab), jump. Down smash is not on the list. All ground attacks and specials open from dash frame 13 (`dash_enable_attack_frame`) | W /Dash; P; R (HDR's vanilla block, WuBor, Ryu's script) | SURE (W) / LIKELY |
| Initial dash: dodges | Shield held in dash frames 1–5 gives a forward roll (`dash_escape_frame` 5). A back roll in the turn-dash window. Otherwise no shield until the dash ends (HDR and WuBor both list shield-during-dash as their own change) | P; R; C | LIKELY |
| Dash back, re-dash | Turning back works in the first 6 frames of the initial dash (`turn_dash_frame` 5) and again from frame 13 (`retry_turn_dash_frame`). A new forward dash from frame 15 (`re_dash_frame`). A turn dash waits 3 frames before it moves | W /Dash, W /Run; P | SURE / LIKELY |
| Run | Any ground attack can come out of a run, jab and tilts included (before Ultimate only dash attack, up smash and specials). No direct crouch (HDR and WuBor add one) | W /Super_Smash_Bros._Ultimate; C | SURE / LIKELY |
| Run turnaround | Any ground move cancels it and keeps some momentum. Shield is ignored during it. Grab gives a 1-frame attack press | W /Run | SURE |
| Jumpsquat | Up smash (attack with the stick up; no flick needed in vanilla) and up special. An aerial press gives a short-hop aerial. No grab (HDR adds one) | R (WuBor `jump_squat.rs`); C | LIKELY |
| Shield | Jump. Up smash (up flick + attack, or right stick up) and up special straight out, with no drop. Grab (attack while shielding; 4 frames later after shieldstun, `shield_setoff_catch_frame`). Roll and spot dodge by flick. Drop: 11 frames (`guard_off_cancel_frame`), cancellable by up special, up smash or jump but not by grab. Held at least 3 frames (`shield_min_frame`). No platform drop | W /Out_of_shield; W /Techniques_(SSBU); W /Shield; P | SURE |
| Parry | Let go of shield within the 5 frames before the hit (`shield_just_frame`) | W /Shield; P | SURE |

### 1.8 Several buttons, one frame

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Jump + attack | Short-hop aerial | W /Short_hop | SURE |
| Two jump buttons | Short hop | W /Short_hop | SURE |
| Shield + attack | Grab (the grab button is this pair) | W /Grab | SURE |
| Attack + special | A smash attack, when A+B smash is on | W /Controls | SURE |
| Shield + special, or two shields | Shield lock: the stick only tilts the shield | W /Shield | SURE |
| Ground order (vanilla, standing) | jump + attack (short-hop aerial) → item → grab → dodge → special → attack → jump → shield → ground moves (walk, dash, crouch, turn, platform drop). In the shield statuses the first check also takes a grab press as the attack | R (WuBor's copy of `sub_wait_ground_check_common` and `sub_transition_group_check_ground_jump_mini_attack`) | LIKELY |
| Buffer priority (Smash 4) | Special > shield > attack > jump > stick | W /Buffer | LIKELY |

### 1.9 Notes: algorithms and order

1. **The flick counter (M for the mechanism; D for Ultimate's names).** Each axis keeps a count of frames since the stick crossed out of a small neutral zone. Melee sets it to 0 on the crossing frame, adds 1 each frame the stick stays out (capped at 254), and sets it to "none" (254) while the stick is back inside. Melee's forward smash check is: attack pressed this frame, |x| past the smash threshold, and count < window. An action that uses a flick stamps the count "none", so one flick can't fire two actions. Ultimate has the same calls (`get_flick_x`, `get_flick_y`, `reset_flick_x`, `reset_flick_y`). The MVP's `x_age` and `y_age` are this counter starting at 1, so the MVP's `age ≤ window` equals Melee's `count < window`. Ultimate's own compare (< or ≤) is not known. A test against W's "within 6 frames" settles it.
2. **Commands (R, D).** On each press the game turns the button and the stick into command flags in four groups. Group 1 holds jab, the three tilts, the three smashes, grab, the dodges, dash, turn dash, the four specials and more. Group 2 holds, among others, the dash-only forward smash. Group 4 holds the special command inputs. Each flag has its own lifetime. A status opens a set of transitions and checks the flags in a fixed order (1.8). The first open one fires, and the status change usually clears the buffer. A flag names the move with its direction, so a buffered attack seems to keep the direction it was pressed with (UNSURE: read from the design, not tested).
3. **Lifetimes (P, R).** A tap lasts `precede` 7 + `precede_extension` 2 = 9 frames. While its button stays held, vanilla keeps resetting the flag's lifetime, so it waits as long as the button is held. In hitlag only group 4 is handled differently. `just_shield_precede_extension` 20 suggests a longer buffer after a parry (UNSURE).
4. **Short hop.** The standing check looks for jump + attack first (1.8). With both there, the fighter goes into a short hop whose aerial starts as it leaves the ground. An aerial press during jumpsquat does the same. These aerials deal ×0.85.
5. **Melee for comparison (M).** Melee keeps separate jab-2, jab-3 and rapid-jab input windows. Ultimate's numbers win wherever the two differ.

---

## Part 2. Where docs/MVP.md differs

Already the same as Ultimate: the 9-frame tap buffer (§4.5); the 6- and 4-frame smash windows (§2.3, §3.3); forward smash in the first dash frames (§2.3 rule 4); jump + attack, and an attack pressed in jumpsquat, give a short-hop aerial (§2.3); jump out of shield with no drop (§2.4); no shield in the initial dash (§2.4); shield minimum 3 and drop 11 (§3.3); a held shield comes up on the first free frame (§2.4, §4.5).

| § | MVP says | Ultimate does | Conf. |
|---|---|---|---|
| 2.2 | Shield on LB, RB; grab on LT, RT | Shield on the triggers (ZL, ZR; GameCube L, R), grab on the bumpers (L, R; GameCube Z). The MVP has them swapped | SURE |
| 2.2, 1.2, 1.3 | No right stick ("right-stick smash" is later). Its own SMASH key (U, Numpad 4) and SMASH input bit | Right stick does smash attacks by default (aerials in the air; holding it charges), or tilts, or specials. There is no smash button; the nearest is the A+B smash option | SURE |
| 2.2 | Jump only on buttons; up on the stick never jumps | Stick Jump: up to 0.7 (89) within 3 frames jumps. It's an option; its default wasn't confirmed | SURE (default UNSURE) |
| 2.2, 2.3 | X and Y are two jump buttons, with no rule for pressing both | Both together = a short hop with no attack (2.0.0) | SURE |
| 2.2 | Taunt: D-pad up | D-pad up, side and down: three taunts | LIKELY |
| 2.3 rules 3, 4 | HARD = 100 (0.79) for smash flicks | Up and down smash: 0.72 (91). Forward: threshold not found | SURE |
| 2.3 rules 5, 7 | Up and down tilts past PUSH 64 (0.50); side tilt on any push past 24 | Every tilt at 0.25 (32) | SURE |
| 2.3 air table | Up or down aerial past PUSH (0.50); forward or back air on any push past 24 | Neutral air while both axes stay inside 0.4 (51); a direction outside it | LIKELY |
| 2.3, 3.3 `flick` | One flick for dash, fast fall and drop: HARD within 3 frames (COMBAT §6) | Per action: dash 0.85 (108) in 2; fast fall −0.66 (84) in 4; platform drop −0.6875 (87) in 6; roll and spot dodge 0.7 (89) in 4; tap jump 0.7 in 3 | SURE |
| 2.4, 4.3 air dodge | Directional when an axis is past PUSH (0.50) | Past 0.66 (84) | LIKELY |
| 2.2 gentle stick, 2.3 | Shift = 90 (0.71); "Shift + S is a crouch, not a drop" | With Ultimate's thresholds 0.71 also drops through a platform (0.6875 in 6), spot-dodges and rolls (0.7 in 4) and tap-jumps (0.7 in 3). 84 to 87 (0.66 to 0.685) keeps Shift + S a crouch with no drop, dodge or tap jump; it still fast-falls, as any crouch-deep push does in Ultimate | SURE (arithmetic) |
| 2.3 rules 2, 5, 6; 4.4 DASH | DASH: "yes (same as RUN)": up and down tilts, dash attack, smashes; the U key gives a forward smash at any dash frame | Initial dash: no tilts; forward smash only in its first 6 frames; up smash yes; down smash not on the list; attack = dash attack (none if the stick fell below walk); jab and tilts only from dash frame 13 | SURE (no tilts) / LIKELY |
| 2.3 rule 6; 4.4 RUN | RUN: up and down tilts, dash attack, smashes; no jab, no side tilt | Any ground attack comes out of a run, jab and side tilt included. Which input gives which (and whether through the skid) wasn't confirmed | SURE / UNSURE |
| 2.3 jab | "Holding the button does not repeat" | Holding attack continues the combo; "consecutive" jabs repeat hit 1 while held; rapid jab: mash to start, hold to keep it going, let go for the finisher | SURE |
| 2.3 charge, 3.3 `charge_max` | Releases by itself at 60 frames | Full at 60, then can be held 120 frames more for no gain | SURE |
| 2.3 short hop; 4.4 JUMPSQUAT | In jumpsquat any Attack press waits and becomes a short-hop aerial; nothing else | Attack with the stick up gives an up smash (no flick needed). Up special also comes out | LIKELY |
| 2.3 chord rule | For 3 frames, a later stick push restarts `jab1`, a held `fsmash`, `nair` or a neutral air dodge as another move | No such rule found: an invented stand-in (PLAN §3 rules those out). Ultimate's own slack: the flick windows (direction first, then attack) and the 1–2-frame jump + attack window | UNSURE (absence) |
| 2.3 chord row DASH; 2.4; 4.4 DASH | DASH + Shield gives a forward roll in the first 3 frames | Shield held in dash frames 1–5 (`dash_escape_frame` 5). A back roll in the turn-dash window | LIKELY |
| 2.4 shield comes up | Stick at HARD sideways or down rolls or spot-dodges, with no age limit | Needs a flick: 0.7 reached within 4 frames | LIKELY |
| 2.4 in shield | "A new push to HARD" rolls or spot-dodges, however slow | A flick (0.7 within 4) dodges. A slower push only tilts the shield. Holding special or both shields locks dodges out | SURE |
| 2.4 table; 4.4 SHIELD | "Out of shield there is only jump, roll, spot dodge, or the 11-frame drop"; Attack in SHIELD: "no" | Also up smash (up flick + attack, or right stick up) and up special, with no drop, and the grab (attack while shielding; 4 frames late after shieldstun). The drop can be cancelled by up special, up smash or jump | SURE |
| 4.4 order | Ground: Jump, Shield, Smash, Attack, drop, movement. Air: Jump, Shield, Smash or Attack, fast fall, drift | Ground (vanilla code): jump + attack, item, grab, dodge, special, attack, jump, shield, movement. Smash 4's buffer: special > shield > attack > jump > stick. Both put a dodge and an attack ahead of a lone jump. Air order: Part 3 | LIKELY |
| 4.5 | Presses only: "Holding does not re-press" | Hold buffer: a held button waits as long as it's held (so a held shield air-dodges the frame hitstun ends). PLAN §3 already asks for it; PLAN §3.6 still says presses only | SURE |
| 4.5 | In hitlag "ages do not grow" | Taps keep aging in hitlag; only the command-input specials are handled differently | LIKELY |
| 2.3 intro | The move is chosen from the stick when the buffered press is used | The flags are made on the press frame with their direction, so a buffered attack seems to keep the press-frame direction | UNSURE |
| 3.3 | The stick thresholds are fixed constants; COMBAT §6 says Ultimate's "aren't published" | Most are in P (1.3). The sensitivity setting (low, medium, high) moves the smash windows by 1 frame | SURE |

---

## Part 3. Not found

- The defaults of Stick Jump and A+B smash (from memory, Stick Jump on and A+B off; not confirmed).
- Ultimate's stick dead zone, its walk threshold, and the forward-smash x threshold. P has unnamed entries (0.85, 0.8, 0.8, 0.6) next to the dash values.
- How a diagonal is split between side, up and down for tilts, smashes, aerials and specials (axis against axis, or angle sectors).
- The air order: jump, air dodge, aerial, special and fast fall on one frame.
- The exact flick compare (< or ≤). The meaning of `attack_jump_mini_attack_enable_frame`, `jump_mini_attack_enable_frame`, `jump_mini_button_frame`, `special_smash_flick_x`, `just_shield_precede_extension` and `jump_no_aerial_frame`.
- The A+B smash timing window, and what the 10-frame right-stick lockout blocks.
- Jab continuation windows (they are per move), and how many presses start a rapid jab.
- Whether a buffered attack keeps the stick direction of its press frame (the design says yes; not tested).
- How "any ground attack out of a run" works: from the run itself, or from the skid when the stick is let go.
- How long a held command lasts after its button is let go.

Not checked: Joy-Con layouts, ledge inputs, tech inputs, command-input specials, item throws, and Melee code past the flick counter.
