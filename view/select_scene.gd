class_name SelectScene
extends Node2D
## The fighter select's place (view/fighter_select.gd; the owner: "at night in the dark woods with a camp around ... sitting in a
## circle on logs in front of a fire pit"; "Ambient nighttime vibes"): one painted camp in layers, far to near, the logs, the pit
## before them (hearth, view/camp_fire.gd), what lies nearest to us over it all. The hotter the fire, the farther its light reaches.
## Quiet life in it: mist, moonlight between the leaves, a banner, ferns, a horse's ear and tail, a man at the far fire (SWAYS),
## fireflies, now and then a leaf. Everything eases from where it is, so any change may come at any time.
## The pictures are art/ui/select/camp_*.png and camp.json says where each goes (tools/art/ui/select_pack.py camp()): a better
## camp takes its place by file name. With reduced motion nothing drifts or flickers; on a PC that draws slowly (DrawSize.low)
## the near mist, leaves and fireflies go.

const DIR := "res://art/ui/select/"
const PARTS := ["camp_far", "camp_ground", "camp_middle", "camp_big_trunks", "camp_log_left", "camp_log_right", "camp_pit", "camp_gear", "camp_front", "grass_1", "grass_2", "grass_3", "grass_4", "grass_5", "grass_6", "mist_1", "mist_2", "mist_3", "coin", "hand"]
const CELLS := {"coin": 7, "hand": 3}  # drawings side by side in a strip
const FIRE := MenuFx.EMBER
const MOST := 8  # FighterSelect.MOST
## THE LAYOUT: every place of the camp, all here, for the picture behind it: change these with it and nothing else.
const GROUND := 442.0  # where the outermost sit; the inner ones a little farther back (ground)
const ARC := 8.0  # so much farther back sit those by the fire
const HEARTH := Vector2(481, 453)  # the flames' foot in the pit
const MIDDLE := 480.0
const INNER: Array[float] = [178.0, 178.0, 165.0, 165.0, 150.0, 150.0, 140.0, 140.0]  # from there to the first on each side, by how many there are
const SEAT_W: Array[float] = [214.0, 214.0, 152.0, 152.0, 108.0, 108.0, 88.0, 88.0]  # a seat's share of the ground
const PIT_HALF := 97.0  # half the pit's width: no name comes nearer
const FACES_AT := Vector2(47, 38)  # the first face's place; five on each banner, the open sky between them
const FACE_STEP := Vector2(66.5, 73)
const SKY := 202.5  # how wide it is
const FAR_FIRE := Vector2(562, 295)
const TENT := Vector2(402, 266)  # the light in it
## What moves a little: [the layer it is on, its middle, its half size, px it goes, 0 it sways or the ticks from one twitch to the next, how long one lasts]
const SWAYS := [
	["mid", Vector2(209, 196), Vector2(26, 44), Vector2(2.4, 0), 0, 0],  # the banner
	["mid", Vector2(774, 203), Vector2(32, 18), Vector2(0, 2.2), 0, 0],  # a flag
	["mid", Vector2(742, 272), Vector2(15, 17), Vector2(0, 1.6), 560, 26],  # a horse's ears
	["mid", Vector2(800, 300), Vector2(12, 24), Vector2(2.2, 0), 820, 70],  # and a tail
	["back", Vector2(526, 280), Vector2(18, 28), Vector2(1.6, 0), 960, 150],  # a man at the far fire shifts
	["fog", Vector2(60, 480), Vector2(110, 70), Vector2(1.8, 0.6), 0, 0],  # ferns
	["fog", Vector2(910, 490), Vector2(100, 70), Vector2(1.8, 0.6), 0, 0]]
## The clumps nearest to us, each swaying on its foot in its own time: [picture, its left edge, its foot]
const GRASS := [[3, -14, 556], [2, 88, 560], [6, 178, 552], [4, 262, 562], [5, 640, 560], [1, 712, 566], [2, 812, 562], [3, 880, 556], [6, 560, 554]]

