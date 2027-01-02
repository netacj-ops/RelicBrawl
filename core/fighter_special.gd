extends "res://core/fighter_air.gd"
## Fighter, part 6 (core/fighter.gd lists the parts): the specials (research [07] 1.11). Which one a press starts, the
## move itself on the ground and in the air, and the helpless fall after it. What each does is in his moves file; a
## fighter whose file has no "specials" does nothing here.


const BRANCH_BUTTONS: Array[int] = [InputFrame.ATTACK, InputFrame.SHIELD, InputFrame.GRAB]  # in Moves.Branch order
const ALONG_LOW := 6000   # a climb along the stick (Moves.Move.along) goes from this to straight up; without the stick, up
const SLOWED := 1 << 3    # in air_used, the down special's place: one slow fall in the air, whichever special gives it
const CHAIN_HAND := 40 * SUB  # over his feet: from here a thrown chain (Moves.Move.chain) flies
const CHAIN_SLACK := 20 * SUB  # it snags this much past its length: his hand is as far ahead, and a near miss takes too
const CHAIN_UNDER := 30 * SUB  # and he may be this far in under the stage: he drifts there with the stick held home, and is drawn out and up
const CHAIN_NEAR := 84         # px: from farther than this the climb takes a frame longer for every 8
const OFF_FLOOR := 800   # a way along the stick begun on a floor (Moves.Move.any_way) rises this much at least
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
	if mv != null and (not mv.horns.is_empty() or mv.calls > 0):
		id = Horns.press(self, id)
		mv = _moves.get_move(id)
	if mv != null and id == _moves.falcon:
		id = Falcon.press(self)
		mv = _moves.get_move(id)
	if mv != null and not mv.rungs.is_empty():
		id = mv.rungs[CHARGES - charges]
		mv = _moves.get_move(id)
	if mv != null and mv.full >= 0 and sleeve > 0:
		id = mv.full
		mv = _moves.get_move(id)
	if mv != null and mv.spent >= 0 and charges == 0:
		id = mv.spent
		mv = _moves.get_move(id)
	if mv != null and mv.sun >= 0 and sleeve_blow != 0:
		if powered():
			mv = null  # there is nothing to gather while it is on
		elif sleeve_blow >= SUN_FULL:
			id = mv.sun
			mv = _moves.get_move(id)
	_use(InputFrame.SPECIAL)  # used up even when he has none to give: it must not come out as another once the stick moves
	if mv == null or (mv.shot >= 0 and _shot_out()) or (mv.cooldown > 0 and sleeve > 0) or (mv.rest > 0 and resting > 0 and not (mv.rest_home and _off_stage)) or (ground < 0 and mv.air_once and (air_used >> (id - Moves.NAMES.size())) & 1 != 0):
		return false
	if _sx * facing <= -TURN_STICK:
		facing = -facing  # the turnaround special; a side special goes the stick's way
	if slot == 1:
		_spend_x()
	elif slot != 0:
		_spend_y()
	_start_special(id)
	return true


## His thrown weapon is out or not back yet. One that stands where it rose is out only as long as it can strike.
func _shot_out() -> bool:
	if shot == 0:
		return false
	var mv: Moves.Move = _moves.get_move(shot)
	return not mv.stands or mv.hitboxes.any(func(h: Moves.Hitbox) -> bool: return shot_age <= h.last)


