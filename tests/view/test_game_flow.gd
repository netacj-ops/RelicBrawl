extends GutTest
## view/main.gd's own decisions that the walk through the screens in tests/view/test_stages.gd does not reach, from
## the full audit (docs/supervision/reviews/full-audit.md): what the game opens on, the data an online match fights
## with, the victory's clock, the key hint's clock, F2 and F11, the scene after leaving online, the web page and window,
## and leaving or waiting online. The controls are this test's own file, never the owner's user://controls.json.

const Main := preload("res://view/main.gd")

var _controls_path := ""


func before_all() -> void:
	_controls_path = Bindings.path
	Bindings.path = "user://test_game_flow_%d.json" % OS.get_process_id()


func after_each() -> void:
	InputReader.seats.fill(-1)
	InputReader._left.clear()
	InputReader.keys_used.fill(-InputReader.KEYS_FRESH - 1)  # Enter on the fighter select marks keyboard 1 played
	Main.cpu_mode = Bot.Mode.FIGHT  # static: F6's mode would stay for the tests after this one
	Menu.online = WebRtcTransport.works()
	Menu.last_code = ""
	Hud.dev = true
	if Main.last_path != "":
		DirAccess.remove_absolute(Main.last_path)
	Main.last_path = ""  # headless keeps no last picks (view/main.gd): one test below turns it on


func after_all() -> void:
	if FileAccess.file_exists(Bindings.path):
		DirAccess.remove_absolute(Bindings.path)
	Bindings.path = _controls_path
	Bindings.players = Bindings.defaults()


func _game() -> Node2D:
	return add_child_autofree(load("res://view/main.tscn").instantiate())


func _key(game: Node, code: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	game._unhandled_input(e)


func _pad(game: Node, button: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	game._unhandled_input(e)


func _tick(game: Node, frames := 1) -> void:
	for k in frames:
		game._physics_process(1.0 / 60.0)


## A friend's link (?join=CODE) joins once. When he leaves, or the room refuses him, the scene loads again with the
## same address: it must open the menu, not join the room he just left, which would only refuse him again.
func test_a_link_joins_or_hosts_once_then_the_menu() -> void:
	var none := PackedStringArray()
	assert_eq(Main._opening("ABCD", "", none, false), "join")
	assert_eq(Main._opening("", "1", none, false), "host")
	assert_eq(Main._opening("ABCD", "", none, true), "menu", "after leaving: not the same room again")
	assert_eq(Main._opening("", "1", PackedStringArray(["host=1", "stage=temple"]), true), "menu")
	assert_eq(Main._opening("", "", none, false), "menu", "no word: the menu")
	assert_eq(Main._opening("", "", PackedStringArray(["rooms=ws://127.0.0.1:8787"]), false), "menu", "rooms= keeps the menu")
	assert_eq(Main._opening("", "", PackedStringArray(["cpu=1,2"]), false), "", "any other word: straight into the fight")


## The full audit's VIEW-7: the Join field kept 5 characters, so the host's link pasted into it (C copies one) joined
## room "HTTPS". A pasted link joins its own code; a typed code joins as the room server takes it.
func test_the_join_field_takes_a_code_or_a_pasted_link() -> void:
	Menu.online = true  # as in a browser: desktop has no WebRTC
	var menu: Menu = add_child_autofree(Menu.new())
	watch_signals(menu)
	menu._code.insert_text_at_caret("https://example.test/play/?join=qwert#top")  # what a paste does
	menu._code.text_submitted.emit(menu._code.text)  # Enter in the field
	assert_eq(get_signal_parameters(menu, "join"), ["QWERT"], "the pasted link's room")
	menu._code.text = "http://127.0.0.1:8060/?rooms=ws://127.0.0.1:8787&join=AB2CD&x=1"
	for b: Button in menu.find_children("*", "Button", true, false):
		if b.text == "Join":
			b.pressed.emit()
	assert_eq(get_signal_parameters(menu, "join"), ["AB2CD"], "the Join button: a link with other words in it")
	for typed: String in [" abc ", "ABCDEFGH"]:
		menu._code.text_submitted.emit(typed)
		assert_eq(get_signal_parameters(menu, "join"), [typed.strip_edges().to_upper()], "3 and 8 letters: the room server takes them")


## The full audit's G4: a code the room server cannot take (3 to 8 letters or digits) went online anyway and ended as
## "Could not reach the room server". It is not tried: the menu stays, and says what is wrong. A link's ?join= code
## goes the same way (view/main.gd).
func test_a_code_the_room_server_would_refuse_is_not_tried_and_the_menu_says_why() -> void:
	Menu.online = true  # as in a browser: desktop has no WebRTC
	var game := _game()
	var why := {"": "Type a code", "AB": "Too short", "ABCDEFGHI": "Too long", "AB-CD": "no \"-\"", "qw rt": "no \" \"",
		"https://example.test/?join=AB_CD": "no \"_\""}
	assert_false(game.menu._why.visible, "no line for it before a code is refused")
	for typed: String in why:
		game.menu._code.text_submitted.emit(typed)
		assert_null(game.net, "'%s': no room is tried" % typed)
		assert_not_null(game.menu, "'%s': the menu stays" % typed)
		if game.menu == null:
			return
		assert_string_contains(game.menu._why.text, why[typed], "'%s': it says why" % typed)
	assert_true(game.menu._why.visible, "the line is shown")
	assert_eq(game.menu._code.text, "AB_CD", "the field shows the code it read")


## The F4 panel changes the live tuning, and the build id that lets two games into one room hashes the files. So an
## online match fights with the files' values: with the panel's, the two games differ and stop as a desync.
func test_an_online_match_fights_with_the_files_values() -> void:
	var game := _game()
	game.panel.bind(game.tuning)  # as F4 does when first pressed
	var row: TuningPanel.Row = game.panel._rows[&"gravity"]
	var file: int = Tuning.from_file().gravity
	var other: int = row.hi if file != row.hi else row.lo
	game.panel._change(row, other)
	assert_eq(game.sim.tuning.gravity, other, "the slider reaches the local fight")
	game._go_online("", LoopbackTransport.new(LoopbackTransport.hub(1, 0, 0, 0), 0))
	assert_eq(game.net._tuning.gravity, file, "online: the file's gravity")


## Online, a win can be a guess that the next packets take back (docs/net/DESIGN.md §3). The victory animation counts
## from the win that stands, not from the guess.
func test_the_victory_counts_from_the_win_that_stands() -> void:
	var game := _game()
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))  # the fighter select: as they were
	game.picker.chosen.emit("swamp")
	game.sim.fighters[1].lives = 0
	game._physics_process(1.0 / 60.0)
	assert_eq(game._won_at, game.sim.frame, "the win's frame")
	game.sim.fighters[1].lives = 1  # what a rollback does: the win is gone
	game._physics_process(1.0 / 60.0)
	assert_eq(game._won_at, -1, "no win, no clock")
	game._physics_process(1.0 / 60.0)
	game.sim.fighters[1].lives = 0
	game._physics_process(1.0 / 60.0)
	assert_eq(game._won_at, game.sim.frame, "the real win starts the victory from its first frame")


## The full audit's DATA-2. The key hint is for the first 10 s of fighting (MVP §2.5). It used to count from the
## scene's start, so a new player who spent 10 s on the menu and the stage select, which cover it, never saw it.
func test_the_key_hint_counts_only_the_fights_frames() -> void:
	var game := _game()
	_tick(game, Main.HINT_FRAMES)  # 10 s on the menu
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))  # the fighter select: as they were
	_tick(game, 60)  # and 1 on the stage select
	game.picker.chosen.emit("swamp")
	_tick(game)
	assert_true(game.hud.hint, "the fight's first frame: the key hint")
	_tick(game, Main.HINT_FRAMES - 2)
	assert_true(game.hud.hint, "and its 599th")
	_tick(game)
	assert_false(game.hud.hint, "10 s into the fight it goes")


## The full audit's VIEW-3. F2's freeze was never undone: a rematch (Enter's, or the restart a new pad's Start makes
## after a win) or a fight on a new stage started frozen, and a freeze taken online, where F2 is off, kept the key
## hint up for the whole session.
func test_f2s_freeze_ends_with_a_rematch_a_new_stage_or_going_online() -> void:
	var game := _game()
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))  # the fighter select: as they were
	game.picker.chosen.emit("swamp")
	_key(game, KEY_F2)
	game.sim.fighters[1].lives = 0  # frozen, and won (as by stepping with the period)
	_key(game, KEY_ENTER)
	_tick(game)
	assert_eq(game.sim.frame, 1, "Enter's rematch runs")
	_key(game, KEY_F2)
	game.sim.fighters[1].lives = 0
	_key(game, KEY_ESCAPE)
	game.picker.chosen.emit("fjord")
	_tick(game)
	assert_eq(game.sim.frame, 1, "so does a fight on a stage picked after Esc")
	_key(game, KEY_F2)
	game.sim.fighters[1].lives = 0
	game._counted = true  # his win is told (frozen, no tick tells it): before that a new pad waits for the rematch
	InputReader.seats.assign([10, 11, -1, -1])  # two pads seated: a third one's Start joins seat 3, past the fighters
	_pad(game, JOY_BUTTON_START)
	_tick(game)
	assert_eq([game.sim.fighters.size(), game.sim.frame], [3, 1], "so does the rematch a new pad's Start makes, with its fighter")
	_key(game, KEY_F2)
	game._go_online("", LoopbackTransport.new(LoopbackTransport.hub(1, 0, 0, 0), 0))
	assert_false(game.paused, "online, where F2 is off, nothing stays frozen")


