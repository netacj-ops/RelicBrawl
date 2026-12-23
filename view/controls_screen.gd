class_name ControlsScreen
extends CanvasLayer
## The controls screen (MVP §2.2), like Ultimate's: pick a player and a device, pick an action, then press its new key,
## mouse button, pad button or trigger. An input another action of that device had is swapped; another keyboard
## player's key gets a warning. Reset to defaults puts this player's back. Every change is saved at once
## (view/bindings.gd). From the menu and the pause panel, and online with F8 (view/main.gd), so it carries the Music
## and Effects volumes and full screen too (PausePanel.add_sound()). Mouse, keyboard (arrows, Tab, Enter) or pad (d-pad, stick,
## the right face button confirms); Esc, the pad's Back or its bottom face button (Ultimate's B) go back.
## Decision 158: a row's "+" adds a second input beside the others, Delete, Backspace or the pad's left face button
## clears the focused row, the action names light while their input is held (a live test) and the pad's name shows.
## Decision 159: a pad's right stick mode, Smash, Tilt or Special.
## "Controls of": which set is shown and changed, the seat's or his name's own, which follows the name to any seat
## (Bindings.named) with a rumble switch of its own. "Delete" gives a name's set up, on a second press only. A pad's face buttons are named as that pad prints them (Bindings.face_name).

signal back

const KINDS := {"keys": "Keyboard & mouse", "pad": "Gamepad"}
const DIRECTIONS: PackedStringArray = ["left", "right", "up", "down"]  # with no input the fighter cannot move that way
const LIVE_TEST := true  # the lit action names and the pad's name line; false hides both
const CLEAR_KEYS: Array[Key] = [KEY_DELETE, KEY_BACKSPACE]
const SAY_FRAMES := 240  # drawn frames a plain message keeps the foot line (4 s) before the hints return
const PROMPTS := {"keys": "Press a key or mouse button for %s (Esc cancels)",
	"pad": "Press a pad button or trigger for %s (Back cancels)"}

var player := 0
var kind := "keys"  # the device shown: "keys" or "pad"
var capturing := ""  # the action whose next press becomes its input, or ""
var adding := false  # the capture adds its press beside the action's inputs (the row's "+"), not in place of them
var message := Label.new()  # on the foot line, in the hint's place while it says something: the column is as tall as the screen
var _hint: Menu.HintBar = null
var _said_at := 0  # the process frame of the last message: a plain one gives the foot line back to the hints (SAY_FRAMES)
var _players: Array[Button] = []
var _kinds := {}  # "keys" or "pad" -> its tab
var _rows := {}  # action -> its button
var _adds := {}  # action -> its "+" button
var _labels := {}  # action -> its name, lit while held (LIVE_TEST)
var _pad_name := Label.new()
var _right := Button.new()  # the pad's right stick mode
var _tap := Button.new()  # a toggle plaque, the tabs' look: stock CheckButton pills were off-theme (style audit #9)
var _light := Button.new()
var _whose: Button = null  # "Controls of: P1" or his name
var _delete: Button = null  # a name's set given up; shown with that set
var _sure := false  # its first press is in: the next one deletes, while the message asks for it
var _seats_own := false  # the seat's set is shown though his name has one
var _rumble := Button.new()
var _birds := Button.new()
var _armed: BaseButton = null


