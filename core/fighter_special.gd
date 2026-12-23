extends "res://core/fighter_air.gd"
## Fighter, part 6 (core/fighter.gd lists the parts): the specials (research [07] 1.11). Which one a press starts, the
## move itself on the ground and in the air, and the helpless fall after it. What each does is in his moves file; a
## fighter whose file has no "specials" does nothing here.


const BRANCH_BUTTONS: Array[int] = [InputFrame.ATTACK, InputFrame.SHIELD, InputFrame.GRAB]  # in Moves.Branch order
const LINE_ANGLE := 5500  # the hook's way up without the stick, hundredths of a degree,
const LINE_LOW := 3500    # and how far the stick aims it
const LINE_HIGH := 8000
const ALONG_LOW := 6000   # a climb along the stick (Moves.Move.along) goes from this to straight up; without the stick, up
const SLOWED := 1 << 3    # in air_used, the down special's place: one slow fall in the air, whichever special gives it
const CLIMB_IN := 6       # the last frames of a climb over the edge, which take him in over it


## A waiting Special press by the left stick (or the Special stick): side, up, down, else neutral. False if he has no
## such special, or it is spent until he lands. `only_up`: out of a shield or a jumpsquat. `side_too`: the early dash.
func _special_press(only_up: bool = false, side_too: bool = false) -> bool:
	if not _moves.has_specials or not _waiting(InputFrame.SPECIAL):
		return false
	var aimed: bool = smash_dir > TILT_AIM
	var side: bool = absi(_sx) >= (AIM_STICK if aimed else SPECIAL_SIDE)
	var updown: bool = absi(_sy) >= SPECIAL_UPDOWN
	var slot := 0
	if side and (not updown or absi(_sx) > absi(_sy)):
		slot = 1
	elif updown:
		slot = 2 if _sy < 0 else 3
	if (only_up or side_too) and slot != 2 and not (side_too and slot == 1):
		return false
	var id: int = Moves.NAMES.size() + slot
	var mv: Moves.Move = _moves.get_move(id)
	if ground < 0 and mv != null and mv.air >= 0:
		id = mv.air
		mv = _moves.get_move(id)
	if mv != null and mv.full >= 0 and sleeve > 0:
		id = mv.full
		mv = _moves.get_move(id)
	if mv != null and mv.spent >= 0 and charges == 0:
		id = mv.spent
		mv = _moves.get_move(id)
	_use(InputFrame.SPECIAL)  # used up even when he has none to give: it must not come out as another once the stick moves
	if mv == null or (mv.shot >= 0 and shot != 0) or (ground < 0 and mv.air_once and (air_used >> (id - Moves.NAMES.size())) & 1 != 0):
		return false
	if _sx * facing <= -TURN_STICK:
		facing = -facing  # the turnaround special; a side special goes the stick's way
	if slot == 1:
		_spend_x()
	elif slot != 0:
		_spend_y()
	_start_special(id)
	return true


func _start_special(id: int) -> void:
	if ground < 0 and _moves.get_move(id).air >= 0:
		id = _moves.get_move(id).air
	var slowed: bool = state == State.SPECIAL and delay == 1 and _now().slow_fall > 0
	_enter(State.SPECIAL)
	move = id
	hit_mask = 0
	charge = 0
	aim = 0
	ghost = 0
	line = Line.NONE
	lifts = 0
	if _moves.get_move(id).branch[Moves.Branch.SHIELD] >= 0 or _moves.get_move(id).whirl_to >= 0:
		_use(InputFrame.SHIELD)  # one held from before is no press to stop his run
	fast_fall = 0
	delay = 0
	vy = mini(vy, _t.fall_max)
	if ground < 0:
		if _moves.get_move(id).slow_fall > 0:
			delay = int(slowed or air_used & SLOWED == 0 or _moves.get_move(id).helpless)  # 1: this one slows his fall, or goes on slowing it
			air_used |= SLOWED
		_spend_special()
	_special_path(_moves.get_move(id))


func _spend_special() -> void:
	if _moves.get_move(move).air_once:
		air_used |= 1 << (move - Moves.NAMES.size())


