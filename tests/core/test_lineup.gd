extends GutTest
## A line-up match (MatchRules.Mode.LINEUP): a player's fighters come in one after the other, one life each. Who fights
## follows from his lives alone, so nothing new is saved and a rollback across a knock-out brings the one before back.

const Lib := preload("res://tests/core/fuzz_lib.gd")
const S := Fighter.State
const SUB := Fighter.SUB
const N := InputFrame.NEUTRAL
const KILL := 400000
## What a fresh fighter does not reset: the sticks' and buttons' history, and what the knock-out itself sets.
const KEPT: Array[StringName] = [&"x_age", &"y_age", &"prev_input", &"lives", &"out_frame"]

var _tuning: Tuning = Tuning.from_file()
var _moves: Moves = Moves.from_file()


func _sim(lines: Array, d := {}) -> Sim:
	var r := MatchRules.from_dict({"mode": 3, "line_size": lines[0].size(), "lines": lines}.merged(d))
	return Sim.new(lines.size(), 7, 3, _tuning, _moves, PackedStringArray(lines.map(func(l: Array) -> String: return l[0])), "colosseum", 0, r)


func _drop(sim: Sim, i: int) -> void:
	var f: Fighter = sim.fighters[i]
	f.y = sim.stage.blast_bottom + 100 * SUB  # no move brings him back over it in one step
	f.ground = -1
	f.state = S.AIR
	f.hitlag = 0
	f.partner = 0
	for g in sim.fighters:
		if g.partner == i + 1:  # nobody holds him
			g.partner = 0
			g.state = S.AIR
	sim.finish_hold = 0


func _rest(sim: Sim, times := 1) -> void:
	var row := PackedInt32Array()
	row.resize(sim.fighters.size())
	row.fill(N)
	for k in times:
		sim.step(row)


func _kos(sim: Sim) -> Array:
	return sim.events.filter(func(e: Dictionary) -> bool: return e.type == "ko")


func test_a_line_comes_in_one_after_the_other() -> void:
	var sim := _sim([["medjay", "chief", "pirate"], ["knight", "knight", "monk"]])
	assert_eq([sim.start_lives, sim.who(0), sim.place(0), Array(sim.fighter_names)], [3, "medjay", 0, ["medjay", "knight"]])
	sim.fighters[1].percent = 77000
	_drop(sim, 0)
	_rest(sim)
	var ko: Array = _kos(sim)
	assert_eq([ko.size(), ko[0].who, ko[0].lives], [1, "medjay", 2], "who fell, not who comes")
	assert_eq([sim.who(0), sim.place(0), sim.fighters[0].percent, sim.fighters[0].state], ["chief", 1, 0, S.RESPAWN])
	assert_eq([sim.who(1), sim.fighters[1].percent], ["knight", 77000], "the other one keeps his fighter and his damage")
	var alone := Sim.new(1, 1, 1, _tuning, _moves, PackedStringArray(["chief"]))
	assert_eq(sim.fighters[0]._moves.names, alone.fighters[0]._moves.names, "his moves")
	assert_same(sim.fighters[0]._body, alone.fighters[0]._body, "his body")
	for key: StringName in Tuning.KEYS:
		if sim.fighters[0]._t.get(key) != alone.fighters[0]._t.get(key):
			fail_test("his tuning: %s" % key)
	var seen: Array = []
	for k in 100:
		sim.fighters[0].x = sim.stage.blast_right + SUB  # out of the map while he waits: no second knock-out
		_rest(sim)
		seen += sim.events.filter(func(e: Dictionary) -> bool: return e.type in ["next", "ko"])
	assert_eq(seen.map(func(e: Dictionary) -> Array: return [e.type, e.player, e.get("at")]), [["next", 0, 1]], "once, as he comes into view")
	for who: String in ["pirate", "pirate"]:
		_drop(sim, 0)
		_rest(sim)
		assert_eq(sim.who(0), who)
	assert_eq([sim.fighters[0].state, sim.winner(), sim.fighter_names[0]], [S.OUT, 1, "medjay"], "nobody left: out")


