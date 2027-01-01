class_name TowerSky
extends Node2D
## What lies behind Conquest's tower (view/tower_screen.gd) and moves: at its foot the siege, camp fires, burning siege towers, leaning
## smoke, now and then a volley of fire arrows; half way up the storm, rolling clouds, slow lightning deep in them, ravens, ash; over
## it a sea of cloud, stars and a low red sun. Painting, clouds and far things each pass at their own pace, all slower than the tower.
## Only the two strips beside the tower and the gap in its battlements are seen, so that is where it all happens. `front` holds the thin
## cloud before the tower's outer edges. Reduced motion: it stands still. A slow PC: one layer of cloud, fewer of everything.

const FAR_TALL := 1750.0  # far.png, two view px a dot; its plain begins at PLAIN
const RAVEN: Texture2D = preload("res://art/birds/raven_fly.png")
const TALL := 2544.0  # the tower's painting
const PLAIN := 1560.0  # the land's horizon, px of far.png
const ENGINES: Array[Vector2] = [Vector2(104, 1570), Vector2(868, 1570), Vector2(815, 1566), Vector2(34, 1596), Vector2(928, 1600)]  # what burns in far.png: the siege towers, a frame, the palisades
const BURNING: Array[Array] = [  # where each of them burns: from its foot, how strong, which flame
	[[Vector2(-5, -62), 0.95, 0], [Vector2(8, -22), 0.6, 1]], [[Vector2(4, -66), 0.95, 1], [Vector2(-8, -34), 0.65, 2]],
	[[Vector2(-6, -18), 0.6, 0]], [[Vector2(0, -26), 0.7, 2]], [[Vector2(6, -22), 0.6, 1]]]
const VOLLEY := 430  # ticks from one to the next
const BOLT := 290
## Clouds that flow: noise bent by noise, each part of it drifting its own way, cut to the paintings' dots.
const CLOUDS := """shader_type canvas_item;
uniform float t = 0.0;
uniform float cam = 0.0;
uniform float plain = 2000.0;  // the land's horizon on the screen
uniform vec3 bolt = vec3(0.0);  // a light deep in them: where on the screen, how strong
uniform bool simple = false;
uniform bool front = false;  // the thin ones before the tower's outer edges
varying vec2 at;
void vertex() { at = VERTEX; }
float hash(vec2 p) { p = mod(p, 289.0); return fract(sin(p.x * 12.9898 + p.y * 78.233) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = p - i; f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float cross2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
// x in n steps of tone, the edge between two of them woven on the paintings' dots
float steps(float x, float n, vec2 p) { return floor(x * n + 0.5 + (cross2(p / 4.0) * 0.25 + cross2(p / 2.0) - 0.47) * 0.55) / n; }
float puff(vec2 p) { return abs(noise(p) * 2.0 - 1.0); }  // round heads with creases between them
float fbm(vec2 p) {
	return noise(p) * 0.50 + 0.10 + puff(p * 1.9 + 7.1) * 0.24 + puff(p * 3.9 + 3.7 + vec2(0.0, t * 0.03)) * 0.16 + puff(p * 7.9 + 1.9 - vec2(0.0, t * 0.05)) * 0.10 + puff(p * 15.7 + 4.3) * 0.06;
}
// rgb and how much of it, of the clouds at one depth
vec4 bank(vec2 p, float pace, float size, float wind, float seed, float foot, float high) {
	vec2 q = vec2(p.x, (p.y + cam * pace) * 1.55) / size + seed;
	vec2 drift = vec2(-t * wind, 0.0);
	vec2 bend = vec2(noise(q * 1.3 + drift * 0.6 + t * 0.05), noise(q * 1.3 + 9.0 - drift * 0.4 - t * 0.06)) - 0.5;
	vec2 r = q + drift + bend * 0.45;
	float n = fbm(r);
	float lit = clamp(0.5 + (n - fbm(r + vec2(0.10, -0.16))) * 2.6, 0.0, 1.0);  // from over them, a little from the right
	float storm = 1.0 - foot - high;
	float sea = smoothstep(290.0, 500.0, p.y + (n - 0.5) * 190.0);  // over the clouds: they lie below
	float cover = foot * 0.46 + storm * 0.66 + high * mix(0.12, 0.95, sea);
	float much = smoothstep(1.0 - cover - 0.10, 1.0 - cover + 0.20, n + 0.12);
	vec3 deep = vec3(0.085, 0.066, 0.058) * foot + vec3(0.085, 0.095, 0.115) * storm + vec3(0.20, 0.235, 0.285) * high;
	vec3 top = vec3(0.33, 0.215, 0.155) * foot + vec3(0.33, 0.345, 0.375) * storm + vec3(0.60, 0.635, 0.675) * high;
	lit = steps(lit, 5.0, p);
	vec3 c = mix(deep, top, lit * lit);
	c += vec3(0.20, 0.10, 0.045) * high * lit * smoothstep(560.0, 960.0, p.x) * (1.0 - 0.5 * sea);  // the low sun
	c += vec3(0.26, 0.10, 0.035) * foot * (1.0 - lit) * smoothstep(120.0, 420.0, p.y);  // the fires under them
	vec2 d = (p - bolt.xy) / vec2(190.0, 130.0);
	c += vec3(0.62, 0.70, 0.82) * bolt.z * steps(exp(-dot(d, d)) * (0.35 + 0.65 * n), 6.0, p);
	return vec4(c, much);
}
void fragment() {
	vec2 p = floor(at / 2.0) * 2.0 + 1.0;
	float row = p.y + cam;
	if (!front && p.x > 190.0 && p.x < 772.0 && row > 150.0) { discard; }  // the tower stands there
	float foot = smoothstep(1500.0, 1960.0, row);
	float high = 1.0 - smoothstep(520.0, 1000.0, row);
	if (front) {
		float edge = max(1.0 - smoothstep(110.0, 205.0, p.x), smoothstep(778.0, 850.0, p.x));
		vec4 c = edge > 0.0 ? bank(p, 1.15, 300.0, 0.16, 31.0, foot, high) : vec4(0.0);
		COLOR = vec4(c.rgb, steps(c.a * edge, 4.0, p) * 0.42);
	} else {
		float open = 1.0 - 0.9 * smoothstep(plain - 210.0, plain - 70.0, p.y);  // over the camps the sky stays clear
		vec4 c = bank(p, 0.68, 400.0, 0.055, 0.0, foot, high);
		c.a = steps(c.a, 5.0, p) * 0.86;
		if (!simple) {
			vec4 n = bank(p, 0.84, 270.0, 0.10, 17.0, foot, high);
			n.a = steps(n.a, 5.0, p) * 0.72;
			float a = n.a + c.a * (1.0 - n.a);
			c = vec4((n.rgb * n.a + c.rgb * c.a * (1.0 - n.a)) / max(a, 0.001), a);
		}
		COLOR = vec4(c.rgb, c.a * steps(open, 5.0, p));
	}
}"""

