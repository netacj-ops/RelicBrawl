extends GutTest
## Drawn animation frames (view/frame_player.gd, made by tools/art/frames.py).

var _controls_path := ""


func before_all() -> void:
	_controls_path = Bindings.path
	Bindings.path = "user://test_frame_player_no_controls_%d.json" % OS.get_process_id()  # main.gd loads it: missing, the defaults
	Bindings.players = Bindings.defaults()


func after_all() -> void:
	Bindings.path = _controls_path



func test_frame_at_holds_each_drawn_frame_until_the_next_one_starts() -> void:
	var smash := {"at": [0, 2, 7, 12, 14, 21, 29, 42], "len": 46, "loop": false}
	assert_eq(FramePlayer.frame_at(smash, 0), 0)
	assert_eq(FramePlayer.frame_at(smash, 13), 3, "the swing shows just before the hit")
	assert_eq(FramePlayer.frame_at(smash, 14), 4)
	assert_eq(FramePlayer.frame_at(smash, 20), 4, "the hit pose is held")
	assert_eq(FramePlayer.frame_at(smash, 99), 7, "a one-shot move stays on its last frame")
	var run := {"at": [0, 2, 5, 8, 10, 12, 15, 18], "len": 20, "loop": true}
	assert_eq(FramePlayer.frame_at(run, 21), 0, "a loop wraps")
	assert_eq(FramePlayer.frame_at(run, 19), 7)


func test_gladiator_frames_load_and_the_hit_pose_covers_the_active_frames() -> void:
	var p := FramePlayer.new("gladiator")
	add_child_autofree(p)
	assert_true(p.anims.has("run") and p.anims.has("fsmash"))
	for anim: String in p.anims:
		var e: Dictionary = p.anims[anim]
		assert_true(p.play(anim, 0), anim)
		assert_not_null(p.texture, anim)
		assert_eq(p.texture.get_width(), int(e.frames) * 192, anim + ": one cell per drawn frame")
		assert_eq((e.at as Array).size(), int(e.frames), anim)
		for win: Array in e.get("active", []):
			for f in range(int(win[0]), int(win[1]) + 1):
				assert_eq(e.roles[FramePlayer.frame_at(e, f)], "hit", "%s frame %d" % [anim, f])
	assert_false(p.play("no_such_move", 0))


func test_a_warrior_without_frames_plays_nothing() -> void:
	var p := FramePlayer.new("nobody")
	add_child_autofree(p)
	assert_false(p.play("run", 0))


## MVP §8.6: the bound, lying, the lock and every getup show their own drawings (the owner's "kind aclunky").
func test_lying_and_getting_up_show_their_drawings() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	var f: Fighter = game.sim.fighters[0]
	var S := Fighter.State
	var getup_at: float = 7.0 * game._len(0, "getup") / game.sim.tuning.getup_frames  # the strip stretched to the getup
	var cases := [[S.KNOCKDOWN, 10, "knockdown", 10.0], [S.KNOCKDOWN, 30, "down_wait", 5.0],
		[S.DOWN_DAMAGE, 4, "knockdown", float(game._len(0, "knockdown") - 1)], [S.GETUP, 7, "getup", getup_at],
		[S.GETUP_ROLL_F, 12, "getup_roll_f", 12.0], [S.GETUP_ROLL_B, 3, "getup_roll_b", 3.0]]
	for c: Array in cases:
		f.state = c[0]
		f.state_frame = c[1]
		var a: Array = game._anim(0, f)
		assert_eq([a[0], a[1]], [c[2], c[3]], "state %d, frame %d" % [c[0], c[1]])
	f.state = S.ATTACK
	f.move = Moves.id_of("getup_attack")
	f.state_frame = 18
	assert_eq(game._anim(0, f).slice(0, 2), ["getup_attack", 18.0])


## MVP §8.6: a grab plays the catch (its frame 0 is the snap's halfway point), then the hang from its first drawing.
func test_a_ledge_grab_plays_the_catch_then_the_hang() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	var f: Fighter = game.sim.fighters[0]
	f.state = Fighter.State.LEDGE_HANG
	assert_eq(game._len(0, "ledge_catch"), 12, "fable-refine's 12 drawings")
	for c: Array in [[0, "ledge_catch", 0.0], [11, "ledge_catch", 11.0], [12, "ledge_hang", 0.0], [40, "ledge_hang", 28.0]]:
		f.state_frame = c[0]
		assert_eq(game._anim(0, f).slice(0, 2), [c[1], c[2]], "state_frame %d" % c[0])
	game.use_doll = true  # the doll has no catch: the hang from the grab
	f.state_frame = 5
	assert_eq(game._anim(0, f).slice(0, 2), ["ledge_hang", 5.0])

