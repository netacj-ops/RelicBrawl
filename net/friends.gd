class_name Friends
extends Node
## The first player's friends (net/worker, /friends): one line to our server while he has any, so that they see each other come and go
## and can call each other into a room. Two are friends once both have asked. The server knows pairs of accounts and nothing else:
## a friend's name and card come from his own game while it runs, and stay on this device (Records "friends").

signal told  # something changed
signal called  # somebody calls him: `call_from`

const PING_MS := 50000  # the line is cut after about 100 s of silence
const AGAIN_MS: Array[int] = [3000, 10000, 30000, 120000]  # from a broken line to the next try
const CALL_MS := 120000  # a call stands this long
const AWAY := "The friends cannot be reached now"
const FINAL: PackedStringArray = ["no account", "deleted", "too many"]  # the server's own words on closing: no other try by itself
const ORDER: PackedStringArray = ["asks", "friends", "asked", "blocked"]

static var now: Friends = null  # where there is a server for it
static var inviting := 0  # who is called into the next room he opens

var list := {}  # id -> {is, on, mmr (-1: not known), name, card}
var ready_ := false  # the list has come
var said := ""  # the last thing that went wrong, or well
var notice := ""  # what became of his call, for view/main.gd to show once
var call_from := {}  # {id, name, card, code, until}
var _url := ""
var _ws: WebSocketPeer = null
var _key := ""
var _want := false
var _tries := 0
var _at := 0  # the next try, or the next ping
var _looked := 0
var _shown := ""  # what the server was told of him


## `rooms`: the rooms' address, "wss://...".
func _init(rooms: String) -> void:
	_url = rooms + "/friends"


## The line is wanted: he has friends, looks at his list or has just asked somebody.
func want() -> void:
	_same_player()
	_want = _key != ""
	if _ws == null:
		_at = 0
		_tries = 0


func _same_player() -> void:
	var key: String = Account.key()
	if key == _key:
		return
	_key = key
	_want = false
	list = {}
	ready_ = false
	said = ""
	call_from = {}
	if _ws != null:
		_ws.close()
		_ws = null
	told.emit()


## What his friends see of him.
static func own() -> Dictionary:
	var name: String = Profile.name_of()
	return {"name": name if name != Records.NOBODY else "", "card": Profile.card(name, Ladder.roster()[0]), "show": int(Profile.look(name)["unseen"]) == 0}


func _process(_delta: float) -> void:
	var t: int = Time.get_ticks_msec()
	if t - _looked > 1000:
		_looked = t
		_same_player()
		if _shown != "" and _shown != JSON.stringify(own()):
			_shown = JSON.stringify(own())
			_tell({"me": own()})
	if not call_from.is_empty() and t > int(call_from.until):
		call_from = {}
	if _ws == null:
		if _want and t >= _at:
			_open()
		return
	_ws.poll()
	match _ws.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			if _shown == "":
				_shown = JSON.stringify(own())
				_at = t + PING_MS
				_ws.send_text(JSON.stringify({"hello": _key, "slate": Records.SLATE}.merged(own())))
			while _ws != null and _ws.get_available_packet_count() > 0:
				var text: String = _ws.get_packet().get_string_from_utf8()
				var d: Variant = JSON.parse_string(text) if text != "pong" else null
				if d is Dictionary:
					_take(d)
			if _ws != null and t >= _at:
				_at = t + PING_MS
				_ws.send_text("ping")
		WebSocketPeer.STATE_CLOSED:
			_lost(_ws.get_close_reason())


func _open() -> void:
	_ws = WebSocketPeer.new()
	_ws.inbound_buffer_size = 1 << 18
	_shown = ""
	if _ws.connect_to_url(_url) != OK:
		_lost("")


func _lost(why: String) -> void:
	_ws = null
	_shown = ""
	if why in FINAL:
		_want = false
	else:
		said = AWAY
	_at = Time.get_ticks_msec() + AGAIN_MS[mini(_tries, AGAIN_MS.size() - 1)]
	_tries += 1
	for id: int in list:
		list[id].on = false
	told.emit()


func _tell(msg: Dictionary) -> void:
	if _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send_text(JSON.stringify(msg))
	else:
		said = AWAY
		notice = AWAY if msg.has("call") else ""
		told.emit()


