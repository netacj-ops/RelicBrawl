extends GutTest
## Fights for rating (net/rated.gd) on the game's side, with a small room in the server's place (net/worker/test has the server's own tests):
## nobody is drawn into one, both games play the same fixed rules, and both tell the room the same end. And the account's written code.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const LEFT := -127  # the stick held to the edge


## A wire whose words to the room are kept; say() is the room's answer.
class RoomWire:
	extends LoopbackTransport
	var said: Array = []

	func tell_room(text: String) -> void:
		said.append(JSON.parse_string(text) if text != "ping" else {"ping": 1})

	func say(msg: Dictionary) -> void:
		told.append(JSON.parse_string(JSON.stringify(msg)))  # JSON's numbers are floats

	func last(what: String) -> Variant:
		var all: Array = said.filter(func(m: Dictionary) -> bool: return m.has(what))
		return all[-1] if not all.is_empty() else null


var _hub: Dictionary
var _games: Array[NetGame] = []
var _was := -1


func before_each() -> void:
	_was = Profile.rating
	_hub = LoopbackTransport.hub(7, 2, 2, 20)
	_games.clear()
	for seat in 2:
		var wire := RoomWire.new(_hub, seat)
		wire.rated = true
		wire.key = "%032x" % (seat + 1)
		_games.append(NetGame.new(Tuning.from_file(), Fixture.moves(), wire, Bot.think.bind(Bot.Mode.FIGHT)))
	_games[0].rules.launch = 200  # the host's own rules, which the fight for rating does not use
	_games[0].rules.lives = 5
	_run(70)
	_say({"mmr": [[0, 1200], [1, 1300]]})
	_run(2)


func after_each() -> void:
	Profile.rating = _was


func _say(msg: Dictionary) -> void:
	for g in _games:
		(g.net as RoomWire).say(msg)


func _wire(seat: int) -> RoomWire:
	return _games[seat].net


func _run(ticks: int, second := InputFrame.NEUTRAL) -> void:
	for t in ticks:
		LoopbackTransport.step(_hub)
		_games[0].tick(InputFrame.NEUTRAL)
		_games[1].tick(second)


func _offer() -> void:
	_games[0].rated.want = "duel"
	_games[0].confirm()
	_wire(0).say({"offer": "a1", "kind": "duel", "me": 1200, "them": 1300, "win": 128, "lose": 72})
	_wire(1).say({"offer": "a1", "kind": "duel", "me": 1300, "them": 1200, "win": 72, "lose": 128})
	_run(2)


func test_nobody_is_drawn_in() -> void:
	assert_eq(_wire(0).last("account").get("slate"), float(Records.SLATE))
	assert_eq([_wire(0).last("account").account, _wire(1).last("account").account], ["%032x" % 1, "%032x" % 2])
	assert_true(_games[0].rated.offered(_games[0].rules, 2))
	_games[0].rated.turn(-1)
	assert_eq(_games[0].rated.want, "duel", "up from Friendly goes round")
	assert_false(_games[1].rated.offered(_games[1].rules, 2), "the host alone picks")
	assert_false(_games[0].rated.offered(_games[0].rules, 3))
	_offer()
	assert_eq(_wire(0).last("kind"), {"kind": "duel"})
	assert_eq(_wire(0).said.any(func(m: Dictionary) -> bool: return m.has("answer")), false, "asking is no yes")
	_say({"go": "a1", "kind": "duel"})
	_run(60)
	assert_null(_games[0].session, "the room's go without a yes of his own begins nothing")
	_offer()
	_games[1].rated.answer(false)
	assert_eq(_wire(1).last("answer"), {"answer": "a1", "yes": false})
	_say({"kind": "", "why": "The fight for rating was declined"})
	_run(30)
	assert_eq([_games[0].rated.offer, _games[0].rated.why, _games[0].session], [{}, "The fight for rating was declined", null])
	assert_eq(Profile.rating, 1300, "his own rating, the last game told")


