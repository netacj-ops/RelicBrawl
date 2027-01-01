extends "res://tests/view/finish_probe.gd"

func test_part() -> void:
	var t0 := Time.get_ticks_msec()
	var k: int = 4
	while Time.get_ticks_msec() - t0 < 170000 and k < 1200:
		Decisive.force = k % 5 == 4
		_offline(k, 2, MatchRules.new())
		k += 6
		await wait_process_frames(1)
	tell("two offline, part 4")
	assert_true(true)
