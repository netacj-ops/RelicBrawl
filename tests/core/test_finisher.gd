extends GutTest
## The finishing blow (view/finisher.gd): it starts only on a KO nobody can still change, it leaves the sim as it was,
## and its limits hold against every move there is.

const SUB := Fighter.SUB
const NAMES: PackedStringArray = ["knight", "ronin", "gladiator", "huscarl", "chief", "monk"]
const MASH: PackedInt32Array = [InputFrame.JUMP, InputFrame.SHIELD, InputFrame.SPECIAL, InputFrame.ATTACK, InputFrame.SMASH, InputFrame.GRAB]


static func _sim(by: String, percent: int, x: int, blow: int, lives := 1, seed_value := 5, held := 3, gap := 30) -> Dictionary:
	var sim := Sim.new(2, seed_value, lives, Tuning.new(), null, PackedStringArray([by, "huscarl"]), "")
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.x = x + i * gap * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = Fighter.State.IDLE
		f.invuln = 0
		f.facing = 1 if i == 0 else -1
	sim.fighters[1].percent = percent * 1000
	var hit := {}
	for n in 160:
		sim.step(PackedInt32Array([blow if n >= 2 and n < 2 + held else InputFrame.NEUTRAL, InputFrame.NEUTRAL]))
		for e in sim.events:
			if e.type == "hit" and int(e.target) == 1 and Finisher.heavy(e, sim):
				hit = e
		var f: Fighter = sim.fighters[1]
		if not hit.is_empty() and f.launched == 1 and f.hitlag == 0 and f.state == Fighter.State.TUMBLE:
			return {sim = sim, hit = hit}
	return {}


func test_a_blow_that_is_shown_always_ends_the_match() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 77
	var shown := 0
	var special := 0
	for k in 96:
		var dir: int = [InputFrame.C_RIGHT, InputFrame.C_UP, InputFrame.C_DOWN][k % 3]
		var by: String = NAMES[(k / 3) % 6] if k < 72 else "huscarl"  # then the Jarl's held neutral special
		var got := _sim(by, dice.randi_range(120, 260), dice.randi_range(110, 350) * SUB, InputFrame.pack(InputFrame.SMASH, 0, 0, dir) if k < 72 else InputFrame.pack(InputFrame.SPECIAL, 0, 0), 1, 5, 3 if k < 72 else 45)
		if got.is_empty():
			continue
		var sim: Sim = got.sim
		var state: PackedInt64Array = sim.save_state()
		var t: int = Finisher.flight(sim, state, 1)
		assert_eq(sim.save_state(), state, "the sim is as it was")
		if t < 0:
			continue
		shown += 1
		special += int(k >= 72)
		for play in 8:  # everybody presses whatever they like
			sim.load_state(state)
			var held := PackedInt32Array([0, 0])
			for n in t:
				if n % (1 + play) == 0:
					for i in 2:
						held[i] = InputFrame.pack(MASH[dice.randi() % MASH.size()] if dice.randf() < 0.7 else 0, dice.randi_range(-127, 127), dice.randi_range(-127, 127))
				assert_eq(sim.winner(), -1, "not before")
				sim.step(held)
			assert_eq(sim.winner(), 0, "%s, %d frames: the loser is out, on that frame" % [by, t])
	assert_gt(special, 3, "the Jarl's special too")
	assert_gt(shown, 15, "and it is shown often enough to mean something")
	gut.p("shown %d of 96, %d with the special" % [shown, special])


func test_a_weak_launch_is_not_shown() -> void:
	var got := _sim("knight", 60, 240 * SUB, InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT))
	assert_false(got.is_empty(), "it does launch")
	if not got.is_empty():
		assert_eq(Finisher.flight(got.sim, got.sim.save_state(), 1), -1, "nowhere near a line")


func test_only_the_last_life_of_the_last_side() -> void:
	var rules := MatchRules.new()
	rules.teams = PackedInt32Array([0, 0, 1, 1])
	var sim := Sim.new(4, 5, 1, Tuning.new(), null, PackedStringArray(), "", 0, rules)
	assert_false(Finisher.last(sim, 3), "a team mate is still in")
	sim.fighters[2].lives = 0
	assert_true(Finisher.last(sim, 3))
	sim.fighters[3].lives = 2
	assert_false(Finisher.last(sim, 3))
	var free := Sim.new(3, 5, 1, Tuning.new())
	assert_false(Finisher.last(free, 2), "two others still fight on")


func test_the_heavy_blows() -> void:
	var got := _sim("knight", 200, 240 * SUB, InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT))
	assert_false(got.is_empty(), "a smash is one")
	assert_true(_sim("knight", 200, 240 * SUB, InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT), 1, 5, 3, 18).is_empty(), "its weak part by the hilt is not")
	for who: String in ["huscarl", "chief", "knight", "monk"]:
		var moves: Moves = Sim.new(2, 5, 1, Tuning.new(), null, PackedStringArray([who, who])).fighters[0]._moves
		for m: String in Finisher.HEAVY[who] + Finisher.CRUSH.get(who, []):
			assert_true(moves.names.has(m), "%s has %s" % [who, m])


