class_name LineRow
extends Object
## The small heads of a line-up match, one picture a fighter (tools/art/ui/line_heads.py): on the fighter select, beside the
## damage and on the results. View only.

const PATH := "res://art/ui/portraits/hud/%s_line.png"
const SIZE := Vector2(28, 26)
const LARGE := Vector2(37, 35)  # the select's

static var _art: Dictionary = {}


## Fighter `who`'s picture, read once (view/main.gd does it before a fight); null: he has none.
static func art(who: String) -> Texture2D:
	if not _art.has(who):
		_art[who] = load(PATH % who) if ResourceLoader.exists(PATH % who) else null
	return _art[who]


## His head with its top left at `at`: grey for one who has fallen.
static func head(on: CanvasItem, at: Vector2, who: String, grey := false, tint := Color.WHITE, large := false) -> void:
	var tex := art(who)
	if tex != null:
		on.draw_texture_rect_region(tex, Rect2(at, LARGE if large else SIZE), Rect2(Vector2(56 if large else 28 if grey else 0, 0), LARGE if large else SIZE), tint)
