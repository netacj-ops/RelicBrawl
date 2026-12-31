extends "res://core/fighter_ledge.gd"
## Fighter, part 4 (core/fighter.gd lists the parts): being hit and moving. The launch (MVP §5, §6.3), SDI (§6.5),
## ground and air physics with the edges, landings and bounces (§4.6 C7, §4.7).


## What the winning hit of this frame does to him (MVP §5 step 5): a lock if he lies (§6.6), stacking on another
## player's launch, or a new launch with the ground cases of §6.3. kb and angle (world) are the winner's; from is its
## attacker's number + 1; toward the side the attacker is on; lag his hitlag from this frame's hits; least the hitbox's `stun`.
func take_hit(kb: int, angle: int, from: int, toward: int, lag: int, least := 0) -> void:
	var v: int = Combat.launch_speed(kb, _t)
	var hs: int = Combat.hitstun(kb, _t)
	var tumble: bool = hs + 1 >= _t.tumble_frames
	var flat: bool = angle == 0 or angle == 18000
	if state == State.STUCK and not tumble:  # it hurts and holds him: no launch, no shift, the time runs on
		kb_from = from
		sdi_wait = -1
		return
	if (state == State.KNOCKDOWN or state == State.DOWN_DAMAGE) and locks < 2 and (flat
			or (angle >= 23000 and angle <= 31000 and not tumble)):
		_enter(State.DOWN_DAMAGE)  # a lock: he stays lying, the down timer runs on, no DI
		locks += 1
		_slide(v * Fixed.icos(angle) / 10000)
		kb_from = from
	elif (kb_speed > 0 and kb_from != 0 and kb_from != from and v * 10 < kb_speed * 9 and stun > 0
			and (state == State.HITSTUN or state == State.TUMBLE or state == State.LANDING)):  # hitstun left (Fable M1)
		if v * 10 >= kb_speed * 5:  # stacking: the launch turns to the sum of both
			kb_angle = Fixed.iatan2(kb_speed * Fixed.isin(kb_angle) / 10000 + v * Fixed.isin(angle) / 10000,
				kb_speed * Fixed.icos(kb_angle) / 10000 + v * Fixed.icos(angle) / 10000)
	else:
		var s: int = State.TUMBLE if tumble else State.HITSTUN
		kb_speed = v
		kb_angle = angle
		if ground >= 0 and (flat or (angle > 18000 and not tumble)):
			s = State.HITSTUN  # a slide: he stays on the ground
			_slide(v * Fixed.icos(angle) / 10000)
		elif ground >= 0:
			ground = -1
			if angle > 18000:  # a tumbling spike bounces off the floor
				kb_angle = 36000 - angle
				kb_speed = v * _t.ground_bounce / 1000
		_enter(s)
		fly_f0 = hs + 1
		fly_f = fly_f0 * 1000 if s == State.TUMBLE else 0
		stun = Combat.balloon_hitstun(fly_f0) if s == State.TUMBLE else maxi(hs, least)
		kb_from = from
		launched = 0
		vx = 0
		vy = 0
		fast_fall = 0
		boost = 0
		charge = 0
		invuln = 0
		short_hop = 0
		ledge = -1
		facing = toward
		if lag == 0 and s == State.TUMBLE:
			launch_start(true)  # a throw (no hitlag) is DI'd and LSI'd from his stick now (attack audit #13)
	ledge_cooldown = HIT_LEDGE_LOCKOUT
	if state == State.TUMBLE:
		coup = 0  # knocked off his feet
		if not _moves.cools:
			sleeve = 0
	ledge_grabs = 0
	dodged = 0
	air_used = 0
	top_fall = 0
	rebound = 0
	sdi_wait = 1 if lag > 0 else -1  # a throw has no freeze, so no SDI (MVP §6.5)
	sdi_buf = 0


## Driven into the main floor to the waist, by player number `from` - 1 on his side `toward`. `had`: his % before the blow,
## `lag`: his freeze, which does not count.
func stick(from: int, toward: int, had: int, lag: int) -> void:
	_enter(State.STUCK)
	stun = mini(STUCK_BASE + had / 200, STUCK_MAX) + lag * 10
	facing = toward
	kb_from = from
	kb_speed = 0
	fly_f0 = 0
	fly_f = 0
	launched = 0
	vx = 0
	vy = 0
	rebound = 0
	charge = 0
	coup = 0
	invuln = 0
	sdi_wait = -1
	sdi_buf = 0