## SOONEST, TRAVEL, FALL and REACH are the most that is in content/: a new move past them needs new numbers here.
func test_nothing_is_faster_than_the_limits() -> void:
	for who in NAMES:
		var moves: Moves = Sim.new(2, 5, 1, Tuning.new(), null, PackedStringArray([who, who])).fighters[0]._moves
		for id in moves.names.size():
			var mv: Moves.Move = moves.get_move(id)
			if mv == null:
				continue
			for h in mv.hitboxes:
				for at: Vector2i in [Vector2i(h.x, h.y), Vector2i(h.x2, h.y2)]:
					assert_lte(Vector2(at.x, at.y + Fighter.HEIGHT_PX / 2).length() + h.r + 12.0, Finisher.REACH / float(SUB), "%s %s reaches" % [who, mv.name])
			var gone := 0.0
			for k in 60:
				for n in mv.movement.size():
					if k >= mv.movement[n].x and k <= mv.movement[n].y:
						var more: Vector2i = mv.fuller[n] if n < mv.fuller.size() else Vector2i.ZERO
						gone += Vector2(absi(mv.movement[n].z) + absi(more.x) + absi(mv.steer[n]), absi(mv.rise[n].x) + absi(more.y)).length()
						assert_lte(mv.rise[n].x, Finisher.FALL, "%s %s falls" % [who, mv.name])
				assert_lte(gone, float(Finisher.TRAVEL) * (k + 1), "%s %s travels, frame %d" % [who, mv.name, k])


## The chunks: one low hop on the floor, then they lie; past the edge they fall on. The slow beat costs them no way.
func test_the_chunks_hop_once_and_lie() -> void:
	var sim := Sim.new(2, 5, 1, Tuning.new())
	var floor_y: float = sim.stage.floor_y / float(SUB)
	var show := Finisher.new()
	show.fx = autofree(Effects.new())
	show.fx.sheets = JSON.parse_string(FileAccess.get_file_as_string("res://art/fx/fx.json")).fx
	var over := {at = Vector2(sim.stage.floor_left / SUB + 60, floor_y - 60), v = Vector2(1, 2), turn = 0.0, spin = 9.0, half = Vector2(5, 6), lie = 90.0, stick = INF, big = false, hops = 1, hit = 0, rest = false, bleed = -99.0, near = -1.0}
	var past := {at = Vector2(sim.stage.floor_right / SUB + 20, floor_y - 60), v = Vector2(1, 2), turn = 0.0, spin = 9.0, half = Vector2(5, 6), lie = 90.0, stick = INF, big = false, hops = 1, hit = 0, rest = false, bleed = -99.0, near = -1.0}
	show._show = {who = 0, done = 2, clock = 0.0, chunks = [over, past], bits = [], drops = [], marks = [], flown = 5}
	var ups := 0
	for k in 80:
		var fell: bool = over.v.y > 0.0
		show._fly(sim, 1.0)
		ups += int(fell and over.v.y < 0.0)
	assert_eq(ups, 1)
	assert_true(over.rest and not past.rest)
	assert_almost_eq(over.at.y, floor_y - 5.0, 1.1, "on the floor")
	assert_gt(past.at.y, floor_y)
	for k in 500:
		show._drop(Vector2.ZERO, Vector2.ZERO, k)
		show._mark(Vector2.ZERO, "gore_splash", 0)
	assert_eq([show._show.drops.size(), show._show.marks.size()], [Finisher.MOST_DROPS, Finisher.MOST_MARKS], "never more")
	show._show = {}
	show.free()


## The release at full speed, then the slow beat, then full speed again; the whole at most 2.5 s with the freeze.
func test_the_time_it_takes() -> void:
	assert_eq(Finisher.clock(1) - Finisher.clock(0), 1.0)
	assert_eq(Finisher.clock(Finisher.SLOW_FROM + 1) - Finisher.clock(Finisher.SLOW_FROM), Finisher.PACE)
	assert_eq(Finisher.clock(60) - Finisher.clock(59), 1.0)
	assert_lte(Sim.FINISH_FREEZE + Finisher.BURST + Finisher.FLAT, 150)
	for kind: String in Finisher.WAYS:
		assert_eq(Finisher.WAYS[kind].size(), 3)


func test_the_switch_is_kept() -> void:
	var was: Array = [Finisher.on, Finisher.path]
	Finisher.path = "user://test_finisher.cfg"
	Finisher.set_on(false)
	Finisher.on = true
	Finisher._loaded = false
	Finisher.load_saved()
	assert_false(Finisher.on)
	DirAccess.remove_absolute(Finisher.path)
	Finisher.path = was[1]
	Finisher.on = was[0]


func test_a_won_match_lets_the_spark_burn_out() -> void:
	var sim := Sim.new(2, 5, 1, Tuning.new(), null, PackedStringArray(["knight", "huscarl"]), "")
	sim.fighters[0].hitlag = 5  # the sim stops with it
	var fx: Effects = autofree(Effects.new())
	assert_true(fx._frozen(0, sim.fighters))
	fx.over = 1
	assert_false(fx._frozen(0, sim.fighters))