## SPECIAL, on the ground and in the air: the reverse, the hold, the second press, its end, else its path.
func _special(stage: Stage) -> void:
	var mv: Moves.Move = _moves.get_move(move)
	if mv.haul:
		_haul(stage, mv)
		return
	if state_frame <= mv.climb:
		_climb(stage, mv)
		return
	if move < Moves.NAMES.size() + Moves.SPECIALS.size() and state_frame <= REVERSE_LAST and charge == 0 and _left_x() * facing <= -TURN_STICK and x_age <= state_frame:
		facing = -facing
		vx = -vx
		_spend_x()
	if state_frame == mv.turn:
		facing = -facing
	if mv.whirl_to >= 0 and state_frame <= mv.hold_at + 1 and _waiting(InputFrame.SHIELD):  # the shield, the roll or the air dodge: what he gathered is lost
		if ground >= 0:
			_use(InputFrame.SHIELD)
			_enter(State.IDLE)
			_standing()
		else:
			air_used &= ~(1 << (move - Moves.NAMES.size()))  # it has not whirled: he has it still
			_enter(State.AIR)
			_air()
		return
	if mv.hold_at >= 0 and state_frame == mv.hold_at + 1 and mv.hold_place != int(ground >= 0) and InputFrame.held(_input, InputFrame.SPECIAL) and charge < mv.hold_max:
		state_frame = mv.hold_at
		charge += 1
	elif whirling():
		_whirl(mv)
	if mv.next >= 0 and state_frame >= (mv.next_from if hit_mask != 0 else mv.next_from_whiff) and (_use(InputFrame.SPECIAL)
			or (mv.next_attack and _use(InputFrame.ATTACK))):
		_start_special(mv.next)
		return
	if state_frame >= mv.branch_from and state_frame <= mv.branch_to:
		for k in Moves.Branch.END:
			if mv.branch[k] >= 0 and _use(BRANCH_BUTTONS[k]):
				_start_special(mv.branch[k])
				return
	if hit_mask & HIT_PLAYERS != 0:
		var go: int = mv.on_hit if hit_mask & LANDED != 0 else mv.on_block
		if go >= 0:
			_start_special(go)
			return
	if state_frame == mv.shot_at:
		shot = mv.shot
		shot_x = x + facing * mv.shot_x * SUB
		shot_y = y + mv.shot_y * SUB
		shot_dir = facing
		shot_age = 0
		shot_left = mv.shot_life + charge
		shot_mask = 0
		if _moves.get_move(shot).hitboxes.any(func(h: Moves.Hitbox) -> bool: return h.answer):
			sleeve = 0
	if mv.line_at >= 0 and state_frame >= mv.line_at and state_frame <= mv.line_to and _throw_line(stage, mv):
		return
	var end: int = mv.air_len if ground < 0 and mv.air_len > 0 else mv.iasa - _hit_cut(mv)
	if state_frame < end or (ground >= 0 and state_frame < mv.len - _hit_cut(mv) and not _wants_to_act()):
		if mv.ticks:
			_move_tick(mv)
		_special_path(mv)
	elif mv.branch[Moves.Branch.END] >= 0:
		_start_special(mv.branch[Moves.Branch.END])
	elif ground >= 0:
		_enter(State.IDLE)
		_standing()
	elif mv.helpless:
		_fall_helpless(mv)
	else:
		_enter(State.AIR)
		_air()


## The whirl's clock: a charge goes as it starts, a press lifts him and makes it last longer, and once its frames are over
## (more the longer he held) it goes to the move's frames after it, the last blow first.
func _whirl(mv: Moves.Move) -> void:
	if state_frame == mv.hold_at + 1:
		charges = maxi(charges - 1, 0)
	if lifts < mv.whirl_lift[2] and _use(InputFrame.SPECIAL):
		lifts += 1
		ground = -1
		vy = -mv.whirl_lift[0]
	if state_frame - mv.hold_at > _by_charge(mv, mv.whirl_len) + lifts * mv.whirl_lift[1]:
		state_frame = mv.whirl_to + 1


func _by_charge(mv: Moves.Move, ends: PackedInt32Array) -> int:
	return ends[0] + (ends[1] - ends[0]) * mini(charge, mv.whirl_full) / mv.whirl_full


