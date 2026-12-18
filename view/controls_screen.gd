class_name ControlsScreen
extends CanvasLayer
## The controls screen (MVP §2.2), like Ultimate's: pick a player and a device, pick an action, then press its new key,
## mouse button, pad button or trigger. An input another action of that device had is swapped; another keyboard
## player's key gets a warning. Reset to defaults puts this player's back. Every change is saved at once
## (view/bindings.gd). From the menu and the pause panel. Mouse, keyboard (arrows, Tab, Enter) or pad (d-pad, stick,
## the right face button confirms); Esc, the pad's Back or its bottom face button (Ultimate's B) go back.

signal back

const KINDS := {"keys": "Keyboard & mouse", "pad": "Gamepad"}
const DIRECTIONS: PackedStringArray = ["left", "right", "up", "down"]  # with no input the fighter cannot move that way
const PROMPTS := {"keys": "Press a key or mouse button for %s (Esc cancels)",
	"pad": "Press a pad button or trigger for %s (Back cancels)"}

var player := 0
var kind := "keys"  # the device shown: "keys" or "pad"
var capturing := ""  # the action whose next press becomes its input, or ""
var message := Label.new()
var _players: Array[Button] = []
var _kinds := {}  # "keys" or "pad" -> its tab
var _rows := {}  # action -> its button
var _tap := CheckButton.new()
var _light := CheckButton.new()
var _armed: BaseButton = null


func _init() -> void:
	var box: VBoxContainer = Menu.panel(self, "CONTROLS", 30, 0.55, true)
	var tabs := HBoxContainer.new()
	box.add_child(tabs)
	for p in 4:
		_players.append(_tab(tabs, "P%d" % (p + 1), _pick_player.bind(p)))
	for k: String in KINDS:
		_kinds[k] = _tab(tabs, KINDS[k], _pick_kind.bind(k))
	var grid := GridContainer.new()
	grid.columns = 4  # two actions a row: left right, up down, ...
	box.add_child(grid)
	for action in Bindings.ACTIONS:
		var label := Label.new()
		label.text = Bindings.action_name(action)
		grid.add_child(label)
		var b: Button = Menu.add_button(grid, "", _capture.bind(action))
		b.custom_minimum_size = Vector2(260, 0)
		b.clip_text = true
		_rows[action] = b
	var switches := HBoxContainer.new()
	box.add_child(switches)
	for s: Array in [[_tap, "Tap jump (up jumps)", "tap_jump"], [_light, "Light attack (attack never smashes)", "light_attack"]]:
		var check: CheckButton = s[0]
		check.text = s[1]
		check.toggled.connect(_switch.bind(s[2]))
		switches.add_child(check)
	var end := HBoxContainer.new()
	box.add_child(end)
	Menu.add_button(end, "Reset to defaults", _reset)
	Menu.add_button(end, "Back", back.emit)
	box.add_child(message)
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
	_armed = Menu.pad_confirm(event, get_viewport(), _armed)


## A row picked: that action's next press is its new input (see _take).
func _capture(action: String) -> void:
	capturing = action
	_say(PROMPTS[kind] % Bindings.action_name(action))
	_show()


## A press while capturing: Esc or Back cancels, a reserved input is refused, an input of the device shown replaces
## the action's inputs.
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
		_say("%s belongs to the game: press another" % Bindings.code_name(code))
		return
	var action: String = capturing
	var swapped: String = Bindings.assign(Bindings.device(player, kind), action, code)
	var text: String = "Swapped with %s" % Bindings.action_name(swapped) if swapped != "" else "%s: %s" % [
		Bindings.action_name(action), Bindings.code_name(code)]
	if swapped in DIRECTIONS and Bindings.device(player, kind).binds[swapped].is_empty():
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


func _pick_player(p: int) -> void:
	player = p
	_end("")


func _pick_kind(k: String) -> void:
	kind = k
	_end("")


func _reset() -> void:
	Bindings.reset(player)
	_end("P%d's controls are the defaults again" % (player + 1))
	_save()


## Tap jump or light attack of the device shown.
func _switch(on: bool, field: String) -> void:
	Bindings.device(player, kind)[field] = on
	_save()


func _save() -> void:
	if not Bindings.save_file():
		_say("Could not save the controls to " + Bindings.path)


func _end(text: String) -> void:
	capturing = ""
	_say(text)
	_show()


func _say(text: String) -> void:
	message.text = text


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
	var dev: Dictionary = Bindings.device(player, kind)
	for action: String in _rows:
		var b: Button = _rows[action]
		var stick: bool = not dev.binds.has(action)
		b.disabled = stick
		b.focus_mode = Control.FOCUS_NONE if stick else Control.FOCUS_ALL
		b.text = "Left stick" if stick else ("..." if action == capturing else Bindings.codes_name(dev.binds[action]))
		if action in DIRECTIONS and b.text == "none":
			b.add_theme_color_override("font_color", Tempest.EMBER)
		else:
			b.remove_theme_color_override("font_color")
		if action == "jump" and dev.binds.jump.is_empty() and dev.tap_jump and action != capturing:  # up jumps: say so
			b.text = ("Stick up" if kind == "pad" else Bindings.codes_name(dev.binds.up)) + " (tap jump)"
	_tap.set_pressed_no_signal(dev.tap_jump)
	_light.set_pressed_no_signal(dev.light_attack)
