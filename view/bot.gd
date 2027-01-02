class_name Bot
extends RefCounted
## The CPU (MVP §9): reads the sim and returns one packed input. A pure function of the sim's state: it keeps
## no memory, never writes to the sim and never uses its rng. A sparring partner, not an opponent to beat.

enum Mode { OFF, STAND, SHIELD, FIGHT, JUMP, CROUCH, WALK }  # appended to, never renumbered

## The training dummy's fixed scripts (Training's rows set them): settings, not memory. They act in every mode but
## FIGHT and OFF; a match's CPU (FIGHT, online too) never reads them. No dice but where "random" is named.
static var escape := 0  # the stun over, in the air: 0 nothing, 1 air dodge, 2 jump, 3 attack
static var tech := 0  # a tumble meets the floor: 0 never, 1 in place, 2 toward the other one, 3 away, 4 random
static var getup := 0  # lying: 0 stand, 1 roll in (toward the other one), 2 roll out, 3 attack, 4 random
static var di := 0  # a launch: 0 none, 1 in (against it), 2 out (with it), 3 up, 4 down, 5 random
static var after_shield := 0  # the first frame after shieldstun: 0 holds, 1 grab, 2 attack (the up smash), 3 jump, 4 roll away

const S := Fighter.State
const SUB := Fighter.SUB
const N := InputFrame.NEUTRAL
const CENTRE_X := 240  # px; no respawn point is on it, so the way home always has a side
const RUN_FROM := 120  # px: farther runs, nearer walks (MVP §9 rule 17)
const SLOW_WALK := 590  # subpx a frame: one who walks slower than this (all but the Shinobi and the Medjay)
const SLOW_RUN_FROM := 70  # px: runs from here already
const AERIAL_ROOM := 64  # px: a short-hop aerial carries the CPU about 60 px, so nearer an edge it flies off (rules 13, 16)
const ACT_STATES: Array[int] = [S.IDLE, S.WALK, S.CROUCH, S.TURN, S.TEETER, S.RUN]  # rule 10: may shield
const DROP_STATES: Array[int] = [S.IDLE, S.WALK, S.CROUCH, S.TEETER]  # rule 15: may drop through
const GETUP_NEAR := 48  # px: a target this near gets the getup attack or a roll away (rule 8a)
const GETUP_ROOM := 72  # px: a roll needs this much stage on its side, or it goes the other way
const DODGE_ABOVE := 8  # px: out of jumps and falling past this far over the ledge, it air dodges at it
const KILL_FROM := 90000  # thousandths of a %: a punish uses the side smash from here
const COMBO_DI_BELOW := 50000  # thousandths of a %: under this (and no deadly launch) it DIs out of the follow-up
const STEEP_COS := 3420  # cos 70°: a launch steeper than this is DI'd sideways, toward centre stage
const REACH := 34  # px: rule 11's reach; a lower level waits until 2 px nearer per level under 9 (it is hit first)
const BACK_OVER := 8  # px: the least an edge guard's way back must rise over the floor
const EDGE_GUARD_X := 60  # px: a target this near past the edge, around ledge height, gets a short-hop aerial
const GRAB_REACH := 22  # px: a grab from here lands
const TIP_RANGE := true  # a fighter without specials also side-tilts from his blade's tip (the Ronin, the Knight); false: he walks in to REACH
const DASH_IN := Vector2i(25, 60)  # px past his reach: a punish's dash attack starts from the first, its run in holds from the second
# A fighter with specials (his moves file): the CPU goes by what a special does, not by whose it is.
const REACH_SPARE := 5  # px: his reach is his jab's and side tilt's less this, as REACH is the Gladiator's
const SHOT_NEAR := Vector2i(75, 115)  # px: a thrown axe bites here on a tap,
const SHOT_FAR := Vector2i(145, 185)  # and here held (he comes a little nearer in the wind-up); between the two its handle hits
const BLAST := Vector2i(18, 56)  # px: the pistol's blast finds its man here,
const BOTTLE := Vector2i(45, 115)  # the rum bottle here,
const MONKEY := Vector2i(50, 130)  # the thrown monkey here,
const MONKEY_FAR := 220  # and here with all it can gather,
const MONKEY_DROP := Vector2i(30, 130)  # and thrown down out of the air at one so far under him
const SHOT_SEEN := 90  # px: a shot this near and coming is shielded or jumped
const ROLL := Vector2i(45, 135)  # px: the wind ball meets him in here,
const LEAP := Vector2i(89, 150)  # px: his leap comes down there, steered
const CLOAK := 34  # px: the hand out of the cloak reaches a little farther
const LEAN := Vector2i(60, 110)  # px: he leans on his axe while the other one comes in
const GATE := Vector2i(43, 78)  # px: the Shaolin's golden ghosts shove hardest here
const SLIDE := Vector2i(45, 110)  # px: his slide along the floor finds its man here,
const SLIDE_KICK := 70  # and the kick after it this far on
const WHIRL := Vector2i(45, 130)  # px: from here he gathers for the whirl,
const WHIRL_GO := 70       # and lets go when the other one is this near
const WHIRL_EDGE := 26     # px short of the floor's end he turns it round
const BIRD_HIGH := 50  # px under the floor the Warchief calls his vulture at: lower than a ledge he can catch as he falls;
const BIRD_LOW := 80   # and this low when he is farther than BIRD_OUT from the edge: he drifts nearer as he falls
const BIRD_OUT := 60
const ROLL_ROOM := 150  # and wants its whole way on the floor ahead
const ROLL_AGAIN := Vector2i(240, 50)  # frames: only in the first 50 of every 240 does he begin one, which with its get-up takes longer: never two in a row
const RUN_ROOM := 100  # px of stage it needs ahead
const DROP_ROOM := 40  # px of floor he keeps on both sides before he comes down on his feet, and the least fall onto one below him
const THRUST_HOME := 45  # px past the edge: farther out, his flight behind the blade may bring him in where the climb does not
const THRUST_TRY := 120  # frames that flight is tried for on a copy of him
const THRUST_NEAR := 30  # px, and to its reach: where his thrust strikes with its point
const REEL := Vector2i(36, 68)  # px between them where his thrown sickle catches
const LONG_SMASH := Vector2i(40, 75)  # and where his side smash strikes a worn foe from outside the other's reach
const BOMB := Vector2i(60, 240)  # and where a bomb is worth throwing: ahead of him from BOMB_AHEAD on, else dropped short
const BOMB_AHEAD := 100
const RING := 42  # px: this near his wheel (a neutral special that goes on striking) reaches
const STRONG := 70  # tenths of a %: a blow worth the counter
const LEAP_HOME := Vector2i(90, 50)  # px past the edge and under the floor: farther out and no lower, the leap gets home where the up special falls short
const SURGE_FROM := 60  # px past the edge: farther out, the side special carries him in before his vulture
const CLIMB_X := 60  # px: one on a platform above him and this near sideways gets the full hop up to it
const SUN_FAR := 160   # px: the Medjay begins to gather the sun with every foe this far off,
const SUN_NEAR := 110  # and lets go when one is this near: one blow empties his bar
const SUN_SHOT := 170  # px: a shot this near and coming ends it too
const SUN_BURST := Vector2i(45, 120)  # px: the full bar is set off with the foe in here
const SUN_KILL := 85000  # thousandths of a %: with the sun's power, which launches half as hard again, the side smash comes from here
const RAIN := Vector2i(34, 62)  # px ahead of him where the six balls of the golden rain come down
const RAIN_EDGE := 16  # px to the ledge from which they fall on past it at one below
const RAIN_FAR := Vector2i(80, 125)  # px: one who walks up from here meets them: the first leaves on frame 25
const KICK_OUT := 50   # px past the edge the sand kick is worth going to,
const KICK_DEEP := 100  # and px under the floor its end may leave him: the scarab lifts him 134
const SCARAB_OUT := 90  # px past the edge: farther out he falls nearer before he calls it, to BIRD_HIGH under the floor
const BOUND := Vector2i(40, 130)  # px: the Jaguar's three bounds of the leaping grab, 24 to 97 frames after the press, catch one in here,
const BOUND_HIGH := 44  # or let go a little before he is that near, and no higher over him than this
const BOUND_AIR := Vector2i(16, 52)  # and his one bound in the air
const BOUND_ROOM := 60  # px of floor he wants ahead: the bounds stop at its end, but short of it they find nobody
const SNAKE := Vector2i(34, 76)  # px: the snake of his punch bites here,
const SNAKE_AT := 25  # this many frames after the press
const BEAR := Vector2i(25, 66)  # px: the Highlander's ghost bear strikes here, 24 frames after the press,
const CHARGE := Vector2i(60, 150)  # and his charge meets one who stands here
const ANKLES := Vector2i(50, 110)  # px over him: his climb takes one there by the ankles
const SLOW_UTILT := 20  # frames: an up tilt that hits later (the Jaguar's kick, 37) is nothing for one overhead: the up smash
const CHAIN_AT := 10  # frames from the press until it leaves his hand; it runs out in Moves.Move.chain_out more
const CHAIN_TRY := 30  # frames a throw at the ledge is tried for on a copy of him
const CHAIN_FAR := Vector2i(130, 80)  # px past the edge and under the floor: past the first when he is as low as the second, the chain is short
const CHAIN_LOW := 190  # px under the floor: no chain gets there
const OPEN_ROOM := 150  # px, to a little inside the picture: he keeps so far from the kill line that lies on a floor (Stage.OPEN_LEFT)
const OPEN_WALK := 70  # px: on his feet he comes, and strikes, so near it, to one who stands there; a roll (66 px) still ends inside
const OPEN_DASH := 100  # px: no dash attack toward it from nearer, the longest goes 75; no further blow of a chain either, the Jaguar's three jabs go 60
const BOUNDS_LONG := 180  # px: the run and the bounds of the leaping grab, which nothing stops there
const BROKEN := [Fighter.State.SHIELD_BREAK, Fighter.State.BREAK_DOWN, Fighter.State.DIZZY]
const DRAW := Vector2i(70, 190)  # px: the Ronin begins to hold his draw cut with the foe in here,
const DRAW_LEAD := 8  # frames from letting go to its cut
const LINE := Vector2i(62, 165)  # px: his straight dash meets one in here,
const LINE_TAP := 100  # let go of at once up to here,
const LINE_MORE := 55  # and so much farther with all he can hold
const LINE_HOME := Vector2i(20, 60)  # px past the edge it brings him in from,
const LINE_HIGH := Vector2i(24, 70)  # so far over the floor: it does not rise
const WHOLE_AT := 78  # frames from the press until a charge held to its end strikes,
const WHOLE_ROOM := 185  # px of floor its dash goes over,
const WHOLE_FAR := 260  # and with the ledge no farther than this it is for one on his way back;
const WHOLE_FROM := 41  # frames: from here on one charge in three goes on to its end, though it would find him already
const PLUNGE := Vector2i(24, 120)  # px under him: one his plunge falls on,
const PLUNGE_AT := 13  # frames after the press, and then 8 px a frame
const CUTS := Vector2i(25, 110)  # px: his dash of many cuts takes one out of the air here,
const CUTS_FAR := 142  # goes so far,
const CUTS_AT := 14    # and is there about so many frames after the press
const CUTS_TAP := 60   # px to the ledge: from nearer the short one brings him home
const UNDER_LAST := 120  # px under the floor: from here he calls it even in under the deck
const UNDER_LEDGE := 40  # and from here no ledge is in his reach
const LEAP_ROOM := 50  # px of floor ahead for his leaping cut
const FLIP := Vector2i(52, 90)  # px: the Vanguard's falling leg comes down on one in here,
const FLIP_AIR := 65  # out of the air so far ahead of him at his own height, and FLIP_SLANT more for every 100 px down
const FLIP_SLANT := 42
const FLIP_ROOM := 95  # px of floor ahead he wants for it
const SWORD_UP := Vector2i(25, 85)  # px over him: his thrown sword takes one out of the air here
const PILUM := Vector2i(105, 240)  # px: the Legionary throws his javelin at one so far off, gathered till he is
const PILUM_NEAR := 55  # so near
const PILUM_LINE := 26  # and flies in its way, px up or down
const CALTROPS := Vector2i(33, 68)  # px: in the way of one who comes
const WHEEL := 37  # px
const TESTUDO := 54  # px: the swords out of it find him here
const BURST_BEHIND := 38  # and behind him
const FALCON := 70  # px: the Immortal throws his falcon at one so far off,
const FALCON_CALLS := 35  # and calls her down on one no nearer than this, unless that one is helpless
const FALCON_TICKS := 24  # frames from the press till she strikes
const RIDE := Vector2i(60, 135)  # px: he rides at one in here,
const RIDE_HOME := Vector2i(50, 60)  # px: so far out at least, and no higher, he rides home through the air
const LANCE := Vector2i(44, 84)  # and thrusts at one so far ahead: he gallops on under it
const LION := Vector2i(23, 79)  # px: the lion out of his shield finds one in here,
const SHIELD_LIGHT := Vector2i(22, 84)  # px: the light out of his shield, in the air, finds one so far to a side and so far below
const LION_UP := Vector3i(7, 54, 70)  # or up at a slant: px ahead from, to, and over him at the most
const RAM := Vector2i(38, 75)  # px: out of a run his ram and the lid after it meet one in here,
const MOON := Vector2i(22, 68)  # px over him: the sabre at the top of his climb
const GHOST_FAR := 60  # px: the Impi leaves a ghost warrior when the foe is farther off
const GHOST_LINE := 34  # px up or down: the foe stands in the way of one
const ISIJULA := Vector2i(100, 230)  # px: his spear
const STAMPEDE := Vector2i(50, 180)  # px: his run
const STAMPEDE_RAM := 50  # px: and it ends in the ram
const HORN_LEAP := 130  # px of floor before him for the leap
const HORN_HIT := Vector2i(-4, 14)  # frames till his ghost strikes the foe: his own blow then falls from the other side, near the end the quick one
const JUMP_EVERY := 60  # frames: the JUMP dummy's full hops
const WALK_STICK := 80  # the stick of a walk, never a dash


## level 1-9 (the fighter select's CPU level). Every level plays all the time (decision 161): a lower one reacts
## later, spaces worse, slips into busy but useless actions, and DIs, mashes, punishes, combos and edge-guards less
## often (_skill). Every level recovers. 9, the online CPU's, is the full bot.
static func think(sim: Sim, me: int, mode: int, level := 9) -> int:
	var input: int = _think(sim, me, mode, level)
	var f: Fighter = sim.fighters[me]
	if mode != Mode.FIGHT or not Stage.OPEN_LEFT.has(sim.stage.id) or f.x >= sim.stage.blast_left + OPEN_ROOM * SUB:
		return input
	var c: int = InputFrame.c_dir(input)
	var left: bool = c == InputFrame.C_LEFT or (c != InputFrame.C_RIGHT and (InputFrame.stick_x(input) < 0 or (InputFrame.stick_x(input) == 0 and f.facing < 0)))
	var least: int = OPEN_DASH if f.state in [S.DASH, S.TURN_DASH, S.RUN, S.SKID, S.ATTACK] else OPEN_WALK
	if left and f.ground >= 0 and f.x < sim.stage.blast_left + least * SUB:
		input &= ~(InputFrame.ATTACK | InputFrame.SMASH)  # a dash attack, or blow after blow with a step in each, would carry him over it
	if InputFrame.stick_x(input) >= 0:
		return input
	if (f.hitlag > 0 or f.stun > 0 or f.state == S.HELD or f.state == S.GRAB_HOLD or (f.state == S.SPECIAL and f.ground >= 0 and not f.whirling())
			or InputFrame.buttons(input) & (InputFrame.ATTACK | InputFrame.GRAB) != 0):
		return input  # his DI, a throw, a held special, and a blow where he stands
	if f.ground >= 0 and InputFrame.buttons(input) & InputFrame.SPECIAL == 0 and f.x >= sim.stage.blast_left + OPEN_WALK * SUB:
		return input
	return InputFrame.pack(InputFrame.buttons(input) & ~InputFrame.SPECIAL, 127, 0)  # the floor goes on past the kill line there: nothing else stops him