## Every fighter after every fighter: nothing of the one before is left on him, whatever that one was doing.
func test_every_fighter_follows_every_fighter_clean() -> void:
	var all: Array = Array(Sim.fighter_list())
	var fresh := {}  # fighter -> his state right after a knock-out, had he been there all along
	for who: String in all:
		var s := _sim([[who, who, who], [who, who, who]])
		_drop(s, 0)
		_rest(s)
		fresh[who] = s.fighters[0]
	var left := {}
	for a: String in all:
		for b: String in all:
			left[[a, b]] = true
	var checked := 0
	var sd := 0
	while not left.is_empty():
		var lines: Array = []
		for p in 2:
			var line: Array = [left.keys()[0][0] if not left.is_empty() else all[0]]
			while line.size() < 5:
				var on: Array = all.filter(func(b: String) -> bool: return left.has([line[-1], b]))
				line.append(on[0] if not on.is_empty() else all[(all.find(line[-1]) + 1) % all.size()])
				left.erase([line[-2], line[-1]])
			lines.append(line)
		var sim := _sim(lines)
		sd += 1
		var gen = Lib.Gen.new(Lib.Mix.MASH, 2, sd)
		for turn in 4:
			for k in 160 + 40:  # he drops from his platform, and does what he likes
				var row: PackedInt32Array = gen.next(sim)
				sim.step(row)
				for p in 2:
					if sim.place(p) > turn:
						sim.fighters[p].lives = 5 - turn  # fell by himself: as if he had not
						sim._dress(p, 5 - turn)
			for p in 2:
				_drop(sim, p)
			_rest(sim)
			for p in 2:
				var who: String = lines[p][turn + 1]
				assert_eq(sim.who(p), who)
				checked += 1
				for key: StringName in Fighter.FIELDS:
					if not key in KEPT and key != &"x" and key != &"facing" and sim.fighters[p].get(key) != fresh[who].get(key):
						fail_test("%s after %s: %s is %s, not %s" % [who, lines[p][turn], key, sim.fighters[p].get(key), fresh[who].get(key)])
	assert_gte(checked, all.size() * all.size(), "every pair")


## A weapon in the air, and what it left on the other one, go with its owner.
func test_what_is_in_the_air_goes_with_him() -> void:
	for who: String in ["medjay", "chief", "pirate"]:
		var sim := _sim([[who, "knight", "knight"], ["monk", "monk", "monk"]])
		var f: Fighter = sim.fighters[0]
		for k in 400:
			var press: int = InputFrame.pack(InputFrame.SPECIAL if k % 40 < 20 else 0, [0, 127, 0, 0][k / 40 % 4], [0, 0, 127, -127][k / 40 % 4])
			sim.step(PackedInt32Array([press, N]))
			if f.shot != 0 and f.shot_left > 0:
				break
		assert_true(f.shot != 0 and f.shot_left > 0, "%s has thrown something" % who)
		if f._moves.soaks:
			f.set_wet(1, -60)
		_drop(sim, 0)
		_rest(sim)
		assert_eq([sim.who(0), f.shot, f.hook_x, f.hook_y, f.sleeve_blow, sim.shot_boxes(0).size()], ["knight", 0, 0, 0, 0, 0], who)
		var had: int = sim.fighters[1].percent
		_rest(sim, 100)
		assert_eq(sim.fighters[1].percent, had, "%s: nothing burns on" % who)