func test_both_play_by_the_same_rules_and_tell_the_same_end() -> void:
	_offer()
	for g in _games:
		g.rated.answer(true)
	_say({"go": "a1", "kind": "duel"})
	_run(60)
	for seat in 2:
		var r: MatchRules = _games[seat].session.sim.rules
		assert_eq([r.lives, r.launch, r.hazards, r.sudden_death, r.time], [3, 100, false, false, 0], "seat %d" % seat)
		assert_eq(_wire(seat).last("began"), {"began": "a1"})
	_fight_it_out()
	_say({"result": "a1", "winner": 0, "points": 128})
	_run(2)
	assert_eq([_games[0].rated.line(), _games[1].rated.line()], ["Honor Duel won: MMR 1328, +128", "Honor Duel lost: MMR 1172, -128"])
	_games[0].confirm()
	_games[1].confirm()
	_run(120)
	assert_eq([_games[1].session.sim.rules.lives, _games[1].session.sim.rules.launch, _games[1].rated.id], [5, 200, ""], "the rematch is friendly, by the room's own rules")


## One fights, the other only walks: to the end, which both tell the room.
func _fight_it_out() -> void:
	for t in 12000:
		if _wire(0).last("report") != null and _wire(1).last("report") != null:
			break
		LoopbackTransport.step(_hub)
		_games[0].tick(Bot.think(_games[0].session.sim, 0, Bot.Mode.FIGHT))
		_games[1].tick(InputFrame.pack(0, LEFT, 0))
	var end: Variant = _wire(0).last("report")
	assert_eq(end, _wire(1).last("report"), "the same winner, frame and checksum")
	assert_eq(int(end.winner) if end is Dictionary else -9, 0, "who never fights back loses")


## The host's start goes straight to the guest and may overtake the room's go.
func test_the_start_before_the_rooms_go_counts_too() -> void:
	_offer()
	for g in _games:
		g.rated.answer(true)
	_wire(0).say({"go": "a1", "kind": "duel"})
	_run(40)
	assert_eq(_wire(1).last("began"), {"began": "a1"}, "known by the start")
	assert_eq(_games[1].session.sim.rules.launch, 100)
	_wire(1).say({"go": "a1", "kind": "duel"})
	_fight_it_out()


func test_a_start_names_only_a_fight_he_agreed_to() -> void:
	_offer()
	_games[1].rated.started("a1")
	assert_eq(_games[1].rated.going, "", "no yes of his")
	_games[1].rated.answer(true)
	_games[1].rated.started("b2")
	assert_eq(_games[1].rated.going, "", "another one")


func test_who_is_left_says_so_and_waits_for_the_room() -> void:
	_offer()
	for g in _games:
		g.rated.answer(true)
	_say({"go": "a1", "kind": "duel"})
	_run(60)
	_wire(1).close()
	_hub.ids.erase(1)
	for t in 40:
		LoopbackTransport.step(_hub)
		_games[0].tick(InputFrame.NEUTRAL)
	assert_eq(_wire(0).said.filter(func(m: Dictionary) -> bool: return m.has("lost")).size(), 1, "once")
	_wire(0).say({"result": "a1", "winner": 0, "points": 128})
	_games[0].tick(InputFrame.NEUTRAL)
	assert_eq(_games[0].rated.line(), "Honor Duel won: MMR 1328, +128")


func test_a_stranger_s_words_break_nothing() -> void:
	for msg: Dictionary in [{"mmr": "x"}, {"mmr": [[0], ["a", 1], 4]}, {"offer": 5, "kind": "duel"}, {"offer": "b", "kind": "gold"}, {"go": "zz"}, {"result": "zz", "winner": "x"}, {"kind": 9}]:
		_say(msg)
	_run(5)
	assert_eq([_games[0].rated.offer, _games[0].rated.going, _games[0].over], [{}, "", ""])


func test_the_written_code() -> void:
	for hex: String in ["00000000000000000000000000000000", "ffffffffffffffffffffffffffffffff", "0123456789abcdef0123456789abcdef"]:
		var code: String = Account.code_of(hex)
		assert_eq([code.replace("-", "").length(), Account.key_of(code), Account.key_of(" " + code.to_lower().replace("-", ""))], [26, hex, hex])
	for bad: String in ["", "ABCDE", "O0O0O-O0O0O-O0O0O-O0O0O-O0O0O-O", Account.code_of("ff".repeat(16)).left(-1) + "A" + "A"]:
		assert_eq(Account.key_of(bad), "", bad)


