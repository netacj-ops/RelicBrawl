class_name TitleScreen
extends CanvasLayer
## The title (the owner's direction B, made calm: "more subtle"): the causeway at dusk, the Gladiator and the Ronin
## in their idles facing each other, light pixelfx rain, a slow swell of light in the far clouds, the logo, and a
## gently pulsing PRESS START. Any key, click or pad button goes on to the menu. view/main.gd opens it first.

signal start

const DECK := 437.0  # the causeway's walking line on the plate, in view px
const GRADE := Color(0.86, 0.8, 0.88)  # the fighters, toned into the dusk (the approved sample's grade)
const SIZE := 0.85  # the fighters' size on the card (art/reference/owner_title_target.png): small, far out on the bridge
const FOG := Color(0.31, 0.26, 0.28)  # the veil over the sea, the bridge and the fighters (measured off the target)

var _t := 0.0
var _press := Label.new()
var _glow := ColorRect.new()
var _fighters: Array[FramePlayer] = []
var _x := PackedFloat32Array([192.0, 768.0])  # where each one stood when this beat started, in view px
var _beat := 0  # the duel's beat (BEATS), and the frame it started on
var _beat_at := 0

## The duel behind the logo (the owner: "this should be animated where they are fighting in the backround"): their
## real moves, scripted so it stays on the bridge and calm. [gladiator's move, his px a frame, the Ronin's, his, frames];
## a move shorter than its beat finishes in his idle. They walk in from the reference's standoff once, then the
## exchange (from LOOP) repeats.
const BEATS := [
	["idle", 0.0, "idle", 0.0, 60],
	["walk", 1.15, "walk", -1.15, 200],
	["idle", 0.0, "idle", 0.0, 40],
	["ftilt", 0.0, "shield", 0.0, 44],
	["spot_dodge", 0.0, "dash_attack", -2.0, 36],
	["idle", 0.0, "roll_b", 2.0, 36],
	["fsmash", 0.0, "idle", 0.0, 60],
	["hit", -1.0, "jab1", 0.0, 24],
	["hit", -1.0, "jab2", 0.0, 24],
	["walk", 1.0, "idle", 0.0, 48],
	["shield", 0.0, "fsmash", 0.0, 50],
	["roll_b", -2.0, "idle", 0.0, 36],
	["walk", 1.2, "idle", 0.0, 60],
]
const LOOP := 2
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
	var light: Dictionary = StageView.info("causeway").get("light", {})
	for spec: Array in [["gladiator", 192.0, false], ["ronin", 768.0, true]]:  # the standoff, clear of the middle posts
		var f := FramePlayer.new(spec[0])
		f.position = Vector2(spec[1], DECK)
		f.set_light(light)
		f.scale = Vector2(-SIZE if spec[2] else SIZE, SIZE)  # facing left: mirrored about the anchor (his feet)
		f.modulate = GRADE
		stage.add_child(f)
		_fighters.append(f)
	var veil := TextureRect.new()  # the fog: none in the sky, thickening down to the sea
	var ramp := Gradient.new()
	ramp.set_color(0, Color(FOG, 0.0))
	ramp.set_color(1, Color(FOG, 0.34))
	ramp.add_point(0.45, Color(FOG, 0.3))
	var tex := GradientTexture2D.new()
	tex.gradient = ramp
	tex.fill_from = Vector2(0, 0.42)
	tex.fill_to = Vector2(0, 0.72)
	tex.width = 4
	tex.height = 540
	veil.texture = tex
	veil.stretch_mode = TextureRect.STRETCH_SCALE
	veil.size = Vector2(960, 540)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	var rain := Tempest.Rain.new()
	rain.alpha = 0.3
	add_child(rain)
	var column := VBoxContainer.new()
	column.position = Vector2(0, 62)
	column.size = Vector2(960, 0)
	add_child(column)
	Tempest.logo(column, 62)
	_press.text = "P R E S S   S T A R T"
	_press.add_theme_font_override("font", Tempest.HEAD)
	_press.add_theme_font_size_override("font_size", 16)
	_press.add_theme_color_override("font_color", Tempest.CREAM)
	_press.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_press.position = Vector2(0, 455)
	_press.size = Vector2(960, 24)
	add_child(_press)


func _process(delta: float) -> void:
	_t += delta
	var frame := int(_t * 60.0)
	var beat: Array = BEATS[_beat]
	if frame - _beat_at >= int(beat[4]):
		for k in 2:
			_x[k] += float(beat[k * 2 + 1]) * int(beat[4])
		_beat = _beat + 1 if _beat + 1 < BEATS.size() else LOOP
		if _beat == LOOP:
			_x = PackedFloat32Array([192.0 + 1.15 * 200, 768.0 - 1.15 * 200])  # the exchange always starts here
		_beat_at = frame
		beat = BEATS[_beat]
	var t: int = frame - _beat_at
	for k in _fighters.size():
		var f: FramePlayer = _fighters[k]
		var move: String = beat[k * 2]
		f.position.x = _x[k] + float(beat[k * 2 + 1]) * t
		var length: int = int(f.anims.get(move, {}).get("len", 0))
		if move == "idle" or move == "walk" or move == "shield" or t < length:
			f.play(move, t if move != "idle" else frame + k * 23)  # idles out of step, like two people
		else:
			f.play("idle", frame + k * 23)
	_press.modulate.a = 0.8 + 0.2 * cos(_t * TAU / 2.4)  # a slow breath, 2.4 s
	var w := fposmod(_t, 9.0) - 6.0  # every 9 s, a 1/3 s swell of light far off
	_glow.color.a = 0.08 * sin(PI * w / 0.33) if w >= 0.0 and w < 0.33 else 0.0


func _input(event: InputEvent) -> void:
	if _gone or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton:
		_gone = true
		get_viewport().set_input_as_handled()
		start.emit()  # main.gd's transition (a far bolt, the veil draining like rain) takes it to the menu
