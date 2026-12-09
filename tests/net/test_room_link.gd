extends GutTest
## The game's side of the room server's WebSocket (net/webrtc_transport.gd), against a pretend room server on this
## PC: a WebSocket that seats the game as the host, as net/worker's Room does. No WebRTC is made, so it runs on
## desktop too.

var _server := TCPServer.new()
var _port := 0


func before_each() -> void:
	_port = 0
	for p in range(18765, 18785):
		if _server.listen(p, "127.0.0.1") == OK:
			_port = p
			break


func after_each() -> void:
	_server.stop()


## Polls both ends until `done` says so, for 2 s at most. `room` is [] until the game's WebSocket has arrived.
func _until(link: WebRtcTransport, room: Array, done: Callable) -> void:
	for t in 400:
		if room.is_empty() and _server.is_connection_available():
			var ws := WebSocketPeer.new()
			ws.accept_stream(_server.take_connection())
			room.append(ws)
		if not room.is_empty():
			var ws: WebSocketPeer = room[0]
			ws.poll()
			while ws.get_ready_state() == WebSocketPeer.STATE_OPEN and ws.get_available_packet_count() > 0:
				var msg: Variant = JSON.parse_string(ws.get_packet().get_string_from_utf8())
				if msg is Dictionary and msg.has("hello"):
					ws.send_text(JSON.stringify({"you": 0, "code": "TEST", "peers": [], "ice": []}))
		link.poll()
		if done.call():
			return
		OS.delay_msec(5)


## A game seated as the host of room TEST, and the room's end of its WebSocket in `room`.
func _host(room: Array) -> WebRtcTransport:
	assert_gt(_port, 0, "a free port for the pretend room server")
	var link := WebRtcTransport.new()
	link.open("ws://127.0.0.1:%d/room/new" % _port, "build")
	_until(link, room, func() -> bool: return link.me == 0)
	assert_eq([link.me, link.code, link.error], [0, "TEST", ""], "seated as the host")
	return link


## The room server holds a room only while its host's WebSocket is open: when that goes (the network, a new version
## of the server), friends are told there is no such room. The host must be told too, not left waiting for them.
func test_a_host_in_the_lobby_is_told_when_the_room_server_goes_away() -> void:
	var room: Array = []
	var link := _host(room)
	(room[0] as WebSocketPeer).close()
	_until(link, room, func() -> bool: return link.error != "")
	assert_string_contains(link.error, "room server")


## Once the match has started the players talk to each other directly: losing the room server then costs nothing.
func test_losing_the_room_server_after_the_start_is_no_error() -> void:
	var room: Array = []
	var link := _host(room)
	link.lock()
	(room[0] as WebSocketPeer).close()
	_until(link, room, func() -> bool: return link._ws.get_ready_state() == WebSocketPeer.STATE_CLOSED)
	assert_eq(link._ws.get_ready_state(), WebSocketPeer.STATE_CLOSED, "the room server is gone")
	link.poll()
	assert_eq(link.error, "", "the match goes on")
