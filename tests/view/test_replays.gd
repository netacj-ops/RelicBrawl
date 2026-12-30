extends GutTest
## Replays (view/replays.gd, view/replay_screen.gd, the hooks in view/main.gd's _advance): every offline match is
## recorded, saved from the results, listed, watched with pause and speed; another build's file and a broken file
## are refused; at 50 files nothing more is saved and nothing is deleted.

const Main := preload("res://view/main.gd")

var _dir := ""


func before_each() -> void:
	_dir = "user://test_replays_%d" % OS.get_process_id()
	Replays.dir = _dir
	Replays.last = {}
	Replays._of = null


func after_each() -> void:
	Replays.play = {}
	Replays.play_sim = null
	Replays.paused = false
	Replays.speed = 0
	Replays._before = {}
	Replays.last = {}
	Replays.results_screen = load("res://view/results_screen.gd")
	if is_instance_valid(Replays.screen):
		Replays.screen.free()
	for f in DirAccess.get_files_at(_dir) if DirAccess.dir_exists_absolute(_dir) else PackedStringArray():
		DirAccess.remove_absolute(_dir + "/" + f)
	DirAccess.remove_absolute(_dir)
	Replays.dir = Replays.DIR
	Main.cpu_mode = Training.leave()
	MatchClock.minutes = 0


func _game(seed := 77) -> Node2D:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.count = 2
	game.cpu_args.assign([0, 1])
	game.picks[0] = "huscarl"
	game.picks[1] = "knight"
	game.seed_value = seed
	game._set_stage("fjord")
	game._restart()
	return game


## Plays `frames` of a CPU match; the checksum at every 60th frame.
func _play(game: Node2D, frames: int) -> PackedInt64Array:
	var sums := PackedInt64Array()
	for n in frames:
		game._advance()
		if game.sim.frame % 60 == 0:
			sums.append(game.sim.checksum())
	return sums


func _saved(frames := 600) -> Array:
	var game := _game()
	var sums := _play(game, frames)
	assert_eq(Replays.save(), Replays.SAVED)
	return [game, sums]


func _write(d: Dictionary, name := "20260101_000000") -> String:
	DirAccess.make_dir_recursive_absolute(_dir)
	var path := "%s/%s.json" % [_dir, name]
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(d))
	return path


func _file() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(Replays.files()[0]))


func test_a_600_frame_cpu_match_saved_loaded_and_played_gives_the_same_checksums() -> void:
	var made := _saved()
	var game: Node2D = made[0]
	var sums: PackedInt64Array = made[1]
	assert_eq(sums.size(), 10)
	assert_eq(Replays.last.frames, 600)
	assert_eq(Replays.files().size(), 1)
	var d: Dictionary = _file()
	for key: String in ["build", "seed", "stage", "fighters", "names", "cpus", "lives", "time", "rules", "tuning", "frames", "inputs"]:
		assert_true(d.has(key), key)
	assert_eq(d.build, Replays.build())
	assert_ne(d.build, BuildId.value(), "run from source: the core's code counts too")
	assert_eq(d.names, ["CPU", "CPU"])
	assert_eq(d.cpus, [true, true])
	var r: Dictionary = Replays.read(Replays.files()[0])
	assert_false(r.has("error"))
	assert_eq(r.inputs.size(), 1200, "a packed input a seat a frame")
	game.picks[0] = "knight"  # the game has moved on since
	game.seed_value = 5
	game._set_stage("temple")
	game.cpu_args.clear()
	Main.cpu_mode = Bot.Mode.STAND
	Replays.watch(game, r)
	assert_eq(game.sim.fighter_names[0], "huscarl")
	assert_eq(game.stage_id, "fjord")
	assert_eq(game.hud.corner, "Replay")
	assert_eq(_play(game, 600), sums, "the same checksum at every 60th frame")
	assert_eq(Replays.last.frames, 600, "a watched replay is not recorded over the last match")
	game._restart()  # Again, or a restart: it plays from its start
	assert_eq(_play(game, 600), sums)
	Replays.leave(game)
	assert_eq(game.picks[0], "knight", "the game's own picks are back")
	assert_eq(game.seed_value, 5)
	assert_eq(game.stage_id, "temple")
	assert_null(Replays.play_sim)
	assert_true(Replays.screen is ReplayScreen, "back on the list")
	assert_eq(game._top_screen(), "menu", "no fight: the menu's music")
	var frame: int = game.sim.frame
	game._advance()
	assert_eq(game.sim.frame, frame, "the fight behind the list stands")