## Smoke and mist, soft pictures put on the same dots: torn by noise, in four steps of tone.
const SMOKE := """shader_type canvas_item;
varying vec2 at;
varying vec4 ink;
void vertex() { at = VERTEX; ink = COLOR; }
float hash(vec2 p) { p = mod(p, 289.0); return fract(sin(p.x * 12.9898 + p.y * 78.233) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = p - i; f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float cross2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
// x in n steps of tone, the edge between two of them woven on the paintings' dots
float steps(float x, float n, vec2 p) { return floor(x * n + 0.5 + (cross2(p / 4.0) * 0.25 + cross2(p / 2.0) - 0.47) * 0.55) / n; }
void fragment() {
	vec2 p = floor(at / 2.0) * 2.0 + 1.0;
	float a = texture(TEXTURE, UV + (p - at) * vec2(dFdx(UV.x) / dFdx(at.x), dFdy(UV.y) / dFdy(at.y))).a;
	a *= 0.45 + 0.75 * noise(p / 30.0 + vec2(-TIME * 0.25, TIME * 0.5)) + 0.45 * noise(p / 11.0 + vec2(0.0, TIME * 0.7));
	COLOR = vec4(ink.rgb, ink.a * steps(min(a, 1.0), 4.0, p));
}"""

var _far: Texture2D = load("res://art/ui/tower/far.png")
var cam := 0.0
var front := Node2D.new()
var flash := 0.0  # how strong the light in the clouds is now: the tower's edges take it too
var _t := 0
var _calm := Transition.reduced
var _fires := Node2D.new()
var _smoke := Node2D.new()
var _light := Node2D.new()
var _clouds := Node2D.new()
var _near := Node2D.new()


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var burning := ShaderMaterial.new()
	burning.shader = Transition.shader(CampFire.FLAMES)
	burning.set_shader_parameter("dots", Vector2(20, 34))
	_fires.material = burning
	_light.material = MenuFx.additive()
	_smoke.material = smoke()
	for n: Node2D in [_clouds, front]:
		var m := ShaderMaterial.new()
		m.shader = Transition.shader(CLOUDS)
		m.set_shader_parameter("front", n == front)
		n.material = m
		n.draw.connect(func() -> void: n.draw_rect(Rect2(Vector2.ZERO, StageView.SCREEN), Color.WHITE))
	_fires.draw.connect(_draw_fires)
	_smoke.draw.connect(_draw_smoke)
	_light.draw.connect(_draw_light)
	_near.draw.connect(_draw_near)
	for n: Node2D in [_clouds, _smoke, _fires, _light, _near]:
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(n)


