extends "res://tests/view/test_chief_states.gd"
## The Jarl on the screen: the Warchief's checks on his drawings, and his own.


func before_all() -> void:
	who = "huscarl"


## His blond hair is behind his face, on the side he looks away from.
func test_the_turn_ends_and_the_pivot_grab_reaches_the_way_the_game_faces_him() -> void:
	var p: FramePlayer = autofree(FramePlayer.new(who))
	assert_lt(_hair(p, "idle", 0), 0.0, "the stand looks forward")
	assert_gt(_hair(p, "turn", 0), 0.0, "the turn starts on the old side: the sim has turned him already")
	assert_lt(_hair(p, "turn", int(p.anims.turn.frames) - 1), 0.0, "and ends on the new one")
	assert_lt(_hair(p, "grab_pivot", 5), 0.0, "drawn with the facing turned round")


## Where his hair is from his skin, px of the sheet: under 0 behind it.
func _hair(p: FramePlayer, anim: String, k: int) -> float:
	var im := _cell(p, anim, k)
	var hair := Vector2.ZERO  # sum of x, count
	var skin := Vector2.ZERO
	for y in im.get_height() / 5:  # the head
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			if c.a > 0.9 and c.v > 0.45 and c.s > 0.2:
				if c.h > 0.085 and c.h < 0.14:
					hair += Vector2(x, 1)
				elif c.h < 0.07:
					skin += Vector2(x, 1)
	return hair.x / maxf(hair.y, 1.0) - skin.x / maxf(skin.y, 1.0)


## The Truce: while Special is held he leans on his axe, by the frames he has waited; then he goes on where he was.
func test_the_held_truce_shows_him_leaning() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	f.state = S.SPECIAL
	f.move = f._moves.names.find("nspecial")
	var mv: Moves.Move = f._moves.get_move(f.move)
	f.state_frame = mv.hold_at
	f.ground = 0
	assert_eq(game._anim(0, f)[0], "nspecial", "not waiting yet")
	f.charge = 40
	assert_eq(game._anim(0, f).slice(0, 2), ["nspecial_hold", 40.0])
	assert_gte(int(game._len(0, "nspecial_hold")), mv.hold_max, "drawings for all of it")
	f.state_frame += 1
	assert_eq(game._anim(0, f)[0], "nspecial")


## The owner's pick: he steps round the foe's back, so he is drawn behind the others while he rolls forward, and only then.
func test_he_rolls_forward_behind_the_foe() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	f.state = S.ROLL_F
	game._place(0)
	game._place(1)
	assert_lt(game.frames[0].z_index, game.frames[1].z_index)
	assert_gt(game.frames[0].z_index, 0, "in front of the stage")
	f.state = S.IDLE
	game.sim.fighters[1].state = S.ROLL_F
	game._place(0)
	game._place(1)
	assert_lt(game.frames[1].z_index, game.frames[0].z_index, "player 2 too")
	game.sim.fighters[1].state = S.IDLE
	game._place(1)
	assert_gt(game.frames[1].z_index, game.frames[0].z_index, "and in front again")


## The owner on his first walk: "to quick not like a real character". A loop is two strides, four steps: near half a second (1 Jan 2027: "the walk of all characters is to slow").
func test_he_walks_at_a_mans_pace() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	f.state = S.WALK
	f.ground = 0
	f.vx = f._t.walk_speed * f.facing
	var ticks := 0
	game._advance_phase(0)
	var from: float = game._phase[0]
	while game._phase[0] - from < game._cycle_frames(0, "walk") and ticks < 200:
		game._advance_phase(0)
		ticks += 1
	assert_between(ticks, 24, 60)


## A foe his leap drove into the floor: lower by his own depth, cut off at the floor, his tag down with him; then as before.
func test_a_foe_in_the_floor_is_drawn_sunk() -> void:
	var game := _game()
	var g: Fighter = game.sim.fighters[1]
	g.ground = 0
	game._place(1)
	var stands: float = game.frames[1].position.y
	var tag: Vector2 = game.hud.tag_tip(1)
	g.state = S.STUCK
	g.stun = 450
	game._place(1)
	var deep: float = game.CARRY.stuck[game._who(1)].sink * 2.0
	assert_almost_eq(game.frames[1].position.y, stands + deep, 1.0)
	assert_eq((game.frames[1].body.material as ShaderMaterial).get_shader_parameter("sunk"), deep - (game.OWN_HOLE if game._has(1, "stuck") else game.HOLE))
	assert_gt(game.hud.tag_tip(1).y, tag.y)
	game.sim.fighters[0].lives = 0
	game.sim.fighters[0].state = S.OUT
	game._place(1)
	assert_eq((game.frames[1].body.material as ShaderMaterial).get_shader_parameter("sunk"), 0.0, "the winner stands on the floor")
	game.sim.fighters[0].lives = 3
	game.sim.fighters[0].state = S.IDLE
	g.state = S.IDLE
	game._place(1)
	assert_eq((game.frames[1].body.material as ShaderMaterial).get_shader_parameter("sunk"), 0.0)
	assert_eq(game.frames[1].position.y, stands)


