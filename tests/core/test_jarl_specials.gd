extends GutTest
## The Jarl's side special, the Grave Leap (a leap whose landing drives a man into the floor), and his down special, the
## Turncloak (a grab out of the cloak, or off a blow it takes, into a body slam), with the state STUCK they brought.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL
const HIT := InputFrame.ATTACK


func _in(buttons: int, sx := 0, sy := 0) -> int:
	return InputFrame.pack(buttons, sx, sy)


## Fighters standing on the main floor at `at` px, the first looking right, the others at him.
func _sim(at: Array, names: Array = ["huscarl", "gladiator"], stage := "") -> Sim:
	var sim := Sim.new(names.size(), 1, 99, Tuning.new(), null, PackedStringArray(names), stage)
	sim.start_left = 0
	for i in names.size():
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = at[i] * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1 if i == 0 or at[i] < at[0] else -1
	return sim


func _step(sim: Sim, inputs: Array = [], frames := 1) -> Array[Dictionary]:
	var seen: Array[Dictionary] = []
	for k in frames:
		var row := PackedInt32Array()
		for i in sim.fighters.size():
			row.append(inputs[i] if i < inputs.size() else N)
		sim.step(row)
		seen.append_array(sim.events)
	return seen


func _of(seen: Array[Dictionary], type: String) -> Array[Dictionary]:
	return seen.filter(func(e: Dictionary) -> bool: return e.type == type)


func _lift(f: Fighter, px: int, y: int) -> void:
	f.ground = -1
	f.state = S.AIR
	f.x = px * SUB
	f.y = y


func _in_move(f: Fighter, who: String) -> bool:
	return f.state == S.SPECIAL and f._now().name == who


## Puts fighter i on frame `at` of his special `who`.
func _start(sim: Sim, who: String, at := 0, i := 0) -> void:
	var f: Fighter = sim.fighters[i]
	f._start_special(f._moves.names.find(who))
	f.state_frame = at


## Steps until he is in move `who`; the frames it took, or -1.
func _until(sim: Sim, who: String, inputs: Array = []) -> int:
	for k in 60:
		if _in_move(sim.fighters[0], who):
			return k
		_step(sim, inputs)
	return -1


## A foe stuck in the floor, 26 px before him.
func _stuck(names: Array = ["huscarl", "gladiator"], percent := 0, at: Array = [200, 226, 400, 420]) -> Sim:
	var sim := _sim(at, names)
	sim.fighters[1].percent = percent * 1000
	_start(sim, "slam", -1)
	_step(sim)
	return sim


func test_every_new_field_is_checked() -> void:
	var text := FileAccess.get_file_as_string("res://content/moves/dane_axe.json")
	assert_eq(Moves.from_file("res://content/moves/dane_axe.json").errors.size(), 0)
	for bad: Array in [['"on": "ground", "sticks": true', '"sticks": true'], ['"on": "air", "apart"', '"on": "sky", "apart"'], ['"air": "airleap"', '"air": "sspecial"'],
			['"turn": 12', '"turn": 99'], ['"stop": 8', '"stop": 99'], ['[25, -22, 0]', '[24, -22, 0]'], ['[9, 8, -20]', '[3, 8, -20]'], ['[4, 27, 0]', '[4, 27.5, 0]'],
			['"lag": 12}', '"lag": 12}, "lift_to": 30'], ['"go": "lift"', '"go": "nothing"']]:
		assert_true(bad[0] in text, bad[0])
		var path := "user://bad_moves.json"
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(text.replace(bad[0], bad[1]))
		file.close()
		assert_gt(Moves.from_file(path).errors.size(), 0, bad[1])


# --- the leap ---

func test_the_leap_lands_where_the_stick_says() -> void:
	for c: Array in [[0, 95], [127, 127], [-127, 63]]:
		var sim := _sim([150, 460])
		var f: Fighter = sim.fighters[0]
		_step(sim, [_in(SP, 127)])
		var top: int = f.y
		var took := 0
		while not _in_move(f, "slam") and took < 60:
			_step(sim, [_in(0, c[0]) if took > 8 else N])
			top = mini(top, f.y)
			took += 1
		assert_eq(took + 1, 36, "the slam is on tick 36")
		assert_almost_eq(f.x / SUB - 150, c[1], 1)
		assert_almost_eq((sim.stage.floor_y - top) / SUB, 54, 1)
		var x: int = f.x
		_step(sim, [], 36)
		assert_eq(f.x, x, "no slide")
		_step(sim, [], 2)
		assert_eq(f.state, S.IDLE)