func test_a_match_with_a_clock_and_its_own_stocks_plays_the_same() -> void:
	var game := _game(9)
	MatchClock.minutes = 3  # after _ready, which puts the saved rules' time there
	game.lives_arg = 1
	game._restart()
	var sums := _play(game, 300)
	assert_eq(Replays.save(), Replays.SAVED)
	MatchClock.minutes = 0
	game.lives_arg = 0
	Replays.watch(game, Replays.read(Replays.files()[0]))
	assert_eq(game.sim.start_lives, 1)
	assert_eq(game.sim.time_frames, MatchClock.frames(3))
	assert_eq(_play(game, 300), sums)
	Replays.leave(game)
	assert_eq(game.lives_arg, 0)
	assert_eq(MatchClock.minutes, 0)


func test_a_file_of_another_build_is_refused() -> void:
	_saved(120)
	var d: Dictionary = _file()
	d.build = "0000000000000000"
	var r: Dictionary = Replays.read(_write(d))
	assert_eq(r.get("error"), Replays.OTHER_BUILD)
	assert_eq(Replays.OTHER_BUILD, "Made with another version of the game: it cannot be played.")
	var game := _game()
	var sim: Sim = game.sim
	Replays.watch(game, r)
	assert_eq(game.sim, sim, "not played")
	assert_null(Replays.play_sim)
	assert_string_ends_with(Replays.row_text(r), Replays.OTHER_BUILD)


func test_a_broken_file_is_refused_without_an_error() -> void:
	_saved(120)
	var good: Dictionary = _file()
	DirAccess.make_dir_recursive_absolute(_dir)
	var path := _dir + "/20260101_000001.json"
	FileAccess.open(path, FileAccess.WRITE).store_string("{\"build\": not json")
	assert_eq(Replays.read(path).get("error"), Replays.BROKEN)
	assert_eq(Replays.read(_dir + "/none.json").get("error"), Replays.BROKEN)
	var cases: Array = [["inputs", good.inputs.left(-8)], ["inputs", "!" + good.inputs.substr(1)], ["inputs", 5], ["frames", 0],
		["frames", "many"], ["fighters", ["huscarl"]], ["fighters", ["huscarl", "nobody"]], ["stage", "moon"], ["tuning", {}],
		["rules", []], ["names", ["CPU"]], ["cpus", [true]], ["cpus", [1, 0]], ["seed", null], ["lives", 0], ["time", -1]]
	for c: Array in cases:
		var d: Dictionary = good.duplicate(true)
		d[c[0]] = c[1]
		assert_eq(Replays.read(_write(d)).get("error"), Replays.BROKEN, "%s = %s" % c)
	var gone: Dictionary = good.duplicate(true)
	gone.erase("tuning")
	assert_eq(Replays.read(_write(gone)).get("error"), Replays.BROKEN)
	assert_false(Replays.read(_write(good)).has("error"), "the file itself is good")


func test_at_fifty_files_nothing_more_is_saved_and_nothing_is_deleted() -> void:
	var game := _game()
	_play(game, 60)
	for n in Replays.CAP:
		_write({}, "2025010%d_0000%02d" % [n % 9 + 1, n])
	assert_eq(Replays.save(), Replays.FULL)
	assert_eq(Replays.FULL, "The replay list is full (50). Delete one first.")
	assert_eq(Replays.files().size(), Replays.CAP)
	Replays.delete("user://names.json")
	assert_eq(Replays.files().size(), Replays.CAP, "only its own files")
	Replays.delete(Replays.files()[0])
	assert_eq(Replays.save(), Replays.SAVED)


func test_nothing_is_written_headless_and_training_is_not_recorded() -> void:
	var game := _game()
	_play(game, 60)
	Replays.dir = Replays.DIR
	assert_false(Replays.may_write(), "the tests run headless")
	assert_eq(Replays.save(), Replays.NOT_HERE)
	Replays.dir = _dir
	Main.cpu_mode = Training.start()
	game._restart()
	_play(game, 90)
	assert_eq(Replays.last.frames, 60, "a training fight is not recorded: the match before it is still held")
	assert_eq(Replays.files().size(), 0)


func test_a_new_fight_is_a_new_recording_and_it_ends_with_the_last_ko() -> void:
	var game := _game()
	_play(game, 100)
	game._restart()
	_play(game, 40)
	assert_eq(Replays.last.frames, 40)
	assert_eq(Replays.last.start, Sim.START_COUNT, "the countdown is in it")
	game.sim.fighters[1].lives = 0
	_play(game, 20)
	assert_eq(Replays.last.frames, 40, "after the last KO nothing is added")


