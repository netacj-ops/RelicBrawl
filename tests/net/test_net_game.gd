extends GutTest
## The online session (net/net_game.gd) over the pretend network: the lobby, the host's start, a match for 2 to 4,
## a player dropping (the CPU takes over, the same on every peer) and the rematch. docs/net/DESIGN.md §8.

const Fixture := preload("res://tests/core/combat_fixture.gd")

var _hub: Dictionary
var _games: Array[NetGame] = []


## A loopback whose room has seated someone whose link is not open yet (WebRtcTransport knows him from {joined}).
class Opening extends LoopbackTransport:
	var opening := PackedInt32Array()
	func joining() -> PackedInt32Array:
		return opening


func _open(n: int, lives := 3) -> void:
	_hub = LoopbackTransport.hub(31, 2, 2, 50)
	_games.clear()
	for seat in n:
		var tuning := Tuning.new()
		tuning.lives = lives
		_games.append(NetGame.new(tuning, Fixture.moves(), LoopbackTransport.new(_hub, seat), Bot.think.bind(Bot.Mode.FIGHT)))


## Ticks every game still alive, each fighting with the CPU's brain as its player.
func _run(ticks: int) -> void:
	for t in ticks:
		LoopbackTransport.step(_hub)
		for g in _games:
			if g.over == "":
				g.tick(Bot.think(g.session.sim, g.me, Bot.Mode.FIGHT) if g.session != null else InputFrame.NEUTRAL)


## As if `g`'s tab had stood still past the limit. The clock must be old enough to say so: a run of this file alone waits.
func _hide(g: NetGame) -> void:
	while Time.get_ticks_msec() < NetGame.TIMEOUT_MS + 2:
		OS.delay_msec(50)
	g._ticked = Time.get_ticks_msec() - NetGame.TIMEOUT_MS - 1


## Every check frame two live games both took must match.
func _assert_same(games: Array[NetGame], more_than: int) -> void:
	var same := 0
	for g in games:
		assert_eq(g.over, "", "seat %d is still playing" % g.net.me)
		for f: int in g.session.sums:
			if games[0].session.sums.has(f):
				same += 1
				assert_eq(g.session.sums[f], games[0].session.sums[f], "seat %d at frame %d" % [g.net.me, f])
	assert_gt(same, more_than, "sync checks were compared")


func test_the_host_starts_a_four_player_match() -> void:
	_open(4)
	_run(1)
	assert_false(_games[0].can_start(), "not before every guest says he is connected to everyone")
	_games[1].confirm()
	_run(60)
	assert_null(_games[1].session, "a guest cannot start")
	assert_true(_games[0].can_start())
	assert_string_contains(_games[0].status, "Press Enter to start with 4 players")
	for g in _games:
		assert_string_contains(g.status, NetGame.KEEP_IN_FRONT, "seat %d is warned about a hidden tab" % g.net.me)
	assert_eq(_games[0].players().map(func(p: Dictionary) -> int: return p.seat), [0, 1, 2, 3])
	assert_true(_games[0].players().all(func(p: Dictionary) -> bool: return p.ready), "the host sees everyone ready")
	assert_eq(_games[2].players().filter(func(p: Dictionary) -> bool: return p.you).size(), 1)
	_games[0].confirm()
	_run(600)
	for seat in 4:
		assert_eq(_games[seat].me, seat)
		assert_eq(_games[seat].session.sim.fighters.size(), 4)
		assert_eq(_games[seat].session.delay, 1, "3 or 4 players: one more frame of delay (PLAN 8.3)")
	_assert_same(_games, 40)


func test_a_dropped_player_becomes_a_cpu_for_everyone() -> void:
	_open(3)
	_run(60)
	_games[0].confirm()
	_run(200)
	_games[2].leave()  # a guest closes his tab
	_run(700)
	var left: Array[NetGame] = [_games[0], _games[1]]
	for g in left:
		assert_true(g.is_bot(2), "seat %d sees the CPU in his place" % g.net.me)
		assert_string_contains(g.notice, "Player 3 left")
	assert_eq(left[0].session._bot_from[2], left[1].session._bot_from[2], "from the same frame")
	_assert_same(left, 30)
	assert_gt(left[0].session.sim.frame, 700, "the match went on")


## In a match the room's word that a player left is a hint, not a verdict (the full audit's WEB-8): it may only be
## his room socket closing. With it, 1 s of silence on his own link drops him (a closed tab is not waited on for the
## full 5 s); a player whose packets keep coming stays, whatever the room said.
func test_the_rooms_word_drops_a_player_only_if_his_link_is_silent_too() -> void:
	# [the room says seat 2 left, seat 2 goes on playing, he is dropped]
	for c: Array in [[true, false, true], [false, false, false], [true, true, false]]:
		_open(3)
		_run(60)
		_games[0].confirm()
		_run(100)
		var all: Array[NetGame] = _games.duplicate()
		if not c[1]:
			_games.remove_at(2)  # his game stops (a closed tab), with his link not yet seen as closed
		for g in _games:
			if c[0]:
				g.net.left[2] = true
		for k in 15:  # 1.5 s of real time, 300 ticks
			_run(20)
			OS.delay_msec(100)
		for g: NetGame in [all[0], all[1]]:
			assert_eq(g.is_bot(2), c[2], "seat %d, the room said he left: %s, he plays on: %s" % [g.net.me, c[0], c[1]])
		for g in all:
			g.leave()


func test_the_host_dropping_hands_over_to_the_next_seat() -> void:
	_open(3, 1)
	_games[1].fighter = "huscarl"
	_games[2].player_name = "Bo"
	_run(60)
	_games[0].stage_id = "temple"
	_games[0].confirm()
	_run(200)
	_games[0].leave()
	_run(700)
	var left: Array[NetGame] = [_games[1], _games[2]]
	assert_true(left[0].is_bot(0) and left[1].is_bot(0))
	_assert_same(left, 30)
	# The match ends at some point; then seat 1, now in charge, starts the next one for the two who are left.
	var waited := 0
	while waited < 200 and not (left[0].session.decided() and left[1].session.decided()):  # not sim.winner(): a guessed win is no ground for a rematch, and confirm() ignores it
		waited += 1
		_run(60)
	assert_lt(waited, 200, "somebody won")
	for g: NetGame in [left[1], left[0]]:  # the guest asks
		g.confirm()
	_run(40)
	assert_eq(left[0].session.sim.fighters.size(), 2, "a new match for the two")
	assert_eq(left[1].session.sim.fighters.size(), 2)
	assert_eq(left[1].me, 1)
	assert_eq([left[0].stage_id, left[1].stage_id], ["temple", "temple"], "the rematch keeps the stage, even with the host gone")
	for g in left:
		assert_eq(g.session.sim.fighter_names, PackedStringArray(["huscarl", "knight"]), "and each one's fighter")
		assert_eq([g.name_of(0), g.name_of(1)], ["P1", "Bo"], "and name (numbers as in this match)")
	_run(300)
	_assert_same(left, 5)


## One on one, a friend's closed tab or 5 s Wi-Fi gap ended the room, and its code with it. Now the host is back in
## his lobby under the same code: the friend joins again and they play. The friend, left alone, ends as before, and
## is told the code may still let him in.
func test_one_on_one_the_host_is_back_in_his_lobby_when_the_friend_leaves() -> void:
	_open(2)
	_run(60)
	_games[0].confirm()
	_run(120)
	var host: NetGame = _games[0]
	_games.pop_back().leave()
	_run(400)
	assert_eq(host.over, "", "the room lives")
	assert_null(host.session, "in the lobby again")
	assert_eq(host.ping_ms, -1, "the friend's ping left with him")
	assert_eq(host.notice, "Nobody else is left: the room is open again, same code")
	assert_string_contains(host.status, "Waiting for a friend to join...")
	(host.net as LoopbackTransport)._dropped.erase(1)  # his new link
	var tuning := Tuning.new()
	tuning.lives = 3  # as _open() gave the host
	_games.append(NetGame.new(tuning, Fixture.moves(), LoopbackTransport.new(_hub, 1), Bot.think.bind(Bot.Mode.FIGHT)))
	_games[1].fighter = "huscarl"
	_run(60)
	assert_true(host.can_start(), "the friend is back in, with the same code")
	host.confirm()
	_run(300)
	assert_eq(host.session.sim.fighter_names, PackedStringArray(["knight", "huscarl"]), "a new match, with his new pick")
	_assert_same(_games, 5)
	host.leave()
	_run(400)
	assert_eq(_games[1].over, "Everyone else left the game\nIf it was only the connection, join again with code TEST", "a guest left alone ends")


## With three or four, a host who loses everyone at once may be the one cut off, and the others play on in his room:
## he ends as before, and is promised no code (the room server holds a room only while he is in it).
func test_a_host_who_loses_two_players_at_once_ends_and_keeps_no_room() -> void:
	_open(3)
	_run(60)
	_games[0].confirm()
	_run(120)
	_games[2].leave()
	_games[1].leave()
	_run(400)
	assert_eq(_games[0].over, "Everyone else left the game")
	assert_false(_games[0].open_to_join(), "and his screen shows no code")


## Once the match is decided nobody plays on without him: both leaving at the results put him back in his lobby.
func test_a_host_whose_two_friends_leave_the_results_together_keeps_his_room() -> void:
	_open(3, 1)
	_run(60)
	_games[0].confirm()
	var waited := 0
	while waited < 200 and not _games.all(func(g: NetGame) -> bool: return g.session != null and g.session.decided()):
		waited += 1
		_run(60)
	assert_true(_games[0]._reopened, "decided")
	_games[2].leave()
	_games[1].leave()
	_run(400)
	assert_eq([_games[0].over, _games[0].session], ["", null], "his lobby again")


