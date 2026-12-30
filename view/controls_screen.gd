class_name ControlsScreen
extends Menu.ListScreen
## The controls screen (MVP §2.2), like Ultimate's: pick a player and a device, pick an action, then press its new key,
## mouse button, pad button, trigger or stick direction. An input another action of that device had is swapped; another keyboard
## player's key gets a warning. Reset to defaults puts this player's back. Every change is saved at once
## (view/bindings.gd). From the menu and the pause panel, and online with F8 (view/main.gd), so it carries the Music
## and Effects volumes and full screen too. The match rules' look (view/map_screen.gd), four pages; Down on a page's last
## line turns it. Mouse, keyboard or pad: left and right step a line that has choices, Enter or the right face button
## changes an input; Esc, the pad's Back or its bottom face button (Ultimate's B) go back.
## Decision 158: Right on an input's line (its "+") adds a second beside the others, Delete, Backspace or the pad's left
## face button clears the line, the action names light while their input is held (a live test) and the pad's name shows.
## Decision 159: a pad's right stick mode, Smash, Tilt or Special. Either stick can be off, to play with the D-pad alone:
## Bindings.set_stick() then gives its part to the D-pad and a button or two.
## "Controls of": which set is shown and changed, the seat's or his name's own, which follows the name to any seat
## (Bindings.named) with a rumble switch of its own. "Delete" gives a name's set up, on a second press only. A pad's face buttons are named as that pad prints them (Bindings.face_name).

const KINDS := {"keys": "Keyboard & mouse", "pad": "Gamepad"}
const LIVE_TEST := true  # the lit action names and the pad's name line; false hides both
const CLEAR_KEYS: Array[Key] = [KEY_DELETE, KEY_BACKSPACE]
const SAY_FRAMES := 240  # drawn frames a plain message keeps the foot line (4 s) before the hints return
const VALUE_X := 264.0  # where a line's value starts
const PLUS_X := 608.0
const PAGES: Array[Array] = [["player", "device", "jump", "attack", "smash", "shield", "special", "grab", "taunt"],
	["left", "right", "up", "down", "mod", "tap_jump", "light_attack", "left_stick", "right_stick"],
	["smash_up", "smash_down", "smash_left", "smash_right", "pause", "whose"],
	["rumble", "music", "effects", "announcer", "birds", "light", "blood", "finisher", "full", "reset", "delete"]]
const LABELS := {"player": "Player", "device": "Device", "tap_jump": "Tap jump", "light_attack": "Light attack",
	"left_stick": "Left stick", "right_stick": "Right stick", "whose": "Controls of", "rumble": "Rumble", "music": "Music", "effects": "Effects", "announcer": "Announcer", "birds": "Birds", "light": "Lighting",
	"blood": "Blood", "finisher": "Finishing blows"}
const PROMPTS := {"keys": "Press a key or mouse button for %s (Esc cancels)",
	"pad": "Press a pad button or trigger, or push a stick, for %s (Back cancels)"}

var player := 0
var kind := "keys"  # the device shown: "keys" or "pad"
var capturing := ""  # the action whose next press becomes its input, or ""
var adding := false  # the capture adds its press beside the action's inputs (the row's "+"), not in place of them
var _pushed := {}  # [pad, axis] -> true: a stick held since before the capture is no answer to it (Right on it asks for one more)
var message := CloseView.Small.new("", Tempest.CREAM, FOOT.position + Vector2(0, 7), FOOT.size.x, HORIZONTAL_ALIGNMENT_CENTER)  # on the foot line, in the hint's place while it says something: the column is as tall as the screen
var _said_at := 0  # the process frame of the last message: a plain one gives the foot line back to the hints (SAY_FRAMES)
var _ids := PackedStringArray()  # each line's: an action, or one of the others in PAGES
var _rows := {}  # action -> its line
var _adds := {}  # action -> its "+" button
var _lit := {}  # action -> true while its input is held (LIVE_TEST)
var _pad_name := ""
var _delete: Button = null  # a name's set given up; shown with that set
var _sure := false  # its first press is in: the next one deletes, while the message asks for it
var _seats_own := false  # the seat's set is shown though his name has one


