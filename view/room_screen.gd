class_name RoomScreen
extends CanvasLayer
## An online room before its match, and the end of one (the owner, 2026-12-23: "when loading for the room code, I want that to be
## redesigned with the new UI system"): the menu's own bridge in the rain (MenuScene), the code large enough to read out, and
## beside the Ticker what is waited for. The friend stands dark in the mist until he is in. of() reads NetGame and says what is
## to be shown; every wait there has its end in net/ (ROOM_MS, LINK_MS, DEAD_MS), which this turns into plain words.
## View only: the keys and the pad are view/main.gd's, the mouse and a finger are here.

signal begin  # the chosen word: Begin, Try again or To the menu
signal leave
signal copy
signal kind(way: int)  # the host's: what the match is for, so many further
signal look(k: int)  # the page of the k-th of `cards` is wanted

const TEXT := CloseView.X
const LINE := 22.0  # from one small line to the next
const TOP := 282.0  # the first of them, or the ticker
const ACT := 372.0  # the row Begin stands on
const KIND_Y := 408.0  # what the match is for, under it
const ROW := 36  # letters in a small line: they stay clear of the fighters
const LONG := "This can take half a minute"

var hosting := true
var asked := ""  # the code typed: the room server has not said it back yet
var scene := MenuScene.new()
var wait := Ticker.new(Vector2(TEXT, TOP))
var shown := {}
var cards := PlayerCard.Row.new()
var pick := 0  # at the end: 0 the first word (Try again), 1 To the menu
var _words := Control.new()
var _small := Control.new()
var _built := []
var _kinds: Array[Rect2] = []  # where what the match is for can be clicked
var _acts: Array[Rect2] = []  # where the words to choose can be clicked
var _blades: Array[Vector2] = []  # [how far, row]


func _init(host := true, code := "") -> void:
	hosting = host
	asked = code.to_upper()
	layer = 10
	add_child(scene)
	scene.choose(null, "Host")
	add_child(cards)
	for c: Control in [_small, _words]:
		c.size = StageView.SCREEN
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	_small.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_small.draw.connect(_write)
	add_child(wait)
	var hit := Control.new()
	hit.size = StageView.SCREEN
	hit.gui_input.connect(_clicked)
	add_child(hit)


## What a player in this room is to see now: {head, code, big (his own code, to read out), wait (what for; "": nothing),
## cards (NetGame.room_cards), lines, note, begin (the host can start), friend (somebody is in), over, again (the same room can be tried once more)}.
static func of(net: NetGame, host: bool, typed := "") -> Dictionary:
	var lines := PackedStringArray()
	var out := {"head": "", "code": net.net.code, "big": false, "wait": "", "lines": lines, "note": "",
		"cards": [] if net.over != "" else net.rated.on(net.room_cards if not net.room_cards.is_empty() else [[maxi(net.net.me, 0), PlayerNames.clean(net.player_name), net.card]]),
		"kind": -1,
		"begin": false, "friend": false, "over": false, "again": false}
	var others: PackedInt32Array = net.net.peers()
	var coming: PackedInt32Array = net.net.joining()
	if net.over != "":
		out.over = true
		out.again = net.session == null and not net.over.contains("browser version only")
		out.head = "No answer" if net.over.begins_with("Could not") else ("Not joined" if not host and not net._host_seen and net.session == null else "Room closed")
		out.lines = wrapped(net.over)
	elif net.net.me < 0:
		out.code = typed.to_upper()
		out.head = "New room" if host else "Joining"
		out.wait = "Asking the room server"
		out.note = "It gives up after %d s without an answer" % (WebRtcTransport.ROOM_MS / 1000)
	elif net.net.me == 0:
		out.big = true
		out.friend = not others.is_empty()
		for seat in others:
			lines.append("%s in   %s" % [net.who_is(seat, true), NetGame.quality(net._pings.get(seat, -1))])
		out.lines = lines
		if others.is_empty() and coming.is_empty():
			out.wait = "Waiting for a friend"
			out.note = "Send it to your friend. The room waits 10 minutes"  # NetGame.ALONE
		elif not coming.is_empty():
			out.wait = "%s connecting" % net.who_is(coming[0], true)
			out.note = LONG
		elif net.rated.asking() or net.rated.going != "":
			out.wait = "Asking what is at stake" if net.rated.asking() else "Getting ready"
		elif net.can_start():
			out.begin = true
			if net.rated.offered(net.rules, net.people(Array(others))):
				out.kind = Rated.KINDS.find(net.rated.want)
			out.note = "%s   Left, right: %s" % ["Three lives, no dangers of the map" if out.kind > 0 else RulesScreen.line(net.rules, net._tuning.lives), delay(NetGame._delay_words(net._delay(Array(others) + [0]), net.delay_choice >= 0))]
		else:
			out.wait = _unready(net, others)
		if net._start_wanted:
			out.note = "It begins by itself once everybody is ready"
	elif 0 in others:
		out.head = "You are in"
		out.friend = true
		lines.append("%d players   %s" % [maxi(net._people, others.size() + 1), NetGame.quality(net.ping_ms)])
		if net.room_delay != "":
			lines.append(delay(net.room_delay))
		if net.rules.mode == MatchRules.Mode.LINEUP:  # he is asked for more than one fighter: it says why
			lines.append(RulesScreen.line(net.rules))
		out.lines = lines
		out.wait = "Loading the fighters" if net.loading else "Waiting for the host"
		out.note = NetGame.KEEP_IN_FRONT
	else:
		out.head = "Joining"
		out.wait = "Reaching your friend"
		out.note = LONG
	if net.loading and net.over == "" and Packs.waits != "":  # how far the download is, or that a newer version is out
		lines.append_array(wrapped(Packs.waits.left(1) + Packs.waits.substr(1).to_lower()))
		out.lines = lines
	return out


