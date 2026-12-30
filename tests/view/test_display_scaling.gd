extends GutTest
## Decision 169 (FINAL_PLAN section 5): the desktop build fills any window by fractions of a pixel, as the web build
## already did (WEB-7); a window that is a whole multiple of 960 x 540 still gets that whole number. Both draw with
## the Compatibility renderer, so the desktop looks like the browser (the plan's RE row).


func test_the_desktop_fills_the_window_by_fractions() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/stretch/scale_mode"), "fractional", "the desktop build")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/scale_mode.web", "fractional"), "fractional", "the web build")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/mode"), "canvas_items", "laid out at 960 x 540 and drawn at the window's own size: the Warchief's sheets hold more detail than one px a px")


func test_the_desktop_draws_with_the_web_renderer() -> void:
	assert_eq(ProjectSettings.get_setting("rendering/renderer/rendering_method"), "gl_compatibility", "the desktop build")
	assert_eq(ProjectSettings.get_setting("rendering/renderer/rendering_method.web", "gl_compatibility"), "gl_compatibility", "the web build")


func test_the_picture_has_the_windows_pixels_up_to_1080_lines() -> void:
	for row: Array in [[Vector2(960, 540), 1.0, 0], [Vector2(1280, 720), 4.0 / 3.0, 1], [Vector2(1366, 768), 768 / 540.0, 1],
			[Vector2(1920, 1080), 2.0, 1], [Vector2(1920, 1200), 2.0, 1], [Vector2(2560, 1440), 4.0 / 3.0, 2],
			[Vector2(3840, 2160), 2.0, 2], [Vector2(500, 1000), 1.0, 0]]:
		var how := DrawSize.fit(row[0], false)
		assert_almost_eq(float(how[0]), float(row[1]), 0.002, "drawn at, %s" % row[0])
		assert_eq(how[1], row[2], "then enlarged by, %s" % row[0])
		assert_eq(DrawSize.fit(row[0], true), [1.0, 0], "stepped down, %s" % row[0])


## A slow PC steps down after 3 slow seconds in a row, and goes back up at the next fight after 10 at full pace, the next time after 30.
func test_a_slow_pc_steps_down_and_back_up_when_the_pace_is_good() -> void:
	var d: DrawSize = autofree(DrawSize.new())
	_play(d, 60, 20)
	_play(d, 30, 2)
	_play(d, 60, 2)
	_play(d, 30, 2)
	assert_false(DrawSize.low, "short hitches are borne")
	_play(d, 60, 1)
	for good: int in [10, 30, 90]:
		_play(d, 40, 3)
		assert_true(DrawSize.low, "stepped down")
		_play(d, 60, 3)  # on trial: it helps
		_play(d, 60, good - 1)
		_play(d, 40, 1)
		_play(d, 60, good - 1)
		assert_true(DrawSize.low, "not yet %d good seconds in a row" % good)
		_play(d, 60, 1)
		assert_true(DrawSize.low, "%d good seconds: the way up is due, not taken in the middle of the fight" % good)
		_play(d, 60, 40)
		assert_true(DrawSize.low, "however long it lasts")
		d.new_fight()
		assert_false(DrawSize.low, "back up as the next fight starts")
		_play(d, 60, 4)


## The release's browser check: a fight's slow first seconds took the lighting away for good.
func test_a_fights_first_seconds_do_not_count() -> void:
	var d: DrawSize = autofree(DrawSize.new())
	_play(d, 25, 2)
	d.new_fight()
	_play(d, 25, 3)
	_play(d, 60, 20)
	assert_false(DrawSize.low, "it was loading")
	d.new_fight()
	_play(d, 25, 3)
	_play(d, 25, 3)
	assert_true(DrawSize.low, "slow after that too: a slow PC")


## The versus screen, the loading screen and the tempest over a fight's start say nothing of it, and use up none of its first seconds.
func test_what_covers_a_fights_start_does_not_count() -> void:
	var d: DrawSize = autofree(DrawSize.new())
	d.new_fight()
	d.covered = true
	_play(d, 25, 12)
	assert_false(DrawSize.low, "slow under the versus screen")
	d.covered = false
	_play(d, 25, 3)
	_play(d, 25, 2)
	assert_false(DrawSize.low, "its first 3 seconds came after it")
	_play(d, 25, 1)
	assert_true(DrawSize.low, "slow in the fight itself")


## A 50 Hz screen shows 50 pictures a second at best: that is not a slow PC.
func test_a_slow_screen_is_not_a_slow_pc() -> void:
	var d: DrawSize = autofree(DrawSize.new())
	d.screen = 50.0
	_play(d, 50, 4)
	assert_false(DrawSize.low)
	_play(d, 40, 3)
	assert_true(DrawSize.low, "slower than its screen")


## A browser does not tell its screen's rate: held at 50, the smaller picture is tried once, and its own pace is full pace from then on.
func test_a_page_held_at_50_is_tried_once_and_comes_back_up_after_a_slow_spell() -> void:
	var d: DrawSize = autofree(DrawSize.new())
	d.screen = 60.0
	_play(d, 50, 6)
	assert_eq([DrawSize.low, DrawSize._up], [true, true], "tried, no faster: sharp again with the next fight")
	d.new_fight()
	assert_false(DrawSize.low, "taken back")
	_play(d, 50, 23)
	assert_false(DrawSize.low, "not tried again at its own pace")
	_play(d, 25, 3)
	assert_true(DrawSize.low, "the slow spell")
	_play(d, 50, 3)  # on trial: it helps
	_play(d, 50, 30)
	d.new_fight()
	assert_false(DrawSize.low, "back up with the next fight")


