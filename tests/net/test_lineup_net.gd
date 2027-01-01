extends GutTest
## Line-up matches online (MatchRules.Mode.LINEUP): the lines in the room, in the start and in the rematch.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const M := MatchRules.Mode
const LINES := [["knight", "monk", "chief"], ["ronin", "pirate", "impi"], ["medjay", "medjay", "jaguar"]]

var _hub: Dictionary
var _games: Array[NetGame] = []
var _walk := true  # everybody but the host walks off the edge


func after_each() -> void:
	_games.clear()


func _line(ids: Array) -> PackedStringArray:
	return PackedStringArray(ids)


func _open(n: int) -> void:
	_hub = LoopbackTransport.hub(31, 2, 2, 50)
	_games.clear()
	for seat in n:
		var g := NetGame.new(Tuning.from_file(), Fixture.moves(), LoopbackTransport.new(_hub, seat), Bot.think.bind(Bot.Mode.FIGHT))
		if seat < LINES.size():
			g.line = _line(LINES[seat])
			g.fighter = g.line[0]
		_games.append(g)
	_games[0].rules.mode = M.LINEUP


func _run(ticks: int, until := Callable()) -> void:
	for t in ticks:
		LoopbackTransport.step(_hub)
		for g in _games:
			if g.over == "":
				var off: bool = _walk and g.net.me > 0 and g.session != null and g.session.sim.start_left == 0
				g.tick(InputFrame.pack(0, 127, 0) if off else InputFrame.NEUTRAL)
		if until.is_valid() and until.call():
			return


func _who(g: NetGame) -> Array:
	return range(g.session.sim.fighters.size()).map(g.session.sim.who)


func _same(more_than: int) -> void:
	var same := 0
	for g in _games:
		assert_eq(g.over, "")
		for f: int in g.session.sums:
			if _games[0].session.sums.has(f):
				same += 1
				assert_eq(g.session.sums[f], _games[0].session.sums[f], "seat %d at frame %d" % [g.net.me, f])
	assert_gt(same, more_than)


func test_a_match_a_change_of_lines_and_one_who_leaves() -> void:
	_open(3)
	_run(60)
	assert_eq(Array(_games[2].room_picks).size(), 8, "everybody reads every fighter of every line")
	assert_eq(_games[1].room_lines.get(2), [_line(LINES[2])], "a guest sees the others' lines")
	_games[0].confirm()
	_run(60)
	for g in _games:
		assert_eq(g.session.sim.lines.map(func(l: PackedStringArray) -> Array: return Array(l)), LINES, "seat %d" % g.net.me)
	_run(2000, func() -> bool: return _games[0].session.sim.place(1) == 1 and _games[0].session.sim.place(2) == 1)
	_run(20)
	for g in _games:
		assert_eq(_who(g), ["knight", "pirate", "medjay"], "seat %d: the next ones" % g.net.me)
	_same(8)
	_games.pop_back().leave()  # the CPU plays his line on
	_run(200)
	assert_eq(_games[0].session.sim.lines[2], _line(LINES[2]))
	_walk = true
	_run(20000, func() -> bool: return _games.all(func(g: NetGame) -> bool: return g.session.sim.place(1) == 2 and g.session.sim.fighters[1].lives == 0))
	assert_eq(_games[1].session.sim.fighters[1].lives, 0, "his three are gone")
	_same(8)


func test_the_rematch_has_the_lines_told_last() -> void:
	_open(2)
	_run(60)
	_games[0].confirm()
	_run(5000, func() -> bool: return _games.all(func(g: NetGame) -> bool: return g.session != null and g.session.decided()))
	assert_true(_games[0].session.decided(), "the guest's three walked off")
	_run(40)
	_games[1].choose(true)
	_games[1].line = _line(["shinobi", "shinobi", "knight"])
	_games[1].fighter = "shinobi"
	_games[1].choose(false)
	_run(40)
	assert_string_contains(_games[0].choice_line(), "P2: %s" % FighterSelect.shown("shinobi"))
	for g in _games:
		g.confirm()
	_run(400)
	for g in _games:
		assert_eq(g.session.sim.lines.map(func(l: PackedStringArray) -> Array: return Array(l)), [LINES[0], ["shinobi", "shinobi", "knight"]])
	_run(1500, func() -> bool: return _games[0].session.sim.place(1) == 2)
	_games[0].rules.sudden = true  # as view/main.gd does after a tie
	_games[0].rules.seats = PackedInt32Array([0, 1])
	_games[0]._start(PackedInt32Array([1]))
	_run(30)
	for g in _games:
		assert_eq([_who(g), g.session.sim.lines.size(), g.session.sim.fighters[0].lives], [["knight", "knight"], 0, 1], "sudden death: who was in the fight")
	_games[0]._start(PackedInt32Array([1]))
	_run(200)
	assert_eq(_games[1].session.sim.lines.size(), 2, "and lines again after it")
	_same(0)


