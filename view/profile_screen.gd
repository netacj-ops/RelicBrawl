class_name ProfileScreen
extends Menu.ListScreen
## The first player's page (view/profile.gd; the menu's Profile), to be looked at: his card, his fighter, his record as others see it
## (view/page_screen.gd), and the doors to what he can change (view/manage_screen.gd), his career and his friends.

signal spar  # against his own Squire (view/squire_screen.gd)
signal invite(id: int)  # a friend is called into a new room (view/friends_screen.gd)

const CARD := Rect2(44, 74, 600, 104)
const VALUE_X := 236.0

static var look_up := Callable()  # opens the place to type a friend's page code, called with this screen; set where there is a server for it

var name_now := ""  # the profile shown
var _card: PlayerCard = null
var _was := []  # what _card shows
var _page := {}


func _init(heading := "PROFILE") -> void:
	super(heading, "")
	_rows()
	_read()


func _rows() -> void:
	row("Manage account", func() -> void: _open(ManageScreen.new()))
	row("Career", func() -> void: _open(CareerScreen.new()))
	row("Squire", func() -> void:
		var his := SquireScreen.new()
		his.play.connect(spar.emit)
		_open(his))
	if Friends.now != null:
		row("Friends", func() -> void:
			var list := FriendsScreen.new()
			list.invite.connect(invite.emit)
			_open(list))
	if look_up.is_valid():
		row("Look up", func() -> void: look_up.call(self))
	top = 382.0
	pitch = 34.0 if lines.size() < 4 else (27.0 if lines.size() < 5 else 24.0)


func _open(sub: Menu.ListScreen) -> void:
	Menu.over(self, sub)
	sub.back.connect(_read)  # he may have changed something there; after over() has given the focus back


## Everything anew from the records.
func _read() -> void:
	name_now = Profile.name_of()
	Records.entry(name_now, true)  # a first name just taken: what he did without one is his
	_page = Profile.page(0, true)
	stand(_who())
	var now: Dictionary = _shown_card()
	if [name_now, now] != _was:
		_was = [name_now, now]
		if _man != null:
			_man.set_alt(FighterSelect._main().alt_look(now["fighter"], now["alt"]))
		if _card != null:
			_card.queue_free()
		_card = PlayerCard.new(now, name_now, CARD.size)
		_card.position = CARD.position
		add_child(_card)
	_canvas.queue_redraw()


func _shown_card() -> Dictionary:
	var card: Dictionary = Profile.card(name_now, _who())
	if Profile.rating >= 0:
		card["mmr"] = Profile.rating
	return card


## Who stands there: his best, before his first match the first of the roster.
func _who() -> String:
	var best: String = Profile.best(Profile.look(name_now))
	return best if best != "" else Ladder.roster()[0]


## The word of what Tab, or a pad's top button, turns to; "": nothing.
func _tab_word() -> String:
	return ""


func _tab() -> void:
	pass


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	if _tab_word() != "" and not is_queued_for_deletion() and ((key != null and key.physical_keycode == KEY_TAB) or (pad != null and pad.button_index == JOY_BUTTON_Y)):
		seen(event)
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo():
			Tempest.Sound.play("move")
			_tab()
		return
	super(event)


func hints() -> Array:
	var out: Array = super()
	if _tab_word() != "":
		out.insert(1, ["Top button" if Menu.on_pad else "Tab", _tab_word(), _tab])
	return out


func draw_head(_p: int) -> void:
	PageScreen.draw_record(self, _was[1], _page)
	if Profile.rating < 0:
		_pixels(LABEL_X, 289.0, "No ranked fight yet", QUIET)


func draw_line(k: int, r: Rect2, on: bool) -> void:
	draw_label(r, lines[k].text, on, Callable())
	var words: String = ""
	match lines[k].text:
		"Manage account":
			var n: int = Profile.news("title").size() + Profile.news("card").size()
			words = "Your look, your account" + ("   %d new" % n if n > 0 else "")
		"Career":
			var p: Dictionary = Profile.look(name_now)
			words = "%d fights, %s" % [p["matches"], Records.clock(p["frames"])]
		"Squire":
			var q: Squire = SquireKeep.mine()
			words = "%s, level %d" % [FighterSelect.shown(q.fighter), q.level()] if q != null else "He comes with your first fight"
		"Friends":
			words = "Who is there, and call them to a fight"
		"Look up":
			words = "A friend's page by its code"
	draw_door(r, VALUE_X, words, on, Callable())