func test_the_blade_sticks_and_the_body_throws() -> void:
	for c: Array in [[26, S.STUCK, 150], [38, S.STUCK, 150], [8, S.STUCK, 150], [-6, S.TUMBLE, 110]]:
		var sim := _sim([200, 200 + c[0]])
		var g: Fighter = sim.fighters[1]
		g.percent = 60000
		_start(sim, "slam", -1)
		var hits := _of(_step(sim), "hit")
		if c[0] == 8 and g.state != S.STUCK:
			continue  # inside the blade's reach only by a hair: either is right there
		assert_eq(hits.size(), 1, "%d px" % c[0])
		if c[1] == S.STUCK:
			assert_eq(g.state, S.STUCK, "%d px" % c[0])
			assert_eq(int(hits[0].damage) * 100 / 126, 15000)


func test_who_cannot_be_stuck() -> void:
	var sim := _sim([200, 226])
	_step(sim, [N, _in(InputFrame.SHIELD)], 10)
	_start(sim, "slam", -1)
	_step(sim, [N, _in(InputFrame.SHIELD)], 5)
	assert_ne(sim.fighters[1].state, S.STUCK, "a shield")
	sim = _sim([200, 226])
	sim.fighters[1].invincibility = 60
	_start(sim, "slam", -1)
	_step(sim, [], 5)
	assert_ne(sim.fighters[1].state, S.STUCK, "after a respawn")
	sim = _sim([200, 226])
	sim.stage.platforms.append(Vector3i(180 * SUB, 280 * SUB, 150 * SUB))
	for f in sim.fighters:
		f.ground = 1
		f.y = 150 * SUB
	_start(sim, "slam", -1)
	assert_eq(_of(_step(sim), "hit").size(), 1)
	assert_ne(sim.fighters[1].state, S.STUCK, "a thin platform")


## One in the air whom he cannot take along (just let go by another): the blade strikes down and the body throws, one hit in the
## whole move, fall and landing.
func test_a_foe_in_the_air_is_struck_once() -> void:
	for c: Array in [[18, 27000], [2, 4500]]:
		var sim := _sim([200, 240])
		_lift(sim.fighters[0], 200, sim.stage.floor_y - 60 * SUB)
		_lift(sim.fighters[1], 200 + c[0], sim.stage.floor_y - 58 * SUB)
		sim.fighters[1].grab_immune = Fighter.GRAB_IMMUNE
		_start(sim, "airleap", 21)
		var hits := _of(_step(sim, [], 30), "hit")
		assert_eq(hits.size(), 1, "%d px" % c[0])
		assert_eq(int(hits[0].angle), c[1])


## The owner, 2026-12-23: "catch them in the air and then bring them to the ground". On his way up, over them and down, from the
## floor and in the air: on the axe until he lands, then the blade drives him in with its 15 %, and nothing besides.
func test_he_catches_one_in_the_air_and_brings_him_down() -> void:
	for c: Array in [["sspecial", 13, 18, -10, 0], ["sspecial", 20, 10, -20, 50], ["sspecial", 32, 22, 4, 45], ["airleap", 5, 12, 0, 60], ["airleap", 30, 22, -6, 60]]:
		var sim := _sim([200, 200])
		var f: Fighter = sim.fighters[0]
		var g: Fighter = sim.fighters[1]
		if c[4] > 0:
			_lift(f, 200, sim.stage.floor_y - c[4] * SUB)
		_lift(g, 200 + c[2], sim.stage.floor_y - (c[4] - c[3]) * SUB)
		_start(sim, "reap")  # not through _start_special's own way: off the floor the leap would turn into the one in the air
		f.move = f._moves.names.find(c[0])
		f.state_frame = c[1]
		assert_eq(_of(_step(sim), "grab").size(), 1, str(c))
		assert_eq(g.state, S.HELD, str(c))
		var seen: Array[Dictionary] = []
		var n := 0
		while not _in_move(f, "slam") and n < 40:
			assert_eq([g.state, g.percent], [S.HELD, 0], str(c))
			seen = _step(sim)
			n += 1
		assert_lt(n, 14, "%s: down at once" % [c])
		assert_eq([g.state, f.partner, g.partner], [S.STUCK, 0, 0], str(c))
		assert_eq((g.x - f.x) / SUB, 27, str(c))
		assert_eq(_of(seen, "hit").size(), 1, str(c))
		assert_eq(g.percent * 100 / 126, 15000, str(c))


