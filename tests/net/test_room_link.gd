extends GutTest
## The game's side of the room server's WebSocket (net/webrtc_transport.gd), against a pretend room server on this
## PC: a WebSocket that seats the game as the host, as net/worker's Room does. No WebRTC is made, so it runs on
## desktop too: the tests use _connect(), which is open() without its "browser only" check, and hand the room's
## messages to _on_room() where no socket is needed.

var _server := TCPServer.new()
var _port := 0
var _got: Array = []  # every text the game sent the pretend room server


func before_each() -> void:
	_port = 0
	_got = []
	for p in range(18765, 18785):
		if _server.listen(p, "127.0.0.1") == OK:
			_port = p
			break


func after_each() -> void:
	_server.stop()


## Polls both ends until `done` says so, for 2 s at most. `room` is [] until the game's WebSocket has arrived.
## The pretend room seats the game in `seat`; a guest finds the host there.
func _until(link: WebRtcTransport, room: Array, done: Callable, seat := 0) -> void:
	for t in 400:
		if room.is_empty() and _server.is_connection_available():
			var ws := WebSocketPeer.new()
			ws.accept_stream(_server.take_connection())
			room.append(ws)
		if not room.is_empty():
			var ws: WebSocketPeer = room[0]
			ws.poll()
			while ws.get_ready_state() == WebSocketPeer.STATE_OPEN and ws.get_available_packet_count() > 0:
				var text := ws.get_packet().get_string_from_utf8()
				_got.append(text)
				var msg: Variant = JSON.parse_string(text) if text.begins_with("{") else null
				if msg is Dictionary and msg.has("hello"):
					ws.send_text(JSON.stringify({"you": seat, "code": "TEST", "peers": [0] if seat > 0 else [], "ice": []}))
		link.poll()
		if done.call():
			return
		OS.delay_msec(5)


## A game seated as the host of room TEST, and the room's end of its WebSocket in `room`.
func _host(room: Array) -> WebRtcTransport:
	assert_gt(_port, 0, "a free port for the pretend room server")
	var link := WebRtcTransport.new()
	link._connect("ws://127.0.0.1:%d/room/new" % _port, "build")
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


## A guest whose own room socket goes is not told "the host left" (the room tells the host he left, and the host
## drops him): he is told it was the room server, and that the same code still works.
func test_a_guest_who_loses_the_room_server_in_the_lobby_is_told_so() -> void:
	var room: Array = []
	var link := WebRtcTransport.new()
	link._connect("ws://127.0.0.1:%d/room/TEST" % _port, "build")
	_until(link, room, func() -> bool: return link.me == 1, 1)
	assert_eq([link.me, link.error], [1, ""], "seated as a guest")
	(room[0] as WebSocketPeer).close()
	_until(link, room, func() -> bool: return link.error != "", 1)
	assert_eq(link.error, "Lost the room server: join again with the same code")


## In the lobby the room socket carries nothing for minutes: the game pings it, and a socket that has said nothing
## for DEAD_MS is dead though not closed (a lost network), so the player is told, not left waiting for ever.
func test_a_dead_room_socket_is_noticed_within_the_limit() -> void:
	var room: Array = []
	var link := _host(room)
	link._pinged = Time.get_ticks_msec() - WebRtcTransport.PING_MS
	_until(link, room, func() -> bool: return _got.has("ping"))
	assert_has(_got, "ping", "a ping every PING_MS while the room is open")
	link._heard = Time.get_ticks_msec() - WebRtcTransport.DEAD_MS + 1000
	link.poll()
	assert_eq(link.error, "", "not yet")
	link._heard = Time.get_ticks_msec() - WebRtcTransport.DEAD_MS - 1
	link.poll()
	assert_string_contains(link.error, "Lost the room server")
	var room2: Array = []
	var started := _host(room2)
	started.lock()
	started._heard = Time.get_ticks_msec() - WebRtcTransport.DEAD_MS - 1
	started.poll()
	assert_eq(started.error, "", "in a match the room is not needed: its silence is no error")


## The host who gives up on a newcomer asks the room to free his seat: a hidden tab must not hold it for ever.
func test_a_host_who_gives_up_on_a_newcomer_frees_his_seat() -> void:
	var room: Array = []
	var link := _host(room)
	link._due = {2: Time.get_ticks_msec() - WebRtcTransport.LINK_MS - 1000}
	link._retried = {2: true}  # his one retry failed too
	link._check_links()
	_until(link, room, func() -> bool: return _got.has(JSON.stringify({"kick": 2})))
	assert_has(_got, JSON.stringify({"kick": 2}))
	assert_eq(link.error, "")