static func _think(sim: Sim, me: int, mode: int, level: int) -> int:
	var f: Fighter = sim.fighters[me]
	var t: int = _target(sim, me)
	if mode == Mode.OFF or f.state == S.OUT or t < 0:
		return N
	var fight: bool = mode == Mode.FIGHT  # the practice dummies mash nothing and DI and tech only as told (MVP §9, attack audit #28)
	var sure: bool = _dice(sim.frame + 8, me + 4, _salt(sim)) < _skill(level)  # a second roll: this level gets it right
	var techs: int = _tech(sim, me, sim.fighters[t], fight, level)
	if techs != -1:
		return techs
	var thrown: bool = f.state == S.HELD and f.partner > 0 and sim.fighters[f.partner - 1].state == S.THROW
	if not fight and di != 0 and (thrown or (f.hitlag > 0 and (f.state == S.HITSTUN or f.state == S.TUMBLE) and f.launched == 0)):
		return _dummy_di(f, _throw_angle(sim, f) if thrown else f.kb_angle, di if di != 5 else 1 + _dice(sim.frame, me, _salt(sim)) % 4)
	if thrown and fight:
		return _di(f, _throw_angle(sim, f), _throw_percent(sim, f) >= COMBO_DI_BELOW) if sure else N
	if (f.state == S.HELD or f.state == S.DIZZY or f.state == S.STUCK) and fight:
		return _mash(sim.frame, level)  # decision 162
	if f.hitlag > 0 and (f.state == S.HITSTUN or f.state == S.TUMBLE) and f.launched == 0 and fight and sure:
		return _di(f, f.kb_angle, f.doomed == 1 or f.percent >= COMBO_DI_BELOW)  # held through the freeze (decision 162)
	if f.hitlag > 0 or ((f.state == S.HITSTUN or f.state == S.TUMBLE) and f.stun > 0) or f.state == S.DIZZY or f.state == S.HELD or f.state == S.STUCK:
		return N
	var press: bool = sim.frame % 2 == 0  # every press is a tap, so the hold buffer never keeps one alive
	var fresh: bool = sim.frame % 8 < 4
	var st: Stage = sim.stage
	var home: int = signi(CENTRE_X * SUB - f.x)
	if f.state == S.RESPAWN:
		return InputFrame.pack(0, 127 * home, 0)
	if f.state == S.LEDGE_HANG:
		return _ledge(f, st, _dice(sim.frame, me, _salt(sim)) if fight else 0, press, fresh)
	var air: bool = f.ground < 0
	if f.state == S.SPECIAL and _suns(f):
		return _in_sun(sim, me, sim.fighters[t], home, level)
	if f.state == S.SPECIAL and f._now().air_wait and air and f.state_frame >= f._now().len - 1:  # the ball has opened off the stage: home, by the vulture if need be
		return _bird_home(f, st, home, press)
	if f.state == S.SPECIAL and _chains(f) and f._now().hold_at >= 0:
		return _in_crouch(f, sim.fighters[t], st)
	if f.state == S.SPECIAL and _aims(f):
		return _in_blade(sim, me, sim.fighters[t], home, level)
	if f.state == S.SPECIAL:
		return _in_special(f, sim.fighters[t], st, home, _dice(sim.frame, me, _salt(sim)))
	if air and (f.x < st.floor_left or f.x > st.floor_right or f.y > st.floor_y):
		if _special(f, 2) != null and _special(f, 2).throw_at >= 0:
			return _bird_home(f, st, home, press)
		if _suns(f):
			var kick: int = _kick_out(f, sim.fighters[t], st, press) if fight and sure else -1
			if kick != -1:
				return kick
			if f.jumps_left == 0 and f.has_up_special() and (st.ledge_x(0 if home > 0 else 1) - f.x) * home / SUB > SCARAB_OUT and f.y < st.floor_y + BIRD_HIGH * SUB:
				return InputFrame.pack(0, 127 * home, 0)
		if _chains(f):
			var chain: int = _chain_home(f, st, home, press)
			if chain != -1:
				return chain
		if _aims(f) and (f.jumps_left > 0 or f.has_up_special()):
			return _blade_home(f, st, home, _dice(sim.frame, me, _salt(sim)), press)
		if (_falcons(f) and press and (f.state == S.AIR or f.state == S.TUMBLE) and f.air_used >> 1 & 1 == 0 and f.y < st.floor_y - 8 * SUB and f.y > st.floor_y - RIDE_HOME.y * SUB
				and (st.ledge_x(0 if home > 0 else 1) - f.x) * home >= RIDE_HOME.x * SUB):
			return InputFrame.pack(InputFrame.SPECIAL, 127 * home, 0)  # level home on his horse, his jump and his climb still left
		var jump: bool = press and f.vy > 0 and f.jumps_left > 0
		if (press and f.vy > 0 and f.jumps_left == 0 and (f.state == S.AIR or f.state == S.TUMBLE) and f.y > st.floor_y - DODGE_ABOVE * SUB
				and f.has_up_special() and not _chains(f)):  # before the air dodge: it goes farther
			if _leaps_home(st, f, home) or _flies_home(st, f, home):
				return InputFrame.pack(InputFrame.SPECIAL, 127 * home, 0)
			return InputFrame.pack(InputFrame.SPECIAL, 60 * home, -127)
		if (press and f.vy > 0 and f.jumps_left == 0 and f.dodged == 0 and (f.state == S.AIR or f.state == S.TUMBLE) and f.y > st.floor_y - DODGE_ABOVE * SUB
				and (f.x < st.floor_left or f.x > st.floor_right)):  # the last way home: an air dodge at the ledge
			var ex: int = (st.floor_left if f.x < st.floor_left else st.floor_right) - f.x
			if not st.walk_off and absi(ex) <= Fighter.GRAB_BACK and f.y <= st.floor_y + Fighter.GRAB_BOTTOM:
				return InputFrame.pack(0, 127 * home, 0)  # falling on, he lands or takes the ledge: a dodge takes neither for 24 frames
			var ey: int = st.floor_y - f.y - absi(ex)  # up and in: a level one falls short from 120 px
			var m: int = maxi(absi(ex), absi(ey))
			return InputFrame.pack(InputFrame.SHIELD, ex * 127 / m, ey * 127 / m)
		return InputFrame.pack(InputFrame.JUMP if jump else 0, 127 * home, 0)
	if not fight:
		return _dummy(sim, me, sim.fighters[t], mode, press)
	if f.state == S.TUMBLE:  # its stun is over (rule 2)
		if f.jumps_left > 0:
			return _tap(press, InputFrame.JUMP, 0, 0)
		return InputFrame.pack(0, 127 * home, 0)
	var slip: int = _dice(sim.frame + 4, me + 2, _salt(sim))  # a third roll: under (100 - skill) / 2 this window slips
	var blunder: int = slip % 4 if slip < (100 - _skill(level)) / 2 else -1
	return _fight(sim, me, sim.fighters[t], _dice(sim.frame, me, _salt(sim)), press, fresh, level, sure, blunder)


## The dummy over the stage (every mode but FIGHT and OFF): first his fixed answers (escape, getup, after_shield),
## then what his mode does. JUMP: a full hop every JUMP_EVERY frames; CROUCH: the stick held down; WALK: to and fro
## between the floor's 1/3 and 2/3 points; SHIELD: the shield held; STAND: nothing.
static func _dummy(sim: Sim, me: int, t: Fighter, mode: int, press: bool) -> int:
	var f: Fighter = sim.fighters[me]
	var st: Stage = sim.stage
	var foe: int = signi(t.x - f.x) if t.x != f.x else f.facing
	if f.ground < 0 and (f.state == S.HITSTUN or f.state == S.TUMBLE):  # its stun is over: he may act
		return _tap(press, [0, InputFrame.SHIELD, InputFrame.JUMP, InputFrame.ATTACK][clampi(escape, 0, 3)], 0, 0)
	if f.state == S.KNOCKDOWN:
		if f.state_frame < Fighter.DOWN_BOUND:
			return N
		var how: int = getup if getup != 4 else _dice(sim.frame, me, _salt(sim)) % 4
		match how:
			1:
				return InputFrame.pack(0, 127 * foe, 0)
			2:
				return InputFrame.pack(0, -127 * foe, 0)
			3:
				return _tap(press, InputFrame.ATTACK, 0, 0)
		return InputFrame.pack(0, 0, -127)
	if f.state == S.SHIELD_STUN:  # the stick and the buttons rest through the stun, so the answer is a fresh press
		var how: int = after_shield if f.stun == 0 else 0
		match how:
			1:
				return InputFrame.pack(InputFrame.SHIELD | InputFrame.GRAB, 0, 0)  # it waits out the 4 frames after the stun (Fighter.SHIELD_GRAB_WAIT)
			2:
				return InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_UP)
			3:
				return InputFrame.pack(InputFrame.JUMP, 0, 0)
			4:
				return InputFrame.pack(InputFrame.SHIELD, -127 * foe, 0)
		return InputFrame.pack(InputFrame.SHIELD, 0, 0)
	match mode:
		Mode.SHIELD:
			return N if f.ground < 0 else InputFrame.pack(InputFrame.SHIELD, 0, 0)
		Mode.JUMP:  # held through the squat: a full hop
			return InputFrame.pack(InputFrame.JUMP if f.state == S.JUMPSQUAT or (f.ground >= 0 and sim.frame % JUMP_EVERY == 0) else 0, 0, 0)
		Mode.CROUCH:
			return InputFrame.pack(0, 0, 127)
		Mode.WALK:
			var third: int = (st.floor_right - st.deck_left()) / 3
			var dir: int = 1 if f.x < st.deck_left() + third else (-1 if f.x > st.floor_right - third else f.facing)
			# a platform wholly inside the middle third never turns him, and at its edge a walk only teeters: a full stick goes off it
			return InputFrame.pack(0, (127 if f.ground > 0 and f.state == S.TEETER else WALK_STICK) * dir, 0)
	return N


## The dummy's DI on a launch at `angle`, held through the hit's freeze or the throw: 1 in (against the launch), 2 out
## (with it), 3 up, 4 down. A launch straight up or down has no side: in is toward centre stage.
static func _dummy_di(f: Fighter, angle: int, kind: int) -> int:
	var out: int = signi(Fixed.icos(angle))
	if out == 0:
		out = 1 if f.x >= CENTRE_X * SUB else -1
	match kind:
		1:
			return InputFrame.pack(0, -127 * out, 0)
		2:
			return InputFrame.pack(0, 127 * out, 0)
		3:
			return InputFrame.pack(0, 0, -127)
	return InputFrame.pack(0, 0, 127)


## The tech (Fighter.TECH_WINDOW): in a tumble that will meet the floor, a thin platform or a wall within the window he presses
## Shield once, then holds the stick until he is down: the getup in place, or the roll that way. Fighting, as often as
## this level gets it right (_skill): 5 in 10 in place, 3 toward centre stage, 2 away. A dummy, as Bot.tech says, by where
## fighter t is. -1: no tech now, or none to be had: his press would come out as an air dodge (_press_techs).
static func _tech(sim: Sim, me: int, t: Fighter, fight: bool, level: int) -> int:
	var f: Fighter = sim.fighters[me]
	if f.state != S.TUMBLE or f.stun == 0 or f.hitlag > 0 or Fighter.TECH_WINDOW == 0:
		return -1
	var live: bool = f.tech_wait > Fighter.TECH_LOCK - Fighter.TECH_WINDOW  # his press still counts
	var fall: int = f.vy - f.kb_speed * Fixed.isin(f.kb_angle) / 10000  # gravity only adds to it: never too early
	var lands: bool = fall > 0 and sim.stage.landing(f.x, f.y, f.y + fall * Fighter.TECH_WINDOW) >= 0
	if not live and (f.tech_wait > 1 or not (lands or _meets_wall(f, sim.stage, fall))):
		return -1
	var fell: int = sim.frame - f.state_frame  # the tumble's first frame: one roll a fall, not one a window
	var dice: int = _dice(fell, me + 6, _salt(sim))
	var side := 0
	if fight:
		if not live and _dice(fell, me + 8, _salt(sim)) >= _skill(level):
			return -1
		side = 0 if dice < 50 else signi(CENTRE_X * SUB - f.x) * (1 if dice < 80 else -1)
		if Stage.OPEN_LEFT.has(sim.stage.id) and f.x < sim.stage.blast_left + GETUP_ROOM * SUB:
			side = maxi(side, 0)  # no roll over the line
	elif tech == 0:
		return -1
	else:
		var foe: int = signi(t.x - f.x) if t.x != f.x else f.facing
		side = [0, 0, foe, -foe][clampi(tech if tech != 4 else 1 + dice % 3, 0, 3)]
	if not live and not _press_techs(f, sim.stage, 127 * side):
		return -1
	return InputFrame.pack(0 if live else InputFrame.SHIELD, 127 * side, 0)


## Shield pressed now and the stick held at `sx`: he meets the floor, a platform or a wall while the press still counts.
## False if it comes too early, or if it would be an air dodge: the hitstun's cancel (Fighter.CANCEL_DODGE_FROM) opens, or
## the stun ends, while the press waits. Tried on a copy of him; the sim is not touched.
static func _press_techs(f: Fighter, st: Stage, sx: int) -> bool:
	var g: Fighter = _copy(f)
	for k in Fighter.TECH_WINDOW:
		g.step(InputFrame.pack(InputFrame.SHIELD if k == 0 else 0, sx, 0), st)
		if g._bounce > 0:
			return true  # a wall
		if g.state != S.TUMBLE:
			return g.state != S.AIR_DODGE  # one that met the floor on its first frame was the tech
		if g.stun == 0:
			return false
	return false


## A fighter to try a press on.
static func _copy(f: Fighter) -> Fighter:
	var g := Fighter.new()
	g._t = f._t
	g._moves = f._moves
	var fields := PackedInt64Array()
	fields.resize(Fighter.FIELDS.size())
	f.write_state(fields, 0)
	g.read_state(fields, 0)
	return g


## His launch, going on as it goes now (`fall` down a frame), takes him against a side of the main platform within the
## tech's window, fast enough to bounce.
static func _meets_wall(f: Fighter, st: Stage, fall: int) -> bool:
	var side: int = f.vx + f.kb_speed * Fixed.icos(f.kb_angle) / 10000
	var gap: int = st.floor_left - f.x - Fighter.HALF_W if side > 0 else f.x - Fighter.HALF_W - st.floor_right
	if side == 0 or gap < 0 or gap > absi(side) * Fighter.TECH_WINDOW or f.kb_speed < Fighter.WALL_BOUNCE_SPEED:
		return false
	var y: int = f.y + fall * (gap / absi(side))
	return y > st.floor_y and y - Fighter.HEIGHT < st.floor_bottom


