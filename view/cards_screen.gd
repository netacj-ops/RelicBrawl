class_name CardsScreen
extends Menu.ListScreen
## Every player card (view/profile.gd CARDS) as a strip of its cloth, four a page: what it takes, how rare it is, how far he is. One
## not won yet hangs in the dark. Confirm on a won one shows it from now on.

const A_PAGE := 4
const STRIP := Vector2(560, 60)
const DARK := Color(0.42, 0.4, 0.42)

var _ids: PackedStringArray = Profile.FREE.duplicate()
var _feat := {}  # card -> the feat that gives it
var _strips: Array[PlayerCard] = []


func _init() -> void:
	super("CARDS", "huscarl")
	top = 84.0
	pitch = 100.0
	for f in Records.feats():
		if f.has("card"):
			_ids.append(f["card"])
			_feat[f["card"]] = f
	pages.clear()
	for k in _ids.size():
		if k % A_PAGE == 0:
			pages.append(k)
		row(Profile.CARDS[_ids[k]][0], _wear.bind(k))


func _ready() -> void:
	super()
	_hang_up()


func _has(k: int) -> bool:
	return not _feat.has(_ids[k]) or Records.done(_feat[_ids[k]]["id"])


func _worn() -> String:
	return Profile.card(Profile.name_of(), Ladder.roster()[0])["card"]


func _wear(k: int) -> void:
	Tempest.Sound.play("click" if _has(k) else "back")
	if _has(k):
		Profile.put(Profile.name_of(), "card", _ids[k])
		_canvas.queue_redraw()


func step_line(k: int, d: int) -> bool:
	Tempest.Sound.play("move")
	_turn_to(posmod(page_of(k) + d, pages.size()))
	return true


func _choose(k: int) -> void:
	var was: int = page_of(chosen)
	super(k)
	if page_of(k) != was:
		_hang_up()


## The page's strips.
func _hang_up() -> void:
	for s in _strips:
		s.queue_free()
	_strips.clear()
	var from: int = pages[page_of(chosen)]
	for k in range(from, mini(from + A_PAGE, _ids.size())):
		var s := PlayerCard.new({"card": _ids[k]}, Profile.CARDS[_ids[k]][0], STRIP, Color.TRANSPARENT, false)
		s._words.clear()
		s.position = Vector2(LABEL_X, rect_of(k).position.y)
		s.modulate = Color.WHITE if _has(k) else DARK
		add_child(s)
		_strips.append(s)


func hints() -> Array:
	var out: Array = super()
	if not Menu.on_pad:
		out.insert(1, ["Left, right", "page"])
	return out


func draw_line(k: int, r: Rect2, on: bool) -> void:
	var y: float = r.position.y + STRIP.y + 13.0
	var rare: int = _feat[_ids[k]]["rarity"] if _feat.has(_ids[k]) else 0
	var end: float = _pixels(LABEL_X, y, _feat[_ids[k]]["words"] if _feat.has(_ids[k]) else "Yours from the start", Tempest.CREAM if on or _has(k) else QUIET)
	_pixels(end + 18.0, y, Rarity.NAMES[rare], Rarity.INKS[rare])
	var far := "worn" if _ids[k] == _worn() else "won"
	if not _has(k):
		var f: Dictionary = _feat[_ids[k]]
		far = "%d of %d" % [mini(Records.value(f["record"]), int(f["number"])), int(f["number"])]
	draw_right(LABEL_X + STRIP.x, y, far, Tempest.PLAQUE_INK if _has(k) else QUIET)
