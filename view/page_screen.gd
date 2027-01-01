class_name PageScreen
extends Menu.ListScreen
## Another player's page, only to be read: his card, his rank, his numbers, his titles by rarity and those he shows off, his best
## hands and what the two of them have had with each other (from this device). It opens over the online room and the results
## (view/main.gd _look_at); his game tells it when it is asked for (NetGame.ask_page) and everything is checked (Profile.checked_page).

signal befriend  # he is asked to be a friend, or told yes
signal next  # the next one's page is wanted

const RARE_X: PackedFloat32Array = [84, 176, 292, 356, 418]  # where the titles of each rarity are counted
const WAIT := 360  # ticks for his answer

var _name := ""
var _card := {}
var _asked: Callable  # null: no answer yet; {}: he keeps it closed; else the page
var _page: Variant = null
var _more := false
var bond := Callable()  # Callable() -> [words, whether the key does something], where he can be a friend
var _bond := []


## `card`: what the room shows of him; `asked`: see _asked; `more`: there are others to look at.
func _init(name: String, card: Dictionary, asked: Callable, more := false) -> void:
	super("PLAYER", "")
	confirms = false
	_name = name
	_card = card
	_asked = asked
	_more = more
	var shown := PlayerCard.new(card, name, ProfileScreen.CARD.size)
	shown.position = ProfileScreen.CARD.position
	add_child(shown)
	var c: Dictionary = Profile.checked(card)
	stand(c["fighter"])
	if _man != null:
		_man.set_alt(FighterSelect._main().alt_look(c["fighter"], c["alt"]))


func _process(delta: float) -> void:
	super(delta)
	if bond.is_valid() and bond.call() != _bond:
		_bond = bond.call()
		_canvas.queue_redraw()
	if _page == null:
		_page = _asked.call()
		if _page != null or _t > WAIT:
			_canvas.queue_redraw()


func hints() -> Array:
	var out: Array = [["Top button" if Menu.on_pad else "Tab", "next player", next.emit]] if _more else []
	if not _bond.is_empty() and _bond[1]:
		out.append([button(JOY_BUTTON_X) if Menu.on_pad else "F", _bond[0].to_lower(), befriend.emit])
	out.append([button(JOY_BUTTON_A) if Menu.on_pad else "Esc", "back", _go_back])
	return out


## It keeps every press to itself: under it Enter would begin the match.
func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	seen(event)
	clicked(event)
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	if (key == null and pad == null) or (key != null and key.physical_keycode == KEY_F11):
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	if (key != null and key.physical_keycode == KEY_ESCAPE) or (pad != null and pad.button_index in [JOY_BUTTON_BACK, JOY_BUTTON_A]):
		_go_back()
	elif _more and ((key != null and key.physical_keycode == KEY_TAB) or (pad != null and pad.button_index == JOY_BUTTON_Y)):
		next.emit()
	elif not _bond.is_empty() and _bond[1] and ((key != null and key.physical_keycode == KEY_F) or (pad != null and pad.button_index == JOY_BUTTON_X)):
		befriend.emit()


static func _number(on: Menu.ListScreen, x: float, y: float, what: String, n: String) -> void:
	on._carve(x, y, n, 32, Tempest.CREAM)
	on._pixels(x, y + 26.0, what, QUIET)


func draw_head(_p: int) -> void:
	draw_record(self, _card, _page if _page is Dictionary else {})
	if not _page is Dictionary or _page.is_empty():
		_pixels(LABEL_X, 330.0, "The rest of the page is closed" if _page is Dictionary else "No answer" if _t > WAIT else "Asking for the page", CALM)
	else:
		_hands()
	if not _bond.is_empty() and not _bond[1]:
		draw_right(VALUE_END, 458.0, _bond[0], Tempest.GOLD)
	var had: Dictionary = Profile.look(Profile.name_of())["career"]["rivals"].get(_name, {})
	if not had.is_empty():
		_pixels(LABEL_X, 458.0, "You against %s: %d won, %d lost" % [_name, had["won"], had["lost"]], Tempest.PLAQUE_INK)


