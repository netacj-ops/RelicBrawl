class_name Bot
extends RefCounted
## The CPU (MVP §9): reads the sim and returns one packed input. A pure function of the sim's state: it keeps
## no memory, never writes to the sim and never uses its rng. A sparring partner, not an opponent to beat.

enum Mode { OFF, STAND, SHIELD, FIGHT }

const S := Fighter.State
const SUB := Fighter.SUB
const N := InputFrame.NEUTRAL
const CENTRE_X := 240  # px; no respawn point is on it, so the way home always has a side
const RUN_FROM := 120  # px: farther runs, nearer walks (MVP §9 rule 17)
const AERIAL_ROOM := 64  # px: a short-hop aerial carries the CPU about 60 px, so nearer an edge it flies off (rules 13, 16)
const ACT_STATES: Array[int] = [S.IDLE, S.WALK, S.CROUCH, S.TURN, S.TEETER, S.RUN]  # rule 10: may shield
const DROP_STATES: Array[int] = [S.IDLE, S.WALK, S.CROUCH, S.TEETER]  # rule 15: may drop through
const GETUP_NEAR := 48  # px: a target this near gets the getup attack or a roll away (rule 8a)
const GETUP_ROOM := 72  # px: a roll needs this much stage on its side, or it goes the other way
const KEEP_STATES: Array[int] = [S.SHIELD, S.SHIELD_STUN, S.JUMPSQUAT, S.GRAB_HOLD]  # a sit-out would drop what is held
const DODGE_ABOVE := 8  # px: out of jumps and falling past this far over the ledge, it air dodges at it


## level 1-9 (the fighter select's CPU level): below 9 he sits out some 8-frame windows, (9 - level) in every 9, but
## always recovers. 9, the online CPU's, is the full bot.
static func think(sim: Sim, me: int, mode: int, level := 9) -> int:
	var f: Fighter = sim.fighters[me]
	var t: int = _target(sim, me)
	if mode == Mode.OFF or f.state == S.OUT or t < 0:
		return N
	if f.state == S.HELD:  # mash to get out (research [04] 1.5: a high-level CPU presses every 2 to 3 frames); the
		# practice dummies stay neutral (MVP §9, attack audit #28)
		return InputFrame.pack(InputFrame.ATTACK if sim.frame % 2 == 0 and mode == Mode.FIGHT else 0, 0, 0)
	if f.hitlag > 0 or ((f.state == S.HITSTUN or f.state == S.TUMBLE) and f.stun > 0) or f.state == S.DIZZY:
		return N
	var press: bool = sim.frame % 2 == 0  # every press is a tap, so the hold buffer never keeps one alive
	var fresh: bool = sim.frame % 8 < 4
	var st: Stage = sim.stage
	var home: int = signi(CENTRE_X * SUB - f.x)
	if f.state == S.RESPAWN:
		return InputFrame.pack(0, 127 * home, 0)
	if f.state == S.LEDGE_HANG:
		return InputFrame.pack(0, 127 * st.ledge_side(f.ledge), 0) if fresh else N
	var air: bool = f.ground < 0
	if air and (f.x < st.floor_left or f.x > st.floor_right or f.y > st.floor_y):
		var jump: bool = press and f.vy > 0 and f.jumps_left > 0
		if (press and f.vy > 0 and f.jumps_left == 0 and f.dodged == 0 and f.state == S.AIR and f.y > st.floor_y - DODGE_ABOVE * SUB
				and (f.x < st.floor_left or f.x > st.floor_right)):  # the last way home: an air dodge at the ledge
			var ex: int = (st.floor_left if f.x < st.floor_left else st.floor_right) - f.x
			var ey: int = st.floor_y - f.y
			var m: int = maxi(absi(ex), absi(ey))
			return InputFrame.pack(InputFrame.SHIELD, ex * 127 / m, ey * 127 / m)
		return InputFrame.pack(InputFrame.JUMP if jump else 0, 127 * home, 0)
	if f.state == S.TUMBLE:  # its stun is over (rule 2)
		if f.jumps_left > 0:
			return _tap(press, InputFrame.JUMP, 0, 0)
		return InputFrame.pack(0, 127 * home, 0)
	if mode == Mode.FIGHT and level < 9 and not (f.state in KEEP_STATES) and (sim.frame / 8 + me * 4) % 9 >= level:
		return N  # a slow CPU: this window he does nothing
	if mode == Mode.STAND:
		return N
	if mode == Mode.SHIELD:
		return N if air else InputFrame.pack(InputFrame.SHIELD, 0, 0)
	return _fight(sim, me, sim.fighters[t], _dice(sim.frame, me, _salt(sim)), press, fresh)


