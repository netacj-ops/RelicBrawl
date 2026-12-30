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
	assert_eq(a.stun, (9450 + 4000) * 15 / 8000, "floor((d + 4) x 15/8) for a fresh 9 % hit (x1.05, 9.45 %): 25 (attack audit #45)")
	assert_eq(a.hitlag, t.hitlag, "one freeze for both")
	for k in a.hitlag + a.stun + 2:
		_step()
	assert_eq([a.state, t.state], [S.IDLE, S.IDLE], "then both act")


func test_aerials_never_clank() -> void:
	var t := _setup(250)
	var a: Fighter = sim.fighters[0]
	_attack(a, "ftilt")
	_attack(t, "nair")
	t.state = S.AIR_ATTACK
	t.ground = -1  # really in the air, so his nair comes out (attack audit #43)
	t.y -= 12 * Fighter.SUB
	t.vy = 0
	var hits := 0
	for k in 20:
		_step()
		assert_false(_seen("clank"))
		for e in sim.events:
			hits += 1 if e.type == "hit" else 0
	assert_gt(hits, 0, "the boxes met and hit: no clank")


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
	assert_eq(t.stool_wait, 0)


## A over T's head, in the air, falling no faster than 0, his air jump spent.
func _over(t: Fighter, up_px: int) -> Fighter:
	var a: Fighter = sim.fighters[0]
	a.x = t.x
	a.y = t.y - up_px * Fighter.SUB
	a.ground = -1
	a.state = S.AIR
	a.vy = 0
	a.jumps_left = 0
	return a


## Attack audit #7, #8, #9 and #14: a launch still flying is never cancelled by a footstool; no footstool off a
## ledge-hanging fighter; the box sits on his body's real top (12 px up when he lies down); a tap jump footstools too.
func test_footstool_spares_a_launch_and_a_ledge_and_takes_the_real_head_and_a_tap_jump() -> void:
	var t := _setup()
	t.ground = -1
	t.state = S.TUMBLE
	t.state_frame = 5
	t.y -= 30 * Fighter.SUB
	t.stun = 40
	t.kb_speed = 2400
	_over(t, 44)
	_step(InputFrame.NEUTRAL | InputFrame.JUMP)
	assert_true(_seen("footstool"), "he still jumps off")
	assert_eq(t.state, S.TUMBLE, "the launch flies on")
	assert_gt(t.kb_speed, 0)
	t = _setup()
	t.ground = -1
	t.state = S.LEDGE_HANG
	_over(t, 44)
	_step(InputFrame.NEUTRAL | InputFrame.JUMP)
	assert_false(_seen("footstool"), "not off a ledge-hanging head")
	t = _setup()
	t.state = S.KNOCKDOWN
	t.stun = 60
	_over(t, 44)
	_step(InputFrame.NEUTRAL | InputFrame.JUMP)
	assert_false(_seen("footstool"), "44 px over a lying fighter: clear of his body")
	t = _setup()
	t.state = S.KNOCKDOWN
	t.stun = 60
	_over(t, 16)
	_step(InputFrame.NEUTRAL | InputFrame.JUMP)
	assert_true(_seen("footstool"), "on his lying body's top")
	t = _setup()
	var a := _over(t, 44)
	var flick := InputFrame.pack(0, 0, -127, InputFrame.C_NONE, true)
	_step(InputFrame.pack(0, 0, 0, InputFrame.C_NONE, true))
	_over(t, 44)
	_step(flick)
	assert_true(_seen("footstool"), "a tap jump over his head")
	assert_eq(a.jumps_left, 0)


## Attack audit #5, #12 and #45: a clank one side wins. The jab rebounds, the fsmash goes on, both freeze for the same
## time, and the winner's still-live box never hits the loser afterwards. No SDI in the freeze.
func test_the_clank_winner_goes_on_without_hitting_the_loser() -> void:
	var t := _setup(250)
	var a: Fighter = sim.fighters[0]
	_attack(a, "fsmash")
	a.state_frame = 13
	_attack(t, "jab1")
	t.state_frame = 3
	t.sdi_wait = 1  # as if a hit had armed it before
	_step()
	assert_true(_seen("clank"))
	assert_eq([a.state, t.state], [S.ATTACK, S.REBOUND], "15 % against 2.5 %: only the jab rebounds")
	assert_eq(a.hitlag, t.hitlag)
	var x: int = t.x
	_step(N, InputFrame.pack(0, 127, 0))
	assert_eq(t.x, x, "no SDI in a clank's freeze")
	for k in 40:
		_step()
	assert_eq(t.percent, 0, "the frozen fsmash never hit him")