## The full audit's VIEW-4. Leaving an online session loads the scene again (_leave()). The gamepads keep their seats
## (InputReader.seats is static), so each must keep a fighter: a pad in seat 3 had none, and a seated pad cannot join
## again. F6's CPU mode stays too, as F9's stick jump does (saved with the controls).
func test_after_leaving_online_every_seated_pad_has_a_fighter_and_f6_and_f9_stay() -> void:
	InputReader.seats.assign([10, 11, 12, -1])
	var game := _game()
	game._close_menu()
	_key(game, KEY_F6)  # FIGHT to STAND
	var stick_jump: bool = Bindings.flip_pad_tap_jump()  # F9
	var again := _game()  # what _leave()'s reload makes
	assert_eq([again.count, again.sim.fighters.size()], [3, 3], "a fighter for the pad in seat 3")
	assert_eq(again.cpu_mode, Bot.Mode.STAND, "F6's CPU mode stays")
	assert_eq(Bindings.players[0].pad.tap_jump, stick_jump, "F9's stick jump stays")


## The full audit's VIEW-6. After a win, Esc and then back from the stage select: the menu showed the last fight with
## its win banner ("PLAYER 1 WINS", "Enter or Start: again") across its buttons. Now a fresh fight, as at the start.
func test_after_a_win_the_menu_shows_a_fresh_fight_behind_it() -> void:
	var game := _game()
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))  # the fighter select: as they were
	game.picker.chosen.emit("swamp")
	game.sim.fighters[1].lives = 0  # player 1 wins
	_tick(game, Main.RESULTS_AT + 2)  # Esc waits for the results (play audit #3)
	_key(game, KEY_ESCAPE)
	game.picker.back.emit()
	assert_not_null(game.chooser, "back from the stage select: the fighter select (attack audit #33)")
	game.chooser.back.emit()
	assert_not_null(game.menu)
	assert_eq(game.sim.winner(), -1, "no winner behind the menu, so no win banner")


## The full audit's WEB-7: F11 (full screen) was not in the key hint, and did nothing on the menu and the stage select,
## which hold the fight's keys back. The game runs in a window of its own here, whose mode a test can read.
func test_f11_is_in_the_hint_and_works_on_every_screen() -> void:
	assert_string_contains(Hud.DEBUG_KEYS, "F11 full screen")
	assert_string_contains(Hud.ONLINE_KEYS, "F11 full screen")
	var box := Window.new()
	add_child_autofree(box)
	var game: Node2D = load("res://view/main.tscn").instantiate()
	box.add_child(game)
	_key(game, KEY_F11)
	assert_eq(box.mode, Window.MODE_FULLSCREEN, "on the menu")
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))  # the fighter select: as they were
	_key(game, KEY_F11)
	assert_eq(box.mode, Window.MODE_WINDOWED, "on the stage select")
	game.picker.chosen.emit("swamp")
	_key(game, KEY_F11)
	assert_eq(box.mode, Window.MODE_FULLSCREEN, "in the fight")


## The full audit's WEB-10. Godot's page cancels every key the game gets, so F5 could not refresh the page, which the
## rooms server asks for when two builds differ. The page keeps F5 from the game, so the browser refreshes.
func test_the_web_page_leaves_f5_to_the_browser() -> void:
	var presets := ConfigFile.new()
	assert_eq(presets.load("res://export_presets.cfg"), OK)
	var head := ""
	for section in presets.get_sections():
		if presets.get_value(section, "platform", "") == "Web":
			head = presets.get_value(section + ".options", "html/head_include", "")
	assert_string_contains(head, "addEventListener('keydown',function(e){if(e.code==='F5'){e.stopPropagation();}},true)")


## "It's statick and clippy" (the owner, 2026-12-22): without threads the web build mixes sound between frames and leaves
## holes. A browser gives threads only to a page with these two headers, so the setting and the headers go together.
func test_the_web_build_mixes_sound_on_a_thread_of_its_own() -> void:
	var presets := ConfigFile.new()
	assert_eq(presets.load("res://export_presets.cfg"), OK)
	for section in presets.get_sections():
		if presets.get_value(section, "platform", "") == "Web":
			assert_true(presets.get_value(section + ".options", "variant/thread_support", false))
	var export := FileAccess.get_file_as_string("res://tools/net/export_web.sh")
	assert_string_contains(export, "Cross-Origin-Opener-Policy: same-origin")
	assert_string_contains(export, "Cross-Origin-Embedder-Policy: require-corp")


## The full audit's G2 and G3. Online, one Esc by mistake ended the session at once, and a gamepad's Back did nothing,
## so a pad-only player could not leave after a win. Either now asks first, and a second press within 2 s leaves: the
## scene loads again, on the menu. Run as the tree's current scene, so that reload is real.
func test_online_esc_or_back_asks_then_a_second_press_leaves() -> void:
	var game: Node2D = load("res://view/main.tscn").instantiate()
	get_tree().root.add_child(game)
	get_tree().current_scene = game
	await wait_process_frames(1)
	var hub := LoopbackTransport.hub(1, 0, 0, 0)
	game._go_online("", LoopbackTransport.new(hub, 0))
	var first: int = game.get_instance_id()
	_key(game, KEY_ESCAPE)
	assert_true(hub.ids.has(0), "one Esc: still in the room")
	assert_eq(game.hud._message, "Press Esc or Back again to leave")
	_tick(game, 120)
	_pad(game, JOY_BUTTON_BACK)
	assert_true(hub.ids.has(0), "the pad's Back, 2 s later: asks again")
	_pad(game, JOY_BUTTON_BACK)
	assert_false(hub.ids.has(0), "Back again: left the room")
	await wait_process_frames(2)
	var now: Node = get_tree().current_scene
	assert_true(now != null and now.get_instance_id() != first and now.menu != null and now.net == null, "the scene again, on the menu")
	if now != null:
		now.queue_free()
	get_tree().current_scene = null
	Main._left = false
	await wait_process_frames(1)


## Fable flow-view #14: the lobby's "Left/Right: input delay" read only the keys. The host's d-pad sets it too.
func test_the_hosts_dpad_sets_the_input_delay() -> void:
	var game := _game()
	game._go_online("", LoopbackTransport.new(LoopbackTransport.hub(1, 0, 0, 0), 0))
	_tick(game, 2)
	assert_eq([game.net.net.me, game.net.session], [0, null], "the host, in the lobby")
	_pad(game, JOY_BUTTON_DPAD_RIGHT)
	_pad(game, JOY_BUTTON_DPAD_RIGHT)
	assert_eq(game.net.delay_choice, 1, "from auto (-1), two up")
	_pad(game, JOY_BUTTON_DPAD_LEFT)
	assert_eq(game.net.delay_choice, 0, "one down")
	await wait_process_frames(1)


## Swarm sound #3: online has no pause panel, so F8 opens the controls screen, which has the volumes, over the room.
func test_f8_online_opens_the_controls_with_the_volumes() -> void:
	var game := _game()
	game._go_online("", LoopbackTransport.new(LoopbackTransport.hub(1, 0, 0, 0), 0))
	_tick(game, 2)
	assert_string_contains(game.hud.banner, "F8: sound and controls", "the lobby says so")
	_key(game, KEY_F8)
	assert_not_null(game.controls)
	assert_eq(game.controls.find_children("*", "HSlider", true, false).size(), 2, "Music and Effects; the Announcer's only once he has lines")
	_tick(game, 2)  # the room ticks on behind it
	_pad(game, JOY_BUTTON_DPAD_RIGHT)
	_pad(game, JOY_BUTTON_START)
	assert_eq([game.net.delay_choice, game.net.session], [-1, null], "a pad on that screen sets no delay and starts no match")
	game.controls.back.emit()
	assert_null(game.controls)
	assert_not_null(game.net, "still in the room")
	await wait_process_frames(1)


