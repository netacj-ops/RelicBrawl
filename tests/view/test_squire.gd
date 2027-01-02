extends GutTest
## The Squire (view/squire.gd): his file is refused unless it is whole, learning moves his choices the right way, the same seed gives
## the same fight, and he plays more like his player than the CPU does.

const Gate := preload("res://tests/view/squire_gate.gd")
const A := Squire.Act
const SUB := Fighter.SUB

static var _some: Squire = null
var _habit := false  # _player() did as he is used to, not as the CPU


## One who has watched a minute and fought another.
func _learned() -> Squire:
	if _some == null:
		_some = Squire.new("knight")
		for plays: bool in [false, true]:
			var sim := Gate.fight("knight", 3)
			for n in 3600:
				_some.learn(sim, 0, plays)
				if sim.winner() != -1:
					break
				sim.step(PackedInt32Array([_some.think(sim, 0) if plays else Bot.think(sim, 0, Bot.Mode.FIGHT), Bot.think(sim, 1, Bot.Mode.FIGHT)]))
	return _some


func test_his_file_comes_back_as_it_was() -> void:
	var d: Dictionary = _learned().to_data()
	assert_gt(d.cells.size(), 20)
	var text: String = JSON.stringify(d)
	var back: Squire = Squire.from_data(JSON.parse_string(text))
	assert_not_null(back)
	if back != null:
		assert_eq(JSON.stringify(back.to_data()), text)


func test_a_full_head_still_fits() -> void:
	var q := Squire.new("knight")
	for i in q._style.size():
		q._style[i] = (i * 7919) % 32
		q._tries[i] = (i * 104729) % 128
		q._score[i] = ((i * 1299709) % 1000 - 500) * Squire.FINE
	q._pairs.fill(255)
	var d: Dictionary = q.to_data()
	assert_lte(JSON.stringify(d).length(), Squire.MAX_BYTES)
	assert_gt(d.cells.size(), 100)
	assert_not_null(Squire.from_data(d))


func test_a_file_from_before_the_fights_were_counted() -> void:
	var d: Dictionary = _learned().to_data()
	for key: String in ["fights", "won", "beaten"]:
		d.erase(key)
	d.v = 1
	var q: Squire = Squire.from_data(d)
	assert_not_null(q)
	if q != null:
		assert_eq([q.fights, q.won, q.beaten, q.to_data().cells], [0, 0, {}, d.cells])


## The card says what the table holds, and that he is still learning where it holds too little.
func test_what_his_card_says() -> void:
	var q := Squire.new("knight")
	assert_eq(SquireCard.lines(q), [["Still learning", "0 fights so far"]])
	for win: bool in [true, false, true, true]:
		q.count_fight(win, ["ronin"] if win else ["monk"])
	assert_eq(SquireCard.lines(q), [["Still learning", "4 fights so far"]], "fights, but nothing seen")
	var free: int = (Squire.Foe.FREE * 3 + 1) * 4 * Squire.ACTS
	var hit_at: int = (Squire.Foe.ATTACKING * 3 + 1) * 4 * Squire.ACTS
	q._style[free + Squire.Act.SSPECIAL] = 30
	q._style[hit_at + Squire.Act.SHIELD] = 8
	assert_eq(SquireCard.lines(q)[1], ["Habit", "Still learning"])
	q._style[hit_at + Squire.Act.ROLL_OUT] = 20
	assert_eq(SquireCard.lines(q), [["Favorite move", "Side special"], ["Habit", "Roll away when attacked"], ["Best against", "Ronin"], ["Learning", "4 fights so far"]])
	assert_eq([q.fights, q.won, q.beaten], [4, 3, {"ronin": 3}])
	assert_eq(SquireCard.ACTS.size(), Squire.ACTS)
	assert_eq([1, 9, 10, 24, 25, 40, 49, 50].map(SquireCard.metal), [0, 0, 1, 1, 2, 3, 3, 4])
	for who: String in Ladder.roster():
		assert_true(ResourceLoader.exists(SquireCard.BEHIND % who), who)