## Rules 8a to 17 of MVP §9, first that fits.
static func _fight(sim: Sim, me: int, t: Fighter, dice: int, press: bool, fresh: bool) -> int:
	var f: Fighter = sim.fighters[me]
	var st: Stage = sim.stage
	if f.state == S.KNOCKDOWN or f.state == S.DOWN_DAMAGE:
		return _get_up(st, f, t, dice, press)
	var dx: int = (t.x - f.x) / SUB
	var dy: int = (t.y - f.y) / SUB
	var toward: int = signi(dx) if dx != 0 else f.facing
	var c_toward: int = InputFrame.C_RIGHT if toward > 0 else InputFrame.C_LEFT
	var ground: bool = f.ground >= 0
	var room: int = (st.floor_right - f.x if toward > 0 else f.x - st.floor_left) / SUB  # to the edge it would drift to
	if ground and t.state == S.DIZZY and absi(dx) <= 40 and absi(dy) <= 30:
		return _tap(press, InputFrame.SMASH, 0, 0, c_toward)  # a broken shield is punished
	var safe: bool = t.state == S.RESPAWN or t.invincible()  # nothing can hurt him: no attack is started at him
	var near: int = _threat(sim, me)  # any opponent's attack, not only the target's
	var threat: bool = near >= 0
	var a: Fighter = sim.fighters[near] if threat else t
	if f.state in ACT_STATES and threat and dice < 35:
		return InputFrame.pack(InputFrame.SHIELD, 0, 0)
	if f.state == S.SHIELD and threat and dice < 6 and f.state_frame >= Fighter.SHIELD_MIN and _hit_in(a) in [1, 2, 3]:
		return N  # sometimes a parry: let go just before his hitbox comes, so it lands in the drop's first frames
	if f.state == S.SHIELD and threat and (a.hit_mask >> me) & 1 == 0 and not a.charging():  # not through a charge (#27)
		return InputFrame.pack(InputFrame.SHIELD, 0, 0)  # kept up until his move has come: let go at once, it is hit in the drop
	if f.state == S.GRAB_HOLD:
		return _hold(f, t, dice, press)
	if ground and f.state in ACT_STATES and t.shielding() and f.facing == toward and absi(dx) <= 22 and absi(dy) <= 20 and dice < 60:
		return _tap(press, InputFrame.GRAB, 0, 0)  # the answer to a shield: grab it
	if ground and t.shielding() and absi(dx) <= 34 and absi(dy) <= 20 and dice < 85:  # rule 12 stopped at 34 px, out of
		if absi(dx) <= 22 and f.facing == toward:  # grab reach, and jabbed the shield on (attack audit #58): stop jabbing,
			return _tap(press, InputFrame.GRAB, 0, 0)  # walk in and grab (a Grab press waits for the jab's iasa)
		return InputFrame.pack(0, toward * 64, 0)
	if not safe and ground and dy < -30 and absi(dx) < 30:
		if dice < 50:
			if t.percent >= 90000:
				return _tap(press, InputFrame.SMASH, 0, 0, InputFrame.C_UP)
			return _tap(press, InputFrame.ATTACK, 0, -80)
		if f.state == S.JUMPSQUAT:
			return InputFrame.pack(InputFrame.JUMP, 0, 0)  # held through the squat: a full hop reaches the top platform
		return _tap(press, InputFrame.JUMP, 0, 0)
	if not safe and ground and absi(dx) <= 34 and absi(dy) <= 30:
		if f.state == S.SHIELD or f.state == S.SHIELD_STUN:  # an Attack here is a grab: only in reach, else drop the shield
			return _tap(press, InputFrame.GRAB, 0, 0) if absi(dx) <= 22 and f.facing == toward else N
		if dice >= 85:
			return N  # the pause a new player needs to get a move in
		var lying: bool = t.state == S.KNOCKDOWN or t.state == S.DOWN_DAMAGE
		if dx * f.facing < 0 or (dice >= 35 and dice < 55 and not lying):
			return _tap(press, InputFrame.ATTACK, 60 * toward, 0)
		if lying:  # jabs, the side tilt and the side smash pass over him (MVP §12.1)
			if dice >= 65 and t.percent >= 80000:
				return _tap(press, InputFrame.SMASH, 0, 0, InputFrame.C_DOWN)
			return _tap(press, InputFrame.ATTACK, 0, 80)
		if dice >= 55 and dice < 65:
			return _tap(press, InputFrame.ATTACK, 0, 80)
		if dice >= 65 and t.percent >= 80000:
			return _tap(press, InputFrame.SMASH, 0, 0, c_toward)
		return _tap(press, InputFrame.ATTACK, 0, 0)
	if not ground:
		var ahead: int = (st.floor_right - f.x if f.vx > 0 else f.x - st.floor_left) / SUB  # to the edge it is moving to
		if not safe and absi(dx) <= 34 and absi(dy) <= 34 and room >= AERIAL_ROOM and (f.vx == 0 or ahead >= AERIAL_ROOM):
			return _tap(press, InputFrame.ATTACK, 127 * signi(dx), 0)
		if (t.x < st.floor_left or t.x > st.floor_right) and room < AERIAL_ROOM:
			return InputFrame.pack(0, 127 * signi(CENTRE_X * SUB - f.x), 0)  # never chases off stage, in the air either
	var near_left: bool = t.x < st.floor_left and f.x - st.floor_left <= 16 * SUB
	var near_right: bool = t.x > st.floor_right and st.floor_right - f.x <= 16 * SUB
	if ground and (near_left or near_right):
		return N  # never chases off stage
	if f.ground > 0 and f.state in DROP_STATES and dy > 30:
		return InputFrame.pack(0, 0, 127) if fresh else N
	if (not safe and ground and f.state != S.JUMPSQUAT and absi(dx) >= 40 and absi(dx) <= 80 and absi(dy) <= 30 and dice >= 75
			and room >= AERIAL_ROOM):
		return _tap(press, InputFrame.JUMP | InputFrame.ATTACK, 127 * toward, 0)
	if safe and absi(dx) <= 60:
		return N  # it waits for him, just out of his reach
	if absi(dx) > RUN_FROM:
		# A dash needs the stick from neutral past 108 within 2 frames, so outside a run it pushes fresh.
		var hold: bool = f.state == S.DASH or f.state == S.RUN
		return InputFrame.pack(0, 127 * signi(dx), 0) if hold or fresh else N
	return InputFrame.pack(0, 80 * signi(dx), 0)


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
static func _target(sim: Sim, me: int) -> int:
	var best := -1
	var best_d := 0
	for i in sim.fighters.size():
		var o: Fighter = sim.fighters[i]
		if i == me or o.state == S.OUT:
			continue
		var d: int = absi(o.x - sim.fighters[me].x) + absi(o.y - sim.fighters[me].y) + (1 << 40 if o.state == S.RESPAWN else 0)  # on the platform: the last choice
		if best < 0 or d < best_d:
			best = i
			best_d = d
	return best