## Swarm sound #9: leaving the window pauses a local fight a person plays; CPUs alone fight on, and so does a room.
func test_leaving_the_window_pauses_a_local_fight_only() -> void:
	var game := _game()
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	game.picker.chosen.emit("swamp")
	_tick(game, 5)
	var was: bool = Main.splash
	Main.splash = true
	game._open_versus()
	Main.splash = was
	assert_not_null(game.versus)
	game.notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	assert_true(game.versus == null and game.pause != null, "left during the splash: paused too")
	game._close_menu()
	game.cpu_args.assign([0, 1, 2, 3])
	game.notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	assert_null(game.pause, "CPUs alone: a recording runs on")
	game.cpu_args.clear()
	game.notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	assert_not_null(game.pause, "paused")
	game._close_menu()
	game._go_online("", LoopbackTransport.new(LoopbackTransport.hub(1, 0, 0, 0), 0))
	game.notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	assert_null(game.pause, "online nobody can pause")
	await wait_process_frames(1)


## The full audit's G3, once the session has ended ("Everyone else left the game", "Press Enter for the menu"): there is
## nothing left to ask about, so the pad's Back leaves at once, as Enter and Start do. Run as the tree's current scene.
func test_once_the_session_has_ended_one_back_leaves() -> void:
	var game: Node2D = load("res://view/main.tscn").instantiate()
	get_tree().root.add_child(game)
	get_tree().current_scene = game
	await wait_process_frames(1)
	game._go_online("", LoopbackTransport.new(LoopbackTransport.hub(1, 0, 0, 0), 0))
	game.net._end("Everyone else left the game")
	var first: int = game.get_instance_id()
	_pad(game, JOY_BUTTON_BACK)
	await wait_process_frames(2)
	var now: Node = get_tree().current_scene
	assert_true(now != null and now.get_instance_id() != first and now.menu != null and now.net == null, "one Back: the scene again, on the menu")
	if now != null:
		now.queue_free()
	get_tree().current_scene = null
	Main._left = false
	await wait_process_frames(1)


## The full audit's NET-6. A match that stands still (the others are silent) said only "waiting" at the end of the
## corner's small line. From 30 stalled frames on, the middle of the screen says why and how to leave.
func test_a_match_that_stands_still_says_so_and_how_to_leave() -> void:
	var game := _game()
	var hub := LoopbackTransport.hub(5, 0, 0, 0)
	game._go_online("", LoopbackTransport.new(hub, 0))
	var guest := NetGame.new(Tuning.from_file(), Moves.from_file(), LoopbackTransport.new(hub, 1), Bot.think.bind(Bot.Mode.FIGHT))
	for g: NetGame in [game.net, guest]:
		g._begin(11, 0, 1, PackedInt32Array([0, 1]))
	var run := 0  # stalled ticks in a row
	var most := 0
	var wrong := PackedStringArray()
	for t in 100:
		LoopbackTransport.step(hub)
		game._physics_process(1.0 / 60.0)
		if t < 20 or t >= 80:  # the guest is silent from tick 20 to 79
			guest.tick(InputFrame.NEUTRAL)
		run = run + 1 if game.net.session.stalled else 0
		most = maxi(most, run)
		var want: String = "Waiting for the other players…\nEsc or Back: leave" if run >= 30 else ""
		if game.hud.banner != want:
			wrong.append("tick %d (stalled %d): \"%s\"" % [t, run, game.hud.banner.c_escape()])
	assert_gt(most, 40, "the silent guest stalled the match")
	assert_eq(game.net.over, "", "and nobody was dropped")
	assert_eq(wrong, PackedStringArray(), "the banner from the 30th stalled tick, gone once it runs")
	await wait_process_frames(1)  # each new match queue_free()s the stage's old layers: let them go before GUT counts orphans


## The full audit's G5. Light attack's memory (view/input_reader.gd) keeps a click as long as the sim's buffer may. An
## online match fights with the files' values, so the reader must count with them too, not with the F4 panel's.
func test_online_the_reader_keeps_a_press_as_long_as_the_online_sim() -> void:
	var game := _game()
	game.panel.bind(game.tuning)  # as F4 does when first pressed
	var row: TuningPanel.Row = game.panel._rows[&"buffer"]
	var file: int = Tuning.from_file().buffer
	game.panel._change(row, row.lo if file != row.lo else row.hi)
	assert_ne(InputReader.tuning.buffer, file, "a local fight: the panel's buffer")
	game._go_online("", LoopbackTransport.new(LoopbackTransport.hub(1, 0, 0, 0), 0))
	assert_eq(InputReader.tuning.buffer, game.net._tuning.buffer, "online: the online sim's")


## The owner (via the review): the winner's name on the results screen and the placings by name.
func test_the_results_name_the_players() -> void:
	var sim := Sim.new(2, 1, 3, null, null, PackedStringArray(["ronin", "gladiator"]))
	sim.fighters[1].lives = 0
	sim.fighters[1].state = Fighter.State.OUT
	var colours: Array[Color] = [Color.RED, Color.BLUE]
	sim.fighters[0].facing = -1
	var screen := ResultsScreen.new(sim, colours, 3, false, PackedStringArray(["Neta", "CPU"]))
	add_child_autofree(screen)
	var figs: Array = screen.find_children("*", "FramePlayer", true, false)
	assert_eq(figs[-1].warrior, "ronin")
	assert_lt(figs[-1].scale.x, 0.0, "he faces left")
	assert_between(figs[-1].scale.x / figs[0].scale.x, 1.499, 2.001, "the winner in front, twice as large as the beaten, or half as large again where his pose is too tall")
	var texts: Array = screen.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_has(texts, "RONIN WINS", "the fighter, as on Ultimate")
	assert_has(texts, "RONIN")
	assert_has(texts, "P1 Neta")
	assert_has(texts, "P2 CPU", "tagged as the HUD tags him")
	var twins := Sim.new(2, 1, 3, null, null, PackedStringArray(["ronin", "ronin"]))
	twins.fighters[1].lives = 0
	twins.fighters[1].state = Fighter.State.OUT
	var mirror := ResultsScreen.new(twins, colours, 3, false, PackedStringArray(["", "CPU"]))
	add_child_autofree(mirror)
	var mt: Array = mirror.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_has(mt, "P1 RONIN WINS", "a person by his port")
	assert_has(mt, "P2 CPU", "and the loser still listed, out of all his stocks")
	twins.fighters[0].lives = 0
	twins.fighters[0].state = Fighter.State.OUT
	twins.fighters[0].out_frame = 900
	twins.fighters[1].lives = 3
	twins.fighters[1].state = Fighter.State.IDLE
	var cpu_won := ResultsScreen.new(twins, colours, 3, false, PackedStringArray(["", "CPU"]), [false, true] as Array[bool])
	add_child_autofree(cpu_won)
	var ct: Array = cpu_won.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_has(ct, "CPU RONIN WINS", "the HUD's tag, not P2")
	assert_has(ct, "P1", "and P1's 2nd-place row after his three falls")
	sim = Sim.new(2, 1, 3)
	sim.fighters[1].lives = 0
	sim.fighters[1].state = Fighter.State.OUT
	var old := ResultsScreen.new(sim, colours, 3, false)
	add_child_autofree(old)
	assert_has(old.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text), "PLAYER 1 WINS", "no names: as before")


## Fable flow-view #1: online, one Esc or one press of the pad's bottom button on the results left the session. Esc
## now goes on to view/main.gd, which asks first; the bottom button goes to the way-back button first, and leaves on a second press.
func test_online_one_back_on_the_results_does_not_leave() -> void:
	var sim := Sim.new(2, 1, 3)
	sim.fighters[1].lives = 0
	sim.fighters[1].state = Fighter.State.OUT
	var colours: Array[Color] = [Color.RED, Color.BLUE]
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	var bottom := InputEventJoypadButton.new()
	bottom.button_index = JOY_BUTTON_A
	bottom.pressed = true
	for online: bool in [true, false]:
		var screen := ResultsScreen.new(sim, colours, 3, online)
		add_child_autofree(screen)
		screen._unlock()  # the reveal is over
		var backs: Array[int] = [0]
		screen.back.connect(func() -> void: backs[0] += 1)
		screen._input(esc)
		bottom.pressed = true
		screen._input(bottom)
		bottom.pressed = false
		screen._input(bottom)
		assert_eq(backs[0], 0 if online else 1, "online: no leave on one press" if online else "offline: Esc is back")
	await wait_process_frames(1)


## Attack audit #32: a second keyboard player takes seat P2 on the fighter select (a click on its chip here), and
## gives it back the same way.
func test_a_click_on_seat_2s_chip_makes_it_a_person() -> void:
	var game := _game()
	game.menu.local.emit()
	assert_true(game._is_cpu(1), "seat 2: the CPU")
	game.chooser.seat_toggled.emit(1)
	assert_false(game._is_cpu(1), "a person now")
	game.chooser._refresh()
	assert_false(game.chooser._cpu[1], "and the fighter select shows him")
	game.chooser.seat_toggled.emit(1)
	assert_true(game._is_cpu(1), "and back to the CPU")
	game._unplugged.append(1)  # a pad sat there and came out as he chose
	game.chooser.seat_toggled.emit(1)
	assert_true(game._is_cpu(1), "one click: the CPU's too")


