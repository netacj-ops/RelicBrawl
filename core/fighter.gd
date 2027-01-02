extends RefCounted
## A fighter: a state machine on integers, in sub-pixels (PLAN §3.2, docs/COMBAT.md §3). Rules follow Smash
## Ultimate (COMBAT.md §0, MVP §4.7). The vars named in FIELDS are the whole state: save, load and checksum go
## through them, so rollback (PLAN §8.3) copies nothing else.
## The class is split over ten files, each extending the one before (MVP §11): this one (the constants, the
## states, every variable and FIELDS, spawn and KO, what the Sim and the view read, the shared helpers), then
## fighter_input, fighter_ledge, fighter_physics, fighter_air, fighter_attack, fighter_shield, fighter_grab, fighter_move, and last
## fighter_step.gd, which is `class_name Fighter`. Only this file declares variables.

const SUB := 256  # sub-pixels per pixel

# The sword fighters' numbers, our pick inside their band (MVP §3.3), at 2.092 px per Ultimate unit (u), so a
# full hop is 70 px. Sub-pixels per frame (px x 256). The code reads the tunable ones from _t; these are their
# defaults.
const WALK_SPEED := 618       # 1.155 u at full tilt (the owner took back the slower 256, MVP §1.3)
const WALK_ACCEL_BASE := 56   # walk acceleration, plus
const WALK_ACCEL_ADD := 80    # this at full stick
const DASH_SPEED := 1037      # 1.936 u initial dash
const RUN_SPEED := 943        # 1.76 u
const RUN_ACCEL_BASE := 24
const RUN_ACCEL_ADD := 59
const TRACTION := 55          # 0.102 u
const SHORT_HOP := 977        # rises 16.23 u
const FULL_HOP_BOOST := 2479  # a full hop's first 4 frames (Ultimate's sped-up start)
const FULL_HOP_RISE := 944    # then it rises normally, to 33.64 u
const BOOST_FRAMES := 4
const AIR_JUMP := 1395        # rises 33.64 u, no boost
const AIR_JUMPS := 1
const JUMP_SPEED_X := 509     # take-off: sideways speed from the stick,
const JUMP_SPEED_X_MUL := 80  # plus this % of the ground speed,
const JUMP_SPEED_X_MAX := 696 # up to this
const AIR_JUMP_X := 90        # a double jump's sideways speed, % of the air speed
const GRAVITY := 52           # 0.097 u
const FALL_MAX := 900         # 1.68 u
const FAST_FALL := 1440       # 2.689 u, 1.6 x FALL_MAX
const AIR_SPEED := 647        # 1.208 u
const AIR_ACCEL_BASE := 5     # 0.01 u, plus
const AIR_ACCEL_ADD := 37     # 0.07 u at full tilt
const AIR_FRICTION := 5       # with the stick at rest, or when faster than the stick asks
const TRUMP_PUSH := 482   # 0.9 units/frame (vanilla value in mod changelogs), a trumped fighter is pushed away from the stage
const GROUND_SPEED_MAX := 1607  # 3 u
const AIR_SPEED_MAX := 1339     # 2.5 u
const LEDGE_JUMP_RISE := 1484   # rises 38.166 u
const LEDGE_JUMP_X := 321       # 0.6 u toward the stage, on every frame of a ledge jump

# Frames. Ultimate's value where it has one (COMBAT.md §4, MVP §4.7).
const JUMPSQUAT_FRAMES := 3
const LANDING_FRAMES := 2       # light landing
const HEAVY_LANDING_FRAMES := 4 # heavy landing, after falling at top speed
const HEAVY_LANDING_AFTER := 4  # for this many frames
const DASH_FRAMES := 10       # initial dash
const DASH_KEEP := 5          # the dash holds its speed to here (dash_speed_keep_frame 6)
const LANDING_DASH := 5       # a dash started as a landing ends starts on this frame
const DASH_BACK_LAST := 5     # a dash back fits in the dash's frames 0 to 5 (Ultimate's 1 to 6),
const DASH_BACK_AGAIN := 12   # and again from here (retry_turn_dash_frame 13)
const REDASH := 14            # a new forward dash from here (re_dash_frame 15)
const TURN_DASH_FRAMES := 2   # a dash back stands still this much longer than a dash
const TURN_FRAMES := 4        # standing turn: the owner's pick (MVP §1.3)
const RUN_TURN_BRAKE := 200   # a run turnaround brakes at this many hundredths of the traction
const SKID_ACT_FRAME := 3     # a skid's attacks, shield and dodges open here
const SKID_DASH_FRAME := 6    # a new dash out of a skid opens here
const BUFFER := 9             # a press still counts this many frames later
const LEDGE_WAIT := 19        # ledge grab animation: options from the 20th frame
const LEDGE_WAITS: Array[int] = [19, 19, 20, 22, 23, 25]  # the same for grabs 1 to 6 since landing
const LEDGE_MAX := 390        # 6.5 s hanging, then you tumble off
const LEDGE_VULNERABLE := 2   # the first frames of a grab are not intangible yet (the "2-frame" punish)
const LEDGE_GRABS_MAX := 6    # grabs allowed without landing or being hit
const LEDGE_REGRAB := 44      # frames after a drop, a timeout or a trump before you can grab again
const LEDGE_JUMP_LOCKOUT := 0 # the same after a ledge jump
const TRUMP_FRAMES := 28      # a trumped fighter acts on this frame (vanilla value in two mod changelogs)
const CLIMB_FRAMES := 34      # ledge getups (Ultimate, Mario): neutral 34 frames, intangible 1-33
const CLIMB_INVULN := 33
const ROLL_FRAMES := 45       # roll 45, intangible 1-25
const ROLL_INVULN := 25
const LEDGE_JUMP_FRAMES := 14 # ledge jump 14, intangible 1-12; acts on frame 15
const LEDGE_JUMP_INVULN := 12
const GETUP_DECAY: Array[int] = [10, 8, 5, 0]  # tenths of a getup's intangibility on grabs 1, 2, 3 and 4 on
const RESPAWN_GONE := 60      # the view shows a respawning fighter from here (MVP §8.1)
const RESPAWN_WAIT := 120     # the platform is down: any input drops him from here
const RESPAWN_MAX := 360      # here he drops anyway
const RESPAWN_INVULN := 120   # invincible 2 s after leaving at once, down to 1 s when forced off (Ultimate)

# Stick values, out of 127. Ultimate's thresholds; a window counts the frames since the axis left neutral (MVP §2.3).
const DEADZONE := 24
const DASH_STICK := 108       # a dash flick reaches this within DASH_FLICK frames
const DASH_FLICK := 2
const RUN_STICK := 95         # keeps a run going
const TURN_STICK := 25        # back this far turns a standing fighter
const RUN_TURN_STICK := 76    # back this far turns a run around
const CROUCH_STICK := 84
const JUMP_STICK := 89        # a tap up within JUMP_FLICK frames: a ledge jump
const JUMP_FLICK := 3
const JUMP_HOLD_STICK := 95   # a stick jump held up this far at take-off stays a full hop
const DIVE_STICK := 100       # a fast fall: down this far within DIVE_FLICK frames. Harder than Ultimate's 84 within 4 (the
const DIVE_FLICK := 3         # owner, 29 Dec 2026): a round pad's diagonal gives 90, the walk modifier 86, a key 127 on its 1st frame
const DIVE_TAKEN_BACK := 5    # an aerial this soon after the flick was what the flick was for: he falls on as before it
const LEDGE_DIVE_STICK := 108 # ... just after a ledge drop
const LEDGE_DIVE_FLICK := 2
const DROP_STICK := 87        # drop through a thin platform
const DROP_FLICK := 6
const GRAB_REFUSE_STICK := 84 # holding down this far refuses a ledge grab
const TEETER_STICK := 95      # walking into an edge: this far walks off it
const FALL_THROUGH_STICK := 87  # holding down this far in the air passes thin platforms
const LEDGE_STICK := 64       # climbs or drops from the ledge

# Body and ledge geometry.
const WIDTH_PX := 14
const HEIGHT_PX := 40
const HALF_W := WIDTH_PX * SUB / 2
const HEIGHT := HEIGHT_PX * SUB
const GRAB_FRONT := 8569  # the ledge may be 16 u (33.47 px) in front of his centre: Ultimate's cliff_hang_data (Mario, Marth)
const GRAB_BACK := 5141   # and 9.6 u (20.08 px) behind it: 0.6 of the front (cliff_back_range_x_mul)
const GRAB_TOP := 16 * SUB     # the ledge must be between 16 px and 48 px above the feet
const GRAB_BOTTOM := 48 * SUB
const HANG_X := 8 * SUB
const HANG_Y := 32 * SUB
const CLIMB_X := 12 * SUB
const ROLL_X := 48 * SUB