## Fights that fall by themselves, stepped again from every few frames on the same sim and on a new one.
func test_a_rollback_across_the_change() -> void:
	for sd in [1, 2]:
		var lines: Array = [["pirate", "medjay", "impi", "chief", "knight"], ["ronin", "legionary", "monk", "jaguar", "huscarl"],
			["immortal", "shinobi", "celtic_champion", "pirate", "pirate"]]
		var sim := _sim(lines)
		var b := _sim(lines)
		assert_eq(sim.save_state().size(), Sim.HEADER + 3 * Fighter.FIELDS.size(), "nothing new is saved")
		var gen = Lib.Gen.new(Lib.Mix.BIASED, 3, sd)
		var changes := 0
		var bad := 0
		var other := 0  # loads that found somebody else in
		var rows: Array[PackedInt32Array] = []
		var states: Array[PackedInt64Array] = []
		var told := PackedStringArray()
		for k in 1600:
			if k % 200 == 190:  # one falls in any case
				for s: Sim in [sim]:
					s.fighters[k / 200 % 3].percent = 300000
			states.append(sim.save_state())
			rows.append(gen.next(sim))
			sim.step(rows[k])
			changes += _kos(sim).size()
			told.append(str(sim.events))
		states.append(sim.save_state())
		var n := 8
		for from in range(0, 1600 - n, n):
			b.load_state(states[from])
			for k in n:  # wrong guesses, past the change or not
				b.step(rows[maxi(from - 1, 0)])
			var was: PackedStringArray = b._worn.duplicate()
			b.load_state(states[from])
			other += int(b._worn != was)
			for k in n:
				if (from + k) % 200 == 190 and k > 0:
					break  # the hand that raised his damage is no input
				b.step(rows[from + k])
				if str(b.events) != told[from + k] or ((from + k + 1) % 200 != 190 and b.save_state() != states[from + k + 1]):
					bad += 1
					gut.p("seed %d: loaded at %d, frame %d" % [sd, from, from + k])
					break
			if bad > 0:
				break
			for p in 3:
				if b._worn[p] != b.who(p):
					bad += 1
		assert_eq(bad, 0, "the same states and events")
		assert_gt(changes, 4, "and there were changes to go back over")
		assert_gt(other, 0, "and somebody else had come in when one was taken back")
		var fresh := _sim(JSON.parse_string(JSON.stringify(sim.rules.to_dict())).lines)  # as a saved fight is played again: the rules and the sticks
		for k in 189:
			fresh.step(rows[k])
		assert_eq(fresh.save_state(), states[189], "played again")
		for from: int in [600, 1000, 1599]:  # a new game put into the middle
			fresh = _sim(lines)
			fresh.load_state(states[from])
			fresh.step(rows[from])
			assert_eq(fresh.checksum(), _again(sim, states[from], rows[from]), "a new one from frame %d" % from)


func _again(sim: Sim, state: PackedInt64Array, row: PackedInt32Array) -> int:
	sim.load_state(state)
	sim.step(row)
	return sim.checksum()


## Back before a knock-out with his weapon still in the air: it flies on as it did.
func test_back_to_a_weapon_in_the_air() -> void:
	var sim := _sim([["medjay", "knight", "knight"], ["monk", "monk", "monk"]])
	var f: Fighter = sim.fighters[0]
	for k in 400:
		sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SPECIAL if k % 40 < 20 else 0, [0, 127, 0, 0][k / 40 % 4], [0, 0, 127, -127][k / 40 % 4]), N]))
		if f.shot != 0 and f.shot_left > 3:
			break
	assert_true(f.shot != 0 and f.shot_left > 3)
	var state: PackedInt64Array = sim.save_state()
	var straight: int = _again(sim, state, PackedInt32Array([N, N]))
	_drop(sim, 0)
	_rest(sim, 5)
	assert_eq([sim.who(0), f.shot], ["knight", 0])
	assert_eq(_again(sim, state, PackedInt32Array([N, N])), straight)
	assert_eq(sim.who(0), "medjay")


## Same pose, same place, another fighter: nothing worked out for the one before is used.
func test_the_next_one_has_his_own_body() -> void:
	var sim := _sim([["knight", "jaguar", "monk"], ["knight", "knight", "knight"]])
	var alone := Sim.new(2, 7, 3, _tuning, _moves, PackedStringArray(["jaguar", "knight"]), "colosseum")
	for s: Sim in [sim, alone]:
		s.fighters[0].state = S.IDLE
		s.fighters[0].state_frame = 0
	var before: Array = sim.fighters[0].hurtboxes()
	sim._memo["x"] = 1
	sim._dress(0, 2)
	assert_ne(sim.fighters[0].hurtboxes(), before)
	assert_eq(sim.fighters[0].hurtboxes(), alone.fighters[0].hurtboxes())
	assert_true(sim._memo.is_empty(), "nor the kill check's verdicts")


## A blow and its owner's fall in one step: the blow is still told as his.
func test_events_name_who_did_them() -> void:
	var sim := _sim([["medjay", "chief", "pirate"], ["ronin", "knight", "monk"]])
	_drop(sim, 0)
	_drop(sim, 1)
	_rest(sim)
	assert_eq([sim.who(0), sim.who(1)], ["chief", "knight"])
	assert_eq(sim.events.map(func(e: Dictionary) -> Array: return Array(e.names)), [["medjay", "ronin"], ["medjay", "ronin"]])
	var plain := Sim.new(2, 7, 3, _tuning, _moves, PackedStringArray(["medjay", "ronin"]), "colosseum")
	_drop(plain, 0)
	_rest(plain)
	assert_false(plain.events[0].has("names"), "nothing new in a usual match")


