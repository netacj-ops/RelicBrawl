class_name MovesScreen
extends CanvasLayer
## How to play, and every fighter's moves (view/moves_list.gd, made from his moves file): a tab for the rules, then one
## a fighter. On a fighter's page he shows his moves one after the other, and the row of the move he is doing is lit;
## each row has the input as this player has it bound. From the menu (How to play) and the pause panel (Moves, opened
## on the fighter of whoever paused). Arrows or the stick choose a tab, Enter or the pad's right button opens it; Esc,
## the pad's Back or its bottom button go back. Built like the controls screen, on the menu's backdrop.

signal back
signal turned(id: String)  # another page is open: view/main.gd lets the last one's art go

const HOW := ""  # the tab of the rules; the others are fighters' names (content/fighters)
const TIPS := "tips"  # the tab after it: the general tips of content/tips.json (VersusScreen.tips), in two columns
const REST := 24  # frames he stands between two moves
const KEYS_HINT := "Arrows: choose a page      Enter: open      Esc: back"
const PAD_HINT := "D-pad or stick: choose a page      Right button: open      Bottom button: back"
const FIGURE := Vector2(150, 300)  # the room he shows his moves in, his feet at its foot

var page := HOW
var player := 0  # whose bindings the rows name
var _tabs := {}  # page -> its tab
var _body := HBoxContainer.new()
var _keys: Label = _label("", 13, Tempest.GOLD, 0)  # this player's keys or buttons, once above the rows: in every row they wrapped it past the screen
var _figure: FramePlayer = null
var _rows: Array[Dictionary] = []  # the page's rows (MovesList.rows)
var _lit: Array[Label] = []  # each row's input label, lit while he does its move
var _shown: PackedInt32Array = []  # the rows he has a drawing for, in order: the ones he shows
var _t := 0
var _armed: BaseButton = null


## `fighter`: the page to open on, "" = how to play. `who`: the player whose keys or pad the rows name.
func _init(fighter := HOW, who := 0) -> void:
	player = who
	var box: VBoxContainer = Menu.panel(self, "HOW TO PLAY", 30, 0.55, true)
	box.add_theme_constant_override("separation", 6)  # Back stays clear of the hint line
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(tabs)
	for id: String in PackedStringArray([HOW, TIPS]) + Sim.fighter_list():
		var b: Button = Menu.add_button(tabs, "Rules" if id == HOW else ("Tips" if id == TIPS else FighterSelect.shown(id)), show_page.bind(id))
		b.toggle_mode = true
		_tabs[id] = b
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_keys.autowrap_mode = TextServer.AUTOWRAP_OFF
	box.add_child(_keys)
	_body.add_theme_constant_override("separation", 14)
	_body.custom_minimum_size = Vector2(0, FIGURE.y)
	box.add_child(_body)
	var end := HBoxContainer.new()
	end.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(end)
	Menu.add_button(end, "Back", back.emit)
	add_child(Menu.HintBar.new(KEYS_HINT, PAD_HINT))
	show_page(fighter if _tabs.has(fighter) else HOW)
	(_tabs[page] as Button).grab_focus.call_deferred()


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


## Opens `id`'s page: the rules, or a fighter's moves beside him.
func show_page(id: String) -> void:
	page = id
	turned.emit(id)
	for key: String in _tabs:
		(_tabs[key] as Button).set_pressed_no_signal(key == page)
	for old in _body.get_children():
		_body.remove_child(old)
		old.queue_free()
	_figure = null
	_rows.clear()
	_lit.clear()
	_shown.clear()
	_t = 0
	_keys.text = keys_line(player)
	_keys.visible = not page in [HOW, TIPS] and _keys.text != ""
	if page == TIPS:
		var general: Array = VersusScreen.tips().general
		for half in 2:
			var column := VBoxContainer.new()
			column.add_theme_constant_override("separation", 5)
			for n in range(half * ((general.size() + 1) / 2), general.size() if half == 1 else (general.size() + 1) / 2):
				column.add_child(_label(String(general[n]), 14, Tempest.CREAM, 433))
			_body.add_child(column)
		return
	if page == HOW:
		var rules := VBoxContainer.new()
		rules.add_theme_constant_override("separation", 5)
		for line in how_lines(player):
			rules.add_child(_label(line, 14, Tempest.CREAM, 880))
		_body.add_child(rules)
		return
	var room := Control.new()
	room.custom_minimum_size = FIGURE
	_body.add_child(room)
	_figure = FramePlayer.new(page)
	_figure.position = Vector2(FIGURE.x / 2.0, FIGURE.y - 40.0)
	room.add_child(_figure)
	_rows = MovesList.rows(page)
	var column: VBoxContainer = null
	var second := false
	for n in _rows.size():
		var late: bool = _rows[n].action == "special" or _rows[n].move == "grab"
		if column == null or (late and not second):  # two columns: his attacks, then his specials and the grab
			second = column != null
			column = VBoxContainer.new()
			column.add_theme_constant_override("separation", 3)
			_body.add_child(column)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var input: Label = _label(_rows[n].input, 13, Tempest.CREAM, 150)
		row.add_child(input)
		row.add_child(_label(_rows[n].facts, 13, Tempest.MUTED, 220))
		column.add_child(row)
		_lit.append(input)
		if _rows[n].move != "" and _figure.anims.has(_rows[n].move):
			_shown.append(n)
	_show_move()


## "Attack [J]   Smash [K] ...": what player `p` has bound for the actions the rows name; "" with nothing bound.
static func keys_line(p: int) -> String:
	var said := PackedStringArray()
	for action: String in ["attack", "smash", "special", "grab"]:
		var b: String = MovesList.bound(p, action)
		if b != "" and b != "None":
			said.append("%s [%s]" % [Bindings.action_name(action), b])
	return "      ".join(said)


static func _label(text: String, size: int, colour: Color, width: float) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	return l


## [the row he shows now, the frame of its move], from the page's clock: each move in full, then REST frames of his
## idle (row -1). [-1, t] for a fighter with nothing to show.
func showing() -> Array:
	var t: int = _t
	if _shown.is_empty() or _figure == null:
		return [-1, t]
	var total := 0
	for n in _shown:
		total += int(_figure.anims[_rows[n].move].len) + REST
	t = t % total
	for n in _shown:
		var length: int = int(_figure.anims[_rows[n].move].len)
		if t < length:
			return [n, t]
		if t < length + REST:
			return [-1, t - length]
		t -= length + REST
	return [-1, t]


func _show_move() -> void:
	if _figure == null:
		return
	var now: Array = showing()
	if now[0] < 0 or not _figure.play(_rows[now[0]].move, now[1]):
		_figure.play("idle", _t)
	for n in _lit.size():
		_lit[n].add_theme_color_override("font_color", Tempest.GOLD if n == now[0] else Tempest.CREAM)


func _physics_process(_delta: float) -> void:
	_t += 1
	_show_move()


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	var key := event as InputEventKey
	var button := event as InputEventJoypadButton
	if (key != null and key.physical_keycode == KEY_ESCAPE) or (button != null and button.button_index in [JOY_BUTTON_BACK, JOY_BUTTON_A]):
		get_viewport().set_input_as_handled()  # the bottom button is ui_accept too: it must not press the focused tab
		if event.is_pressed() and not event.is_echo():
			Tempest.Sound.play("back")
			back.emit()
		return
	_armed = Menu.pad_confirm(event, get_viewport(), _armed)