## The title covers the menu waiting under it: the focus sweep stays off its focused button (a grey box had slid
## across the title's sky every 3.2 s), and comes back once the title goes.
func test_the_focus_sweep_stays_off_the_menu_under_the_title() -> void:
	var game := _game()
	game._open_title()
	await wait_physics_frames(2)
	var b: BaseButton = game.get_viewport().gui_get_focus_owner() as BaseButton
	assert_not_null(b, "the menu under the title has a focused button")
	assert_true(Tempest.FocusSweep.covered(b), "under the title")
	game.title.free()
	assert_false(Tempest.FocusSweep.covered(b), "the title gone, the sweep shows")


## The menu sounds (art/sfx): a button's press clicks, a Back button goes back, and a second play within 80 ms is
## dropped, so one press never sounds twice.
func test_menu_sounds_play_once_per_press() -> void:
	var game := _game()
	game._open_menu()
	assert_not_null(Tempest.Sound.player, "the sweep made the player")
	assert_true(ResourceLoader.exists("res://art/sfx/menu_back.ogg"), "art/sfx is committed")
	Tempest.Sound._at = -1000
	var b := Button.new()
	b.text = "Back"
	game.menu.add_child(b)
	b.pressed.emit()
	var first: int = Tempest.Sound._at
	assert_gt(first, -1000, "a press plays")
	var back: AudioStreamPlayer = Sfx._ui[(Sfx._ui_next + Sfx.UI_VOICES - 1) % Sfx.UI_VOICES] if Sfx.UI_SOUNDS else Tempest.Sound.player
	assert_eq(back.stream, load(Sfx.UI_DIR + "menu_back.ogg") if Sfx.UI_SOUNDS else Tempest.Sound._streams["back"], "Back: the back sound")
	Tempest.Sound.play("click")
	assert_eq(Tempest.Sound._at, first, "a second sound in the same press: dropped")
	var sweep: Node = Tempest.Sound.player.get_parent()  # the online gate: a press as its screen leaves the tree
	sweep.get_parent().remove_child(sweep)
	Tempest.Sound._at = -1000
	Tempest.Sound.play("click")
	assert_eq(Tempest.Sound._at, -1000, "out of the tree: silent, no error")
	sweep.free()


## Overhaul W1-13. A pad pulled in a fight kept its seat out of the CPU's hands (_unplugged) until a restart, so on the
## next fighter select nobody could pick for it.
func test_a_pulled_pad_does_not_block_the_next_pick() -> void:
	var game := _game()
	game.count = 3
	game._unplugged.assign([2])  # P3's pad came out mid-fight
	game.menu.local.emit()
	assert_true(game.chooser._cpu[2], "P3 has no device now: the CPU picks for him")


## Fable flow-view #3: pause, Change fighters, Back went on with the same fight, but the unplugged pad's seat had been
## cleared from _unplugged, so the CPU played it. Back keeps it idle.
func test_change_fighters_then_back_keeps_an_unplugged_seat_idle() -> void:
	var game := _game()
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	game.picker.chosen.emit("swamp")
	game._unplugged.assign([1])  # P2's pad came out mid-fight
	game._open_pause()
	game.pause.fighters.emit()
	game.chooser.back.emit()
	assert_eq(game._unplugged, [1] as Array[int], "still out: he stands idle")
	game._open_pause()
	game.pause.fighters.emit()
	game._unplugged.assign([0])  # P1's comes out while the select is up
	game.chooser.back.emit()
	assert_eq(game._unplugged, [0, 1] as Array[int], "the one pulled on the select stays out too")


## Fable flow-view #6: seats picked on the select and then backed out of to the menu overruled the next count change.
func test_seats_backed_out_of_do_not_overrule_the_next_restart() -> void:
	var game := _game()
	game.menu.local.emit()
	game.chooser.add_cpu()
	game.chooser.chosen.emit(game.picks.slice(0, game.count + 1))
	game.picker.back.emit()
	game.chooser.back.emit()
	assert_not_null(game.menu)
	assert_eq(game._want, 0, "the picks backed out of are gone")


## Overhaul W1-13. F6 went FIGHT -> OFF first and said nothing. It steps FIGHT, STAND, SHIELD, OFF and says which.
func test_f6_steps_fight_stand_shield_off_and_says_so() -> void:
	var game := _game()
	game._close_menu()
	for want: int in [Bot.Mode.STAND, Bot.Mode.SHIELD, Bot.Mode.OFF, Bot.Mode.FIGHT]:
		_key(game, KEY_F6)
		assert_eq(game.cpu_mode, want)
		assert_eq(game.hud._message, "CPU: " + Main.MODE_NAMES[want])


## Overhaul W1-13. With the CPU OFF, seats 3 and 4 had no device and no CPU, so 3 fighters and no pads could never
## finish the fighter select. A seat with no device stays a (standing) CPU; keyboard 2's seat is still a person.
func test_three_fighters_and_no_pads_can_finish_the_fighter_select_with_the_cpu_off() -> void:
	var game := _game()
	game.cpu_mode = Bot.Mode.OFF
	game.count = 3
	game.menu.local.emit()
	assert_eq(game.chooser._cpu, [false, false, true], "P2 on keyboard 2, P3 the CPU")
	game.chooser.picked[0] = true
	game.chooser.picked[1] = true
	assert_true(game.chooser.all_ready(), "the two people pick, and the select can finish")


## Overhaul W1-13 (PLAN perf row): after a hitch Godot ran up to 8 physics steps in one frame, so the offline fight
## fast-forwarded. The project's setting is 2; online, NetGame keeps its own cap (net/net_game.gd CATCH_UP), also 2.
func test_offline_catch_up_is_2_steps_a_frame() -> void:
	assert_eq(ProjectSettings.get_setting("physics/common/max_physics_steps_per_frame"), 2)
	assert_eq(Engine.max_physics_steps_per_frame, 2, "no session open: the project's")
	var game := _game()
	game._go_online("", LoopbackTransport.new(LoopbackTransport.hub(1, 0, 0, 0), 0))
	assert_eq(Engine.max_physics_steps_per_frame, NetGame.CATCH_UP, "online: the session's")


## Overhaul W1-13. The charge tremble ran on the engine's clock, so a fighter held in a smash charge kept trembling
## under F2's freeze. On the sim's clock he holds still.
func test_the_charge_tremble_holds_still_while_paused() -> void:
	var game := _game()
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	game.picker.chosen.emit("swamp")
	_key(game, KEY_F2)
	var f: Fighter = game.sim.fighters[0]
	f.state = Fighter.State.ATTACK
	f.move = Moves.NAMES.find("fsmash")
	f.charge = 1
	f.state_frame = f._moves.get_move(f.move).charge
	assert_true(f.charging(), "held in the charge")
	var seen := {}
	for k in 4:
		await wait_physics_frames(1)  # the engine's clock moves on; the frozen sim's does not
		seen[game.frames[0].position.x] = true
	assert_true(game.frames[0].visible, "drawn from his strips")
	assert_eq(seen.size(), 1, "one place while paused: %s" % [seen.keys()])


## Overhaul W1-13 (N16, N17). Online a win can be a guess the next packets take back; the results opened on it. They
## wait for decided(). Offline they open as before.
func test_an_online_win_not_yet_decided_never_opens_the_results() -> void:
	var game := _game()
	var hub := LoopbackTransport.hub(5, 0, 0, 0)
	game._go_online("", LoopbackTransport.new(hub, 0))
	var guest := NetGame.new(Tuning.from_file(), Moves.from_file(), LoopbackTransport.new(hub, 1), Bot.think.bind(Bot.Mode.FIGHT))
	for g: NetGame in [game.net, guest]:
		g._begin(11, 0, 1, PackedInt32Array([0, 1]))
	for t in 70:
		LoopbackTransport.step(hub)
		game._physics_process(1.0 / 60.0)
		guest.tick(InputFrame.NEUTRAL)
	game.sim.fighters[1].lives = 0  # a guess: no confirmed frame has it
	game._won_at = game.sim.frame - Main.RESULTS_AT  # and its GAME beat is over
	game._show_results()
	assert_false(game.net.session.decided())
	assert_null(game.results, "a guessed win: no results")
	game.sim.fighters[1].lives = 1  # the rollback takes it back
	game._show_results()
	assert_null(game.results)
	var local := _game()
	local.menu.local.emit()
	local.chooser.chosen.emit(local.picks.slice(0, local.count))
	local.picker.chosen.emit("swamp")
	local.sim.fighters[1].lives = 0
	_tick(local, Main.RESULTS_AT)
	assert_null(local.results, "the GAME beat first (decision 46)")
	assert_eq(local.hud.game_age, Main.RESULTS_AT - 1, "the HUD's beat counts from the win")
	_tick(local)
	assert_not_null(local.results, "offline: the results 150 frames after the win")
	await wait_process_frames(1)  # each new match queue_free()s the stage's old layers: let them go before GUT counts orphans


