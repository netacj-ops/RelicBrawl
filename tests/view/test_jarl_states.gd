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


## The owner on his first walk: "to quick not like a real character". A loop is two strides, four steps: over half a second.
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
	assert_between(ticks, 32, 60)
