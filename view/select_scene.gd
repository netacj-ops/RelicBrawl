class_name SelectScene
extends Node2D
## The fighter select's place (view/fighter_select.gd): the host in the mist at dusk, four fire bowls before it. A bowl burns
## low while its seat is empty, higher in its player's colour once he is there, high when his chip is down; its light falls on
## the stones, the mist and the fighters. Everything eases from where it is, so any change may come at any time.
## The pictures are art/ui/select/<name>.png, each drawn to the size set here: a better one takes its place by file name.
## With reduced motion nothing drifts or flickers; on a PC that draws slowly (DrawSize.low) the embers and the near mist go.

const DIR := "res://art/ui/select/"
const PARTS := ["sky", "army", "army_up", "banner", "hill", "bowl", "mist_1", "mist_2", "mist_3", "fire", "fire_up", "coin", "hand"]
const CELLS := {"fire": 10, "fire_up": 6, "coin": 7, "hand": 3}  # drawings side by side in a strip
const FIRE := MenuFx.EMBER
const BOWL_OFF := 60.0  # a bowl stands behind its fighter's shoulder
const BOWL_Y := 340.0  # its mouth
const FLARE := 30  # ticks fire_up plays
## [picture, its height, its row, px a tick, how far it follows the hand, its alpha]: far to near
const MIST := [["mist_1", 128, 116, 0.10, 8.0, 0.42], ["mist_2", 144, 196, -0.16, 13.0, 0.34]]
const NEAR_MIST := ["mist_3", 120, 392, 0.27, 20.0, 0.14]
const MIST_W := 1280.0
const HOST_Y := 262.0  # the host's foot, behind the hill
const BANNERS := [[92, 146, 1.0], [246, 154, 0.8], [402, 150, 0.9], [598, 152, 0.9], [726, 146, 1.0], [880, 152, 0.8]]  # x, y, size

var tex: Dictionary  # FighterSelect._tex
var feet_x := PackedFloat32Array([0, 0, 0, 0])
var colour: Array[Color] = [FIRE, FIRE, FIRE, FIRE]  # each bowl's light, eased
var want_colour: Array[Color] = [FIRE, FIRE, FIRE, FIRE]
var want := PackedFloat32Array([0.3, 0.3, 0.3, 0.3])  # how high each is to burn
var heat := PackedFloat32Array([0.3, 0.3, 0.3, 0.3])
var look := 0.0  # -1 to 1: where the hands are, the far things lean the other way
var all_down := false  # everybody has chosen
var raised := 0.0
var _lean := 0.0
var _flared := PackedInt32Array([-99, -99, -99, -99])
var _t := 0
var _calm := Transition.reduced
var _back := Node2D.new()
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
	_back.draw.connect(_draw_back)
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
	return heat[p] * (1.0 + f) + 0.35 * clampf(up, 0.0, 1.0)


func bowl(p: int) -> Vector2:
	return Vector2(feet_x[p] + BOWL_OFF, BOWL_Y)


func tick() -> void:
	_t += 1
	for p in 4:
		heat[p] += (want[p] + (0.25 if all_down else 0.0) - heat[p]) * 0.09
		colour[p] = colour[p].lerp(want_colour[p], 0.12)
	if not all_down:
		_lifted = _t
	raised += (float(all_down) - raised) * 0.14
	_lean += ((0.0 if _calm else look) - _lean) * 0.05
	for a in air:
		a.look = look
		a.strength = 0.75 + 0.5 * raised
	for n: Node2D in [_back, _glow, near, fog]:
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
	_wide("army_up", far + Vector2(0, (1.0 - raised) * 30.0), raised)  # the same men: their spears come up over them
	_wide("army", far)
	_bank(_back, MIST[0])
	_wide("hill", Vector2(-20.0 + _follow(8.0), 492))
	_bank(_back, MIST[1])
	_back.draw_rect(Rect2(0, 491, 960, 49), Color("050a0c"))  # under the hill's last dark row
	if tex.has("rocks"):
		_wide("rocks", Vector2(-20, 552))
	for p in 4:
		var at := bowl(p)
		_back.draw_texture_rect(tex.bowl, Rect2(at - Vector2(40, 6), Vector2(80, 42)), false)
		var since: int = _t - _flared[p]
		if since < FLARE and not _calm:
			cell(_back, "fire_up", since * CELLS.fire_up / FLARE, at + Vector2(0, 4), 128.0 * (0.8 + 0.4 * heat[p]))
		else:
			cell(_back, "fire", (0 if _calm else _t / 5 + p * 3) % int(CELLS.fire), at + Vector2(0, 4), 128.0 * (0.42 + 0.6 * heat[p]))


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
	var at := Vector2(b[0] + far.x + 20.0, b[1] + far.y - HOST_Y + 32.0 - raised * 10.0)
	_back.draw_rect(Rect2(at.x - 2.0, at.y - 4.0, 2, far.y - at.y), Color("2c3a52"))
	var w: int = t.get_width() / 2
	for s in w:
		var wave: float = 0.0 if _calm else sin(_t * 0.09 + i * 1.7 - s * 0.55) * 3.0 * s / w
		_back.draw_texture_rect_region(t, Rect2(at + Vector2(s * 2 * k, roundf(wave)), Vector2(2 * k, t.get_height() * k)), Rect2(s * 2, 0, 2, t.get_height()), Color(1, 1, 1, 0.9))


func _draw_glow() -> void:
	MenuFx.glow(_glow, Vector2(480 + _follow(4.0), 210), Vector2(1200, 170), Color(0.35, 0.5, 0.85), 0.2 + 0.1 * raised)  # the last light behind the host
	var run: float = (_t - _lifted) / 80.0
	if run > 0.0 and run < 1.0 and not _calm:
		MenuFx.glow(_glow, Vector2(lerpf(-140.0, 1100.0, run), 220), Vector2(340, 120), FIRE.lerp(MenuFx.PALE, 0.5), 0.5 * sin(run * PI))
	for p in 4:
		var f := fire(p)
		var at := bowl(p) + Vector2(0, -14)
		MenuFx.glow(_glow, at, Vector2(330, 260), colour[p], 0.42 * f)  # on the mist
		MenuFx.glow(_glow, at + Vector2(0, 40), Vector2(300, 84), colour[p].lerp(FIRE, 0.5), 0.6 * f)  # on the stones
		MenuFx.glow(_glow, at, Vector2(84, 84), FIRE.lerp(Color.WHITE, 0.3), 0.6 * f)  # and the heart of it


func _draw_near() -> void:
	if _calm or DrawSize.low:
		return
	for p in 4:
		for k in 7:  # embers off each bowl
			var life: int = 80 + (k * 37 + p * 11) % 60
			var age: int = (_t + k * 53 + p * 29) % life
			var u: float = float(age) / life
			var at := bowl(p) + Vector2(((k * 17) % 23) - 11 + sin(_t * 0.04 + k * 2.0) * 9.0 * u + 14.0 * u, -8.0 - u * (70.0 + k * 13.0))
			var a: float = sin(u * PI) * clampf(fire(p), 0.0, 1.0)
			MenuFx.speck(near, at, Color(FIRE.lerp(MenuFx.PALE, 1.0 - u), a))
