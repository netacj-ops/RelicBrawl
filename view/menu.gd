class_name Menu
extends CanvasLayer
## The first screen: Local play, Host online, Join with a code (docs/net/DESIGN.md), Controls
## (view/controls_screen.gd), Solo and Archive (two plain lists that open over it). Keyboard, mouse or gamepad: the pad's right face button confirms too (Ultimate's A), on
## its release, like the stage select; the bottom one is back on every other screen (the owner, 2026-12-23: "stay with Nintendo controls") and does nothing on this one, the top.
## Its helpers below also build the pause panel and the controls screen. Esc or the pad's Back: the title (back).
## Every other menu has one back (Esc, a pad's bottom button: is_back()) and a hint bar along its foot (HintBar); Quit on
## desktop only, as a browser tab cannot close itself (decision 152).

signal local
signal host
signal join(code: String)
signal controls
signal back
signal training  # view/training.gd
signal how  # view/moves_screen.gd: how to play, and every fighter's moves
signal credits  # view/credits_screen.gd
signal solo  # a ladder, a horde or a trial was picked on the Solo list (view/solo_screen.gd holds which)

const HINT_BAR := true  # decision 152's hint bar on every menu (false: none)
const KEYS_HINT := "Arrows or Tab: choose      Enter or click: confirm"
const PAD_HINT := "D-pad or stick: choose      Right button: confirm"
const LIST_KEYS := KEYS_HINT + "      Esc: back"  # a ListScreen's hints
const LIST_PAD := "D-pad or stick: choose      Right button: confirm      Bottom button: back"

static var web := OS.has_feature("web")  # no Quit in a browser; tests flip it
static var online := WebRtcTransport.works()  # no WebRTC (desktop): Host and Join greyed out at once; tests flip it
const FOOT := 36.0  # px at the screen's foot kept for the hint line (HintBar)
const NO_ONLINE := "Online play: browser version only"

static var last_code := ""  # the last code joined with: back on the menu (refused, dropped) it is in the field again
var _code := LineEdit.new()
var _why := Label.new()  # what is wrong with a refused code
var _armed: BaseButton = null  # the button the pad's right face button went down on
var _first: Button = null
var _hints := HintBar.new(KEYS_HINT, PAD_HINT)


func _init() -> void:
	var box: VBoxContainer = panel(self, "", 46, 0.0, true)
	var play := HBoxContainer.new()  # Solo and, by Quit, Archive share a row: the column is as tall as it was. Both open over this menu (over())
	box.add_child(play)
	_first = add_button(play, "Local play", local.emit)
	_first.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_button(play, "Solo", func() -> void:
		var list := SoloScreen.new()
		list.play.connect(solo.emit)
		over(self, list)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var alone := HBoxContainer.new()  # two to a row: the column stays on the screen
	box.add_child(alone)
	add_button(alone, "Training", training.emit).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_button(alone, "How to play", how.emit).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hosting: Button = add_button(box, "Host online: get a join code", host.emit)
	hosting.tooltip_text = "Get a code for a friend"
	var row := HBoxContainer.new()
	box.add_child(row)
	_code.placeholder_text = "Friend's code"
	_code.text = last_code  # shown only, never joined by itself: a refused code would be refused again, with no way out
	_code.custom_minimum_size = Vector2(150, 0)
	_code.text_submitted.connect(join_code)
	row.add_child(_code)
	var joining: Button = add_button(row, "Join", func() -> void: join_code(_code.text))
	joining.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var about := HBoxContainer.new()
	box.add_child(about)
	add_button(about, "Controls and sound", controls.emit).size_flags_horizontal = Control.SIZE_EXPAND_FILL  # the volumes and full screen are on that screen too
	if CreditsScreen.SHOWN:
		add_button(about, "Credits", credits.emit).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var last := HBoxContainer.new()
	box.add_child(last)
	add_button(last, "Archive", func() -> void: over(self, ArchiveScreen.new())).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not web:
		add_button(last, "Quit", func() -> void: get_tree().quit()).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_why)
	_why.visible = not online  # else until a code is refused: no empty line under the menu
	_why.text = NO_ONLINE
	if not online:  # play audit 15: said here, not after the fighter and stage selects
		for b: BaseButton in [hosting, joining]:
			b.disabled = true
			b.focus_mode = Control.FOCUS_NONE
		_code.editable = false
		_code.focus_mode = Control.FOCUS_NONE
	add_child(_hints)
	_first.grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	var pad := event as InputEventJoypadButton
	if pad != null and pad.button_index == JOY_BUTTON_A:  # nothing behind this one; ui_accept too, so never the engine's
		get_viewport().set_input_as_handled()
		if pad.pressed:
			_hints.light("Right button: confirm")
		return
	if is_back(event) or (pad != null and pad.pressed and pad.button_index == JOY_BUTTON_BACK):
		get_viewport().set_input_as_handled()
		Tempest.Sound.play("back")
		back.emit()
		return
	if refocus(event, get_viewport(), _first):
		return
	if pad != null and not pad.pressed and pad.button_index == JOY_BUTTON_B and _code.has_focus():
		get_viewport().set_input_as_handled()
		over(self, Letters.new(_code))  # a pad has no keys to type the code with
		return
	wasd(event, get_viewport())
	_armed = pad_confirm(event, get_viewport(), _armed)


