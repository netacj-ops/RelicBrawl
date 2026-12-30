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
