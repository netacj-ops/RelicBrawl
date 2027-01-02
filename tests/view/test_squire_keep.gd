extends GutTest
## Where a player's Squire is kept (view/squire_keep.gd), his page (view/squire_screen.gd) and the match view/main.gd makes against him.

const FILE := "user://test_squire.json"


func before_each() -> void:
	Records.path = ""
	Records.load_file()
	PlayerNames.list[0] = ""
	SquireKeep.path = FILE
	DirAccess.remove_absolute(FILE)
	SquireKeep.load_file()


func after_each() -> void:
	SoloScreen.leave()
	SquireKeep.path = ""
	SquireKeep.load_file()
	for end: String in ["", ".bad", ".tmp"]:
		DirAccess.remove_absolute(FILE + end)
	FighterSelect.levels.fill(9)
	load("res://view/main.gd").cpu_mode = Bot.Mode.FIGHT
	InputReader.seats.fill(-1)
	ResultsScreen.next_label = "Rematch"
	ResultsScreen.notes = PackedStringArray()


func _texts(s: SquireScreen) -> Array:
	return s.lines.map(func(b: Button) -> String: return b.text)


func test_he_is_kept_and_another_fighter_is_asked_for_first() -> void:
	var s: SquireScreen = add_child_autofree(SquireScreen.new())
	assert_eq(_texts(s), ["Fighter", "Take as Squire"])
	assert_null(SquireKeep.mine())
	s.lines[1].pressed.emit()
	assert_eq(_texts(s), ["Fighter", "Spar", "Learning"])
	var who: String = SquireKeep.mine().fighter
	SquireKeep.mine().learned = 500
	s.lines[2].pressed.emit()  # paused, and saved
	SquireKeep.load_file()
	assert_eq(SquireKeep.mine().fighter, who)
	assert_eq(SquireKeep.mine().learned, 500)
	assert_true(SquireKeep.mine().paused)
	s._step(1)
	await wait_process_frames(2)
	assert_eq(_texts(s), ["Fighter", SquireScreen.ASK])
	assert_eq(SquireKeep.mine().fighter, who, "only looked at")
	s.lines[1].pressed.emit()
	assert_ne(SquireKeep.mine().fighter, who)
	assert_eq(SquireKeep.mine().level(), 1)
	await wait_process_frames(2)


func test_a_broken_file_is_put_aside() -> void:
	for text: String in ["{", "[]", '{"P1": {"squire": {"v": 1}}}', '{"P1": 4}']:
		var file := FileAccess.open(FILE, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		SquireKeep.load_file()
		assert_null(SquireKeep.mine(), text)
		assert_true(FileAccess.file_exists(FILE + ".bad"), text)
		DirAccess.remove_absolute(FILE + ".bad")


func test_the_fight_against_him() -> void:
	SquireKeep.choose("knight")
	var main: Node = add_child_autofree(load("res://view/main.tscn").instantiate())
	await wait_process_frames(2)
	SoloScreen.leave()
	SquireKeep.spar = true
	main._solo()
	assert_eq(main.solo, "spar")
	assert_eq([main._who(0), main._who(1), main.count], ["knight", "knight", 2])
	main.sim.start_left = 0
	for n in 200:
		main._advance()
	assert_gt(SquireKeep.mine().learned, 0, "he looks on as his player stands there")
	assert_eq(SquireKeep._foe.learned, 0, "the one who fights is he as he was")
	SquireKeep.mine().paused = true
	var had: int = SquireKeep.mine().learned
	for n in 100:
		main._advance()
	assert_eq(SquireKeep.mine().learned, had)
	main._solo_leave()
	assert_eq(SoloScreen.kind(), "")