## A player whose own tab was hidden past the limit is dropped by the others. Back in front he read "The host left
## the room" or "Everyone else left the game": it blamed his friends and hid the cause. Now he is told it was his
## window, and how he gets back in.
func test_who_was_hidden_too_long_is_told_so_not_that_the_others_left() -> void:
	_open(2)
	_run(40)
	_hide(_games[1])
	_games[0].leave()  # the host dropped him meanwhile
	_run(10)
	assert_eq(_games[1].over, NetGame.HIDDEN + "\nJoin again with code TEST")
	_open(2)  # in a match of two the host is back in his lobby and puts him out of the room: the room's word comes first
	_run(60)
	_games[0].confirm()
	_run(120)
	assert_not_null(_games[1].session)
	_hide(_games[1])
	_games[1].net.error = "The host could not connect to you: join again with the same code"
	_games[1].tick(InputFrame.NEUTRAL)
	assert_eq(_games[1].over, NetGame.HIDDEN + "\nJoin again with code TEST")
	_games[0].leave()
	_open(3)
	_run(60)
	_games[0].confirm()
	_run(120)
	_hide(_games[2])
	_games[0].leave()
	_games[1].leave()
	_run(400)
	assert_eq(_games[2].over, NetGame.HIDDEN + "\nJoin again with code TEST when their match ends")


## With three or four, a guest who loses everyone is likely the one cut off: the others play on, and their room
## takes nobody until that match ends. He is told so, not sent to a code that is refused.
func test_a_guest_cut_off_from_a_match_of_three_is_told_when_the_code_works_again() -> void:
	_open(3)
	_run(60)
	_games[0].confirm()
	_run(120)
	_games[0].leave()
	_games[1].leave()
	_run(400)
	assert_eq(_games[2].over, "Everyone else left the game\nIf it was only the connection, join again with code TEST when their match ends")


## A player the others drop while they play on is told he can come back: their room takes players again when the
## match is decided. Not the host, whose leaving shuts the room.
func test_a_dropped_guest_is_told_how_to_come_back() -> void:
	_open(3)
	_run(60)
	_games[0].confirm()
	_run(120)
	_games[2]._control(1, {"bot": 2.0, "last": 0.0, "tail": []})  # the others hand his fighter to the CPU
	assert_eq(_games[2].over, "You lost the connection to the other players\nJoin again with code TEST when their match ends")
	_games[0]._control(1, {"bot": 0.0, "last": 0.0, "tail": []})
	assert_eq(_games[0].over, "You lost the connection to the other players")
	_games[1].leave()


## With the host gone the room server lets nobody new in, so the code on screen is dead: the others' games know it
## (view/main.gd then shows no code and copies no link), through their rematch too.
func test_the_code_is_dead_once_the_host_has_left() -> void:
	_open(3, 1)
	_run(60)
	_games[0].confirm()
	_run(200)
	assert_true(_games[0].open_to_join() and _games[1].open_to_join(), "the host is in")
	_games[0].leave()
	_run(700)
	var left: Array[NetGame] = [_games[1], _games[2]]
	assert_false(left[0].open_to_join() or left[1].open_to_join(), "they play on, and nobody new can join")
	var waited := 0
	while waited < 200 and not (left[0].session.decided() and left[1].session.decided()):
		waited += 1
		_run(60)
	for g in left:
		g.confirm()
	_run(40)
	assert_eq(left[0].session.sim.fighters.size(), 2, "the rematch of the two")
	assert_false(left[0].open_to_join() or left[1].open_to_join(), "nor in their rematch")
	for g in left:
		g.leave()


func test_a_guest_whose_host_leaves_the_lobby_is_told() -> void:
	_open(2)
	_run(40)
	_games[0].leave()
	_run(10)
	assert_eq(_games[1].over, "The host left the room")


func test_the_guests_get_the_hosts_stage_and_refuse_one_they_do_not_know() -> void:
	_open(2)
	_run(60)
	_games[0].stage_id = "castle"
	_games[0].confirm()
	_run(30)
	assert_eq(_games[1].stage_id, "castle")
	var session: Rollback = _games[1].session
	for stage: Variant in ["moon", 5.0]:
		_games[1]._take_start({"start": 5.0, "delay": 1.0, "match": 9.0, "seats": [0.0, 1.0], "stage": stage})
		assert_eq([_games[1].stage_id, _games[1].session], ["castle", session], "%s: refused whole, not guessed" % stage)


## The stage is the sim's too (MVP §1.3): both peers build the causeway's walk-off floor from the start message, and
## a match on it stays in sync.
func test_a_match_on_the_causeway_builds_it_on_every_peer_and_stays_in_sync() -> void:
	_open(2)
	_run(60)
	_games[0].stage_id = "causeway"
	_games[0].confirm()
	_run(30)
	for g in _games:
		var st: Stage = g.session.sim.stage
		assert_eq([g.stage_id, st.floor_left, st.floor_right, st.walk_off, st.blast_left], ["causeway", 0, 480 * Fighter.SUB,
			true, -240 * Fighter.SUB], "seat %d" % g.net.me)
	_run(600)
	_assert_same(_games, 10)


## A room on one of the maps of 22 December: both peers build its two platforms, and the match stays in sync.
func test_a_match_on_a_map_with_platforms_builds_them_on_every_peer_and_stays_in_sync() -> void:
	_open(2)
	_run(60)
	_games[0].stage_id = "citadel"
	_games[0].confirm()
	_run(30)
	for g in _games:
		assert_eq([g.stage_id, g.session.sim.stage.platforms.size()], ["citadel", 2], "seat %d" % g.net.me)
	_run(600)
	_assert_same(_games, 10)


## The host's PLATFORMS OFF goes with his rules: no peer has a platform.
func test_the_hosts_platforms_off_holds_on_every_peer() -> void:
	_open(2)
	_run(60)
	_games[0].stage_id = "citadel"
	_games[0].rules.platforms = false
	_games[0].confirm()
	_run(300)
	for g in _games:
		assert_eq([g.stage_id, g.rules.platforms, g.session.sim.stage.platforms.size()], ["citadel", false, 0], "seat %d" % g.net.me)
	_assert_same(_games, 10)


## The quay's platform rides by the frame number alone: the same place on every peer, rollbacks and all. With the
## room's Hazards off it stands on every peer.
func test_a_match_on_the_quay_stays_in_sync_with_the_platform_riding_and_standing() -> void:
	for hazards: bool in [true, false]:
		_open(2)
		_run(60)
		_games[0].stage_id = "quay"
		_games[0].rules.hazards = hazards
		_games[0].confirm()
		_run(600)
		for g in _games:
			var st: Stage = g.session.sim.stage
			assert_eq([g.stage_id, st.hazards, st.platforms.size()], ["quay", hazards, 1], "seat %d" % g.net.me)
			assert_gt(g.session.sim.frame, 400, "seat %d played on" % g.net.me)
			assert_eq(st.platforms[0].x, st.moving_left(g.session.sim.frame - 1), "seat %d: where the frame says" % g.net.me)
			assert_eq(st.platforms[0].x != 204 * Fighter.SUB, hazards, "seat %d, hazards %s: ridden off its rest place, or not" % [g.net.me, hazards])
		_assert_same(_games, 10)


## The full audit's NET-3. A friend who had his seat in the room but was still connecting when the host started is
## not in the match, and the host dropped his messages: he read "Waiting for the host to start..." for ever.
func test_a_friend_linked_only_after_the_start_is_told_it_began_without_him() -> void:
	_open(2)
	_run(60)
	_games[0].confirm()
	_run(30)
	assert_not_null(_games[1].session, "the two play")
	# The third friend had his seat in the room before the start; his links to the others open only now.
	_games.append(NetGame.new(Tuning.new(), Fixture.moves(), LoopbackTransport.new(_hub, 2), Bot.think.bind(Bot.Mode.FIGHT)))
	_run(300)
	assert_null(_games[2].session, "he is not in the match")
	assert_string_contains(_games[2].over, "started without you", "and he is told so, not left waiting for the host")
	_run(300)
	var playing: Array[NetGame] = [_games[0], _games[1]]
	_assert_same(playing, 5)
	assert_eq(Array(_games[0].net.peers()), [1], "he closed: the host no longer sees him")


## The full audit's NET-1. DESIGN 3.1: a player who cannot hear one other player tells the one in charge; he never decides alone. So one
## broken link between two guests costs one player, and the rest play on.
func test_a_broken_link_between_two_guests_costs_one_player() -> void:
	for n: int in [3, 4]:
		_open(n)
		_run(60)
		_games[0].confirm()
		_run(200)
		_games[n - 2].net.drop(n - 1)  # the last two guests lose each other; both still reach everyone else
		_games[n - 1].net.drop(n - 2)
		_run(700)
		var host: NetGame = _games[0]
		assert_eq(host.over, "", "%d players: the host, who hears everyone, plays on" % n)
		assert_true(host.is_bot(n - 2) != host.is_bot(n - 1), "%d players: one of the two became a CPU, not both" % n)
		var left: Array[NetGame] = []
		for g in _games:
			if not host.is_bot(g.me):
				left.append(g)
		assert_eq(left.size(), n - 1, "%d players: the rest play on" % n)
		_assert_same(left, 30)
		assert_gt(host.session.sim.frame, 700, "the match went on")