## Whom the host's start waits for.
static func _unready(net: NetGame, others: PackedInt32Array) -> String:
	if net.loading or not net._read_all(net.has):
		return "Loading the fighters"
	for seat in others:
		if net._links.get(seat, -1) != others.size():
			return "%s %s" % [net.who_is(seat, true), "loading" if net._parts.has(seat) else "connecting"]
	for seat in others:
		if not net._read_all(net._has.get(seat, [])):
			return "%s loading" % net.who_is(seat, true)
	return "Getting ready"


## "2 frames (auto)" in the pixel letters, which have no brackets.
static func delay(words: String) -> String:
	return "delay " + words.replace(" (", ", ").replace(")", "")


## `text` in lines of ROW letters at most; its own line ends stay.
static func wrapped(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for part in text.replace(" (", ", ").replace(")", "").split("\n"):
		var row := ""
		for word in part.split(" "):
			if row != "" and row.length() + 1 + word.length() > ROW:
				out.append(row)
				row = ""
			row += word if row == "" else " " + word
		out.append(row)
	return out


## `s` is of()'s; `message`: a short word from the game ("Press Esc or Back again to leave"), in the note's place.
func show_state(s: Dictionary, message := "") -> void:
	if s.over and not shown.get("over", false):
		pick = 0
	scene.error = message
	scene.note = s.note
	scene.back_word = "Menu" if s.over else "Leave"
	scene.go_word = "Confirm" if s.over else ("Confirm" if s.has("act") else "Begin" if s.begin else "")
	if shown.is_empty() or s.friend != shown.friend:
		scene.choose(null, "Join" if s.friend else "Host")
	scene._stale = true
	var fresh: bool = s != shown
	shown = s
	cards.put(s.get("cards", []))
	scene._men.visible = cards.get_child_count() <= 2  # they stand clear under two
	wait.say(s.wait)
	wait.position.y = TOP + (LINE * s.lines.size() + 8.0 if s.big and not s.lines.is_empty() else 0.0)
	var parts := [s.head, s.code, s.big, s.begin, s.over, s.again, s.lines.size() if s.over else 0, pick, s.get("act", "")]
	if parts != _built:
		_built = parts
		_build()
		fresh = true
	if fresh:
		_small.queue_redraw()


## At the end the other word is chosen: Try again or To the menu.
func turn() -> void:
	if shown.get("again", false):
		pick = 1 - pick
		Tempest.Sound.play("move")


## The chosen word is Try again.
func again() -> bool:
	return shown.get("again", false) and pick == 0


func _build() -> void:
	for c: Control in _words.get_children():
		c.hide()
		c.queue_free()
	_blades.clear()
	_acts.clear()
	if shown.big:
		var z: int = 84 if shown.code.length() <= 5 else 54
		var l := CloseView.word(shown.code, z, "metal", TEXT, 226.0)
		var apart: FontVariation = (CloseView.face() as FontVariation).duplicate()
		apart.spacing_glyph = 10  # letters that are read out one by one
		l.add_theme_font_override("font", apart)
		_words.add_child(l)
		_blades.append(Vector2(TEXT + apart.get_string_size(shown.code, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x + 60.0, 246.0))
	else:
		_big(shown.head, 46, "stone" if shown.over else "metal", 170.0, not shown.over)
		if shown.code != "" and not shown.over:
			_words.add_child(CloseView.word(shown.code, 28, "cream", TEXT + 66.0, 233.0))
	if shown.begin:
		_choice(shown.get("act", "Begin"), 42 if not shown.has("act") else 30, ACT, true)
	elif shown.over:
		var base: float = 262.0 + LINE * shown.lines.size()
		if shown.again:
			_choice("Try again", 36, base, pick == 0)
			base += 52.0
		_choice("To the menu", 36, base, not shown.again or pick == 1)


func _choice(text: String, z: int, base: float, chosen: bool) -> void:
	_big(text, z, "metal" if chosen else "stone", base, chosen)
	_acts.append(Rect2(0, base - z, 430, z + 14))


func _big(text: String, z: int, state: String, base: float, blade: bool) -> void:
	_words.add_child(CloseView.word(text.to_upper(), z, state, TEXT, base))
	if blade:
		_blades.append(Vector2(TEXT + CloseView.wide(text.to_upper(), z) + 74.0, base + 12.0))


func _write() -> void:
	if shown.is_empty():
		return
	for b in _blades:
		CloseView.blade(_small, b.x, b.y)
	_kinds.clear()
	if shown.get("kind", -1) >= 0:  # friendly or for rating
		var x: float = TEXT + PixelLetters.wide("↑↓") + 14.0
		CloseView.say(_small, TEXT, KIND_Y, "↑↓", CloseView.QUIET)
		for k in Rated.KINDS.size():
			var word: String = Rated.NAMES[Rated.KINDS[k]]
			var wide: float = PixelLetters.wide(word)
			CloseView.say(_small, x, KIND_Y, word, Tempest.PLAQUE_INK if k == shown.kind else CloseView.QUIET)
			if k == shown.kind:
				_small.draw_rect(Rect2(x, KIND_Y + 20.0, wide, 1), Tempest.GOLD)
			_kinds.append(Rect2(x - 8.0, KIND_Y - 10.0, wide + 16.0, 36))
			x += wide + 26.0
	if shown.big:
		CloseView.say(_small, TEXT, 132.0, "Your room code", CloseView.QUIET)
	elif shown.code != "" and not shown.over:
		CloseView.say(_small, TEXT, 214.0, "Room", CloseView.QUIET)
	var y: float = 214.0 if shown.over else (TOP if shown.big else TOP + 40.0)
	for row: String in shown.lines:
		CloseView.say(_small, TEXT, y, row, MenuScene.ERROR if shown.over else Tempest.CREAM)
		y += LINE
	if not shown.over:
		CloseView.say(_small, TEXT, MenuScene.FOOT_Y, ("C: copy a link   " if _linked() else "") + "F8: sound" + ("   %s: players" % ("Top button" if Menu.on_pad else "Tab") if _others() else ""), CloseView.QUIET)


## Tab or the pad's top button looks at the first other player.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	if event.is_pressed() and not event.is_echo() and _others() \
			and ((key != null and key.physical_keycode == KEY_TAB) or (pad != null and pad.button_index == JOY_BUTTON_Y)):
		get_viewport().set_input_as_handled()
		look.emit(-1)


func _others() -> bool:
	return shown.get("cards", []).size() > 1


## There is a page address to send, and a code to put in it.
func _linked() -> bool:
	return Menu.web and shown.code != "" and (shown.big or shown.friend)


func _clicked(event: InputEvent) -> void:
	if shown.is_empty() or not event is InputEventMouse:
		return
	var at: Vector2 = (event as InputEventMouse).position
	for k in _acts.size():
		if _acts[k].has_point(at) and shown.again and pick != k:
			turn()
	var hit := event as InputEventMouseButton  # a finger is one too
	if hit == null or not hit.pressed or hit.button_index != MOUSE_BUTTON_LEFT:
		return
	if _acts.any(func(r: Rect2) -> bool: return r.has_point(at)):
		begin.emit()
	elif _kinds.any(func(r: Rect2) -> bool: return r.has_point(at)):
		kind.emit(_kinds.find_custom(func(r: Rect2) -> bool: return r.has_point(at)) - int(shown.kind))
	elif _others() and cards.place_at(at) >= 0:
		look.emit(cards.place_at(at))
	elif Rect2(790, 496, 170, 44).has_point(at):
		leave.emit()
	elif _linked() and Rect2(TEXT - 13.0, 496, 200, 44).has_point(at):
		copy.emit()
