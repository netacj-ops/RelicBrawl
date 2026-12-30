class_name SelectScene
extends Node2D
## The fighter select's place (view/fighter_select.gd; the owner: "at night in the dark woods with a camp around ... sitting in a
## circle on logs in front of a fire pit"; "maybe they should go into a larger ring ... better placement so it's not quite so
## cluttered"): one painted camp, seen a little from above, with a ring of logs round one fire in its middle; the men sit in that ring,
## those farther back higher on the picture and smaller. The hotter the fire (hearth, view/camp_fire.gd), the farther its light reaches.
## The painted camp stands completely still (the owner: "the trees shift and the back picture shifting looked bad"): nothing of it
## ever moves. What moves is alive of itself: fires, mist, moonlight between the leaves, fireflies, a leaf, the front grass's tips. Everything eases from where it is, so any change may come at any time.
## The painting is calm and evenly lit; CAMP_LIGHT makes it night and lays the fire's light on it, whatever the Lighting setting.
## With reduced motion nothing drifts or flickers; on a PC that draws slowly (DrawSize.low) the near mist, leaves and fireflies go.

const DIR := "res://art/ui/select/"
const PARTS := ["camp", "log_0", "log_1", "log_2", "log_3", "seat", "seat_c", "seat_m", "grass_1", "grass_2", "grass_3", "grass_4", "grass_5", "grass_6", "mist_1", "mist_2", "mist_3", "coin", "hand"]
const CELLS := {"coin": 7, "hand": 3}  # drawings side by side in a strip
const FIRE := MenuFx.EMBER
const MOST := 8  # FighterSelect.MOST
## THE LAYOUT: every place of the camp, all here, for the picture behind it: change these with it and nothing else.
const HEARTH := Vector2(483, 429)  # the flames' foot in the pit
const MIDDLE := 480.0
const PIT_LEFT := 418.0  # where the stones begin; no name comes nearer
## The ring's left side, for up to four, five, six, seven and eight; the right side is its mirror. The first two sit nearest to us across the
## fire, the next two farthest back, the others between: [where his place is, x, y; which of SIZE he has; the middle of the words under it, x]
const SEATS := [
	[[184, 442, 0, 170], [342, 405, 1, 350]],
	[[180, 442, 0, 170], [318, 405, 1, 312]],
	[[140, 452, 1, 140], [352, 390, 2, 354], [246, 421, 1, 246]],
	[[126, 452, 1, 126], [330, 388, 2, 318], [226, 420, 1, 226]],
	[[116, 453, 2, 116], [374, 389, 2, 374], [202, 431, 2, 202], [288, 406, 2, 288]]]
## With an odd number the last to come sits in the middle behind the fire and faces us, his words beside his feet: the same four, for one, three, five and seven.
const BEHIND := [[480, 388, 1, 625], [480, 365, 2, 612], [480, 365, 2, 566], [480, 365, 2, 556]]
const SEAT_W: Array[float] = [150.0, 100.0, 100.0, 86.0, 86.0]  # a seat's share of the ground
const SIZE: Array[float] = [1.0, 0.8509, 0.7368]  # the men's, tools/art/ui/select_ring.py SIZES
const SEAT_FOOT := Vector2(90.4, 68.4)  # his place in seat.png, at the largest size
const LOG_HIGH := 60.0  # of seat_c.png from its top to where the man behind the fire has his feet, at the largest size
const FACES_AT := Vector2(47, 38)  # the first face's place; five on each banner, the open sky between them
const FACE_STEP := Vector2(66.5, 73)
const SKY := 202.5  # how wide it is
const FAR_FIRE := Vector2(560, 274)
const TENT := Vector2(402, 246)  # the light in it
## Fireflies (the owner: "fireflies ... coming in and out in light glows that fade around"): so many among the trees, then nearer ones.
const FLIES := 14
const NEAR_FLIES := 8
const FLY := Color(0.80, 0.96, 0.42)
## The clumps nearest to us, each swaying on its foot in its own time: [picture, its left edge, its foot]
const GRASS := [[3, -14, 556], [2, 88, 560], [6, 178, 552], [4, 262, 562], [5, 640, 560], [1, 712, 566], [2, 812, 562], [3, 880, 556], [6, 560, 554]]