static func smoke() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Transition.shader(SMOKE)
	return m


## The land's row at the screen's head when the tower's is `cam`.
func land() -> float:
	return roundf(cam * (FAR_TALL - StageView.SCREEN.y) / (TALL - StageView.SCREEN.y))


## The eye has moved: a tick of it all.
func show_at(row: float, t: int) -> void:
	cam = row
	_t = 0 if _calm else t
	var u: float = float(_t % BOLT) / 58.0
	flash = 0.0
	if u < 1.0 and _t > 0:  # it swells and sinks, twice
		flash = pow(sin(PI * u), 2.0) * (0.72 + 0.28 * sin(u * 15.0)) * _zone(700.0, 1750.0)
	var k: int = _t / BOLT
	for n: Node2D in [_clouds, front]:
		var m := n.material as ShaderMaterial
		m.set_shader_parameter("t", _t / 60.0)
		m.set_shader_parameter("cam", cam)
		m.set_shader_parameter("plain", PLAIN - land())
		m.set_shader_parameter("simple", DrawSize.low)
		m.set_shader_parameter("bolt", Vector3(70.0 if k % 2 == 0 else 890.0, 130.0 + (k * 97) % 250, flash))
	front.visible = not DrawSize.low
	queue_redraw()
	for n: Node2D in [_fires, _smoke, _light, _near]:
		n.queue_redraw()


## 1 while the middle of the screen is between these rows of the tower, soft over 200 px.
func _zone(from: float, to: float) -> float:
	var mid: float = cam + 270.0
	return clampf(minf(mid - from, to - mid) / 200.0 + 0.5, 0.0, 1.0)


func _draw() -> void:
	draw_texture_rect(_far, Rect2(0, -land(), 960, FAR_TALL), false)
	var seen: float = clampf((700.0 - cam) / 500.0, 0.0, 1.0)
	if seen > 0.0:
		for k in 30 if DrawSize.low else 64:  # cold stars, before the clouds
			var at := Vector2(fposmod(k * 0.618034, 1.0) * 960.0, fposmod(k * 0.754878 + 0.3, 1.0) * 420.0 - land() * 0.5)
			MenuFx.speck(self, at, Color(0.80, 0.87, 0.96, seen * (0.45 + 0.35 * sin(_t * (0.02 + 0.013 * (k % 5)) + k * 1.9))))


func _engine(k: int) -> Vector2:
	return ENGINES[k] - Vector2(0, land())


func _siege_seen() -> bool:
	return PLAIN - land() < 640.0