func test_five_players_have_a_usual_match() -> void:
	var line: Array = ["knight", "monk", "chief"]
	assert_eq(MatchRules.from_dict({"mode": 3, "lines": [line, line, line, line, line]}).lines.size(), 0)
	var sim := _sim([line, line, line, line, line])
	assert_eq([sim.rules.mode, sim.lines.size(), sim.start_lives], [MatchRules.Mode.STOCK, 0, 3])


func test_the_clock_counts_who_is_left_then_the_damage() -> void:
	var sim := _sim([["knight", "monk", "chief"], ["ronin", "pirate", "impi"]], {"time": 600})
	sim.frame = sim.time_frames
	sim.fighters[0].percent = 90000
	assert_eq(sim.winner(), 1, "level in fighters: the one with less damage")
	sim.fighters[1].lives = 2
	assert_eq(sim.winner(), 0, "one more left")
	sim.fighters[0].lives = 2
	sim.fighters[1].percent = 90000
	assert_eq([sim.winner(), Array(sim.tied())], [-2, [0, 1]])
	var r := MatchRules.from_dict(sim.rules.to_dict())
	r.sudden = true
	var now := PackedStringArray([sim.who(0), sim.who(1)])
	var last := Sim.new(2, 1, 3, _tuning, _moves, now, "colosseum", 0, r)
	assert_eq([Array(now), last.who(0), last.who(1)], [["monk", "pirate"], "monk", "pirate"], "sudden death: those who were in the fight")
	assert_eq([last.lines.is_empty(), last.fighters[0].lives, last.fighters[0].percent], [true, 1, Sim.SUDDEN_PERCENT])


func test_only_the_last_knock_out_is_the_finishing_blow() -> void:
	for lives: int in [3, 2, 1]:
		var sim := _sim([["knight", "monk", "chief"], ["ronin", "pirate", "impi"]])
		var f: Fighter = sim.fighters[1]
		f.lives = lives
		sim._dress(1, lives)
		f.spawn(380, 200)
		f.ground = 0
		f.state = S.IDLE
		sim.frame = 500
		f.take_hit(KILL, 4500, 1, -1, 12)
		f.hitlag = 12
		sim._struck(1, 0)
		sim._judge()
		assert_eq([f.doomed, sim.finish_hold > 0], [1, lives == 1], "%d left" % lives)


func test_lines_from_elsewhere_are_taken_whole_or_not_at_all() -> void:
	var good: Array = [["knight", "knight", "monk"], ["ronin", "pirate", "impi"]]
	var r := MatchRules.from_dict(JSON.parse_string(JSON.stringify({"mode": 3, "line_size": 3, "lines": good})))
	assert_eq([r.mode, r.line_size, r.lines.size(), Array(r.lines[0])], [MatchRules.Mode.LINEUP, 3, 2, good[0]])
	assert_eq(MatchRules.from_dict(r.to_dict()).to_dict(), r.to_dict())
	for bad: Variant in ["x", 5, [["knight"]], [["knight", "monk", "nobody"], good[1]], [["knight", "monk", 3], good[1]],
			[["knight", "monk", "../knight"], good[1]], [good[0], ["ronin", "pirate", "impi", "monk"]], [good[0], null]]:
		assert_eq(MatchRules.from_dict({"mode": 3, "lines": bad}).lines.size(), 0, str(bad))
	for file in DirAccess.get_files_at(Sim.FIGHTERS_DIR):  # one whose drawings are not in yet
		if file.ends_with(".json") and not file.get_basename() in Sim.fighter_list():
			assert_eq(MatchRules.line([file.get_basename()], 3).size(), 0, file)
	for n: Variant in [4, 0, 99, -3, "5", null, 1e30]:
		assert_eq(MatchRules.from_dict({"line_size": n}).line_size, 3, str(n))
	assert_eq(MatchRules.from_dict({"line_size": 5.0}).line_size, 5)
	assert_eq(Array(MatchRules.line(["knight", "monk"], 5)), ["knight", "monk"], "one still being picked")
