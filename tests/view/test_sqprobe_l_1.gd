extends GutTest
const Gate := preload("res://tests/view/squire_gate.gd")
const A := Squire.Act
const SUB := Fighter.SUB
const VARS: Array[String] = ["-", "s", "c", "sc", "p", "scp", "scpo"]
var hit := PackedFloat32Array()
var none := PackedInt32Array()
var cases := {}
var total := 0
var truth := 0.0
var _sure := 1.0
var _habit := false


## A player with habits: low kicks and grabs up close, a dash attack from afar, a roll away from every blow, back kicks in the air.
func _player(sim: Sim, me: int) -> int:
	var f: Fighter = sim.fighters[me]
	var t: Fighter = sim.fighters[1 - me]
	var st: Stage = sim.stage
	_habit = false
	if Squire.foe_does(sim, f) != Squire.Foe.OFF and f.state in [Fighter.State.LANDING, Fighter.State.ATTACK, Fighter.State.AIR_ATTACK, Fighter.State.SKID, Fighter.State.JUMPSQUAT, Fighter.State.SHIELD]:
		return InputFrame.NEUTRAL  # else the CPU's presses wait in the buffer and come out as his
	if not Squire.can_choose(f) or Squire.foe_does(sim, t) == Squire.Foe.OFF or Squire.foe_does(sim, f) == Squire.Foe.OFF or t.invincible():
		return Bot.think(sim, me, Bot.Mode.FIGHT)
	var toward: int = signi(t.x - f.x) if t.x != f.x else f.facing
	var ahead: int = (st.floor_right - f.x if toward > 0 else f.x - st.floor_left) / SUB
	var behind: int = (f.x - st.floor_left if toward > 0 else st.floor_right - f.x) / SUB
	var can: Array[int] = Squire._can(f, ahead, behind)
	var d: int = absi(t.x - f.x) / SUB - Bot._reach(f)
	var dice: int = Bot._dice(sim.frame, me + 40, Bot._salt(sim))
	var act: int = A.WALK
	_sure = 1.0
	if f.ground < 0:
		act = A.BAIR if dice < 80 else A.WAIT
		_sure = 0.8 if dice < 80 else 0.2
	elif Squire.foe_does(sim, t) == Squire.Foe.SHIELDING and d <= 0:
		act = A.GRAB
	elif Squire.foe_does(sim, t) == Squire.Foe.ATTACKING and t.state_frame >= 12 and d <= 30:
		act = A.ROLL_OUT
	elif d <= 0:
		act = A.DTILT if dice < 65 else A.GRAB
		_sure = 0.65 if dice < 65 else 0.35
	elif d <= 90:
		act = A.DASH_ATTACK if dice < 60 else (A.JUMP if dice < 75 else A.WALK)
		_sure = 0.6 if dice < 60 else (0.15 if dice < 75 else 0.25)
	_habit = act in can
	return Squire._press(sim, f, t, act, toward, ahead, behind) if _habit else Bot.think(sim, me, Bot.Mode.FIGHT)


## The choice an input of the CPU's begins.
func _means(input: int, f: Fighter, toward: int) -> int:
	var b: int = InputFrame.buttons(input)
	var x: int = InputFrame.stick_x(input)
	var y: int = InputFrame.stick_y(input)
	var air: bool = f.ground < 0
	if b & InputFrame.SMASH:
		var c: int = InputFrame.c_dir(input)
		if air:
			return A.UAIR if c == InputFrame.C_UP else A.DAIR
		return A.USMASH if c == InputFrame.C_UP else (A.DSMASH if c == InputFrame.C_DOWN else A.FSMASH)
	if b & InputFrame.SPECIAL:
		return A.USPECIAL if y < -64 else (A.DSPECIAL if y > 64 else (A.SSPECIAL if absi(x) >= 100 else A.NSPECIAL))
	if b & InputFrame.GRAB:
		return A.GRAB
	if b & InputFrame.JUMP:
		return A.JUMP
	if b & InputFrame.SHIELD:
		if air:
			return A.AIR_DODGE
		return A.SPOT if y > 64 else (A.SHIELD if x == 0 else (A.ROLL_IN if x * toward > 0 else A.ROLL_OUT))
	if b & InputFrame.ATTACK:
		if air:
			return A.UAIR if y < -40 else (A.DAIR if y > 40 else (A.NAIR if x == 0 else (A.FAIR if x * f.facing > 0 else A.BAIR)))
		if f.state == Fighter.State.RUN or f.state == Fighter.State.DASH:
			return A.DASH_ATTACK
		return A.UTILT if y < -40 else (A.DTILT if y > 40 else (A.JAB if x == 0 else A.FTILT))
	return A.WAIT if absi(x) < 30 else (A.WALK if x * toward > 0 else A.BACK)