func test_a_bad_file_is_refused() -> void:
	var good: Dictionary = _learned().to_data()
	assert_not_null(Squire.from_data(good))
	for bad: Variant in [null, 3, "x", [], {}]:
		assert_null(Squire.from_data(bad), str(bad))
	var many: Array = []
	many.resize(5000)
	many.fill(1 << 22 | 1 << 12 | 1)
	var wrong := {"v": [0, 1, 3, "1", null], "fights": [-1, 1.5, "a"], "won": [-1, 5], "beaten": [[], {"nobody": 1}, {"knight": 0}, {"knight": "a"}, {"knight": 1.5}], "fighter": ["nobody", 3, "../knight"], "exp": [-1, 1.5, INF, NAN, Squire.MAX_EXP + 1, "9"], "react": [0, 11, 25, null],
		"charge": [[], [0, 0], [0, 0, 61], [0, 0, -1], [0, 0, "a"], 5], "pairs": [[5, 5], [-1], [1 << 40], [3], [null], "x", many],
		"cells": [[1], [-5], [1 << 22], [1.5], [INF], ["a"], [[]], [(Squire.SITS * Squire.ACTS + 1) << 22 | 1 << 12 | 1], [(Squire.SITS * Squire.ACTS) << 22 | 1 << 12 | 1, 1 << 22 | 1 << 12 | 1], many, {}]}
	for key: String in wrong:
		for v: Variant in wrong[key]:
			var d: Dictionary = good.duplicate(true)
			d[key] = v
			assert_null(Squire.from_data(d), "%s: %s" % [key, str(v).left(60)])
	var more: Dictionary = good.duplicate(true)
	more["more"] = 1
	assert_null(Squire.from_data(more))
	more.erase("more")
	more.erase("react")
	assert_null(Squire.from_data(more))


## How often, in a hundred, he would choose `act` there.
func _share(q: Squire, sit: int, act: int) -> int:
	var n := 0
	for i in 200:
		n += int(q.choose(sit, Squire.ON_FLOOR, i * 50) == act)
	return n / 2


func test_what_works_is_chosen_more_and_what_fails_less() -> void:
	var q := Squire.new("knight")
	q.learned = Squire.MAX_EXP
	var sit := 13  # his reach and a little, level, on the floor
	assert_eq(_share(q, sit, -1), 100, "knowing nothing, he is the CPU")
	for a: int in [A.DTILT, A.FTILT, A.GRAB]:
		q._style[sit * Squire.ACTS + a] = 10
		q._tries[sit * Squire.ACTS + a] = 20
	var even: int = _share(q, sit, A.DTILT)
	assert_almost_eq(_share(q, sit, A.FTILT), even, 3)
	q._score[sit * Squire.ACTS + A.DTILT] = 100 * Squire.FINE
	q._score[sit * Squire.ACTS + A.FTILT] = -100 * Squire.FINE
	assert_gt(_share(q, sit, A.DTILT), even + 15)
	assert_lt(_share(q, sit, A.FTILT), even / 2)
	assert_gt(_share(q, sit, A.DTILT), _share(q, sit, A.JAB), "his player's way stays his")
	var left: int = _share(q, sit, -1)
	q._tries[sit * Squire.ACTS + Squire._cpu_slot(sit)] = 60
	q._score[sit * Squire.ACTS + Squire._cpu_slot(sit)] = 100 * Squire.FINE
	assert_gt(_share(q, sit, -1), left, "where the CPU does better, he leaves it to the CPU")
	assert_false(Squire._cpu_slot(sit) in Squire.ON_FLOOR)
	assert_false(Squire._cpu_slot(sit + 60) in Squire.IN_AIR)


