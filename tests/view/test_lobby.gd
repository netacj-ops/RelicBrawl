extends GutTest
## The online lobby panel (view/lobby_panel.gd): its rows, Start and the note from NetGame's lobby calls, a stub's
## here; and over the pretend network (net/loopback_transport.gd) through view/main.gd, until the match starts, and
## the gamepad this player plays with there.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const Main := preload("res://view/main.gd")

var _controls_path := ""


## NetGame's lobby calls, as a test sets them.
class Stub extends NetGame:
	var rows: Array[Dictionary] = []
	var startable := false
	var confirms := 0

	func _init(seat: int) -> void:
		super(Tuning.new(), Moves.new(), LoopbackTransport.new(LoopbackTransport.hub(1, 0, 0, 0), seat), Callable())

	func players() -> Array[Dictionary]:
		return rows

	func can_start() -> bool:
		return startable

	func confirm() -> void:
		confirms += 1


func before_all() -> void:
	_controls_path = Bindings.path
	Bindings.path = "user://test_lobby_no_controls_%d.json" % OS.get_process_id()  # main.gd loads it: missing, the defaults
	Bindings.players = Bindings.defaults()


func after_each() -> void:
	Bindings.players = Bindings.defaults()
	InputReader.seats.fill(-1)
	InputReader.keys_used.fill(false)
	InputReader.keyboard_2 = false


func after_all() -> void:
	Bindings.path = _controls_path


func _panel(net: NetGame) -> LobbyPanel:
	var panel := LobbyPanel.new(net, Main.PLAYER_COLOURS)
	add_child_autofree(panel)
	watch_signals(panel)
	return panel


