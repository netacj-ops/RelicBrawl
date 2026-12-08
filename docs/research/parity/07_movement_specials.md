# Parity 07: movement and specials (what Ultimate does)

Research only. Units: **u** = Ultimate unit, **px** = u × 2.092, **sub-px** = px × 256, so 1 u/f = 535.6 sub-px/f; **f** = frame. Stick values are Ultimate's (−1 to 1, down is negative), with the MVP's /127 value in brackets. Frame numbers are Ultimate's (first frame = 1); the MVP's `state_frame` is one lower. Per-fighter values are the median of the 83 `fighter_param` entries, with the most common value and its count where that says more.

**Sources**

- **P**: Ultimate's vanilla parameter tables as dumped by the community: `common` (the same table 01 uses), `fighter_param` (83 entries) and `fighter_param_motion`, with names from a hash-to-name list. Values are exact. What a value does is read from its name unless another source shows it.
- **W**: SmashWiki pages Dash (Run redirects there), Dashdance, Dash-canceling, Pivoting, Fox-trotting, Reverse aerial rush, Turn, Crouching, Crawling, Teeter, Jump, Double jump, Fast fall, Tumbling, Lag (landing lag), Helpless, Platform, Shield drop, Footstool jump, B-reversing, Counter, Counterattack, Projectile, Reflection.
- **R**: mod code that rebuilds vanilla status scripts. WuBor Patch (dev branch, common statuses `dash`, `run`, `run_brake`, `turn`, `turn_run`, `squat`, `pass`, `landing`, `fall`, `jump`, `tread_jump`, `tread_fall`, `attack_air`, plus `sub.rs` and `sub_fighter.rs`). HewDraw Remix (pre-release: `control.rs`, a rebuild of the control energy; `crawl.rs`; `jumps.rs`; one status setup in `chrom/special_lw.rs`). Lines the mods mark as their own, and their changed values, are ignored.
- **C**: the vanilla side of the mods' changelogs (HDR's movement section: "X instead of Y" lines give vanilla's Y; additions it lists as new show what vanilla lacks).
- **D**: Ghidra output of Ultimate's vanilla per-fighter status scripts (Coolsonickirby/SSBU-Dumped-Status-Scripts, `lua2cpp_marth`: `SpecialLw`, `SpecialLwHit`, `SpecialHi`). Mechanism only.
- **M**: the Melee decompilation (doldecomp/melee, `src/melee/ft/kinds/ftMars/ftmarsspeciallw.c`). Used once, for how a counter notices a hit. No Melee numbers are used.

**Confidence:** **SURE** = a source states it for Ultimate (a P value, a W statement about Ultimate, a D script). **LIKELY** = stated for Smash 4 or for "Brawl onward", the vanilla side of a changelog, or read from rebuilt vanilla code (R). **UNSURE** = my inference. "Not found" is said plainly.

**Covered elsewhere, not repeated:** stick thresholds, flick windows and the buffer (01 §1.3 to 1.5); what each ground state allows, in detail (01 §1.7); air dodges and wavelanding (03 §1.10); ledge grab, snap and edge cancel (06); clanking (09 §1.2); tumble landings and teching (05).

---

## Part 1. Rules and numbers

### 1.1 Thresholds this doc uses (full list in 01)

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Walk | x past 0.18 (23) (`walk_stick_x`) | P | LIKELY |
| Dash | x past 0.85 (108) within 2 f (`dash_stick_x`, `dash_flick_x`) | P | LIKELY |
| Run, and dash into run | x at 0.75 (95) or more (`run_stick_x`) | P, R | LIKELY |
| Standing turn | Back past −0.2 (25) (`turn_stick_x`) | P | LIKELY |
| Run turnaround, pivot grab | Back past −0.6 (76) (`turn_run_stick_x`) | P, R | LIKELY |
| Crouch | y at −0.66 (84) or lower (`squat_stick_y`) | P | SURE |
| Crawl | In a crouch, x from 0.38 (48) up to 0.6 (76) for full speed (`squat_f_stick_x_min` / `_max`; `squat_b_...` mirrored) | P, R (HDR `crawl.rs`) | value SURE, use LIKELY |
| Platform drop | y at −0.6875 (87) or lower within 6 f (`pass_stick_y`, `pass_flick_y`) | P | SURE |
| Fast fall | y at −0.66 (84) or lower within 4 f. Right after leaving a ledge: −0.85 (108) within 2 f | P, R | SURE / LIKELY |
| Specials | Side past x 0.6 (76); up and down past y 0.5 (64) (`special_stick_x`, `special_stick_y`) | P | LIKELY |
| Back-jump animation | x back past 0.125 (16) at take-off (`jump_neutral_x`) | P, R | LIKELY |