## The launch start (MVP §6.3), TUMBLE only: DI and LSI from this step's stick (not when it runs at the hit), the
## gravity boost off the vertical band, and the 15 u cap on the vertical part.
func launch_start(with_di: bool) -> void:
	launched = 1
	if with_di:
		kb_angle = Combat.di(kb_angle, _left_x(), _left_y(), _t)
		kb_speed = Combat.lsi(kb_speed, kb_angle, _left_y())
	var lx: int = kb_speed * Fixed.icos(kb_angle) / 10000
	var ly0: int = kb_speed * Fixed.isin(kb_angle) / 10000
	var ly: int = ly0
	if kb_angle < VERTICAL_LO or kb_angle > VERTICAL_HI:
		ly += 5 * (_t.gravity * 1000 - BOOST_BASE) / 1000
	ly = clampi(ly, -LAUNCH_CAP, LAUNCH_CAP)
	if ly != ly0:
		kb_speed = Fixed.isqrt(lx * lx + ly * ly)
		kb_angle = Fixed.iatan2(ly, lx)


## Own speed, the launch's slide and the shield rebound (MVP §4.6 C7), then the edge classes.
func _ground_physics(stage: Stage, ldx: int) -> void:
	var dx: int = vx + ldx + rebound
	x += dx
	if not stage.on_surface(ground, x):
		_off_edge(stage, dx)
	if ground >= 0 and _moves.lifts:
		y = stage.surface_y(ground) - _lifted()  # struck out of the arc, he is down again on his next step
	if ground >= 0 and vx == 0:
		if state == State.SKID:
			_enter(State.TEETER if x == stage.surface_end(ground, facing) and not (stage.walk_off and ground == 0) else State.IDLE)
		elif state == State.RUN_TURN:
			_enter(State.RUN if _sx * facing >= RUN_STICK else State.IDLE)


## How high his own blow has him over the floor (Moves.Move.lift): he still stands on it for every rule.
func _lifted() -> int:
	if state != State.ATTACK:
		return 0
	var up: Vector3i = _moves.get_move(move).lift
	var n: int = up.y - up.x
	return 0 if state_frame <= up.x or state_frame >= up.y else up.z * SUB * 4 * (state_frame - up.x) * (up.y - state_frame) / (n * n)


## The edge classes (MVP §4.7.5): what each state does when a move of `dx` took him off his surface.
func _off_edge(stage: Stage, dx: int) -> void:
	match state:
		State.RUN, State.RUN_TURN, State.BREAK_DOWN, State.DIZZY, State.DIZZY_END, State.KNOCKDOWN, State.GETUP:
			ground = -1
			_enter(State.AIR)
		State.HITSTUN:
			ground = -1
			if dx * facing < 0:  # the edge slip [06]: his back to the edge, the slip takes over from the hitstun
				stun = 0
				vy = 0
				_enter(State.EDGE_SLIP)
		State.DOWN_DAMAGE:
			ground = -1
			stun = 0
			_enter(State.TUMBLE)
		State.WALK:
			if _sx * facing >= _t.teeter_stick or (stage.walk_off and ground == 0):  # a walk-off's end holds no one on
				ground = -1
				_enter(State.AIR)
			else:
				var toward_facing: bool = dx * facing > 0  # TEETER only at an edge he faces (MVP §4.2)
				_stop_at_edge(stage, dx)
				if toward_facing:
					_enter(State.TEETER)
		State.SPECIAL when whirling() and not _now().whirl_stick and _left_x() * dx > 0:  # the whirl goes over the edge only if he steers it there
			ground = -1
		_:
			_stop_at_edge(stage, dx)
	if state == State.AIR:
		_drop_ground_presses()  # a buffered ground attack does not become an aerial off the edge (decision 97)


## A body push moves him `dx` along his surface; past its end his edge class decides, as for his own moves, but one
## who walks or runs is held (only his own steps take him over), and with `off` false everyone is. True if an edge held him.
func pushed(dx: int, stage: Stage, off: bool) -> bool:
	x += dx
	if stage.on_surface(ground, x):
		return false
	if off and state != State.WALK and state != State.RUN and state != State.RUN_TURN:
		_off_edge(stage, dx)
		if state == State.IDLE and dx * facing > 0 and not (stage.walk_off and ground == 0):
			_enter(State.TEETER)
	else:
		x = stage.surface_end(ground, signi(dx))
	return ground >= 0


