class_name Rarity
## How hard a title or a card is to get: five ranks, a colour and a name each (content/feats.json "rarity"). It is looked up here by
## the id, never sent. The name stands beside the colour where there is room: no colour alone tells anything.

const NAMES: PackedStringArray = ["Common", "Uncommon", "Rare", "Epic", "Legendary"]
const INKS: Array[Color] = [Color("e9dfc8"), Color("9dbb62"), Color("9fd0e6"), Color("e2543f"), Color("e6b04c")]
const EPIC := 3
const LEGENDARY := 4
const GLEAM := Color("fff3c4")
const TURN := 5.0  # seconds from one gleam to the next


## Of feat `id`; a card's is asked with "card_" before its id (the free ones are common).
static func of(id: String) -> int:
	for f in Records.feats():
		if f["id"] == id:
			return f["rarity"]
	return 0


static func ink(id: String) -> Color:
	return INKS[of(id)]


## `text` in the small letters from x on, its middle on y, in rarity r's colour; over a legendary one a faint gleam goes at second `t`.
static func say(on: CanvasItem, x: float, y: float, text: String, r: int, t := 0.0) -> float:
	var end: float = PixelLetters.say(on, x, y, text, INKS[r])
	if r == LEGENDARY:
		var mid: float = x + (fposmod(t, TURN) * 0.5 - 0.3) * (end - x + 60.0)
		for k in text.length():
			var at: float = x + (PixelLetters.wide(text.left(k)) + PixelLetters.GAP * PixelLetters.DOT if k > 0 else 0.0)
			var near: float = 1.0 - absf(at - mid) / 30.0
			if near > 0.0 and text[k] != " ":
				PixelLetters.say(on, at, y, text[k], INKS[r].lerp(GLEAM, snappedf(near * 0.7, 0.1)))
	return end


## The title just won, on the results: its name in its colour after a word. An epic or legendary one is struck in like a seal: one low
## blow, a little dust, no flash.
class Won:
	extends Control

	const STRUCK := 1.5  # seconds after it is there
	const DUST := Color("8a7456")

	var _ids: PackedStringArray
	var _top := ""  # the rarest of them
	var _t := 0.0

	func _init(ids: PackedStringArray, at: Vector2) -> void:
		_ids = ids
		for id in ids:
			if _top == "" or Rarity.of(id) > Rarity.of(_top):
				_top = id
		position = at
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	## One for all that were won: a legendary one's, else a card's, else a title's; without its file the low blow or the new best's.
	static func sound(ids: PackedStringArray) -> void:
		var most: int = Array(ids).map(Rarity.of).max()
		var own: String = "legendary_unlock" if most == Rarity.LEGENDARY else "card_unlock" if Array(ids).any(func(id: String) -> bool: return Records.title_of(id) == "") else "title_unlock"
		if Sfx.ui_stream(own) != null:
			Sfx.ui(own)
		else:
			Moments.play("count_3" if most >= Rarity.EPIC else "record")

	func _process(delta: float) -> void:
		var was: float = _t
		_t += delta
		if was < STRUCK and _t >= STRUCK:
			sound(_ids)
		queue_redraw()

	func _draw() -> void:
		var r: int = Rarity.of(_top)
		var x: float = PixelLetters.say(self, 0.0, 0.0, "New title" if Records.title_of(_top) != "" else "New card", CloseView.QUIET) + 12.0
		if r >= Rarity.EPIC and _t < STRUCK:
			return
		var since: float = _t - STRUCK
		var end: float = Rarity.say(self, x, 1.5 if r >= Rarity.EPIC and since < 0.07 else 0.0, Records.gives(_top), r, _t)
		if r >= Rarity.EPIC and since < 0.6:
			for k in 14:  # the dust the blow threw up
				var way := Vector2(cos(k * 2.4), -absf(sin(k * 1.7)) * 0.6)
				var from := Vector2(lerpf(x, end, fposmod(k * 0.37, 1.0)), 6.0)
				draw_rect(Rect2((from + way * 34.0 * sqrt(since) + Vector2(0, 30.0 * since * since)).snapped(Vector2(1.5, 1.5)), Vector2(1.5, 1.5)), Color(DUST, 0.8 - since * 1.3))
		end = PixelLetters.say(self, end + 12.0, 0.0, Rarity.NAMES[r], CloseView.QUIET)
		if _ids.size() > 1:
			PixelLetters.say(self, end + 12.0, 0.0, "and %d more" % (_ids.size() - 1), Tempest.CREAM)
