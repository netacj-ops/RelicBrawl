extends GutTest
## Random match (net/random_match.gd): what the server may say, whom one never meets again, and a stranger's match in NetGame:
## its rules and maps only, his name clean, and a rematch only if both want it.

const Fixture := preload("res://tests/core/combat_fixture.gd")

var _hub: Dictionary
var _games: Array[NetGame] = []


func after_each() -> void:
	_games.clear()


func _open() -> void:
	_hub = LoopbackTransport.hub(31, 2, 2, 50)
	_games.clear()
	for seat in 2:
		var g := NetGame.new(Tuning.from_file(), Fixture.moves(), LoopbackTransport.new(_hub, seat), Bot.think.bind(Bot.Mode.STAND))
		g.stranger = true
		g.rules = RandomMatch.rules()
		g.lives = 3
		g.time_frames = MatchClock.frames(RandomMatch.MINUTES)
		g.stage_id = "temple"
		_games.append(g)
	_games[1].player_name = "N1GGER"


func _run(ticks: int, until := Callable()) -> void:
	for t in ticks:
		LoopbackTransport.step(_hub)
		for g in _games:
			if g.over == "":  # the guest walks off the edge
				g.tick(InputFrame.pack(0, 127, 0) if g.net.me == 1 and g.session != null and g.session.sim.start_left == 0 else InputFrame.NEUTRAL)
		if until.is_valid() and until.call():
			return


func test_a_strangers_match_and_its_rematch() -> void:
	_open()
	_run(60)
	assert_false(_games[0].open_to_join(), "nobody else comes in")
	assert_eq(_games[0].room_cards[1][1], "", "his name is not shown")
	_games[0].confirm()
	_run(60)
	for g in _games:
		var sim: Sim = g.session.sim
		assert_eq([sim.start_lives, sim.fighters.size(), sim.rules.hazards, sim.time_frames, g.stage_id], [3, 2, false, MatchClock.frames(8), "temple"])
	_run(6000, func() -> bool: return _games.all(func(g: NetGame) -> bool: return g.session.decided()))
	var first: Array = _games.map(func(g: NetGame) -> Sim: return g.session.sim)
	_run(40)
	_games[1].confirm()
	_run(60)
	assert_eq(_games[0].session.sim, first[0], "one alone starts nothing")
	_games[0]._until = 1
	_run(60)
	assert_eq(_games[0].session.sim, first[0], "nor with the time up")
	assert_string_contains(_games[0].choice_line(), "both of you")
	_games[0].confirm()
	_run(60)
	assert_ne(_games[0].session.sim, first[0], "both: again")
	assert_ne(_games[1].session.sim, first[1])
	_games[1].leave()
	_games.pop_back()
	_run(200)
	assert_eq(_games[0].over, "Your opponent left", "no lobby under a code nobody knows")
	assert_eq(RoomScreen.of(_games[0], false).head, "Room closed", "they had fought: not 'Not joined'")


func test_another_fight_than_the_agreed_one_is_refused() -> void:
	var own: Dictionary = RandomMatch.rules().to_dict()
	assert_true(RandomMatch.fair(MatchRules.from_dict(JSON.parse_string(JSON.stringify(own))), "fjord", 2))
	for change: Dictionary in [{"launch": 200}, {"start": [0, 300]}, {"lives": 1}, {"mode": 1}, {"hazards": true}, {"time": 0}]:
		assert_false(RandomMatch.fair(MatchRules.from_dict(own.merged(change, true)), "fjord", 2), str(change))
	assert_false(RandomMatch.fair(RandomMatch.rules(), "quay", 2))
	assert_false(RandomMatch.fair(RandomMatch.rules(), "fjord", 3))
	for id in RandomMatch.MAPS:
		assert_true(id in StageView.IDS and not Stage.THIN.has(id) and not Stage.MOVING.has(id), id)
	_open()
	_run(60)
	_games[0].rules.launch = 200
	_games[0].confirm()
	_run(60)
	assert_string_contains(_games[1].over, "rules")


func test_what_the_server_says_is_checked() -> void:
	var good := {"found": "ABCDEFGH", "pass": "0".repeat(32), "foe": "a".repeat(16)}
	for bad: Variant in [null, 5, [], {}, {"found": 5}, good.merged({"found": "../x"}, true), good.merged({"pass": "?"}, true), good.merged({"foe": "x"}, true)]:
		var r := RandomMatch.new()
		r._take(bad)
		assert_true(r.found.is_empty() and r.error == "", str(bad))
	var r := RandomMatch.new()
	r._take(good)
	assert_eq(r.found, {"code": "ABCDEFGH", "pass": "0".repeat(32), "foe": "a".repeat(16)})


func test_never_again_is_kept() -> void:
	RandomMatch.path = "user://test_random.json"
	RandomMatch._id = ""
	RandomMatch._never.clear()
	RandomMatch.never_again("0123456789abcdef")
	RandomMatch.never_again("nobody")
	var id: String = RandomMatch._id
	RandomMatch._id = ""
	RandomMatch._never.clear()
	RandomMatch._read()
	assert_eq([RandomMatch._id, Array(RandomMatch._never)], [id, ["0123456789abcdef"]])
	DirAccess.remove_absolute(RandomMatch.path)
	RandomMatch.path = ""
	RandomMatch._never.clear()


func test_a_strangers_name() -> void:
	for name: String in ["ACE", "Raccoon", "Spicy", "Grape", "Pakistan", "Fagan", "K 9"]:
		assert_eq(PlayerNames.decent(name), name)
	for name: String in ["N1gg3r", "n i g g a", "FAG", "a fag", "H1TLER"]:
		assert_eq(PlayerNames.decent(name), "", name)