const NIGHT := Color(0.86, 0.93, 0.97)
const LIT := Color(1.46, 1.22, 0.96)
const NEAREST := Color(0.62, 0.74, 0.86)  # what lies before the fire, its dark side to us
const MOON := Color(0.44, 0.72, 0.74)  # what the mist takes
const BEAMS := [[440, 60, -110], [500, 70, -20], [560, 60, 80]]  # moonlight between the leaves: x at the top, how wide, how far it leans
## [picture, its height, its row, px a tick, how far it follows the hand, its alpha]: far to near
const MIST := [["mist_1", 128, 200, 0.10, 3.0, 0.16], ["mist_2", 144, 268, -0.16, 3.5, 0.13]]
const NEAR_MIST := ["mist_3", 120, 398, 0.27, 6.0, 0.08]
const MIST_W := 1280.0
## The night over the camp, and the fire's pool in it: five steps of light with ragged edges, warm by the fire, blue-black at the
## picture's edges; the moon keeps the sky in the middle open. It only takes light away: how bright the pool is, _in_light says.
const POOL := """shader_type canvas_item;
render_mode blend_mul;
uniform vec2 fire = vec2(481.0, 445.0);
uniform float reach = 1.0;
varying vec2 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec2 q = floor(at * 0.5);
	vec2 d = (q * 2.0 - fire) / (vec2(560.0, q.y * 2.0 < fire.y ? 330.0 : 210.0) * reach);
	float grain = mod(q.x + 2.0 * mod(q.x + q.y, 2.0), 4.0) * 0.25 - 0.375;
	int level = clamp(int(floor(length(d) * 4.0 + grain * 0.55)), 0, 4);
	vec3 steps[5] = {vec3(1.0, 0.93, 0.80), vec3(0.88, 0.81, 0.74), vec3(0.62, 0.67, 0.74), vec3(0.42, 0.52, 0.65), vec3(0.29, 0.39, 0.54)};
	float sky = smoothstep(150.0, 60.0, abs(at.x - 490.0)) * smoothstep(330.0, 180.0, at.y);
	COLOR = vec4(max(steps[level], vec3(0.74, 0.86, 0.96) * sky), 1.0);
}"""
## Even dots at any size, as view/sharp_pixels.gdshader; within a spot (its middle, its half size) the picture goes aside by whole dots.
const SWAY := """shader_type canvas_item;
uniform vec4 spots[4];
uniform vec2 moves[4];
uniform int many = 4;
varying vec2 at;
varying vec4 ink;
void vertex() { at = VERTEX; ink = COLOR; }
void fragment() {
	vec2 size = vec2(textureSize(TEXTURE, 0));
	vec2 uv = UV * size;
	vec2 fw = fwidth(uv);
	vec2 off = vec2(0.0);
	for (int k = 0; k < many; k++) {
		off += moves[k] * smoothstep(1.0, 0.25, length((at - spots[k].xy) / max(spots[k].zw, vec2(1.0))));
	}
	uv -= floor(off + 0.5);
	vec2 seam = floor(uv + 0.5);
	vec2 sharp = seam + clamp((uv - seam) / max(fw, vec2(1e-5)), -0.5, 0.5);
	COLOR = texture(TEXTURE, mix(sharp, floor(uv) + 0.5, step(0.99, fw) * step(fw, vec2(1.01))) / size) * ink;
}"""