const AGE_CAP := 999
const NO_PRESS := 15
const BUFFERED := 7               # buttons with an age in `buffer`: bits 0 to 6 of the input, Smash included
const BUFFER_EMPTY := 0xFFFFFFF   # seven 4-bit button ages, all NO_PRESS
const HOLD_LIFE := 2              # a held press stays this many frames short of running out (MVP §4.5)
const FLICKS_EMPTY := 0xFFFFFF    # six 4-bit flick ages, all NO_PRESS
const FLICK_LEFT := 0             # dodge flick slots in `flicks`
const FLICK_RIGHT := 1
const FLICK_DOWN := 2
const DASH_LEFT := 3              # dash flick slots in `flicks`
const DASH_RIGHT := 4
const DASH_BUFFER := 6            # a dash flick still counts this many frames; holding keeps it no longer (MVP §4.5)
const DODGE_STICK := 89           # a dodge flick reaches this far (0.7 of a full push, MVP §2.4)
const DODGE_FLICK := 4            # ... within this many frames of leaving neutral
const SMASH_STICK := 91           # Attack with the stick up or down this far, within smash_window_updown: a smash
const TILT_STICK := 32
const SPECIAL_SIDE := 76         # special_stick_x 0.6: the side special
const SPECIAL_UPDOWN := 64       # special_stick_y 0.5
const LOCK_AFTER := 3            # a Special press this old in the shield is the shield lock, not an up special
const TURN_HELD := 4             # frames a turn in a special takes (Moves.Move.turns): no second one before
const REVERSE_LAST := 4          # the stick pushed back up to this frame of a special turns him and his speed round
const AIM_STICK := 64             # the push the Tilt or Special stick counts as: past a tilt, under crouch (84) and every flick
const TILT_AIM := 4
const NAIR_STICK := 51            # inside this on both axes: nair
const DASH_FSMASH_LAST := 5       # the DASH table (MVP §2.3): fsmash on state_frame 0 to 5,
const DASH_FSMASH_STICK := 80     # ... Attack only with the stick still along the dash (light attack's 86; not AIM_STICK),
const DASH_ATTACK_FROM := 6       # dash_attack from 6,
const DASH_GROUND_TABLE := 12     # the ground table from 12

# Launches, bounces and lying (MVP §6.3, §6.6), Ultimate's fixed values.
const SLIDE_MAX := 4445           # 8.3 u: a slide on the ground
const LAUNCH_CAP := 8033          # 15 u: the vertical part of a launch at its start
const BOOST_BASE := 40166         # 0.075 u in thousandths: the gravity boost is 5 x (gravity - this)
const VERTICAL_LO := 7000         # a launch from 70 to 110 degrees is vertical:
const VERTICAL_HI := 11000
const VERTICAL_FALL_MAX := 964    # 1.8 u, its fall cap on hitstun steps
const BOUNCE_FROM := 3            # bounces from this state_frame
const FLOOR_BOUNCE_SPEED := 428   # 0.8 u
const WALL_BOUNCE_SPEED := 536    # 1 u
const CANCEL_ATTACK_FROM := 44    # the hitstun cancel by an aerial: from this state_frame,
const CANCEL_ATTACK_SPEED := 1071 # under this launch speed (2.0 u)
const DOWN_BOUND := 25            # a knockdown's bound; a lock ends lying here
const TECH_WINDOW := 11           # the tech: Shield pressed this many frames or fewer before a tumble meets the floor (Ultimate's 11); 0 = no teching
const TECH_LOCK := 28             # a Shield press in a tumble counts for the tech only this long after the last one that did: mashing techs nothing (no_rapid_frame_value; 40 is Melee's and Brawl's)
const TECH_SPEED_MAX := 3212      # a launch this fast or faster cannot be teched on a wall or the underside: Ultimate's 6 u (invalid_passive_speed); 0 = no limit
const TECH_WALL_INTANGIBLE := 20  # a wall tech's intangible frames (Ultimate's 1-20),
const TECH_CEIL_INTANGIBLE := 17  # and a tech under the stage's (1-17)
const TECH_FRAMES := 26           # a floor tech in place,
const TECH_ROLL_FRAMES := 40      # and one that rolls: longer than the roll of one who lay down;
const TECH_FLOOR_INTANGIBLE := 20 # both safe on frames 1-20
const DODGE_TECH_FRAMES := 15     # an air dodge out of a tumble that meets the floor in its first 15 frames techs (air_escape_passive_trigger_frame)
const FROM_TUMBLE := 1            # `land_lag` during such a dodge; 2 in any other
const WALL_JUMP := true           # everybody jumps off the main platform's sides: a sideways flick away from the wall he touches
const WALL_JUMP_RISE: Array[int] = [80, 64, 51, 41, 33]  # % of his air-jump speed, by how many he has done since he last stood or hung
const WALL_JUMP_MAX := 5
const WALL_NEAR := 2 * SUB        # his body's side this close to the side face touches it,
const WALL_OVERLAP := 8 * SUB     # with this much of his height beside it
# Lying's getup options (MVP §6.6; Ultimate, Mario face up).
const GETUP_STICK := 25           # a push this far gets him up: Ultimate's 0.2, as TURN_STICK
const GETUP_ROLL_FRAMES := 35     # a getup roll: 35 frames, intangible 1-21 forward and 1-22 back
const GETUP_ROLL_F_INVULN := 21
const GETUP_ROLL_B_INVULN := 22
const GETUP_ROLL_SMASH_FRAMES := 2  # our rule: a Smash press new on a getup roll's state_frame 0 to 2 is used up
const GETUP_ATTACK_INVULN := 25   # the getup attack: intangible 1-25, through its last hit
const SDI_LINE := 7921            # 89 squared: an SDI push crosses the 0.7 line
const SDI_WAIT := 3               # frozen steps between SDI pushes
const HIT_LEDGE_LOCKOUT := 30     # every hit: no ledge grab for this long (MVP §5)
const HIT_PLAYERS := 0xFF        # hit_mask's player bits
const QUEUED := 1 << 30           # hit_mask's flag: this use of the move is in the stale queue (MVP §5)
const BLOCKED := 16              # hit_mask: 1 << (player + this) if he blocked a smash his ancestor repeats, whose blow may still hit him; or a cut that opens later (Moves.Hitbox.marked), which then must not
const WOKE := 1 << 27            # hit_mask's flag: this use of the move has woken the next of the standards (Moves.Move.rungs)
const LANDED := 1 << 29           # hit_mask's flag: it hit a body, not only a shield (ends at iasa_hit)

# The shield and dodges (MVP §2.4, §6.6), Ultimate's values.
const SHIELD_MIN := 3             # the shield stays up at least this many frames
const SHIELD_DROP_FRAMES := 11
const SHIELD_SDI := 66            # a shield SDI nudge: sideways only, this % of a body one, and no wait
const GUARD_CANCEL := 10          # blocked hits in a row that let a dodge cut the shieldstun
# The parry (perfect shield, research [03] 1.6): the first parry_frames (tuning; Ultimate 5) of the drop, not within PARRY_LOCK frames of
# a normal block's shieldstun ending; extra hitlag for a direct melee hit; the defender's pushback x PARRY_PUSH %.
const PARRY_LOCK := 3             # guard_damage_just_shield_disable_frame
const PARRY_OFF := 99             # parry_lock for a drop that began inside the lock: no parry until the shield goes up again
const PARRY_LAG_ATTACKER := 14
const PARRY_LAG_DEFENDER := 11    # 3 frames fewer: the defender acts first
const PARRY_LAG_THROWN := -1      # his freeze when what he parried was thrown (usual projectiles; +8 is only for a few smashes that count as one): its thrower does not freeze
const PARRY_PUSH := 15
# The grab (research [04]), Ultimate's values unless marked. Holds and mashing count thousandths of a frame.
const GRAB_IMMUNE := 60           # invalid_capture_frame: after a release or a throw nobody can grab him
const HOLD_BASE := 90000          # capture_cut_frame 90, plus HOLD_PER % x 1.7 (capture_cut_frame_damage)
const SEIZED := -(1 << 30)        # `hold` of a fighter a special caught: no mashing out, and free at once if it is broken
const HOLD_MIN := 19              # a hold lasts at least this long
const MASH_STICK := 8000          # capture_clatter_frame 8 a new stick direction
const MASH_BUTTON := 14400        # 8 x 1.8 a new button press
const RELEASE_FRAMES := 29        # a grab release: both stuck this long
const EDGE_SLIP_FRAMES := 26   # [06]: a weak hit carries him off an edge with his back to it (24 to 30 by fighter)
const EDGE_SLIP_DRIFT := 8     # he drifts from this frame of the slip
const REBOUND_MAX := 58        # [09] N1: a clank's rebound, floor((d + 4) x 15/8) frames, at most 58
const CLANK_RANGE := 9000      # two grounded hits within 9 % of each other both lose
const STOOL_WAIT := 8          # tread_jump_disable_frame: no footstool for 8 frames after one,
const STOOL_AFTER_ATTACK := 16 # and for 16 after an attack ends (tread_jump_disable_frame_after_attack)
const STOOL_GROUND := 20       # shortcut: "frozen briefly" (W); its length was not found, tune it in playtests
const TREAD_FALL_FRAMES := 36  # tread_fall_recovery_frame median: the stepped-on fighter acts from here
const STOOL_W := 12            # px either side of his head a jumper's feet may be (tread_range_w 7 + add 2, scaled)
const STOOL_H := 10            # px above his head top (head top: 40 px over his feet)
const GRAB_CLASH_FRAMES := 15     # catch_rebound_frame: two grabs that meet
const GRAB_CLASH_DAMAGE := 1000   # 1 % each
const GRAB_BREAK_DAMAGE := 3000   # the 3 % when a hold breaks by a hit
const HOLD_ARMOUR := 10000        # a held fighter takes up to 10 % from others before a hit launches him
const HOLD_X := 16                # px in front of the grabber's centre where his victim is held (ours)
const SHIELD_GRAB_WAIT := 4       # shield_setoff_catch_frame: no shield grab for 4 frames after shieldstun
const NO_GRAB_RATE := 8           # tenths: shield_ignore_capture_rate 0.8, the blocked attacker's lock
const PIVOT_FRAMES := 4           # catch_turn_frame: a pivot grab from a run turnaround or a reversed dash grab
const BOOST_GRAB_FRAMES := 3      # catch_dash_frame: a grab in a dash attack's first frames is a dash grab
const RELEASE_SLIDE := 1017       # capture_cut_ground_speed 1.9 u, sub-px a frame (UNSURE what it moves)
const AIR_RELEASE_X := 643        # capture_cut_speed_x 1.2 u (UNSURE)
const AIR_RELEASE_Y := 1100       # shortcut: our pick for the air release's hop, until capture_cut_y 27 is understood
const BREAK_FLIGHT_SAFE := 300    # the shield-break flight is intangible on state_frame 0 to 299
const DIZZY_END_FRAMES := 33
const DIZZY_STEP := 10            # DIZZY counts tenths of a frame: 1 frame a step, 5.4 a new press, 3 a stick push
const DIZZY_PRESS := 54
const DIZZY_STICK := 30
const MASH_BUTTONS: Array[int] = [InputFrame.ATTACK, InputFrame.SPECIAL, InputFrame.JUMP, InputFrame.SHIELD, InputFrame.GRAB]
const DODGE_ROLL_F_FRAMES := 29
const DODGE_ROLL_B_FRAMES := 34
const DODGE_SPOT_FRAMES := 25
const DODGE_ROLL_F_RATE := 6      # % slower per staling level
const DODGE_ROLL_B_RATE := 10
const DODGE_SPOT_RATE := 6
const DODGE_SPOT_ATTACK := 20     # a fresh spot dodge's attacks open on this state_frame
const DODGE_STALE_MAX := 5
const DODGE_STALE_TICK := 120     # a level comes back this long after each dodge starts,
const DODGE_STALE_REST := 60      # and one more this long after it ends
# Intangible frames in Ultimate's count (state_frame + 1): first and last fresh, then first and last at level 5.
const DODGE_SAFE_ROLL_F: Array[int] = [4, 15, 8, 14]
const DODGE_SAFE_ROLL_B: Array[int] = [5, 16, 9, 14]
const DODGE_SAFE_SPOT: Array[int] = [3, 17, 6, 17]
const DODGE_SAFE_AIR: Array[int] = [3, 29, 6, 27]
const DODGE_SAFE_AIR_DIR: Array[int] = [3, 21, 6, 20]
const AIR_DODGE_STICK := 84       # the stick this far from the centre: an air dodge with a direction
const AIR_DODGE_PULL := 4         # its pull is state_frame 0 to 3, its slide starts on 4
const AIR_DODGE_CONTROL := 24     # from this state_frame it drifts and can grab a ledge
const AIR_DODGE_STALE := 15       # its speed, brake and end speed are x (15 - dodge_stale) / 15
const AIR_DODGE_FALL := 19        # a neutral air dodge drifts from this state_frame
const WAVELAND_KEEP := 85         # % of the speed a waveland keeps,
const WAVELAND_MAX := 1071        # up to 2 u
const CANCEL_DODGE_FROM := 39     # the hitstun cancel by an air dodge: from this state_frame,
const CANCEL_DODGE_SPEED := 1339  # under this launch speed (2.5 u)

