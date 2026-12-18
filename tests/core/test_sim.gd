extends GutTest
## PLAN §12.2 / §14 M0: the sim is deterministic, its state round-trips, and it fits the rollback budget.


## Seeded random inputs for every player for `frames` frames, so tests replay the same "match".
func _script_inputs(frames: int, players: int, seed_value: int) -> Array[PackedInt32Array]:
	var r := Rng.new(seed_value)
	var out: Array[PackedInt32Array] = []
	for f in frames:
		var frame := PackedInt32Array()
		for p in players:
			var buttons: int = InputFrame.JUMP if r.chance_permille(80) else 0
			frame.append(InputFrame.pack(buttons, r.range_int(-127, 127), r.range_int(-127, 127)))
		out.append(frame)
	return out


func _run(sim: Sim, script: Array[PackedInt32Array], from: int, to: int) -> void:
	for f in range(from, to):
		sim.step(script[f])


func test_input_frame_round_trip() -> void:
	var f: int = InputFrame.pack(InputFrame.JUMP | InputFrame.GRAB, -127, 90)
	assert_eq(InputFrame.buttons(f), InputFrame.JUMP | InputFrame.GRAB)
	assert_eq(InputFrame.stick_x(f), -127)
	assert_eq(InputFrame.stick_y(f), 90)
	assert_eq(InputFrame.stick_x(InputFrame.NEUTRAL), 0)


func test_same_inputs_same_result() -> void:
	var script := _script_inputs(900, 4, 2024)
	var a := Sim.new(4, 5)
	var b := Sim.new(4, 5)
	_run(a, script, 0, 900)
	_run(b, script, 0, 900)
	assert_eq(a.checksum(), b.checksum())
	assert_eq(a.save_state(), b.save_state())


func test_different_inputs_different_result() -> void:
	var a := Sim.new(4, 5)
	var b := Sim.new(4, 5)
	_run(a, _script_inputs(300, 4, 1), 0, 300)
	_run(b, _script_inputs(300, 4, 2), 0, 300)
	assert_ne(a.checksum(), b.checksum())


func test_rollback_load_and_resimulate_matches() -> void:
	# What rollback netcode does: save, run on, go back, run the same frames again.
	var script := _script_inputs(600, 4, 77)
	var sim := Sim.new(4, 9)
	_run(sim, script, 0, 300)
	var saved: PackedInt64Array = sim.save_state()
	_run(sim, script, 300, 600)
	var expected: int = sim.checksum()
	sim.load_state(saved)
	assert_eq(sim.frame, 300)
	_run(sim, script, 300, 600)
	assert_eq(sim.checksum(), expected)


func test_fighters_land_and_stand_on_the_floor() -> void:
	var sim := Sim.new(4, 1)
	var idle := PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL])
	for i in 120:
		sim.step(idle)
	for f in sim.fighters:
		assert_eq(f.ground, 0)
		assert_eq(f.state, Fighter.State.IDLE)
		assert_eq(f.y, sim.stage.floor_y)


func test_every_field_round_trips_through_save_and_load() -> void:
	# A field missing from Fighter.FIELDS would silently break rollback.
	var sim := Sim.new(4, 3)
	_run(sim, _script_inputs(400, 4, 11), 0, 400)
	var copy := Sim.new(4, 99)
	copy.load_state(sim.save_state())
	for i in 4:
		for prop in sim.fighters[i].get_property_list():
			if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not String(prop.name).begins_with("_"):
				assert_eq(copy.fighters[i].get(prop.name), sim.fighters[i].get(prop.name), "P%d %s" % [i + 1, prop.name])


func test_step_fits_rollback_budget() -> void:
	# PLAN §8.3: one step for 4 fighters under 1 ms, so 8 re-simulated frames fit in a 16.7 ms frame.
	var script := _script_inputs(2000, 4, 3)
	var sim := Sim.new(4, 3)
	var start: int = Time.get_ticks_usec()
	_run(sim, script, 0, 2000)
	var per_step_us: float = (Time.get_ticks_usec() - start) / 2000.0
	gut.p("sim step: %.1f us" % per_step_us)
	assert_lt(per_step_us, 1000.0)


# --- Events and three fighters (overhaul stream 6) ---

const Fixture := preload("res://tests/core/combat_fixture.gd")
const N := InputFrame.NEUTRAL
const JAB := InputFrame.NEUTRAL | InputFrame.ATTACK


static func _stand(sim: Sim, i: int, px: int, facing: int) -> Fighter:
	var f: Fighter = sim.fighters[i]
	f.spawn(px, 200)
	f.ground = 0
	f.state = Fighter.State.IDLE
	f.state_frame = 0
	f.facing = facing
	return f


## Steps `first`, then neutral rows, until a step has `type` events; returns them, or [] after `steps` steps.
static func _until(sim: Sim, type: String, first: Array, steps: int) -> Array[Dictionary]:
	var row := PackedInt32Array(first)
	for k in steps:
		sim.step(row)
		row.fill(N)
		var out: Array[Dictionary] = []
		for e in sim.events:
			if e.type == type:
				out.append(e)
		if not out.is_empty():
			return out
	return []


