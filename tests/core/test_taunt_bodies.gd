extends GutTest
## "make sure all the taunts have accurate hitboxes, like the monk's hitbox isn't accurate, it's still down where his stick is
## instead of where he is" (the owner, 24 Dec 2026): in his taunt a fighter is hit where he is drawn, on his strip's timing.

const SUB := Fighter.SUB


func _taunting(who: String, t := 0) -> Sim:
	var sim := Sim.new(2, 1, 99, Tuning.new(), null, PackedStringArray([who, "ronin"]))
	sim.start_left = 0
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = [300, 500][i] * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = Fighter.State.IDLE
		f.facing = 1
	sim.fighters[0].state = Fighter.State.TAUNT
	sim.fighters[0].state_frame = t
	return sim


func test_every_taunt_has_a_body_a_drawing() -> void:
	for who in Sim.fighter_list():
		var b := Boxes.of_taunt(who)
		assert_not_null(b, who)
		if b == null:
			continue
		var e: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/%s/%s.json" % [who, who])).anims.taunt
		var f: Fighter = _taunting(who).fighters[0]
		assert_eq([f._moves.taunt, b.length("taunt")], [int(e.len), int(e.len)], who + ": his button, his boxes and his strip are as long")
		for t in int(e.len):
			if b.cell("taunt", t) != FramePlayer.frame_at(e, t):
				fail_test("%s frame %d is on another drawing" % [who, t])
				break


## From the spring (the drawing on frame 42) until he drops, nothing of him is within 35 px of the ground.
func test_the_shaolin_on_his_staff_is_hit_up_there_and_not_at_the_staff() -> void:
	for t in [42, 60, 80, 100, 125]:
		var f: Fighter = _taunting("monk", t).fighters[0]
		for h in f.hurtboxes():
			assert_eq(h.size(), 7)
			assert_lt(maxi(h[1], h[3]) + h[4], f.y - 35 * SUB, "frame %d" % t)
			assert_gt(mini(h[1], h[3]) - h[4], f.y - 90 * SUB, "frame %d" % t)
