extends GutTest
## MVP §5, §6 and §10 (test_hits.gd): finding hits, hitlag, the launch and its start, hitstun and its cancel,
## bounces, DI, LSI and SDI, stacking, invincible targets, the top blast line and the hit maths, to the sub-pixel of
## §6.8. The fixture moves throughout.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const S := Fighter.State
const N := InputFrame.NEUTRAL
const SUB := Fighter.SUB

var sim: Sim


## n fighters, the fixture moves (or `moves`), Lives 9, all standing at their spawns.
func _setup(n: int = 2, moves: Moves = null) -> void:
	sim = Sim.new(n, 1, 9, Tuning.new(), moves if moves != null else Fixture.moves())
	for i in n:
		_stand(i, sim.stage.spawns_px[i].x)


## Fighter i standing on the main platform at x px ("set directly", MVP §10).
func _stand(i: int, px: int, facing: int = 1) -> Fighter:
	var f: Fighter = sim.fighters[i]
	f.spawn(px, 200)
	f.ground = 0
	f.state = S.IDLE
	f.state_frame = 0
	f.facing = facing
	return f


## The next step shows the move's frame `at` (MVP §10, "set into a move").
func _set_into(i: int, move_name: String, at: int = 0) -> void:
	var f: Fighter = sim.fighters[i]
	f.state = S.ATTACK if f.ground >= 0 else S.AIR_ATTACK
	f.move = Moves.id_of(move_name)
	f.state_frame = at - 1
	f.charge = 0
	f.hit_mask = 0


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


## Steps until a hit event, at most `limit` steps; returns the first one, or {}.
func _until_hit(limit: int = 60) -> Dictionary:
	for k in limit:
		_step()
		var hits := _events("hit")
		if not hits.is_empty():
			return hits[0]
	return {}


## A copy of the fixture with jab1's hitboxes replaced by `boxes` (other fields as today's id 0).
static func _jab1(boxes: Array) -> Moves:
	var data: Dictionary = Fixture.DATA.duplicate(true)
	var list: Array = []
	for b: Dictionary in boxes:
		var h: Dictionary = data.moves.jab1.hitboxes[0].duplicate(true)
		h.merge(b, true)
		list.append(h)
	data.moves.jab1.hitboxes = list
	var m := Moves.from_dict(data)
	assert(m.errors.is_empty(), str(m.errors))
	return m


## Example 2's hitbox (MVP §6.8), as jab1's only one.
static func _example_2_moves() -> Moves:
	return _jab1([{"damage": 25, "angle": 361, "bkb": 25, "kbg": 20}])


## Example 1 (MVP §6.8): fsmash id 0 from (215, 200) facing right on a victim standing at (240, 200) at 60 %.
## Steps to the hit and returns its event. A third fighter, if any, stands far away.
func _example_1(n: int = 2) -> Dictionary:
	_setup(n)
	sim.tuning.gravity = 47  # Example 1 is worked at the gravity and fall before the owner's "less floaty" (MVP §6)
	sim.tuning.fall_max = 846
	_stand(0, 215, 1)
	_stand(1, 240, -1)
	if n > 2:
		_stand(2, 100)
	sim.fighters[1].percent = 60000
	_set_into(0, "fsmash")
	return _until_hit(20)


# --- finding hits (§5) ---

func test_hit_lands_on_the_first_active_frame_only_in_reach() -> void:
	_setup()
	_stand(0, 200)
	_stand(1, 225, -1)
	_set_into(0, "ftilt")
	for k in 8:
		_step()
		assert_eq(_events("hit").size(), 0, "move frame %d" % k)
	_step()
	assert_eq(sim.fighters[0].state_frame, 8)
	assert_eq(_events("hit").size(), 1, "a hit on from (8)")
	_setup()
	_stand(0, 200)
	_stand(1, 260, -1)
	_set_into(0, "ftilt")
	var hits := 0
	for k in 30:
		_step()
		hits += _events("hit").size()
	assert_eq(hits, 0, "out of reach")


func test_one_hit_per_target_per_move() -> void:
	_setup()
	_stand(0, 215)
	_stand(1, 240, -1)
	_set_into(0, "fsmash")
	var hits := 0
	for k in 46 + 16:
		_step()
		hits += _events("hit").size()
	assert_eq(hits, 1, "fsmash's 4-frame hitbox hits once, though the victim stays in reach")
	_setup()
	var a := _stand(0, 220)
	_stand(1, 240, -1)
	_set_into(0, "jab1")
	var moves: Array[int] = []
	for k in 60:
		var press: bool = a.move == Moves.id_of("jab1") and a.state_frame == 7 and a.hitlag == 0
		_step([InputFrame.pack(InputFrame.ATTACK, 0, 0) if press else N])
		for e in _events("hit"):
			moves.append(e.move)
	assert_eq(moves, [Moves.id_of("jab1"), Moves.id_of("jab2")] as Array[int], "jab2 hits him again")


func test_lowest_hitbox_id_wins() -> void:
	_setup()
	_stand(0, 215)
	_stand(1, 240, -1)
	_set_into(0, "fsmash")
	_step()
	var boxes := sim.hitboxes(0)
	assert_eq(boxes.size(), 0)
	var e := _until_hit(20)
	var hurt: Array[PackedInt32Array] = sim.fighters[1].hurtboxes()
	assert_eq(e.n, 0, "the sweetspot")
	assert_eq(sim.fighters[1].percent, 18900, "15750 x 1.2")
	var both := 0
	for h in sim.hitboxes(0):
		for b in hurt:
			if Combat.touches(h, b):
				both += 1
				break
	assert_eq(both, 2, "both hitboxes touched him")


func test_a_glancing_blow_is_not_a_hit() -> void:
	_setup()
	var a := _stand(0, 200)
	var t := _stand(1, 240, -1)
	_set_into(0, "jab1", 4)
	t.x = a.x + 5632 + 3560
	_step()
	assert_eq(a.state_frame, 4)
	assert_eq(_events("hit").size(), 0, "3560 past the tip's centre: a glancing blow")
	assert_eq(a.hitlag, 0)
	assert_eq(t.hitlag, 0)
	assert_eq(a.hit_mask, 0)
	t.x = a.x + 5632 + 3456
	_step()
	var hits := _events("hit")
	assert_eq(hits.size(), 1, "3456 past it: a hit on frame 5")
	assert_eq(hits[0].n if not hits.is_empty() else -1, 1, "from id 1")


func test_a_hitbox_sweeps_between_frames() -> void:
	var cases := [
		[{"id": 0, "from": 4, "to": 4, "x": -40, "y": -24, "r": 2}, {"id": 0, "from": 5, "to": 5, "x": 40, "y": -24, "r": 2}],
		[{"id": 0, "from": 4, "to": 4, "x": -40, "y": -24, "r": 2}, {"id": 1, "from": 5, "to": 5, "x": 40, "y": -24, "r": 2}],
		[{"id": 0, "from": 4, "to": 4, "x": -40, "y": -24, "r": 2}, {"id": 0, "from": 5, "to": 5, "x": 40, "y": -24, "r": 2, "x2": 41, "y2": -24}],
	]
	for c in 3:
		_setup(2, _jab1(cases[c]))
		var a := _stand(0, 200)
		_stand(1, 220, -1)
		_set_into(0, "jab1", 4)
		_step()
		assert_eq(_events("hit").size(), 0, "case %d, frame 4" % c)
		_step()
		var hits := _events("hit")
		if c == 0:
			assert_eq(hits.size(), 1, "the sweep from -40 to 40 crosses him")
			if hits.size() == 1:
				assert_eq(hits[0].part, 0)
				assert_eq(hits[0].x, a.x + 27 * SUB, "the centre now, clamped into his body's box")
		else:
			assert_eq(hits.size(), 0, "case %d: no sweep" % c)


## A blade over his head on one frame and before him on the next has gone through him; one that is more than 40 px away on the
## next has not (it went round behind its bearer).
func test_a_blade_strikes_on_its_way_between_two_frames() -> void:
	for far in [false, true]:
		var top: int = -62 if far else -52
		_setup(2, _jab1([{"id": 0, "from": 4, "to": 4, "x": 20, "y": top, "x2": 22, "y2": top, "r": 2},
			{"id": 0, "from": 5, "to": 5, "x": 34, "y": -16, "x2": 36, "y2": -16, "r": 2}]))
		_stand(0, 200)
		_stand(1, 220, -1)
		_set_into(0, "jab1", 4)
		_step()
		assert_eq(_events("hit").size(), 0, "over his head")
		_step()
		assert_eq(_events("hit").size(), 0 if far else 1, "from %d" % top)