## The numbers under a card, on `on`: his own page (view/profile_screen.gd) has the same. `page`: Profile.page's, {}: closed.
static func draw_record(on: Menu.ListScreen, card: Dictionary, page: Dictionary) -> void:
	var c: Dictionary = Profile.checked(card)
	var share := "%d%%" % roundi(100.0 * c["wins"] / c["matches"]) if c["matches"] > 0 else "-"
	_number(on, LABEL_X, 212.0, "wins", str(c["wins"]))
	_number(on, LABEL_X + 150.0, 212.0, "win share", share)
	_number(on, LABEL_X + 320.0, 212.0, "KOs", str(c["kos"]))
	if not page.is_empty():
		_number(on, LABEL_X + 450.0, 212.0, "best streak", str(page["streak"]))
	if card.get("mmr") is int:
		Rank.draw(on._canvas, Rank.of(card["mmr"]), Rank.SMALL, Vector2(LABEL_X + 14.0, 276.0))
		on._pixels(on._carve(LABEL_X + 42.0, 276.0, Rank.name_of(card["mmr"]), 26, Tempest.PLAQUE_INK) + 20.0, 277.0, "MMR %d" % card["mmr"], Tempest.CREAM)
		if not page.is_empty() and page["duels"] + page["duels_lost"] > 0:
			on.draw_right(VALUE_END, 277.0, "duels %d won, %d lost" % [page["duels"], page["duels_lost"]], QUIET)
	if page.is_empty():
		return
	on._pixels(LABEL_X, 314.0, "Titles", CALM)
	for r in Rarity.NAMES.size():
		on._pixels(LABEL_X + RARE_X[r], 314.0, str(page["titles"][r]), Rarity.INKS[r])
		on._pixels(LABEL_X + RARE_X[r], 332.0, Rarity.NAMES[r], Color(Rarity.INKS[r], 0.7))
	var x: float = LABEL_X
	for id: String in page["show"]:
		x = Rarity.say(on._canvas, x, 362.0, Records.title_of(id), Rarity.of(id)) + 26.0


## The four fighters he is best with.
func _hands() -> void:
	var best: Array = _page["marks"].keys()
	best.sort_custom(func(a: String, b: String) -> bool: return _page["marks"][a] > _page["marks"][b])
	for i in mini(best.size(), 4):
		var at := Vector2(LABEL_X + (i % 2) * 290.0, 396.0 + (i / 2) * 26.0)
		_pixels(at.x, at.y, FighterSelect.shown(best[i]), Tempest.CREAM)
		draw_marks(_canvas, Vector2(at.x + 170.0, at.y), _page["marks"][best[i]])


## A fighter's mastery: a strap of leather with five places, `n` of them burned in.
static func draw_marks(on: CanvasItem, at: Vector2, n: int, dot := 1.5) -> void:
	var from: Vector2 = (at - Vector2(0, 5.0 * dot)).round()
	on.draw_rect(Rect2(from, Vector2(56, 10) * dot), Color("33211a"))
	for x in range(1, 55, 4):
		for y: float in [1.0, 8.0]:
			on.draw_rect(Rect2(from + Vector2(x, y) * dot, Vector2(2, 1) * dot), Color("6d4a30"))
	for k in Records.MARKS.size():
		var mid: Vector2 = from + Vector2(6 + k * 11, 5) * dot
		for p: Vector2 in [Vector2(0, -3), Vector2(-1, -2), Vector2(1, -2), Vector2(-2, -1), Vector2(2, -1), Vector2(-3, 0), Vector2(3, 0), Vector2(-2, 1), Vector2(2, 1), Vector2(-1, 2), Vector2(1, 2), Vector2(0, 0)]:
			on.draw_rect(Rect2(mid + p * dot, Vector2.ONE * dot), (Color("f0a04a") if p.y < 0.0 else Color("c8692c")) if k < n else Color("1d1210"))
