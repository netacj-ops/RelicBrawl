extends GutTest
## view/main.gd's own decisions that the walk through the screens in tests/view/test_stages.gd does not reach: what
## the game opens on, the data an online match fights with, and the victory's clock
## (docs/supervision/reviews/full-audit.md).

const Main := preload("res://view/main.gd")

var _controls_path := ""


func before_all() -> void:
	_controls_path = Bindings.path
	Bindings.path = "user://test_game_flow_no_controls_%d.json" % OS.get_process_id()  # main.gd loads it: missing, the defaults


func after_all() -> void:
	Bindings.path = _controls_path


func _game() -> Node2D:
	return add_child_autofree(load("res://view/main.tscn").instantiate())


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
