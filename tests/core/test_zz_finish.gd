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


## The check as plain stepping: his whole step, input read every frame, no buffer wiped. The sim's lean one must agree.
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
	var said: Array[String] = []
	for sd in range(1, 25):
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
						var was := [f.buffer, f.flicks]
						f.buffer = Fighter.BUFFER_EMPTY
						var no_press: bool = _plain(b, t, input)
						f.buffer = was[0]
						f.flicks = Fighter.FLICKS_EMPTY
						var no_flick: bool = _plain(b, t, input)
						f.buffer = Fighter.BUFFER_EMPTY
						var neither: bool = _plain(b, t, input)
						f.buffer = was[0]
						f.flicks = was[1]
						said.append("s%d f%d in%d lean=%s nopress=%s noflick=%s neither=%s at %d,%d v%d kb%d buf%x prev%x" % [sd, b.frame, input, stepped, no_press, no_flick, neither, f.x / SUB, f.y / SUB, f.vy, f.kb_speed, f.buffer, f.prev_input])
			if _all(a) != _all(b):
				bad.append("seed %d frame %d: the judged sim differs" % [sd, a.frame])
			if bad.size() > 5:
				break
	assert_eq("", "x", "FINISH n=%d of %d probes bad=%s | %s" % [said.size(), probes, bad, " | ".join(said.slice(0, 9))])
	gut.p("probes %d, kills %d, rejected %d, finishes %d, doomed frames %d" % [probes, kills, rejected, finishes, doomed])
	assert_gt(probes, 300, "launches were judged")
	assert_gt(kills, 10, "some killed")
	assert_gt(rejected, 10, "some were rejected unstepped")
	assert_gt(finishes, 0, "a finishing blow came up in play")
	assert_gt(doomed, 0)


## A rollback over a finishing blow: wrong guesses in which the smash never lands, then a load and a re-step, give the
## straight run's states; and a guessed finish that the real inputs take back leaves no hold and no look behind.