## A fire: noise pulled upward, cut to dots (dots: how many across and up) and six steps of colour. UV.x's whole part tells one from
## the other, 8 and up the slower, wider one behind; COLOR is the colour on its edges alone, and in the alpha its strength (of 1.6).
const FIRE_CODE := """shader_type canvas_item;
uniform float t = 0.0;
uniform vec2 dots = vec2(36.0, 64.0);
uniform float bend = 0.0;  // to a side, by a wind
uniform float hot = 0.0;   // the heart grows and whitens
uniform float tint = 0.0;  // how much more of COLOR it takes
float hash(vec2 p) { p = mod(p, 289.0); return fract(sin(p.x * 12.9898 + p.y * 78.233) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = p - i; f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	float id = floor(UV.x);
	vec2 q = floor(vec2(fract(UV.x), UV.y) * dots);
	vec2 g = q * mix(1.0, 36.0 / dots.x, 0.6);  // a larger fire has larger tongues, and more of them
	bool back = id > 7.5;
	float s = COLOR.a * 1.6;
	float up = 1.0 - (q.y + 0.5) / dots.y;
	float x = (q.x + 0.5) / dots.x - 0.5 + (noise(vec2(t * 1.7 + up * 2.2, id * 7.0)) - 0.5) * 0.42 * up - bend * up * up;
	float h = up / (0.18 + 0.6 * s * (back ? 1.12 : 0.92));
	float d = abs(x) * 2.0 / (back ? 0.86 : 0.72) / (0.55 + 0.45 * min(s, 1.0));
	float sp = t * (back ? 6.0 : 9.0);
	float v = noise(vec2(g.x * 0.19 + id * 17.0, g.y * 0.12 + sp)) * 0.62 + noise(vec2(g.x * 0.41 + id * 5.0, g.y * 0.25 + sp * 1.9)) * 0.38;
	float f = 1.0 - h - d * d * (0.55 + 1.3 * h) + (v - 0.5) * (0.3 + 1.5 * h) - max(up - 0.8, 0.0) * 4.0 - (back ? 0.1 : 0.0);
	int level = clamp(int(floor(f * (5.2 + 2.0 * hot))) - (back ? 2 : 0), 0, 5);
	vec3 ramp[6] = {vec3(0.361, 0.071, 0.063), vec3(0.659, 0.133, 0.071), vec3(0.886, 0.329, 0.086), vec3(0.98, 0.557, 0.157), vec3(1.0, 0.784, 0.361), vec3(1.0, 0.933, 0.729)};
	vec3 c = ramp[level];
	float k = level == 0 ? 0.5 : (level == 1 ? 0.25 : 0.0);
	k = min(k + tint * 0.5, 0.85);
	c = c * (1.0 - k) + COLOR.rgb * (0.5 + 0.5 * max(c.r, max(c.g, c.b))) * k;
	COLOR = vec4(c, f > 0.0 && up > 0.09 * d * d ? 1.0 : 0.0);
}"""

static var _places: Dictionary = {}  # camp.json
var tex: Dictionary  # FighterSelect._tex
var feet_x := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var here := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])  # 0 nobody's, 1 he has his place
var size := 1.0  # the logs', with the fighters'
var look := 0.0  # -1 to 1: where the hands are, the far things lean the other way
var hearth: CampFire = null  # the caller puts it over the fighters
var near := Node2D.new()  # additive too, over the fighters: the caller puts it in its place
var fog := Node2D.new()  # what lies nearest: kettle, bags, ferns, the near mist, leaves
var air: Array[MenuFx.Drift] = []  # ash far behind, embers before the woods, soft sparks near the eye: the caller puts the last in its place
var _lean := 0.0
var _cloud := 0.0  # how much of one is before the moon
var _t := 0
var _calm := Transition.reduced
var _back := Node2D.new()
var _mid := Node2D.new()
var grass := Node2D.new()  # over all of that, in fog
var behind := Control.new()  # the fighters who stand behind the logs
var _fires := Node2D.new()
var _glow := Node2D.new()
var _logs := Node2D.new()
var _pool := ColorRect.new()


## Where a picture's corner goes.
static func place(name: String) -> Vector2:
	if _places.is_empty():
		_places = JSON.parse_string(FileAccess.get_file_as_string(DIR + "camp.json"))
	return Vector2(_places[name][0], _places[name][1])


## The gold thread under the face in slot n: points of [x, y].
static func thread(n: int) -> Array:
	place("camp_far")
	return _places.get("thread", [])[n] if _places.has("thread") else []


func _init(pictures: Dictionary) -> void:
	tex = pictures
	hearth = CampFire.new(tex.camp_pit)
	hearth.position = HEARTH
	hearth.ground.position = HEARTH
	for n: Node2D in [_back, _mid, fog]:
		var sway := ShaderMaterial.new()
		sway.shader = Transition.shader(SWAY)
		n.material = sway
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var sharp := ShaderMaterial.new()
	sharp.shader = CloseView.SHARP
	for n: Node2D in [_logs, grass]:
		n.material = sharp
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for n: Node2D in [_glow, near]:
		n.material = MenuFx.additive()
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var burning := ShaderMaterial.new()
	burning.shader = Transition.shader(FIRE_CODE)
	burning.set_shader_parameter("dots", Vector2(9, 15))
	_fires.material = burning
	_fires.draw.connect(_draw_fires)
	var dark := ShaderMaterial.new()
	dark.shader = Transition.shader(POOL)
	_pool.material = dark
	_pool.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pool.position = Vector2(-20, -20)
	_pool.size = StageView.SCREEN + Vector2(40, 40)
	_back.draw.connect(_draw_back)
	_mid.draw.connect(_draw_mid)
	behind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logs.draw.connect(_draw_logs)
	_glow.draw.connect(_draw_glow)
	near.draw.connect(_draw_near)
	fog.draw.connect(_draw_fog)
	grass.draw.connect(_draw_grass)
	fog.add_child(grass)
	for depth: MenuFx.Drift.Depth in [MenuFx.Drift.Depth.ASH, MenuFx.Drift.Depth.EMBERS, MenuFx.Drift.Depth.SPARKS]:
		air.append(MenuFx.Drift.new(depth))
	air[1].room = Rect2(0, 200, 960, 330)
	air[2].room = Rect2(0, 236, 960, 300)  # never over the faces
	for n: CanvasItem in [_back, _fires, _mid, air[0], _pool, _glow, hearth.ground, behind, _logs, air[1]]:
		add_child(n)