## The nearest other fighter whose attack is out within 60 px sideways and 40 px up or down, or -1.
static func _threat(sim: Sim, me: int) -> int:
	var f: Fighter = sim.fighters[me]
	var best := -1
	var best_d := 0
	for i in sim.fighters.size():
		var o: Fighter = sim.fighters[i]
		var d: int = absi((o.x - f.x) / SUB)
		if i != me and o.attacking() and d < 60 and absi((o.y - f.y) / SUB) < 40 and (best < 0 or d < best_d):
			best = i
			best_d = d
	return best


## Holding him: a pummel or two while the hold lasts, then a throw: back at high % (the Gladiator's kill throw), else
## up (the Ronin's combo throw).
static func _hold(f: Fighter, t: Fighter, dice: int, press: bool) -> int:
	if dice < 40 and t.hold > 60000:
		return _tap(press, InputFrame.ATTACK, 0, 0)
	if t.percent >= 100000:
		return InputFrame.pack(0, -127 * f.facing, 0)
	return InputFrame.pack(0, 0, -127)


## Frames until fighter t's move puts out its first hitbox (0 or less once it has, 99 with no move).
static func _hit_in(t: Fighter) -> int:
	var mv: Moves.Move = t._moves.get_move(t.move) if t.attacking() else null
	if mv == null or mv.hitboxes.is_empty():
		return 99
	var first: int = mv.hitboxes[0].first
	for h in mv.hitboxes:
		first = mini(first, h.first)
	return first - t.state_frame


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
