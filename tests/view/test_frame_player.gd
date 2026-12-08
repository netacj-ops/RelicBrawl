extends GutTest
## Drawn animation frames (view/frame_player.gd, made by tools/art/frames.py).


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