## Rules 8a to 17 of MVP §9, first that fits, with decisions 161 to 164 woven in.
static func _fight(sim: Sim, me: int, t: Fighter, dice: int, press: bool, fresh: bool, level: int, sure: bool,
		blunder := -1) -> int:
	var f: Fighter = sim.fighters[me]
	var st: Stage = sim.stage
	if f.state == S.KNOCKDOWN or f.state == S.DOWN_DAMAGE:
		return _get_up(st, f, t, dice, press)
	var dx: int = (t.x - f.x) / SUB
	var dy: int = (t.y - f.y) / SUB
	var toward: int = signi(dx) if dx != 0 else f.facing
	var c_toward: int = InputFrame.C_RIGHT if toward > 0 else InputFrame.C_LEFT
	var ground: bool = f.ground >= 0
	var room: int = (st.floor_right - f.x if toward > 0 else f.x - maxi(st.floor_left, st.blast_left)) / SUB  # to the edge it would drift to
	var reach: int = _reach(f)
	var grab: int = _grab_reach(f)
	if ground and (t.state == S.DIZZY or (t.state == S.STUCK and t.stun > 10 * _startup(f, "fsmash"))) and absi(dx) <= 40 and absi(dy) <= 30:
		return _tap(press, InputFrame.SMASH, 0, 0, c_toward)  # a broken shield is punished, and a man stuck in the floor
	if blunder >= 0 and ground and f.state in ACT_STATES:  # decision 161: a lower level slips, busy but wrong
		match blunder:
			0:
				return InputFrame.pack(InputFrame.SHIELD, 0, 0)  # a shield at nothing
			1:
				return _tap(press, InputFrame.JUMP, 0, 0)  # a hop in place
			2:
				return _tap(press, InputFrame.ATTACK, -60 * toward, 0)  # a tilt the wrong way
			_:
				var back: int = (f.x - st.floor_left if toward > 0 else st.floor_right - f.x) / SUB  # the stage behind him
				return InputFrame.pack(0, -80 * toward, 0) if back >= GETUP_ROOM else _tap(press, InputFrame.JUMP, 0, 0)  # a step back, else the hop: never idle
	# nothing can hurt him (the respawn, or on the ledge with grab intangibility, its 2 open frames too): no attack is started at him
	var safe: bool = t.state == S.RESPAWN or t.invincible() or (t.state == S.LEDGE_HANG and (t.intangible() or t.invuln > 0))
	var near: int = _threat(sim, me, (9 - level) * 2)  # any opponent's attack, seen after this level's reaction time
	var threat: bool = near >= 0 and not f.powered()  # with the sun's power no blow moves him: he strikes through it
	var a: Fighter = sim.fighters[near] if threat else t
	if sure and _countering(t, (9 - level) * 2) and dx * t.facing < 0 and absi(dx) < 60 and (t._now().answer_stop == 0 or t._now().seize == Moves.NONE or t._now().seize.x - t.state_frame > 10):  # only a grab beats it: else it waits
		return _tap(press, InputFrame.GRAB, 0, 0) if f.state in ACT_STATES and absi(dx) <= grab and f.facing == toward else N
	if (f.state == S.ATTACK and f._now().next >= Moves.NAMES.size() and f.hit_mask & Fighter.LANDED != 0 and f.state_frame >= f._now().next_from
			and _dice(sim.frame - f.state_frame, me + 8, _salt(sim)) < 40 + level * 5):
		return _tap(press, InputFrame.ATTACK, 0, 0)  # the other end of the tilt that landed
	if (_horned(f) and (f.state in [S.AIR, S.DASH, S.SKID] or f.state in ACT_STATES) and f.x > st.floor_left and f.x < st.floor_right and not t.intangible()
			and _between(f, t)):  # before he shields or dodges: his ghosts strike from behind the foe
		return _tap(press, InputFrame.SPECIAL, 0, 127)
	var lands: int = maxi(_leap_lands(sim, me, level), _falcon_lands(sim, me, (9 - level) * 2))
	if lands >= 0 and (f.state == S.SHIELD or f.state in ACT_STATES):  # a shield keeps him out of the floor
		if lands <= 12:
			return InputFrame.pack(InputFrame.SHIELD, 0, 0)
		if f.state != S.SHIELD and dice % 3 == 0:
			return InputFrame.pack(0, -127 * toward, 0)
	if _shot_comes(sim, me, (9 - level) * 2) and dice < 30 + level * 6:
		if _slides(f) and f.state in ACT_STATES and dice % 3 > 0:  # under it, at whoever threw it
			return _tap(press, InputFrame.SPECIAL, 40 * toward, 127)
		if _walled(f) and ground and (f.state in ACT_STATES or f.state == S.SKID) and dice % 3 > 0:
			return _tap(press, InputFrame.SPECIAL, 0, 127)
		if f.state == S.SHIELD or (f.state in ACT_STATES and dice % 2 == 0):
			return InputFrame.pack(InputFrame.SHIELD, 0, 0)
		if f.state in ACT_STATES or f.state == S.JUMPSQUAT:  # held through the squat: a full hop clears it
			return InputFrame.pack(InputFrame.JUMP, 0, 0) if f.state == S.JUMPSQUAT else _tap(press, InputFrame.JUMP, 0, 0)
	if threat and a.state == S.SPECIAL and a._now().seize_shield and (f.state in ACT_STATES or f.state == S.SHIELD) and dice < 20 + level * 6:
		return _dodge(st, f, a, dice) if press else N  # it opens a raised shield
	if f.state in ACT_STATES and threat and dice >= 45 and dice < 45 + level * (6 if _falcons(f) else 3) and _counter_fits(f, a):
		return _tap(press, InputFrame.SPECIAL, 40 * (signi(a.x - f.x) if a.x != f.x else f.facing), 0 if _stabs_back(f) else 127)
	if f.state in ACT_STATES and threat and dice < 35:
		return InputFrame.pack(InputFrame.SHIELD, 0, 0)
	if f.state in ACT_STATES and threat and dice < 45:  # decision 164: sometimes a spot dodge or a roll away instead
		return _dodge(st, f, a, dice) if press else N
	if f.state == S.SHIELD and threat and dice < 6 and f.state_frame >= Fighter.SHIELD_MIN and _hit_in(a) in [1, 2, 3]:
		return N  # sometimes a parry: let go just before his hitbox comes, so it lands in the drop's first frames
	if f.state == S.SHIELD and threat and (a.hit_mask >> me) & 1 == 0 and not a.charging() \
			and not (a.state == S.SPECIAL and a._now().whirl_to >= 0 and a.state_frame <= a._now().hold_at):  # not through a charge (#27)
		return InputFrame.pack(InputFrame.SHIELD, 0, 0)  # kept up until his move has come: let go at once, it is hit in the drop
	var lag: int = _lag(t) if t.x >= st.floor_left and t.x <= st.floor_right else 0  # never punished off the stage
	if f.shielding() and lag > 0 and absi(dx) <= reach and absi(dy) <= 30 and sure:  # decision 164: out of shield
		return _out_of_shield(st, f, t, dx, dice, press)
	if f.state == S.GRAB_HOLD:
		return _hold(st, f, t, dice, press)
	if _suns(f):
		var his: int = _sun_fight(sim, me, t, safe, threat, dice, press, fresh, sure)
		if his != -1:
			return his
	if _crewed(f) and not safe:
		var crew: int = _crew_fight(f, t, f.wet(sim.fighters.find(t)), st, dx, dy, dice, press)
		if crew != -1:
			return crew
	if _chains(f):
		var cat: int = _cat_fight(f, t, st, safe, dice, press, sure)
		if cat != -1:
			return cat
	if _aims(f) and not safe:
		if ground and f.state in ACT_STATES and not threat and sure and dice < 50:
			var whole: int = _whole(sim, me, t, 0)
			if whole >= 0:
				return _tap(press, InputFrame.SPECIAL, 127 * toward if whole == 1 else (40 * toward if f.facing != toward else 0), 0)
		var cut: int = _blade_fight(f, t, st, room, lag, threat, dice, press, sure)
		if cut != -1:
			return cut
	if _stabs_back(f) and not safe:
		var leg: int = _guard_fight(f, t, st, room, threat, dice, press, sure)
		if leg != -1:
			return leg
	if _walled(f) and not safe:
		var line: int = _legion_fight(f, t, st, room, threat, dice, press, sure)
		if line != -1:
			return line
	if _falcons(f) and not safe:
		var hunt: int = _hunt_fight(sim, me, t, room, threat, dice, press, sure)
		if hunt != -1:
			return hunt
	if _horned(f) and not safe:
		var horn: int = _horn_fight(f, t, st, threat, dice, press)
		if horn != -1:
			return horn
	if (ground and (f.state == S.DASH or f.state == S.RUN) and lag > 0 and not safe and sure and dx * f.facing > 0
			and absi(dx) <= reach + DASH_IN.y and absi(dy) <= 30):  # decision 163: the run in is held, and ends in the dash attack
		var strike: bool = press and absi(dx) <= reach + DASH_IN.x and (f.state == S.RUN or f.state_frame >= Fighter.DASH_ATTACK_FROM)
		return InputFrame.pack(InputFrame.ATTACK if strike else 0, 127 * toward, 0)  # a dash's first frames would make it a side smash
	if ground and f.state in ACT_STATES and lag > 0 and not safe and absi(dx) <= reach + 40 and absi(dy) <= 30 and sure:
		return _punish(f, t, dx, dice, press, lag)  # decision 163: his move is over and he is still stuck in it
	var tumbling: bool = (t.state == S.HITSTUN or t.state == S.TUMBLE) and t.stun > 0 and t.ground < 0
	if (ground and (f.state in ACT_STATES or f.state == S.JUMPSQUAT) and tumbling and not safe and sure and absi(dx) <= 60
			and dy < -16 and dy > -110 and t.x >= st.floor_left and t.x <= st.floor_right and room >= AERIAL_ROOM):
		# decision 163, a combo: he flies up out of a hit over the stage, so it jumps after him (held: a full hop)
		return InputFrame.pack(InputFrame.JUMP, 40 * toward, 0) if f.state == S.JUMPSQUAT else _tap(press, InputFrame.JUMP, 0, 0)
	if ground and f.state in ACT_STATES and not safe and sure and f.jumps_left > 0:
		var guard: int = _edge_guard(st, f, t, dy, press)
		if guard != -1:
			return guard
	if ground and f.state in ACT_STATES and t.shielding() and f.facing == toward and absi(dx) <= grab and absi(dy) <= 20 and dice < 60:
		return _tap(press, InputFrame.GRAB, 0, 0)  # the answer to a shield: grab it
	if ground and t.shielding() and absi(dx) <= reach and absi(dy) <= 20 and dice < 85:  # rule 12 stopped at 34 px, out of
		if absi(dx) <= grab and f.facing == toward:  # grab reach, and jabbed the shield on (attack audit #58): stop jabbing,
			return _tap(press, InputFrame.GRAB, 0, 0)  # walk in and grab (a Grab press waits for the jab's iasa)
		return InputFrame.pack(0, toward * 64, 0)
	if (not safe and dice < 30 and _special(f, 2) != null and _special(f, 2).seize_above and f.has_up_special() and absi(dx) <= 14 and dy <= -ANKLES.x and dy >= -ANKLES.y
			and (f.state in ACT_STATES or f.state == S.AIR)):
		return _tap(press, InputFrame.SPECIAL, 0, -127)
	if not safe and ground and dy < -30 and absi(dx) < 30:
		if dice < 50 and dy >= -60 - maxi(t.vy, 0) * 6 / SUB:  # in the up tilt's reach, or falling into it: higher, the jump
			if t.percent >= 90000 or _startup(f, "utilt") > SLOW_UTILT:
				return _tap(press, InputFrame.SMASH, 0, 0, InputFrame.C_UP)
			return _tap(press, InputFrame.ATTACK, 0, -80)
		if f.state == S.JUMPSQUAT:
			return InputFrame.pack(InputFrame.JUMP, 0, 0)  # held through the squat: a full hop reaches the top platform
		return _tap(press, InputFrame.JUMP, 0, 0)
	# He stands on a platform above: no walk gets there. Not a skill: only so the CPU is not stuck under him.
	if not safe and t.ground > 0 and st.surface_y(t.ground) < f.y and absi(dx) <= CLIMB_X:
		if f.state == S.JUMPSQUAT:
			return InputFrame.pack(InputFrame.JUMP, 40 * toward, 0)  # held through the squat: a full hop
		if ground and f.state in ACT_STATES:
			return _tap(press, InputFrame.JUMP, 0, 0)
		if f.state == S.AIR and f.vy >= 0 and f.jumps_left > 0:  # the hop fell short (a step of 78 px or more): the air jump
			return _tap(press, InputFrame.JUMP, 60 * toward, 0)
	var drops: int = _drop_on(f, t, st, dx, dy, dice, press) if not safe else -1
	if drops != -1:
		return drops
	if not safe and ground and absi(dx) <= reach - (9 - level) * 2 and absi(dy) <= 30:  # a lower level walks in too close
		if f.state == S.SHIELD or f.state == S.SHIELD_STUN:  # an Attack here is a grab: only in reach, else drop the shield
			return _tap(press, InputFrame.GRAB, 0, 0) if absi(dx) <= grab and f.facing == toward else N
		if f.coup > 0 and dice < 85 and f.state in ACT_STATES:  # his ancestor repeats the next smash
			return _tap(press, InputFrame.SMASH, 0, 0, c_toward)
		var lying: bool = t.state == S.KNOCKDOWN or t.state == S.DOWN_DAMAGE
		if dx * f.facing < 0:  # behind him: the stick is held, in the pause too, so a press that waited (a landing) is the side tilt at him, never a jab away
			var swing: bool = press and dice < 85 and not lying and f.state != S.ATTACK and f.state != S.RUN  # no next jab, no dash attack away: he turns
			return InputFrame.pack(InputFrame.ATTACK if swing else 0, (127 if f.state == S.RUN else 60) * toward, 0)
		if dice >= 85:
			return N  # the pause a new player needs to get a move in
		if dice >= (47 if _falcons(f) else 35) and dice < 55 and not lying:  # the Immortal's side tilt is slow: more jabs
			return _tap(press, InputFrame.ATTACK, 60 * toward, 0)
		if lying:  # jabs, the side tilt and the side smash pass over him (MVP §12.1)
			if dice >= 65 and t.percent >= 80000 and not _stabs_back(f):  # the Vanguard's strikes too late: he has rolled away
				return _tap(press, InputFrame.SMASH, 0, 0, InputFrame.C_DOWN)
			return _tap(press, InputFrame.ATTACK, 0, 80)
		if dice >= 55 and dice < 65:
			return _tap(press, InputFrame.ATTACK, 0, 80)
		if dice >= 65 and t.percent >= 80000:
			return _tap(press, InputFrame.SMASH, 0, 0, c_toward)
		return _tap(press, InputFrame.ATTACK, 0, 0)
	if (TIP_RANGE and not safe and ground and f.state in ACT_STATES and f.state != S.RUN and dice < (45 if _chains(f) else 75) and absi(dx) > REACH and absi(dy) <= 30
			and (not f._moves.has_specials or _chains(f)) and not f._moves.is_empty() and not t.shielding() and t.state != S.KNOCKDOWN and t.state != S.DOWN_DAMAGE
			and absi(dx) <= _far(f._moves.get_move(Moves.NAMES.find("ftilt"))) - (9 - level) * 2
			and t.x >= st.floor_left and t.x <= st.floor_right):  # not at one off the stage: its held stick would walk him off (rule 14)
		return InputFrame.pack(InputFrame.ATTACK if press else 0, 60 * toward, 0)  # past REACH his side tilt's tip still lands
	if (_aims(f) and not safe and ground and f.state in ACT_STATES and f.state != S.RUN and dice < 45 and f.facing == toward and absi(dy) <= 12 and not t.shielding() and t.ground >= 0
			and absi(dx) > reach + 25 and _far(f._moves.get_move(Moves.NAMES.find("dtilt"))) - absi(dx) in range((9 - level) * 2, 18)):  # his serpent bites from there with its head
		return _tap(press, InputFrame.ATTACK, 0, 80)
	if not ground:
		var ahead: int = (st.floor_right - f.x if f.vx > 0 else f.x - st.floor_left) / SUB  # to the edge it is moving to
		if not safe and absi(dx) <= reach and absi(dy) <= 34 and room >= AERIAL_ROOM and (f.vx == 0 or ahead >= AERIAL_ROOM):
			return _cat_air(f, dx, dy, dice, press) if _chains(f) else _aerial(dx, dy, dice, press, f.facing)
		var deep: int = _dive_px(f)
		if (deep > 0 and not safe and f.state == S.AIR and f.ground < 0 and t.ground >= 0 and dice < 40 and dy >= 40 and dy <= 100 and absi(absi(dx) - dy * deep / 100 - 10) <= 10
				and f.x + toward * dy * deep / 100 * SUB > st.floor_left + 20 * SUB and f.x + toward * dy * deep / 100 * SUB < st.floor_right - 20 * SUB):
			return _tap(press, InputFrame.SPECIAL, 40 * toward, 127)
		var out: int = (t.x - (st.floor_right if toward > 0 else st.floor_left)) * toward / SUB  # px he is past that edge
		if f.state == S.AIR_ATTACK and f.jumps_left > 0 and out > 0 and out <= EDGE_GUARD_X and sure and _gets_back(f, t):
			return InputFrame.pack(0, 127 * toward, 0)  # decision 163: an edge guard's aerial carries out to him
		if (t.x < st.floor_left or t.x > st.floor_right) and room < AERIAL_ROOM:
			return InputFrame.pack(0, 127 * signi(CENTRE_X * SUB - f.x), 0)  # never chases off stage, in the air either
	var near_left: bool = t.x < st.floor_left and f.x - st.floor_left <= 16 * SUB
	var near_right: bool = t.x > st.floor_right and st.floor_right - f.x <= 16 * SUB
	if ground and (near_left or near_right):
		return N  # never chases off stage
	if f.ground > 0 and f.state in DROP_STATES and dy > 30:
		return InputFrame.pack(0, 0, 127) if fresh else N
	if ground and f.state in ACT_STATES and not safe and t.x >= st.floor_left and t.x <= st.floor_right:
		var special: int = _use_special(f, t, dx, dy, room, dice, press, sim.frame)
		if special != -1:
			return special
	if (not safe and ground and f.state != S.JUMPSQUAT and absi(dx) >= 40 and absi(dx) <= 80 and absi(dy) <= 30 and dice >= 75
			and room >= AERIAL_ROOM):
		return _tap(press, InputFrame.JUMP | InputFrame.ATTACK, 0 if _chains(f) else 127 * toward, 0)
	if safe and absi(dx) <= 60:
		return N  # it waits for him, just out of his reach
	if absi(dx) > (RUN_FROM if f._t.walk_speed >= SLOW_WALK else SLOW_RUN_FROM):
		# A dash needs the stick from neutral past 108 within 2 frames, so outside a run it pushes fresh.
		var hold: bool = f.state == S.DASH or f.state == S.RUN
		return InputFrame.pack(0, 127 * signi(dx), 0) if hold or fresh else N
	# on a thin platform's edge a walk only teeters: a full stick goes off it, or two CPUs on two platforms stand for ever
	return InputFrame.pack(0, (127 if f.ground > 0 and f.state == S.TEETER else 80) * signi(dx), 0)


## Rule 8a: lying, it waits up to 15 frames after the bound, then takes a getup option: with the target near, the
## getup attack (dice 0 to 39), a roll away (40 to 74) or the getup; far, a roll home (0 to 34) or the getup.
static func _get_up(st: Stage, f: Fighter, t: Fighter, dice: int, press: bool) -> int:
	if f.state == S.DOWN_DAMAGE or f.state_frame < Fighter.DOWN_BOUND + dice % 16:
		return N
	var dx: int = (t.x - f.x) / SUB
	var near: bool = absi(dx) <= GETUP_NEAR
	if near and dice < 40:
		return _tap(press, InputFrame.ATTACK, 0, 0)
	if dice < (75 if near else 35):
		var away: int = -signi(dx) if dx != 0 else -f.facing
		var home: int = signi(CENTRE_X * SUB - f.x) if f.x != CENTRE_X * SUB else f.facing
		var dir: int = away if near else home
		var room: int = (st.floor_right - f.x if dir > 0 else f.x - st.floor_left) / SUB
		return InputFrame.pack(0, 127 * (dir if room >= GETUP_ROOM else -dir), 0)
	return InputFrame.pack(0, 0, -127)


static func _tap(press: bool, buttons: int, sx: int, sy: int, c_dir: int = InputFrame.C_NONE) -> int:
	return InputFrame.pack(buttons, sx, sy, c_dir) if press else N


## The nearest other fighter that is not OUT, by sideways plus up-down distance; a tie goes to the lower number. -1 if none.
## A team-mate is never one.
static func _target(sim: Sim, me: int) -> int:
	var best := -1
	var best_d := 0
	for i in sim.fighters.size():
		var o: Fighter = sim.fighters[i]
		if i == me or o.state == S.OUT or _mate(sim, me, i):
			continue
		var d: int = absi(o.x - sim.fighters[me].x) + absi(o.y - sim.fighters[me].y) + (1 << 40 if o.state == S.RESPAWN else 0)  # on the platform: the last choice
		if best < 0 or d < best_d:
			best = i
			best_d = d
	return best


## Fighter i is on fighter me's team (Sim.rules.teams, core/match_rules.gd: a team per seat, empty = free for all; a sim may
## have no rules). `harmless`: and his blows pass me too, team attack is off.
static func _mate(sim: Sim, me: int, i: int, harmless := false) -> bool:
	var rules: Variant = sim.get("rules")
	return rules != null and not rules.teams.is_empty() and rules.teams[i] == rules.teams[me] and not (harmless and rules.team_attack)


## The nearest other fighter whose attack has been out `react` frames or more and still has a hitbox to come, within
## 60 px sideways and 40 px up or down, or -1. A move whose hitboxes are over is no threat: it is a punish (_lag); nor is
## a team-mate's that passes him.
static func _threat(sim: Sim, me: int, react := 0) -> int:
	var f: Fighter = sim.fighters[me]
	var best := -1
	var best_d := 0
	for i in sim.fighters.size():
		var o: Fighter = sim.fighters[i]
		var d: int = absi((o.x - f.x) / SUB)
		if (i != me and o.attacking() and o.state_frame >= react and _lag(o) == 0 and (d < 60 or d < _far(o._now())) and absi((o.y - f.y) / SUB) < 40
				and (best < 0 or d < best_d) and not _mate(sim, me, i, true)
				and not (o.state == S.SPECIAL and o.charge > 0 and o.state_frame == o._now().hold_at)):  # he still holds it: a shield would only wear down
			best = i
			best_d = d
	return best


## Decision 161: 0 to 100, how often this level gets a hard read right (DI, punish, combo, edge guard, out of shield):
## level 9 always, level 1 about one time in eight.
static func _skill(level: int) -> int:
	return 12 + (clampi(level, 1, 9) - 1) * 11


## Decision 162, DI (MVP §6.3). To live on a side launch: in and a little down, Ultimate's, not Melee's square "up
## and in": a stick held up adds launch speed (LSI, Combat.lsi). Else square to the launch toward the flat, out of the
## follow-up. A launch steeper than 70° up is bent away from straight up, the way it leans already; dead vertical or
## downward, toward centre stage. No buttons, so nothing is buffered out of the freeze.
static func _di(f: Fighter, angle: int, survive: bool) -> int:
	var c: int = Fixed.icos(angle)
	var home: int = signi(CENTRE_X * SUB - f.x) if f.x != CENTRE_X * SUB else 1
	if absi(c) < STEEP_COS:
		return InputFrame.pack(0, 127 * (signi(c) if c != 0 and Fixed.isin(angle) > 0 else home), 0)
	if survive:  # the review's probe (reviews_w2b/bot-net): best or within 2 % of best on every side smash tried
		return InputFrame.pack(0, -117 * signi(c), 49)
	var d: int = angle - signi(c) * 9000
	return InputFrame.pack(0, 127 * Fixed.icos(d) / 10000, -127 * Fixed.isin(d) / 10000)


## The world angle the holder's throw will launch held fighter f at, as Sim._throw_release works it out.
static func _throw_angle(sim: Sim, f: Fighter) -> int:
	var h: Fighter = sim.fighters[f.partner - 1]
	return _throw_launch(h, f, h.grab_kind)[1]


## [knockback, world angle] that holder h's throw `kind` (forward, back, up, down) launches v with, as Sim._throw_release.
static func _throw_launch(h: Fighter, v: Fighter, kind: int) -> PackedInt32Array:
	var w: PackedInt32Array = h._moves.grab.throws[kind]
	var s: int = Combat.stale_factor(h.stale, h._moves.grab_id + 1 + kind, false)
	var kb: int = Combat.knockback(v.percent + Combat.staled(w[2] * 100, s), Combat.kb_damage(w[2] * 100, s), w[5], w[4], false,
		Combat.force(h.percent, h._t, v.percent, v._t), v._t)
	var side: int = signi(v.x - h.x) if v.x != h.x else h.facing
	return PackedInt32Array([kb, Combat.world_angle(Combat.launch_angle(w[3], kb, v.ground >= 0), Moves.Flip.F, h.facing, side)])


static func _throw_percent(sim: Sim, f: Fighter) -> int:
	var h: Fighter = sim.fighters[f.partner - 1]
	return f.percent + h._moves.grab.throws[h.grab_kind][2] * 100


## Decision 162, the mash (research [04] 1.5: a high-level CPU presses every 2 to 3 frames): a fresh button every
## `every` frames, level 9 every 2nd, level 1 every 5th.
static func _mash(frame: int, level: int) -> int:
	var every: int = 2 + (9 - clampi(level, 1, 9)) * 3 / 8
	return InputFrame.pack(InputFrame.ATTACK, 0, 0) if frame % every == 0 else N


## Decision 164, the ledge: it hangs a varied moment (dice % 16 frames past the options' first), then climbs (dice 0 to
## 44), ledge-jumps (45 to 69) or rolls (70 to 99). Every option is pressed fresh: the hang buffers none.
static func _ledge(f: Fighter, st: Stage, dice: int, press: bool, fresh: bool) -> int:
	if f.state_frame < Fighter.ledge_wait(f.ledge_grabs) + dice % 16:
		return N
	if dice < 45:
		return InputFrame.pack(0, 127 * st.ledge_side(f.ledge), 0) if fresh else N
	return _tap(press, InputFrame.JUMP if dice < 70 else InputFrame.SHIELD, 0, 0)