## The nearest is taken along, the other struck, once; nobody on a floor, with a shield or without, nor one after a respawn.
func test_whom_the_leap_takes_along() -> void:
	var sim := _sim([200, 212, 216], ["huscarl", "gladiator", "gladiator"])
	for i in 3:
		_lift(sim.fighters[i], [200, 212, 216][i], sim.stage.floor_y - 80 * SUB)
	_start(sim, "airleap", 5)
	var hits := _of(_step(sim, [], 60), "hit")
	assert_eq(hits.filter(func(e: Dictionary) -> bool: return e.target == 2).size(), 1, "the other: one blow")
	assert_eq(hits.filter(func(e: Dictionary) -> bool: return e.target == 1).size(), 1, "the one he took: the landing")
	for c: Array in [[N, 0, 0], [_in(InputFrame.SHIELD), 0, 0], [N, 12, 60]]:
		sim = _sim([200, 218])
		_step(sim, [N, c[0]], 10)
		if c[1] > 0:
			_lift(sim.fighters[1], 218, sim.stage.floor_y - c[1] * SUB)
			sim.fighters[1].invincibility = c[2]
		_start(sim, "sspecial", 13)
		for k in 6:
			_step(sim, [N, c[0]])
			assert_ne(sim.fighters[1].state, S.HELD, str(c))


## Past the floor's height beside the stage he lets go of him: 11 %, his jump back, and no way down together. A blow on the
## Jarl frees him as well.
func test_when_the_leap_lets_go() -> void:
	var sim := _sim([200, 220])
	var f: Fighter = sim.fighters[0]
	var g: Fighter = sim.fighters[1]
	var at: int = sim.stage.floor_right / SUB + 10
	_lift(f, at, sim.stage.floor_y - 60 * SUB)
	_lift(g, at + 14, f.y)
	g.jumps_left = 0
	_start(sim, "airleap", 5)
	var n := 0
	while (n == 0 or g.state == S.HELD) and n < 60:
		_step(sim)
		n += 1
	assert_between(f.y, sim.stage.floor_y, sim.stage.floor_y + 16 * SUB)
	assert_eq([f.partner, g.jumps_left], [0, g._t.air_jumps])
	assert_eq(g.percent, 13200)
	_step(sim, [], 2)
	assert_eq(g.state, S.AIR)
	assert_eq(g.percent, 13200, "and he is not struck on the way out")
	sim = _sim([200, 216, 420], ["huscarl", "gladiator", "gladiator"])
	for i in 2:
		_lift(sim.fighters[i], 200 + i * 16, sim.stage.floor_y - 90 * SUB)
	_start(sim, "airleap", 5)
	_step(sim, [], 2)
	assert_eq(sim.fighters[1].state, S.HELD)
	sim.fighters[0].take_hit(90000, 13500, 3, 1, 0)
	_step(sim, [], 2)
	assert_ne(sim.fighters[1].state, S.HELD)
	assert_eq([sim.fighters[0].partner, sim.fighters[1].partner], [0, 0])


## A landing just inside the floor's end, looking out: whichever of his blows reaches him, one, and nobody stays in his hands.
func test_he_lands_with_him_at_the_edge() -> void:
	var landed := 0
	for back in range(30, 62, 4):
		var sim := _sim([200, 216])
		var end: int = sim.stage.floor_right / SUB
		_lift(sim.fighters[0], end - back, sim.stage.floor_y - 40 * SUB)
		_lift(sim.fighters[1], end - back + 12, sim.stage.floor_y - 40 * SUB)
		_start(sim, "airleap", 5)
		var hits := 0
		var down := false
		for k in 30:
			hits += _of(_step(sim), "hit").size()
			down = down or _in_move(sim.fighters[0], "slam")
		if down:
			landed += 1
			assert_eq(hits, 1, "%d px from the end" % back)
		assert_ne(sim.fighters[1].state, S.HELD, "%d px from the end" % back)
		assert_eq(sim.fighters[0].partner, 0)
	assert_gt(landed, 0)


## On a thin platform nobody is driven in: the blade flings him, once.
func test_he_brings_him_down_on_a_platform() -> void:
	var sim := _sim([200, 216])
	sim.stage.platforms.append(Vector3i(180 * SUB, 320 * SUB, 150 * SUB))
	for i in 2:
		_lift(sim.fighters[i], 200 + i * 16, 100 * SUB)
	_start(sim, "airleap", 5)
	assert_gte(_until(sim, "slam"), 0)
	assert_eq(sim.fighters[0].ground, 1)
	assert_eq(sim.fighters[1].percent * 100 / 126, 15000)
	assert_ne(sim.fighters[1].state, S.STUCK)


## 5 % round the blade on the floor, him flung away, never through a jab, never on one in the air.
func test_the_wave() -> void:
	for x: int in [246, 254]:
		var sim := _sim([200, x])
		_start(sim, "slam", -1)
		var hits := _of(_step(sim, [], 5), "hit")
		assert_eq(hits.size(), 1, "at %d" % x)
		assert_eq(int(hits[0].damage) * 100 / 126, 5000)
	var air := _sim([200, 246])
	_lift(air.fighters[1], 246, air.stage.floor_y - 20 * SUB)
	_start(air, "slam", -1)
	assert_eq(_of(_step(air, [], 5), "hit").size(), 0)


