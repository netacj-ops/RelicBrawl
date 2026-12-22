extends GutTest
## The full audit's ANIM-1. MVP §8.6: "Once sim.winner() is not -1 the fight has stopped wherever the winner is: he shows `victory` in any
## state." (Since Poses.GROUNDED_VICTORY: on the ground or on his respawn point; in the air he holds the drawing he had.) The sim stops stepping the fighters on the last KO's frame (§5 step 1), so the view must not go on hiding,
## lifting, blinking or trembling the winner by fields that never change again. Played with inputs only.

const S := Fighter.State
const N := InputFrame.NEUTRAL
const LEFT := (1 << 8) | (128 << 16)     # stick x -127
const RIGHT := (255 << 8) | (128 << 16)  # stick x +127


func _game(lives: int) -> Node2D:
	var game: Node2D = load("res://view/main.tscn").instantiate()
	add_child_autofree(game)
	game.count = 2
	game.lives_arg = lives
	game._restart()
	game.sim.start_left = 0  # no countdown: these fights begin at once (core/sim.gd)
	return game


## One step the way main.gd's _advance() does it, with these inputs in place of the devices.
func _step(game: Node2D, a: int, b: int) -> void:
	game.sim.step(PackedInt32Array([a, b]))
	game._after_step()


## Steps with these inputs until the match is over; true if it ended.
func _until_won(game: Node2D, a: int, b: int) -> bool:
	for k in 400:
		_step(game, a, b)
		if game.sim.winner() != -1:
			return true
	return false


## Player 1 has run off once and stands again with 1 Life; player 2 has 2.
func _one_life_against_two() -> Node2D:
	var game := _game(2)
	var f: Fighter = game.sim.fighters[0]
	for k in 400:
		if f.lives == 1:
			break
		_step(game, LEFT, N)
	for k in Fighter.RESPAWN_WAIT:
		_step(game, N, N)
	_step(game, RIGHT, N)  # any input drops him from the platform
	for k in 300:
		_step(game, N, N)
	assert_eq([f.lives, f.state, f.invincibility, game.sim.fighters[1].lives], [1, S.IDLE, 0, 2], "the setup")
	return game


## The drawing that shows fighter i after _place(), or null.
func _node(game: Node2D, i: int) -> Node2D:
	game._place(i)
	if game.frames[i].visible:
		return game.frames[i]
	return game.dolls[i].doll if game.dolls[i].doll.visible else null


## Both fall off within a second and the winner's own KO came first: he is RESPAWN, state_frame < RESPAWN_GONE, for ever.
func test_a_winner_who_is_respawning_is_shown_at_his_point() -> void:
	var game := _one_life_against_two()
	var w: Fighter = game.sim.fighters[1]
	for k in 20:
		_step(game, N, RIGHT)  # player 2 runs for his edge 20 frames before player 1 runs for his
	assert_true(_until_won(game, LEFT, RIGHT))
	assert_eq([game.sim.winner(), w.state, w.state_frame < Fighter.RESPAWN_GONE], [1, S.RESPAWN, true], "the winner is gone")
	for k in 600:  # 10 s of the win screen
		_step(game, N, N)
	var node := _node(game, 1)
	assert_not_null(node, "the winner shows `victory` in any state, RESPAWN too")
	if node != null:
		assert_eq(node.position.y, w.y / float(Fighter.SUB) * game.VIEW_SCALE, "at his point, not lifted off the top of the screen")


## The winner left the respawn platform a moment before the last KO: the blink of §8.6 freezes with the sim.
func test_a_winner_is_not_left_half_see_through() -> void:
	var game := _one_life_against_two()
	var w: Fighter = game.sim.fighters[1]
	for k in 400:
		if w.lives == 1:
			break
		_step(game, N, RIGHT)  # player 2 loses one of his 2 Lives
	while w.state_frame < Fighter.RESPAWN_WAIT:
		_step(game, N, N)
	var before: PackedInt64Array = game.sim.save_state()
	for wait in 8:  # 8 timings one frame apart: the blink is 4 frames on, 4 off
		game.sim.load_state(before)
		_step(game, N, LEFT)  # player 2 leaves the platform: 120 frames of invincibility
		for k in wait:
			_step(game, N, N)
		assert_true(_until_won(game, LEFT, N))
		assert_eq(game.sim.winner(), 1)
		assert_gt(w.invincibility, 0, "still invincible at the win")
		var node := _node(game, 1)
		assert_not_null(node)
		if node != null:
			assert_eq(node.modulate.a, 1.0, "invincibility %d" % w.invincibility)
		game._reset_view()  # the next timing is a new win


## The winner holds a smash's charge as the loser falls: the victory drawing must not tremble.
func test_a_winner_does_not_tremble() -> void:
	var game := _game(1)
	var w: Fighter = game.sim.fighters[1]
	assert_true(_until_won(game, LEFT, InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_LEFT)))
	assert_eq([game.sim.winner(), w.charging()], [1, true], "player 2 wins holding his charge")
	game._place(1)
	assert_true(game.frames[1].visible, "victory is a drawn animation")
	assert_eq(game.frames[1].position.x, roundf(w.x / float(Fighter.SUB) * game.VIEW_SCALE))