## Overhaul W1-13 (streams 11 and 19). Online, the hits a rollback shows never happened leave the screen: main.gd
## hands the session's withdrawn keys to the effects every tick.
func test_online_a_withdrawn_hit_leaves_the_effects() -> void:
	var game := _game()
	var hub := LoopbackTransport.hub(5, 0, 0, 0)
	game._go_online("", LoopbackTransport.new(hub, 0))
	var guest := NetGame.new(Tuning.from_file(), Moves.from_file(), LoopbackTransport.new(hub, 1), Bot.think.bind(Bot.Mode.FIGHT))
	for g: NetGame in [game.net, guest]:
		g._begin(11, 0, 1, PackedInt32Array([0, 1]))
	LoopbackTransport.step(hub)
	game._physics_process(1.0 / 60.0)  # main.gd takes the match's sim
	var hit: Array[Dictionary] = [{"type": "hit", "target": 1, "x": 0, "y": 0, "damage": 40, "kb": 80, "key": "guessed", "f": game.sim.frame}]
	game.effects.step(hit, [], game.sim.frame)
	assert_true(game.effects._fx.any(func(x: Dictionary) -> bool: return x.key == "guessed"), "the guessed hit's spark")
	game.net.session._withdrawn.append("guessed")  # what a rollback that took the hit back leaves
	game._physics_process(1.0 / 60.0)
	assert_false(game.effects._fx.any(func(x: Dictionary) -> bool: return x.key == "guessed"), "gone the next tick")
	await wait_process_frames(1)


## Online the finishing blow is rolled from the blow as it truly was, never from this screen's guess of it (net/rollback.gd take_blows()).
func test_online_the_finishing_blow_takes_no_guess() -> void:
	var game := _game()
	var hub := LoopbackTransport.hub(5, 0, 0, 0)
	game._go_online("", LoopbackTransport.new(hub, 0))
	var guest := NetGame.new(Tuning.from_file(), Moves.from_file(), LoopbackTransport.new(hub, 1), Bot.think.bind(Bot.Mode.FIGHT))
	for g: NetGame in [game.net, guest]:
		g._begin(11, 0, 1, PackedInt32Array([0, 1]))
	LoopbackTransport.step(hub)
	game._physics_process(1.0 / 60.0)
	var hit := {"type": "hit", "attacker": 0, "target": 1, "x": 500, "y": 500, "part": 0, "damage": 9000, "kb": 80, "angle": 4500, "hitlag": 6,
		"tumble": true, "move": 0, "n": 1, "tags": PackedStringArray(), "f": -1, "key": "guessed"}
	var truly: Dictionary = hit.merged({"x": 537}, true)
	Finisher.force = true
	for from: String in ["the guess", "the truth"]:
		if from == "the guess":
			game.net.session._events.append(hit)
		else:
			game.net.session._blows.push_front(truly)
		game.net.session._states[0][Sim.HEADER + Fighter.FIELDS.size() + Fighter.FIELDS.find(&"lives")] = 1  # his last life, as the state right after the blow has it
		game.effects.names = PackedStringArray(["knight", "huscarl"])
		var at: int = game.sim.frame
		game._physics_process(1.0 / 60.0)
		assert_eq(game.sim.frame, at + 1, "it stepped")
		assert_eq(game.finisher._due.get(1, {}).get("seed"), null if from == "the guess" else Finisher._seed(truly, game.sim), from)
	Finisher.force = false
	await wait_process_frames(1)


## Stamina online: till the last blow is sure both stay as last drawn. No empty place, no victory pose that the finishing blow takes back.
func test_online_the_last_blow_of_stamina_waits_to_be_sure() -> void:
	var game := _game()
	var hub := LoopbackTransport.hub(5, 0, 0, 0)
	game._go_online("", LoopbackTransport.new(hub, 0))
	var guest := NetGame.new(Tuning.from_file(), Moves.from_file(), LoopbackTransport.new(hub, 1), Bot.think.bind(Bot.Mode.FIGHT))
	for g: NetGame in [game.net, guest]:
		g._begin(11, 0, 1, PackedInt32Array([0, 1]))
	LoopbackTransport.step(hub)
	_tick(game)
	var sim: Sim = game.sim
	var session: Rollback = game.net.session
	sim.rules.mode = MatchRules.Mode.STAMINA
	for f in sim.fighters:
		f.lives = 1
		f.ground = 0
		f.y = sim.stage.floor_y
		f.state = Fighter.State.IDLE
	_tick(game)
	var before: Array = [game.frames[0].shown[0], game.frames[1].visible]
	assert_true(before[1], "both are drawn")
	sim.fighters[1].percent = sim.rules.hp * 1000
	_tick(game, 2)
	assert_eq([sim.winner(), sim.fighters[1].state, session.decided()], [0, Fighter.State.OUT, false], "a win that is only guessed")
	assert_eq([game.frames[0].shown[0], game.frames[1].visible], before, "as last drawn")
	session._known[1] = sim.frame - 1
	_tick(game, 2)
	assert_true(session.decided())
	assert_eq([game.frames[0].shown[0], game.frames[1].visible], ["victory", false], "now it stands")
	await wait_process_frames(1)


## Overhaul W1-13. The frame time (and an alarm past 1/60 s) is on the F1 overlay, which overlay=1 opens; off by default.
func test_the_frame_time_is_on_the_overlay_and_off_by_default() -> void:
	var game := _game()
	_tick(game)
	assert_false(game.overlay_on, "off by default")
	assert_eq(game.hud.overlay, PackedStringArray(), "no overlay text")
	game.overlay_on = true  # what overlay=1 or F1 does
	_tick(game)
	var re := RegEx.create_from_string("^frame time \\d+\\.\\d ms")
	assert_true(Array(game.hud.overlay).any(func(l: String) -> bool: return re.search(l) != null), "a number: %s" % [game.hud.overlay])


## Stream 14 kept a CPU's fighter when the select reopens, and main.gd started every pick as the Knight, so a CPU
## was always the Knight the first time. A CPU seat nobody has picked for yet starts on Random.
func test_a_cpu_seat_never_picked_for_starts_on_random() -> void:
	var game := _game()
	assert_eq(game._start_picks().slice(0, 2), PackedStringArray(["knight", FighterSelect.RANDOM]), "P1 a person, P2 the CPU")
	game.menu.local.emit()
	game.chooser.chosen.emit(PackedStringArray(["huscarl", "huscarl"]))
	assert_eq(game._start_picks().slice(0, 3), PackedStringArray(["huscarl", "huscarl", FighterSelect.RANDOM]), "picked for: kept; P3 never was")

## A local match starts with the sim's countdown (decision 45), which outlasts the fight's veil (view/transition.gd).
func test_a_new_match_starts_with_the_countdown() -> void:
	var game := _game()
	game._restart()
	assert_eq(game.sim.start_left, Sim.START_COUNT)
	assert_gt(Sim.START_COUNT - Sim.GO_FRAMES, Tempest.Motion.COVER, "locked past the tempest")


## The double jump's flip starts on the tick his jump is spent, not whenever AIR is re-entered on the rise with none
## left (an aerial or an air dodge ending while he still rises).
func test_the_double_jump_flip_plays_only_on_the_jump() -> void:
	var game := _game()
	var f: Fighter = game.sim.fighters[0]
	var S := Fighter.State
	f.state = S.AIR
	f.vy = -100
	f.jumps_left = 1
	assert_eq(game._anim(0, f)[0], "jump")
	f.jumps_left = 0
	assert_eq(game._anim(0, f)[0], "double_jump", "the jump spent")
	assert_eq(game._anim(0, f)[0], "double_jump", "and on while he rises")
	f.state = S.AIR_ATTACK
	f.move = Moves.id_of("nair")
	game._anim(0, f)
	f.state = S.AIR
	assert_ne(game._anim(0, f)[0], "double_jump", "AIR again, still rising: no second flip")


## Decision 46: Enter in the GAME beat does nothing for its first 60 frames (no rematch, no results), then brings the
## results at once; the results never come before that or frame 150 without it.
func test_enter_in_the_game_beat_waits_then_brings_the_results() -> void:
	var game := _game()
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	game.picker.chosen.emit("swamp")
	game.sim.fighters[1].lives = 0
	_tick(game, Main.SKIP_FROM)
	_key(game, KEY_ENTER)
	_tick(game)
	assert_ne(game.sim.winner(), -1, "no rematch in the beat")
	assert_null(game.results, "and no results before 60 frames")
	assert_false(game._skip)
	_key(game, KEY_ENTER)
	_tick(game)
	assert_not_null(game.results, "60 frames on: the results now")
	await wait_process_frames(1)