### 1.2 Walk and the standing turn

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Walk target speed | `walk_speed_max` × abs(x), so full walk speed only at full stick. Median 1.134 u (most common 1.208) | P; R (HDR `control.rs`) | value SURE, formula LIKELY |
| Walk acceleration | Per frame `walk_accel_add` × sign(x) + `walk_accel_mul` × x. Medians 0.105 and 0.15: 0.255 u/f² (137 sub-px) at full stick, 0.132 at the walk threshold | P; R | LIKELY |
| Slowing down | `ground_brake` × `run_brake_brake_mul` (1). Median 0.107 u/f² (most common 0.116) | P; R | LIKELY |
| Standing turn | A back push past −0.2 starts a Turn. The facing flips after `turn_frame` 1. At its start the Turn locks walking, dashing, turning again and rolls; attacks, specials, grabs, shield, spot dodge and jump stay open. Speed changes at the walk rate × `turn_speed_mul` 0.3 | R (WuBor `turn.rs`, HDR `control.rs`); P | LIKELY |
| Dash out of a turn | A flick past 0.85 away from the old facing within 2 f (4 f if the turn came from a dash) marks the turn. If the stick is still past 0.85 that way, the turn becomes a dash | R | LIKELY |
| Jump during a turn | A jump that starts before the flip still flips the facing | R (`sub_exit_turn`) | LIKELY |

### 1.3 Initial dash, dash back, pivots

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Dash speed | `dash_speed`, median 1.936 u. Most initial dashes got much faster than in Smash 4 | P, W /Dash | SURE |
| Speed during the dash | W: the fighter reaches dash speed at once, then traction or run acceleration move it toward run speed. R: the dash runs on the run energy (target `run_speed_max` × abs(x), accel `run_accel_add` + `run_accel_mul` × abs(x), brake `ground_brake`). While the dash counter is under `dash_speed_keep_frame` (6) it neither accelerates nor brakes, so the speed is held; at 6 it sets the speed to `dash_speed` again, then eases | W, R (HDR), P | W SURE; the hold LIKELY |
| Speed cap | 3 u/f for the whole initial dash (`ground_speed_limit` 3) | W /Dash, P | SURE |
| Dash back start | A dash back stands still for 3 f before it moves (HDR cuts it to 2), 2 f more than a forward dash | C; W /Dash ("2 frames of startup") | SURE (W) / LIKELY (3) |
| Dash-back windows | Frames 1 to 6 (`turn_dash_frame` 5 counts down), and again from frame 13 (`retry_turn_dash_frame`), which also reopens the standing turn and the back roll | W /Dashdance; C; P; R (dash per-frame process) | SURE |
| Dashing again forward | From dash animation frame 15 (`re_dash_frame`). W: frame 15 for everyone, so any fighter can dash back and forth without a skid while the run has not begun | W, P, R | SURE |
| Dash into run | When the run transition is open and x ≥ 0.75 forward. If the dash animation ends first: Wait, no skid. Dash length is per fighter | R | LIKELY; the opening frame not found |
| Dash out of a landing | The dash animation starts at its own frame 6 | R (not marked as a mod change) | LIKELY |
| What the dash allows | As 01 §1.7: no tilts, no shield. Forward smash only while the dash counter is under `dash_s4_frame` 6. Up smash, up and side specials, dash attack, dash grab, pivot grab and jump from the start. Jab, the other ground attacks, neutral and down specials from frame 13 (`dash_enable_attack_frame`). Shield gives a forward roll until the dash counter reaches 5 (`dash_escape_frame`; frames 1 to 4 or 5, the off-by-one not checked); a back roll in the dash-back windows. Dash attack is barred once x falls below a walk-size threshold | W, P, R | SURE (W) / LIKELY |
| Crouch, platform drop | Not out of the dash itself (WuBor marks its crouch out of dash as its own). Both open with everything else at the dash animation's cancel frame | R | LIKELY |
| Dash out of a skid | Attacks, grabs and dodges stay barred until `run_brake_attack_escape_frame` (4) frames after the skid began, frames spent skidding included | R, P | LIKELY |
| Perfect pivot | Removed in Ultimate with the new dash system. The pivot grab remains | W /Pivoting | SURE |
| Pivot at the end of the dash | A pivot dash still works at the end of an initial dash, tightly timed, with the 2 extra startup frames of a dash back | W /Dash | SURE |
| Foxtrot | Much stronger than before because of the faster initial dashes | W /Fox-trotting | SURE |

