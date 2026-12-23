extends GutTest
## The Shaolin's whirl as it is seen and as a CPU meets it: its light before and behind him, the training switch, the moves list.

const S := Fighter.State


func _game() -> Node2D:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.count = 2
	game.picks[0] = "monk"
	game.picks[1] = "monk"
	game._restart()
	game.sim.start_left = 0
	return game


func _whirling(game: Node, charge: int, at: int) -> Fighter:
	var f: Fighter = game.sim.fighters[0]
	f.state = S.SPECIAL
	f.ground = 0
	f.move = f._moves.names.find("nspecial")
	f.charge = charge
	f.state_frame = at
	return f


## The light turns round and round for as long as the whirl can last, on both sides of him, and is gone after it.
func test_the_light_goes_round_him_to_the_end() -> void:
	var p: FramePlayer = autofree(FramePlayer.new("monk"))
	assert_not_null(p.back)
	assert_lt(p.back.get_index(), p.body.get_index(), "behind him")
	for at in range(0, 164):
		p.play("nspecial", at)
		assert_eq([p.slash.visible, p.back.visible], [at >= 10 and at <= 117, at >= 10 and at <= 117], str(at))
	p.play("nspecial", 12)
	var cell: Rect2 = p.slash.region_rect
	p.play("nspecial", 12 + 14 * 5)
	assert_eq(p.slash.region_rect, cell, "one turn is 14 ticks")
	for held in range(0, 211):
		p.play("nspecial_hold", held)
		assert_true(p.slash.visible and p.back.visible, "held %d" % held)
		var tex: Vector2 = p.slash.texture.get_size()
		assert_true(p.slash.region_rect.end.x <= tex.x and p.slash.region_rect.end.y <= tex.y, "held %d" % held)
	p.play("idle", 3)
	assert_false(p.back.visible)


func test_the_whirl_and_its_light() -> void:
	var game := _game()
	var f := _whirling(game, 90, 11)
	assert_eq(game._anim(0, f).slice(0, 2), ["nspecial", 11.0])
	assert_almost_eq(game.whirl_light(f), 0.4, 0.01)
	f.state_frame = 50
	assert_eq(game.whirl_light(f), 1.0)
	f.charge = 0
	f.state_frame = 40
	assert_eq(game._anim(0, f).slice(0, 2), ["nspecial", 30.0], "a short one turns slower")
	f.state_frame = 112
	assert_eq(game._anim(0, f).slice(0, 2), ["nspecial", 112.0])
	assert_eq(game.whirl_light(f), 1.0, "still there with the last blow")
	f.state_frame = 117
	assert_almost_eq(game.whirl_light(f), 0.2, 0.01)


func test_the_training_switch_keeps_his_charges_full() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	Training.start()
	f.charges = 1
	Training.hold_damage(game.sim)
	assert_eq(f.charges, 1, "off at first")
	Training.charges_on = true
	Training.hold_damage(game.sim)
	assert_eq(f.charges, Fighter.CHARGES)
	Training.leave()
	assert_false(Training.charges_on)


func test_the_moves_list_says_what_a_full_one_does() -> void:
	var m := Moves.from_file(Sim.MOVES_DIR + "staff.json")
	var said: String = MovesList.facts(m, m.get_move(m.names.find("nspecial")))
	assert_string_contains(said, "16.5%")
	assert_string_contains(said, "5 in each life")


## Beside one who only gathers a CPU does not wear its shield down.
func test_a_cpu_does_not_stand_in_its_shield_before_it() -> void:
	var game := _game()
	var sim: Sim = game.sim
	sim.start_left = 0
	var f := _whirling(game, 1, 9)
	var g: Fighter = sim.fighters[1]
	for h: Fighter in [f, g]:
		h.spawn(0, 0)
		h.y = sim.stage.floor_y
		h.ground = 0
	_whirling(game, 1, 9)
	f.x = 200 * Fighter.SUB
	g.x = 235 * Fighter.SUB
	g.state = S.SHIELD
	g.state_frame = 20
	var held := 0
	for k in 100:
		held += int(InputFrame.held(Bot.think(sim, 1, Bot.Mode.FIGHT, 9), InputFrame.SHIELD))
		sim.frame += 1
	assert_lt(held, 60)
