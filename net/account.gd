class_name Account
extends Node
## The first player's account on the rooms server (net/worker, POST /account): a copy of his profile, so that clearing the browser loses
## nothing. His key is the profile's own (Records "key"), 16 random bytes; the server keeps only its hash. The written code is the same key
## in 26 letters, so nobody has to ask the server for it. Nothing here holds the game up: with no server he plays on, and it is tried again.

signal told  # something changed: the account's page draws itself anew

signal looked(page: Dictionary)  # look_up()'s answer: {page, rating, duels: [won, lost]} or {error}; `page` is a stranger's claim, to be checked

const LETTERS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"  # 5 bits each; none that reads like another
const CODE := 26
const EVERY := 60.0  # seconds from one copy to the next at least: the free plan counts every request
const AGAIN := 120.0  # and after no answer
const AWAY := "The accounts cannot be reached now"

static var page := Callable()  # says {"who": 0 everyone, 1 his room, 2 nobody; "page": his page's fields (net/worker PAGE)}; unset: none is sent

var page_code := ""  # his own page's public code, "" while not everyone may look. It has nothing to do with the key
var there := false  # the server has answered as one that keeps accounts
var said := ""  # the last thing that went wrong, or well, in words
var _url := ""
var _http := HTTPRequest.new()
var _doing := ""  # the request under way: "load", "save" or "delete"
var _key := ""  # the key it is about, and the last one loaded
var _loaded := ""  # the key whose copy has been read in
var _sent := ""  # the copy the server has
var _wait := 0.0
var _looks := HTTPRequest.new()
var _who := 1  # who may look, as the server has it
var _page := ""  # the page it has
var _fault := ""  # the words of the last thing that went wrong, off the page once it goes again
var _typed := ""  # a key from a written code: his once the server knows it


## `rooms`: the rooms' address, "wss://...".
func _init(rooms: String) -> void:
	_url = rooms.replace("wss://", "https://").replace("ws://", "http://") + "/account"
	_http.timeout = 15.0
	_http.request_completed.connect(_answered)
	add_child(_http)
	_looks.timeout = 15.0
	_looks.request_completed.connect(func(result: int, status: int, _headers: PackedStringArray, body: PackedByteArray) -> void: looked.emit(_page_of(_words(result, status, body))))
	add_child(_looks)


## A key goes only to our own rooms, or to some on this computer: a link can name others (?rooms=).
static func trusts(rooms: String) -> bool:
	return rooms in ["", NetGame.ROOMS] or RegEx.create_from_string("^ws://(localhost|127\\.0\\.0\\.1)(:[0-9]+)?$").search(rooms) != null


## The key a fight for rating is played under; "": he wants no account.
static func key() -> String:
	var p: Dictionary = Records.entry(Profile.name_of(), true)
	return "" if p.is_empty() or off(p) else str(p["key"])


static func off(p: Dictionary) -> bool:
	return p["account"].get("off", false)


## The written code, in groups: "ABCDE-FGHJK-...".
static func code_of(hex: String) -> String:
	var out := ""
	var bits := 0
	var have := 0
	for b in hex.hex_decode():
		bits = bits << 8 | b
		have += 8
		while have >= 5:
			have -= 5
			out += LETTERS[bits >> have & 31]
			bits &= (1 << have) - 1
	out += LETTERS[bits << (5 - have) & 31]
	var groups := PackedStringArray()
	for i in range(0, CODE, 5):
		groups.append(out.substr(i, 5))
	return "-".join(groups)


## The key in a written code, however it was typed; "": it is none.
static func key_of(code: String) -> String:
	var out := PackedByteArray()
	var bits := 0
	var have := 0
	var n := 0
	for ch in code.to_upper():
		if ch in "- ":
			continue
		var at: int = LETTERS.find(ch)
		if at < 0:
			return ""
		n += 1
		bits = bits << 5 | at
		have += 5
		if have >= 8:
			have -= 8
			out.append(bits >> have)
			bits &= (1 << have) - 1
	return out.hex_encode() if n == CODE and bits == 0 else ""


## The account of a written code is his from here on, with what this device has added to it.
func take(code: String) -> void:
	_typed = key_of(code)
	if _typed == "":
		_say("That is no account code")
	else:
		_ask("load", _typed)


## Everything about him goes off the server; what is on this device stays.
func forget() -> void:
	_ask("delete", key())


## After forget(): an account again, a new one.
func begin() -> void:
	Records.entry(Profile.name_of())["account"] = {}
	Records.save_file()
	_wait = 0.0
	_say("")


## Somebody's page by its public code: `looked` tells it.
func look_up(code: String) -> void:
	_looks.cancel_request()
	if _looks.request(_url, [], HTTPClient.METHOD_POST, JSON.stringify({"do": "look", "code": code.to_upper().replace("-", "").replace(" ", "")})) != OK:
		looked.emit.call_deferred({"error": AWAY})


