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


## What was just won, small at the results' right edge: one item after the other slides in with its sound, the rarest last; that one stays.
## A card is its own strip of cloth, a title its name in its colour; under it what it was won for. Any press goes on to the next and does
## whatever else it does.
class Won:
	extends Control

	const AT := Vector2(708, 30)  # between the room's code and the winner's head
	const MOST := 3  # shown one by one; the others are a number
	const EACH := 1.2  # seconds an item stands before the next
	const SLIDE := 0.2
	const SOUNDS := {"unlock_card": 0.24, "unlock_title": 0.42, "unlock_rare": 0.92}  # its strongest note, seconds after its start: there the item lands
	const BEFORE: PackedStringArray = ["rank_up", "rank_down", "rating_up_end", "rating_down_end"]  # the line of the ratings is heard out first
	const DUST := Color("8a7456")
	const WARM := Color("ffd98a")

	var _ids: PackedStringArray
	var _more := 0
	var _k := -1
	var _t := 0.0  # seconds since the item began; before the first one: below 0
	var _item: Control = null

	func _init(ids: PackedStringArray, after: float) -> void:
		var all: Array = Array(ids)
		all.sort_custom(func(a: String, b: String) -> bool: return [Rarity.of(b), ids.find(a)] < [Rarity.of(a), ids.find(b)])
		_more = maxi(all.size() - MOST, 0)
		all = all.slice(0, MOST)
		all.reverse()
		_ids = PackedStringArray(all)
		_t = -after
		position = AT
		size = Vector2(PlayerCard.SMALL.x, 90)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	static func sound(id: String) -> String:
		return "unlock_rare" if Rarity.of(id) >= Rarity.EPIC else "unlock_title" if _title(id) != "" else "unlock_card"

	## The title it gives, or the new metal of his Squire's card; "": a player's card.
	static func _title(id: String) -> String:
		return SquireCard.METALS[int(id)][1] + " card" if id.begins_with(SquireKeep.NEWS) else Records.title_of(id)

	func lands() -> float:
		return SOUNDS[sound(_ids[_k])]

	## The voices that still play one of these.
	static func _voices(names: Array) -> Array:
		return Sfx._ui.filter(func(v: Variant) -> bool: return is_instance_valid(v) and v.playing and names.any(func(n: String) -> bool: return v.stream == Sfx.ui_stream(n)))

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return  # the fighter select is up
		_t += delta
		if _k < 0 and _t >= 0.0 and _voices(BEFORE).is_empty() or _k >= 0 and _k < _ids.size() - 1 and _t >= lands() + EACH:
			_next()
		if _item != null:
			_item.position.x = 0.0 if Transition.reduced else roundf((DrawSize.VIEW.x - AT.x) * pow(clampf((lands() - _t) / SLIDE, 0.0, 1.0), 2.0))
		queue_redraw()

	func _next() -> void:
		_k += 1
		_t = 0.0
		if _item != null:
			_item.queue_free()
		_item = Control.new()
		_item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_item.position.x = DrawSize.VIEW.x - AT.x
		add_child(_item)
		var id: String = _ids[_k]
		var card: String = ""
		var words := ""
		for f in Records.feats():
			if f["id"] == id:
				card = f.get("card", "")
				words = f["words"]
		if id.begins_with(SquireKeep.NEWS):
			words = "Your Squire reached level %d" % SquireCard.METALS[int(id)][0]
		var title: String = _title(id)
		if title == "":
			PlayerCard.put(_item, {"card": card, "earned": true}, Records.gives(id), Vector2(0, 17))
		else:
			var z := 24
			while z > 14 and CloseView.wide(title.to_upper(), z) > size.x:
				z -= 1
			var name := CloseView.word(title.to_upper(), z, "metal", 0.0, 42.0)
			CloseView.tint(name, Rarity.ink(id))
			_item.add_child(name)
		var small := Control.new()
		small.mouse_filter = Control.MOUSE_FILTER_IGNORE
		small.draw.connect(func() -> void:
			var y: float = 60.0 if title != "" else 59.0
			PixelLetters.say(small, minf(PlayerCard.SMALL.x - PixelLetters.wide(words), 0.0), y, words, CloseView.QUIET))  # one line, a long one from further left: clear of the winner's head
		_item.add_child(small)
		for v: AudioStreamPlayer in _voices(SOUNDS.keys()):
			v.stop()  # one at a time
		Sfx.ui(sound(id))

	func _input(event: InputEvent) -> void:
		if _k >= 0 and _k < _ids.size() - 1 and is_visible_in_tree() and event.is_pressed() and not event.is_echo() \
				and (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton):
			_t = lands() + EACH

	func _draw() -> void:
		if _k < 0:
			return
		PixelLetters.say(self, 0.0, 0.0, "New items", Tempest.GOLD)
		if _more > 0 and _k == _ids.size() - 1:
			var more: String = "+%d more" % _more
			PixelLetters.say(self, size.x - PixelLetters.wide(more), 0.0, more, Tempest.CREAM)
		var since: float = _t - lands()
		if since < 0.0 or since > 0.9 or Transition.reduced:
			return
		for k in 22:  # a little dust where it lands, and warm grains that rise from it
			var from := Vector2(fposmod(k * 0.37, 1.0) * size.x, 50.0)
			var up: bool = k % 2 == 0
			var way := Vector2(sin(k * 2.4) * 16.0, -26.0 - 14.0 * fposmod(k * 0.61, 1.0)) * (since if up else sqrt(since) * 0.6)
			draw_rect(Rect2((from + way + Vector2(0.0, 0.0 if up else 30.0 * since * since)).snapped(Vector2(1.5, 1.5)), Vector2(1.5, 1.5)), Color(WARM if up else DUST, 0.75 * (1.0 - since / 0.9)))