## The 40 px are the blade's own way: how far he ran or fell in that frame neither ends its sweep nor lets a longer one through.
## A teleport draws no line.
func test_his_own_way_does_not_count_against_the_sweep() -> void:
	# [the blade's way, his way across, his way down, rows]
	for c: Array in [[36, 0, 0, 3], [36, 10, 0, 3], [36, 0, 45, 3], [44, 0, 0, 1], [44, -10, 0, 1], [36, 130, 0, 1]]:
		_setup(2, _jab1([{"id": 0, "from": 4, "to": 4, "x": 0, "y": -30, "x2": 2, "y2": -30, "r": 2},
			{"id": 0, "from": 5, "to": 5, "x": c[0], "y": -30, "x2": c[0] + 2, "y2": -30, "r": 2}]))
		var f := _stand(0, 200)
		_set_into(0, "jab1", 6)  # he stands on frame 5 now
		f._f0 = 4
		f._move0 = f.move
		f._facing0 = f.facing
		f._x0 = f.x - c[1] * SUB
		f._y0 = f.y - c[2] * SUB
		assert_eq(sim.hitboxes(0).size(), c[3], str(c))


## The hitbox's way of now meets a head that pokes out, its way in the bubble: blocked. Another hitbox's way does not block it.
func test_the_bubble_stops_a_blade_anywhere_on_its_way() -> void:
	var bubble := PackedInt32Array([0, 0, 0, 0, 10 * SUB, -1, 0])
	var head := PackedInt32Array([0, -30 * SUB, 0, -20 * SUB, 5 * SUB, 2, 0])
	var now := PackedInt32Array([0, -30 * SUB, 0, -30 * SUB, 2 * SUB, 0])
	for n in 2:
		var boxes: Array[PackedInt32Array] = [now, PackedInt32Array([0, -30 * SUB, 0, 0, 2 * SUB, n])]
		var hurts: Array[PackedInt32Array] = [bubble, head]
		assert_eq(Sim._first_touch(boxes, hurts)[1][5], [-1, 2][n])


## A box that counts only on the ground was not out while he was still in the air: no sweep back to there on the frame he lands.
func test_a_ground_box_does_not_sweep_from_the_air() -> void:
	_setup()
	var f := _stand(0, 200)
	_set_into(0, "jab1", 5)
	var mv: Moves.Move = _jab1([{"id": 0, "from": 4, "to": 6}]).get_move(f.move)
	mv.hitboxes[0].plain = false
	mv.hitboxes[0].place = 0
	f._ground0 = -1
	assert_null(Sim._out_on(f, mv, 0, 4))
	f._ground0 = 0
	assert_eq(Sim._out_on(f, mv, 0, 4), mv.hitboxes[0])


func test_flips_pick_the_launch_side() -> void:
	var flips := ["F", "B", "POS"]
	# [target offset px, attacker facing, F, B, POS]
	var cases := [[-10, 1, 4500, 13500, 13500], [10, 1, 4500, 13500, 4500], [0, 1, -1, -1, 4500], [0, -1, -1, -1, 13500]]
	for c: Array in cases:
		for k in 3:
			var want: int = c[2 + k]
			if want < 0:
				continue
			_setup(2, _jab1([{"angle": 45, "bkb": 100, "r": 30, "flip": flips[k]}, Fixture.DATA.moves.jab1.hitboxes[1]]))
			var a := _stand(0, 200, c[1])
			_stand(1, 200 + c[0], 1)
			a.facing = c[1]
			_set_into(0, "jab1")
			var e := _until_hit(10)
			assert_false(e.is_empty(), "%s, target at %d" % [flips[k], c[0]])
			assert_eq(sim.fighters[1].kb_angle, want, "%s, target at %d, attacker facing %d" % [flips[k], c[0], c[1]])


func test_the_hit_event_names_the_part() -> void:
	_setup()
	_stand(0, 200)
	_stand(1, 220, -1)
	_set_into(0, "jab1")
	assert_eq(_until_hit(10).get("part", -1), 0, "jab1's near hit: the body")
	for c in [[-1, 1], [-38, 2]]:
		_setup(2, _jab1([{"y": c[0], "r": 2}, Fixture.DATA.moves.jab1.hitboxes[1]]))
		_stand(0, 200)
		_stand(1, 216, -1)  # his line 4 px from id 0's centre (x 12)
		_set_into(0, "jab1")
		var e := _until_hit(10)
		assert_eq(e.get("part", -1), c[1], "id 0 at y %d" % c[0])
		assert_eq(e.get("n", -1), 0)


## A review case (the Fable audit's L3): the hit event's `tumble` is the target's state after the hit (MVP §8.2). A
## flat hit strong enough to tumble (KB 100) slides a standing fighter on his feet in HITSTUN: no tumble. The same
## hit at 45 degrees launches him into TUMBLE.
func test_the_hit_event_says_tumble_only_when_he_tumbles() -> void:
	for c: Array in [[0, S.HITSTUN, false], [45, S.TUMBLE, true]]:
		_setup(2, _jab1([{"angle": c[0], "bkb": 100, "kbg": 0}]))
		_stand(0, 220, 1)
		var t := _stand(1, 240, -1)
		_set_into(0, "jab1")
		var e := _until_hit(10)
		assert_false(e.is_empty(), "angle %d hits" % c[0])
		assert_eq([t.state, e.get("tumble")], [c[1], c[2]], "angle %d" % c[0])


func test_hurtboxes_follow_the_posture() -> void:
	var f := Fighter.new()
	f.spawn(100, 200)
	f.state = S.IDLE
	f.facing = 1
	var idle: Array[PackedInt32Array] = [PackedInt32Array([25600, 47616, 25600, 44544, 1792, 0, 0]),
		PackedInt32Array([25600, 49408, 25600, 47616, 1792, 1, 0]), PackedInt32Array([25600, 44544, 25600, 42752, 1792, 2, 0])]
	assert_eq(f.hurtboxes(), idle)
	f.state = S.CROUCH
	assert_eq(f.hurtboxes()[0], PackedInt32Array([25600, 48384, 25600, 46080, 1792, 0, 0]))
	f.state = S.KNOCKDOWN
	f.facing = -1
	assert_eq(f.hurtboxes()[2], PackedInt32Array([29952, 49664, 27904, 49664, 1536, 2, 0]))
	f.state = S.ROLL_F
	f.state_frame = 5
	for h in f.hurtboxes():
		assert_eq(h[6], 2, "ROLL_F at state_frame 5: intangible")