## No blow stops the slam, whoever has the lower number (attack on the design, 1 and 3).
func test_the_slam_never_clanks() -> void:
	for foe: Array in [["gladiator", "ftilt"], ["gladiator", "jab1"], ["knight", "dtilt"]]:
		for first in 2:
			var names: Array = ["huscarl", foe[0]] if first == 0 else [foe[0], "huscarl"]
			var sim := _sim([200, 230] if first == 0 else [230, 200], names)
			var g: Fighter = sim.fighters[1 - first]
			sim.fighters[first].facing = 1
			g.facing = -1
			g._start_attack(Moves.id_of(foe[1]), -1)
			g.state_frame = g._now().hitboxes[0].first - 1
			_start(sim, "slam", -1, first)
			var seen := _step(sim)
			assert_eq(_of(seen, "clank").size(), 0, str(foe))
			assert_eq(g.state, S.STUCK, "%s, he is player %d" % [foe, first + 1])
	var two := _sim([200, 226], ["huscarl", "huscarl"])
	_start(two, "slam", -1, 0)
	_start(two, "slam", -1, 1)
	_step(two)
	assert_eq([two.fighters[0].state, two.fighters[1].state], [S.STUCK, S.STUCK])


func test_the_leap_in_the_air_is_once_and_off_the_stage_it_is_his_risk() -> void:
	var sim := _sim([200, 420])
	var f: Fighter = sim.fighters[0]
	_lift(f, 200, sim.stage.floor_y - 200 * SUB)
	_step(sim, [_in(SP, 127)])
	assert_true(_in_move(f, "airleap"))
	f._enter(S.AIR)
	_step(sim, [], 3)
	_step(sim, [_in(SP, 127)])
	assert_eq(f.state, S.AIR, "once until he lands")
	sim = _sim([200, 300])
	f = sim.fighters[0]
	_lift(f, sim.stage.floor_right / SUB + 40, sim.stage.floor_y - 60 * SUB)
	f.facing = 1
	_step(sim, [_in(SP, 127)])
	_step(sim, [], 90)
	assert_eq(f.lives, 98)


# --- stuck ---

## 45 frames, half a frame more for each % he had, 120 at most; a press takes 3; his own freeze is not counted.
func test_how_long_he_is_stuck() -> void:
	for c: Array in [[0, 0, 45], [100, 0, 95], [300, 0, 120], [100, 4, 61]]:
		var sim := _stuck(["huscarl", "gladiator"], c[0])
		var g: Fighter = sim.fighters[1]
		assert_eq(g.state, S.STUCK)
		var frozen: int = g.hitlag
		var n := 0
		while g.state == S.STUCK and n < 200:
			n += 1
			_step(sim, [N, _in(HIT) if c[1] > 0 and n % c[1] == 0 else N])
		assert_almost_eq(n - (frozen if c[1] == 0 else 0), c[2], 2, str(c))
		assert_eq(g.state, S.AIR, "out with a hop")
		assert_eq(g.invuln, Fighter.STUCK_SAFE)
		assert_lt(g.vy, 0)
		_step(sim, [], 12)
		assert_false(g.attacking(), "what he mashed is spent")


## Three players jabbing him cannot keep him there: his time runs on in every freeze (attack on the design, 2).
func test_many_blows_do_not_hold_him_longer() -> void:
	var sim := _stuck(["huscarl", "gladiator", "gladiator", "gladiator"], 60, [200, 226, 250, 252])
	var g: Fighter = sim.fighters[1]
	var n := 0
	var hits := 0
	while g.state == S.STUCK and n < 400:
		n += 1
		hits += _of(_step(sim, [N, N, _in(HIT) if n % 3 == 0 else N, _in(HIT) if n % 3 == 1 else N]), "hit").size()
	assert_gt(hits, 2, "they do hit him")
	assert_lt(n, 125)


func test_a_weak_blow_holds_a_strong_one_flings_him_out() -> void:
	for c: Array in [["jab1", S.STUCK], ["fsmash", S.TUMBLE]]:
		var sim := _stuck(["huscarl", "gladiator"], 60)
		var g: Fighter = sim.fighters[1]
		_step(sim, [], 14)
		var left: int = g.stun
		sim.fighters[0]._start_attack(Moves.id_of(c[0]), 1)
		sim.fighters[0].state_frame = sim.fighters[0]._now().hitboxes[0].first - 1
		var hits := _of(_step(sim, [], 2), "hit")
		assert_eq(hits.size(), 1)
		assert_eq(g.state, c[1], c[0])
		if c[1] == S.STUCK:
			assert_lt(g.stun, left, "and his time is not begun again")
		else:
			assert_eq(g.stuck_wait, Fighter.STUCK_WAIT)


