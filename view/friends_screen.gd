class_name FriendsScreen
extends Menu.ListScreen
## The friends (net/friends.gd), from the online page: each one's card with his title and rank, whether he is there, and how the two
## stand; first who asks to be one. A line opens that one: call him into a room, say yes, remove, block. And whether they see him.

signal invite(id: int)

const EACH := 6  # lines a page
const CARD := Vector2(392, 50)
const STATE := {"asks": "wants to be your friend", "asked": "asked", "blocked": "blocked"}
const NONE := "Nobody yet. After a fight press F on the results to ask the other one, or open a player's page in the room. It counts once both have said yes."
const LINKED := "A room with a friend links your two computers directly: each could see the other's internet address."
const NO_ACCOUNT := "Friends need an account, and you have deleted yours. Profile, Manage account: keep one."

var ids: Array = []  # of the lines after the first
var _cards: Array[PlayerCard] = []
var _was := []


func _init() -> void:
	super("FRIENDS", "")
	top = 84.0
	pitch = 62.0
	mark_y = 486.0
	if Friends.now != null:
		Friends.now.want()
		Friends.now.told.connect(_read)
	_read()


func _read() -> void:
	if is_inside_tree() and not _canvas.visible:
		return  # under that one's page, which gives the focus back to its line
	var f: Friends = Friends.now
	var all: Array = f.sorted() if f != null else []
	if all != ids or lines.is_empty():
		var on: int = ids[chosen - 1] if chosen > 0 and chosen <= ids.size() else 0
		ids = all
		drop()
		row("Seen by friends")
		for id: int in ids:
			row("", _open.bind(id))
		pages = PackedInt32Array(range(0, lines.size(), EACH))
		chosen = ids.find(on) + 1
		if is_inside_tree():
			link()
			lines[chosen].grab_focus()
	_show_cards()


func _turn() -> void:
	var name: String = Profile.name_of()
	Profile.put(name, "unseen", 1 - int(Profile.look(name)["unseen"]))
	_canvas.queue_redraw()


func step_line(k: int, _d: int) -> bool:
	if k == 0:
		Tempest.Sound.play("move")
		_turn()
	return k == 0


func _open(id: int) -> void:
	if not Friends.now.list.has(id):
		return
	var one := One.new(id)
	one.invite.connect(func() -> void: invite.emit(id))
	Menu.over(self, one)
	one.back.connect(_read)  # what has changed meanwhile, once this one is shown again


func _choose(k: int) -> void:
	super(k)
	_show_cards()


## The cards of the page shown; made anew only when one of them changed.
func _show_cards() -> void:
	var page: int = pages[page_of(chosen)]
	var here: Array = range(maxi(page, 1), mini(page + EACH, lines.size()))
	var now: Array = [page, here.map(func(k: int) -> Dictionary: return Friends.now.list.get(ids[k - 1], {}).duplicate())]
	if now != _was:
		_was = now
		for c in _cards:
			c.queue_free()
		_cards.clear()
		for k: int in here:
			var card := PlayerCard.new(card_of(ids[k - 1]), Friends.now.name_of(ids[k - 1]), CARD)
			card.position = Vector2(44, rect_of(k).get_center().y - CARD.y / 2.0 - 2.0)
			_canvas.add_child(card)
			_cards.append(card)
	_canvas.queue_redraw()


static func card_of(id: int) -> Dictionary:
	var he: Dictionary = Friends.now.list.get(id, {"card": {}, "mmr": -1})
	return he.card.merged({"mmr": he.mmr}) if he.mmr >= 0 else he.card


## [what he is now, its ink]
static func state_of(id: int) -> Array:
	var he: Dictionary = Friends.now.list.get(id, {"is": "", "on": false})
	return [STATE[he.is], Tempest.GOLD if he.is == "asks" else CALM] if STATE.has(he.is) else ["online", Color("9fc06a")] if he.on else ["offline", CALM]


static func had_with(id: int) -> String:
	var had: Dictionary = Profile.look(Profile.name_of())["career"]["rivals"].get(Friends.now.name_of(id), {})
	return "" if had.is_empty() else "%d won, %d lost" % [had.won, had.lost]