## A move, confirm or pad press with no button focused (a click on the backdrop drops it): `first` again, F11 untouched.
## True when the press was used up so.
static func refocus(event: InputEvent, view: Viewport, first: Button) -> bool:
	var pad := event as InputEventJoypadButton
	var nav := pad != null and pad.pressed
	for action: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_accept", &"ui_focus_next"]:
		nav = nav or event.is_action_pressed(action)
	if not nav or first == null or view.gui_get_focus_owner() != null:
		return false
	view.set_input_as_handled()
	first.grab_focus()
	return true


## A screen on layer 10 with a centred column under a title: the menu, the pause panel, the controls screen.
## art: the Tempest backdrop (the causeway at dusk, light rain) under the shade; else the fight shows through it.
## An empty title is the game's logo.
static func panel(screen: CanvasLayer, title: String, font_size: int, shade := 0.6, art := false) -> VBoxContainer:
	screen.layer = 10
	if art:
		Tempest.backdrop(screen, shade)
	else:
		var dim := ColorRect.new()
		dim.color = Color(Tempest.INK, shade)
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		screen.add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(centre)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	if title == "" or not art:  # the menu and the pause sit on the framed panel; the tall Controls column does not
		centre.offset_bottom = -FOOT  # clear of the hint line
		var frame := PanelContainer.new()
		centre.add_child(frame)
		frame.add_child(box)
	else:
		centre.add_child(box)
	if title == "":
		Tempest.logo(box, font_size)
		var gap := Control.new()  # air between the logo and the buttons
		gap.custom_minimum_size = Vector2(0, 14)
		box.add_child(gap)
	else:
		box.add_child(Tempest.heading(title, font_size))
		if not art:  # the tall Controls column has no room for it
			box.add_child(Tempest.divider(220))
	return box


## A plain list under a title on the menu's backdrop, no frame: Solo, Archive, Records (view/solo_screen.gd,
## archive_screen.gd, records_screen.gd). Esc, the pad's Back or its bottom button: back; its right button confirms.
class ListScreen extends CanvasLayer:
	signal back

	var box: VBoxContainer
	var _armed: BaseButton = null
	var _first: Button = null

	func _init(title: String) -> void:
		box = Menu.panel(self, title, 30, 0.55, true)
		box.add_theme_constant_override("separation", 5)  # the Trials rows end above the hint bar
		add_child(Menu.HintBar.new(Menu.LIST_KEYS, Menu.LIST_PAD))

	func _ready() -> void:
		var buttons: Array[Node] = box.find_children("*", "Button", true, false)
		if not buttons.is_empty():
			_first = buttons[0]
			_first.grab_focus()

	func row(text: String, pressed := Callable()) -> Button:
		var b := Button.new()
		b.text = text
		if pressed.is_valid():
			b.pressed.connect(pressed)
		box.add_child(b)
		return b

	func line(text: String, colour := Tempest.CREAM, parent: Node = null) -> Label:
		var l := Label.new()
		l.text = text
		l.add_theme_font_size_override("font_size", 15)
		l.add_theme_color_override("font_color", colour)
		(parent if parent != null else box).add_child(l)
		return l

	func _input(event: InputEvent) -> void:
		if is_queued_for_deletion():
			return
		var key := event as InputEventKey
		var button := event as InputEventJoypadButton
		if (key != null and key.physical_keycode == KEY_ESCAPE) or (button != null and button.button_index in [JOY_BUTTON_BACK, JOY_BUTTON_A]):
			get_viewport().set_input_as_handled()  # the bottom button is ui_accept too: it must not press a row as well
			if event.is_pressed() and not event.is_echo():
				Tempest.Sound.play("back")
				back.emit()
			return
		if Menu.refocus(event, get_viewport(), _first):
			return
		Menu.wasd(event, get_viewport())
		_armed = Menu.pad_confirm(event, get_viewport(), _armed)


