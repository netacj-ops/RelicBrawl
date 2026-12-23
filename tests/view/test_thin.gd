extends GutTest
## view/thin.gd: a page that draws slowly thins its own weather in two steps and brings it back slowly.


func before_each() -> void:
	Thin.reset()
	Thin.auto = true


func after_all() -> void:
	Thin.reset()


func _feed(fps: float, seconds: float) -> void:
	for i in int(seconds * fps):
		Thin.feed(1.0 / fps)


func test_a_slow_page_thins_in_two_steps_and_comes_back_slowly() -> void:
	_feed(60.0, 5.0)
	assert_eq(Thin.level, 0, "60 frames a second: everything is drawn")
	_feed(45.0, 1.0)
	assert_eq(Thin.level, 0, "a slow second is not enough")
	_feed(45.0, 5.0)
	assert_eq(Thin.level, 1, "under 50 for over 2 s: step 1")
	_feed(45.0, 10.0)
	assert_eq(Thin.level, 1, "45 is not under step 2's line")
	_feed(30.0, 6.0)
	assert_eq(Thin.level, 2, "under 40: step 2")
	_feed(60.0, 6.0)
	assert_eq(Thin.level, 2, "fine again, but not yet for 10 s")
	_feed(60.0, 9.0)
	assert_eq(Thin.level, 1, "one step back")
	_feed(60.0, 12.0)
	assert_eq(Thin.level, 0, "and after 10 s more, the other")


func test_a_hitch_is_not_slow_drawing_and_a_page_that_falls_again_waits_longer() -> void:
	_feed(60.0, 3.0)
	for i in 20:
		Thin.feed(0.5)  # a hidden tab, a texture read
	assert_eq(Thin.level, 0)
	_feed(45.0, 6.0)
	assert_eq(Thin.level, 1)
	_feed(60.0, 16.0)
	assert_eq(Thin.level, 0, "down and back once")
	_feed(45.0, 6.0)
	assert_eq(Thin.level, 1, "it fell again at once")
	_feed(60.0, 16.0)
	assert_eq(Thin.level, 1, "so this time it waits 20 s, not 10")
	_feed(60.0, 12.0)
	assert_eq(Thin.level, 0)


func test_switched_off_it_stays_as_set() -> void:
	Thin.auto = false
	Thin.level = 2
	_feed(60.0, 30.0)
	assert_eq(Thin.level, 2)


func test_what_a_stage_layer_gives_up_at_which_step() -> void:
	var tex := ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))
	var plate := StageView.Layer.new(tex, {"at": [0, 0], "scroll": 1.0}, true)
	var still := StageView.Layer.new(tex, {"at": [0, 0]}, false)
	var platform := StageView.Layer.new(tex, {"at": [0, 0], "follow": 0, "scroll": 1.0}, false)
	var gusts := StageView.Layer.new(tex, {"at": [0, 0], "wind": {"alpha": 0.5}}, false)
	var rain := StageView.Layer.new(tex, {"at": [0, 0], "scroll": 2.0}, false)
	var kept := StageView.Layer.new(tex, {"at": [0, 0], "scroll": 2.0, "thin": 0}, false)
	for never: StageView.Layer in [plate, still, platform, kept]:
		assert_false(never.thinned(2), "the plate, a still picture, a platform's and one the map keeps are never thinned")
	assert_false(gusts.thinned(0))
	assert_true(gusts.thinned(1), "what only a gust shows goes first")
	assert_false(rain.thinned(1))
	assert_true(rain.thinned(2), "moving weather goes at step 2")
	for l: StageView.Layer in [plate, still, platform, gusts, rain, kept]:
		l.free()