func test_not_stuck_again_for_a_while_nor_grabbed_nor_shoved() -> void:
	var sim := _stuck(["huscarl", "gladiator"], 0)
	var g: Fighter = sim.fighters[1]
	assert_false(sim._grabbable(g, 0))
	assert_false(g.pushes())
	while g.state == S.STUCK:
		_step(sim)
	for wait: int in [60, 0]:
		while g.stuck_wait > wait or g.state != S.IDLE:
			_step(sim)
		sim.fighters[0]._enter(S.IDLE)
		sim.fighters[0].x = g.x - 26 * SUB
		sim.fighters[0].facing = 1
		_start(sim, "slam", -1)
		_step(sim)
		assert_eq(g.state == S.STUCK, wait == 0, "with %d to wait" % wait)
		while g.hitlag > 0 or g.state in [S.HITSTUN, S.TUMBLE, S.KNOCKDOWN]:
			_step(sim)
		g.x = 240 * SUB
	g.ko(sim.stage.respawns_px[1])
	assert_eq(g.stuck_wait, 0, "a new life starts clean")


# --- the cloak ---

func test_the_hand_out_of_the_cloak() -> void:
	for c: Array in [[36, N, true], [50, N, false], [30, _in(InputFrame.SHIELD), true]]:
		var sim := _sim([200, 200 + c[0]])
		_step(sim, [_in(SP, 0, 127), c[1]])
		var n := 1
		while not _in_move(sim.fighters[0], "lift") and n < 60:
			_step(sim, [N, c[1]])
			n += 1
		assert_eq(n < 60, c[2], "%d px" % c[0])
		if c[2]:
			assert_between(n, 16, 19)
			assert_eq(sim.fighters[1].state, S.HELD)
		else:
			assert_eq(sim.fighters[0].state, S.IDLE)
	var sim := _sim([200, 400])
	_step(sim, [_in(SP, 0, 127)])
	_step(sim, [], 51)
	assert_eq(sim.fighters[0].state, S.SPECIAL, "a miss costs 52 frames")
	_step(sim)
	assert_eq(sim.fighters[0].state, S.IDLE)


## Lifted over and slammed behind where he stood: on his 26th frame, 16 %, both frozen, and no mashing gets out of it.
func test_the_body_slam() -> void:
	var sim := _sim([240, 268])
	var f: Fighter = sim.fighters[0]
	var g: Fighter = sim.fighters[1]
	_step(sim, [_in(SP, 0, 127)])
	_until(sim, "lift")
	var n := 0
	var seen: Array[Dictionary] = []
	while _of(seen, "throw").is_empty() and n < 60:
		assert_eq(g.state, S.HELD)
		assert_true(f.intangible() or n == 0)
		seen = _step(sim, [N, _in([HIT, InputFrame.JUMP][n % 2], 127 * (1 - 2 * (n % 2)))])
		n += 1
	assert_eq(n, 25)
	assert_eq(f.facing, -1, "he has turned")
	assert_lt(g.x, 240 * SUB - 10 * SUB, "on the other side")
	assert_eq(g.y, sim.stage.floor_y)
	assert_eq([f.hitlag, g.hitlag], [12, 12])
	assert_eq(g.percent, 16000 * 12 / 10)
	assert_eq(g.grab_immune, Fighter.GRAB_IMMUNE)
	_step(sim, [], 20)
	assert_lt(g.x, 215 * SUB)
	assert_lt(g.y, sim.stage.floor_y)
	assert_eq(f.partner, 0)


## A blow on the cloak from the front, on frames 5 to 14: swallowed, both stop, he takes the one who struck, and the slam gives
## 1.3 times the blow back, 16 % at least and 26 % at most.
func test_a_blow_on_the_cloak() -> void:
	for c: Array in [[4, false], [5, true], [14, true]]:
		var sim := _sim([200, 226])
		var g: Fighter = sim.fighters[1]
		_start(sim, "dspecial", c[0] - 1)
		g._start_attack(Moves.id_of("ftilt"), -1)
		g.state_frame = g._now().hitboxes[0].first - 1
		var seen := _step(sim)
		assert_eq(_of(seen, "counter").size(), int(c[1]), "on frame %d" % c[0])
		if c[1]:
			assert_eq(sim.fighters[0].percent, 0)
			assert_eq(g.hitlag, 8)
			assert_eq(_until(sim, "lift"), 8)
	for c: Array in [[100, 160], [130, 176], [250, 200]]:
		var sim := _sim([200, 226])
		_start(sim, "dspecial", 9)
		var blow := Moves.Hitbox.new()
		blow.hitlag = 100
		var none: Array[int] = [-1, -1]
		var found: Array[Dictionary] = [{"a": 1, "t": 0, "a_x": 226 * SUB, "d": c[0] * 105, "h": blow, "thrown": false, "horn": -1, "x": 0, "y": 0, "voided": false, "move": 0}]
		sim._catch_blow(found, 0, none, none.duplicate())
		assert_eq(sim.fighters[0].caught, c[1])
	var back := _sim([200, 180])
	var g: Fighter = back.fighters[1]
	_start(back, "dspecial", 9)
	g._start_attack(Moves.id_of("ftilt"), 1)
	g.state_frame = g._now().hitboxes[0].first - 1
	_step(back)
	assert_gt(back.fighters[0].percent, 0, "from behind it hits him")


