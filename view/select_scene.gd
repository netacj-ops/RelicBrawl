class_name SelectScene
extends Node2D
## The fighter select's place (view/fighter_select.gd; the owner: "at night in the dark woods with a camp around ... sitting in a
## circle on logs in front of a fire pit"; "Ambient nighttime vibes"): one painted camp in layers, far to near, the logs, the pit
## before them (hearth, view/camp_fire.gd), what lies nearest to us over it all. The hotter the fire, the farther its light reaches.
## The painted camp stands completely still (the owner: "the trees shift and the back picture shifting looked bad"): no layer of it
## ever moves. What moves is alive of itself: fires, mist, moonlight between the leaves, fireflies, a leaf, the front grass's tips. Everything eases from where it is, so any change may come at any time.
## The pictures are art/ui/select/camp_*.png and camp.json says where each goes (tools/art/ui/select_pack.py camp()): a better
## camp takes its place by file name. With reduced motion nothing drifts or flickers; on a PC that draws slowly (DrawSize.low)
## the near mist, leaves and fireflies go.

const DIR := "res://art/ui/select/"
const PARTS := ["camp_far", "camp_ground", "camp_middle", "camp_big_trunks", "camp_log_left", "camp_log_right", "camp_pit", "camp_wood", "camp_gear", "camp_front", "grass_1", "grass_2", "grass_3", "grass_4", "grass_5", "grass_6", "mist_1", "mist_2", "mist_3", "coin", "hand"]
const CELLS := {"coin": 7, "hand": 3}  # drawings side by side in a strip
const FIRE := MenuFx.EMBER
const MOST := 8  # FighterSelect.MOST
## THE LAYOUT: every place of the camp, all here, for the picture behind it: change these with it and nothing else.
const GROUND := 442.0  # where the outermost sit; the inner ones a little farther back (ground)
const ARC := 8.0  # so much farther back sit those by the fire
const HEARTH := Vector2(481, 453)  # the flames' foot in the pit
const MIDDLE := 480.0
const BARE := [[376, 598, 110], [480, 236, 112]]  # [x of the blank, x of the earth to lay there, how wide]
## The owner: "when you join another fire should push everyone else to the side and make a new one": from the fifth on two fires, four
## round each, here for five and six, then for seven and eight. All of it is smaller then (size).
const TWO := [[296.0, 756.0], [242.0, 697.0]]
const INNER: Array[float] = [178.0, 178.0, 165.0, 165.0, 122.0, 122.0, 98.0, 98.0]  # from their fire to the first on each side, by how many there are
const SEAT_W: Array[float] = [214.0, 214.0, 152.0, 152.0, 108.0, 108.0, 82.0, 82.0]  # a seat's share of the ground
const PIT_HALF := 97.0  # half the pit's width: no name comes nearer
const FACES_AT := Vector2(47, 38)  # the first face's place; five on each banner, the open sky between them
const FACE_STEP := Vector2(66.5, 73)
const SKY := 202.5  # how wide it is
const FAR_FIRE := Vector2(562, 295)
const TENT := Vector2(402, 266)  # the light in it
## Fireflies (the owner: "fireflies ... coming in and out in light glows that fade around"): so many among the trees, then nearer ones.
const FLIES := 14
const NEAR_FLIES := 8
const FLY := Color(0.80, 0.96, 0.42)
## The clumps nearest to us, each swaying on its foot in its own time: [picture, its left edge, its foot]
const GRASS := [[3, -14, 556], [2, 88, 560], [6, 178, 552], [4, 262, 562], [5, 640, 560], [1, 712, 566], [2, 812, 562], [3, 880, 556], [6, 560, 554]]

