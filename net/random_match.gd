class_name RandomMatch
extends RefCounted
## Looks for somebody who looks too (net/worker/src/index.js, Lobby): one socket in a line until the server has found two with the
## same version, which then get a room of their own (`found`). The fight there is always the same: rules(), on one of MAPS.
## Who one may be paired with is told by pairs (a hash of both devices' numbers, the server's): nobody learns who another one is.

const MAPS: PackedStringArray = ["colosseum", "fjord", "temple", "castle", "pyramid", "swamp", "montsaintmichel"]  # one plain deck of the usual length
const MINUTES := 8
const REMATCH_MS := 1080000  # so long after the room was made its relay login, 30 minutes, still lasts for a whole fight
const ROOM_MS := 10000
const PING_MS := 20000
const DEAD_MS := 75000
const NEVERS := 100
## A hidden tab stands still, but its page does not: it goes on pinging, and calls with two notes and the tab's title.
const SPY := """(() => { if (window.rbLook) return; window.rbLook = 1; const O = WebSocket, name = document.title;
	window.WebSocket = class extends O { constructor(...a) { super(...a); if (!/\\/random$/.test(String(a[0]))) return;
		const t = setInterval(() => { if (this.readyState > 1) clearInterval(t); else if (document.hidden && this.readyState === 1) this.send('ping'); }, 30000);
		this.addEventListener('message', async (e) => { if (!document.hidden || !String(e.data.text ? await e.data.text() : e.data instanceof ArrayBuffer ? new TextDecoder().decode(e.data) : e.data).includes('"found"')) return;
			document.title = 'Opponent found!'; document.addEventListener('visibilitychange', () => { document.title = name; }, { once: true });
			try { const c = new AudioContext(), g = c.createGain(); g.gain.value = 0.15; g.connect(c.destination);
				[220, 330].forEach((f, i) => { const s = c.createOscillator(); s.type = 'sawtooth'; s.frequency.value = f; s.connect(g); s.start(c.currentTime + i * 0.35); s.stop(c.currentTime + 0.3 + i * 0.6); });
				setTimeout(() => c.close(), 2000); } catch {} }); } }; })()"""

const CLOSED := "Random match is closed for now"

static var closed := false  # the server said so at the start (net/account.gd)
static var path: String = "" if DisplayServer.get_name() == "headless" or OS.has_feature("movie") else "user://random.json"  # "": nothing read or kept
static var _id := ""
static var _never := PackedStringArray()
static var _last := ""  # the pair of the last fight: not the same one again at once, if somebody else waits

var found := {}  # {code, pass, foe} once somebody is there
var error := ""
var _ws := WebSocketPeer.new()
var _opened := false
var _said := ""
var _in := false  # the server has put him in the line
var _began := Time.get_ticks_msec()
var _heard := _began
var _pinged := _began
var _polled := _began


static func rules() -> MatchRules:
	var out := MatchRules.new()
	out.lives = 3
	out.time = MINUTES * 3600
	out.hazards = false
	return out


## Is this start, from a stranger's machine, the fight that was agreed?
static func fair(got: MatchRules, stage: String, seats: int) -> bool:
	var own := rules()
	own.alts = got.alts
	own.sudden = got.sudden  # the decider of a fight that ended level
	own.seats = got.seats
	return seats == 2 and stage in MAPS and own.to_dict() == got.to_dict()


static func _read() -> void:
	if _id != "":
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if path != "" and FileAccess.file_exists(path) else null
	if d is Dictionary and d.get("id") is String and RegEx.create_from_string("^[0-9a-f]{32}$").search(d.id) != null and d.get("never") is Array:
		_id = d.id
		for pair: Variant in d.never:
			if pair is String and _is_pair(pair):
				_never.append(pair)
	else:
		_id = Crypto.new().generate_random_bytes(16).hex_encode()
		_save()


static func _save() -> void:
	if path == "":
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"id": _id, "never": Array(_never)}))


static func _is_pair(text: String) -> bool:
	return RegEx.create_from_string("^[0-9a-f]{16}$").search(text) != null


## This device never meets that player again. The oldest goes when the list is full.
static func never_again(foe: String) -> void:
	_read()
	if _is_pair(foe) and not foe in _never:
		_never.append(foe)
		if _never.size() > NEVERS:
			_never.remove_at(0)
		_save()


## `back`: the pass of a room whose other player left before the fight: he is first in line again.
func open(url: String, build: String, back := "") -> void:
	_read()
	_opened = true
	_said = JSON.stringify({"look": build, "id": _id, "last": _last, "never": Array(_never), "back": back})
	if OS.has_feature("web"):
		JavaScriptBridge.eval(SPY, true)
	if _ws.connect_to_url(url + "/random") != OK:
		error = "Could not reach the room server"


func poll() -> void:
	if not _opened or error != "" or not found.is_empty():
		return
	var now := Time.get_ticks_msec()
	if now - _polled > 1000:  # this game stood still (a hidden tab): that is not the server's silence
		_began += now - _polled
		_heard += now - _polled
	_polled = now
	_ws.poll()
	var state: int = _ws.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN and _said != "":
		_ws.send_text(_said)
		_said = ""
	elif state == WebSocketPeer.STATE_OPEN and now - _pinged > PING_MS:
		_pinged = now
		_ws.send_text("ping")
	while _ws.get_available_packet_count() > 0:
		_heard = now
		var text := _ws.get_packet().get_string_from_utf8()
		if text != "pong":
			_take(JSON.parse_string(text))
	if error == "" and found.is_empty() and (state == WebSocketPeer.STATE_CLOSED or now - _heard > DEAD_MS or (not _in and now - _began > ROOM_MS)):
		error = "Lost the room server" if _in else "Could not reach the room server"


func _take(msg: Variant) -> void:
	if not msg is Dictionary:
		return
	if msg.get("error") is String:
		error = msg.error.left(100)
	elif msg.has("looking"):
		_in = true
	elif msg.get("found") is String and msg.get("pass") is String and msg.get("foe") is String and _is_pair(msg.foe) \
			and RegEx.create_from_string("^[A-Z0-9]{8}$").search(msg.found) != null and RegEx.create_from_string("^[0-9a-f]{32}$").search(msg.pass) != null:
		found = {"code": msg.found, "pass": msg.pass, "foe": msg.foe}
		_last = msg.foe


func close() -> void:
	_ws.close()