## Decision 164: a spot dodge (dice under 40), or a roll away from attacker a, the other way with no room behind.
static func _dodge(st: Stage, f: Fighter, a: Fighter, dice: int) -> int:
	if dice < 40:
		return InputFrame.pack(InputFrame.SHIELD, 0, 127)
	var away: int = -signi(a.x - f.x) if a.x != f.x else -f.facing
	var room: int = (st.floor_right - f.x if away > 0 else f.x - st.floor_left) / SUB
	return InputFrame.pack(InputFrame.SHIELD, 127 * (away if room >= GETUP_ROOM else -away), 0)


## Frames left in fighter t's move once all its hitboxes are over (the punish window), else 0.
static func _lag(t: Fighter) -> int:
	var mv: Moves.Move = t._moves.get_move(t.move) if t.attacking() else null
	if mv == null or (mv.hitboxes.is_empty() and mv.seize == Moves.NONE):
		return mv.len - t.state_frame if mv != null and mv.counter.y > 0 and t.state_frame > mv.counter.y else 0  # a counter nobody hit
	var last: int = mv.seize.y
	for h in mv.hitboxes:
		last = maxi(last, h.last)
	return maxi(mv.len - t.state_frame, 0) if t.state_frame > last else 0


## Decision 164, out of shield, his move over: a shield grab in reach (dice 0 to 39), a jump-out-of-shield aerial
## (to 64), an up smash out of the jump squat (to 84), or a roll away.
static func _out_of_shield(st: Stage, f: Fighter, t: Fighter, dx: int, dice: int, press: bool) -> int:
	if not press:
		return InputFrame.pack(InputFrame.SHIELD, 0, 0)  # held between the presses, so the shield is not dropped
	var toward: int = signi(dx) if dx != 0 else f.facing
	if dice < 40 and absi(dx) <= _grab_reach(f) and f.facing == toward:
		return _tap(press, InputFrame.GRAB, 0, 0)
	var room: int = (st.floor_right - f.x if toward > 0 else f.x - st.floor_left) / SUB
	if dice < 65 and room >= AERIAL_ROOM:
		return _tap(press, InputFrame.JUMP | InputFrame.ATTACK, 0 if _chains(f) else 127 * toward, 0)
	if dice < 85:
		return _tap(press, InputFrame.SPECIAL, 40 * toward, -127) if _walled(f) else _tap(press, InputFrame.SMASH, 0, 0, InputFrame.C_UP)
	return _dodge(st, f, t, 99)


## Decision 163, a punish: in reach, the side smash at kill % when his lag outlasts its start-up, a grab (dice 0 to 29),
## or the jab (the side tilt when it faces away); out of reach, it dashes in (_fight ends that in the dash attack).
static func _punish(f: Fighter, t: Fighter, dx: int, dice: int, press: bool, lag: int) -> int:
	var toward: int = signi(dx) if dx != 0 else f.facing
	if f.state == S.RUN and f.facing != toward:
		return InputFrame.pack(0, 127 * toward, 0)  # any Attack in a run is a dash attack, here away from him: it turns
	if absi(dx) > _reach(f):
		return InputFrame.pack(0, 127 * toward, 0) if press else N
	if t.percent >= KILL_FROM and lag > _startup(f, "fsmash"):
		return _tap(press, InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT if toward > 0 else InputFrame.C_LEFT)
	if dice < 30 and absi(dx) <= _grab_reach(f) and f.facing == toward:
		return _tap(press, InputFrame.GRAB, 0, 0)
	return _tap(press, InputFrame.ATTACK, 60 * toward if f.facing != toward else 0, 0)


## Frames until fighter f's move `name` first hits.
static func _startup(f: Fighter, name: String) -> int:
	var mv: Moves.Move = f._moves.get_move(Moves.NAMES.find(name))
	if mv == null or mv.hitboxes.is_empty():
		return 99
	var first: int = mv.hitboxes[0].first
	for h in mv.hitboxes:
		first = mini(first, h.first)
	return first


## Decision 163, the edge guard, from the stage: a target hanging on the ledge with no grab intangibility (a re-grab
## without landing) gets the down smash; not a first grab's 2 open frames: the smash is over before his intangibility; one off the stage, up to EDGE_GUARD_X px past the edge and between 50 px above the
## CPU and 30 px under it, gets a short-hop aerial out at him, if the CPU surely gets back (_gets_back). Only within
## 40 px of that edge. -1: none fits.
static func _edge_guard(st: Stage, f: Fighter, t: Fighter, dy: int, press: bool) -> int:
	var side: int = -1 if t.x < st.floor_left else (1 if t.x > st.floor_right else 0)
	if side == 0:
		return -1
	var mine: int = (st.floor_right - f.x if side > 0 else f.x - st.floor_left) / SUB
	var past: int = (t.x - (st.floor_right if side > 0 else st.floor_left)) * side / SUB
	if mine > 40:
		return -1
	if t.state == S.LEDGE_HANG:
		return _tap(press, InputFrame.SMASH, 0, 0, InputFrame.C_DOWN) if t.invuln == 0 and mine <= 24 else -1
	if past <= EDGE_GUARD_X and dy >= -50 and dy <= 30 and t.state != S.RESPAWN and _gets_back(f, t):
		return _tap(press, InputFrame.JUMP | InputFrame.ATTACK, 127 * side, 0)
	return -1


## Would a short hop with a neutral air out over the edge surely bring him back? The attack locks him until its iasa;
## his air jump from there must lift his feet over the floor again (the Knight's does not: he fell to his death at 0 %).
## Never at a foe with specials: those catch him out there and drag him under the stage.
static func _gets_back(f: Fighter, t: Fighter) -> bool:
	if t._moves.has_specials:
		return false
	var y := 0  # his feet over (-) and under (+) the floor
	var vy: int = -f._t.short_hop
	for k in f._moves.get_move(Moves.NAMES.find("nair")).iasa + 2:  # + 2: the CPU presses every other frame
		y += vy
		vy = mini(vy + f._t.gravity, f._t.fall_max)
	vy = -f._t.air_jump
	while vy < 0:
		y += vy
		vy += f._t.gravity
	return y <= -BACK_OVER * SUB


## Decision 164, the aerial by where he is: the up air above, the down air below (both on the right stick, so the left
## one does not fast fall), the neutral air close in or on a low roll with him in front, else the forward or back air
## toward him.
static func _aerial(dx: int, dy: int, dice: int, press: bool, facing: int) -> int:
	if absi(dx) <= 20 and dy <= -14:
		return _tap(press, InputFrame.SMASH, 0, 0, InputFrame.C_UP)
	if absi(dx) <= 20 and dy >= 14:
		return _tap(press, InputFrame.SMASH, 0, 0, InputFrame.C_DOWN)
	if absi(dx) <= 12 or (dice < 20 and dx * facing > 0):
		return _tap(press, InputFrame.ATTACK, 0, 0)
	return _tap(press, InputFrame.ATTACK, 127 * signi(dx), 0)


## Decision 164, holding him: a pummel or two while the hold lasts, then a throw. At kill % the throw that launches
## hardest toward the nearer side blast line or up; else up (dice 0 to 34), down (to 64), forward (to 84) or back.
static func _hold(st: Stage, f: Fighter, t: Fighter, dice: int, press: bool) -> int:
	if dice < 40 and t.hold > 60000:
		return _tap(press, InputFrame.ATTACK, 0, 0)
	if t.percent >= 100000:
		var near: int = 1 if st.blast_right - f.x <= f.x - st.blast_left else -1
		var best := -1
		var best_kb := -1
		for kind in 4:
			var l: PackedInt32Array = _throw_launch(f, t, kind)
			var c: int = Fixed.icos(l[1])
			if (c * near > 0 or (absi(c) < STEEP_COS and Fixed.isin(l[1]) > 0)) and l[0] > best_kb:
				best = kind
				best_kb = l[0]
		match best:
			1:
				return InputFrame.pack(0, -127 * f.facing, 0)
			2:
				return InputFrame.pack(0, 0, -127)
			3:
				return InputFrame.pack(0, 0, 127)
		return InputFrame.pack(0, 127 * (f.facing if best == 0 else near), 0)  # none fits: toward the nearer line
	if dice < 35:
		return InputFrame.pack(0, 0, -127)
	if dice < 65:
		return InputFrame.pack(0, 0, 127)
	return InputFrame.pack(0, 127 * f.facing * (1 if dice < 85 else -1), 0)


## Frames until fighter t's move puts out its first hitbox (0 or less once it has, 99 with no move).
static func _hit_in(t: Fighter) -> int:
	var mv: Moves.Move = t._moves.get_move(t.move) if t.attacking() else null
	if mv == null or (mv.hitboxes.is_empty() and mv.seize == Moves.NONE):
		return 99
	if mv.seize_blows:  # the leap: its fall is what comes at one on the floor
		return mv.hitboxes[0].first - t.state_frame
	var first: int = mv.seize.x if mv.seize != Moves.NONE else 99
	for h in mv.hitboxes:
		first = mini(first, h.first)
	return first - t.state_frame


## His special in `slot` (Moves.SPECIALS), or null.
static func _special(f: Fighter, slot: int) -> Moves.Move:
	return f._moves.get_move(Moves.NAMES.size() + slot)


## Px between two fighters' centres from which his jab and his side tilt both land: REACH for a fighter without specials.
static func _reach(f: Fighter) -> int:
	if not f._moves.has_specials:
		return REACH
	var out := 99
	for id: int in [0, 3]:  # jab1, ftilt
		var far := 0
		for h in f._moves.get_move(id).hitboxes:
			far = maxi(far, maxi(h.x, h.x2) + h.r)
		out = mini(out, far)
	return out + Fighter.HALF_W / SUB - REACH_SPARE


## The farthest a move's hitboxes reach a fighter in front of him, px between their centres.
static func _far(mv: Moves.Move, charge := -1) -> int:  # with a charge: only what strikes after that long a hold
	var far := 0
	for h in mv.hitboxes:
		if charge < 0 or (charge >= h.held.x and charge <= h.held.y):
			far = maxi(far, maxi(h.x, h.x2) + h.r)
	return far + Fighter.HALF_W / SUB - REACH_SPARE


static func _grab_reach(f: Fighter) -> int:
	var b: PackedInt32Array = f._moves.grab.boxes[0]
	return b[4] + b[6] + Fighter.HALF_W / SUB - REACH_SPARE if f._moves.has_specials else GRAB_REACH


## He stands in a counter, `react` frames or more into it, and can still catch a blow.
static func _countering(t: Fighter, react: int) -> bool:
	return t.state == S.SPECIAL and not t._now().pockets and t.state_frame >= react and t.state_frame <= t._moves.get_move(t.move).counter.y


## A shot of another fighter's, out `react` frames or more, that comes at him where he stands. The monkey on its way home strikes nobody; a bomb
## has no areas either, but its blast does.
static func _shot_comes(sim: Sim, me: int, react: int) -> bool:
	return _coming(sim, me, react) >= 0


## Whose hand threw it, -1: none comes. One turned round is its turner's: he sees his own come back.
static func _coming(sim: Sim, me: int, react: int) -> int:
	var f: Fighter = sim.fighters[me]
	for i in sim.fighters.size():
		var o: Fighter = sim.fighters[i]
		var gap: int = (f.x - o.shot_x) * o.shot_dir / SUB
		if (o.shot != 0 and o.shot_owner(i) != me and not (o._moves.get_move(o.shot).pet and o._moves.get_move(o.shot).hitboxes.is_empty()) and o.shot_left > 0 and o.shot_age >= react and gap >= 0 and gap <= SHOT_SEEN
				and absi(f.y - Fighter.HEIGHT / 2 - o.shot_y) < Fighter.HEIGHT and not _mate(sim, me, o.shot_owner(i), true)):
			return i
	return -1


## His down special is a low slide along the floor, a second press its kick.
static func _slides(f: Fighter) -> bool:
	var mv: Moves.Move = _special(f, 3)
	return mv != null and mv.flat


## How far his down special in the air, a straight dive, takes him ahead for every 100 px down; 0: he has none, or it is spent.
static func _dive_px(f: Fighter) -> int:
	if not _slides(f) or _special(f, 3).air < 0:
		return 0
	var mv: Moves.Move = f._moves.get_move(_special(f, 3).air)
	return mv.movement[-1].z * 100 / mv.rise[-1].x if (f.air_used >> (mv.id - Moves.NAMES.size())) & 1 == 0 else 0


## Frames until another fighter's leap comes down on him where he stands, seen after this level's reaction time; -1: none
## does, or this one takes him by surprise: one roll a leap (level 9 sees 65 of 100 coming), or nobody would ever be stuck.
static func _leap_lands(sim: Sim, me: int, level: int) -> int:
	var f: Fighter = sim.fighters[me]
	for i in sim.fighters.size():
		var o: Fighter = sim.fighters[i]
		if i == me or o.state != S.SPECIAL or o._now().on_land < 0 or _rolls(o._now()) or o._now().movement.is_empty() or (o._now().hitboxes.is_empty() and not o._now().seize_under) or o.state_frame < (9 - level) * 2 \
				or _dice(sim.frame - o.state_frame, me + 6, _salt(sim)) >= 20 + level * 5:
			continue
		var way: Vector2i = _leap_way(o)
		if absi(f.x - o.x - o.facing * way.y * SUB) < 45 * SUB:
			return way.x
	return -1


## What is left of a leap to level ground without the stick: [frames, px].
static func _leap_way(f: Fighter) -> Vector2i:
	var mv: Moves.Move = f._now()
	var left: int = maxi((mv.seize.x if mv.seize_under else mv.hitboxes[0].first) + 2 - f.state_frame, 0)
	return Vector2i(left, mini(left, 22) * mv.movement[0].z / SUB)


## His counter would be up when attacker a's blow comes, and the blow is a strong one, or his hand can reach him then.
static func _counter_fits(f: Fighter, a: Fighter) -> bool:
	var mv: Moves.Move = _special(f, 0 if _stabs_back(f) else 3)
	var hit: int = _hit_in(a)
	if _walled(f):
		return f.ground >= 0 and hit > mv.wall.x + 1 and not a.charging() and absi(a.x - f.x) <= 60 * SUB
	if mv != null and mv.answer_stop > 0:
		return hit > mv.counter.x and hit < mv.counter.y and not a.charging() and absi(a.x - f.x) <= 60 * SUB
	if mv != null and mv.guard != Moves.NONE:  # the Immortal: his planted shield takes one blow for as long as he holds it
		return f.ground >= 0 and hit > mv.guard.x + 1 and not a.charging() and absi(a.x - f.x) <= 60 * SUB
	return (mv != null and mv.counter.y > 0 and hit > mv.counter.x and hit < mv.counter.y
			and a._moves.get_move(a.move).hitboxes.any(func(h: Moves.Hitbox) -> bool: return h.damage >= STRONG))


## The specials that start at a distance: the shot where it bites (dice 0 to 34), the wind ball while he holds
## no coup (35 to 79); the lean on the axe while he comes nearer (0 to 14), the leap (35 to 69) and the hand out of the
## cloak (0 to 11, on a shield to 39).
## -1: none fits.
static func _use_special(f: Fighter, t: Fighter, dx: int, dy: int, room: int, dice: int, press: bool, frame: int) -> int:
	if absi(dy) > 16 or _suns(f) or _chains(f) or _crewed(f) or _aims(f) or _walled(f) or _horned(f) or _falcons(f):  # _sun_fight, _cat_fight, _crew_fight, _blade_fight, _legion_fight, _horn_fight and _hunt_fight have had their say
		return -1
	var toward: int = signi(dx)
	var d: int = absi(dx)
	var throws: Moves.Move = _special(f, 0)
	if throws != null and throws.whirl_to >= 0:  # five a life: seldom, and more seldom the fewer are left; the last one for a foe it can finish
		if (f.charges > 0 and f.ground >= 0 and t.ground >= 0 and d >= WHIRL.x and d <= WHIRL.y and room >= d + WHIRL_EDGE and not t.shielding()
				and dice < 4 + 3 * f.charges and (f.charges > 1 or t.percent >= 100000)):
			return _tap(press, InputFrame.SPECIAL, 40 * toward, 0)
		var over: Moves.Move = _special(f, 1)
		if over != null and not over.hitboxes.is_empty() and dice >= 50 and dice < 62 and d >= GATE.x and d <= GATE.y and not t.shielding() and t.ground >= 0:
			return _tap(press, InputFrame.SPECIAL, 127 * toward, 0)
		if _slides(f) and dice >= 62 and dice < 78 and d >= SLIDE.x and d <= SLIDE.y and not t.shielding() and t.ground >= 0:
			return _tap(press, InputFrame.SPECIAL, 40 * toward, 127)
		return -1
	if (throws != null and throws.shot >= 0 and f.shot == 0 and dice < 35
			and ((d >= SHOT_NEAR.x and d <= SHOT_NEAR.y) or (d >= SHOT_FAR.x and d <= SHOT_FAR.y))):
		return _tap(press, InputFrame.SPECIAL, 40 * toward, 0)
	var runs: Moves.Move = _special(f, 1)
	if _rolls(runs):
		if (f.coup == 0 and dice >= 35 and dice < 80 and posmod(frame, ROLL_AGAIN.x) < ROLL_AGAIN.y and room >= ROLL_ROOM and d >= ROLL.x and d <= ROLL.y
				and f.ground >= 0 and t.ground >= 0 and not t.shielding() and not t.intangible()):
			return _tap(press, InputFrame.SPECIAL, 127 * toward, 0)
		return -1
	if (runs != null and runs.on_land >= 0 and dice >= 35 and dice < 70 and f.ground >= 0 and not t.shielding() and t.state != S.STUCK
			and d >= LEAP.x and d <= LEAP.y and room >= d + 26):
		return _tap(press, InputFrame.SPECIAL, 127 * toward, 0)
	if _chains_on(f, runs) and dice >= 35 and dice < 55 and room >= RUN_ROOM and d >= THRUST_NEAR and d <= _far(runs) + _steps(runs) and f.ground >= 0 and t.ground >= 0 and not t.shielding():
		return _tap(press, InputFrame.SPECIAL, 127 * toward, 0)
	var cloak: Moves.Move = _special(f, 3)
	if cloak != null and cloak.answer_stop > 0 and cloak.seize != Moves.NONE and f.ground >= 0 and d <= CLOAK and dice < (40 if t.shielding() else 12):
		return _tap(press, InputFrame.SPECIAL, 40 * toward, 127)
	if (throws != null and throws.shot < 0 and throws.hold_at >= 0 and dice < 15 and d >= LEAN.x and d <= LEAN.y
			and not t.shielding()):
		return _tap(press, InputFrame.SPECIAL, 40 * toward, 0)
	if (cloak != null and _bombs(cloak, f) and dice >= 35 and t.percent >= 80000 and d >= LONG_SMASH.x and d <= LONG_SMASH.y
			and not t.shielding() and t.state != S.KNOCKDOWN and t.state != S.DOWN_DAMAGE):
		return _tap(press, InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT if toward > 0 else InputFrame.C_LEFT)
	if runs != null and runs.seize != Moves.NONE and runs.on_land < 0 and runs.movement.is_empty() and dice >= 35 and dice < 60 and d >= REEL.x and d <= REEL.y and not t.intangible():
		return _tap(press, InputFrame.SPECIAL, 127 * toward, 0)
	if _has_bear(f):
		if dice < (8 if t.shielding() else 18) and d >= BEAR.x and d <= BEAR.y:  # at a shield he charges (_in_special)
			return _tap(press, InputFrame.SPECIAL, 40 * toward if f.facing != toward else 0, 0)
		if dice >= 35 and dice < 55 and d >= CHARGE.x and d <= CHARGE.y and room >= d and t.ground >= 0 and not t.shielding():
			return _tap(press, InputFrame.SPECIAL, 127 * toward, 0)
	if cloak != null and _bombs(cloak, f) and f.shot == 0 and dice < 25 and d >= BOMB.x and d <= BOMB.y:
		return _tap(press, InputFrame.SPECIAL, 40 * toward, 127)
	if throws != null and not throws.rehit.is_empty() and f.ground >= 0 and d <= RING and dice >= 60 and dice < (80 if t.attacking() else 66) and not t.shielding():
		return _tap(press, InputFrame.SPECIAL, 0, 0)
	return -1