static func _key(node: Node, code: Key, pressed := true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = pressed
	node._input(e)


static func _button(node: Node, b: JoyButton, device: int, pressed := true) -> void:
	var e := InputEventJoypadButton.new()
	e.device = device
	e.button_index = b
	e.pressed = pressed
	node._input(e)


static func _seat(seat: int, you: bool, reached: bool) -> Dictionary:
	return {"seat": seat, "you": you, "ready": reached}


func test_the_hosts_lobby_shows_the_code_the_seats_and_start_once_everyone_is_in() -> void:
	var net := Stub.new(0)
	net.status = "Connecting to the room..."
	var panel := _panel(net)
	assert_eq(panel._code.text, "TEST", "the room code, large")
	assert_eq(panel._code.get_theme_font_size("font_size"), 64)
	assert_false(panel._rows.any(func(r: Label) -> bool: return r.visible), "no seat yet: no rows")
	assert_eq(panel._hint.text, "Connecting to the room...", "but the status")
	net.rows.assign([_seat(0, true, true), _seat(1, false, false)])
	panel._show()
	assert_eq([panel._rows[0].text, panel._rows[1].text], ["P1 Host  (you)", "P2  connecting..."])
	assert_eq([panel._rows[0].self_modulate, panel._rows[1].self_modulate], [Main.PLAYER_COLOURS[0], Main.PLAYER_COLOURS[1]])
	assert_false(panel._rows[2].visible)
	assert_eq(panel._hint.text, "Send friends the code", "the web's adds: or press C to copy a link")
	assert_true(panel._start.visible and panel._start.disabled, "Start, off until everyone is in")
	assert_false(panel._note.visible, "2 players: no note")
	net.rows.assign([_seat(0, true, true), _seat(1, false, true), _seat(2, false, true)])
	net.startable = true
	panel._show()
	assert_eq(panel._rows[2].text, "P3")
	assert_eq(panel._rows[2].self_modulate, Main.PLAYER_COLOURS[2])
	assert_false(panel._start.disabled, "everyone in: Start is on")
	assert_true(panel._note.visible, "3 players: the note")
	assert_eq(panel._note.text, "3 and 4 players is in testing: it may drop players")


func test_a_guest_waits_for_the_host() -> void:
	var net := Stub.new(1)
	net.rows.assign([_seat(0, false, true), _seat(1, true, true)])
	var panel := _panel(net)
	assert_eq([panel._rows[0].text, panel._rows[1].text], ["P1 Host", "P2  (you)"])
	assert_false(panel._start.visible, "only the host starts")
	assert_eq(panel._hint.text, "Waiting for the host to start")


## Each row has the number and colour its player fights with: NetGame._start numbers the seats in order, so a friend
## who left leaves no gap. A guest who has not reached the host is still joining: no rows yet, the status.
func test_the_rows_number_players_as_they_will_fight() -> void:
	var net := Stub.new(2)
	net.status = "Joining room TEST..."
	net.rows.assign([_seat(2, true, true)])
	var panel := _panel(net)
	assert_false(panel._rows.any(func(r: Label) -> bool: return r.visible), "the host not reached: no rows")
	assert_eq(panel._hint.text, "Joining room TEST...", "but the status")
	net.rows.assign([_seat(0, false, true), _seat(2, true, true)])  # seat 1 left before the start
	panel._show()
	assert_eq([panel._rows[0].text, panel._rows[1].text], ["P1 Host", "P2  (you)"], "the fight's numbers")
	assert_eq(panel._rows[1].self_modulate, Main.PLAYER_COLOURS[1], "and its colours")
	assert_eq(panel._hint.text, "Waiting for the host to start")


## Space is ui_accept too, and keyboard 1's Shield: a tap must not press the focused Start through the GUI.
func test_space_does_not_start_the_match() -> void:
	var view := SubViewport.new()  # the panel's own viewport, so the keys go through the GUI as real ones do
	view.size = Vector2i(StageView.SCREEN)
	add_child_autofree(view)
	var net := Stub.new(0)
	net.rows.assign([_seat(0, true, true), _seat(1, false, true)])
	net.startable = true
	var panel := LobbyPanel.new(net, Main.PLAYER_COLOURS)
	view.add_child(panel)
	panel._start.grab_focus()
	for code: Key in [KEY_SPACE, KEY_ENTER]:
		for pressed: bool in [true, false]:
			var e := InputEventKey.new()
			e.keycode = code
			e.physical_keycode = code
			e.pressed = pressed
			view.push_input(e)
		assert_eq(net.confirms, 0 if code == KEY_SPACE else 1, "Space starts nothing" if code == KEY_SPACE else "Enter does")


func test_start_enter_or_the_pad_start_on_the_release_and_esc_or_back_leave() -> void:
	var net := Stub.new(0)
	net.rows.assign([_seat(0, true, true), _seat(1, false, true)])
	net.startable = true
	var panel := _panel(net)
	InputReader.seats[0] = 3  # this player's pad
	Menu.click(panel._start)  # the mouse
	assert_eq(net.confirms, 1, "the Start button")
	_key(panel, KEY_ENTER)
	assert_eq(net.confirms, 1, "not on Enter's press")
	_key(panel, KEY_ENTER, false)
	assert_eq(net.confirms, 2, "on its release")
	_button(panel, JOY_BUTTON_START, 3)
	_button(panel, JOY_BUTTON_START, 3, false)
	assert_eq(net.confirms, 3, "the pad's Start")
	panel._start.grab_focus()
	_button(panel, JOY_BUTTON_B, 3)
	assert_eq(net.confirms, 3)
	_button(panel, JOY_BUTTON_B, 3, false)
	assert_eq(net.confirms, 4, "the right face button on Start, on its release")
	_button(panel, JOY_BUTTON_A, 3)
	_button(panel, JOY_BUTTON_START, 6)  # a friend's pad: it joins, and that is all
	_button(panel, JOY_BUTTON_START, 6, false)
	assert_eq(net.confirms, 4, "the bottom button and a joining press start nothing")
	assert_signal_emitted_with_parameters(panel, "joined", [6])
	assert_signal_not_emitted(panel, "leave")
	_key(panel, KEY_ESCAPE)
	_button(panel, JOY_BUTTON_BACK, 3)
	assert_signal_emit_count(panel, "leave", 2, "Esc and the pad's Back leave")
	assert_eq(panel._start.focus_mode, Control.FOCUS_ALL)
	var leave: Button = panel._start.get_parent().get_child(1)
	assert_eq([leave.text, leave.focus_mode], ["Leave", Control.FOCUS_NONE], "Leave is the mouse's")


func test_the_lobby_shows_over_the_fight_until_the_match_starts() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	var hub: Dictionary = LoopbackTransport.hub(5, 0, 0, 0)
	var guest := NetGame.new(Tuning.new(), Fixture.moves(), LoopbackTransport.new(hub, 1), Bot.think.bind(Bot.Mode.FIGHT))
	game._close_menu()
	game.net = NetGame.new(Tuning.new(), Fixture.moves(), LoopbackTransport.new(hub, 0), Bot.think.bind(Bot.Mode.FIGHT))
	game._open_lobby()
	var lobby: LobbyPanel = game.lobby
	InputReader.keys_used[0] = true  # the owner clicked Host online
	_button(lobby, JOY_BUTTON_A, 6)
	assert_eq(InputReader.seats[1], 6, "a pad joins in the lobby, by the join rule")
	assert_eq(game.slots, ["HMN", "CPU", "OFF", "OFF"] as Array[String], "online the local slots stay")
	for _t in 120:
		LoopbackTransport.step(hub)
		game._net_tick()
		guest.tick(InputFrame.NEUTRAL)
		if game.net.can_start():
			break
	lobby._show()
	assert_eq([lobby._rows[0].text, lobby._rows[1].text], ["P1 Host  (you)", "P2"], "NetGame's own rows")
	assert_false(lobby._start.disabled, "everyone in: Start is on")
	assert_eq(game.hud.banner, "", "the lobby is the panel's, not the banner's")
	_key(lobby, KEY_ENTER)
	_key(lobby, KEY_ENTER, false)
	for _t in 300:
		LoopbackTransport.step(hub)
		game._net_tick()
		guest.tick(InputFrame.NEUTRAL)
		if game.lobby == null:
			break
	assert_null(game.lobby, "the match started: the lobby goes")
	assert_eq([game.count, game.sim], [2, game.net.session.sim], "and the fight is the match's")
	await wait_process_frames(1)  # the match's stage queue_free()d the old one's layers: let them go before GUT counts orphans


## A press on the real devices: Input's state as the pad itself would set it (the event also goes through the tree).
static func _real_button(device: int, b: JoyButton, pressed: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = device
	e.button_index = b
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()


## Online this player plays with keyboard 1 and the first gamepad seated: once the mouse has been used the join rule
## puts his pad at P2, and _net_tick still reads it (InputReader.read's seat), with P2's gamepad controls, as a local
## fight does: one pad, one set of controls.
func test_online_the_first_seated_pad_plays_wherever_it_sits() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game._close_menu()
	await wait_process_frames(1)  # the menu is gone: no button of it can take the pad's press below
	var hub: Dictionary = LoopbackTransport.hub(5, 0, 0, 0)
	var guest := NetGame.new(Tuning.new(), Fixture.moves(), LoopbackTransport.new(hub, 1), Bot.think.bind(Bot.Mode.FIGHT))
	game.net = NetGame.new(Tuning.new(), Fixture.moves(), LoopbackTransport.new(hub, 0), Bot.think.bind(Bot.Mode.FIGHT))
	for g: NetGame in [game.net, guest]:
		g._begin(11, 0, 1, PackedInt32Array([0, 1]))  # in a match from the start
	InputReader.keys_used[0] = true  # the owner clicked Host online
	assert_eq(InputReader.join(6), 1, "his pad sits at P2")
	Bindings.assign(Bindings.device(1, "pad"), "attack", "joy:%d" % JOY_BUTTON_X)  # set on P2's Gamepad tab
	_real_button(6, JOY_BUTTON_X, true)  # its Attack now; P1's pad controls keep X for Jump
	LoopbackTransport.step(hub)
	game._net_tick()
	_real_button(6, JOY_BUTTON_X, false)
	var s: Rollback = game.net.session
	var got: int = s.tail(s.local, 1)[0]
	assert_true(InputFrame.held(got, InputFrame.ATTACK), "the match took his pad's Attack, by P2's gamepad controls")
	assert_false(InputFrame.held(got, InputFrame.JUMP), "not P1's, where X jumps")
	await wait_process_frames(1)  # the match's stage queue_free()d the old one's layers
