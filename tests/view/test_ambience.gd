extends GutTest
## The maps' own air (view/ambience.gd). Its files are never in git, so silent takes stand in for them here.

var air: Ambience


func before_each() -> void:
	air = Ambience.new()
	add_child_autofree(air)
	air.set_process(false)


func _silence() -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.data.resize(80000)
	return w


func _run(events: Array[Dictionary], quiet: bool, steps: int) -> void:
	for k in steps:
		air.step(events, quiet)
		air._process(0.1)


func test_without_files_every_map_is_silent() -> void:
	for id in StageView.IDS:
		air.show_map(id)
		_run([], false, 10)
		assert_eq(air._level, 0.0, id)
		assert_false(air._bed.playing, id)


func test_it_is_heard_in_the_fight_and_fades_out_when_the_fight_stops() -> void:
	air._bed.stream = _silence()
	_run([], true, 20)
	assert_eq(air._level, 0.0, "not behind the versus screen")
	_run([], false, 30)
	assert_almost_eq(air._bed.volume_db, Ambience.BED_DB, 0.01)
	for k in 15:
		air._process(0.1)  # no step: a menu or a pause
	assert_eq(air._level, 0.0)
	assert_false(air._bed.playing)


func test_it_ducks_under_a_knockout() -> void:
	air._bed.stream = _silence()
	_run([], false, 30)
	_run([{"type": "ko"}], false, 1)
	assert_almost_eq(air._bed.volume_db, Ambience.BED_DB + Ambience.DUCK_DB, 0.01)


func test_a_far_call_comes_now_and_then() -> void:
	air._calls.assign([_silence(), _silence()])
	air._wait = 1.0
	_run([], false, 5)
	assert_eq(air._last, -1, "not yet")
	_run([], false, 7)
	assert_ne(air._last, -1)
	assert_gt(air._wait, 5.0, "then none for a while")
