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
