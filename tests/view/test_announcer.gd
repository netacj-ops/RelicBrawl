extends GutTest
## The announcer (view/announcer.gd): one line at a time. His takes are never in git, so silent ones stand in here.


func before_each() -> void:
	for line: String in ["fight", "win_monk", "team_b", "perfect", "decisive"]:
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = 44100
		w.data.resize(88200)  # a second
		Announcer._takes[line] = w
	Announcer.last = ""


func after_each() -> void:
	await wait_process_frames(2)  # his player is put in the tree a frame later
	Announcer.clear()
	if is_instance_valid(Announcer._voice):
		Announcer._voice.free()
	Announcer._takes.clear()


func test_silent_without_his_takes() -> void:
	Announcer._takes.clear()
	assert_false(Announcer.say("fight"), "none is in the repository")


func test_one_line_at_a_time() -> void:
	assert_true(Announcer.say("win_monk"))
	Announcer.say("perfect")
	assert_eq(Announcer.last, "win_monk", "perfect waits")
	Announcer._next()  # the first one is over
	assert_eq(Announcer.last, "perfect")
	Announcer._wait.append(["decisive", Time.get_ticks_msec() - Announcer.STALE_MS - 1])
	Announcer._next()
	assert_eq(Announcer.last, "perfect", "too late: not said any more")


func test_the_winners_lines() -> void:
	Announcer.results("monk", -1, false)
	assert_eq([Announcer.last, Announcer._wait], ["win_monk", []])
	await wait_process_frames(2)
	Announcer._voice.stop()
	Announcer.results("monk", 1, true)
	assert_eq(Announcer.last, "team_b")
	assert_eq(Announcer._wait.size(), 1, "and perfect after it")


func test_his_own_volume_and_off() -> void:
	var real := Music.path
	Music.path = ""
	Music._volumes = {}
	assert_gt(AudioServer.get_bus_index(Announcer.BUS), 0)
	Music.set_volume("Announcer", 0.0)
	assert_false(Announcer.say("fight"), "all the way down is off")
	Music.path = real
	Music._volumes = {}
	Music.apply_volumes()
	assert_true("announcer" in ControlsScreen.PAGES.back())