## The Highlander, the only one whose counter catches nobody by itself: his neutral special is the ghost bear.
static func _has_bear(f: Fighter) -> bool:
	var cloak: Moves.Move = _special(f, 3)
	return cloak != null and cloak.answer_stop > 0 and cloak.seize == Moves.NONE


## A special that throws a bomb (Moves.Move.bomb).
static func _bombs(mv: Moves.Move, f: Fighter) -> bool:
	return mv.shot >= 0 and f._moves.get_move(mv.shot).burst >= 0


## A down special that comes down on his feet (the Knight's), from the air on one under him (dice 0 to 29) or off the ground
## (8 to 13), and his climb with the other one on his sword (0 to 7). Only well inside the floor: he cannot stop the fall.
static func _drop_on(f: Fighter, t: Fighter, st: Stage, dx: int, dy: int, dice: int, press: bool) -> int:
	var falls: Moves.Move = _special(f, 3)
	if (falls == null or falls.air < 0 or falls.on_land < 0 or falls.movement[-1].z != 0 or falls.steer[-1] != 0 or t.shielding() or f.y > st.floor_y
			or f.x < st.floor_left + DROP_ROOM * SUB or f.x > st.floor_right - DROP_ROOM * SUB):
		return -1
	if f.state == S.AIR and dy >= DROP_ROOM and absi(dx) <= 12 and dice < 30:
		return _tap(press, InputFrame.SPECIAL, 0, 127)
	if f.ground < 0 or not f.state in ACT_STATES or absi(dy) > 16 or t.state == S.KNOCKDOWN or t.state == S.DOWN_DAMAGE:
		return -1
	if dice < 8 and absi(dx) <= 24 and f.has_up_special() and not _chains(f):
		return _tap(press, InputFrame.SPECIAL, 40 * signi(dx), -127)
	return _tap(press, InputFrame.SPECIAL, 40 * signi(dx), 127) if dice >= 8 and dice < 14 and absi(dx) <= 34 else -1


## In a special: the hold for the far bite, the way of a climb, the lean until he is in reach (let go of by Shield with him behind), the climb's
## aim, where the leap comes down, else the stick toward the stage.
static func _in_special(f: Fighter, t: Fighter, st: Stage, home: int, dice: int) -> int:
	var mv: Moves.Move = f._moves.get_move(f.move)
	var ahead: int = (t.x - f.x) * f.facing / SUB
	if _horned(f):
		return _in_horns(f, t, mv, st, home, dice)
	if _walled(f):
		var his: int = _in_legion(f, t, mv, st, dice)
		if his != -1:
			return his
	if _falcons(f):
		var his: int = _in_hunt(f, t, mv, home, st, dice)
		if his != -1:
			return his
	if mv.whirl_to >= 0 and f.state_frame <= mv.hold_at + 1:  # gathering: full, or until the other one is near
		return InputFrame.pack(InputFrame.SPECIAL if f.charge < mv.whirl_full and (absi(ahead) > WHIRL_GO or t.intangible()) else 0, 0, 0)
	if f.whirling():  # after the other one, up to him if he is higher, and never off the floor
		var way: int = signi(t.x - f.x) if absi(ahead) > 6 else f.facing
		var brink: int = (st.floor_right - f.x if way > 0 else f.x - st.floor_left) / SUB
		if brink < WHIRL_EDGE:
			way = home
		var up: bool = brink >= WHIRL_EDGE and t.y < f.y - 26 * SUB and absi(ahead) < 40 and f.vy >= 0 and f.state_frame % 2 == 0
		return InputFrame.pack(InputFrame.SPECIAL if up else 0, 127 * way, 0)
	if _chains_on(f, mv):  # his next slash once this one has struck, the last one after the foe
		var up: int = (f.y - t.y) / SUB
		var way := Vector2i.ZERO
		if not mv.next_ways.is_empty():
			way = Vector2i(0, -127) if up >= 34 and absi(ahead) < 34 else (Vector2i(-127 * f.facing, 0) if ahead < 0 else (Vector2i(0, 127) if t.state == S.KNOCKDOWN else way))
		var go: bool = f.hit_mask != 0 and f.state_frame >= mv.next_from - 2 and f.state_frame % 2 == 0 and dice < 75 and not t.shielding() and not t.intangible()
		return InputFrame.pack(InputFrame.SPECIAL if go else 0, way.x, way.y)
	if mv.next >= 0 and not mv.helpless:  # the slide: the kick, if it finds him and comes down on the floor
		var end: int = f.x + f.facing * SLIDE_KICK * SUB
		var kick: bool = ahead > 0 and ahead <= SLIDE_KICK and not t.shielding() and not t.intangible() and end >= st.floor_left and end <= st.floor_right
		return InputFrame.pack(InputFrame.SPECIAL if kick and f.state_frame % 2 == 0 else 0, 0, 0)
	if _flies(mv) and f.ground < 0 and (f.x < st.floor_left or f.x > st.floor_right):  # home, as far as it goes
		return InputFrame.pack(InputFrame.SPECIAL, 127 * home, 0)
	if mv.helpless and mv.hold_place == 1:  # under his turning staff: home, or down
		var out: bool = f.x < st.floor_left or f.x > st.floor_right
		return InputFrame.pack(InputFrame.SPECIAL if out else 0, 127 * home if out else 0, 0)
	if mv.hold_at >= 0 and mv.shot < 0:  # he strikes a few frames after letting go, so a little before he is in reach
		if ahead < 0 and mv.branch[Moves.Branch.SHIELD] >= 0:  # he is behind: his own way out, not the swing at nothing (a tap, each frame of the hold counts charge)
			return InputFrame.pack(InputFrame.SPECIAL | (InputFrame.SHIELD if (f.state_frame + f.charge) % 2 == 0 else 0), 0, 0)
		var way: int = -f.facing if ahead < 0 and f._within(mv.turns) else f.facing  # behind him: he turns, if he can
		var gap: int = ahead * way * f.facing + (t.vx - f.vx) * way * 6 / SUB
		if _has_bear(f):  # the reach of what he has gathered, 12 frames after he lets go; before a shield until it falls or the bear is full
			gap += (t.vx - f.vx) * way * 6 / SUB
			var on: bool = gap > _far(mv, f.charge) or t.intangible() or (t.shielding() and f.charge < mv.hitboxes[-1].held.x)
			return InputFrame.pack(InputFrame.SPECIAL if on else 0, 0 if way == f.facing else 127 * way, 0)
		return InputFrame.pack(InputFrame.SPECIAL if gap > _far(mv) or t.intangible() else 0, 0 if way == f.facing else 127 * way, 0)
	if ahead < 0 and f._within(mv.turns):  # his axe or his counter, and the foe is behind him
		return InputFrame.pack(0, -127 * f.facing, 0)
	if _bombs(mv, f):  # the stick as he lets go aims it
		return InputFrame.pack(0, 127 * signi(t.x - f.x) if absi(ahead) >= BOMB_AHEAD or ahead < 0 else 0, 0)
	if mv.hold_at >= 0 and f._moves.get_move(mv.shot).pet:  # until the monkey would reach him, or has all it can gather
		var on: bool = f.charge < Fighter.PET_FULL and ahead > MONKEY.y + (MONKEY_FAR - MONKEY.y) * f.charge / Fighter.PET_FULL
		return InputFrame.pack(InputFrame.SPECIAL if f.state_frame <= mv.hold_at + 1 and on else 0, 0, 0)
	if mv.hold_at >= 0:
		return InputFrame.pack(InputFrame.SPECIAL if f.state_frame <= mv.hold_at + 1 and ahead > SHOT_NEAR.y else 0, 0, 0)
	var off: bool = f.ground < 0 and (f.x < st.floor_left or f.x > st.floor_right)
	if mv.on_land >= 0 and mv.steer.count(0) == mv.steer.size():
		return N  # a dive or a flying kick: nothing to steer
	if mv.on_land >= 0 and (f.state_frame + 1 < mv.movement[0].x or (mv.seize_under and f.ground >= 0)):  # still on the floor: a stick back would turn him round
		return N
	if mv.on_land >= 0 and mv.steer[-1] == 0:  # straight down: only the hop before it is steered, over the foe and never past the end of the floor
		var to: int = f.x + signi(t.x - f.x) * DROP_ROOM * SUB
		return InputFrame.pack(0, clampi((t.x - f.x) * 8 / SUB, -127, 127) if to > st.floor_left and to < st.floor_right else 0, 0)
	if mv.next_attack and f.state_frame >= mv.next_from and f.x > st.floor_left + DROP_ROOM * SUB and f.x < st.floor_right - DROP_ROOM * SUB and dice < 60:
		var above: int = (f.y - t.y) / SUB
		if (above <= -30 and ahead >= 0 and ahead <= _far(f._moves.get_move(mv.next))) or (t.stun > 0 and above >= 0 and above < 50 and absi(ahead) < 20):
			return InputFrame.pack(InputFrame.SPECIAL, 0, 0)  # the climb's second press, down on one who stands before him or hangs on his sword
	if mv.on_land >= 0:  # the blade, 26 px ahead of him, on the foe, and never past the end of the floor
		var way: Vector2i = _leap_way(f)
		var end: int = f.x + f.facing * way.y * SUB
		if off or end < st.floor_left + 20 * SUB or end > st.floor_right - 20 * SUB:
			return InputFrame.pack(0, 127 * home, 0)
		var miss: int = ahead + t.vx * f.facing * way.x / SUB - (0 if mv.seize_under else 26) - way.y
		if f.state_frame <= Fighter.REVERSE_LAST and f._from_a_press():
			miss = maxi(miss, 0)  # so early a stick back would turn him round
		return InputFrame.pack(0, clampi(miss * 127 * SUB / (mv.steer[-1] * maxi(way.x, 1)), -127, 127) * f.facing, 0)
	if off and mv.along.any(func(v: int) -> bool: return v > 0):  # at the ledge, a little over it
		var side: int = maxi((st.ledge_x(0 if home > 0 else 1) - f.x) * home / SUB, 0)
		var rise: int = maxi((f.y - st.floor_y) / SUB + 30, 1)
		var m: int = maxi(side + 12, rise)
		return InputFrame.pack(0, home * (side + 12) * 127 / m, -rise * 127 / m) if f.state_frame < mv.ledge_from else InputFrame.pack(0, 127 * home, 0)
	if mv.seize_above and f.y > st.floor_y + 40 * SUB:  # under the lip: straight up beside the stage, not in under it
		var side: int = (st.ledge_x(0 if home > 0 else 1) - f.x) * home / SUB
		return InputFrame.pack(0, 127 * home if side > 16 else (-127 * home if side < 9 else 0), 0)
	return InputFrame.pack(0, 127 * home if off else 0, 0)


## The wind ball (the Warchief's).
static func _rolls(mv: Moves.Move) -> bool:
	return mv != null and mv.drop != Moves.NONE


## A special whose flight goes farther the longer it is held (the Knight's thrust).
static func _flies(mv: Moves.Move) -> bool:
	return mv != null and mv.fuller.any(func(more: Vector2i) -> bool: return more != Vector2i.ZERO)


## A blow of a chain of three or more, each on its own press (the Knight's slashes).
static func _chains_on(f: Fighter, mv: Moves.Move) -> bool:
	return mv != null and mv.kind == Moves.Kind.SPECIAL and mv.next >= 0 and not mv.helpless and (not mv.next_ways.is_empty() or f._moves.get_move(mv.next).next >= 0)


## How far a move takes him before it strikes, px.
static func _steps(mv: Moves.Move) -> int:
	var x := 0
	for m in mv.movement:
		x += m.z * (mini(m.y, mv.hitboxes[0].first) - m.x + 1) if m.x <= mv.hitboxes[0].first else 0
	return x / SUB


## Out past the climb's sure reach: the thrust, tried on a copy of him, gets him home.
static func _flies_home(st: Stage, f: Fighter, home: int) -> bool:
	var up: Moves.Move = _special(f, 1)
	if up != null and up.air >= 0:
		up = f._moves.get_move(up.air)
	if not _flies(up) or (f.air_used >> (up.id - Moves.NAMES.size())) & 1 != 0 or (st.ledge_x(0 if home > 0 else 1) - f.x) * home / SUB <= THRUST_HOME:
		return false
	var g: Fighter = _copy(f)
	for k in THRUST_TRY:
		g.step(InputFrame.pack(InputFrame.SPECIAL if k == 0 or g.state == S.SPECIAL else 0, 127 * home, 0), st)
		if g.state == S.LEDGE_HANG or g.ground >= 0:
			return true
	return false


## Too far out for a climb: his leap, if he has one and it is not spent, flies farther over but does not rise,
## so it needs a ledge to catch: not on a floor without them.
static func _leaps_home(st: Stage, f: Fighter, home: int) -> bool:
	var leap: Moves.Move = _special(f, 1)
	if st.walk_off or leap == null or leap.air < 0 or leap.on_land < 0 or (f.air_used >> (leap.air - Moves.NAMES.size())) & 1 != 0:
		return false
	return (st.ledge_x(0 if home > 0 else 1) - f.x) * home / SUB > LEAP_HOME.x and (f.y - st.floor_y) / SUB <= LEAP_HOME.y


## Off the stage with the vulture: the air jump; far out the side special toward the stage; then he falls toward it until only
## the vulture can bring him up, nearer in if he is still far out, and calls it.
static func _bird_home(f: Fighter, st: Stage, home: int, press: bool) -> int:
	var out: int = (st.ledge_x(0 if home > 0 else 1) - f.x) * home / SUB
	var under: int = (f.y - st.floor_y) / SUB
	var waits: bool = f.state == S.SPECIAL  # out of the ball only the vulture answers him
	if press and f.vy > 0 and (f.state == S.AIR or f.state == S.TUMBLE or waits):
		if f.jumps_left > 0 and not waits:
			return InputFrame.pack(InputFrame.JUMP, 127 * home, 0)
		var runs: Moves.Move = _special(f, 1)
		if out > SURGE_FROM and under < 0 and not waits and _rolls(runs) and (f.air_used >> 1) & 1 == 0:
			return InputFrame.pack(InputFrame.SPECIAL, 127 * home, 0)
		if out >= Fighter.HALF_W / SUB and f.has_up_special() and under >= (BIRD_LOW if out > BIRD_OUT else BIRD_HIGH):
			return InputFrame.pack(InputFrame.SPECIAL, 60 * home, -127)
	if under > 0 and out < Fighter.HALF_W / SUB + 4:
		return InputFrame.pack(0, -127 * home, 0)  # not in under the stage: it would carry him against the underside
	return InputFrame.pack(0, 127 * home, 0)


## One who gathers the sun's power (the Medjay): the CPU's rules for his specials are from here to _in_sun.
static func _suns(f: Fighter) -> bool:
	return f._moves.sun >= 0


## Nobody can reach him soon, so he may gather: every foe `near` px off or more (half that while a blow still holds him), or
## back on his respawn platform, and no shot on its way here.
static func _sun_safe(sim: Sim, me: int, near: int) -> bool:
	var f: Fighter = sim.fighters[me]
	for i in sim.fighters.size():
		var o: Fighter = sim.fighters[i]
		if i == me or o.state == S.OUT or _mate(sim, me, i, true):
			continue
		var gap: int = (f.x - o.shot_x) * o.shot_dir / SUB
		if o.shot != 0 and o.shot_left > 0 and gap >= -10 and gap <= SUN_SHOT and absi(f.y - Fighter.HEIGHT / 2 - o.shot_y) < 2 * Fighter.HEIGHT:
			return false
		if o.state != S.RESPAWN and absi(o.x - f.x) / SUB < (near / 2 if o.stun > 20 else near):
			return false
	return true


## His special `mv`, once a flight, is still to be had.
static func _unspent(f: Fighter, mv: Moves.Move) -> bool:
	return f.ground >= 0 or not mv.air_once or (f.air_used >> (mv.id - Moves.NAMES.size())) & 1 == 0


## Down B in the air, the sand kick; null while it cools, or while the sun makes him slow (he would not get back).
static func _kick(f: Fighter) -> Moves.Move:
	var down: Moves.Move = _special(f, 3)
	return f._moves.get_move(down.air) if down != null and down.air >= 0 and f.cooling() == 0 and not f.powered() else null


## How far the kick, begun now, has taken him down after `frames`, sub-pixels.
static func _kick_fall(f: Fighter, mv: Moves.Move, frames: int) -> int:
	var y := 0
	var vy: int = f.vy
	for n in frames:
		vy = mini(vy + f._t.gravity, maxi(f._t.fall_max, vy))
		for k in mv.movement.size():
			if n >= mv.movement[k].x and n <= mv.movement[k].y and mv.rise[k].y != 0 and mv.move_in[k] != 0:
				vy = mv.rise[k].x
		y += vy
	return y


## The kick, begun now toward t, finds him if both go on as they go.
static func _kick_meets(f: Fighter, t: Fighter, mv: Moves.Move) -> bool:
	var way: int = signi(t.x - f.x) if t.x != f.x else f.facing
	for h in mv.hitboxes:
		var k: int = h.first + 1
		var gx: int = (t.x - f.x + (t.vx - f.vx) * k) * way / SUB
		var gy: int = (t.y - f.y + (t.vy * k if t.ground < 0 else 0) - _kick_fall(f, mv, k)) / SUB  # his feet under mine
		if (gx >= mini(h.x, h.x2) - h.r - 4 and gx <= maxi(h.x, h.x2) + h.r + 4 and gy >= maxi(mini(h.y, h.y2) - h.r, -4)
				and gy - Fighter.HEIGHT_PX <= maxi(h.y, h.y2) + h.r):
			return true
	return false


