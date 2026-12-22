extends GutTest
## MVP §2.4, §6.6 and §10 (test_defence.gd): the shield, its bubble and its break chain, dodges and their staling,
## and lying. The fixture moves throughout. A is player 0 and T is player 1, facing each other on the main platform.
## §3.2's jab and fsmash hitboxes sit too high to touch a lying fighter: their lowest points are 16 and 13 px up, the
## lying hurtboxes' top is 12 px up (§5). So both lying rows use a fixture copy with those moves' hitboxes at y −6 px.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const S := Fighter.State
const N := InputFrame.NEUTRAL
const SH := InputFrame.NEUTRAL | InputFrame.SHIELD  # Shield held, the stick at rest; as _in()'s buttons only the Shield bit counts
const SUB := Fighter.SUB

var sim: Sim


## The fixture with every hitbox of the named moves moved down to y −6 px and `extra` merged into each.
static func _low(names: Array, extra: Dictionary = {}) -> Moves:
	var data: Dictionary = Fixture.DATA.duplicate(true)
	for move_name: String in names:
		for h: Dictionary in data.moves[move_name].hitboxes:
			h.y = -6
			h.merge(extra, true)
	var m := Moves.from_dict(data)
	assert(m.errors.is_empty(), str(m.errors))
	return m


## A standing at a_px facing `facing`; T lying (KNOCKDOWN) at 240 px facing A, so the next step shows
## KNOCKDOWN's state_frame 6. Returns T.
func _setup(moves: Moves, a_px: int, facing: int) -> Fighter:
	sim = Sim.new(2, 1, 9, Tuning.new(), moves)
	_place(0, a_px, facing)
	var t := _place(1, 240, -facing)
	t.state = S.KNOCKDOWN
	t.state_frame = 5
	t.stun = sim.tuning.down_frames  # in the bound: Ultimate's down timer starts after it (§6.6)
	t.locks = 0
	return t


## The defence rows' setup (MVP §10): A standing at a_px facing right, T at t_px facing left, the fixture moves,
## Lives 9. A third fighter, if any, stands far away. Returns T.
func _defence(a_px: int = 220, t_px: int = 240, players: int = 2) -> Fighter:
	sim = Sim.new(players, 1, 9, Tuning.new(), Fixture.moves())
	_place(0, a_px, 1)
	if players > 2:
		_place(2, 400, -1)
	return _place(1, t_px, -1)


## One fighter alone, the fixture moves, standing at px.
func _alone(px: int = 240, facing: int = 1) -> Fighter:
	sim = Sim.new(1, 1, 9, Tuning.new(), Fixture.moves())
	return _place(0, px, facing)


## Fighter i standing on the main platform at px ("set directly", MVP §10).
func _place(i: int, px: int, facing: int) -> Fighter:
	var f: Fighter = sim.fighters[i]
	f.spawn(px, 200)
	f.ground = 0
	f.state = S.IDLE
	f.state_frame = 0
	f.facing = facing
	return f


## Fighter i's next step shows the move's frame `at`.
func _set_into(i: int, move_name: String, at: int = 0) -> void:
	var f: Fighter = sim.fighters[i]
	f.state = S.ATTACK if f.ground >= 0 else S.AIR_ATTACK
	f.move = Moves.id_of(move_name)
	f.state_frame = at - 1
	f.charge = 0
	f.hit_mask = 0


func _in(buttons: int = 0, sx: int = 0, sy: int = 0, c: int = InputFrame.C_NONE, tap: bool = false) -> int:
	return InputFrame.pack(buttons, sx, sy, c, tap)


## One step: inputs[i] for fighter i, neutral for the rest.
func _step(inputs: Array = []) -> void:
	var row := PackedInt32Array()
	for i in sim.fighters.size():
		row.append(inputs[i] if i < inputs.size() else N)
	sim.step(row)


