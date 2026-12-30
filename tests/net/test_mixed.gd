extends GutTest
## Friends on one computer in an online match (docs/net/DESIGN.md §3.2): a page brings several players, one packet carries
## all their inputs, and all of them go to the CPU when it drops.

const Fixture := preload("res://tests/core/combat_fixture.gd")

var _hub: Dictionary
var _games: Array[NetGame] = []


## One game for each entry: how many play at that computer.
func _open(pages: Array, lives := 3) -> void:
	_hub = LoopbackTransport.hub(31, 2, 2, 50)
	_games.clear()
	for seat in pages.size():
		_games.append(_page(seat, pages[seat], lives))


func _page(seat: int, players: int, lives := 3) -> NetGame:
	var tuning := Tuning.new()
	tuning.lives = lives
	var g := NetGame.new(tuning, Fixture.moves(), LoopbackTransport.new(_hub, seat), Bot.think.bind(Bot.Mode.FIGHT))
	for k in range(1, players):
		g.more.append({"fighter": "huscarl", "name": "Bo%d" % k, "alt": k})
	return g


## Ticks every game still alive, everybody in it fighting with the CPU's brain.
func _run(ticks: int) -> void:
	for t in ticks:
		LoopbackTransport.step(_hub)
		for g in _games:
			if g.over == "":
				var all := PackedInt32Array()
				for p: int in g.session.locals if g.session != null else PackedInt32Array([0]):
					all.append(Bot.think(g.session.sim, p, Bot.Mode.FIGHT) if g.session != null else InputFrame.NEUTRAL)
				g.tick(all[0], all.slice(1))


func _assert_same(games: Array, more_than: int) -> void:
	var same := 0
	for g: NetGame in games:
		assert_eq(g.over, "", "seat %d is still playing" % g.net.me)
		for f: int in g.session.sums:
			if games[0].session.sums.has(f):
				same += 1
				assert_eq(g.session.sums[f], games[0].session.sums[f], "seat %d at frame %d" % [g.net.me, f])
	assert_gt(same, more_than, "sync checks were compared")


func _until_decided() -> void:
	for k in 300:
		if _games.all(func(g: NetGame) -> bool: return g.over != "" or (g.session != null and g.session.decided())):
			return
		_run(60)
	fail_test("nobody won")


func test_two_friends_and_two_single_pages_fight_and_have_a_rematch() -> void:
	_open([2, 1, 1], 1)
	_games[0].player_name = "Ann"
	_run(60)
	assert_true(_games[0].can_start())
	assert_string_contains(_games[0].status, "start with 4 players")
	assert_string_contains(_games[0].status, "Player 3 is in")
	assert_string_contains(_games[1].status, "with 4 players")
	_games[0].confirm()
	_run(400)
	for g in _games:
		assert_eq(g._seats, PackedInt32Array([0, 0, 1, 2]))
		assert_eq(g.fighters, PackedStringArray(["knight", "huscarl", "knight", "knight"]))
		assert_eq(range(4).map(g.name_of), ["Ann", "Bo1", "P3", "P4"])
		assert_eq(g.session.delay, 1, "three computers")
	assert_eq(_games.map(func(g: NetGame) -> Array: return Array(g.session.locals)), [[0, 1], [2], [3]])
	_assert_same(_games, 20)
	_until_decided()
	_run(40)
	var old: Rollback = _games[0].session
	_games[0].more[0].fighter = "knight"
	for g in _games:
		g.confirm()
	_run(60)
	assert_ne(_games[0].session, old, "the rematch")
	for g in _games:
		assert_eq([g._seats, g.fighters[1], g.name_of(1)], [PackedInt32Array([0, 0, 1, 2]), "knight", "Bo1"], "keeps everybody")
	_run(200)
	_assert_same(_games, 8)


func test_both_players_of_a_page_that_drops_go_to_the_cpu() -> void:
	_open([1, 2, 1])
	_run(60)
	_games[0].confirm()
	_run(200)
	_games[1].leave()
	_run(700)
	var left := [_games[0], _games[2]]
	for g: NetGame in left:
		assert_eq(range(4).map(g.is_bot), [false, true, true, false], "seat %d" % g.net.me)
		assert_string_contains(g.notice, "Players 2 and 3 left")
	assert_eq(left[0].session._bot_from, left[1].session._bot_from, "from the same frame")
	_assert_same(left, 30)