func _init() -> void:
	var box: VBoxContainer = Menu.panel(self, "CONTROLS", 30, 0.55, true)
	box.add_theme_constant_override("separation", 6)  # with the grid's 2: the column was 556 px on a 540 px screen
	(box.get_parent() as Control).offset_bottom = -34  # centred over the foot line, not under it
	var tabs := HBoxContainer.new()
	box.add_child(tabs)
	for p in 4:
		_players.append(_tab(tabs, "P%d" % (p + 1), _pick_player.bind(p)))
	for k: String in KINDS:
		_kinds[k] = _tab(tabs, KINDS[k], _pick_kind.bind(k))
	_whose = Menu.add_button(tabs, "", _switch_whose)
	_pad_name.visible = LIVE_TEST
	box.add_child(_pad_name)
	var grid := GridContainer.new()
	grid.columns = 6  # two actions a row: left right, up down, ...
	grid.add_theme_constant_override("h_separation", 10)  # the right-hand names clear of the buttons before them
	grid.add_theme_constant_override("v_separation", 2)
	box.add_child(grid)
	for action in Bindings.ACTIONS:
		var label := Label.new()
		label.text = Bindings.action_name(action)
		label.custom_minimum_size = Vector2(110, 0)  # both name columns about one width
		grid.add_child(label)
		_labels[action] = label
		var b: Button = Menu.add_button(grid, "", _capture.bind(action))
		b.custom_minimum_size = Vector2(260, 0)
		b.clip_text = true
		_rows[action] = b
		_adds[action] = Menu.add_button(grid, "+", _capture.bind(action, true))
	var switches := HBoxContainer.new()
	box.add_child(switches)
	for s: Array in [[_tap, "tap_jump"], [_light, "light_attack"]]:
		var check: Button = s[0]
		check.toggle_mode = true
		check.toggled.connect(_switch.bind(s[1]))
		switches.add_child(check)
	_right.pressed.connect(_next_right_stick)
	switches.add_child(_right)
	_rumble.toggle_mode = true
	_rumble.toggled.connect(_switch_rumble)
	switches.add_child(_rumble)  # one switch for every pad (view/rumble.gd), or this name's own
	BirdView.load_file()
	_birds.toggle_mode = true
	_birds.set_pressed_no_signal(BirdView.on)
	_birds.text = "Birds: " + ("on" if BirdView.on else "off")
	_birds.toggled.connect(func(on: bool) -> void:
		BirdView.set_on(on)
		_birds.text = "Birds: " + ("on" if on else "off"))
	switches.add_child(_birds)  # the birds over the maps (view/birds.gd): a picture only, each player's own
	var end := HBoxContainer.new()
	box.add_child(end)
	Menu.add_button(end, "Reset to defaults", _reset)
	_delete = Menu.add_button(end, "", _delete_set)
	Menu.add_button(end, "Back", back.emit)
	var sound := VBoxContainer.new()  # the sliders one above the other: Left/Right set a slider, so Up/Down must reach the second
	PausePanel.add_sound(sound, _volume, 110)
	var full: Node = sound.get_child(2)  # full screen before them, in the buttons' row: Right from it reaches a slider
	sound.remove_child(full)
	end.add_child(full)
	end.add_child(sound)
	_hint = Menu.HintBar.new("Arrows: choose      Enter: change      Esc: back", "D-pad or stick: choose      Right button: change      Bottom button: back")  # decision 152
	add_child(_hint)
	message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	message.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	message.offset_top = _hint.offset_top
	message.offset_bottom = _hint.offset_bottom
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.clip_text = true  # a long warning is cut at the screen's edges, never wrapped up into the buttons
	add_child(message)
	_show()
	_players[0].grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	if capturing != "":
		if not event is InputEventMouseMotion:
			get_viewport().set_input_as_handled()  # before the GUI sees it: the press is the new input, not a click
			var mouse := event as InputEventMouseButton  # a double click's second press is the row's click, not an input
			if event.is_pressed() and not event.is_echo() and not (mouse != null and mouse.double_click):
				_take(event)
		return
	var key := event as InputEventKey
	var button := event as InputEventJoypadButton
	if (key != null and key.physical_keycode == KEY_ESCAPE) or (button != null and button.button_index in [JOY_BUTTON_BACK, JOY_BUTTON_A]):
		get_viewport().set_input_as_handled()  # the bottom button is ui_accept too: it must not press the focused button
		if event.is_pressed() and not event.is_echo():
			Tempest.Sound.play("back")
			back.emit()
		return
	if (key != null and key.physical_keycode in CLEAR_KEYS) or (button != null and button.button_index == JOY_BUTTON_X):
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo():
			_clear_focused()
		return
	Menu.wasd(event, get_viewport())
	_armed = Menu.pad_confirm(event, get_viewport(), _armed)


## A volume slider moved (PausePanel.add_sound()): the bus now, and saved at once; the pause panel saves as it closes.
func _volume(place: float, bus: String) -> void:
	Music.set_volume(bus, place)
	if bus == "SFX":
		Tempest.Sound.play("move")  # the effects' level is heard as it moves, as on the pause panel


## The live test: each action's name lights while one of its inputs is held on the device shown; the pad's name.
func _process(_delta: float) -> void:
	if capturing == "" and message.text != "" and not "Warning" in message.text and not message.text.begins_with("Could not") \
			and Engine.get_process_frames() - _said_at > SAY_FRAMES:
		_say("")  # "Attack: cleared" has been read: the hints again (a warning stays till the next change)
	if not LIVE_TEST:
		return
	var pad: int = InputReader.seats[player]
	var dev: Dictionary = _dev()
	for action: String in _labels:
		var label: Label = _labels[action]
		if dev.binds.has(action) and dev.binds[action].any(_held.bind(pad)):
			label.add_theme_color_override("font_color", Tempest.GOLD)
		else:
			label.remove_theme_color_override("font_color")
	var pad_name: String = Input.get_joy_name(pad) if pad >= 0 else ""
	if pad >= 0 and pad_name == "":
		pad_name = "pad %d" % pad
	_pad_name.text = "P%d's gamepad: %s" % [player + 1, pad_name if pad >= 0 else "none yet (press a button on one to join)"]