## The body slam: every fighter has a place and a drawing for each frame of it; he hangs before the Jarl, falls behind him,
## lies there in the freeze, and stands in his own order again after it.
func test_the_carried_foe_goes_where_the_drawings_hold_him() -> void:
	for foe: String in Sim.fighter_list():
		assert_true(FramePlayer.new(foe).anims.has(load("res://view/main.gd").CARRY.stuck[foe].anim), foe)
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	var g: Fighter = game.sim.fighters[1]
	f.ground = 0
	f.facing = 1
	g.x = f.x + 27 * Fighter.SUB
	g.y = f.y
	f._start_special(f._moves.names.find("lift"))
	f.partner = 2
	g.state = S.HELD
	g.partner = 1
	for at: Array in [[0, "held", true, 1], [8, "tumble", false, 0], [18, "tumble", false, -1], [23, "tumble", true, -1]]:
		f.state_frame = at[0]
		f.facing = -1 if at[0] >= 12 else 1
		game._place(0)
		game._place(1)
		var c: Dictionary = game._carried(1, g)
		assert_eq([c.anim, c.behind], [at[1], at[2]], "frame %d" % at[0])
		assert_eq(game.frames[1].z_index < game.frames[0].z_index, at[2])
		if at[3] != 0:
			assert_eq(signf(game.frames[1].position.x - game.frames[0].position.x), float(at[3]))
	f.state_frame = 25
	f.partner = 0
	g.partner = 0
	g.state = S.TUMBLE
	g.kb_from = 1
	g.grab_immune = 60
	f.hitlag = 5
	g.hitlag = 5
	assert_eq(game._carried(1, g).anim, "knockdown")
	g.hitlag = 0
	assert_true(game._carried(1, g).is_empty())


## The loaded Truce: its own mark on the foe and the shade behind the two, gone after their stop; a tap has today's spark.
func test_the_truce_lands_with_its_own_mark() -> void:
	for charge: int in [0, 27]:
		var fx := Effects.new()
		add_child_autofree(fx)
		fx.names = PackedStringArray(["huscarl", "gladiator"])
		var sim := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray(["huscarl", "gladiator"]))
		var f: Fighter = sim.fighters[0]
		f._start_special(f._moves.names.find("nspecial"))
		f.charge = charge
		sim.fighters[1].hitlag = 10
		sim.fighters[1].ground = -1  # as take_hit leaves him
		var hit := {"type": "hit", "attacker": 0, "target": 1, "move": f.move, "x": 0, "y": 0, "damage": 195, "kb": 100, "angle": 4500, "hitlag": 10, "tumble": true}
		fx.step([hit] as Array[Dictionary], sim.fighters, 5)
		var kinds := fx._fx.map(func(x: Dictionary) -> String: return x.kind)
		assert_eq(kinds.has("truce_hit"), charge == 27, str(kinds))
		assert_eq(kinds.has("truce_dust"), charge == 27, "at the feet of one it launches")
		assert_eq(fx.dark().is_empty(), charge == 0)
		sim.fighters[1].hitlag = 0
		for n in 14:
			fx.step([] as Array[Dictionary], sim.fighters, 6 + n)
		assert_true(fx.dark().is_empty(), "the shade is gone")


## A held smash let go: his cloak half fallen for one frame, between streaming and hanging; a tapped one never streams.
func test_the_cloak_falls_as_a_held_smash_is_let_go() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	f.state = S.ATTACK
	for smash in ["fsmash", "usmash", "dsmash"]:
		f.move = f._moves.names.find(smash)
		var mv: Moves.Move = f._moves.get_move(f.move)
		for held in [0, 1, 60]:
			f.charge = held
			var seen := []
			for k in 3:
				f.state_frame = mv.charge + k
				seen.append(game._anim(0, f)[0])
			assert_eq(seen, [smash + "_charge", smash + "_release", smash] if held > 0 else [smash, smash, smash], "%s held for %d" % [smash, held])