### 1.4 Run, skid and run turnaround

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Run speed | Target `run_speed_max` × abs(x): median 1.705 u (most common 1.76). Accel `run_accel_add` + `run_accel_mul` × abs(x): medians 0.044 and 0.110 | P; R | value SURE, formula LIKELY |
| Straight out of a run | Short-hop aerial (jump + attack), pivot grab, dash grab, shield, specials, up smash, dash attack, jump, run turnaround, skid (N2) | R (WuBor `run.rs`) | LIKELY |
| No crouch from a dash or run | Neither the initial dash nor the run cancels into a crouch. HDR lists "crouch out of run" as its own addition (WuBor adds one too). The skid offers a crouch only at its cancel frame | W /Dash-canceling, C, R | LIKELY |
| Any ground attack out of a run | Built in: a full run cancels into any attack, jab, tilts and down smash included. Not the initial dash | W /Dash-canceling (also 01) | SURE |
| Skid (RunBrake) | Starts when abs(x) drops below 0.75. At once: jump, short-hop aerial, up smash, dash attack, specials. Grabs, dodges and ground attacks are checked too, behind per-frame gates: `run_brake_attack_dash_frame` 1, `run_brake_attack_escape_frame` 4, `run_brake_dash_frame` 7 (a new dash; HDR's changelog calls vanilla's lockout 5 f). Everything at its cancel frame. Ends in Wait, or a teeter if it ends at an edge. W's series-wide text (Smash 4 examples) is narrower: jump, item pickup, specials in the first frames | R (WuBor `run_brake.rs`), P, C, W /Dash | LIKELY; the gates UNSURE |
| Skid length | Per fighter, and longer from a higher speed | W /Dash (all games) | LIKELY |
| Skid into turnaround | While a flag allows it, back past −0.6 gives the run turnaround | R | LIKELY |
| Run turnaround: facing | Flips on frame 1 (`turn_run_frame` 1). A jump right away goes backward and keeps the run's momentum (RAR). A RAR also works in nearly any part of the initial dash | P, W /Reverse_aerial_rush | SURE |
| Run turnaround: speed | W: the speed first jumps to the initial dash speed in the old direction, then accelerates the other way (so a high dash speed makes the turn clunkier). R: brakes at `ground_brake`, doubled (`turn_run_stop_brake_mul` 2) under a condition read from the ground module; then run-accelerates the other way | W /Dash (series-wide), R (HDR), P | LIKELY; the ×2 condition UNSURE |
| Run turnaround: actions | At once: jump, up smash, back roll, item throw, and the pivot grab for its first 4 f (`catch_turn_frame` 4). Specials, grabs and ground attacks are off at its start. W: every ground move can cancel it and keeps some momentum. Shield input is ignored; a grab press counts as a 1-frame attack press | R (WuBor `turn_run.rs`), P, W /Dash | SURE (W); reopening frames UNSURE |
| Double traction | `stop_over_speed_brake_mul` 2: by its name, braking doubles while stopping above some speed. HDR extends vanilla's "double traction" to idle, crouch, jab, tilts, smashes and special-fall landing, so vanilla uses it in fewer states. Which states and which speed: not found | P, C | UNSURE |

### 1.5 Crouch, crawl, teeter

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Crouch | y at −0.66 or lower from standing or walking, and at the end of a skid. In a crouch: attacks, specials, grabs, shield, jump; turning is off | P, R (WuBor `squat.rs`) | LIKELY |
| Crawl | Only 22 of 83 fighters (`squat_walk_type`). Most crawl 0.7 u/f forward, 0.5 back. Any ground option comes straight out of a crawl (Smash 4 onward). Acceleration comes from the walk values scaled to the crawl speed | P, W /Crawling, R (HDR `crawl.rs`) | SURE / LIKELY |
| Teeter | Walking slowly toward an edge stops there and teeters; the fighter walks off only past a stick threshold (not found). Landing near an edge does not start it; a run goes off. Any action ends it; whether the edge can be grabbed doesn't matter | W /Teeter (all games) | LIKELY |
| Teeter after a skid | A skid that ends at an edge teeters | R | LIKELY |