func test_intangible_fighters_are_not_hit() -> void:
	# On the ledge: dtilt id 0 reaches the head of a fighter hanging from the left ledge.
	for invuln in [50, 0]:
		_setup()
		var a := _stand(0, 92, -1)
		var t: Fighter = sim.fighters[1]
		_hang(t, invuln)
		_set_into(0, "dtilt")
		var hits := 0
		for k in 12:
			_step()
			hits += _events("hit").size()
		if invuln > 0:
			assert_eq(hits, 0, "hanging, intangible: no hit")
			assert_eq(a.hit_mask, 0, "no mask bit")
			assert_eq(t.hitlag, 0, "no hitlag")
			assert_eq(t.state, S.LEDGE_HANG)
		else:
			assert_eq(hits, 1, "hanging, not intangible: a hit")
	# GETUP is intangible on state_frame 0 to 21.
	for k in 23:
		_setup()
		var a := _stand(0, 200)
		var t := _stand(1, 220, -1)
		t.state = S.GETUP
		t.state_frame = k - 1
		_set_into(0, "jab1", 5)
		_step()
		if k <= 21:
			assert_eq([t.state, t.state_frame], [S.GETUP, k])
			assert_eq(_events("hit").size(), 0, "GETUP state_frame %d: intangible" % k)
			assert_eq(a.hit_mask, 0)
			assert_eq(a.hitlag, 0)
		else:
			assert_eq(_events("hit").size(), 1, "GETUP state_frame 22: hit")
	# Dodges, a stale one and the break chain, each with a frame just outside its safe ones:
	# [state, the state_frame it shows, y px, dodge_stale, dodged, A's move and its frame, a hit]
	for c in [[S.ROLL_F, 2, 200, 0, 0, "jab1", 5, true], [S.ROLL_F, 3, 200, 0, 0, "jab1", 5, false],
			[S.ROLL_F, 14, 200, 0, 0, "jab1", 5, false], [S.ROLL_F, 15, 200, 0, 0, "jab1", 5, true],
			[S.ROLL_B, 3, 200, 0, 0, "jab1", 5, true], [S.ROLL_B, 4, 200, 0, 0, "jab1", 5, false],
			[S.ROLL_B, 15, 200, 0, 0, "jab1", 5, false], [S.ROLL_B, 16, 200, 0, 0, "jab1", 5, true],
			[S.SPOT_DODGE, 1, 200, 0, 0, "jab1", 5, true], [S.SPOT_DODGE, 2, 200, 0, 0, "jab1", 5, false],
			[S.SPOT_DODGE, 16, 200, 0, 0, "jab1", 5, false], [S.SPOT_DODGE, 17, 200, 0, 0, "jab1", 5, true],
			[S.ROLL_F, 6, 200, 5, 0, "jab1", 5, true], [S.ROLL_F, 7, 200, 5, 0, "jab1", 5, false],
			[S.ROLL_F, 13, 200, 5, 0, "jab1", 5, false], [S.ROLL_F, 14, 200, 5, 0, "jab1", 5, true],
			[S.AIR_DODGE, 1, 190, 0, 1, "jab1", 5, true], [S.AIR_DODGE, 2, 190, 0, 1, "jab1", 5, false],
			[S.AIR_DODGE, 28, 190, 0, 1, "jab1", 5, false], [S.AIR_DODGE, 29, 190, 0, 1, "jab1", 5, true],
			[S.AIR_DODGE, 20, 190, 0, 2, "jab1", 5, false], [S.AIR_DODGE, 21, 190, 0, 2, "jab1", 5, true],
			[S.SHIELD_BREAK, 0, 190, 0, 0, "jab1", 5, false], [S.SHIELD_BREAK, 299, 190, 0, 0, "jab1", 5, false],
			[S.SHIELD_BREAK, 300, 190, 0, 0, "jab1", 5, true],
			[S.BREAK_DOWN, 24, 200, 0, 0, "dtilt", 6, true], [S.BREAK_DOWN, 25, 200, 0, 0, "dtilt", 6, false],
			[S.BREAK_DOWN, 55, 200, 0, 0, "dtilt", 6, false]]:
		var label := "%s state_frame %d, dodge_stale %d, dodged %d" % [S.find_key(c[0]), c[1], c[3], c[4]]
		assert_eq(_hits_on(c[0], c[1], c[2], c[3], c[4], c[5], c[6]), 1 if c[7] else 0, label)


## T at 220 px set into `state`, so the next step shows `sf`, his feet at y px, with `dodge_stale` and `dodged`;
## A standing at 200 px with `move_name` showing frame `at` on that step. Steps once and returns the hit events; a
## miss must leave no mask bit and no hitlag.
func _hits_on(state: int, sf: int, y: int, stale: int, dodged: int, move_name: String, at: int) -> int:
	_setup()
	var a := _stand(0, 200)
	var t := _stand(1, 220, -1)
	t.y = y * SUB
	t.ground = 0 if y == 200 else -1
	t.state = state
	t.state_frame = sf - 1
	t.dodge_stale = stale
	t.dodged = dodged
	_set_into(0, move_name, at)
	_step()
	var hits := _events("hit").size()
	if hits == 0:
		assert_eq([a.hit_mask, a.hitlag, t.hitlag], [0, 0, 0], "a miss: no mask bit, no hitlag")
	return hits


## Hanging from the left ledge, its snap done, with `invuln` frames of intangibility left.
static func _hang(t: Fighter, invuln: int) -> void:
	t.spawn(82, 232)
	t.state = Fighter.State.LEDGE_HANG
	t.state_frame = 30
	t.ledge = 0
	t.ledge_grabs = 1
	t.facing = 1
	t.invuln = invuln


func test_invincible_fighters_are_hit_but_unhurt() -> void:
	_setup()
	var a := _stand(0, 215, 1)
	var v := _stand(1, 240, -1)
	v.percent = 60000
	v.invincibility = 100
	_set_into(0, "fsmash")
	var e := _until_hit(20)
	assert_false(e.is_empty(), "the hit connects")
	assert_eq(a.hitlag, 16, "the attacker freezes as for Example 1")
	assert_eq((a.hit_mask >> 1) & 1, 1)
	assert_eq(_events("hit").size(), 1)
	assert_eq([e.get("damage", -1), e.get("kb", -1)], [0, 0])
	assert_eq([v.percent, v.state, v.hitlag, v.kb_speed, v.ledge_cooldown], [60000, S.IDLE, 0, 0, 0], "nothing on him")
	assert_eq(a.stale, Combat.push_stale(0, Moves.id_of("fsmash"), false), "the move is in his stale queue")
	var later := 0
	for k in 40:
		_step()
		later += _events("hit").size()
	assert_eq(later, 0, "the mask bit: no hit on a later frame")
	assert_eq(v.percent, 60000)


# --- hitlag and the launch (§5, §6.3, §6.5) ---

func test_hitlag_freezes_both_then_the_victim_flies() -> void:
	_example_1()
	var a: Fighter = sim.fighters[0]
	var v: Fighter = sim.fighters[1]
	assert_eq(a.state_frame, 14, "N: the attacker on move frame 14")
	assert_eq(v.state, S.TUMBLE)
	assert_eq(v.state_frame, 0)
	assert_eq([a.hitlag, v.hitlag], [16, 16])
	var x := v.x
	var y := v.y
	for k in range(1, 17):
		_step()
		assert_eq([a.state_frame, a.hitlag, v.state_frame, v.hitlag, v.x, v.y, v.stun], [14, 16 - k, 0, 16 - k, x, y, 34],
			"frozen step %d" % k)
	_step()
	assert_eq(a.state_frame, 15, "N+H+1: the attacker's next frame")
	assert_eq(v.state_frame, 1, "his first moving step is state_frame 1")
	assert_eq(v.stun, 33)
	assert_ne(v.x, x)
	for k in 33:
		_step([N, InputFrame.pack(InputFrame.ATTACK, 0, 0) if k == 32 else N])
		assert_eq(v.state, S.TUMBLE, "no control while stun runs: %d" % k)
	assert_eq(v.stun, 0)
	_step()
	# Example 1's flight comes back to the floor on this very step: the aerial starts, then lands (a tumble would lie).
	assert_eq(v.state, S.LANDING, "N+H+S+1: his first free step, an aerial landing at once")


func test_launch_frames_match_example_1() -> void:
	_example_1()
	var a: Fighter = sim.fighters[0]
	var v: Fighter = sim.fighters[1]
	assert_eq(v.percent, 78900)
	assert_eq([a.hitlag, v.hitlag], [16, 16])
	assert_eq([v.kb_speed, v.kb_angle, v.stun], [1500, 3800, 34], "at the hit")
	var x := v.x
	var y := v.y
	for k in 16:
		_step()
	assert_eq([v.kb_speed, v.kb_angle, v.stun], [1520, 3899, 34], "the launch starts")
	_step()
	assert_eq([v.x - x, v.y - y, v.kb_speed], [2007, -1490, 1475], "first moving step")
	_step()
	_step()
	assert_eq([v.x - x, v.y - y, v.kb_speed], [5477, -3726, 1393], "after three")


func test_di_changes_where_you_go() -> void:
	var up := InputFrame.pack(0, 0, -127)
	for c in [[16, 4648, 1665], [15, 3899, 1520], [3, 3899, 1520]]:
		_example_1()
		var v: Fighter = sim.fighters[1]
		for k in range(1, 17):
			_step([N, up if k == c[0] else N])
		assert_eq([v.kb_angle, v.kb_speed], [c[1], c[2]], "the stick up on frozen step %d only" % c[0])
	_example_1()
	var w: Fighter = sim.fighters[1]
	for k in 16:
		_step()
	_step([N, up])
	assert_eq(w.kb_angle, 3899, "the stick up on the first moving step only: no DI")
	assert_eq(w.kb_speed, 1475)


func test_jab_slide_matches_example_2() -> void:
	_setup(2, _example_2_moves())
	_stand(0, 200)
	var v := _stand(1, 220, -1)
	_set_into(0, "jab1")
	_until_hit(10)
	assert_eq(v.percent, 3150)
	assert_eq([v.state, v.stun, v.hitlag, v.ground, v.kb_angle, v.kb_speed], [S.HITSTUN, 10, 7, 0, 0, 462])
	var x := v.x
	for k in 7:
		_step()
	assert_eq(v.x, x, "frozen")
	var moved: Array[int] = []
	for k in 11:
		var was := v.x
		_step()
		moved.append(v.x - was)
	assert_eq(moved, [462, 407, 352, 297, 242, 187, 132, 77, 22, 0, 0] as Array[int])
	assert_eq(v.x - x, 2178)


