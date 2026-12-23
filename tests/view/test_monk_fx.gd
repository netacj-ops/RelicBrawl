extends "res://tests/view/test_chief_sounds.gd"
## The Shaolin's sounds and effects: wood that never rings, bare hands with the plain mark, the breath and the palm's wind.


func _fight(x0 := 200, x1 := 420, names := ["monk", "gladiator"]) -> void:
	super(x0, x1, names)


func _hit_with(move: String, kb: int) -> void:
	_fight(200, 240)
	ear.heard.clear()
	game.effects._fx.clear()
	game.effects.step([{type = "hit", attacker = 0, target = 1, move = _me()._moves.names.find(move), x = _me().x, y = _me().y - 20 * SUB,
		kb = kb, damage = 120, angle = 4000, hitlag = 8, tags = PackedStringArray()}] as Array[Dictionary], game.sim.fighters, game.sim.frame)


func test_the_staff_is_wood_the_hand_is_a_hand_and_the_axe_is_an_axe() -> void:
	for row: Array in [["fsmash", 200, "mat_wood", "mark_wood"], ["ftilt", 60, "mat_wood", "mark_wood"], ["palm", 200, "hit_light", "mark_dull"],
			["sspecial", 200, "hit_light", "mark_dull"], ["gift", 60, "mat_steel", "mark_flint"]]:
		_hit_with(row[0], row[1])
		assert_true(_slots().has(row[2]), "%s: %s" % [row[0], _slots()])
		assert_true(_kinds().any(func(k: String) -> bool: return k.begins_with(row[3])), "%s: %s" % [row[0], _kinds()])
		assert_eq(_slots().has("wood_crack"), row[0] == "fsmash", row[0] + ": only a strong blow of wood cracks")
		if row[0] != "gift":
			assert_false(_slots().any(func(s: String) -> bool: return s in ["mat_steel", "metal_tick", "metal_ring"]), row[0] + ": no steel")
			assert_false(_kinds().any(func(k: String) -> bool: return k.begins_with("spray_")), row[0] + ": no sparks")


func test_his_staff_against_a_blade_and_his_grab_are_not_mail() -> void:
	_fight()
	var at := {x = _me().x, y = _me().y - 20 * SUB}
	for row: Array in [["clank", "wood_crack"], ["grab", "jump"]]:
		ear.heard.clear()
		game.effects.step([{type = row[0], attacker = 0, target = 1, x = at.x, y = at.y, hitlag = 6}] as Array[Dictionary], game.sim.fighters, game.sim.frame)
		assert_eq(_slots(), [row[1]], row[0])


func test_three_breaths_show_and_the_full_palm_sends_its_wind_once() -> void:
	_fight()
	_start(_me()._moves.names.find("nspecial"))
	var breaths := 0
	var winds := 0
	for k in 110:
		var before: Array = game.effects._fx.duplicate()
		_step(InputFrame.pack(InputFrame.SPECIAL, 0, 0) if k < 90 else N)
		for fx: Dictionary in game.effects._fx:
			if not before.any(func(b: Dictionary) -> bool: return is_same(b, fx)):
				breaths += int(fx.kind == "trail_0")
				winds += int(fx.kind == "trail_2")
	assert_eq(breaths, 3)
	assert_eq(winds, 1)
	assert_eq(_slots().count("whiff_heavy"), 1, "the wind is heard once")


# the Warchief's own checks are not run again here
func test_every_blow_is_heard_the_frame_before_it_can_hit() -> void:
	pass_test("his")


func test_a_held_smash_swings_once_it_is_let_go_and_gleams_while_it_is_held() -> void:
	pass_test("his")


func test_a_rollback_neither_doubles_nor_drops_a_swing() -> void:
	pass_test("his")


func test_coup_counter_axe_back_and_axe_gone_are_heard() -> void:
	pass_test("his")


func test_a_touch_is_quiet() -> void:
	pass_test("his")
