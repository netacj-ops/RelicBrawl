class_name Menu
extends CanvasLayer
## The first screen: Local play, Host online, Join with a code (docs/net/DESIGN.md), Controls
## (view/controls_screen.gd). Keyboard, mouse or gamepad: the pad's right face button confirms too (Ultimate's A), on
## its release, like the stage select; here and on the pause the bottom one does too (an Xbox pad's A, play audit #12).
## Its helpers below also build the pause panel and the controls screen. Esc or the pad's Back: the title (back).
## Every other menu has one back (Esc, a pad's bottom button: is_back()) and a hint bar along its foot (HintBar); Quit on
## desktop only, as a browser tab cannot close itself (decision 152).

signal local
signal host
signal join(code: String)
signal controls
signal back

const HINT_BAR := true  # decision 152's hint bar on every menu (false: none)
const KEYS_HINT := "Arrows or Tab: choose      Enter or click: confirm"
const PAD_HINT := "D-pad or stick: choose      Bottom or right button: confirm"

static var web := OS.has_feature("web")  # no Quit in a browser; tests flip it
static var online := WebRtcTransport.works()  # no WebRTC (desktop): Host and Join greyed out at once; tests flip it
const NO_ONLINE := "Online play: browser version only"

var _code := LineEdit.new()
var _why := Label.new()  # what is wrong with a refused code
var _armed: BaseButton = null  # the button the pad's right face button went down on
var _first: Button = null


func _init() -> void:
	var box: VBoxContainer = panel(self, "", 46, 0.0, true)
	_first = add_button(box, "Local play", local.emit)
	var hosting: Button = add_button(box, "Host online", host.emit)
	hosting.tooltip_text = "Get a code for a friend"
	var row := HBoxContainer.new()
	box.add_child(row)
	_code.placeholder_text = "Friend's code"
	_code.custom_minimum_size = Vector2(150, 0)
	_code.text_submitted.connect(join_code)
	row.add_child(_code)
	var joining: Button = add_button(row, "Join", func() -> void: join_code(_code.text))
	joining.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_button(box, "Controls", controls.emit)
	if not web:
		add_button(box, "Quit", func() -> void: get_tree().quit())
	box.add_child(_why)
	_why.visible = not online  # else until a code is refused: no empty line under the menu
	_why.text = NO_ONLINE
	if not online:  # play audit 15: said here, not after the fighter and stage selects
		for b: BaseButton in [hosting, joining]:
			b.disabled = true
			b.focus_mode = Control.FOCUS_NONE
		_code.editable = false
		_code.focus_mode = Control.FOCUS_NONE
	add_child(HintBar.new(KEYS_HINT, PAD_HINT))
	_first.grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	if event.is_pressed() and not event.is_echo() and ((key != null and key.physical_keycode == KEY_ESCAPE) or
			(pad != null and pad.button_index == JOY_BUTTON_BACK)):
		get_viewport().set_input_as_handled()
		Tempest.Sound.play("back")
		back.emit()
		return
	var nav := pad != null and pad.pressed  # a move, confirm or pad press with no button focused (a click on the
	for action: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_accept", &"ui_focus_next"]:
		nav = nav or event.is_action_pressed(action)  # backdrop drops it): the first button again, F11 untouched
	if nav and get_viewport().gui_get_focus_owner() == null:
		get_viewport().set_input_as_handled()
		_first.grab_focus()
		return
	_armed = pad_confirm(event, get_viewport(), _armed, true)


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


## The pad's right face button presses the focused button on its release, if it went down on it; with `bottom` the
## bottom one too (an Xbox pad's A). Feed every event; keep what it returns as `armed`. Not marked handled:
## view/main.gd seats a pad on its first press.
## `armed` is untyped: the button it holds may have been freed since (attack audit #69), and is then dropped.
static func pad_confirm(event: InputEvent, viewport: Viewport, armed: Variant, bottom := false) -> BaseButton:
	if not is_instance_valid(armed):
		armed = null
	var b := event as InputEventJoypadButton
	if b == null or not (b.button_index == JOY_BUTTON_B or (bottom and b.button_index == JOY_BUTTON_A)):
		return armed
	var focused := viewport.gui_get_focus_owner() as BaseButton
	if b.pressed:
		return focused
	if focused != null and focused == armed and not focused.disabled:
		click(focused)
	return null


## True for a press of a menu's one back: Esc, or a pad's bottom button (Special, as the selects' back).
static func is_back(event: InputEvent) -> bool:
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	if not event.is_pressed() or event.is_echo():
		return false
	return (key != null and key.physical_keycode == KEY_ESCAPE) or (pad != null and pad.button_index == JOY_BUTTON_A)


static var on_pad := false  # the last device used was a pad: every hint bar opens on it, not only the one that saw it


## A line of hints along a screen's foot (`top`: its head, clear of the HUD's cards): `keys` until a pad is used, then
## `pad`, and back on a key or the mouse. Hidden when HINT_BAR is off.
class HintBar extends Label:
	var keys := ""
	var pad := ""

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
		text = pad if Menu.on_pad else keys

	func _input(event: InputEvent) -> void:
		var stick := event as InputEventJoypadMotion
		if event is InputEventJoypadButton or (stick != null and absf(stick.axis_value) > 0.5):
			Menu.on_pad = true
		elif event is InputEventKey or event is InputEventMouseButton:
			Menu.on_pad = false
		else:
			return
		text = pad if Menu.on_pad else keys


## HintBar on an open scene: "Esc: resume" as the button's picture and its word in the small pixel face, its middle at `y`.
class OpenHint extends HintBar:
	const PICTURES := {"Stick": "stick", "Right button": "joy:1", "Bottom button": "joy:0", "Start": "joy:6"}  # else a key cap

	func _init(on_keys: String, on_pad_text: String, y: float) -> void:
		super(on_keys, on_pad_text)
		offset_top = y - 548
		offset_bottom = y - 532
		for c: StringName in [&"font_color", &"font_shadow_color", &"font_outline_color"]:
			add_theme_color_override(c, Color.TRANSPARENT)  # _draw shows the line

	func _draw() -> void:
		var x := 0.0
		for pass_no in 2:  # measure (off the screen), then draw
			for part in text.split("      "):
				var at := Vector2(x, 8) if pass_no == 1 else Vector2(0, -900)
				var key: String = part.get_slice(": ", 0)
				var word: String = part.get_slice(": ", 1).to_upper()
				var w: float = Tempest.button(self, at, PICTURES[key]) if PICTURES.has(key) else Tempest.cap(self, at, key.to_upper())
				Tempest.pixels(self, at + Vector2(w + 6, 0), word, Tempest.CREAM, Tempest.UNDER, -1)
				x += w + 6 + Tempest.pixel_width(word) + 22
			if pass_no == 0:
				x = roundf((size.x - x + 22) / 2.0)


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