### 1.6 Jumps and jump momentum

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Jumpsquat | 3 f (82 of 83, `jump_squat_frame`) | P | SURE |
| Full hop's fast start | The first frames of a full hop are sped up (new in Ultimate); a softhop disables it. `jump_initial_frame` 4 | W /Jump, P | SURE |
| Ground jump, horizontal | Uses the stick, the ground speed and per-fighter `jump_speed_x` (median 0.95), `jump_speed_x_mul` (0.8 for 47 of 83) and a cap `jump_speed_x_max` (median and most common 1.3 u = 696 sub-px, above the 1.071 drift maximum). HDR replaces vanilla's stick read and cap inside the jump code, which shows both are used. W disagrees with itself on momentum: Dash-canceling says only Melee carries dash momentum into a jump; RAR says a RAR keeps the run's momentum | P, R (HDR `jumps.rs`), W | UNSURE (formula) |
| After take-off | Air drift takes over (1.7). A speed above the drift maximum is not cut; it decays at `air_brake_x` | R | LIKELY |
| Double jump, horizontal | Set from the stick (HDR hooks vanilla's stick read in the double-jump code), with `jump_aerial_speed_x_mul` 0.9 (48 of 83) or 1.0 (22); 0 for 4. The formula was not found | P, R | UNSURE |
| Double jump and facing | Most fighters cannot turn around with a double jump | W /Double_jump | LIKELY |

### 1.7 Air drift and fast fall

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Drift | Per frame: accel `air_accel_x_add` × sign(x) + `air_accel_x_mul` × x (medians 0.01 and 0.065); target `air_speed_x_stable` × abs(x) (median 1.071, most common 1.208). Stick at rest, or speed above the target: brake `air_brake_x` (median 0.01, most common 0.015) | P; R (HDR `control.rs`) | LIKELY |
| Caps | Drift is capped at 2.5 u/f (`air_speed_x_limit`). Outer limits on the air control speed: 100 sideways (`common_air_speed_x_limit`), 15 up and 100 down (`air_speed_up_limit`, `air_speed_down_limit`) | P, R (HDR `control.rs`) | LIKELY |
| Gravity, fall speed | `air_accel_y` median 0.09; `air_speed_y_stable` median 1.6 | P | SURE |
| Fast-fall speed | `dive_speed_y` median 2.528. For most fighters 1.6 × their fall speed | P, W /Fast_fall | SURE |
| Fast fall effect | Gravity is ignored: fall speed is set straight to fast-fall speed until landing, a hit or a jump | W /Fast_fall | SURE |
| Fast fall test | Not already fast falling; not in a launch state; air control on; moving down; the stick at −0.66 or lower and moving down, within 4 f; current fall slower than fast-fall speed (N6) | R (WuBor `sub.rs`), P | LIKELY |
| An aerial ends a fast fall | Starting an aerial sets fall speed back to the normal maximum (Smash 4 and Ultimate). A new fast fall can follow | W /Fast_fall | SURE |
| A special ends a fast fall | The same for the four specials: they are in vanilla's status-end list. WuBor removes aerials from that list and adds air dodges, marking them as new | R (`sub_fighter.rs`) | LIKELY |
| Tumble | No fast fall while tumbling (Smash 64 and Melee allowed it) | W /Tumbling, /Fast_fall | LIKELY |
| Hitstun | Launch states are excluded by name. In other hitstun the air control is off, so no fast fall until hitstun ends | R | UNSURE (the second half) |

### 1.8 Landing

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Light and heavy | A light landing costs 2 f. A heavy one costs 2 to 6 f, per fighter, and happens once the fighter has fallen at top fall speed for a fighter-specific time (Brawl onward). So landing near a jump's peak tends to be quicker than landing from a fast fall | W /Lag | LIKELY |
| The parameters | `landing_frame_light` 1 (82 of 83), `landing_frame` 3 (67; 4 for 11), `landing_heavy_frame` 4 (43) or 7 (23). Which is the lag and which the time at top speed was not traced | P | values SURE, meaning UNSURE |
| Aerial landing lag | Per aerial (`landing_attack_air_frame_n` median 9, and `_f`, `_b`, `_hi`, `_lw`). The landing animation is played at the speed that makes it last that long, and landing cancel is barred | P, R (WuBor `attack_air.rs`, `landing.rs`) | SURE / LIKELY |
| Auto-cancel | Landing while the aerial's landing-lag flag is off gives the normal landing, and it is a heavy one | W /Lag | LIKELY |
| Air dodge landing | 10 f neutral; 10 to 20 f directional (03) | P, W | SURE / LIKELY (03) |
| Special-fall landing | Set by each move (1.11) | D | SURE |
| Edge cancel | Never for aerials, special-fall landings or air dodges (06) | W | SURE |

### 1.9 Platforms

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Drop | −0.6875 within 6 f, from standing, walking or crouching. Not from the run, the run turnaround or the early dash: those states open only named actions (HDR lists drops from the run, the initial dash and wavelands as its own addition). The dash gets the full set at its cancel frame | P, R, C | LIKELY |
| Just after the drop | The drop state keeps down smash (y at −0.72 or lower and attack), down special and jump for its first 2 f (`pass_to_ground_attack_frame`), then it is a normal fall | R (WuBor `pass.rs`), P | LIKELY |
| Shield drop | Removed in Ultimate | W /Shield_drop | SURE |
| Falling through | Holding down while coming down onto a soft platform passes through it (Melee onward). Not during aerials or most specials; multi-jumpers not during their midair jumps. Tumbling fighters fly up through soft platforms but land on them from above | W /Platform, /Double_jump | LIKELY |
| Waveland | An air dodge into the ground keeps 0.85 × its horizontal speed, at most 2.0 u/f, then traction; it stops at edges (03 §1.10) | P, W | SURE |

### 1.10 Footstool

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Where | Jump pressed above another fighter, inside a box over his head: `tread_range_w` median 7, `tread_range_h` 6, `tread_range_add_w` / `_add_h` 2, `tread_range_offset_y` 1. Teammates only with friendly fire on. A fighter hanging on a ledge can be stepped on: he doesn't fall, the jump is lower | P, W /Footstool_jump | values SURE, geometry UNSURE |
| Per state | Each state declares how a footstool treats it (`FIGHTER_TREADED_KIND_*`, for example "no reaction"). A footstool can't interrupt a move in progress: the victim carries on (the "phantom footstool") and the jumper's jump is always full height. The rebuild skips the short-hop check when its no-reaction flag is set | W /Footstool_jump, R | SURE (W) / LIKELY (code) |
| The jumper | A jump that can be short: the button released early, or for a stick jump the stick under 0.75 (`jump_neutral_y`). Aerials, specials and item throws allowed; `tread_attack_frame` 8 looks like when aerials open. `tread_jump_speed_y_mul` 1.3 and `tread_mini_jump_speed_y_mul` 0.7 for all 83 | R (WuBor `tread_jump.rs`), P | LIKELY; what 1.3 and 0.7 scale UNSURE |
| Lockouts | No footstool for 8 f after one (`tread_jump_disable_frame`), and for 16 f after an attack ends (`tread_jump_disable_frame_after_attack`) | P, W | SURE |
| Intangible | 4 f once the footstool becomes a normal jump (`tread_jump_after_xlu_frame`; WuBor comments this vanilla line out) | P, R | LIKELY |
| Repeats | 2 to 6 in a row, fewer for fast fallers; each rebound about half the last. `tread_jump_speed_dec` 0.75 and `tread_jump_speed_limit` 0.5 probably do this | W, P | SURE (W) / UNSURE (P) |
| Victim on the ground | Frozen briefly in an animation | W | SURE |
| Victim in the air | Tumbles a set distance (TreadFall). Can tech (new in Ultimate). Landing without a tech: knockdown. Other actions after `tread_fall_recovery_frame` (median 36, range 27 to 45) | W, R (WuBor `tread_fall.rs`), P | SURE / LIKELY |
| Damage, credit | None; a fall it causes is credited to the jumper | W | SURE |

### 1.11 Rules shared by specials

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Which special | Side past x 0.6, up and down past y 0.5 (01) | P | LIKELY |
| Turnaround special | Back just before the special: the fighter turns, then does it. On the ground out of a full run: new in Ultimate | W /B-reversing | SURE |
| B-reverse | Back within 4 f after the special input: facing and horizontal momentum both flip | W | SURE |
| Wavebounce | Both: momentum flips, facing ends as it was. Possible on the ground in Ultimate | W | SURE |
| Per move | Some specials can't be B-reversed; a few turn themselves instead | W | SURE |
| In code | A special's state declares a `START_TURN` attribute in its setup (R). That this is what allows the turn at its start is my reading | R | UNSURE |
| Fast fall | Starting a special ends a fast fall (1.7) | R | LIKELY |
| Soft platforms | Most specials can't fall through them during the move | W /Platform | SURE |
| Special fall | Until it lands, grabs a ledge, is hit or is KO'd, the fighter can only drift, fast fall and grab a ledge; holding down passes soft platforms. As the move ends it sets: its landing lag (`LANDING_FRAME`), no landing cancel, and a drift-cap multiplier for the fall (`FALL_X_MAX_MUL`). A move can enter special fall early: Marth's once a script flag (`TRANS_MOVE`) is on and he is moving down; some moves on touching a platform, and holding down through a soft platform makes the fighter helpless before the move ends | W /Helpless; D (`SpecialHi` `main_loop`, `end`) | SURE |
| Ledge check per move | Each state names its ledge check: none, only while moving down, or always, each with an option to grab from behind | R (constants in mod status setups), 06 | LIKELY |
| Edge cancel | Only a short list of specials (06) | W | SURE |

### 1.12 Counters

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| Trigger | A blockable attack that touches the counter in its window is blocked (no shield damage) and the user strikes back. Grabs and unblockable attacks are not countered. Nothing happens if the user is invincible at that moment | W /Counterattack | LIKELY |
| Values | Countered damage × a multiplier, then a minimum, then a maximum. The sword counters 1.2× or 1.35×, 8 to 50 %; across all counters 1.2× to 1.6×, minimums 8 to 14 %, and every listed cap is 50 % | W /Counterattack, /Counter | SURE |
| In the code | The hit state's setup: power = stored attack power × a parameter, raised to a minimum parameter, then capped by one of two parameters. A flag picks the cap; by its name it marks whether the countered attack came from an enemy | D (`SpecialLwHit/init.c`) | SURE (shape) / UNSURE (the flag) |
| Detection | Ultimate: the counter's own state scripts (init, exec, main, end) contain no hit check, so the switch to the hit state comes from outside them; not traced. Melee: the move turns on a shield-like collider with a callback; a hit on it runs the callback, which stores the damage, restores the facing and enters the counter-hit state | D; M | Ultimate not found; Melee SURE |
| Intangibility | Smash 4: every counter has invincibility in the first frames after it triggers. Ultimate: not found | W /Counter | LIKELY (Smash 4) |

### 1.13 Projectiles

| Rule | Ultimate | Source | Conf. |
|---|---|---|---|
| What counts | An attack that leaves the user, is no longer fully under his control and has a hitbox. Most can be reflected, many absorbed | W /Projectile | SURE |
| Owner | A reflected projectile changes owner, and every rule that depends on the owner then applies to the reflector | W | SURE |
| Hitlag | A projectile hit freezes the target but not the user (amounts: 02) | W /Projectile | SURE |
| Soft platforms | Projectiles and items pass up through soft platforms but not down | W /Platform | LIKELY |
| Reflection | Most reverse. Most reflectors raise damage and speed and may change the remaining lifespan (per reflector). A projectile disappears after its 7th reflection (Smash 4 and Ultimate) | W /Reflection | SURE |
| Clanking | 09 §1.2: against a grounded attack, the 9 % rule; an aerial freezes and carries on; against another projectile the weaker breaks, and the stronger too unless it is 9 % stronger; transcendent ones never clank | W (09) | SURE |
| Lifetime | Per projectile. No shared rule found | | Not found |

### 1.14 Algorithms and order of operations

**N1. The dash, each frame** (WuBor's rebuild without its own lines; LIKELY).
Per-frame process first: the dash counter goes up by 1. At `dash_s4_frame` (6) the forward smash closes. The dash-back timer (5) counts down; at 0, dash back and back roll close. The retry timer (13) reopens turn, dash back and back roll. The attack timer (13) opens the ground specials and ground attacks. Dash attack closes if x falls below a walk-size threshold. Then the checks, first match wins:
1. In the air: Fall.
2. At the dash animation's cancel frame: everything a standing fighter can do.
3. Jump and attack together: short-hop aerial.
4. Item throws; pivot grab (back past −0.6 and grab); dash grab.
5. Shield group (in vanilla only the forward-roll window), command specials, ground specials.
6. Forward smash (the dash-only smash command, while still open).
7. Dash attack on an attack press; then the ground-attack group (open from frame 13).
8. Dash back (inside its windows); turn.
9. A new forward dash (animation frame 15 on).
10. Jump.
11. Run, if the run transition is open and x ≥ 0.75 forward.
12. Animation over: Wait. Otherwise stop at walls.

**N2. The run, each frame** (R `run.rs`; LIKELY): 1. In the air: Fall. 2. Jump + attack. 3. Items. 4. Pivot grab. 5. Dash grab. 6. Shield. 7. Ground specials. 8. Up smash. 9. Attack: dash attack. 10. Jump. 11. Back past −0.6, once a run timer has run out: run turnaround. 12. abs(x) under 0.75: skid. 13. Walls.

**N3. The skid, each frame** (R `run_brake.rs`; LIKELY): 1. In the air: Fall. 2. At its cancel frame: everything. 3. Jump + attack. 4. Items. 5. Grab, dodge or special group, as gated. 6. Ground attacks. 7. Dash attack. 8. Jump. 9. Back past −0.6 while allowed: run turnaround. 10. A new dash, once open. 11. At the end: teeter if at an edge, else Wait.

**N4. The run turnaround** (R, W; LIKELY). On entry: turn timer 1, so the facing flips on frame 1; store the speed (W: set to the initial dash speed in the old direction); specials, items, grabs and ground attacks off; jump, up smash, back roll, item throw and the pivot grab (4 f) on. Each frame: brake (doubled in the condition above), then accelerate the other way. When the speed is at run speed or more and the stick's accel beats the brake, the rebuild accelerates by accel minus brake with no target.

**N5. The standing turn** (R; LIKELY). On entry: all ground groups on; turn, dash, walk and rolls off. Each frame: the turn timer counts down; at 0 the facing flips. A dash flick away from the old facing (0.85 within 2 f, 4 after a dash) sets the dash flag. Then: flag set and the stick still past 0.85 that way: Dash.

**N6. The fast fall test** (R, WuBor's rebuild of `sub_is_dive`, in order; LIKELY):
1. Already fast falling: no.
2. In DamageFly, DamageFlyRoll, DamageFlyMeteor, the three DamageFlyReflect states or SavingDamageFly: no.
3. Air control off or paused: no.
4. Vertical speed 0 or upward: no.
5. Pick −0.66 within 4 f, or −0.85 within 2 f right after a ledge.
6. The stick above it, or its flick count at or past the window, or the stick not moving down: no.
7. Yes if the current fall is not already faster than fast-fall speed.

On yes, fall speed = fast-fall speed. If the state then changes to an aerial or a special while fast falling, fall speed = the normal maximum and the fast fall ends.

**N7. Air drift, each frame** (R, HDR `control.rs`; LIKELY): accel = `air_accel_x_add` × sign(x) + `air_accel_x_mul` × x; target = `air_speed_x_stable` × abs(x). Below the target: speed grows by the accel, not past the target. Above it, or stick at rest: speed moves toward the target by `air_brake_x`. Hard cap 2.5. The exact clamping inside the engine was not seen.

**N8. Landing** (W, R; LIKELY): an aerial with its landing flag on: its landing lag. Special fall: the move's `LANDING_FRAME`. Air dodge: 10, or 10 to 20. Launched: 05's rules. Otherwise heavy if the fighter fell at top speed long enough, else light. The landing animation's speed is set so it lasts exactly the lag (`sub_calc_landing_motion_rate`).

**N9. Footstool** (R `tread_jump.rs`, `tread_fall.rs`; LIKELY). Jumper, on entry: note button or stick; footstool count +1; no-footstool timer 8; aerials, specials and item throws on, aerials from `tread_attack_frame`. Each frame: the button released, or for a stick jump the stick under 0.75: short version. On leaving: the no-footstool timer is 8 again; in vanilla, 4 f intangible when it becomes a Jump. Victim in the air: until the recovery flag only a tech; after it, every fall action; touching the ground without a tech: knockdown.

**N10. Turnaround, B-reverse, wavebounce** (W; SURE): back before the press: turn first. Back within 4 f after the press: facing and horizontal speed flip. Both: the speed flips, the facing ends as it was.

**N11. Counter.** Melee (M; SURE): the move script sets a variable; the next animation step turns on a shield collider with a callback; a hit on that collider runs the callback: facing restored, absorbed damage × an attribute stored, effect spawned, the counter-hit state (ground or air) entered. Ultimate (D; SURE): the hit state's setup computes power = absorbed × mul, raised to the minimum, capped by cap A or cap B by the flag, and stores it.

**N12. Up special into special fall** (D, Marth's `SpecialHi`; SURE): each frame, if the `TRANS_MOVE` flag is on and vertical speed is under −0.001: special fall. At the animation's end: special fall. On leaving: `LANDING_FRAME` = a move parameter; landing cancel off; if the next state is special fall, `FALL_X_MAX_MUL` = a move parameter.

**Checked and matching.** MVP walk 618 = 1.154 u (median 1.134); dash 1037 = 1.936 (median 1.936); run 943 = 1.761 (most common 1.76); traction 55 = 0.103 (median brake 0.107); jumpsquat 3 (82 of 83); gravity 47 = 0.088 (median 0.09); fall 803 = 1.50 (median 1.6); fast fall 1285 = 2.40 = 1.6 × fall; air speed 647 = 1.208 (the most common); air accel 5 + 37 = 0.009 + 0.069 (medians 0.01 and 0.065); air friction 5 = 0.009 (median 0.01; the most common, 0.015, would be 8); the 4-frame full-hop fast start (`jump_initial_frame` 4); no shield in the dash (01); no platform drop from the shield.

---

## Part 2. Where docs/MVP.md differs from Ultimate

"Kept" means M1 code in `core/fighter.gd` that the MVP keeps "as today".

| § | MVP says | Ultimate does | Conf. |
|---|---|---|---|
| §2.3 rules 2, 4, 5, 6; §4.4 DASH | DASH allows the same as RUN: up and down tilts, dash attack, smashes. A forward smash in the first frames stops the dash (`vx = 0`) | No tilts in the initial dash. Forward smash only in its first frames (dash counter under 6). Up smash and dash attack yes; down smash not listed. Jab, the other ground attacks, neutral and down specials only from frame 13. Whether a dash forward smash keeps a slide: not found. (Also in 01) | SURE (W) / LIKELY |
| §2.3 chord row; §2.4; §4.4 DASH | Shield in DASH gives a forward roll in the first 3 frames | Shield gives the forward roll until the dash counter reaches 5 (`dash_escape_frame`), so about the first 4 to 5 frames; a back roll in the dash-back windows. (Also in 01) | LIKELY |
| §4.4 DASH; `_dash` (kept) | A flick the other way restarts the dash at any frame | Dash back only in frames 1 to 6 and again from 13; forward again from 15. A dash back starts moving 3 f in, a dash 1 f in. (Also in 01) | SURE |
| `_start_dash`, `_dash` (kept) | `vx = DASH_SPEED` at once and held while the stick points forward; at frame 10 it jumps to `RUN_SPEED` | Dash speed at once (W), held for the first 6 dash counts (R), then eased toward `run_speed_max` × abs(x) by run accel or ground brake, never over 3 u/f. A dash back stands still for its first 3 f | LIKELY |
| §3.3 `dash_frames` 10; `_dash` (kept) | After 10 frames: RUN if the stick points forward at all, else IDLE | Run only if x ≥ 0.75 forward when the run transition opens; dash length is per fighter. Below 0.75 the dash plays out and ends in Wait | LIKELY |
| §2.3 rule 6; §4.4 RUN | From RUN: up and down tilts, dash attack, smashes. No jab, no side tilt | A full run cancels into any attack, jab, side tilt and down smash included (W). In the rebuild, up smash and dash attack come straight out (plus grabs, shield, specials, jump); the rest through the skid. (Also in 01) | SURE (W) / LIKELY (route) |
| `_stand`, `_run` (kept) | Crouch at PUSH 64 (0.50), and straight out of RUN | Crouch at −0.66 (84); never straight out of a run, only from the skid | LIKELY |
| `_run` (kept) | Any back push past the dead zone (0.19) gives RUN_TURN | Back past −0.6 (76) | LIKELY |
| `_run` (kept); §8.6 | Full `RUN_SPEED` for any forward push. Stick released: IDLE at once (traction). The `skid` animation belongs to RUN_TURN | Run target scales with the stick. Under 0.75: a skid state (RunBrake) with a per-fighter length: jump, up smash, dash attack and specials at once, grabs, dodges and ground attacks a few frames in, a new dash after a short lockout (`run_brake_dash_frame` 7; HDR's changelog says 5 f); then Wait, or a teeter at an edge | LIKELY |
| `_run_turn` (kept) | Brake at 2 × traction to 0, then flip the facing, then RUN or IDLE | The facing flips on frame 1, so a jump straight away goes backward with the run's momentum (RAR). The speed first jumps to the initial dash speed in the old direction (W), then brakes (×2 in some condition) and run-accelerates the other way | SURE (RAR) / LIKELY |
| §2.4; §4.2 SHIELD; §4.4 RUN_TURN | RUN_TURN allows everything: attacks, shield, rolls, spot dodge, jump | Shield input is ignored in the run turnaround. At once: jump, up smash, back roll, pivot grab (first 4 f). Specials, grabs and ground attacks are off at its start; W says every ground move can cancel it (reopening frame not found) | SURE (shield) / LIKELY |
| `_stand` (kept) | Walking sets the facing to the stick's side at once | A back push past −0.2 starts a Turn: the facing flips after 1 f, walking and dashing are locked except a dash flick (0.85 within 2 f), which turns it into a dash; speed changes at 0.3 × the walk rate | LIKELY |
| §3.3 `walk_accel` 51; `FULL_TILT` 90 | 0.095 u/f² at any tilt; full walk speed at 90 (0.71) | Accel `walk_accel_add` + `walk_accel_mul` × abs(x): 0.255 u/f² (137 sub-px) at full stick, 0.132 at the walk threshold (medians). Target `walk_speed_max` × abs(x), full only at full stick | LIKELY |
| §2.3 (thin platforms); `_ground_control` (kept) | A down flick drops through a thin platform from any free ground state, DASH, RUN and RUN_TURN included, "as in Ultimate". The fighter is then in AIR | From standing, walking and crouching only (the dash only at its cancel frame); HDR lists drops from the run and the initial dash as its own addition. The drop state keeps down smash, down special and jump for its first 2 f. Input −0.6875 within 6 f (01) | LIKELY |
| `_air_physics` (kept) | A falling fighter always lands on a thin platform | Holding down while coming down onto a soft platform passes through it; not during aerials or most specials | LIKELY (threshold not found) |
| §3.3 `landing_frames` 2; §4.3 landing table | Every landing from AIR: 2 f | Light landing 2 f; heavy landing 2 to 6 f, per fighter, after falling at top fall speed (a fast fall included) for a fighter-specific time | LIKELY |
| §4.3 AIR_ATTACK landing | Inside an auto-cancel window: `landing_frames` | An auto-cancelled landing is a heavy landing | LIKELY |
| §4.3 AIR_ATTACK | "Normal air drift and fast fall" | Starting the aerial ends a running fast fall: fall speed goes back to the normal maximum. A new fast fall can follow. Starting a special does the same (M4) | SURE / LIKELY (special) |
| `_air` (kept) | Fast fall on a down flick when `vy >= 0` | Only while moving down (not at the peak), and only if not already falling faster than fast-fall speed; right after a ledge, −0.85 within 2 f. (Thresholds: 01) | LIKELY |
| §4.2, §4.3 TUMBLE | Once stun is over: "Normal air drift"; fast fall not ruled out. A sideways flick ends it | No fast fall while tumbling (Smash 64 and Melee only). No sideways-flick exit (06) | LIKELY / SURE (06) |
| `_jump_vx` (kept) | Jump `vx` = ground `vx` capped at the air speed (1.208 u), replaced by stick × air speed when that is larger or the other way | Separate jump values: `jump_speed_x` (0.95), share of ground speed `jump_speed_x_mul` (0.8), cap `jump_speed_x_max` (1.3 u = 696 sub-px); above the drift maximum the speed decays at `air_brake_x`. Formula not found | UNSURE |
| `_air` double jump (kept) | `vx` = stick × air speed | From the stick, scaled by `jump_aerial_speed_x_mul` (0.9 for most); formula not found | UNSURE |
| `_air` drift (kept) | A speed above the stick's target is pulled down at the full accel (0.01 + 0.07 × the tilt) | Above the target only `air_brake_x` (0.01 to 0.015) slows it | LIKELY |
| §4.4 order | Free ground frame: Jump, Shield, Smash, Attack, platform drop, movement | In the dash and the run, attacks, grabs, shield and specials come before the jump, and so do dash back and re-dash; movement is last (N1, N2). Standing order: 01 | LIKELY |
| §4.3 landing (directional air dodge) | The dodge sets `vx = 0` and landing clears the launch: no slide, no waveland | 0.85 × the speed, at most 2.0 u/f, then traction; stops at edges (03) | SURE |
| §1.2 (teeter in M2); `_ground_physics` (kept) | Walking off an edge always drops into AIR | A slow walk stops at the edge and teeters; so does a skid that ends there. Deferred by the MVP; noted for M2 | LIKELY |

---

## Part 3. Not found

- The horizontal formulas for the ground jump and the double jump: how the stick, the ground speed, `jump_speed_x`, `jump_speed_x_mul`, `jump_speed_x_max` and `jump_aerial_speed_x_mul` combine.
- Where the dash speed is first applied: the rebuilt control energy only holds the speed for 6 counts and sets `dash_speed` again at 6; the code that sets it on the dash's first frame was not seen. Also `dash_end_speed_mul` 0.67.
- Double traction: which states use `stop_over_speed_brake_mul` 2 and above which speed.
- Each fighter's dash length, the frame the dash-to-run transition opens (`dash_run_start_frame` is 0 for 81 of 83), skid lengths, and the run's minimum time before a run turnaround.
- The skid and run-turnaround gates: what `run_brake_attack_dash_frame` 1, `run_brake_attack_escape_frame` 4, `run_brake_dash_frame` 7 (against the changelog's 5 f), `run_turn_cancel_start_frame` 4, `run_turn_cancel_enable_frame` 10, `turn_run_back_cancel_enable_frame` 11 and `turn_run_back_brake` 0.07 gate exactly, and when the doubled turnaround brake applies.
- Teeter: the speed under which a walk stops at an edge, the stick needed to walk off, and which other ground states stop at an edge instead of sliding off.
- Platforms: `squat_pass_frame` 1, `pass_speed_y` −0.5, and the stick needed to fall through a soft platform in the air.
- Landing: which of `landing_frame`, `landing_frame_light` and `landing_heavy_frame` is the heavy-landing lag and which the time at top speed.
- Fast fall: how tumble (DamageFall) blocks it, since the vanilla test names only the launch states; whether it is possible in ordinary hitstun.
- Footstool: the box geometry; how `tread_jump_speed_dec`, `tread_jump_speed_limit`, `tread_jump_speed_y_mul` and the short version combine; when `tread_fall_recovery_frame` starts counting.
- Counters in Ultimate: what moves the fighter into the hit state, the counter's own intangibility, and what the cap-choosing flag really separates.
- Projectiles: a shared lifetime rule, and a shared rule for how reflectors change damage, speed and lifespan.
- Specials: `special_air_n_turn_frame` 10, `special_smash_flick_x` 4 (01 notes it disagrees with W), how `START_TURN` states run the turn check, and per-move special-fall drift multipliers and landing lags.
- Also unexplained: `jump_run_stick_y` 0.5625, `jump_no_aerial_frame` 3, `jump_speed_y_mul` 0.3, `escape_air_landing_frame` 35 (the same for all 83; not the air dodge landing, which is 10).
