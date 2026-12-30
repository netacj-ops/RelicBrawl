class_name KoBlast
extends Node2D
## The burst of blood every knockout ends with, half a second long, started by Effects.ko_burst(). A knockout over the edge:
## the blast is off the screen and its blood sprays in, a wide ragged fan rooted on that edge (art/fx/ko_edge.png). In the
## middle of the picture, for the finishing blow: a round burst (art/fx/ko_burst.png). Drawn stages, the blood and under it
## the few drops that take the player's colour. Drawn by sprites, so that the blood stands in the map's light as the
## fighters do. A child of Effects; it only shows what is in Effects' list. View only.

const STARTS := {"ko_burst": [0, 1, 2, 4, 6, 9, 13, 18, 24], "ko_edge": [0, 1, 3, 6, 9, 12, 16, 22]}  # the frame each drawn stage comes on
const LIFE := 30
const MIDDLE := 75.0  # art px from the picture's edge to the middle of the spray, and the spray's radius
const RADIUS := 57.0
const ROOT := 80.0  # art px: half of the fan's length along the edge
const OUT := 8.0  # the fan starts this far outside, so that the KO's shake never shows its cut
const FALL_FROM := {"ko_burst": 10, "ko_edge": 14}  # the frame the drops start to fall, and how fast, art px a frame a frame: down on every side of the screen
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


static func stage_at(kind: String, age: int) -> int:
	return (STARTS[kind] as Array).bsearch(age, false) - 1


## The way in from the edge of the view a blast at `at` lies farthest beyond; ZERO for one inside.
static func inward(at: Vector2, view: Rect2) -> Vector2:
	var beyond := {Vector2.RIGHT: view.position.x - at.x, Vector2.LEFT: at.x - view.end.x, Vector2.DOWN: view.position.y - at.y, Vector2.UP: at.y - view.end.y}
	var most: Vector2 = beyond.keys().reduce(func(a: Vector2, b: Vector2) -> Vector2: return b if beyond[b] > beyond[a] else a)
	return most if beyond[most] > -1.0 else Vector2.ZERO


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
		one.visible = k / 2 < live.size() and (k % 2 == 1 or Gore.mode != Gore.OFF)  # without the blood, the drops in his colour alone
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
	var s: Dictionary = _fx.sheets[fx.kind]
	one.texture = s.tex
	one.region_rect = Rect2(Vector2(stage_at(fx.kind, int(fx.age)), row) * s.cell, s.cell)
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
## camera is, sinking as its drops fall. A round burst's spray lies wholly in the view, on the body itself without an aim (out of stamina), a fan's root on the edge, all its length.
static func transform_of(fx: Dictionary, view: Rect2) -> Transform2D:
	var px: float = Effects.ART * view.size.x / Effects.SCREEN.size.x  # world px an art px
	var way := Vector2.from_angle(fx.angle)
	var up: float = -1.0 if way.x < -0.01 else 1.0
	if absf(way.x) < 0.01:
		way = Vector2(0.001, way.y).normalized()  # never exactly upright: the shader reads the mirroring off x's sign
	var from: Vector2 = fx.at
	if fx.has("inward"):
		var along: Vector2 = (fx.inward as Vector2).abs()
		var inside := view.grow_individual(-ROOT * px * along.y, -ROOT * px * along.x, -ROOT * px * along.y, -ROOT * px * along.x)
		from = from.clamp(inside.position, inside.end) - fx.inward * OUT * px
	else:
		var middle: Vector2 = fx.at + (way * MIDDLE * px if fx.has("aim") else Vector2.ZERO)
		var inside := view.grow(-RADIUS * px)
		from = middle.clamp(inside.position, inside.end) - way * MIDDLE * px
	var falling: float = maxf(float(fx.age) - FALL_FROM[fx.kind], 0.0)
	from.y += FALL * falling * falling / 2.0 * px
	return Transform2D(way * px, way.orthogonal() * -px * up, from)


func _blood() -> ShaderMaterial:
	var light := _light.duplicate()
	for key: String in ["shade", "feet_dark"]:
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
