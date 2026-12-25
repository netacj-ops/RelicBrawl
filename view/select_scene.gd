class_name SelectScene
extends Node2D
## The fighter select's place (view/fighter_select.gd): the host in the mist under the menu's red evening, a fire bowl for each player before it.
## It rises and catches fire as he comes, burns in his colour, high when his chip is down, and goes out as he leaves; its light falls on
## the stones, the mist and the fighters. Everything eases from where it is, so any change may come at any time.
## The pictures are art/ui/select/<name>.png, each drawn to the size set here: a better one takes its place by file name.
## With reduced motion nothing drifts or flickers; on a PC that draws slowly (DrawSize.low) the embers and the near mist go.

const DIR := "res://art/ui/select/"
const PARTS := ["sky", "army", "army_spears", "army_heads", "banner", "hill", "rocks", "bowl", "mist_1", "mist_2", "mist_3", "coin", "hand", "ribbon"]
const CELLS := {"coin": 7, "hand": 3}  # drawings side by side in a strip
const FIRE := MenuFx.EMBER
const BOWL_OFF := 80.0  # a bowl stands beside its fighter's feet, on the ground before him
const GROUND := 446.0  # where he stands
const MOST := 8  # FighterSelect.MOST
## [picture, its height, its row, px a tick, how far it follows the hand, its alpha]: far to near
const MIST := [["mist_1", 128, 206, 0.10, 8.0, 0.30], ["mist_2", 144, 276, -0.16, 13.0, 0.26]]
const NEAR_MIST := ["mist_3", 120, 392, 0.27, 20.0, 0.14]
const MIST_W := 1280.0
const HOST_Y := 282.0  # the host's foot, behind the hill
const BANNERS := [[92, 146, 1.0], [246, 154, 0.8], [402, 150, 0.9], [598, 152, 0.9], [726, 146, 1.0], [880, 152, 0.8]]  # x, y, size

const FLAME := Vector2(72, 128)  # the fire's room over a bowl, px: two to a dot
const TONGUES: Texture2D = preload("res://art/fx/kn_fire_1.png")  # the Knight's small fire: a tongue licks up now and then
const TONGUE := Vector2(35, 67)
## A bowl's fire: noise pulled upward, cut to dots and six steps of colour. UV.x's whole part tells one from the other, 8 and up
## the slower, wider one behind; COLOR is its player's colour, on its edges alone, and in the alpha its strength (of 1.6).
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

var tex: Dictionary  # FighterSelect._tex
var feet_x := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var here := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])  # 0 nobody's, 1 his bowl stands
var size := 1.0  # the bowls', with the fighters'
var hush := 0  # ticks the fires hold their breath
var colour: Array[Color] = [FIRE, FIRE, FIRE, FIRE, FIRE, FIRE, FIRE, FIRE]  # each bowl's light, eased
var want_colour: Array[Color] = [FIRE, FIRE, FIRE, FIRE, FIRE, FIRE, FIRE, FIRE]
var want := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])  # how high each is to burn
var heat := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var look := 0.0  # -1 to 1: where the hands are, the far things lean the other way
var all_down := false  # everybody has chosen
var raised := 0.0
var _lean := 0.0
var _flared := PackedInt32Array([-99, -99, -99, -99, -99, -99, -99, -99])
var _t := 0
var _burn := 0  # the fires' own time
var _calm := Transition.reduced
var _back := Node2D.new()
var _flames := Node2D.new()
var _tongues := Node2D.new()
var _glow := Node2D.new()
var near := Node2D.new()  # additive too, over the fighters: the caller puts it in its place
var fog := Node2D.new()  # the near mist
var air: Array[MenuFx.Drift] = []  # ash far behind, embers before the hill, soft sparks near the eye: the caller puts the last in its place
var _lifted := 0  # the tick everybody was ready: a light runs along the host


func _init(pictures: Dictionary) -> void:
	tex = pictures
	var sharp := ShaderMaterial.new()
	sharp.shader = CloseView.SHARP
	for n: Node2D in [_back, fog]:
		n.material = sharp
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for n: Node2D in [_glow, near]:
		n.material = MenuFx.additive()
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var burning := ShaderMaterial.new()
	burning.shader = Transition.shader(FIRE_CODE)
	_flames.material = burning
	_flames.draw.connect(_draw_flames)
	_back.draw.connect(_draw_back)
	_tongues.draw.connect(_draw_tongues)
	_glow.draw.connect(_draw_glow)
	near.draw.connect(_draw_near)
	fog.draw.connect(func() -> void:
		if not DrawSize.low:
			_bank(fog, NEAR_MIST))
	for depth: MenuFx.Drift.Depth in [MenuFx.Drift.Depth.ASH, MenuFx.Drift.Depth.EMBERS, MenuFx.Drift.Depth.SPARKS]:
		air.append(MenuFx.Drift.new(depth))
	air[1].room = Rect2(0, 200, 960, 330)
	air[2].room = Rect2(0, 236, 960, 300)  # never over the faces
	add_child(_back)
	add_child(air[0])
	add_child(_flames)
	add_child(_tongues)
	add_child(_glow)
	add_child(air[1])


