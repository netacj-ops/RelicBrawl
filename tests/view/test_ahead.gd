extends GutTest
## Reading beside the game (view/ahead.gd): a menu's reader waits for the file, everybody else gets it at once, and a
## press holds new reading back for a moment.

const FILE := "res://art/ui/arena/fx/gate_dust.png"


func after_each() -> void:
	Ahead.beside = false
	Ahead.alone = false
	Ahead.pressed = -Ahead.REST_MS


func test_a_file_comes_beside_the_game() -> void:
	assert_true(Ahead.come(FILE), "nobody reads ahead: load it now")
	Ahead.beside = true
	assert_true(Ahead.come("res://none.png"), "no such file: the reader finds that out himself")
	var tries := 0
	while not Ahead.come(FILE) and tries < 600:
		tries += 1
		await get_tree().process_frame
	assert_lt(tries, 600, "it comes")
	assert_not_null(load(FILE))
	assert_eq(Ahead._asked, {}, "and nothing stays open")


## The menu goes while a file is on its way: the next one who asks gets it, he does not wait for ever.
func test_a_file_on_its_way_is_not_lost() -> void:
	Ahead.beside = true
	Ahead.come(FILE)
	Ahead.beside = false
	assert_true(Ahead.come(FILE))
	assert_eq(Ahead._asked, {})


func test_a_press_comes_first() -> void:
	Ahead.pressed = -Ahead.REST_MS
	var key := InputEventKey.new()
	key.physical_keycode = KEY_DOWN
	Ahead.heard(key)
	assert_false(Ahead.player_first() and Time.get_ticks_msec() > Ahead.REST_MS, "a key let go is no press")
	key.pressed = true
	Ahead.heard(key)
	assert_true(Ahead.player_first())


## The browser: no thread is ever asked, so no loop can wait for one. The camp opens with nothing read before.
func test_in_the_browser_no_thread_reads() -> void:
	Ahead.alone = true
	Ahead.beside = true
	FighterSelect._tex.clear()
	Seated.pictures.clear()
	CampSound._streams.clear()
	var steps := 0
	while FighterSelect.warm_next() and steps < 500:
		steps += 1
		assert_eq(Ahead._asked, {}, "step %d" % steps)
	assert_between(steps, 1, 499, "every step reads one, then it is done")
	while StageSelect.warm_next() and steps < 1000:
		steps += 1
	while FramePlayer.warm_next("knight") and steps < 2000:
		steps += 1
	assert_lt(steps, 1000, "the stages and a fighter too")
	assert_eq(Ahead._asked, {})


## Elsewhere the camp opened early, while a menu reads ahead, reads the rest itself.
func test_the_camp_opens_while_a_menu_reads_ahead() -> void:
	FighterSelect._tex.clear()
	Seated.pictures.clear()
	Ahead.beside = true
	FighterSelect.warm_next()
	var camp: FighterSelect = autofree(FighterSelect.new(PackedStringArray(["knight", "monk"]), func() -> Array[bool]: return [false, true] as Array[bool]))
	assert_not_null(camp)
	assert_eq(Ahead._asked, {}, "nothing is left on its way")
	assert_false(FighterSelect.warm_next(), "and all of it is there")