func _start_special(id: int) -> void:
	if ground < 0 and _moves.get_move(id).air >= 0:
		id = _moves.get_move(id).air
	var herd: int = Horns.led(self)
	var slowed: bool = state == State.SPECIAL and delay == 1 and _now().slow_fall > 0
	_enter(State.SPECIAL)
	if _moves.get_move(id).fresh and (air_used >> (id - Moves.NAMES.size())) & 1 == 0:
		air_used = air_used & ~(1 << (move - Moves.NAMES.size())) | 1 << (id - Moves.NAMES.size())
	move = id
	hit_mask = 0
	charge = herd if _moves.get_move(id).led else 0
	aim = 0
	if _moves.get_move(id).again and ground < 0:
		aim = Moves.Aim.DOWN if (air_used >> (id - Moves.NAMES.size())) & 1 != 0 else Moves.Aim.STRAIGHT
		air_used |= 1 << (id - Moves.NAMES.size())
	ghost = 0
	lifts = 0
	if _moves.get_move(id).branch[Moves.Branch.SHIELD] >= 0 or _moves.get_move(id).whirl_to >= 0 or _moves.get_move(id).hold_shield:
		_use(InputFrame.SHIELD)  # one held from before is no press to stop his run
	if _moves.get_move(id).cooldown > 0:
		sleeve = _moves.get_move(id).iasa + _moves.get_move(id).cooldown
	if _moves.get_move(id).rest > 0:
		resting = _moves.get_move(id).iasa + _moves.get_move(id).rest
	if id == _moves.sun:
		sleeve_blow = -SUN_POWER
	if _moves.get_move(id).wall != Moves.NONE:
		caught = _moves.get_move(id).wall_least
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
	if charge > 0 and mv.wait >= 0 and state_frame == mv.wait + 1:
		state_frame = mv.wait
		charge -= 1
	if state_frame <= mv.climb:
		_climb(stage, mv)
		return
	if mv.chain_go >= 0 and state_frame <= REVERSE_LAST and _left_x() * facing <= -TURN_STICK:  # thrown to the side the stick is held, from before too; his flight goes on
		facing = -facing
	if state_frame <= REVERSE_LAST and _from_a_press() and charge == 0 and _left_x() * facing <= -TURN_STICK and x_age <= state_frame:
		facing = -facing
		vx = -vx
		_spend_x()
	if mv.turns != Moves.NONE:
		_turn_held(mv)
	if state_frame == mv.turn:
		facing = -facing
	if (mv.whirl_to >= 0 or mv.hold_shield) and state_frame <= mv.hold_at + 1 and _waiting(InputFrame.SHIELD):  # the shield, the roll or the air dodge: what he gathered is lost
		if ground >= 0:
			_use(InputFrame.SHIELD)
			_enter(State.IDLE)
			_standing()
		else:
			air_used &= ~(1 << (move - Moves.NAMES.size()))  # it has not whirled: he has it still
			_enter(State.AIR)
			_air()
		return
	if mv.hold_at >= 0 and state_frame == mv.hold_at + 1 and mv.hold_place != int(ground >= 0) and InputFrame.held(_input, InputFrame.SPECIAL) and (charge < mv.hold_max or mv.hold_keep) and (mv.sun < 0 or sleeve_blow < SUN_FULL):
		state_frame = mv.hold_at
		charge = mini(charge + 1, mv.hold_max)
		if mv.sun >= 0:
			sleeve_blow += 1
	elif whirling():
		_whirl(mv)
	elif mv.hold_go >= 0 and state_frame == mv.hold_at + 1 and charge >= mv.hold_max and (mv.horns.is_empty() or Horns.out(self) > 0):
		_start_special(mv.hold_go)
		return
	if mv.next_waits and state_frame < mv.next_from and _waiting(InputFrame.SPECIAL):
		buffer &= ~(NO_PRESS << _slot_shift(InputFrame.SPECIAL))  # as if pressed now
	if mv.next >= 0 and state_frame >= (mv.next_from if hit_mask != 0 else mv.next_from_whiff) and (_use(InputFrame.SPECIAL)
			or (mv.next_attack and _use(InputFrame.ATTACK))):
		_start_special(mv.next if mv.next_ways.is_empty() else mv.next_ways[_way_held()])
		return
	if state_frame >= mv.branch_from and state_frame <= mv.branch_to:
		for k in Moves.Branch.END:
			if mv.branch[k] >= 0 and _use(BRANCH_BUTTONS[k]):
				_start_special(mv.branch[k])
				return
		if mv.leap >= 0 and (_use(InputFrame.JUMP) or _stick_jump()):
			_start_special(mv.leap)
			return
	if hit_mask & HIT_PLAYERS != 0 and (mv.drop == Moves.NONE or aim != Moves.Aim.DOWN or hit_mask & LANDED == 0):  # the ball that strikes as it comes down bounces on
		var go: int = mv.on_hit if hit_mask & LANDED != 0 else mv.on_block
		if go >= 0:
			_start_special(go)
			return
	if mv.chain_go >= 0 and _within(mv.chain) and pet_home() and _chain_bites(stage, mv):
		return
	if mv.drop != Moves.NONE:
		_roll_on(stage, mv)
	if state_frame == mv.shot_at and charge >= mv.shot_held and not (mv.led and shot != 0 and shot_left > 0):  # no herd while his spear is still out
		shot = mv.shot_long if mv.shot_long >= 0 and charge >= mv.shot_long_at else (mv.shot_air if ground < 0 and mv.shot_air >= 0 else mv.shot)
		shot_x = x + facing * mv.shot_x * SUB
		shot_y = y + mv.shot_y * SUB
		shot_dir = facing
		shot_age = 0
		shot_left = mv.shot_life + (charge if mv.shot_more < 0 else mv.shot_more * charge / maxi(mv.hold_max, 1))
		shot_mask = hit_mask & HIT_PLAYERS if mv.shot_spares else 0
		var thrown: Moves.Move = _moves.get_move(shot)
		if shot == mv.shot_long:
			shot_left = thrown.len
		if thrown.pet:  # as long in the air as uncharged, only faster
			shot_left = mv.shot_life
			hook_y = mini(charge, PET_FULL)
		if thrown.skewer >= 0:
			hook_angle = charge * PET_FULL / maxi(mv.hold_max, 1)
		if thrown.stands:
			shot_age = -1  # the Sim makes it 0 on this step
			shot_left += 1
			hook_x = 0  # balls thrown, and the frames they burst on (Sim._throw_balls)
			hook_y = 0
		if thrown.burst >= 0:  # its speed goes in hook_x and hook_y, which only the monkey and the Stepping Stone use besides
			var to: Vector2i = _throw_way(thrown.throws)
			hook_x = facing * to.x
			hook_y = to.y
			shot_dir = signi(hook_x) if hook_x != 0 else facing
		if _moves.get_move(shot).hitboxes.any(func(h: Moves.Hitbox) -> bool: return h.answer):
			sleeve = 0
	if mv.air_wait and ground < 0 and state_frame >= mv.len:
		if _special_press(true):
			return
		state_frame = mv.len - 1
	var end: int = mv.air_len if ground < 0 and mv.air_len > 0 else mv.iasa - _hit_cut(mv)
	if state_frame < end or (ground >= 0 and state_frame < mv.len - _hit_cut(mv) and not _wants_to_act()):
		if mv.ticks:
			_move_tick(mv)
		_special_path(mv)
		if mv.drop != Moves.NONE:
			_come_down(stage, mv)
	elif mv.branch[Moves.Branch.END] >= 0 and (ground >= 0 or mv.air_len == 0):
		_start_special(mv.branch[Moves.Branch.END])
	elif ground >= 0:
		_enter(State.IDLE)
		_standing()
	elif mv.helpless and not (mv.hit_frees and hit_mask & LANDED != 0):
		_fall_helpless(mv)
	else:
		_enter(State.AIR)
		_air()