## Drawing k of a strip, `high` px tall, the middle of its foot at `foot`.
func cell(on: CanvasItem, name: String, k: int, foot: Vector2, high: float, ink := Color.WHITE) -> void:
	var t: Texture2D = tex[name]
	var w: float = t.get_width() / float(CELLS[name])
	var wide: float = high * w / t.get_height()
	on.draw_texture_rect_region(t, Rect2(foot - Vector2(wide / 2.0, high), Vector2(wide, high)), Rect2(k * w, 0, w, t.get_height()), ink)


func flare(p: int) -> void:
	_flared[p] = _t


## How bright bowl p burns now, flicker and all.
func fire(p: int) -> float:
	var f: float = 0.0 if _calm else 0.07 * sin(_t * 0.13 + p * 2.1) + 0.05 * sin(_t * 0.31 + p * 5.0) + 0.04 * sin(_t * 0.53 + p)
	var up: float = 1.0 - (_t - _flared[p]) / 40.0
	return (heat[p] * (1.0 + f) + 0.35 * clampf(up, 0.0, 1.0)) * smoothstep(0.4, 1.0, here[p]) * (0.7 if hush > 0 else 1.0)


func bowl(p: int) -> Vector2:
	return Vector2(roundf(feet_x[p] + BOWL_OFF * size), roundf(GROUND - 16.0 * size + (1.0 - here[p]) * 18.0))


func tick() -> void:
	_t += 1
	hush = maxi(hush - 1, 0)
	_burn += int(hush == 0)
	for p in MOST:
		heat[p] += (want[p] + (0.25 if all_down else 0.0) - heat[p]) * 0.09
		colour[p] = colour[p].lerp(want_colour[p], 0.12)
	if not all_down:
		_lifted = _t
	raised += (float(all_down) - raised) * 0.14
	_lean += ((0.0 if _calm else look) - _lean) * 0.05
	for a in air:
		a.look = look
		a.strength = 0.75 + 0.5 * raised
	for n: Node2D in [_back, _flames, _tongues, _glow, near, fog]:
		n.queue_redraw()


func _follow(far: float) -> float:
	return snappedf(-_lean * far, 0.5)


func _bank(on: CanvasItem, m: Array) -> void:
	var x: float = fposmod((0.0 if _calm else _t * float(m[3])) + _follow(m[4]), MIST_W)
	for at: float in [x - MIST_W, x]:
		on.draw_texture_rect(tex[m[0]], Rect2(snappedf(at, 0.5), m[2], MIST_W, m[1]), false, Color(1, 1, 1, m[5]))


func _draw_back() -> void:
	_back.draw_texture_rect(tex.sky, Rect2(0, 0, 960, 540), false)
	var far := Vector2(-20.0 + _follow(4.0), HOST_Y - roundf(raised * 5.0))  # where the host stands
	for i in BANNERS.size():
		_banner(i, far)
	_wide("army", far)
	if raised > 0.01:  # the same men: their spears go up, from the middle outward, behind their heads
		var t: Texture2D = tex.army_spears
		for i in 25:
			var up: float = smoothstep(0.0, 1.0, clampf(raised * 2.0 - absf(i - 12) / 12.0, 0.0, 1.0))
			_back.draw_texture_rect_region(t, Rect2(far + Vector2(i * 40, -22.0 - t.get_height() * 2.0 - roundf(up * 10.0)), Vector2(40, t.get_height() * 2)),
					Rect2(i * 20, 0, 20, t.get_height()), Color(1, 1, 1, raised))
		_wide("army_heads", far, raised)
	_bank(_back, MIST[0])
	_wide("hill", Vector2(-20.0 + _follow(8.0), 510))
	_bank(_back, MIST[1])
	_wide("rocks", Vector2(-20, 542))
	for p in MOST:
		if here[p] > 0.01:
			_back.draw_texture_rect(tex.bowl, Rect2((bowl(p) - Vector2(40, 27) * size).round(), Vector2(80, 56) * size), false, Color(1, 1, 1, here[p]))  # the fire stands on its coals


## A picture 1000 px wide, its foot at `foot`'s height.
func _wide(name: String, foot: Vector2, seen := 1.0) -> void:
	var size: Vector2 = tex[name].get_size() * 1000.0 / tex[name].get_width()
	if seen > 0.01:
		_back.draw_texture_rect(tex[name], Rect2(foot - Vector2(0, size.y), size), false, Color(1, 1, 1, seen))


