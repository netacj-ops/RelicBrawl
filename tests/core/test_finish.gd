extends GutTest
## The sim's presentation state (VFX_KO_SPEC_v2 §3, §4.1; decisions 26 and 34): the kill check and `doomed`, the
## finishing blow's hold (finish_hold, finish_left, finish_target, finish_frame), and the "ko" event's line, movement
## and attacker. All of it saved state or an event of the sim, so it is the same on every peer and in every rollback.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const Lib := preload("res://tests/core/fuzz_lib.gd")
const S := Fighter.State
const N := InputFrame.NEUTRAL
const SUB := Fighter.SUB
const NONE: PackedInt32Array = [N, N]
const LAG := 12
const KILL := 400000  # a launch nobody survives from the ledge
const EDGE := Vector2i(380, 200)


## Two fighters (more with `players`) on their last life, 0 at centre stage and 1 standing at `at`.
func _sim(at := EDGE, lives := 1, players := 2) -> Sim:
	var sim := Sim.new(players, 1, lives, Tuning.new(), Fixture.moves())
	for i in players:
		var f: Fighter = sim.fighters[i]
		f.spawn([240, at.x, 150, 200][i], [200, at.y, 200, 200][i])
		f.ground = 0
		f.state = S.IDLE
	return sim


## Fighter t is hit as the sim's hits do it (take_hit, the freeze, _struck), then the step's end judges it.
func _hit(sim: Sim, t: int, kb: int, angle: int, lag := LAG) -> void:
	_strike(sim, t, kb, angle, lag)
	sim._judge()


func _strike(sim: Sim, t: int, kb: int, angle: int, lag := LAG) -> void:
	var f: Fighter = sim.fighters[t]
	f.take_hit(kb, angle, (1 if t == 0 else 0) + 1, -1, lag)
	f.hitlag = lag
	sim._struck(t, 1 if t == 0 else 0)