static func _page_of(d: Dictionary) -> Dictionary:
	if d.get("error") is String:
		return {"error": d.error.left(60)}
	if not d.get("page") is Dictionary:
		return {"error": AWAY}
	var duels: Array = d.duels if d.get("duels") is Array and d.duels.size() == 2 else [0, 0]
	return {"page": d.page, "rating": MatchRules._int(d.get("rating"), 0, 0, 99999), "duels": duels.map(func(n: Variant) -> int: return MatchRules._int(n, 0, 0, 999999))}


## He changed who may look: told at once.
func tell_page() -> void:
	_wait = 0.0


func busy() -> bool:
	return _doing != ""


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _doing != "":
		return
	_wait = 5.0
	var p: Dictionary = Records.entry(Profile.name_of(), true)
	if p.is_empty():
		return
	if _loaded != p["key"]:
		if _key != p["key"]:
			Profile.rating = -1  # another name plays here now
		_ask("load", p["key"])
	elif not off(p) and (int(p["matches"]) > 0 or int(p["account"].get("rev", 0)) > 0):  # who only looks in leaves nothing there
		var copy: String = JSON.stringify(Profile.to_copy(Profile.name_of()))
		var own: Dictionary = page.call() if page.is_valid() else {}
		if copy != _sent or (not own.is_empty() and (own.who != _who or (own.who == 0 and JSON.stringify(own.page) != _page))):
			_ask("save", p["key"], int(p["account"].get("rev", 0)), copy, own)


func _ask(what: String, whose: String, rev := 0, data := "", own := {}) -> void:
	if _doing != "":
		_http.cancel_request()  # his own wish goes before a copy, which is made again
	_doing = what
	_key = whose
	if what == "save":
		_sent = data
		_page = JSON.stringify(own.page) if own.get("who") == 0 else ""
	if _http.request(_url, [], HTTPClient.METHOD_POST, JSON.stringify({"do": what, "key": whose, "rev": rev, "data": data}.merged(own))) != OK:
		_answered.call_deferred(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())
	told.emit()


func _answered(result: int, status: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var what: String = _doing
	_doing = ""
	_take_answer(what, _words(result, status, body))


static func _words(result: int, status: int, body: PackedByteArray) -> Dictionary:
	var d: Variant = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and status == 200 else null
	return d if d is Dictionary else {"error": AWAY}


## Another machine's words: every field is checked.
func _take_answer(what: String, d: Dictionary) -> void:
	var p: Dictionary = Records.entry(Profile.name_of())
	var typed: bool = what == "load" and _typed != "" and _key == _typed
	if typed:
		_typed = ""
	if p.is_empty() or (not typed and p["key"] != _key):
		return  # another name since
	var wrong: String = d.error if d.get("error") is String else ""
	there = there or (wrong != AWAY and wrong != "No accounts here")
	if d.has("gone") or (wrong == "No such account" and not typed and int(p["account"].get("rev", 0)) > 0):
		_gone(p)
		return
	if wrong == "No such account":
		if not typed:
			_loaded = _key
			_wait = 0.0
			_well()
		else:
			_say("No account has that code")
		return
	if wrong != "" or not d.get("rev") is float:
		_sent = ""
		_page = ""
		_wait = AGAIN
		_fault = wrong if wrong != "" else AWAY
		_say(_fault)
		return
	if typed:
		p["key"] = _key
	p["account"] = {"rev": int(d.rev), "off": false}
	if d.get("rating") is float:
		Profile.rating = int(d.rating)
	_who = MatchRules._int(d.get("who"), 1, 0, 2)
	page_code = d.code if d.get("code") is String and d.code.length() == 8 else ""
	_loaded = _key
	_wait = EVERY
	if d.get("data") is String:  # a load, or a save that came after another device's: both together go back
		_sent = d.data
		Profile.merge(Profile.name_of(), JSON.parse_string(d.data) if d.data != "" else {})
		_wait = 1.0
	Records.save_file()
	_well()
	if typed:
		_say("It is your account now")


## No account any more, and none comes by itself.
func _gone(p: Dictionary) -> void:
	p["account"] = {"rev": 0, "off": true}
	p["key"] = Crypto.new().generate_random_bytes(16).hex_encode()
	Records.save_file()
	_key = p["key"]
	_loaded = _key
	_sent = ""
	_who = 1
	_page = ""
	page_code = ""
	Profile.rating = -1
	_say("The account is deleted")


func _well() -> void:
	_say("" if said == _fault else said)


func _say(words: String) -> void:
	said = words
	told.emit()
