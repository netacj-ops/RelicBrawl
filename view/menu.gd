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
var _why := Label.new()  # what is wrong with a refused code
var _armed: BaseButton = null  # the button the pad's right face button went down on


func _init() -> void:
	var box: VBoxContainer = panel(self, "", 46, 0.0, true)
	var first: Button = add_button(box, "Local play", local.emit)
	add_button(box, "Host online  (get a code for a friend)", host.emit)
	var row := HBoxContainer.new()
	box.add_child(row)
	_code.placeholder_text = "friend's code"
	_code.custom_minimum_size = Vector2(150, 0)
	_code.text_submitted.connect(join_code)
	row.add_child(_code)
	add_button(row, "Join", func() -> void: join_code(_code.text)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_button(box, "Controls", controls.emit)
	box.add_child(_why)
	_why.visible = false  # until a code is refused: no empty line under the menu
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
	if title == "" or not art:  # the menu and the pause sit on the framed panel; the tall Controls column does not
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


static func add_button(parent: Node, text: String, pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(pressed)
	parent.add_child(b)
	return b


## The pad's right face button presses the focused button on its release, if it went down on it. Feed every event;
## keep what it returns as `armed`. Not marked handled: view/main.gd seats a pad on its first press.
## `armed` is untyped: the button it holds may have been freed since (attack audit #69), and is then dropped.
static func pad_confirm(event: InputEvent, viewport: Viewport, armed: Variant) -> BaseButton:
	if not is_instance_valid(armed):
		armed = null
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


## Joins the room in `text`: a code, or the invite link the host copied (...?join=CODE). A code the room server would
## refuse (3 to 8 letters or digits: net/worker/src/index.js, as net/webrtc_transport.gd checks it) is not tried: it
## stays in the field, and the line under the menu says what is wrong. view/main.gd sends a link's code here too.
func join_code(text: String) -> void:
	var code: String = (text.get_slice("join=", 1) if text.contains("join=") else text).get_slice("&", 0).get_slice("#", 0)
	code = code.strip_edges().to_upper()
	var bad: RegExMatch = RegEx.create_from_string("[^A-Z0-9]").search(code)
	if bad == null and code.length() >= 3 and code.length() <= 8:
		join.emit(code)
		return
	_code.text = code
	_code.grab_focus()
	_why.visible = true
	if code == "":
		_why.text = "Type a code or paste the link"
	elif bad != null:
		_why.text = "Letters and digits only, no \"%s\"" % bad.get_string()
	else:  # each line no wider than the menu's buttons
		_why.text = "Too %s: 3 to 8 letters or digits" % ("short" if code.length() < 3 else "long")