## Drawing k of a strip, `high` px tall, the middle of its foot at `foot`.
func cell(on: CanvasItem, name: String, k: int, foot: Vector2, high: float, ink := Color.WHITE) -> void:
	var t: Texture2D = tex[name]
	var w: float = t.get_width() / float(CELLS[name])
	var wide: float = high * w / t.get_height()
	on.draw_texture_rect_region(t, Rect2(foot - Vector2(wide / 2.0, high), Vector2(wide, high)), Rect2(k * w, 0, w, t.get_height()), ink)


## The ground's height at x: a half circle, those by the fire farther back.
static func ground(x: float) -> float:
	return GROUND - roundf(ARC * clampf(1.0 - (absf(x - MIDDLE) - 165.0) / 150.0, 0.0, 1.0))


func tick() -> void:
	_t += 1
	_lean += ((0.0 if _calm else look) - _lean) * 0.05
	hearth.tick()
	for a in air:
		a.look = look
		a.strength = 0.5 + 0.5 * minf(hearth.fire(), 1.2)
	_sway()
	(_pool.material as ShaderMaterial).set_shader_parameter("reach", 0.78 + 0.34 * hearth.fire())
	for n: Node2D in [_back, _mid, _fires, _glow, _logs, near, fog, grass]:
		n.queue_redraw()


## Each of SWAYS a tick on.
func _sway() -> void:
	if _calm:
		return
	var nodes := {"back": _back, "mid": _mid, "fog": fog}
	var spots := {}
	var moves := {}
	for name: String in nodes:
		spots[name] = []
		moves[name] = []
	for k in SWAYS.size():
		var s: Array = SWAYS[k]
		var much: float = 0.7 * sin(_t * 0.021 + k * 2.0) + 0.3 * sin(_t * 0.053 + k)
		if int(s[4]) > 0:  # a twitch, somewhere in each stretch of its ticks: no two gaps alike
			var n: int = _t / int(s[4])
			var age: int = _t % int(s[4]) - absi(hash(n * 31 + k)) % (int(s[4]) - int(s[5]))
			much = sin(PI * age / int(s[5])) * (1.0 if int(s[5]) > 100 else sin(age * 0.45)) if age > 0 and age < int(s[5]) else 0.0
		spots[s[0]].append(Vector4(s[1].x, s[1].y, s[2].x, s[2].y))
		moves[s[0]].append(Vector2(s[3]) * much)
	for name: String in nodes:
		((nodes[name] as Node2D).material as ShaderMaterial).set_shader_parameter("many", spots[name].size())
		while spots[name].size() < 4:  # the shader's
			spots[name].append(Vector4(-999, -999, 1, 1))
			moves[name].append(Vector2.ZERO)
		var m := (nodes[name] as Node2D).material as ShaderMaterial
		m.set_shader_parameter("spots", PackedVector4Array(spots[name]))
		m.set_shader_parameter("moves", PackedVector2Array(moves[name]))


func _follow(far: float) -> float:
	return snappedf(-_lean * far, 0.5)


## The colour of the light on what `much` of the fire's reaches.
func _in_light(much: float, seen := 1.0) -> Color:
	return Color(NIGHT.lerp(LIT, clampf(hearth.fire() * much, 0.0, 1.2)), seen)


func _bank(on: CanvasItem, m: Array) -> void:
	var x: float = fposmod((0.0 if _calm else _t * float(m[3])) + _follow(m[4]), MIST_W)
	for at: float in [x - MIST_W, x]:
		on.draw_texture_rect(tex[m[0]], Rect2(snappedf(at, 0.5), m[2], MIST_W, m[1]), false, Color(MOON, m[5]))


