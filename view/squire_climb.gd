class_name SquireClimb
extends Node
## Squire Conquest's line to our server (net/worker, POST /account, do "climb"): it takes the first player's Squire there when he has
## changed, and holds the climb. One floor a Squire, by rating; the server picks the foe and gives a ticket for him, the fight runs here (a solo mode of
## view/solo_screen.gd) against the table that came with it, and its result moves both. A fight that is left is lost. Every answer is checked.

signal told  # an answer, or that there is none

const EVERY := 180.0  # seconds from one Squire sent to the next, out of the tower: the free plan counts every request
const AGAIN := 120.0  # and after no answer
const AWAY := "Squire Conquest cannot be reached now"
const LIVES := 3
const LOW := 4  # the painted floor a foe stands on while there are enough above him: some lie under it for a fall, some over it

static var now: SquireClimb = null  # where there is a server for it
static var on := false

var me := {}  # {id, place, rating, held, fell} as last told, {}: nothing yet
var floors: Array[Dictionary] = []  # some round him, the highest first: {id, place, fighter, level, rating, name, card, alt, won, lost}
var all := 0
var foe := {}  # who comes next, or is fought
var table: Squire = null  # his
var ticket := ""
var other := false  # the server gave another foe than the one on show
var moved := {}  # {from, to}: what the last fight did
var beaten := {}  # the last foe
var best: Array[Dictionary] = []  # the world's first hundred
var _tops := false  # they were asked for
var away := Vector3i.ZERO  # since his last visit: floors up, fights held, fights lost
var said := ""
var _next := 0
var _stage := ""
var _fights := false
var _due := {}  # a result the server has not heard yet
var _begin := false  # start() waits for what is under way
var _looks := false  # a visit has begun: the next answer tells what happened since the last
var _cards := false  # the ticket for the fight on show has come: its two cards are next
var _set := [-1000, ""]  # whom the fight made last is against: id, fighter
var _url := ""
var _http := HTTPRequest.new()
var _doing := ""
var _sending := 0
var _wait := 20.0  # the account's own load goes first


func _init(rooms: String) -> void:
	_url = rooms.replace("wss://", "https://").replace("ws://", "http://") + "/account"
	_http.timeout = 15.0
	_http.request_completed.connect(_answered)
	add_child(_http)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _doing != "" or on or SquireKeep.busy():
		return
	_wait = 10.0
	var p: Dictionary = Records.entry(Profile.name_of(), true)
	if p.is_empty() or Account.key() == "" or int(p["account"].get("rev", 0)) == 0:
		return
	if SquireKeep.mine() == null:  # he has an account, so he has fought: everybody has a Squire
		var who: String = Profile.best(p)
		SquireKeep.choose(who if who != "" else "knight")
	if not _due.is_empty():
		_ask("result", _due)
	elif SquireKeep.mine() != null and SquireKeep.mine().sent != _mark():
		_ask("page")


## What the server should have of him, as a number.
static func _mark() -> int:
	var q: Squire = SquireKeep.mine()
	var name: String = Profile.name_of()
	return [Account.key(), q.fighter, q.learned, q.fights, q.won, q.open, name, Profile.card(name, q.fighter), Profile.colour(name, q.fighter)].hash() if q != null else 0


## The floors round him, anew.
func look() -> void:
	_looks = true
	if _doing == "":
		_ask("result" if not _due.is_empty() else "page", _due)


func busy() -> bool:
	return _doing != ""


## The world's first hundred.
func top() -> void:
	if _doing != "":
		if not told.is_connected(top):
			told.connect(top, CONNECT_ONE_SHOT)
		return
	_tops = true
	_ask("page", {"from": 0, "count": 100})


## The fight on show begins: the ticket for it. Then `told`; without a ticket there is none, and `said` tells why.
func start() -> void:
	_begin = true
	if ticket != "" and _doing == "":  # one kept from a fight he backed out of
		_begin = false
		_call()
		told.emit.call_deferred()
	elif _doing == "":
		_ask("result" if not _due.is_empty() else "start", _due)


