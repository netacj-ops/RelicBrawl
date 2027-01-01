class_name AccountScreen
extends Menu.ListScreen
## The account (net/account.gd), over view/manage_screen.gd, on line `at`: what it is, its written code, another device's code, and the way to have all of it deleted.

const VALUE_X := 300.0
const HIDE := "shown only when asked for"
const WHAT := "Your wins, titles, cards and colours are kept on our server too, under a key that only this device has. No name and no address is asked for."
const KEEP := "Write the code down. With it you get all of this back on any device. Whoever has it has your account, so show it to nobody."

var _account: Account
var _shown := false
var _sure := false  # Delete was pressed once
var _edit: LineEdit = null


func _init(account: Account, at := "") -> void:
	_account = account
	super("ACCOUNT", "")
	top = 250.0
	pitch = 44.0
	account.told.connect(_read)
	_rows()
	chosen = maxi(lines.find_custom(func(b: Button) -> bool: return b.text == at), 0)


func _rows() -> void:
	if Account.off(Profile.look(Profile.name_of())):
		row("Keep an account", func() -> void:
			_account.begin()
			_anew())
	else:
		row("Written code", _code)
	row("I have a code", _type)
	if not Account.off(Profile.look(Profile.name_of())):
		row("Delete account", _delete)


func _anew() -> void:
	_shown = false
	_sure = false
	drop()
	_rows()
	link()
	if lines[0].is_visible_in_tree():
		lines[0].grab_focus()


func _read() -> void:
	if Account.off(Profile.look(Profile.name_of())) != (lines[0].text == "Keep an account"):
		_anew()
	_canvas.queue_redraw()


func _choose(k: int) -> void:
	if lines[k].text != "Delete account":
		_sure = false
	super(k)


func _code() -> void:
	if _shown:
		DisplayServer.clipboard_set(Account.code_of(Account.key()))
		_account.said = "The code is copied"
	_shown = true
	_canvas.queue_redraw()


func _delete() -> void:
	if _sure:
		_account.forget()
	_sure = not _sure
	_canvas.queue_redraw()


func _type() -> void:
	if _edit != null:
		return
	_edit = LineEdit.new()
	_edit.max_length = 40
	_edit.placeholder_text = "CODE"
	_edit.position = Vector2(VALUE_X, rect_of(1).position.y)
	_edit.size = Vector2(300, rect_of(1).size.y)
	_edit.self_modulate.a = 0.0  # as the name's on the profile: draw_line writes its words
	_edit.text_changed.connect(func(_text: String) -> void: _canvas.queue_redraw())
	_edit.text_submitted.connect(func(text: String) -> void:
		_close_edit()
		if text != "":
			_account.take(text))
	_canvas.add_child(_edit)
	if Menu.on_pad:
		var letters := Menu.Letters.new(_edit)
		letters.back.connect(_close_edit)
		Menu.over(self, letters)
		return
	_edit.focus_exited.connect(_close_edit.call_deferred)
	_edit.grab_focus()
	_canvas.queue_redraw()


func _close_edit() -> void:
	if _edit == null:
		return
	_edit.queue_free()
	_edit = null
	_canvas.queue_redraw()
	if lines[1].is_visible_in_tree():
		lines[1].grab_focus()


func _go_back() -> void:
	if _edit != null:
		_close_edit()
		return
	super()


func draw_head(_p: int) -> void:
	var y: float = 100.0 + draw_text(LABEL_X, 100.0, WHAT, Tempest.CREAM, 560.0) + 8.0
	draw_text(LABEL_X, y, KEEP, Tempest.GOLD if _shown else QUIET, 560.0)
	if _shown:
		_carve(LABEL_X, 412.0, Account.code_of(Account.key()), 26, Tempest.PLAQUE_INK)
	_pixels(LABEL_X, 454.0, "One moment" if _account.busy() and _account.said == "" else _account.said, Tempest.CREAM)


func draw_line(k: int, r: Rect2, on: bool) -> void:
	draw_label(r, lines[k].text, on, Callable())
	match lines[k].text:
		"Written code":
			draw_door(r, VALUE_X, HIDE if not _shown else "Press again to copy it", on, Callable())
		"Keep an account":
			draw_door(r, VALUE_X, "Everything is on this device only", on, Callable())
		"I have a code":
			if _edit != null:
				_carve(VALUE_X, r.get_center().y, _edit.text + "_", 20, Tempest.PLAQUE_INK)
			else:
				draw_door(r, VALUE_X, "From another device", on, Callable())
		"Delete account":
			draw_door(r, VALUE_X, "Press again: it cannot be undone" if _sure else "Off the server, with the MMR", on, Callable())
