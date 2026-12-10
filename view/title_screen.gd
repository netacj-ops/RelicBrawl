class_name TitleScreen
extends CanvasLayer
## The title (the owner's direction B, made calm: "more subtle"): the causeway at dusk, the Gladiator and the Ronin
## in their idles facing each other, light pixelfx rain, a slow swell of light in the far clouds, the logo, and a
## gently pulsing PRESS START. Any key, click or pad button goes on to the menu. view/main.gd opens it first.

signal start

const DECK := 437.0  # the causeway's walking line on the plate, in view px
const GRADE := Color(0.86, 0.8, 0.88)  # the fighters, toned into the dusk (the approved sample's grade)

var _t := 0.0
var _press := Label.new()
var _glow := ColorRect.new()
var _fighters: Array[FramePlayer] = []
var _gone := false


func _init() -> void:
	layer = 10
	var bg := TextureRect.new()
	bg.texture = Tempest.TITLE_BG
	add_child(bg)
	_glow.color = Color(1.0, 0.72, 0.6, 0.0)  # the swell in the clouds: a faint warm wash, no bolt
	_glow.size = Vector2(960, 330)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_glow)
	var stage := Node2D.new()  # the two warriors, at their drawn size, on the deck
	add_child(stage)
	for spec: Array in [["gladiator", 300.0, false], ["ronin", 660.0, true]]:
		var f := FramePlayer.new(spec[0])
		f.position = Vector2(spec[1], DECK)
		if spec[2]:
			f.scale.x = -1.0  # facing left: mirrored about the anchor (the node's position)
		f.modulate = GRADE
		stage.add_child(f)
		_fighters.append(f)
	var rain := Tempest.Rain.new()
	rain.alpha = 0.3
	add_child(rain)
	var column := VBoxContainer.new()
	column.position = Vector2(0, 74)
	column.size = Vector2(960, 0)
	add_child(column)
	Tempest.logo(column, 60)
	_press.text = "P R E S S   S T A R T"
	_press.add_theme_font_override("font", Tempest.HEAD)
	_press.add_theme_font_size_override("font_size", 16)
	_press.add_theme_color_override("font_color", Tempest.CREAM)
	_press.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_press.position = Vector2(0, 486)
	_press.size = Vector2(960, 24)
	add_child(_press)


func _process(delta: float) -> void:
	_t += delta
	var frame := int(_t * 60.0)
	for k in _fighters.size():
		var f: FramePlayer = _fighters[k]
		f.play("idle", frame + k * 23)  # out of step, like two people
	_press.modulate.a = 0.8 + 0.2 * cos(_t * TAU / 2.4)  # a slow breath, 2.4 s
	var w := fposmod(_t, 9.0) - 6.0  # every 9 s, a 1/3 s swell of light far off
	_glow.color.a = 0.08 * sin(PI * w / 0.33) if w >= 0.0 and w < 0.33 else 0.0


func _input(event: InputEvent) -> void:
	if _gone or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton:
		_gone = true
		get_viewport().set_input_as_handled()
		var fade := ColorRect.new()  # a short fade to the menu: calm, no transition effect
		fade.color = Color(Tempest.INK, 0.0)
		fade.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(fade)
		create_tween().tween_property(fade, "color:a", 1.0, 0.25).finished.connect(start.emit)