const NIGHT := Color(0.86, 0.93, 0.97)
const LIT := Color(1.46, 1.16, 0.84)
const NEAREST := Color(0.62, 0.74, 0.86)  # what lies before the fire, its dark side to us
const MOON := Color(0.44, 0.72, 0.74)  # what the mist takes
const BEAMS := [[440, 60, -110], [500, 70, -20], [560, 60, 80]]  # moonlight between the leaves: x at the top, how wide, how far it leans
## [picture, its height, its row, px a tick, its alpha]: far to near
const MIST := [["mist_1", 128, 200, 0.06, 0.13], ["mist_2", 144, 268, -0.09, 0.11]]
const NEAR_MIST := ["mist_3", 120, 398, 0.14, 0.07]
const MIST_W := 1280.0
## The night on the painting and the fire's light in it, both smooth: blue-green dark away from the fire, warm and strong by it, lying flat
## on the ground; the wood behind keeps the moon's grey. The stones before the flames are drawn with it too, so they do not stand out.
const CAMP_LIGHT := """shader_type canvas_item;
uniform vec2 fire = vec2(483.0, 429.0);
uniform float heat = 0.5;
varying vec2 at;
varying float seen;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; seen = COLOR.a; }
void fragment() {
	vec2 size = vec2(textureSize(TEXTURE, 0));
	vec2 uv = UV * size;
	vec2 seam = floor(uv + 0.5);
	vec4 px = texture(TEXTURE, (seam + clamp((uv - seam) / max(fwidth(uv), vec2(1e-5)), -0.5, 0.5)) / size);
	vec3 c = px.rgb;
	float near = clamp(1.0 - length((at - fire) / (vec2(450.0, 240.0) * (0.86 + 0.24 * heat))), 0.0, 1.0);
	vec3 ground = mix(vec3(0.50, 0.65, 0.75), vec3(1.62, 1.15, 0.74), near * min(0.45 + 0.75 * heat, 1.25));
	vec3 wood = vec3(0.70, 0.82, 0.90) + vec3(0.14, 0.07, 0.01) * heat * clamp(1.0 - abs(at.x - fire.x) / 420.0, 0.0, 1.0);
	COLOR = vec4(c * mix(wood, ground, clamp((at.y - 264.0) / 68.0, 0.0, 1.0)), px.a * seen);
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
var feet := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var here := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])  # 0 nobody's, 1 he has his place
var sizes := PackedFloat32Array([1, 1, 1, 1, 1, 1, 1, 1])  # the men's
var hearth: CampFire = null  # the caller puts it over the fighters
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
var shades: Array[Sprite2D] = []  # the shadows the fire throws
var _fires := Node2D.new()
var _glow := Node2D.new()
var _ground := Node2D.new()  # what is dark under the men
var _logs := Node2D.new()  # those they sit on, each there only with its man
var _lying := PackedFloat32Array([0, 0, 0, 0, 0])  # how much each is there: the four painted ones, the one behind the fire


## Where a picture's corner goes.
static func place(name: String) -> Vector2:
	if _places.is_empty():
		_places = JSON.parse_string(FileAccess.get_file_as_string(DIR + "camp.json"))
	return Vector2(_places[name][0], _places[name][1])


## The gold thread under the face in slot n: points of [x, y].
static func thread(n: int) -> Array:
	place("hold_left")
	return _places.get("thread", [])[n] if _places.has("thread") else []


func _init(pictures: Dictionary) -> void:
	tex = pictures
	var lit := ShaderMaterial.new()
	lit.shader = Transition.shader(CAMP_LIGHT)
	for n: Node2D in [_back, _logs]:
		n.material = lit
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	hearth = CampFire.new()
	hearth.position = HEARTH
	hearth.ground.position = HEARTH
	var sharp := ShaderMaterial.new()
	sharp.shader = CloseView.SHARP
	for n: Node2D in [_mid, _ground, fog, grass]:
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
	_back.draw.connect(_draw_back)
	_mid.draw.connect(_draw_mid)
	_ground.draw.connect(_draw_ground)
	_logs.draw.connect(_draw_logs)
	_ground.add_child(_logs)
	_glow.draw.connect(_draw_glow)
	near.draw.connect(_draw_near)
	fog.draw.connect(_draw_fog)
	grass.draw.connect(_draw_grass)
	fog.add_child(grass)
	for depth: MenuFx.Drift.Depth in [MenuFx.Drift.Depth.ASH, MenuFx.Drift.Depth.EMBERS, MenuFx.Drift.Depth.SPARKS]:
		air.append(MenuFx.Drift.new(depth))
	air[1].room = Rect2(0, 200, 960, 330)
	air[2].room = Rect2(0, 236, 960, 300)  # never over the faces
	for n: CanvasItem in [_back, _fires, _mid, air[0], _glow, hearth.ground, _ground, air[1]]:
		add_child(n)
	for p in MOST:
		var s := Sprite2D.new()
		s.centered = false
		s.region_enabled = true
		s.visible = false
		s.show_behind_parent = true  # under the logs
		_ground.add_child(s)
		shades.append(s)



## Drawing k of a strip, `high` px tall, the middle of its foot at `foot`.
func cell(on: CanvasItem, name: String, k: int, foot: Vector2, high: float, ink := Color.WHITE) -> void:
	var t: Texture2D = tex[name]
	var w: float = t.get_width() / float(CELLS[name])
	var wide: float = high * w / t.get_height()
	on.draw_texture_rect_region(t, Rect2(foot - Vector2(wide / 2.0, high), Vector2(wide, high)), Rect2(k * w, 0, w, t.get_height()), ink)


## How many sit there, as a place in SEATS and SEAT_W.
static func ring(n: int) -> int:
	return clampi(n - 4, 0, 4)


## Whether seat p of n is the one behind the fire.
static func behind(p: int, n: int) -> bool:
	return n % 2 == 1 and p == n - 1


## Seat p of n, as in SEATS.
static func _at(p: int, n: int) -> Array:
	return BEHIND[n / 2] if behind(p, n) else SEATS[ring(n)][p / 2]


## Seat p's place among n.
static func seat(p: int, n: int) -> Vector2:
	var s := _at(p, n)
	return Vector2(s[0] if p % 2 == 0 else 960 - s[0], s[1])


## How large he is there, as a place in SIZE.
static func cut(p: int, n: int) -> int:
	return _at(p, n)[2]


## How far beside it the middle of his words is.
static func aside(p: int, n: int) -> float:
	var s := _at(p, n)
	return float(s[3] - s[0]) * (1.0 if p % 2 == 0 else -1.0)


## The wind through the camp at tick t, 0 to 1: gusts of some seconds, no two gaps alike; view/camp_sound.gd plays the same ones.
static func wind(t: int) -> float:
	return smoothstep(-0.1, 0.95, 0.6 * sin(t * 0.0137) + 0.5 * sin(t * 0.0219 + 1.3))


func tick() -> void:
	_t += 1
	_blow = 0.0 if _calm else wind(_t)
	_blown += 1.0 + 4.0 * _blow
	if _blow > 0.0:
		hearth.gust(_blow * (17.0 + 8.0 * sin(_t * 0.21)))  # they flap in it
	hearth.tick()
	for a in air:
		a.strength = 0.5 + 0.5 * minf(hearth.fire(), 1.2)
	(_back.material as ShaderMaterial).set_shader_parameter("heat", clampf(hearth.fire(), 0.0, 1.3))
	for k in _lying.size():
		var there := false
		for p in MOST:
			if here[p] > 0.01 and (absf(feet[p].x - MIDDLE) < 12.0 if k == 4 else (p == k and absf(feet[p].x - MIDDLE) > 60.0 and (k > 1 or sizes[p] > 0.8))):
				there = true
		_lying[k] = float(there) if _calm or _t == 1 else move_toward(_lying[k], float(there), 0.06)
	for n: Node2D in [_mid, _fires, _glow, _ground, _logs, near, fog, grass]:
		n.queue_redraw()


## The colour of the light on what `much` of the fire's reaches.
func _in_light(much: float, seen := 1.0) -> Color:
	return Color(NIGHT.lerp(LIT, clampf(hearth.fire() * much, 0.0, 1.2)), seen)


func _bank(on: CanvasItem, m: Array) -> void:
	var x: float = fposmod((0.0 if _calm else _blown * float(m[3])), MIST_W)
	for at: float in [x - MIST_W, x]:
		on.draw_texture_rect(tex[m[0]], Rect2(snappedf(at, 0.5), m[2], MIST_W, m[1]), false, Color(MOON, m[4]))


func _draw_back() -> void:
	_back.draw_texture(tex.camp, Vector2.ZERO)


func _draw_mid() -> void:
	_cloud = 0.0
	for k in 3:  # thin clouds pass before the moon, and are gone before the crowns
		var u: float = fposmod((0.0 if _calm else _t * 0.00055) + k / 3.0, 1.0)
		var x: float = lerpf(430.0, 560.0, u)
		_cloud = maxf(_cloud, exp(-pow((x - 530.0) / 45.0, 2.0)))
		MenuFx.glow(_mid, Vector2(roundf(x), 24.0 + 17.0 * k), Vector2(120, 22), Color("24344c"), 0.5 * sin(PI * u))
	for m: Array in MIST:
		_bank(_mid, m)


## The camp's other fire, small and far.
func _draw_fires() -> void:
	(_fires.material as ShaderMaterial).set_shader_parameter("t", 0.4 if _calm else fmod(_t / 4 / 15.0, 200.0))
	var r := Rect2(FAR_FIRE + Vector2(-9.0, -30.0), Vector2(18, 30))
	var ink := Color(FIRE, 0.4)
	_fires.draw_polygon([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [ink, ink, ink, ink],
			[Vector2(0, 0), Vector2(0.999, 0), Vector2(0.999, 1), Vector2(0, 1)])


## The short log under a man of the middle seats, where none was painted, and of the outer ones with eight, whose log lies in the dark (seat.png), a little to his outer side.
func _draw_ground() -> void:
	var t: Texture2D = tex.seat
	var room := Vector2(t.get_width() / 3.0, t.get_height())
	for p: int in [6, 7, 4, 5, 0, 1]:
		if here[p] <= 0.01 or (p < 2 and sizes[p] > 0.8) or absf(feet[p].x - MIDDLE) < 60.0:
			continue
		var side: float = 1.0 if p % 2 == 0 else -1.0
		var from := Rect2(Vector2(room.x * (0 if sizes[p] > 0.9 else (1 if sizes[p] > 0.8 else 2)), 0), room)
		_ground.draw_set_transform(feet[p], 0.0, Vector2(side, 1))
		_ground.draw_texture_rect_region(t, Rect2(Vector2(-SEAT_FOOT.x * sizes[p], -SEAT_FOOT.y * sizes[p]).round(), room), from, _in_light(0.8, here[p]))
	_ground.draw_set_transform(Vector2.ZERO)


## The logs that are part of the painting, in its light: each comes and goes with who sits on it.
func _draw_logs() -> void:
	if _lying[4] > 0.0:
		var foot := Vector2(MIDDLE, BEHIND[1][1])
		var size: int = BEHIND[1][2]
		for p in MOST:
			if here[p] > 0.01 and absf(feet[p].x - MIDDLE) < 12.0:
				foot.y = feet[p].y
				size = 0 if sizes[p] > 0.9 else (1 if sizes[p] > 0.8 else 2)
		var room := Vector2(tex.seat_c.get_width() / 3.0, tex.seat_c.get_height())
		var at := (foot - Vector2(room.x / 2.0, LOG_HIGH * SIZE[size])).round()
		_logs.draw_texture_rect_region(tex.seat_c, Rect2(at, room), Rect2(Vector2(room.x * size, 0), room), Color(1, 1, 1, _lying[4] * (1.0 - _lying[2])))
		_logs.draw_texture(tex.seat_m, Vector2(MIDDLE - tex.seat_m.get_width() / 2.0, at.y).round(), Color(1, 1, 1, _lying[4] * _lying[2]))  # a shorter one between the two painted ones
	for k in 4:
		if _lying[k] > 0.0:
			_logs.draw_texture(tex["log_%d" % k], place("log_%d" % k), Color(1, 1, 1, _lying[k]))


## The shadow the fire throws of seat p's man `f`: his own drawing laid flat, away from the fire, from the line his feet stand on (Seated.ground),
## at every level of the Lighting. It lies behind that line, never along it: there it was a thin streak across the ring.
func cast(p: int, f: FramePlayer) -> void:
	var s := shades[p]
	s.visible = f != null and f.body.texture != null and here[p] > 0.01
	if not s.visible:
		return
	s.texture = f.body.texture
	s.region_rect = f.body.region_rect
	s.offset = f.body.offset
	s.modulate = Color(Color("04070e"), 0.5 * here[p])
	var off := feet[p] - HEARTH
	var on := Seated.ground(f, 0.0 if absf(feet[p].x - MIDDLE) < 12.0 else signf(off.x)) * Vector2(sizes[p], 1.0)  # how far under his place the line is there, and how steep
	var lean: float = clampf(off.x / 60.0, -1.0, 1.0) * (0.8 - 0.25 * minf(hearth.fire(), 1.2))  # the lower it burns the longer
	var fall: float = on.y * lean - clampf(on.y * lean - absf(lean) * off.y / maxf(absf(off.x), 60.0), 0.22, 0.6)
	s.transform = Transform2D(Vector2(1.0 + lean * on.y, on.y * (1.0 + fall)), Vector2(-lean, -fall), feet[p] + Vector2(lean, 1.0 + fall) * on.x)


## The grass he has his feet in: a few tufts before his soles, always the same ones at a place.
func _draw_blades(p: int) -> void:
	for k in 9:
		var x: float = roundf(feet[p].x + ([-58, -45, -33, -21, -4, 13, 29, 41, 56][k] + (k * 5 + p * 7) % 7 - 3) * sizes[p])
		var foot: float = feet[p].y + 1.0 + (k * 7 + p * 5) % 5
		for q in 3 + (k + p) % 3:
			var high: float = [3, 6, 4, 5, 2][(q + k) % 5]
			var ink: Color = [Color("4a5427"), Color("66692f"), Color("323d22"), Color("7d7638")][(q * 3 + k) % 4] * _in_light(0.8, here[p])
			var lean: float = signf(q - 1.5)
			fog.draw_rect(Rect2(x + q * 2.0 - 3.0, foot - high * 0.5, 1, roundf(high * 0.5) + 1.0), ink)
			fog.draw_rect(Rect2(x + q * 2.0 - 3.0 + lean, foot - high, 1, roundf(high * 0.5)), ink)


func _draw_glow() -> void:
	var more := maxf(hearth.fire() - 0.2, 0.0)  # the picture has a low fire's light in it
	MenuFx.glow(_glow, HEARTH - Vector2(0, 70), Vector2(560 + 400 * more, 300 + 160 * more), FIRE, 0.16 * more)  # on the mist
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
	MenuFx.glow(near, HEARTH - Vector2(0, 30), Vector2(900, 260), FIRE, 0.05 * hearth.fire() + 0.16 * maxf(hearth.surge(), 0.0))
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