func _events(sim: Sim, type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in sim.events:
		if e.type == type:
			out.append(e)
	return out


func test_a_last_stock_kill_in_a_one_on_one_is_the_finishing_blow() -> void:
	var sim := _sim()
	sim.frame = 500
	_hit(sim, 1, KILL, 4500)
	assert_eq(sim.fighters[1].doomed, 1, "the launch kills with no one steering")
	assert_eq([sim.finish_hold, sim.finish_left, sim.finish_target, sim.finish_frame],
		[Sim.FINISH_FREEZE, Sim.FINISH_FREEZE + LAG + Sim.FINISH_TAIL, 1, 500])


func test_no_finish_with_a_life_left_but_he_is_doomed() -> void:
	var sim := _sim(EDGE, 2)
	sim.fighters[0].lives = 1  # the attacker's last life does not count: the victim's does
	_hit(sim, 1, KILL, 4500)
	assert_eq([sim.fighters[1].doomed, sim.finish_hold, sim.finish_left, sim.finish_frame], [1, 0, 0, -1])


func test_with_three_alive_there_is_no_check_at_all() -> void:
	var sim := _sim(EDGE, 1, 3)
	_hit(sim, 1, KILL, 4500)
	assert_eq([sim.fighters[1].doomed, sim.finish_left, sim._steps], [0, 0, 0], "no doomed, no finish, nobody stepped")
	sim.fighters[2].lives = 0  # the third is out: a one on one again
	sim.fighters[2].state = S.OUT
	_hit(sim, 1, KILL, 4500)
	assert_eq([sim.fighters[1].doomed, sim.finish_hold], [1, Sim.FINISH_FREEZE], "two alive of three: the finish")


func test_never_two_finishes_within_the_gap() -> void:
	var sim := _sim()
	sim.frame = 100
	_hit(sim, 1, KILL, 4500)
	assert_eq(sim.finish_frame, 100)
	for wait: int in [Sim.FINISH_GAP - 1, Sim.FINISH_GAP]:
		var again := _sim()
		again.finish_frame = 100
		again.finish_target = 1
		again.frame = 100 + wait
		_hit(again, 1, KILL, 4500)
		assert_eq(again.fighters[1].doomed, 1, "judged all the same")
		assert_eq(again.finish_hold > 0, wait >= Sim.FINISH_GAP, "%d frames after the last one" % wait)


func test_no_finish_while_the_last_ones_look_is_on() -> void:
	var sim := _sim()
	sim.finish_left = 3
	_hit(sim, 1, KILL, 4500)
	assert_eq([sim.finish_hold, sim.finish_left, sim.finish_frame], [0, 3, -1])


func test_a_trade_gives_no_finish() -> void:
	var sim := _sim()
	_strike(sim, 0, 30000, 4500)
	_strike(sim, 1, KILL, 4500)
	sim._judge()
	assert_eq([sim.fighters[1].doomed, sim.finish_hold, sim.finish_left], [1, 0, 0], "both were hit this step")


func test_a_kb_120_hit_at_the_ledge_does_not_finish() -> void:
	var sim := _sim()
	_hit(sim, 1, 120000, 4500)
	assert_eq(sim.fighters[1].state, S.TUMBLE)
	assert_eq([sim.finish_hold, sim.finish_left], [0, 0], "he can live: no finishing blow")


func test_a_launch_whose_hitstun_ends_inside_the_lines_is_not_doomed() -> void:
	var sim := _sim(Vector2i(420, 200))  # straight up past the ledge: he would fall to the bottom line, after his hitstun
	_hit(sim, 1, 90000, 9000)
	assert_eq(sim.fighters[1].state, S.TUMBLE)
	assert_gt(sim._steps, 0, "it was stepped, not rejected")
	assert_eq([sim.fighters[1].doomed, sim.finish_left], [0, 0], "with his hitstun over he can recover")


func test_a_launch_that_cannot_reach_a_line_is_hardly_stepped() -> void:
	var sim := _sim(Vector2i(240, 200))
	_hit(sim, 1, 85000, 8000)
	var v: Fighter = sim.fighters[1]
	assert_eq([v.state, v.doomed], [S.TUMBLE, 0])
	assert_lt(sim._steps, v.stun / 2, "from mid-stage: stepped only until it can no longer reach a line, not to his hitstun's end (%d)" % v.stun)
	for k in LAG + 20:
		sim.step(NONE)
	assert_eq(v.state, S.TUMBLE, "still flying")
	assert_false(sim._dies(1, N))
	assert_eq(sim._steps, 0, "late in the launch: the cheap reject, no stepping at all")


## Decision 26: only when he dies whichever way he steers. This launch kills with the stick at rest and not with
## the best DI, so he is doomed (the kill mark) but it is no finishing blow.
func test_a_kill_that_steering_survives_is_doomed_but_no_finish() -> void:
	var found := false
	for kb in range(100000, KILL, 5000):
		var sim := _sim()
		_hit(sim, 1, kb, 4500)
		if sim.fighters[1].doomed == 1 and sim.finish_hold == 0:
			found = true
			assert_gt(sim._steps, 0)
			break
	assert_true(found, "some launch from the ledge kills only a fighter who does not steer")


func test_the_hold_moves_nothing_and_the_finish_ends_with_the_match() -> void:
	var sim := _sim()
	_hit(sim, 1, KILL, 4500)
	var a: Fighter = sim.fighters[0]
	var v: Fighter = sim.fighters[1]
	var held := [a.state_frame, v.hitlag, v.x, v.y]
	for k in Sim.FINISH_FREEZE:
		assert_eq(sim.finish_hold, Sim.FINISH_FREEZE - k)
		sim.step(NONE)
		assert_eq([a.state_frame, v.hitlag, v.x, v.y], held, "hold frame %d: nobody steps" % k)
	assert_eq([sim.finish_hold, sim.finish_left, sim.frame], [0, LAG + Sim.FINISH_TAIL, Sim.FINISH_FREEZE])
	sim.step(NONE)
	assert_eq(v.hitlag, LAG - 1, "then the hit's own freeze runs")
	var n := 0
	while sim.winner() == -1 and n < 200:
		sim.step(NONE)
		n += 1
	assert_eq(sim.winner(), 0, "the finishing blow finished him")
	sim.step(NONE)
	assert_eq([sim.finish_hold, sim.finish_left], [0, 0], "the look ends with the match, whatever was left of it")


## A KO inside the look's window: the attacker falls first, so the finish was the loser's. It is let go at once.
func test_a_ko_inside_the_window_ends_the_look() -> void:
	var sim := _sim()
	_hit(sim, 1, KILL, 4500)
	for k in Sim.FINISH_FREEZE + 2:
		sim.step(NONE)
	assert_gt(sim.finish_left, 0)
	sim.fighters[0].y = sim.stage.blast_bottom + SUB  # his own fall
	sim.step(NONE)
	assert_eq(sim.winner(), 1)
	sim.step(NONE)
	assert_eq([sim.finish_hold, sim.finish_left], [0, 0])


## The hold is no extra freeze to SDI or DI in: mashing the stick through it changes nothing.
func test_mashing_through_the_hold_changes_nothing() -> void:
	var states: Array[PackedInt64Array] = []
	for mash: int in [0, 1]:
		var sim := _sim()
		_hit(sim, 1, KILL, 4500)
		for k in Sim.FINISH_FREEZE:
			var stick: int = InputFrame.pack(0, 127 if k % 2 == 0 else -127, -127 if k % 4 < 2 else 127)
			sim.step(PackedInt32Array([N, stick if mash == 1 else N]))
		for k in LAG + 20:
			sim.step(NONE)
		states.append(sim.save_state())
	assert_eq(states[0], states[1], "the same launch with and without the mashing")


## prev_input stands still in the hold, so a button pressed in it and still down at its end is a fresh press then.
func test_a_press_in_the_hold_is_fresh_when_it_ends() -> void:
	var sim := _sim()
	_hit(sim, 1, KILL, 4500)
	var shield := PackedInt32Array([N | InputFrame.SHIELD, N])
	for k in Sim.FINISH_FREEZE:
		sim.step(shield if k > 5 else NONE)
	assert_eq([sim.fighters[0].state, sim.fighters[0].prev_input], [S.IDLE, N], "nothing was read in the hold")
	sim.step(shield)
	assert_eq(sim.fighters[0].state, S.SHIELD, "a press on the first frame after it: the shield is up")


func test_doomed_ends_with_the_hitstun_the_next_hit_and_the_respawn() -> void:
	var sim := _sim(EDGE, 3)
	var v: Fighter = sim.fighters[1]
	_hit(sim, 1, KILL, 4500)
	assert_eq(v.doomed, 1)
	_hit(sim, 1, 85000, 13500)  # a new, weaker launch back toward the stage: judged again
	assert_eq(v.doomed, 0, "the next hit")
	_hit(sim, 1, KILL, 4500)
	v.stun = 0
	sim.step(NONE)
	assert_eq(v.doomed, 0, "hitstun over")
	_hit(sim, 1, KILL, 4500)
	var n := 0
	while v.state != S.RESPAWN and n < 200:
		sim.step(NONE)
		n += 1
	assert_eq([v.state, v.doomed, v.lives], [S.RESPAWN, 0, 2], "the KO it foretold, and the respawn clears it")


## The verdict is a pure function of his state, so a rollback's re-step of the same hit costs no stepping.
func test_the_same_state_is_judged_once() -> void:
	var sim := _sim()
	var before := sim.save_state()
	_hit(sim, 1, KILL, 4500)
	var steps: int = sim._steps
	assert_gt(steps, 0)
	sim.load_state(before)
	sim.fighters[1].state = S.IDLE  # load_state leaves no scratch behind; as before the first hit
	sim._steps = 0
	_hit(sim, 1, KILL, 4500)
	assert_eq([sim._steps, sim.fighters[1].doomed, sim.finish_hold], [0, 1, Sim.FINISH_FREEZE], "remembered")
	sim.load_state(before)
	sim.apply_tuning()  # new numbers: the verdicts are forgotten
	_hit(sim, 1, KILL, 4500)
	assert_eq(sim._steps, steps)


func test_a_real_last_stock_smash_at_the_ledge_holds_the_sim() -> void:
	var sim := _sim()
	var a: Fighter = sim.fighters[0]
	var v: Fighter = sim.fighters[1]
	a.spawn(355, 200)
	a.ground = 0
	a.state = S.IDLE
	a.facing = 1
	v.percent = 250000
	sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT), N]))
	var n := 0
	while _events(sim, "hit").is_empty() and n < 60:
		sim.step(NONE)
		n += 1
	assert_eq(_events(sim, "hit").size(), 1, "the smash landed")
	assert_eq([v.doomed, sim.finish_hold, sim.finish_target, sim.finish_frame], [1, Sim.FINISH_FREEZE, 1, sim.frame - 1])
	assert_eq(sim.finish_left, Sim.FINISH_FREEZE + maxi(a.hitlag, v.hitlag) + Sim.FINISH_TAIL, "the larger freeze left")
	var frozen := [a.hitlag, v.hitlag]
	sim.step(NONE)
	assert_eq([a.hitlag, v.hitlag, sim.events.size()], [frozen[0], frozen[1], 0], "held: the freeze has not begun")
	n = 0
	while sim.winner() == -1 and n < 300:
		sim.step(NONE)
		n += 1
	assert_eq(sim.winner(), 0)