## Decision 123: with two CPUs each is numbered in seat order among the CPUs (QA style #10); one CPU is just "CPU".
func test_two_cpus_are_told_apart() -> void:
	var game := _game()
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	game.picker.chosen.emit("swamp")
	_tick(game)
	assert_eq(game.hud.tags[1], "CPU", "one CPU")
	game.count = 3
	game._restart()
	_tick(game)
	assert_eq(game.hud.tags.slice(1), PackedStringArray(["CPU 1", "CPU 2"]))
	assert_string_contains(game.hud.labels[2], "CPU 2")
	await wait_process_frames(1)


## Menus-music review #1: adding a CPU seat on the select changed count while the old sim lived on behind it, so every
## frame indexed a fighter that was not there. The seats wait for the picks; the next match has them.
func test_adding_a_cpu_seat_leaves_the_fight_behind_whole() -> void:
	var game := _game()
	game.menu.local.emit()
	var before: int = game.sim.fighters.size()
	game.chooser.add_cpu()
	_tick(game, 3)
	assert_eq(game.count, game.sim.fighters.size(), "count follows the sim, not the select")
	game.chooser.chosen.emit(game.picks.slice(0, before + 1))
	game.picker.chosen.emit("swamp")
	assert_eq([game.count, game.sim.fighters.size()], [before + 1, before + 1], "the next match has the new seat")


## Menus-music review #3: pause, Change fighters, then Back ended the fight with no question. Back is the pause again.
func test_change_fighters_then_back_returns_to_the_pause() -> void:
	var game := _game()
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	game.picker.chosen.emit("swamp")
	_tick(game, 5)
	game._open_pause()
	var frame: int = game.sim.frame
	game.pause.fighters.emit()
	game.chooser.back.emit()
	assert_not_null(game.pause, "the pause panel again")
	assert_null(game.menu, "not the main menu")
	assert_eq(game.sim.frame, frame, "the same fight")


## Pause, Change fighters, then the button "choose a stage" went straight into the same map. It is the stage select now, the map marked;
## and back out of there all the way is still the paused fight, as it was.
func test_change_fighters_from_the_pause_goes_on_to_the_stage_select() -> void:
	var game := _game()
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	game.picker.chosen.emit("swamp")
	_tick(game, 5)
	game._open_pause()
	var frame: int = game.sim.frame
	var was: PackedStringArray = game.picks.duplicate()
	var other: PackedStringArray = was.slice(0, game.count)
	other[0] = "huscarl" if other[0] != "huscarl" else "knight"
	game.pause.fighters.emit()
	game.chooser.chosen.emit(other)
	assert_not_null(game.picker, "the stage select, as the button says")
	assert_eq(game.picker._ids[game.picker.cursor], "swamp", "this map is marked")
	InputReader.seats.assign([10, 11, -1, -1])
	game._pad_join(12)
	assert_eq([game.count, game.sim.frame], [2, frame], "a third pad's press there does not throw the paused fight away")
	InputReader.leave(12)
	game.picker.back.emit()
	game._pad_join(12)
	assert_eq([game.count, game.sim.frame], [2, frame], "nor on the fighter select behind it")
	InputReader.leave(12)
	game._joining = 0
	game.chooser.back.emit()
	assert_not_null(game.pause, "back twice: the pause")
	assert_eq([game.picks, game.sim.frame], [was, frame], "and the same fight")
	game.pause.fighters.emit()
	game.chooser.chosen.emit(other)
	game.picker.chosen.emit("swamp")
	assert_eq([game.stage_id, game.picks[0], game.pause, game.paused], ["swamp", other[0], null, false], "one more press: the same map, the new fighters")


## There the first Enter only put the chip down on the fighter one had, which looked like nothing: the second one went on.
## With nothing changed one press goes on, on the keys and on a pad's Attack and Start; two players press once each.
func test_from_the_pause_the_first_press_goes_on_with_the_same_fighters() -> void:
	const ATTACK := InputFrame.NEUTRAL | InputFrame.ATTACK
	var enter := InputEventKey.new()
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	var start := InputEventJoypadButton.new()
	start.device = 10
	start.button_index = JOY_BUTTON_START
	start.pressed = true
	for how: String in ["enter", "attack", "start", "two", "changed"]:
		InputReader.seats.assign([-1, 11, -1, -1, -1, -1, -1, -1] if how == "two" else ([-1, -1, -1, -1, -1, -1, -1, -1] if how in ["enter", "changed"] else [10, -1, -1, -1, -1, -1, -1, -1]))
		var game := _game()
		game.menu.local.emit()
		game.chooser.chosen.emit(game.picks.slice(0, game.count))
		game.picker.chosen.emit("swamp")
		game._open_pause()
		game.pause.fighters.emit()
		var c: FighterSelect = game.chooser
		assert_eq(c._cpu.slice(0, 2), [false, how != "two"] as Array[bool], how)
		if how == "changed":
			c.step(0, 1, 0)
		assert_eq(c.hint_rows()[1][1], "drop" if how in ["two", "changed"] else "choose a stage", how + ": the button says what it does")
		if how == "attack":
			c.feed(0, InputFrame.NEUTRAL)
			c.feed(0, ATTACK)
		else:
			c._input(start if how == "start" else enter)
		if how == "two":
			assert_null(game.picker, "player 2 has not said yes")
			c.feed(1, InputFrame.NEUTRAL)
			c.feed(1, ATTACK)
		if how == "changed":
			assert_null(game.picker, "another fighter: his colour can still be picked")
			c._input(enter)
		assert_not_null(game.picker, how + ": the stage select")


## Menus-music review #4: the stocks picked were lost on Back to the fighter select and forward again.
func test_the_stocks_picked_survive_a_step_back() -> void:
	var game := _game()
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	game.picker.add_stocks(2)
	var stocks: int = game.picker.stocks
	game.picker.back.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	assert_eq(game.picker.stocks, stocks, "kept")


## Play audit #3: Esc or the pad's Back right after the last KO went to the stage select, skipping the GAME beat and
## the results. They wait for the results now; from there Esc still goes on to the stage select.
func test_esc_or_back_in_the_game_beat_waits_for_the_results() -> void:
	var game := _game()
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	game.picker.chosen.emit("swamp")
	game.sim.fighters[1].lives = 0
	_tick(game, 5)
	_key(game, KEY_ESCAPE)
	_pad(game, JOY_BUTTON_BACK)
	assert_null(game.picker, "no stage select in the GAME beat")
	_tick(game, Main.RESULTS_AT)
	assert_not_null(game.results, "the results come")
	_key(game, KEY_ESCAPE)
	assert_not_null(game.picker, "and Esc from them: the stage select")
	await wait_process_frames(1)


## Style audit #5: F2's freeze, the period's step, the F4 panel and the online ping line are the developer's. An
## exported release build (Hud.dev false) has none of them; the hint leaves them out too.
func test_a_release_build_has_no_dev_keys_and_no_ping_line() -> void:
	Hud.dev = false
	var game := _game()
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	game.picker.chosen.emit("swamp")
	for code: Key in [KEY_F2, KEY_PERIOD, KEY_F4]:
		_key(game, code)
	assert_eq([game.paused, game.panel.visible], [false, false], "no freeze, no step, no tuning panel")
	var hub := LoopbackTransport.hub(2, 0, 0, 0)
	game._go_online("", LoopbackTransport.new(hub, 0))
	var guest := NetGame.new(Tuning.from_file(), Moves.from_file(), LoopbackTransport.new(hub, 1), Bot.think.bind(Bot.Mode.FIGHT))
	for g: NetGame in [game.net, guest]:
		g._begin(11, 0, 1, PackedInt32Array([0, 1]))
	for t in 3:
		LoopbackTransport.step(hub)
		game._physics_process(1.0 / 60.0)
		guest.tick(InputFrame.NEUTRAL)
	assert_eq(game.hud.corner, "Room code:  " + game.net.net.code, "the room's code stays up in the match, and no ping line")
	Hud.dev = true
	game._physics_process(1.0 / 60.0)
	assert_string_contains(game.hud.corner, "ping", "a debug build keeps it")
	assert_false(Hud.DEBUG_KEYS.replace(Hud.DEV_KEYS, "").contains("F4"), "the release hint has no F4")
	await wait_process_frames(1)


## Back from a screen of the menu's own, the menu stands on the line that opened it.
func test_the_menu_comes_back_on_the_line_it_was_left_by() -> void:
	var game := _game()
	for line: Array in [["Controls and sound", "controls"], ["How to play", "guide"], ["Credits", "credits"]]:
		game._open_menu()
		for b: Button in game.menu.find_children("*", "Button", true, false):
			if b.text == line[0]:
				b.pressed.emit()
		game.get(line[1]).back.emit()
		await wait_process_frames(2)
		var on := get_viewport().gui_get_focus_owner() as Button
		assert_eq(on.text if on != null else "", line[0])


