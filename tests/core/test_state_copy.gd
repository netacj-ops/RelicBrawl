extends GutTest
## Fighter.write_state / read_state are written out field by field (the 4-player lag hunt, 23 Dec). They must give the
## very numbers the by-name versions give, in the same places: a saved state, a checksum and a replay stay as they were.

const Fixture := preload("res://tests/core/combat_fixture.gd")


## A field added to FIELDS and forgotten in the written-out copies, or put in the wrong place, shows here.
func test_every_field_is_written_and_read_in_its_place() -> void:
	var n: int = Fighter.FIELDS.size()
	var f: Fighter = Sim.new(2, 5, 3, Tuning.new(), Fixture.moves()).fighters[0]
	for i in n:
		f.set(Fighter.FIELDS[i], i + 1)
	var out := PackedInt64Array()
	out.resize(n + 2)
	out[0] = -7
	out[n + 1] = -7
	f.write_state(out, 1)
	for i in n:
		assert_eq(out[1 + i], i + 1, "%s is written at %d" % [Fighter.FIELDS[i], i])
	assert_eq([out[0], out[n + 1]], [-7, -7], "and nothing beside them")
	var src := PackedInt64Array()
	for i in n:
		src.append(200 + i)
	f.read_state(src, 0)
	for i in n:
		assert_eq(f.get(Fighter.FIELDS[i]), 200 + i, "%s is read from %d" % [Fighter.FIELDS[i], i])
	assert_eq(f._move0, -1, "no sweep until the next step, as before")


## A long four-player match, the same every run (the CPU's brain is a pure function of the sim): on every frame every
## fighter's written-out save equals the by-name one, and a state loaded the new way steps on exactly as one loaded the old.
func test_old_and_new_saves_are_equal_over_a_long_four_player_match() -> void:
	var sim := Sim.new(4, 5, 3, Tuning.new(), Fixture.moves())
	var old_way := Sim.new(4, 5, 3, Tuning.new(), Fixture.moves())
	var n: int = Fighter.FIELDS.size()
	var a := PackedInt64Array()
	var b := PackedInt64Array()
	a.resize(n)
	b.resize(n)
	var differ := 0
	var hits := 0
	var states := {}
	for frame in 3600:
		var inputs := PackedInt32Array()
		for p in 4:
			inputs.append(Bot.think(sim, p, Bot.Mode.FIGHT))
		if frame % 7 == 0:  # a rollback's load, the new way and the old: both must go on alike
			var saved: PackedInt64Array = sim.save_state()
			sim.load_state(saved)
			for p in 4:
				old_way.fighters[p].read_state_by_name(saved, Sim.HEADER + p * n)
				old_way.fighters[p].write_state_by_name(a, 0)
				sim.fighters[p].write_state(b, 0)
				differ += 1 if a != b else 0
		sim.step(inputs)
		for e in sim.events:
			hits += 1 if e.type == "hit" else 0
		for f in sim.fighters:
			f.write_state(a, 0)
			f.write_state_by_name(b, 0)
			differ += 1 if a != b else 0
			states[f.state] = true
	assert_eq(differ, 0, "saves that differ between the written-out and the by-name way")
	assert_gt(hits, 20, "the match really fights")
	assert_gt(states.size(), 12, "and goes through many states")