## A seat is handed out again: the new friend on it starts with no ICE candidates counted, not the last one's.
func test_a_new_friend_on_a_freed_seat_starts_at_0() -> void:
	var link := _seated(0)
	link._note(2, "his", "candidate:1 1 udp 1 192.0.2.1 9 typ host")
	link._on_room({"left": 2.0})
	assert_false(link._seen.has(2))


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


## A stand-in for a WebRTC connection to another player: drop() closes it.
class FakeLink:
	var closed := false
	func close() -> void:
		closed = true


## A game in seat `seat` of room TEST, as the room's {you} seats it; `peers` are the seats already there.
func _seated(seat: int, peers: Array = []) -> WebRtcTransport:
	var link := WebRtcTransport.new()
	link._on_room({"you": float(seat), "code": "TEST", "peers": peers, "ice": []})
	assert_eq([link.me, link.code, link.error], [seat, "TEST", ""], "seated")
	return link


## docs/net/DESIGN.md §11: online is browser only. A desktop host must hear it before he is given a room code that
## no friend can ever connect to (the full audit's WEB-4).
func test_a_build_without_webrtc_is_told_so_and_opens_no_room() -> void:
	if not ClassDB.get_inheriters_from_class("WebRTCPeerConnectionExtension").is_empty():
		pending("this build has WebRTC")
		return
	var link := WebRtcTransport.new()
	link.open("ws://127.0.0.1:%d/room/new" % _port, "build")
	assert_eq(link.error, "Online play works in the browser version only")
	for t in 40:
		link.poll()
		OS.delay_msec(5)
	assert_false(_server.is_connection_available(), "no room is asked for")


## "Joining never waits for ever" (DESIGN §3.0): a guest whose host goes before the two are connected is told, not
## left on "Joining room..." (the full audit's WEB-3).
func test_a_guest_is_told_when_the_host_leaves_the_lobby() -> void:
	var link := _seated(1, [0.0])
	link._on_room({"left": 0.0})
	assert_eq(link.error, "The host left the room")


## Once the match runs the players' own links say who left (NetGame's 5 s of silence). The room's {left} then only
## means that player's room socket closed, which costs nothing: his link is kept, and a host's is no error (the full
## audit's WEB-8). Before the start the room's word is the only news there is, so the link is dropped.
func test_in_a_match_the_rooms_word_drops_nobody() -> void:
	for started: bool in [false, true]:
		var link := _seated(1, [0.0])
		var pcs: Array = [FakeLink.new(), FakeLink.new()]
		link._links = {0: [pcs[0], null, null], 2: [pcs[1], null, null]}
		if started:
			link.lock()
		link._on_room({"left": 2.0})
		link._on_room({"left": 0.0})
		assert_eq([pcs[0].closed, pcs[1].closed, link._links.size()], [false, false, 2] if started else [true, true, 0], "started: %s" % started)
		assert_eq(link.error, "" if started else "The host left the room", "started: %s" % started)
		assert_eq(link.left.keys(), [2, 0] if started else [], "in a match it is kept as a hint for NetGame")
		link._links.clear()


## The room relays what the players send each other with {from: seat}. Such a message is another player's words and
## never the room's own: it cannot move a seat, rename the room, hand over ICE servers or end the session (the full
## audit's WEB-9).
func test_a_relayed_message_is_never_the_rooms_own() -> void:
	var link := _seated(1, [0.0])
	link._on_room({"you": 3.0, "code": "EVIL9", "ice": [{"urls": ["turn:evil.example"]}], "from": 2.0})
	link._on_room({"error": "Your account is banned", "from": 2.0})
	link._on_room({"left": 0.0, "from": 2.0})
	assert_eq([link.me, link.code, link._ice, link.error], [1, "TEST", [], ""])


## The room's code goes on screen, into the join link and into the page's script: only a real code is kept (the full
## audit's WEB-5). Nor a seat outside the room's four.
func test_only_a_real_seat_and_room_code_are_taken() -> void:
	for msg: Dictionary in [{"you": 0.0, "code": "');alert(document.domain);('", "ice": []}, {"you": 0.0, "code": "ab", "ice": []},
			{"you": 9.0, "code": "TEST", "ice": []}, {"you": -2.0, "code": "TEST", "ice": []}]:
		var link := WebRtcTransport.new()
		link._on_room(msg)
		assert_eq([link.me, link.code], [-1, ""], str(msg))