func test_the_host_cannot_start_while_a_friend_in_the_room_is_still_connecting() -> void:
	_hub = LoopbackTransport.hub(31, 2, 2, 50)
	_games.clear()
	var host_net := Opening.new(_hub, 0)
	host_net.opening = PackedInt32Array([2])  # the room said seat 2 joined; the link to him is not open yet
	_games.append(NetGame.new(Tuning.new(), Fixture.moves(), host_net, Bot.think.bind(Bot.Mode.FIGHT)))
	_games.append(NetGame.new(Tuning.new(), Fixture.moves(), LoopbackTransport.new(_hub, 1), Bot.think.bind(Bot.Mode.FIGHT)))
	_run(60)
	assert_false(_games[0].can_start(), "not while a friend who has his seat is still connecting")
	assert_string_contains(_games[0].status, "Player 3 is connecting")
	assert_eq(_games[0].status.find("Press Enter"), -1, "the screen does not offer a start without him")
	assert_eq(_games[0].players().map(func(p: Dictionary) -> Array: return [p.seat, p.ready]), [[0, true], [1, true], [2, false]])
	_games[0].confirm()
	_run(5)
	assert_null(_games[0].session, "not started without him")
	assert_string_contains(_games[0].status, "Starting as soon as everyone is connected")
	host_net.opening = PackedInt32Array()  # his links open
	_games.append(NetGame.new(Tuning.new(), Fixture.moves(), LoopbackTransport.new(_hub, 2), Bot.think.bind(Bot.Mode.FIGHT)))
	_run(60)
	assert_not_null(_games[0].session, "the early Enter is remembered")
	if _games[0].session != null:
		assert_eq(_games[0].session.sim.fighters.size(), 3, "with him in it")


func test_the_host_alone_with_a_friend_connecting_is_not_waiting_for_a_friend() -> void:
	_hub = LoopbackTransport.hub(31, 2, 2, 50)
	_games.clear()
	var host_net := Opening.new(_hub, 0)
	host_net.opening = PackedInt32Array([1])
	_games.append(NetGame.new(Tuning.new(), Fixture.moves(), host_net, Bot.think.bind(Bot.Mode.FIGHT)))
	_run(5)
	assert_string_contains(_games[0].status, "Player 2 is connecting")
	assert_string_contains(_games[0].status, "Connecting everyone...")
	assert_eq(_games[0].status.find("Waiting for a friend"), -1)
	assert_false(_games[0].can_start())
	_games[0].confirm()
	host_net.opening = PackedInt32Array()  # he gave up: the next friend's coming must not start it by itself
	_run(5)
	assert_false(_games[0]._start_wanted)
	assert_string_contains(_games[0].status, NetGame.ALONE)


func test_a_guest_lists_only_the_players_it_reached() -> void:
	_hub = LoopbackTransport.hub(31, 2, 2, 50)
	_games.clear()
	_games.append(NetGame.new(Tuning.new(), Fixture.moves(), LoopbackTransport.new(_hub, 0), Bot.think.bind(Bot.Mode.FIGHT)))
	var guest_net := Opening.new(_hub, 1)
	guest_net.opening = PackedInt32Array([2])  # a third player this guest has not reached yet
	_games.append(NetGame.new(Tuning.new(), Fixture.moves(), guest_net, Bot.think.bind(Bot.Mode.FIGHT)))
	_run(5)
	assert_eq(_games[1].players().map(func(p: Dictionary) -> int: return p.seat), [0, 1])


func test_the_start_carries_every_seats_fighter() -> void:
	_open(3)
	_games[0].fighter = "huscarl"
	_games[2].fighter = "huscarl"
	_run(60)
	_games[0].confirm()
	_run(30)
	for g in _games:
		assert_eq(g.session.sim.fighter_names, PackedStringArray(["huscarl", "knight", "huscarl"]), "seat %d" % g.net.me)
		assert_eq(g.session.sim.fighters[0]._t.weight, 110, "the Jarl's own tuning")
	_run(400)
	_assert_same(_games, 10)


## Each player's own colour (view/fighter_select.gd) rides in the rules, a guest's by way of his lobby message.
func test_the_start_carries_every_seats_colour() -> void:
	_open(3)
	_games[0].rules.alts = PackedInt32Array([1, 2, 3, -1])  # the host's own select: only his own place means anything here
	for g in _games:
		g.alt = [1, 3, 1][g.net.me]
	_run(60)
	_games[0].confirm()
	_run(30)
	for g in _games:
		assert_eq(Array(g.session.sim.rules.alts), [1, 3, 1], "seat %d" % g.net.me)
	_games[0]._start(PackedInt32Array([2]))  # player 2 left before the rematch
	_run(30)
	for g: NetGame in [_games[0], _games[2]]:
		assert_eq(Array(g.session.sim.rules.alts), [1, 1], "seat %d keeps his" % g.net.me)
	for bad: Array in [[7.0, 7], [-9.0, -1], [1e30, 7], [0.5, -1], ["2", -1], [null, -1], [2.0, 2]]:
		_games[0]._guest_said(2, {"links": 2.0, "alt": bad[0]})
		assert_eq(_games[0]._alts[2], bad[1], "told %s" % [bad[0]])


func test_a_friend_in_a_left_guests_seat_gets_none_of_his_pick_name_or_ready() -> void:
	_open(2)
	_games[1].fighter = "huscarl"
	_games[1].player_name = "Old"
	_run(60)
	assert_true(_games[0].can_start())
	_games[1].leave()
	_games.remove_at(1)
	_run(5)
	var fresh := NetGame.new(Tuning.new(), Fixture.moves(), LoopbackTransport.new(_hub, 1), Bot.think.bind(Bot.Mode.FIGHT))
	_games.append(fresh)
	LoopbackTransport.step(_hub)
	_games[0].tick(InputFrame.NEUTRAL)  # his link is open, he has said nothing yet
	assert_false(_games[0].can_start(), "not ready on the old guest's word")
	_run(60)
	_games[0].confirm()
	_run(30)
	for g in _games:
		assert_eq(g.session.sim.fighter_names, PackedStringArray(["knight", "knight"]), "seat %d" % g.net.me)
		assert_eq(g.name_of(1), "P2", "seat %d" % g.net.me)


func test_an_online_session_runs_at_most_two_catch_up_ticks_a_frame_and_puts_godots_setting_back() -> void:
	_games.clear()
	var before: int = Engine.max_physics_steps_per_frame
	var a := NetGame.new(Tuning.new(), Fixture.moves(), LoopbackTransport.new(LoopbackTransport.hub(1, 1, 0, 0), 0), Bot.think.bind(Bot.Mode.FIGHT))
	var b := NetGame.new(Tuning.new(), Fixture.moves(), LoopbackTransport.new(LoopbackTransport.hub(1, 1, 0, 0), 0), Bot.think.bind(Bot.Mode.FIGHT))
	assert_eq(Engine.max_physics_steps_per_frame, mini(NetGame.CATCH_UP, before))
	a = null
	assert_eq(Engine.max_physics_steps_per_frame, mini(NetGame.CATCH_UP, before), "one session is still on")
	b = null
	assert_eq(Engine.max_physics_steps_per_frame, before)


func test_a_start_with_an_unknown_fighter_is_refused_and_none_means_knights() -> void:
	_open(2)
	_games[1]._take_start({"start": 5.0, "delay": 1.0, "match": 9.0, "seats": [0.0, 1.0], "fighters": ["huscarl", "nobody"]})
	assert_null(_games[1].session, "refused whole, not guessed")
	_games[1]._take_start({"start": 5.0, "delay": 1.0, "match": 9.0, "seats": [0.0, 1.0], "fighters": ["huscarl"]})
	assert_null(_games[1].session, "one short")
	_games[1]._take_start({"start": 5.0, "delay": 1.0, "match": 9.0, "seats": [0.0, 1.0], "fighters": "huscarl"})
	assert_null(_games[1].session, "not a list")
	_games[1]._take_start({"start": 5.0, "delay": 1.0, "match": 9.0, "seats": [0.0, 1.0]})
	assert_eq(_games[1].session.sim.fighter_names, PackedStringArray(["knight", "knight"]))


func test_the_start_carries_every_seats_name_cleaned() -> void:
	_open(3)
	_games[0].player_name = "Host"
	_games[1].player_name = "<b>Evil</b> name that is long"
	_run(60)
	_games[0].confirm()
	_run(30)
	for g in _games:
		assert_eq([g.name_of(0), g.name_of(1), g.name_of(2)], ["Host", "bEvilb nam", "P3"], "seat %d" % g.net.me)


func test_a_guest_cleans_the_names_in_a_start_and_a_bad_list_means_the_defaults() -> void:
	_open(2)
	for bad: Variant in [["only one"], "Ann", 5.0]:
		_games[1]._take_start({"start": 5.0, "delay": 1.0, "match": 9.0, "seats": [0.0, 1.0], "names": bad})
		assert_not_null(_games[1].session, "a name never refuses the start: %s" % [bad])
		assert_eq([_games[1].name_of(0), _games[1].name_of(1)], ["P1", "P2"])
	_games[1]._take_start({"start": 5.0, "delay": 1.0, "match": 9.0, "seats": [0.0, 1.0], "names": ["[img]x.png[/img]", 7.0]})
	assert_eq([_games[1].name_of(0), _games[1].name_of(1)], ["imgxpngimg", "P2"])


## The review's NET bug: a DESYNC report must replay. Its seed, seats, stage, fighters and inputs rebuild the match
## to the same checksum.
func test_the_desync_report_replays_to_the_same_checksum() -> void:
	_open(2)
	_games[1].fighter = "huscarl"
	_run(60)
	_games[0].stage_id = "temple"
	_games[0].confirm()
	_run(400)
	var g: NetGame = _games[1]
	var report: Dictionary = JSON.parse_string(g.desync_report())
	var setup: Dictionary = report.match
	assert_eq([setup.stage, setup.fighters, setup.seats, int(setup.delay)], ["temple", ["knight", "huscarl"], [0.0, 1.0],
		g.session.delay])
	var at: int = g.session.sums.keys().max()
	var sim := Sim.new(setup.seats.size(), int(setup.seed), Tuning.new().lives, Tuning.new(), Fixture.moves(),
		PackedStringArray(setup.fighters), setup.stage, 0, MatchRules.from_dict(setup.rules))
	sim.start_left = int(setup.start_left)
	var inputs: Array = report.replay.inputs
	while sim.frame < at:
		sim.step(PackedInt32Array([int(inputs[0][sim.frame]), int(inputs[1][sim.frame])]))
	assert_eq(sim.checksum(), g.session.sums[at], "frame %d" % at)


