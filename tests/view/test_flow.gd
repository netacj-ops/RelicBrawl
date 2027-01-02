extends GutTest
## From one drawing to the next: the feet go on from a dash into a run, a stand of one tick does not flash up, and he comes to
## a ledge over a few frames, not in one.

const S := Fighter.State


func _game(who: String) -> Node2D:
	var game: Node2D = load("res://view/main.tscn").instantiate()
	add_child_autofree(game)
	game.picks = PackedStringArray([who, "medjay"])
	game._restart()
	game.sim.start_left = 0
	game.sim.frame = 500
	return game


func test_a_run_begins_on_the_foot_the_dash_ends_on() -> void:
	var table: Dictionary = load("res://view/main.gd").CYCLE_FROM
	for who: String in table:
		var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/%s/%s.json" % [who, who]))
		for c: String in table[who]:
			for from: int in table[who][c]:
				assert_lt(table[who][c][from], int(man.anims[c].frames), "%s %s has that drawing" % [who, c])
	var game := _game("shinobi")
	var f: Fighter = game.sim.fighters[0]
	f.vx = 0
	f.state = S.DASH
	game._advance_phase(0)
	game._anim(0, f)
	f.state = S.RUN
	game._advance_phase(0)
	assert_eq(game._phase[0], float(table.shinobi.run[S.DASH]))


func test_a_brake_begins_on_the_foot_that_is_ahead_and_a_turned_run_sets_off() -> void:
	for id in ["chief", "medjay", "monk", "shinobi"]:
		var game := _game(id)
		var f: Fighter = game.sim.fighters[0]
		var after: Array = game.frames[0].anims.skid2.after
		var seen := {}
		for k in int(game.frames[0].anims.run.frames):
			f.state = S.RUN
			game._anim(0, f)
			game._advance_phase(0)
			game._phase[0] = float(k)
			f.state = S.SKID
			f.state_frame = 0
			game._advance_phase(0)  # as in a match: before the picture is chosen
			var first: String = game._anim(0, f)[0]
			assert_eq(first, "skid2" if after.has(float(k)) else "skid", "%s, run drawing %d" % [id, k])
			seen[first] = true
			f.state_frame = game._len(0, "skid2")
			assert_eq(game._anim(0, f)[0], "skid", "then his one brake")
		assert_eq(seen.size(), 2, id)
	for id in ["huscarl", "medjay", "shinobi"]:
		var game := _game(id)
		var f: Fighter = game.sim.fighters[0]
		f.state = S.RUN_TURN
		game._anim(0, f)
		f.state = S.RUN
		f.state_frame = 0
		assert_eq(game._anim(0, f)[0], "skid_run", id)
		f.state_frame = game._len(0, "skid_run")
		assert_eq(game._anim(0, f)[0], "run", id)


func test_both_brakes_are_seen_in_a_match() -> void:
	var seen := {}
	for ran in range(20, 48):
		var game := _game("medjay")
		game.set_physics_process(false)
		var f: Fighter = game.sim.fighters[0]
		f.spawn(0, 0)
		f.x = 180 * Fighter.SUB
		game.sim.fighters[1].x = 470 * Fighter.SUB
		f.y = game.sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1
		for k in ran + 12:
			game.sim.step(PackedInt32Array([InputFrame.pack(0, 127 if k < ran else 0, 0), InputFrame.NEUTRAL]))
			game._after_step()
			game._place(0)
			if f.state == S.SKID:
				seen[game.frames[0].shown[0]] = true
				break
	assert_eq(seen.size(), 2, "of %s" % [seen.keys()])


## Let go in a run, or the stick thrown round: everybody's strip is shown to its last drawing as he stands, however quick he is.
func test_a_stop_and_a_turned_run_are_shown_to_their_end() -> void:
	for id in Sim.fighter_list():
		for back: int in [0, -127]:
			var game := _game(id)
			game.set_physics_process(false)
			var f: Fighter = game.sim.fighters[0]
			f.spawn(0, 0)
			f.x = 180 * Fighter.SUB
			game.sim.fighters[1].x = 470 * Fighter.SUB
			f.y = game.sim.stage.floor_y
			f.ground = 0
			f.state = S.IDLE
			f.facing = 1
			var want: int = S.SKID if back == 0 else S.RUN_TURN
			var drawings: Array[int] = []
			var strip := ""
			for k in 70:
				game.sim.step(PackedInt32Array([InputFrame.pack(0, 127 if k < 30 else back, 0), InputFrame.NEUTRAL]))
				var a: Array = game._anim(0, f)
				if f.state == want:
					if a[0] != "skid2":
						strip = a[0]
						drawings.append(FramePlayer.frame_at(game.frames[0].anims[strip], int(a[1])))
				elif not drawings.is_empty():
					break
			assert_gt(drawings.size(), 2, "%s %d: he brakes" % [id, back])
			if drawings.is_empty():
				continue
			assert_eq(drawings[-1], int(game.frames[0].anims[strip].frames) - 1, "%s %s: %s" % [id, strip, drawings])
			var sorted := drawings.duplicate()
			sorted.sort()
			assert_eq(drawings, sorted, "%s %s goes on, never back" % [id, strip])


func test_a_stand_of_one_tick_does_not_flash_up() -> void:
	var game := _game("jaguar")
	var f: Fighter = game.sim.fighters[0]
	f.state = S.SKID
	f.state_frame = 9
	game._place(0)
	var last: Array = game.frames[0].shown
	assert_eq(last[0], "skid")
	f.state = S.IDLE
	f.state_frame = 0
	game._place(0)
	assert_eq(game.frames[0].shown, last)
	f.state_frame = 1
	game._place(0)
	assert_eq(game.frames[0].shown[0], "idle")


func test_a_ledge_drawing_far_from_the_last_comes_in_over_three_frames() -> void:
	var game := _game("jaguar")
	var f: Fighter = game.sim.fighters[0]
	f.state = S.AIR
	var at := Vector2(100, 100)
	assert_eq(game._ledge_ease(0, f, "fall", 0, at), at)
	var gaps: Array[float] = []
	for k in 5:
		game.sim.frame += 1
		var p: Vector2 = game._ledge_ease(0, f, "ledge_catch", k, at + Vector2(80, 0))
		assert_eq(p, game._ledge_ease(0, f, "ledge_catch", k, at + Vector2(80, 0)), "the same tick drawn twice")
		gaps.append(p.distance_to(at + Vector2(80, 0)))
	assert_gt(gaps[0], 30.0)
	assert_true(gaps[0] > gaps[1] and gaps[1] > gaps[2] and gaps[2] > 0.0, str(gaps))
	assert_eq(gaps[3], 0.0)
	assert_eq(gaps[4], 0.0)