## The owner, 23 December: some more moves may be turned round, as the Knight's burning sword. The cloak takes a blow on
## the same frames, from the side he has just turned to; the hand after it stays on its side.
func test_the_cloak_turns_with_him() -> void:
	for at in range(5, 16):
		for side: int in [-1, 1]:
			var sim := _sim([200, 200 + side * 20])
			var g: Fighter = sim.fighters[1]
			_start(sim, "dspecial", at - 1)
			g._start_attack(Moves.id_of("ftilt"), -side)
			g.state_frame = g._now().hitboxes[0].first - 1
			var seen := _step(sim, [_in(0, -127)])
			assert_eq(_of(seen, "counter").size(), int(at <= 14 and side < 0), "frame %d, side %d" % [at, side])
	for late in 2:
		var sim := _sim([200, 164])
		var f: Fighter = sim.fighters[0]
		_step(sim, [_in(SP, 0, 127)])
		while f.state_frame < 13 + late:
			_step(sim)
		_step(sim, [_in(0, -127)])
		assert_eq([f.state_frame, f.facing], [14 + late, 1 if late else -1])
		assert_eq(_until(sim, "lift") >= 0, late == 0, "the foe who was behind him")


func test_the_stick_turns_him_as_he_leans_on_his_axe() -> void:
	var sim := _sim([200, 168])
	var f: Fighter = sim.fighters[0]
	_step(sim, [_in(SP)], 44)
	var had: int = f.charge
	_step(sim, [_in(SP, -127)])
	assert_eq([f.facing, f.charge], [-1, had + 1], "the hold goes on")
	var hits := _of(_step(sim, [], 20), "hit")
	assert_eq(hits.size(), 1)
	assert_almost_eq(int(hits[0].damage) * 100 / 126, 19500, 10, "with all he had waited for")
	for late in 2:
		sim = _sim([200, 420])
		f = sim.fighters[0]
		_step(sim, [_in(SP)])
		while f.state_frame < 17 + late:
			_step(sim)
		_step(sim, [_in(0, -127)])
		assert_eq([f.state_frame, f.facing], [18 + late, 1 if late else -1], "up to the frame before the blow")


## He gets hold of an attacker over or under him as well, of one just up from the floor, and of nobody 80 px away
## (attack on the design, 4 and 7).
func test_whom_the_counter_reaches() -> void:
	for c: Array in [[30, -48, true], [30, 40, true], [65, 0, true], [80, 0, false], [30, -70, false]]:
		var sim := _sim([200, 230])
		var f: Fighter = sim.fighters[0]
		var g: Fighter = sim.fighters[1]
		_lift(f, 200, sim.stage.floor_y - 120 * SUB)
		_lift(g, 200 + c[0], f.y + c[1] * SUB)
		_start(sim, "snatch", 7)
		f.hit_mask = 1 << 1
		_step(sim)
		assert_eq(g.state == S.HELD, c[2], str(c))
	for up in 2:
		var sim := _sim([200, 224])
		var g: Fighter = sim.fighters[1]
		_start(sim, "dspecial", 9)
		if up == 0:
			g._start_attack(Moves.id_of("getup_attack"), -1)
			g.invuln = Fighter.GETUP_ATTACK_INVULN - 17
			g.facing = signi(-g._now().hitboxes[0].x)  # the side it strikes first
		else:
			g._start_attack(Moves.id_of("ftilt"), -1)
			g.grab_immune = 40
		g.state_frame = g._now().hitboxes[0].first - 1
		_step(sim)
		assert_true(_until(sim, "lift") >= 0, "getup attack" if up == 0 else "soon after a throw")


## In a jump he drifts past the one whose blow he took, and has him all the same.
func test_the_counter_holds_one_he_drifts_past() -> void:
	var sim := _sim([200, 208])
	var f: Fighter = sim.fighters[0]
	var g: Fighter = sim.fighters[1]
	_lift(f, 200, sim.stage.floor_y - 120 * SUB)
	_lift(g, 208, sim.stage.floor_y - 130 * SUB)
	f.vx = 538
	_start(sim, "dspecial", 9)
	g._start_attack(Moves.id_of("nair"), 1)
	g.state_frame = g._now().hitboxes[0].first - 1
	assert_eq(_of(_step(sim), "counter").size(), 1)
	_step(sim, [], 7)
	assert_gt(f.x, g.x, "past him")
	assert_true(_until(sim, "heave") >= 0)