## The match start's countdown (Sim.start_left) is sim state: every peer sets it at the agreed start, so all count
## the same frames and stay in sync through GO, and a rematch counts again.
func test_every_peer_holds_the_same_start_frames() -> void:
	_open(2, 1)
	_run(60)
	_games[0].confirm()
	var n := 0
	while (_games[0].session == null or _games[1].session == null) and n < 120:
		_run(1)
		n += 1
	for g in _games:
		assert_not_null(g.session, "seat %d started" % g.net.me)
		assert_eq(g.session.sim.start_left, maxi(Sim.START_COUNT - g.session.sim.frame, 0), "seat %d at frame %d" % [g.net.me, g.session.sim.frame])
		assert_gt(g.session.sim.start_left, 0, "the count is on")
	_run(Sim.START_COUNT + 80)
	_assert_same(_games, 8)
	for g in _games:
		assert_eq(g.session.sim.start_left, 0, "past GO")
	var waited := 0
	while waited < 200 and not (_games[0].session.decided() and _games[1].session.decided()):
		waited += 1
		_run(60)
	assert_lt(waited, 200, "somebody won")
	var old: Rollback = _games[1].session
	for g: NetGame in [_games[1], _games[0]]:  # the guest asks for the rematch
		g.confirm()
	n = 0
	while (_games[0].session == old or _games[1].session == old or _games[0].session.sim.frame == 0) and n < 120:
		_run(1)
		n += 1
	for g in _games:
		assert_eq(g.session.sim.start_left, Sim.START_COUNT - g.session.sim.frame, "the rematch counts again, seat %d" % g.net.me)


## The review's delay bug: the host hears only his own links. A guest's report of a slow link to another guest
## raises the input delay for everyone.
func test_a_slow_link_between_two_guests_raises_the_delay() -> void:
	_open(3)
	_run(60)
	_games[0]._control(2, {"links": 2.0, "fighter": "knight", "has": ["knight"], "ping": 250.0})  # guest 3 to guest 2: 250 ms
	_games[0].confirm()
	_run(30)
	for g in _games:
		assert_eq(g.session.delay, Rollback.delay_for(250, 3), "seat %d" % g.net.me)
	assert_gt(_games[0].session.delay, Rollback.delay_for(0, 3))


## A guest whose link opened but who then says nothing (his tab stopped) is dropped from the host's lobby after
## TIMEOUT_MS, so he cannot block the start for ever.
func test_a_silent_guest_is_dropped_from_the_lobby() -> void:
	_open(3)
	_run(60)
	var silent: NetGame = _games.pop_back()  # seat 2 stops ticking
	_run(20)
	assert_true(2 in _games[0].net.peers(), "not before the limit")
	_games[0]._heard[2] = Time.get_ticks_msec() - NetGame.TIMEOUT_MS - 1
	_run(1)
	assert_false(2 in _games[0].net.peers(), "dropped")
	assert_string_contains(_games[0].notice, "Player 3")
	assert_eq(_games[0].status.find("Player 3"), -1, "no longer listed")
	assert_true(1 in _games[0].net.peers(), "the guest who talks stays")
	silent.leave()


## Review of the merged fixes: a friend who left the lobby and comes back later is not judged by his old silence.
func test_a_returning_guest_is_not_dropped_for_his_old_silence() -> void:
	_open(2)
	_run(60)
	var host: NetGame = _games[0]
	_games.pop_back().leave()
	_run(5)
	assert_false(1 in host.net.peers(), "he left")
	assert_false(host._heard.has(1), "and his last word is forgotten")
	host._heard[1] = Time.get_ticks_msec() - NetGame.TIMEOUT_MS - 1  # as if a late packet had put it back
	_run(1)
	var back := LoopbackTransport.new(_hub, 1)
	_run(1)
	assert_true(1 in host.net.peers(), "back in, and not dropped on his first tick")
	back.close()


## The 4-player lag hunt (23 Dec): every game waits for the slowest and nobody could tell whose laptop it was.
func test_the_others_read_whose_computer_is_slow_and_he_reads_that_it_is_his() -> void:
	_open(3)
	_run(60)
	_games[0].confirm()
	_run(30)
	assert_eq(_games[2].me, 2)
	for t in 900:  # seat 2's page manages 3 ticks of every 4: 45 a second
		LoopbackTransport.step(_hub)
		for g in _games:
			if g.over == "" and (g != _games[2] or t % 4 != 3):
				g.tick(Bot.think(g.session.sim, g.me, Bot.Mode.FIGHT))
	for g in _games.slice(0, 2):
		assert_eq(g.over, "", "seat %d plays on" % g.net.me)
		assert_eq(g.slow, "P3's computer is running slow", "seat %d" % g.net.me)
	assert_eq(_games[2].slow, "", "he runs ahead of nobody")
	for t in NetGame.SLOW_TICKS + 1:
		_games[2].note_fps(40.0)
	_games[2]._note_slow(-1)
	assert_eq(_games[2].slow, NetGame.SLOW_ME, "his own slow frames tell him")
	_run(600)  # he keeps up again
	for g in _games.slice(0, 2):
		assert_eq(g.slow, "", "seat %d: the line is gone" % g.net.me)


## Decision 165: the host sets the input delay; every peer's session takes it, whatever the ping says.
func test_the_host_sets_the_input_delay() -> void:
	_open(2)
	_run(60)
	assert_string_contains(_games[0].status, "Input delay: %d frames (auto)" % Rollback.delay_for(_games[0].ping_ms, 2))
	_games[0].delay_choice = 3
	_run(1)
	assert_string_contains(_games[0].status, "Input delay: 3 frames (set by host)")
	_games[0].confirm()
	_run(30)
	for g in _games:
		assert_eq(g.session.delay, 3, "seat %d" % g.net.me)


## The 4-player lag hunt (23 Dec): the host's Left/Right set the whole room's input delay and only his lobby said so;
## and a room that became a lobby again kept the choice made for the friends who had left.
func test_every_player_reads_the_input_delay_and_an_emptied_room_is_on_auto_again() -> void:
	_open(3)
	_run(90)
	for g in _games.slice(1):
		assert_string_contains(g.status, "Input delay: ", "seat %d" % g.net.me)
		assert_string_contains(g.status, "frames (auto)", "seat %d" % g.net.me)
	_games[0].delay_choice = 4
	_run(40)
	for g in _games:
		assert_string_contains(g.status, "Input delay: 4 frames (set by host)", "seat %d" % g.net.me)
	_games[0]._to_lobby()
	assert_eq(_games[0].delay_choice, -1, "a lobby again: automatic")


## Decision 166: the lobby shows each link's quality, and how long a friend has been connecting.
func test_the_lobby_shows_link_quality_and_connecting_time() -> void:
	_hub = LoopbackTransport.hub(31, 2, 2, 50)
	var host_net := Opening.new(_hub, 0)
	_games = [NetGame.new(Tuning.new(), Fixture.moves(), host_net, Bot.think.bind(Bot.Mode.FIGHT)),
		NetGame.new(Tuning.new(), Fixture.moves(), LoopbackTransport.new(_hub, 1), Bot.think.bind(Bot.Mode.FIGHT))]
	_run(60)
	assert_string_contains(_games[0].status, "Player 2 is in   ping ")
	assert_string_contains(_games[1].status, "ping ", "a guest sees his own link")
	host_net.opening = PackedInt32Array([2])
	_run(1)
	_games[0]._since[2] -= 3000  # he has been connecting for 3 s
	_run(1)
	assert_string_contains(_games[0].status, "Player 3 is connecting... 3 s")
	assert_eq([NetGame.quality(-1), NetGame.quality(50), NetGame.quality(110), NetGame.quality(111)],
		["ping ?", "ping 50 ms, good", "ping 110 ms, fair", "ping 111 ms, slow"])


## Decision 166: a silent player is named, with the seconds left before the CPU takes him over (or, one on one,
## before the match ends), not a silent freeze.
func test_a_silent_player_is_named_with_a_countdown() -> void:
	for n in [3, 2]:
		_open(n)
		_games[n - 1].player_name = "Bo"
		_run(60)
		_games[0].confirm()
		_run(100)
		assert_eq(_games[0].waiting, "", "nobody is silent")
		var silent: NetGame = _games.pop_back()  # his game stops: nothing more comes from him
		_run(10)
		_games[0]._heard[n - 1] = Time.get_ticks_msec() - 2500
		_run(1)
		_games.append(silent)
		assert_eq(_games[0].waiting, "Waiting for Bo, %s in 3" % ("CPU takes over" if n > 2 else "the match ends"))
		for g in _games:
			g.leave()