func _lay(on: Node2D, name: String, far: float, much: float, ink := Color.WHITE) -> void:
	if tex.has(name):
		on.draw_texture(tex[name], place(name) + Vector2(_follow(far), 0), _in_light(much) * ink)


func _draw_back() -> void:
	_lay(_back, "camp_far", 4.0, 0.25)
	_cloud = 0.0
	for k in 3:  # thin clouds pass before the moon, and are gone before the crowns
		var u: float = fposmod((0.0 if _calm else _t * 0.00055) + k / 3.0, 1.0)
		_cloud = maxf(_cloud, exp(-pow((lerpf(400.0, 580.0, u) - 490.0) / 45.0, 2.0)))
		MenuFx.glow(_back, Vector2(roundf(lerpf(400.0, 580.0, u)), 34.0 + 22.0 * k), Vector2(150, 26), Color("24344c"), 0.55 * sin(PI * u))
	_bank(_back, MIST[0])
	_lay(_back, "camp_ground", 0.0, 0.9)
	_bank(_back, MIST[1])


func _draw_mid() -> void:
	_lay(_mid, "camp_middle", 3.0, 0.6)
	_lay(_mid, "camp_big_trunks", -3.0, 0.7)


## The camp's other fire, small and far.
func _draw_fires() -> void:
	(_fires.material as ShaderMaterial).set_shader_parameter("t", 0.4 if _calm else fmod(_t / 4 / 15.0, 200.0))
	var r := Rect2(FAR_FIRE + Vector2(_follow(4.0) - 9.0, -30.0), Vector2(18, 30))
	var ink := Color(FIRE, 0.4)
	_fires.draw_polygon([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [ink, ink, ink, ink],
			[Vector2(0, 0), Vector2(0.999, 0), Vector2(0.999, 1), Vector2(0, 1)])


## Two sit on a log: it lies in the middle between them, the first two are always there, one more rolls in with its first man.
## The shadows fall away from the fire, the lower it burns the longer.
func _draw_logs() -> void:
	var long: float = 1.5 - 0.6 * minf(hearth.fire(), 1.2)
	for p in MOST:
		if here[p] > 0.01:
			var side: float = signf(feet_x[p] - MIDDLE)
			MenuFx.glow(_logs, Vector2(feet_x[p] + side * 74.0 * long * size, ground(feet_x[p]) - 5.0), Vector2(270.0 * long, 34) * size, Color("04070e"), 0.72 * here[p])
	for first in [4, 5, 0, 1]:
		var a: float = here[first]
		if a <= 0.01 and first > 1:
			continue
		var b: float = here[first + 2]
		var side: float = -1.0 if first % 2 == 0 else 1.0
		var x: float = (feet_x[first] * a + feet_x[first + 2] * b) / (a + b) if a > 0.01 else MIDDLE + side * INNER[0]
		var seen: float = a if first > 1 else 1.0
		x += side * roundf(260.0 * pow(1.0 - seen, 2.0))
		var t: Texture2D = tex.camp_log_left if side < 0.0 else tex.camp_log_right
		var wide := Vector2(t.get_size()) * size
		_logs.draw_texture_rect(t, Rect2(Vector2(roundf(x - wide.x / 2.0), roundf(ground(x) - wide.y - 3.0 * size)), wide), false, _in_light(0.7, seen))


func _draw_glow() -> void:
	var more := maxf(hearth.fire() - 0.2, 0.0)  # the picture has a low fire's light in it
	MenuFx.glow(_glow, HEARTH - Vector2(0, 90), Vector2(700 + 500 * more, 380 + 200 * more), FIRE, 0.22 * more)  # on the mist and the trunks
	MenuFx.glow(_glow, HEARTH - Vector2(0, 10), Vector2(1000, 180), FIRE, 0.22 * more)  # on the ground
	var flick: float = 0.0 if _calm else 0.05 * sin(_t * 0.11) + 0.04 * sin(_t * 0.27 + 1.0)
	MenuFx.glow(_glow, FAR_FIRE + Vector2(_follow(4.0), -4.0), Vector2(110, 60), FIRE, 0.42 + 1.4 * flick)
	MenuFx.glow(_glow, TENT + Vector2(_follow(4.0), 0), Vector2(100, 86), FIRE, 0.27 if _calm else 0.27 + 0.13 * sin(_t * 0.0105 + 2.0))  # slowly, in its own time
	for k in BEAMS.size():
		var b: Array = BEAMS[k]
		var ink := Color(0.32, 0.55, 0.62, 0.07 if _calm else (0.06 + 0.035 * sin(_t * (0.0061 + 0.0017 * k) + k * 2.1)) * (2.6 - 1.8 * _cloud))
		var top := Vector2(float(b[0]) + _follow(4.0), 0)
		var foot := top + Vector2(b[2], 330)
		var out := Vector2(b[1], 0)
		for side: float in [-1.0, 1.0]:
			_glow.draw_polygon([top, top + out * side * 0.5, foot + out * side, foot], [ink, Color(ink, 0.0), Color(ink, 0.0), Color(ink, 0.0)])
	if _calm or DrawSize.low:
		return
	for k in 10:  # dust in the moonlight
		var b: Array = BEAMS[k % 3]
		var u: float = fposmod(_t * 0.0011 + k * 0.37, 1.0)
		MenuFx.speck(_glow, Vector2(float(b[0]) + float(b[2]) * u + 14.0 + (k * 29) % 40 + 6.0 * sin(_t * 0.013 + k), 60.0 + 260.0 * u), Color(0.6, 0.82, 0.84, 0.26 * sin(PI * u)))
	for k in 7:  # fireflies, far back
		var at := Vector2(fposmod(k * 397.0, 960.0) + 34.0 * sin(_t * 0.006 + k * 2.0), 262.0 + (k * 53) % 80 + 12.0 * sin(_t * 0.011 + k))
		var a: float = pow(maxf(sin(_t * 0.018 + k * 1.9), 0.0), 3.0)
		MenuFx.glow(_glow, at, Vector2(14, 14), Color(0.66, 0.95, 0.45), 0.3 * a)
		MenuFx.speck(_glow, at, Color(0.85, 1.0, 0.6, 0.7 * a))


## Over the fighters: the fire's light on their fronts.
func _draw_near() -> void:
	MenuFx.glow(near, HEARTH - Vector2(0, 40), Vector2(900, 260), FIRE, 0.10 * hearth.fire() + 0.18 * maxf(hearth.surge(), 0.0))


func _draw_grass() -> void:
	for k in GRASS.size():
		var g: Array = GRASS[k]
		var t: Texture2D = tex["grass_%d" % g[0]]
		var lean: float = 0.0 if _calm else 1.4 * sin(_t * 0.019 + k * 1.7) + 0.8 * sin(_t * 0.047 + k * 2.9)  # px at its tips
		grass.draw_set_transform_matrix(Transform2D(Vector2.RIGHT, Vector2(-lean / t.get_height(), 1.0), Vector2(float(g[1]) + _follow(-4.0), g[2])))
		grass.draw_texture(t, Vector2(0, -t.get_height()), _in_light(0.5) * NEAREST)
	grass.draw_set_transform_matrix(Transform2D.IDENTITY)
	var pass_by: float = (_t % 760) / 210.0  # now and then an ember goes by close to the eye, soft and dark
	if pass_by < 1.0 and not _calm:
		var way: float = 1.0 if (_t / 760) % 2 == 0 else -1.0
		MenuFx.glow(grass, Vector2(MIDDLE + way * (420.0 - 560.0 * pass_by), 500.0 - 150.0 * pass_by + 16.0 * sin(pass_by * 7.0)).round(), Vector2(17, 17), Color("b4481c"), 0.5 * sin(PI * pass_by))


func _draw_fog() -> void:
	for name: String in ["camp_gear", "camp_front"]:
		_lay(fog, name, -3.0, 0.5, NEAREST)
	if DrawSize.low:
		return
	_bank(fog, NEAR_MIST)
	if _calm:
		return
	for k in 3:  # a leaf comes down now and then
		var u: float = fposmod(_t / (700.0 + k * 90.0) + k * 0.37, 2.2)
		if u > 1.0:
			continue
		var at := Vector2(fposmod(k * 211.0 + 90.0 * u, 960.0) + 26.0 * sin(u * 22.0 + k), 236.0 + 260.0 * u)
		if absf(at.x - HEARTH.x) > 110.0:
			fog.draw_rect(Rect2((at / 2.0).round() * 2.0, Vector2(4, 2) if sin(u * 44.0 + k) > 0.0 else Vector2(2, 4)), Color([0.55, 0.36, 0.62][k % 3], [0.42, 0.4, 0.3][k % 3], 0.16, 0.85 * sin(u * PI)))
