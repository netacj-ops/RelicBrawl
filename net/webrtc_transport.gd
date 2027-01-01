class_name WebRtcTransport
extends Transport
## WebRTC data channels, peer to peer (docs/net/DESIGN.md §5, §6). A WebSocket to the rooms Worker hands out the
## seat and carries the offers, answers and ICE candidates; the game's packets then go straight between the
## players. Each peer has two channels: unordered with no resends (inputs) and reliable (control).
## The web export uses the browser's WebRTC. Desktop needs the webrtc-native extension, which is not installed.

var _ws := WebSocketPeer.new()
var relay_only := false  # a stranger is there: both go through the relay, so that neither learns the other's address
var _build := ""
var _hello := false
var _locked := false  # the match started: the room server is no longer needed, the players' own links say who left
var _played := false  # a match was played in this room: its players' links outlive their room sockets
var _ice: Array = []
var _links: Dictionary = {}  # seat -> [WebRTCPeerConnection, inputs channel, control channel]
var _due: Dictionary = {}  # seat -> when a connection to him was first expected, ms; gone once it is open
var _seen: Dictionary = {}  # seat -> the kinds of ICE candidates so far, {"mine relay": 2, "his host": 1, ...}
var _elders: Dictionary = {}  # seat -> true: in the room before me. Seats are handed out again, so not just the lower ones
var _retried: Dictionary = {}  # seat -> true: his link failed once and was made again (decision 167); the next failure is final
var _opened := 0
var _polled := 0  # when poll() last ran (at first: when the room was opened), ms
var _asked := 0
var _heard := 0  # when the room server last said anything, its "pong" included, ms
var _pinged := 0

const ROOM_MS := 10000  # this long without a seat from the room server: give up and say so
const LINK_MS := 25000  # this long without a connection to a player: give up and say why
const RETRY_MS := 10000  # the first try's limit: then the link is made again once, with LINK_MS more
const PING_MS := 20000  # in the lobby the room socket is idle: a "ping" this often, which the Worker answers "pong"
const DEAD_MS := 45000  # this long without a word from the room server: its socket is dead, though not closed
const LATER := "It lets players in again when the match ends: try then"  # added to the room's "already started"
## The browser's own report: does any connection go through the relay? Godot keeps its RTCPeerConnections to
## itself, so the page keeps a list of them as they are made. Web only; elsewhere route stays "".
const SPY := """(() => { if (window.rbPcs) return; const O = RTCPeerConnection; window.rbPcs = []; window.rbRoute = '';
	window.RTCPeerConnection = function (...a) { const pc = new O(...a); rbPcs.push(pc); return pc; };
	window.RTCPeerConnection.prototype = O.prototype;
	setInterval(async () => { let relay = false, any = false;
		for (const pc of rbPcs) { if (pc.connectionState !== 'connected') continue;
			const st = [...(await pc.getStats()).values()];
			const p = st.find((s) => s.type === 'candidate-pair' && s.nominated && s.state === 'succeeded'); if (!p) continue;
			any = true; relay = relay || [p.localCandidateId, p.remoteCandidateId].some((id) => (st.find((s) => s.id === id) || {}).candidateType === 'relay'); }
		window.rbRoute = any ? (relay ? 'relay' : 'direct') : ''; }, 2000); })()"""


## WebRTC is here: the browser's, or desktop's webrtc-native extension. The menu greys Host and Join out without it.
static func works() -> bool:
	return OS.has_feature("web") or not ClassDB.get_inheriters_from_class("WebRTCPeerConnectionExtension").is_empty()


func open(url: String, build: String) -> void:
	if not works():
		error = "Online play works in the browser version only"  # said before a room is made that nobody can connect to
		return
	_connect(url, build)


## open() without its check: the room's WebSocket alone works on any build (the tests use it).
func _connect(url: String, build: String) -> void:
	_build = build
	_opened = Time.get_ticks_msec()
	_polled = _opened
	_heard = _opened
	if OS.has_feature("web"):
		JavaScriptBridge.eval(SPY, true)
	if _ws.connect_to_url(url) != OK:
		error = "Could not reach the room server"


func close() -> void:
	_ws.close()
	for seat: int in _links:
		_links[seat][0].close()
	_links.clear()


