class_name TopScreen
extends Menu.ListScreen
## The world's hundred best Squires (view/squire_climb.gd), ten a page, with the player's own marked, and under them his place wherever it is.

const A_PAGE := 10
const COLUMNS := {"Level": 424.0, "Rating": 496.0, "Won": 552.0, "Lost": 608.0}  # where each ends
const OWN_Y := 440.0

var _n: SquireClimb = SquireClimb.now


func _init() -> void:
	super("THE WORLD'S BEST", "")
	confirms = false
	top = 108.0
	pitch = 30.0
	if _n != null:
		_n.told.connect(_fill)
		_n.top()


func _fill() -> void:
	_canvas.queue_redraw()
	if _n.best.is_empty() or not lines.is_empty():
		return
	var own := 0
	pages.clear()
	for k in _n.best.size():
		if k % A_PAGE == 0:
			pages.append(k)
		if _n.best[k].id == _n.me.id:
			own = k
		var b := row(str(k + 1))
		for look: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(look, StyleBoxEmpty.new())  # nobody sees it, and its margins are taller than the line
	link()
	lines[own].grab_focus()


func step_line(k: int, d: int) -> bool:
	if pages.size() > 1:
		Tempest.Sound.play("move")
		_turn_to(posmod(page_of(k) + d, pages.size()))
	return true


func who_of(k: int) -> String:
	return _n.best[k].fighter


func draw_head(_p: int) -> void:
	if lines.is_empty():
		_pixels(LABEL_X, 112.0, SquireClimb.AWAY if _n == null else _n.said if _n.said != "" else "...", Tempest.CREAM)
		return
	for of: String in COLUMNS:
		draw_right(COLUMNS[of], 92.0, of, QUIET)
	_pixels(LABEL_X, OWN_Y, "Your place: %d of %d      Rating %d" % [_n.me.place, _n.all, _n.me.rating], Tempest.GOLD)


func draw_line(k: int, r: Rect2, on: bool) -> void:
	var f: Dictionary = _n.best[k]
	var y: float = r.get_center().y
	var own: bool = f.id == _n.me.id
	var ink: Color = Tempest.GOLD if own else Tempest.PLAQUE_INK if on else Tempest.CREAM
	draw_right(LABEL_X + 30.0, y, str(f.place), ink)
	_pixels(LABEL_X + 44.0, y, "You" if own else f.name if f.name != "" else "The tower" if f.id < 0 else "New player", ink)
	_pixels(LABEL_X + 178.0, y, FighterSelect.shown(f.fighter), ink if own or on else QUIET)
	for pair: Array in [["Level", f.level], ["Rating", f.rating], ["Won", f.won], ["Lost", f.lost]]:
		draw_right(COLUMNS[pair[0]], y, str(pair[1]), ink)
