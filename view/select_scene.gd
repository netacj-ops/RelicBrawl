class_name SelectScene
extends Node2D
## The fighter select's place (view/fighter_select.gd; the owner: "at night in the dark woods with a camp around ... sitting in a
## circle on logs in front of a fire pit"): the woods in layers, far to near, logs in a half circle open to us, the pit before them
## (hearth, view/camp_fire.gd). A log rolls in when its first player comes. The hotter the fire, the farther its light reaches: trees
## and tents come out of the dark (LAYERS). Everything eases from where it is, so any change may come at any time.
## The pictures are art/ui/select/<name>.png, each drawn to the size set here: a better one takes its place by file name.
## camp_<who>.png (CAMP) are the strangers in the background, drawings side by side: each shows once it is there.
## With reduced motion nothing drifts or flickers; on a PC that draws slowly (DrawSize.low) the near mist, leaves and fireflies go.

const DIR := "res://art/ui/select/"
const PARTS := ["wood_sky", "wood_far", "wood_mid", "wood_ground", "wood_tops", "fire_pit", "log_long", "mist_1", "mist_2", "mist_3", "coin", "hand"]
const LATER := ["wood_near", "camp_dice", "camp_pot", "camp_sleeper", "camp_standard", "camp_mail", "camp_wood", "camp_horse"]  # not drawn yet
const CELLS := {"coin": 7, "hand": 3}  # drawings side by side in a strip
const FIRE := MenuFx.EMBER
const MOST := 8  # FighterSelect.MOST
## THE LAYOUT: every place of the camp, all here, for the picture behind it: change these with it and nothing else.
const GROUND := 446.0  # where the outermost sit; the inner ones a little farther back (ground)
const ARC := 16.0  # so much farther back sit those by the fire
const HEARTH := Vector2(480, 512)  # the pit's foot, nearer to us than anybody
const HEARTH_W := 72.0  # half the fire's own room
const SEAT_W: Array[float] = [250.0, 250.0, 192.0, 192.0, 128.0, 128.0, 96.0, 96.0]  # a seat's share of the ground, by how many there are
const LOG := Vector2(256, 48)  # room for two
const PIT := Vector2(160, 92)  # the pit's size
const COALS := 30.0  # the flames' foot over the pit's
const FAR_FIRES := [[401, 338, 0.35], [555, 346, 0.4], [220, 414, 0.8], [772, 428, 0.8]]  # the camp's others: x, y, size

## The woods, 1000 x 562 px each. [picture, how far it follows the hand, how much of the fire's light reaches it]
const LAYERS := [["wood_sky", 2.0, 0.0], ["wood_far", 4.0, 0.45], ["wood_mid", 9.0, 0.8], ["wood_ground", 9.0, 1.0]]
const WOODS := Rect2(-20, -11, 1000, 562)
const NIGHT := Color(0.52, 0.64, 0.68)
const LIT := Color(1.24, 1.08, 0.9)
const MOON := Color(0.44, 0.72, 0.74)  # what the mist takes
const CAMP := {"camp_standard": [70, 392, 26], "camp_dice": [196, 404, 34], "camp_pot": [330, 396, 22], "camp_horse": [640, 392, 40], "camp_sleeper": [748, 408, 60], "camp_mail": [838, 398, 24], "camp_wood": [918, 392, 30]}  # their foot, and ticks a drawing
const CAMP_CELLS := 4
## [picture, its height, its row, px a tick, how far it follows the hand, its alpha]: far to near
const MIST := [["mist_1", 128, 216, 0.10, 6.0, 0.30], ["mist_2", 144, 290, -0.16, 11.0, 0.22]]
const NEAR_MIST := ["mist_3", 120, 398, 0.27, 20.0, 0.12]
const MIST_W := 1280.0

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

var tex: Dictionary  # FighterSelect._tex
var feet_x := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var here := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])  # 0 nobody's, 1 he has his place
var size := 1.0  # the logs', with the fighters'
var look := 0.0  # -1 to 1: where the hands are, the far things lean the other way
var hearth: CampFire = null  # the caller puts it over the fighters
var near := Node2D.new()  # additive too, over the fighters: the caller puts it in its place
var fog := Node2D.new()  # the near mist, leaves
var air: Array[MenuFx.Drift] = []  # ash far behind, embers before the woods, soft sparks near the eye: the caller puts the last in its place
var _lean := 0.0
var _t := 0
var _calm := Transition.reduced
var _back := Node2D.new()
var _fires := Node2D.new()
var _glow := Node2D.new()
var _logs := Node2D.new()