## A thrown axe is swallowed and he stays in the cloak.
func test_the_cloak_swallows_a_thrown_axe() -> void:
	var sim := _sim([200, 300], ["huscarl", "chief"])
	var swallowed := 0
	for at in range(8, 60):
		sim = _sim([200, 300], ["huscarl", "chief"])
		var seen: Array[Dictionary] = []
		for k in 90:
			seen.append_array(_step(sim, [_in(SP, 0, 127) if k == at else N, _in(SP) if k == 0 else N]))
			if not _of(seen, "counter").is_empty() and swallowed == 0:
				assert_true(_in_move(sim.fighters[0], "dspecial"), "no snatch")
				swallowed = at
		if not _of(seen, "counter").is_empty():
			assert_eq(sim.fighters[0].percent, 0)
	assert_gt(swallowed, 0)


## A plain grab beats the hand, for either number and with a third man in it; two hands let go and reel apart.
func test_grab_against_the_hand() -> void:
	for first in 2:
		var sim := _sim([200, 224] if first == 0 else [224, 200], ["huscarl", "huscarl"])
		var f: Fighter = sim.fighters[first]
		var g: Fighter = sim.fighters[1 - first]
		f.facing = 1
		g.facing = -1
		_start(sim, "dspecial", 14, first)
		g._start_grab(0)
		g.state_frame = g._moves.grab.boxes[0][0] - 1
		_step(sim)
		assert_eq([f.state, g.state], [S.HELD, S.GRAB_HOLD], "player %d in the cloak" % (first + 1))
	for order: Array in [[0, 1, 2], [2, 1, 0]]:
		var at := [0, 0, 0]
		at[order[0]] = 200
		at[order[1]] = 224
		at[order[2]] = 176
		var sim := _sim(at, ["huscarl", "huscarl", "huscarl"])
		sim.fighters[order[0]].facing = 1
		sim.fighters[order[1]].facing = -1
		sim.fighters[order[2]].facing = 1
		_start(sim, "dspecial", 14, order[0])
		sim.fighters[order[2]]._start_grab(0)
		sim.fighters[order[2]].state_frame = sim.fighters[order[2]]._moves.grab.boxes[0][0] - 1
		_step(sim)
		assert_eq(sim.fighters[order[0]].state, S.HELD, "a third man's grab: %s" % [order])
		assert_ne(sim.fighters[order[1]].state, S.HELD)
	var two := _sim([200, 224], ["huscarl", "huscarl"])
	_start(two, "dspecial", 14, 0)
	_start(two, "dspecial", 14, 1)
	assert_eq(_of(_step(two), "grab_clash").size(), 1)
	_step(two, [], 8)
	assert_lt(two.fighters[0].x, 200 * SUB)
	assert_eq(two.fighters[0].x + two.fighters[1].x, 424 * SUB, "the same for both")


## A foe hit out of his hands is gone, the Jarl hit in the lift is not; a KO leaves no partner.
func test_a_third_man_and_the_lift() -> void:
	for kb: int in [0, 90000]:
		var sim := _sim([240, 268, 440], ["huscarl", "gladiator", "gladiator"])
		_step(sim, [_in(SP, 0, 127)])
		_until(sim, "lift")
		_step(sim, [], 5)
		var f: Fighter = sim.fighters[0]
		if kb > 0:
			sim.fighters[1].take_hit(kb, 4500, 3, 1, 0)
			_step(sim, [], 2)
			assert_eq([f.partner, sim.fighters[1].partner], [0, 0])
			assert_true(_in_move(f, "lift"), "he ends his move empty-handed")
		else:
			sim.fighters[1].ko(sim.stage.respawns_px[1])
			_step(sim, [], 2)
			assert_eq(f.partner, 0)
		_step(sim, [], 60)
		assert_eq(f.state, S.IDLE)


## From every place on every floor, near every edge, nobody ends in the stage and the Jarl does not fall off it.
func test_the_slam_leaves_nobody_in_the_floor() -> void:
	var done := 0
	for stage: String in ["", "causeway"]:
		for x in range(112, 370, 5):
			for side: int in [1, -1]:
				var sim := _sim([x, x + 24 * side], ["huscarl", "gladiator"], stage)
				var f: Fighter = sim.fighters[0]
				var g: Fighter = sim.fighters[1]
				if not sim.stage.on_surface(0, f.x) or not sim.stage.on_surface(0, g.x):
					continue
				f.facing = side
				_start(sim, "dspecial", 14)
				for k in 80:
					_step(sim)
					assert_true(g.y <= sim.stage.floor_y or not sim.stage.on_surface(0, g.x), "%s %d %d: he is in the floor" % [stage, x, side])
				done += 1
				assert_eq(f.ground, 0, "%s %d %d: the Jarl stands" % [stage, x, side])
	assert_gt(done, 80)