## A stand-in for the game with part 4's `solo`: the record's own rules, whichever parts are in.
func _solo_main(sim: Sim, solo: String) -> Node:
	var s := GDScript.new()
	s.source_code = "extends Node\nvar sim: Sim\nvar solo := \"\"\nvar seed_value := 1\nvar stage_id := \"fjord\"\nvar net = null\nfunc _is_cpu(i: int) -> bool:\n\treturn i > 0\n"
	s.reload()
	var main: Node = autofree(s.new())
	main.sim = sim
	main.solo = solo
	return main


func test_a_solo_match_is_not_recorded_nor_offered() -> void:
	var none := PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL])
	var results := GDScript.new()
	results.source_code = "extends RefCounted\nstatic var more: Array = []\nstatic var notes := PackedStringArray()\n"
	results.reload()
	Replays.results_screen = results
	for kind: String in ["", "ladder", "horde", "trial"]:
		Replays.last = {"frames": 5}  # the match before it
		var main := _solo_main(Sim.new(2, 1, 3), kind)
		for n in 3:
			Replays.record(main, none)
		results.get("more").clear()
		Replays.on_match_over({}, main)
		if kind == "":
			assert_eq([Replays.last.frames, Replays.last.names[1], results.get("more").size()], [3, "CPU", 1], "a plain match is")
		else:
			assert_eq([Replays.last, results.get("more")], [{}, []], kind)


func test_a_sudden_deaths_replay_can_be_saved() -> void:
	var results := GDScript.new()
	results.source_code = "extends RefCounted\nstatic var more: Array = []\nstatic var notes := PackedStringArray()\n"
	results.reload()
	Replays.results_screen = results
	var main := _solo_main(Sim.new(2, 1, 3), "")
	Replays.record(main, PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL]))
	Replays.last.rules = {"sudden": true}
	Replays.on_match_over({}, main)
	assert_eq(results.get("more")[0][0], "Save replay")


func test_a_watched_sudden_death_counts_its_own_numbers() -> void:
	var game: Node2D = _saved(60)[0]
	var r: Dictionary = Replays.read(Replays.files()[0])
	r.rules["sudden"] = true
	Replays.watch(game, r)
	assert_true(game.sim.rules.sudden)
	var ko: Array[Dictionary] = [{"type": "ko", "player": 1, "target": 1, "attacker": 0}]
	game._heard(ko)
	assert_eq([game.stats.falls[1], game._deciders], [1, 0])


## A click on the backdrop drops the focus: the next key finds a row again, and does nothing else.
func test_a_key_finds_the_list_again_after_a_click_beside_it() -> void:
	Replays.open(_saved(60)[0])
	var screen: ReplayScreen = Replays.screen
	await wait_process_frames(2)
	get_viewport().gui_release_focus()
	var e := InputEventKey.new()
	e.keycode = KEY_DOWN
	e.physical_keycode = KEY_DOWN
	e.pressed = true
	screen._input(e)
	assert_eq(get_viewport().gui_get_focus_owner(), screen.lines[0])


## A game that watches a saved match, for the tests that need parts 4 and 7 and the README's join lines; null without
## them. `frames` of it are played.
func _watched(frames: int) -> Node2D:
	var game: Node2D = _saved(120)[0]
	if not game.has_signal("match_over") or game.get("solo") == null \
			or not game.match_over.get_connections().any(func(c: Dictionary) -> bool: return c.callable.get_method() == "on_match_over"):
		pending("needs parts 4 and 7 and this part's join lines")
		return null
	Main.cpu_mode = Bot.Mode.FIGHT
	Replays.watch(game, Replays.read(Replays.files()[0]))
	_play(game, frames)
	return game


## The watched match ends and its results open.
func _end(game: Node2D) -> void:
	game.sim.fighters[1].lives = 0
	game._physics_process(1.0 / 60)  # the HUD's tags and CPU marks, which the results read
	game._open_results()
	await wait_process_frames(2)


func test_joined_again_plays_the_replay_from_its_start() -> void:
	var game := _watched(60)
	if game == null:
		return
	await _end(game)
	assert_true("Replay" in Replays.results_screen.get("notes"))
	assert_eq(Replays.results_screen.get("more"), [], "not saved again")
	var shown: Array = game.results._buttons.filter(func(b: Button) -> bool: return b.visible).map(func(b: Button) -> String: return b.text)
	assert_eq(shown, ["Rematch", "Leave", "Details"], "no stage and no fighters to choose")
	game._confirm()
	assert_null(game.results)
	game._advance()
	assert_true(Replays.watching(game.sim))
	assert_eq([game.sim.frame, Replays.at, game.sim.fighter_names[0]], [1, 1, "huscarl"])


