class_name LobbyPanel
extends CanvasLayer
## The online lobby (docs/net/DESIGN.md), from Host online or Join until the match starts: the room code, large, and a
## row per seat in its player's colour, "(you)" on this player's and "connecting..." until he has reached everyone. The
## host has a Start button, on once everyone is in (NetGame.can_start); a guest waits for him. It reads only NetGame's
## lobby calls. Start, Enter or the pad's Start call NetGame.confirm(), on the release; Leave, Esc or the pad's Back
## leave. Leave takes no focus, so the pad's right face button only ever presses Start. A gamepad's first press here
## only seats it (view/main.gd).

signal leave
signal joined(device: int)

const NOTE := "3 and 4 players is in testing: it may drop players"  # net/net_game.gd's own words
const SEND := "Send friends the code, or press C to copy a link"
const WAIT := "Waiting for the host to start"

var net: NetGame
var _colours: Array[Color]
var _code := Label.new()
var _hint := Label.new()
var _rows: Array[Label] = []
var _note := Label.new()
var _start: Button
var _copied := false
var _armed: BaseButton = null
var _go := false  # Enter or Start went down here: its release confirms


func _init(game: NetGame, colours: Array[Color]) -> void:
	net = game
	_colours = colours
	var box: VBoxContainer = Menu.panel(self, "ROOM CODE", 22, 0.85)  # the frozen fight behind stays out of the rows
	_code.add_theme_font_size_override("font_size", 64)
	_code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_code)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_hint)
	for _i in colours.size():
		var row := Label.new()
		row.add_theme_font_size_override("font_size", 22)
		row.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(row)
		_rows.append(row)
	_note.text = NOTE
	box.add_child(_note)
	var end := HBoxContainer.new()
	end.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(end)
	_start = Menu.add_button(end, "Start", func() -> void: net.confirm())
	_start.custom_minimum_size = Vector2(160, 0)
	Menu.add_button(end, "Leave", leave.emit).focus_mode = Control.FOCUS_NONE
	_show()


func _process(_delta: float) -> void:
	_show()


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	var pad := event as InputEventJoypadButton
	if pad != null and pad.pressed and not pad.device in InputReader.seats:
		get_viewport().set_input_as_handled()  # it must not press the focused Start
		joined.emit(pad.device)
		return
	var key := event as InputEventKey
	var code: int = key.physical_keycode if key != null else KEY_NONE
	var button: int = pad.button_index if pad != null else JOY_BUTTON_INVALID
	if code in [KEY_ENTER, KEY_KP_ENTER] or button == JOY_BUTTON_START:
		get_viewport().set_input_as_handled()  # Enter is ui_accept too
		if event.is_pressed():
			_go = true
		elif _go:
			_go = false
			net.confirm()
	elif code == KEY_ESCAPE or button in [JOY_BUTTON_BACK, JOY_BUTTON_A]:
		get_viewport().set_input_as_handled()  # the bottom button is ui_accept too: here it does nothing
		if event.is_pressed() and not event.is_echo() and button != JOY_BUTTON_A:
			leave.emit()
	elif code == KEY_SPACE:
		get_viewport().set_input_as_handled()  # ui_accept too, and keyboard 1's Shield: it must not press Start
	elif code == KEY_C and event.is_pressed() and net.net.me == 0 and OS.has_feature("web"):
		DisplayServer.clipboard_set(str(JavaScriptBridge.eval("location.origin + location.pathname")) + "?join=" + net.net.code)
		_copied = true
	else:
		_armed = Menu.pad_confirm(event, get_viewport(), _armed)


## The lobby as NetGame has it now. Until the room gives a seat, and a guest has reached the host, there are no
## rows and the status says why. Each row has the number and colour its player fights with: the seats in order.
func _show() -> void:
	var seats: Array[Dictionary] = net.players()
	if not seats.is_empty() and seats[0].seat != 0:
		seats = []  # a guest who has not reached the host yet: still joining
	var host: bool = net.net.me == 0
	_code.text = net.net.code
	_code.visible = _code.text != ""  # a guest's code comes with the room's answer
	for k in _rows.size():
		_rows[k].visible = k < seats.size()
		if k < seats.size():
			_rows[k].text = "P%d%s%s%s" % [k + 1, " Host" if k == 0 else "", "  (you)" if seats[k].you else "",
				"" if seats[k].ready else "  connecting..."]
			_rows[k].self_modulate = _colours[k]
	_note.visible = seats.size() >= 3
	_start.visible = host
	_start.disabled = not net.can_start()
	if seats.is_empty():
		_hint.text = net.status
	elif not host:
		_hint.text = WAIT
	elif _copied:
		_hint.text = "Link copied: send it to your friend"
	else:
		_hint.text = SEND if OS.has_feature("web") else "Send friends the code"
	if host and is_inside_tree() and get_viewport().gui_get_focus_owner() == null:
		_start.grab_focus()  # the pad's right face button presses it