## The whirl's way: on and on ahead, turned by the stick; in the air slower and sinking. Off the ground it is spent until he lands.
func _whirl_path(mv: Moves.Move) -> void:
	if absi(_left_x()) >= TURN_STICK:
		facing = signi(_left_x())
	var speed: int = _by_charge(mv, mv.whirl_speed) * (mv.whirl_air if ground < 0 else 100) / 100
	vx = _approach(vx, facing * speed, maxi(speed / 6, 1))
	if ground < 0:
		_spend_special()
		boost = 0
		vy = mini(vy + _t.gravity, mv.whirl_fall)
		_set_vy = true


func _fall_helpless(mv: Moves.Move) -> void:
	land_lag = mv.landing_lag
	helpless_drift = mv.helpless_drift
	_enter(State.HELPLESS)
	_helpless()


## The hook on its way out: straight along hook_angle, its full reach on line_to. In the air it bites a ledge, the
## stage's side or, on a floor without ledges, the floor's end. True once it has.
func _throw_line(stage: Stage, mv: Moves.Move) -> bool:
	if state_frame == mv.line_at:
		hook_angle = LINE_ANGLE
		if _left_x() != 0 or _left_y() < 0:
			hook_angle = clampi(Fixed.iatan2(maxi(-_left_y(), 0), maxi(_left_x() * facing, 0)), LINE_LOW, LINE_HIGH)
	var out: int = mv.line_reach * SUB * (state_frame - mv.line_at + 1) / (mv.line_to - mv.line_at + 1)
	hook_x = x + facing * (mv.line_x * SUB + out * Fixed.icos(hook_angle) / 10000)
	hook_y = y + mv.line_y * SUB - out * Fixed.isin(hook_angle) / 10000
	if ground >= 0:
		return false
	var side: int = 0 if facing == 1 else 1
	var lx: int = stage.ledge_x(side)
	if (lx - x) * facing < HALF_W:
		return false  # he is not outside the end he faces
	var near: int = mv.line_near * SUB
	var over: int = hook_y - stage.floor_y
	var bit: int = Line.NONE
	if absi(hook_x - lx) <= near and absi(over) <= near:
		bit = Line.EDGE if stage.walk_off else Line.LEDGE
		hook_y = stage.floor_y
	elif absi(hook_x - lx) <= near and over > 0 and hook_y <= stage.floor_bottom:
		bit = Line.WALL
		if stage.walk_off:  # no ledge to kick up to: the climb there always ends on top
			bit = Line.EDGE
			hook_y = stage.floor_y
	if bit == Line.NONE:
		return false
	hook_x = lx
	_use(InputFrame.JUMP)  # only a press made on the line lets go of it
	var full: int = mv.line_reach * SUB
	var gap: int = Fixed.isqrt((hook_x - x) * (hook_x - x) + (hook_y - y - mv.line_y * SUB) * (hook_y - y - mv.line_y * SUB))
	_start_special(mv.line_haul)
	line = bit
	charge = clampi((gap * 3 + full - 1) / full, 1, 3)  # how many pulls it takes: one for each third
	vx = 0
	vy = 0
	return true


## Up the line in even steps to the hang under what it bit; then the ledge, the kick off the wall, or over the edge.
func _haul(stage: Stage, mv: Moves.Move) -> void:
	var side: int = 0 if facing == 1 else 1
	var last: int = HAUL_HANG + HAUL_FRAMES * charge
	vx = 0
	vy = 0
	if state_frame > HAUL_HANG and _use(InputFrame.JUMP):
		vy = -_t.short_hop / 2
		_fall_helpless(mv)
		return
	if line == Line.LEDGE and state_frame > last - HAUL_FRAMES and _use(InputFrame.ATTACK):
		_start_special(mv.haul_over)
		return
	var tx: int = stage.ledge_x(side) - facing * HANG_X
	var ty: int = hook_y + HANG_Y
	if state_frame > HAUL_HANG:
		var left: int = last - state_frame + 1
		x += (tx - x) / left
		y += (ty - y) / left
	if state_frame < last:
		return
	if line == Line.WALL:
		_start_special(mv.haul_wall)
	elif line == Line.EDGE:
		_start_special(mv.haul_edge)
	else:
		if ledge_grabs < LEDGE_GRABS_MAX:  # whatever the wait after letting go: he would drop to his death from the ledge he climbed to
			_try_grab(stage)
		if state != State.LEDGE_HANG:
			_fall_helpless(mv)