func test_a_last_stock_back_throw_kill_is_a_finishing_blow() -> void:
	var sim := _sim(Vector2i(130, 200))
	var a: Fighter = sim.fighters[0]
	var v: Fighter = sim.fighters[1]
	a.spawn(110, 200)  # at the left ledge, facing the stage: a back throw sends him out to the left
	a.ground = 0
	a.state = S.IDLE
	a.facing = 1
	v.facing = -1
	v.percent = 400000
	sim.step(PackedInt32Array([N | InputFrame.GRAB, N]))
	var n := 0
	while a.state != S.GRAB_HOLD and n < 30:
		sim.step(NONE)
		n += 1
	assert_eq(a.state, S.GRAB_HOLD)
	sim.step(PackedInt32Array([InputFrame.pack(0, -127, 0), N]))
	n = 0
	while _events(sim, "throw").is_empty() and n < 60:
		sim.step(NONE)
		n += 1
	assert_eq(_events(sim, "throw").size(), 1)
	assert_eq([v.state, v.doomed, v.hitlag], [S.TUMBLE, 1, 0])
	assert_eq([sim.finish_hold, sim.finish_left, sim.finish_target], [Sim.FINISH_FREEZE, Sim.FINISH_FREEZE + Sim.FINISH_TAIL, 1],
		"a throw has no freeze: the hold and the tail")