func _init() -> void:
	super("CONTROLS", "knight")
	pitch = 36.0  # eleven lines on the last page
	pages.clear()
	for ids: Array in PAGES:
		pages.append(lines.size())
		for id: String in ids:
			if id == "announcer" and not Announcer.has("fight"):
				continue  # no voice in this build: no control that moves nothing; with his files it is back
			_ids.append(id)
			match id:
				"music", "effects", "announcer":  # his all the way down: nobody speaks
					add_slider(LABELS[id], {"music": "Music", "effects": "SFX", "announcer": "Announcer"}[id], _volume, VALUE_X)
				"full":
					add_full_screen()
				"reset":
					row("Reset to defaults", _reset)
				"delete":
					_delete = row("", _delete_set)
				_ when id in Bindings.ACTIONS:
					_rows[id] = row("", _capture.bind(id))
					_adds[id] = _plus(_rows[id], id)
				_:
					row(LABELS[id], _step.bind(id, 1)).mouse_filter = Control.MOUSE_FILTER_IGNORE  # its choices take the clicks
	message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(message)
	_show()


## The "+" at the end of an input's line, for the mouse; the keys and the pad have Right.
func _plus(on: Button, action: String) -> Button:
	var b := Button.new()
	b.self_modulate.a = 0.0
	b.position = Vector2(PLUS_X - 14.0, 0)
	b.size = Vector2(LINE_W - PLUS_X + 14.0, 38)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(_capture.bind(action, true))
	on.add_child(b)
	return b


## Line `id`'s choices and the one that holds: [words, index]; [] for a line without.
func _choices(id: String) -> Array:
	var dev: Dictionary = _dev()
	match id:
		"player":
			return [["P1", "P2", "P3", "P4"], player]
		"device":
			return [KINDS.values(), KINDS.keys().find(kind)] if player < Bindings.KEYBOARDS else [[KINDS.pad], 0]
		"tap_jump", "light_attack", "left_stick":
			return [["On", "Off"], int(not dev.get(id, true))]  # a keyboard has no left stick
		"right_stick":
			return [Array(Bindings.RIGHT_STICK_MODES).map(func(m: String) -> String: return m.capitalize()), Bindings.RIGHT_STICK_MODES.find(dev.get("right_stick", "smash"))]
		"whose":
			var name: String = PlayerNames.list[player]
			return [["P%d" % (player + 1)] + ([name] if name != "" else []), int(_named() != "")]
		"rumble":
			Rumble.load_file()
			return [["On", "Off"], int(not (Bindings.named[_named()].rumble if _named() != "" else Rumble.on))]
		"birds":
			BirdView.load_file()
			return [["On", "Off"], int(not BirdView.on)]  # the birds over the maps, a picture only: each player's own
		"light":
			Lighting.load_file()
			return [["Full", "Simple", "Off"], Lighting.FULL - Lighting.mode]  # a picture only: each player's own
		"blood":
			Gore.load_file()
			return [["Full", "Light", "Off"], Gore.FULL - Gore.mode]  # a picture only: each player's own; off, no finishing blows either
		"finisher":
			Finisher.load_saved()
			return [["On", "Off"], int(not Finisher.on)]
	return []


## Line `id` d choices on, round and round.
func _step(id: String, d: int) -> void:
	var has: Array = _choices(id)
	var to: int = posmod(int(has[1]) + d, has[0].size())
	lines[_ids.find(id)].grab_focus.call_deferred()  # a click beside a button drops the focus
	match id:
		"player":
			_pick_player(to)
		"device":
			if player < Bindings.KEYBOARDS:
				_pick_kind(KINDS.keys()[to])
		"tap_jump", "light_attack":
			_switch(to == 0, id)
		"left_stick":
			_set_stick(id, to == 0)
		"right_stick":
			_set_stick(id, Bindings.RIGHT_STICK_MODES[to])
		"whose":
			if d != 0:
				_switch_whose()
		"rumble":
			_switch_rumble(to == 0)
		"birds":
			BirdView.set_on(to == 0)
			_show()
		"light":
			Lighting.set_mode(Lighting.FULL - to)
			_show()
		"blood":
			Gore.set_mode(Gore.FULL - to)
			_show()
		"finisher":
			Finisher.set_on(to == 0)
			_show()