## The browser with four fighters is slow for the processor's sake: 540 lines would not help. The detail comes back with the next fight and stays.
func test_a_step_down_that_does_not_help_is_taken_back_and_not_repeated() -> void:
	var d: DrawSize = autofree(DrawSize.new())
	_play(d, 30, 3)
	assert_true(DrawSize.low, "on trial")
	_play(d, 30, 23)
	assert_true(DrawSize.low, "no faster, but not sharp, soft, sharp in one fight: it waits")
	for fight in 2:
		d.new_fight()
		assert_false(DrawSize.low, "back up with the next fight")
		_play(d, 30, 23)
		assert_false(DrawSize.low, "the size was not to blame: not tried again at that pace, fight after fight")
	_play(d, 20, 3)
	assert_true(DrawSize.low, "much slower than that: a new trial")
	_play(d, 60, 5)
	assert_true(DrawSize.low, "it helps: kept")


## Sharp, soft, sharp in one fight read as a fault: whatever the pace does, the size changes once a fight at most.
func test_the_size_changes_once_a_fight_at_most() -> void:
	var d: DrawSize = autofree(DrawSize.new())
	for fight in 3:
		d.new_fight()
		var was: bool = DrawSize.low
		var steps := 0
		for spell: Array in [[60, 5], [25, 4], [60, 12], [25, 4], [60, 40], [30, 7], [60, 100], [20, 9], [60, 35]]:
			for k: int in spell[1]:
				_play(d, spell[0], 1)
				steps += int(DrawSize.low != was)
				was = DrawSize.low
		assert_lt(steps, 2, "fight %d" % fight)


## A trial the fight's end cut short: the next fight starts sharp, and may try again.
func test_an_unfinished_trial_does_not_stay_soft() -> void:
	var d: DrawSize = autofree(DrawSize.new())
	_play(d, 30, 4)
	assert_true(DrawSize.low, "on trial")
	d.new_fight()
	assert_false(DrawSize.low, "sharp again")
	_play(d, 30, 6)
	assert_true(DrawSize.low, "tried again")


## Slow seconds on a menu say nothing of the fight.
func test_only_a_fight_is_judged() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game._process(0.0)
	assert_ne(game._top_screen(), "fight")
	_play(game.draw_size, 20, 10)
	assert_eq([DrawSize.low, DrawSize._slow, DrawSize._before], [false, DrawSize.SLOW, 0.0], "a menu")
	game._close_menu()
	game._process(0.0)
	assert_false(game.draw_size.covered, "the fight")


## ?off= leaves parts of the picture out for that visit, several with commas; nothing is kept.
func test_the_pages_address_leaves_parts_of_the_picture_out() -> void:
	const Main := preload("res://view/main.gd")
	var own: Dictionary = Lighting.of("malbork")
	Main._for_this_visit("", "full", "pool,moving,living,picture,fighters,shadows,grade,blood")
	assert_eq(Gore.mode, Gore.OFF)
	assert_ne(Lighting.of("malbork"), own, "no light on the fighters")
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	Main._for_this_visit("", "full", "pool,moving,living,picture,fighters,shadows,grade,blood")
	game._set_stage("malbork")
	game._restart()
	game._close_menu()
	game.lighting.follow(game.frames, game.sim)
	assert_eq([game.lighting._pool.visible, game.lighting._beams.visible, game.lighting._lights.size()], [false, false, 0])
	assert_false(game.lighting._shadows.any(func(s: Node2D) -> bool: return s.visible), "no shadow")
	assert_eq(game.lighting.grade.shader, Lighting.SHARP, "no grade")
	Main._for_this_visit("", "", "")
	assert_eq(Lighting.of("malbork"), own)


func _play(d: DrawSize, fps: int, secs: int) -> void:
	for k in secs:  # whole seconds, a hair over
		for i in fps:
			d.judge(1.00001 / fps)


func after_each() -> void:
	DrawSize.low = false
	DrawSize._up = false
	DrawSize._wait = DrawSize.GOOD
	DrawSize._slow = DrawSize.SLOW
	DrawSize._before = 0.0
	DrawSize.held = false
	Lighting.only = -1
	Lighting.off.clear()
	Gore.mode = Gore.FULL


## For the release's measuring in a browser: ?size=full&light=full. For that visit alone, and other words do nothing.
func test_the_pages_address_holds_the_size_and_the_light() -> void:
	const Main := preload("res://view/main.gd")
	var mine: int = Lighting.mode
	var d: DrawSize = autofree(DrawSize.new())
	Main._for_this_visit("full", "simple")
	_play(d, 20, 10)
	assert_false(DrawSize.low, "held however slow")
	assert_eq([Lighting.level(), Lighting.mode], [Lighting.SIMPLE, mine], "shown, not saved")
	Main._for_this_visit("big", "bright")
	assert_eq([DrawSize.held, Lighting.level()], [false, mine])
	Main._for_this_visit("", "")
	assert_eq([DrawSize.held, Lighting.level()], [false, mine])