func test_the_ko_event_says_where_how_and_by_whom() -> void:
	var sim := _sim(EDGE, 3)
	var v: Fighter = sim.fighters[1]
	sim.frame = 50
	_hit(sim, 1, KILL, 0)  # along the floor, out to the right
	assert_eq(v.hit_frame, 50)
	var n := 0
	while _events(sim, "ko").is_empty() and n < 200:
		sim.step(NONE)
		n += 1
	var e: Dictionary = _events(sim, "ko")[0]
	assert_eq([e.player, e.line, e.attacker, e.lives], [1, Sim.Line.RIGHT, 0, 2])
	assert_gt(e.dx, 0, "he was moving right")
	assert_eq([v.kb_from, v.hit_frame, v.hit_by], [0, 0, 0], "the respawn clears the credit")
	# a self-destruct after the respawn is nobody's
	v.state = S.AIR
	v.x = 240 * SUB
	v.y = sim.stage.blast_bottom - 2 * SUB
	v.vy = 900
	sim.step(NONE)
	e = _events(sim, "ko")[0]
	assert_eq([e.player, e.line, e.attacker, e.dx, e.lives], [1, Sim.Line.BOTTOM, -1, 0, 1])
	assert_gt(e.dy, 0, "falling")


func test_ko_credit_lasts_three_minutes_and_names_each_line() -> void:
	for late: int in [Sim.KO_CREDIT, Sim.KO_CREDIT + 1]:
		var sim := _sim(Vector2i(240, 200), 3)
		var v: Fighter = sim.fighters[1]
		_hit(sim, 1, 30000, 4500, 0)
		sim.frame = late
		v.x = sim.stage.blast_left - 50 * SUB
		sim.step(NONE)
		var e: Dictionary = _events(sim, "ko")[0]
		assert_eq([e.line, e.attacker], [Sim.Line.LEFT, 0 if late <= Sim.KO_CREDIT else -1], "%d frames after the hit" % late)
	var top := _sim(Vector2i(240, 200), 3)
	_hit(top, 1, KILL, 9000)
	var n := 0
	while _events(top, "ko").is_empty() and n < 200:
		top.step(NONE)
		n += 1
	var up: Dictionary = _events(top, "ko")[0]
	assert_eq(up.line, Sim.Line.TOP)
	assert_lt(up.dy, 0, "rising")