# Hurtboxes (MVP §5), our pick: body, legs, head as ax, ay, bx, by in px from the feet (x forward), then the radius.
const HURT_STAND: Array[int] = [0, -14, 0, -26, 0, -7, 0, -14, 0, -26, 0, -33, 7]
const HURT_CROUCH: Array[int] = [0, -11, 0, -20, 0, -7, 0, -11, 0, -20, 0, -25, 7]
const HURT_SLIDE: Array[int] = [-2, -9, -2, -12, 0, -7, 14, -7, -2, -12, -3, -12, 7]  # Moves.Move.flat: he sits, his legs ahead, just under a thrown axe
const HURT_LIE: Array[int] = [-9, -6, 4, -6, 4, -6, 15, -6, -17, -6, -9, -6, 6]
const FELL := -2
const BLOWN := {"huscarl": 12, "chief": 10, "monk": 9, "shinobi": 11, "medjay": 10, "jaguar": 14, "celtic_champion": 13, "pirate": 13}  # frame of hurt_heavy from which he is drawn back on his feet: he is still flying, so the tumble starts there (the others: at its end)
const SHIELD_Y := 20 * SUB  # the bubble's centre above the feet: the middle of the body (our pick)

enum State { IDLE, WALK, DASH, RUN, RUN_TURN, CROUCH, JUMPSQUAT, LANDING, AIR, TRUMPED, LEDGE_HANG, LEDGE_CLIMB, LEDGE_ROLL, LEDGE_JUMP, RESPAWN, OUT,
	ATTACK, AIR_ATTACK, SHIELD, SHIELD_STUN, SHIELD_DROP, SHIELD_BREAK, BREAK_DOWN, DIZZY, DIZZY_END, ROLL_F, ROLL_B,
	SPOT_DODGE, AIR_DODGE, HITSTUN, TUMBLE, KNOCKDOWN, DOWN_DAMAGE, GETUP, TURN, TURN_DASH, SKID, TEETER, GETUP_ROLL_F,
	GETUP_ROLL_B, GRAB, GRAB_HOLD, GRAB_PUMMEL, THROW, HELD, GRAB_RELEASE, EDGE_SLIP, REBOUND, STOOLED, TREAD_FALL,
	SPECIAL, HELPLESS, TAUNT, STUCK }  # new states go at the end: the numbers are in old recordings

## drawn(): the states with one animation shown by state_frame, as main.gd's ANIMS and STAND_FOR.
const PLAIN: Dictionary = {State.CROUCH: "crouch", State.JUMPSQUAT: "jumpsquat", State.SKID: "skid", State.TEETER: "teeter",
	State.TRUMPED: "tumble", State.EDGE_SLIP: "tumble", State.LEDGE_CLIMB: "ledge_climb", State.LEDGE_ROLL: "ledge_roll",
	State.SHIELD: "shield", State.SHIELD_STUN: "shield_stun", State.DIZZY: "dizzy", State.GETUP_ROLL_F: "getup_roll_f",
	State.GETUP_ROLL_B: "getup_roll_b", State.GRAB_PUMMEL: "grab_pummel", State.GRAB_RELEASE: "grab_release", State.HELD: "held",
	State.STOOLED: "stooled", State.TREAD_FALL: "tread_fall", State.REBOUND: "hit", State.TAUNT: "taunt"}

const COUP_FRAMES := 360     # 6 s
const GUARDED := 1 << 28         # hit_mask's flag: his shield has taken its one blow in this move (Moves.Move.guard)
const TURNED := 16               # shot_mask: from this bit the number + 1 of the player who turned the shot round (Moves.Move.mirror)
const HOPPED := 1 << 45      # in air_used, past every special's place: the one spring of an aerial (Moves.Move.hop)
const STUCK_BASE := 450      # stuck in the floor: tenths of a frame, and half a frame for each % he had before the blow,
const STUCK_MAX := 1200      # at most,
const STUCK_PRESS := 30      # less for each press,
const STUCK_WAIT := 90       # and not again for so many frames
const STUCK_SAFE := 8        # intangible as he hops out
const ECHO_LAG := 8          # the ancestor's blow lands this long after the smash's: both freeze until it does
const CHARGES := 5           # whirls a life (Moves.Move.whirl_to)
const WET_BITS := 8          # what his rum does to each player (Fighter.wet): this many bits a player, so all MatchRules.SEATS fit in one number,
const WET_BURNS := 1 << 7    # the highest: he burns, the others then count frames;
const WET_STEP := 4          # soaked, they count so many frames each
const WET_MAX := (WET_BURNS - 1) * WET_STEP  # frames he can be soaked at most, and WET_BURNS - 1 he can burn
const SLEEVE_FRAMES := 600   # what is in his sleeve is his this long, if no blow knocks him off his feet
const SUN_FULL := 334        # 5.6 s of holding fill the bar of the sun's power, in as many goes as he likes (Moves.Move.sun),
const SUN_POWER := 420       # and it lasts 7 s: his blows launch half as hard again (Combat.SUN_LAUNCH), blows hurt him twice and
							 # move him not at all, no throw either (Sim._hurt, Sim._launch),
const SUN_PACE := 50         # and he walks, runs and drifts at this % of his speed; his attacks are as fast as ever
const PET_FULL := 60         # frames of holding the monkey can gather in,
const PET_BITS := 63         # and the bits of hook_y that keep them
const SHOT_REST := 24        # a spent axe is back in his hand after this long
const LINE_INSIDE := 20 * SUB  # over the edge he ends standing this far in