## Decision 167: after the match a player who dropped joins the same room again and plays the rematch, with his
## new pick. Before, the room was shut and he was told the match had started without him.
func test_a_dropped_player_rejoins_the_room_for_the_rematch() -> void:
	_open(3, 1)
	_run(60)
	_games[0].confirm()
	_run(200)
	_games[2].leave()  # he drops: the CPU plays him
	_run(700)
	var left: Array[NetGame] = [_games[0], _games[1]]
	var waited := 0
	while waited < 200 and not (left[0].session.decided() and left[1].session.decided()):
		waited += 1
		_run(60)
	assert_lt(waited, 200, "the match was decided")
	for g in left:
		(g.net as LoopbackTransport)._dropped.erase(2)  # his new links
	var tuning := Tuning.new()
	tuning.lives = 1  # as _open() gave the others
	var back := NetGame.new(tuning, Fixture.moves(), LoopbackTransport.new(_hub, 2), Bot.think.bind(Bot.Mode.FIGHT))
	back.fighter = "huscarl"
	_games[2] = back
	_run(60)
	assert_eq(back.over, "", "he waits for the host, not told it started without him")
	assert_string_contains(left[0].notice, "Player 3 joined for the rematch")
	for g in left:
		g.confirm()
	_run(60)
	for g in _games:
		assert_not_null(g.session, "seat %d plays" % g.net.me)
		assert_eq(g.session.sim.fighters.size(), 3, "seat %d: three again" % g.net.me)
		assert_eq(g.session.sim.fighter_names[2], "huscarl", "seat %d: his new pick" % g.net.me)
		assert_false(g.is_bot(2), "seat %d: a person again" % g.net.me)
	_run(300)
	_assert_same(_games, 5)


## Review bot-net #8: the countdown promises the CPU only when another person would still be playing. With the only
## other person going silent (the rest already CPUs), the match ends, and the banner says so.
func test_the_banner_says_the_match_ends_when_no_other_person_is_left() -> void:
	_open(3)
	_run(60)
	_games[0].confirm()
	_run(100)
	var host: NetGame = _games[0]
	host._heard[1] = Time.get_ticks_msec() - 2500
	host._say_waiting(host.net.peers())
	assert_eq(host.waiting, "Waiting for P2, CPU takes over in 3")
	host._gone[2] = true  # the CPU plays seat 2 already
	host._say_waiting(host.net.peers())
	assert_eq(host.waiting, "Waiting for P2, the match ends in 3")
	for g in _games:
		g.leave()


## Review bot-net #5: after the match a friend who opened the invite, linked and then went silent (a hidden tab) does
## not hold the rematch for ever: as in the lobby, the host drops him after TIMEOUT_MS and the rematch starts.
func test_a_silent_newcomer_does_not_hold_the_rematch() -> void:
	_open(2, 1)
	_run(60)
	_games[0].confirm()
	var waited := 0
	while waited < 200 and not (_games[0].session.decided() and _games[1].session.decided()):
		waited += 1
		_run(60)
	assert_lt(waited, 200, "the match was decided")
	var silent := LoopbackTransport.new(_hub, 2)  # linked to both, and never says a word
	_run(10)
	var host: NetGame = _games[0]
	host.confirm()
	assert_eq(host.notice, "A player is joining: the rematch waits for him")
	host._heard[2] = Time.get_ticks_msec() - NetGame.TIMEOUT_MS - 1
	_run(1)
	assert_false(2 in host.net.peers(), "dropped")
	assert_eq(host.notice, "Player 3 did not answer and was dropped")
	var old: Rollback = host.session
	host.confirm()
	_games[1].confirm()
	_run(30)
	assert_false(host.session == old, "the rematch started")
	assert_eq(host.session.sim.fighters.size(), 2)
	silent.close()


## A ping waits for a drawn frame at each end to be read, so a slow page read a 2 ms wire as 170 ms and gave the room
## 3 frames of input delay (gate8_last.log). The lowest of the last 8 waited least: the link itself.
func test_the_ping_is_the_lowest_of_the_last_eight() -> void:
	_open(2)
	var g: NetGame = _games[0]
	g._pings.clear()
	g._ping_log.clear()
	for waited: int in [170, 160, 42, 180, 175]:  # a slow page: one ping in five was read almost at once
		g._read(1, NetGame._stamp(NetGame.PONG, Time.get_ticks_msec() - waited), false)
	assert_between(g._pings[1], 42, 44)
	assert_between(g.ping_ms, 42, 44, "and the input delay goes by it")
	for i in NetGame.PING_KEEP:  # the line really got worse: after 8 pings the old low one is forgotten
		g._read(1, NetGame._stamp(NetGame.PONG, Time.get_ticks_msec() - 120), false)
	assert_between(g._pings[1], 120, 122)
	NetGame.lowest_ping = false  # the switch back: the smoothed mean less the tick waits, as before
	g._pings.erase(1)
	g._read(1, NetGame._stamp(NetGame.PONG, Time.get_ticks_msec() - 52), false)
	assert_between(g._pings[1], 35, 36)
	NetGame.lowest_ping = true


## The next friend on a seat starts without the last one's pings: the lowest of them would count for four seconds.
func test_a_seat_left_forgets_its_ping() -> void:
	_open(2)
	var g: NetGame = _games[0]
	g._heard[3] = Time.get_ticks_msec()
	g._pings[3] = 10
	g._ping_log[3] = [10]
	_run(1)
	assert_false(g._pings.has(3) or g._ping_log.has(3))


## Only the picked fighters' art is read (twenty fighters do not fit in memory): the host tells everyone who is picked,
## and the match waits until every player has read all of them.
func test_the_start_waits_until_everyone_has_read_the_picked_fighters() -> void:
	_open(3)
	_games[1].fighter = "huscarl"
	_games[2].fighter = "shinobi"
	for g in _games:
		g.has = PackedStringArray([g.fighter])
	_run(90)
	for g in _games:
		var told := Array(g.room_picks)
		told.sort()
		assert_eq(told, ["huscarl", "knight", "shinobi"], "seat %d is told who is picked" % g.net.me)
	assert_false(_games[0].can_start(), "nobody has read the others' fighters")
	_games[0].has = _games[0].room_picks
	_games[1].has = _games[1].room_picks
	_run(60)
	assert_false(_games[0].can_start(), "seat 2 has not")
	_games[2].has = _games[2].room_picks
	_run(60)
	assert_true(_games[0].can_start())
	_games[0].confirm()
	_run(30)
	for g in _games:
		assert_eq(g.session.sim.fighter_names, PackedStringArray(["knight", "huscarl", "shinobi"]), "seat %d" % g.net.me)


func test_who_leaves_after_the_win_and_rejoins_is_waited_for_with_his_new_pick() -> void:
	_open(3, 1)
	_run(60)
	_games[0].confirm()
	var waited := 0
	while waited < 300 and not _games.all(func(g: NetGame) -> bool: return g.session != null and g.session.decided()):
		waited += 1
		_run(60)
	assert_lt(waited, 300, "decided")
	_run(10)
	_games[2].leave()
	_run(120)
	assert_true(_games[0].is_bot(2), "he is gone")
	for k in 2:
		(_games[k].net as LoopbackTransport)._dropped.erase(2)  # his new links
	var tuning := Tuning.new()
	tuning.lives = 1
	var back := NetGame.new(tuning, Fixture.moves(), LoopbackTransport.new(_hub, 2), Bot.think.bind(Bot.Mode.FIGHT))
	back.fighter = "chief"  # any fighter in Sim.fighter_list() but the Knight
	back.loading = true
	_games[2] = back
	_run(60)
	_games[0].confirm()
	_games[1].confirm()
	_run(20)
	assert_null(back.session, "the rematch waits: he is still reading his art")
	back.loading = false
	_run(60)
	_games[0].confirm()
	_run(20)
	assert_eq(_games[0].fighters[2], "chief", "his new pick")


## The room's rules (core/match_rules.gd) ride whole in the host's start message, with the stage: they make every
## peer's sim. A guest clamps what another machine sent, and a message with none means the game without rules: the
## tuning's stocks and no clock.
func test_the_hosts_rules_reach_every_sim_and_a_guest_clamps_them() -> void:
	_open(2)
	_run(60)
	_games[0].lives = 5
	_games[0].time_frames = 3 * 3600 + Sim.START_COUNT - Sim.GO_FRAMES
	assert_eq(_games[0].rules.time, 3 * 3600, "the rules' time is the time of play")
	_games[0].rules.launch = 150
	_games[0].rules.start = PackedInt32Array([0, 40])
	_games[0].stage_id = StageView.IDS[1]
	_games[0].confirm()
	_run(300)
	for g in _games:
		var sim: Sim = g.session.sim
		assert_eq(sim.start_lives, 5, "seat %d: the host's stocks" % g.net.me)
		assert_eq(sim.time_frames, _games[0].time_frames, "seat %d: his time limit" % g.net.me)
		assert_eq(sim.rules.to_dict(), _games[0].session.sim.rules.to_dict(), "seat %d: every rule" % g.net.me)
		assert_eq(sim.fighters[0]._t.launch_rate, 150, "seat %d: the launch rate" % g.net.me)
		assert_eq(g.rules.to_dict(), _games[0].rules.to_dict(), "seat %d: the room's rules, for the next start" % g.net.me)
		assert_eq(g.stage_id, StageView.IDS[1], "seat %d: the stage" % g.net.me)
		assert_eq(g._setup.rules, g.rules.to_dict(), "seat %d: in the desync report" % g.net.me)
	_assert_same(_games, 0)
	var start := {"start": 5.0, "delay": 1.0, "match": 9.0, "seats": [0.0, 1.0], "rules": {"lives": 5000.0, "time": -7.0,
		"launch": 500.0, "start": [999.0, "x"], "teams": [7.0, 0.0], "mode": 9.0, "hp": 1e9, "team_attack": "yes"}}
	_games[1]._take_start(start)
	var got: MatchRules = _games[1].session.sim.rules
	assert_eq(_games[1].session.sim.start_lives, StageSelect.STOCKS_MAX, "no more than the picker's most")
	assert_eq(_games[1].session.sim.time_frames, 0, "no time before the start")
	assert_eq([got.launch, Array(got.start), Array(got.teams), got.mode, got.hp, got.team_attack],
		[200, [300, 0], [1, 0], MatchRules.Mode.STAMINA, 300, false], "launch 500 is 200, start 999 is 300, a team of 7 is 1")
	start["rules"] = "soon"
	_games[1]._take_start(start)
	assert_eq(_games[1].rules.to_dict(), MatchRules.new().to_dict(), "not rules: the defaults")
	start.erase("rules")
	_games[1]._take_start(start)
	assert_eq(_games[1].session.sim.start_lives, 3, "none sent: the tuning's")
	assert_eq(_games[1].session.sim.time_frames, 0, "and no clock")
	assert_eq(_games[1].rules.to_dict(), MatchRules.new().to_dict())
	_games[0].lives = 150  # the command line's lives= has no cap of its own
	assert_eq(_games[0].lives, StageSelect.STOCKS_MAX, "the host caps his stocks as his guests do")
	_games[0].time_frames = 100
	assert_eq(_games[0].time_frames, 0, "a limit inside the countdown: no clock")


