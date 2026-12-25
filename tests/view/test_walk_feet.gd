extends GutTest
## The walk follows the ground drawing by drawing (FramePlayer.walk_on, the "ground" list in a fighter's frames json):
## the planted foot stays put, and the legs go at a man's pace. The owner, 22 Dec 2026, on the slower walks: "Yes, slower".

const SLOWED: PackedStringArray = ["chief", "knight", "gladiator", "ronin"]


static func _walk(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/%s/%s.json" % [id, id])).anims.walk


## px of the picture he covers a tick at full stick (main.gd: the world is drawn x2).
static func _pace(id: String) -> float:
	return int(Sim.fighter_def(id).tuning.walk_speed) * 2.0 / Fighter.SUB


func test_one_number_is_the_same_step_for_every_drawing_as_before() -> void:
	assert_almost_eq(FramePlayer.walk_on(5.0, 2.0, 10.0), 4.0, 0.0001)
	assert_almost_eq(FramePlayer.walk_on(9.5, 0.25, 4.75), 0.75, 0.0001)


func test_a_list_gives_each_drawing_its_own_ground() -> void:
	var each := [2.0, 8.0, 4.0]
	assert_almost_eq(FramePlayer.walk_on(each, 0.0, 1.0), 0.5, 0.0001, "half of the short drawing")
	assert_almost_eq(FramePlayer.walk_on(each, 0.5, 1.0 + 4.0), 1.5, 0.0001, "over its end, half into the long one")
	assert_almost_eq(FramePlayer.walk_on(each, 0.0, 14.0 * 3 + 2.0 + 8.0 + 1.0), 3 * 3 + 2.25, 0.0001, "three cycles and on, with nothing lost at the ends")
	assert_almost_eq(FramePlayer.walk_on([0.0, 4.0], 0.0, 2.0), 1.5, 0.01, "a drawing with no ground is passed, not a stall")


func test_the_planted_foot_stays_put_on_the_slowed_walks() -> void:
	for id in SLOWED:
		var each: Array = _walk(id).ground
		assert_eq(each.size(), int(_walk(id).frames), "%s: a value for every drawing" % id)
		var cycle := 0.0
		for g: float in each:
			cycle += g
		var phase := 0.0
		var shown := {}  # drawing -> ticks
		var ticks := 0
		while phase < each.size() * 5:
			var k := int(phase) % each.size()
			var before := phase
			phase = FramePlayer.walk_on(each, phase, _pace(id))
			if int(phase) == int(before):  # inside one drawing his body moves just as far as its foot is drawn to move back
				assert_almost_eq((phase - before) * float(each[k]), _pace(id), 0.0001, "%s, drawing %d" % [id, k])
			shown[k] = shown.get(k, 0) + 1
			ticks += 1
		assert_almost_eq(ticks * _pace(id), 5 * cycle, _pace(id), "%s: five cycles cover five times the ground his feet are drawn to cover" % id)
		assert_eq(shown.size(), each.size(), "%s: every drawing is seen at full stick" % id)
		assert_lt(int(shown.values().max()), 5 * 6, "%s: no drawing stands longer than a tenth of a second" % id)
		assert_between(ticks / 5.0, 30.0, 44.0, "%s: 3 to 4 steps a second, as the Jarl; the Knight, 109 %% as big at his old speed, a little under" % id)


## The foot under the Knight goes back in steps: two drawings between standing on it and pushing off (tools/art/atlas/knight_run_in.py).
func test_the_knights_run_has_its_in_betweens_and_its_old_pace() -> void:
	var run: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/knight/knight.json")).anims.run
	assert_eq([run.frames, run.at.size(), run.rects.size(), run.blades.size(), run.ground.size()].map(func(n: float) -> int: return int(n)), [24, 24, 24, 24, 24])
	var cycle := 0.0
	for g: float in run.ground:
		cycle += g
	assert_almost_eq(cycle, 187.0, 0.5, "two steps cover the ground they did, 109 % as big")


func test_the_jarl_keeps_his_speed_and_his_feet_cover_what_they_are_drawn_to() -> void:
	assert_eq(int(Sim.fighter_def("huscarl").tuning.walk_speed), 260)
	assert_eq(float(_walk("huscarl").ground), 8.82)
	assert_eq(_walk("monk").has("ground"), false, "the Shaolin's dance goes by the clock")


func test_the_shaolins_dance_keeps_up_with_his_faster_walk() -> void:
	# The owner, 23 Dec 2026: "Monk's walk needs to be a little faster." 300 with a dance of 87 ticks, now a quarter faster both.
	assert_eq(int(Sim.fighter_def("monk").tuning.walk_speed), 375)
	assert_almost_eq(float(_walk("monk").len) * 375.0, 87.0 * 300.0, 375.0, "a round of the dance covers the same ground, to a tick")
