class_name CampFire
extends Node2D
## The select's fire pit, before the fighters (the owner: "as people join the fire pit, whoosh, it gets more hot ... reactive ...
## multi-layered"). The flames' foot is this node's place. `want` is its heat, 0 low embers to 1 a roaring pit; hotter it is taller, whiter
## at heart, throws more sparks and lights farther (fire()). It answers: whoosh() when somebody joins (the flames duck, shoot up, a
## wave of light runs out), puff() for a chip put down, in the player's colour for a moment, gust() for a pointer passing fast.
## Back to front: light on the ground, the pit, the wide slow flames, the main ones, tongues, the stones before them, sparks,
## smoke, shimmer. The flames stay in the gap between the two inner fighters. All of it eases and may be started again any time.
## It breathes, slowly (breath()), and everything it lights with it. Reduced motion: a still flame that hardly swells. A slow PC: no smoke, no shimmer, fewer sparks.

const ROOM := Vector2(176, 264)  # the flames', px
const DOTS := Vector2(117, 176)  # and how many dots that is
const COALS := 2.0  # the flames' lowest row over their foot
const DUCK := 6  # ticks the flames draw in before they shoot up
const TONGUES: Texture2D = preload("res://art/fx/kn_fire_1.png")  # the Knight's small fire: a tongue tears off now and then
const TONGUE := Vector2(35, 67)
## As SelectScene.FIRE_CODE, in the painted fire's look: gold and cream, long upright tongues, thin at their edges.
const FLAMES := """shader_type canvas_item;
uniform float t = 0.0;
uniform vec2 dots = vec2(117.0, 176.0);
uniform float bend = 0.0;  // to a side, by a wind
uniform float hot = 0.0;   // the heart grows and whitens
uniform float tint = 0.0;  // how much of COLOR it takes
float hash(vec2 p) { p = mod(p, 289.0); return fract(sin(p.x * 12.9898 + p.y * 78.233) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = p - i; f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	float id = floor(UV.x);
	vec2 q = floor(vec2(fract(UV.x), UV.y) * dots);
	vec2 g = q * mix(1.0, 36.0 / dots.x, 0.6);
	bool back = id > 7.5;
	float s = COLOR.a * 1.6;
	float up = 1.0 - (q.y + 0.5) / dots.y;
	float x = (q.x + 0.5) / dots.x - 0.5 + (noise(vec2(t * 1.7 + up * 2.2, id * 7.0)) - 0.5) * 0.36 * up - bend * up * up;
	float h = up / (0.18 + 0.6 * s * (back ? 1.12 : 0.92));
	float d = abs(x) * 2.0 / (back ? 0.86 : 0.72) / (0.55 + 0.45 * min(s, 1.0));
	float sp = t * (back ? 6.0 : 9.0);
	float v = noise(vec2(g.x * 0.27 + id * 17.0, g.y * 0.065 + sp * 0.6)) * 0.6 + noise(vec2(g.x * 0.55 + id * 5.0, g.y * 0.14 + sp * 1.2)) * 0.4;
	float f = 1.0 - h - d * d * (0.55 + 1.3 * h) + (v - 0.5) * (0.45 + 1.25 * h) - max(up - 0.8, 0.0) * 4.0 - (back ? 0.1 : 0.0);
	int level = clamp(int(floor(f * (7.5 + 2.5 * hot))) - (back ? 1 : 0), 0, 6);
	vec4 ramp[7] = {vec4(0.62, 0.27, 0.08, 0.38), vec4(0.83, 0.40, 0.12, 0.8), vec4(0.94, 0.55, 0.18, 1.0), vec4(0.98, 0.70, 0.30, 1.0), vec4(1.0, 0.83, 0.47, 1.0), vec4(1.0, 0.93, 0.68, 1.0), vec4(1.0, 0.98, 0.86, 1.0)};
	vec4 c = ramp[level];
	c.rgb = mix(c.rgb, COLOR.rgb * (0.5 + 0.5 * c.r), tint * (level < 3 ? 0.9 : 0.4));
	COLOR = f > 0.0 && up > 0.09 * d * d ? c : vec4(0.0);
}"""
## The air over it wavers.
const SHIMMER := """shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float t = 0.0;
uniform float much = 0.0;
void fragment() {
	float edge = smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x) * smoothstep(0.0, 0.5, UV.y) * smoothstep(1.0, 0.85, UV.y);
	float x = sin(UV.y * 34.0 + t * 5.0) + 0.6 * sin(UV.y * 71.0 + t * 8.3);
	COLOR = vec4(textureLod(screen, SCREEN_UV + vec2(x * 0.0011 * much * edge, 0.0), 0.0).rgb, edge > 0.01 ? 1.0 : 0.0);
}"""