func step_line(k: int, d: int) -> bool:
	var id: String = _ids[k]
	if id in Bindings.ACTIONS:
		if d > 0:
			_capture(id, true)
		return true
	if _choices(id).is_empty():
		return super(k, d)
	Tempest.Sound.play("move")
	_step(id, d)
	return true


func _draw_screen() -> void:
	title = "SETTINGS" if page_of(chosen) == pages.size() - 1 else "CONTROLS"
	super()


func draw_line(k: int, r: Rect2, on: bool) -> void:
	var id: String = _ids[k]
	var s: HSlider = slider_of(k)
	var b: Button = lines[k]
	if s != null:
		draw_label(r, LABELS[id], on, b.grab_focus.call_deferred)
		draw_level(r, VALUE_X, s.value, on)
	elif id in Bindings.ACTIONS:
		_pixels(LABEL_X, r.get_center().y, Bindings.action_name(id), Tempest.GOLD if _lit.get(id, false) else (Tempest.PLAQUE_INK if on else QUIET))
		var ink: Color = b.get_theme_color("font_color") if b.has_theme_color_override("font_color") else (Tempest.PLAQUE_INK if on else Tempest.CREAM)
		draw_word(r, b.text, 24, ink, VALUE_X, PLUS_X - 16.0)
		if on:
			_carve(PLUS_X, r.get_center().y, "+", 28, Tempest.PLAQUE_INK)
	elif LABELS.has(id):
		var has: Array = _choices(id)
		draw_label(r, LABELS[id], on, b.grab_focus.call_deferred)
		draw_choices(r, VALUE_X, PackedStringArray(has[0]), has[1], on, func(d: int) -> void: _step(id, d), 20 if id in ["device", "right_stick", "whose"] else 24)
	else:
		draw_word(r, b.text, 24, Tempest.PLAQUE_INK if on else Tempest.CREAM)


func hints() -> Array:
	if message.text != "":
		return []
	var id: String = _ids[chosen]
	var out: Array = [["D-pad" if Menu.on_pad else "Up, down", "pick"]]
	if id in Bindings.ACTIONS:
		out += [[button(JOY_BUTTON_B) if Menu.on_pad else "Enter", "change"], ["Right", "add"], [button(JOY_BUTTON_X) if Menu.on_pad else "Delete", "clear", _clear_focused]]
	elif slider_of(chosen) != null or not _choices(id).is_empty():
		out.append(["Left, right", "change"])
	else:
		out.append([button(JOY_BUTTON_B) if Menu.on_pad else "Enter", "confirm"])
	return out + [[button(JOY_BUTTON_A) if Menu.on_pad else "Esc", "back", _go_back]]


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	if capturing != "":
		if not event is InputEventMouseMotion:
			get_viewport().set_input_as_handled()  # before the GUI sees it: the press is the new input, not a click
			var stick := event as InputEventJoypadMotion
			if stick != null and _pushed.has([stick.device, stick.axis]):
				if not stick.is_pressed():
					_pushed.erase([stick.device, stick.axis])
				return
			var mouse := event as InputEventMouseButton  # a double click's second press is the row's click, not an input
			if event.is_pressed() and not event.is_echo() and not (mouse != null and mouse.double_click):
				_take(event)
		return
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	if (key != null and key.physical_keycode in CLEAR_KEYS) or (pad != null and pad.button_index == JOY_BUTTON_X):
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo():
			_clear_focused()
		return
	super(event)


## A volume slider moved (PausePanel.add_sound()): the bus now, and saved at once; the pause panel saves as it closes.
func _volume(place: float, bus: String) -> void:
	Music.set_volume(bus, place)
	if bus == "SFX":
		Tempest.Sound.play("move")  # the effects' level is heard as it moves, as on the pause panel
	elif bus == "Announcer" and not Announcer._speaks():
		Announcer.say("fight")