## Two KOs on one frame, both nobody's: the events stay apart in net/rollback.gd's key, which reads `attacker` first.
func test_two_kos_on_one_frame_have_their_own_event_keys() -> void:
	var sim := _sim(EDGE, 3)
	for f in sim.fighters:
		f.y = sim.stage.blast_bottom + SUB
	sim.step(NONE)
	var kos := _events(sim, "ko")
	assert_eq(kos.size(), 2)
	assert_ne(Rollback.event_key(0, kos[0]), Rollback.event_key(0, kos[1]))


func test_every_sim_variable_is_saved_or_a_named_setting() -> void:
	# not state: the rng's object (its state is saved), what the match was built with, and this step's events
	var settings: Array[StringName] = [&"rng", &"stage", &"fighters", &"tuning", &"moves", &"start_lives", &"time_frames", &"fighter_names", &"lines", &"events",
		&"rules", &"score"]  # the score is saved in a Time match only (tests/core/test_match_rules.gd)
	var missing: Array[String] = []
	var seen := 0
	for prop in Sim.new(2).get_property_list():
		if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not String(prop.name).begins_with("_"):
			seen += 1
			if prop.name != "frame" and not Sim.STATE.has(StringName(prop.name)) and not settings.has(StringName(prop.name)):
				missing.append(prop.name)
	assert_gt(seen, Sim.STATE.size(), "the list really holds Sim's variables")
	assert_eq(missing, [] as Array[String])
	assert_eq(Sim.HEADER, 3 + Sim.STATE.size())
	var sim := Sim.new(2)
	var fresh := Sim.new(2)
	for i in Sim.STATE.size():
		sim.set(Sim.STATE[i], 11 + i)
	assert_ne(sim.checksum(), fresh.checksum(), "in the checksum")
	fresh.load_state(sim.save_state())
	for i in Sim.STATE.size():
		assert_eq(fresh.get(Sim.STATE[i]), 11 + i, String(Sim.STATE[i]))


## The check as plain stepping: his whole step, input read every frame. Only the presses that wait are wiped, as the sim's lean one does:
## an attack pressed before the blow can end the tumble on its last frame, and the check does not judge that. The two must agree.
func _plain(sim: Sim, t: int, input: int) -> bool:
	var f: Fighter = sim.fighters[t]
	var buf := PackedInt64Array()
	buf.resize(Fighter.FIELDS.size())
	f.write_state(buf, 0)
	var scratch: Array = []
	for key in Sim.SCRATCH:
		scratch.append(f.get(key))
	f.hitlag = mini(f.hitlag, 1)
	f.sdi_wait = -1
	f.buffer = Fighter.BUFFER_EMPTY
	f._stool = -1
	var out := false
	for k in Sim.CHECK_MAX:
		f.step(input, sim.stage)
		if sim.stage.outside_blast_zone(f):
			out = true
			break
		if f.stun == 0 or f.state != S.TUMBLE:
			break
	for i in Fighter.FIELDS.size():
		f.set(Fighter.FIELDS[i], buf[i])
	for i in Sim.SCRATCH.size():
		f.set(Sim.SCRATCH[i], scratch[i])
	return out


static func _all(sim: Sim) -> Array:
	var out: Array = [sim.save_state()]
	for f in sim.fighters:
		for key in Sim.SCRATCH:
			out.append(f.get(key))
		out.append(f._probe)
	return out