var x := 0             # feet, centre
var y := 0
var vx := 0
var vy := 0
var state: int = State.AIR
var state_frame := 0
var facing := 1
var ground := -1       # -1 in the air, 0 main platform, k + 1 thin platform k
var jumps_left := AIR_JUMPS
var fast_fall := 0
var slow_vy := 0       # his vy as the last fast fall began: _start_aerial gives it back
var boost := 0         # frames left of a full hop's fast start
var ledge := -1        # the ledge this fighter hangs from or is getting up from
var ledge_cooldown := 0
var ledge_drop := 0     # frames left of the harder fast-fall flick after letting go of a ledge
var ledge_grabs := 0   # grabs since last landing; only the first gives intangibility
var airtime := 0       # frames in the air since last landing, for ledge intangibility
var invuln := 0
var lives := 2
var out_frame := -1  # the sim frame his last life went, for the results' places (attack audit #23); -1 = still in
var buffer := BUFFER_EMPTY  # frames since each button was pressed, 4 bits each
var x_age := 0         # frames since the stick left neutral
var y_age := 0
var prev_input := InputFrame.NEUTRAL
# Combat (MVP §7). spawn() resets all of them; these literals are only the start before it.
var percent := 0       # thousandths of a %
var move := -1         # the move's id in ATTACK and AIR_ATTACK, else -1
var charge := 0        # frames this smash has charged, or this special has been held
var aim := 0           # Moves.Aim, read on the move's aim_frame
var helpless_drift := 100  # % of his air speed in this helpless fall
var air_used := 0      # one bit per special (its id - 16) with air_once he has used since he last landed
var hit_mask := 0      # one bit per player this move has hit, and QUEUED
var delay := 0         # frames this smash's second blow has been held back (Moves.Move.delay_at)
var caught := 0        # a counter's answer: the damage it gives back, tenths of a % (Moves.Hitbox.answer)
var coup := 0          # frames left in which his next smash is repeated by his ancestor
var ghost := 0         # 1 in a smash that is
var hook_x := 0        # the Stepping Stone's place (Sim._stone), world
var hook_y := 0
var hook_angle := 0    # the way of a climb or a throw (Moves.Move.along): hundredths of a degree above the horizontal, the way he faces
# His thrown weapon, one in the world at a time. The Sim moves it (_step_shots): it flies on while he is hit or frozen.
var shot := 0          # its move's id: the hitboxes' frames count its flight; 0 = none
var shot_x := 0
var shot_y := 0
var shot_dir := 1
var shot_age := 0
var shot_left := 0     # frames it still flies; below 0 it is stuck or spent, and back in his hand at 0
var shot_mask := 0     # as hit_mask
var charges := CHARGES # whirls he has left in this life: one goes as a whirl starts
var lifts := 0         # presses that have lifted him in this whirl; in a move with "turns" the frames of his turn left
var sleeve := 0        # frames until his cooldown is over (Moves.Move.cooldown), or: he still keeps the thrown weapon he took (Moves.Move.pockets); its blow is in
var resting := 0       # frames until a special with a `rest` is his again; apart from `sleeve`, so the Medjay's fist and rain do not lock each other
var sleeve_blow := 0   # here, tenths of a %, until he takes another: `caught` is for the answers given at once. For one who gathers
					   # the sun's power (Moves.sun) his bar stands here instead: frames gathered, below 0 the frames of power left
var came := -1         # LANDING: the move he came down in, FELL out of a helpless fall, else -1 (the landing's drawing)
var hitlag := 0        # frozen frames left
var stun := 0          # hitstun or shieldstun left; DIZZY: tenths of a frame; lying: the down timer
var kb_speed := 0      # launch speed along kb_angle
var kb_angle := 0      # hundredths of a degree, world
var shield_hp := 50000 # thousandths
var dodged := 0        # 0 no air dodge used, 1 a plain one, 2 one with a direction
var land_lag := 2      # how long this LANDING, or this getup or tech roll, lasts; in an air dodge FROM_TUMBLE or 2
var guard_hits := 0    # hits blocked in a row, 0 to 10
var shield_wait := 0   # frames before the shield regrows
var parry_lock := 0    # frames left in which a drop gives no parry (PARRY_LOCK after a block, PARRY_OFF for this drop)
var parried := 0       # 1 from a parry to the end of its shieldstun: he then acts at once, with no drop
var grab_kind := 0     # GRAB: 0 standing, 1 dash, 2 pivot; THROW: 0 forward, 1 back, 2 up, 3 down
var partner := 0       # player number + 1 of the fighter he holds or is held by, 0 = none
var hold := 0          # HELD: the hold left, thousandths of a frame
var grab_immune := 0   # frames nobody can grab him
var no_grab_from := 0  # player number + 1 of the attacker who may not grab him (he blocked his hit), for no_grab_wait
var no_grab_wait := 0
var hold_armour := 0   # HELD: damage others dealt him in this hold, thousandths of a %
var catch_wait := 0    # SHIELD: frames before a shield grab, after shieldstun
var stool_wait := 0    # frames before he may footstool again: over 0 after a footstool, under 0 after an attack
var _stool := -1       # set by the Sim before each step: the fighter under his feet he may footstool, or -1
var _stooled := -1     # this step's footstool: whom he stepped on, or -1
var rebound := 0       # the attacker's shield pushback, signed
var tilt_x := 0        # the bubble's offset, sub-pixels
var tilt_y := 0
var dodge_stale := 0   # 0 to 5
var dodge_tick := 0
var dodge_rest := 0
var locks := 0         # locks since this knockdown began
var tech_wait := 0     # frames left of TECH_LOCK since the Shield press in a tumble that counts for the tech
var wall_jumps := 0    # wall jumps since he last stood, hung or was KO'd: each rises less (WALL_JUMP_RISE)
var kb_from := 0       # who launched him: player number + 1, 0 = not a hit
var launched := 0      # 1 once this launch has started: a later freeze does not start it again
var fly_f0 := 0        # the tumble's F, for the speed-up
var fly_f := 0         # the speed-up's progress, thousandths of a frame
var sdi_wait := -1     # -1 = no SDI in this freeze
var sdi_buf := 0       # the input of the waiting SDI push
var sdi_mult := 100    # the SDI strength of the hit that froze him (Moves.Hitbox.sdi)
var short_hop := 0     # 1 from a short hop's take-off until he lands
var stale := 0         # stale queue: 9 slots of 7 bits, newest in bits 0 to 6 (Combat.push_stale)
var smash_dir := 0     # InputFrame.C_* of the last Smash press; TILT_AIM + C_* after a Tilt or Special stick's press
var flicks := FLICKS_EMPTY  # frames since each dodge and dash flick, 4 bits each
var top_fall := 0      # frames in a row at top fall speed
var invincibility := 0 # frames of respawn invincibility left
var stuck_wait := 0    # frames until he can be driven into the floor again
var doomed := 0        # 1 while this launch KOs him with no one steering (the Sim's kill check): the view's kill mark
var hit_frame := 0     # the sim frame of his last hit, grab or throw: hit_by scores his KO for Sim.KO_CREDIT frames after it
var hit_by := 0        # who hit, grabbed or threw him last: player number + 1. Apart from kb_from, which an air dodge clears

const FIELDS: Array[StringName] = [&"x", &"y", &"vx", &"vy", &"state", &"state_frame", &"facing", &"ground",
	&"jumps_left", &"fast_fall", &"boost", &"ledge", &"ledge_cooldown", &"ledge_drop", &"ledge_grabs", &"airtime",
	&"invuln", &"lives", &"buffer", &"x_age", &"y_age", &"prev_input",
	&"percent", &"move", &"charge", &"hit_mask", &"hitlag", &"stun", &"kb_speed", &"kb_angle", &"shield_hp", &"dodged",
	&"land_lag", &"guard_hits", &"shield_wait", &"rebound", &"tilt_x", &"tilt_y", &"dodge_stale", &"dodge_tick",
	&"dodge_rest", &"locks", &"kb_from", &"fly_f0", &"fly_f", &"sdi_wait", &"sdi_buf", &"sdi_mult", &"short_hop", &"stale",
	&"smash_dir", &"flicks", &"top_fall", &"invincibility", &"launched", &"parry_lock", &"parried",
	&"grab_kind", &"partner", &"hold", &"grab_immune", &"no_grab_from", &"no_grab_wait", &"hold_armour", &"catch_wait", &"stool_wait", &"out_frame", &"doomed", &"hit_frame",
	&"hit_by", &"aim", &"air_used", &"helpless_drift", &"delay", &"caught", &"coup", &"ghost", &"hook_x", &"hook_y", &"hook_angle",
	&"shot", &"shot_x", &"shot_y", &"shot_dir", &"shot_age", &"shot_left", &"shot_mask", &"stuck_wait", &"tech_wait", &"wall_jumps", &"charges", &"lifts", &"sleeve", &"sleeve_blow", &"came", &"slow_vy", &"resting"]

# Settings, not state: the Sim sets both before spawn(). A Fighter made by hand gets the defaults and no moves.
var _t: Tuning
var _taunt_body: Boxes  # his body in each drawing of his taunt, and of a special he is not at his place in (the Medjay floats); null: the column
var _moves: Moves
var _body: Boxes  # his body in each drawing; null: the column
var _arena: Stage  # for the ledge drawings, which hang from its corner

# hurtboxes() as last worked out, and what for: not state, a wrong one is never used.
var _hurt_for: Array = []
var _hurt: Array[PackedInt32Array] = []

# Scratch, written first in every step (MVP §4.6 step 0): where the step began, for the hitboxes' sweep (MVP §5),
# and this step's flags.
var _x0 := 0
var _y0 := 0
var _f0 := 0
var _sun0 := 0  # his sun bar then (the Sim's "sun_full" and "sun_end")
var _move0 := -1
var _facing0 := 1
var _ground0 := -1
var _stunned := false
var _landed_now := false
var _froze := false     # this step was one of his frozen ones
var _bounce := -1
var _teched := -1     # this step's tech: 0 on the floor, 1 on a wall, 2 under the stage (the Sim's "tech" event)
var _wall := 0        # written before his logic each step: the side of the main platform he touches in the air, -1 its left face, 1 its right, 0 none
var _off_stage := false  # written beside it: not over the main floor, or under it
var _wall_jumped := 0 # this step's wall jump: the face he left (the Sim's "walljump" event)
var _set_vy := false  # his special set vy itself this step: no gravity
var _probe := false  # the Sim's kill check steps him alone: his input was read once, so step() does not read it again

