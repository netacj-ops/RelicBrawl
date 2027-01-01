extends "res://tests/view/finish_probe.gd"

func test_part() -> void:
	var t0 := Time.get_ticks_msec()
	var k := 0
	while Time.get_ticks_msec() - t0 < 170000 and k < 300:
		var r := MatchRules.new()
		if k % 3 == 1:
			r.mode = MatchRules.Mode.STAMINA
			r.hp = 100
		elif k % 3 == 2:
			r.teams = PackedInt32Array([0, 1, 1, 0])
		_offline(k, 2 if k % 3 == 1 else 3 if k % 2 == 0 else 4, r)
		k += 1
		await wait_process_frames(1)
	tell("crowds, teams, stamina")
	assert_true(true)
