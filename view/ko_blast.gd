class_name KoBlast
extends Node2D
## The burst of blood every knockout ends with (the owner's pick, "The whoosh"): it shoots in from the edge, opens and is
## flung apart in half a second. Ten drawn stages (art/fx/ko_burst.png: the blood, under it the few drops that take the
## player's colour), started by Effects.ko_burst(). Drawn by sprites, so that the blood stands in the map's light as the
## fighters do. A child of Effects; it only shows what is in Effects' list. View only.

const STARTS: PackedInt32Array = [0, 1, 2, 4, 6, 8, 11, 15, 20, 25]  # the frame each drawn stage comes on
const LIFE := 30
const MIDDLE := 75.0  # art px from the picture's edge to the middle of the spray, and the spray's radius
const RADIUS := 57.0
const FALL_FROM := 10  # the frame the drops start to fall, and how fast, art px a frame a frame: down on every side of the screen
const FALL := 0.16
const HAZE := 0.13  # this much of the map's own light over it, and of the fighters' bright rim
const RIM := 0.22

var _fx: Effects
var _light: Dictionary = {}
var _ground := ""
var _dark := 1.0  # a night map's blood is darker


func _init(fx: Effects) -> void:
	_fx = fx
	process_mode = Node.PROCESS_MODE_ALWAYS  # a rematch from the pause clears it


static func stage_at(age: int) -> int:
	return STARTS.bsearch(age, false) - 1


func _process(_delta: float) -> void:
	var live: Array = _fx._fx.filter(func(fx: Dictionary) -> bool: return fx.has("blast"))
	while get_child_count() < live.size() * 2:
		_add()
	if _ground != _fx.ground:
		_ground = _fx.ground
		_light = StageView.info(_ground).get("light", {})
		_dark = remap(clampf(_air().get_luminance(), 0.15, 0.45), 0.15, 0.45, 0.66, 1.0)
		for k in range(0, get_child_count(), 2):
			(get_child(k) as Sprite2D).material = _blood()
	for k in get_child_count():
		var one: Sprite2D = get_child(k)
		one.visible = k / 2 < live.size()
		if one.visible:
			_place(one, live[k / 2], k % 2)


func _add() -> void:
	for row in 2:
		var one := Sprite2D.new()
		one.centered = false
		one.region_enabled = true
		one.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		one.material = _blood() if row == 0 else FramePlayer.light_material({})  # unlit, it only keeps the pixels even
		add_child(one)


func _place(one: Sprite2D, fx: Dictionary, row: int) -> void:
	var s: Dictionary = _fx.sheets.ko_burst
	one.texture = s.tex
	one.region_rect = Rect2(Vector2(stage_at(int(fx.age)), row) * s.cell, s.cell)
	one.offset = -s.anchor
	var t := transform_of(fx, _fx.view)
	one.transform = t
	if row == 1:
		one.modulate = Color(fx.colour.r * _dark, fx.colour.g * _dark, fx.colour.b * _dark)
		return
	# the light keeps its side of the screen however the picture is turned; the shader mirrors x itself on a mirrored node
	var to_light: Vector2 = t.affine_inverse().basis_xform(_rim_dir()).normalized()
	(one.material as ShaderMaterial).set_shader_parameter("rim_dir", Vector2(to_light.x * signf(t.x.x), to_light.y))


## Where the picture lies in the world: turned along the burst, upside up, the same size on the screen however near the
## camera is, its spray wholly in the view, and sinking as its drops fall.
static func transform_of(fx: Dictionary, view: Rect2) -> Transform2D:
	var px: float = Effects.ART * view.size.x / Effects.SCREEN.size.x  # world px an art px
	var way := Vector2.from_angle(fx.angle)
	var up: float = -1.0 if way.x < -0.01 else 1.0
	if absf(way.x) < 0.01:
		way = Vector2(0.001, way.y).normalized()  # never exactly upright: the shader reads the mirroring off x's sign
	var middle: Vector2 = fx.at + way * MIDDLE * px
	var inside := view.grow(-RADIUS * px)
	middle = middle.clamp(inside.position, inside.end)
	var falling: float = maxf(float(fx.age) - FALL_FROM, 0.0)
	var from: Vector2 = middle - way * MIDDLE * px + Vector2(0.0, FALL * falling * falling / 2.0 * px)
	return Transform2D(way * px, way.orthogonal() * -px * up, from)


func _blood() -> ShaderMaterial:
	var light := _light.duplicate()
	for key: String in ["shade", "contact", "feet_dark"]:
		light.erase(key)
	var m := FramePlayer.light_material(light)
	if not _light.is_empty():
		var rim := Color(String(_light.get("rim", "#ffffff")))
		var air := _air()
		m.set_shader_parameter("exposure", float(_light.get("exposure", 1.0)) * _dark)
		m.set_shader_parameter("rim", Color(rim.r * _dark, rim.g * _dark, rim.b * _dark))
		m.set_shader_parameter("rim_strength", float(_light.get("rim_strength", 0.0)) * RIM)
		m.set_shader_parameter("haze", Color(air.r * _dark, air.g * _dark, air.b * _dark, HAZE))
	return m


func _air() -> Color:
	return Color(String(_light.get("ambient", "#ffffff")))


func _rim_dir() -> Vector2:
	var d: Array = _light.get("rim_dir", [0.0, -1.0])
	return Vector2(d[0], d[1])