## A page that was not running (a join link opened in a background tab) must not count that time as the room
## server's silence: the answer that waited is read, not "Could not reach the room server" (the full audit's WEB-11).
func test_time_the_game_stood_still_is_not_the_room_servers_silence() -> void:
	var room: Array = []
	var link := WebRtcTransport.new()
	link._connect("ws://127.0.0.1:%d/room/new" % _port, "build")
	link.poll()
	link._opened -= 20000  # as if the last poll was 20 s ago
	link.set("_polled", Time.get_ticks_msec() - 20000)
	link._due[1] = Time.get_ticks_msec() - 40000  # and a player was expected 20 s before that
	link._retried[1] = true  # on his retry: 25 s to go, not 10
	_until(link, room, func() -> bool: return link.me == 0 or link.error != "")
	assert_eq([link.me, link.error], [0, ""], "seated once it runs again")
	assert_true(link._due.has(1), "and the wait for a player has 5 s left")


## "The one who joined later is the one who leaves" (DESIGN §3.0). A freed seat is handed out again, so a lower
## seat is not always an older player: the seats the room listed in my {you} were there first, a {joined} one came
## after me (the full audit's WEB-13).
func test_the_later_joiner_is_the_one_who_leaves() -> void:
	var late: int = Time.get_ticks_msec() - WebRtcTransport.LINK_MS - 1000
	var link := _seated(2, [0.0])
	link._retried = {0: true, 1: true}  # each one's retry failed too
	link._due = {1: late}  # seat 1 was freed and taken again after me: he cannot reach me
	link._check_links()
	assert_eq(link.error, "", "the room goes on without the newcomer")
	link._due = {0: late}  # the host was here first: I cannot get in
	link._check_links()
	assert_string_contains(link.error, "Could not connect to player 1")


class OpenChannel extends WebRTCDataChannelExtension:
	func _get_ready_state() -> WebRTCDataChannel.ChannelState:
		return WebRTCDataChannel.STATE_OPEN
	func _get_available_packet_count() -> int:
		return 0


class SomePc:
	func close() -> void:
		pass
	func poll() -> void:
		pass


## joining(): the seats the room seated whose link is not open yet (the full audit's NET-3 review).
func test_joining_through_a_seats_life() -> void:
	var t := WebRtcTransport.new()
	t._on_room({"you": 0.0, "code": "TEST", "peers": [], "ice": []})
	assert_eq(Array(t.joining()), [], "the host, alone")
	t._due[2] = Time.get_ticks_msec()  # what {joined: 2} does, without its WebRTC link (desktop has none)
	assert_eq(Array(t.joining()), [2], "while his link is being made")
	t._on_room({"left": 2.0})
	assert_eq(Array(t.joining()), [], "he left or closed his tab")
	t._due[3] = Time.get_ticks_msec() - WebRtcTransport.LINK_MS - 1000
	t._retried[3] = true
	assert_eq(Array(t.joining()), [3])
	t._check_links()
	assert_eq(Array(t.joining()), [], "given up after 25 s")
	assert_eq(t.error, "", "a newcomer given up costs the host nothing")
	var guest := WebRtcTransport.new()
	guest._on_room({"you": 1.0, "code": "TEST", "peers": [0.0], "ice": []})
	assert_eq(Array(guest.joining()), [0], "a guest: the host he has not reached yet")


## Between a link opening and the next poll() he is still in _due and already in peers(): he must be listed once.
func test_a_link_that_opened_since_the_last_poll_is_a_peer_not_joining() -> void:
	var t := WebRtcTransport.new()
	t._on_room({"you": 0.0, "code": "TEST", "peers": [], "ice": []})
	t._due[1] = Time.get_ticks_msec()
	t._links[1] = [SomePc.new(), OpenChannel.new(), OpenChannel.new()]
	assert_eq([Array(t.peers()), Array(t.joining())], [[1], []])
	t._links.clear()