func drop(peer: int) -> void:
	if _links.has(peer):
		_links[peer][0].close()
		_links.erase(peer)


func lock() -> void:
	_locked = true
	_played = true
	if me == 0 and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send_text(JSON.stringify({"lock": 1}))


## The match is decided: the room takes players again, for the rematch (decision 167). A room socket that is gone
## stays locked: then nobody can join, and its silence must not end this game.
func unlock() -> void:
	if not _locked or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	for seat: int in left:
		if seat in peers():
			return  # a player still linked lost his room socket: a newcomer could not reach him and would get his seat
	_locked = false
	_heard = Time.get_ticks_msec()  # the room was not pinged during the match: its silence starts now
	if me == 0:
		_ws.send_text(JSON.stringify({"lock": 0}))


func reopen(seats: PackedInt32Array) -> bool:
	if me != 0 or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return false
	for seat in seats:  # not a friend who has joined again on that seat since
		if seat != me and not left.has(seat) and not _links.has(seat) and not _due.has(seat):
			_ws.send_text(JSON.stringify({"kick": seat}))
	left.clear()
	_played = false  # a lobby as at first: no link outlives its room socket, and a dead room server is said
	_locked = false
	_heard = Time.get_ticks_msec()  # the room was not pinged during the match: its silence starts now
	_ws.send_text(JSON.stringify({"lock": 0}))
	return true


func befriend(seat: int) -> void:
	if _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		super(seat)
	else:
		take_bond({"befriend": seat, "why": "The room can no longer be reached"})


func tell_room(text: String) -> void:
	if _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send_text(text)


func send(peer: int, data: PackedByteArray, reliable := false) -> void:
	var link: Array = _links.get(peer, [])
	if not link.is_empty() and link[2 if reliable else 1].get_ready_state() == WebRTCDataChannel.STATE_OPEN:
		link[2 if reliable else 1].put_packet(data)


func poll() -> Array:
	var now := Time.get_ticks_msec()
	if now - _polled > 1000:
		# This game itself stood still (a hidden tab, a busy PC): that is not the room's or the players' silence.
		_opened += now - _polled
		_heard += now - _polled
		for seat: int in _due:
			_due[seat] += now - _polled
	_polled = now
	_poll_room()
	_check_links()
	var out: Array = []
	for seat: int in _links:
		var link: Array = _links[seat]
		link[0].poll()
		for n in [1, 2]:
			var ch: WebRTCDataChannel = link[n]
			while ch.get_ready_state() == WebRTCDataChannel.STATE_OPEN and ch.get_available_packet_count() > 0:
				out.append([seat, ch.get_packet(), n == 2])
	return out


func peers() -> PackedInt32Array:
	var out := PackedInt32Array()
	for seat: int in _links:
		var link: Array = _links[seat]
		if link[1].get_ready_state() == WebRTCDataChannel.STATE_OPEN and link[2].get_ready_state() == WebRTCDataChannel.STATE_OPEN:
			out.append(seat)
	return out


func joining() -> PackedInt32Array:
	var open_now := peers()  # a link that opened since the last poll() is still in _due: he is a peer, not both
	return PackedInt32Array(_due.keys().filter(func(seat: int) -> bool: return not seat in open_now))


func _poll_room() -> void:
	_ws.poll()
	var state: int = _ws.get_ready_state()
	var now := Time.get_ticks_msec()
	if _ws.get_available_packet_count() > 0:
		_heard = now
	if state == WebSocketPeer.STATE_OPEN and not _hello:
		_hello = true
		_ws.send_text(JSON.stringify({"hello": _build, "seats": NetGame.MOST}))
	if state == WebSocketPeer.STATE_OPEN and me >= 0 and (not _locked or (friends and key != "")) and now - _pinged >= PING_MS:  # in a match too: on the results the room is asked to make friends
		_pinged = now
		_ws.send_text("ping")
	if me < 0 and error == "" and (state == WebSocketPeer.STATE_CLOSED or now - _opened > ROOM_MS):
		error = "Could not reach the room server: check your internet and try again"
	elif me >= 0 and not _locked and error == "" and (state == WebSocketPeer.STATE_CLOSED or now - _heard > DEAD_MS):
		_ws.close()
		if _played:
			_locked = true  # after a match the players' own links carry the game: only joining is lost
		else:
			# The server holds a room only while its host's WebSocket is open: friends now get "No room with that code".
			# A guest's seat is gone too, and the host was told he left: not "the host left", which would blame his friend.
			error = "Lost the room server, so nobody can join this room: make a new one" if me == 0 else "Lost the room server: join again with the same code"
	while _ws.get_available_packet_count() > 0:
		var text := _ws.get_packet().get_string_from_utf8()
		var msg: Variant = JSON.parse_string(text) if text != "pong" else null  # the heartbeat's answer: not JSON
		if msg is Dictionary:
			_on_room(msg)


