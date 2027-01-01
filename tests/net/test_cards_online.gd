extends GutTest
## Player cards online (Profile.card): everybody in the room has everybody's, checked, friends on one computer too, and the match
## steps the same with and without them.

const Fixture := preload("res://tests/core/combat_fixture.gd")

var _hub: Dictionary
var _games: Array[NetGame] = []


func _open(n: int, cards: bool) -> void:
	_hub = LoopbackTransport.hub(31, 2, 2, 50)
	_games.clear()
	for seat in n:
		var g := NetGame.new(Tuning.from_file(), Fixture.moves(), LoopbackTransport.new(_hub, seat), Bot.think.bind(Bot.Mode.FIGHT))
		g.player_name = "P%d X" % seat
		if cards:
			g.card = Profile.checked({"title": "win_1", "card": "camp", "fighter": "monk", "wins": 10 + seat})
		_games.append(g)


func _run(ticks: int) -> void:
	for t in ticks:
		LoopbackTransport.step(_hub)
		for g in _games:
			g.tick(InputFrame.NEUTRAL)


func test_everybody_sees_every_card() -> void:
	_open(3, true)
	_games[1].more = [{"fighter": "knight", "name": "FRIEND", "alt": -1, "card": {"wins": -4, "card": "no such", "mmr": 9000}}]
	_games[2].card = {"title": "rubbish", "wins": "many"}
	_run(70)
	for g in _games:
		assert_eq(g.room_cards.map(func(one: Array) -> Array: return [one[0], one[1]]), [[0, "P0 X"], [1, "P1 X"], [1, "FRIEND"], [2, "P2 X"]], "seat %d" % g.net.me)
		assert_eq([g.room_cards[0][2]["wins"], g.room_cards[1][2]["wins"], g.room_cards[0][2]["title"]], [10, 11, "win_1"])
	for g: NetGame in [_games[0], _games[1]]:
		assert_eq(g.room_cards[3][2], Profile.checked(null), "a wrong one is the plain one")
	assert_eq(_games[0].room_cards[2][2], Profile.checked(null))
	var his := {"wins": 5, "streak": 3, "marks": {"monk": 2}, "titles": [4, 1, 0, 0, 0], "junk": "x"}
	_games[1].own_page = func(k: int) -> Dictionary: return his if k == 0 else {}
	_games[0].ask_page(1)
	_games[0].ask_page(2)
	assert_null(_games[0].page_of(1), "asked, no answer yet")
	_run(10)
	assert_eq(_games[0].page_of(1), Profile.checked_page(his))
	assert_null(_games[0].page_of(2), "one that tells none is only waited for")
	assert_null(_games[2].page_of(1), "nobody else is sent it")
	_games[0].confirm()
	_run(60)
	assert_eq(_games[2].card_of(1)["wins"], 11)
	assert_eq(_games[2].card_of(2), Profile.checked(null), "the friend beside him")
	assert_eq(_games[2].card_of(9), {})


func test_the_match_is_the_same_without_them() -> void:
	var sums: Array = []
	for cards: bool in [true, false]:
		_open(2, cards)
		_run(70)
		seed(5)  # the host draws the match's seed
		_games[0].confirm()
		for t in 900:
			if _games[0].session == null or _games[0].session.sim.frame < 150:
				_run(1)
		sums.append([_games[0].session.sim.frame, _games[0].session.sim.checksum()])
	assert_eq(sums[0], sums[1])