## Decision 167: a link that fails is made once more before anyone is told. Here the host was first, so only he
## retries, on his own clock: this guest waits RETRY_MS + LINK_MS for his new offer and never cuts the link itself,
## which could cut one that just opened at the host's end (review bot-net #9). The new offer gives a fresh wait
## (test_a_new_offer_for_a_linked_seat_replaces_the_link); without one, the join ends after both limits.
func test_a_failed_link_is_tried_once_more_before_giving_up() -> void:
	var link := _seated(1, [0.0])
	link._due = {0: Time.get_ticks_msec() - WebRtcTransport.LINK_MS - 1000}
	link._check_links()
	assert_eq(link.error, "", "not yet: his new offer may still come")
	assert_false(link._retried.has(0), "the retry is his")
	link._due[0] = Time.get_ticks_msec() - WebRtcTransport.RETRY_MS - WebRtcTransport.LINK_MS - 1000
	link._check_links()
	assert_string_contains(link.error, "Could not connect to player 1")
	var retried := _seated(1, [0.0])
	retried._retried[0] = true
	retried._due = {0: Time.get_ticks_msec() - WebRtcTransport.LINK_MS - 1000}
	retried._check_links()
	assert_string_contains(retried.error, "Could not connect to player 1", "after his retry: LINK_MS")


## The other end made the link again: his new offer replaces the failed link here, which waits afresh.
func test_a_new_offer_for_a_linked_seat_replaces_the_link() -> void:
	var link := _seated(1, [0.0])
	var old := FakeLink.new()
	link._links = {0: [old, null, null]}
	link._on_room({"from": 0.0, "type": "offer", "sdp": "v=0"})
	assert_true(old.closed, "the failed link is closed")
	assert_true(link._retried.has(0), "his retry is used")
	link._links.clear()
	if ClassDB.get_inheriters_from_class("WebRTCPeerConnectionExtension").is_empty():
		# no WebRTC on this build: the new link's engine calls fail here, as expected
		assert_engine_error_count(gut.error_tracker.get_errors_for_test().size(), "the new link was attempted")


## Decision 167: once the match is decided the room is reopened for the rematch: the host asks the room server, and
## every game pings the room again. A room socket that is gone stays locked: its silence must not end the game.
func test_the_room_is_reopened_for_the_rematch() -> void:
	var room: Array = []
	var link := _host(room)
	link.lock()
	link.unlock()
	_until(link, room, func() -> bool: return _got.has(JSON.stringify({"lock": 0})))
	assert_has(_got, JSON.stringify({"lock": 0}), "the host asks the room server")
	assert_false(link._locked)
	link.lock()
	(room[0] as WebSocketPeer).close()
	_until(link, room, func() -> bool: return link._ws.get_ready_state() == WebSocketPeer.STATE_CLOSED)
	link.unlock()
	link.poll()
	assert_true(link._locked, "a closed room stays locked")
	assert_eq(link.error, "", "and the match goes on")


## Review bot-net #1 and #3: after a played match (lock, then unlock for the rematch) the players' own links carry
## the game. A room socket lost then (closed, or silent DEAD_MS) only shuts the room: no error ends the session.
func test_after_a_match_losing_the_room_socket_ends_nothing() -> void:
	for dead: bool in [false, true]:
		var room: Array = []
		var link := _host(room)
		link.lock()
		link.unlock()
		assert_false(link._locked, "reopened")
		if dead:
			link._heard = Time.get_ticks_msec() - WebRtcTransport.DEAD_MS - 1
		else:
			(room[0] as WebSocketPeer).close()
			_until(link, room, func() -> bool: return link._ws.get_ready_state() == WebSocketPeer.STATE_CLOSED)
		link.poll()
		assert_eq(link.error, "", "dead %s: the session goes on" % dead)
		assert_true(link._locked, "dead %s: the room is shut again" % dead)
		_server.stop()
		before_each()


## After a played match the room's {left} for a player still linked is only his room socket: his link is kept (the
## host's too: no "The host left the room"), and the host shuts the room, so no newcomer gets the freed seat.
func test_after_a_match_the_rooms_left_keeps_a_live_link() -> void:
	var link := _seated(1, [0.0])
	link._links = {0: [SomePc.new(), OpenChannel.new(), OpenChannel.new()], 2: [SomePc.new(), OpenChannel.new(), OpenChannel.new()]}
	link.lock()
	link._locked = false  # unlock() with its room socket open
	link._on_room({"left": 2.0})
	link._on_room({"left": 0.0})
	assert_eq([Array(link.peers()), link.error, link.left.keys()], [[0, 2], "", [2, 0]])
	var host := _seated(0)
	host._links = {2: [SomePc.new(), OpenChannel.new(), OpenChannel.new()]}
	host.lock()
	host._locked = false
	host._on_room({"left": 2.0})
	assert_true(host._locked, "the host shuts the room again")
	assert_eq(Array(host.peers()), [2])
	link._links.clear()
	host._links.clear()