## The view (camera kill look, shake) reads `tumble` as "this hit made a new launch". A flinch is none, and nor is
## a weak hit on a fighter still flying from someone else's launch: it stacks nothing, though he is in TUMBLE.
func test_a_hit_that_launches_nothing_has_no_tumble() -> void:
	var sim := Sim.new(3, 1, 9, Tuning.new(), Fixture.moves())
	_stand(sim, 0, 240, 1)
	var t := _stand(sim, 1, 260, -1)
	_stand(sim, 2, 400, -1)
	var hits := _until(sim, "hit", [JAB, N, N], 12)
	assert_eq(hits.size(), 1)
	assert_eq(t.state, Fighter.State.HITSTUN, "a 0 % jab is a flinch")
	assert_false(hits[0].get("tumble", true), "a flinch")
	sim = Sim.new(3, 1, 9, Tuning.new(), Fixture.moves())
	_stand(sim, 0, 240, 1)
	t = _stand(sim, 1, 260, -1)
	_stand(sim, 2, 400, -1)
	t.ground = -1
	t.state = Fighter.State.TUMBLE
	t.hitlag = 30  # frozen in P3's launch until the jab lands
	t.stun = 60
	t.kb_speed = 20000
	t.kb_angle = 4500
	t.kb_from = 3
	hits = _until(sim, "hit", [JAB, N, N], 12)
	assert_eq(hits.size(), 1)
	assert_eq([t.state, t.kb_from, t.kb_speed], [Fighter.State.TUMBLE, 3, 20000], "P3's launch goes on")
	assert_false(hits[0].get("tumble", true), "the jab launched nothing")
	sim = Sim.new(3, 1, 9, Tuning.new(), Fixture.moves())
	_stand(sim, 0, 240, 1)
	t = _stand(sim, 1, 260, -1)
	_stand(sim, 2, 400, -1)
	t.percent = 150000
	hits = _until(sim, "hit", [InputFrame.pack(InputFrame.ATTACK, 40, 0), N, N], 20)
	assert_eq(hits.size(), 1)
	assert_eq(t.state, Fighter.State.TUMBLE, "a forward attack at 150 % launches")
	assert_true(hits[0].get("tumble", false), "a new launch")


## The throw event says whether it launched (the view shakes on it, as on a hit).
func test_a_back_throw_at_120_percent_has_tumble() -> void:
	var sim := Sim.new(2, 1, 9, Tuning.new(), Fixture.moves())
	_stand(sim, 0, 220, 1)
	var t := _stand(sim, 1, 240, -1)
	t.percent = 120000
	assert_eq(_until(sim, "grab", [N | InputFrame.GRAB, N], 20).size(), 1, "caught")
	var throws := _until(sim, "throw", [InputFrame.pack(0, -127, 0), N], 60)
	assert_eq(throws.size(), 1)
	if throws.size() == 1:
		assert_eq(throws[0].dir, 1, "the back throw")
		assert_eq(t.state, Fighter.State.TUMBLE)
		assert_true(throws[0].get("tumble", false))


## Two fighters jab a third on the same frame: whoever sits in which seat, the same launch. L (left, at 120 %:
## more rage, the bigger knockback) beats R; on an exact tie (both at 0 %) the lower player number wins, as MVP §5
## says, and only the direction can differ.
func test_two_hits_on_one_frame_launch_the_same_in_every_seat_order() -> void:
	var orders := [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]  # seats of T, L, R
	for tie in [false, true]:
		var seen := []
		for o: Array in orders:
			var sim := Sim.new(3, 1, 9, Tuning.new(), Fixture.moves())
			var t := _stand(sim, o[0], 240, 1)
			_stand(sim, o[1], 218, 1).percent = 0 if tie else 120000
			_stand(sim, o[2], 262, -1)
			var row := [N, N, N]
			row[o[1]] = JAB
			row[o[2]] = JAB
			var hits := _until(sim, "hit", row, 12)
			assert_eq(hits.size(), 2, "both land on one frame, order %s" % [o])
			var winner: int = t.kb_from - 1
			if tie:
				assert_eq(winner, mini(o[1], o[2]), "the tie: the lower player number, order %s" % [o])
				seen.append([t.kb_speed, t.percent, t.state])
			else:
				assert_eq(winner, o[1], "L's bigger hit, order %s" % [o])
				seen.append([t.kb_speed, t.kb_angle, t.percent, t.state, t.facing])
		for k in seen.size():
			assert_eq(seen[k], seen[0], "tie %s, order %s" % [tie, orders[k]])


## The landing dust is a keyed "land" event (so a rollback can add or take it back), once per landing, at his feet.
func test_a_landing_is_one_land_event_at_his_feet() -> void:
	var sim := Sim.new(2, 1, 9, Tuning.new(), Fixture.moves())
	var f := _stand(sim, 0, 240, 1)
	_stand(sim, 1, 400, -1)
	f.ground = -1
	f.state = Fighter.State.AIR
	f.y -= 20 * Fighter.SUB
	var lands := _until(sim, "land", [N, N], 60)
	assert_eq(lands.size(), 1)
	if lands.size() == 1:
		assert_eq([lands[0].player, lands[0].state, lands[0].y], [0, Fighter.State.LANDING, sim.stage.floor_y])
	assert_true(_until(sim, "land", [N, N], 30).is_empty(), "once: standing on is no landing")
