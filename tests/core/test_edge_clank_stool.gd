extends GutTest
## Edge slip [06], clanks [09] and the footstool [07] 1.10. The owner: "add edge slip and clanks and footstool all
## with pixlefx". Fixture moves; A is player 0 at 220 px facing right, T player 1 at 240 facing left.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const S := Fighter.State
const N := InputFrame.NEUTRAL

var sim: Sim


func _setup(t_px := 240) -> Fighter:
	sim = Sim.new(2, 1, 9, Tuning.new(), Fixture.moves())
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn([220, t_px][i], 200)
		f.ground = 0
		f.y = sim.stage.surface_y(0)
		f.state = S.IDLE
		f.state_frame = 0
		f.facing = 1 if i == 0 else -1
	return sim.fighters[1]


func _step(a := N, t := N) -> void:
	sim.step(PackedInt32Array([a, t]))


func _seen(type: String) -> bool:
	for e in sim.events:
		if e.type == type:
			return true
	return false


func _attack(f: Fighter, move: String) -> void:
	f.state = S.ATTACK
	f.move = Moves.id_of(move)
	f.state_frame = -1
	f.hit_mask = 0


func test_equal_grounded_attacks_clank_and_both_rebound() -> void:
	var t := _setup(250)
	var a: Fighter = sim.fighters[0]
	_attack(a, "ftilt")
	_attack(t, "ftilt")
	var clanked := false
	for k in 20:
		_step()
		clanked = clanked or _seen("clank")
		if clanked:
			break
	assert_true(clanked, "two ftilts meet")
	assert_eq([a.state, t.state], [S.REBOUND, S.REBOUND])
	assert_eq([a.percent, t.percent], [0, 0], "nobody was hit")
	assert_eq(a.stun, t.stun, "one length for both: the stronger hit's")
	assert_true(a.stun >= 13 * 15 / 8 and a.stun <= Fighter.REBOUND_MAX, "floor((d + 4) x 15/8) for a 9 % hit")
	for k in a.hitlag + a.stun + 2:
		_step()
	assert_eq([a.state, t.state], [S.IDLE, S.IDLE], "then both act")


func test_aerials_never_clank() -> void:
	var t := _setup(250)
	var a: Fighter = sim.fighters[0]
	_attack(a, "ftilt")
	_attack(t, "ftilt")
	t.state = S.AIR_ATTACK
	t.move = Moves.id_of("nair")
	for k in 20:
		_step()
		assert_false(_seen("clank"))


func test_a_weak_hit_off_an_edge_with_his_back_to_it_is_an_edge_slip() -> void:
	var t := _setup()
	t.x = sim.stage.floor_left + 64
	t.facing = 1  # his back to the left edge
	t.state = S.HITSTUN
	t.stun = 10
	t.vx = -400
	var slipped := false
	for k in 5:
		_step()
		slipped = slipped or _seen("edge_slip")
	assert_true(slipped)
	assert_eq(t.state, S.EDGE_SLIP)
	assert_eq(t.stun, 0, "the slip takes over from the hitstun")
	for k in Fighter.EDGE_SLIP_FRAMES:
		_step()
	assert_ne(t.state, S.EDGE_SLIP, "it ends at 26 frames")


func test_facing_out_he_keeps_his_hitstun_in_the_air() -> void:
	var t := _setup()
	t.x = sim.stage.floor_left + 64
	t.facing = -1
	t.state = S.HITSTUN
	t.stun = 10
	t.vx = -400
	for k in 5:
		_step()
	assert_eq(t.state, S.HITSTUN)


func test_jump_over_a_head_is_a_footstool() -> void:
	var t := _setup()
	var a: Fighter = sim.fighters[0]
	a.x = t.x
	a.y = t.y - 44 * Fighter.SUB
	a.ground = -1
	a.state = S.AIR
	a.vy = 0
	a.jumps_left = 0
	_step(InputFrame.NEUTRAL | InputFrame.JUMP)
	assert_true(_seen("footstool"))
	assert_eq(t.state, S.STOOLED, "on the ground: frozen briefly")
	assert_lt(a.vy, 0, "he jumps although his air jump is spent")
	assert_eq(a.stool_wait, Fighter.STOOL_WAIT)


func test_a_footstool_in_the_air_sends_him_down_and_he_lies_down_if_he_lands() -> void:
	var t := _setup()
	var a: Fighter = sim.fighters[0]
	t.ground = -1
	t.state = S.AIR
	t.y -= 20 * Fighter.SUB
	t.vy = 0
	a.x = t.x
	a.y = t.y - 44 * Fighter.SUB
	a.ground = -1
	a.state = S.AIR
	a.vy = 0
	_step(InputFrame.NEUTRAL | InputFrame.JUMP)
	assert_eq(t.state, S.TREAD_FALL)
	assert_gt(t.vy, 0)
	for k in 30:
		_step()
		if t.ground >= 0:
			break
	assert_eq(t.state, S.KNOCKDOWN)


func test_an_attacking_fighter_is_not_moved_by_a_footstool() -> void:
	var t := _setup()
	var a: Fighter = sim.fighters[0]
	_attack(t, "jab1")
	a.x = t.x
	a.y = t.y - 44 * Fighter.SUB
	a.ground = -1
	a.state = S.AIR
	_step(InputFrame.NEUTRAL | InputFrame.JUMP)
	assert_true(_seen("footstool"), "the phantom footstool: he still jumps")
	assert_eq(t.state, S.ATTACK)


func test_save_and_load_carry_the_footstool_wait() -> void:
	var t := _setup()
	var a: Fighter = sim.fighters[0]
	a.stool_wait = 5
	var saved := sim.save_state()
	a.stool_wait = 0
	sim.load_state(saved)
	assert_eq(a.stool_wait, 5)
	assert_gt(t.x, 0)
