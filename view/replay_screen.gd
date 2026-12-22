class_name ReplayScreen
extends CanvasLayer
## The saved replays (view/replays.gd), from the Archive: a plain list, newest first, a row each of date, fighters,
## stage and length. Enter (or a click) watches the row; Delete, or the pad's top button, asks "Delete this replay?
## Yes / No" and only Yes deletes; Esc or the pad's Back goes back. A file of another build, or a broken one, says so
## in its row and cannot be watched, only deleted.

signal back

const EMPTY := "No replays yet. \"Save replay\" on the results of a match keeps one."
const ASK := "Delete this replay?"
const KEYS_HINT := "Up, Down: choose      Enter: watch      Delete: delete      Esc: back"
const PAD_HINT := "D-pad or stick: choose      Right button: watch      Top button: delete      Back: back"

var rows: Array[Dictionary] = []
var _list := VBoxContainer.new()
var _note := Label.new()
var _ask := HBoxContainer.new()  # "Delete this replay?  Yes / No", shown while it is asked
var _end := HBoxContainer.new()  # Delete and Back: the question takes their place
var _asked := ""  # the file it is asked for
var _leave: Button
var _armed: BaseButton = null


func _init() -> void:
	var box: VBoxContainer = Menu.panel(self, "REPLAYS", 30, 0.55, true)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.add_theme_color_override("font_color", Tempest.MUTED)
	box.add_child(_note)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(760, 300)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	box.add_child(scroll)
	_ask.alignment = BoxContainer.ALIGNMENT_CENTER
	var words := Label.new()
	words.text = ASK + "  "
	_ask.add_child(words)
	Menu.add_button(_ask, "Yes", _delete)
	Menu.add_button(_ask, "No", _fill)
	box.add_child(_ask)
	_end.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_end)
	Menu.add_button(_end, "Delete", ask)
	_leave = Menu.add_button(_end, "Back", _back)
	add_child(Menu.HintBar.new(KEYS_HINT, PAD_HINT))
	_fill()


## The rows again, from the files; the focus on the row that was asked for, or on the one now in its place.
func _fill() -> void:
	var at: int = maxi(rows.map(func(r: Dictionary) -> String: return r.path).find(_asked), 0)
	_asked = ""
	_ask.visible = false
	_end.visible = true
	for old in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	rows = Replays.list()
	_note.text = EMPTY if rows.is_empty() else "%d of %d" % [rows.size(), Replays.CAP]
	for r in rows:
		var b: Button = Menu.add_button(_list, Replays.row_text(r), watch.bind(r))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.set_meta("path", r.path)
	_focus.call_deferred(at)


func _focus(at: int) -> void:
	(_leave if rows.is_empty() else _list.get_child(mini(at, rows.size() - 1)) as Button).grab_focus()


## Watches row `r`: its file read whole and checked again; one that cannot be played says why.
func watch(r: Dictionary) -> void:
	var whole: Dictionary = Replays.read(r.path)
	var main: Node = get_parent()
	while main != null and not main.has_method("_restart"):  # over the menu's Archive it is not the game's own child
		main = main.get_parent()
	if whole.has("error") or main == null:
		_note.text = whole.get("error", Replays.BROKEN)
		return
	Replays.watch(main, whole)


## Asks for the focused row (the Delete button: the row the focus was last on).
func ask() -> void:
	var focus: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if focus != null and focus.has_meta("path"):
		_asked = focus.get_meta("path")
	if _asked == "":
		return
	_ask.visible = true
	_end.visible = false
	(_ask.get_child(2) as Button).grab_focus()  # No: a second press by mistake deletes nothing


func _delete() -> void:
	Replays.delete(_asked)
	_fill()


func _back() -> void:
	queue_free()  # also when the screen that opened it does not know it
	back.emit()


func _input(event: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	var focus: Control = get_viewport().gui_get_focus_owner()
	if focus != null and focus.has_meta("path"):
		_asked = focus.get_meta("path") if not _ask.visible else _asked  # the Delete button takes the focus away
	if (key != null and key.physical_keycode == KEY_ESCAPE) or (pad != null and pad.button_index in [JOY_BUTTON_BACK, JOY_BUTTON_A]):
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo():
			Tempest.Sound.play("back")
			if _ask.visible:
				_fill()
			else:
				_back()
		return
	if (key != null and key.physical_keycode == KEY_DELETE) or (pad != null and pad.button_index == JOY_BUTTON_Y):
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo() and not _ask.visible:
			ask()
		return
	var first: Button = (_ask.get_child(2) if _ask.visible else _leave if rows.is_empty() else _list.get_child(0)) as Button
	if Menu.refocus(event, get_viewport(), first):
		return
	Menu.wasd(event, get_viewport())
	_armed = Menu.pad_confirm(event, get_viewport(), _armed)


## Nothing falls through to the fight behind (view/main.gd's keys: Enter would start it again, Esc pause it).
func _unhandled_input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
