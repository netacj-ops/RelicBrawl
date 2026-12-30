extends GutTest
## The stage select's PLATFORMS OFF (MatchRules.platforms): every map is its main deck alone, in the sim and on the screen.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const SUB := Fighter.SUB


func _bare(id: String, players := 2) -> Sim:
	var r := MatchRules.new()
	r.platforms = false
	return Sim.new(players, 1, 3, Tuning.new(), Fixture.moves(), PackedStringArray(), id, 0, r)


func test_no_map_has_a_platform_and_everybody_starts_and_comes_back_over_its_floor() -> void:
	for id: String in StageView.IDS:
		var on := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray(), id)
		assert_eq(on.stage.platforms.size(), Array(Stage.THIN.get(id, [])).size(), "%s: on, as it was" % id)
		for n in [2, 3, 4, 8]:
			var sim := _bare(id, n)
			var st: Stage = sim.stage
			assert_eq(st.platforms.size(), 0, id)
			assert_eq([st.floor_left, st.floor_right, st.blast_left, st.blast_right], [on.stage.floor_left, on.stage.floor_right, on.stage.blast_left, on.stage.blast_right], id)
			for i in n:
				assert_eq(sim.fighters[i].y, st.floor_y, "%s: seat %d of %d starts on the floor" % [id, i, n])
				assert_between(st.spawns_px[i].x * SUB, st.floor_left, st.floor_right, id)
				assert_between(st.respawns_px[i].x * SUB, st.floor_left, st.floor_right, id)
			sim.step(PackedInt32Array(range(n).map(func(_i: int) -> int: return InputFrame.NEUTRAL)))
			sim.load_state(sim.save_state())  # the moving one's place goes by the frame: none is there to move


func test_two_cpus_fight_there() -> void:
	for id: String in ["citadel", "quay", "fleet"]:
		var sim := _bare(id)
		var hurt := 0
		for k in 1200:
			sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT, 9), Bot.think(sim, 1, Bot.Mode.FIGHT, 9)]))
			hurt = maxi(hurt, maxi(sim.fighters[0].percent, sim.fighters[1].percent))
		assert_gt(hurt, 0, "%s: they find each other" % id)


## Each picture with a platform in it goes, and the one in its place comes.
func test_the_pictures_go_with_them() -> void:
	for id: String in StageView.IDS:
		var on: Array = StageView.layers(id)
		var off: Array = StageView.layers(id, StageView.TRIAL_LOOKS, false)
		if Stage.THIN.has(id):
			assert_ne(on, off, "%s: its platforms are painted in and still there" % id)
			assert_true(off.any(func(l: Dictionary) -> bool: return String(l.file).begins_with("main")), "%s: it keeps its deck" % id)
			assert_false(off.any(func(l: Dictionary) -> bool: return String(l.file) in ["hung.png", "sling.png"]), id)
		else:
			assert_eq(on, off, id)
		var view: StageView = autofree(StageView.new())
		view.show_stage(id, false)
		assert_eq([view.get_child_count(), view.stage.platforms.size()], [off.filter(func(l: Dictionary) -> bool: return not l.has("bits") and not l.has("loop")).size(), 0], id)  # those only in a fight


func test_the_stage_select_turns_them_off_and_greys_it_on_a_map_without() -> void:
	var sel: StageSelect = add_child_autofree(StageSelect.new("fleet"))
	assert_true(sel.platforms)
	var p := InputEventKey.new()
	p.physical_keycode = KEY_P
	p.pressed = true
	sel._input(p)
	assert_false(sel.platforms, "P")
	assert_false(StageSelect.layout_tag("fleet", sel.platforms).contains("platform"))
	var stick := InputEventJoypadButton.new()
	stick.button_index = JOY_BUTTON_RIGHT_STICK
	stick.pressed = true
	sel._input(stick)
	assert_true(sel.platforms, "the pad's right stick")
	sel.cursor = sel._ids.find("colosseum")
	sel.toggle_platforms()
	assert_true(sel.platforms, "nothing to take off there")
	sel.cursor = sel._ids.find(StageSelect.RANDOM)
	sel.toggle_platforms()
	assert_false(sel.platforms, "Random's map too")