## Two grounded attacks whose hitboxes touch clank ([09] N1): ftilt and jab1 are within 9 %, so both rebound and
## nobody is hit. (Before clanks this was a trade: 11.34 % and 3.15 %.)
func test_trade_both_get_hit() -> void:
	_setup()
	var p0 := _stand(0, 210, 1)
	var p1 := _stand(1, 240, -1)
	_set_into(0, "ftilt", 8)
	_set_into(1, "jab1", 4)
	_step()
	assert_eq([_events("hit").size(), _events("clank").size()], [0, 1], "a clank, no hits")
	assert_eq([p0.state, p1.state, p0.percent, p1.percent], [S.REBOUND, S.REBOUND, 0, 0])
	assert_eq(p0.stun, p1.stun, "one rebound length, the stronger hit's")


func test_two_attackers_one_target_on_the_same_frame() -> void:
	_setup(3, _example_2_moves())
	_stand(0, 220, 1)
	var t := _stand(1, 240, 1)
	_stand(2, 260, -1)
	_set_into(0, "jab1")
	_set_into(2, "jab1")
	_until_hit(10)
	var hits := _events("hit")
	assert_eq(hits.size(), 2)
	assert_eq(t.percent, 5250, "both damages, no x1.2 with three")
	for e in hits:
		assert_eq(e.kb, 28, "KB 28933 from P 5250")
	assert_eq([t.kb_angle, t.kb_from, t.hitlag], [0, 1, 7], "the tie keeps index 0's launch")


func test_a_hit_during_hitlag_sets_the_new_freeze() -> void:
	# [move, its first active frame, percent, kb_speed, kb_angle, stun, kb_from, state, hitlag]
	var cases := [["jab1", 4, 78375, 1500, 3800, 34, 1, S.TUMBLE, 10],  # swarm core #3: the jab's 7 no longer cuts the 10 left of the smash's freeze
		["jab3", 5, 81000, 1500, 8521, 34, 1, S.TUMBLE, 13],
		["ftilt", 8, 85200, 1388, 14200, 32, 2, S.TUMBLE, 11]]
	for c: Array in cases:
		_setup(3)
		_stand(0, 215, 1)
		_stand(1, 266, -1)  # out of the frozen fsmash's reach even after jab3's 4 px step
		var t := _stand(2, 240, -1)
		t.percent = 60000
		_set_into(0, "fsmash")
		var e := _until_hit(20)
		assert_eq(e.get("target", -1), 2)
		assert_eq([t.percent, t.kb_speed, t.kb_angle, t.stun, t.hitlag], [75750, 1500, 3800, 34, 15])
		_set_into(1, c[0], c[1] - 4)
		for k in 4:
			_step()
		assert_eq(t.hitlag, 11, "4 frozen steps")
		_step()
		var hits := _events("hit")
		assert_eq(hits.size(), 1, "%s on his 5th frozen step" % c[0])
		assert_eq([t.percent, t.kb_speed, t.kb_angle, t.stun, t.kb_from, t.state, t.state_frame, t.hitlag],
			[c[2], c[3], c[4], c[5], c[6], c[7], 0, c[8]], c[0])


## A review case (the full audit's COMBAT-1): another player's weaker hit on the victim's last frozen step, the step
## his launch starts on (MVP §4.6 B.4), stacks and freezes him again. When that freeze ends the launch does not start
## a second time: one DI, one LSI and one gravity boost (§6.3, §6.7), as for the same hit one step earlier.
func test_a_stacked_hit_on_the_last_frozen_step_starts_the_launch_once() -> void:
	# [the victim's stick on every step, kb_angle and kb_speed as the launch starts]
	for c: Array in [[N, 3971, 1536], [InputFrame.pack(0, 0, -127), 4706, 1684]]:
		for wait: int in [9, 10]:  # jab1 connects on his 14th frozen step, then on his 15th and last
			_setup(3)
			_stand(0, 215, 1)
			_stand(1, 266, -1)
			var t := _stand(2, 240, -1)
			t.percent = 60000
			_set_into(0, "fsmash")
			sim.fighters[0].hit_mask |= 1 << 1  # the fsmash and the jab would clank ([09]); this test is about stacking
			_until_hit(20)
			assert_eq(t.hitlag, 15)
			for k in wait:
				_step([N, N, c[0]])
			_set_into(1, "jab1")
			for k in 5:
				_step([N, N, c[0]])
			assert_eq([_events("hit").size(), t.state, t.state_frame, t.hitlag], [1, S.TUMBLE, 0, 7], "jab1 froze him again")
			for k in 7:
				_step([N, N, c[0]])
			assert_eq([t.kb_angle, t.kb_speed, t.state_frame, t.hitlag], [c[1], c[2], 0, 0],
				"jab1 on his frozen step %d" % (wait + 5))


## A review case (the Fable audit's M1): stacking needs hitstun left (MVP §5 step 5). Once his hitstun is over he
## still drifts while kb_speed decays, and another player's weaker hit (KB 40 against a leftover 2600) is then a new
## launch, not damage and a freeze with nothing else. In hitstun the same hit stacks: the launch stays.
func test_stacking_needs_hitstun_left() -> void:
	# [state, stun, a new launch?]. A hitstun landing's LANDING keeps the stun left (MVP §4.3): he cannot act yet.
	for c: Array in [[S.TUMBLE, 10, false], [S.TUMBLE, 0, true], [S.AIR, 0, true], [S.LANDING, 10, false],
			[S.LANDING, 0, true], [S.DOWN_DAMAGE, 10, true]]:
		var t := Fighter.new()
		t.spawn(240, 100)
		t.state = c[0]
		t.stun = c[1]
		t.kb_speed = 2600
		t.kb_angle = 4500
		t.kb_from = 1
		t.take_hit(40000, 4500, 3, -1, 11)
		var at := "state %d, stun %d" % [c[0], c[1]]
		if c[2]:
			assert_eq([t.state, t.kb_from], [S.HITSTUN, 3], at + ": a new launch")
			assert_gt(t.stun, 0, at)
			assert_between(t.kb_speed, 1, 2599, at)
		else:
			assert_eq([t.state, t.stun, t.kb_speed, t.kb_angle, t.kb_from], [c[0], 10, 2600, 4500, 1], at + ": it stacks")


func test_spike_bounces_off_the_ground() -> void:
	for p in [100000, 0]:
		_setup()
		_stand(0, 200)
		var v := _stand(1, 240, -1)
		v.percent = p
		var a: Fighter = sim.fighters[0]
		a.spawn(236, 186)
		_set_into(0, "dair", 12)
		var e := _until_hit(2)
		assert_eq(e.get("n", -1), 0, "dair id 0, at %d" % p)
		if p > 0:
			assert_eq([v.state, v.ground, v.kb_angle, v.kb_speed], [S.TUMBLE, -1, 9000, 1591])
			for k in v.hitlag:
				_step()
			assert_eq([v.kb_angle, v.kb_speed], [9000, 1591], "unchanged by the launch start")
		else:
			assert_eq([v.state, v.ground, v.kb_speed, v.stun], [S.HITSTUN, 0, 0, 16])


func test_vertical_launch_uses_ultimates_fall() -> void:
	_setup()
	_stand(0, 230)
	var v := _stand(1, 240, -1)
	v.percent = 100000
	_set_into(0, "usmash")
	var e := _until_hit(20)
	assert_eq(e.get("n", -1), 0, "the sweetspot")
	for k in v.hitlag:
		_step()
	assert_eq([v.kb_angle, v.kb_speed, v.stun], [8800, 2427, 42], "the launch starts: no boost, no cap")
	var x := v.x
	var y := v.y
	_step()
	assert_eq([v.vy, v.x - x, v.y - y], [160, 336, -9060], "rate 4000")
	while v.stun > 0:
		_step()
		assert_true(v.vy <= 964, "vy %d" % v.vy)


