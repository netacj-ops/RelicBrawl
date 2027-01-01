class_name TitleRain
extends Node2D
## The rain on the title (the owner: "Make it raining in the title"), three depths of pixelfx's storm driven by the maps' own gusts
## (StageView.gust): FAR is dense and fine and falls behind the fighters, FRONT holds the two before them and the drops that land, crowns
## on the bridge and rings on the water. The pictures: tools/art/stages/build_old3.py storm().

enum Depth { FAR, FRONT, NAME, SKY, LAND, NEAR }  # the last three: the title's own, round the rain of its map

const TILES: Texture2D = preload("res://art/ui/bg/title_rain.png")  # the far tile over the near one
const DROPS: Texture2D = preload("res://art/ui/bg/title_drops.png")
const TILE := Vector2(640, 320)
const VIEW := Vector2(960, 540)
const SLANT := 0.42  # px to the left for each px down, as the tile's streaks are drawn
# per layer: its tile, its size on the screen, tile px a frame, how strong it is, and how much more in a gust
const LAYERS := {
	Depth.FAR: [[0, Vector2(1, 1), 7.0, 0.3, 0.2]],
	Depth.FRONT: [[0, Vector2(1.5, 2), 6.0, 0.17, 0.13], [1, Vector2(2, 3), 8.0, 0.45, 0.25]]}
const CELL := 16.0
const MOMENTS := 12
const DECK := Rect2(62, 428, 836, 17)
const POOLS: Array[Rect2] = [Rect2(375, 506, 300, 28), Rect2(395, 484, 60, 16), Rect2(508, 484, 60, 16), Rect2(6, 500, 54, 34),
	Rect2(110, 518, 130, 16), Rect2(760, 516, 150, 18), Rect2(915, 494, 40, 40)]  # open water

## The tops of BLOODLINES' letters, as Tempest.logo() sets it on the title.
const TOPS: Array[Rect2] = [Rect2(204, 79, 22, 0), Rect2(261, 79, 14, 0), Rect2(327, 78, 18, 0), Rect2(396, 78, 18, 0), Rect2(451, 79, 24, 0),
	Rect2(518, 79, 14, 0), Rect2(569, 79, 16, 0), Rect2(610, 79, 6, 0), Rect2(677, 79, 28, 0), Rect2(740, 79, 12, 0)]

const SHADER: Shader = preload("res://art/shaders/title_rain.gdshader")
## The sky beside the Causeway's tower, in the map's view px: the far rain falls behind tower and bridge.
const SKY: PackedVector2Array = [Vector2(0, -26), Vector2(960, -26), Vector2(960, 110), Vector2(952, 102), Vector2(936, 97), Vector2(924, 81), Vector2(908, 75),
	Vector2(904, 67), Vector2(892, 65), Vector2(887, 72), Vector2(883, 185), Vector2(879, 283), Vector2(872, 312), Vector2(860, 332), Vector2(855, 396), Vector2(0, 396)]
const BRIDGE := Rect2(4, 393, 952, 14)
const SEA := Rect2(0, 480, 960, 32)
const EDGE := 411.0  # the deck's lower edge, and how far a drip falls from it
const DRIP := 76.0
const PALE := Color(0.86, 0.8, 0.8)

var depth := Depth.FRONT
var few := Lighting.level() != Lighting.FULL  # the simple light: half of it
var men: Array = []  # LAND: for each man on the screen where his outline is open to the rain (Duel.shed), view px
var _f := 0
var _wind := Vector3.ZERO


func at(f: int) -> void:
	_f = f
	_wind = StageView.gust(f)
	if depth == Depth.SKY or depth == Depth.NEAR:
		_falls()
	queue_redraw()


func _draw() -> void:
	if depth == Depth.FRONT:
		for k in 30:
			_drop(k, 0, 2, DECK, 0.75)
		for k in 21:
			_drop(k, 4, 4, POOLS[k % POOLS.size()], 0.4)
	if depth == Depth.NAME:  # light splashes on the letters, nothing falling over them
		for k in TOPS.size():
			_drop(k * 3 + 1, 0, 2, TOPS[k], 0.4)
	if depth == Depth.SKY:
		var all := PackedVector2Array()
		all.resize(SKY.size())
		draw_colored_polygon(SKY, Color.WHITE, all, TILES)
	if depth == Depth.NEAR:
		draw_texture_rect(TILES, Rect2(Vector2.ZERO, VIEW), false)
	if depth == Depth.LAND:
		_lands()
	for l: Array in LAYERS.get(depth, []):
		_layer(l[0], l[1], l[2], l[3] + l[4] * _wind.x)