## Banner i over the host: its cloth in strips of 2 px, each a step later on the same wave.
func _banner(i: int, far: Vector2) -> void:
	var b: Array = BANNERS[i]
	var t: Texture2D = tex.banner
	var k: float = 2.0 * b[2]
	var at := Vector2(b[0] + far.x + 20.0, b[1] + far.y - HOST_Y + 52.0 - raised * 10.0)
	_back.draw_rect(Rect2(at.x - 2.0, at.y - 4.0, 2, far.y - at.y), Color("2a1820"))
	var w: int = t.get_width() / 2
	for s in w:
		var wave: float = 0.0 if _calm else sin(_t * 0.09 + i * 1.7 - s * 0.55) * 3.0 * s / w
		_back.draw_texture_rect_region(t, Rect2(at + Vector2(s * 2 * k, roundf(wave)), Vector2(2 * k, t.get_height() * k)), Rect2(s * 2, 0, 2, t.get_height()), Color(1, 1, 1, 0.9))


## The fire in each bowl: the wide slow one, the quick one before it.
func _draw_flames() -> void:
	(_flames.material as ShaderMaterial).set_shader_parameter("t", 0.4 if _calm else fmod(_burn / 3 / 20.0, 200.0))  # 20 drawings a second
	for p in MOST:
		if here[p] <= 0.01:
			continue
		var r := Rect2(bowl(p) - Vector2(FLAME.x / 2.0, FLAME.y - 6.0) * size, FLAME * size)
		var ink := Color(colour[p], clampf(fire(p) / 1.6, 0.0, 1.0))
		for id: float in [p + 8.0, float(p)]:
			_flames.draw_polygon([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [ink, ink, ink, ink],
					[Vector2(id, 0), Vector2(id + 1.0, 0), Vector2(id + 1.0, 1), Vector2(id, 1)])


## Over the fire: a tongue that licks up and tears off, and a little smoke.
func _draw_tongues() -> void:
	if _calm or DrawSize.low:
		return
	for p in MOST:
		if here[p] <= 0.01:
			continue
		var much: float = clampf(fire(p) * 1.3 - 0.2, 0.0, 1.0)
		for k in 3:
			var u: float = fposmod(_t / 150.0 + k / 3.0 + p * 0.21, 1.0)
			var wide: float = (18.0 + 34.0 * u) * size
			MenuFx.glow(_tongues, bowl(p) + Vector2(sin(u * 5.0 + k * 2.0 + p) * 8.0 + 16.0 * u, -36.0 - 40.0 * much - 70.0 * u) * size, Vector2(wide, wide), Color("a08c8c"), 0.16 * sin(u * PI) * much)
		var cell_no: int = (_t / 5 + p * 7) % 13  # six drawings of it, then a rest
		if cell_no < 6:
			var at := bowl(p) + Vector2([-10, 8, 0, -4][(_t / 65 + p) % 4], 2) * size
			_tongues.draw_texture_rect_region(TONGUES, Rect2(at - Vector2(26, 130) * size, TONGUE * 2.0 * size), Rect2(Vector2(cell_no * TONGUE.x, 0), TONGUE), Color(1, 1, 1, much))


func _draw_glow() -> void:
	MenuFx.glow(_glow, Vector2(480 + _follow(4.0), 226), Vector2(1300, 130), Color(0.8, 0.3, 0.2), 0.16 + 0.12 * raised)  # the last light behind the host
	var run: float = (_t - _lifted) / 80.0
	if run > 0.0 and run < 1.0 and not _calm:
		MenuFx.glow(_glow, Vector2(lerpf(-140.0, 1100.0, run), 220), Vector2(340, 120), FIRE.lerp(MenuFx.PALE, 0.5), 0.5 * sin(run * PI))
	for p in MOST:
		if here[p] <= 0.01:
			continue
		var f := fire(p)
		var at := bowl(p) + Vector2(0, -14)
		MenuFx.glow(_glow, at, Vector2(330, 260) * size, colour[p], 0.42 * f)  # on the mist
		MenuFx.glow(_glow, at + Vector2(0, 30), Vector2(280, 70) * size, colour[p].lerp(FIRE, 0.5), 0.6 * f)  # on the stones
		MenuFx.glow(_glow, at, Vector2(84, 84) * size, FIRE.lerp(Color.WHITE, 0.3), 0.6 * f)  # and the heart of it


func _draw_near() -> void:
	if _calm or DrawSize.low:
		return
	for p in MOST:
		if here[p] <= 0.01:
			continue
		for k in 7:  # embers off each bowl
			var life: int = 80 + (k * 37 + p * 11) % 60
			var age: int = (_t + k * 53 + p * 29) % life
			var u: float = float(age) / life
			var at := bowl(p) + Vector2(((k * 17) % 23) - 11 + sin(_t * 0.04 + k * 2.0) * 9.0 * u + 14.0 * u, -8.0 - u * (70.0 + k * 13.0)) * size
			var a: float = sin(u * PI) * clampf(fire(p), 0.0, 1.0)
			MenuFx.speck(near, at, Color(FIRE.lerp(MenuFx.PALE, 1.0 - u), a))
