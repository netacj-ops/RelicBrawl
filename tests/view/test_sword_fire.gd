extends GutTest
## The fire of the Knight's burning sword: more of it with each step, on the floor where the blade comes down, no flame of it
## left when the attack is over or he is struck, and nothing of it in the fight itself.

const N := InputFrame.NEUTRAL
var SP := InputFrame.pack(InputFrame.SPECIAL, 0, 0)
const SUB := Fighter.SUB


func _game() -> Node2D:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.count = 2
	game.picks[0] = "knight"
	game.picks[1] = "monk"
	game._restart()
	game.set_physics_process(false)
	game.set_process(false)
	_stand(game.sim)
	return game


func _stand(sim: Sim) -> void:
	sim.start_left = 0
	var middle: int = (sim.stage.floor_left + sim.stage.floor_right) / 2
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = middle + i * 45 * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = Fighter.State.IDLE
		f.facing = 1 - 2 * i


func _go(game: Node2D, input: int, ticks: int) -> void:
	for t in ticks:
		game.sim.step(PackedInt32Array([input, N]))
		for i in 2:
			game._place(i)
		SwordFire.light(game.frames, game.sim)


func test_every_picture_lies_in_the_sheet() -> void:
	SwordFire.warm()
	var size: Vector2 = SwordFire._tex.get_size()
	for part: String in ["catch", "small", "full", "hot", "trail", "burst", "strike_1", "strike_2", "strike_3", "smoke_1", "smoke_2", "smoke_3",
			"lick_1", "lick_2", "lick_3", "puff_1", "puff_2"]:
		assert_true(SwordFire._parts.has(part), part)
		for r: Array in SwordFire._parts[part].rects:
			assert_true(Rect2(Vector2.ZERO, size).encloses(Rect2(r[0], r[1], r[2], r[3])), part)
	assert_eq(SwordFire._parts.trail.rects.size(), SwordFire.TRAIL.size() - 1)
	assert_eq(SwordFire._parts.burst.rects.size(), SwordFire.BURST.size() - 1)


func test_each_step_burns_more_and_leaves_nothing_burning() -> void:
	var bright := 0.0
	for held: int in [10, 34, 75, 120]:
		var game := _game()
		var step: int = [10, 34, 75, 120].find(held)
		_go(game, SP, held)
		var fire: SwordFire = game.frames[0].fire
		if step == 0:
			assert_null(fire, "cold steel has none")
			continue
		assert_eq(fire._step, step)
		assert_gt(fire._power, bright)
		assert_true(game.frames[0]._lit and game.frames[1]._lit, "its light on both")
		bright = fire._power
		await wait_process_frames(2)  # it is drawn
		_go(game, N, 40)
		assert_eq(fire._marks.size(), 1, "one burst on the floor, held %d" % held)
		_go(game, N, 100)
		assert_eq([fire._step, fire._trail, fire._power, fire._marks.size()], [0, -1, 0.0, 0], "held %d" % held)
		assert_false(game.frames[0]._lit or game.frames[1]._lit)


func test_the_pictures_of_the_slashes_lie_in_their_sheet() -> void:
	SwordFire.warm()
	var all: Rect2 = Rect2(Vector2.ZERO, SwordFire._tongue_tex.get_size())
	var t: Dictionary = SwordFire._tongues
	assert_eq(t.rects.size(), t.long.size() * int(t.shapes * t.ways * t.layers))
	assert_true(t.rects.all(func(r: Array) -> bool: return all.encloses(Rect2(r[0], r[1], r[2], r[3]))))
	for way: float in [-7.0, -PI, 0.0, 3.0, 9.0]:
		assert_between(SwordFire._tongue(99.0, 8, way), 0, t.rects.size() - 4)
	assert_eq(SwordFire._tongue(0.0, 0, 0.0), 0)


## His glowing blade: one for every drawing of the chain, on the floor and in the air.
func test_every_drawing_has_its_hot_blade() -> void:
	SwordFire.warm()
	var all := Rect2(Vector2.ZERO, SwordFire._heat_tex.get_size())
	var anims: Dictionary = FramePlayer._read("knight", FramePlayer.PATH % ["knight", "knight.json"]).man.anims
	for anim: String in SwordFire.CUTS:
		for r: Array in anims[anim].rects:
			var c: Array = SwordFire._heats.get("%d,%d,%d" % [r[0], r[1], r[2]], [])
			assert_true(not c.is_empty() and all.encloses(Rect2(c[0], c[1], c[2], c[3])), anim)


