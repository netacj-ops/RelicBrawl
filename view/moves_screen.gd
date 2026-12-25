class_name MovesScreen
extends Menu.ListScreen
## How to play, and every fighter's moves (view/moves_list.gd, made from his moves file): the rules, the buttons, the tips, then each
## fighter, turned with left and right. On a fighter's pages up and down pick a move, and he shows that one again and
## again; under the lines stands what else it does, and what this player has bound. From the menu (How to play) and the
## pause (Moves, opened on the fighter of whoever paused). Esc, the pad's Back or its bottom button go back.

signal turned(id: String)  # another page is open: view/main.gd lets the last one's art go

const HOW := ""  # the page of the rules; the others are fighters' names (content/fighters)
const BUTTONS := "buttons"
const TIPS := "tips"  # the pages after them: the general tips of content/tips.json (VersusScreen.tips), A_PAGE each
const MORE := "tips2"
const PLAIN: PackedStringArray = [HOW, BUTTONS, TIPS, MORE]
const A_PAGE := 8
const TOP := 104.0  # the first of a page's rows, and their step
const STEP := 48.0
const RULES := [["Goal", "Knock the others off the stage"], ["Damage", "Every blow raises it. The higher, the further you fly"],
	["Stocks", "Leave the screen and you lose one. The last one left wins"], ["Time", "At its end the most stocks win, then the least damage"],
	["Ledge", "Knocked off? Jump back and hold toward the edge"], ["Specials", "Each fighter's own. The pages to the right show them"],
	["Training", "A dummy that stands still, to try all of this on"]]
const DEEDS := [["move", "Run left and right, and down to crouch"], ["jump", "And once more in the air"], ["attack", "Quick blows. A direction gives another one"],
	["smash", "Slow and strong. Hold it to charge"], ["special", "A fighter's own moves, one a direction"],
	["shield", "Let go just before a blow to parry"], ["", "Shield and a direction"], ["grab", "Goes through a shield. Then throw with a direction"]]
const GOLDEN: PackedStringArray = ["down", "jump", "shield", "parry", "crouch", "dodge", "dodges", "grab", "smash", "ledge", "damage", "launched", "chip", "weaker"]  # a tip's key words
const REST := 24  # frames he stands before he shows the move again

var page := HOW
var player := 0  # whose bindings the rows name
var tabs: PackedStringArray = PLAIN + Sim.fighter_list()
var _rows: Array[Dictionary] = []  # the page's rows (MovesList.rows)
var _since := 0.0  # _t when the chosen move was first shown


## `fighter`: the page to open on, "" = how to play. `who`: the player whose keys or pad the rows name.
func _init(fighter := HOW, who := 0) -> void:
	super("HOW TO PLAY", "", true, 760.0)
	player = who
	pitch = 42.0
	show_page(fighter if fighter in tabs else HOW)


## The tips of page `id`.
static func tips_of(id: String) -> Array:
	var all: Array = VersusScreen.tips().general
	return all.slice(0, A_PAGE) if id == TIPS else all.slice(A_PAGE, 2 * A_PAGE)


## Opens `id`'s page: the rules, the tips, or a fighter's moves beside him.
func show_page(id: String) -> void:
	page = id
	turned.emit(id)
	drop()
	_rows.clear()
	pages = PackedInt32Array([0])
	stand("" if id in PLAIN else id)
	if not id in PLAIN:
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
	return {HOW: "Rules", BUTTONS: "Buttons", TIPS: "Tips", MORE: "More tips"}.get(id, FighterSelect.shown(id))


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
		_draw_plain()
		return
	var last: int = (pages[p + 1] if p + 1 < pages.size() else lines.size()) - 1
	var more: String = facts_of(_rows[chosen].facts)[2]
	if more != "":
		draw_text(LABEL_X, minf(rect_of(last).end.y + 16.0, 426.0), more, Tempest.PLAQUE_INK, 600.0)
	var at: float = LABEL_X
	for action: String in ["attack", "smash", "special", "grab"]:
		at = _draw_keys(at, 464.0, action, 1)
		at = _pixels(at + 2.0, 464.0, Bindings.action_name(action), QUIET) + 16.0


## The rules, what the buttons do, or the tips: a gold word, the button's sign and few words a row.
func _draw_plain() -> void:
	var y := TOP
	if page == HOW or page == BUTTONS:
		for r: Array in (RULES if page == HOW else DEEDS):
			var word: String = r[0]
			if page == BUTTONS:
				word = {"": "Dodge", "move": "Move"}.get(r[0], str(r[0]).capitalize())
				_draw_keys(196.0, y, "shield" if r[0] == "" else r[0])
			_carve(LABEL_X, y, word, 25, Tempest.PLAQUE_INK)
			_pixels(232.0 if page == HOW else 380.0, y, r[1], Tempest.CREAM)
			y += STEP
		return
	for tip: String in tips_of(page):
		var x: float = LABEL_X
		for word in tip.split(" "):
			x = _pixels(x, y, word, Tempest.PLAQUE_INK if word.to_lower().rstrip(".,?") in GOLDEN else Tempest.CREAM) + 7.5
		y += STEP


## The signs of what player `player` has bound for `action`, `most` of them; returns where the next thing goes.
func _draw_keys(x: float, y: float, action: String, most := 2) -> float:
	var said: String = MovesList.bound(player, action)
	if said == "" or said == "None":
		return x
	for b in said.split(" " if action == "move" and not said.contains("stick") else " / ").slice(0, most):
		x = PixelLetters.sign(_canvas, x, y, b) + 6.0
	return x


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
