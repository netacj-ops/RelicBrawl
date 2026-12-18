extends GutTest
## More than one fighter (content/fighters): each player's moves and tuning are his own, and a sim started with
## the same names steps the same way, also through a rollback.

const N := InputFrame.NEUTRAL
const NAMES := ["gladiator", "ronin"]


func _sim(names: Array = NAMES, tuning: Tuning = null) -> Sim:
	return Sim.new(names.size(), 1, 9, tuning if tuning != null else Tuning.new(), null, PackedStringArray(names))


## On the floor, standing, at x px: a fresh fighter is still on his spawn platform.
static func _place(g: Fighter, px: int, facing: int) -> void:
	g.spawn(px, 200)
	g.ground = 0
	g.state = Fighter.State.IDLE
	g.state_frame = 0
	g.facing = facing


func test_the_fighter_files_load() -> void:
	assert_eq(Sim.fighter_list(), PackedStringArray(["gladiator", "ronin"]))
	for name: String in Sim.fighter_list():
		var def: Dictionary = Sim.fighter_def(name)
		assert_false(def.is_empty(), name)
		var moves := Moves.from_file(Sim.MOVES_DIR + def.moves + ".json")
		assert_eq(moves.errors, PackedStringArray(), name + "'s moves")
		assert_false(moves.is_empty(), name + "'s moves")
	assert_eq(Sim.fighter_def("nobody"), {})
	assert_eq(Sim.fighter_def("../tuning"), {})


func test_each_fighter_has_his_own_moves_and_tuning() -> void:
	var sim := _sim()
	var g: Fighter = sim.fighters[0]
	var r: Fighter = sim.fighters[1]
	assert_same(g._t, sim.tuning, "no overrides: the sim's own tuning, so the F4 panel reaches him at once")
	assert_eq([r._t.weight, r._t.walk_speed, r._t.dash_speed, r._t.run_speed, r._t.air_speed], [90, 750, 1205, 1125, 589])
	assert_eq(r._t.gravity, sim.tuning.gravity, "the rest is the sim's")
	var jab := Moves.id_of("jab1")
	assert_ne(g._moves, r._moves)
	assert_eq(g._moves.get_move(jab).hitboxes[1].x, Moves.from_file(Sim.MOVES_DIR + "short_sword.json").get_move(jab).hitboxes[1].x)
	assert_eq(r._moves.get_move(jab).hitboxes[2].x, 35, "katana.json's jab tip on its first frame (on the drawn blade)")


func test_two_ronins_share_one_moves_file() -> void:
	var sim := _sim(["ronin", "ronin"])
	assert_same(sim.fighters[0]._moves, sim.fighters[1]._moves)


func test_a_tuning_change_reaches_the_overridden_fighter_but_keeps_his_values() -> void:
	var sim := _sim()
	sim.tuning.gravity += 7
	sim.tuning.walk_speed = 500
	sim.apply_tuning()  # what the F4 panel and F5 do
	var r: Fighter = sim.fighters[1]
	assert_eq(r._t.gravity, sim.tuning.gravity)
	assert_eq(r._t.walk_speed, 750, "his own walk stays on top")
	assert_eq(sim.fighters[0]._t.walk_speed, 500)


func test_the_ronin_walks_faster_by_his_own_data() -> void:
	var sim := _sim()
	var from: Array[int] = [sim.fighters[0].x, sim.fighters[1].x]
	var walk := InputFrame.pack(0, 50, 0)  # a part push: a walk, not a dash
	for i in 40:
		sim.step(PackedInt32Array([walk, InputFrame.pack(0, -50, 0)]))
	var g: int = sim.fighters[0].x - from[0]
	var r: int = from[1] - sim.fighters[1].x
	assert_gt(g, 0)
	assert_gt(r, g, "750 against 618 sub-px a frame")


func test_his_jab_swings_his_own_hitboxes() -> void:
	var sim := _sim()
	_place(sim.fighters[0], 100, 1)
	_place(sim.fighters[1], 250, 1)
	var press := InputFrame.pack(InputFrame.ATTACK, 0, 0)
	sim.step(PackedInt32Array([press, press]))
	var seen := [0, 0]
	for i in 12:
		sim.step(PackedInt32Array([N, N]))
		for p in 2:
			seen[p] = maxi(seen[p], sim.hitboxes(p).size())
	for p in 2:  # one box a hit id at a time: a box that follows the drawn blade is one entry a drawing
		var ids := {}
		for h: Moves.Hitbox in sim.fighters[p]._moves.get_move(Moves.id_of("jab1")).hitboxes:
			ids[h.id] = true
		assert_eq(seen[p], ids.size())


## The victim's weight sets the launch: the lighter Ronin flies faster from the same hit.
func test_knockback_uses_the_victims_weight() -> void:
	var speeds: Array[int] = []
	for victim: String in ["gladiator", "ronin"]:
		var sim := _sim(["gladiator", victim])
		var a: Fighter = sim.fighters[0]
		var t: Fighter = sim.fighters[1]
		_place(a, 150, 1)
		_place(t, 174, -1)
		t.percent = 100000
		sim.step(PackedInt32Array([InputFrame.pack(InputFrame.ATTACK, 0, 0), N]))
		var speed := 0
		for i in 20:
			sim.step(PackedInt32Array([N, N]))
			speed = maxi(speed, t.kb_speed)
		speeds.append(speed)
	assert_gt(speeds[0], 0, "the jab landed")
	assert_gt(speeds[1], speeds[0], "weight 90 against 100")


## A save, steps, a load and the same steps again: the same state, with two different fighters.
func test_rollback_with_two_fighters_replays_exactly() -> void:
	var sim := _sim(["ronin", "gladiator"])
	var plan: Array[PackedInt32Array] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 400:
		plan.append(PackedInt32Array([InputFrame.pack(rng.randi() & 0x4F, rng.randi_range(-127, 127), rng.randi_range(-127, 127)),
			InputFrame.pack(rng.randi() & 0x4F, rng.randi_range(-127, 127), rng.randi_range(-127, 127))]))
	for i in 100:
		sim.step(plan[i])
	var saved := sim.save_state()
	for i in range(100, 400):
		sim.step(plan[i])
	var end := sim.checksum()
	sim.load_state(saved)
	for i in range(100, 400):
		sim.step(plan[i])
	assert_eq(sim.checksum(), end)
	var straight := _sim(["ronin", "gladiator"])
	for i in 400:
		straight.step(plan[i])
	assert_eq(straight.checksum(), end, "a new sim with the same names and inputs")
	var swapped := _sim(["gladiator", "ronin"])
	for i in 400:
		swapped.step(plan[i])
	assert_ne(swapped.checksum(), end, "the names matter: they are start state")


## A fighter file's tuning is checked as it loads: an unknown key and a value that is not a whole number are both
## refused (int() would cut 92.5 to 92), and his other values still apply.
func test_a_bad_tuning_override_is_refused() -> void:
	var sim := _sim()
	sim._overrides[1] = {"no_such_value": 5, "weight": 92.5, "walk_speed": 800.0}
	sim.apply_tuning()
	assert_push_error("Fighter ronin's tuning")
	var r: Fighter = sim.fighters[1]
	assert_eq(r._t.errors.size(), 2, str(r._t.errors))
	assert_eq(r._t.weight, sim.tuning.weight, "92.5 refused: the sim's weight stays")
	assert_eq(r._t.walk_speed, 800, "800.0 is a whole number: JSON gives every number as a float")
