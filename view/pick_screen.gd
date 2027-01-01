class_name PickScreen
extends ProfileScreen
## All titles, or all cards, to put on (view/manage_screen.gd): what he has first, then what is still to win, dim, with what it takes
## and how far he is. His card over them shows the one he is on. Tab turns the rarity shown, left and right the pages. Confirm puts
## one on; on the title worn it puts it among the three his page shows off, or takes it away again.

const STRIP := Vector2(560, 56)
const DARK := Color(0.42, 0.4, 0.42)
const ALL := -1
const KIND_Y := 200.0
const WORDS_Y := 444.0  # of the chosen title

var _part: String  # "title" or "card"
var _all: Array[Dictionary] = []  # {to: what the profile keeps, name, words, rare, own, far, new}
var _list: Array[Dictionary] = []  # those of the rarity shown
var _kinds: Array[int] = [ALL]
var _kind := ALL
var _strips: Array[PlayerCard] = []


func _init(part: String) -> void:
	_part = part
	for id: String in (Profile.FREE if part == "card" else PackedStringArray([""])):
		_all.append({to = id, name = Profile.CARDS[id][0] if id != "" else "No title", words = "Yours from the start" if id != "" else "", rare = 0, own = true, far = "", new = false})
	var news: Array = Profile.news(part)
	for own: bool in [true, false]:
		for f in Records.feats():
			if f.has(part) and Records.done(f["id"]) == own:
				_all.append({to = f["id"] if part == "title" else f["card"], name = Records.gives(f["id"]), words = f["words"], rare = f["rarity"], own = own,
					far = "" if own else RecordsScreen.step_of(f, Records.value(f["record"])), new = f["id"] in news})
	for r in Rarity.NAMES.size():
		if _all.any(func(one: Dictionary) -> bool: return one.rare == r and one.to != ""):
			_kinds.append(r)
	super("TITLES" if part == "title" else "CARDS")
	if not news.is_empty():  # looked at
		Profile.put(name_now, "looked", Profile.look(name_now)["looked"].merged({part: Records.read()["feats"].size()}, true))


func _ready() -> void:
	super()
	_hang_up()


func _rows() -> void:
	top = 222.0 if _part == "title" else 227.0
	pitch = 34.0 if _part == "title" else 124.0
	var a_page: int = 6 if _part == "title" else 2
	_list = _all.filter(func(one: Dictionary) -> bool: return _kind == ALL or (one.rare == _kind and one.to != ""))
	for one in _list:
		row(one.name, _wear.bind(lines.size()))
	pages = PackedInt32Array(range(0, lines.size(), a_page))
	chosen = maxi(_list.find_custom(func(one: Dictionary) -> bool: return one.to == _worn()), 0)


## Under a card's words, not through them.
func _blade_y(r: Rect2) -> float:
	return super(r) if _part == "title" else r.position.y + STRIP.y + 32.0


func _worn() -> String:
	var p: Dictionary = Profile.look(Profile.name_of())
	return Profile.card(Profile.name_of(), Ladder.roster()[0])[_part] if _part == "card" else p["title"]


func _show_kind(r: int) -> void:
	_kind = r
	drop()
	_rows()
	link()
	lines[chosen].grab_focus()
	_hang_up()


func _tab_word() -> String:
	return "rarity"


func _tab() -> void:
	_show_kind(_kinds[(_kinds.find(_kind) + 1) % _kinds.size()])


func _wear(k: int) -> void:
	var one: Dictionary = _list[k]
	Tempest.Sound.play("click" if one.own else "back")
	if not one.own:
		return
	if _part == "title" and one.to != "" and one.to == _worn():
		var shown: Array = Profile.look(name_now)["shown"].duplicate()
		if one.to in shown:
			shown.erase(one.to)
		else:
			shown = (shown + [one.to]).slice(-Profile.SHOWN)
		Profile.put(name_now, "shown", shown)
	else:
		Profile.put(name_now, _part, one.to)
	_read()