## A body push in the air: never into the main platform.
func pushed_in_air(dx: int, stage: Stage) -> void:
	var px: int = x
	x += dx
	_push_out_of_main_platform(stage, px, y, false)


func _stop_at_edge(stage: Stage, dx: int) -> void:
	x = stage.surface_end(ground, signi(dx))
	vx = 0


## MVP §4.6 C7: vy, the move by own speed and launch at the speed-up's rate r, the landing table or a floor bounce,
## the push out of the main platform, the ledge grab.
func _air_physics(stage: Stage, r: int, ldx: int, ldy: int) -> void:
	var g: int = _t.gravity
	var cap: int = _t.fall_max
	if state == State.TUMBLE and _stunned and kb_angle >= VERTICAL_LO and kb_angle <= VERTICAL_HI:
		g = (42000 + 336 * _t.weight) * 535552 / 1000000000  # Ultimate's 0.042 + 0.000336 x weight u (MVP §6.3)
		cap = VERTICAL_FALL_MAX
	if _set_vy:
		pass  # his special's own path
	elif boost > 0:
		vy = -_t.full_hop_boost
	elif fast_fall == 1:
		vy = _t.fast_fall
	elif state == State.AIR_DODGE and dodged == 2 and (state_frame < AIR_DODGE_PULL or kb_speed > 0):
		pass  # the pull and the slide set their own speed
	else:
		var gs: int = g * r / 1000
		vy = maxi(vy - gs, cap) if vy > cap else mini(vy + gs, cap)  # faster than the cap: slow down to it
	top_fall = mini(top_fall + 1, AGE_CAP) if vy >= _t.fall_max else 0
	var px := x
	var py := y
	x += (vx + ldx) * r / 1000 + rebound
	y += (vy - ldy) * r / 1000
	if boost > 0:
		boost -= 1
		if boost == 0:
			vy = -_t.full_hop_rise  # gravity takes over from here next frame
	if y - py >= 0 and not (state == State.SPECIAL and state_frame <= _now().stone_to):  # begun on the floor, the Stepping Stone does not land on it
		var s: int = stage.landing(x, py, y, not ((state == State.AIR or state == State.HELPLESS) and _sy >= _t.fall_through_stick))
		if s >= 0 and state == State.TUMBLE and state_frame >= BOUNCE_FROM and _stunned and kb_speed >= FLOOR_BOUNCE_SPEED and not _techs():
			if Fixed.isin(kb_angle) < 0:
				kb_angle = posmod(36000 - kb_angle, 36000)  # a launch into the floor turns back up
			kb_speed = kb_speed * 9 / 10
			stun = stun * 8 / 10
			vy = 0
			y = stage.surface_y(s)
			_bounce = 0
		elif s >= 0:
			_land(stage, s)
			return
	_push_out_of_main_platform(stage, px, py, true)
	var falling: bool = (state == State.AIR or state == State.HELPLESS or (state == State.TUMBLE and stun == 0)) and y - py > 0 and ldy <= 0
	var dodging: bool = state == State.AIR_DODGE and dodged == 2 and state_frame >= AIR_DODGE_CONTROL  # moving any way
	var snaps := false
	var front := false
	if state == State.SPECIAL:
		snaps = _now().ledge_from >= 0 and state_frame >= _now().ledge_from
		front = _now().ledge_front_from >= 0 and state_frame >= _now().ledge_front_from
	if (falling or dodging or snaps or front) and ledge_cooldown == 0 and _sy < GRAB_REFUSE_STICK and ledge_grabs < LEDGE_GRABS_MAX:
		if snaps and stage.walk_off and _now().edge >= 0:
			_bite_edge(stage, _now())
		else:
			_try_grab(stage, not (falling or dodging or snaps), _now().ledge_up if snaps else 0)