## The check must be invisible (VFX_KO_SPEC_v2 §8.3): twin sims on random fights, one of them judging every launched
## fighter three ways after every step, stay the same in every saved field and every scratch value. On the way: the
## cheap reject never refuses a launch the stepping says kills, the lean stepping agrees with a fighter's whole
## step, and a frame's check stays under its cap.
func test_the_check_is_invisible_safe_and_capped_over_random_fights() -> void:
	var probes := 0
	var kills := 0
	var rejected := 0
	var finishes := 0
	var doomed := 0
	var bad: Array[String] = []
	for sd in [1, 2, 3, 4, 5, 6]:
		var lives: int = 1 if sd % 2 == 0 else 3
		var a: Sim = Lib.make_sim(2, lives, sd > 2, sd)
		var b: Sim = Lib.make_sim(2, lives, sd > 2, sd)
		var gen = Lib.Gen.new(Lib.Mix.PRESSURE if sd % 2 == 1 else Lib.Mix.BIASED, 2, sd)
		var pct: int = 250000 if lives == 1 else 90000  # last-stock rounds at a % where a clean hit kills: random play lands few
		for f0 in a.fighters + b.fighters:
			f0.percent = pct
		for k in 1500:
			if a.winner() != -1:  # a new round from the same state: more last-stock hits
				for s: Sim in [a, b]:
					for f in s.fighters:
						f.lives = lives
						f.spawn(240, 100)
						f.percent = pct
			var inputs: PackedInt32Array = gen.next(a)
			a.step(inputs)
			b.step(inputs)
			if a._steps > 3 * Sim.CHECK_MAX:
				bad.append("seed %d frame %d: %d check steps" % [sd, a.frame, a._steps])
			finishes += 1 if a.finish_frame == a.frame - 1 else 0
			for t in 2:
				var f: Fighter = b.fighters[t]
				doomed += f.doomed
				if f.state != S.TUMBLE or f.stun == 0 or f.hitlag > 1:
					continue
				for input: int in [N, InputFrame.pack(0, 127, 0), InputFrame.pack(0, 0, -127)]:
					probes += 1
					var dies: bool = b._dies(t, input)
					b._probe_state.resize(Fighter.FIELDS.size() + 2)
					f.write_state(b._probe_state, 0)
					var stepped: bool = b._flies_out(f, input)
					kills += 1 if stepped else 0
					if not b._can_reach(f):
						rejected += 1
					if dies != stepped:
						bad.append("seed %d frame %d: the check says %s, the stepping %s" % [sd, b.frame, dies, stepped])
					if stepped != _plain(b, t, input):
						bad.append("seed %d frame %d: lean and whole stepping differ" % [sd, b.frame])
			if _all(a) != _all(b):
				bad.append("seed %d frame %d: the judged sim differs" % [sd, a.frame])
			if bad.size() > 5:
				break
	assert_eq(bad, [] as Array[String])
	gut.p("probes %d, kills %d, rejected %d, finishes %d, doomed frames %d" % [probes, kills, rejected, finishes, doomed])
	assert_gt(probes, 300, "launches were judged")
	assert_gt(kills, 10, "some killed")
	assert_gt(rejected, 10, "some were rejected unstepped")
	assert_gt(finishes, 0, "a finishing blow came up in play")
	assert_gt(doomed, 0)


## A rollback over a finishing blow: wrong guesses in which the smash never lands, then a load and a re-step, give the
## straight run's states; and a guessed finish that the real inputs take back leaves no hold and no look behind.
func test_a_rollback_over_a_finish_gives_the_straight_runs_states() -> void:
	var script: Array[PackedInt32Array] = [PackedInt32Array([InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT), N])]
	for k in 60:
		script.append(NONE)
	var make := func() -> Sim:
		var sim := _sim()
		sim.fighters[0].spawn(355, 200)
		sim.fighters[0].ground = 0
		sim.fighters[0].state = S.IDLE
		sim.fighters[1].percent = 250000
		return sim
	var straight: Sim = make.call()
	var states: Array[PackedInt64Array] = []
	for k in script.size():
		states.append(straight.save_state())
		straight.step(script[k])
	states.append(straight.save_state())
	var at := straight.finish_frame
	assert_gt(at, 0, "the script lands the finishing blow")
	var away := PackedInt32Array([N, N | InputFrame.SHIELD])  # the wrong guess: the victim shields it
	for from: int in [at - 6, at - 1, at, at + 1, at + 5]:
		var sim: Sim = make.call()
		for k in from:
			sim.step(script[k])
		var saved := sim.save_state()
		for k in 8:
			sim.step(away if from < at else PackedInt32Array([N | InputFrame.SHIELD, N | InputFrame.JUMP]))
		sim.load_state(saved)
		var same := true
		for k in range(from, script.size()):
			sim.step(script[k])
			same = same and sim.save_state() == states[k + 1]
		assert_true(same, "loaded at frame %d (the finish is frame %d)" % [from, at])
	# the other way: the guess lands the blow, the truth does not
	var sim: Sim = make.call()
	for k in at - 6:
		sim.step(script[k])
	var saved := sim.save_state()
	for k in 8:
		sim.step(script[at - 6 + k])
	assert_gt(sim.finish_left, 0, "the guess: a finish")
	sim.load_state(saved)
	for k in 8:
		sim.step(away)
	assert_eq([sim.finish_hold, sim.finish_left, sim.finish_frame, sim.fighters[1].doomed], [0, 0, -1, 0], "taken back whole")