func test_joined_esc_after_a_replay_leaves_it_with_a_random_stage_too() -> void:
	var game := _watched(60)
	if game == null:
		return
	var made: Variant = load(Replays.RULES)  # by name: the file loads without part 2 too
	game.rules.stage_pick = made.StagePick.RANDOM
	await _end(game)
	game._back()
	assert_null(Replays.play_sim)
	assert_true(is_instance_valid(Replays.screen), "the list")
	assert_false(Replays.watching(game.sim))
	assert_eq(game.solo, "")
	assert_eq(game.sim.fighters.size(), game.count)


func test_joined_a_lost_window_opens_the_watchers_panel() -> void:
	var game := _watched(10)
	if game == null:
		return
	assert_true(game._try_pause())
	assert_null(game.pause, "not the fight's pause panel")
	assert_true(Replays.paused)
	assert_true(game._screen_open())
	assert_true(game._try_pause(0), "a pulled pad while it is open")
	assert_null(game.pause)
	var watch: Node = game.get_node("ReplayWatch")
	assert_eq(watch.get_children().filter(func(c: Node) -> bool: return c is Replays.WatchPanel).size(), 1, "one panel")
	watch._panel.free()
	assert_false(Replays.paused)


func test_joined_a_replay_shows_the_names_of_those_who_fought() -> void:
	var game := _watched(10)
	if game == null:
		return
	Replays.play.names[0] = "Freya"
	Replays.play.cpus[0] = false
	game.cpu_args.assign([1])
	game._physics_process(1.0 / 60)
	assert_eq(Array(game.hud.tags), ["Freya", "CPU"])
	assert_eq(Array(game.hud.bots), [false, true])


func test_watching_has_its_own_pause_and_speeds() -> void:
	var made := _saved(240)
	var game: Node2D = made[0]
	Replays.watch(game, Replays.read(Replays.files()[0]))
	var watch: Node = game.get_node("ReplayWatch")
	for n in 10:
		game._advance()
	assert_eq(game.sim.frame, 10, "speed 1")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	watch._unhandled_input(esc)
	assert_null(game.pause, "not the fight's pause panel")
	var panel: Replays.WatchPanel = watch._panel
	var texts: Array = panel.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	assert_eq(texts, ["Resume", "Speed: 1", "Leave"])
	for n in 10:
		game._advance()
	assert_eq(game.sim.frame, 10, "it stands while the panel is open")
	var pace: Button = panel.find_children("*", "Button", true, false)[1]
	pace.pressed.emit()
	assert_eq(pace.text, "Speed: 1/2")
	panel.free()
	for n in 10:
		game._advance()
	assert_eq(game.sim.frame, 15, "1/2")
	Replays.speed = 2
	for n in 10:
		game._advance()
	assert_eq(game.sim.frame, 35, "2")
	game._open_menu()  # a screen that leads away ends the watching
	watch._process(0.0)
	assert_null(Replays.play_sim)
	assert_null(game.menu)
	assert_true(is_instance_valid(Replays.screen))


func test_the_results_get_save_replay_and_a_watched_replays_say_replay() -> void:
	var game := _game()
	_play(game, 90)
	var results := GDScript.new()  # part 4's ResultsScreen has these two
	results.source_code = "extends RefCounted\nstatic var more: Array = []\nstatic var notes := PackedStringArray()\n"
	results.reload()
	Replays.results_screen = results
	Replays.on_match_over({}, game)
	var more: Array = results.get("more")
	assert_eq(more.size(), 1)
	assert_eq(more[0][0], "Save replay")
	more[0][1].call()
	more[0][1].call()
	assert_eq(Replays.files().size(), 1, "a second press keeps no second copy")
	more.clear()
	Replays.watch(game, Replays.read(Replays.files()[0]))
	Replays.on_match_over({}, game)
	assert_eq(more.size(), 0, "a replay is not saved again")
	assert_eq(Array(results.get("notes")), ["Replay"])