## A message from the room. It is another machine's text: every field is checked before use. One with "from" is a
## player's words, relayed: it is read first, so it is never taken for the room's own.
func _on_room(msg: Dictionary) -> void:
	if msg.has("from"):
		if not msg.from is float:
			return
		var seat := int(msg.from)
		if msg.get("sdp") is String and msg.get("type") is String:
			if msg.type == "offer" and _links.has(seat):  # he made the failed link again: so does this end, with a fresh wait
				drop(seat)
				_retried[seat] = true
				_due[seat] = Time.get_ticks_msec()
			var link: Array = _links[seat] if _links.has(seat) else _link(seat, false)
			if not link.is_empty():
				link[0].set_remote_description(msg.type, msg.sdp)
		elif msg.get("ice") is String and msg.get("mid") is String and msg.get("index") is float and _links.has(seat):
			_note(seat, "his", msg.ice)
			_links[seat][0].add_ice_candidate(msg.mid, int(msg.index), msg.ice)
	elif msg.get("error") is String:
		error = msg.error + ("\n" + LATER if msg.error == "That match has already started" else "")
	elif msg.get("you") is float and msg.get("code") is String and msg.get("ice") is Array:
		# The code goes on screen, into the join link and into the page's script: only a real one is kept.
		if me >= 0 or int(msg.you) < 0 or int(msg.you) >= NetGame.MOST or RegEx.create_from_string("^[A-Z0-9]{3,8}$").search(msg.code) == null:
			return
		me = int(msg.you)
		code = msg.code
		_ice = msg.ice
		if relay_only and not JSON.stringify(_ice).contains("turn"):
			error = "No relay is free now"
			return
		rated = msg.has("rated")
		friends = msg.has("friends")
		print("NET ice servers: %d, relay offered: %s" % [_ice.size(), JSON.stringify(_ice).contains("turn:")])
		if msg.get("peers") is Array:
			for seat: Variant in msg.peers:
				if seat is float:
					_due[int(seat)] = Time.get_ticks_msec()
					_elders[int(seat)] = true
	elif msg.get("joined") is float:
		var seat := int(msg.joined)
		if _played and seat in peers():  # the room gave away the seat of a player still linked here
			if me == 0 and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
				_ws.send_text(JSON.stringify({"kick": seat}))
				lock()
			return
		bonds.erase(seat)
		left.erase(seat)  # a rejoin: the last match's word about this seat is not about him
		_due[seat] = Time.get_ticks_msec()
		_link(seat, true)  # the peer already in the room makes the offer
	elif msg.get("left") is float:
		var seat := int(msg.left)
		_due.erase(seat)
		_elders.erase(seat)
		_seen.erase(seat)  # the seat is handed out again: a new friend's candidates start at 0
		_retried.erase(seat)  # and he gets his own retry
		if _locked or (_played and seat in peers()):
			left[seat] = true  # in a match his own link says if he left (NetGame): this may only be his room socket closing
			if not _locked and me == 0:
				lock()  # after the match: his seat is free in the room, and a newcomer must not get it
			return
		drop(seat)
		if seat == 0 and me > 0 and not _played:
			error = "The host left the room"  # also before the two were connected: joining never waits for ever
	elif friends and msg.has("befriend"):
		take_bond(msg)
	elif rated and ["mmr", "kind", "go", "result"].any(func(k: String) -> bool: return msg.has(k)):  # an offer has its kind
		told.append(msg)