var pit: Texture2D
var want := 0.3
var heat := 0.1
var hush := 0  # ticks it holds its breath
var tint := MenuFx.EMBER  # a player's colour, for a moment
var _tinted := 0.0
var _whooshed := -999
var _puffed := -999
var _bend := 0.0
var _bend_by := 0.0
var _t := 0
var _burn := 0  # the flames' own time: it stops while they hold their breath
var _calm := Transition.reduced
var ground := Node2D.new()  # its light on the ground: SelectScene puts it under the logs and the fighters
var _bed := Node2D.new()
var _flames := Node2D.new()
var _front := Node2D.new()
var _light := Node2D.new()
var _smoke := Node2D.new()
var _shimmer: ColorRect = null


func _init(picture: Texture2D) -> void:
	pit = picture
	for n: Node2D in [ground, _light]:
		n.material = MenuFx.additive()
	for n: Node2D in [_bed, _front]:
		var sharp := ShaderMaterial.new()
		sharp.shader = CloseView.SHARP
		n.material = sharp
	var burning := ShaderMaterial.new()
	burning.shader = Transition.shader(FLAMES)
	burning.set_shader_parameter("dots", DOTS)
	_flames.material = burning
	ground.draw.connect(_draw_ground)
	_bed.draw.connect(_draw_pit.bind(_bed, false))
	_flames.draw.connect(_draw_flames)
	_front.draw.connect(_draw_pit.bind(_front, true))
	_light.draw.connect(_draw_light)
	_smoke.draw.connect(_draw_smoke)
	if not _calm and not DrawSize.low:
		_shimmer = ColorRect.new()
		_shimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var air := ShaderMaterial.new()
		air.shader = Transition.shader(SHIMMER)
		_shimmer.material = air
		_shimmer.size = Vector2(150, 150)
		add_child(_shimmer)
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for n: Node2D in [_bed, _flames, _front, _light, _smoke]:
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(n)


## Somebody joined.
func whoosh() -> void:
	_whooshed = _t


## A chip came down: a puff in his colour.
func puff(colour: Color) -> void:
	_puffed = _t
	tint = colour
	_tinted = 1.0


## The wind of a pointer that passes by, px a tick.
func gust(by: float) -> void:
	if not _calm:
		_bend_by += clampf(by * 0.0016, -0.05, 0.05)


## What a whoosh adds now: under 0 while the flames draw in.
func surge() -> float:
	var age: int = _t - _whooshed
	if _calm:
		return 0.0
	if age < DUCK:
		return -0.6 * heat * sin(PI / 2.0 * age / DUCK)
	return 0.85 * minf((age - DUCK + 1) / 3.0, 1.0) * exp(-maxf(age - DUCK - 3, 0.0) / 13.0)


## Its slow breathing, -1 to 1, a little over two seconds each, no two quite alike.
func breath() -> float:
	return sin(_t * TAU / 136.0 + 0.7 * sin(_t * 0.011))


## How bright it burns now, flicker and all, 0 to 1.6: the hotter, the deeper it breathes.
func fire() -> float:
	var f: float = 0.05 * breath() if _calm else (0.16 + 0.2 * heat) * breath() + 0.04 * sin(_t * 0.13) + 0.035 * sin(_t * 0.31 + 5.0) + 0.03 * sin(_t * 0.53)
	return clampf((heat * (1.0 + f) + surge() + (0.0 if _calm else 0.24 * exp(-(_t - _puffed) / 9.0))) * (0.6 if hush > 0 else 1.0), 0.05, 1.6)