func test_launch_caps() -> void:
	var data: Dictionary = Fixture.DATA.duplicate(true)
	data.moves.jab1.hitboxes[1].bkb = 300
	_setup(2, Moves.from_dict(data))
	_stand(0, 200)
	var v := _stand(1, 230, -1)
	_set_into(0, "jab1")
	var e := _until_hit(10)
	assert_eq(e.get("n", -1), 1, "only id 1 reaches")
	assert_eq(e.get("kb", -1), 302)
	assert_eq([v.state, v.ground, v.kb_angle, v.kb_speed], [S.HITSTUN, 0, 18000, 4445], "the slide cap")
	_setup(2, _jab1([{"angle": 90, "bkb": 300, "kbg": 300}, Fixture.DATA.moves.jab1.hitboxes[1]]))
	_stand(0, 200)
	v = _stand(1, 215, -1)
	v.percent = 300000
	_set_into(0, "jab1")
	e = _until_hit(10)
	assert_eq(e.get("kb", -1), 642)
	assert_eq([v.state, v.kb_angle, v.kb_speed], [S.TUMBLE, 9000, 10320])
	assert_eq(v.hitlag, 7)
	for k in 6:
		_step()
	assert_eq(v.kb_speed, 10320)
	_step()
	assert_eq([v.kb_speed, v.kb_angle], [8033, 9000], "the 15 u cap, no gravity boost at 90")


## TUMBLE 1 px above the floor at centre stage, as test_floor_bounce_in_hitstun sets him.
func _tumbling(v: Fighter, sf: int, stun: int, kb_speed: int, kb_angle: int) -> void:
	v.spawn(240, 200)
	v.y -= SUB
	v.state = S.TUMBLE
	v.state_frame = sf
	v.stun = stun
	v.kb_speed = kb_speed
	v.kb_angle = kb_angle
	v.fly_f = 0


func test_floor_bounce_in_hitstun() -> void:
	_setup()
	var v: Fighter = sim.fighters[1]
	_tumbling(v, 5, 20, 1000, 31000)
	_step()
	assert_eq([v.state, v.ground, v.y, v.vy, v.kb_angle, v.kb_speed, v.stun], [S.TUMBLE, -1, sim.stage.floor_y, 0, 5000, 873, 15])
	assert_eq(_events("bounce").size(), 1)
	for c in [[5, 20, 400], [1, 20, 1000], [5, 0, 1000]]:
		_setup()
		v = sim.fighters[1]
		_tumbling(v, c[0], c[1], c[2], 31000)
		_step()
		assert_eq(v.state, S.KNOCKDOWN, "state_frame %d, stun %d, kb_speed %d" % c)
		assert_eq(v.kb_speed, 0)


func test_a_floor_bounce_keeps_a_launch_that_points_up() -> void:
	_setup()
	var v: Fighter = sim.fighters[1]
	_tumbling(v, 5, 20, 1000, 1000)
	v.vy = 800
	_step()
	var b := _events("bounce")
	assert_eq(b.size(), 1)
	assert_eq(b[0].get("surface", -1) if b.size() == 1 else -1, 0)
	assert_eq([v.kb_angle, v.kb_speed, v.stun, v.y, v.vy], [1000, 873, 15, sim.stage.floor_y, 0])
	_step()
	assert_eq(_events("bounce").size(), 0)
	assert_eq([v.state, v.y, v.kb_speed], [S.TUMBLE, sim.stage.floor_y - 99, 846])
	_setup()
	_stand(0, 215)
	v = _stand(1, 240, -1)
	v.percent = 45000
	_set_into(0, "fsmash")
	_until_hit(20)
	var bounces := 0
	for k in 200:
		_step()
		bounces += _events("bounce").size()
		if v.state == S.KNOCKDOWN:
			break
	assert_eq(bounces, 1, "one bounce in his whole flight")
	assert_eq(v.state, S.KNOCKDOWN)


func test_lying_lasts_the_bound_and_220_frames_then_gets_up() -> void:
	_setup()
	var v: Fighter = sim.fighters[1]
	_tumbling(v, 5, 0, 0, 0)
	v.y = sim.stage.floor_y - 20 * SUB
	for k in 60:
		_step()
		if v.state != S.TUMBLE:
			break
	assert_eq([v.state, v.state_frame, v.vx, v.ground], [S.KNOCKDOWN, 0, 0, 0], "dropped from 20 px, he lands lying")
	var wrong: Array = []
	for k in range(1, Fighter.DOWN_BOUND + 220):  # Ultimate's 220-frame timer starts after the bound (research)
		_step()
		if [v.state, v.state_frame, v.vx] != [S.KNOCKDOWN, k, 0]:
			wrong.append([k, v.state, v.state_frame, v.vx])
	for k in 29:
		_step()
		if [v.state, v.state_frame, v.intangible()] != [S.GETUP, k, k < 22]:
			wrong.append([k, v.state, v.state_frame, v.intangible()])
	assert_eq(wrong, [], "KNOCKDOWN 0 to 244 with vx 0, then GETUP 0 to 28, intangible on 0 to 21")
	_step()
	assert_eq(v.state, S.IDLE)


## A review case (the full audit's FUZZ-1 and BOT-3). Example 2's jab (MVP §6.8: a slide of 462) on a victim 1 px
## from the stage's end, both sides: he slides off in HITSTUN (§4.7.5) and the launch goes on. His 14 px body still
## overlaps the corner he just left, but the stage's own corner is no wall for a launch that points away from it.
func test_a_slide_off_the_edge_keeps_its_launch() -> void:
	for side: int in [1, -1]:
		_setup(2, _example_2_moves())
		var edge: int = sim.stage.floor_right if side == 1 else sim.stage.floor_left
		_stand(0, edge / SUB - 21 * side, side)
		var v := _stand(1, edge / SUB - 1 * side, -side)
		_set_into(0, "jab1")
		_until_hit(10)
		assert_eq([v.state, v.ground, v.kb_speed], [S.HITSTUN, 0, 462], "side %d: the hit" % side)
		for k in 7:
			_step()  # frozen
		_step()
		assert_eq([v.state, v.ground, v.kb_speed, (v.x - edge) * side], [S.EDGE_SLIP, -1, 435, 206], "side %d: off the edge with his back to it: the edge slip [06]" % side)
		_step()
		assert_eq([v.state, v.kb_speed], [S.EDGE_SLIP, 408], "side %d: the launch goes on past the corner, less launch_decay" % side)
		var x := v.x
		_step()
		assert_eq((v.x - x) * side, 408, "side %d: and carries him on, away from the stage" % side)


## The same for a locked fighter's slide (MVP §4.7.5: DOWN_DAMAGE becomes TUMBLE with `stun` 0).
func test_a_lock_slide_off_the_edge_keeps_its_launch() -> void:
	_setup()
	var v := _stand(0, sim.stage.floor_left / SUB + 2, 1)
	v.state = S.DOWN_DAMAGE
	v.state_frame = 0
	v.stun = 100
	v.kb_speed = 800
	v.kb_angle = 18000
	for k in 5:
		if v.ground < 0:
			break
		_step()
	assert_eq([v.state, v.ground, v.stun], [S.TUMBLE, -1, 0])
	var was: int = v.kb_speed
	assert_gt(was, 0)
	_step()
	assert_eq(v.kb_speed, was - sim.tuning.launch_decay, "the launch goes on")


## In TUMBLE 1 sub-pixel outside the corner and under 1 px above the top, launched up and AWAY from the stage, his
## own fall taking him down past the corner (the audit's fuzz reached this by real inputs). His launch carries him on
## (no 7 px pop out beside the wall), and no wall was hit, so no bounce turns him back at the stage.
func test_a_launch_away_from_the_stage_does_not_bounce_off_its_corner() -> void:
	for side: int in [-1, 1]:
		_setup()
		var v: Fighter = sim.fighters[1]
		var edge: int = sim.stage.floor_left if side == -1 else sim.stage.floor_right
		v.spawn(0, 0)
		v.x = edge + side
		v.y = sim.stage.floor_y - 233
		v.vy = 900
		v.state = S.TUMBLE
		v.state_frame = 19
		v.stun = 12
		v.kb_speed = 796
		v.kb_angle = 15012 if side == -1 else 2988
		v.fly_f = 0
		_step()
		assert_eq(v.x, edge + side * 691, "side %d: moved by his launch only" % side)
		assert_eq(_events("bounce").size(), 0, "side %d: no wall was hit" % side)
		assert_eq([v.kb_angle, v.kb_speed, v.stun, v.hitlag], [15012 if side == -1 else 2988, 769, 11, 0],
			"side %d: the launch goes on, away from the stage" % side)