## One of the four specials, or what it is in the air: not a move that another one goes on to.
func _from_a_press() -> bool:
	var basic: Array = range(Moves.NAMES.size(), Moves.NAMES.size() + Moves.SPECIALS.size())
	return move in basic or basic.any(func(id: int) -> bool: return _moves.get_move(id) != null and _moves.get_move(id).air == move)


## He turns to the stick at once, his flight goes on; the next turn waits for this one. A light push counts from its second
## frame: a pad's snap-back past the centre lasts one.
func _turn_held(mv: Moves.Move) -> void:
	lifts = maxi(lifts - 1, 0)
	var back: int = -_left_x() * facing
	if lifts == 0 and _within(mv.turns) and (back >= DODGE_STICK or (back >= TURN_STICK and x_age >= 2)):
		facing = -facing
		lifts = TURN_HELD


## The rolling ball in the air: over a floor it stays a ball until it lands, past every floor it ends in its own time.
func _roll_on(stage: Stage, mv: Moves.Move) -> void:
	aim = Moves.Aim.STRAIGHT
	if ground >= 0:
		return
	var under: int = stage.landing(x, y, stage.blast_bottom)
	if under < 0:
		return
	if state_frame == mv.drop.y + 1:
		state_frame = mv.drop.x
	if state_frame >= mv.drop_first and state_frame <= mv.drop.y and vy >= mv.drop_fall / 2 and stage.surface_y(under) - y <= mv.drop_near * SUB:
		aim = Moves.Aim.DOWN


## Over a floor the ball drops faster and faster, at its own pull.
func _come_down(stage: Stage, mv: Moves.Move) -> void:
	if ground < 0 and state_frame >= mv.drop_first and state_frame <= mv.drop.y and stage.landing(x, y, stage.blast_bottom) >= 0:
		vy = mini((state_frame - mv.drop_first + 1) * mv.drop_pull, mv.drop_fall)
		_set_vy = true