## With the one he is on, if it is his.
func _shown_card() -> Dictionary:
	var card: Dictionary = super()
	if chosen < _list.size() and _list[chosen].own:
		card[_part] = _list[chosen].to
	return card


func step_line(k: int, d: int) -> bool:
	Tempest.Sound.play("move")
	_turn_to(posmod(page_of(k) + d, pages.size()))
	return true


func _choose(k: int) -> void:
	var was: int = page_of(chosen)
	super(k)
	_read()
	if page_of(k) != was:
		_hang_up()


## The page's cards as strips of their cloth; one still to win hangs in the dark.
func _hang_up() -> void:
	for s in _strips:
		s.queue_free()
	_strips.clear()
	if _part == "title":
		return
	var from: int = pages[page_of(chosen)]
	for k in range(from, mini(from + 2, _list.size())):
		var s := PlayerCard.new({"card": _list[k].to}, _list[k].name, STRIP, Color.TRANSPARENT, false)
		s._words.clear()
		s.position = Vector2(LABEL_X, rect_of(k).position.y)
		s.modulate = Color.WHITE if _list[k].own else DARK
		add_child(s)
		_strips.append(s)


func hints() -> Array:
	var out: Array = super()
	if not Menu.on_pad:
		out.insert(1, ["Left, right", "page"])
	return out


func draw_head(_p: int) -> void:
	var x: float = LABEL_X
	for r in _kinds:
		var ink: Color = Tempest.CREAM if r == ALL else Rarity.INKS[r]
		var end: float = _pixels(x, KIND_Y, "All" if r == ALL else Rarity.NAMES[r], ink if r == _kind else Color(ink, 0.55))
		if r == _kind:
			_canvas.draw_rect(Rect2(x, KIND_Y + 9.0, end - x, 1), ink)
		_spots.append([Rect2(x - 8.0, KIND_Y - 12.0, end - x + 16.0, 24), _show_kind.bind(r)])
		x = end + 22.0
	var some: Array = _list.filter(func(one: Dictionary) -> bool: return one.to != "")
	draw_right(VALUE_END, KIND_Y, "%d of %d" % [some.filter(func(one: Dictionary) -> bool: return one.own).size(), some.size()], Tempest.CREAM)
	if _part == "title":
		var one: Dictionary = _list[chosen]
		_pixels(LABEL_X, WORDS_Y, one.words, Tempest.CREAM)
		if one.to != "" and one.to == _worn():
			_pixels(LABEL_X, WORDS_Y + 23.0, "Once more: on your page or off it", CALM)


func draw_line(k: int, r: Rect2, on: bool) -> void:
	var one: Dictionary = _list[k]
	var ink: Color = Rarity.INKS[one.rare] if one.own else Tempest.CREAM if on else QUIET
	var far: String = one.far
	if one.own:
		var shown: bool = one.to in Profile.look(name_now)["shown"]
		far = ("worn, shown" if shown else "worn") if one.to == _worn() else "shown" if shown else ""
	var y: float = r.get_center().y
	if _part == "card":
		y = r.position.y + STRIP.y + 15.0
		var end: float = _pixels(LABEL_X, y, one.words, Tempest.CREAM if on or one.own else QUIET)
		end = _pixels(end + 18.0, y, Rarity.NAMES[one.rare], Rarity.INKS[one.rare])
		if one.new:
			_pixels(end + 18.0, y, "new", Tempest.GOLD)
	else:
		var end: float = _pixels(LABEL_X, y, one.name, ink if one.own else Color(ink, 0.75))
		if one.new:
			_pixels(end + 14.0, y, "new", Tempest.GOLD)
		if one.to != "":
			_pixels(330.0, y, Rarity.NAMES[one.rare], Color(Rarity.INKS[one.rare], 1.0 if one.own else 0.6))
	draw_right(VALUE_END, y, far, Tempest.PLAQUE_INK if one.own else QUIET)