func _init(pictures: Dictionary) -> void:
	tex = pictures
	hearth = CampFire.new(tex.fire_pit)
	hearth.position = HEARTH
	var sharp := ShaderMaterial.new()
	sharp.shader = CloseView.SHARP
	for n: Node2D in [_back, _logs, fog]:
		n.material = sharp
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for n: Node2D in [_glow, near]:
		n.material = MenuFx.additive()
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var burning := ShaderMaterial.new()
	burning.shader = Transition.shader(FIRE_CODE)
	_fires.material = burning
	_fires.draw.connect(_draw_fires)
	_back.draw.connect(_draw_back)
	_logs.draw.connect(_draw_logs)
	_glow.draw.connect(_draw_glow)
	near.draw.connect(_draw_near)
	fog.draw.connect(_draw_fog)
	for depth: MenuFx.Drift.Depth in [MenuFx.Drift.Depth.ASH, MenuFx.Drift.Depth.EMBERS, MenuFx.Drift.Depth.SPARKS]:
		air.append(MenuFx.Drift.new(depth))
	air[1].room = Rect2(0, 200, 960, 330)
	air[2].room = Rect2(0, 236, 960, 300)  # never over the faces
	for n: Node2D in [_back, _fires, air[0], _glow, _logs, air[1]]:
		add_child(n)


## Drawing k of a strip, `high` px tall, the middle of its foot at `foot`.
func cell(on: CanvasItem, name: String, k: int, foot: Vector2, high: float, ink := Color.WHITE) -> void:
	var t: Texture2D = tex[name]
	var w: float = t.get_width() / float(CELLS[name])
	var wide: float = high * w / t.get_height()
	on.draw_texture_rect_region(t, Rect2(foot - Vector2(wide / 2.0, high), Vector2(wide, high)), Rect2(k * w, 0, w, t.get_height()), ink)


## The ground's height at x: a half circle, those by the fire farther back.
static func ground(x: float) -> float:
	return GROUND - roundf(ARC * clampf(1.0 - absf(x - HEARTH.x) / 360.0, 0.0, 1.0))


func tick() -> void:
	_t += 1
	_lean += ((0.0 if _calm else look) - _lean) * 0.05
	hearth.tick()
	for a in air:
		a.look = look
		a.strength = 0.5 + 0.5 * minf(hearth.fire(), 1.2)
	for n: Node2D in [_back, _fires, _glow, _logs, near, fog]:
		n.queue_redraw()


func _follow(far: float) -> float:
	return snappedf(-_lean * far, 0.5)


## The colour of the light on what `much` of the fire's reaches.
func _in_light(much: float, seen := 1.0) -> Color:
	return Color(NIGHT.lerp(LIT, clampf(hearth.fire() * much, 0.0, 1.2)), seen)


func _bank(on: CanvasItem, m: Array) -> void:
	var x: float = fposmod((0.0 if _calm else _t * float(m[3])) + _follow(m[4]), MIST_W)
	for at: float in [x - MIST_W, x]:
		on.draw_texture_rect(tex[m[0]], Rect2(snappedf(at, 0.5), m[2], MIST_W, m[1]), false, Color(MOON, m[5]))


func _draw_back() -> void:
	for layer: Array in LAYERS:
		_back.draw_texture_rect(tex[layer[0]], Rect2(WOODS.position + Vector2(_follow(layer[1]), 0), WOODS.size), false, _in_light(layer[2]))
		if layer[0] == "wood_far":
			_bank(_back, MIST[0])
			_draw_tops()
		elif layer[0] == "wood_mid":
			_bank(_back, MIST[1])
	for who: String in CAMP:
		if tex.has(who):
			var c: Array = CAMP[who]
			var cel := Vector2(tex[who].get_width() / CAMP_CELLS, tex[who].get_height())
			var k: int = 0 if _calm else (_t / int(c[2]) + int(c[0])) % CAMP_CELLS
			_back.draw_texture_rect_region(tex[who], Rect2(Vector2(c[0] + _follow(9.0) - cel.x, c[1] - cel.y * 2.0), cel * 2.0), Rect2(Vector2(k * cel.x, 0), cel), _in_light(0.7))


## The leaves overhead sway, each tree in its own time.
func _draw_tops() -> void:
	var t: Texture2D = tex.wood_tops
	for i in 10:
		var sway: float = 0.0 if _calm else roundf(1.6 * sin(_t * 0.012 + i * 0.7))
		_back.draw_texture_rect_region(t, Rect2(WOODS.position + Vector2(i * 100 + _follow(6.0), sway), Vector2(100, WOODS.size.y)), Rect2(i * t.get_width() / 10.0, 0, t.get_width() / 10.0, t.get_height()), _in_light(0.35))