## Over the edge: up outside it, then in, to standing inside it on frame `climb`. Never through the corner: a blow
## there would find him in the stage, which lifts him on top.
func _climb(stage: Stage, mv: Moves.Move) -> void:
	var up: bool = state_frame <= mv.climb - CLIMB_IN
	var left: int = mv.climb - (CLIMB_IN if up else 0) - state_frame + 1
	x += (stage.ledge_x(0 if facing == 1 else 1) + facing * (-HANG_X if up else LINE_INSIDE) - x) / left
	y += (stage.floor_y - y) / left
	vx = 0
	vy = 0
	if state_frame == mv.climb:
		_land(stage, 0)


## The end of a floor that has no ledges, where _try_grab would find one on any other stage: he climbs over it.
func _bite_edge(stage: Stage, mv: Moves.Move) -> void:
	for i in 2:
		var side: int = stage.ledge_side(i)
		if _in_reach(stage, i, mv.ledge_up):
			facing = side
			vx = 0
			vy = 0
			_start_special(mv.edge)
			return


## The Stepping Stone (Sim._stone set hook_x, hook_y and charge): still while they look at each other, then up to the
## other one's shoulder, then the boot's lift, `charge` px.
func _step_up(mv: Moves.Move) -> void:
	_set_vy = true
	boost = 0
	vx = 0
	vy = 0
	if state_frame >= mv.carry.x and state_frame <= mv.carry.y:
		var left: int = mv.carry.y - state_frame + 1
		vx = (hook_x - x) / left
		vy = mini((hook_y - y) / left, 0)
	elif state_frame > mv.carry.y:
		vy = -charge * SUB / (mv.stone_to - mv.carry.y)


## The speed its movement entry gives him: a "vy" sets his rise or fall outright, and one that rises lifts him off the
## ground. Between entries he brakes, or drifts as far as the move allows, and falls.
func _special_path(mv: Moves.Move) -> void:
	if state_frame <= mv.stone_to:
		_step_up(mv)
		return
	if whirling():
		_whirl_path(mv)
		return
	if delay == 1 and ground < 0 and vy > mv.slow_fall and (mv.carry == Moves.NONE or state_frame <= mv.carry.y):  # one who holds a foe: only as long
		vy = mv.slow_fall
	for k in mv.movement.size():
		var m: Vector3i = mv.movement[k]
		if state_frame < m.x or state_frame > m.y or (mv.move_aim[k] >= 0 and mv.move_aim[k] != aim)\
				or (mv.move_in[k] >= 0 and mv.move_in[k] != int(ground < 0)):
			continue
		if mv.along[k] > 0:
			if state_frame == m.x:
				hook_angle = 9000
				if _left_x() * facing > 0:
					hook_angle = maxi(Fixed.iatan2(maxi(-_left_y(), 0), _left_x() * facing), ALONG_LOW)
			if ground >= 0:
				ground = -1
				_spend_special()
			vx = facing * mv.along[k] * Fixed.icos(hook_angle) / 10000
			vy = -mv.along[k] * Fixed.isin(hook_angle) / 10000
			boost = 0
			_set_vy = true
			return
		vx = facing * (m.z + mv.fuller[k].x * charge / maxi(mv.hold_max, 1)) + _left_x() * mv.steer[k] / 127
		if mv.rise[k].y == 0:
			return
		if ground >= 0 and mv.rise[k].x < 0:
			ground = -1
			_spend_special()
			if mv.slow_fall > 0:  # it has lifted him itself
				delay = 1
				air_used |= SLOWED
		if ground < 0:
			vy = mv.rise[k].x + mv.fuller[k].y * charge / maxi(mv.hold_max, 1)
			boost = 0
			_set_vy = true
		return
	if ground >= 0:
		vx = _approach(vx, 0, _t.traction)
	elif mv.drift > 0:
		var x: int = _left_x()
		_drive(x * _t.air_speed / 127 * mv.drift / 100, (_t.air_accel_base + _t.air_accel_add * absi(x) / 127) * mv.drift / 100,
			_t.air_friction if kb_speed == 0 else 0)
	elif kb_speed == 0:
		vx = _approach(vx, 0, _t.air_friction)


## HELPLESS: only drift and the fast fall, until he lands, takes a ledge or is hit.
func _helpless() -> void:
	if _fast_fall_starts():
		fast_fall = 1
	_drift(helpless_drift)


## "Any action" at iasa. The real one is in core/fighter_attack.gd.
func _wants_to_act() -> bool:
	return false