## SDI on a frozen step (MVP §6.7): a push waits in sdi_buf; one moves him 2 u, then SDI_WAIT frozen steps pass
## before the next. It never moves him through the stage and never touches the launch.
func _sdi(stage: Stage) -> void:
	var sx: int = InputFrame.stick_x(_input)
	var sy: int = InputFrame.stick_y(_input)
	var psx: int = InputFrame.stick_x(prev_input)
	var psy: int = InputFrame.stick_y(prev_input)
	if sx * sx + sy * sy >= SDI_LINE and (psx * psx + psy * psy < SDI_LINE or _new_way(_left_x(), psx) or _new_way(_left_y(), psy)):
		sdi_buf = _input
	if sdi_wait > 0:
		sdi_wait -= 1
		return
	if sdi_buf == 0:
		return
	var d: Vector2i = Combat.sdi(InputFrame.stick_x(sdi_buf), InputFrame.stick_y(sdi_buf), 100 if state == State.SHIELD_STUN else sdi_mult)
	sdi_buf = 0
	sdi_wait = SDI_WAIT
	if state == State.SHIELD_STUN:  # shield SDI (MVP §6.6)
		d = Vector2i(d.x * SHIELD_SDI / 100, 0)
		sdi_wait = 0
	if ground >= 0:
		x += d.x
		if not stage.on_surface(ground, x):
			_off_edge(stage, d.x)
		return
	if d.y < 0 and stage.landing(x, y, y) >= 0:
		d.y = 0  # lifted by this hit but still on the floor: grounded SDI is sideways only (N09)
	var px := x
	var py := y
	x += d.x
	y += d.y
	var s: int = stage.landing(x, py, y) if y - py >= 0 else -1
	if s >= 0:
		y = stage.surface_y(s)  # on top, still in the air
	_push_out_of_main_platform(stage, px, py, false)


## The main platform's top corner is clear of his diamond body's lower half: his centre is `o` past the end (on the
## `out` side) by at least HALF_W x `depth` (his feet below the top) / half his height.
static func corner_clear(o: int, depth: int, out: int) -> bool:
	return o * out * (HEIGHT / 2) >= HALF_W * mini(depth, HEIGHT / 2)


## An axis points a way it did not point before: `now` is past the dead zone, on another side than `before` (raw).
static func _new_way(now: int, before: int) -> bool:
	return now != 0 and signi(now) != signi(_deadzone(before))


## The landing table of MVP §4.3. Every landing gives the jumps back and clears what the air left.
func _land(stage: Stage, g: int) -> void:
	y = stage.surface_y(g)
	vy = 0
	ground = g
	fast_fall = 0
	jumps_left = _t.air_jumps
	wall_jumps = 0
	ledge_grabs = 0
	airtime = 0
	var heavy: bool = top_fall >= _t.heavy_landing_after
	top_fall = 0
	short_hop = 0
	var dodge: int = dodged if state == State.AIR_DODGE else 0
	dodged = 0
	air_used = 0
	_drop_held_flicks()
	if state == State.SPECIAL and _now().on_land >= 0 and (_now().drop == Moves.NONE or (state_frame >= _now().drop_first and state_frame <= _now().drop.y)):
		kb_speed = 0
		var had: int = hit_mask & HIT_PLAYERS  # whom the fall struck, the landing leaves alone
		var was: int = state_frame - _now().drop_first
		var by: int = move
		var body: int = hit_mask & LANDED
		_start_special(_now().on_land)
		hit_mask |= had
		if _now().bounce > 0:
			hit_mask |= body
			_bounce_off(was, by)
		return
	if state == State.SPECIAL and (_now().landing_lag == 0 or state_frame < _now().throw_at or (_now().hold_lands and state_frame <= _now().hold_at + 1)):
		kb_speed = 0  # it goes on, on the ground
		return
	if state == State.SHIELD_BREAK:
		vx = 0
		kb_speed = 0
		_enter(State.BREAK_DOWN)
		return
	var dodge_tech: bool = dodge != 0 and _dodge_techs()
	if state == State.TUMBLE or state == State.TREAD_FALL or dodge_tech:  # no floor bounce: he lies down (MVP §6.6; [07] 1.10)
		var tech: bool = dodge_tech or _techs()
		vx = 0
		stun = 0 if tech else _t.down_frames
		locks = 0
		fly_f = 0
		kb_speed = 0
		if tech:
			_tech()
		else:
			_enter(State.KNOCKDOWN)
		return
	if state == State.HITSTUN:
		land_lag = stun + 1  # he acts on the step HITSTUN would have freed him
		_slide(kb_speed * Fixed.icos(kb_angle) / 10000)
	elif state == State.HELPLESS or state == State.SPECIAL:  # the special's own landing lag
		kb_speed = 0
		if state == State.SPECIAL:
			land_lag = _now().landing_lag
	else:
		if dodge == 2:  # the waveland
			if state_frame < AIR_DODGE_PULL:  # landed in the wind-up: the slide it was winding up for, not the wind-up
				vx = 0
				kb_speed = _t.airdodge_speed * (AIR_DODGE_STALE - dodge_stale) / AIR_DODGE_STALE
			vx = clampi((vx + kb_speed * Fixed.icos(kb_angle) / 10000) * WAVELAND_KEEP / 100, -WAVELAND_MAX, WAVELAND_MAX)
		kb_speed = 0
		land_lag = _t.heavy_landing_frames if heavy else _t.landing_frames
		if state == State.AIR_ATTACK:
			var mv: Moves.Move = _moves.get_move(move)
			var cancelled: bool = state_frame < mv.autocancel_before or state_frame >= mv.autocancel_from
			land_lag = _t.heavy_landing_frames if cancelled else mv.landing_lag
		elif dodge == 1:
			land_lag = _t.airdodge_land_lag
		elif dodge == 2:
			var frames: int = _air_dodge_length()
			land_lag = _t.airdodge_dir_land_lag + (_t.airdodge_dir_land_lag_max - _t.airdodge_dir_land_lag) * (frames - state_frame) / frames
	_enter(State.LANDING)