## After a kick off the stage the scarab still brings him up to the ledge.
static func _kick_back(f: Fighter, st: Stage, mv: Moves.Move) -> bool:
	return (not st.walk_off and f.has_up_special() and f.x > st.floor_left - KICK_OUT * SUB and f.x < st.floor_right + KICK_OUT * SUB
			and f.y + _kick_fall(f, mv, mv.len + 4) <= st.floor_y + KICK_DEEP * SUB)


## In the air at one off the stage: the kick once it finds him, until then out over him, no lower than the floor and with
## the air jump in hand. -1: neither, or he would not get back.
static func _kick_out(f: Fighter, t: Fighter, st: Stage, press: bool) -> int:
	var side: int = -1 if t.x < st.floor_left else (1 if t.x > st.floor_right else 0)
	var mv: Moves.Move = _kick(f)
	if (mv == null or side == 0 or f.state != S.AIR or t.state == S.LEDGE_HANG or t.state == S.RESPAWN or t.intangible() or t.invincible()
			or not _kick_back(f, st, mv)):
		return -1
	var toward: int = signi(t.x - f.x) if t.x != f.x else f.facing
	if _kick_meets(f, t, mv):
		return InputFrame.pack(InputFrame.SPECIAL, 40 * toward, 127) if press else InputFrame.pack(0, 40 * toward, 0)
	var out: int = (f.x - (st.floor_right if side > 0 else st.floor_left)) * side / SUB
	if f.jumps_left > 0 and f.y < st.floor_y and t.y > f.y and out >= -30 and out <= KICK_OUT - 10 and absi(t.x - f.x) <= 50 * SUB:
		return InputFrame.pack(0, 127 * toward, 0)
	return -1


## From the edge of the floor: one off the stage is near enough to hop out at with the kick.
static func _hunts(f: Fighter, t: Fighter, st: Stage) -> bool:
	var side: int = -1 if t.x < st.floor_left else (1 if t.x > st.floor_right else 0)
	if side == 0 or st.walk_off or f.ground != 0 or f.jumps_left == 0 or t.state == S.LEDGE_HANG or t.state == S.RESPAWN or _kick(f) == null:
		return false
	var edge: int = st.floor_right if side > 0 else st.floor_left
	var past: int = (t.x - edge) * side / SUB
	var dy: int = (t.y - f.y) / SUB
	return (edge - f.x) * side / SUB <= 24 and past >= 4 and past <= KICK_OUT and dy >= -20 and dy <= 70


## How far ahead of him the fist of sand strikes, px between their centres.
static func _fist_far(f: Fighter, mv: Moves.Move) -> int:
	return mv.shot_x + _far(f._moves.get_move(mv.shot))


## The golden rain holds him for 81 frames and nothing falls right under him, so only: at the ledge one must come back over
## (dice 0 to 39), on one lying down (0 to 44), before one who walks up (60 to 67; a runner is under him before it falls),
## and over the end of a platform on one below (0 to 59).
static func _rains(f: Fighter, t: Fighter, st: Stage, dice: int) -> bool:
	if f.cooling() != 0 or f.shot != 0 or f.powered():
		return false
	var toward: int = signi(t.x - f.x) if t.x != f.x else f.facing
	var d: int = absi(t.x - f.x) / SUB
	var dy: int = (t.y - f.y) / SUB
	if t.x < st.floor_left or t.x > st.floor_right:
		var edge: int = ((st.floor_right if toward > 0 else st.floor_left) - f.x) * toward / SUB
		return f.ground == 0 and edge >= RAIN_EDGE and edge <= RAIN.y and d <= edge + 100 and dy >= -20 and t.state != S.RESPAWN and dice < 40
	if t.state == S.KNOCKDOWN:
		return absi(dy) <= 16 and d >= RAIN.x and d <= RAIN.y and dice < 45
	if t.ground < 0 or t.intangible() or t.invincible():
		return false
	if f.ground > 0 and dy >= 30:
		return ((st.surface_end(f.ground, toward) - f.x) * toward / SUB < RAIN.x and d >= RAIN.x + dy * 49 / 100 and d <= RAIN.y + dy * 84 / 100
				and dice < 60)
	return absi(dy) <= 16 and d >= RAIN_FAR.x and d <= RAIN_FAR.y and t.state == S.WALK and t.vx * toward < 0 and dice >= 60 and dice < 68


## What he does before the rules all share: the kick, the sun, the rain and the fist. -1: none of them.
static func _sun_fight(sim: Sim, me: int, t: Fighter, safe: bool, threat: bool, dice: int, press: bool, fresh: bool, sure: bool) -> int:
	var f: Fighter = sim.fighters[me]
	var st: Stage = sim.stage
	var dx: int = (t.x - f.x) / SUB
	var dy: int = (t.y - f.y) / SUB
	var toward: int = signi(dx) if dx != 0 else f.facing
	var d: int = absi(dx)
	var over: bool = t.x >= st.floor_left and t.x <= st.floor_right
	var runs: Moves.Move = _special(f, 1)
	var fist: bool = (not safe and runs != null and runs.shot >= 0 and f.shot == 0 and f.resting == 0 and d > _reach(f) and d <= _fist_far(f, runs) and dy >= -30 and dy <= 16
			and not t.shielding() and not t.intangible() and t.state != S.KNOCKDOWN and t.state != S.DOWN_DAMAGE)
	if f.state == S.AIR:
		if safe:
			return -1
		var out: int = _kick_out(f, t, st, press) if sure else -1
		if out != -1:
			return out
		if f.x < st.floor_left + 10 * SUB or f.x > st.floor_right - 10 * SUB:
			return -1
		var kick: Moves.Move = _kick(f)
		if kick != null and over and dice < 30 and not t.shielding() and _kick_meets(f, t, kick):
			return _tap(press, InputFrame.SPECIAL, 40 * toward, 127)
		if fist and dice >= 35 and dice < 55 and _unspent(f, f._moves.get_move(runs.air) if runs.air >= 0 else runs):
			return _tap(press, InputFrame.SPECIAL, 127 * toward, 0)
		return -1
	if f.state == S.JUMPSQUAT and sure and not safe and _hunts(f, t, st):
		return InputFrame.pack(0, 127 * toward, 0)  # out at him, Jump let go of: a short hop
	if not f.state in ACT_STATES:
		return -1
	if (not f.powered() and f.sun_bar() < Fighter.SUN_FULL and t.state != S.DIZZY and (dice < 65 or t.state == S.RESPAWN) and _sun_safe(sim, me, SUN_FAR)):
		return _tap(press, InputFrame.SPECIAL, 0, 0)
	if _rains(f, t, st, dice):
		return _tap(press, InputFrame.SPECIAL, 40 * toward, 127)
	if safe:
		return -1
	if (not f.powered() and f.sun_bar() >= Fighter.SUN_FULL and not threat and over and absi(dy) < 60 and not _shot_comes(sim, me, 0)
			and ((d >= SUN_BURST.x and d <= SUN_BURST.y) or t.stun > 20 or _lag(t) > 15)):
		return _tap(press, InputFrame.SPECIAL, 0, 0)  # near enough that none of the 7 seconds is walked away
	if fist and ((sure and over and _lag(t) > runs.shot_at + 3) or (dice < 65 if f.powered() else dice >= 35 and dice < 60)):
		return _tap(press, InputFrame.SPECIAL, 127 * toward, 0)
	if sure and dice < 60 and _hunts(f, t, st):
		return _tap(press, InputFrame.JUMP, 127 * toward, 0)
	if f.powered() and over and absi(dy) <= 30:  # slow and hurt twice, but nothing moves him: straight in, the side smash early
		if d <= _reach(f):
			if t.percent >= SUN_KILL and dice < 70 and not t.shielding() and t.state != S.KNOCKDOWN and t.state != S.DOWN_DAMAGE:
				return _tap(press, InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT if toward > 0 else InputFrame.C_LEFT)
			return -1
		if f.state == S.RUN and f.facing == toward and d <= _reach(f) + DASH_IN.x and press:
			return InputFrame.pack(InputFrame.ATTACK, 127 * toward, 0)
		return InputFrame.pack(0, 127 * toward, 0) if f.state == S.RUN or fresh else N
	return -1


## In a special of his: the charge held as long as nobody is near, the scarab steered, else the stick home off the stage.
static func _in_sun(sim: Sim, me: int, t: Fighter, home: int, level: int) -> int:
	var f: Fighter = sim.fighters[me]
	var st: Stage = sim.stage
	var mv: Moves.Move = f._now()
	var off: bool = f.ground < 0 and (f.x < st.floor_left or f.x > st.floor_right)
	if mv.sun >= 0:
		var keep: bool = not off and f.state_frame <= mv.hold_at + 1 and f.sun_bar() < Fighter.SUN_FULL and _sun_safe(sim, me, SUN_NEAR - (9 - level) * 5)
		var behind: bool = (t.x - f.x) * f.facing < -6 * SUB and f.state_frame > Fighter.REVERSE_LAST
		return InputFrame.pack(InputFrame.SPECIAL if keep else 0, -60 * f.facing if keep and behind else 0, 0)
	if f.move != Moves.NAMES.size() + 2:
		return InputFrame.pack(0, 127 * home if off else 0, 0)
	# the scarab: up outside the edge until his feet are over the floor, then in, and he lets go well inside it
	var side: int = home if home != 0 else f.facing
	var out: int = (st.ledge_x(0 if side > 0 else 1) - f.x) * side / SUB
	if (st.floor_y - f.y) / SUB < 6:
		var x: int = side if out > Fighter.HALF_W / SUB + 3 else (0 if out > Fighter.HALF_W / SUB else -side)
		return InputFrame.pack(0, 127 * x, -127)
	var lets_go: bool = out <= -20 and f.state_frame >= mv.branch_from and f.state_frame % 2 == 0
	return InputFrame.pack(InputFrame.SHIELD if lets_go else 0, 127 * side, 0)


## One with a living thing to throw (Blackbeard's monkey).
static func _crewed(f: Fighter) -> bool:
	return f._moves.pets


## Blackbeard's specials: the monkey from afar, down out of the air on one under him, the rum on a dry foe, and the blast, at
## once at one he has soaked. `wet`: Fighter.wet. -1: none fits.
static func _crew_fight(f: Fighter, t: Fighter, wet: int, st: Stage, dx: int, dy: int, dice: int, press: bool) -> int:
	var d: int = absi(dx)
	if t.shielding() or t.x < st.floor_left or t.x > st.floor_right:
		return -1
	if f.state == S.AIR:
		var under: bool = d <= 14 and dy >= MONKEY_DROP.x and dy <= MONKEY_DROP.y
		return _tap(press, InputFrame.SPECIAL, 0, 127) if under and f.shot == 0 and dice < 40 else -1
	if f.ground < 0 or not f.state in ACT_STATES or absi(dy) > 16 or t.state == S.KNOCKDOWN or t.state == S.DOWN_DAMAGE:
		return -1
	var way: int = signi(dx) if dx != 0 else f.facing
	if d >= BLAST.x and d <= BLAST.y and dice < (80 if wet > 0 else 8):
		return _tap(press, InputFrame.SPECIAL, 127 * way, 0)
	if wet > 60 and d > BLAST.y:  # before it dries
		return InputFrame.pack(0, 127 * way, 0)
	if f.shot != 0:
		return -1
	if wet == 0 and d >= BOTTLE.x and d <= BOTTLE.y and dice < 45:
		return _tap(press, InputFrame.SPECIAL, 40 * way, 127)
	if d >= MONKEY.x and d <= MONKEY_FAR and dice >= 45 and dice < (75 if d <= MONKEY.y else 55):
		return _tap(press, InputFrame.SPECIAL, 40 * way, 0)
	return -1


## One who throws the monkey chain (the Jaguar): the CPU's rules for his specials are from here to _in_crouch. His slam is _drop_on's.
static func _chains(f: Fighter) -> bool:
	return f._moves.names.find("chain_climb") >= 0


## The chain, thrown now toward `home`, would snag the ledge: tried on a copy of him, the sim is not touched.
static func _chain_bites(f: Fighter, st: Stage, home: int) -> bool:
	var g: Fighter = _copy(f)
	var climb: int = f._moves.names.find("chain_climb")
	for k in CHAIN_TRY:
		g.step(InputFrame.pack(InputFrame.SPECIAL if k == 0 else 0, 60 * home, -127), st)
		if g.state == S.LEDGE_HANG or (g.state == S.SPECIAL and g.move == climb):
			return true
		if g.hitlag == 0 and g.state != S.SPECIAL:
			return false
	return false


## Off the stage: the air jump, the bound if he would come down too far out for the chain, then toward the ledge until the chain
## would snag it, and he throws it. -1: the chain is spent, or he is too low for it.
static func _chain_home(f: Fighter, st: Stage, home: int, press: bool) -> int:
	var out: int = (st.ledge_x(0 if home > 0 else 1) - f.x) * home / SUB
	var under: int = (f.y - st.floor_y) / SUB
	if press and f.vy > 0 and (f.state == S.AIR or f.state == S.TUMBLE):
		if f.jumps_left > 0:
			return InputFrame.pack(InputFrame.JUMP, 127 * home, 0)
		var fall: int = maxi(CHAIN_FAR.y - under, 0) * SUB / f._t.fall_max  # frames until he is that low
		if under < 0 and out - fall * f._t.air_speed / SUB > CHAIN_FAR.x and _air_bound(f) != null:
			return InputFrame.pack(InputFrame.SPECIAL, 40 * home, 0)
		if f.has_up_special() and under >= -DODGE_ABOVE and _chain_bites(f, st, home):
			return InputFrame.pack(InputFrame.SPECIAL, 60 * home, -127)
	return InputFrame.pack(0, 127 * home, 0) if f.jumps_left > 0 or (f.has_up_special() and under <= CHAIN_LOW) else -1


## His one bound in the air, or null when it is spent.
static func _air_bound(f: Fighter) -> Moves.Move:
	var leap: Moves.Move = _special(f, 0)
	var mv: Moves.Move = f._moves.get_move(leap.air) if leap != null and leap.air >= 0 else null
	return mv if mv != null and _unspent(f, mv) else null


## The chain, thrown now, finds t in the air over the stage, with floor enough round him to come down on: a miss, and the
## throw too, leaves him helpless.
static func _chain_meets(f: Fighter, t: Fighter, st: Stage) -> bool:
	if t.ground >= 0 or not f.has_up_special() or f.x < st.floor_left + DROP_ROOM * SUB or f.x > st.floor_right - DROP_ROOM * SUB:
		return false
	var at: PackedInt32Array = _special(f, 2).seize_box  # the chain, from the hand to the last monkey
	var by: int = CHAIN_AT + clampi((absi(t.x - f.x) / SUB - at[0]) * _special(f, 2).chain_out / (at[2] - at[0]), 0, _special(f, 2).chain_out)  # it is that far out
	var tx: int = t.x + t.vx * by
	var ahead: int = absi(tx - f.x) / SUB
	var high: int = (t.y + t.vy * by - Fighter.HEIGHT / 2 - f.y) / SUB  # his middle
	var up: int = at[1] + (at[3] - at[1]) * (ahead - at[0]) / maxi(at[2] - at[0], 1)
	return tx > st.floor_left and tx < st.floor_right and ahead >= at[0] and ahead <= at[2] and absi(high - up) <= at[4] + 12


## What he does before the rules all share. On his feet: the snake punch at one stuck in a missed move or standing where it bites
## (dice 50 to 61), the leaping grab at one a little way off (35 to 47; a shield to 64, for it does not stop him), the chain at one
## in the air. In the air over the stage: the chain, the fist down at one under his nose (55 to 69), the bound (35 to 49).
## Every one of them leaves him open when it misses. -1: none.
static func _cat_fight(f: Fighter, t: Fighter, st: Stage, safe: bool, dice: int, press: bool, sure: bool) -> int:
	if safe or t.intangible() or t.x < st.floor_left or t.x > st.floor_right:
		return -1
	var dx: int = (t.x - f.x) / SUB
	var dy: int = (t.y - f.y) / SUB
	var d: int = absi(dx)
	var toward: int = signi(dx) if dx != 0 else f.facing
	var room: int = (st.floor_right - f.x if toward > 0 else f.x - maxi(st.floor_left, st.blast_left)) / SUB
	var lies: bool = t.state == S.KNOCKDOWN or t.state == S.DOWN_DAMAGE or t.state == S.STUCK
	if (f.state in ACT_STATES or f.state == S.AIR) and sure and dice < (45 if t.stun > CHAIN_AT else 12) and _chain_meets(f, t, st):
		return _tap(press, InputFrame.SPECIAL, 60 * toward, -127)
	if f.state == S.AIR:
		if lies or room < AERIAL_ROOM or f.x < st.floor_left + DROP_ROOM * SUB or f.x > st.floor_right - DROP_ROOM * SUB:
			return -1
		if dice >= 55 and dice < 70 and d >= 6 and d <= 30 and dy >= 0 and dy <= 30 and not t.shielding():
			return _tap(press, InputFrame.SPECIAL, 127 * toward, 0)
		if dice >= 35 and dice < 50 and d >= BOUND_AIR.x and d <= BOUND_AIR.y and absi(dy) <= 24 and _air_bound(f) != null:
			return _tap(press, InputFrame.SPECIAL, 40 * toward, 0)
		return -1
	if not f.state in ACT_STATES or lies:
		return -1
	if t.ground >= 0 and absi(dy) <= 16 and d >= SNAKE.x and d <= SNAKE.y and not t.shielding() and ((sure and _lag(t) > SNAKE_AT) or (dice >= 50 and dice < 62)):
		return _tap(press, InputFrame.SPECIAL, 127 * toward, 0)
	if dy <= 16 and dy >= -BOUND_HIGH and d >= BOUND.x and d <= BOUND.y and room >= maxi(BOUNDS_LONG if toward < 0 and Stage.OPEN_LEFT.has(st.id) else BOUND_ROOM, d) and dice >= 35 and dice < (65 if t.shielding() else 48):
		return _tap(press, InputFrame.SPECIAL, 40 * toward, 0)
	return -1


## His aerials in place of _aerial: the claws and the kick up strike high, and he rises past a low one with them, so those only
## at one over him, the stomp only as he falls; the neutral air, low and round him, for all else.
static func _cat_air(f: Fighter, dx: int, dy: int, dice: int, press: bool) -> int:
	if absi(dx) <= 20 and dy <= -34:
		return _tap(press, InputFrame.SMASH, 0, 0, InputFrame.C_UP)
	if absi(dx) <= 16 and dy >= 20 and f.vy > 0:
		return _tap(press, InputFrame.SMASH, 0, 0, InputFrame.C_DOWN)
	if absi(dx) > 16 and dy <= -10 and dice < 70:
		return _tap(press, InputFrame.ATTACK, 127 * signi(dx), 0)
	return _tap(press, InputFrame.ATTACK, 0, 0)