## SKY: fine, pale and slow with a thin veil; NEAR: few, long, fast and soft. Both lean and hurry with the map's own gusts.
func _falls() -> void:
	var far: bool = depth == Depth.SKY
	if material == null:
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("size", Vector2(1, 1.25) if far else Vector2(2, 6))
		m.set_shader_parameter("lower", 0.0 if far else 0.5)
		m.set_shader_parameter("again", far and not few)
		m.set_shader_parameter("soft", not far)
		if far:
			m.set_shader_parameter("ends", Vector2(300, 392))
		else:
			m.set_shader_parameter("sun", Vector2(848, 238))
			texture_filter = TEXTURE_FILTER_LINEAR
		material = m
	var m := material as ShaderMaterial
	m.set_shader_parameter("fallen", fposmod((3.6 if far else 5.5) * (_f + 0.5 * _wind.y), 320.0 * 500.0))
	m.set_shader_parameter("lean", (0.1 if far else -0.1) - 0.3 * _wind.x)  # the near tile is drawn out: this brings both to one slant
	m.set_shader_parameter("strength", (0.3 if far else 0.32) * (0.6 if few and not far else 1.0) * (1.0 + 0.6 * _wind.x))
	m.set_shader_parameter("veil", 0.055 * (1.0 + 0.8 * _wind.x) if far else 0.0)
	m.set_shader_parameter("drift", _f * 0.5 + 2.0 * _wind.y)


## Where it lands: crowns on the wet stones, rings in the sea, drips from the bridge's edge, and what bounces off the two.
func _lands() -> void:
	var half: int = 2 if few else 1
	var plain: Array = []  # [where, colour]: after the pictures, so that each kind goes to the graphics card at once
	for k in 34 / half:
		_drop(k, 0, 2, BRIDGE, 0.5)
	for k in 26 / half:
		_drop(k, 4, 4, SEA, 0.26)
	for k in 22 / half:
		var every: int = 70 + k * 29 % 50
		var f: int = _f + k * 53
		var x: float = roundf(14.0 + k * half * 43.0 + hash(Vector2i(k, f / every)) % 9)
		var t: float = f % every
		if t < 24.0:  # it gathers, then falls
			plain.append([Rect2(x, EDGE, 1, 1.0 + floorf(t / 12.0)), Color(PALE, 0.5)])
		elif (t - 24.0) * (t - 24.0) * 0.09 < DRIP:
			plain.append([Rect2(x, roundf(EDGE + (t - 24.0) * (t - 24.0) * 0.09), 1, 3), Color(PALE, 0.55)])
		else:
			var moment: int = (int(t) - 53) / 4
			if moment >= 0 and moment < MOMENTS:
				draw_texture_rect_region(DROPS, Rect2(x - CELL / 2, EDGE + DRIP - 10, CELL, CELL), Rect2(4 * CELL, moment * CELL, CELL, CELL), Color(1, 1, 1, 0.35))
	for p: Array in plain:
		draw_rect(p[0], p[1])
	for m in men.size():
		var on: PackedVector2Array = men[m]
		for k in 9 / half if not on.is_empty() else 0:
			var f: int = _f + k * 5 + m * 3
			var h: int = hash(Vector3i(k, m, f / 14))
			var t: float = f % 14
			if t < 9.0:  # two fine drops spring up and off to the sides
				var at_px: Vector2 = on[h % on.size()]
				for side: float in [-1.0, 1.0]:
					var out := Vector2(side * (0.35 + h / 7 % 5 * 0.1) * t - 0.5 * _wind.x * t, -(0.9 + h / 41 % 4 * 0.12) * t + 0.1 * t * t)
					draw_rect(Rect2((at_px + out).round(), Vector2.ONE), Color(PALE, 0.75 * (1.0 - t / 9.0)))


func _layer(tile: int, size: Vector2, speed: float, alpha: float) -> void:
	var fallen: float = speed * (_f + 0.5 * _wind.y)
	var lean: float = 0.12 - 0.34 * _wind.x  # steeper in the calm, flatter in a gust
	draw_set_transform_matrix(Transform2D(Vector2(size.x, 0), Vector2(lean * size.y, size.y), Vector2.ZERO))
	var y: float = fposmod(fallen, TILE.y) - TILE.y
	while y * size.y < VIEW.y:
		var x: float = fposmod(-SLANT * fallen, TILE.x) - 2.0 * TILE.x
		while x * size.x < VIEW.x + absf(lean) * VIEW.y:
			draw_texture_rect_region(TILES, Rect2(Vector2(x, y), TILE), Rect2(Vector2(0, tile * TILE.y), TILE), Color(1, 1, 1, alpha))
			x += TILE.x
		y += TILE.y
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Drop `k` lands somewhere new in `where` each time round, one of four drawings from column `kind`; nearer ones are bigger.
func _drop(k: int, kind: int, ticks: int, where: Rect2, alpha: float) -> void:
	var f: int = _f + k * 37
	var every: int = MOMENTS * ticks + 4 + k % 5 * 5
	var moment: int = f % every / ticks
	if moment >= MOMENTS:
		return
	var h: int = hash(Vector3i(k, f / every, kind))
	var at_px := (where.position + where.size * Vector2(h % 1009 / 1008.0, h / 1009 % 97 / 96.0)).round()
	var big: float = 1.0 if depth == Depth.NAME or at_px.y < where.get_center().y else 2.0
	draw_texture_rect_region(DROPS, Rect2(at_px - Vector2(CELL / 2, 12) * big, Vector2(CELL, CELL) * big),
		Rect2((kind + h % 4) * CELL, moment * CELL, CELL, CELL), Color(1, 1, 1, alpha))
