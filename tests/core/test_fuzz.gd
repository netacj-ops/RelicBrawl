extends GutTest
## Random fights that must keep the rules, from the full audit (FUZZ-4; the gaps COMBAT-4, DATA-4 and DEFENCE-6 name).
## Two seeds of the pressure mix on the real content with every invariant of fuzz_lib.gd's Checker and its rest
## check; one rollback pass (wrong guesses, then a load and a re-step, on the same Sim and on a fresh one) through
## states the hand-written rollback tests never save: the ledge, lying, the lock, a broken shield; and a 2-player
## world fed mirrored inputs that must stay its own mirror. About 7 s. A failure prints the kind, the frame and the
## seed; fuzz_lib.gd's replay() and shrink() turn that into a short input script.

const Lib := preload("res://tests/core/fuzz_lib.gd")


func test_invariants_two_seeds() -> void:
	var hits := 0
	for sd in [1, 2]:
		var r: Dictionary = Lib.run_match(Lib.Mix.PRESSURE, 4 if sd == 1 else 3, sd, 1400, 1600, true, 99)
		var c = r.checker
		if c.count > 0:
			gut.p(c.report())
		assert_eq(c.count, 0, c.label)
		hits += c.hits
	assert_gt(hits, 10, "the matches really fight")


func test_rollback_one_seed() -> void:
	var players := 3
	var frames := 700
	var sim: Sim = Lib.make_sim(players, 99, true)
	var gen = Lib.Gen.new(Lib.Mix.BIASED, players, 7)
	gen.survive = 900
	var script: Array[PackedInt32Array] = []
	var states: Array[PackedInt64Array] = []
	var events := PackedStringArray()
	for f in frames:
		states.append(sim.save_state())
		script.append(gen.next(sim))
		sim.step(script[f])
		events.append(str(sim.events))
	states.append(sim.save_state())
	var b: Sim = Lib.make_sim(players, 99, true)
	var r := Rng.new(99)
	var f := 0
	var bad := 0
	while f < frames and bad == 0:
		var n: int = mini(r.range_int(1, 8), frames - f)
		var saved: PackedInt64Array = b.save_state()
		for k in n:  # wrong guesses: every player repeats the input of the frame before the rollback
			b.step(script[maxi(f - 1, 0)])
		b.load_state(saved)
		var fresh: Sim = Lib.make_sim(players, 99, true, 4242)
		fresh.load_state(saved)
		for k in n:
			b.step(script[f + k])
			fresh.step(script[f + k])
			if b.save_state() != states[f + k + 1] or fresh.save_state() != states[f + k + 1] or str(b.events) != events[f + k]:
				bad += 1
				gut.p("rollback mismatch: loaded at frame %d, re-step %d" % [f, f + k])
				break
		f += n
	assert_eq(bad, 0, "a load and a re-step give the straight run's states and events")


func test_a_two_player_world_is_its_own_mirror() -> void:
	var sim: Sim = Lib.make_sim(2, 99, true)
	var gen = Lib.Gen.new(Lib.Mix.BIASED, 2, 5)
	gen.survive = 900
	var hits := 0
	for f in 1500:
		var inputs: PackedInt32Array = gen.next(sim)
		inputs[0] = Lib.norm(inputs[0])
		inputs[1] = Lib.mirror_input(inputs[0])
		sim.step(inputs)
		for e: Dictionary in sim.events:
			hits += 1 if e.type == "hit" else 0
		var d: String = Lib.compare(sim, sim, true)
		if d != "":
			fail_test("frame %d: %s" % [f, d])
			return
	assert_gt(hits, 4, "they traded hits")


## Named fighters (overhaul Stream 0): mixed match-ups on every stage, through each fighter's own moves and tuning,
## with every invariant. The case list prints the fighters, so a fallback to the default moves cannot pass silently.
func test_named_fighters_on_every_stage() -> void:
	var names: PackedStringArray = Sim.fighter_list()
	assert_gte(names.size(), 2, "two fighters or more")
	var tuning := Tuning.from_file()
	var moves := Moves.from_file()
	var hits := 0
	var k := 0
	for stage_id: String in StageView.IDS:
		var players := 2 + k % 3
		var who := PackedStringArray()
		for i in players:
			who.append(names[(k + i) % names.size()])
		var sim := Sim.new(players, 40 + k, 99, tuning, moves, who, stage_id)
		for i in players:
			assert_ne(sim.fighters[i]._moves, moves, "%s: %s has his own moves, not the default" % [stage_id, who[i]])
		var gen = Lib.Gen.new(Lib.Mix.PRESSURE, players, 40 + k)
		var chk = Lib.Checker.new(sim, "%s %s" % [stage_id, " v ".join(who)])
		gut.p("fuzz case: " + chk.label)
		for f in 900:
			var ended: bool = sim.winner() != -1
			chk.before_step()
			sim.step(gen.next(sim))
			chk.after_step(ended)
		if chk.count > 0:
			gut.p(chk.report())
		assert_eq(chk.count, 0, "" if chk.count == 0 else chk.label + "\n" + chk.report())
		hits += chk.hits
		k += 1
	assert_gt(hits, 10, "the matches really fight")


## The same rules with the Knight in every fight, against each of the others and in a four-player one. His own tuning (weight, gravity, turn,
## grip) and his longsword's long moves go through every state rule.
func test_the_knight_in_fuzzed_fights() -> void:
	var tuning := Tuning.from_file()
	var moves := Moves.from_file()
	var hits := 0
	var cases := [["temple", ["knight", "gladiator"]], ["swamp", ["ronin", "knight"]], ["causeway", ["knight", "knight"]],
		["colosseum", ["ronin", "gladiator", "knight", "ronin"]]]
	for k in cases.size():
		var who := PackedStringArray(cases[k][1])
		var sim := Sim.new(who.size(), 70 + k, 99, tuning, moves, who, cases[k][0])
		var gen = Lib.Gen.new(Lib.Mix.PRESSURE, who.size(), 70 + k)
		var chk = Lib.Checker.new(sim, "%s %s" % [cases[k][0], " v ".join(who)])
		gut.p("fuzz case: " + chk.label)
		for f in 900:
			var ended: bool = sim.winner() != -1
			chk.before_step()
			sim.step(gen.next(sim))
			chk.after_step(ended)
		if chk.count > 0:
			gut.p(chk.report())
		assert_eq(chk.count, 0, chk.label)
		hits += chk.hits
	assert_gt(hits, 5, "the fights were real: hits landed")


## The checker's own eye at the platform's lower corner: the Jarl's dive that steers in under it (a machine-played match, his real step)
## only grazes it with his box, his diamond body stays clear; one step through the platform's side is still caught.
func test_the_checker_at_the_lower_corner() -> void:
	for case: Array in [[Vector2i(21248, 69048), Vector2i(22353, 71748), false], [Vector2i(21248, 66000), Vector2i(26000, 71900), true]]:
		for side in 2:
			var sim: Sim = Lib.make_sim(2, 99, true)
			var f: Fighter = sim.fighters[0]
			var chk = Lib.Checker.new(sim, "corner")
			f.state = Fighter.State.AIR
			f.ground = -1
			for k in 2:
				f.x = case[k].x if side == 0 else sim.stage.floor_left + sim.stage.floor_right - case[k].x
				f.y = case[k].y
				if k == 0:
					chk.before_step()
			chk.after_step(false)
			assert_eq(chk.kinds.has("crossed_stage"), case[2], "from %s to %s, side %d" % [case[0], case[1], side])