func test_wall_bounce() -> void:
	for c in [[2000, 18000, 1873, 15, 2, -1], [500, 0, 0, 19, 0, 1]]:
		_setup()
		var v: Fighter = sim.fighters[1]
		v.spawn(0, 250)
		v.x = sim.stage.floor_left - Fighter.HALF_W - 10
		v.state = S.TUMBLE
		v.state_frame = 5
		v.stun = 20
		v.kb_speed = c[0]
		v.kb_angle = 0
		v.fly_f = 0
		v.sdi_wait = 1
		_step()
		assert_eq(v.x, sim.stage.floor_left - Fighter.HALF_W, "kb_speed %d" % c[0])
		if c[2] > 0:
			assert_eq(v.kb_angle, c[1])
		assert_eq([v.kb_speed, v.stun, v.hitlag, v.sdi_wait], [c[2], c[3], c[4], c[5]], "kb_speed %d" % c[0])
		assert_eq(_events("bounce").size(), 1 if c[2] > 0 else 0)


func test_top_blast_line_needs_an_upward_launch() -> void:
	# state, kb_speed, kb_angle, dodged, KO'd
	for c in [[S.AIR, 0, 0, 0, false], [S.TUMBLE, 1313, 9000, 0, true], [S.TUMBLE, 1312, 9000, 0, false],
			[S.AIR_DODGE, 2249, 9000, 2, false]]:
		_setup()
		var f: Fighter = sim.fighters[0]
		f.spawn(240, sim.stage.blast_top / SUB - 10)
		f.state = c[0]
		f.state_frame = Fighter.AIR_DODGE_PULL if c[0] == S.AIR_DODGE else 10  # an air dodge already sliding
		f.vy = -2000 if c[0] == S.AIR else 0
		f.stun = 20 if c[0] == S.TUMBLE else 0
		f.kb_speed = c[1]
		f.kb_angle = c[2]
		f.dodged = c[3]
		_step()
		var label := "state %d, kb_speed %d" % [c[0], c[1]]
		assert_eq(_events("ko").size(), 1 if c[4] else 0, label)
		assert_eq(f.lives, 8 if c[4] else 9, label)
		if not c[4]:
			assert_lt(f.y, sim.stage.blast_top, "still above the line: " + label)


func test_weak_hit_landing_becomes_landing_lag() -> void:
	_setup()
	var v: Fighter = sim.fighters[1]
	v.spawn(240, 200)
	v.y -= SUB
	v.state = S.HITSTUN
	v.stun = 5
	v.vy = 300
	v.kb_speed = 1000
	v.kb_angle = 31000
	v.fly_f = 0
	var jump := InputFrame.pack(InputFrame.JUMP, 0, 0)
	_step([N, jump])
	assert_eq([v.state, v.land_lag, v.kb_speed, v.kb_angle], [S.LANDING, 5, 587, 0], "the landing step")
	for k in 4:
		_step([N, jump])
		assert_eq(v.state, S.LANDING, "landing lag %d" % (k + 1))
	_step([N, jump])
	assert_eq(v.state, S.JUMPSQUAT, "the step HITSTUN would have freed him")


func test_tumble_can_grab_a_ledge_and_act_after_hitstun() -> void:
	for cooldown in [0, 30]:
		_setup()
		var v: Fighter = sim.fighters[1]
		v.spawn(80, 205)
		v.state = S.TUMBLE
		v.stun = 0
		v.kb_speed = 300
		v.kb_angle = 27000
		v.ledge_cooldown = cooldown
		var grabbed := 0
		for k in range(1, 31):
			_step()
			if v.state == S.LEDGE_HANG and grabbed == 0:
				grabbed = k
				assert_eq(v.kb_speed, 0, "the grab cleared the launch")
		assert_eq(grabbed, 7 if cooldown == 0 else 0, "ledge_cooldown %d" % cooldown)
	_setup()
	var w: Fighter = sim.fighters[1]
	w.spawn(240, 50)
	w.state = S.TUMBLE
	w.stun = 5
	w.kb_speed = 0
	w.fly_f = 0
	var attack := InputFrame.pack(InputFrame.ATTACK, 0, 0)
	for k in 5:
		_step([N, attack])
		assert_eq(w.state, S.TUMBLE, "hitstun step %d" % (k + 1))
	_step([N, attack])
	assert_eq(w.state, S.AIR_ATTACK)
	assert_eq(w.move, Moves.id_of("nair"))


func test_every_hit_sets_the_ledge_lockout() -> void:
	_example_1()
	assert_eq(sim.fighters[1].ledge_cooldown, 30)
	_setup()
	_stand(0, 92, -1)
	var t: Fighter = sim.fighters[1]
	_hang(t, 0)
	_set_into(0, "dtilt")
	var e := _until_hit(12)
	assert_false(e.is_empty(), "the hanging fighter is hit")
	assert_eq([t.ledge, t.ledge_cooldown], [-1, 30], "he lets go")
	assert_ne(t.state, S.LEDGE_HANG)


## A review case: a ledge getup carries his feet inside the main platform. Hit there, he goes up onto its top and
## keeps his launch, never out through its side with the launch gone. Left ledge; A on the stage, facing him.
func test_a_hit_ledge_getup_goes_up_onto_the_stage() -> void:
	# getup, ledge_grabs, the frame the hit step shows, A's move, A's px, whether he ends on the stage
	for c in [[S.LEDGE_ROLL, 1, 30, "jab1", 139, true], [S.LEDGE_ROLL, 1, 30, "usmash", 139, true],
			[S.LEDGE_CLIMB, 4, 10, "ftilt", 100, false]]:
		_setup()
		_stand(0, c[4], -1)
		var t: Fighter = sim.fighters[1]
		_hang(t, 0)
		t.state = c[0]
		t.state_frame = c[2] - 1
		t.ledge_grabs = c[1]
		_set_into(0, c[3], sim.moves.get_move(Moves.id_of(c[3])).hitboxes[0].first)
		var label := "%s frame %d, %s" % [S.keys()[c[0]], c[2], c[3]]
		_step()
		assert_eq(_events("hit").size(), 1, label + ": hit")
		var was := t.x
		while t.hitlag > 0:
			_step()
		_step()
		assert_lte(t.y, sim.stage.floor_y, label + ": on or above the top")
		assert_lt(absi(t.x - was), 4 * SUB, label + ": moved only by his launch")
		assert_gt(t.kb_speed, 0, label + ": the launch goes on")
		if not c[5]:
			continue
		var kos := 0
		for k in 300:
			_step()
			kos += _events("ko").size()
		assert_eq([kos, t.ground], [0, 0], label + ": back on the stage")


# --- the hit maths (§6.1, §6.2) ---

func test_one_v_one_adds_a_fifth_to_the_percent_only() -> void:
	var e := _example_1(2)
	assert_eq(sim.fighters[1].percent - 60000, 18900)
	assert_eq([e.kb, e.hitlag], [93, 16])
	e = _example_1(3)
	assert_eq(sim.fighters[1].percent - 60000, 15750)
	assert_eq([e.kb, e.hitlag], [93, 15])


func test_stale_moves_weaken_and_a_ko_clears_them() -> void:
	_setup()
	var a := _stand(0, 215)
	a.lives = 2
	var rises: Array[int] = []
	for use in 3:
		if use == 2:
			a.state = S.AIR
			a.ground = -1
			a.x = sim.stage.blast_right + SUB
			_step()
			assert_eq(a.lives, 1, "KO'd")
			assert_eq(a.stale, 0, "the KO cleared his queue")
			_stand(0, 215)
		var v := _stand(1, 240, -1)
		_set_into(0, "fsmash")
		_until_hit(20)
		rises.append(v.percent)
		for k in 70:
			_step()
	assert_eq(rises, [18900, 16380, 18900] as Array[int])


func test_one_use_is_not_staled_by_itself() -> void:
	_setup(3)
	var a := _stand(0, 215)
	var b := _stand(1, 240, -1)
	var c := _stand(2, 100)
	_set_into(0, "fsmash")
	_until_hit(20)
	assert_eq(b.percent, 15750)
	c.x = b.x  # walks into the hitbox, still out while the attacker is frozen
	c.y = b.y
	_step()
	assert_eq(_events("hit").size(), 1)
	assert_eq(c.percent, 15750, "not staled by its own first hit")
	assert_eq(a.stale, Combat.push_stale(0, Moves.id_of("fsmash"), false), "one entry")


