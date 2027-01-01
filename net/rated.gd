class_name Rated
extends RefCounted
## A room's fights for rating (net/worker, Room.rated): the host picks Ranked or Honor Duel, the room shows both players the stake, both say
## yes, both games play the same fixed rules and tell the room how it ended. The ratings are the room's word alone: nothing here works one out.

const KINDS: PackedStringArray = ["", "ranked", "duel"]
const NAMES := {"": "Friendly", "ranked": "Ranked", "duel": "Honor Duel"}
const LIVES := 3
const PING_MS := 5000  # in such a fight the room tells by these who is still there (ALIVE_MS)
const ASK_MS := 10000  # this long without an offer: the room has none to make

signal go  # both said yes: the match is asked for

var mmr := {}  # seat -> his rating as the room said it: only who has an account
var want := ""  # the host's choice in the lobby, one of KINDS
var offer := {}  # open: {id, kind, me, them, win, lose}
var agreed := false  # I said yes to it
var going := ""  # the id both said yes to, until the match begins
var id := ""  # the running fight's, until the room has settled it
var kind := ""  # of the last one both agreed to
var result := {}  # the last one's: {won: 1, 0 or -1 for no contest, points, now}; the view takes it
var why := ""  # the room's words when nothing came of it; the view takes them
var _net: Transport
var stake := {"me": 0, "them": 0}  # the last offer: both ratings before the fight
var _owed := {}  # fight id -> [its stake, its kind]: begun here, and the room has not settled it yet
var _knocked := false
var _reported := false
var _asked := 0  # when the host asked for an offer, ms; 0: he has not
var _pinged := 0


func _init(net: Transport) -> void:
	_net = net


## The rules both games play, whatever the room's are: three lives, no clock, no dangers of the map, no advantage, no decider.
static func fixed(r: MatchRules) -> MatchRules:
	var out := MatchRules.new()
	out.lives = LIVES
	out.hazards = false
	out.sudden_death = false
	out.platforms = r.platforms
	out.alts = r.alts
	return out


## The host may pick what it is for: two are here and the room knows both. `people` on all computers together.
func offered(rules: MatchRules, people: int) -> bool:
	return _net.me == 0 and people == 2 and mmr.size() == 2 and rules.mode != MatchRules.Mode.LINEUP


func turn(way: int) -> void:
	want = KINDS[posmod(KINDS.find(want) + way, KINDS.size())]


## The host's Begin: the room makes the offer to both.
func ask(of: String) -> void:
	if _asked == 0 and offer.is_empty() and going == "" and id == "":
		_asked = Time.get_ticks_msec()
		_tell({"kind": of})


func asking() -> bool:
	return _asked > 0


func answer(yes: bool) -> void:
	if not offer.is_empty():
		_tell({"answer": offer.id, "yes": yes})
		agreed = yes
		if not yes:
			offer = {}


## The host's start names the fight it is, "" for none. It comes straight from him and may be here before the room's go.
func started(fight: String) -> void:
	if fight != "" and agreed and offer.get("id") == fight:
		going = fight
		kind = offer.kind
		offer = {}
	elif going != fight:
		going = ""


## A match of `many` begins; true: it is the one both agreed to. The room took nobody else since, so `many` is 2, or it counts for nothing.
func begins(many: int) -> bool:
	var counts: bool = going != "" and many == 2
	id = going if counts else ""
	if counts:
		_owed[id] = [stake, kind]
	going = ""
	_reported = false
	if not offer.is_empty():
		answer(false)  # a friendly match began instead
	return counts


func began() -> void:
	if id != "":
		_tell({"began": id})


func running() -> bool:
	return id != "" and not _reported


## How this game saw it end: the winner's seat (-1 nobody), the frame and the state's checksum, the same in both games.
func decided(seat: int, frame: int, sum: int) -> void:
	_report({"winner": seat, "frame": frame, "sum": sum})


## It broke off: the other is gone (or the games are at odds), or this window itself stood still.
func broke(mine: bool) -> void:
	_report({"left": 1} if mine else {"lost": 1})


func _report(end: Dictionary) -> void:
	if running():
		_reported = true
		_tell({"report": id}.merged(end))


