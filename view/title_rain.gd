class_name TitleRain
extends Node2D
## The rain on the title (the owner: "Make it raining in the title"), three depths of pixelfx's storm driven by the maps' own gusts
## (StageView.gust): FAR is dense and fine and falls behind the fighters, FRONT holds the two before them and the drops that land, crowns
## on the bridge and rings on the water. The pictures: tools/art/stages/build_old3.py storm().

enum Depth { FAR, FRONT, NAME }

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

var depth := Depth.FRONT
var _f := 0
var _wind := Vector3.ZERO


func at(f: int) -> void:
	_f = f
	_wind = StageView.gust(f)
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
	for l: Array in LAYERS.get(depth, []):
		_layer(l[0], l[1], l[2], l[3] + l[4] * _wind.x)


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