const NIGHT := Color(0.86, 0.93, 0.97)
const LIT := Color(1.46, 1.22, 0.96)
const NEAREST := Color(0.62, 0.74, 0.86)  # what lies before the fire, its dark side to us
const MOON := Color(0.44, 0.72, 0.74)  # what the mist takes
const BEAMS := [[440, 60, -110], [500, 70, -20], [560, 60, 80]]  # moonlight between the leaves: x at the top, how wide, how far it leans
## [picture, its height, its row, px a tick, its alpha]: far to near
const MIST := [["mist_1", 128, 200, 0.06, 0.13], ["mist_2", 144, 268, -0.09, 0.11]]
const NEAR_MIST := ["mist_3", 120, 398, 0.14, 0.07]
const MIST_W := 1280.0
## The night over the camp, and the fire's pool in it, from one of five lights into the next without an edge: warm by the fire, blue-black at the
## picture's edges; the moon keeps the sky in the middle open. It only takes light away: how bright the pool is, _in_light says.
const POOL := """shader_type canvas_item;
render_mode blend_mul;
uniform vec2 fire = vec2(481.0, 445.0);
uniform vec2 other = vec2(481.0, 445.0);  // the second one, with more than four
uniform float lift = 0.0;  // how much farther it reaches, steps
varying vec2 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec2 q = floor(at * 0.5);
	vec2 d = (q * 2.0 - fire) / (vec2(560.0, q.y * 2.0 < fire.y ? 330.0 : 210.0));
	vec2 e = (q * 2.0 - other) / (vec2(560.0, q.y * 2.0 < other.y ? 330.0 : 210.0));
	d = dot(e, e) < dot(d, d) ? e : d;
	float grain = mod(q.x + 2.0 * mod(q.x + q.y, 2.0), 4.0) * 0.25 - 0.375;
	float far = clamp(length(d) * 4.0 - 0.5 - lift + grain * 0.05, 0.0, 4.0);
	int level = int(min(far, 3.0));
	vec3 steps[5] = {vec3(1.0, 0.90, 0.72), vec3(0.94, 0.81, 0.66), vec3(0.66, 0.67, 0.70), vec3(0.42, 0.52, 0.65), vec3(0.29, 0.39, 0.54)};
	float sky = (1.0 - smoothstep(60.0, 150.0, abs(at.x - 490.0))) * (1.0 - smoothstep(180.0, 330.0, at.y));
	COLOR = vec4(max(mix(steps[level], steps[level + 1], far - float(level)), vec3(0.74, 0.86, 0.96) * sky), 1.0);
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
	vec3 ramp[6] = {vec3(0.45, 0.17, 0.07), vec3(0.70, 0.29, 0.09), vec3(0.87, 0.42, 0.13), vec3(0.98, 0.557, 0.157), vec3(1.0, 0.784, 0.361), vec3(1.0, 0.933, 0.729)};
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
var many := 4  # how the logs lie: for four, six or eight, the last two round two fires
var _laid := 4
var _log_in := 1.0
var size := 1.0  # the logs', with the fighters'
var hearth: CampFire = null  # the caller puts it over the fighters
var other: CampFire = null  # the second fire: it hangs on the first, so the caller puts both in their place
var near := Node2D.new()  # additive too, over the fighters: the caller puts it in its place
var fog := Node2D.new()  # what lies nearest: kettle, bags, ferns, the near mist, leaves
var air: Array[MenuFx.Drift] = []  # ash far behind, embers before the woods, soft sparks near the eye: the caller puts the last in its place
var _blow := 0.0  # the wind now, 0 to 1; what it moves is alive too: grass, flames, mist, leaves, never the painted camp
var _blown := 0.0  # how far it has carried what hangs in it, in ticks of still air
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
	hearth = CampFire.new(tex.camp_pit, tex.get("camp_wood"))
	hearth.position = HEARTH
	hearth.ground.position = HEARTH
	other = CampFire.new(tex.camp_pit, tex.get("camp_wood"))
	hearth.add_child(other)
	hearth.ground.add_child(other.ground)
	for n: Node2D in [other, other.ground]:
		n.modulate.a = 0.0
		n.visible = false
	var sharp := ShaderMaterial.new()
	sharp.shader = CloseView.SHARP
	for n: Node2D in [_back, _mid, _logs, fog, grass]:
		n.material = sharp
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for n: Node2D in [_glow, near]:
		n.material = MenuFx.additive()
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var burning := ShaderMaterial.new()
	burning.shader = Transition.shader(FIRE_CODE)
	burning.set_shader_parameter("dots", Vector2(18, 30))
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


## The fire seat p of n sits at: its middle.
static func fire_x(p: int, n: int) -> float:
	return MIDDLE if n <= 4 else TWO[int(n > 6)][p / 4]


## Its flames' foot.
static func fire_at(p: int, n: int) -> Vector2:
	return Vector2(fire_x(p, n) + HEARTH.x - MIDDLE, HEARTH.y)


func fire_of(p: int) -> CampFire:
	return hearth if p < 4 else other


## The first fire goes aside and the second comes up beside it, or goes out.
func _set_fires() -> void:
	var u: float = 1.0 if _t <= 1 or _calm else 0.2
	var two: bool = many > 4
	hearth.position = hearth.position.lerp(fire_at(0, many), u)
	hearth.scale = hearth.scale.lerp(Vector2(size, size), u)
	hearth.ground.position = hearth.position
	hearth.ground.scale = hearth.scale
	if two:
		other.position.x = (fire_at(4, many).x - hearth.position.x) / hearth.scale.x
	other.modulate.a = move_toward(other.modulate.a, float(two), 1.0 if u == 1.0 else 0.08)
	other.visible = other.modulate.a > 0.0
	other.ground.position = other.position
	other.ground.modulate.a = other.modulate.a
	other.ground.visible = other.visible
	other.want = hearth.want
	other.tick()
	var dark := _pool.material as ShaderMaterial
	dark.set_shader_parameter("fire", hearth.position + Vector2(0, 445.0 - HEARTH.y))
	dark.set_shader_parameter("other", hearth.position.lerp(_other_at(), other.modulate.a) + Vector2(0, 445.0 - HEARTH.y))


func _other_at() -> Vector2:
	return hearth.position + other.position * hearth.scale


## Where light comes from, and how much of it: [the flames' foot, its share].
func _lights() -> Array:
	return [[HEARTH, 1.0]] if not other.visible else [[hearth.position, 1.0 - 0.25 * other.modulate.a], [_other_at(), 0.75 * other.modulate.a]]


## The ground's height at x: a half circle, those by the fire farther back.
static func ground(x: float) -> float:
	return GROUND - roundf(ARC * clampf(1.0 - (absf(x - MIDDLE) - 165.0) / 150.0, 0.0, 1.0))


## The wind through the camp at tick t, 0 to 1: gusts of some seconds, no two gaps alike; view/camp_sound.gd plays the same ones.
static func wind(t: int) -> float:
	return smoothstep(-0.1, 0.95, 0.6 * sin(t * 0.0137) + 0.5 * sin(t * 0.0219 + 1.3))


func tick() -> void:
	_t += 1
	_blow = 0.0 if _calm else wind(_t)
	_blown += 1.0 + 4.0 * _blow
	if _blow > 0.0:
		for f: CampFire in [hearth, other]:
			f.gust(_blow * (17.0 + 8.0 * sin(_t * 0.21)))  # they flap in it
	hearth.tick()
	if many > 4 or other.visible or hearth.scale.x != size:
		_set_fires()
	for a in air:
		a.strength = 0.5 + 0.5 * minf(hearth.fire(), 1.2)
	(_pool.material as ShaderMaterial).set_shader_parameter("lift", clampf(0.85 * hearth.fire() - 0.05, 0.0, 1.0))
	for n: Node2D in [_back, _mid, _fires, _glow, _logs, near, fog, grass]:
		n.queue_redraw()


## The colour of the light on what `much` of the fire's reaches.
func _in_light(much: float, seen := 1.0) -> Color:
	return Color(NIGHT.lerp(LIT, clampf(hearth.fire() * much, 0.0, 1.2)), seen)


func _bank(on: CanvasItem, m: Array) -> void:
	var x: float = fposmod((0.0 if _calm else _blown * float(m[3])), MIST_W)
	for at: float in [x - MIST_W, x]:
		on.draw_texture_rect(tex[m[0]], Rect2(snappedf(at, 0.5), m[2], MIST_W, m[1]), false, Color(MOON, m[4]))


func _lay(on: Node2D, name: String, much: float, ink := Color.WHITE) -> void:
	if tex.has(name):
		on.draw_texture(tex[name], place(name), _in_light(much) * ink)


func _draw_back() -> void:
	_lay(_back, "camp_far", 0.25)
	_cloud = 0.0
	for k in 3:  # thin clouds pass before the moon, and are gone before the crowns
		var u: float = fposmod((0.0 if _calm else _t * 0.00055) + k / 3.0, 1.0)
		_cloud = maxf(_cloud, exp(-pow((lerpf(400.0, 580.0, u) - 490.0) / 45.0, 2.0)))
		MenuFx.glow(_back, Vector2(roundf(lerpf(400.0, 580.0, u)), 34.0 + 22.0 * k), Vector2(150, 26), Color("24344c"), 0.55 * sin(PI * u))
	_bank(_back, MIST[0])
	_lay(_back, "camp_ground", 0.9)
	if other.visible and tex.has("camp_ground"):  # the picture is blank where the one fire hides it: the earth beside it, in strips with uneven ends
		for bare: Array in BARE:
			for k in 11:
				var from := Rect2(bare[1] + k * 37 % 11, 431 + k * 4, bare[2] - k * 37 % 11, 4)
				_back.draw_texture_rect_region(tex.camp_ground, Rect2(Vector2(bare[0] + k * 37 % 11, from.position.y), from.size), Rect2(from.position - place("camp_ground"), from.size), _in_light(0.9))
	_bank(_back, MIST[1])


func _draw_mid() -> void:
	_lay(_mid, "camp_middle", 0.6)
	_lay(_mid, "camp_big_trunks", 0.7)


## The camp's other fire, small and far.
func _draw_fires() -> void:
	(_fires.material as ShaderMaterial).set_shader_parameter("t", 0.4 if _calm else fmod(_t / 4 / 15.0, 200.0))
	var r := Rect2(FAR_FIRE + Vector2(-9.0, -30.0), Vector2(18, 30))
	var ink := Color(FIRE, 0.4)
	_fires.draw_polygon([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [ink, ink, ink, ink],
			[Vector2(0, 0), Vector2(0.999, 0), Vector2(0.999, 1), Vector2(0, 1)])


## The logs lie still: two for up to four, with their two or one in the same place; with more come smaller ones, two at each fire.
## The shadows fall away from the fire, the lower it burns the longer.
func _draw_logs() -> void:
	var long: float = 1.5 - 0.6 * minf(hearth.fire(), 1.2)
	for p in MOST:
		if here[p] > 0.01:
			var side: float = signf(feet_x[p] - fire_x(p, many))
			_draw_contact(p)
			MenuFx.glow(_logs, Vector2(feet_x[p] + side * 74.0 * long * size, ground(feet_x[p]) - 5.0), Vector2(270.0 * long, 34) * size, Color("04070e"), 0.72 * here[p])
	if many != _laid:
		_laid = many
		_log_in = 1.0 if _t <= 1 or _calm else 0.0
	_log_in = minf(_log_in + 0.08, 1.0)
	for at in 1 if many <= 4 else 2:
		for side: float in [-1.0, 1.0]:
			var x: float = fire_x(at * 4, many) + side * (INNER[many - 1] + SEAT_W[many - 1] * 0.5)
			var t: Texture2D = tex.camp_log_left if side < 0.0 else tex.camp_log_right
			var wide := Vector2(t.get_size()) * size
			MenuFx.glow(_logs, Vector2(x + side * 8.0, ground(x) - 9.0 * size), Vector2(wide.x * 1.15, 46.0 * size), Color("04070e"), 0.75 * _log_in)  # it lies heavy
			_logs.draw_texture_rect(t, Rect2(Vector2(roundf(x - wide.x / 2.0), roundf(ground(x) - wide.y - 3.0 * size)), wide), false, _in_light(0.7, _log_in))


## What presses on the ground is dark under it: his boots, one on each side of his middle.
func _draw_contact(p: int) -> void:
	var foot := Vector2(feet_x[p], ground(feet_x[p]))
	MenuFx.glow(_logs, foot + Vector2(0, -1), Vector2(190, 30) * size, Color("04070e"), 0.8 * here[p])
	for side: float in [-1.0, 1.0]:
		MenuFx.glow(_logs, foot + Vector2(side * 34.0 * size, 0), Vector2(74, 15) * size, Color("04070e"), 0.95 * here[p])


## The grass he has his feet in: a few tufts before his soles, always the same ones at a place.
func _draw_blades(p: int) -> void:
	for k in 9:
		var x: float = roundf(feet_x[p] + ([-58, -45, -33, -21, -4, 13, 29, 41, 56][k] + (k * 5 + p * 7) % 7 - 3) * size)
		var foot: float = ground(x) + 1.0 + (k * 7 + p * 5) % 5
		for q in 3 + (k + p) % 3:
			var high: float = [3, 6, 4, 5, 2][(q + k) % 5]
			var ink: Color = [Color("4a5427"), Color("66692f"), Color("323d22"), Color("7d7638")][(q * 3 + k) % 4] * _in_light(0.8, here[p])
			var lean: float = signf(q - 1.5)
			fog.draw_rect(Rect2(x + q * 2.0 - 3.0, foot - high * 0.5, 1, roundf(high * 0.5) + 1.0), ink)
			fog.draw_rect(Rect2(x + q * 2.0 - 3.0 + lean, foot - high, 1, roundf(high * 0.5)), ink)


func _draw_glow() -> void:
	var more := maxf(hearth.fire() - 0.2, 0.0)  # the picture has a low fire's light in it
	for l: Array in _lights():
		MenuFx.glow(_glow, l[0] - Vector2(0, 90), Vector2(700 + 500 * more, 380 + 200 * more), FIRE, 0.22 * more * l[1])  # on the mist and the trunks
		MenuFx.glow(_glow, l[0] - Vector2(0, 10), Vector2(1000, 180), FIRE, 0.22 * more * l[1])  # on the ground
	var flick: float = 0.0 if _calm else 0.05 * sin(_t * 0.11) + 0.04 * sin(_t * 0.27 + 1.0)
	MenuFx.glow(_glow, FAR_FIRE + Vector2(0, -4.0), Vector2(110, 60), FIRE, 0.42 + 1.4 * flick)
	MenuFx.glow(_glow, TENT, Vector2(100, 86), FIRE, 0.27 if _calm else 0.27 + 0.13 * sin(_t * 0.0105 + 2.0))  # slowly, in its own time
	for k in BEAMS.size():
		var b: Array = BEAMS[k]
		var ink := Color(0.32, 0.55, 0.62, 0.07 if _calm else (0.06 + 0.035 * sin(_t * (0.0061 + 0.0017 * k) + k * 2.1)) * (2.6 - 1.8 * _cloud))
		var top := Vector2(float(b[0]), 0)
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
	for k in 12:  # dust the wind carries, far off
		MenuFx.speck(_glow, _carried(k, 0.4, 236.0, 130.0), Color(0.6, 0.82, 0.84, 0.3 * _blow))
	for k in 5:  # and pale streaks of the air itself
		MenuFx.glow(_glow, _carried(k, 1.3, 240.0, 150.0), Vector2(150, 5), Color(0.55, 0.78, 0.8), 0.22 * _blow)
	for k in FLIES:
		_draw_fly(_glow, k, 24.0, 0.34)


## Over the fighters: the fire's light on their fronts.
func _draw_near() -> void:
	for l: Array in _lights():
		MenuFx.glow(near, l[0] - Vector2(0, 40), Vector2(900, 260), FIRE, (0.10 * hearth.fire() + 0.18 * maxf(hearth.surge(), 0.0)) * l[1])
	if not _calm and not DrawSize.low:
		for k in range(FLIES, FLIES + NEAR_FLIES):
			_draw_fly(near, k, 58.0, 0.42)


## Firefly k at tick t: where it is (x, y) and how bright (z, 0 to 1). It comes in out of the dark, wanders and glows three times,
## goes out, and the next time it is somewhere else: beside the fire, under the faces and over the names.
static func fly(k: int, t: int) -> Vector3:
	var life: int = 440 + (k * 67) % 280
	var age: int = t + k * 137
	var u: float = float(age % life) / life
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([k, age / life])
	var side: float = 1.0 if dice.randf() < 0.5 else -1.0
	var x: float = MIDDLE + side * dice.randf_range(150.0, 420.0)
	var y: float = dice.randf_range(250.0, 325.0) if k < FLIES else dice.randf_range(272.0, 392.0)
	var turn: float = dice.randf() * TAU
	x += 40.0 * sin(u * 5.0 + turn) + 9.0 * sin(u * 17.0 + turn)
	y += 14.0 * sin(u * 8.0 + turn * 2.0) - 10.0 * u
	return Vector3(x, y, sin(PI * u) * (0.12 + 0.88 * pow(sin(3.0 * PI * u), 2.0)))


## Where the wind has carried thing k of a depth (`fast`: how much of the wind it takes) in a band `high` px tall from `top` down.
func _carried(k: int, fast: float, top: float, high: float) -> Vector2:
	var x: float = fposmod(_blown * fast + k * 397.0, 1040.0) - 40.0
	return Vector2(x, top + fposmod(k * 83.0, high) + 13.0 * sin(x * 0.021 + k * 1.7))


## Its light in three parts: a wide soft one on what is about it, a small bright one, the fly itself.
func _draw_fly(on: Node2D, k: int, wide: float, much: float) -> void:
	var f := fly(k, _t)
	var at := Vector2(f.x + 0.3 * wide * _blow, f.y)
	MenuFx.glow(on, at, Vector2(wide, wide) * (0.7 + 0.3 * f.z), FLY, much * f.z)
	MenuFx.glow(on, at, Vector2(wide, wide) * 0.36, FLY, 0.8 * f.z)
	MenuFx.speck(on, at, Color(0.98, 1.0, 0.78, f.z))


func _draw_grass() -> void:
	for k in GRASS.size():
		var g: Array = GRASS[k]
		var t: Texture2D = tex["grass_%d" % g[0]]
		var lean: float = 0.0 if _calm else 1.4 * sin(_t * 0.019 + k * 1.7) + 0.8 * sin(_t * 0.047 + k * 2.9) + _blow * (15.0 + 5.0 * sin(_t * 0.16 + k * 1.3))  # px at its tips
		grass.draw_set_transform_matrix(Transform2D(Vector2.RIGHT, Vector2(-lean / t.get_height(), 1.0), Vector2(g[1], g[2])))
		grass.draw_texture(t, Vector2(0, -t.get_height()), _in_light(0.5) * NEAREST)
	grass.draw_set_transform_matrix(Transform2D.IDENTITY)
	if not _calm and not DrawSize.low:
		for k in 4:  # and close to the eye, large and out of focus
			MenuFx.glow(grass, _carried(k, 1.9, 370.0, 140.0), Vector2(46, 20), Color("8a5a26"), 0.7 * _blow)
	var pass_by: float = (_t % 760) / 210.0  # now and then an ember goes by close to the eye, soft and dark
	if pass_by < 1.0 and not _calm:
		var way: float = 1.0 if (_t / 760) % 2 == 0 else -1.0
		MenuFx.glow(grass, Vector2(MIDDLE + way * (420.0 - 560.0 * pass_by), 500.0 - 150.0 * pass_by + 16.0 * sin(pass_by * 7.0)).round(), Vector2(17, 17), Color("b4481c"), 0.5 * sin(PI * pass_by))


func _draw_fog() -> void:
	for p in MOST:
		if here[p] > 0.01:
			_draw_blades(p)
	for name: String in ["camp_gear", "camp_front"]:
		_lay(fog, name, 0.5, NEAREST)
	if DrawSize.low:
		return
	_bank(fog, NEAR_MIST)
	if _calm:
		return
	for k in 24:  # leaves the wind tears along, turning as they go, brighter where the fire lights them
		var at := _carried(k, 0.8 + 0.1 * (k % 5), 240.0, 220.0)
		var lit: float = 0.5 + 0.5 * exp(-absf(at.x - HEARTH.x) / 190.0)
		var ink := Color([0.95, 0.72, 1.0][k % 3] * lit, [0.62, 0.68, 0.46][k % 3] * lit, 0.2 * lit, _blow)
		fog.draw_rect(Rect2((at / 2.0).round() * 2.0, [Vector2(6, 2), Vector2(4, 4), Vector2(2, 6), Vector2(4, 4)][int(at.x * 0.05 + k) & 3]), ink)
	for k in 3:  # a leaf comes down now and then
		var u: float = fposmod(_t / (700.0 + k * 90.0) + k * 0.37, 2.2)
		if u > 1.0:
			continue
		var at := Vector2(fposmod(k * 211.0 + 90.0 * u, 960.0) + 26.0 * sin(u * 22.0 + k), 236.0 + 260.0 * u)
		if absf(at.x - HEARTH.x) > 110.0:
			fog.draw_rect(Rect2((at / 2.0).round() * 2.0, Vector2(4, 2) if sin(u * 44.0 + k) > 0.0 else Vector2(2, 4)), Color([0.55, 0.36, 0.62][k % 3], [0.42, 0.4, 0.3][k % 3], 0.16, 0.85 * sin(u * PI)))