## In the sprinter's crouch: held while nobody is there to be caught, let go of when the bounds would reach one ahead of him; behind him, he turns if he can.
static func _in_crouch(f: Fighter, t: Fighter, st: Stage) -> int:
	var mv: Moves.Move = f._now()
	if f.state_frame > mv.hold_at + 1:
		return N
	var ahead: int = (t.x - f.x) * f.facing / SUB
	if ahead < 0 and f._within(mv.turns):
		return InputFrame.pack(InputFrame.SPECIAL, -127 * f.facing, 0)
	var over: bool = t.x >= st.floor_left and t.x <= st.floor_right
	var waits: bool = t.intangible() or t.invincible() or not over or ahead < 0 or ahead > BOUND.y or t.y < f.y - BOUND_HIGH * SUB
	return InputFrame.pack(InputFrame.SPECIAL if waits else 0, 0, 0)


## One whose up special dashes any way the stick is held, and farther when it is held on (the Ronin; the Shinobi's goes any way too): the CPU's rules for his specials are from here to _in_blade.
static func _aims(f: Fighter) -> bool:
	var up: Moves.Move = _special(f, 2)
	return up != null and up.any_way and up.hold_go >= 0


## The Vanguard, the only one whose neutral special is a counter.
static func _stabs_back(f: Fighter) -> bool:
	var stab: Moves.Move = _special(f, 0)
	return stab != null and stab.counter.y > 0


## What the Vanguard does before the rules all share, always well inside the floor: the falling leg, off his feet (dice 62 to 73) or out
## of the air on one ahead and under him (0 to 24), the thrown sword at one in the air over him, and the down smash at one close by who has missed. -1: none.
static func _guard_fight(f: Fighter, t: Fighter, st: Stage, room: int, threat: bool, dice: int, press: bool, sure: bool) -> int:
	var dx: int = (t.x - f.x) / SUB
	var dy: int = (t.y - f.y) / SUB
	var toward: int = signi(dx) if dx != 0 else f.facing
	if (t.x < st.floor_left or t.x > st.floor_right or t.intangible() or t.shielding() or f.y > st.floor_y
			or f.x < maxi(st.floor_left, st.blast_left) + DROP_ROOM * SUB or f.x > st.floor_right - DROP_ROOM * SUB):
		return -1
	if f.state == S.AIR:
		var at: int = FLIP_AIR + dy * FLIP_SLANT / 100
		var falls: bool = dice < 25 and dy >= 0 and f.facing == toward and absi(absi(dx) - at) <= 14 and room >= at + 30 and _unspent(f, _special(f, 3))
		return _tap(press, InputFrame.SPECIAL, 0, 127) if falls else -1
	if f.ground < 0 or not f.state in ACT_STATES or threat:
		return -1
	if t.ground < 0:
		var up: bool = sure and f.resting == 0 and dice < (30 if t.stun > 14 else 8) and absi(t.x + _flight(t).x * 14 - f.x) <= 18 * SUB and -dy >= SWORD_UP.x and -dy <= SWORD_UP.y
		return _tap(press, InputFrame.SPECIAL, 0, -127) if up else -1
	var behind: bool = dx * f.facing < 0
	if (sure and absi(dy) <= 12 and absi(dx) <= (28 if behind else 36) and _lag(t) > (18 if behind else 12)
			and (behind or t.percent < KILL_FROM or _lag(t) <= _startup(f, "fsmash"))):  # the low sweep, ahead on 12 and behind him on 19
		return _tap(press, InputFrame.SMASH, 0, 0, InputFrame.C_DOWN)
	if absi(dy) <= 16 and dice >= 62 and dice < 74 and absi(dx) >= FLIP.x and absi(dx) <= FLIP.y and room >= FLIP_ROOM and t.state != S.KNOCKDOWN and t.state != S.DOWN_DAMAGE:
		return _tap(press, InputFrame.SPECIAL, 40 * toward, 127)
	return -1


## The Legionary, the only one whose comrades lock their shields round him.
static func _walled(f: Fighter) -> bool:
	var wall: Moves.Move = _special(f, 3)
	return wall != null and wall.wall != Moves.NONE


const STANDARDS: Array[Vector2i] = [Vector2i(22, 76), Vector2i(18, 65), Vector2i(38, 165), Vector2i(24, 71)]  # wolf, boar, horse, minotaur


## What he does before the rules all share, inside the floor: the javelin at one off the stage (dice 0 to 29) or far away (12 to 29),
## the caltrops (0 to 11), the wheel (30 to 36), from the air the wedge on one under him (0 to 24). -1: none. The beast that is awake
## (45 to 99) at the distance it reaches (STANDARDS); a raised shield stops all but the minotaur.
static func _legion_fight(f: Fighter, t: Fighter, st: Stage, room: int, threat: bool, dice: int, press: bool, sure: bool) -> int:
	var dx: int = (t.x - f.x) / SUB
	var dy: int = (t.y - f.y) / SUB
	var toward: int = signi(dx) if dx != 0 else f.facing
	if threat or t.intangible():
		return -1
	if f.state == S.AIR:
		var under: bool = dy >= DROP_ROOM and absi(dx) <= 12 and f.x > st.floor_left + DROP_ROOM * SUB and f.x < st.floor_right - DROP_ROOM * SUB
		return _tap(press, InputFrame.SPECIAL, 0, 127) if under and dice < 25 and not t.shielding() else -1
	if f.ground < 0 or not f.state in ACT_STATES:
		return -1
	if t.x < st.floor_left or t.x > st.floor_right:
		var falls: bool = t.ground < 0 and t.state != S.LEDGE_HANG and f.shot == 0 and absi(dx) >= PILUM_NEAR and absi(dx) <= PILUM.y and dy >= -60 and dy <= 30
		return _tap(press, InputFrame.SPECIAL, 40 * toward, 0) if falls and sure and dice < 30 else -1
	if absi(dy) > 16 or t.ground < 0 or t.state == S.KNOCKDOWN or t.state == S.DOWN_DAMAGE:
		return -1
	if dice < 12 and f.resting == 0 and f.facing == toward and absi(dx) >= CALTROPS.x and absi(dx) <= CALTROPS.y and room >= CALTROPS.y:
		return _tap(press, InputFrame.ATTACK, 0, 80)
	if dice >= 12 and dice < 30 and f.shot == 0 and absi(dx) >= PILUM.x and absi(dx) <= PILUM.y:
		return _tap(press, InputFrame.SPECIAL, 40 * toward, 0)
	if dice >= 45:
		var beast: int = Fighter.CHARGES - f.charges
		var at: Vector2i = STANDARDS[beast]
		if absi(dx) >= at.x and absi(dx) <= at.y and (beast == 3 or not t.shielding()) and (beast != 2 or room >= 130):
			return _tap(press, InputFrame.SPECIAL, 127 * toward, 0)
	return _tap(press, InputFrame.SPECIAL, 40 * toward, -127) if dice >= 30 and dice < 65 and absi(dx) <= WHEEL and not t.shielding() else -1


## In his specials: the javelin held till it is full or the foe is near, and in its way; the shields held while a blow or a shot is on its
## way, up to the foe, and let go when he stands at their swords. -1: the shared rules.
static func _in_legion(f: Fighter, t: Fighter, mv: Moves.Move, st: Stage, dice: int) -> int:
	var ahead: int = (t.x - f.x) * f.facing / SUB
	if mv.shot >= 0 and f._moves.get_move(mv.shot).skewer >= 0:
		if f.state_frame > mv.hold_at + 1:
			return N
		var ticks: int = 5 + maxi(ahead, 0) / 10
		var over: int = (t.y - f.y) / SUB if t.ground >= 0 else (t.y - f.y + t.vy * ticks + f._t.gravity * ticks * ticks / 2) / SUB
		var lost: bool = ahead < -8 or (absi(over) > PILUM_LINE and dice < 6)
		if lost and f.ground >= 0:
			return InputFrame.pack(InputFrame.SPECIAL | InputFrame.SHIELD, 0, 0)
		var on: bool = t.intangible() or (ahead > PILUM_NEAR and (f.charge < mv.hold_max or absi(over) > PILUM_LINE))
		return InputFrame.pack(InputFrame.SPECIAL if on else 0, 0, 0)
	if mv.wall != Moves.NONE and mv.hold_at < 0:  # come down in his shields: the burst when one stands at their swords, else they open by themselves
		var near: bool = ahead >= -BURST_BEHIND and ahead <= TESTUDO and absi(t.y - f.y) < 30 * SUB and not t.intangible()
		return InputFrame.pack(InputFrame.SPECIAL if near and f.state_frame % 2 == 0 else 0, 0, 0)
	if mv.wall != Moves.NONE:
		var toward: int = signi(t.x - f.x)
		var brink: int = (st.floor_right - f.x if toward > 0 else f.x - st.floor_left) / SUB
		var comes: bool = (t.attacking() and absi(ahead) < 80) or (t.shot != 0 and t.shot_left > 0 and (f.x - t.shot_x) * t.shot_dir > 0)
		var on: bool = f.state_frame <= mv.hold_at + 1 and (comes or (absi(ahead) > TESTUDO and f.charge < 40) or f.charge < 6)
		return InputFrame.pack(InputFrame.SPECIAL if on else 0, 127 * toward if absi(ahead) > 40 and brink > DROP_ROOM else 0, 0)
	return -1


## The Immortal, the only one with a falcon.
static func _falcons(f: Fighter) -> bool:
	return f._moves.falcon >= 0


## Frames until somebody's falcon strikes where `me` stands, seen `react` frames late; -1: none does.
static func _falcon_lands(sim: Sim, me: int, react: int) -> int:
	var f: Fighter = sim.fighters[me]
	for i in sim.fighters.size():
		var g: Fighter = sim.fighters[i]
		if i == me or sim._mates(i, me) or not Falcon.mode(g) in [Falcon.Mode.FOLD, Falcon.Mode.STOOP]:
			continue
		var h: PackedInt32Array = Falcon.read(g)
		var row: PackedInt32Array = Falcon.row(g)
		var folds: int = h[Falcon.LEFT] if h[Falcon.MODE] == Falcon.Mode.FOLD else 0
		if absi(h[Falcon.TX] - f.x) <= 24 * SUB and absi(h[Falcon.TY] - f.y) <= 50 * SUB and folds < row[Falcon.Row.FOLD] - react / 2:
			return folds + Fixed.isqrt((h[Falcon.TX] - h[Falcon.X]) ** 2 + (h[Falcon.TY] - h[Falcon.Y]) ** 2) / row[Falcon.Row.STOOP]
	return -1


## t cannot leave where he stands before a falcon called now is there.
static func _stays(t: Fighter) -> bool:
	return t.state in [S.DIZZY, S.STUCK, S.KNOCKDOWN] or t.charging() or _lag(t) >= FALCON_TICKS or (t.ground >= 0 and t.stun >= FALCON_TICKS)


## Where the lion let go of his shield now would find t: 1 ahead or behind, 2 up at a slant, 0 nowhere.
static func _lion_way(f: Fighter, t: Fighter) -> int:
	var dx: int = (t.x + t.vx * 8 - f.x) / SUB
	var up: int = (f.y - t.y) / SUB
	if absi(up) <= 22 and absi(dx) >= LION.x and absi(dx) <= LION.y:
		return 1
	return 2 if up > 22 and up <= LION_UP.z and absi(dx) >= LION_UP.x and absi(dx) <= LION_UP.y else 0


## What he does before the rules all share, inside the floor: the falcon called down on one who cannot get away or, now and then, on any,
## the light from his shield over the foe, the climb under one in the air (dice 0 to 9), the falcon thrown (10 to 39), the ride (40 to 53),
## the lion (60 to 77), out of a run the ram behind his shield (20 to 79). -1: none.
static func _hunt_fight(sim: Sim, me: int, t: Fighter, room: int, threat: bool, dice: int, press: bool, sure: bool) -> int:
	var f: Fighter = sim.fighters[me]
	var st: Stage = sim.stage
	var dx: int = (t.x - f.x) / SUB
	var dy: int = (t.y - f.y) / SUB
	var toward: int = signi(dx) if dx != 0 else f.facing
	if threat or not (f.state in ACT_STATES or f.state == S.AIR) or t.intangible():
		return -1
	var falcon: int = Falcon.mode(f)
	if falcon == Falcon.Mode.FLY and sure and not t.shielding() and Falcon.read(f)[Falcon.LEFT] < Falcon.row(f)[Falcon.Row.LIFE] - Falcon.OUT:
		if _stays(t) and (absi(dx) > 40 or t.state == S.DIZZY) or (dice < 45 and absi(dx) >= FALCON_CALLS and t.ground >= 0):
			return _tap(press, InputFrame.SPECIAL, 0, 0)
	if (t.x < st.floor_left or t.x > st.floor_right or t.shielding()
			or f.x < maxi(st.floor_left, st.blast_left) + DROP_ROOM * SUB or f.x > st.floor_right - DROP_ROOM * SUB):
		return -1
	if f.ground < 0:
		return _tap(press, InputFrame.SPECIAL, 0, 127) if sure and dice < 25 and absi(dx) <= SHIELD_LIGHT.x and dy >= 30 and dy <= SHIELD_LIGHT.y and f.y < st.floor_y else -1
	if dice >= 60 and dice < 78 and _lion_way(f, t) > 0 and (t.ground >= 0 or sure):
		return _tap(press, InputFrame.SPECIAL, 40 * toward, 127)
	if falcon == Falcon.Mode.HOME and dice >= 10 and dice < 40 and (absi(dx) >= FALCON or t.state == S.KNOCKDOWN):
		return _tap(press, InputFrame.SPECIAL, 40 * toward, 0)
	if t.ground < 0:
		var up: bool = sure and dice < 10 and absi(t.x + _flight(t).x * 14 - f.x) <= 26 * SUB and -dy >= MOON.x and -dy <= MOON.y
		return _tap(press, InputFrame.SPECIAL, 40 * toward, -127) if up else -1
	if absi(dy) > 16 or t.state == S.KNOCKDOWN or t.state == S.DOWN_DAMAGE:
		return -1
	var brink: int = (st.floor_right - f.x if toward > 0 else f.x - _left_end(st)) / SUB
	if dice >= 40 and dice < 54 and absi(dx) >= RIDE.x and absi(dx) <= RIDE.y and brink >= absi(dx) + 40:
		return _tap(press, InputFrame.SPECIAL, 127 * toward, 0)
	if _stabs_back(t) and dice >= 20:  # he answers a blow that comes from so far
		return -1
	if f.state == S.RUN and f.facing == toward and dice >= 20 and dice < 80 and absi(dx) >= RAM.x and absi(dx) <= RAM.y and room >= RAM.y + 20:
		return _tap(press, InputFrame.ATTACK, 60 * toward, 0)
	return -1


## In his specials: how long he holds the falcon's call and the shield, where the lion goes, the lance, the leap off before a raised shield,
## the halt before the open floor's end, the sabre out of the climb. -1: the shared rules.
static func _in_hunt(f: Fighter, t: Fighter, mv: Moves.Move, home: int, st: Stage, dice: int) -> int:
	var ahead: int = (t.x - f.x) * f.facing / SUB
	var off: bool = f.x < st.floor_left or f.x > st.floor_right
	if mv.calls > 0:  # held on while that one stays there anyway
		return InputFrame.pack(InputFrame.SPECIAL if f.state_frame <= mv.hold_at + 1 and _stays(t) and _lag(t) == 0 else 0, 0, 0)
	if mv == _special(f, 3):
		if f.state_frame > mv.hold_at + 1:
			return N
		var way: int = _lion_way(f, t)
		var waits: bool = t.attacking() and absi(ahead) <= 70 and f.hit_mask & Fighter.GUARDED == 0  # his blow first
		if way == 0 or waits or t.intangible() or t.shielding():
			return InputFrame.pack(InputFrame.SPECIAL, 0, 0)
		var side: int = signi(t.x - f.x) if t.x != f.x else f.facing
		return InputFrame.pack(0, 127 * side, 0) if way == 1 else InputFrame.pack(0, 50 * side, -127)
	if mv == _special(f, 1):
		if off or f.state_frame < mv.next_from:
			return InputFrame.pack(0, 127 * home if off else 0, 0)
		var fresh: bool = f.state_frame % 2 == 0
		if f.ground >= 0 and f.facing < 0 and Stage.OPEN_LEFT.has(st.id) and f.x - _left_end(st) < 45 * SUB:
			return InputFrame.pack(InputFrame.SHIELD if fresh else 0, 0, 0)
		if t.shielding() and ahead >= 15 and ahead <= 70 and dice < 60 and _hunt_room(f, st) > 90:
			return InputFrame.pack(InputFrame.JUMP if fresh else 0, 0, 0)
		var on: bool = ahead >= LANCE.x and ahead <= LANCE.y and absi(t.y - f.y) <= 34 * SUB and not t.shielding() and not t.intangible() and (f.ground < 0 or f.facing > 0 or not Stage.OPEN_LEFT.has(st.id) or _hunt_room(f, st) > 95)
		return InputFrame.pack(InputFrame.ATTACK if on and fresh else 0, 0, 0)
	if mv == _special(f, 2) and f.state_frame >= 13 and absi(ahead) <= 34 and f.y >= t.y and f.y - t.y < 55 * SUB and not t.intangible():
		return InputFrame.pack(InputFrame.ATTACK if f.state_frame % 2 == 0 else 0, 127 * home if off else 0, 0)
	return InputFrame.pack(0, 127 * home, 0) if off else -1


## Floor ahead of him, px, up to where he may ride.
static func _hunt_room(f: Fighter, st: Stage) -> int:
	return (st.floor_right - f.x if f.facing > 0 else f.x - _left_end(st)) / SUB


## The Impi, the only one with ghost warriors.
static func _horned(f: Fighter) -> bool:
	return f._moves.horns >= 0


## The left end he may run toward: where the floor runs on past the kill line (Stage.OPEN_LEFT), OPEN_WALK short of that line.
static func _left_end(st: Stage) -> int:
	return st.blast_left + OPEN_WALK * SUB if Stage.OPEN_LEFT.has(st.id) else st.floor_left


## One of his ghosts would run through t on its way to him.
static func _between(f: Fighter, t: Fighter) -> bool:
	for k in 2:
		var h: PackedInt32Array = Horns.read(f, k)
		if not h.is_empty() and h[Horns.RUNS] == 0 and (h[Horns.X] - t.x) * signi(t.x - f.x) > 0 and absi(h[Horns.Y] - t.y) <= GHOST_LINE * SUB and absi(f.y - t.y) <= GHOST_LINE * SUB:
			return true
	return false


## A roll past t, `toward` it, leaves t between him and a ghost of his.
static func _past(f: Fighter, t: Fighter, toward: int) -> bool:
	for k in 2:
		var h: PackedInt32Array = Horns.read(f, k)
		if not h.is_empty() and h[Horns.RUNS] == 0 and (t.x - h[Horns.X]) * toward > 20 * SUB and absi(h[Horns.Y] - f.y) <= GHOST_LINE * SUB:
			return true
	return false