# This frame's input, read once in step(). Not state: it comes from the input.
var _input := 0
var _sx := 0
var _sy := 0


func _init() -> void:
	_t = Tuning.new()
	_moves = Moves.new()
	_move0 = -1


func spawn(px: int, py: int) -> void:
	_enter(State.AIR)  # first, so leaving a dodge here stales nothing: the reset below wins
	x = px * SUB
	y = py * SUB
	vx = 0
	vy = 0
	ground = -1
	ledge = -1
	ledge_cooldown = 0
	ledge_drop = 0
	buffer = BUFFER_EMPTY  # prev_input stays: a button held through the KO is no new press
	jumps_left = _t.air_jumps
	fast_fall = 0
	slow_vy = 0
	boost = 0
	ledge_grabs = 0
	airtime = 0
	percent = 0
	move = -1
	charge = 0
	aim = 0
	air_used = 0
	helpless_drift = 100
	delay = 0
	caught = 0
	coup = 0
	ghost = 0
	hook_x = 0
	hook_y = 0
	hook_angle = 0
	shot = 0
	shot_x = 0
	shot_y = 0
	shot_dir = 1
	shot_age = 0
	shot_left = 0
	shot_mask = 0
	charges = CHARGES
	lifts = 0
	sleeve = 0
	sleeve_blow = 0
	resting = 0
	came = -1
	hit_mask = 0
	hitlag = 0
	stun = 0
	kb_speed = 0
	kb_angle = 0
	shield_hp = _t.shield_max
	dodged = 0
	land_lag = _t.landing_frames
	guard_hits = 0
	shield_wait = 0
	rebound = 0
	tilt_x = 0
	tilt_y = 0
	dodge_stale = 0
	dodge_tick = 0
	dodge_rest = 0
	locks = 0
	tech_wait = 0
	wall_jumps = 0
	kb_from = 0
	launched = 0
	fly_f0 = 0
	fly_f = 0
	sdi_wait = -1
	sdi_buf = 0
	sdi_mult = 100
	short_hop = 0
	parried = 0
	stale = 0
	smash_dir = 0
	flicks = FLICKS_EMPTY
	top_fall = 0
	invincibility = 0
	partner = 0
	hold = 0
	grab_immune = 0
	no_grab_from = 0
	no_grab_wait = 0
	hold_armour = 0
	catch_wait = 0
	stool_wait = 0
	stuck_wait = 0
	doomed = 0
	hit_frame = 0
	hit_by = 0


## Called by the Sim when this fighter leaves the blast zone.
func ko(respawn_px: Vector2i) -> void:
	lives -= 1
	spawn(respawn_px.x, respawn_px.y)
	invuln = 0
	_enter(State.OUT if lives <= 0 else State.RESPAWN)


func intangible() -> bool:
	if state == State.RESPAWN or (state == State.GETUP and state_frame < _t.getup_invuln):
		return true
	if (state == State.SHIELD_BREAK and state_frame < BREAK_FLIGHT_SAFE) or (state == State.BREAK_DOWN and state_frame >= DOWN_BOUND):
		return true
	if _dodging():
		var w: Vector2i = _dodge_window()
		if state_frame >= w.x and state_frame <= w.y:
			return true
	if _moves.has_windows and move >= 0 and attacking() and _within(_moves.get_move(move).safe):
		return true
	return invuln > 0 and not (state == State.LEDGE_HANG and state_frame < LEDGE_VULNERABLE)


## Hits connect on him and do nothing else (MVP §5).
func invincible() -> bool:
	return invincibility > 0 or (state == State.THROW and partner != 0)  # a thrower until his throw lets go (W Throw)


## His grab, or a special that catches as one, can catch now.
func grabbing() -> bool:
	return state == State.GRAB or (state == State.SPECIAL and _within(_moves.get_move(move).seize))


## He holds a fighter: holding, pummelling, or throwing until the release, or in a special that carries him.
func holding() -> bool:
	return partner != 0 and (state == State.GRAB_HOLD or state == State.GRAB_PUMMEL or state == State.THROW or state == State.SPECIAL)


const PUSH_HIT_WAIT := 8  # Ultimate: no push body in the freeze of a hit and for 8 frames after it

## He has a push body on the ground (MVP §5 step 2b): fighters on one surface block and shove each other. None while
## frozen, just hit, rolling, dodging, at a ledge, or in a grab's hold.
func pushes() -> bool:
	if ground < 0 or hitlag > 0 or holding() or (_t.push_front <= 0 and _t.push_back <= 0):
		return false
	match state:
		State.OUT, State.RESPAWN, State.LEDGE_HANG, State.LEDGE_CLIMB, State.LEDGE_ROLL, State.LEDGE_JUMP, State.ROLL_F, \
				State.ROLL_B, State.SPOT_DODGE, State.AIR_DODGE, State.GETUP_ROLL_F, State.GETUP_ROLL_B, State.HELD, State.STUCK:
			return false
		State.HITSTUN, State.TUMBLE, State.DOWN_DAMAGE:
			return state_frame >= PUSH_HIT_WAIT
	return not (_moves.has_windows and move >= 0 and (state == State.ATTACK or state == State.SPECIAL) and _within(_moves.get_move(move).no_body))


## He has the soft push body of the air. Not in a launch that KOs him: the kill check flew it without anyone near.
func pushes_in_air() -> bool:
	if ground >= 0 or hitlag > 0 or doomed == 1 or (_t.push_front <= 0 and _t.push_back <= 0):
		return false
	match state:
		State.AIR, State.AIR_ATTACK, State.TREAD_FALL, State.EDGE_SLIP, State.TRUMPED, State.REBOUND, State.STOOLED, State.GRAB_RELEASE, State.HELPLESS:
			return not (_moves.has_windows and state == State.AIR_ATTACK and move >= 0 and _within(_moves.get_move(move).no_body))
		State.HITSTUN, State.TUMBLE:
			return state_frame >= PUSH_HIT_WAIT
		State.SPECIAL:
			return move < 0 or not climbing() and not _within(_moves.get_move(move).no_body)
	return false


## How far his push body reaches from his feet toward `dir` (1 right, -1 left), sub-pixels.
func push_reach(dir: int) -> int:
	return (_t.push_front if facing == dir else _t.push_back) * SUB


## On a move's `close_in` frames: his step takes him in close.
func closing_in() -> bool:
	return _moves.has_close_in and move >= 0 and attacking() and _within(_moves.get_move(move).close_in)


func shielding() -> bool:
	return state == State.SHIELD or state == State.SHIELD_STUN


## The parry window: the first `parry_frames` of a drop that is allowed one (research [03] 1.6). A hit on the bubble or
## the body now is parried.
func parrying() -> bool:
	return state == State.SHIELD_DROP and state_frame < _t.parry_frames and parry_lock == 0


## The bubble: centre x, centre y and radius, sub-pixels, world space (MVP §6.6). It shrinks to 15 % of
## shield_size as the shield empties.
func shield_circle() -> Vector3i:
	var r: int = _t.shield_size * SUB * (shield_hp * 85 / _t.shield_max + 15) / 100
	if parrying():
		r = _t.shield_size * SUB  # the parry is always full size
	return Vector3i(x + tilt_x, y - SHIELD_Y + tilt_y, r)


func attacking() -> bool:
	return state == State.ATTACK or state == State.AIR_ATTACK or state == State.SPECIAL


## The sun's power is on.
func powered() -> bool:
	return _moves.sun >= 0 and sleeve_blow < 0


## How full his bar is, 0 to SUN_FULL; the power left while it is on, 0 to SUN_POWER. For the view, with powered().
func sun_bar() -> int:
	return absi(sleeve_blow) if _moves.sun >= 0 else 0


## Frames until a special with a cooldown is his again.
func cooling() -> int:
	return sleeve if _moves.cools else 0


## A speed of his own steps or drift: the sun's power makes him slow.
func _pace(speed: int) -> int:
	return speed * SUN_PACE / 100 if powered() else speed


## In a move that clanks (on the ground) and whose armour counts.
func clanks() -> bool:
	return state == State.ATTACK or state == State.SPECIAL


## Whether hitbox h of his move is one for his aim, for where he is and for how long he held it.
func box_on(h: Moves.Hitbox) -> bool:
	return ((h.aim < 0 or h.aim == aim) and (h.pet < 0 or h.pet == int(pet_home())) and (not h.ghost or ghost == 1) and (h.place < 0 or h.place == int(ground < 0))
			and (h.held.y == 999 and h.held.x == 0 or (charge >= h.held.x and charge <= h.held.y)))


## What he had gathered as he threw the monkey, 0 to PET_FULL: the low bits of hook_y, over them the scratches it has added (Sim._step_pet).
func pet_charge() -> int:
	if shot != 0 and _moves.get_move(shot).skewer >= 0:  # his javelin: in hook_angle, for hook_x and hook_y are his caltrops'
		return hook_angle
	return hook_y & PET_BITS if not pet_home() else 0


## The monkey is with him: not thrown, or back again.
func pet_home() -> bool:
	return shot == 0 or not _moves.get_move(shot).pet


## Fighter t under this one's rum: frames he is still soaked (more than 0, in whole WET_STEP) or burning (less), or 0. Eight bits each in
## sleeve_blow, which nobody else with a "soak" uses.
func wet(t: int) -> int:
	var v: int = (sleeve_blow >> (t * WET_BITS)) & (2 * WET_BURNS - 1) if _moves.soaks else 0
	return v * WET_STEP if v < WET_BURNS else WET_BURNS - v