## Opens `sub` over `screen` (the menu, or a list): what is under it is hidden and deaf until sub's `back`, which
## closes it and gives the focus back. sub is screen's child, so whoever frees the screen frees it too.
static func over(screen: CanvasLayer, sub: CanvasLayer) -> void:
	var focused: Control = screen.get_viewport().gui_get_focus_owner() if screen.is_inside_tree() else null  # before hide() drops it
	var hidden: Array[CanvasItem] = []
	for c in screen.get_children():
		if c is CanvasItem and c.visible:
			hidden.append(c)
			c.hide()
	screen.set_process_input(false)
	sub.layer = screen.layer + 1
	screen.add_child(sub)
	var close := func() -> void:
		sub.queue_free()
		for c in hidden:
			c.show()
		screen.set_process_input(true)
		if is_instance_valid(focused):
			focused.grab_focus()
	sub.connect(&"back", close, CONNECT_ONE_SHOT)


## Letters and digits to pick with a pad, for the box `edit` (a friend's code on the menu, a name on the fighter select):
## open it with over(). Done, or Start, hands the text in as Enter does; the bottom button goes back and changes nothing.
class Letters extends CanvasLayer:
	signal back

	const CHARS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
	const HINT := "D-pad or stick: choose      Right button: type      Left button: erase      Start: done      Bottom button: back"

	var _edit: LineEdit
	var _shown := Label.new()
	var _first: Button = null
	var _armed: BaseButton = null

	func _init(edit: LineEdit) -> void:
		_edit = edit
		var box: VBoxContainer = Menu.panel(self, edit.placeholder_text.to_upper(), 24, 0.55, true)
		_shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_shown.add_theme_color_override("font_color", Tempest.GOLD)
		_shown.add_theme_font_size_override("font_size", 28)
		box.add_child(_shown)
		var grid := GridContainer.new()
		grid.columns = 9
		box.add_child(grid)
		for c in CHARS:
			var b: Button = Menu.add_button(grid, c, func() -> void: _write(_shown.text + c))
			b.custom_minimum_size = Vector2(54, 0)
			_first = b if _first == null else _first
		var end := HBoxContainer.new()
		end.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_child(end)
		Menu.add_button(end, "Erase", _erase)
		Menu.add_button(end, "Done", _done)
		add_child(Menu.HintBar.new(HINT, HINT))
		_write(edit.text)

	func _ready() -> void:
		_first.grab_focus()

	func _write(text: String) -> void:
		_shown.text = text if _edit.max_length <= 0 else text.left(_edit.max_length)

	func _erase() -> void:
		_shown.text = _shown.text.left(-1)

	func _done() -> void:
		back.emit()
		_edit.text_submitted.emit(_shown.text)

	func _input(event: InputEvent) -> void:
		if is_queued_for_deletion():
			return
		var pad := event as InputEventJoypadButton
		if Menu.is_back(event) or (pad != null and pad.button_index in [JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_START]):
			get_viewport().set_input_as_handled()
			if event.is_pressed() and not event.is_echo():
				Tempest.Sound.play("back" if pad == null or pad.button_index != JOY_BUTTON_START else "click")
				if pad != null and pad.button_index == JOY_BUTTON_X:
					_erase()
				elif pad != null and pad.button_index == JOY_BUTTON_START:
					_done()
				else:
					back.emit()
			return
		if Menu.refocus(event, get_viewport(), _first):
			return
		_armed = Menu.pad_confirm(event, get_viewport(), _armed)