## What he does before the rules all share, inside the floor: he calls his ghosts at one who stands in their way, or rolls past the foe so that
## they do, leaves one while the foe is far, throws, or runs, with a ghost behind him to leap over the foe. -1: none.
static func _horn_fight(f: Fighter, t: Fighter, st: Stage, threat: bool, dice: int, press: bool) -> int:
	var dx: int = (t.x - f.x) / SUB
	var toward: int = signi(dx) if dx != 0 else f.facing
	var out: int = Horns.out(f)
	if t.intangible() or not (f.state == S.AIR or (f.ground >= 0 and (f.state in ACT_STATES or f.state == S.DASH or f.state == S.SKID))):
		return -1
	if f.ground >= 0 and absi(dx) <= 70 and absi(t.y - f.y) <= 30 * SUB:
		for k in 2:
			var h: PackedInt32Array = Horns.read(f, k)
			if not h.is_empty() and h[Horns.RUNS] == 1 and (h[Horns.X] - t.x) * toward > 0:
				var till: int = (absi(h[Horns.X] - t.x) / SUB - 24) * SUB / Horns.speed(f)
				if till >= HORN_HIT.x and till <= HORN_HIT.y:
					return _tap(press, InputFrame.ATTACK, 60 * toward if till > 6 else 0, 0)
	if out > 0 and _between(f, t):
		return _tap(press, InputFrame.SPECIAL, 0, 127)
	var beyond: bool = out > 0 and f.ground >= 0 and _past(f, t, toward) and (st.floor_right - f.x if toward > 0 else f.x - _left_end(st)) >= (45 + GETUP_ROOM) * SUB
	if beyond and dice < 65 and t.ground >= 0 and absi(dx) <= 55 and f.state != S.DASH:
		return InputFrame.pack(InputFrame.SHIELD, 127 * toward, 0)
	if beyond and t.ground < 0 and f.y - t.y > 40 * SUB and absi(dx) <= 80:  # under one in the air: he comes down between them
		return InputFrame.pack(0, 127 * toward, 0)
	if threat:
		return -1
	var down: bool = t.state in [S.TUMBLE, S.KNOCKDOWN, S.DOWN_DAMAGE]  # time enough to leave one
	if f.ground >= 0 and dice < (70 if down else 40) and absi(dx) >= (GHOST_FAR / 2 if down else GHOST_FAR) and (out == 1 or (out == 0 and f.resting == 0)) and not _between(f, t):
		return _tap(press, InputFrame.SPECIAL, 0, 127)
	if f.ground < 0 or absi(t.y - f.y) > 16 * SUB or t.ground < 0 or t.state == S.KNOCKDOWN or t.state == S.DOWN_DAMAGE:
		return -1
	if dice >= 40 and dice < (50 if out > 0 else 60) and f.shot == 0 and f.sleeve == 0 and absi(dx) >= ISIJULA.x and absi(dx) <= ISIJULA.y:
		return _tap(press, InputFrame.SPECIAL, 40 * toward, 0)
	var brink: int = (st.floor_right - f.x if toward > 0 else f.x - _left_end(st)) / SUB
	return _tap(press, InputFrame.SPECIAL, 127 * toward, 0) if dice >= (50 if out > 0 else 60) and dice < (100 if out > 0 else 78) and absi(dx) >= STAMPEDE.x and absi(dx) <= STAMPEDE.y and brink >= absi(dx) + 40 else -1


## In his specials: the call held for when one ghost is enough, the spear as the Legionary's javelin, the run's end by who stands before him, the
## dive only over the floor. Else the stick toward the stage.
static func _in_horns(f: Fighter, t: Fighter, mv: Moves.Move, st: Stage, home: int, dice: int) -> int:
	var ahead: int = (t.x - f.x) * f.facing / SUB
	var brink: int = (st.floor_right - f.x if f.facing > 0 else f.x - _left_end(st)) / SUB
	if not mv.horns.is_empty():
		return InputFrame.pack(InputFrame.SPECIAL if Horns.out(f) > 0 and _between(f, t) else 0, 0, 127)
	if mv.shot >= 0 and f._moves.get_move(mv.shot).skewer >= 0:
		return _in_legion(f, t, mv, st, dice)
	if not mv.herd.is_empty():
		if f.state_frame < mv.branch_from or f.state_frame % 2 == 1:
			return N
		if brink < STAMPEDE_RAM + 20 or ahead < -10 or absi(t.y - f.y) > 40 * SUB:
			return InputFrame.pack(InputFrame.SHIELD, 0, 0)
		if ahead > STAMPEDE_RAM:
			return N
		return InputFrame.pack(InputFrame.JUMP if (t.shielding() or Horns.out(f) > 0) and brink > HORN_LEAP else InputFrame.ATTACK, 0, 0)
	if mv.next >= 0 and f.ground < 0:
		var down: int = (t.y - f.y) / SUB
		var lands: int = f.x + f.facing * maxi(st.floor_y - f.y, 0) * 95 / 175  # the dive's slant
		var over: bool = f.y < st.floor_y and mini(f.x, lands) > _left_end(st) + 20 * SUB and maxi(f.x, lands) < st.floor_right - 20 * SUB
		if f.state_frame >= mv.next_from_whiff and over and down > 20 and absi(ahead - down * 95 / 175) < 24 and dice < 70:
			return InputFrame.pack(InputFrame.SPECIAL if f.state_frame % 2 == 0 else 0, 0, 0)
		return InputFrame.pack(0, 127 * home, 0)
	return InputFrame.pack(0, 127 * home if f.ground < 0 else 0, 0)


## The stick held all the way toward (x, y).
static func _stick(x: int, y: int) -> Vector2i:
	var m: int = maxi(maxi(absi(x), absi(y)), 1)
	return Vector2i(x * 127 / m, y * 127 / m)


## Px a frame times SUB: how t flies now, his launch in it.
static func _flight(t: Fighter) -> Vector2i:
	return Vector2i(t.vx + t.kb_speed * Fixed.icos(t.kb_angle) / 10000, t.vy - t.kb_speed * Fixed.isin(t.kb_angle) / 10000)


## Off the stage: the air jump, then the straight dash if he is high and near enough, else the dash of many cuts at the ledge.
static func _blade_home(f: Fighter, st: Stage, home: int, dice: int, press: bool) -> int:
	var out: int = (st.ledge_x(0 if home > 0 else 1) - f.x) * home / SUB
	var under: int = (f.y - st.floor_y) / SUB
	var clear: int = Fighter.HALF_W / SUB + (12 if under > UNDER_LEDGE else 0)  # deep down he still drifts in while he charges
	var way: int = -home if under > 0 and out < clear + 4 else home  # not in under the stage: its underside stops a jump and a dash
	if press and f.vy > 0 and (f.state == S.AIR or f.state == S.TUMBLE):
		if f.jumps_left > 0:
			return InputFrame.pack(InputFrame.JUMP, 127 * way, 0)
		if (dice < 50 and out >= LINE_HOME.x and out <= LINE_HOME.y and -under >= LINE_HIGH.x and -under <= LINE_HIGH.y
				and _unspent(f, _special(f, 1))):
			return InputFrame.pack(InputFrame.SPECIAL, 127 * home, 0)
		if f.has_up_special() and under > -DODGE_ABOVE and (under < 0 or out >= clear or under > UNDER_LAST):
			return InputFrame.pack(InputFrame.SPECIAL, 60 * home, -127)
	return InputFrame.pack(0, 127 * way, 0)


## Where the dash of many cuts would meet t, begun now: the way there, px; ZERO when it would not, or when it would end past the
## floor or the line before its end (the quay): he is helpless after it.
static func _cuts_way(f: Fighter, t: Fighter, st: Stage, lead: int) -> Vector2i:
	var by: Vector2i = _flight(t) * lead if t.ground < 0 else Vector2i.ZERO
	var way := Vector2i(t.x + by.x - f.x, t.y + by.y - f.y) / SUB
	var far: int = maxi(Fixed.isqrt(way.x * way.x + way.y * way.y), 1)
	var end: int = f.x + way.x * CUTS_FAR / far * SUB
	return way if way.y <= -20 and far <= CUTS.y and end > maxi(st.floor_left, st.blast_left) + DROP_ROOM * SUB and end < st.floor_right - DROP_ROOM * SUB else Vector2i.ZERO


## What the Ronin does before the rules all share. In the air, only over the floor: the plunge on one under him. On his feet:
## his third jab once the second has struck, the many cuts and the high stab at one in the air, the leaping cut close in
## (dice 55 to 64) or at one who comes down before him, the side smash from as far as it reaches, the straight dash at one stuck in a
## missed move or a little way off (35 to 49), the draw cut from afar (0 to 33, 90 on), or while the other one flies or lies. -1: none.
static func _blade_fight(f: Fighter, t: Fighter, st: Stage, room: int, lag: int, threat: bool, dice: int, press: bool, sure: bool) -> int:
	var dx: int = (t.x - f.x) / SUB
	var dy: int = (t.y - f.y) / SUB
	var d: int = absi(dx)
	var toward: int = signi(dx) if dx != 0 else f.facing
	if t.x < st.floor_left or t.x > st.floor_right or t.intangible():
		return -1
	if f.state == S.AIR:
		var at: int = PLUNGE_AT + dy / 8
		var dives: bool = (dice < 18 and dy >= PLUNGE.x and dy <= PLUNGE.y and not t.shielding() and absi(t.x + _flight(t).x * at - f.x) <= 10 * SUB
				and f.x > st.floor_left + DROP_ROOM * SUB and f.x < st.floor_right - DROP_ROOM * SUB)
		return _tap(press, InputFrame.SPECIAL, 0, 127) if dives else -1
	if f.state == S.ATTACK and f.move < 2 and f.hit_mask & Fighter.LANDED != 0 and sure:
		return _tap(press, InputFrame.ATTACK, 0, 0)
	if f.ground < 0 or not f.state in ACT_STATES:
		return -1
	var c_toward: int = InputFrame.C_RIGHT if toward > 0 else InputFrame.C_LEFT
	if not threat and d >= LINE.x and d <= DRAW.y and dice >= 22 and dice < 60 and (t.state == S.KNOCKDOWN or t.stun > 14):  # he flies or lies: time to gather
		return _tap(press, InputFrame.SPECIAL, 40 * toward if f.facing != toward else 0, 0)
	if t.ground < 0:
		if sure and dice < (35 if t.stun > CUTS_AT else 5) and f.has_up_special() and d + absi(dy) >= CUTS.x and _cuts_way(f, t, st, CUTS_AT) != Vector2i.ZERO:
			return _tap(press, InputFrame.SPECIAL, 0, -127)
		var high: int = dy + _flight(t).y * _startup(f, "usmash") / SUB
		if t.percent >= 90000 and dice < 30 and absi(t.x + _flight(t).x * _startup(f, "usmash") - f.x) <= 12 * SUB and high <= -30 and high >= -85:
			return _tap(press, InputFrame.SMASH, 0, 0, InputFrame.C_UP)
		if dice >= 30 and dice < 65 and dy <= -8 and dy >= -45 and d >= 14 and d <= 44 and room >= LEAP_ROOM:
			return _tap(press, InputFrame.SPECIAL, 40 * toward, 127)
		return -1
	if absi(dy) > 16 or t.shielding() or t.state == S.KNOCKDOWN or t.state == S.DOWN_DAMAGE:
		return -1
	var tip: int = _far(f._moves.get_move(Moves.NAMES.find("fsmash")))
	if t.percent >= 80000 and d <= tip and ((sure and lag > _startup(f, "fsmash")) or (d > _reach(f) and dice >= 55 and dice < 75)):
		return _tap(press, InputFrame.SMASH, 0, 0, c_toward)
	if sure and d >= LINE.x and d <= LINE_TAP and lag > 16 + (d - 38) / 4:
		return _tap(press, InputFrame.SPECIAL, 127 * toward, 0)
	if d <= _reach(f):
		if dx * f.facing < 0 and d <= 24 and t.percent >= 80000 and dice < 40:
			return _tap(press, InputFrame.SMASH, 0, 0, InputFrame.C_DOWN)  # both his legs: behind him too
		return _tap(press, InputFrame.SPECIAL, 40 * toward, 127) if dice >= 55 and dice < 65 and room >= LEAP_ROOM else -1
	if threat:
		return -1
	if dice >= 35 and dice < 50 and d >= LINE.x and d <= LINE.y:
		return _tap(press, InputFrame.SPECIAL, 127 * toward, 0)
	if (dice < 34 or dice >= 90) and d >= DRAW.x and d <= DRAW.y:
		return _tap(press, InputFrame.SPECIAL, 40 * toward if f.facing != toward else 0, 0)
	return -1


## The special worth holding to its very end now, `done` frames of it gone: 1 the straight dash, 0 the draw cut, -1 neither. For one whose
## shield is broken, one on his way back to the stage, two in one line, and one charge in three that has got far already; never for one close by.
static func _whole(sim: Sim, me: int, t: Fighter, done: int) -> int:
	var f: Fighter = sim.fighters[me]
	var st: Stage = sim.stage
	var way: int = signi(t.x - f.x) if t.x != f.x else f.facing
	var gap: int = (t.x - f.x) * way / SUB
	var room: int = (st.floor_right - f.x if way > 0 else f.x - maxi(st.floor_left, st.blast_left)) / SUB
	var kind: int = 1 if room >= WHOLE_ROOM else 0
	if gap < LINE.x or t.state == S.RESPAWN:
		return -1
	var out: int = maxi(st.floor_left - t.x, t.x - st.floor_right) / SUB
	if out > 0:
		if st.walk_off or (done == 0 and out < 25) or room > WHOLE_FAR or room < LINE.x:
			return -1
		return kind
	if gap > LINE.y:
		return -1
	if t.state in BROKEN:  # the fastest mashing takes 3.7 frames off a frame
		return kind if t.state != S.DIZZY or t.stun >= (WHOLE_AT - done) * 37 else -1
	if done >= WHOLE_FROM and absi(t.y - f.y) <= 16 * SUB and _dice(sim.frame - done, me + 12, _salt(sim)) >= 66:
		return kind
	var lined := 0
	for i in sim.fighters.size():
		var o: Fighter = sim.fighters[i]
		var far: int = (o.x - f.x) * way / SUB
		if i != me and o.state != S.OUT and o.state != S.RESPAWN and not _mate(sim, me, i) and o.ground >= 0 and absi(o.y - f.y) <= 16 * SUB and far >= LINE.x and far <= LINE.y:
			lined += 1
	return 1 if lined > 1 and kind == 1 else -1


## In a special of his. The draw cut: held until the beam or the blade would find the other one, or a blow is on its way to him.
## The straight dash: held as long as the way to him needs, off the stage not at all. The dash any way: at the ledge, long from afar
## or with a foe to carry; over the floor at the one in the air, else straight up.
static func _in_blade(sim: Sim, me: int, t: Fighter, home: int, level: int) -> int:
	var f: Fighter = sim.fighters[me]
	var st: Stage = sim.stage
	var mv: Moves.Move = f._now()
	var off: bool = f.ground < 0 and (f.x < st.floor_left or f.x > st.floor_right)
	var holds: bool = mv.hold_at >= 0 and f.state_frame <= mv.hold_at + 1
	var react: int = (9 - level) * 2
	if mv.any_way:
		if off:
			var side: int = maxi((st.ledge_x(0 if home > 0 else 1) - f.x) * home / SUB, 0) + 12
			if side < Fighter.HALF_W / SUB + 24 and f.y > st.floor_y:
				side = 0  # right beside the stage: straight up, not against it
			var rise: int = maxi((f.y - st.floor_y) / SUB + 30, 1)
			var to: Vector2i = _stick(home * side, -rise)
			var long: bool = side * side + rise * rise > CUTS_TAP * CUTS_TAP or absi(t.x - f.x) + absi(t.y - f.y) < 50 * SUB
			return InputFrame.pack(InputFrame.SPECIAL if holds and long else 0, to.x, to.y) if f.state_frame < mv.ledge_from else InputFrame.pack(0, 127 * home, 0)
		var way: Vector2i = _cuts_way(f, t, st, maxi(CUTS_AT - f.state_frame, 4))
		way = _stick(way.x, way.y) if way != Vector2i.ZERO else Vector2i(0, -127)
		return InputFrame.pack(InputFrame.SPECIAL if holds else 0, way.x, way.y)
	if off:
		return InputFrame.pack(0, 127 * home, 0)
	var toward: int = signi(t.x - f.x) if t.x != f.x else f.facing
	var gap: int = ((t.x - f.x) * toward + (t.vx - f.vx) * toward * DRAW_LEAD) / SUB + react
	if holds:
		var comes: bool = _threat(sim, me, react) >= 0 or _shot_comes(sim, me, react)
		if not comes and toward == f.facing and _whole(sim, me, t, f.state_frame + f.charge) == (0 if mv.shot >= 0 else 1):
			return InputFrame.pack(InputFrame.SPECIAL, 0, 0)
		if mv.shot >= 0:
			if toward != f.facing and f._within(mv.turns):
				return InputFrame.pack(InputFrame.SPECIAL, 127 * toward, 0)
			var beam: int = mv.shot_x + (mv.shot_life + mv.shot_more * f.charge / maxi(mv.hold_max, 1)) * f._moves.get_move(mv.shot).movement[0].z / SUB - REACH_SPARE
			var finds: bool = gap <= _far(mv) or (f.charge >= mv.shot_held and gap <= beam and absi(t.y - f.y) <= 20 * SUB)
			return InputFrame.pack(0 if comes or (finds and not t.intangible()) else InputFrame.SPECIAL, 0, 0)
		var full: bool = f.charge * LINE_MORE >= (gap - LINE_TAP) * mv.hold_max
		return InputFrame.pack(0 if comes or full or toward != f.facing else InputFrame.SPECIAL, 0, 0)
	if f.move >= Moves.NAMES.size() + Moves.SPECIALS.size() and mv.steer.count(0) != mv.steer.size():  # off a head: over it again, inside the floor
		var inside: bool = f.x > st.floor_left + DROP_ROOM * SUB and f.x < st.floor_right - DROP_ROOM * SUB
		return InputFrame.pack(0, clampi((t.x - f.x) * 8 / SUB, -127, 127) if inside else 127 * home, 0)
	return N


## 0 to 99, new every 16 frames. The two mixing lines stop the choices repeating in a fixed order (MVP §9).
## `salt` (_salt) makes each match and each score roll its own.
static func _dice(frame: int, me: int, salt := 0) -> int:
	var h: int = (frame / 16) * 73856093 + me * 19349663 + (salt ^ (salt >> 20)) * 83492791
	h = (h ^ (h >> 13)) & 0xFFFFF
	h = (h * 1274126177) & 0x7FFFFFFF
	return (h ^ (h >> 16)) % 100


## The match seed (the sim never draws from its rng, so its state is the seed), every percent and every stock count,
## folded together: read only, so think() stays a pure function of the sim's state.
static func _salt(sim: Sim) -> int:
	var s: int = sim.rng.state
	for o in sim.fighters:
		s = ((s * 31 + o.percent / 1000) * 7 + o.lives) & 0xFFFFFFF
	return s
