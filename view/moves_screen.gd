class_name MovesScreen
extends Menu.ListScreen
## How to play, and every fighter's moves (view/moves_list.gd, made from his moves file): the rules, the tips, then each
## fighter, turned with left and right. On a fighter's pages up and down pick a move, and he shows that one again and
## again; under the lines stands what else it does, and what this player has bound. From the menu (How to play) and the
## pause (Moves, opened on the fighter of whoever paused). Esc, the pad's Back or its bottom button go back.

signal turned(id: String)  # another page is open: view/main.gd lets the last one's art go

const HOW := ""  # the page of the rules; the others are fighters' names (content/fighters)
const TIPS := "tips"  # the page after it: the general tips of content/tips.json (VersusScreen.tips)
const REST := 24  # frames he stands before he shows the move again
const WORDS := 850.0  # how wide the rules and tips run
const WORD_SIZE := 16

var page := HOW
var player := 0  # whose bindings the rows name
var tabs: PackedStringArray = PackedStringArray([HOW, TIPS]) + Sim.fighter_list()
var _rows: Array[Dictionary] = []  # the page's rows (MovesList.rows)
var _since := 0.0  # _t when the chosen move was first shown


## `fighter`: the page to open on, "" = how to play. `who`: the player whose keys or pad the rows name.
func _init(fighter := HOW, who := 0) -> void:
	super("HOW TO PLAY", "", true, 760.0)
	player = who
	pitch = 44.0
	show_page(fighter if fighter in tabs else HOW)


## The rules in a few lines, with this player's own keys or buttons in them.
static func how_lines(p: int) -> PackedStringArray:
	var k := func(action: String) -> String:
		var b: String = MovesList.bound(p, action)
		return " (%s)" % b if b != "" and b != "None" else ""
	return PackedStringArray([
		"Knock the others off the stage. Every blow raises a fighter's damage, the % at the foot of the screen: the higher it is, the further he flies.",
		"A fighter who leaves the screen loses a stock. The last one with stocks wins; with a time limit, whoever has the most stocks, then the least damage.",
		"Move%s. Jump%s, and once more in the air." % [k.call("move"), k.call("jump")],
		"Attack%s: quick blows; hold a direction for another one, on the ground or in the air." % k.call("attack"),
		"Smash%s: slow and strong, the blow that ends a stock. Hold it to charge." % k.call("smash"),
		"Special%s: a fighter's own moves, one a direction. Not every fighter has them: see his page." % k.call("special"),
		"Shield%s: it shrinks as it is held or hit, and a worn-out one breaks. Let go just before a blow to parry it. A direction with it dodges." % k.call("shield"),
		"Grab%s goes through a shield; then a direction throws." % k.call("grab"),
		"Knocked off the stage: jump back, and hold toward a ledge to catch it.",
		"The menu's Training has a dummy that stands still, to try all of this on.",
	])


## Opens `id`'s page: the rules, the tips, or a fighter's moves beside him.
func show_page(id: String) -> void:
	page = id
	turned.emit(id)
	drop()
	_rows.clear()
	pages = PackedInt32Array([0])
	stand("" if id in [HOW, TIPS] else id)
	if not id in [HOW, TIPS]:
		_rows = MovesList.rows(id)
	for k in _rows.size():  # on the ground, in the air, then his specials and the grab
		row(_rows[k].input)
		var part: int = _part(k)
		if part > 0 and part != _part(k - 1):
			pages.append(k)
	_since = _t
	if is_inside_tree():
		link()
		if lines.is_empty():
			get_viewport().gui_release_focus()
		else:
			band_to(rect_of(0), true)
			lines[0].grab_focus.call_deferred()


func _part(k: int) -> int:
	return 2 if _rows[k].action in ["special", "grab"] else int(_rows[k].input.contains("air"))


## The page `d` further, round and round.
func turn(d: int) -> void:
	Tempest.Sound.play("move")
	show_page(tabs[posmod(tabs.find(page) + d, tabs.size())])


func _choose(k: int) -> void:
	super(k)
	_since = _t


static func page_name(id: String) -> String:
	return "Rules" if id == HOW else ("Tips" if id == TIPS else FighterSelect.shown(id))