func test_a_key_goes_to_our_rooms_only() -> void:
	assert_eq(["", NetGame.ROOMS, "ws://localhost:8787", "ws://127.0.0.1:8787"].map(Account.trusts), [true, true, true, true])
	assert_eq(["wss://else.example", "ws://localhost.else.example", "ws://localhost:1" + "@" + "else.example", NetGame.ROOMS + ".else.example"].map(Account.trusts), [false, false, false, false])


func test_an_account_keeps_takes_and_forgets() -> void:
	var real: String = Records.path
	var names: PackedStringArray = PlayerNames.list.duplicate()
	Records.path = "user://test_account_%d.json" % OS.get_process_id()
	Records.load_file()
	PlayerNames.list[0] = "ACE"
	var a := Account.new("ws://localhost:1")  # never in the tree: it asks nobody
	var p: Dictionary = Records.entry("ACE")
	p["matches"] = 9
	p["wins"] = 2
	a._key = p["key"]
	a._take_answer("load", {"error": "No such account", "closed": 1.0})
	assert_true(RandomMatch.closed)
	a._take_answer("load", {"error": "No such account"})
	assert_false(RandomMatch.closed)
	assert_eq([a.there, a._loaded, a.said], [true, p["key"], ""])
	a._take_answer("save", {"rev": 1.0, "rating": 1200.0})
	assert_eq([Records.entry("ACE")["account"], Profile.rating], [{"rev": 1, "off": false}, 1200])
	var other := {"profile": {"matches": 4, "wins": 4, "key": "x"}, "feats": [], "ladder": {}}
	a._take_answer("save", {"rev": 5.0, "newer": 1.0, "data": JSON.stringify(other), "rating": 1250.0})
	p = Records.entry("ACE")
	assert_eq([int(p["matches"]), int(p["wins"]), p["account"]["rev"]], [9, 4, 5], "nothing gets lower")
	a._key = "ab".repeat(16)
	a._typed = a._key
	a._take_answer("load", {"error": "No such account"})
	assert_eq([a.said, Records.entry("ACE")["key"] == a._key], ["No account has that code", false], "a wrong code changes nothing")
	a._typed = a._key
	a._take_answer("load", {"rev": 3.0, "rating": 1400.0, "data": "{}"})
	assert_eq([Records.entry("ACE")["key"], Profile.rating], ["ab".repeat(16), 1400])
	a._take_answer("save", {"error": "There is a new version: load the page again"})
	p = Records.entry("ACE")
	assert_eq([a.said, Account.off(p), p["account"]["rev"], a._wait], ["There is a new version: load the page again", false, 3, Account.AGAIN], "a page of an older slate says so and goes on")
	a._take_answer("delete", {"gone": 1.0})
	p = Records.entry("ACE")
	assert_eq([Account.key(), Account.off(p), p["key"] == "ab".repeat(16), Profile.rating, int(p["matches"])], ["", true, false, -1, 9], "off the server, and not made again by itself")
	a.free()
	DirAccess.remove_absolute(Records.path)
	Records.path = real
	Records.load_file()
	PlayerNames.list = names


func test_the_ranks() -> void:
	assert_eq([0, 999, 1000, 1149, 1200, 1300, 1999, 2000, 9999].map(Rank.name_of), ["Recruit", "Recruit", "Spearman", "Spearman", "Shield Bearer", "Veteran", "King", "Immortalized", "Immortalized"])
	var titles: Array = Records.feats().map(func(f: Dictionary) -> String: return str(f.get("title", "")).to_lower())
	for r: Array in Rank.ALL:
		assert_does_not_have(titles, (r[0] as String).to_lower(), "a rank is no title")
	for k in Rank.ALL.size():
		for size: int in [Rank.LARGE, Rank.SMALL]:
			assert_eq(Rank.picture(k, size).get_size(), Vector2(size, size), "%s's picture" % Rank.ALL[k][0])