## For every menu at once (view/main.gd has one): a seated pad's d-pad or left stick held on repeats, as a held arrow key
## does, and a direction pressed with nothing focused (a click beside the buttons, a panel just closed) focuses the first
## button of the screen on top. `on`: whether a menu is up.
class Held extends Node:
	const STICK := 0.6
	const WAIT := Vector2i(24, 6)  # frames before the first repeat, and between the next
	const DIRS: Array[JoyButton] = [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]
	const AIMS := {JOY_BUTTON_DPAD_UP: Vector2.UP, JOY_BUTTON_DPAD_DOWN: Vector2.DOWN, JOY_BUTTON_DPAD_LEFT: Vector2.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT}

	var on: Callable
	var _was := []  # [the pad, the direction] held last frame, or empty
	var _for := 0

	func _init(when: Callable) -> void:
		on = when

	func _physics_process(_delta: float) -> void:
		var now: Array = held()
		if now != _was or now.is_empty():
			_for = 0
		else:
			_for = _for + 1 if on.call() else -1000000  # held since the fight: no push in a menu, until it is let go
		_was = now
		if _for >= WAIT.x and (_for - WAIT.x) % WAIT.y == 0:
			var e := InputEventJoypadButton.new()  # the d-pad's press again: every screen knows it, the stick's too
			e.device = now[0]
			e.button_index = now[1]
			e.pressed = true
			get_viewport().push_input(e)

	static func held() -> Array:
		for device: int in InputReader.seats.filter(func(d: int) -> bool: return d >= 0):
			var v := Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
			for d in DIRS:
				if Input.is_joy_button_pressed(device, d) or v.dot(AIMS[d]) > STICK:
					return [device, d]
		return []

	func _unhandled_input(event: InputEvent) -> void:
		if get_viewport().gui_get_focus_owner() != null or not on.call():
			return
		var best: Button = null
		for b: Button in get_parent().find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and not b.disabled and b.focus_mode == Control.FOCUS_ALL \
					and (best == null or b.get_canvas_layer_node().layer > best.get_canvas_layer_node().layer):
				best = b
		Menu.refocus(event, get_viewport(), best)