## The rules' stage choice Random: another stage each match, the same for all; a decider stays where the tie was.
func test_random_stages_change_from_match_to_match() -> void:
	_open(2)
	_run(60)
	_games[0].stage_id = "temple"
	_games[0].rules.stage_pick = MatchRules.StagePick.RANDOM
	_games[0].confirm()
	_run(30)
	assert_eq([_games[0].stage_id, _games[1].stage_id], ["temple", "temple"], "the first: as drawn before the room")
	_games[0].rules.sudden = true
	_games[0].rules.seats = PackedInt32Array([0, 1])
	_games[0]._start(PackedInt32Array([1]))
	_run(30)
	assert_eq(_games[1].stage_id, "temple", "the decider")
	_games[0]._start(PackedInt32Array([1]))
	_run(30)
	assert_ne(_games[0].stage_id, "temple")
	assert_eq(_games[1].stage_id, _games[0].stage_id)


## The host's lobby message names the next match's stage, so everybody reads its pictures before the start: his pick,
## and under Random the one drawn for the rematch, which then starts on it.
func test_everybody_hears_the_next_stage_before_it_starts() -> void:
	_open(2)
	_games[0].stage_id = "temple"
	_run(60)
	assert_eq(_games[1].room_stage, "temple", "the host's pick, in the lobby")
	_games[0].rules.stage_pick = MatchRules.StagePick.RANDOM
	_games[0].confirm()
	_run(30)
	var next: String = _games[0]._next_stage(_games.size())
	assert_ne(next, "temple", "Random: drawn before the rematch")
	assert_eq(_games[0]._next_stage(_games.size()), next, "and once")
	_games[0]._ticks = 2  # the tick the lobby message goes out on
	_games[0]._tell_picks(PackedInt32Array([1]))
	_run(10)
	assert_eq(_games[1].room_stage, next, "told while the results are up")
	_games[0]._start(PackedInt32Array([1]))
	_run(30)
	assert_eq([_games[0].stage_id, _games[1].stage_id], [next, next], "and the rematch is on it")
	_games[1]._control(0, {"picks": [], "stage": "no such stage"})
	assert_eq(_games[1].room_stage, next, "a stage nobody has is not taken")


## A decider (MatchRules.sudden) is a start message like any rematch's: the rules in it name who fights. Its seats
## are the last match's fighters, so with a player more or fewer it is a plain rematch.
func test_a_decider_rides_the_rematchs_start_message() -> void:
	_open(3)
	_run(60)
	_games[0].rules.sudden = true  # no match yet: there is nobody to decide between
	_games[0].rules.seats = PackedInt32Array([0, 2])
	_games[0].confirm()
	_run(30)
	for g in _games:
		assert_false(g.session.sim.rules.sudden, "seat %d: a first match is no decider" % g.net.me)
	_games[0].rules.sudden = true
	_games[0].rules.seats = PackedInt32Array([0, 2])
	_games[0]._start(PackedInt32Array([1, 2]))  # the host's Again, as _again() starts it
	_run(120)
	for g in _games:
		var sim: Sim = g.session.sim
		assert_true(sim.rules.sudden, "seat %d: the decider" % g.net.me)
		assert_eq(sim.fighters.map(func(f: Fighter) -> int: return f.lives), [1, 0, 1], "seat %d: one life for its two" % g.net.me)
		assert_eq(sim.fighters[1].state, Fighter.State.OUT, "seat %d: the third watches" % g.net.me)
	_assert_same(_games, 0)
	_games[0]._start(PackedInt32Array([1, 2]))
	_run(30)
	for g in _games:
		assert_false(g.session.sim.rules.sudden, "seat %d: a decider is one match" % g.net.me)
	_games[0].rules.sudden = true
	_games[0].rules.seats = PackedInt32Array([0, 2])
	_games[0]._start(PackedInt32Array([1]))  # the third left the room
	_run(30)
	assert_false(_games[1].session.sim.rules.sudden, "other seats than the last match's: a plain rematch")


## The rules' lists go by place: who stays keeps his start damage, team and colour when the seats change.
func test_the_rules_follow_the_players_when_someone_leaves_or_joins() -> void:
	_open(4)
	for g in _games:
		g.alt = 3 - g.net.me
	_run(60)
	var host: NetGame = _games[0]
	host.rules.teams = PackedInt32Array([0, 1, 0, 1])
	host.rules.start = PackedInt32Array([0, 50, 100, 150])
	host.confirm()
	_run(30)
	host._start(PackedInt32Array([2, 3]))  # player 2 left
	_run(30)
	for g: NetGame in [_games[0], _games[2], _games[3]]:
		var r: MatchRules = g.session.sim.rules
		assert_eq([Array(r.teams), Array(r.start), Array(r.alts)], [[0, 0, 1], [0, 100, 150], [3, 1, 0]], "seat %d" % g.net.me)
	host._start(PackedInt32Array([1, 2, 3]))  # and someone took his seat
	_run(30)
	for g in _games:
		var r: MatchRules = g.session.sim.rules
		assert_eq([Array(r.teams), Array(r.start), Array(r.alts)], [[0, 1, 0, 1], [0, 0, 100, 150], [3, 2, 1, 0]], "seat %d" % g.net.me)


func test_a_rematch_when_only_one_team_is_left_is_a_free_for_all() -> void:
	_open(4)
	_run(60)
	_games[0].rules.teams = PackedInt32Array([0, 0, 1, 1])
	_games[0].confirm()
	_run(30)
	_games[0]._start(PackedInt32Array([1]))  # players 3 and 4 left
	_run(120)
	for g: NetGame in [_games[0], _games[1]]:
		assert_eq([g.session.sim.rules.teams.size(), g.session.sim.winner()], [0, -1], "seat %d: they fight each other" % g.net.me)
	_assert_same([_games[0], _games[1]] as Array[NetGame], 0)


## A rematch of fewer cuts the teams and the start damage to who plays; the next lobby has them as picked.
func test_the_lobby_has_the_picked_teams_again_after_a_smaller_rematch() -> void:
	_open(4)
	_run(60)
	var host: NetGame = _games[0]
	host.rules.teams = PackedInt32Array([0, 1, 0, 1])
	host.rules.start = PackedInt32Array([0, 50, 100, 150])
	host.confirm()
	_run(30)
	host._start(PackedInt32Array([1]))  # players 3 and 4 left
	assert_eq([Array(host.rules.teams), Array(host.rules.start)], [[0, 1], [0, 50]])
	host._to_lobby()
	assert_eq([Array(host.rules.teams), Array(host.rules.start)], [[0, 1, 0, 1], [0, 50, 100, 150]])


## A decided match of `n` players, everyone still in the room.
func _decided(n: int) -> void:
	_open(n, 1)
	_run(60)
	_games[0].confirm()
	var waited := 0
	while waited < 300 and not _games.all(func(g: NetGame) -> bool: return g.session != null and g.session.decided()):
		waited += 1
		_run(60)
	assert_lt(waited, 300, "decided")
	_run(40)


func _fighters() -> Array:
	return _games.filter(func(g: NetGame) -> bool: return g.over == "").map(func(g: NetGame) -> Array: return Array(g.session.sim.fighter_names))


## The owner: "change characters at the end of an online match". Each tells every other; the next start has them all.
func test_guest_and_host_change_fighters_for_the_rematch() -> void:
	_decided(2)
	_games[1].choose(true)
	_run(10)
	assert_eq(_games[0].choice_line(), "P2 is choosing a fighter\n")
	_games[1].fighter = "huscarl"
	_games[1].alt = 2
	_games[1].choose(false)
	_run(10)
	assert_eq(_games[0].choice_line(), "P2: Jarl next\n")
	assert_eq(_games[1].choice_line(), "You: Jarl next\n")
	for g in _games:
		g.confirm()
	_run(400)
	assert_eq(_fighters(), [["knight", "huscarl"], ["knight", "huscarl"]], "the guest's")
	assert_eq(Array(_games[0].session.sim.rules.alts), [-1, 2], "and his colour")
	_assert_same(_games, 5)
	_decided(2)
	_games[0].choose(true)
	_games[1].choose(true)
	_games[0].fighter = "shinobi"
	_games[1].fighter = "chief"
	_games[0].choose(false)
	_games[1].choose(false)
	_run(10)
	for g: NetGame in [_games[1], _games[0]]:  # a guest may ask too
		g.confirm()
	_run(400)
	assert_eq(_fighters(), [["shinobi", "chief"], ["shinobi", "chief"]], "both")
	_assert_same(_games, 5)


