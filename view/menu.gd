class_name Menu
extends CanvasLayer
## The first screen: Local play, Host online, Join with a code (docs/net/DESIGN.md), Controls
## (view/controls_screen.gd). Keyboard, mouse or gamepad: the pad's right face button confirms too (Ultimate's A), on
## its release, like the stage select. Its helpers below also build the pause panel and the controls screen.

signal local
signal host
signal join(code: String)
signal controls

var _code := LineEdit.new()
var _armed: BaseButton = null  # the button the pad's right face button went down on


func _init() -> void:
	var box: VBoxContainer = panel(self, "", 46, 0.0, true)
	var first: Button = add_button(box, "Local play", local.emit)
	add_button(box, "Host online  (get a code for a friend)", host.emit)
	var row := HBoxContainer.new()
	box.add_child(row)
	_code.placeholder_text = "friend's code"
	_code.max_length = 5
	_code.custom_minimum_size = Vector2(150, 0)
	_code.text_submitted.connect(func(_t: String) -> void: _join())
	row.add_child(_code)
	add_button(row, "Join", _join).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_button(box, "Controls", controls.emit)
	first.grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	_armed = pad_confirm(event, get_viewport(), _armed)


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
	centre.add_child(box)
	if title == "":
		Tempest.logo(box, font_size)
		var gap := Control.new()  # air between the logo and the buttons
		gap.custom_minimum_size = Vector2(0, 14)
		box.add_child(gap)
	else:
		box.add_child(Tempest.heading(title, font_size))
	return box


static func add_button(parent: Node, text: String, pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(pressed)
	parent.add_child(b)
	return b


## The pad's right face button presses the focused button on its release, if it went down on it. Feed every event;
## keep what it returns as `armed`. Not marked handled: view/main.gd seats a pad on its first press.
static func pad_confirm(event: InputEvent, viewport: Viewport, armed: BaseButton) -> BaseButton:
	var b := event as InputEventJoypadButton
	if b == null or b.button_index != JOY_BUTTON_B:
		return armed
	var focused := viewport.gui_get_focus_owner() as BaseButton
	if b.pressed:
		return focused
	if focused != null and focused == armed and not focused.disabled:
		click(focused)
	return null


## What a click does: a toggle flips (its toggled signal), then pressed.
static func click(b: BaseButton) -> void:
	if b.toggle_mode:
		b.button_pressed = not b.button_pressed
	b.pressed.emit()


func _join() -> void:
	var code: String = _code.text.strip_edges().to_upper()
	if code.length() == 5:
		join.emit(code)
	else:
		_code.grab_focus()
