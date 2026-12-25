class_name ReplayScreen
extends Menu.ListScreen
## The saved replays (view/replays.gd), from the Archive: newest first, five to a page, each its fighters over
## its date, stage and length. Enter (or a click) watches the row; Delete, or the pad's top button, asks "Delete this replay?
## Yes / No" and only Yes deletes; Esc or the pad's Back goes back. A file of another build, or a broken one, says so
## in its row and cannot be watched, only deleted.

const EMPTY := "No replays yet. \"Save replay\" on the results of a match keeps one."
const ASK := "Delete this replay?"
const A_PAGE := 5
const NAMED := 2  # a line has room for the players' names up to this many fighters
const YES := Rect2(334, 442, 66, 50)  # on the crimson band, after the question
const NO := Rect2(400, 442, 58, 50)

var rows: Array[Dictionary] = []
var asking := false
var _asked := ""  # the file it is asked for
var _said := ""  # why a row could not be watched
var _yes := _answer("Yes", YES, _delete)
var _no := _answer("No", NO, _fill)


func _init() -> void:
	rows = Replays.list()
	var first: Array = rows.filter(func(r: Dictionary) -> bool: return not r.has("error"))
	super("REPLAYS", first[0].fighters[0] if not first.is_empty() else "gladiator")
	top = 78.0
	pitch = 70.0
	_blade_low = 32.0  # under both rows of words
	mark_y = 434.0
	_canvas.add_child(_yes)
	_canvas.add_child(_no)
	_fill()


## One of the question's two answers: a button as the lines', left and right go between them.
func _answer(text: String, r: Rect2, does: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.self_modulate.a = 0.0
	b.set_meta(CloseView.OWN_LIGHT, true)
	b.position = r.position
	b.size = r.size
	b.visible = false
	b.focus_neighbor_top = ^"."
	b.focus_neighbor_bottom = ^"."
	b.pressed.connect(does)
	b.focus_entered.connect(_canvas.queue_redraw)
	return b


## The rows again, from the files; the focus on the row that was asked for, or on the one now in its place.
func _fill() -> void:
	var at: int = maxi(rows.map(func(r: Dictionary) -> String: return r.path).find(_asked), 0)
	_ask(false)
	_asked = ""
	drop()
	rows = Replays.list()
	pages = PackedInt32Array(range(0, maxi(rows.size(), 1), A_PAGE))
	for r in rows:
		row(Replays.row_text(r), watch.bind(r)).set_meta("path", r.path)
	if rows.is_empty():
		return
	chosen = mini(at, rows.size() - 1)
	if is_inside_tree():
		link()
		band_to(rect_of(chosen), true)
		_focus.call_deferred(chosen)


func _focus(at: int) -> void:
	if at < lines.size():
		lines[at].grab_focus()


func _ask(on: bool) -> void:
	asking = on
	_yes.visible = on
	_no.visible = on
	for b in lines:
		b.focus_mode = Control.FOCUS_NONE if on else Control.FOCUS_ALL
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
	_canvas.queue_redraw()


func who_of(k: int) -> String:
	return "" if rows[k].has("error") else rows[k].fighters[0]


func draw_head(_p: int) -> void:
	if rows.is_empty():
		draw_text(LABEL_X, 110.0, EMPTY, 16, Tempest.CREAM, 540.0)
	elif _said != "":
		draw_text(300.0, 38.0, _said, 13, Tempest.PLAQUE_INK, 320.0)
	else:
		draw_right(620.0, 50.0, "%d of %d" % [rows.size(), Replays.CAP], QUIET)
	if asking:
		draw_cloth("", Callable())
		draw_word(CLOTH, ASK, 28, Tempest.PLAQUE_INK, LABEL_X + 14.0, YES.position.x - 8.0)
		for b: Button in [_yes, _no]:
			var end: float = draw_word(CLOTH, b.text, 28, Tempest.PLAQUE_INK if b.has_focus() else Color("d6b684"), b.position.x + 8.0, b.get_rect().end.x)
			if b.has_focus():
				_canvas.draw_rect(Rect2(b.position.x + 8.0, CLOTH.end.y - 9.0, end - b.position.x - 8.0, 3), Tempest.GOLD)
	elif not rows.is_empty():
		draw_cloth("WATCH", func() -> void: watch(rows[chosen]))


func draw_line(k: int, r: Rect2, on: bool) -> void:
	var said: PackedStringArray = Replays.row_words(rows[k], rows[k].get("fighters", []).size() <= NAMED)
	var half := Vector2(r.size.x, r.size.y / 2.0)
	draw_word(Rect2(r.position + Vector2(0, 2), half), said[0], 24, Tempest.PLAQUE_INK if on else Tempest.CREAM)
	_pixels(LABEL_X, r.position.y + 45.0, said[1], Color("ecd6aa") if on else QUIET)


func hints() -> Array:
	if asking:
		return [["D-pad" if Menu.on_pad else "Left, right", "pick"], [button(JOY_BUTTON_B) if Menu.on_pad else "Enter", "confirm"], [button(JOY_BUTTON_A) if Menu.on_pad else "Esc", "back", _go_back]]
	var out: Array = super()
	if rows.is_empty():
		return [out[-1]]
	out[1][1] = "watch"
	out.insert(2, [button(JOY_BUTTON_Y) if Menu.on_pad else "Delete", "delete", ask])
	return out


## Watches row `r`: its file read whole and checked again; one that cannot be played says why.
func watch(r: Dictionary) -> void:
	var whole: Dictionary = Replays.read(r.path)
	var main: Node = get_parent()
	while main != null and not main.has_method("_restart"):  # over the menu's Archive it is not the game's own child
		main = main.get_parent()
	if whole.has("error") or main == null:
		_said = whole.get("error", Replays.BROKEN)
		_canvas.queue_redraw()
		return
	Replays.watch(main, whole)


## Asks for the chosen row.
func ask() -> void:
	if rows.is_empty():
		return
	_asked = rows[chosen].path
	_ask(true)
	_first = _no
	_no.grab_focus()  # a second press by mistake deletes nothing


func _delete() -> void:
	Replays.delete(_asked)
	_fill()


func _go_back() -> void:
	if asking:
		Tempest.Sound.play("back")
		_fill()
		return
	queue_free()  # also when the screen that opened it does not know it
	super()


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	if (key != null and key.physical_keycode == KEY_DELETE) or (pad != null and pad.button_index == JOY_BUTTON_Y):
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo() and not asking:
			ask()
		return
	super(event)


## Nothing falls through to the fight behind (view/main.gd's keys: Enter would start it again, Esc pause it).
func _unhandled_input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
