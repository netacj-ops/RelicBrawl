class_name TitleScreen
extends CanvasLayer
## The title (the owner's direction B, made calm: "more subtle"; then "the new Causeway map. The new fighters fighting
## each other"): the causeway at dusk from far off, its sea moving, the fighters on it (recorded CPU matches), driving pixelfx rain (view/title_rain.gd), now and then soft lightning within the far clouds, the logo, and a
## gently pulsing PRESS START. Any key, click or pad button goes on to the menu. view/main.gd opens it first.

signal start

const DECK := 437.0  # the causeway's walking line on the plate, in view px (tools/art/stages/build_old3.py title())
const GRADE := Color(0.92, 0.86, 0.93)  # the fighters, toned into the dusk
const SIZE := 0.85  # the fighters' size on the card (art/reference/owner_title_target.png): small, far out on the bridge
const FOG := Color(0.42, 0.3, 0.29)  # the veil over the sea and the bridge, behind the fighters: the new picture's own mist
const WAVES: Texture2D = preload("res://art/ui/bg/title_waves.png")  # three drawings, one under the other, shown there and back
const WAVE_TICKS := 18  # as on the map
const LIT: Texture2D = preload("res://art/ui/bg/title_lit.png")  # the plate's clouds alight from within, 320 rows, over its wet deck's shine
const LIT_SKY := 320
const LIT_DECK := 426.0  # the row the shine lies on

var _t := 0.0
var _press := Label.new()
var _bolt := [Sprite2D.new(), Sprite2D.new()]  # the light in the clouds, left and right
var _shine := Sprite2D.new()
var _far := TitleRain.new()
var _rain := TitleRain.new()
var _sea := AtlasTexture.new()
var _duel: Duel
var _pair := -1  # which of PAIRS fights now
var _from := 0  # the frame it began on

## The fight behind the logo (the owner: "this should be animated where they are fighting in the backround", then
## "record a real cpu fight to use"): real CPU matches recorded by tools/art/ui/record_duel.gd and cut out by pack_duel.py,
## played back here on the bridge at the card's size, one pair after the other, fading out and in at the seam. Only the pair
## on the bridge is loaded, and of it only the drawings it shows.
const PAIRS: PackedStringArray = ["chief_huscarl", "monk_knight"]
const DIR := "res://art/ui/title/"
const MID := Vector2(240, 200)  # the fight's floor centre, in world px (core/stage.gd), set on the bridge's middle
const SEAM := 24  # frames of fade out and in where one pair makes way for the other
var _gone := false


func _init() -> void:
	layer = 10
	add_to_group(&"cover")  # the focus sweep stays off the menu waiting under it (Tempest.FocusSweep.covered)
	var bg := TextureRect.new()
	bg.texture = Tempest.TITLE_BG
	add_child(bg)
	_sea.atlas = WAVES
	_sea.region = Rect2(0, 0, 960, WAVES.get_height() / 3)
	var sea := TextureRect.new()
	sea.texture = _sea
	sea.position = Vector2(0, 540 - _sea.region.size.y)
	sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sea)
	for k in 2:
		_lay(_bolt[k], Rect2(480 * k, 0, 480, LIT_SKY), Vector2(480 * k, 0))
	_lay(_shine, Rect2(0, LIT_SKY, 960, LIT.get_height() - LIT_SKY), Vector2(0, LIT_DECK))
	var veil := TextureRect.new()  # the fog: none in the sky, thickening down to the sea
	var ramp := Gradient.new()
	ramp.set_color(0, Color(FOG, 0.0))
	ramp.set_color(1, Color(FOG, 0.18))
	ramp.add_point(0.45, Color(FOG, 0.14))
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
	_far.depth = TitleRain.Depth.FAR
	add_child(_far)
	_duel = Duel.new()
	_duel.scale = Vector2(SIZE, SIZE)
	_duel.position = Vector2(480, DECK) - MID * 2.0 * SIZE
	add_child(_duel)
	_next()  # now, under the loading page
	add_child(_rain)  # over the fighters, under the logo and PRESS START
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
	if touch_only():  # a phone: say so before anyone tries to play with a thumb (attack audit #72)
		var note := Label.new()
		note.text = "Bloodlines needs a keyboard or a gamepad"
		note.add_theme_font_size_override("font_size", 15)
		note.add_theme_color_override("font_color", Tempest.MUTED)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.position = Vector2(0, 484)
		note.size = Vector2(960, 20)
		add_child(note)
	add_child(_press)


func _lay(s: Sprite2D, part: Rect2, at: Vector2) -> void:
	s.texture = LIT
	s.centered = false
	s.region_enabled = true
	s.region_rect = part
	s.position = at
	s.modulate.a = 0.0
	add_child(s)


func _ready() -> void:
	Music.follow("title", null, 0)  # the title theme from the first frame (view/music.gd)


## The next pair comes on; the one before it is let go of.
func _next() -> void:
	_pair = (_pair + 1) % PAIRS.size()
	_from = int(_t * 60.0)
	_duel.read(DIR + PAIRS[_pair])


