class_name MenuStorm
extends Node2D
## What lies behind every plain menu screen: the main menu's place, the Causeway in its dark red storm, with the fighter
## select's fire in a bowl, its host in the distance and its embers and ash, all of it quieter (the owner, 2026-12-25: "making a mix
## of those two as the main theme for some of this stuff"). No rain: words are read here. The screen puts its fighters over it and
## `front`, the bowls and what drifts near the eye, over them (view/map_screen.gd).

const DIR := "res://art/ui/select/"
const MIST_W := 1280.0
const PLATE: Texture2D = preload(CloseView.DIR + "causeway.png")
const SHADE: Texture2D = preload(MenuScene.DIR + "shade.png")
const BOWL: Texture2D = preload(DIR + "bowl.png")
const ARMY: Texture2D = preload(DIR + "army.png")
const FAR_MIST: Texture2D = preload(DIR + "mist_1.png")
const NEAR_MIST: Texture2D = preload(DIR + "mist_3.png")
const STAND := MenuScene.STAND
const EYE := Vector2(480, STAND)  # what the picture comes nearer about
const COMES := 14.0  # ticks: a screen passes to the next by the place moving on a little
const SKYLINE := 434.0  # the deck's back edge: the host stands behind it
const FLAME := Vector2(72, 128)  # the fire's room over a bowl, px: two to a dot
const HOT := 0.75
const LIGHT := {"ambient": "#674741", "ambient_strength": 0.42, "exposure": 0.93, "rim": "#ffb468", "rim_strength": 0.55, "rim_dir": [0.8, -0.6],
	"feet_dark": 0.14, "shade": 0.2, "contact": 0.45}  # the Causeway's, its edge lit by the bowl (the shader turns it with him)

## The fire in a bowl, as the fighter select has it: noise pulled upward, cut to 36 x 64 dots and six steps of colour. UV.x's whole part
## tells one from the other, 8 and up the slower, wider one behind; COLOR is the light on its edges, and in the alpha its strength (of 1.6).
const FIRE_CODE := """shader_type canvas_item;
uniform float t = 0.0;
float hash(vec2 p) { p = mod(p, 289.0); return fract(sin(p.x * 12.9898 + p.y * 78.233) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = p - i; f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	float id = floor(UV.x);
	vec2 q = floor(vec2(fract(UV.x) * 36.0, UV.y * 64.0));
	bool back = id > 7.5;
	float s = COLOR.a * 1.6;
	float up = 1.0 - (q.y + 0.5) / 64.0;
	float x = (q.x + 0.5) / 36.0 - 0.5 + (noise(vec2(t * 1.7 + up * 2.2, id * 7.0)) - 0.5) * 0.42 * up;
	float h = up / (0.18 + 0.6 * s * (back ? 1.12 : 0.92));
	float d = abs(x) * 2.0 / (back ? 0.86 : 0.72) / (0.55 + 0.45 * min(s, 1.0));
	float sp = t * (back ? 6.0 : 9.0);
	float v = noise(vec2(q.x * 0.19 + id * 17.0, q.y * 0.12 + sp)) * 0.62 + noise(vec2(q.x * 0.41 + id * 5.0, q.y * 0.25 + sp * 1.9)) * 0.38;
	float f = 1.0 - h - d * d * (0.55 + 1.3 * h) + (v - 0.5) * (0.3 + 1.5 * h) - max(up - 0.8, 0.0) * 4.0 - (back ? 0.1 : 0.0);
	int level = clamp(int(floor(f * 5.2)) - (back ? 2 : 0), 0, 5);
	vec3 ramp[6] = {vec3(0.361, 0.071, 0.063), vec3(0.659, 0.133, 0.071), vec3(0.886, 0.329, 0.086), vec3(0.98, 0.557, 0.157), vec3(1.0, 0.784, 0.361), vec3(1.0, 0.933, 0.729)};
	vec3 c = ramp[level];
	float k = level == 0 ? 0.5 : (level == 1 ? 0.25 : 0.0);
	c = c * (1.0 - k) + COLOR.rgb * (0.5 + 0.5 * max(c.r, max(c.g, c.b))) * k;
	COLOR = vec4(c, f > 0.0 && up > 0.09 * d * d ? 1.0 : 0.0);
}"""

var front := Node2D.new()
var _bowls: Array  # the x of each fire on the deck
var near := 1.0  # 1: at rest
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
	burning.shader = Transition.shader(FIRE_CODE)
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
		if _t <= COMES and not _calm:
			near = 1.0 + 0.035 * pow(1.0 - _t / COMES, 2.0)
			transform = Transform2D(0.0, Vector2(near, near), 0.0, EYE * (1.0 - near))
			front.transform = transform
		for n: Node2D in [self, _coals, _flames, _glow]:
			n.queue_redraw()


## The bowls there or not.
func burn(on: bool) -> void:
	for n: Node2D in [_coals, _flames, _glow]:
		n.visible = on


## Where bowl k's coals lie.
func bowl(k: int) -> Vector2:
	return Vector2(_bowls[k], STAND - 14.0)


func fire(k: int) -> float:
	return HOT if _calm else HOT * (1.0 + 0.07 * sin(_t * 0.13 + k * 2.1) + 0.05 * sin(_t * 0.31 + k * 5.0) + 0.04 * sin(_t * 0.53 + k))


func _draw() -> void:
	draw_texture_rect(PLATE, Rect2(0, 0, 960, 540), false)
	draw_texture_rect(ARMY, Rect2(-20, SKYLINE - 104.0, 1000, 104), false, Color(1, 1, 1, 0.5))
	_bank(self, FAR_MIST, 330, 128, 0.1, 0.3)
	draw_rect(Rect2(0, 0, 960, 540), Color(0.05, 0.02, 0.03, 0.34))
	draw_texture_rect(SHADE, Rect2(0, 0, 960, 540), false)


func _bank(on: CanvasItem, mist: Texture2D, y: float, high: float, wind: float, seen: float) -> void:
	var x: float = 0.0 if _calm else fposmod(_t * wind, MIST_W)
	for at: float in [x - MIST_W, x]:
		on.draw_texture_rect(mist, Rect2(snappedf(at, 0.5), y, MIST_W, high), false, Color(1, 1, 1, seen))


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
		var ink := Color(MenuFx.EMBER, fire(k) / 1.6)
		for id: float in [k + 8.0, float(k)]:
			_flames.draw_polygon([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [ink, ink, ink, ink],
					[Vector2(id, 0), Vector2(id + 1.0, 0), Vector2(id + 1.0, 1), Vector2(id, 1)])


## Its light on the mist, on the stones and in its heart, and the embers off it.
func _draw_glow() -> void:
	for k in _bowls.size():
		var f := fire(k)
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
	f.set_meta("x", x)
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