func test_the_rematch_waits_for_who_is_choosing_but_not_for_ever() -> void:
	_decided(2)
	var old: Rollback = _games[0].session
	_games[1].choose(true)
	_run(10)
	_games[0].confirm()
	_run(40)
	assert_eq(_games[0].session, old, "it waits")
	assert_string_contains(_games[0].choice_line(), "P2 is choosing a fighter\nThe match starts in ")
	assert_between(_games[1].hurry(), 1, 20, "he is told how long he has")
	_games[1].fighter = "huscarl"
	_games[1].has = PackedStringArray(["knight"])
	_games[1].choose(false)
	_run(40)
	assert_eq([_games[0].hurry(), _games[1].hurry()], [-1, -1])
	assert_string_contains(_games[0].choice_line(), "Getting the match ready")
	assert_eq(_games[0].session, old, "until everyone has read the new fighter")
	_games[1].has = Sim.fighter_list()
	_run(60)
	assert_eq(_fighters(), [["knight", "huscarl"], ["knight", "huscarl"]], "then it starts by itself")
	_decided(2)
	old = _games[0].session
	_games[0].choose(true)  # the host himself must not hold it either
	_games[1].choose(true)
	_run(10)
	_games[1].confirm()
	_run(40)
	assert_eq(_games[0].session, old)
	_games[0]._open_until = 1  # both waits are long over
	_games[0]._until = 1
	_run(30)
	assert_eq(_fighters(), [["knight", "knight"], ["knight", "knight"]], "too long: the last fighters")
	assert_false(_games[0].choosing or _games[1].choosing)


func test_someone_leaving_while_he_chooses_holds_nobody_up() -> void:
	_decided(3)
	_games[2].fighter = "huscarl"
	_games[2].choose(true)
	_games[2].choose(false)
	_games[0].choose(true)
	_run(10)
	_games[1].confirm()
	_run(10)
	_games[0].leave()  # the host, choosing: seat 1 is in charge now, and knows seat 2's fighter
	_run(120)
	var left: Array[NetGame] = [_games[1], _games[2]]
	_games = left
	for g in _games:
		g.confirm()
	_run(400)
	assert_eq(_fighters(), [["knight", "huscarl"], ["knight", "huscarl"]])
	_assert_same(_games, 5)
	_decided(3)
	_games[2].choose(true)
	_run(10)
	_games[0].confirm()
	_games[1].confirm()
	_run(10)
	_games[2].leave()
	_run(120)
	assert_eq([_games[0].me, _games[0].session.sim.fighters.size()], [0, 2], "a guest who leaves: the rematch of the others starts")


func test_what_a_player_says_after_a_match_is_checked() -> void:
	_decided(3)
	var host: NetGame = _games[0]
	host._control(2, {"links": 2.0, "fighter": "nobody", "choosing": "yes", "hurry": 1e30, "seat": 1.0})
	assert_eq(host.choice_line(), "\n", "no such fighter, no such word: nothing changes, for him or another seat")
	assert_eq(_games[1].hurry(), 0)
	_games[1]._control(2, {"links": 2.0, "fighter": "huscarl", "hurry": 9.0})
	assert_eq(_games[1].hurry(), 0, "only who is in charge sets the countdown")
	_games[1]._control(0, {"links": 2.0, "hurry": 1e30})
	assert_between(_games[1].hurry(), -1, 20)
	host.rules.sudden = true  # a decider: the last match's fighters, whatever was taken since
	host.rules.seats = PackedInt32Array([0, 2])
	host.fighter = "shinobi"
	_games[2].fighter = "huscarl"
	_run(40)
	host._start(PackedInt32Array([1, 2]))
	_run(20)
	assert_eq(_fighters()[1], ["knight", "knight", "knight"])
	assert_true(host.session.sim.rules.sudden)
	host._control(2, {"links": 2.0, "fighter": "chief"})
	assert_eq(host._picks[2], "huscarl", "nothing is taken while a match runs")


## The next match's map, picked after the match by whoever is in charge: everybody is on it with those platforms, once;
## then the rules' Random draws again.
func test_who_is_in_charge_picks_the_next_map() -> void:
	_decided(3)
	var host: NetGame = _games[0]
	assert_eq(_games.map(func(g: NetGame) -> bool: return g.in_charge()), [true, false, false])
	_games[1].set_next_map("temple", false)
	host.set_next_map("nowhere", false)
	assert_eq([_games[1].next_map, host.next_map], ["", ""], "only who is in charge, and only a map there is")
	_games[1].choose(true, true)
	_run(10)
	assert_string_contains(host.choice_line(), "P2 is choosing a fighter", "nor does his word count")
	_games[1].choose(false)
	host.choose(true)
	_run(10)
	assert_eq(_games[1].choice_line(), "P1 is choosing a fighter\n")
	host.choose(true, true)
	_run(10)
	assert_eq(_games[1].choice_line(), "P1 is picking the map\n", "straight from the one select to the other")
	_games[2].leave()  # during the pick
	_run(120)
	_games.resize(2)
	_games[1].confirm()
	host.rules.stage_pick = MatchRules.StagePick.RANDOM
	host.set_next_map("temple", false)
	host.choose(false)
	_run(40)
	assert_eq([_games[1].room_stage, _games[1].room_platforms, _games[1].rules.platforms, host.rules.platforms], ["temple", false, true, true], "told ahead; the rules wait for the start")
	host.confirm()
	_run(200)
	for g in _games:
		assert_eq([g.stage_id, g.session.sim.rules.platforms, g.session.sim.fighters.size()], ["temple", false, 2])
	_assert_same(_games, 5)
	assert_eq(host.next_map, "", "for one match")
	host._start(PackedInt32Array([1]))
	_run(30)
	assert_ne(host.stage_id, "temple", "Random draws again")
	assert_eq(_games[1].stage_id, host.stage_id)


## A sudden death keeps the map and its platforms, and a map without room for all falls away with its platforms.
func test_a_picked_map_that_does_not_count() -> void:
	_decided(2)
	var host: NetGame = _games[0]
	var was: String = host.stage_id
	host.set_next_map("temple" if was != "temple" else "castle", false)
	host.rules.sudden = true
	host.rules.seats = PackedInt32Array([0, 1])
	assert_true(host.next_platforms())
	host._start(PackedInt32Array([1]))
	_run(30)
	for g in _games:
		assert_eq([g.stage_id, g.session.sim.rules.platforms, g.session.sim.rules.sudden], [was, true, true], "the decider")
	assert_eq(host.next_map, "")
	var small: Array = Array(StageView.IDS).filter(func(id: String) -> bool: return not Stage.holds(id, NetGame.MOST))
	if small.is_empty():
		return  # every map holds them all
	host.next_map = small[0]
	host._next_thin = false
	assert_true(host.next_platforms(NetGame.MOST))
	assert_ne(host._next_stage(NetGame.MOST), small[0])


## Too long over the map: the rematch starts on the last one. The host gone during his pick: the next one in charge picks.
func test_the_map_pick_holds_nobody_up() -> void:
	_decided(2)
	var old: Rollback = _games[0].session
	var was: String = _games[0].stage_id
	_games[0].choose(true, true)
	_run(10)
	_games[1].confirm()
	_run(40)
	assert_eq(_games[0].session, old, "it waits for the pick")
	assert_string_contains(_games[1].choice_line(), "P1 is picking the map\nThe match starts in ")
	_games[0]._open_until = 1  # both waits are long over
	_games[0]._until = 1
	_run(60)
	assert_ne(_games[0].session, old, "but not for ever")
	assert_eq([_games[0].stage_id, _games[1].stage_id], [was, was])
	_decided(3)
	_games[0].choose(true, true)
	_run(10)
	_games[0].leave()
	_run(120)
	var left: Array[NetGame] = [_games[1], _games[2]]
	_games = left
	assert_eq(_games.map(func(g: NetGame) -> bool: return g.in_charge()), [true, false], "the next one takes over")
	assert_false(_games[1].choice_line().contains("map"))
	_games[0].set_next_map("temple", false)
	assert_eq(_games[0].room_stage, "temple", "he reads it ahead himself")
	for g in _games:
		g.confirm()
	_run(200)
	for g in _games:
		assert_eq([g.stage_id, g.session.sim.rules.platforms], ["temple", false])
	_assert_same(_games, 5)


## The host picks a map without its platforms and leaves: his pick is lost whole, the room's own platforms stay.
func test_a_gone_hosts_map_takes_its_platforms_along() -> void:
	_decided(3)
	var was: String = _games[0].stage_id
	_games[0].set_next_map("temple", false)
	_run(40)
	assert_eq([_games[1].room_stage, _games[1].room_platforms], ["temple", false], "told")
	_games[0].leave()
	_run(120)
	var left: Array[NetGame] = [_games[1], _games[2]]
	_games = left
	for g in _games:
		g.confirm()
	_run(200)
	for g in _games:
		assert_eq([g.stage_id, g.session.sim.rules.platforms, g.session.sim.fighters.size()], [was, true, 2])
	_assert_same(_games, 5)