## It landed as a ball on frame `was` of the roll `by`: held on the floor for a moment, then up. He is free again at the top, so
## the roll stays spent until he truly lands.
func _bounce_off(was: int, by: int) -> void:
	var mv: Moves.Move = _now()
	charge = was % mv.bounce_turn
	air_used |= 1 << (by - Moves.NAMES.size())
	ground = -1
	vy = -mv.bounce
	hitlag = mv.bounce_hold


## The whirl's clock: a charge goes as it starts, a press lifts him and makes it last longer, and once its frames are over
## (more the longer he held) it goes to the move's frames after it, the last blow first.
func _whirl(mv: Moves.Move) -> void:
	if state_frame == mv.hold_at + 1 and mv.spent >= 0:
		charges = maxi(charges - 1, 0)
	if lifts < mv.whirl_lift[2] and _use(InputFrame.SPECIAL):
		lifts += 1
		ground = -1
		vy = -mv.whirl_lift[0]
	if state_frame - mv.hold_at > _by_charge(mv, mv.whirl_len) + lifts * mv.whirl_lift[1]:
		state_frame = mv.whirl_to + 1


## Which way the press is aimed (_sx, _sy: the stick, or the Special stick), straight ahead if it is not.
func _way_held() -> int:
	var ahead: int = _sx * facing
	var down: int = _sy
	if maxi(absi(ahead), absi(down)) < TURN_STICK:
		return Moves.Way.AHEAD
	if absi(down) > absi(ahead):
		return Moves.Way.UP if down < 0 else Moves.Way.DOWN
	return Moves.Way.AHEAD if ahead > 0 else Moves.Way.BACK


## A bomb's speeds by the stick as he lets go: the file's four ways as they are, and between two of them a mix by how far the
## stick leans to each (the owner, 23 Dec 2026: "where I can throw it angled"). At rest as down, which he held to begin it.
func _throw_way(ways: Array[Vector2i]) -> Vector2i:
	var ahead: int = _left_x() * facing
	var down: int = _left_y()
	if maxi(absi(ahead), absi(down)) < TURN_STICK:
		return ways[Moves.Way.DOWN]
	var side: Vector2i = ways[Moves.Way.AHEAD if ahead > 0 else Moves.Way.BACK]
	var tall: Vector2i = ways[Moves.Way.UP if down < 0 else Moves.Way.DOWN]
	var slack: int = maxi(absi(ahead), absi(down)) / 4  # so far off straight is still straight: a thumb is never exact
	var a: int = maxi(absi(ahead) - slack, 0)
	var d: int = maxi(absi(down) - slack, 0)
	return (side * a + tall * d) / (a + d)


func _by_charge(mv: Moves.Move, ends: PackedInt32Array) -> int:
	return ends[0] + (ends[1] - ends[0]) * mini(charge, mv.whirl_full) / mv.whirl_full


## The whirl's way: on and on ahead, turned by the stick; in the air slower and sinking. Off the ground it is spent until he lands.
func _whirl_path(mv: Moves.Move) -> void:
	if mv.whirl_stick and ground >= 0:
		vx = _approach(vx, _by_charge(mv, mv.whirl_speed) * _left_x() / 127, _t.traction)
		return
	if absi(_left_x()) >= TURN_STICK and not mv.whirl_stick:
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


## Over the edge: up outside it, then in, to standing inside it on frame `climb`. Never through the corner: a blow
## there would find him in the stage, which lifts him on top.
func _climb(stage: Stage, mv: Moves.Move) -> void:
	if state_frame <= mv.pull.y:
		vx = 0
		vy = 0
		if state_frame > mv.pull.x:
			var in_by: int = mv.pull.y - state_frame + 1 + charge
			var below: int = stage.floor_bottom + HEIGHT
			var from: int = y
			x += (hook_x - facing * HANG_X - x) / maxi(in_by - 5, 1)  # out before up: round the corner
			y += (clampi(y, hook_y, hook_y + HANG_Y) - y) / in_by
			if from >= below and (x - hook_x) * facing > -HALF_W:
				y = maxi(y, below)  # his head stays under the stage until he is out from beneath it
		return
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


