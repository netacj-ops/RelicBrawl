extends "res://tests/view/test_chief_sounds.gd"
## The Shaolin's sounds and effects: wood that never rings, bare hands with the plain mark.


func _fight(x0 := 200, x1 := 420, names := ["monk", "gladiator"]) -> void:
	super(x0, x1, names)


func _hit_with(move: String, kb: int) -> void:
	_fight(200, 240)
	ear.heard.clear()
	game.effects._fx.clear()
	game.effects.step([{type = "hit", attacker = 0, target = 1, move = _me()._moves.names.find(move), x = _me().x, y = _me().y - 20 * SUB,
		kb = kb, damage = 120, angle = 4000, hitlag = 8, tags = PackedStringArray()}] as Array[Dictionary], game.sim.fighters, game.sim.frame)


func test_the_staff_is_wood_and_the_hand_is_a_hand() -> void:
	for row: Array in [["fsmash", 200, "mat_wood", "mark_wood"], ["ftilt", 60, "mat_wood", "mark_wood"], ["nspecial", 200, "hit_light", "mark_dull"],
			["sspecial", 200, "hit_light", "mark_dull"], ["dspecial", 60, "hit_light", "mark_dull"]]:
		_hit_with(row[0], row[1])
		assert_true(_slots().has(row[2]), "%s: %s" % [row[0], _slots()])
		assert_true(_kinds().any(func(k: String) -> bool: return k.begins_with(row[3])), "%s: %s" % [row[0], _kinds()])
		assert_eq(_slots().has("wood_crack"), row[0] == "fsmash", row[0] + ": only a strong blow of wood cracks")
		assert_false(_slots().any(func(s: String) -> bool: return s in ["mat_steel", "metal_tick", "metal_ring"]), row[0] + ": no steel")
		assert_false(_kinds().any(func(k: String) -> bool: return k.begins_with("spray_")), row[0] + ": no sparks")


func test_his_staff_against_a_blade_and_his_grab_are_not_mail() -> void:
	_fight()
	var at := {x = _me().x, y = _me().y - 20 * SUB}
	for row: Array in [["clank", "wood_crack"], ["grab", "jump"]]:
		ear.heard.clear()
		game.effects.step([{type = row[0], attacker = 0, target = 1, x = at.x, y = at.y, hitlag = 6}] as Array[Dictionary], game.sim.fighters, game.sim.frame)
		assert_eq(_slots(), [row[1]], row[0])


## His second idle: he twirls his staff, in a fight once every two loops of his idle; one quiet swish each time.
func test_he_twirls_his_staff_with_one_swish() -> void:
	_fight()
	var f: Fighter = _me()
	f.state = Fighter.State.IDLE
	game._entrance = false
	var length: int = game._len(0, "idle2")
	assert_between(Poses.SWISH.monk, 1, length - 1)
	var heard := 0
	for t in length + 2:
		f.state_frame = game._len(0, "idle") * 2 - length - 1 + t
		var before: int = game.effects.plays
		game._place(0)
		game._place(0)
		heard += game.effects.plays - before
		assert_eq(game.frames[0].shown[0], "idle2" if t >= 1 and t <= length else "idle", str(t))
	assert_eq(heard, 1)


# his emote: a handstand on his staff, his taunt

func _taunt(x0 := 200, x1 := 420) -> void:
	_fight(x0, x1)
	_step(InputFrame.pack(InputFrame.TAUNT, 0, 0))
	assert_eq(_me().state, Fighter.State.TAUNT)


func _drawn() -> String:
	var p: FramePlayer = game.frames[0]
	return p.anims.taunt.cuts[p.frame_at(p.anims.taunt, _me().state_frame)] if _me().state == Fighter.State.TAUNT else ""


func test_it_lasts_as_long_as_its_drawings_and_lands_when_he_does() -> void:
	_taunt()
	var e: Dictionary = game.frames[0].anims.taunt
	assert_eq(int(e.len), _me()._moves.taunt, "content/moves/staff.json")
	var land := int(e.at[e.cuts.find("emote_land")])
	assert_eq([Effects.KICKS["monk/taunt"][-1][0], Effects.CUES["monk/taunt"][-1][0], Effects.CUES["monk/taunt"][-2][0]], [land, land, land], "dust and sound on the landing")
	ear.heard.clear()
	for t in int(e.len):
		_step()
	assert_ne(_me().state, Fighter.State.TAUNT)
	assert_true(_slots().has("land") and _slots().has("mat_wood"), str(_slots()))


func test_a_hit_ends_it_and_nothing_is_left_standing() -> void:
	for at: int in [10, 60, 95, 132]:
		_taunt(200, 420)
		for t in at:
			_step()
		var g: Fighter = game.sim.fighters[1]
		g.x = _me().x + 24 * SUB
		g.facing = -1
		if at == 60 or at == 95:  # he is up on his staff: a blow from the ground goes under him (the owner, 24 Dec 2026), one in the air strikes him
			g.y = _me().y - 45 * SUB
			g.ground = -1
			g.state = Fighter.State.AIR
		game.sim.step(PackedInt32Array([N, InputFrame.pack(InputFrame.ATTACK, 0, 0)]))
		game._after_step()
		for t in 12:
			_step()
		assert_gt(_me().percent, 0, "hit on tick %d" % at)
		assert_ne(_me().state, Fighter.State.TAUNT)
		game._place(0)
		assert_ne(game.frames[0].body.texture.resource_path.get_file(), "emote.png", "tick %d: he fell, and his staff with him" % at)


func test_the_view_and_his_name_go_up_with_him_both_ways_round() -> void:
	for facing: int in [1, -1]:
		_fight()
		_me().facing = facing
		_step(InputFrame.pack(InputFrame.TAUNT, 0, 0))
		var p: FramePlayer = game.frames[0]
		var low := 999.0
		while _me().state == Fighter.State.TAUNT:
			game._look()
			game._place(0)
			var top: float = (game.hud.world * Vector2(0, _me().y / float(SUB) + p.body.offset.y * p.body.scale.y / 2.0)).y
			low = minf(low, top)
			assert_gt(top, 0.0, "%s is cut off" % _drawn())
			assert_lte(game.hud.tag_tip(0).y, maxf(top, 22.0) + 1.0, "%s: his name lies on him" % _drawn())
			assert_eq(signf(p.scale.x), float(facing))
			_step()
		gut.p("facing %d: his feet come within %d view px of the top" % [facing, low])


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


func test_the_wind_ball_is_heard() -> void:
	pass_test("his")