## The host's page: the next one takes charge.
func test_the_host_and_his_friend_drop() -> void:
	_open([2, 1, 1])
	_run(60)
	_games[0].confirm()
	_run(200)
	_games[0].leave()
	_run(500)
	assert_eq(range(4).map(_games[1].is_bot), [true, true, false, false])
	_assert_same([_games[1], _games[2]], 20)


func test_friends_fight_on_when_the_last_other_page_leaves_and_he_can_come_back() -> void:
	_open([2, 1], 1)
	_run(60)
	_games[0].confirm()
	_run(120)
	assert_eq(_games[0].session.delay, 0, "two computers, as one against one")
	_games[1].leave()
	_games.resize(1)
	_run(100)
	var host: NetGame = _games[0]
	assert_eq(host.over, "")
	assert_not_null(host.session, "the two here are not thrown out")
	assert_true(host.is_bot(2))
	_until_decided()
	(host.net as LoopbackTransport)._dropped.erase(1)
	_games.append(_page(1, 1, 1))
	_run(60)
	host.confirm()
	_run(60)
	assert_eq([host._seats, _games[1]._seats], [PackedInt32Array([0, 0, 1]), PackedInt32Array([0, 0, 1])])
	assert_false(host.is_bot(2))
	_run(120)
	_assert_same(_games, 3)


## Their window was hidden and the others dropped them: they are told so, and hold neither a match nor a seat in the room.
func test_two_whose_window_was_hidden_are_out_but_not_when_they_fight_on_alone() -> void:
	_open([1, 2, 1])
	_run(60)
	_games[0].confirm()
	_run(120)
	var two: NetGame = _games[1]
	_hide(two)
	two.net.drop(0)
	two.net.drop(2)
	_run(5)
	assert_eq(two.over, NetGame.HIDDEN + "\nJoin again with code TEST when their match ends")
	_open([2, 1])
	_run(60)
	_games[0].confirm()
	_run(120)
	_games[1].leave()
	_run(100)
	_hide(_games[0])
	_run(5)
	assert_eq(_games[0].over, "", "nobody was there to drop them")
	assert_not_null(_games[0].session)


## The connection alone was cut: the two fight on, and their seat in the room is free for who joins the others' rematch.
func test_two_who_are_cut_off_fight_on_and_free_their_seat() -> void:
	_open([1, 2, 1])
	_run(60)
	_games[0].confirm()
	_run(120)
	var two: NetGame = _games[1]
	two.net.drop(0)
	two.net.drop(2)
	_run(5)
	assert_eq(two.over, "")
	assert_false(1 in _hub.ids, "out of the room")
	var at: int = two.session.sim.frame
	_run(60)
	assert_gt(two.session.sim.frame, at, "they fight on")
	assert_eq(range(4).map(two.is_bot), [true, false, false, true])


## A lone guest cut off from two friends: they fight on in a shut room, so the code works again later. From one: at once.
func test_a_lone_guest_is_told_when_the_code_works_again() -> void:
	for pages: Array in [[2, 1], [1, 1]]:
		_open(pages)
		_run(60)
		_games[0].confirm()
		_run(120)
		_games[1].net.drop(0)
		_run(5)
		assert_string_ends_with(_games[1].over, "join again with code TEST" + (" when their match ends" if pages[0] == 2 else ""))


## As if `g`'s window had stood still past the limit (tests/net/test_net_game.gd).
func _hide(g: NetGame) -> void:
	while Time.get_ticks_msec() < NetGame.TIMEOUT_MS + 2:
		OS.delay_msec(50)
	g._ticked = Time.get_ticks_msec() - NetGame.TIMEOUT_MS - 1


func test_more_than_fit_are_told_so_and_the_room_goes_on() -> void:
	_open([6, 1, 2])
	_run(60)
	var out: Array = [_games[1], _games[2]].filter(func(g: NetGame) -> bool: return g.over != "")
	assert_eq(out.size(), 1, "whoever came second")
	assert_true(out[0].over in ["Only 1 more can join that room", "That room is full"], out[0].over)
	assert_eq(_games[0].over, "")
	_open([7, 1, 1])
	_run(60)
	assert_eq([_games[1].over, _games[2].over].count("That room is full"), 1, "one of the two")
	assert_true(_games[0].can_start())


func test_eight_from_three_computers() -> void:
	_open([4, 3, 1])
	_run(60)
	_games[0].confirm()
	_run(500)
	for g in _games:
		assert_eq(g._seats, PackedInt32Array([0, 0, 0, 0, 1, 1, 1, 2]))
	_games[1].leave()
	_run(500)
	assert_eq(range(8).map(_games[0].is_bot), [false, false, false, false, true, true, true, false])
	_assert_same([_games[0], _games[2]], 30)