func tick() -> void:
	var now: int = Time.get_ticks_msec()
	if (_net.rated or _net.friends) and not _knocked and _net.me >= 0:
		_knocked = true
		if _net.key != "":
			_tell({"account": _net.key, "slate": Records.SLATE})
	if _asked > 0 and now - _asked > ASK_MS:
		_asked = 0
		why = "The ratings cannot be reached now"
		_tell({"kind": ""})
	if id != "" and now - _pinged >= PING_MS:
		_pinged = now
		_net.tell_room("ping")
	for msg: Dictionary in _net.told:
		_read(msg)
	_net.told.clear()


func _tell(msg: Dictionary) -> void:
	_net.tell_room(JSON.stringify(msg))


## The room's words: another machine's, so every field is checked.
func _read(msg: Dictionary) -> void:
	if msg.get("mmr") is Array:
		mmr.clear()
		for one: Variant in msg.mmr:
			if one is Array and one.size() == 2 and one[0] is float and one[1] is float:
				mmr[int(one[0])] = clampi(int(one[1]), 0, 99999)
		if mmr.has(_net.me):
			Profile.rating = mmr[_net.me]
	elif msg.get("offer") is String and msg.get("kind") is String and msg.kind in KINDS and msg.kind != "":
		offer = {"id": msg.offer, "kind": msg.kind}
		for k: String in ["me", "them", "win", "lose"]:
			offer[k] = MatchRules._int(msg.get(k), 0, 0, 99999)
		stake = offer
		agreed = false
		_asked = 0
		result = {}
	elif msg.get("go") is String:
		if offer.get("id") == msg.go and agreed:
			going = msg.go
			kind = offer.kind
		offer = {}
		if going != "":
			go.emit()
	elif msg.get("result") is String and (_owed.has(msg.result) or (msg.result == going and going != "")):
		_keep(msg)
		if not msg.result in [going, id]:
			return  # of the fight before this one: only the records want it
		var seat: int = MatchRules._int(msg.get("winner"), -1, -1, NetGame.MOST - 1)
		if going == msg.result:
			why = "The fight for rating was called off"
		else:
			var won: int = -1 if seat < 0 else int(seat == _net.me)
			var moved: int = MatchRules._int(msg.get("points"), 0, 0, 99999)
			var way: int = 0 if won < 0 else moved if won == 1 else -moved
			result = {"won": won, "points": moved, "from": stake.me, "now": stake.me + way, "foe_from": stake.them, "foe_now": stake.them - way}
		going = ""
		id = ""
	elif msg.has("kind"):
		if msg.kind is String and msg.kind == "" and msg.get("why") is String:
			why = msg.why.left(60)
			_asked = 0
			offer = {}


## A settled fight goes into the first player's career, once: its id is owed no more.
func _keep(msg: Dictionary) -> void:
	var owed: Array = _owed.get(msg.result, [])
	_owed.erase(msg.result)
	var seat: int = MatchRules._int(msg.get("winner"), -1, -1, NetGame.MOST - 1)
	if owed.is_empty() or seat < 0:
		return  # called off, or no contest
	var at: Dictionary = owed[0]
	var won: bool = seat == _net.me
	var moved: int = MatchRules._int(msg.get("points"), 0, 0, 99999)
	Records.rated(Profile.name_of(), int(won), moved, at.me + (moved if won else -moved), owed[1] == "duel", at.them - at.me)


## `people` (NetGame.room_cards) with the rating on the card of each who has one.
func on(people: Array) -> Array:
	var out: Array = people.duplicate(true)
	var had := {}
	for one: Array in out:
		if mmr.has(one[0]) and not had.has(one[0]):
			one[2]["mmr"] = mmr[one[0]]
		had[one[0]] = true  # the friend beside him plays for nobody's
	return out


## The last result in a line.
func line() -> String:
	if result.is_empty():
		return ""
	if result.won < 0:
		return "%s: no contest, MMR %d" % [NAMES[kind], result.now]
	return "%s %s: MMR %d, %s%d" % [NAMES[kind], "won" if result.won == 1 else "lost", result.now, "+" if result.won == 1 else "-", result.points]