## Counts a candidate by its kind: host (same network), srflx (through the router, found by STUN), relay (TURN).
func _note(seat: int, whose: String, candidate: String) -> void:
	var at := candidate.find(" typ ")
	var key := "%s %s" % [whose, candidate.substr(at + 5).get_slice(" ", 0) if at >= 0 else "?"]
	var seen: Dictionary = _seen.get_or_add(seat, {})
	seen[key] = int(seen.get(key, 0)) + 1


## A connection that opens is logged and no longer watched. One that does not open in time is given up, with the
## reason on screen: joining must never wait for ever.
func _check_links() -> void:
	var now := Time.get_ticks_msec()
	if OS.has_feature("web") and now - _asked > 1000:
		_asked = now
		route = str(JavaScriptBridge.eval("window.rbRoute || ''", true))
	var open_now := peers()
	for seat: int in _due.keys():
		var pc: WebRTCPeerConnection = _links[seat][0] if _links.has(seat) else null
		var state: int = pc.get_connection_state() if pc != null else -1
		var awaits: bool = _elders.has(seat) and not _retried.has(seat)  # only the offering end retries: its new offer may still come
		if seat in open_now:
			print("NET link to seat %d open after %d ms, candidates %s" % [seat, now - _due[seat], _seen.get(seat, {})])
			_due.erase(seat)
		elif not _retried.has(seat) and not _elders.has(seat) and (now - _due[seat] > RETRY_MS or state == WebRTCPeerConnection.STATE_FAILED):
			# One more try (a second ICE attempt often works): whoever offered offers again, the other waits for it.
			print("NET link to seat %d failed after %d ms, state %d: trying once more" % [seat, now - _due[seat], state])
			_retried[seat] = true
			_due[seat] = now
			drop(seat)
			_link(seat, true)
		elif now - _due[seat] > (RETRY_MS + LINK_MS if awaits else LINK_MS) or (state == WebRTCPeerConnection.STATE_FAILED and not awaits):
			var seen: Dictionary = _seen.get(seat, {})
			var why := "that game is not answering. Is its tab hidden or closed?"
			if seen.keys().any(func(k: String) -> bool: return k.begins_with("his")):
				why = "your two networks block each other" + ("" if seen.has("mine relay") else ", and no relay was offered")
			print("NET link to seat %d failed after %d ms, state %d, candidates %s" % [seat, now - _due[seat], state, seen])
			_due.erase(seat)
			if _elders.has(seat):
				error = "Could not connect to player %d: %s" % [seat + 1, why]  # he was here first: I am the one who cannot get in
			else:
				drop(seat)  # a newcomer who cannot reach me: the room goes on without him
				if me == 0 and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
					_ws.send_text(JSON.stringify({"kick": seat}))  # or a hidden tab holds his seat in the room for ever


func _link(seat: int, offer: bool) -> Array:
	var pc := WebRTCPeerConnection.new()
	if seat < 0 or seat >= NetGame.MOST or pc.initialize({"iceServers": _ice}.merged({"iceTransportPolicy": "relay"} if relay_only else {})) != OK:
		error = "Online play works in the browser version only"
		return []
	var fast: WebRTCDataChannel = pc.create_data_channel("inputs", {"negotiated": true, "id": 1, "ordered": false, "maxRetransmits": 0})
	var slow: WebRTCDataChannel = pc.create_data_channel("control", {"negotiated": true, "id": 2})
	if fast == null or slow == null:
		error = "Online play works in the browser version only"
		return []
	fast.write_mode = WebRTCDataChannel.WRITE_MODE_BINARY
	slow.write_mode = WebRTCDataChannel.WRITE_MODE_BINARY
	pc.session_description_created.connect(_on_sdp.bind(seat))
	pc.ice_candidate_created.connect(_on_ice.bind(seat))
	_links[seat] = [pc, fast, slow]
	if offer:
		pc.create_offer()
	return _links[seat]


func _on_sdp(type: String, sdp: String, seat: int) -> void:
	if _links.has(seat):
		_links[seat][0].set_local_description(type, sdp)
		_ws.send_text(JSON.stringify({"to": seat, "type": type, "sdp": sdp}))


func _on_ice(mid: String, index: int, candidate: String, seat: int) -> void:
	_note(seat, "mine", candidate)
	_ws.send_text(JSON.stringify({"to": seat, "mid": mid, "index": index, "ice": candidate}))