func test_no_start_before_all_lines_are_whole() -> void:
	_open(2)
	_games[1].line = _line(["ronin", "pirate"])
	_run(60)
	assert_eq(_games[0].room_lines.get(1), [_line(["ronin", "pirate"])], "the others see how far he is")
	assert_false(_games[0].can_start())
	_games[1].line = _line(LINES[1])
	_run(60)
	assert_true(_games[0].can_start())
	_games[0].rules.line_size = 5
	assert_false(_games[0].can_start(), "two more each")
	_open(5)
	for g in _games:
		g.line = _line(LINES[0])
	_run(90)
	assert_eq(_games.filter(func(g: NetGame) -> bool: return g.over == "").size(), 4, "four at most: the fifth is told that the room is full")
	_open(5)
	for g in _games:
		g.line = _line(LINES[0])
	_games[0].rules.mode = M.STOCK
	_run(90)
	assert_true(_games[0].can_start(), "five in a usual match")
	_games[0].rules.mode = M.LINEUP
	assert_false(_games[0].can_start(), "but not in this one")
	_run(2)
	assert_string_contains(_games[0].status, "4 players at most")
	_open(2)
	_games[0].line = _line([])
	_run(60)
	_games[0]._start(PackedInt32Array([1]))
	assert_eq(Array(_games[0].rules.lines[0]), ["knight", "knight", "knight"], "a start that cannot wait: his one fighter for all")


func test_friends_on_one_computer_have_a_line_each() -> void:
	_open(2)
	_games[1].more.append({"fighter": "medjay", "name": "B", "alt": -1, "line": _line(LINES[2])})
	_run(60)
	assert_eq(_games[0].room_lines.get(1), [_line(LINES[1]), _line(LINES[2])])
	_games[0].confirm()
	_run(60)
	for g in _games:
		assert_eq(_who(g), ["knight", "ronin", "medjay"])
		assert_eq(Array(g.session.sim.lines[2]), LINES[2])


func test_a_start_without_good_lines_is_refused() -> void:
	_open(2)
	_run(60)
	var guest: NetGame = _games[1]
	for bad: Variant in [null, [], [LINES[0]], [LINES[0], ["ronin", "pirate"]], [LINES[0], ["ronin", "pirate", "nobody"]],
			[LINES[0], ["ronin", "pirate", "impi", "impi"]], [LINES[1], LINES[0]], [LINES[0], LINES[1], LINES[2]], "x"]:
		guest._take_start(JSON.parse_string(JSON.stringify({"start": 5, "delay": 2, "match": 1, "seats": [0, 1], "stage": "colosseum",
			"fighters": ["knight", "ronin"], "names": ["", ""], "rules": {"mode": 3, "line_size": 3, "lines": bad}})))
		assert_null(guest.session, str(bad))
	guest._take_start(JSON.parse_string(JSON.stringify({"start": 5, "delay": 2, "match": 1, "seats": [0, 1], "stage": "colosseum",
		"fighters": ["knight", "ronin"], "names": ["", ""], "rules": {"mode": 3, "line_size": 3, "lines": [LINES[0], LINES[1]]}})))
	assert_not_null(guest.session, "a good one")
	_games[0]._guest_said(1, {"links": 1.0, "fighter": "ronin", "line": ["ronin", 5.0, "x"]})
	assert_eq(_games[0]._lines[1].size(), 0, "nor is a bad line taken from a guest")


## The session itself (net/rollback.gd) over a bad line: everybody falls at the first good blow, so changes are guessed wrong and taken back.
func test_changes_across_rollbacks_end_the_same() -> void:
	var hub: Dictionary = LoopbackTransport.hub(9, 3, 3, 100)
	var peers: Array[Rollback] = []
	var nets: Array[LoopbackTransport] = []
	var full: Array = LINES.slice(0, 2).map(func(l: Array) -> Array: return l + ["chief", "shinobi"])
	var r := MatchRules.from_dict({"mode": 3, "line_size": 5, "lines": full, "start": [300, 300]})
	for k in 2:
		var s := Sim.new(2, 5, 3, Tuning.from_file(), Fixture.moves(), PackedStringArray([full[0][0], full[1][0]]), "", 0, r)
		peers.append(Rollback.new(s, k, 0))
		nets.append(LoopbackTransport.new(hub, k))
	var back := 0  # a player was the next one, and is the one before again
	var kos: Array = [[], []]
	for t in 3000:
		LoopbackTransport.step(hub)
		for k in 2:
			var p: Rollback = peers[k]
			for m: Array in nets[k].poll():
				p.read_packet(m[0], m[1])
			var was: Array = [p.sim.place(0), p.sim.place(1)]
			if t < 2800:
				p.tick(Bot.think(p.sim, k, Bot.Mode.FIGHT))
			else:
				p._resim()
				p._check()
			back += int(p.sim.place(0) < was[0]) + int(p.sim.place(1) < was[1])
			for e in p.take_events():
				if e.type == "ko":
					kos[k].append([e.player, e.who, e.lives])
			nets[k].send(1 - k, p.make_packet(1 - k))
	var same := 0
	for f: int in peers[0].sums:
		if peers[1].sums.has(f):
			same += 1
			assert_eq(peers[0].sums[f], peers[1].sums[f], "frame %d" % f)
	assert_gt(same, 5)
	assert_true(peers[0].desync.is_empty() and peers[1].desync.is_empty())
	assert_gt(kos[0].size(), 2, "changes")
	assert_eq(kos[0], kos[1], "both are told the same falls")
	gut.p("%d falls, %d taken back" % [kos[0].size(), back])
