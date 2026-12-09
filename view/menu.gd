class_name Menu
extends CanvasLayer
## The first screen: Local play, Host online, Join with a code (docs/net/DESIGN.md). Keyboard, mouse or gamepad.

signal local
signal host
signal join(code: String)

var _code := LineEdit.new()


func _init() -> void:
	layer = 10
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	centre.add_child(box)
	var title := Label.new()
	title.text = "RELIC BRAWL"
	title.add_theme_font_size_override("font_size", 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var first: Button = _button(box, "Local play", local.emit)
	_button(box, "Host online  (get a code for a friend)", host.emit)
	var row := HBoxContainer.new()
	box.add_child(row)
	_code.placeholder_text = "friend's code"
	_code.max_length = 5
	_code.custom_minimum_size = Vector2(150, 0)
	_code.text_submitted.connect(func(_t: String) -> void: _join())
	row.add_child(_code)
	_button(row, "Join", _join).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	first.grab_focus.call_deferred()


func _button(parent: Node, text: String, pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(pressed)
	parent.add_child(b)
	return b


func _join() -> void:
	var code: String = _code.text.strip_edges().to_upper()
	if code.length() == 5:
		join.emit(code)
	else:
		_code.grab_focus()
