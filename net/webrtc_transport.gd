class_name WebRtcTransport
extends Transport
## WebRTC data channels, peer to peer (docs/net/DESIGN.md §5, §6). A WebSocket to the rooms Worker hands out the
## seat and carries the offers, answers and ICE candidates; the game's packets then go straight between the
## players. Each peer has two channels: unordered with no resends (inputs) and reliable (control).
## The web export uses the browser's WebRTC. Desktop needs the webrtc-native extension, which is not installed.

var _ws := WebSocketPeer.new()
var _build := ""
var _hello := false
var _ice: Array = []
var _links: Dictionary = {}  # seat -> [WebRTCPeerConnection, inputs channel, control channel]


func open(url: String, build: String) -> void:
	_build = build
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
	if _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send_text(JSON.stringify({"lock": 1}))


func send(peer: int, data: PackedByteArray, reliable := false) -> void:
	var link: Array = _links.get(peer, [])
	if not link.is_empty() and link[2 if reliable else 1].get_ready_state() == WebRTCDataChannel.STATE_OPEN:
		link[2 if reliable else 1].put_packet(data)


func poll() -> Array:
	_poll_room()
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


func _poll_room() -> void:
	_ws.poll()
	var state: int = _ws.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN and not _hello:
		_hello = true
		_ws.send_text(JSON.stringify({"hello": _build, "seats": 4}))
	if state == WebSocketPeer.STATE_CLOSED and me < 0 and error == "":
		error = "Could not reach the room server"
	while _ws.get_available_packet_count() > 0:
		var msg: Variant = JSON.parse_string(_ws.get_packet().get_string_from_utf8())
		if msg is Dictionary:
			_on_room(msg)


## A message from the room. It is another machine's text: every field is checked before use.
func _on_room(msg: Dictionary) -> void:
	if msg.get("error") is String:
		error = msg.error
	elif msg.get("you") is float and msg.get("code") is String and msg.get("ice") is Array:
		me = int(msg.you)
		code = msg.code
		_ice = msg.ice
	elif msg.get("joined") is float:
		_link(int(msg.joined), true)  # the peer already in the room makes the offer
	elif msg.get("left") is float:
		drop(int(msg.left))
	elif msg.get("from") is float:
		var seat := int(msg.from)
		if msg.get("sdp") is String and msg.get("type") is String:
			var link: Array = _links[seat] if _links.has(seat) else _link(seat, false)
			if not link.is_empty():
				link[0].set_remote_description(msg.type, msg.sdp)
		elif msg.get("ice") is String and msg.get("mid") is String and msg.get("index") is float and _links.has(seat):
			_links[seat][0].add_ice_candidate(msg.mid, int(msg.index), msg.ice)


func _link(seat: int, offer: bool) -> Array:
	var pc := WebRTCPeerConnection.new()
	if seat < 0 or seat > 3 or pc.initialize({"iceServers": _ice}) != OK:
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
	_ws.send_text(JSON.stringify({"to": seat, "mid": mid, "index": index, "ice": candidate}))