func test_an_online_match_is_taken_from_its_session_and_plays_the_same() -> void:
	var game := _game()
	game._go_online("", LoopbackTransport.new(LoopbackTransport.hub(1, 0, 0, 0), 0))
	var sim := Sim.new(2, 9, 2, Tuning.from_file(), Moves.from_file(), PackedStringArray(["huscarl", "knight"]), "fjord", 7200)
	sim.start_left = Sim.START_COUNT
	var session := Rollback.new(sim, 0, 0)
	session.bot = Bot.think.bind(Bot.Mode.FIGHT)
	session.set_bot(1, -1, PackedInt32Array())  # the other one dropped: the CPU plays him
	var sums := PackedInt64Array()
	for n in 300:
		session.tick(InputFrame.pack(InputFrame.ATTACK if n % 40 < 3 else 0, 100, 0))
		if sim.frame % 60 == 0:
			sums.append(sim.checksum())
	session._won = 300
	game.net.session = session
	game.net.stage_id = "fjord"
	game.net._setup = {"seed": 9}
	Replays.take_online(game.net)
	assert_eq(Replays.last.frames, 300)
	assert_eq(Replays.save(), Replays.SAVED)
	var other := _game()
	Replays.watch(other, Replays.read(Replays.files()[0]))
	assert_eq([other.sim.start_lives, other.sim.time_frames, other.count], [2, 7200, 2])
	assert_eq(_play(other, 300), sums)


func test_the_list_works_over_the_menus_archive_too() -> void:
	var made := _saved(60)
	var game: Node2D = made[0]
	game._open_menu()
	var archive := CanvasLayer.new()
	game.menu.add_child(archive)
	var screen := ReplayScreen.new()
	archive.add_child(screen)
	screen.watch(screen.rows[0])
	assert_eq(Replays.play_sim, game.sim)
	assert_null(game.menu)
	assert_eq(game.hud.corner, "Replay")


func test_the_list_shows_date_fighters_stage_and_length_and_deletes_only_on_yes() -> void:
	var made := _saved(150)
	var game: Node2D = made[0]
	var path: String = Replays.files()[0]
	DirAccess.rename_absolute(path, _dir + "/20261222_053607.json")
	_write({"build": "x"}, "20240101_101010")
	assert_eq(Replays.row_text(Replays.read(_dir + "/20261222_053607.json", false)),
		"2026-12-22 05:36   Jarl (CPU) v Knight (CPU)   Frozen Fjord   0:02")
	Replays.open(game)
	var screen: ReplayScreen = Replays.screen
	assert_eq(screen.rows.size(), 2)
	assert_eq(screen.rows[0].path, _dir + "/20261222_053607.json", "newest first")
	var rows: Array = screen.lines
	assert_string_starts_with(rows[1].text, "2024-01-01 10:10   ")
	screen.lines[1].grab_focus()
	screen.ask()
	assert_true(screen.asking, "Delete asks")
	assert_eq(ReplayScreen.ASK, "Delete this replay?")
	screen._no.pressed.emit()
	assert_eq(Replays.files().size(), 2, "No: kept")
	assert_false(screen.asking)
	await wait_process_frames(2)
	assert_eq(get_viewport().gui_get_focus_owner(), screen.lines[1], "the focus is back on the row it was asked for")
	screen.lines[1].grab_focus()
	screen.ask()
	screen._yes.pressed.emit()
	await wait_process_frames(2)
	assert_eq(get_viewport().gui_get_focus_owner(), screen.lines[0], "on the row now nearest its place")
	assert_eq(Replays.files().size(), 1, "Yes: deleted")
	assert_eq(screen.rows.size(), 1)
	screen.watch(screen.rows[0])
	assert_eq(Replays.play_sim, game.sim, "Enter watches")
	assert_eq(Replays.play.frames, 150)


func test_a_match_of_eight_is_saved_and_watched() -> void:
	var who := ["knight", "huscarl", "shinobi", "medjay", "monk", "chief", "jaguar", "celtic_champion"]
	var game := _game()
	game.count = 8
	game.cpu_args.assign(range(8))
	for i in 8:
		game.picks[i] = who[i]
	game._set_stage("steppe")
	game._restart()
	assert_eq(game.sim.fighters.size(), 8)
	var sums := _play(game, 300)
	assert_eq(Replays.save(), Replays.SAVED)
	var r: Dictionary = Replays.read(Replays.files()[0])
	assert_false(r.has("error"), str(r.get("error")))
	assert_eq(Array(r.fighters), who)
	assert_string_contains(Replays.row_words(r)[0], " and 5 more")
	Replays.watch(game, r)
	assert_eq(game.sim.fighters.size(), 8)
	assert_eq(_play(game, 300), sums, "the same fight")