func set_wet(t: int, v: int) -> void:
	sleeve_blow = sleeve_blow & ~((2 * WET_BURNS - 1) << (t * WET_BITS)) | ((mini((v + WET_STEP - 1) / WET_STEP, WET_BURNS - 1) if v >= 0 else WET_BURNS + mini(-v, WET_BURNS - 1)) << (t * WET_BITS))


## His move, or null when he is in none.
func _now() -> Moves.Move:
	return _moves.get_move(move) if move >= 0 and attacking() else null


func _within(window: Vector2i) -> bool:
	return state_frame >= window.x and state_frame <= window.y


## He stands ready to catch a blow from the front.
func countering() -> bool:
	return state == State.SPECIAL and _within(_moves.get_move(move).counter)


## His shield will take the next blow from the front.
func guarding() -> bool:
	return move >= 0 and attacking() and hit_mask & GUARDED == 0 and _within(_moves.get_move(move).guard)


## Whose the thrown weapon of player `own` is now: his, or the one's who turned it round.
func shot_owner(own: int) -> int:
	return (shot_mask >> TURNED & 15) - 1 if shot_mask >> TURNED & 15 else own


## The edge moves him: no gravity, no floor, no walls.
func climbing() -> bool:
	if state != State.SPECIAL:
		return false
	return state_frame <= _moves.get_move(move).climb


## His comrades' shields are round him.
func walled() -> bool:
	return state == State.SPECIAL and _within(_moves.get_move(move).wall)


## A beast has struck: the next one wakes, after the last the first again. `charges` counts them, and is full again in a new life.
func wake() -> void:
	hit_mask |= WOKE
	charges -= 1
	if CHARGES - charges >= _moves.get_move(Moves.NAMES.size() + 1).rungs.size():
		charges = CHARGES


## He whirls: whom it has struck comes along (Sim._drag_along).
func whirling() -> bool:
	if state != State.SPECIAL:
		return false
	var mv: Moves.Move = _moves.get_move(move)
	return mv.whirl_to >= 0 and state_frame > mv.hold_at and state_frame <= mv.whirl_to


## A smash waits on its charge frame right now.
func charging() -> bool:
	var mv: Moves.Move = _moves.get_move(move) if state == State.ATTACK else null
	return mv != null and charge > 0 and state_frame == mv.charge


## Where he can be hit and grabbed, as [ax, ay, bx, by, r, part, status], sub-pixels, world space; status 0 normal, 1 invincible,
## 2 intangible. His body in the drawing on show (core/boxes.gd) when the tuning's drawn_bodies is on and that drawing is
## baked, else the column.
func hurtboxes() -> Array[PackedInt32Array]:
	var special: String = ""
	if _taunt_body != null and (state == State.TAUNT or state == State.SPECIAL):
		special = "taunt" if state == State.TAUNT else _moves.names[move]
	if special != "" and _taunt_body.has(special):  # where he is drawn: the Shaolin is up on his staff
		var rows := _taunt_body.hurt_rows(special, _taunt_body.cell(special, state_frame), x, y, facing)
		for i in rows.size():
			var row: PackedInt32Array = rows[i]
			row.append(2 if intangible() else (1 if invincible() else 0))
			rows[i] = row
		return rows
	if _t.drawn_bodies == 0 or _body == null or _flat():
		return column()
	var d: Array = drawn()
	if d.is_empty() or not _body.has(d[0]):
		return column()
	var key: Array = [d[0], _body.cell(d[0], d[1]), d[2], x, y, 2 if intangible() else (1 if invincible() else 0)]
	var corner: PackedInt32Array = _body.anims[d[0]].corner
	var px: int = x
	var py: int = y
	if not corner.is_empty() and _arena != null:  # as main.gd's _at_corner
		if corner.size() > 2 and d[1] >= corner[2]:
			py = mini(y, _arena.floor_y)
		else:
			px = _arena.ledge_x(0 if facing == 1 else 1) + facing * corner[0]
			py = _arena.floor_y + corner[1]
	key.append(px)
	key.append(py)
	if key != _hurt_for:
		_hurt_for = key
		_hurt = _body.hurt_rows(d[0], key[1], px, py, d[2])
		for i in _hurt.size():
			var row: PackedInt32Array = _hurt[i]
			row.append(key[5])
			_hurt[i] = row
	return _hurt.duplicate()  # the caller may put the bubble before them


## [animation, frame, facing] of the drawing main.gd's _anim shows for this state, as far as it can be told from the state alone
## (tests/view/test_drawn_body.gd compares the two); [] = the column. Walks, runs, jumps and falls have one body for all their drawings.
func drawn() -> Array:
	var t: int = state_frame
	match state:
		State.IDLE, State.RESPAWN:
			return ["idle", 0, facing]
		State.WALK:
			return ["walk", 0, facing]
		State.RUN:
			return ["run", 0, facing]
		State.DASH:
			return ["dash" if _body.has("dash") else "run", t, facing]
		State.TURN:
			return _paced("turn", _t.turn_frames) if _body.has("turn") else ["idle", 0, facing]
		State.TURN_DASH:
			if _body.has("turn_dash"):
				return ["turn_dash", t, facing]
			return _paced("turn", TURN_DASH_FRAMES) if _body.has("turn") else ["run", 0, facing]
		State.RUN_TURN:
			if _body.has("turn_run"):
				return ["turn_run", braked(_body.length("turn_run")), facing]
			return ["skid", braked(_body.length("skid")), -facing if vx * facing < 0 else facing]
		State.SKID:
			return ["skid", braked(_body.length("skid")), facing]
		State.AIR:
			if stool_wait > 0 and vy < 0 and _body.has("footstool_jump"):
				return ["footstool_jump", (STOOL_WAIT - stool_wait) * _body.length("footstool_jump") / STOOL_WAIT, facing]
			if fast_fall != 0 and _body.has("fastfall"):
				return ["fastfall", 0, facing]
			return ["fall" if vy >= 0 else ("double_jump" if jumps_left == 0 and _body.steady("double_jump") else "jump"), 0, facing]
		State.LANDING:
			if came >= 0 and came < Moves.NAMES.size() and _body.has(Moves.NAMES[came] + "_land"):
				return _paced(Moves.NAMES[came] + "_land", land_lag)
			if came >= Moves.NAMES.size() and _moves.names[came].ends_with("_air") and _body.has(_moves.names[came] + "_land"):  # the Medjay's kick
				return _paced(_moves.names[came] + "_land", land_lag)
			if (came == FELL or came >= Moves.NAMES.size()) and _body.has("special_land"):
				return _paced("special_land", land_lag)
			return _paced("landing_lag" if land_lag > _t.heavy_landing_frames else "land", land_lag)
		State.LEDGE_HANG:
			var catch_len: int = _body.length("ledge_catch") if _body.has("ledge_catch") else 0
			return ["ledge_catch", t, facing] if t < catch_len else ["ledge_hang", t - catch_len, facing]
		State.LEDGE_JUMP:
			return ["ledge_jump" if _body.has("ledge_jump") else "jump", t, facing]
		State.ATTACK, State.AIR_ATTACK, State.SPECIAL:
			return _drawn_move()
		State.HELPLESS:
			return ["helpless" if _body.has("helpless") else "fall", t, facing]
		State.SHIELD_BREAK:
			return ["shield_break", mini(t, 39), facing]
		State.DIZZY_END:
			var out_len: int = _body.length("dizzy_out") if _body.has("dizzy_out") else 0
			return ["dizzy_out", t - (DIZZY_END_FRAMES - out_len), facing] if out_len > 0 and t >= DIZZY_END_FRAMES - out_len else ["dizzy", t, facing]
		State.BREAK_DOWN:
			var down: int = _body.length("knockdown")
			if t < 25:
				return ["knockdown", mini(t * down / 25, down - 1), facing]
			return ["getup", (t - 25) * _body.length("getup") / maxi(_t.break_stand_frames, 1), facing]
		State.ROLL_F:
			return _paced("roll_f", _dodge_frames())
		State.ROLL_B:
			return _paced("roll_b", _dodge_frames())
		State.SPOT_DODGE:
			return _paced("spot_dodge", _dodge_frames())
		State.AIR_DODGE:
			return _paced("air_dodge", _dodge_frames())
		State.HITSTUN:
			if kb_angle % 18000 == 0 and _body.has("hurt_low") and ground < 0:  # carried on a blade: one steady picture
				return ["hurt_low", mini(t, 5), facing]
			if ground < 0 and _body.has("hurt_spike") and absi(kb_angle - 27000) <= 4500:
				return ["hurt_spike", t, facing]
			if ground < 0 and _body.has("hurt_air"):
				return ["hurt_air", t, facing]
			var hurt: String = "hurt_high" if absi(kb_angle - 9000) <= 2500 else ("hurt_low" if t + stun >= 18 else "hit")
			return [hurt if _body.has(hurt) else "hit", t, facing]
		State.TUMBLE:
			if _body.has("hurt_heavy"):
				var heavy: int = BLOWN.get(_body.fighter, _body.length("hurt_heavy"))
				return ["hurt_heavy", t, facing] if t < heavy else ["tumble", t - heavy, facing]
			return ["tumble", t, facing]
		State.KNOCKDOWN:
			return ["down_wait", t - DOWN_BOUND, facing] if t >= DOWN_BOUND and _body.has("down_wait") else ["knockdown", t, facing]
		State.DOWN_DAMAGE:
			return ["knockdown", _body.length("knockdown") - 1, facing] if _body.has("knockdown") else []
		State.GETUP:
			return _paced("getup", _t.getup_frames)
		State.GETUP_ROLL_F, State.GETUP_ROLL_B:
			return _paced(PLAIN[state], land_lag)  # a tech's is longer than a getup's
		State.GRAB:
			var grab: String = ["grab", "grab_dash", "grab_pivot"][grab_kind]
			return [grab, mini(t, _body.length(grab) - 1), -facing if grab_kind == 2 else facing] if _body.has(grab) else []
		State.GRAB_HOLD:  # the view shows no second pull after a pummel: a few frames
			var pull: int = _body.length("grab_pull") if _body.has("grab_pull") else 0
			return ["grab_pull", t, facing] if t < pull else ["grab_hold", t - pull, facing]
		State.THROW:
			var throw: String = ["throw_f", "throw_b", "throw_u", "throw_d"][grab_kind]
			return [throw, mini(t, _body.length(throw) - 1), facing] if _body.has(throw) else []
		State.SHIELD_DROP:
			return ["parry" if _body.has("parry") else "shield", t, facing] if parrying() else ["idle", 0, facing]
		State.STUCK:
			return []
	var plain: String = PLAIN.get(state, "")
	return [plain, t, facing] if plain != "" and _body.has(plain) else []


