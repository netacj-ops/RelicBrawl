class_name ManageScreen
extends ProfileScreen
## The one place for all the first player can change, on two pages under his card, which changes at once. His look: title, card (left
## and right step through them, confirm opens all of them, view/pick_screen.gd), the fighter on it and that one's colour. His
## account: his name, who may look at his page, whether friends see him, and the written code and the way out (view/account_screen.gd).

const LOOK: PackedStringArray = ["Title", "Card", "Fighter", "Colour"]
const PARTS: PackedStringArray = ["Your look", "Your account"]
const SIZE := 24
const BELOW := 28.0  # from a value to the small line under it
const KEPT := "Kept on this device, gone with its browser data"
const TAKEN := "That name is in use on this device"

static var account: Account = null  # set where there is a server for it

var _edit: LineEdit = null
var _note := ""
var _stepped := false  # this click was on a value's chevron: the line's button is not meant


func _init() -> void:
	besides = PARTS
	super("MANAGE ACCOUNT")


func _rows() -> void:
	for text in _wanted():
		row(text, _press.bind(text) if not text in ["Fighter", "Colour", "Who may look", "Seen by friends"] else Callable())
	pages = PackedInt32Array([0, LOOK.size()])


func _wanted() -> PackedStringArray:
	var out: PackedStringArray = LOOK + PackedStringArray(["Name", "Who may look"])
	if Friends.now != null:
		out.append("Seen by friends")
	if is_instance_valid(account):
		out.append_array(PackedStringArray(["Keep an account", "I have a code"] if Account.off(Profile.look(Profile.name_of())) else ["Written code", "I have a code", "Delete account"]))
	return out


func rect_of(k: int) -> Rect2:
	return line_rect(k, 1, 192.0, 72.0) if k < LOOK.size() else line_rect(k - LOOK.size(), 1, 200.0, 44.0)


## Under the small line, not through it.
func _blade_y(r: Rect2) -> float:
	return super(r) + (8.0 if page_of(chosen) == 0 else 0.0)


func _read() -> void:
	var has := PackedStringArray(lines.map(func(b: Button) -> String: return b.text))
	if has != _wanted():  # the account was deleted, or begun
		drop()
		_rows()
		chosen = LOOK.size()
		if is_inside_tree():
			link()
			lines[chosen].grab_focus()
	super()


func _tab_word() -> String:
	return "" if _edit != null else PARTS[1 - page_of(chosen)].to_lower()


func _tab() -> void:
	_turn_to(1 - page_of(chosen))


func _press(of: String) -> void:
	if _stepped:
		_stepped = false
		return
	match of:
		"Title", "Card":
			_open(PickScreen.new(of.to_lower()))
		"Name":
			_name()
		_:
			_open(AccountScreen.new(account, of))


func _input(event: InputEvent) -> void:
	if event.is_pressed():
		_stepped = false
	super(event)


func _step(d: int, k: int) -> void:
	_stepped = lines[k].text in ["Title", "Card"]
	step_line(k, d)


func step_line(k: int, d: int) -> bool:
	var p: Dictionary = Profile.look(name_now)
	var who: String = _who()
	match lines[k].text:
		"Title":
			_turn("title", PackedStringArray([""]) + Profile.titles(), p["title"], d)
		"Card":
			_turn("card", PackedStringArray([Profile.PLAIN]) + Profile.cards(), Profile.card(name_now, who)["card"], d)
		"Fighter":
			_turn("pin", PackedStringArray([""]) + Sim.fighter_list(), p["pin"], d)
		"Colour":
			Profile.keep_colour(name_now, who, posmod(Profile.colour(name_now, who) + d, Profile.colours(who).size()))
		"Who may look":
			Profile.put(name_now, "look", posmod(int(p["look"]) + d, Profile.LOOKS.size()))
		"Seen by friends":
			Profile.put(name_now, "unseen", 1 - int(p["unseen"]))
		_:
			return false
	Tempest.Sound.play("move")
	_read()
	return true


func _turn(part: String, of: PackedStringArray, now: String, d: int) -> void:
	Profile.put(name_now, part, of[posmod(maxi(of.find(now), 0) + d, of.size())])