## The camp's other fires, small and far.
func _draw_fires() -> void:
	(_fires.material as ShaderMaterial).set_shader_parameter("t", 0.4 if _calm else fmod(_t / 4 / 15.0, 200.0))
	for i in FAR_FIRES.size():
		var f: Array = FAR_FIRES[i]
		var room := Vector2(72, 128) * float(f[2])
		var r := Rect2(Vector2(f[0] + _follow(9.0), f[1]) - Vector2(room.x / 2.0, room.y), room)
		var ink := Color(FIRE, 0.36)
		_fires.draw_polygon([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [ink, ink, ink, ink],
				[Vector2(i, 0), Vector2(i + 0.999, 0), Vector2(i + 0.999, 1), Vector2(i, 1)])


## Two sit on a log: it lies in the middle between them and rolls in with the first. Their shadows fall away from the fire.
func _draw_logs() -> void:
	for p in MOST:
		if here[p] > 0.01:
			MenuFx.glow(_logs, Vector2(feet_x[p] + signf(feet_x[p] - HEARTH.x) * 50.0 * size, ground(feet_x[p]) - 4.0), Vector2(220, 34) * size, Color.BLACK, 0.5 * here[p] * minf(hearth.fire() + 0.2, 1.0))
	for first in [4, 5, 0, 1]:
		var a: float = here[first]
		if a <= 0.01:
			continue
		var b: float = here[first + 2]
		var side: float = -1.0 if first % 2 == 0 else 1.0
		var x: float = (feet_x[first] * a + feet_x[first + 2] * b) / (a + b) + side * roundf(260.0 * pow(1.0 - a, 2.0))
		var wide := LOG * size
		_logs.draw_set_transform(Vector2(roundf(x), ground(x) + roundf(2.0 * size)), 0.0, Vector2(-side, 1))  # its near end to the fire
		_logs.draw_texture_rect(tex.log_long, Rect2(-wide.x / 2.0, -wide.y, wide.x, wide.y), false, _in_light(0.9, a))
		_logs.draw_set_transform(Vector2.ZERO)


func _draw_glow() -> void:
	var f := hearth.fire()
	MenuFx.glow(_glow, HEARTH - Vector2(0, 110), Vector2(700 + 500 * f, 380 + 200 * f), FIRE, 0.24 * f)  # on the mist and the trunks
	MenuFx.glow(_glow, HEARTH - Vector2(0, 50), Vector2(1100, 210), FIRE, 0.4 * f)  # on the ground
	for i in FAR_FIRES.size():
		var o: Array = FAR_FIRES[i]
		MenuFx.glow(_glow, Vector2(o[0] + _follow(9.0), o[1] - 10.0), Vector2(200, 130) * float(o[2]), FIRE, 0.4 + (0.0 if _calm else 0.06 * sin(_t * 0.11 + i * 2.0)))


## Over the fighters: the fire's light on their fronts, and a few fireflies far to the sides.
func _draw_near() -> void:
	var f := hearth.fire()
	MenuFx.glow(near, HEARTH - Vector2(0, 80), Vector2(900, 260), FIRE, 0.13 * f + 0.2 * maxf(hearth.surge(), 0.0))
	if _calm or DrawSize.low:
		return
	for k in 6:
		var at := Vector2(fposmod(k * 397.0, 960.0) + 34.0 * sin(_t * 0.006 + k * 2.0), 290.0 + (k * 53) % 90 + 14.0 * sin(_t * 0.011 + k))
		var a: float = pow(maxf(sin(_t * 0.018 + k * 1.9), 0.0), 3.0)
		MenuFx.glow(near, at, Vector2(16, 16), Color(0.66, 0.95, 0.45), 0.35 * a)
		MenuFx.speck(near, at, Color(0.85, 1.0, 0.6, 0.8 * a))


func _draw_fog() -> void:
	if tex.has("wood_near"):
		fog.draw_texture_rect(tex.wood_near, Rect2(WOODS.position + Vector2(_follow(18.0), 0), WOODS.size), false, _in_light(0.25))
	if DrawSize.low:
		return
	_bank(fog, NEAR_MIST)
	if _calm:
		return
	for k in 6:  # a leaf comes down now and then
		var u: float = fposmod(_t / (700.0 + k * 90.0) + k * 0.37, 1.0)
		var at := Vector2(fposmod(k * 211.0 + 90.0 * u, 960.0) + 26.0 * sin(u * 22.0 + k), 236.0 + 260.0 * u)
		if absf(at.x - HEARTH.x) > 110.0:
			fog.draw_rect(Rect2((at / 2.0).round() * 2.0, Vector2(4, 2) if sin(u * 44.0 + k) > 0.0 else Vector2(2, 4)), Color([0.55, 0.36, 0.62][k % 3], [0.42, 0.4, 0.3][k % 3], 0.16, 0.85 * sin(u * PI)))