## Both markers end on the room's numbers, over as many ranks as lie between, and a press ends it at once.
func test_the_line_ends_on_the_rooms_numbers() -> void:
	RatingLine._day = ""
	for name: String in ["rating_up_end", "rating_down_end", "rank_up", "rank_down", "duel_stake"]:
		Sfx._ui_streams[name] = Sfx.ui_stream("menu_move")  # their files are there in an export only
	for r: Dictionary in [{"won": 1, "points": 16, "from": 1290, "now": 1306, "foe_from": 1300, "foe_now": 1284},
			{"won": 0, "points": 190, "from": 1160, "now": 970, "foe_from": 1140, "foe_now": 1330}, {"won": -1, "points": 0, "from": 1200, "now": 1200, "foe_from": 40, "foe_now": 40}]:
		var line: RatingLine = add_child_autofree(RatingLine.new("duel" if r.points > 100 else "ranked", "ACE", "TEMUR", r.from, r.foe_from))
		line.set_process(false)
		line._process(1.0 / 60.0)
		assert_false(line.done(), "it waits for the room")
		line.take(r)
		var took := 0
		Sfx.last_ui = ""
		while not line.done() and took < 900:
			line._process(1.0 / 60.0)
			took += 1
		assert_eq(line._sides.map(func(s: RatingLine.Lane) -> Array: return [int(s.at), s.rank]), [[r.now, Rank.of(r.now)], [r.foe_now, Rank.of(r.foe_now)]], "after %d ticks" % took)
		assert_true(took > 100 or r.won < 0)
		assert_eq(Sfx.last_ui, ["", "rating_down_end", "rating_up_end"][r.won + 1], "what is heard last")
	var short: RatingLine = add_child_autofree(RatingLine.new("ranked", "ACE", "TEMUR", 1200, 1200))
	short.take({"won": 1, "points": 16, "from": 1200, "now": 1216, "foe_from": 1200, "foe_now": 1184})
	assert_eq(short._run, RatingLine.SHORT, "the second ranked fight of the day")
	short.finish()
	assert_true(short.done())
	assert_eq(Sfx.last_ui, "rating_up_end", "a skipped one too")
	var falls: RatingLine = add_child_autofree(RatingLine.new("duel", "ACE", "TEMUR", 1160, 1140))
	falls.set_process(false)
	falls.take({"won": 0, "points": 60, "from": 1160, "now": 1100, "foe_from": 1140, "foe_now": 1200})
	while falls._sides[0].halt == 0 and not falls.done():
		falls._process(1.0 / 60.0)
	assert_eq(Sfx.last_ui, "rank_down", "its sign breaks")
	falls.finish()
	assert_eq(Sfx.last_ui, "rating_down_end", "skipped there: the breaking is not heard twice")
	Sfx._ui_streams.clear()


## A settled fight is in the career once: told twice, settled only after the rematch began, or told to a page that was loaded anew.
func test_a_settled_fight_counts_once() -> void:
	var real: String = Records.path
	Records.path = "user://test_rated_%d.json" % OS.get_process_id()
	Records.load_file()
	var r := Rated.new(_games[0].net)
	for id: String in ["a1", "a2", "a3", "a4"]:
		r._read({"offer": id, "kind": "duel" if id == "a1" else "ranked", "me": 1200.0, "them": 1600.0, "win": 30.0, "lose": 9.0})
		r.agreed = true
		r._read({"go": id})
		assert_true(r.begins(2))
		if id == "a2":
			assert_false(r.begins(2), "a friendly rematch, before the room has settled it")
		var end := {"result": id, "winner": {"a1": 0.0, "a2": 1.0, "a3": -1.0, "a4": 0.0}[id], "points": 30.0 if id != "a2" else 9.0}
		if id == "a4":
			Rated.new(_games[0].net)._read(end)  # the page was loaded anew: it owes nothing
			continue
		r._read(end)
		r._read(end)
	var p: Dictionary = Records.entry(Profile.name_of())
	assert_eq(p["career"]["rated"], [[1191, -9, 0], [1230, 30, 1]], "the third was no contest")
	assert_eq([p["career"]["duels"], p["did"].get("above", 0)], [1, 1])
	if FileAccess.file_exists(Records.path):
		DirAccess.remove_absolute(Records.path)
	Records.path = real
	Records.load_file()