## Whether a code is held now; a mouse button anywhere on the screen counts here.
static func _held(code: String, pad: int) -> bool:
	if code.begins_with("mouse:"):
		return Input.is_mouse_button_pressed(int(code.get_slice(":", 1)) as MouseButton)
	return InputReader._held(code, pad)


## Delete, Backspace or the pad's left face button on a row (or its "+"): the action has no input now.
func _clear_focused() -> void:
	var focused: Control = get_viewport().gui_get_focus_owner()
	for action: String in _rows:
		if (focused == _rows[action] or focused == _adds[action]) and not _rows[action].disabled:
			_dev().binds[action] = []
			var text: String = "%s: cleared" % Bindings.action_name(action)
			if action in DIRECTIONS or (action == "jump" and no_jump(_dev())):
				text += "   Warning: %s has no input now" % Bindings.action_name(action)
			_end(text)
			_save()
			return


## The pad's right stick: Smash, then Tilt, then Special, then Smash again.
func _next_right_stick() -> void:
	var dev: Dictionary = Bindings.device(player, "pad", _seats_own)
	var modes: PackedStringArray = Bindings.RIGHT_STICK_MODES
	dev.right_stick = modes[(modes.find(dev.right_stick) + 1) % modes.size()]
	_save()
	_show()


## A row picked: that action's next press is its new input, or (`add`, its "+") one more (see _take).
func _capture(action: String, add := false) -> void:
	capturing = action
	adding = add
	_say(PROMPTS[kind] % Bindings.action_name(action))
	_show()


## A press while capturing: Esc or Back cancels, a reserved input is refused, an input of the device shown replaces
## the action's inputs (or joins them, when adding).
func _take(event: InputEvent) -> void:
	var key := event as InputEventKey
	var button := event as InputEventJoypadButton
	if (key != null and key.physical_keycode == KEY_ESCAPE) or (button != null and button.button_index == JOY_BUTTON_BACK):
		_end("")
		return
	var code: String = _code(event)
	if code == "":
		return
	if Bindings.reserved(code):
		_say("%s belongs to the game: press another" % Bindings.code_name(code, _joy()))
		return
	var action: String = capturing
	var dev: Dictionary = _dev()
	var swapped: String = Bindings.add(dev, action, code) if adding else Bindings.assign(dev, action, code)
	var text: String = "%s %s" % ["Taken from" if adding else "Swapped with", Bindings.action_name(swapped)] if swapped != "" else "%s: %s" % [
		Bindings.action_name(action), Bindings.codes_name(dev.binds[action], " / ", _joy())]
	if swapped in DIRECTIONS and _dev().binds[swapped].is_empty():
		text += "   Warning: %s has no input now" % Bindings.action_name(swapped)
	var shared: String = Bindings.other_keyboard(player, code) if kind == "keys" else ""
	if shared != "":
		text += "   Warning: %s is P%d's %s too" % [Bindings.code_name(code), 2 - player, Bindings.action_name(shared)]
	_end(text)
	_save()


## The code a press gives on the device shown, or "" when it is not one of that device's inputs.
func _code(event: InputEvent) -> String:
	var key := event as InputEventKey
	var mouse := event as InputEventMouseButton
	var button := event as InputEventJoypadButton
	var motion := event as InputEventJoypadMotion  # a trigger, pushed past half (is_pressed)
	if kind == "keys" and key != null and key.physical_keycode != KEY_NONE:
		return "key:%d" % key.physical_keycode
	if kind == "keys" and mouse != null and Bindings.MOUSE_NAMES.has(mouse.button_index):
		return "mouse:%d" % mouse.button_index
	if kind == "pad" and button != null:
		return "joy:%d" % button.button_index
	if kind == "pad" and motion != null and Bindings.TRIGGER_NAMES.has(motion.axis):
		return "axis:%d" % motion.axis
	return ""


## The gamepad whose own button names the rows show: this seat's, while the pad's rows are up; else -1.
func _joy() -> int:
	return InputReader.seats[player] if kind == "pad" else -1


## The device shown: the seat's, or his name's own.
func _dev() -> Dictionary:
	return Bindings.device(player, kind, _seats_own)


## The name whose set is shown, "" while it is the seat's.
func _named() -> String:
	return "" if _seats_own or Bindings.of_name(player).is_empty() else PlayerNames.list[player]


## "Controls of": shows this name's set, or the seat's. A name with none gets one, a copy of the seat's.
func _switch_whose() -> void:
	var name: String = PlayerNames.list[player]
	if Bindings.named.has(name):
		_seats_own = not _seats_own
		_end("P%d's own controls: %s does not play with them" % [player + 1, name] if _seats_own else "%s's controls, on any seat" % name)
	elif Bindings.give(player):
		_seats_own = false
		_end("%s has controls of his own now, on any seat" % name)
		_save()
	else:
		_end("P%d has no name yet: pick one on the fighter select" % (player + 1))