func _draw_fires() -> void:
	if not _siege_seen():
		return
	(_fires.material as ShaderMaterial).set_shader_parameter("t", 0.4 if _calm else fmod(_t / 3 / 20.0, 200.0))
	(_fires.material as ShaderMaterial).set_shader_parameter("bend", 0.0 if _calm else 0.28 + 0.1 * sin(_t * 0.03))
	for k in ENGINES.size():
		for part: Array in BURNING[k]:
			var much: float = part[1] * (0.82 + 0.1 * sin(_t * 0.09 + k * 2.0))
			var r := Rect2(_engine(k) + part[0] - Vector2(20, 68), Vector2(40, 68))
			var ink := Color(MenuFx.EMBER, much / 1.6)
			for id: float in [8.0 + part[2], float(part[2])]:
				_fires.draw_polygon([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [ink, ink, ink, ink],
						[Vector2(id, 0), Vector2(id + 0.999, 0), Vector2(id + 0.999, 1), Vector2(id, 1)])


## Smoke off the burning towers: it leans in the wind, and every puff swells and turns as it goes.
func _draw_smoke() -> void:
	if not _siege_seen():
		return
	var many: int = 9 if DrawSize.low else 20
	for k in ENGINES.size():
		for i in many:
			var u: float = fposmod(_t / (620.0 + 40.0 * k) + float(i) / many, 1.0)
			var size: float = 40.0 + 130.0 * u
			var at := _engine(k) + Vector2(150.0 * pow(u, 1.4) + 14.0 * sin(u * 9.0 + i * 1.7 + _t * 0.008), -60.0 - 330.0 * u + 8.0 * sin(i * 2.3))
			MenuFx.glow(_smoke, at, Vector2(size * (1.0 + 0.3 * sin(i + _t * 0.011)), size), Color("5a3a28").lerp(Color("0f0d0d"), minf(u * 5.0, 1.0)), 0.75 * minf(u * 8.0, 1.0) * (1.0 - u))


## What shines: the fires' light on the land, the camp fires, the arrows, the low sun.
func _draw_light() -> void:
	var few: int = 2 if DrawSize.low else 1
	if _siege_seen():
		for k in ENGINES.size():
			var much: float = 0.3 + 0.04 * sin(_t * 0.11 + k * 2.0)
			MenuFx.glow(_light, _engine(k) + Vector2(0, -50), Vector2(210, 200), MenuFx.EMBER, much)
			MenuFx.glow(_light, _engine(k) + Vector2(0, 4), Vector2(190, 36), MenuFx.EMBER, much)
			for i in 12 / few:
				var u: float = fposmod(_t / 150.0 + i * 0.37 + k * 0.2, 1.0)
				MenuFx.speck(_light, _engine(k) + Vector2((i * 13) % 24 - 12 + 70.0 * u + 8.0 * sin(u * 7.0 + i), -40.0 - 130.0 * u), Color(MenuFx.PALE.lerp(MenuFx.EMBER, u), sin(PI * u)))
		for k in 22 / few:  # camp fires, smaller toward the horizon
			var deep: float = fposmod(k * 0.381966, 1.0)
			var at := Vector2(fposmod(k * 0.618034, 1.0) * 330.0, PLAIN + 8.0 + 150.0 * deep * deep - land())
			at.x += 0.0 if at.x < 165.0 else 630.0
			var burn: float = 0.75 + 0.25 * sin(_t * (0.11 + 0.02 * (k % 4)) + k * 2.0)
			MenuFx.glow(_light, at, Vector2(18, 12) * (1.0 + 2.0 * deep), MenuFx.EMBER, 0.5 * burn)
			MenuFx.speck(_light, at, Color(MenuFx.PALE, burn))
			MenuFx.speck(_light, at + Vector2(0, -2), Color(MenuFx.EMBER, 0.8 * burn))
		_volley(few)
	var sun: float = clampf((620.0 - cam) / 400.0, 0.0, 1.0)
	if sun > 0.0:
		MenuFx.glow(_light, Vector2(842, 490.0 - land()), Vector2(300, 150), Color("c8472a"), 0.16 * sun)
		MenuFx.glow(_light, Vector2(842, 496.0 - land()), Vector2(130, 70), Color("ff9a5c"), 0.18 * sun)


## A few fire arrows, far off, now from one side of the tower, now from the other.
func _volley(few: int) -> void:
	if _calm:
		return
	var from_left: bool = (_t / VOLLEY) % 2 == 0
	for i in 12 / few:
		var u: float = (_t % VOLLEY - 30 - (i * 7) % 19) / 115.0
		for tail in 5:
			var v: float = u - tail * 0.016
			if u > 0.0 and u < 1.0 and v > 0.0:
				var x: float = lerpf(-10.0, 178.0, v) + (i * 23) % 36 - 18
				var at := Vector2(x if from_left else 960.0 - x, PLAIN - land() - 20.0 + (i * 11) % 26 - 4.0 * (130.0 + (i * 17) % 40) * v * (1.0 - v))
				MenuFx.speck(_light, at, Color(MenuFx.PALE if tail == 0 else MenuFx.EMBER, 1.0 - tail * 0.19))


## Ravens that circle the tower and ash in the wind, before the clouds and behind the stones.
func _draw_near() -> void:
	if _calm:
		return
	var storm: float = _zone(950.0, 1900.0)
	if storm <= 0.0:
		return
	var few: int = 2 if DrawSize.low else 1
	for k in 7 / few:
		var turn: float = _t * (0.010 + 0.0016 * (k % 3)) + k * 1.9
		var side: float = 130.0 if k % 2 == 0 else 830.0
		var at := Vector2(side + cos(turn) * (95.0 + 12.0 * (k % 3)), 110.0 + (k * 67) % 260 + sin(turn) * 26.0 + 5.0 * sin(_t * 0.03 + k))
		var big: float = 72.0 if k % 3 == 0 else 36.0
		var way: float = 1.0 if sin(turn) < 0.0 else -1.0  # the far half of its ring one way, the near half the other
		_near.draw_texture_rect_region(RAVEN, Rect2(at.round(), Vector2(big * way, big)), Rect2(BirdView.wing("raven", _t + k * 31) * 36, 0, 36, 36), Color(0.42, 0.33, 0.26, storm))
	for k in 46 / few:
		var a := fposmod(k * 0.618034, 1.0)
		var b := fposmod(k * 0.754878 + 0.2, 1.0)
		var x: float = fposmod(a * 1000.0 + _t * (1.5 + 1.3 * b), 1000.0) - 20.0
		var y: float = fposmod(b * 580.0 - _t * (0.25 + 0.4 * a) - cam * 0.9, 580.0) - 20.0 + 12.0 * sin(_t * 0.03 + k)
		MenuFx.speck(_near, Vector2(x, y), Color(1.0, 0.56, 0.22, 0.75 * storm) if k % 4 == 0 else Color(0.55, 0.51, 0.49, 0.5 * storm))