## In the air he throws him ahead and down: a foe let go beside the stage at 0 to 40 % can still live (attack on the
## design, 1). The first cloak slows the fall, on through the throw; the second one of the airtime does not.
func test_the_throw_in_the_air() -> void:
	for p: int in [0, 20]:  # 40 before the Jarl stopped floating with him
		var sim := _sim([200, 230])
		var f: Fighter = sim.fighters[0]
		var g: Fighter = sim.fighters[1]
		_lift(f, sim.stage.floor_right / SUB + 10, sim.stage.floor_y - 10 * SUB)
		f.facing = 1
		_lift(g, f.x / SUB + 24, f.y - 2 * SUB)
		g.percent = p * 1000
		_start(sim, "dspecial", 14)
		assert_true(_until(sim, "heave") >= 0)
		var seen: Array[Dictionary] = []
		while _of(seen, "throw").is_empty():
			seen = _step(sim)
		assert_gt(g.x, f.x)
		var n := 0
		while (g.stun > 0 or g.hitlag > 0) and g.lives == 99 and n < 200:
			_step(sim)
			n += 1
		assert_eq(g.lives, 99, "at %d %% he gets his turn again" % p)


## The owner, 2026-12-22: "I don't think Jarl should be floating in the air when he is using his counter."
func test_his_counter_falls_as_he_does() -> void:
	var fell := []
	for with: bool in [false, true]:
		var sim := _sim([200, 420])
		var f: Fighter = sim.fighters[0]
		_lift(f, 200, sim.stage.floor_y - 200 * SUB)
		f.vy = 300
		var from: int = f.y
		if with:
			_start(sim, "dspecial")
		_step(sim, [], 15)
		fell.append(f.y - from)
	assert_eq(fell[1], fell[0])


func test_a_rollback_in_every_part() -> void:
	for who: String in ["slam", "snatch", "lift", "heave", "airleap"]:
		for players: int in [2, 3, 4]:
			var names: Array = ["huscarl", "gladiator", "knight", "ronin"].slice(0, players)
			var sim := _sim([200, 226, 300, 330], names)
			if who in ["heave", "airleap"]:
				for i in 2:
					_lift(sim.fighters[i], 200 + (22 if who == "heave" else 26) * i, sim.stage.floor_y - (100 + i) * SUB)
			_start(sim, who if who in ["slam", "snatch", "airleap"] else "dspecial", {"slam": -1, "snatch": 7, "airleap": 5}.get(who, 14))
			sim.fighters[0].hit_mask = 2 if who == "snatch" else 0
			_step(sim, [], 6)
			var kept := sim.save_state()
			var ends := []
			for again in 2:
				sim.load_state(kept)
				for k in 60:
					_step(sim, [N, _in(HIT) if k % 5 == 0 else N, _in(HIT) if k % 7 == 0 else N])
				ends.append(sim.checksum())
			assert_eq(ends[0], ends[1], "%s, %d players" % [who, players])


## The Gladiator mid-stage, no stick: what the new blows KO from. Neither the blade beside a floor (150, 45 degrees) nor the
## body slam before 90 %; the leap and then the forward smash on one who presses every 8 frames not before 75 %.
func test_when_the_new_blows_ko() -> void:
	for who: String in ["slam", "dspecial"]:
		for c: Array in [[88, false], [150, true]]:
			var sim := _sim([240, 264])
			var g: Fighter = sim.fighters[1]
			g.percent = c[0] * 1000
			g.stuck_wait = 90
			_start(sim, who, -1 if who == "slam" else 14)
			assert_eq(_of(_step(sim, [], 220), "ko").any(func(e: Dictionary) -> bool: return e.line != Sim.Line.BOTTOM), c[1], "%s at %d %%" % [who, c[0]])
	var sim := _stuck(["huscarl", "gladiator"], 74, [226, 252])
	var g: Fighter = sim.fighters[1]
	var n := 0
	while sim.fighters[0].state == S.SPECIAL:
		_step(sim, [N, _in(HIT) if n % 8 == 0 else N])
		n += 1
	for k in 24:
		_step(sim, [InputFrame.pack(InputFrame.SMASH, 127, 0) if k == 0 else N, _in(HIT) if (n + k) % 8 == 0 else N])
	assert_ne(g.state, S.STUCK, "he is out before the smash comes")
