class_name ProfileScreen
extends Menu.ListScreen
## The first player's profile (view/profile.gd; the Archive's first row): his card as the others see it, and under it what he can
## change: name, title, card, the fighter on it and that fighter's colour; then the challenges that give titles and cards, and his
## numbers. His fighter stands beside them in that colour.

const ROWS: PackedStringArray = ["Name", "Title", "Card", "Fighter", "Colour", "Challenges"]
const VALUE_X := 210.0
const CARD := Rect2(44, 74, 600, 104)
const KEPT := "Kept on this device, gone with its browser data"
const TAKEN := "That name is in use on this device"

static var account := Callable()  # opens the account's page over this one, called with this screen; set where there is a server for it

var name_now := ""  # the profile shown
var _card: PlayerCard = null
var _edit: LineEdit = null
var _note := ""


func _init() -> void:
	super("PROFILE", "")
	top = 190.0
	pitch = 40.0
	for text in ROWS:
		row(text, _press.bind(text) if text in ["Name", "Challenges"] else Callable())
	if account.is_valid():
		pitch = 36.0
		row("Account", func() -> void: account.call(self))
	_read()


## Everything anew from the records.
func _read() -> void:
	name_now = Profile.name_of()
	Records.entry(name_now, true)  # a first name just taken: what he did without one is his
	var who: String = _who()
	stand(who)
	if _man != null:
		_man.set_alt(FighterSelect._main().alt_look(who, Profile.colour(name_now, who)))
	if _card != null:
		_card.queue_free()
	var card: Dictionary = Profile.card(name_now, who)
	if Profile.rating >= 0:
		card["mmr"] = Profile.rating
	_card = PlayerCard.new(card, name_now, CARD.size)
	_card.position = CARD.position
	add_child(_card)
	_canvas.queue_redraw()


## Who stands there: his best, before his first match the first of the roster.
func _who() -> String:
	var best: String = Profile.best(Profile.look(name_now))
	return best if best != "" else Ladder.roster()[0]


func _press(of: String) -> void:
	if of == "Challenges":
		var list := RecordsScreen.new(true)
		list.back.connect(_read)  # he may have put a title on there
		Menu.over(self, list)
	elif of == "Name":
		_name()


func step_line(k: int, d: int) -> bool:
	var p: Dictionary = Profile.look(name_now)
	match lines[k].text:
		"Title":
			_turn("title", PackedStringArray([""]) + Profile.titles(), p["title"], d)
		"Card":
			_turn("card", Profile.cards(), Profile.card(name_now, _who())["card"], d)
		"Fighter":
			_turn("pin", PackedStringArray([""]) + Sim.fighter_list(), p["pin"], d)
		"Colour":
			var who: String = _who()
			Tempest.Sound.play("move")
			Profile.keep_colour(name_now, who, posmod(Profile.colour(name_now, who) + d, Profile.colours(who).size()))
			_read()
		_:
			return false
	return true


func _turn(part: String, of: PackedStringArray, now: String, d: int) -> void:
	Tempest.Sound.play("move")
	Profile.put(name_now, part, of[posmod(maxi(of.find(now), 0) + d, of.size())])
	_read()


## His name, typed in its line; with a pad by the letters.
func _name() -> void:
	if _edit != null:
		return
	_note = ""
	_edit = LineEdit.new()
	_edit.max_length = PlayerNames.MAX
	_edit.text = PlayerNames.list[0]
	_edit.placeholder_text = "NAME"
	_edit.position = Vector2(VALUE_X, rect_of(0).position.y)
	_edit.size = Vector2(300, rect_of(0).size.y)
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
	if lines[0].is_visible_in_tree():
		lines[0].grab_focus()


func _go_back() -> void:
	if _edit != null:
		_close_edit()
		return
	super()


func draw_line(k: int, r: Rect2, on: bool) -> void:
	var p: Dictionary = Profile.look(name_now)
	var who: String = _who()
	var opens: bool = lines[k].text in ["Name", "Challenges", "Account"]  # its button does that
	draw_label(r, lines[k].text, on, Callable() if opens else lines[k].grab_focus.call_deferred)
	match lines[k].text:
		"Name":
			_carve(VALUE_X, r.get_center().y, _edit.text + "_" if _edit != null else name_now, 26, Tempest.PLAQUE_INK if _edit != null else Tempest.CREAM)
			if _note != "":
				draw_right(VALUE_END, r.get_center().y, _note, Tempest.GOLD)
		"Title":
			var title: String = Records.title_of(p["title"]) if Records.done(p["title"]) else ""
			draw_value(r, VALUE_X, title if title != "" else "None" if not Profile.titles().is_empty() else "None yet", 26, on, _step.bind(k))
		"Card":
			draw_value(r, VALUE_X, Profile.CARDS[Profile.card(name_now, who)["card"]][0], 26, on, _step.bind(k))
		"Fighter":
			var end: float = draw_value(r, VALUE_X, FighterSelect.shown(who), 26, on, _step.bind(k))
			_pixels(maxf(end + 40.0, 440.0), r.get_center().y, "your pick" if p["pin"] != "" else "most wins" if int(p["matches"]) > 0 else "", QUIET)
		"Colour":
			draw_value(r, VALUE_X, Profile.colours(who)[Profile.colour(name_now, who)], 26, on, _step.bind(k))
		"Challenges":
			var all: Array = Records.feats()
			draw_door(r, VALUE_X, "%d of %d done" % [all.filter(func(f: Dictionary) -> bool: return Records.done(f["id"])).size(), all.size()], on, Callable())
		"Account":
			draw_door(r, VALUE_X, "On every device" if Profile.rating < 0 else "MMR %d" % Profile.rating, on, Callable())


## The foot says too what left and right do.
func hints() -> Array:
	var out: Array = super()
	if not Menu.on_pad:
		out.insert(1, ["Left, right", "change"])
	return out


func _step(d: int, k: int) -> void:
	step_line(k, d)


func draw_head(_p: int) -> void:
	var p: Dictionary = Profile.look(name_now)
	_pixels(LABEL_X, 454.0, "%d matches   %d wins   %d KOs   %d falls   %s" % [p["matches"], p["wins"], p["kos"], int(p["falls"]) + int(p["sds"]), Records.clock(p["frames"])], Tempest.CREAM)
	if not account.is_valid():
		_pixels(LABEL_X, 474.0, KEPT, CALM)