## The owner: after the first Again the others have 15 seconds to open the fighter select, and who opened it has 20 to choose.
func test_a_quick_again_leaves_the_others_time_to_change() -> void:
	assert_eq([NetGame.OPEN_MS, NetGame.CHOOSE_MS], [15000, 20000])
	_decided(2)
	var host: NetGame = _games[0]
	var old: Rollback = host.session
	host.confirm()
	host.confirm()  # pressing twice is still one player
	_run(40)
	assert_eq(host.session, old, "the guest has not pressed Again")
	assert_string_contains(host.choice_line(), "or all press Rematch")
	assert_between(_games[1].hurry(), 1, 15, "he is told how long he has")
	var before: int = host._until
	host._open_until = Time.get_ticks_msec() + 2000  # 13 of the 15 seconds are gone
	host._until = host._open_until
	_games[1].choose(true)
	_run(10)
	assert_gte(host._until, before + 4000, "opened in time: 20 seconds from here")
	host._until -= 1000
	var given: int = host._until
	_run(10)
	assert_eq(host._until, given, "given once only")
	assert_eq(host.session, old)
	_games[1].fighter = "huscarl"
	_games[1].choose(false)
	_run(60)
	assert_eq(_fighters(), [["knight", "huscarl"], ["knight", "huscarl"]], "he has chosen: it starts at once")
	_decided(2)
	host = _games[0]
	old = host.session
	host.confirm()
	_run(10)
	host._open_until = 1  # nobody opened it in 15 seconds
	host._until = 1
	_run(20)
	assert_ne(host.session, old, "it starts by itself")


## How long a start has waited for the friend on `seat`, and how long ago he last got further, ms.
func _waited(host: NetGame, seat: int, all: int, still: int) -> void:
	var now: int = Time.get_ticks_msec()
	host._unready[seat] = [now - all, now - still]


## A first visit on a slow line is no fault: while he gets on with his loading the start waits, and the host reads for whom.
func test_a_friend_who_gets_on_with_his_loading_is_waited_for() -> void:
	_open(3)
	_games[2].loading = true
	_run(90)
	var host: NetGame = _games[0]
	assert_eq(RoomScreen.of(host, true).wait, "Player 3 is loading")
	host.confirm()
	_run(5)
	for k in 4:
		_waited(host, 2, 60000, NetGame.STILL_MS - 5000)
		var asked: int = Time.get_ticks_msec()
		_games[2].progress += 1
		_run(40)
		assert_gte(host._unready[2][1], asked, "his time runs again from here")
	assert_null(host.session)
	_games[2].loading = false
	_run(60)
	for g in _games:
		assert_eq(g.session.sim.fighters.size(), 3, "seat %d: he is in" % g.net.me)


func test_a_friend_whose_loading_stands_still_is_left_out() -> void:
	_open(3)
	_games[2].loading = true
	_games[2].progress = 7
	_run(90)
	var host: NetGame = _games[0]
	host.confirm()
	_run(40)
	assert_null(host.session, "he has his time")
	_waited(host, 2, NetGame.STILL_MS + 1, NetGame.STILL_MS + 1)
	_run(30)
	for seat in 2:
		assert_eq(_games[seat].session.sim.fighters.size(), 2, "seat %d: the match starts without him" % seat)
	assert_eq(_games[2].over, "The match started without you", "and he is told")
	assert_string_contains(host.notice, "Player 3 was not ready in time")
	_open(2)
	_games[1].loading = true
	_run(90)
	_games[0].confirm()
	_run(5)
	_waited(_games[0], 1, NetGame.MOST_MS + 1, NetGame.STILL_MS + 1)
	_run(30)
	assert_eq([_games[0].session, _games[0].over, _games[1].over], [null, "", ""], "nobody else to play with: the room goes on waiting")


func test_three_minutes_are_the_end_however_well_he_gets_on() -> void:
	assert_eq([NetGame.STILL_MS, NetGame.MOST_MS], [40000, 180000])
	assert_gt(NetGame.STILL_MS, WebRtcTransport.RETRY_MS + WebRtcTransport.LINK_MS, "a failing link is given up first")
	_open(3)
	_games[2].loading = true
	_run(90)
	_games[0].confirm()
	_run(5)
	_games[2].progress += 1
	_waited(_games[0], 2, NetGame.MOST_MS + 1, 0)
	_run(30)
	assert_eq(_games[0].session.sim.fighters.size(), 2)
	assert_eq(_games[2].over, "The match started without you")


func test_a_newcomer_who_stops_loading_holds_no_rematch_for_ever() -> void:
	_decided(2)
	var host: NetGame = _games[0]
	var old: Rollback = host.session
	var tuning := Tuning.new()
	tuning.lives = 1
	_games.append(NetGame.new(tuning, Fixture.moves(), LoopbackTransport.new(_hub, 2), Bot.think.bind(Bot.Mode.FIGHT)))
	_games[2].loading = true
	_run(40)
	host.confirm()
	_games[1].confirm()
	_run(30)
	assert_string_contains(host.choice_line(), "Waiting for player 3 to load")
	_waited(host, 2, 60000, NetGame.STILL_MS - 5000)
	var asked: int = Time.get_ticks_msec()
	_games[2].progress += 1
	_run(40)
	assert_gte(host._unready[2][1], asked, "he gets on: his time runs again")
	assert_eq(host.session, old, "and it waits")
	_waited(host, 2, 60000, NetGame.STILL_MS + 1)
	_run(30)
	for seat in 2:
		assert_ne(_games[seat].session, old)
		assert_eq(_games[seat].session.sim.fighters.size(), 2, "seat %d: the rematch of those who are ready" % seat)
		assert_false(_games[seat].session.decided(), "seat %d: a new match" % seat)
	assert_eq(_games[2].over, "The match started without you")


## The host's own art for a newcomer counts too: without it he would play a live match behind his loading screen.
func test_a_rematch_waits_until_the_host_has_read_the_newcomers_fighter() -> void:
	_decided(2)
	var host: NetGame = _games[0]
	var old: Rollback = host.session
	host.has = PackedStringArray(["knight"])
	var tuning := Tuning.new()
	tuning.lives = 1
	_games.append(NetGame.new(tuning, Fixture.moves(), LoopbackTransport.new(_hub, 2), Bot.think.bind(Bot.Mode.FIGHT)))
	_games[2].fighter = "huscarl"
	_run(60)
	host.confirm()
	_games[1].confirm()
	_run(5)
	host._open_until = 1  # every other wait is long over
	host._until = 1 - NetGame.READ_MS
	_run(30)
	assert_eq(host.session, old, "it waits for the host's own reading")
	host.has = Sim.fighter_list()
	_run(30)
	assert_ne(host.session, old)
	assert_eq(Array(host.session.sim.fighter_names), ["knight", "knight", "huscarl"])


func test_a_start_without_a_middle_player_leaves_the_others_their_team_and_damage() -> void:
	_open(4)
	_games[1].loading = true
	_run(90)
	var host: NetGame = _games[0]
	host.rules.teams = PackedInt32Array([0, 1, 0, 1])
	host.rules.start = PackedInt32Array([0, 50, 100, 150])
	host.confirm()
	_run(5)
	_waited(host, 1, NetGame.STILL_MS + 1, NetGame.STILL_MS + 1)
	_run(30)
	for g: NetGame in [_games[0], _games[2], _games[3]]:
		var r: MatchRules = g.session.sim.rules
		assert_eq([Array(r.teams), Array(r.start)], [[0, 0, 1], [0, 100, 150]], "seat %d" % g.net.me)
	host._to_lobby()
	assert_eq([Array(host.rules.teams), Array(host.rules.start)], [[0, 1, 0, 1], [0, 50, 100, 150]], "the next lobby has them as picked")


## Dropped for his silence while the start waited for him, he comes back on the same seat: his time starts afresh.
func test_a_friend_who_comes_back_is_waited_for_afresh() -> void:
	_open(3)
	_games[1].loading = true
	_games[2].loading = true
	_run(90)
	var host: NetGame = _games[0]
	host.confirm()
	_run(5)
	_waited(host, 2, NetGame.MOST_MS + 1, 0)
	host._heard[2] = Time.get_ticks_msec() - NetGame.TIMEOUT_MS - 1
	host._lobby(host.net.peers())
	assert_false(2 in host.net.peers(), "dropped")
	_games[2].leave()
	_games.remove_at(2)
	_run(5)
	assert_false(host._unready.has(2) or host._parts.has(2), "nothing of his is kept")
	(host.net as LoopbackTransport)._dropped.erase(2)  # his new links
	_games.append(NetGame.new(Tuning.new(), Fixture.moves(), LoopbackTransport.new(_hub, 2), Bot.think.bind(Bot.Mode.FIGHT)))
	_games[2].loading = true
	_games[1].loading = false
	_run(60)
	assert_null(host.session, "the start waits for him")
	assert_eq(_games[2].over, "")


## The line to a friend who is left out says nothing about the match of the others.
func test_the_delay_does_not_count_who_is_left_out() -> void:
	_open(3)
	_run(60)
	var host: NetGame = _games[0]
	host._pings = {1: 40, 2: 200}
	host._their_pings = {1: 200, 2: 200}  # guest 2's report holds his line to guest 3 too
	host.ping_ms = 200
	assert_eq(host._delay([0, 1]), Rollback.delay_for(40, 2))
	assert_eq(host._delay([0, 1, 2]), Rollback.delay_for(200, 3), "with him in it, it counts")
	assert_ne(Rollback.delay_for(40, 2), Rollback.delay_for(200, 2))


## A page busy drawing may get no network messages: a silent player asks for undrawn pictures, a healthy link never does.
func test_only_a_silent_player_asks_for_a_gap_in_the_drawing() -> void:
	_open(2)
	_run(60)
	_games[0].confirm()
	_games[1]._heard[0] = Time.get_ticks_msec() - NetGame.GAP_MS - 50
	assert_false(_games[0].needs_gap() or _games[1].needs_gap(), "no match yet")
	_run(60)
	var host: NetGame = _games[0]
	assert_not_null(host.session)
	assert_false(host.needs_gap(), "a healthy link")
	host._heard[1] = Time.get_ticks_msec() - NetGame.GAP_MS - 50
	assert_true(host.needs_gap(), "silent for longer than GAP_MS")
	host._frozen[1] = true
	assert_false(host.needs_gap(), "he is being dropped: nothing more is waited for")