func tick() -> void:
	_t += 1
	hush = maxi(hush - 1, 0)
	_burn += int(hush == 0)
	heat = lerpf(heat, want, 0.05)
	_tinted *= 0.94
	_bend_by = (_bend_by - _bend * 0.09) * 0.86
	_bend += _bend_by
	for n: Node2D in [ground, _bed, _flames, _front, _light, _smoke]:
		n.queue_redraw()
	if _shimmer != null:
		var hot: float = clampf((fire() - 0.45) * 1.6, 0.0, 1.0)
		_shimmer.visible = hot > 0.0
		_shimmer.position = Vector2(-75, -COALS - _high() - 90.0)
		(_shimmer.material as ShaderMaterial).set_shader_parameter("much", hot)
		(_shimmer.material as ShaderMaterial).set_shader_parameter("t", fmod(_t / 60.0, 600.0))


## How high the flames stand, px.
func _high() -> float:
	return ROOM.y * minf(0.34 + 0.3 * fire() + (0.005 if _calm else 0.02 + 0.03 * heat) * breath(), 0.72)


func _draw_ground() -> void:
	var f := maxf(fire() - 0.15, 0.0)  # a low fire's is in the picture
	var ink := MenuFx.EMBER.lerp(tint, 0.45 * _tinted)
	MenuFx.glow(ground, Vector2(0, -8), Vector2(560 + 420 * f, 120 + 60 * f), ink, 0.32 * f)
	var age: float = (_t - _whooshed - DUCK) / 26.0
	if age > 0.0 and age < 1.0 and not _calm:  # the wave of hot light
		var u: float = 1.0 - pow(1.0 - age, 2.0)
		MenuFx.glow(ground, Vector2(0, -8), Vector2(200 + 1700 * u, 60 + 420 * u), MenuFx.EMBER, 0.3 * (1.0 - age), true)
		MenuFx.glow(ground, Vector2(0, -8), Vector2(200 + 1500 * u, 60 + 380 * u), MenuFx.EMBER, 0.45 * (1.0 - age))


## The pit's picture; `front`: only its stones before the flames.
func _draw_pit(on: Node2D, front: bool) -> void:
	var lit: float = 0.86 + 0.4 * fire()
	var ink := Color(lit, lit * 0.96, lit * 0.9)
	var at := SelectScene.place("camp_pit") - SelectScene.HEARTH
	var size := Vector2(pit.get_size())
	if front:
		on.draw_texture_rect_region(pit, Rect2(at.x, 4, size.x, size.y + at.y - 4.0), Rect2(0, 4.0 - at.y, size.x, size.y + at.y - 4.0), ink)
		return
	on.draw_texture(pit, at, ink)
	for k in 14:  # the coals
		var spot := Vector2((k * 37 % 80) - 40, -14 + (k * 23 % 15))
		MenuFx.speck(on, spot, Color(1.0, 0.26 + 0.3 * fire() + 0.16 * sin(_t * 0.03 + k * 1.7), 0.12, 0.7))