## The thrown chain reaches a ledge ahead of him, from the air outside the stage: hook_x, hook_y is where it holds.
func _chain_bites(stage: Stage, mv: Moves.Move) -> bool:
	if ground >= 0:
		return false
	var i: int = 0 if facing == 1 else 1
	var far: int = mv.chain_reach * SUB * mini(state_frame - mv.chain.x + 1, mv.chain_out) / mv.chain_out + CHAIN_SLACK
	var ahead: int = (stage.ledge_x(i) - x) * facing
	var up: int = y - CHAIN_HAND - stage.floor_y
	if ahead < -(CHAIN_UNDER if up > 0 else HALF_W) or up < -CHAIN_HAND - mv.chain_over * SUB or ahead * ahead + up * up > far * far:
		return false
	_start_special(mv.chain_go)
	hook_x = stage.ledge_x(i)
	hook_y = stage.floor_y
	charge = clampi((Fixed.isqrt(ahead * ahead + up * up) / SUB - CHAIN_NEAR) / 8, 0, 10)
	return true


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
	if delay == 1 and charge <= mv.hold_glide and ground < 0 and vy > mv.slow_fall and (mv.carry == Moves.NONE or state_frame <= mv.carry.y):  # one who holds a foe: only as long
		vy = mv.slow_fall
	for k in mv.movement.size():
		var m: Vector3i = mv.movement[k]
		if state_frame < m.x or state_frame > m.y or (mv.move_aim[k] >= 0 and mv.move_aim[k] != aim)\
				or (mv.move_in[k] >= 0 and mv.move_in[k] != int(ground < 0)):
			continue
		if mv.along[k] > 0:
			if mv.throw_at >= 0:
				if state_frame == mv.throw_at:
					hook_angle = _throw_angle(mv)
			elif mv.any_way:
				if k == mv.along.find_custom(func(v: int) -> bool: return v > 0) and state_frame == m.x:
					_aim_any_way()
			elif state_frame == m.x:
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
		if mv.brakes < 100 and hit_mask & HIT_PLAYERS != 0:  # whom he rams flies ahead of him
			vx = vx * mv.brakes / 100
		if mv.rise[k].y == 0:
			return
		if ground >= 0 and mv.rise[k].x < 0:
			ground = -1
			_spend_special()
			if mv.slow_fall > 0:  # it has lifted him itself
				delay = 1
				air_used |= SLOWED
		if ground < 0:
			vy = mv.rise[k].x + mv.fuller[k].y * charge / maxi(mv.hold_max, 1) + _left_y() * mv.steer_y[k] / 127
			boost = 0
			_set_vy = true
		return
	if ground >= 0:
		vx = _approach(vx, _left_x() * mv.wall_walk / 127 if state_frame == mv.hold_at else 0, _t.traction)
	elif mv.drift > 0:
		var x: int = _left_x()
		var drift: int = mv.drift if charge <= mv.hold_glide else 100
		_drive(x * _pace(_t.air_speed) / 127 * drift / 100, (_t.air_accel_base + _t.air_accel_add * absi(x) / 127) * drift / 100,
			_t.air_friction if kb_speed == 0 else 0)
	elif kb_speed == 0:
		vx = _approach(vx, 0, _t.air_friction)


## The stick's way, whichever it is, and he turns to it; at rest straight up. From a floor never along it or into it.
func _aim_any_way() -> void:
	var x: int = _left_x()
	if x * facing <= -TURN_STICK:
		facing = -facing
	hook_angle = 9000
	if maxi(absi(x), absi(_left_y())) >= TURN_STICK:
		hook_angle = Fixed.iatan2(-_left_y(), x * facing)
		if ground >= 0:
			hook_angle = OFF_FLOOR if hook_angle < OFF_FLOOR or hook_angle >= 18000 else hook_angle


## The way the vulture throws him: always the same, or the stick's within its limits where the file's "steer" is on.
func _throw_angle(mv: Moves.Move) -> int:
	if mv.throw_steer and (_left_x() * facing > 0 or _left_y() < 0):
		return clampi(Fixed.iatan2(maxi(-_left_y(), 0), maxi(_left_x() * facing, 0)), mv.throw_low * 100, mv.throw_high * 100)
	return mv.throw_angle * 100


## HELPLESS: only drift and the fast fall, until he lands, takes a ledge or is hit.
func _helpless() -> void:
	if _fast_fall_starts():
		fast_fall = 1
	_drift(helpless_drift)


## "Any action" at iasa. The real one is in core/fighter_attack.gd.
func _wants_to_act() -> bool:
	return false