## The tech (Ultimate's passive): his Shield press in a tumble came TECH_WINDOW frames or fewer before the floor.
## Not in the Sim's kill check, which flies the launch with no one steering.
func _techs() -> bool:
	return (state == State.TUMBLE or state == State.TREAD_FALL) and not _probe and tech_wait >= TECH_LOCK - TECH_WINDOW


## An air dodge out of a tumble, begun close above the floor, was meant as the tech: the press is as fresh as a tech's, or
## Shield is still held.
## shortcut: the floor only; on a wall or under the stage Ultimate does the same, build it if players miss it
func _dodge_techs() -> bool:
	return land_lag == FROM_TUMBLE and state_frame < DODGE_TECH_FRAMES and not _probe \
			and (tech_wait >= TECH_LOCK - TECH_WINDOW or InputFrame.held(_input, InputFrame.SHIELD))


## A launch at `speed` is too fast to tech on a wall or under the stage; `limit` 0 = none is.
static func too_fast_to_tech(speed: int, limit: int) -> bool:
	return limit > 0 and speed >= limit


## The tech on a side of the main platform (`surface` 1, the face `side`) or under it (2): the launch ends there and
## he is intangible a moment through `invuln`. On a side, with Jump held or the stick up past the tap-jump mark, it is
## a wall jump instead, with no intangible frames, allowed even past WALL_JUMP_MAX.
## shortcut: Ultimate holds him 5 frames on the wall; that needs a state and a drawing
func _wall_tech(surface: int, side: int) -> void:
	_use(InputFrame.SHIELD)  # the press was the tech: no air dodge comes of it
	_spend_x()  # nor is a push held through it a wall jump on the next step: that takes a new flick
	stun = 0
	kb_speed = 0
	fly_f = 0
	_teched = surface
	if surface == 1 and WALL_JUMP and (InputFrame.held(_input, InputFrame.JUMP) or _sy <= -JUMP_STICK):
		_wall_jump(side)
		return
	vx = 0
	vy = 0
	invuln = TECH_WALL_INTANGIBLE if surface == 1 else TECH_CEIL_INTANGIBLE
	_enter(State.AIR)


## The side face of the main platform his body touches in the air: -1 its left face, 1 its right, 0 none. Worked out
## from his place alone.
func _wall_side(stage: Stage) -> int:
	if ground >= 0 or mini(y, stage.floor_bottom) - maxi(y - HEIGHT, stage.floor_y) < WALL_OVERLAP:
		return 0
	if absi(stage.floor_left - x - HALF_W) <= WALL_NEAR:
		return -1
	return 1 if absi(x - HALF_W - stage.floor_right) <= WALL_NEAR else 0


## The wall jump off the face `side`, away from the stage: each one since he last stood or hung rises less, and the
## air jump is kept.
func _wall_jump(side: int) -> void:
	_use(InputFrame.JUMP)  # a Jump press or a push up with it was this jump, not the air jump a step later
	_stick_jump()
	vy = -(_t.air_jump * WALL_JUMP_RISE[mini(wall_jumps, WALL_JUMP_MAX - 1)] / 100)
	vx = side * _t.air_speed
	facing = side
	fast_fall = 0
	boost = 0
	short_hop = 0
	wall_jumps = mini(wall_jumps + 1, WALL_JUMP_MAX)
	_wall_jumped = side
	_enter(State.AIR)