func _process(delta: float) -> void:
	_t += delta
	var now: int = int(_t * 60.0)
	if now - _from >= _duel.ticks.size():
		_next()
	var n: int = now - _from
	_duel.modulate = Color(GRADE, clampf(minf(n, _duel.ticks.size() - 1 - n) / float(SEAM), 0.0, 1.0))
	_duel.show_tick(n)
	var cell: int = now / WAVE_TICKS % 4
	_sea.region.position.y = _sea.region.size.y * mini(cell, 4 - cell)
	_press.modulate.a = 0.8 + 0.2 * cos(_t * TAU / 2.4)  # a slow breath, 2.4 s
	_far.at(now)
	_rain.at(now)
	var w := fposmod(_t, 9.0) - 5.0  # every 9 s light swells twice within the clouds far off, left and right in turn
	var flash: float = (0.5 * exp(-pow((w - 0.25) / 0.12, 2.0)) + exp(-pow((w - 0.75) / 0.22, 2.0))) * 0.5
	var side: int = int(_t / 9.0) % 2
	_bolt[side].modulate.a = flash
	_bolt[1 - side].modulate.a = 0.0
	_shine.modulate.a = 0.55 + 0.12 * sin(_t * 1.7) + 0.2 * StageView.gust(now).x + 0.3 * flash


func _input(event: InputEvent) -> void:
	if _gone or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_F11:
		return  # full screen, main.gd's (attack audit #68)
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton:
		_gone = true
		get_viewport().set_input_as_handled()
		Tempest.Sound.play("click")
		start.emit()  # main.gd's transition (a far bolt, the veil draining like rain) takes it to the menu


## True on a web page with a touchscreen and no fine pointer: a phone or a tablet, not a touch laptop.
static func touch_only() -> bool:
	if not OS.has_feature("web") or not DisplayServer.is_touchscreen_available():
		return false
	return bool(JavaScriptBridge.eval("window.matchMedia('(pointer: fine)').matches === false"))


## A recorded fight: what the game showed of it, piece by piece, in the game's own view px.
class Duel:
	extends Node2D
	const ROPE := [FighterProps.ROPE_DARK, FighterProps.ROPE]
	var cells: Array = []  # [x, y, w, h, ground x, ground y, view px a texel, scale] in the picture
	var ticks: Array = []  # [behind the men, the men, before them]: pieces [cell, x, y (x10), scale x, y (x1000), turn (x100), tint]
	var tex: Texture2D
	var _tints: Array = []
	var _men: Array[Sprite2D] = []
	var _behind := Node2D.new()
	var _front := Node2D.new()
	var _n := 0

	func _init() -> void:
		var light: Dictionary = StageView.info("causeway").get("light", {})
		add_child(_behind)
		for k in 2:
			var m := Sprite2D.new()
			m.centered = false
			m.region_enabled = true
			m.material = FramePlayer.light_material(light)
			m.texture_filter = TEXTURE_FILTER_LINEAR
			add_child(m)
			_men.append(m)
		add_child(_front)
		for n: Node2D in [_behind, _front]:
			n.texture_filter = TEXTURE_FILTER_LINEAR
			n.draw.connect(_pieces.bind(n))

	func read(path: String) -> void:
		var got: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path + ".json"))
		cells = got.cells
		ticks = got.ticks
		_tints = got.tints.map(func(hex: String) -> Color: return Color(hex))
		tex = load(path + ".png")

	func show_tick(n: int) -> void:
		_n = n
		for k in _men.size():
			var m := _men[k]
			m.visible = k < ticks[n][1].size()
			if not m.visible:
				continue
			var p: Array = ticks[n][1][k]
			var c: Array = cells[p[0]]
			m.texture = tex
			m.region_rect = Rect2(c[0], c[1], c[2], c[3])
			m.offset = -Vector2(c[4], c[5])
			m.transform = _placed(p, c)
			m.modulate = _tints[p[6]]
			var light := m.material as ShaderMaterial
			light.set_shader_parameter("zoom", c[6])
			light.set_shader_parameter("ground", Vector2(c[0] + c[4], c[1] + c[5]))
			light.set_shader_parameter("grounded", 1.0 if p[2] == MID.y * 20.0 else 0.0)
		_behind.queue_redraw()
		_front.queue_redraw()

	static func _placed(p: Array, c: Array) -> Transform2D:
		return Transform2D(p[5] / 100.0, Vector2(p[3], p[4]) / 1000.0 * c[7], 0.0, Vector2(p[1], p[2]) / 10.0)

	func _pieces(on: Node2D) -> void:
		for p: Array in ticks[_n][0 if on == _behind else 2]:
			if p[0] is Array:  # the Warchief's line
				var line := PackedVector2Array(p.map(func(v: Array) -> Vector2: return Vector2(v[0], v[1])))
				on.draw_polyline(line, ROPE[0], 2.2)
				on.draw_polyline(line, ROPE[1], 1.1)
				continue
			var c: Array = cells[p[0]]
			on.draw_set_transform_matrix(_placed(p, c))
			on.draw_texture_rect_region(tex, Rect2(-Vector2(c[4], c[5]), Vector2(c[2], c[3])), Rect2(c[0], c[1], c[2], c[3]), _tints[p[6]])
		on.draw_set_transform_matrix(Transform2D.IDENTITY)