## A room that gave a still-linked player's seat to a newcomer: the host keeps the live link, kicks the newcomer and
## shuts the room. And unlock() keeps the room shut while a player whose room socket went is still linked.
func test_after_a_match_a_live_players_seat_is_not_handed_on() -> void:
	var room: Array = []
	var link := _host(room)
	var pc := SomePc.new()
	link._links = {2: [pc, OpenChannel.new(), OpenChannel.new()]}
	link.lock()
	link.left = {2: true}
	link.unlock()
	assert_true(link._locked, "a linked player lost his room socket: the room stays shut")
	link.left.clear()
	link.unlock()
	assert_false(link._locked)
	link._on_room({"joined": 2.0})
	_until(link, room, func() -> bool: return _got.has(JSON.stringify({"kick": 2})))
	assert_has(_got, JSON.stringify({"kick": 2}), "the newcomer is kicked")
	assert_same(link._links[2][0], pc, "the live link is kept")
	assert_true(link._locked, "and the room shut")
	link._links.clear()


## Review bot-net #3: a player who left in a match and rejoins on his seat is not still marked as left (which would
## drop him after LEFT_MS of silence, not TIMEOUT_MS).
func test_a_rejoin_clears_the_seats_left_mark() -> void:
	var link := _seated(0)
	link.left = {2: true}
	link._on_room({"joined": 2.0})
	assert_false(link.left.has(2))
	link._links.clear()
	if ClassDB.get_inheriters_from_class("WebRTCPeerConnectionExtension").is_empty():
		# no WebRTC on this build: the new link's engine calls fail here, as expected
		assert_engine_error_count(gut.error_tracker.get_errors_for_test().size(), "the new link was attempted")


func test_a_tab_closed_after_the_win_does_not_shut_the_room_for_good() -> void:
	var room: Array = []
	var link := _host(room)
	link._links = {1: [SomePc.new(), OpenChannel.new(), OpenChannel.new()], 2: [SomePc.new(), OpenChannel.new(), OpenChannel.new()]}
	link.lock()
	var g := NetGame.new(Tuning.new(), Moves.new(), link, Bot.think.bind(Bot.Mode.FIGHT))
	g._begin(1, 0, 1, PackedInt32Array([0, 1, 2]), PackedStringArray(["gladiator", "gladiator", "gladiator"]))
	g._reopen()
	assert_false(link._locked, "open for the rematch")
	link._on_room({"left": 2.0})
	assert_true(link._locked, "shut while his link still stands")
	g._take_over(2, g.session.known(2), PackedInt32Array())
	assert_false(link._locked, "he is dropped: the room takes him back")
	link._links.clear()


## A friend refused because the match runs gave up, though the room takes players again once it is decided
## (decision 167): the game adds that to the room's word.
func test_a_join_refused_for_a_running_match_says_to_try_later() -> void:
	var link := WebRtcTransport.new()
	link._on_room({"error": "That match has already started"})
	assert_eq(link.error, "That match has already started\n" + WebRtcTransport.LATER)
	var full := WebRtcTransport.new()
	full._on_room({"error": "That room is full"})
	assert_eq(full.error, "That room is full", "any other refusal as the room says it")


## The host's last friend dropped: the room is a lobby again under the same code (NetGame._to_lobby). A seat of the
## match the room never said left is put out of it (a hidden tab would hold it), the room is opened, and from here
## it is a lobby as at first: losing the room server is said. Without the room socket there is no lobby to go to.
func test_the_host_left_alone_makes_his_room_a_lobby_again() -> void:
	var room: Array = []
	var link := _host(room)
	link.lock()
	link._on_room({"left": 1.0})  # seat 1's room socket closed: nobody to put out
	assert_true(link.reopen(PackedInt32Array([0, 1, 2])))
	_until(link, room, func() -> bool: return _got.has(JSON.stringify({"lock": 0})))
	assert_has(_got, JSON.stringify({"kick": 2}), "seat 2 may still sit in the room")
	assert_does_not_have(_got, JSON.stringify({"kick": 1}))
	assert_eq([link._locked, link._played, link.left.size()], [false, false, 0], "a lobby as at first")
	(room[0] as WebSocketPeer).close()
	_until(link, room, func() -> bool: return link.error != "")
	assert_string_contains(link.error, "make a new one")
	assert_false(link.reopen(PackedInt32Array([0, 1])), "no room socket: no lobby")
	assert_false(_seated(1, [0.0]).reopen(PackedInt32Array([0, 1])), "never a guest")