## A review case (the Fable audit's L2): a record voided by a shield broken earlier in the same frame leaves nothing
## in its attacker's stale queue (MVP §5), so the swing's first real hit, a frame later, is still its first
## connection: it enters the queue then, and its damage counts the queue as it is (one earlier use of the move:
## x0.91, not a fresh x1.05). A big jab1 breaks a 30 % shield; player 4 then walks into player 3's hitbox.
func test_a_void_record_is_not_the_swings_first_connection() -> void:
	var sh := InputFrame.pack(InputFrame.SHIELD, 0, 0)
	_setup(4, _jab1([{"x": 20, "y": -20, "r": 30, "damage": 300}]))
	_stand(0, 200, 1)
	var b := _stand(1, 240, -1)
	b.state = S.SHIELD
	b.state_frame = 10
	b.shield_hp = 30000
	var c := _stand(2, 280, -1)
	var d := _stand(3, 100)
	var jab1 := Moves.id_of("jab1")
	var one_use := Combat.push_stale(0, jab1, false)
	c.stale = one_use
	_set_into(0, "jab1", 4)
	_set_into(2, "jab1", 4)
	sim.fighters[0].hit_mask |= 1 << 2  # the two 30 px jabs would clank ([09]); this test is about the void record
	_step([N, sh, N, N])
	assert_eq(_events("shield_break").size(), 1, "player 1's jab breaks it")
	assert_eq(_events("shield_hit").size() + _events("hit").size(), 0, "player 3's record is void")
	assert_eq([c.hitlag, c.stale], [0, one_use], "no freeze and no entry for it")
	d.x = 275 * SUB
	_step()
	var hits := _events("hit")
	assert_eq(hits.size(), 1, "player 3's swing hits player 4")
	if hits.size() == 1:
		assert_eq([hits[0].attacker, hits[0].target], [2, 3])
	assert_eq(d.percent, 27300, "staled by the earlier use")
	assert_eq(c.stale, Combat.push_stale(one_use, jab1, false), "this use enters the queue now")


func test_crouch_cancel() -> void:
	_setup()
	var a := _stand(0, 215)
	var v := _stand(1, 240, -1)
	v.percent = 60000
	_set_into(0, "fsmash")
	var down := InputFrame.pack(0, 0, 127)
	var e := {}
	for k in 20:
		_step([N, down])
		if not _events("hit").is_empty():
			e = _events("hit")[0]
			break
		assert_eq(v.state, S.CROUCH, "crouching")
	assert_eq(e.get("kb", -1), 79, "KB 79401")
	assert_eq([v.kb_angle, v.state, v.stun, v.hitlag, a.hitlag], [2632, S.HITSTUN, 30, 10, 10])


func test_short_hop_aerial_deals_less() -> void:
	_setup()
	_stand(0, 200)
	var v := _stand(1, 224, -1)
	_step([InputFrame.pack(InputFrame.JUMP | InputFrame.ATTACK, 60, 0)])
	for k in 3:
		_step([InputFrame.pack(0, 60, 0)])
	var e := _until_hit(20)
	assert_eq([e.get("move", -1), e.get("n", -1)], [Moves.id_of("fair"), 0])
	assert_eq(v.percent, 10173)
	var found := false
	for wait in 60:
		_setup()
		var a := _stand(0, 200)
		v = _stand(1, 224, -1)
		for k in 4:
			_step([InputFrame.pack(InputFrame.JUMP, 0, 0)])
		assert_eq(a.state, S.AIR)
		for k in wait:
			_step()
		_step([InputFrame.pack(InputFrame.ATTACK, 60, 0)])
		e = _until_hit(12)
		if e.get("n", -1) == 0 and e.get("move", -1) == Moves.id_of("fair"):
			found = true
			assert_eq(v.percent, 11970, "a full-hop fair")
			break
	assert_true(found, "a full-hop fair id 0 hit him")


func test_rage_launches_further() -> void:
	_setup()
	_stand(0, 215).percent = 150000
	_stand(1, 240, -1).percent = 60000
	_set_into(0, "fsmash")
	assert_eq(_until_hit(20).get("kb", -1), 102)
	assert_eq(Combat.knockback(75750, 15225, 58, 30, false, Combat.rage(150000), Tuning.new()), 102755)


# --- DI, SDI and the hitstun cancel (§6.7, §4.2) ---

func test_sdi_moves_the_frozen_victim() -> void:
	var right := InputFrame.pack(0, 127, 0)
	var rim := InputFrame.pack(0, 90, -90)
	for c in 3:
		_example_1()
		var a: Fighter = sim.fighters[0]
		var v: Fighter = sim.fighters[1]
		var ax := a.x
		var moves: Array[Vector2i] = []
		for k in range(1, 17):
			var input: int = N
			match c:
				0:
					input = right if k % 2 == 1 else N
				1:
					input = right
				2:
					input = rim if k >= 5 and k <= 8 else right
			var was := Vector2i(v.x, v.y)
			_step([N, input])
			var d := Vector2i(v.x, v.y) - was
			if d != Vector2i.ZERO:
				moves.append(Vector2i(k, 0))
				moves.append(d)
		match c:
			0:
				assert_eq(moves, [Vector2i(2, 0), Vector2i(1071, 0), Vector2i(6, 0), Vector2i(1071, 0), Vector2i(10, 0),
					Vector2i(1071, 0), Vector2i(14, 0), Vector2i(1071, 0)] as Array[Vector2i], "tapped on odd steps")
			1:
				assert_eq(moves, [Vector2i(2, 0), Vector2i(1071, 0)] as Array[Vector2i], "held")
			2:
				assert_eq(moves, [Vector2i(2, 0), Vector2i(1071, 0), Vector2i(6, 0), Vector2i(757, 0)] as Array[Vector2i],
					"rolled along the rim: on the floor, its sideways part only")
		assert_eq(a.x, ax, "the attacker does not move")


## The frozen steps an SDI push lands on, through Example 1's 16-step freeze, with `input(k)` on step k.
func _sdi_pushes(input: Callable) -> Array[Vector2i]:
	_example_1()
	var v: Fighter = sim.fighters[1]
	var moves: Array[Vector2i] = []
	for k in range(1, 17):
		var was := Vector2i(v.x, v.y)
		_step([N, input.call(k)])
		if Vector2i(v.x, v.y) != was:
			moves.append(Vector2i(k, 0))
			moves.append(Vector2i(v.x, v.y) - was)
	return moves


## FEEL 3.6: a fresh direction on every frozen step still pushes only on steps 2, 6, 10 and 14 (n and n + 4).
func test_sdi_pushes_are_four_steps_apart() -> void:
	var p := 1071
	assert_eq(_sdi_pushes(func(k: int) -> int: return InputFrame.pack(0, 127 if k % 2 == 0 else -127, 0)),
		[Vector2i(2, 0), Vector2i(p, 0), Vector2i(6, 0), Vector2i(p, 0), Vector2i(10, 0), Vector2i(p, 0), Vector2i(14, 0),
		Vector2i(p, 0)] as Array[Vector2i], "the input read on the push's own step wins")


## N09: Example 1 lifts a standing victim. While frozen he is still on the floor, so his SDI is sideways only
## (Ultimate's grounded rule); before this fix every tapped-up push moved him 2 u up (steps 2, 6, 10, 14).
func test_sdi_off_a_lifting_hit_stays_on_the_floor() -> void:
	var up := InputFrame.pack(0, 0, -127)
	assert_eq(_sdi_pushes(func(k: int) -> int: return up if k % 2 == 1 else N), [] as Array[Vector2i], "tapped up")
	var v: Fighter = sim.fighters[1]
	assert_eq([v.y, v.state], [200 * SUB, S.TUMBLE], "still launched from the floor")


## A throw has no hitlag, so it arms no SDI: a later freeze must not push him (audit: sdi_wait after a throw).
func test_a_throw_arms_no_sdi() -> void:
	_setup()
	var a := _stand(0, 220, 1)
	var t := _stand(1, 240, -1)
	t.percent = 80000
	_step([InputFrame.NEUTRAL | InputFrame.GRAB])
	for k in 60:
		_step([InputFrame.pack(0, 127, 0) if t.state == S.HELD else N])
		if not _events("throw").is_empty():
			break
	assert_eq([a.state, t.state == S.TUMBLE or t.state == S.HITSTUN, t.hitlag], [S.THROW, true, 0], "thrown, no freeze")
	assert_eq(t.sdi_wait, -1, "no SDI armed")