func test_a_blow_is_counted_and_scored_by_what_it_brought() -> void:
	var q := Squire.new("knight")
	var sim := Gate.fight("knight", 1)
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(220 + 30 * i, sim.stage.floor_y / SUB)
		f.ground = 0
		f.state = Fighter.State.IDLE
		f.facing = 1 - 2 * i
	for n in 130:
		q.learn(sim, 0)
		sim.step(PackedInt32Array([InputFrame.pack(InputFrame.ATTACK, 0, 80) if n == 4 else InputFrame.NEUTRAL, InputFrame.NEUTRAL]))
	var hits := 0
	var score := 0
	for i in range(A.DTILT, q._style.size(), Squire.ACTS):
		hits += q._style[i]
		score += q._score[i]
	assert_eq(hits, 1)
	assert_gt(sim.fighters[1].percent, 0)
	assert_gt(score, 0)


func test_the_same_seed_is_the_same_fight() -> void:
	var d: Dictionary = _learned().to_data()
	var ends: Array = []
	for n in 2:
		var q: Squire = Squire.from_data(d)
		var sim := Gate.fight("knight", 9)
		var rng: int = sim.rng.state
		for i in 1500:
			sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT), q.think(sim, 1)]))
		assert_eq(sim.rng.state, rng, "the sim's dice are not his")
		ends.append(sim.checksum())
	assert_eq(ends[0], ends[1])


func test_he_is_never_faster_than_a_hand() -> void:
	var q := Squire.new("knight")
	assert_eq(q.level(), 1)
	assert_eq(q.reaction(), Squire.REACT_SLOW)
	q.learned = 12005
	assert_eq(q.level(), Squire.MAX_LEVEL)
	assert_eq(q.reaction(), Squire.REACT)


# --- he plays like you ---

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
	if f.ground < 0:
		act = A.BAIR if dice < 80 else A.WAIT
	elif Squire.foe_does(sim, t) == Squire.Foe.SHIELDING and d <= 0:
		act = A.GRAB
	elif Squire.foe_does(sim, t) == Squire.Foe.ATTACKING and t.state_frame >= 12 and d <= 30:
		act = A.ROLL_OUT
	elif d <= 0:
		act = A.DTILT if dice < 65 else A.GRAB
	elif d <= 90:
		act = A.DASH_ATTACK if dice < 60 else (A.JUMP if dice < 75 else A.WALK)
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


func test_he_plays_like_his_player_soon_and_later() -> void:
	var q := Squire.new("knight")
	var fights := 0
	for after: int in [3, 10, 30]:
		while fights < after:
			_watch_player(q, 7001 + fights, true)
			fights += 1
		var got := Vector3i.ZERO
		for n in 10:
			got += _watch_player(q, 8001 + n, false)
		print("LIKENESS after %d fights, level %d: of %d choices the Squire makes the same in %d (%d %%), the CPU in %d (%d %%)" % [after, q.level(), got.x, got.y, got.y * 100 / got.x, got.z, got.z * 100 / got.x])
		assert_gt(got.x, 150)
		assert_gt(got.y, got.z * 3 / 2, "after %d fights" % after)


## The fight must not feel him: the time is printed, and only far too much of it is red.
func test_what_it_costs() -> void:
	var q: Squire = Squire.from_data(_learned().to_data())
	var sim := Gate.fight("knight", 4)
	var spent := 0
	var ticks := 0
	for n in 2000:
		if sim.winner() != -1:
			break
		var from: int = Time.get_ticks_usec()
		q.learn(sim, 0)
		spent += Time.get_ticks_usec() - from
		ticks += 1
		sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT), Bot.think(sim, 1, Bot.Mode.FIGHT)]))
	for i in range(0, q._style.size(), 20):  # a full head
		q._style[i] = 1 + i % 9
	var at: int = Time.get_ticks_usec()
	q.to_data()
	print("COST learn %d us a tick, a full table to its file %d ms" % [spent / ticks, (Time.get_ticks_usec() - at) / 1000])
	assert_lt(spent / ticks, 1000)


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
					var his: int = q.choose(s.from, Squire.IN_AIR if air else Squire.ON_FLOOR, (sim.frame * 7919 + seed_value * 31) % 10000, s.before)
					out += Vector3i(1, int((his if his >= 0 else cpu) == s.began), int(cpu == s.began))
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
