class_name Rank
extends RefCounted
## The ranks by MMR: names, where each begins, and its sign. This is their only place. None of the names is a title (view/profile.gd).

const ALL := [["Recruit", 800], ["Spearman", 1000], ["Shield Bearer", 1150], ["Veteran", 1300], ["Champion", 1450], ["Warlord", 1600],
	["King", 1800], ["Immortalized", 2000]]  # [name, the MMR it begins at]; the first takes whoever is lower too
const TOP := 2400  # where the last one's line ends
const SIGN := "res://art/ui/ranks/%d_%d.png"  # a rank's picture, 1 the lowest, a dot a view px: LARGE for the own line, SMALL for cards and the foe's
const LARGE := 64
const SMALL := 24
const DARK := Color(0.42, 0.4, 0.42)  # of a rank not reached, or lost
const CRACK: Array[int] = [0, 2, 3, 1, -2, -3, -1, 2, 1, -1, -3, 0, 2, 3, 1, 0]  # where a broken sign parts, off its middle, in sixty-fourths


static var _kept := {}  # file -> its picture: a drawing holds none, so one that nobody keeps is white


static func of(mmr: int) -> int:
	var k := 0
	while k + 1 < ALL.size() and mmr >= ALL[k + 1][1]:
		k += 1
	return k


static func name_of(mmr: int) -> String:
	return ALL[of(mmr)][0]


static func begins(k: int) -> int:
	return ALL[k][1] if k < ALL.size() else TOP


static func picture(k: int, size: int) -> Texture2D:
	var file: String = SIGN % [k + 1, size]
	if not _kept.has(file):
		_kept[file] = load(file)
	return _kept[file]


## The sign of rank k, LARGE or SMALL, with its middle at `at`.
static func draw(on: CanvasItem, k: int, size: int, at: Vector2, ink := Color.WHITE, times := 1.0) -> void:
	on.draw_texture_rect(picture(k, size), Rect2((at - Vector2.ONE * size * times / 2.0).round(), Vector2.ONE * size * times), false, ink)


## The same sign breaking in two along a jagged line: `u` from 0, whole, to 1, apart and dark.
static func crack(on: CanvasItem, k: int, size: int, at: Vector2, u: float) -> void:
	var tex: Texture2D = picture(k, size)
	var from: Vector2 = (at - Vector2.ONE * size / 2.0).round()
	var apart: float = roundf(size / 16.0 * u)
	var ink: Color = Color.WHITE.lerp(DARK, u)
	var rows: int = CRACK.size()
	for r in rows:
		var top: int = size * r / rows
		var tall: int = size * (r + 1) / rows - top
		var cut: int = size / 2 + CRACK[r] * size / LARGE
		on.draw_texture_rect_region(tex, Rect2(from + Vector2(-apart, top + apart), Vector2(cut, tall)), Rect2(0, top, cut, tall), ink)
		on.draw_texture_rect_region(tex, Rect2(from + Vector2(cut + apart, top), Vector2(size - cut, tall)), Rect2(cut, top, size - cut, tall), ink)