func _events(type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in sim.events:
		if e.type == type:
			out.append(e)
	return out


func _hits() -> int:
	return _events("hit").size()


## T holds `t_input` (Shield) from now; A starts `move_name` after one step. Steps until it connects and returns
## that event (shield_hit, shield_break or hit), or {}. An ftilt lands on T's 10th step with Shield held.
func _block(move_name: String = "ftilt", t_input: int = SH) -> Dictionary:
	_step([N, t_input])
	_set_into(0, move_name)
	for k in 30:
		_step([N, t_input])
		for e in sim.events:
			if e.type == "shield_hit" or e.type == "shield_break" or e.type == "hit":
				return e
	return {}


static func _seq(from: int, to: int) -> Array[int]:
	var out: Array[int] = []
	for k in range(from, to + 1):
		out.append(k)
	return out


## The state_frames `state` showed in `rows` ([state, state_frame, ...] per step), a frozen repeat counted once.
static func _shown(rows: Array, state: int) -> Array[int]:
	var out: Array[int] = []
	for row: Array in rows:
		if row[0] == state and (out.is_empty() or out[-1] != row[1]):
			out.append(row[1])
	return out


## Inside the left ledge's grab box, facing the stage (MVP §4.7.8).
func _in_grab_box(f: Fighter) -> bool:
	var off: int = sim.stage.floor_left - f.x
	var below: int = f.y - sim.stage.floor_y
	return off >= 0 and off <= Fighter.GRAB_FRONT and below >= Fighter.GRAB_TOP and below <= Fighter.GRAB_BOTTOM


# --- the shield (§2.4, §6.6) ---

func test_shield_blocks_and_takes_shield_damage() -> void:
	var t := _defence()
	var a: Fighter = sim.fighters[0]
	_step([N, SH])
	_set_into(0, "ftilt")
	var hp := 0
	var e: Dictionary = {}
	for k in 20:
		hp = t.shield_hp
		_step([N, SH])
		if not _events("shield_hit").is_empty():
			e = _events("shield_hit")[0]
			break
	assert_false(e.is_empty(), "the ftilt lands on the shield")
	if e.is_empty():
		return
	assert_eq(_hits(), 0, "no hit")
	assert_eq([e.attacker, e.target, e.damage], [0, 1, 9450], "ftilt, fresh, no 1v1 x1.2")
	assert_eq(t.percent, 0)
	assert_eq(hp - t.shield_hp, e.damage * 119 / 100 + 150, "the hit and that frame's drain")
	var lag := Combat.hitlag(e.damage, Fixture.DATA.moves.ftilt.hitboxes[0].hitlag, true, 2, false, true, sim.tuning)
	assert_eq([t.hitlag, a.hitlag, e.hitlag], [lag, lag, lag], "both get the shield hitlag")
	assert_eq(t.state, S.SHIELD_STUN)
	assert_eq(t.stun, Combat.shieldstun(e.damage, Moves.Kind.TILT, sim.tuning))
	assert_eq(t.guard_hits, 1)
	assert_eq(a.stale & 127, (Moves.id_of("ftilt") + 1) | 64, "a shield entry in A's stale queue (MVP §5 step 7)")


func test_shieldstun_then_shield_drop_takes_11_frames() -> void:
	var t := _defence()
	assert_eq(_block().get("type"), "shield_hit")
	var lag := t.hitlag
	var stun := t.stun
	assert_eq([lag, stun], [8, 9], "ftilt on a shield")
	for k in lag:
		_step()  # Shield let go during the shieldstun
		assert_eq([t.state, t.state_frame], [S.SHIELD_STUN, 0], "frozen step %d" % (k + 1))
	for k in stun:
		_step()
		assert_eq([t.state, t.state_frame], [S.SHIELD_STUN, k + 1], "shieldstun")
	for k in 11:
		_step()
		assert_eq([t.state, t.state_frame], [S.SHIELD_DROP, k])
	_step()
	assert_eq(t.state, S.IDLE)


func test_shield_drains_and_regrows() -> void:
	# (a) Held from full, untouched.
	var t := _defence(100, 240)
	var frames: Array[int] = []
	for k in 340:
		_step([N, SH])
		if t.state != S.SHIELD:
			break
		frames.append(t.state_frame)
	assert_eq(frames, _seq(0, 332), "(a) SHIELD")
	assert_eq(t.state, S.SHIELD_BREAK, "(a) the next step")
	assert_eq(_events("shield_break").size(), 1, "(a) with its event")
	# (b) Let go at 40000.
	t = _defence(100, 240)
	for k in 5:
		_step([N, SH])
	t.shield_hp = 40000
	var hps: Array[int] = []
	var want: Array[int] = []
	for k in 151:
		_step()
		if k == 0:
			assert_eq([t.state, t.state_frame], [S.SHIELD_DROP, 0])
		hps.append(t.shield_hp)
		want.append(40000 if k < 10 else mini(40000 + 80 * (k - 9), 50000))
	assert_eq(hps, want, "(b) 40000 on SHIELD_DROP's state_frame 0 to 9, 40080 on 10, then 80 a step up to 50000")
	# (c) One blocked hit.
	t = _defence()
	assert_eq(_block().get("type"), "shield_hit")
	var hp := t.shield_hp
	var steps := 0
	while steps < 40:
		_step([N, SH])
		steps += 1
		if t.state != S.SHIELD_STUN:
			break
		assert_eq(t.shield_hp, hp, "(c) shieldstun, step %d" % steps)
	assert_eq(steps, 8 + 9 + 1, "(c) 8 frozen steps and 9 of shieldstun")
	assert_eq([t.state, t.shield_hp], [S.SHIELD, hp - 150], "(c) back in SHIELD, it drains again")


## A review case (MVP §6.6: a break "from a hit or from holding" adds the event): a shield emptied on the step it goes
## up breaks with its event too.
func test_a_shield_empty_as_it_goes_up_breaks_with_its_event() -> void:
	var t := _defence(100, 240)
	t.shield_hp = 1
	t.shield_wait = 100  # nothing regrows first
	_step([N, SH])
	assert_eq(t.state, S.SHIELD_BREAK)
	assert_eq(_events("shield_break").size(), 1)


func test_shield_breaks_into_dizzy() -> void:
	var t := _defence()
	t.percent = 50000
	_step([N, SH])
	_set_into(0, "ftilt")
	for k in 20:
		t.shield_hp = 1000 + sim.tuning.shield_drain  # 1000 when the hit lands: the step drains first
		_step([N, SH])
		if not sim.events.is_empty():
			break
	assert_eq(_events("shield_break").size(), 1, "a shield_break event")
	assert_eq(_events("shield_hit").size() + _hits(), 0, "and no other")
	assert_eq(t.percent, 50000, "no damage")
	var rows: Array = [[t.state, t.state_frame, t.intangible(), t.shield_hp]]
	for k in 700:
		_step()
		rows.append([t.state, t.state_frame, t.intangible(), t.shield_hp])
		if t.state == S.IDLE:
			break
	var order: Array[int] = []
	for row: Array in rows:
		if order.is_empty() or order[-1] != row[0]:
			order.append(row[0])
		if row[0] == S.SHIELD_BREAK:
			assert_true(row[2], "SHIELD_BREAK %d: intangible" % row[1])
		elif row[0] == S.BREAK_DOWN:
			assert_eq(row[2], row[1] >= 25, "BREAK_DOWN %d" % row[1])
		if row[0] == S.SHIELD_BREAK or row[0] == S.BREAK_DOWN or row[0] == S.DIZZY:
			assert_eq(row[3], 37500, "shield_hp")
	assert_eq(order, [S.SHIELD_BREAK, S.BREAK_DOWN, S.DIZZY, S.DIZZY_END, S.IDLE] as Array[int])
	assert_eq(_shown(rows, S.SHIELD_BREAK), _seq(0, 58), "SHIELD_BREAK")
	assert_eq(_shown(rows, S.BREAK_DOWN), _seq(0, 55), "BREAK_DOWN")
	assert_eq(_shown(rows, S.DIZZY), _seq(0, 349), "DIZZY at 50 %")
	assert_eq(_shown(rows, S.DIZZY_END), _seq(0, 32), "DIZZY_END")


func test_mashing_shortens_dizziness() -> void:
	# [percent, the mashing, DIZZY's last state_frame (-1: no DIZZY frame)]
	for c in [[0, "", 399], [0, "attack", 108], [0, "stick", 99], [400000, "", -1]]:
		var t := _defence(100, 240)
		t.percent = c[0]
		t.state = S.BREAK_DOWN
		t.state_frame = 55  # its last frame: the next step shows DIZZY's state_frame 0
		var next := 0  # the state_frame the next step shows
		var last := -1
		for k in 500:
			var input: int = N
			if c[1] == "attack" and next % 2 == 1:
				input = _in(InputFrame.ATTACK)  # pressed on odd state_frames, let go on even ones
			elif c[1] == "stick":
				input = _in(0, 127 if next % 2 == 1 else -127)
			_step([N, input])
			if t.state != S.DIZZY:
				break
			last = t.state_frame
			next = last + 1
		assert_eq(last, c[2], "%s at %d: DIZZY's last state_frame" % [c[1], c[0]])
		assert_eq([t.state, t.state_frame], [S.DIZZY_END, 0])


# --- dodges (§2.4, §6.6) ---

func test_rolls_take_ultimates_frames() -> void:
	# [stick x, the roll, its last state_frame, safe from, safe to, x moves up to this state_frame, how far]
	for c in [[127, S.ROLL_F, 28, 3, 14, 28, 16896], [-127, S.ROLL_B, 33, 4, 15, 24, -16896]]:
		var f := _alone(240, 1)
		var x0 := f.x
		var frames: Array[int] = []
		var safe: Array[int] = []
		var late := 0  # how far x moved after the last moving frame
		var input := _in(SH, c[0])
		for k in 60:
			var was := f.x
			_step([input])
			input = N
			if f.state != c[1]:
				break
			frames.append(f.state_frame)
			if f.intangible():
				safe.append(f.state_frame)
			if f.state_frame > c[5]:
				late += f.x - was
		var at: String = S.keys()[c[1]]
		assert_eq(frames, _seq(0, c[2]), at)
		assert_eq(safe, _seq(c[3], c[4]), at + ": intangible")
		assert_eq([f.x - x0, late], [c[6], 0], at + ": the distance, all of it by state_frame %d" % c[5])
		assert_eq([f.state, f.facing], [S.IDLE, -1 if c[1] == S.ROLL_F else 1], at + ": then IDLE")
	var f := _alone(360, 1)
	_step([_in(SH, 127)])
	assert_eq(f.state, S.ROLL_F)
	for k in 40:
		_step()
	assert_eq([f.state, f.ground, f.x], [S.IDLE, 0, sim.stage.floor_right], "30 px from the edge: it stops on it")


func test_rolls_start_fast_and_ease_out() -> void:
	# Ultimate's rolls (research 03): a forward roll is fastest at once and has gone 57 % of its way by frame 10, 77 %
	# by 15, 90 % by 20 and 98 % by 25; a back roll is steady to frame 17 (48 % by 10), then slows to a stop by 25.
	# [stick x, x moved after state_frame 4, 9, 14, 19 and 24, the state_frames it moves on]
	for c in [[127, [5323, 9643, 12958, 15268, 16574], _seq(0, 28)], [-127, [-4022, -8045, -12068, -15638, -16896], _seq(0, 24)]]:
		var f := _alone(240, 1)
		var x0 := f.x
		var at: Array[int] = []
		var steps: Array[int] = []
		var moving: Array[int] = []
		var input := _in(SH, c[0])
		for k in 40:
			var was := f.x
			_step([input])
			input = N
			if f.state != S.ROLL_F and f.state != S.ROLL_B:
				break
			steps.append(absi(f.x - was))
			if steps[k] > 0:
				moving.append(k)
			if k % 5 == 4 and k < 25:
				at.append(f.x - x0)
		var label := "stick %d" % c[0]
		assert_eq(at, c[1], label + ": how far by state_frame 4, 9, 14, 19 and 24")
		assert_eq(moving, c[2], label + ": the state_frames it moves on")
		for k in range(1, steps.size()):
			assert_true(steps[k] <= steps[k - 1] + 1, label + ": never faster than the frame before (%d)" % k)
	var f := _alone(240, 1)
	var x0 := f.x
	_step([_in(SH, 127)])
	assert_gt(f.x - x0, 16896 * 19 / 290, "a forward roll's first frame: nearly twice its average")


func test_spot_dodge_takes_ultimates_frames() -> void:
	for press in [true, false]:
		var f := _alone()
		_step([_in(SH, 0, 127)])
		var frames: Array[int] = []
		var safe: Array[int] = []
		while f.state == S.SPOT_DODGE and frames.size() < 40:
			frames.append(f.state_frame)
			if f.intangible():
				safe.append(f.state_frame)
			_step([_in(InputFrame.ATTACK) if press and f.state_frame + 1 == 15 else N])
		assert_eq(safe, _seq(2, 16), "intangible")
		if press:
			assert_eq(frames, _seq(0, 19), "Attack pressed on 15")
			assert_eq([f.state, Moves.NAMES[f.move] if f.move >= 0 else ""], [S.ATTACK, "jab1"], "then jab1")
		else:
			assert_eq(frames, _seq(0, 24))
			assert_eq(f.state, S.IDLE)


## Spot dodges in a row, each on the first free step: Shield held, the stick back to neutral for one step in each
## and then down again, so a fresh flick waits. Returns the step each started on, and the step the last one ended.
## rows gets [state, state_frame, intangible()] after each step.
func _spot_dodges(f: Fighter, count: int, rows: Array = []) -> Array[int]:
	var starts: Array[int] = []
	for k in 400:
		var input: int = N
		if starts.size() < count:
			input = _in(SH) if f.state == S.SPOT_DODGE and f.state_frame + 1 == 5 else _in(SH, 0, 127)
		_step([input])
		rows.append([f.state, f.state_frame, f.intangible()])
		if f.state == S.SPOT_DODGE and f.state_frame == 0:
			starts.append(k)
		elif starts.size() == count and f.state != S.SPOT_DODGE:
			starts.append(k)
			return starts
	return starts


func test_dodges_go_stale_and_recover() -> void:
	var f := _alone()
	var starts := _spot_dodges(f, 5)
	assert_eq(starts.size(), 6)
	var lengths: Array[int] = []
	for k in range(1, starts.size()):
		lengths.append(starts[k] - starts[k - 1])
	assert_eq(lengths, [25, 27, 28, 30, 31] as Array[int], "five in a row")
	var s: int = starts[4]
	var at := starts[5]  # S + 31: the step the fifth ended
	var levels: Array[int] = []
	var want: Array[int] = []
	levels.append(f.dodge_stale)
	want.append(5)
	for j in range(at - s + 1, 500):
		_step()
		levels.append(f.dodge_stale)
		want.append(5 if j <= 90 else (4 if j < 120 else (3 if j < 240 else (2 if j < 360 else (1 if j < 480 else 0)))))
	assert_eq(levels, want, "dodge_stale from S + 31 to S + 499")
	# A sixth started at once instead.
	f = _alone()
	var rows: Array = []
	starts = _spot_dodges(f, 6, rows)
	assert_eq(starts.size(), 7)
	if starts.size() == 7:
		assert_eq(starts[6] - starts[5], 33, "a sixth lasts 33")
		var safe: Array[int] = []
		for k in range(starts[5], starts[6]):
			if rows[k][2]:
				safe.append(rows[k][1])
		assert_eq(safe, _seq(5, 16), "and is safe on 5 to 16")
	# A directional air dodge from level 0, toward the stage: the speed it carries keeps him inside the blast lines.
	f = _alone()
	f.spawn(470, -50)
	_step([_in(SH, -127, 0)])  # step S
	assert_eq([f.state, f.dodged, f.dodge_stale], [S.AIR_DODGE, 2, 0])
	levels.clear()
	want.clear()
	for j in range(1, 126):
		_step()
		levels.append(f.dodge_stale)
		want.append(1 if j >= 79 and j < 120 else 0)
	assert_eq(levels, want, "the air dodge: 1 on S + 79 to S + 119, 0 from S + 120")
	var fwd: Array[int] = []
	var back: Array[int] = []
	for n in 6:
		fwd.append(Combat.dodge_frames(Fighter.DODGE_ROLL_F_FRAMES, Fighter.DODGE_ROLL_F_RATE, n))
		back.append(Combat.dodge_frames(Fighter.DODGE_ROLL_B_FRAMES, Fighter.DODGE_ROLL_B_RATE, n))
	assert_eq(fwd, [29, 31, 33, 35, 36, 38] as Array[int], "forward roll")
	assert_eq(back, [34, 38, 41, 45, 48, 51] as Array[int], "back roll")


func test_staling_trims_intangibility_like_ultimate() -> void:
	# Intangible frames (state_frame + 1), first and last, at dodge_stale 0 to 5. Ultimate moves the first frame and
	# the count of frames each a fifth of the way per level and rounds each down (research 03: all 15 of Lucario's rows).
	var f := _alone()
	for c in [[S.ROLL_F, 0, [4, 15, 4, 14, 5, 14, 6, 14, 7, 14, 8, 14]], [S.ROLL_B, 0, [5, 16, 5, 14, 6, 14, 7, 14, 8, 14, 9, 14]],
			[S.SPOT_DODGE, 0, [3, 17, 3, 16, 4, 16, 4, 16, 5, 16, 6, 17]], [S.AIR_DODGE, 1, [3, 29, 3, 28, 4, 28, 4, 27, 5, 27, 6, 27]],
			[S.AIR_DODGE, 2, [3, 21, 3, 20, 4, 20, 4, 19, 5, 19, 6, 20]]]:
		f.state = c[0]
		f.dodged = c[1]
		var got: Array[int] = []
		for n in 6:
			f.dodge_stale = n
			var w: Vector2i = f._dodge_window()
			got.append_array([w.x + 1, w.y + 1])
		assert_eq(got, c[2] as Array[int], "%s, dodged %d" % [S.keys()[c[0]], c[1]])


func test_air_dodge_once_per_airtime() -> void:
	var f := _alone(100)
	f.spawn(100, -60)
	_step([_in(SH)])
	assert_eq([f.state, f.dodged], [S.AIR_DODGE, 1], "the first")
	for k in 60:
		if f.state != S.AIR_DODGE:
			break
		_step()
	assert_eq([f.state, f.ground], [S.AIR, -1])
	_step([_in(SH)])
	for k in 3:
		_step([_in(SH)])
		assert_eq(f.state, S.AIR, "a second Shield press in the same airtime does nothing")
	for k in 100:
		if f.state == S.IDLE:
			break
		_step()
	assert_eq([f.state, f.dodged], [S.IDLE, 0], "landed")
	_step([_in(InputFrame.JUMP)])
	for k in 4:
		_step()
	assert_eq(f.state, S.AIR)
	_step([_in(SH)])
	assert_eq(f.state, S.AIR_DODGE, "again after landing")
	# After a ledge grab.
	f = _alone(100)
	f.spawn(80, 220)
	f.dodged = 1  # as after an air dodge
	_step()
	assert_eq([f.state, f.dodged], [S.LEDGE_HANG, 0], "grabbed")
	for k in 25:
		_step()
	_step([_in(0, -127)])  # away from the stage: a drop
	assert_eq(f.state, S.AIR)
	_step([_in(SH)])
	assert_eq(f.state, S.AIR_DODGE, "again after a ledge grab")
	# After being hit: A's nair on T in the air.
	var t := _defence()
	var a: Fighter = sim.fighters[0]
	a.spawn(100, 60)
	t.spawn(115, 60)
	t.dodged = 1
	_set_into(0, "nair", 5)
	_step()
	assert_eq(_hits(), 1, "the nair hits")
	assert_eq(t.dodged, 0)
	for k in 60:
		if t.state == S.AIR:
			break
		_step()
	assert_eq([t.state, t.ground], [S.AIR, -1], "hitstun over, still in the air")
	_step([N, _in(SH)])
	assert_eq(t.state, S.AIR_DODGE, "again after being hit")


func test_directional_air_dodge_moves_and_has_more_landing_lag() -> void:
	var f := _alone()
	f.spawn(240, -40)
	var moves: Array[Vector2i] = []
	var input := _in(SH, 127, 0)
	for k in 12:
		var was := Vector2i(f.x, f.y)
		_step([input])
		input = N
		moves.append(Vector2i(f.x, f.y) - was)
		if k == 0:
			assert_eq([f.state, f.dodged, f.kb_angle], [S.AIR_DODGE, 2, 0])
		if k == 10:
			assert_eq([f.kb_speed, f.vx, f.vy], [0, 696, 0], "the slide is over after state_frame 10 and hands on 696")
	var pull: Array[Vector2i] = [Vector2i(-1680, 0), Vector2i(-1200, 0), Vector2i(-720, 0), Vector2i(-240, 0)]
	assert_eq(moves.slice(0, 4), pull, "the pull: 15 px, slowing")
	var slide: Array[Vector2i] = [Vector2i(2249, 0), Vector2i(2009, 0), Vector2i(1769, 0), Vector2i(1529, 0),
		Vector2i(1289, 0), Vector2i(1049, 0), Vector2i(809, 0)]
	assert_eq(moves.slice(4, 11), slide, "the slide")
	assert_eq(moves[11], Vector2i(691, 52), "then he carries 696 on, less air friction, and gravity starts")
	# Fully stale.
	f = _alone()
	f.spawn(240, -40)
	f.dodge_stale = 5
	var x := f.x
	_step([_in(SH, 127, 0)])
	for k in 10:
		_step()
	assert_eq([f.x - x, f.vx], [-3840 + 7133, 464], "the pull, then a slide of 7133 that hands on 464")
	# Landing.
	for c in [[127, 127, 1071], [0, 127, 0]]:
		f = _alone()
		f.spawn(240, 199)
		_step([_in(SH, c[0], c[1])])
		assert_eq([f.state, f.dodged], [S.AIR_DODGE, 2])
		for k in 5:
			_step()
		assert_eq([f.state, f.land_lag, f.vx], [S.LANDING, 19, c[2]], "(%d, %d): lands on state_frame 5" % [c[0], c[1]])
	f = _alone()
	f.spawn(240, 196)
	_step([_in(SH)])
	assert_eq([f.state, f.dodged], [S.AIR_DODGE, 1])
	for k in 20:
		if f.state != S.AIR_DODGE:
			break
		_step()
	assert_eq([f.state, f.land_lag], [S.LANDING, 10], "a neutral air dodge")


func test_directional_air_dodge_grabs_a_ledge_from_frame_25() -> void:
	# Toward the stage from 40 px off the left ledge, 18 px below its top: in the grab box long before state_frame 24.
	var f := _alone(100)
	f.spawn(40, 218)
	f.facing = 1
	_step([_in(SH, 127, 0)])
	assert_eq([f.state, f.dodged], [S.AIR_DODGE, 2])
	var last := 0
	for k in 40:
		_step()
		if f.state != S.AIR_DODGE:
			break
		last = f.state_frame
		if last >= 15:
			assert_true(_in_grab_box(f), "state_frame %d: the grab test would pass" % last)
	assert_eq(last, 23, "the last AIR_DODGE frame")
	assert_eq(f.state, S.LEDGE_HANG, "a grab on state_frame 24")
	# Neutral, falling into the box near the dodge's end: no grab until it is over.
	f = _alone(100)
	f.spawn(80, 83)
	f.facing = 1
	_step([_in(SH)])
	assert_eq([f.state, f.dodged], [S.AIR_DODGE, 1])
	var inside := 0
	last = 0
	for k in 70:
		_step()
		if f.state != S.AIR_DODGE:
			break
		last = f.state_frame
		if _in_grab_box(f):
			inside += 1
	assert_gt(inside, 0, "in the box during the dodge")
	assert_eq(last, 46, "the whole neutral air dodge")
	assert_eq(f.state, S.LEDGE_HANG, "a grab on the step it ends")


func test_directional_air_dodge_distance_per_direction() -> void:
	# From 240 px over the stage, each way (sub-px right and up): where the slide ends after state_frame 10, and the
	# step he is free again, with where he is then. Sideways goes about Ultimate's 164 px by then (research 03's model).
	# [stick x, stick y, after state_frame 10, the free step, there]
	for c in [[127, 0, Vector2i(6863, 0), 79, Vector2i(42812, -54756)],
			[90, -90, Vector2i(4852, 4852), 91, Vector2i(28099, -50108)],
			[0, -127, Vector2i(0, 6863), 103, Vector2i(0, -53137)],
			[-90, -90, Vector2i(-4852, 4852), 91, Vector2i(-28099, -50108)],
			[-127, 0, Vector2i(-6863, 0), 79, Vector2i(-42812, -54756)],
			[-90, 90, Vector2i(-4852, -4852), 72, Vector2i(-25591, -59252)],
			[0, 127, Vector2i(0, -6863), 64, Vector2i(0, -55163)],
			[90, 90, Vector2i(4852, -4852), 72, Vector2i(25591, -59252)]]:
		var f := _alone()
		f.spawn(240, -40)
		var x0 := f.x
		var y0 := f.y
		_step([_in(SH, c[0], c[1])])
		for k in 10:
			_step()
		var label := "stick (%d, %d)" % [c[0], c[1]]
		assert_eq(Vector2i(f.x - x0, y0 - f.y), c[2], label + ": after the slide")
		var free := 0
		for k in range(11, 130):
			_step()
			if f.state != S.AIR_DODGE:
				free = k
				break
		assert_eq([free, f.state, Vector2i(f.x - x0, y0 - f.y)], [c[3], S.AIR, c[4]], label + ": free again")


func test_directional_air_dodge_has_no_gravity_until_its_slide_ends() -> void:
	# Straight up: the pull down and the slide up move by themselves alone; then he rises on the 696 the slide hands on
	# while gravity slows it, to Ultimate's top of about 43 px on state_frame 23 (research 03's model).
	var f := _alone()
	f.spawn(240, -40)
	var y0 := f.y
	var ups: Array[int] = []
	var top := 0
	var input := _in(SH, 0, -127)
	for k in 26:
		var was := f.y
		_step([input])
		input = N
		ups.append(was - f.y)
		if y0 - f.y > top:
			top = y0 - f.y
	assert_eq(ups.slice(0, 11), [-1680, -1200, -720, -240, 2249, 2009, 1769, 1529, 1289, 1049, 809] as Array[int], "the pull and the slide")
	assert_eq(ups.slice(11), [644, 592, 540, 488, 436, 384, 332, 280, 228, 176, 124, 72, 20, -32, -84] as Array[int], "then the 696 under gravity")
	assert_eq(top, 11179, "the top: 43.7 px")


func test_directional_air_dodge_carries_its_end_speed() -> void:
	# Sideways, the stick held back from state_frame 11: only air friction slows the 696 he carries until state_frame 23,
	# and the stick drifts him from 24 (air acceleration 42 a frame against his way).
	var f := _alone()
	f.spawn(240, -40)
	_step([_in(SH, 127, 0)])
	var moves: Array[int] = []
	for k in range(1, 28):
		var was := f.x
		_step([_in(0, -127) if k >= 11 else N])
		if k >= 11:
			moves.append(f.x - was)
	assert_eq(moves.slice(0, 13), [691, 686, 681, 676, 671, 666, 661, 656, 651, 646, 641, 636, 631] as Array[int], "state_frame 11 to 23")
	assert_eq(moves.slice(13), [589, 547, 505, 463] as Array[int], "drift from state_frame 24")
	assert_eq(f.state, S.AIR_DODGE)


func test_a_waveland_after_the_slide_keeps_the_speed_it_carried() -> void:
	# Sideways from 50 px over the stage: he lands on state_frame 33 still dodging, keeps 85 % of the 581 he carried
	# and slides on along the ground.
	var f := _alone()
	f.spawn(240, 150)
	_step([_in(SH, 127, 0)])
	for k in 40:
		_step()
		if f.state != S.AIR_DODGE:
			break
	assert_eq([f.state, f.land_lag, f.vx], [S.LANDING, 15, 581 * 85 / 100], "the landing")
	var x := f.x
	for k in 20:
		_step()
	assert_eq([f.state, f.vx, f.x - x], [S.IDLE, 0, 1964], "the slide: 7.7 px")


func test_a_dodge_that_lands_in_its_wind_up_slides_the_way_the_stick_points() -> void:
	# Up and forward from 1 px over the stage: the 15 px wind-up takes him down on its first step. He wavelands the way
	# the stick points, never back along the wind-up (the dodge review's probe: 38.8 px backward).
	var f := _alone()
	f.spawn(240, 199)
	var x := f.x
	_step([_in(SH, 90, -90)])
	assert_eq([f.state, f.vx], [S.LANDING, Fighter.WAVELAND_MAX], "the landing: the waveland's cap, forward")
	for k in 30:
		_step()
	assert_gt(f.x, x, "he slid forward")


func test_a_neutral_air_dodge_drifts_from_frame_20() -> void:
	# It keeps the speed it started with, then drifts and slows as in AIR from state_frame 19 (research 03).
	# [vx at the start, the stick from the second step, vx after state_frame 17 to 22]
	for c in [[0, 127, [0, 0, 42, 84, 126, 168]], [647, 0, [647, 647, 642, 637, 632, 627]]]:
		var f := _alone()
		f.spawn(240, -40)
		f.vx = c[0]
		_step([_in(SH)])
		assert_eq([f.state, f.dodged], [S.AIR_DODGE, 1])
		var speeds: Array[int] = []
		for k in range(1, 23):
			_step([_in(0, c[1])])
			if k >= 17:
				speeds.append(f.vx)
		assert_eq(speeds, c[2] as Array[int], "starting at %d, the stick at %d" % [c[0], c[1]])


func test_a_dash_shield_rolls() -> void:
	for k in 7:
		var f := _alone(150, 1)
		for j in k:
			_step([_in(0, 127)])
		if k > 0:
			assert_eq([f.state, f.state_frame], [S.DASH, k - 1])
		_step([_in(SH, 127)])
		if k <= 4:
			assert_eq([f.state, f.state_frame, f.facing], [S.ROLL_F, 0, 1], "Shield on DASH's state_frame %d" % k)
		else:
			assert_eq([f.state, f.state_frame], [S.DASH, k], "Shield on DASH's state_frame %d: no shield" % k)


## A review case (MVP §2.3 "one flick never gives two actions", §2.4 "RUN gives the shield first"): the dash used the
## flick, so Shield out of the run with the stick still held, or as the dash ends with the stick let go, is a shield.
func test_the_dash_flick_gives_no_roll_later() -> void:
	for dir in [1, -1]:
		var f := _alone(240, 1)
		for k in 20:
			_step([_in(0, 127 * dir)])
		assert_eq([f.state, f.facing], [S.RUN, dir], "a dash, then a run")
		for k in 12:
			_step([_in(SH, 127 * dir)])
			assert_eq(f.state, S.SHIELD, "Shield out of the run, step %d, the stick held %d" % [k, dir])
	var g := _alone(150, 1)
	while not (g.state == S.DASH and g.state_frame == sim.tuning.dash_frames - 1):
		_step([_in(0, 127)])
	_step([_in(SH)])
	assert_eq(g.state, S.SHIELD, "the stick let go and Shield held as the dash ends")


## A review case (MVP §4.7.3 rule 4, "Each acts on that step"): the step a dash turns into a run raises a held shield.
func test_a_dash_ending_in_a_run_raises_the_shield_that_step() -> void:
	var f := _alone(150, 1)
	while not (f.state == S.DASH and f.state_frame == sim.tuning.dash_frames - 1):
		_step([_in(0, 127)])
	_step([_in(SH, 127)])
	assert_eq([f.state, f.state_frame], [S.SHIELD, 0])


## A review case (MVP §4.7.2 "At turn_frames: IDLE, acting on that step"): rolls unlock on the step TURN ends.
func test_turn_unlocks_the_rolls_on_its_last_step() -> void:
	var f := _alone(240, 1)
	_step([_in(0, -30)])
	assert_eq([f.state, f.state_frame, f.facing], [S.TURN, 0, -1])
	while f.state_frame < sim.tuning.turn_frames - 2:
		_step([_in(0, -30)])
	_step()  # the stick at rest on state_frame turn_frames - 1, so the next push is a fresh flick
	assert_eq([f.state, f.state_frame], [S.TURN, sim.tuning.turn_frames - 1])
	_step([_in(SH, -127)])
	assert_eq([f.state, f.facing], [S.ROLL_F, -1], "Shield and a flick on the step TURN ends")


## An extra case (MVP §2.4, §4.4): Shield with a back flick rolls back out of a dash and out of a run turnaround (back
## from the new facing there); TURN locks the rolls but not the spot dodge.
func test_back_rolls_and_the_turn_lock() -> void:
	var f := _alone(150, 1)
	_step([_in(0, 127)])
	_step([_in(0, 127)])
	assert_eq([f.state, f.state_frame], [S.DASH, 1])
	_step([_in(SH, -127)])
	assert_eq([f.state, f.facing], [S.ROLL_B, 1], "Shield and a back flick on DASH's state_frame 2")
	assert_lt(f.vx, 0, "rolling away from the dash")
	f = _alone(150, 1)
	for k in 15:
		_step([_in(0, 127)])
	_step([_in(0, -127)])
	assert_eq([f.state, f.facing], [S.RUN_TURN, -1])
	_step([_in(SH, -127)])
	assert_eq(f.state, S.RUN_TURN, "Shield alone does nothing")
	_step([_in(SH, 127)])
	assert_eq([f.state, f.facing], [S.ROLL_B, -1], "Shield and a flick back the old way")
	assert_gt(f.vx, 0)
	for c in [[Vector2i(-127, 0), S.SHIELD], [Vector2i(0, 127), S.SPOT_DODGE]]:
		f = _alone(240, 1)
		_step([_in(0, -30)])
		assert_eq([f.state, f.facing], [S.TURN, -1])
		_step([_in(SH, c[0].x, c[0].y)])
		assert_eq(f.state, c[1], "TURN, Shield and a flick %s" % c[0])


func test_jump_out_of_shield() -> void:
	var f := _alone()
	for k in 4:
		_step([_in(SH)])
	assert_eq(f.state, S.SHIELD)
	_step([_in(SH | InputFrame.JUMP)])
	assert_eq(f.state, S.JUMPSQUAT, "a Jump press in SHIELD")
	f = _alone()
	for k in 4:
		_step([_in(SH)])
	_step()
	assert_eq([f.state, f.state_frame], [S.SHIELD_DROP, 0])
	for k in 4:
		_step()
	_step([_in(InputFrame.JUMP)])
	assert_eq(f.state, S.JUMPSQUAT, "a Jump press on SHIELD_DROP's state_frame 5")
	f = _alone()
	for k in 4:
		_step([_in(SH)])
	_step([_in(SH | InputFrame.JUMP | InputFrame.ATTACK)])
	assert_eq(f.state, S.JUMPSQUAT)
	for k in 3:
		_step([_in(SH)])
	assert_eq([f.state, f.short_hop], [S.AIR_ATTACK, 1], "Jump and Attack together: a short-hop aerial")
	assert_eq(Moves.NAMES[f.move] if f.move >= 0 else "", "nair")


func test_up_smash_out_of_shield() -> void:
	var f := _alone()
	for k in 4:
		_step([_in(SH)])
	_step([_in(SH | InputFrame.ATTACK, 0, -127)])
	assert_eq([f.state, Moves.NAMES[f.move] if f.move >= 0 else ""], [S.ATTACK, "usmash"], "in SHIELD")
	f = _alone()
	for k in 4:
		_step([_in(SH)])
	for k in 5:
		_step()
	assert_eq([f.state, f.state_frame], [S.SHIELD_DROP, 4])
	_step([_in(InputFrame.ATTACK, 0, -127)])
	assert_eq([f.state, Moves.NAMES[f.move] if f.move >= 0 else ""], [S.ATTACK, "usmash"], "on SHIELD_DROP's 5")
	f = _alone()
	for k in 4:
		_step([_in(SH)])
	_step([_in(SH | InputFrame.ATTACK)])
	assert_eq([f.state, f.state_frame, f.grab_kind], [S.GRAB, 0, 0], "a plain Attack press is a shield grab (research [04] 1.1)")
	assert_eq(f.buffer & 15, Fighter.NO_PRESS, "its press is used up")


func test_a_grab_press_in_shieldstun_is_the_shield_grab_with_shield_let_go() -> void:
	var came := {}
	for button: int in [InputFrame.ATTACK, InputFrame.GRAB]:
		var t := _defence()
		assert_eq(_block().get("type"), "shield_hit")
		while not (t.state == S.SHIELD_STUN and t.stun <= 1 and t.hitlag == 0):
			_step([N, SH])
		_step([N, SH | button])  # pressed on the stun's last frame, then the shield let go
		came[button] = -1
		for k in Fighter.SHIELD_GRAB_WAIT + 4:
			_step()
			assert_ne(t.state, S.SHIELD_DROP, "%d: the waiting press keeps the shield up (MVP 2.4 rule 4)" % button)
			if t.state == S.GRAB:
				came[button] = k
				break
	assert_ne(came[InputFrame.GRAB], -1, "the Grab press is the shield grab")
	assert_eq(came[InputFrame.GRAB], came[InputFrame.ATTACK], "on the same first free frame as an Attack press")


func test_a_hit_that_misses_the_bubble_hits_the_body() -> void:
	for full in [false, true]:
		var t := _defence()
		_step([N, SH])
		_set_into(0, "dtilt")
		for k in 12:
			if not full:
				t.shield_hp = 1000 + sim.tuning.shield_drain
			_step([N, SH])
			if not sim.events.is_empty():
				break
		if full:
			assert_eq([_events("shield_hit").size(), _hits()], [1, 0], "a full shield blocks it")
		else:
			assert_eq(t.shield_circle().z, 4 * SUB, "radius 4 px")
			assert_eq([_events("shield_hit").size(), _hits()], [0, 1], "a hit on the feet")
			assert_true(t.state == S.HITSTUN or t.state == S.TUMBLE)


func test_the_shield_tilts_but_not_in_shieldstun() -> void:
	var t := _defence()
	for k in 3:
		_step([N, _in(SH)])
	for k in 5:
		_step([N, _in(SH, 60)])
	_step([N, _in(SH, 127)])
	assert_eq([t.state, t.tilt_x, t.tilt_y], [S.SHIELD, 2048, 0], "no flick, no roll")
	assert_eq(t.shield_circle().x, t.x + 2048)
	assert_eq(_block("ftilt", _in(SH, 127)).get("type"), "shield_hit")
	var left: Array[int] = [_in(SH)]
	for k in 5:
		left.append(_in(SH, -60))
	var k := 0
	while k < 40:
		_step([N, left[k] if k < left.size() else _in(SH, -127)])
		k += 1
		if t.state != S.SHIELD_STUN:
			break
		assert_eq(t.tilt_x, 2048, "shieldstun, step %d" % k)
	assert_eq([t.state, t.tilt_x], [S.SHIELD, -2048], "the step SHIELD_STUN ends")


func test_a_locked_shield_only_tilts() -> void:
	# [held with Shield, the stick's push, TAP_JUMP]
	for c in [[InputFrame.SPECIAL, Vector2i(127, 0), false],  # not Grab: Grab in the shield is the shield grab
			[InputFrame.SPECIAL, Vector2i(0, -127), true], [0, Vector2i(127, 0), false]]:
		var t := _defence(100, 240)
		t.facing = 1
		var held: int = SH | c[0]
		for k in 10:
			_step([N, _in(held, 0, 0, InputFrame.C_NONE, c[2])])
		var push: int = _in(held, c[1].x, c[1].y, InputFrame.C_NONE, c[2])
		_step([N, push])
		if c[0] == 0:
			assert_eq(t.state, S.ROLL_F, "(d) Shield alone: a roll")
			continue
		var at := "held %d, stick %s" % [c[0], c[1]]
		assert_eq([t.state, t.tilt_x, t.tilt_y], [S.SHIELD, c[1].x * 2048 / 127, c[1].y * 2048 / 127], at)
		_step([N, push])
		assert_eq(t.state, S.SHIELD, at + ", the next step")


## A review case (the full audit's DEFENCE-3): a flick made under the lock does not wait for the lock to open (MVP
## §2.4: the stick then only tilts, "no dodge flick"). Special let go with Shield and the stick still held, in the
## shield or in shieldstun: no roll, the shield stays.
func test_a_flick_under_the_lock_does_not_roll_when_the_lock_opens() -> void:
	for stunned: bool in [false, true]:
		var t := _defence(100, 240)
		t.facing = 1
		var states: Array[int] = []
		for k in 6:
			_step([N, _in(SH | InputFrame.SPECIAL)])
		if stunned:
			t.block(12, 0)  # a blocked hit, as the Sim calls it
		for k in 6:
			_step([N, _in(SH | InputFrame.SPECIAL, 127, 0)])  # the flick, locked
		for k in 20:
			_step([N, _in(SH, 127, 0)])  # the lock opens; in the second run the shieldstun ends 6 steps later
			states.append(t.state)
		assert_false(states.has(S.ROLL_F), "no roll when the lock opens (in shieldstun: %s)" % stunned)
		assert_eq([t.state, t.tilt_x], [S.SHIELD, 2048], "the shield, tilted")


func test_the_right_stick_dodges_out_of_shield() -> void:
	for c in [[InputFrame.C_RIGHT, S.ROLL_F], [InputFrame.C_LEFT, S.ROLL_B], [InputFrame.C_DOWN, S.SPOT_DODGE],
			[InputFrame.C_NONE, S.ROLL_F], [InputFrame.C_UP, S.ATTACK]]:
		var t := _defence(100, 240)
		t.facing = 1
		for k in 10:
			_step([N, SH])
		_step([N, _in(SH | InputFrame.SMASH, 0, 0, c[0])])
		assert_eq(t.state, S.SHIELD, "the press step, right stick %d" % c[0])
		_step([N, SH])
		assert_eq(t.state, c[1], "the next step, right stick %d" % c[0])
		if c[1] == S.ATTACK:
			assert_eq(Moves.NAMES[t.move] if t.move >= 0 else "", "usmash")


func test_the_attacker_is_pushed_back_by_a_blocked_hit() -> void:
	var t := _defence()
	var a: Fighter = sim.fighters[0]
	var e := _block()
	assert_eq(e.get("type"), "shield_hit")
	if e.is_empty():
		return
	var push: int = -(e.damage * 214 / 10000 + 13)
	assert_eq(a.rebound, push, "A, on the left, is pushed left")
	var x := a.x
	while a.hitlag > 0:
		_step([N, SH])
	assert_eq([a.x, a.rebound], [x, push], "frozen")
	var rebounds: Array[int] = [push]
	for k in 6:
		var was := a.x
		var before := a.rebound
		_step([N, SH])
		assert_eq(a.x - was, a.vx + before, "step %d: own movement plus the rebound" % (k + 1))
		rebounds.append(a.rebound)
	assert_eq(rebounds, [push, push + 60, push + 120, push + 180, 0, 0, 0] as Array[int], "60 nearer 0 a step")


func test_ten_blocked_hits_let_a_dodge_cut_shieldstun() -> void:
	for guard in [8, 9]:
		var t := _defence()
		_step([N, SH])
		t.guard_hits = guard
		assert_eq(_block().get("type"), "shield_hit")
		assert_eq(t.guard_hits, guard + 1)
		var lag := t.hitlag
		var stun := t.stun
		var toward := _in(SH, -127)  # A is on the left, T faces him: a forward roll
		_step([N, SH])
		for k in lag - 1:
			_step([N, toward])  # the flick on frozen step 2, held
		if guard == 9:
			_step([N, toward])
			assert_eq([t.state, t.state_frame], [S.ROLL_F, 0], "(b) on the first step that is not frozen")
			for k in 15:
				assert_true(t.intangible(), "(b) state_frame %d" % t.state_frame)
				_step([N, toward])
		else:
			for k in stun:
				_step([N, toward])
				assert_eq(t.state, S.SHIELD_STUN, "(a) the roll waits")
			_step([N, toward])
			assert_eq(t.state, S.ROLL_F, "(a) when the shieldstun ends")


func test_shield_sdi_moves_sideways_without_a_wait() -> void:
	var t := _defence(215, 240)
	var a: Fighter = sim.fighters[0]
	assert_eq(_block("fsmash").get("type"), "shield_hit")
	assert_eq([a.hitlag, t.hitlag], [10, 10])
	var ax := a.x
	var y := t.y
	var moves: Array[Vector2i] = []
	for k in range(1, 11):
		var was := t.x
		_step([N, _in(SH, 127) if k % 2 == 1 else _in(SH)])
		if t.x != was:
			moves.append(Vector2i(k, t.x - was))
		assert_eq(t.y, y)
	var want: Array[Vector2i] = [Vector2i(2, 706), Vector2i(3, 706), Vector2i(5, 706), Vector2i(7, 706), Vector2i(9, 706)]
	assert_eq(moves, want, "+3530 in all")
	assert_eq(a.x, ax, "the attacker does not move")


func test_two_shield_hits_on_one_frame_keep_the_larger_shieldstun() -> void:
	var t := _defence(220, 240, 3)
	_place(2, 260, -1)
	for k in 3:
		_step([N, SH, N])
	_set_into(0, "jab1", 4)
	_set_into(2, "ftilt", 8)
	sim.fighters[0].hit_mask |= 1 << 2  # the jab and the ftilt would clank ([09]); this test is about the shield
	var hp := t.shield_hp
	_step([N, SH, N])
	var hits := _events("shield_hit")
	assert_eq(hits.size(), 2, "both on the shield")
	if hits.size() != 2:
		return
	assert_eq([hits[0].attacker, hits[1].attacker], [0, 2])
	assert_eq(hp - t.shield_hp, hits[0].damage * 119 / 100 + hits[1].damage * 119 / 100 + 150, "both, and the drain")
	assert_lt(Combat.shieldstun(hits[0].damage, Moves.Kind.JAB, sim.tuning), t.stun, "the jab's is smaller")
	assert_eq(t.stun, Combat.shieldstun(hits[1].damage, Moves.Kind.TILT, sim.tuning), "the ftilt's stun")
	assert_eq(t.vx, -Combat.shield_push(hits[1].damage, Moves.Kind.TILT, sim.tuning), "and its push, away from it")


func test_a_hit_attacker_gets_no_rebound() -> void:
	for swap in [false, true]:
		sim = Sim.new(3, 1, 9, Tuning.new(), Fixture.moves())
		var t := _place(1, 285, -1)
		t.state = S.SHIELD
		t.state_frame = 10
		var tilter: int = 0 if swap else 2
		var jabber: int = 2 if swap else 0
		_place(tilter, 240, 1)
		_set_into(tilter, "ftilt", 8)
		_place(jabber, 225, 1)
		_set_into(jabber, "jab1", 4)
		sim.fighters[tilter].hit_mask |= 1 << jabber  # no clank ([09]): the jab still hits him, from behind
		_step([N, SH, N])
		var at := "player %d's ftilt" % tilter
		var blocked := _events("shield_hit")
		var hits := _events("hit")
		assert_eq(blocked.size(), 1, at + ": on the shield")
		assert_eq(hits.size(), 1, at + ": and the jab hits its attacker")
		if blocked.size() == 1 and hits.size() == 1:
			assert_eq([blocked[0].attacker, hits[0].attacker, hits[0].target], [tilter, jabber, tilter], at)
		var f: Fighter = sim.fighters[tilter]
		assert_eq([f.state, f.rebound], [S.HITSTUN, 0], at)
		assert_eq(t.state, S.SHIELD_STUN, at)


## A review case: shield ties go by record order, so by player number (MVP §6.6, §13). One nair on two equal
## shields gives A the lower target's rebound; two equal nairs on one shield give T the lower attacker's push.
func test_shield_ties_go_by_player_number() -> void:
	for left in [0, 2]:
		for one_nair in [true, false]:
			sim = Sim.new(3, 1, 9, Tuning.new(), Fixture.moves())
			var gap: int = 15 if one_nair else 14
			_place(1, 240, 1)
			_place(left, 240 - gap, 1)
			_place(2 - left, 240 + gap, -1)
			var inputs: Array = []
			for i in 3:
				var g: Fighter = sim.fighters[i]
				if (i == 1) == one_nair:
					g.ground = -1
					g.y = 170 * SUB
					_set_into(i, "nair", 5)
					inputs.append(N)
				else:
					g.state = S.SHIELD
					g.state_frame = 10
					inputs.append(SH)
			_step(inputs)
			var at := "player %d on the left, %s" % [left, "one nair" if one_nair else "two nairs"]
			assert_eq(_events("shield_hit").size(), 2, at)
			var mid: Fighter = sim.fighters[1]
			assert_eq(signi(mid.rebound if one_nair else mid.vx), 1 if left == 0 else -1, at)


func test_the_shield_does_not_slide_off_an_edge() -> void:
	var t := _defence(363, 388)
	assert_eq(_block("fsmash").get("type"), "shield_hit")
	assert_eq(t.vx, Combat.shield_push(15750, Moves.Kind.SMASH, sim.tuning), "pushed toward the edge")
	var steps := 0
	while t.state == S.SHIELD_STUN and steps < 40:
		_step([N, SH])
		steps += 1
		assert_eq(t.ground, 0)
	assert_gt(steps, t.hitlag)
	assert_eq(t.x, sim.stage.floor_right, "on the edge")


## A review case: the hit that breaks the shield gives no SDI in its freeze (our pick: he no longer shields, and
## shield SDI is a shieldstun rule, §6.6), so a tapped stick cannot carry him off the stage from 4 px inside its edge.
func test_a_broken_shield_has_no_sdi() -> void:
	var t := _defence(361, 386)
	_step([N, SH])
	_set_into(0, "fsmash")
	for k in 20:
		t.shield_hp = 1000 + sim.tuning.shield_drain
		_step([N, SH])
		if not sim.events.is_empty():
			break
	assert_eq(_events("shield_break").size(), 1)
	var saved := sim.save_state()
	var ends: Array = []
	for tap in [true, false]:  # the taps change nothing: the same flight as with the stick at rest
		sim.load_state(saved)
		t = sim.fighters[1]
		var x := t.x
		var k := 0
		while t.hitlag > 0:
			_step([N, _in(0, 127 if tap and k % 2 == 0 else 0)])
			k += 1
			assert_eq(t.x, x, "frozen step %d: no SDI" % k)
		var kos := 0
		for j in 100:
			_step()
			kos += _events("ko").size()
		ends.append([kos, t.state, t.x])
	assert_eq(ends[0], ends[1], "tapped or not, the same flight")


## Decision 90: the breaking hit's push carries him through the pop, so a break at the edge can take him off it (he
## falls to the blast line); with no push he lands where he broke. The Sim passes the push (see the sg note); here
## it is the push of the fixture fsmash that breaks shields in the test above.
func test_a_shield_break_at_the_edge_can_carry_him_off() -> void:
	var ends: Array = []
	for pushed in [false, true]:
		var t := _alone(240, -1)
		t.x = sim.stage.floor_right - 4 * SUB
		t.break_shield(Combat.shield_push(15750, Moves.Kind.SMASH, sim.tuning) if pushed else 0)  # the fixture fsmash's push
		var kos := 0
		for j in 200:
			_step()
			kos += _events("ko").size()
			if t.state != S.SHIELD_BREAK:
				break
		ends.append([kos > 0 or t.y > sim.stage.floor_y, t.state])
	assert_eq(ends[0], [false, S.BREAK_DOWN], "no push: he lands on the stage")
	assert_eq(ends[1][0], true, "pushed at the edge: carried off")


# --- lying (§6.6) ---

func test_a_lying_fighter_is_locked_twice_then_hit_normally() -> void:
	var held := InputFrame.pack(InputFrame.ATTACK, 0, 0)
	for third: bool in [true, false]:
		var t := _setup(_low(["jab1", "jab2", "jab3"]), 220, 1)
		var a: Fighter = sim.fighters[0]
		_set_into(0, "jab1")
		var seen: Array = []
		var stop := false
		for k in 120:
			stop = stop or (not third and a.move == Moves.id_of("jab2"))
			sim.step(PackedInt32Array([N if stop or k % 2 == 1 else held, N]))  # tapped: jab3 needs a fresh press (decision 77)
			if _hits() > 0:
				seen.append([Moves.NAMES[a.move], t.state, t.locks, t.ground, t.state_frame])
				if seen.size() == 1:
					assert_eq(t.stun, sim.tuning.down_frames, "jab1 lands on KNOCKDOWN's state_frame 10, in the bound: the timer has not started")
			if not third and seen.size() == 2 and t.state != S.DOWN_DAMAGE:
				break
		assert_eq(seen.slice(0, 2), [["jab1", S.DOWN_DAMAGE, 1, 0, 0], ["jab2", S.DOWN_DAMAGE, 2, 0, 0]], "two locks")
		if third:
			assert_eq(seen.size(), 3, "jab3 connects")
			if seen.size() == 3:
				assert_true(seen[2][1] == S.HITSTUN or seen[2][1] == S.TUMBLE, "jab3 is a normal hit: %s" % [seen[2]])
		else:
			assert_eq(seen.size(), 2)
			assert_eq([t.state, t.state_frame], [S.KNOCKDOWN, Fighter.DOWN_BOUND], "DOWN_DAMAGE ends lying")


func test_a_strong_flat_hit_on_a_lying_fighter_launches_at_32() -> void:
	var moves := _low(["fsmash"], {"angle": 0})
	var t0 := Tuning.new()
	var h: Moves.Hitbox = moves.get_move(Moves.id_of("fsmash")).hitboxes[0]
	var b := Combat.charged(h.damage, 0, false, t0)
	var p: int = 150000 + Combat.staled(b, Combat.FRESH)
	var kb := Combat.knockback(p, Combat.kb_damage(b, Combat.FRESH), h.kbg, h.bkb, false, Combat.rage(0), t0)
	assert_true(kb >= 120000, "KB %d" % kb)
	for facing: int in [1, -1]:
		var t := _setup(moves, 240 - 25 * facing, facing)
		t.percent = 150000
		_set_into(0, "fsmash")
		for k in 30:
			sim.step(PackedInt32Array([N, N]))
			if _hits() > 0:
				break
		assert_eq([t.state, t.ground, t.kb_angle], [S.TUMBLE, -1, 3200 if facing == 1 else 14800], "A facing %d" % facing)


## Decision 90 through the Sim: a fixture fsmash that breaks the shield at the edge carries him off.
func test_a_breaking_hit_at_the_edge_carries_him_off() -> void:
	var t := _defence(363, 388)
	_step([N, SH])
	_set_into(0, "fsmash")
	for k in 20:
		t.shield_hp = 1000 + sim.tuning.shield_drain
		_step([N, SH])
		if not sim.events.is_empty():
			break
	assert_eq(_events("shield_break").size(), 1)
	assert_gt(t.kb_speed, 0, "the push rides the pop")
	var kos := 0
	for j in 400:
		_step()
		kos += _events("ko").size()
	assert_eq(kos, 1, "carried off the edge to the blast line")


## Wave1 review #1: a Grab pressed in shieldstun, then Jump, is a jump out of shield on the first free frame. The
## 4-frame catch wait holds back only the grab (research [04] 1.1).
func test_a_grab_in_shieldstun_does_not_swallow_a_jump_out_of_shield() -> void:
	var t := _defence()
	assert_eq(_block().get("type"), "shield_hit")
	while not (t.state == S.SHIELD_STUN and t.stun <= 4 and t.hitlag == 0):
		_step([N, SH])
	_step([N, SH | InputFrame.GRAB])
	_step([N, SH])
	_step([N, SH | InputFrame.JUMP])
	for k in 10:
		if t.state != S.SHIELD_STUN:
			break
		_step([N, SH])
	assert_eq(t.state, S.JUMPSQUAT, "the jump, not a held shield and a late grab")


## Boxes-input review #3: a tap up made under the shield lock (Special held) does not jump when the lock opens, as a
## sideways flick does not roll (MVP §2.4).
func test_a_tap_up_under_the_lock_does_not_jump_when_it_opens() -> void:
	for wait: int in [2, 6]:
		var t := _defence(100, 240)
		for k in 6:
			_step([N, _in(SH | InputFrame.SPECIAL, 0, 0, InputFrame.C_NONE, true)])
		for k in 2:
			_step([N, _in(SH | InputFrame.SPECIAL, 0, -127, InputFrame.C_NONE, true)])
		for k in wait:
			_step([N, _in(SH | InputFrame.SPECIAL, 0, 0, InputFrame.C_NONE, true)])
		for k in 6:
			_step([N, _in(SH, 0, 0, InputFrame.C_NONE, true)])
			assert_eq(t.state, S.SHIELD, "Special let go %d frames after the tap, step %d" % [wait, k])
