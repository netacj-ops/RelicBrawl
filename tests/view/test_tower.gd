extends GutTest
## Conquest's tower (view/tower_screen.gd) before every fight of a run: the climb, the press that hurries it, the fight after it, and back.

const Main = preload("res://view/main.gd")


func before_each() -> void:
	Main.human_seats.clear()
	Main.cpu_mode = Bot.Mode.FIGHT
	Main.splash = true  # off when headless
	InputReader.seats.assign([-1, -1, -1, -1])


func after_each() -> void:
	Main.splash = false
	Transition.reduced = false
	SoloScreen.leave()
	await wait_process_frames(1)


func _press(code: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.physical_keycode = code
	key.pressed = true
	return key


func _tick(tower: TowerScreen, n: int) -> void:
	for _n in n:
		tower._physics_process(1.0 / 60.0)


func _run() -> Node2D:
	var g: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	Ladder.begin("ronin", 3)
	g._solo()
	return g


func test_a_won_fight_climbs_one_floor() -> void:
	var g := _run()
	var tower: TowerScreen = g.versus
	assert_eq([tower._floor, tower._from, tower.cam], [0, -1, TowerScreen.eye(0)], "the run begins at the foot")
	assert_eq(g._top_screen(), "versus")
	tower._input(_press(KEY_ENTER))
	assert_null(g.versus, "the fight")
	Ladder.heard(g.sim, [{"type": "ko", "player": 1}, {"type": "ko", "player": 1}, {"type": "ko", "player": 0}])
	Ladder.on_match_over({"winner": 0, "frames": 600})
	assert_eq([Ladder.kos, Ladder.lost], [2, 1])
	g._next_match()
	tower = g.versus
	assert_eq([tower._floor, tower._from, tower._beaten.warrior, tower._foe.warrior], [1, 0, Ladder.foes[0], Ladder.foes[1]])
	assert_eq([g.stage_id, g._who(1)], [Ladder.stages[1], Ladder.foes[1]], "the next match is made under it")
	assert_eq(tower.cam, TowerScreen.eye(0))
	_tick(tower, tower._come + 40)
	assert_eq([tower.cam, tower._beaten.visible, tower._words.modulate.a, tower._ribbon.on], [TowerScreen.eye(1), false, 1.0, true])
	_tick(tower, TowerScreen.WAIT)
	assert_null(g.versus, "left alone it begins the fight itself")
	assert_eq(Ladder.frames, 600, "its time does not count")


func test_a_press_hurries_the_climb_and_the_next_begins_the_fight() -> void:
	Ladder.begin("ronin", 3)
	var seats: Array[Dictionary] = [{"fighter": "ronin", "colour": Color.RED}, {"fighter": "knight", "colour": Color.BLUE}]
	var tower: TowerScreen = add_child_autofree(TowerScreen.new("colosseum", seats, 7, "huscarl"))
	watch_signals(tower)
	tower._input(_press(KEY_ENTER))
	assert_signal_not_emitted(tower, "done")
	_tick(tower, 40)
	assert_eq(tower.cam, TowerScreen.eye(7), "over the ledge in well under a second")
	tower._input(_press(KEY_F11))
	assert_signal_not_emitted(tower, "done")
	tower._input(_press(KEY_ENTER))
	assert_signal_emitted(tower, "done")


func test_back_leaves_for_the_menu() -> void:
	var g := _run()
	g.versus._input(_press(KEY_ESCAPE))
	assert_null(g.versus)
	assert_not_null(g.menu)
	assert_eq(SoloScreen.kind(), "")


func test_every_floor_is_in_view_and_reduced_motion_does_not_travel() -> void:
	for on in TowerScreen.SILLS.size():
		assert_between(TowerScreen.SILLS[on] - TowerScreen.eye(on), 300.0, 420.0, "floor %d" % on)
	assert_lte(Ladder.roster().size(), TowerScreen.SILLS.size(), "an arch for every foe")
	Transition.reduced = true
	Ladder.begin("ronin", 3)
	var seats: Array[Dictionary] = [{"fighter": "ronin", "colour": Color.RED}, {"fighter": "knight", "colour": Color.BLUE}]
	var tower: TowerScreen = add_child_autofree(TowerScreen.new("colosseum", seats, 3, "huscarl"))
	var seen := {}
	for n in tower._come + 4:
		_tick(tower, 1)
		seen[tower.cam] = true
	assert_eq(seen.size(), 2, "one floor, then the next")
