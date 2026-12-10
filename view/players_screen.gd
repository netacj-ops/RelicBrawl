class_name PlayersScreen
extends CanvasLayer
## The Players screen (MVP §2.1), between the menu's Local play and the stage select, like Ultimate's: a card per player
## in his colour with its type, HMN, CPU or OFF, and what drives it. P1 is always a human: keyboard 1, the mouse and his
## gamepad. P2 is a human on keyboard 2 (and his gamepad) or a CPU. P3 and P4 are a CPU or OFF, and a human while a
## gamepad is seated there. The slots stay contiguous, so slot i is fighter i and at least 2 are on. A click on a type
## changes it; a human card's gamepad line moves the next pad to it. A gamepad's first press here seats it by
## InputReader.join's rule and makes its slot a human, and does nothing else. Mouse, keys (arrows, Tab, Space) or pad
## (d-pad, stick, the right face button). Fight, Enter or Start go on to the stage select, on the release; Back, Esc,
## the pad's Back or its bottom face button go back. The slots are view/main.gd's, for the session.

signal fight
signal back
signal joined(device: int)

const HMN := "HMN"
const CPU := "CPU"
const OFF := "OFF"
const DEVICES: PackedStringArray = ["Keyboard 1 + mouse", "Keyboard 2", "", ""]  # a human's, besides his gamepad
const JOIN := "Press a button on a gamepad to join"
const HINT := "Click, or arrows or stick then Space or the right button: change      Enter or Start: fight      Esc or Back: back"

var slots: Array[String]  # view/main.gd's, changed here
var _cards: Array[Control] = []
var _types: Array[Button] = []
var _devices: Array[Label] = []
var _pads: Array[Button] = []
var _joins: Array[Label] = []
var _fight: Button
var _armed: BaseButton = null
var _go := false  # Enter or Start went down here: its release goes on


func _init(slots_: Array[String], colours: Array[Color]) -> void:
	slots = slots_
	var box: VBoxContainer = Menu.panel(self, "PLAYERS", 30, 0.85)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	for i in slots.size():
		var card := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = colours[i].darkened(0.75)
		style.border_color = colours[i]
		style.set_border_width_all(3)
		style.set_content_margin_all(10)
		card.add_theme_stylebox_override("panel", style)
		row.add_child(card)
		_cards.append(card)
		var col := VBoxContainer.new()
		card.add_child(col)
		var tag: Label = _label(col, "P%d" % (i + 1))
		tag.add_theme_font_size_override("font_size", 28)
		tag.add_theme_color_override("font_color", colours[i])
		var type: Button = Menu.add_button(col, "", _cycle_type.bind(i))
		if i == 0:  # the owner is always player 1 (MVP §2.1)
			type.disabled = true
			type.focus_mode = Control.FOCUS_NONE
		_types.append(type)
		_devices.append(_label(col, ""))
		var pad: Button = Menu.add_button(col, "", _cycle_pad.bind(i))
		pad.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # a long gamepad name takes a second line
		_pads.append(pad)
		_joins.append(_label(col, ""))
	var end := HBoxContainer.new()
	end.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(end)
	_fight = Menu.add_button(end, "Fight", fight.emit)
	_fight.custom_minimum_size = Vector2(160, 0)
	Menu.add_button(end, "Back", back.emit)
	var hint: Label = _label(box, HINT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 14)
	_show()


## Slot i becomes `type`, and the slots stay contiguous: an OFF slot turns off the slots after it, a slot that is on
## turns on the OFF slots before it, as CPUs.
static func set_slot(slots_: Array[String], i: int, type: String) -> void:
	slots_[i] = type
	for k in slots_.size():
		if k < i and slots_[k] == OFF:
			slots_[k] = CPU
		elif k > i and type == OFF:
			slots_[k] = OFF


## True while slot i has a device for a human: P1 keyboard 1, P2 his gamepad or keyboard 2 (InputReader.on_keys), P3
## and P4 their gamepad. view/main.gd lets the CPU play a human slot without one.
static func has_device(i: int) -> bool:
	return i == 0 or InputReader.has_pad(i) or InputReader.on_keys(i)