func test_l() -> void:
	var q := Squire.new("knight")
	var fights := 0
	for after: int in [3, 10, 30]:
		while fights < after:
			_watch_player(q, 7001 + fights, true)
			fights += 1
		hit.resize(0)
		hit.resize(VARS.size())
		none.resize(0)
		none.resize(VARS.size())
		cases = {}
		total = 0
		truth = 0.0
		for n in 10:
			_watch_player(q, 8001 + n, false)
		var words := "PROBE after %d level %d choices %d ceiling %.1f" % [after, q.level(), total, truth * 100 / total]
		for v in VARS.size():
			words += " | %s %.1f none %d" % [VARS[v], hit[v] * 100 / total, none[v]]
		print(words)
		for key: String in cases:
			print("PROBE %d %s n %d hit %.0f did %s" % [after, key, cases[key][0], cases[key][1] * 100 / cases[key][0], str(cases[key][2])])
	assert_true(true)


## A fight of the player's. Learned from, or else: his choices, how many of them the Squire and the CPU make too.
func _watch_player(q: Squire, seed_value: int, learns: bool) -> Vector3i:
	var out := Vector3i.ZERO
	var sim := Gate.fight("knight", seed_value)
	var seat: int = seed_value % 2
	var cpu := -1
	var was := false
	for n in 5 * 60 * 60:
		if sim.winner() != -1:
			break
		var f: Fighter = sim.fighters[seat]
		var t: Fighter = sim.fighters[1 - seat]
		if learns:
			q.learn(sim, seat)
		else:
			q._watch(sim, seat)
			var s: Squire.Seen = q._seen[seat]
			if s.began >= 0:
				var air: bool = s.from / 60 % 4 != Squire.Me.GROUND
				if cpu >= 0 and was:  # where he chose by habit
					var acts: Array[int] = Squire.IN_AIR if air else Squire.ON_FLOOR
					var t_sum := 0.0
					var k: int = acts.find(s.began)
					for v in VARS.size():
						Squire.k_score = not "s" in VARS[v]
						Squire.k_cpu = not "c" in VARS[v]
						Squire.k_pairs = not "p" in VARS[v]
						Squire.k_own = "o" in VARS[v]
						Squire.out_all = 0
						q.choose(s.from, acts, 0, s.before)
						hit[v] += float(Squire.out_w[k]) / Squire.out_all if Squire.out_all > 0 and k >= 0 else 0.0
						none[v] += int(Squire.out_all == 0)
						if v == 0:
							var key: String = "%s foe%d dist%d" % ["air" if air else "floor", s.from / 12 % 5, s.from % 4]
							var c: Array = cases.get_or_add(key, [0, 0.0, {}])
							c[0] += 1
							c[1] += float(Squire.out_w[k]) / Squire.out_all if Squire.out_all > 0 and k >= 0 else 0.0
							c[2][s.began] = c[2].get(s.began, 0) + 1
					total += 1
					truth += _sure
					out.x += 1
			cpu = -1
			if Squire.can_choose(f):  # the CPU presses on even frames only
				var odd: int = sim.frame % 2
				sim.frame -= odd
				cpu = _means(Bot.think(sim, seat, Bot.Mode.FIGHT), f, signi(t.x - f.x) if t.x != f.x else f.facing)
				sim.frame += odd
		var inputs := PackedInt32Array([0, 0])
		inputs[seat] = _player(sim, seat)
		was = _habit
		inputs[1 - seat] = Bot.think(sim, 1 - seat, Bot.Mode.FIGHT)
		sim.step(inputs)
	return out