## Play audit #14: Esc on the main menu did nothing; it goes back to the title now.
func test_esc_on_the_menu_goes_back_to_the_title() -> void:
	var game := _game()
	game._open_menu()
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	game.menu._input(esc)
	assert_not_null(game.title, "the title again")
	await wait_process_frames(1)


## One on one, the friend dropping ended the room. Now the host is back in his lobby (NetGame._to_lobby): behind it is
## a fresh fight, not the stopped match or its results, and the banner is the lobby's again.
func test_the_host_left_alone_is_back_in_his_lobby_over_a_fresh_fight() -> void:
	var game := _game()
	var hub := LoopbackTransport.hub(5, 0, 0, 0)
	game._go_online("", LoopbackTransport.new(hub, 0))
	var friend := LoopbackTransport.new(hub, 1)
	_key(game, KEY_F8)
	assert_not_null(game.controls)
	game.net._begin(11, 0, 1, PackedInt32Array([0, 1]))
	_tick(game, 2)
	assert_null(game.controls, "the match closes F8's screen: he would stand still behind it")
	var fought: Sim = game.sim
	assert_eq(fought, game.net.session.sim, "the match is on screen")
	friend.close()  # his tab is gone
	_tick(game, 3)
	assert_eq([game.net.session, game.net.over], [null, ""], "the room lives, in the lobby")
	assert_true(game.sim != fought and game.sim.start_left == Sim.START_COUNT, "a fresh fight behind it")
	assert_null(game.versus, "no splash left over")
	assert_string_contains(game.hud.banner, "Waiting for a friend to join...")
	assert_eq(game.hud._message, "Nobody else is left: the room is open again, same code")


## The desync ending was written for developers ("DESYNC at frame 1230 (mine ..., theirs ...)") and its report went
## to the browser's console only. It says what happened, and C copies the report.
func test_a_desync_ends_in_plain_words_and_c_copies_the_report() -> void:
	var game := _game()
	var hub := LoopbackTransport.hub(5, 0, 0, 0)
	game._go_online("", LoopbackTransport.new(hub, 0))
	LoopbackTransport.new(hub, 1)
	game.net._begin(11, 0, 1, PackedInt32Array([0, 1]))
	_tick(game, 2)
	game.net.session.desync = {"frame": 1, "mine": 2, "theirs": 3, "peer": 1}
	_tick(game)
	assert_eq(game.net.over, "The two games fell out of step, so the match was stopped.\nPress C to copy a report")
	_key(game, KEY_C)
	assert_string_contains(game.hud._message, "Report copied")


## Swarm, menus #1: a third or fourth pad that joined while the fighter select was up got no seat on it (the select's
## seats were fixed when it opened), and the fight started without it.
func test_a_pad_that_joins_on_the_fighter_select_gets_a_seat_and_a_fighter() -> void:
	Main.human_seats.clear()  # static: another test may have made seat 2 a person
	var game := _game()
	game.menu.local.emit()
	assert_eq(game.chooser._cpu.size(), 2)
	InputReader.seats.assign([-1, -1, 7, -1])  # as _pad_join seats a third pad
	game.chooser._refresh()
	assert_eq(game.chooser._cpu, [false, true, false] as Array[bool], "seat 3 is on the select, a person's")
	game.chooser.chosen.emit(game.picks.slice(0, 3))
	game.picker.chosen.emit("swamp")
	assert_eq(game.sim.fighters.size(), 3, "and he fights")
	await wait_process_frames(1)


## Swarm, menus #13: a pad-only seat whose pad came out on the select could never pick, so the select could never be
## confirmed, and the seat could not be taken away. It is the CPU's now, which can.
func test_a_pad_pulled_on_the_fighter_select_leaves_a_cpu_seat() -> void:
	Main.human_seats.clear()
	var game := _game()
	InputReader.seats.assign([-1, -1, 7, -1])
	game.count = 3
	game._restart()  # as _pad_join does: the fight behind the menu has three fighters too
	game.menu.local.emit()
	assert_false(game.chooser._cpu[2], "P3 on his pad")
	game._on_pad(7, false)
	game.chooser._refresh()
	assert_true(game.chooser._cpu[2] and game.chooser.can_remove(2), "his pad is out: the CPU's seat, which can go")
	game.chooser.picked[0] = true
	assert_true(game.chooser.all_ready(), "and the select can end")
	await wait_process_frames(1)


## Swarm, menus #14 and #26: in an exported release F3 (the paper doll), F5 (reload and restart) and, mid-fight, F7
## (one more fighter and a restart) did their work for any player who touched them, with no question.
func test_a_release_build_keeps_f3_f5_and_mid_fight_f7_from_players() -> void:
	Hud.dev = false
	var game := _game()
	game._close_menu()  # the fight at once
	var fight: Sim = game.sim
	for code: Key in [KEY_F3, KEY_F5, KEY_F7]:
		_key(game, code)
	assert_eq([game.use_doll, game.sim == fight, game.count], [false, true, 2], "nothing changed")
	game.sim.fighters[1].lives = 0
	_tick(game, 3)
	_key(game, KEY_F7)
	assert_eq(game.count, 3, "after the win F7 still adds a fighter: nothing is lost by it")
	assert_false(Hud.DEBUG_KEYS.replace(Hud.DEV_KEYS, "").contains("F5"), "and the release hint names neither")
	await wait_process_frames(1)


## Swarm, menus #15: the fighters, the stocks and the stage were back at the defaults after leaving an online room
## (the scene loads again) and at every start. They are kept in a file; a file that makes no sense changes nothing.
func test_the_last_picks_stocks_and_stage_are_kept() -> void:
	Main.last_path = "user://test_last_%d.json" % OS.get_process_id()
	var known: PackedStringArray = Sim.fighter_list()
	var game := _game()
	game.menu.local.emit()
	game.chooser.chosen.emit(PackedStringArray([known[1], known[0]]))
	game.picker.stocks = 5
	game.picker.chosen.emit("fjord")
	var again := _game()  # the scene loaded again, or the next run
	assert_eq([again.picks[0], again.picks[1], again.lives_arg, again.stage_id], [known[1], known[0], 5, "fjord"])
	var file := FileAccess.open(Main.last_path, FileAccess.WRITE)
	file.store_string('{"picks": ["jaguar", "gladiator", "monk", "hoplite"]}')
	file.close()
	assert_eq(_game().picks.slice(0, 4), PackedStringArray(["jaguar", "huscarl", "monk", "medjay"]), "who left the roster takes no other along")
	file = FileAccess.open(Main.last_path, FileAccess.WRITE)
	file.store_string('{"picks": ["nobody", "x", "y", "z"], "lives": 2.5, "stage": "the moon"}')
	file.close()
	var third := _game()
	assert_eq([third.picks[0], third.lives_arg, third.stage_id], ["knight", 0, StageView.IDS[0]], "a bad file: the defaults")
	await wait_process_frames(1)


## Swarm, menus #16 (ENHANCEMENTS 10): a local fight ran on when the window lost focus. It pauses; not just after F11,
## whose change of window mode can blink the focus.
func test_a_local_fight_pauses_when_the_window_loses_focus() -> void:
	var game := _game()
	game._notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	assert_null(game.pause, "the menu is up: nothing to pause")
	game._close_menu()
	game._f11_at = Engine.get_physics_frames()
	game._notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	assert_null(game.pause, "F11 just now: its own blink does not pause")
	game._f11_at = -99
	game._notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	assert_not_null(game.pause, "the fight is paused")
	await wait_process_frames(1)


## Swarm, menus #9: the lobby named no way out, and told a pad player to press Enter.
func test_the_lobby_says_how_to_leave() -> void:
	var game := _game()
	game._go_online("", LoopbackTransport.new(LoopbackTransport.hub(1, 0, 0, 0), 0))
	_tick(game, 2)
	assert_eq([game.net.net.me, game.net.session], [0, null], "the host, in the lobby")
	assert_string_contains(game.hud.banner, "Esc or Back: leave")
	assert_true(game.hud.lobby, "no damage cards of a fight nobody picked")
	assert_eq(game.hud.banner.find("Press Enter"), -1, "Enter is not the only way to start")
	await wait_process_frames(1)