## Strip `anim` spread over `frames` frames of the state.
## Braking out of a run or turning in one: the frame to show of a strip `length` long, so that its last one comes as he stands.
## How long that takes goes by his speed and his grip.
func braked(length: int) -> int:
	var each: int = maxi(_t.traction * (_t.run_turn_brake if state == State.RUN_TURN else _t.stop_brake) / 100, 1)
	var last: int = state_frame + (absi(vx) + each - 1) / each - 1
	return mini(state_frame * (length - 1) / maxi(last, 1), length - 1)


func _paced(anim: String, frames: int) -> Array:
	return [anim, state_frame * _body.length(anim) / maxi(frames, 1), facing] if _body.has(anim) else []


## drawn() in a move: main.gd's _anim for ATTACK, AIR_ATTACK and SPECIAL.
func _drawn_move() -> Array:
	var mv: Moves.Move = _moves.get_move(move)
	if mv == null:
		return []
	var t: int = state_frame
	var strip: String = mv.name
	if aim != Moves.Aim.STRAIGHT and _body.has("%s_%s" % [mv.name, Moves.AIM_NAMES[aim]]):
		strip = "%s_%s" % [mv.name, Moves.AIM_NAMES[aim]]
	if state == State.SPECIAL and mv.bounce > 0:  # FighterProps.bounce_tick, in whole numbers
		var left: int = mv.bounce_turn - charge
		if left < mv.bounce_turn * 2 / 3:
			left += mv.bounce_turn
		t = mv.bounce_turn * 2 - (left * maxi(mv.bounce_open - t, 0) + mv.bounce_open - 1) / mv.bounce_open + maxi(t - mv.bounce_open, 0)
	if charging() and _body.has(strip + "_charge"):
		return [strip + "_charge", charge, facing]
	if state == State.ATTACK and charge > 0 and state_frame == mv.charge + 1 and _body.has(strip + "_release"):
		return [strip + "_release", 0, facing]
	if walled() and absi(vx) >= SUB / 2 and _body.has(strip + "_march"):
		return [strip + "_march", charge, facing]
	if state == State.SPECIAL and charge > 0 and state_frame == mv.hold_at and _body.has(strip + "_hold"):
		return [strip + ("_air_hold" if ground < 0 and _body.has(strip + "_air_hold") else "_hold"), charge, facing]
	if state == State.SPECIAL and _body.has(strip + "_fwd") and state_frame >= mv.movement[-1].x and absi(vx) >= SUB / 2:  # he hangs from the scarab
		return [strip + ("_fwd" if vx * facing > 0 else "_bwd"), state_frame - mv.movement[-1].x, facing]
	if whirling():
		var n: int = state_frame - mv.hold_at - 1
		return [strip, mv.hold_at + 1 + (n if charge * 2 >= mv.whirl_full else n * 2 / 3), facing]
	if state == State.SPECIAL and hit_mask & LANDED != 0 and _body.has(strip + "_hit"):
		if mv.drop == Moves.NONE:
			return [strip + "_hit", t, facing]
		if aim == Moves.Aim.STRAIGHT and hitlag > 0:
			return [strip + "_hit", maxi(_body.length(strip + "_hit") - hitlag, 0), facing]
	return [strip + "_air" if state == State.SPECIAL and ground < 0 and strip != "pin" and not mv.own_leap and _body.has(strip + "_air") else strip, t, facing]


## The Shaolin's slide: a rule of the move, he passes under what flies at his head, though his drawn head is higher.
func _flat() -> bool:
	return _moves.has_windows and move >= 0 and attacking() and _moves.get_move(move).flat and _within(_moves.get_move(move).low)


## The column of old: body, legs and head round his ground point, the posture by the state (MVP §5). The footstool still goes by it.
func column() -> Array[PackedInt32Array]:
	var p: Array[int] = HURT_STAND
	if _flat():
		p = HURT_SLIDE
	elif state == State.CROUCH or state == State.STUCK or (_moves.has_windows and move >= 0 and attacking() and _within(_moves.get_move(move).low)):
		p = HURT_CROUCH
	elif state == State.KNOCKDOWN or state == State.DOWN_DAMAGE or state == State.BREAK_DOWN:
		p = HURT_LIE
	var status: int = 2 if intangible() else (1 if invincible() else 0)
	var px: int = SUB * _t.size / 100
	var out: Array[PackedInt32Array] = []
	for part in 3:
		var i: int = part * 4
		out.append(PackedInt32Array([x + facing * p[i] * px, y + p[i + 1] * px, x + facing * p[i + 2] * px,
			y + p[i + 3] * px, p[12] * px, part, status]))
	return out


func _dodging() -> bool:
	return state == State.ROLL_F or state == State.ROLL_B or state == State.SPOT_DODGE or state == State.AIR_DODGE


## The dodge's length at its staling level; an air dodge's does not stale.
func _dodge_frames() -> int:
	match state:
		State.ROLL_F:
			return Combat.dodge_frames(DODGE_ROLL_F_FRAMES, DODGE_ROLL_F_RATE, dodge_stale)
		State.ROLL_B:
			return Combat.dodge_frames(DODGE_ROLL_B_FRAMES, DODGE_ROLL_B_RATE, dodge_stale)
		State.SPOT_DODGE:
			return Combat.dodge_frames(DODGE_SPOT_FRAMES, DODGE_SPOT_RATE, dodge_stale)
	return _air_dodge_length() if dodged == 2 else _t.airdodge_frames


## The dodge's intangible state_frames at its staling level, first to last (MVP §6.6): its first frame and its count
## each go a fifth of the way to their level-5 values per level, each rounded down.
func _dodge_window() -> Vector2i:
	var s: Array[int] = DODGE_SAFE_AIR_DIR if dodged == 2 else DODGE_SAFE_AIR
	match state:
		State.ROLL_F:
			s = DODGE_SAFE_ROLL_F
		State.ROLL_B:
			s = DODGE_SAFE_ROLL_B
		State.SPOT_DODGE:
			s = DODGE_SAFE_SPOT
	var n: int = dodge_stale
	var first: int = s[0] - 1 + (s[2] - s[0]) * n / DODGE_STALE_MAX
	var count: int = ((s[1] - s[0] + 1) * (DODGE_STALE_MAX - n) + (s[3] - s[2] + 1) * n) / DODGE_STALE_MAX
	return Vector2i(first, first + count - 1)


## The directional air dodge's length, blended by how far its angle is above or below the horizontal.
func _air_dodge_length() -> int:
	var el: int = kb_angle if kb_angle <= 9000 else (18000 - kb_angle if kb_angle <= 27000 else kb_angle - 36000)
	if el >= 0:
		return _t.airdodge_dir_frames + (_t.airdodge_up_frames - _t.airdodge_dir_frames) * el / 9000
	return _t.airdodge_dir_frames + (_t.airdodge_down_frames - _t.airdodge_dir_frames) * (0 - el) / 9000


## Leaving a dodge by any route stales the next ones (MVP §6.6).
func _enter(s: int) -> void:
	if _dodging():
		dodge_stale = mini(dodge_stale + 1, DODGE_STALE_MAX)
		dodge_rest = DODGE_STALE_REST
	if state == State.STUCK:
		stuck_wait = STUCK_WAIT  # whichever way he came out
	if attacking():
		stool_wait = -STOOL_AFTER_ATTACK
	if s == State.LANDING:
		came = move if state == State.AIR_ATTACK or state == State.SPECIAL else (FELL if state == State.HELPLESS else -1)
	state = s
	state_frame = 0
	if s != State.ATTACK and s != State.AIR_ATTACK and s != State.SPECIAL:
		move = -1
	if s == State.HELD:
		air_used = 0


## Enters `s` unless already in it, so a state held from step to step keeps counting its frames.
func _become(s: int) -> void:
	if state != s:
		_enter(s)


static func _approach(value: int, target: int, amount: int) -> int:
	if value < target:
		return mini(value + amount, target)
	return maxi(value - amount, target)