static func add_button(parent: Node, text: String, pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(pressed)
	parent.add_child(b)
	return b


## The pad's right face button presses the focused button on its release, if it went down on it. With `back`, the
## screen's way back, the bottom one moves the focus to that button, and presses it once it is there: nobody who means
## to confirm leaves by surprise (an Xbox pad's A; the results, the pause, a replay's panel). Feed every event; keep what it returns as `armed`. The right button is not marked
## handled: view/main.gd seats a pad on its first press. The bottom one is Godot's own ui_accept as well, so the
## engine pressed the button a second time on the same release: Restart and Menu on the pause skipped their "Press
## again", and the menu opened its next screen twice. Its release is marked handled, and its press too once the pad
## has a seat.
## shortcut: a pad's very first press, on the bottom button, still reaches the engine (it must reach main.gd), so that
## one button is drawn pressed until the focus moves; seat pads before the menus if that is ever seen.
## `armed` is untyped: the button it holds may have been freed since (attack audit #69), and is then dropped.
static func pad_confirm(event: InputEvent, viewport: Viewport, armed: Variant, back: Button = null) -> BaseButton:
	if not is_instance_valid(armed):
		armed = null
	var b := event as InputEventJoypadButton
	if b == null or not (b.button_index == JOY_BUTTON_B or (back != null and b.button_index == JOY_BUTTON_A)):
		return armed
	var focused := viewport.gui_get_focus_owner() as BaseButton
	if b.pressed:
		if b.button_index == JOY_BUTTON_A and b.device in InputReader.seats:
			viewport.set_input_as_handled()
		if b.button_index == JOY_BUTTON_A and focused != back:
			Tempest.Sound.play("back")
			back.grab_focus()
			return null
		return focused
	if focused != null and focused == armed and not focused.disabled:
		click(focused)
	if b.button_index == JOY_BUTTON_A:
		viewport.set_input_as_handled()
	return null


const WASD := {KEY_W: SIDE_TOP, KEY_S: SIDE_BOTTOM, KEY_A: SIDE_LEFT, KEY_D: SIDE_RIGHT}  # keyboard 1's own keys, as the arrows


## W, A, S and D move the focus as the arrows do, on every menu (the stage select has its own): a player who fights
## with them pauses and finds them dead. Never while a name or a code is typed; on a slider A and D set it.
static func wasd(event: InputEvent, viewport: Viewport) -> void:
	var key := event as InputEventKey
	var focused: Control = viewport.gui_get_focus_owner()
	if key == null or not key.pressed or not WASD.has(key.physical_keycode) or focused == null or focused is LineEdit:
		return
	var side: int = WASD[key.physical_keycode]
	var slider := focused as Slider
	if slider != null and side in [SIDE_LEFT, SIDE_RIGHT]:
		slider.value += slider.step * (-1.0 if side == SIDE_LEFT else 1.0)
		return
	var next: Control = focused.find_valid_focus_neighbor(side as Side)
	if next != null:
		next.grab_focus()


## True for a press of a menu's one back: Esc, or a pad's bottom button (Special, as the selects' back).
static func is_back(event: InputEvent) -> bool:
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	if not event.is_pressed() or event.is_echo():
		return false
	return (key != null and key.physical_keycode == KEY_ESCAPE) or (pad != null and pad.button_index == JOY_BUTTON_A)


static var on_pad := false  # the last device used was a pad: every hint bar opens on it, not only the one that saw it
static var last_pad := -1  # that pad: the hint bars name its buttons as it prints them (Bindings.pad_words)


## A line of hints along a screen's foot (`top`: its head, clear of the HUD's cards): `keys` until a pad is used, then
## `pad`, and back on a key or the mouse. Hidden when HINT_BAR is off.
class HintBar extends Label:
	var keys := ""
	var pad := ""
	var _lit := 0  # light() calls still showing

	func _init(on_keys: String, on_pad_text: String, top := false) -> void:
		visible = HINT_BAR
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		offset_top = 6 if top else -34
		offset_bottom = 28 if top else -12
		horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_theme_font_override("font", Tempest.BODY)
		add_theme_font_size_override("font_size", 15)
		add_theme_color_override("font_color", Tempest.MUTED)
		set_texts(on_keys, on_pad_text)

	func set_texts(on_keys: String, on_pad_text: String) -> void:
		keys = on_keys
		pad = on_pad_text
		text = Bindings.pad_words(pad, Menu.last_pad) if Menu.on_pad else keys

	## Only this part of the hints, in gold, for a second: the button he was looking for.
	func light(part: String) -> void:
		_lit += 1
		text = Bindings.pad_words(part, Menu.last_pad)
		add_theme_color_override("font_color", Tempest.GOLD)
		get_tree().create_timer(1.0).timeout.connect(func() -> void:
			_lit -= 1
			if _lit == 0:
				add_theme_color_override("font_color", Tempest.MUTED)
				set_texts(keys, pad))

	func _input(event: InputEvent) -> void:
		if Menu.saw(event) and _lit == 0:
			text = Bindings.pad_words(pad, Menu.last_pad) if Menu.on_pad else keys


## Notes the device an event came from (on_pad), for every hint; false for one that says nothing (the mouse moving, a
## stick at rest).
static func saw(event: InputEvent) -> bool:
	var stick := event as InputEventJoypadMotion
	if event is InputEventJoypadButton or (stick != null and absf(stick.axis_value) > 0.5):
		on_pad = true
		last_pad = event.device
	elif event is InputEventKey or event is InputEventMouseButton:
		on_pad = false
	else:
		return false
	return true


## What a click does: a toggle flips (its toggled signal), then pressed.
static func click(b: BaseButton) -> void:
	if b.toggle_mode:
		b.button_pressed = not b.button_pressed
	b.pressed.emit()


## Joins the room in `text`: a code, or the invite link the host copied (...?join=CODE). A code the room server would
## refuse (3 to 8 letters or digits: net/worker/src/index.js, as net/webrtc_transport.gd checks it) is not tried: it
## stays in the field, and the line under the menu says what is wrong. view/main.gd sends a link's code here too.
func join_code(text: String) -> void:
	var code: String = (text.get_slice("join=", 1) if text.contains("join=") else text).get_slice("&", 0).get_slice("#", 0)
	code = code.strip_edges().to_upper()
	var bad: RegExMatch = RegEx.create_from_string("[^A-Z0-9]").search(code)
	if bad == null and code.length() >= 3 and code.length() <= 8:
		if online:
			last_code = code
			join.emit(code)
			return
	_code.text = code
	if online:
		_code.grab_focus()
	_why.visible = true
	if not online:  # a link's ?join= on desktop: the menu says why instead of failing after the fighter select
		_why.text = NO_ONLINE
	elif code == "":
		_why.text = "Type a code or paste the link"
	elif bad != null:
		_why.text = "Letters and digits only, no \"%s\"" % bad.get_string()
	else:  # each line no wider than the menu's buttons
		_why.text = "Too %s: 3 to 8 letters or digits" % ("short" if code.length() < 3 else "long")