## With one player on each computer nothing on the wire has changed.
func test_a_packet_of_one_player_is_as_it_was_and_two_send_both() -> void:
	var sim := func() -> Sim: return Sim.new(3, 5, 3, Tuning.new(), Fixture.moves())
	for seats: PackedInt32Array in [PackedInt32Array(), PackedInt32Array([0, 1, 2])]:
		var r := Rollback.new(sim.call(), 0, 2, seats)
		r.tick(InputFrame.pack(InputFrame.JUMP, 5, 6, 0, false))
		var p: PackedByteArray = r.make_packet(1)
		assert_eq(p.size(), Rollback.HEAD + 3 * 4)
		assert_eq(p.decode_u32(Rollback.HEAD + 8), InputFrame.pack(InputFrame.JUMP, 5, 6, 0, false))
	var two := Rollback.new(sim.call(), 0, 0, PackedInt32Array([0, 0, 1]))
	var other := Rollback.new(sim.call(), 2, 0, PackedInt32Array([0, 0, 1]))
	two.tick(11, PackedInt32Array([22]))
	var packet: PackedByteArray = two.make_packet(2)
	other.read_packet(1, packet)
	assert_eq(other.known(0), -1, "the second player sends no packet of his own")
	other.read_packet(0, packet.slice(0, packet.size() - 4))
	assert_eq(other.known(0), -1, "one input short: dropped whole")
	other.read_packet(0, packet)
	assert_eq([other._inputs[0][0], other._inputs[1][0], other.known(0), other.known(1)], [11, 22, 0, 0])


func test_a_start_that_does_not_fit_this_page_is_refused() -> void:
	_open([1, 2])
	var g: NetGame = _games[1]
	var start := {"start": 5.0, "delay": 0.0, "match": 1.0}
	for seats: Array in [[0.0, 1.0], [0.0, 1.0, 1.0, 1.0], [1.0, 0.0, 1.0], [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 1.0], [0.0, 1.0, 1.0]]:
		assert_null(g.session)
		start.seats = seats
		g._take_start(start)
	assert_not_null(g.session, "the last one fits")


## The wait for a page that loads is one wait, however many play at it; and both of them are in once it is done.
func test_a_loading_page_of_two_is_waited_for_once() -> void:
	_open([2, 1, 2])
	_games[2].loading = true
	_run(90)
	var host: NetGame = _games[0]
	host.confirm()
	_run(40)
	assert_null(host.session)
	assert_eq(host._unready.keys(), [2])
	var asked: int = Time.get_ticks_msec()
	_games[2].progress += 1
	_run(40)
	assert_gte(host._unready[2][1], asked, "his time runs again from here")
	_games[2].loading = false
	_run(60)
	assert_eq(host._seats, PackedInt32Array([0, 0, 1, 2, 2]))


## A friend comes after the host has picked the map: one too small for all is not played, and everybody hears which is.
func test_a_map_too_small_for_who_came_gives_way() -> void:
	_open([5, 1, 1])
	_games[0].stage_id = "hotgates"
	assert_false(Stage.holds("hotgates", 7))
	_run(90)
	assert_eq(_games[1].room_stage, "causeway", "told ahead")
	_games[0].confirm()
	_run(60)
	for g in _games:
		assert_eq(g.stage_id, "causeway", "seat %d" % g.net.me)
	_open([2, 1, 1])
	_games[0].stage_id = "hotgates"
	_run(60)
	_games[0].confirm()
	_run(60)
	assert_eq(_games[1].stage_id, "hotgates", "four fit everywhere")


## The host picks start damage and teams player by player: a page left out takes only its own along.
func test_start_damage_and_teams_go_by_player() -> void:
	_open([2, 1, 1])
	_games[1].loading = true
	_games[0].rules.start = PackedInt32Array([10, 20, 30, 40])
	_games[0].rules.teams = PackedInt32Array([0, 1, 1, 0])
	_run(90)
	assert_eq(_games[0].who_is(2), "Player 4")
	_games[0].confirm()
	_run(5)
	var now: int = Time.get_ticks_msec()
	_games[0]._unready[1] = [now - NetGame.MOST_MS - 1, now - NetGame.STILL_MS - 1]
	_run(40)
	assert_eq(_games[2]._seats, PackedInt32Array([0, 0, 2]))
	assert_eq([_games[2].rules.start, _games[2].rules.teams], [PackedInt32Array([10, 20, 40]), PackedInt32Array([0, 1, 0])])