## How far a move of `d` has gone after `t` frames: steady to frame `a`, then slowing evenly to a stop at frame `b`.
static func _eased(t: int, a: int, b: int, d: int) -> int:
	if t >= b:
		return d
	if t <= a:
		return d * 2 * t / (a + b)
	return d * (2 * t * (b - a) - (t - a) * (t - a)) / ((a + b) * (b - a))


## Ultimate's control (MVP §4.7.1): speed up by `a` toward a target not reached yet; slow by `b` with the
## stick at rest or when faster than the target.
func _drive(t: int, a: int, b: int) -> void:
	if t != 0 and (vx * t <= 0 or absi(vx) < absi(t)):
		vx = _approach(vx, t, a)
	else:
		vx = _approach(vx, t, b)


## FIELDS, written out: a rollback saves every fighter on every frame it steps again, and 95 look-ups by name each
## were a good part of that (the 4-player lag hunt, 23 Dec). The same numbers in the same places as the by-name
## versions below; a field added to FIELDS goes into both lists here too, in its place (tests/core/test_state_copy.gd
## fails until it does).
func write_state(out: PackedInt64Array, at: int) -> void:
	out[at + 0] = x
	out[at + 1] = y
	out[at + 2] = vx
	out[at + 3] = vy
	out[at + 4] = state
	out[at + 5] = state_frame
	out[at + 6] = facing
	out[at + 7] = ground
	out[at + 8] = jumps_left
	out[at + 9] = fast_fall
	out[at + 10] = boost
	out[at + 11] = ledge
	out[at + 12] = ledge_cooldown
	out[at + 13] = ledge_drop
	out[at + 14] = ledge_grabs
	out[at + 15] = airtime
	out[at + 16] = invuln
	out[at + 17] = lives
	out[at + 18] = buffer
	out[at + 19] = x_age
	out[at + 20] = y_age
	out[at + 21] = prev_input
	out[at + 22] = percent
	out[at + 23] = move
	out[at + 24] = charge
	out[at + 25] = hit_mask
	out[at + 26] = hitlag
	out[at + 27] = stun
	out[at + 28] = kb_speed
	out[at + 29] = kb_angle
	out[at + 30] = shield_hp
	out[at + 31] = dodged
	out[at + 32] = land_lag
	out[at + 33] = guard_hits
	out[at + 34] = shield_wait
	out[at + 35] = rebound
	out[at + 36] = tilt_x
	out[at + 37] = tilt_y
	out[at + 38] = dodge_stale
	out[at + 39] = dodge_tick
	out[at + 40] = dodge_rest
	out[at + 41] = locks
	out[at + 42] = kb_from
	out[at + 43] = fly_f0
	out[at + 44] = fly_f
	out[at + 45] = sdi_wait
	out[at + 46] = sdi_buf
	out[at + 47] = sdi_mult
	out[at + 48] = short_hop
	out[at + 49] = stale
	out[at + 50] = smash_dir
	out[at + 51] = flicks
	out[at + 52] = top_fall
	out[at + 53] = invincibility
	out[at + 54] = launched
	out[at + 55] = parry_lock
	out[at + 56] = parried
	out[at + 57] = grab_kind
	out[at + 58] = partner
	out[at + 59] = hold
	out[at + 60] = grab_immune
	out[at + 61] = no_grab_from
	out[at + 62] = no_grab_wait
	out[at + 63] = hold_armour
	out[at + 64] = catch_wait
	out[at + 65] = stool_wait
	out[at + 66] = out_frame
	out[at + 67] = doomed
	out[at + 68] = hit_frame
	out[at + 69] = hit_by
	out[at + 70] = aim
	out[at + 71] = air_used
	out[at + 72] = helpless_drift
	out[at + 73] = delay
	out[at + 74] = caught
	out[at + 75] = coup
	out[at + 76] = ghost
	out[at + 77] = hook_x
	out[at + 78] = hook_y
	out[at + 79] = hook_angle
	out[at + 80] = shot
	out[at + 81] = shot_x
	out[at + 82] = shot_y
	out[at + 83] = shot_dir
	out[at + 84] = shot_age
	out[at + 85] = shot_left
	out[at + 86] = shot_mask
	out[at + 87] = stuck_wait
	out[at + 88] = tech_wait
	out[at + 89] = wall_jumps
	out[at + 90] = charges
	out[at + 91] = lifts
	out[at + 92] = sleeve
	out[at + 93] = sleeve_blow
	out[at + 94] = came
	out[at + 95] = slow_vy
	out[at + 96] = resting


func read_state(src: PackedInt64Array, at: int) -> void:
	x = src[at + 0]
	y = src[at + 1]
	vx = src[at + 2]
	vy = src[at + 3]
	state = src[at + 4]
	state_frame = src[at + 5]
	facing = src[at + 6]
	ground = src[at + 7]
	jumps_left = src[at + 8]
	fast_fall = src[at + 9]
	boost = src[at + 10]
	ledge = src[at + 11]
	ledge_cooldown = src[at + 12]
	ledge_drop = src[at + 13]
	ledge_grabs = src[at + 14]
	airtime = src[at + 15]
	invuln = src[at + 16]
	lives = src[at + 17]
	buffer = src[at + 18]
	x_age = src[at + 19]
	y_age = src[at + 20]
	prev_input = src[at + 21]
	percent = src[at + 22]
	move = src[at + 23]
	charge = src[at + 24]
	hit_mask = src[at + 25]
	hitlag = src[at + 26]
	stun = src[at + 27]
	kb_speed = src[at + 28]
	kb_angle = src[at + 29]
	shield_hp = src[at + 30]
	dodged = src[at + 31]
	land_lag = src[at + 32]
	guard_hits = src[at + 33]
	shield_wait = src[at + 34]
	rebound = src[at + 35]
	tilt_x = src[at + 36]
	tilt_y = src[at + 37]
	dodge_stale = src[at + 38]
	dodge_tick = src[at + 39]
	dodge_rest = src[at + 40]
	locks = src[at + 41]
	kb_from = src[at + 42]
	fly_f0 = src[at + 43]
	fly_f = src[at + 44]
	sdi_wait = src[at + 45]
	sdi_buf = src[at + 46]
	sdi_mult = src[at + 47]
	short_hop = src[at + 48]
	stale = src[at + 49]
	smash_dir = src[at + 50]
	flicks = src[at + 51]
	top_fall = src[at + 52]
	invincibility = src[at + 53]
	launched = src[at + 54]
	parry_lock = src[at + 55]
	parried = src[at + 56]
	grab_kind = src[at + 57]
	partner = src[at + 58]
	hold = src[at + 59]
	grab_immune = src[at + 60]
	no_grab_from = src[at + 61]
	no_grab_wait = src[at + 62]
	hold_armour = src[at + 63]
	catch_wait = src[at + 64]
	stool_wait = src[at + 65]
	out_frame = src[at + 66]
	doomed = src[at + 67]
	hit_frame = src[at + 68]
	hit_by = src[at + 69]
	aim = src[at + 70]
	air_used = src[at + 71]
	helpless_drift = src[at + 72]
	delay = src[at + 73]
	caught = src[at + 74]
	coup = src[at + 75]
	ghost = src[at + 76]
	hook_x = src[at + 77]
	hook_y = src[at + 78]
	hook_angle = src[at + 79]
	shot = src[at + 80]
	shot_x = src[at + 81]
	shot_y = src[at + 82]
	shot_dir = src[at + 83]
	shot_age = src[at + 84]
	shot_left = src[at + 85]
	shot_mask = src[at + 86]
	stuck_wait = src[at + 87]
	tech_wait = src[at + 88]
	wall_jumps = src[at + 89]
	charges = src[at + 90]
	lifts = src[at + 91]
	sleeve = src[at + 92]
	sleeve_blow = src[at + 93]
	came = src[at + 94]
	slow_vy = src[at + 95]
	resting = src[at + 96]
	_move0 = -1  # no sweep until the next step


## The same by name, as it was: what the written-out copies are tested against.
func write_state_by_name(out: PackedInt64Array, at: int) -> void:
	for i in FIELDS.size():
		out[at + i] = get(FIELDS[i])


func read_state_by_name(src: PackedInt64Array, at: int) -> void:
	for i in FIELDS.size():
		set(FIELDS[i], src[at + i])
	_move0 = -1


## Free on the ground (MVP §4.4). The real one is in core/fighter_move.gd; this one is here so the parts before it
## can end a state in it (a script may only call what it or the scripts it extends declare).
func _standing() -> void:
	pass


## A grab press, and the start of a grab. The real ones are in core/fighter_grab.gd; these are here for the shield
## grab and the jab and boost grabs in the parts before it.
func _grab_press() -> bool:
	return false


func _start_grab(_kind: int) -> void:
	pass


## His up special is there to use now (the CPU's way home).
func has_up_special() -> bool:
	var mv: Moves.Move = _moves.get_move(Moves.NAMES.size() + 2)
	return mv != null and (ground >= 0 or not mv.air_once or (air_used >> 2) & 1 == 0)


## A Special press, tried in the states before core/fighter_special.gd, where the real one is.
func _special_press(_only_up: bool = false, _side_too: bool = false) -> bool:
	return false


## The real one is in core/fighter_special.gd: a floor without ledges ends a special that would hang from one.
func _bite_edge(_stage: Stage, _mv: Moves.Move) -> void:
	pass


## The real one is in core/fighter_special.gd: his ball has struck the floor.
func _bounce_off(_was: int, _by: int) -> void:
	pass


## The real one is in core/fighter_special.gd too: a landing can start one.
func _start_special(_id: int) -> void:
	pass