func _draw_flames() -> void:
	var m := _flames.material as ShaderMaterial
	m.set_shader_parameter("t", 0.4 if _calm else fmod(_burn / 3 / 20.0, 200.0))  # 20 drawings a second
	m.set_shader_parameter("bend", _bend)
	m.set_shader_parameter("hot", clampf(fire() - 0.35, 0.0, 1.0))
	m.set_shader_parameter("tint", 0.4 * _tinted)
	# which (8 and up: the wide slow ones), how far beside, how far down, how high
	for f: Array in [[8.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.0, 1.0], [1.0, -17.0, 2.0, 0.5], [2.0, 18.0, 2.0, 0.44], [3.0, -8.0, 4.0, 0.26], [4.0, 10.0, 4.0, 0.22]]:
		var r := Rect2(Vector2(f[1] - ROOM.x / 2.0, f[2] - COALS - ROOM.y), ROOM)
		var ink := Color(MenuFx.EMBER.lerp(tint, 0.7 * _tinted), clampf((_high() / ROOM.y - 0.18) / 0.55 * f[3] / 1.6, 0.0, 1.0))
		_flames.draw_polygon([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [ink, ink, ink, ink],
				[Vector2(f[0], 0), Vector2(f[0] + 0.999, 0), Vector2(f[0] + 0.999, 1), Vector2(f[0], 1)])


## The heart, the sparks and what tears off.
func _draw_light() -> void:
	var f := fire()
	MenuFx.glow(_light, Vector2(0, -COALS - 24.0), Vector2(150, 150 + 40 * f), MenuFx.EMBER.lerp(MenuFx.PALE, 0.4), 0.34 * f)
	if _calm:
		return
	for k in int((8 + 34 * minf(f, 1.0)) / (2 if DrawSize.low else 1)):
		var life: int = 80 + (k * 37) % 70
		var u: float = float((_t + k * 53) % life) / life
		var at := Vector2(((k * 17) % 53) - 26 + sin(_t * 0.04 + k * 2.0) * 12.0 * u + _bend * 160.0 * u, -COALS - 20.0 - u * (_high() * 0.8 + (k * 13) % 80))
		MenuFx.speck(_light, at, Color(MenuFx.EMBER.lerp(MenuFx.PALE, 1.0 - u), sin(u * PI) * clampf(0.3 + f, 0.0, 1.0)))
	for k in 7:  # small ones that fly far up, past the banners
		var u: float = fposmod((_t + k * 61) / 340.0, 1.0)
		_light.draw_rect(Rect2(Vector2(((k * 41) % 60 - 30) * (1.0 + 2.2 * u) + 22.0 * sin(_t * 0.017 + k * 1.3) * u + _bend * 260.0 * u, -COALS - 60.0 - 430.0 * u).round(), Vector2.ONE), Color(1.0, 0.72, 0.36, 0.75 * sin(PI * minf(u * 1.05, 1.0)) * clampf(0.4 + f, 0.0, 1.0)))
	var out: float = (_t - _whooshed - DUCK) / 30.0
	if out > 0.0 and out < 1.0:  # a ring of sparks runs out low over the ground
		var far: float = 60.0 + 250.0 * (1.0 - pow(1.0 - out, 2.0))
		for k in 26:
			var turn: float = TAU * k / 26.0 + 0.1 * sin(k * 9.0)
			MenuFx.speck(_light, Vector2(cos(turn) * far, sin(turn) * far * 0.2 - 10.0 - (k * 7) % 5 * 3.0 * sin(PI * out)), Color(MenuFx.PALE if k % 3 == 0 else MenuFx.EMBER, 1.0 - out))
	var cell: int = (_t / 5) % 13  # six drawings of a tongue, then a rest
	if cell < 6 and f > 0.4:
		_light.draw_texture_rect_region(TONGUES, Rect2(Vector2([-22, 14, 2, -8][(_t / 65) % 4] - 35.0 + _bend * 90.0, -COALS - _high() * 0.62 - 134.0 * 0.7), TONGUE * 2.0), Rect2(Vector2(cell * TONGUE.x, 0), TONGUE), Color(1, 1, 1, 0.6 * clampf(f, 0.0, 1.0)))


func _draw_smoke() -> void:
	if _calm or DrawSize.low:
		return
	var puff_age: float = (_t - _whooshed - 22) / 80.0
	if puff_age > 0.0 and puff_age < 1.0:  # and a puff of smoke after it
		for k in 3:
			var size: float = 50.0 + 90.0 * puff_age + 12.0 * k
			MenuFx.glow(_smoke, Vector2((k - 1) * 22.0 * (1.0 + puff_age), -COALS - _high() * 0.8 - 90.0 * puff_age - 14.0 * k), Vector2(size, size), Color("7c827e"), 0.2 * sin(PI * puff_age))
	for k in 5:
		var u: float = fposmod(_t / 230.0 + k / 5.0, 1.0)
		var wide: float = 34.0 + 70.0 * u
		MenuFx.glow(_smoke, Vector2(sin(u * 5.0 + k * 2.0) * 12.0 + 24.0 * u + _bend * 200.0 * u, -COALS - _high() * 0.75 - 80.0 * u), Vector2(wide, wide), Color("8c9490"), 0.10 * sin(u * PI))