func _process(_delta: float) -> void:
	_show()


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	var pad := event as InputEventJoypadButton
	if pad != null and pad.pressed and not pad.device in InputReader.seats:
		get_viewport().set_input_as_handled()  # a friend joining must not press the focused button or go back
		joined.emit(pad.device)
		_show()
		return
	var key := event as InputEventKey
	var code: int = key.physical_keycode if key != null else KEY_NONE
	var button: int = pad.button_index if pad != null else JOY_BUTTON_INVALID
	if code == KEY_ESCAPE or button in [JOY_BUTTON_BACK, JOY_BUTTON_A]:
		get_viewport().set_input_as_handled()  # the bottom button is ui_accept too: it must not press the focused button
		if event.is_pressed() and not event.is_echo():
			back.emit()
	elif code in [KEY_ENTER, KEY_KP_ENTER] or button == JOY_BUTTON_START:
		get_viewport().set_input_as_handled()  # Enter is ui_accept too
		if event.is_pressed():
			_go = true
		elif _go:
			_go = false
			fight.emit()
	else:
		_armed = Menu.pad_confirm(event, get_viewport(), _armed)


## A type clicked: P2 HMN (on keyboard 2) or CPU; P3 and P4 CPU or OFF, and HMN only while a gamepad is seated there. A
## slot that stops being a human lets its gamepad go: its next press joins again.
func _cycle_type(i: int) -> void:
	var order: Array[String] = [CPU, OFF]
	if i == 1:
		order = [HMN, CPU]
	elif InputReader.has_pad(i):
		order = [HMN, CPU, OFF]
	var type: String = order[(order.find(slots[i]) + 1) % order.size()]
	set_slot(slots, i, type)
	if i == 1:
		InputReader.keyboard_2 = type == HMN
	for k in slots.size():
		if slots[k] != HMN:
			InputReader.seats[k] = -1
	_show()


## A human card's gamepad clicked: the next of "none" and every connected pad. A pad seated elsewhere moves here, and the
## slot it leaves becomes a CPU if that leaves it no device (P1 and a keyboard-2 P2 keep theirs); so does this one at
## "none".
func _cycle_pad(i: int) -> void:
	var pads: Array[int] = [-1]
	for d: int in Input.get_connected_joypads() + InputReader.seats:  # a seated pad is connected (and a test's fake one)
		if not d in pads:
			pads.append(d)
	pads.sort()
	var pad: int = pads[(pads.find(InputReader.seats[i]) + 1) % pads.size()]
	var from: int = InputReader.seats.find(pad) if pad >= 0 else -1
	if from >= 0:
		InputReader.seats[from] = -1
	InputReader.seats[i] = pad
	for k: int in [from, i]:
		if k >= 0 and not has_device(k):
			set_slot(slots, k, CPU)
	if slots[i] != HMN:
		_types[i].grab_focus()  # its gamepad line goes
	_show()


## The cards as the slots and the seats are now: a pad can join or be unplugged at any time.
func _show() -> void:
	var next: int = InputReader.free_seat()
	for i in slots.size():
		var human: bool = slots[i] == HMN
		var pad: int = InputReader.seats[i]
		_cards[i].modulate.a = 0.5 if slots[i] == OFF else 1.0
		_types[i].text = slots[i]
		_devices[i].text = DEVICES[i] if human else ""
		_pads[i].visible = human
		_pads[i].text = "Gamepad: " + (pad_name(pad) if pad >= 0 else "none")
		_joins[i].text = JOIN if i == next else ""
	if is_inside_tree() and get_viewport().gui_get_focus_owner() == null:
		_fight.grab_focus()


static func pad_name(device: int) -> String:
	var n: String = Input.get_joy_name(device)
	return "%s #%d" % [n, device + 1] if n != "" else "#%d" % (device + 1)  # a browser names every standard pad alike


func _label(parent: Node, text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(180, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l