## His name, typed in its line; with a pad by the letters.
func _name() -> void:
	if _edit != null:
		return
	_note = ""
	_edit = LineEdit.new()
	_edit.max_length = PlayerNames.MAX
	_edit.text = PlayerNames.list[0]
	_edit.placeholder_text = "NAME"
	_edit.position = Vector2(VALUE_X, rect_of(chosen).position.y)
	_edit.size = Vector2(300, rect_of(chosen).size.y)
	_edit.self_modulate.a = 0.0  # it only takes the keys: draw_line writes its words
	_edit.text_changed.connect(func(_text: String) -> void: _canvas.queue_redraw())
	_edit.text_submitted.connect(_named)
	_canvas.add_child(_edit)
	if Menu.on_pad:
		var letters := Menu.Letters.new(_edit)
		letters.back.connect(_close_edit)
		Menu.over(self, letters)
		return
	_edit.focus_exited.connect(_close_edit.call_deferred)
	_edit.grab_focus()
	_edit.caret_column = _edit.text.length()
	_canvas.queue_redraw()


func _named(text: String) -> void:
	var to: String = PlayerNames.clean(text)
	if to != name_now and to != "":
		if Profile.rename(name_now, to):
			PlayerNames.rename(0, to)
			PlayerNames.save_file()
			Tempest.Sound.play("click")
		else:
			_note = TAKEN
			Tempest.Sound.play("back")
	_close_edit()
	_read()


func _close_edit() -> void:
	if _edit == null:
		return
	_edit.queue_free()
	_edit = null
	_canvas.queue_redraw()
	if lines[chosen].is_visible_in_tree():
		lines[chosen].grab_focus()


func _go_back() -> void:
	if _edit != null:
		_close_edit()
		return
	super()


## The foot says too what left and right do.
func hints() -> Array:
	var out: Array = super()
	if not Menu.on_pad:
		out.insert(1, ["Left, right", "change"])
	return out


func draw_head(p: int) -> void:
	if p == 1 and not is_instance_valid(account):
		_pixels(LABEL_X, 440.0, KEPT, CALM)


func draw_line(k: int, r: Rect2, on: bool) -> void:
	var p: Dictionary = Profile.look(name_now)
	var who: String = _who()
	var of: String = lines[k].text
	if k < LOOK.size():
		r.position.y -= 14.0  # the small line under the value stands over the blade
	var y: float = r.get_center().y
	draw_label(r, of, on, Callable())
	match of:
		"Title", "Card":
			var part: String = of.to_lower()
			var id: String = p["title"] if Records.done(p["title"]) else ""
			var is_now: String = Records.title_of(id) if part == "title" else Profile.CARDS.get(Profile.card(name_now, who)["card"], [""])[0]
			if is_now == "":
				is_now = "Plain cloth" if part == "card" else "None" if not Profile.titles().is_empty() else "None yet"
			var end: float = draw_value(r, VALUE_X, is_now, SIZE, on, _step.bind(k))
			_spots.append([Rect2(VALUE_X, r.position.y, end - VALUE_X, r.size.y), Callable()])  # on the word itself the line's button opens them all
			if part == "title" and id != "":
				_cut[-1][3] = Rarity.INKS[Rarity.of(id)]
				_pixels(VALUE_X, y + BELOW, Rarity.NAMES[Rarity.of(id)], Rarity.INKS[Rarity.of(id)])
			var news: int = Profile.news(part).size()
			var own: int = Profile.titles().size() if part == "title" else Profile.cards().size()
			var all: int = Records.feats().filter(func(f: Dictionary) -> bool: return f.has(part)).size()
			draw_right(VALUE_END, y + BELOW, ("%d new   " % news if news > 0 else "") + "%d of %d" % [own, all], Tempest.GOLD if news > 0 else QUIET)
		"Fighter":
			draw_value(r, VALUE_X, FighterSelect.shown(who), SIZE, on, _step.bind(k))
			_pixels(VALUE_X, y + BELOW, "your pick" if p["pin"] != "" else "most wins" if int(p["matches"]) > 0 else "", QUIET)
		"Colour":
			draw_value(r, VALUE_X, Profile.colours(who)[Profile.colour(name_now, who)], SIZE, on, _step.bind(k))
		"Name":
			_carve(VALUE_X, y, _edit.text + "_" if _edit != null else name_now, SIZE, Tempest.PLAQUE_INK if _edit != null else Tempest.CREAM)
			if _note != "":
				draw_right(VALUE_END, y, _note, Tempest.GOLD)
		"Who may look":
			draw_value(r, VALUE_X, Profile.LOOKS[p["look"]], SIZE, on, _step.bind(k))
		"Seen by friends":
			draw_value(r, VALUE_X, "No" if int(p["unseen"]) else "Yes", SIZE, on, _step.bind(k))
		_:
			draw_door(r, VALUE_X, {"Written code": "To have all of this on another device", "I have a code": "From another device",
				"Keep an account": "Everything is on this device only"}.get(of, "Off the server, with the MMR"), on, Callable())