## The live test: each action's name lights while one of its inputs is held on the device shown; the pad's name.
func _process(delta: float) -> void:
	super(delta)
	if capturing == "" and message.text != "" and not "Warning" in message.text and not message.text.begins_with("Could not") \
			and Engine.get_process_frames() - _said_at > SAY_FRAMES:
		_say("")  # "Attack: cleared" has been read: the hints again (a warning stays till the next change)
	if Menu.Held.quiet and capturing == "" and Menu.Held.at_rest():
		Menu.Held.quiet = false  # the push that was the new input is let go: the next one steps again
	if not LIVE_TEST:
		return
	var pad: int = InputReader.seats[player]
	var dev: Dictionary = _dev()
	for action in Bindings.ACTIONS:
		var held: bool = dev.binds[action].any(_held.bind(pad)) or (kind == "pad" and _own_held(dev, action, pad))
		if held != _lit.get(action, false):
			_lit[action] = held
			_canvas.queue_redraw()
	var pad_name: String = Input.get_joy_name(pad) if pad >= 0 else ""
	if pad >= 0 and (pad_name == "" or pad_name.to_lower().contains("standard gamepad")):  # what a browser calls one it does not know
		pad_name = "Gamepad"
	pad_name = "P%d's gamepad: %s" % [player + 1, pad_name if pad >= 0 else "none yet, press a button on one"]
	if pad_name != _pad_name:
		_pad_name = pad_name
		_show()


## Whether a code is held now; a mouse button anywhere on the screen counts here.
static func _held(code: String, pad: int) -> bool:
	if code.begins_with("mouse:"):
		return Input.is_mouse_button_pressed(int(code.get_slice(":", 1)) as MouseButton)
	return InputReader._held(code, pad)


## Whether a stick itself plays `action` now (Bindings.built_in).
static func _own_held(dev: Dictionary, action: String, pad: int) -> bool:
	var way: int = Bindings.DIRECTIONS.find(action.trim_prefix("smash_")) + (4 if action in Bindings.SMASHES else 0)
	return pad >= 0 and Bindings.built_in(dev, action) in ["Left stick", "Right stick"] and InputReader._down("stick:%d" % way, pad)


## Delete, Backspace or the pad's left face button on a row (or its "+"): the action has no input now.
func _clear_focused() -> void:
	for action: String in _rows:
		if _rows[action].has_focus():
			_dev().binds[action] = []
			_end("%s: cleared" % Bindings.action_name(action) + (_lost(action) if action in Bindings.DIRECTIONS or action == "jump" else ""))
			_save()
			return


## A row picked: that action's next press is its new input, or (`add`, its "+") one more (see _take).
func _capture(action: String, add := false) -> void:
	capturing = action
	adding = add
	Menu.Held.quiet = true  # a push of the stick is the new input, no step to the next line
	_pushed.clear()
	for device: int in Input.get_connected_joypads():
		for axis in JOY_AXIS_TRIGGER_LEFT:
			if absf(Input.get_joy_axis(device, axis as JoyAxis)) >= InputReader.TRIGGER:
				_pushed[[device, axis]] = true
	_say(PROMPTS[kind].replace("Esc", "Bottom button" if Menu.on_pad else "Esc") % Bindings.action_name(action))
	_show()