func test_hitstun_cancel() -> void:
	# [the press, state_frame before the step, kb_speed, the state after]
	var sh := InputFrame.SHIELD
	var at := InputFrame.ATTACK
	for c in [[sh, 38, 1338, S.AIR_DODGE], [sh, 38, 1339, S.TUMBLE], [sh, 37, 1000, S.TUMBLE],
			[at, 43, 1070, S.AIR_ATTACK], [at, 43, 1071, S.TUMBLE], [at, 42, 1000, S.TUMBLE]]:
		_setup()
		var v: Fighter = sim.fighters[1]
		v.spawn(240, 40)
		v.state = S.TUMBLE
		v.state_frame = c[1]
		v.stun = 20
		v.fly_f = 0
		v.kb_angle = 9000
		v.kb_speed = c[2]
		v.dodged = 0
		_step([N, InputFrame.pack(c[0], 0, 0)])
		var label := "%s, state_frame %d, kb_speed %d" % ["Shield" if c[0] == sh else "Attack", c[1], c[2]]
		assert_eq(v.state, c[3], label)
		if c[3] != S.TUMBLE:
			assert_eq(v.stun, 0, label)


func test_a_shield_held_through_hitstun_air_dodges_when_it_ends() -> void:
	_setup()
	_stand(0, 215, 1)
	var b := _stand(1, 240, -1)
	b.percent = 100000
	_set_into(0, "fsmash")
	assert_false(_until_hit(20).is_empty())
	assert_eq(b.state, S.TUMBLE)
	var shield := InputFrame.pack(InputFrame.SHIELD, 0, 0)
	var free := false
	var steps := 0
	while b.state == S.TUMBLE and not free and steps < 300:
		# He has control on a step that is not frozen once his hitstun has run out, or when the air dodge may cut it
		# (MVP §4.2).
		free = b.hitlag == 0 and (b.stun == 0 or (b.state_frame + 1 >= 39 and b.kb_speed < 1339))
		_step([N, shield])
		steps += 1
	assert_true(free, "no earlier step gave him control")
	assert_eq(b.state, S.AIR_DODGE, "on the first step he has control (step %d)" % steps)
	assert_true(b.dodged == 1 or b.dodged == 2)


## Decision 76: in his own hitlag a press does not age, tapped or held.
func test_presses_do_not_age_during_hitlag() -> void:
	for held in [false, true]:
		_setup()
		var a := _stand(0, 215)
		_stand(1, 240, -1)
		_set_into(0, "fsmash")
		_until_hit(20)
		assert_eq(a.hitlag, 16)
		var jump := InputFrame.pack(InputFrame.JUMP, 0, 0)
		var steps: int = 10 if held else 5
		_step([jump])
		for k in steps:
			_step([jump if held else N])
		assert_eq(a.hitlag, 16 - 1 - steps)
		assert_eq((a.buffer >> 8) & 15, 0, "held" if held else "tapped")


# --- mirroring (§10, §13) ---

## The input as the mirrored run sees it: stick x negated, C_LEFT and C_RIGHT swapped.
static func _mirror_input(input: int) -> int:
	var c := InputFrame.c_dir(input)
	if c == InputFrame.C_LEFT or c == InputFrame.C_RIGHT:
		c = InputFrame.C_LEFT + InputFrame.C_RIGHT - c
	return InputFrame.pack(InputFrame.buttons(input), -InputFrame.stick_x(input), InputFrame.stick_y(input), c,
		InputFrame.held(input, InputFrame.TAP_JUMP))


## Fighter i standing at px (mirrored about x = 240 px when side is -1), facing `facing` (negated in the mirror).
func _mstand(i: int, px: int, facing: int, side: int) -> Fighter:
	return _stand(i, 240 + side * (px - 240), facing * side)


func _mirror_example_1(side: int) -> void:
	_mstand(0, 215, 1, side)
	_mstand(1, 240, -1, side).percent = 60000
	_set_into(0, "fsmash")


func _mirror_bair(side: int) -> void:
	var a: Fighter = sim.fighters[0]
	a.spawn(240 + 25 * side, 180)
	a.facing = side
	_set_into(0, "bair")
	_mstand(1, 240, 1, side)


func _mirror_150(side: int) -> void:
	_mstand(0, 150, 1, side)


func _mirror_370(side: int) -> void:
	_mstand(0, 370, 1, side)


## test_the_attacker_is_pushed_back_by_a_blocked_hit's place: ftilt from 220 px on a shield at 240 px.
func _mirror_block(side: int) -> void:
	_mstand(0, 220, 1, side)
	_set_into(0, "ftilt")
	_mstand(1, 240, -1, side)


func _mirror_air(side: int) -> void:
	var f: Fighter = sim.fighters[0]
	f.spawn(240 + side * (200 - 240), 100)
	f.facing = side


## One fighter's script from [input, steps] parts.
static func _script(parts: Array) -> Array:
	var rows: Array = []
	for part: Array in parts:
		for k in part[1]:
			rows.append([part[0]])
	return rows


## Runs a case twice in lockstep, as written and mirrored about x = 240 px, and compares every fighter after every
## step (MVP §10). setup(side) places the fighters, side -1 being the mirror; script[k] holds step k's inputs.
func _mirrored(label: String, n: int, setup: Callable, script: Array) -> void:
	var runs: Array[Sim] = []
	for side: int in [1, -1]:
		sim = Sim.new(n, 1, 9, Tuning.new(), Fixture.moves())
		setup.call(side)
		runs.append(sim)
	for k in script.size():
		var row: Array = script[k]
		var flipped: Array = []
		for input: int in row:
			flipped.append(_mirror_input(input))
		sim = runs[0]
		_step(row)
		sim = runs[1]
		_step(flipped)
		for i in n:
			var a: Fighter = runs[0].fighters[i]
			var b: Fighter = runs[1].fighters[i]
			var want: Array = [480 * SUB - a.x, a.y, a.vy, a.state, a.state_frame, a.percent, a.stun, a.hitlag,
				a.kb_speed, -a.vx, -a.facing, -a.tilt_x, -a.rebound, posmod(18000 - a.kb_angle, 36000) if a.kb_speed > 0 else 0]
			var got: Array = [b.x, b.y, b.vy, b.state, b.state_frame, b.percent, b.stun, b.hitlag,
				b.kb_speed, b.vx, b.facing, b.tilt_x, b.rebound, b.kb_angle if b.kb_speed > 0 else 0]
			if got != want:
				assert_eq(got, want, "%s: fighter %d after step %d" % [label, i, k + 1])
				return
	assert_true(true, label)


func test_facing_left_mirrors_everything() -> void:
	var still: Array = []
	for k in 75:
		still.append([N, N])
	_mirrored("Example 1", 2, _mirror_example_1, still)
	var di := still.duplicate()
	di[30] = [N, InputFrame.pack(0, -127, -60)]  # the hit is on step 15, the last of 16 frozen steps is step 31
	_mirrored("DI", 2, _mirror_example_1, di)
	var sdi := still.duplicate()
	for k in range(1, 17):
		sdi[14 + k] = [N, InputFrame.pack(0, 90, -90) if k >= 5 and k <= 8 else InputFrame.pack(0, 127, 0)]
	_mirrored("SDI", 2, _mirror_example_1, sdi)
	_mirrored("bair", 2, _mirror_bair, still.slice(0, 60))
	var right := InputFrame.pack(0, 127, 0)
	var left := InputFrame.pack(0, -127, 0)
	_mirrored("dash back", 1, _mirror_150, _script([[N, 10], [left, 13], [N, 5]]))
	_mirrored("skid", 1, _mirror_150, _script([[N, 10], [right, 15], [N, 18]]))
	_mirrored("run turnaround", 1, _mirror_150,
		_script([[N, 10], [right, 15], [left, 1], [InputFrame.pack(InputFrame.JUMP, 0, 0), 1], [N, 40]]))
	_mirrored("teeter", 1, _mirror_370, _script([[N, 10], [InputFrame.pack(0, 64, 0), 50],
		[InputFrame.pack(0, 94, 0), 10], [InputFrame.pack(0, 95, 0), 1], [N, 10]]))
	var block: Array = []
	for k in 45:
		block.append([N, InputFrame.pack(InputFrame.SHIELD, 60, 0)])  # a tilted shield, no flick
	_mirrored("blocked hit", 2, _mirror_block, block)
	var shield := InputFrame.SHIELD
	_mirrored("forward roll", 1, _mirror_150, _script([[N, 10], [InputFrame.pack(shield, 127, 0), 1], [N, 35]]))
	_mirrored("air dodge", 1, _mirror_air, _script([[N, 5], [InputFrame.pack(shield, 90, -40), 1], [N, 100]]))