## Every slash: its swing while the blade strikes, light on both, and nothing burning once he stands again.
func test_the_slashes_burn_and_go_out() -> void:
	for move: String in SwordFire.CUTS:
		var game := _game()
		var f: Fighter = game.sim.fighters[0]
		var id: int = f._moves.names.find(move)
		assert_gte(id, 0, move)
		if move == "sspecial_air":
			f.ground = -1
			f.y -= 120 * SUB
		f._start_special(id)
		var struck: int = SwordFire._struck(SwordFire.CUTS[move])
		var back := 0
		var glow := 0.0
		var flames := 0
		var sparks := 0
		var lit := false
		var line := 0
		var line_ticks := 0
		var hot := false
		var seeded := false
		for t in 80:  # his foe's freeze with it
			_go(game, N, 1)
			var fire: SwordFire = _fire(game)
			if fire != null:
				if not seeded:  # else the number of flames changes from run to run
					seeded = true
					fire._dice.seed = 1
				flames = maxi(flames, fire._flames.size())
				sparks = maxi(sparks, fire._motes.size())
				lit = lit or game.frames[0]._lit
				line = maxi(line, fire._tips.size())
				if f.state == Fighter.State.SPECIAL and f.state_frame < struck:
					back = maxi(back, fire._drawn_back.size())
					assert_eq(fire._tips.size(), 0, move + ": nothing on his front side before he swings")
					if fire._cut > 1:
						assert_gte(fire._grow, glow, move + ": it heats steadily")
					glow = fire._grow
				else:
					assert_eq(fire._drawn_back.size(), 0, move + ": the trail of the wind-up is gone with the swing")
				line_ticks += int(not fire._tips.is_empty() and f.hitlag == 0)
				hot = hot or fire._heat.visible and fire._hot == 1.0
			assert_true(f.state != Fighter.State.SPECIAL or fire != null and not fire._steel.is_empty() and fire._burns > 0.0, move + ": it burns on every frame")
		assert_between(flames, 15, 120, move)
		assert_gt(sparks, 4, move)
		assert_true(lit and hot, move)
		assert_gt(line, 40, move + ": the line of its point")
		assert_gt(back, 5, move + ": the way back")
		assert_between(line_ticks, 12, 28 if move == "sspecial_air" else 15, move + ": and it goes")
		await wait_process_frames(2)  # it is drawn
		_go(game, N, 110)
		var fire: SwordFire = _fire(game)
		assert_eq([fire._flames.size(), fire._held.size(), fire._cut, fire._steel.size(), fire._motes.size(), fire._tips.size(), fire._heat.visible], [0, 0, 0, 0, 0, 0, false], move)
		assert_false(game.frames[0]._lit, move)


## He wins in a slash: the sim leaves him in it, the pictures go on to his victory.
func test_a_win_in_a_slash_puts_it_out() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	f._start_special(f._moves.names.find("slash_4"))
	_go(game, N, 14)
	assert_true(game.frames[0]._lit)
	game.sim.fighters[1].lives = 0
	assert_eq(game.sim.winner(), 0)
	for k in 60:
		SwordFire.follow(game.frames[0], 0, game.sim, "victory", 0, false, true)
		SwordFire.light(game.frames, game.sim)
	assert_false(_fire(game).visible)
	assert_false(game.frames[0]._lit)


func _fire(game: Node2D) -> SwordFire:
	return game.frames[0].fire


## Others hold their neutral special too: that is no burning sword. A new fight starts with no light left of the old one.
func test_only_the_knights_sword_lights_anybody() -> void:
	var game := _game()
	_go(game, SP, 80)
	assert_true(game.frames[0]._lit)
	game.picks[0] = "medjay"
	game._restart()
	assert_true(SwordFire._shown.is_empty(), "forgotten with the old fight")
	_stand(game.sim)
	_go(game, SP, 110)
	var f: Fighter = game.sim.fighters[0]
	assert_true(SwordFire._doing(f) and f.charge >= 90, "he holds it")
	for i in 2:
		assert_eq(float(SwordFire._shown[i][0]), 0.0)
		assert_false(game.frames[i]._lit)


func test_a_hit_puts_it_out() -> void:
	var game := _game()
	_go(game, SP, 80)
	var f: Fighter = game.sim.fighters[0]
	f.state = Fighter.State.HITSTUN
	f.stun = 20
	_go(game, N, 1)
	assert_eq([game.frames[0].fire._step, game.frames[0].fire._trail], [0, -1])


func test_the_fight_is_the_same_without_it() -> void:
	var game := _game()
	var bare := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray(["knight", "monk"]))
	var seen := []
	for sim: Sim in [game.sim, bare]:
		_stand(sim)
		var at: int = sim.fighters[0].x
		for t in 160:
			sim.step(PackedInt32Array([SP if t < 100 else N, N]))
			if sim == game.sim:
				game._place(0)
				SwordFire.light(game.frames, sim)
		seen.append([sim.fighters[0].x - at, sim.fighters[1].x - at, sim.fighters[1].percent, sim.fighters[1].state])
	assert_eq(seen[0], seen[1])
