class_name MenuStorm
extends Node2D
## What lies behind every plain menu screen: the main menu's place, the Causeway in its dark red storm, with the fighter
## select's fire in a bowl, its host in the distance and its embers and ash, all of it quieter (the owner, 2026-12-25: "making a mix
## of those two as the main theme for some of this stuff"). No rain: words are read here. The screen puts its fighters over it and
## `front`, the bowls and what drifts near the eye, over them (view/map_screen.gd).

const PLATE: Texture2D = preload(CloseView.DIR + "causeway.png")
const SHADE: Texture2D = preload(MenuScene.DIR + "shade.png")
const BOWL: Texture2D = preload(SelectScene.DIR + "bowl.png")
const ARMY: Texture2D = preload(SelectScene.DIR + "army.png")
const FAR_MIST: Texture2D = preload(SelectScene.DIR + "mist_1.png")
const NEAR_MIST: Texture2D = preload(SelectScene.DIR + "mist_3.png")
const STAND := MenuScene.STAND
const SKYLINE := 434.0  # the deck's back edge: the host stands behind it
const FLAME := Vector2(72, 128)  # the fire's room over a bowl, px: two to a dot
const HOT := 0.75
const LIGHT := {"ambient": "#674741", "ambient_strength": 0.42, "exposure": 0.93, "rim": "#ffb468", "rim_strength": 0.55, "rim_dir": [0.8, -0.6],
	"feet_dark": 0.14, "shade": 0.2, "contact": 0.45}  # the Causeway's, its edge lit by the bowl (the shader turns it with him)

var front := Node2D.new()
var _bowls: Array  # the x of each fire on the deck
var _t := 0
var _calm := Transition.reduced
var _coals := Node2D.new()
var _flames := Node2D.new()
var _glow := Node2D.new()


func _init(bowls: Array) -> void:
	_bowls = bowls
	var sharp := ShaderMaterial.new()
	sharp.shader = CloseView.SHARP
	material = sharp
	var burning := ShaderMaterial.new()
	burning.shader = Transition.shader(SelectScene.FIRE_CODE)
	burning.set_shader_parameter("dots", FLAME / 2.0)
	_flames.material = burning
	_glow.material = MenuFx.additive()
	for n: Node2D in [self, _coals, _glow]:
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_coals.material = sharp
	_coals.draw.connect(_draw_coals)
	_flames.draw.connect(_draw_flames)
	_glow.draw.connect(_draw_glow)
	for n: Node2D in [_coals, _flames, _glow]:
		front.add_child(n)
	for depth: MenuFx.Drift.Depth in [MenuFx.Drift.Depth.ASH, MenuFx.Drift.Depth.EMBERS, MenuFx.Drift.Depth.SPARKS]:
		var air := MenuFx.Drift.new(depth)
		air.strength = 0.45
		(self if depth == MenuFx.Drift.Depth.ASH else front).add_child(air)


func _physics_process(_delta: float) -> void:
	if is_visible_in_tree():
		_t += 1
		for n: Node2D in [self, _coals, _flames, _glow]:
			n.queue_redraw()


## Where bowl k's coals lie.
func bowl(k: int) -> Vector2:
	return Vector2(_bowls[k], STAND - 14.0)


func _fire(k: int) -> float:
	return HOT if _calm else HOT * (1.0 + 0.07 * sin(_t * 0.13 + k * 2.1) + 0.05 * sin(_t * 0.31 + k * 5.0) + 0.04 * sin(_t * 0.53 + k))


func _draw() -> void:
	draw_texture_rect(PLATE, Rect2(0, 0, 960, 540), false)
	draw_texture_rect(ARMY, Rect2(-20, SKYLINE - 104.0, 1000, 104), false, Color(1, 1, 1, 0.5))
	_bank(self, FAR_MIST, 330, 128, 0.1, 0.3)
	draw_rect(Rect2(0, 0, 960, 540), Color(0.05, 0.02, 0.03, 0.34))
	draw_texture_rect(SHADE, Rect2(0, 0, 960, 540), false)


func _bank(on: CanvasItem, mist: Texture2D, y: float, high: float, wind: float, seen: float) -> void:
	var x: float = 0.0 if _calm else fposmod(_t * wind, SelectScene.MIST_W)
	for at: float in [x - SelectScene.MIST_W, x]:
		on.draw_texture_rect(mist, Rect2(snappedf(at, 0.5), y, SelectScene.MIST_W, high), false, Color(1, 1, 1, seen))


func _draw_coals() -> void:
	for k in _bowls.size():
		_coals.draw_texture_rect(BOWL, Rect2(bowl(k) - Vector2(40, 27), Vector2(80, 56)), false)
	if not DrawSize.low:
		_bank(_coals, NEAR_MIST, 392, 120, 0.27, 0.12)


## The wide slow fire and the quick one before it, 20 drawings a second.
func _draw_flames() -> void:
	(_flames.material as ShaderMaterial).set_shader_parameter("t", 0.4 if _calm else fmod(_t / 3 / 20.0, 200.0))
	for k in _bowls.size():
		var r := Rect2(bowl(k) - Vector2(FLAME.x / 2.0, FLAME.y - 6.0), FLAME)
		var ink := Color(MenuFx.EMBER, _fire(k) / 1.6)
		for id: float in [k + 8.0, float(k)]:
			_flames.draw_polygon([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [ink, ink, ink, ink],
					[Vector2(id, 0), Vector2(id + 1.0, 0), Vector2(id + 1.0, 1), Vector2(id, 1)])


## Its light on the mist, on the stones and in its heart, and the embers off it.
func _draw_glow() -> void:
	for k in _bowls.size():
		var f := _fire(k)
		var at := bowl(k) + Vector2(0, -14)
		MenuFx.glow(_glow, at, Vector2(330, 260), MenuFx.EMBER, 0.3 * f)
		MenuFx.glow(_glow, at + Vector2(0, 30), Vector2(280, 70), MenuFx.EMBER, 0.5 * f)
		MenuFx.glow(_glow, at, Vector2(84, 84), MenuFx.EMBER.lerp(Color.WHITE, 0.3), 0.5 * f)
		if _calm or DrawSize.low:
			continue
		for i in 6:
			var life: int = 80 + (i * 37 + k * 11) % 60
			var u: float = float((_t + i * 53 + k * 29) % life) / life
			var away := Vector2(((i * 17) % 23) - 11 + sin(_t * 0.04 + i * 2.0) * 9.0 * u + 14.0 * u, -8.0 - u * (70.0 + i * 13.0))
			MenuFx.speck(_glow, bowl(k) + away, Color(MenuFx.EMBER.lerp(MenuFx.PALE, 0.5), sin(u * PI) * f))


## A fighter on the wet stones at x, looking left or right, over his mirror image.
static func man(on: Node, fighter: String, x: float, left: bool) -> FramePlayer:
	var f := FramePlayer.new(fighter)
	f.set_light(LIGHT)
	f.set_grounded(true)
	f.scale = Vector2(-2 if left else 2, 2)
	f.position = Vector2(x, STAND)
	var wet := Node2D.new()
	wet.show_behind_parent = true
	wet.scale = Vector2(0.5, 0.5)  # the mirror counts in the screen's px
	wet.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var k: float = 2.0 * (f.body.scale.x if f.body != f else 1.0)
	wet.draw.connect(func() -> void:
		if f.body.texture != null:
			CloseView.mirror(wet, f.body.texture, f.body.region_rect, f.body.offset, 5.0, CloseView.EDGE - STAND, k, 1.0))
	f.add_child(wet)
	f.set_meta("wet", wet)
	on.add_child(f)
	return f