## He does not lie down: up at once, rolling the stick's way or in place, with the tech's own length and safe frames. The
## press was the tech, so no shield comes of it.
func _tech() -> void:
	_use(InputFrame.SHIELD)
	_teched = 0
	if absi(_sx) >= GETUP_STICK:
		_spend(true, true)  # one push, one action, as lying's getup roll
		_enter(State.GETUP_ROLL_F if _sx * facing > 0 else State.GETUP_ROLL_B)
		land_lag = TECH_ROLL_FRAMES
	else:
		_enter(State.GETUP)
		state_frame = maxi(_t.getup_frames - TECH_FRAMES, 0)  # the getup without its first frames
	invuln = TECH_FLOOR_INTANGIBLE


## A launch kept as a slide along the ground, its sideways part only (MVP §6.3).
func _slide(c: int) -> void:
	kb_speed = mini(absi(c), SLIDE_MAX)
	kb_angle = 0 if c > 0 else 18000


## The main platform is solid: bump your head on it, slide down its sides. A push stops the launch, except that a
## TUMBLE launch bounces off (MVP §6.3, `_bounce` 1 a side, 2 the underside). SDI passes `launch` false: it never
## touches the launch. A fighter who was already inside (a ledge getup's feet are) goes up onto its top: no wall, so
## the launch goes on. Nor is a side a wall to a launch that points away from it: the 14 px body of a fighter who
## slid off the top still overlaps the corner he left.
func _push_out_of_main_platform(stage: Stage, px: int, py: int, launch: bool) -> void:
	if x + HALF_W <= stage.floor_left or x - HALF_W >= stage.floor_right or y <= stage.floor_y or y - HEIGHT >= stage.floor_bottom:
		return
	var from_left: bool = px + HALF_W <= stage.floor_left
	var from_right: bool = px - HALF_W >= stage.floor_right
	var surface := 1
	var below: bool = not from_left and not from_right and py - HEIGHT >= stage.floor_bottom
	# Rising past the underside's corner with his middle outside it a step ago: out the side, his rise kept, so he can
	# still reach the ledge (attack audit #2). Ultimate's diamond body box only meets the underside with its top point.
	var corner: bool = below and (px < stage.floor_left or px > stage.floor_right)
	var out: int = 1 if px > stage.floor_right else (-1 if px < stage.floor_left else 0)  # his centre was past an end
	var edge: int = stage.floor_right if out == 1 else stage.floor_left
	if out != 0 and not below and not from_left and not from_right and corner_clear(px - edge, py - stage.floor_y, out):
		# Off the top past its end: Ultimate's diamond body slides down the corner, no 7 px pop. Its lower half keeps clear.
		if not corner_clear(x - edge, y - stage.floor_y, out):
			x = edge + out * ((HALF_W * mini(y - stage.floor_y, HEIGHT / 2) + HEIGHT / 2 - 1) / (HEIGHT / 2))
			vx = 0 if vx * out < 0 else vx
		return
	if below and not corner:
		y = stage.floor_bottom + HEIGHT
		vy = maxi(vy, 0)
		surface = 2
	elif not corner and not from_left and not from_right and py > stage.floor_y:
		y = stage.floor_y
		vy = mini(vy, 0)
		return
	elif from_left or (not from_right and x < (stage.floor_left + stage.floor_right) / 2):
		x = stage.floor_left - HALF_W
		vx = mini(vx, 0)
	else:
		x = stage.floor_right + HALF_W
		vx = maxi(vx, 0)
	if not launch:
		return
	if surface == 1 and Fixed.icos(kb_angle) * (1 if x < (stage.floor_left + stage.floor_right) / 2 else -1) <= 0:
		return  # the launch points away from this side, or along it: no wall was hit (he slid off the top past the corner)
	if state == State.TUMBLE and state_frame >= BOUNCE_FROM and kb_speed >= WALL_BOUNCE_SPEED:
		if _techs() and not too_fast_to_tech(kb_speed, TECH_SPEED_MAX):
			_wall_tech(surface, -1 if x < (stage.floor_left + stage.floor_right) / 2 else 1)
			return
		kb_angle = posmod((18000 if surface == 1 else 36000) - kb_angle, 36000)
		kb_speed = kb_speed * 95 / 100
		stun = stun * 8 / 10
		hitlag = _t.bounce_hold  # held against it
		sdi_wait = -1
		_bounce = surface
	else:
		kb_speed = 0