## Swarm, menus #11: after a local match the results offer the fighter select too, not only by way of the stage select.
func test_the_results_offer_change_fighters_offline() -> void:
	var game := _game()
	game._close_menu()
	game.sim.fighters[1].lives = 0
	_tick(game, 5 + Main.RESULTS_AT)
	assert_not_null(game.results, "the results")
	assert_eq(game.results._buttons.size(), 5, "Rematch, Stages, Change fighters, Menu, Details")
	assert_eq(game.results._buttons[0].text, "Rematch", "Rematch is still first")
	var old: Sim = game.sim
	game.results._unlock()
	for k in [1, 2, 3, 4]:
		game.results._buttons[k].grab_focus()
		_key(game, KEY_ENTER)
		assert_eq(game.sim, old, "Enter on %s is no rematch" % game.results._buttons[k].text)
	game.results.fighters.emit()
	assert_not_null(game.chooser, "the fighter select")
	await wait_process_frames(1)


## The owner: "It sucks that there's not a way to change the map after your game is over in the online mode." Whoever is
## in charge picks another one over the results; the rematch is on it for both, with the same fighters and rules.
func test_the_host_changes_the_map_after_an_online_match() -> void:
	var game := _game()
	var hub := LoopbackTransport.hub(5, 0, 0, 0)
	game._go_online("", LoopbackTransport.new(hub, 0))
	game.net.lives = 1
	var guest := NetGame.new(Tuning.from_file(), Moves.from_file(), LoopbackTransport.new(hub, 1), Bot.think.bind(Bot.Mode.FIGHT))
	var run := func(until: Callable, most: int) -> void:
		for t in most:
			if until.call():
				return
			LoopbackTransport.step(hub)
			game._process(1.0 / 60.0)
			game._physics_process(1.0 / 60.0)
			guest.tick(InputFrame.pack(0, 127, 0) if guest.session != null and not guest.session.decided() else InputFrame.NEUTRAL)  # he walks off the edge
	run.call(game.net.can_start, 3000)
	game._confirm()
	run.call(func() -> bool: return game.net.session != null, 3000)
	game.net.rated.mmr = {0: 1500, 1: 1500}  # both have an account: Ranked is offered too
	game.match_over.connect(func(_summary: Dictionary) -> void:
		if not ResultsScreen.more.any(func(one: Array) -> bool: return one[0] == "Save replay"):  # no file is written in a test
			ResultsScreen.more.append(["Save replay", func() -> void: pass]))
	run.call(func() -> bool: return game.results != null, 3000)
	assert_not_null(game.results, "the guest fell")
	if game.results == null:
		return
	run.call(func() -> bool: return false, 5)
	var old: Rollback = game.net.session
	var was: String = game.stage_id
	assert_true(game.results._maps.visible, "he is the host")
	assert_eq([game.results._maps.text, game.results._maps.get_index()], ["Change map", 1], "beside Rematch")
	var row: HBoxContainer = game.results._maps.get_parent()
	var words: Array = row.get_children().map(func(b: Button) -> String: return b.text)
	assert_true("Ranked" in words and "Save replay" in words and "Players" in words, "one does not push the other out: %s" % [words])
	game.results.pick_map(false)
	game.results.pick_map(true)
	assert_lte(row.position.x + row.get_combined_minimum_size().x, ResultsScreen.ROW_END, "the row ends on the screen, Save replay, Ranked and Players too")
	assert_false(guest.in_charge(), "the guest gets no button")
	game.results._unlock()
	assert_eq(game.results._buttons[0].get_node(game.results._buttons[0].focus_neighbor_right), game.results._maps, "a pad gets there")
	game.results.pick_map(false)
	assert_eq(game.results._buttons[0].get_node(game.results._buttons[0].focus_neighbor_right), game.results._buttons[2], "and past it where it is not")
	game.results.maps.emit()
	run.call(func() -> bool: return false, 5)
	assert_not_null(game.picker)
	assert_true(game.results != null and not game.results.visible, "the results wait behind it")
	assert_string_contains(guest.choice_line(), "P1 is picking the map")
	guest.confirm()
	run.call(func() -> bool: return false, 40)
	assert_eq(game.net.session, old, "the rematch waits for him")
	var here: NetGame = game.net
	game.net = null
	game._look_at(game.results, -1)  # the connection is gone, the button still stands
	game.net = here
	assert_string_contains(game._hurry.text, "the match starts in")
	game.picker.back.emit()
	assert_null(game.picker, "back: the results")
	game.results.maps.emit()
	var his: Rollback = guest.session
	var next: String = "temple" if was != "temple" else "castle"
	game.picker.cursor = game.picker._ids.find(next)
	game.picker.toggle_platforms()
	var thin: bool = game.picker.platforms
	game.picker.confirm()
	assert_null(game.picker)
	run.call(func() -> bool: return game.sim != old.sim and guest.session != his and guest.session.sim.frame > 5, 3000)
	assert_eq([game.stage_id, guest.stage_id, game.sim.stage.id, guest.session.sim.stage.id], [next, next, next, next], "both fight on the new map")
	assert_null(game.results, "the fight is on")
	assert_eq([game.sim.fighter_names, game.sim.rules.lives], [guest.session.sim.fighter_names, 1], "the same fighters and rules")
	assert_eq([game.sim.rules.platforms, guest.session.sim.rules.platforms], [thin, thin], "with the platforms picked there")
	await wait_process_frames(1)


## The owner: "change characters at the end of an online match". Change fighter opens the select for his own seat, over
## the results; the friend's rematch waits for him, and starts by itself with what he took.
func test_a_player_changes_his_fighter_after_an_online_match() -> void:
	var game := _game()
	var hub := LoopbackTransport.hub(5, 0, 0, 0)
	game._go_online("", LoopbackTransport.new(hub, 0))
	game.net.lives = 1
	var guest := NetGame.new(Tuning.from_file(), Moves.from_file(), LoopbackTransport.new(hub, 1), Bot.think.bind(Bot.Mode.FIGHT))
	var run := func(until: Callable, most: int) -> void:
		for t in most:
			if until.call():
				return
			LoopbackTransport.step(hub)
			game._process(1.0 / 60.0)
			game._physics_process(1.0 / 60.0)
			guest.tick(InputFrame.pack(0, 127, 0) if guest.session != null and not guest.session.decided() else InputFrame.NEUTRAL)  # he walks off the edge
	run.call(game.net.can_start, 3000)
	game._confirm()
	run.call(func() -> bool: return game.results != null, 3000)
	assert_not_null(game.results, "the guest fell")
	if game.results == null:
		return
	var old: Rollback = game.net.session
	var told: Array[int] = [0]
	game.match_over.connect(func(_s: Dictionary) -> void: told[0] += 1)
	assert_eq(game.results._buttons[2].text, "Change fighter")
	assert_eq(game.results._buttons[2].get_index(), 2, "right beside Again and Change map")
	game.results._unlock()
	game.results._buttons[2].grab_focus()
	_key(game, KEY_ENTER)  # the press; the button itself acts as the key comes up
	run.call(func() -> bool: return false, 5)
	assert_eq([game.net.hurry(), guest.hurry()], [0, 0], "Enter on Change fighter asks nobody for a rematch")
	game.results.fighters.emit()
	assert_true(game.chooser.online, "his own seat only")
	run.call(func() -> bool: return false, 5)
	assert_false(game.results.visible, "behind the select")
	assert_string_contains(guest.choice_line(), "P1 is choosing a fighter")
	guest.confirm()
	run.call(func() -> bool: return false, 40)
	assert_eq(game.net.session, old, "the rematch waits")
	assert_string_contains(game._hurry.text, "the match starts in")
	assert_string_contains(guest.choice_line(), "s at most")
	var height: float = game.results._buttons[0].global_position.y
	_pad(game, JOY_BUTTON_START)
	assert_eq(game.net.session, old, "a pad's Start starts nothing under the select")
	game.chooser.back.emit()
	assert_null(game.chooser)
	guest.choose(true)  # keeps the room waiting, to look at the results
	game.net._choosing[1] = true
	run.call(func() -> bool: return false, 5)
	assert_true(game.results != null and game.results.visible, "back: the same results")
	assert_eq(told[0], 0, "and the match is not told twice")
	assert_string_contains(game.results.line.text, "P2 is choosing a fighter")
	assert_eq(game.results._buttons[0].global_position.y, height, "the line does not push the buttons")
	game.results.visible = false
	game.results._unlock()  # the reveal is over
	game.get_viewport().gui_release_focus()
	game.results.visible = true
	assert_eq(game.get_viewport().gui_get_focus_owner(), game.results._buttons[0], "Again has the focus, for the pad")
	game.results.fighters.emit()
	game.chooser.chosen.emit(PackedStringArray(["shinobi"]))
	guest.choose(false)
	run.call(func() -> bool: return game.net.session != old and guest.session != null and guest.session.sim.frame > 5, 3000)
	assert_eq(game.sim.fighter_names, PackedStringArray(["shinobi", "knight"]), "the rematch started by itself")
	assert_eq(guest.session.sim.fighter_names, game.sim.fighter_names, "the same on the other side")
	assert_null(game.chooser)
	await wait_process_frames(1)