## A row's words apart: [its damage, "" for none; the frame it hits on; the rest].
static func facts_of(row_facts: String) -> PackedStringArray:
	var out := PackedStringArray(["", "", ""])
	var rest := PackedStringArray()
	for part in row_facts.split(MovesList.BETWEEN, false):
		if out[0] == "" and part.ends_with("%") and part.trim_prefix("up to ").trim_suffix("%").is_valid_float():
			out[0] = part
		elif out[1] == "" and part.begins_with("frame "):
			out[1] = part
		else:
			rest.append(part)
	out[2] = MovesList.BETWEEN.join(rest)
	return out


func draw_head(p: int) -> void:
	var x: float = LABEL_X + _wide(title, 36) + 66.0
	var name: String = page_name(page)
	var end: float = _carve(x, 49.0, name, 28, Tempest.PLAQUE_INK)
	for a: Array in [[x - 24.0, -1], [end + 24.0, 1]]:
		_chevron(Vector2(a[0], 48), a[1])
		_spots.append([Rect2(a[0] - 14.0, 30, 28, 36), turn.bind(a[1])])
	if _rows.is_empty():
		var y := 86.0
		var tips: bool = page == TIPS
		for text: String in (VersusScreen.tips().general if tips else Array(how_lines(player))):
			y += draw_text(LABEL_X, y, text, WORD_SIZE, Tempest.CREAM, WORDS) + (4.0 if tips else 9.0)
		return
	var last: int = (pages[p + 1] if p + 1 < pages.size() else lines.size()) - 1
	var more: String = facts_of(_rows[chosen].facts)[2]
	if more != "":
		draw_text(LABEL_X, minf(rect_of(last).end.y + 8.0, 430.0), more.left(1).to_upper() + more.substr(1), 14, Tempest.PLAQUE_INK, 580.0)
	draw_text(LABEL_X, 460.0, keys_line(player), 13, Tempest.CREAM, 600.0)


func draw_line(k: int, r: Rect2, on: bool) -> void:
	var y: float = r.get_center().y
	var quiet: Color = Tempest.PLAQUE_INK if on else QUIET
	var facts: PackedStringArray = facts_of(_rows[k].facts)
	_pixels(LABEL_X, y, lines[k].text, Tempest.PLAQUE_INK if on else QUIET)
	if facts[0].begins_with("up to "):
		_pixels(292.0, y, "up to", quiet)
	if facts[0] != "":
		_carve(366.0, y, facts[0].trim_prefix("up to "), 24, Tempest.PLAQUE_INK if on else Tempest.CREAM)
	_pixels(460.0, y, facts[1], quiet)


func hints() -> Array:
	var out: Array = [["Left, right", "page"], [button(JOY_BUTTON_A) if Menu.on_pad else "Esc", "back", _go_back]]
	return out if _rows.is_empty() else [["Up, down", "move"]] + out


## "Attack [J]   Smash [K] ...": what player `p` has bound for the actions the rows name; "" with nothing bound.
static func keys_line(p: int) -> String:
	var said := PackedStringArray()
	for action: String in ["attack", "smash", "special", "grab"]:
		var b: String = MovesList.bound(p, action)
		if b != "" and b != "None":
			said.append("%s [%s]" % [Bindings.action_name(action), b])
	return "      ".join(said)


## [the row he shows now, the frame of its move]: the chosen move in full, then REST frames of his idle (row -1).
## [-1, t] with nothing to show.
func showing() -> Array:
	var t: int = int(_t - _since)
	if _man == null or chosen >= _rows.size() or not _man.anims.has(_rows[chosen].move):
		return [-1, t]
	var length: int = int(_man.anims[_rows[chosen].move].len)
	t %= length + REST
	return [chosen, t] if t < length else [-1, t - length]


func _pose(t: int) -> void:
	var now: Array = showing()
	if now[0] < 0 or not _man.play(_rows[now[0]].move, now[1]):
		super(t)


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	var d: int = side(event)
	if d == 0:
		super(event)
		return
	seen(event)
	get_viewport().set_input_as_handled()
	turn(d)