## Random matches (100068): several boxes of two Knights' forward tilts meet at once, and the first in player order set the
## freeze: 16 or 17 frames. Every gap, one of them a few frames ahead, from both seats: the same freeze and rebound.
func test_a_clank_of_several_boxes_is_the_same_from_both_seats() -> void:
	var tuning := Tuning.from_file()
	var moves := Moves.from_file()
	var clanks := 0
	for gap in range(20, 72, 2):
		for ahead in [0, 2]:
			var seen: Array = []
			for first in 2:  # who starts first
				sim = Sim.new(2, 1, 9, tuning, moves, PackedStringArray(["knight", "knight"]))
				sim.start_left = 0
				for i in 2:
					var f: Fighter = sim.fighters[i]
					f.x = (sim.stage.floor_left + sim.stage.floor_right) / 2 + (i * 2 - 1) * gap * Fighter.SUB / 2
					f.y = sim.stage.floor_y
					f.ground = 0
					f.facing = 1 - i * 2
					_attack(f, "ftilt")
					f.stale = 0 if i == first else Moves.id_of("ftilt") + 1  # one tilt is staler: which box counts shows in the freeze
					f.state_frame = ahead - 1 if i == first else -1
				for k in 16:
					_step()
					if _seen("clank"):
						clanks += 1
						seen.append([k, sim.fighters[first].hitlag, sim.fighters[1 - first].hitlag, sim.fighters[first].stun, sim.fighters[1 - first].stun])
						break
				if seen.size() <= first:
					seen.append([])
			assert_eq(seen[0], seen[1], "gap %d, %d frames ahead" % [gap, ahead])
	assert_gt(clanks, 10, "they met")


## Attack audit #6: three ftilts meet on one frame. Every pair clanks, whatever the ports: nobody is hit.
func test_a_three_way_clank_does_not_depend_on_ports() -> void:
	sim = Sim.new(3, 1, 9, Tuning.new(), Fixture.moves())
	for i in 3:
		var f: Fighter = sim.fighters[i]
		f.spawn([220, 250, 221][i], 200)
		f.ground = 0
		f.y = sim.stage.surface_y(0)
		f.facing = [1, -1, 1][i]
		_attack(f, "ftilt")
		f.state_frame = 7
	sim.step(PackedInt32Array([N, N, N]))
	var clanks := 0
	for e in sim.events:
		clanks += 1 if e.type == "clank" else 0
	assert_eq(clanks, 3)
	for i in 3:
		assert_eq(sim.fighters[i].percent, 0, "player %d" % i)


## Attack audit #46 and #47: the clank's loser still hits a bystander on the clank frame, and keeps the clank's freeze.
func test_a_clank_loser_still_hits_a_bystander() -> void:
	sim = Sim.new(3, 1, 9, Tuning.new(), Fixture.moves())
	for i in 3:
		var f: Fighter = sim.fighters[i]
		f.spawn([220, 250, 236][i], 200)
		f.ground = 0
		f.y = sim.stage.surface_y(0)
		f.state = S.IDLE
		f.facing = [1, -1, 1][i]
	var a: Fighter = sim.fighters[0]
	_attack(a, "jab1")
	a.state_frame = 3
	_attack(sim.fighters[1], "fsmash")
	sim.fighters[1].state_frame = 13
	sim.step(PackedInt32Array([N, N, N]))
	var a_hit_b := false
	for e in sim.events:
		a_hit_b = a_hit_b or (e.type == "hit" and e.attacker == 0 and e.target == 2)
	assert_true(_seen("clank"))
	assert_true(a_hit_b, "his jab still lands on the bystander that frame")
	assert_eq(a.state, S.REBOUND, "then he rebounds")
	assert_gte(a.hitlag, sim._clank_lag[0], "the clank's freeze is kept")


## Attack audit #48 and #52: an edge slip begun in a freeze shows its effect once; the footstool's fall slows in the air.
func test_edge_slip_effect_once_and_tread_fall_air_friction() -> void:
	var t := _setup()
	t.ground = -1
	t.y -= 60 * Fighter.SUB
	t.state = S.EDGE_SLIP
	t.state_frame = 0
	t.hitlag = 5
	var slips := 0
	for k in 8:
		_step()
		for e in sim.events:
			slips += 1 if e.type == "edge_slip" else 0
	assert_eq(slips, 1)
	t = _setup()
	t.ground = -1
	t.y -= 60 * Fighter.SUB
	t.state = S.TREAD_FALL
	t.state_frame = 0
	t.vx = 1000
	for k in 10:
		_step()
	assert_lt(t.vx, 1000, "air friction")



func test_no_footstool_for_16_frames_after_an_attack() -> void:
	for wait: int in [Fighter.STOOL_AFTER_ATTACK, 1]:  # the press comes on this frame before the end, and on it
		var t := _setup()
		var a := _over(t, 44)
		a.state = S.AIR_ATTACK
		a.move = Moves.id_of("nair")
		a._enter(S.AIR)
		assert_eq(a.stool_wait, -Fighter.STOOL_AFTER_ATTACK)
		a.stool_wait = -wait
		_step(InputFrame.NEUTRAL | InputFrame.JUMP)
		assert_eq(_seen("footstool"), wait == 1, "%d frames to go" % wait)