## The server's words: every field is checked, and what is a player's own is another machine's.
func _take(d: Dictionary) -> void:
	if d.get("all") is Array:
		_tries = 0
		said = ""
		ready_ = true
		list = {}
		for one: Variant in d.all.slice(0, 1000):
			_put(one)
	elif d.has("friend"):
		var id: int = MatchRules._int(d.friend.get("id"), 0, 0, 1 << 40) if d.friend is Dictionary else 0
		var was: String = str(list.get(id, {}).get("is", ""))
		_put(d.friend)
		var is_now: String = str(list.get(id, {}).get("is", ""))
		if is_now != was and is_now in ["asks", "friends"]:
			Sfx.ui("join" if is_now == "asks" else "ready")
	elif d.get("call") is float and d.get("code") is String:
		var he: Dictionary = list.get(int(d.call), {})
		if he.get("is") != "friends" or RegEx.create_from_string("^[A-Z0-9]{5}$").search(d.code) == null:
			return
		call_from = {"id": int(d.call), "name": he.name, "card": he.card, "code": d.code, "until": Time.get_ticks_msec() + CALL_MS}
		Sfx.ui("ready")
		called.emit()
	elif d.get("called") is float:
		said = "%s %s" % [name_of(int(d.called)), "is called" if d.get("there") == true else "is not there now"]
		notice = said
	elif d.get("why") is String:
		said = d.why.left(80)
	told.emit()


func _put(raw: Variant) -> void:
	if not raw is Dictionary:
		return
	var id: int = MatchRules._int(raw.get("id"), 0, 0, 1 << 40)
	if id <= 0:
		return
	if not raw.get("is") is String or not raw.get("is") in ORDER:
		list.erase(id)
		_keep(id, "", {})
		return
	var kept: Dictionary = Profile.look(Profile.name_of())["friends"].get(str(id), {"name": "", "card": {}})
	var one := {"is": raw.get("is"), "on": raw.get("on") == true, "mmr": MatchRules._int(raw.get("mmr"), -1, 0, 99999), "name": kept.name, "card": kept.card}
	if raw.get("name") is String:
		one.name = PlayerNames.decent(raw.name)
		one.card = Profile.checked(raw.get("card"))
		_keep(id, one.name, one.card)
	list[id] = one


## His name and card as last seen, on this device; no name and no card: forgotten.
static func _keep(id: int, name: String, card: Dictionary) -> void:
	var all: Dictionary = Profile.look(Profile.name_of())["friends"].duplicate()
	if name == "" and card.is_empty():
		if not all.erase(str(id)):
			return
	elif all.get(str(id)) == {"name": name, "card": card}:
		return
	else:
		all[str(id)] = {"name": name, "card": card}
	Profile.put(Profile.name_of(), "friends", all)


func name_of(id: int) -> String:
	var name: String = str(list.get(id, {}).get("name", ""))
	return name if name != "" else "No name"


## Everybody, who asks first, then the friends who are there.
func sorted() -> Array:
	var ids: Array = list.keys()
	ids.sort_custom(func(a: int, b: int) -> bool:
		var k: Array = [a, b].map(func(id: int) -> String: return "%d%d%s%d" % [ORDER.find(list[id].is), int(not list[id].on), name_of(id).to_lower(), id])
		return k[0] < k[1])
	return ids


func yes(id: int) -> void:
	_tell({"yes": id})


func remove(id: int) -> void:
	_tell({"remove": id})


func block(id: int) -> void:
	_tell({"block": id})


func invite(id: int, code: String) -> void:
	_tell({"call": id, "code": code})


## Somebody in the room, after one of the two asked the other (Transport.bonds).
func met(id: int, name: String, card: Dictionary) -> void:
	var he := {"name": PlayerNames.decent(name), "card": Profile.checked(card)}
	_keep(id, he.name, he.card)
	if list.has(id):
		list[id].merge(he, true)
		told.emit()
	want()


## Somebody of that name is a friend already.
func knows(name: String) -> bool:
	return name != "" and list.values().any(func(one: Dictionary) -> bool: return one.is == "friends" and one.name == name)