## A press while capturing: Esc or Back cancels, a reserved input is refused, an input of the device shown replaces
## the action's inputs (or joins them, when adding).
func _take(event: InputEvent) -> void:
	var key := event as InputEventKey
	var button := event as InputEventJoypadButton
	if (key != null and key.physical_keycode == KEY_ESCAPE) or (button != null and (button.button_index == JOY_BUTTON_BACK
			or (kind == "keys" and button.button_index == JOY_BUTTON_A))):  # on the pad's own page the bottom button is an input to give
		_end("")
		return
	var code: String = Bindings.code_of(event)
	if code == "" or (kind == "pad") != (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return  # nothing, or not one of the device shown
	if code.begins_with("stick:") and Bindings.stick_off(_dev(), (event as InputEventJoypadMotion).axis):
		_say("That stick is off: press another")
		return
	if Bindings.reserved(code):
		_say("%s belongs to the game: press another" % Bindings.code_name(code, _joy()))
		return
	var action: String = capturing
	var dev: Dictionary = _dev()
	var swapped: String = Bindings.add(dev, action, code) if adding else Bindings.assign(dev, action, code)
	if code == "stick:%d" % Bindings.DIRECTIONS.find(action):
		dev.binds[action].erase(code)  # its own stick way: the stick plays it by itself, and walks and tilts as well
	var given: String = Bindings.built_in(dev, action) if dev.binds[action].is_empty() else Bindings.codes_name(dev.binds[action], " / ", _joy())
	var text: String = "%s %s" % ["Taken from" if adding else "Swapped with", Bindings.action_name(swapped)] if swapped != "" else "%s: %s" % [
		Bindings.action_name(action), given]
	if swapped != "":
		text += _lost(swapped)
	elif code.begins_with("stick:"):  # what the stick played that way by itself
		var way: int = int(code.get_slice(":", 1))
		var own: String = Bindings.DIRECTIONS[way] if way < 4 else "smash_" + Bindings.DIRECTIONS[way - 4]
		if own != action and (way < 4 or dev.right_stick == "smash"):
			text += _lost(own)
	var shared: String = Bindings.other_keyboard(player, code) if kind == "keys" else ""
	if shared != "":
		text += "   Warning: %s is P%d's %s too" % [Bindings.code_name(code), 2 - player, Bindings.action_name(shared)]
	_end(text)
	_save()


## The warning for an action nothing plays any more, else "".
func _lost(action: String) -> String:
	var dev: Dictionary = _dev()
	var played: bool = not dev.binds[action].is_empty() or Bindings.built_in(dev, action) != "" or (action == "jump" and dev.tap_jump)
	return "" if played else "   Warning: %s has no input now" % Bindings.action_name(action)


## The left stick on or off, or the right stick's mode; the foot says what plays the part of one that is off now.
func _set_stick(id: String, to: Variant) -> void:
	var dev: Dictionary = _dev()
	var was: bool = Bindings.stick_off(dev, JOY_AXIS_LEFT_X if id == "left_stick" else JOY_AXIS_RIGHT_X)
	Bindings.set_stick(dev, id, to)
	var text := ""
	if not was and id == "left_stick" and not to:
		text = "The D-pad moves" + ("" if dev.binds.mod.is_empty() else ", hold %s to walk" % Bindings.codes_name(dev.binds.mod, " / ", _joy()))
	elif not was and id == "right_stick" and to == "off":
		text = "The right stick is off" + ("" if dev.binds.smash.is_empty() else ": %s and a direction smashes" % Bindings.codes_name(dev.binds.smash, " / ", _joy()))
	for action: String in ["jump", "attack", "special", "shield", "grab"]:  # the D-pad was his button for it
		text += _lost(action)
	_end(text)
	_save()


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
	lines[_ids.find("reset")].grab_focus()  # the line that had it is hidden now: the one over it, on the same page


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
	_canvas.queue_redraw()


func _exit_tree() -> void:
	Menu.Held.quiet = false


## True when nothing jumps on this device: no Jump input, and up does not jump either.
static func no_jump(dev: Dictionary) -> bool:
	return dev.binds.jump.is_empty() and not dev.tap_jump


## The chosen player's and device's controls. Players 3 and 4 have only a gamepad; what a stick, Start or Esc plays
## by itself stands first in its line.
func _show() -> void:
	if player >= Bindings.KEYBOARDS:
		kind = "pad"
	var dev: Dictionary = _dev()
	for action: String in _rows:
		var b: Button = _rows[action]
		var own: String = Bindings.built_in(dev, action)
		var given: String = Bindings.codes_name(dev.binds[action], " / ", _joy())
		b.text = "..." if action == capturing else given if own == "" else own if dev.binds[action].is_empty() else own + " / " + given
		if (action in Bindings.DIRECTIONS and b.text == "None") or (action == "jump" and no_jump(dev) and action != capturing):
			b.add_theme_color_override("font_color", Tempest.EMBER)
		else:
			b.remove_theme_color_override("font_color")
		if action == "jump" and dev.binds.jump.is_empty() and dev.tap_jump and action != capturing:  # up jumps: say so
			b.text = ("Stick up" if Bindings.built_in(dev, "up") != "" else Bindings.codes_name(dev.binds.up, " / ", _joy())) + " (tap jump)"
	for id: String in ["left_stick", "right_stick"]:
		lines[_ids.find(id)].visible = kind == "pad"
	_delete.visible = _named() != ""
	_delete.text = "Delete %s's" % _named()
	var note: String = _pad_name.left(54) if kind == "pad" and LIVE_TEST else ""
	besides = PackedStringArray([note, note, note, note])
	_canvas.queue_redraw()