func _ask(what: String, more := {}) -> void:
	_doing = what
	var body: Dictionary = {"do": "climb", "what": what, "key": Account.key(), "slate": Records.SLATE}.merged(more)
	var q: Squire = SquireKeep.mine()
	_sending = 0
	if q != null and q.sent != _mark():
		_sending = _mark()
		var name: String = Profile.name_of()
		body["squire"] = {"data": JSON.stringify(q.to_data()), "rev": q.rev, "name": name if name != Records.NOBODY else "", "card": Profile.card(name, q.fighter),
			"alt": clampi(Profile.colour(name, q.fighter), 0, MatchRules.SEATS - 1), "open": q.open}
	if body["key"] == "" or _http.request(_url, [], HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		_take_answer.call_deferred({"error": "It needs your account" if body["key"] == "" else AWAY})


func _answered(result: int, status: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var json := JSON.new()
	var d: Variant = json.data if result == HTTPRequest.RESULT_SUCCESS and status == 200 and json.parse(body.get_string_from_utf8()) == OK else null
	_take_answer(d if d is Dictionary else {"error": AWAY})


func _take_answer(d: Dictionary) -> void:
	var what: String = _doing
	_doing = ""
	said = ""
	var tops: bool = _tops
	_tops = false
	if d.get("error") is String or not d.get("me") is Dictionary:
		said = "Play a fight first: then there is a place for you" if d.get("error") == "No such account" else str(d.get("error", AWAY)).left(60)
		if d.get("error") == "Not understood":
			_due = {}
		_begin = false
		_wait = AGAIN * (30.0 if d.get("error") == "Not understood" else 1.0)  # an older server
		told.emit()
		return
	_wait = EVERY
	if what == "result":
		_due = {}
		moved = {"from": _n(d["moved"].get("from")), "to": _n(d["moved"].get("to"))} if d.get("moved") is Dictionary else {}
	_mine(d)
	if tops:
		best = _listed(d)
	else:
		_read_floors(d)
	if what == "start":
		_take_foe(d)
	if _begin and what != "start":
		_ask("start")
		return
	_begin = false
	told.emit()


static func _n(v: Variant, low := 0, high := 1 << 40) -> int:
	return MatchRules._int(v, low, low, high)


## His own Squire there: the number of his save, and a newer one from another device.
func _mine(d: Dictionary) -> void:
	var q: Squire = SquireKeep.mine()
	me = {"id": _n(d["me"].get("id"), -1000), "place": _n(d["me"].get("place"), 1), "rating": _n(d["me"].get("rating")), "held": _n(d["me"].get("held")), "fell": _n(d["me"].get("fell"))}
	if q == null:
		return
	if d.get("newer") is String:
		var json := JSON.new()
		var theirs: Squire = Squire.from_data(json.data) if json.parse(d["newer"]) == OK else null
		if theirs != null and theirs.learned > q.learned:
			theirs.paused = q.paused
			theirs.open = q.open
			SquireKeep.take(theirs)
			q = theirs
		q.sent = 0  # the two together go back
		_wait = 5.0
	elif _sending != 0:
		q.sent = _sending
	q.rev = _n(d["me"].get("rev"))
	if _looks:
		_looks = false
		away = Vector3i(q.stood.x - me.place, me.held - q.stood.y, me.fell - q.stood.z) if q.stood.x > 0 else Vector3i.ZERO
		q.stood = Vector3i(me.place, me.held, me.fell)
	elif on:
		q.stood = Vector3i(me.place, me.held, me.fell)
	SquireKeep.save_file()


static func _checked(raw: Variant, place: int) -> Dictionary:
	if not raw is Dictionary or not raw.get("fighter") is String or not raw["fighter"] in Sim.fighter_list():
		return {}
	return {"id": _n(raw.get("id"), -1000), "place": place, "fighter": raw["fighter"], "level": MatchRules._int(raw.get("level"), 1, 1, Squire.MAX_LEVEL), "rating": _n(raw.get("rating")),
		"name": PlayerNames.decent(raw["name"]) if raw.get("name") is String else "", "card": Profile.checked(raw.get("card")), "alt": MatchRules._int(raw.get("alt"), 0, 0, MatchRules.SEATS - 1),
		"won": _n(raw.get("won"), 0, Squire.MAX_FIGHTS), "lost": _n(raw.get("lost"), 0, Squire.MAX_FIGHTS)}


func _listed(d: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	all = _n(d.get("all"))
	var place: int = _n(d.get("from"))
	for raw: Variant in d["floors"].slice(0, 100) if d.get("floors") is Array else []:
		place += 1
		var one: Dictionary = _checked(raw, place)
		if not one.is_empty():
			out.append(one)
	return out


func _read_floors(d: Dictionary) -> void:
	floors = _listed(d)
	_next = _n(d.get("next"), -1000)
	for f in floors:
		if f.id == foe.get("id"):
			foe.place = f.place
	if not _fights and ticket == "":
		var found: Array = floors.filter(func(f: Dictionary) -> bool: return f.id == _next)
		if found.is_empty():
			found = floors.filter(func(f: Dictionary) -> bool: return f.place == me.place - 1 or f.place == me.place + 1)
		if not found.is_empty():
			_meet(found[0])


func _meet(who: Dictionary) -> void:
	if who.id != foe.get("id"):
		_stage = StageView.IDS[randi() % StageView.IDS.size()]
	foe = who
	table = null


func _take_foe(d: Dictionary) -> void:
	if d.get("why") is String:
		said = d["why"].left(60)
	var one: Dictionary = _checked(d.get("foe"), maxi(int(me.place) - 1, 1))
	if one.is_empty() or not d.get("ticket") is String:
		return
	for f in floors:
		if f.id == one.id:
			one.place = f.place
	_meet(one)
	ticket = d["ticket"]
	_call()
	var json := JSON.new()
	table = Squire.from_data(json.data) if d["foe"].get("data") is String and json.parse(d["foe"]["data"]) == OK else null
	if table == null or table.fighter != one.fighter:  # the tower's own, or of a player whose game has sent none: he knows nobody, and fights as the CPU of his level
		table = Squire.new(one.fighter)
		table.learned = 5 * (one.level - 1) * (one.level - 1)


func _call() -> void:
	_cards = true
	other = _set != [foe.id, foe.fighter]


## Above him, not counting himself.
func above() -> int:
	return int(me.get("place", 1)) - 1


static func heading(n: int) -> String:
	return "Top of the world" if n == 0 else "%d Squire%s to the top" % [n, "" if n == 1 else "s"]


static func whose(f: Dictionary) -> String:
	return "%s's Squire" % f.name if f.name != "" else "The tower's own" if f.id < 0 else "A new player's Squire"


## The painted floor the next foe stands on (view/tower_screen.gd): near the top its own, else LOW, with enough above it.
func painted() -> int:
	return clampi(TowerScreen.SILLS.size() - int(foe.place), LOW, TowerScreen.SILLS.size() - 1)


## What the tower shows in place of Conquest's run.
func tower() -> Dictionary:
	var at: int = painted()
	var by: int = int(moved.get("from", 0)) - int(moved.get("to", 0))
	var steps: int = clampi(by, LOW - TowerScreen.SILLS.size() + 1, LOW)
	var n: int = TowerScreen.SILLS.size()
	var heads := PackedStringArray()
	heads.resize(n)
	var old: PackedStringArray = heads.duplicate()  # as his player last saw them
	var slides := {}  # floor -> the one he comes from
	var fresh: Array[int] = []  # the floors of who was not in sight
	var q: Squire = SquireKeep.mine()
	var seen := {}
	for f in floors:
		seen[f.id] = f.place
		var k: int = at + int(foe.place) - int(f.place)
		if k < 0 or k >= n:
			continue
		heads[k] = f.fighter
		if not q.seen.has(f.id):
			fresh.append(k)
			continue
		var from: int = at - steps if steps > 0 and f.id == beaten.id else at + int(foe.place) - int(q.seen[f.id])
		if from >= 0 and from < n:
			old[from] = f.fighter
		if from != k:
			slides[k] = clampi(from, 0, n - 1)
	if steps > 0:
		old[at - steps] = beaten.fighter
	for k: int in fresh.duplicate():
		if old[k] == "":
			old[k] = heads[k]
			fresh.erase(k)
	q.seen = seen
	SquireKeep.save_file()
	return {"heads": heads, "old": old, "slides": slides, "fresh": fresh, "mine": at + int(foe.place) - int(me.place), "up": by if not moved.is_empty() else away.x, "by": steps, "above": above(), "was": above() + by, "whose": whose(foe), "level": foe.level, "place": foe.place, "all": all, "rating": foe.rating,
		"won": foe.won, "lost": foe.lost}


# --- the solo mode's hooks (view/solo_screen.gd) ---

func setup() -> Dictionary:
	_set = [foe.id, foe.fighter]
	return {"picks": PackedStringArray([SquireKeep.mine().fighter, foe.fighter]), "stage": _stage, "lives": PackedInt32Array([LIVES, LIVES])}


## The two cards come up: from here on, leaving is losing.
func started() -> void:
	_cards = false
	_fights = true


## The ticket for the fight on show has come.
func called() -> bool:
	return _cards and ticket != ""


func finish(won: bool) -> void:
	if not _fights:
		return
	_fights = false
	_due = {"ticket": ticket, "won": won}
	ticket = ""
	beaten = foe
	moved = {}
	if _doing == "":
		_ask("result", _due)


## Out of the tower. A ticket not fought for yet is kept for the next time.
func leave() -> void:
	finish(false)
	on = false
	moved = {}
	_cards = false


## The line under the results' title.
func news() -> String:
	if _doing != "" or not _due.is_empty():
		return said if _doing == "" else "..."
	if moved.is_empty():
		return said
	var by: int = moved.from - moved.to
	if by == 0:
		return heading(above())
	return "%s %d floor%s      %s" % ["Up" if by > 0 else "Down", absi(by), "" if absi(by) == 1 else "s", heading(above())]