func draw_head(_p: int) -> void:
	var f: Friends = Friends.now
	if ids.is_empty():
		var words: String = Friends.AWAY if f == null else NO_ACCOUNT if Account.key() == "" else f.said if f.said != "" else NONE
		draw_text(LABEL_X, 190.0, words, Tempest.CREAM, 520.0)
	elif f.said != "":
		draw_right(VALUE_END, 51.0, f.said, Tempest.GOLD)


func draw_line(k: int, r: Rect2, on: bool) -> void:
	if k == 0:
		draw_label(r, lines[0].text, on, lines[0].grab_focus.call_deferred)
		draw_value(r, 236.0, "No" if int(Profile.look(Profile.name_of())["unseen"]) else "Yes", 22, on, func(d: int) -> void: step_line(0, d))
		return
	var id: int = ids[k - 1]
	var state: Array = state_of(id)
	var y: float = r.get_center().y
	_pixels(452.0, y - 11.0, state[0], state[1])
	_pixels(452.0, y + 9.0, had_with(id), QUIET)


## One of them.
class One:
	extends Menu.ListScreen

	signal invite

	var _id := 0
	var _was := []
	var _sure := ""  # the line pressed once
	var _card: PlayerCard = null

	func _init(id: int) -> void:
		_id = id
		super("FRIENDS", "")
		top = 262.0
		pitch = 46.0
		Friends.now.told.connect(_read)
		_read()

	func _he() -> Dictionary:
		return Friends.now.list.get(_id, {})

	func _read() -> void:
		var he: Dictionary = _he()
		if he.is_empty():
			if is_inside_tree():
				_go_back.call_deferred()
			return
		if [he.is, he.on, he.card, he.name, he.mmr] != _was:
			_was = [he.is, he.on, he.card, he.name, he.mmr]
			_sure = ""
			if _card != null:
				_card.queue_free()
			_card = PlayerCard.new(FriendsScreen.card_of(_id), Friends.now.name_of(_id), ProfileScreen.CARD.size)
			_card.position = ProfileScreen.CARD.position
			add_child(_card)
			var c: Dictionary = Profile.checked(he.card)
			stand(c["fighter"])
			if _man != null:
				_man.set_alt(FighterSelect._main().alt_look(c["fighter"], c["alt"]))
			drop()
			if he.is == "friends" and he.on:
				row("Invite", invite.emit)
			if he.is == "asks":
				row("Say yes", func() -> void: Friends.now.yes(_id))
			if he.is == "blocked":
				row("Unblock", func() -> void: Friends.now.remove(_id))
			else:
				row({"asks": "Say no", "asked": "Take it back"}.get(he.is, "Remove"), _twice.bind(Friends.now.remove))
				row("Block", _twice.bind(Friends.now.block))
			if is_inside_tree():
				link()
				lines[0].grab_focus()
		_canvas.queue_redraw()

	func _twice(act: Callable) -> void:
		if _sure == lines[chosen].text:
			act.call(_id)
		else:
			_sure = lines[chosen].text
			_canvas.queue_redraw()

	func _choose(k: int) -> void:
		if lines[k].text != _sure:
			_sure = ""
		super(k)

	func draw_head(_p: int) -> void:
		var state: Array = FriendsScreen.state_of(_id)
		_pixels(LABEL_X, 204.0, state[0], state[1])
		var had: String = FriendsScreen.had_with(_id)
		if had != "":
			_pixels(LABEL_X, 228.0, "You against %s: %s" % [Friends.now.name_of(_id), had], Tempest.PLAQUE_INK)
		if _he().get("is") in ["friends", "asks"]:
			draw_text(LABEL_X, 420.0, LINKED, CALM, 420.0)
		_pixels(LABEL_X, 480.0, Friends.now.said, Tempest.CREAM)

	func draw_line(k: int, r: Rect2, on: bool) -> void:
		draw_label(r, lines[k].text, on, Callable())
		var words: String = {"Invite": "Open a room and call them in", "Say yes": "You are friends then", "Block": "They cannot ask again, and are not told",
			"Unblock": "They may ask again"}.get(lines[k].text, "Off both lists")
		draw_door(r, 236.0, "Press again" if lines[k].text == _sure else words, on, Callable())