## The shown name's set goes for good and he plays with the seat's again: only on a second press while the message asks.
func _delete_set() -> void:
	var name: String = _named()
	if not _sure:
		_say("Press again to delete %s's controls" % name)
		_sure = true
		return
	Bindings.named.erase(name)
	_end("%s plays with P%d's controls again" % [name, player + 1])
	_save()
	_whose.grab_focus()  # the button that had it is hidden now


## The rumble: this name's own switch if he has a set, else everybody's.
func _switch_rumble(on: bool) -> void:
	if _named() == "":
		Rumble.set_on(on)
	else:
		Bindings.named[_named()].rumble = on
		_save()
	_show()


func _pick_player(p: int) -> void:
	player = p
	_seats_own = false
	_end("")


func _pick_kind(k: String) -> void:
	kind = k
	_end("")


func _reset() -> void:
	Bindings.reset(player, _seats_own)
	_end("%s's controls are the defaults again" % (_named() if _named() != "" else "P%d" % (player + 1)))
	_save()


## Tap jump or light attack of the device shown.
func _switch(on: bool, field: String) -> void:
	_dev()[field] = on
	_say("Warning: Jump has no input now" if no_jump(_dev()) else "")
	_save()
	_show()  # its On or Off


func _save() -> void:
	if not Bindings.save_file():
		_say("Could not save the controls to " + Bindings.path)


func _end(text: String) -> void:
	capturing = ""
	adding = false
	_say(text)
	_show()


func _say(text: String) -> void:
	message.text = text
	_sure = false
	_said_at = Engine.get_process_frames()
	if _hint != null:  # null while _init builds the rows
		_hint.visible = Menu.HINT_BAR and text == ""


## True when nothing jumps on this device: no Jump input, and up does not jump either.
static func no_jump(dev: Dictionary) -> bool:
	return dev.binds.jump.is_empty() and not dev.tap_jump


## A toggle button that shows which player or device is picked.
func _tab(parent: Node, text: String, pressed: Callable) -> Button:
	var b: Button = Menu.add_button(parent, text, pressed)
	b.toggle_mode = true
	return b


## The chosen player's and device's controls. Players 3 and 4 have only a gamepad; a pad's movement is its left stick.
func _show() -> void:
	if player >= Bindings.KEYBOARDS:
		kind = "pad"
	_kinds["keys"].visible = player < Bindings.KEYBOARDS
	for p in _players.size():
		_players[p].set_pressed_no_signal(p == player)
	for k: String in _kinds:
		_kinds[k].set_pressed_no_signal(k == kind)
	var dev: Dictionary = _dev()
	for action: String in _rows:
		var b: Button = _rows[action]
		var stick: bool = not dev.binds.has(action)
		b.disabled = stick
		b.focus_mode = Control.FOCUS_NONE if stick else Control.FOCUS_ALL
		_adds[action].disabled = stick
		_adds[action].focus_mode = b.focus_mode
		b.text = "Left stick" if stick else ("…" if action == capturing else Bindings.codes_name(dev.binds[action], " / ", _joy()))
		if (action in DIRECTIONS and b.text == "None") or (action == "jump" and no_jump(dev) and action != capturing):
			b.add_theme_color_override("font_color", Tempest.EMBER)
		else:
			b.remove_theme_color_override("font_color")
		if action == "jump" and dev.binds.jump.is_empty() and dev.tap_jump and action != capturing:  # up jumps: say so
			b.text = ("Stick up" if kind == "pad" else Bindings.codes_name(dev.binds.up)) + " (tap jump)"
	_right.visible = kind == "pad"
	_right.text = "Right stick: " + str(dev.get("right_stick", "smash")).capitalize()
	_tap.set_pressed_no_signal(dev.tap_jump)
	_light.set_pressed_no_signal(dev.light_attack)
	_tap.text = "Tap jump (up jumps): " + ("On" if dev.tap_jump else "Off")
	_light.text = "Light attack (attack never smashes): " + ("On" if dev.light_attack else "Off")
	_whose.text = "Controls of: " + (_named() if _named() != "" else "P%d" % (player + 1))
	_delete.visible = _named() != ""
	_delete.text = "Delete %s's" % _named()
	Rumble.load_file()
	var shakes: bool = Bindings.named[_named()].rumble if _named() != "" else Rumble.on
	_rumble.set_pressed_no_signal(shakes)
	_rumble.text = "Rumble: " + ("on" if shakes else "off")
