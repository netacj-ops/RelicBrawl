extends GutTest
## The Warchief's four specials (content/moves/tomahawks.json) and the parts of the sim they brought: the thrown axe,
## the coup and the ancestor's blow, the counter, the vulture. redesigns/plans/chief.md has the design.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL


func _in(buttons: int, sx := 0, sy := 0) -> int:
	return InputFrame.pack(buttons, sx, sy)


func _sim(px := 200, other := 420, stage := "", foe := "gladiator", players := 2) -> Sim:
	var names := PackedStringArray(["chief", foe])
	while names.size() < players:
		names.append("gladiator")
	var sim := Sim.new(players, 1, 99, Tuning.new(), null, names, stage)
	sim.start_left = 0
	for i in players:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = [px, other, 100, 120][i] * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1 if i == 0 else -1
	return sim


func _step(sim: Sim, input := N, frames := 1, other := N) -> Array[Dictionary]:
	var seen: Array[Dictionary] = []
	for k in frames:
		var all := PackedInt32Array([input, other])
		while all.size() < sim.fighters.size():
			all.append(N)
		sim.step(all)
		seen.append_array(sim.events)
	return seen


func _of(seen: Array[Dictionary], type: String) -> Array[Dictionary]:
	return seen.filter(func(e: Dictionary) -> bool: return e.type == type)


func _id(sim: Sim, who: String) -> int:
	return sim.fighters[0]._moves.names.find(who)


func test_his_file_is_good() -> void:
	var m := Moves.from_file("res://content/moves/tomahawks.json")
	assert_eq(m.errors, PackedStringArray())
	assert_eq(m.taunt, 90)


## Edge first after one whole turn and after two: 10 and 12 %; the handle between them: 5 %. Only the flight counts.
func test_the_axe_bites_at_one_turn_and_at_two() -> void:
	var found := {}
	for gap in range(20, 190, 2):
		var sim := _sim(110, 110 + gap)
		var seen := _step(sim, _in(SP), 40)
		seen.append_array(_step(sim, N, 60))
		var hits := _of(seen, "hit")
		assert_lt(hits.size(), 2, "one axe, one hit")
		if not hits.is_empty():
			var d: int = int(hits[0].damage) * 100 / 126  # the 1v1 x1.2 and a fresh move's x1.05
			found[d] = found.get(d, []) + [gap]
	assert_eq(found.keys().size(), 3, str(found))
	assert_true(found.has(5000) and found.has(10000) and found.has(12000), str(found))
	assert_gt(found[12000].min(), found[10000].max(), "the second distance is the farther one")
	gut.p("bites at 10 %%: %s, at 12 %%: %s px" % [found[10000], found[12000]])


func test_a_longer_hold_throws_farther_and_there_is_one_axe() -> void:
	var ends := []
	for hold in [1, 40]:
		var sim := _sim(110, 380)
		sim.fighters[1].y -= 150 * SUB
		sim.fighters[1].ground = -1
		var seen := _step(sim, _in(SP), hold)
		seen.append_array(_step(sim, N, 60 if hold == 1 else 40))
		var over := _of(seen, "shot_end")
		assert_eq(over.size(), 1)
		ends.append(int(over[0].x) / SUB)
	assert_gt(ends[1], ends[0] + 50)
	var one := _sim(110, 380)
	_step(one, _in(SP), 1)
	_step(one, N, 50)
	assert_true(one.fighters[0].shot != 0 and one.fighters[0].state == S.IDLE, "his hand is free, the axe is not back")
	_step(one, _in(SP), 1)
	assert_ne(one.fighters[0].state, S.SPECIAL, "no second axe")
	assert_eq(_of(_step(one, N, 30), "shot_back").size(), 1)
	_step(one, _in(SP), 1)
	assert_eq(one.fighters[0].state, S.SPECIAL)


func test_the_axe_on_a_shield_and_against_a_blow() -> void:
	var sim := _sim(110, 200)
	var seen: Array[Dictionary] = []
	for k in 70:
		seen.append_array(_step(sim, _in(SP) if k == 0 else N, 1, _in(InputFrame.SHIELD)))
	assert_eq(_of(seen, "shield_hit").size(), 1)
	assert_eq(_of(seen, "hit").size(), 0)
	assert_eq(sim.fighters[0].rebound, 0, "the thrower is not pushed")
	var met := 0
	for at in range(14, 34):
		sim = _sim(110, 200)
		seen = []
		for k in 60:
			seen.append_array(_step(sim, _in(SP) if k == 0 else N, 1, _in(InputFrame.ATTACK, -60, 0) if k == at else N))
		met += _of(seen, "shot_clank").size()
	assert_gt(met, 0, "a tilt at the right moment knocks it down")


## Until he can act again after his side special, at most 200 steps: [steps, events].
func _side(sim: Sim, other := N) -> Array:
	var seen := _step(sim, _in(SP, 127), 1, other)
	var n := 1
	while sim.fighters[0].state == S.SPECIAL and n < 200:
		seen.append_array(_step(sim, N, 1, other))
		n += 1
	return [n - 1, seen]


func _in_the_air(sim: Sim, up: int, i := 0) -> void:
	var f: Fighter = sim.fighters[i]
	f.y -= up * SUB
	f.ground = -1
	f.state = S.AIR


## The wind ball on the floor: at most half of a usual floor (300 px), then the whole get-up; it never leaves the floor.
func test_the_roll_goes_its_way_and_he_gets_up() -> void:
	var sim := _sim(100, 420)
	var ran: Array = _side(sim)
	assert_eq(ran[0], 40 + 20, "open until he stands")
	assert_almost_eq((sim.fighters[0].x - 100 * SUB) / float(SUB), 145.0, 1.0, "from the first step to the full stand")
	assert_eq(sim.fighters[0].coup, 0, "nobody met")
	var edge := _sim(360, 100)
	_side(edge)
	assert_eq(edge.fighters[0].ground, 0, "he does not roll off")


func test_a_roll_strikes_once_and_a_shield_throws_him_back() -> void:
	var sim := _sim(120, 200)
	var ran: Array = _side(sim)
	var hits := _of(ran[1], "hit")
	assert_eq(hits.size(), 1)
	assert_eq(int(hits[0].damage) * 100 / 126, 11000)
	assert_eq(_of(ran[1], "coup").size(), 1, "it earns the coup")
	assert_true(ran[0] < 40 + 12, "a hit pays: he is up sooner")
	sim = _sim(120, 200)
	_step(sim, N, 10, _in(InputFrame.SHIELD))
	assert_eq(_of(_step(sim, _in(SP, 127), 1, _in(InputFrame.SHIELD)), "hit").size(), 0)
	assert_true(_met(sim, "recoil"))
	var at: int = sim.fighters[0].x
	var open := 0
	while sim.fighters[0].state == S.SPECIAL and open < 90:
		_step(sim, N, 1, _in(InputFrame.SHIELD))
		open += 1
	assert_lt(sim.fighters[0].x, at, "back from the shield")
	assert_eq(sim.fighters[0].coup, 0, "not off a shield")
	assert_gt(open, 30, "and open long enough to be punished")


## Until he is in move `who` with the other one's shield up.
func _met(sim: Sim, who: String) -> bool:
	for k in 90:
		if sim.fighters[0].move == _id(sim, who):
			return true
		_step(sim, N, 1, _in(InputFrame.SHIELD))
	return false


## From the air he stays the ball until he lands, bounces once, high and ahead, and at the top he is free: but not for another ball.
func test_from_the_air_the_ball_bounces_once() -> void:
	for up: int in [30, 60, 92, 130]:
		var sim := _sim(110, 420)
		_in_the_air(sim, up)
		_step(sim, _in(SP, 127), 1)
		var parts := []
		var free := false
		for k in 220:
			var f: Fighter = sim.fighters[0]
			if not free and f.state == S.AIR:
				free = true
				assert_gt(sim.stage.floor_y - f.y, 45 * SUB, "%d px up: high over the floor" % up)
				assert_lt(absi(f.vy), 200, "at the top")
				assert_eq(f.jumps_left, 1)
				_step(sim, _in(SP, 127), 1)
				assert_eq(f.state, S.AIR, "no second ball before he lands")
			var who: String = sim.fighters[0]._moves.names[sim.fighters[0].move] if sim.fighters[0].state == S.SPECIAL else ""
			if parts.is_empty() or parts[-1] != who:
				parts.append(who)
			_step(sim, N)
		assert_eq(parts, ["sspecial", "bounce", ""], "%d px up" % up)
		assert_eq(sim.fighters[0].ground, 0)


## A shield stops the ball from the air too: thrown back, down, and the slow get-up.
func test_a_shield_throws_the_ball_from_the_air_back() -> void:
	for gap: int in [50, 70, 90]:
		var sim := _sim(110, 110 + gap)
		_step(sim, N, 10, _in(InputFrame.SHIELD))
		_in_the_air(sim, 70)
		_step(sim, _in(SP, 127), 1, _in(InputFrame.SHIELD))
		assert_true(_met(sim, "recoil"), "%d px" % gap)
		assert_true(_met(sim, "rise_block"), "%d px" % gap)


## Whatever he meets and wherever: the roll or the bounce, never both, and the bounce is the harder one.
func test_nobody_takes_the_roll_and_the_bounce() -> void:
	var found := {}
	for up: int in [40, 70, 92, 120]:
		for foe_up: int in [0, 30, 60]:
			for gap in range(20, 170, 6):
				var sim := _sim(110, 110 + gap)
				_in_the_air(sim, up)
				if foe_up > 0:
					_in_the_air(sim, foe_up, 1)
				var hits := _of(_side(sim)[1], "hit")
				assert_lt(hits.size(), 2, "%d up, the foe %d up and %d px off" % [up, foe_up, gap])
				if not hits.is_empty():
					var d: int = int(hits[0].damage) * 100 / 126
					found[d] = found.get(d, 0) + 1
	assert_eq(found.keys().size(), 2, str(found))
	assert_true(found.has(11000) and found.has(16000), str(found))


## Past the end of the floor the ball opens in its own time; then only his up special is his, once.
func test_with_no_floor_under_him_he_opens_and_still_has_the_vulture() -> void:
	var sim := _sim(395, 100)
	var f: Fighter = sim.fighters[0]
	_in_the_air(sim, 60)
	_step(sim, _in(SP, 127), 1)
	_step(sim, N, 40)
	assert_eq(f.move, _id(sim, "sspecial"))
	assert_eq(f.state_frame, 39, "open, falling")
	_step(sim, _in(InputFrame.ATTACK), 1)
	_step(sim, _in(InputFrame.JUMP), 1)
	assert_eq(f.move, _id(sim, "sspecial"), "nothing else")
	_step(sim, N)
	_step(sim, _in(SP, 0, -127), 1)
	assert_eq(f.move, _id(sim, "uspecial"))


## With a coup a smash's last blow does 4 % more and holds both 8 frames longer; the coup is spent, hit or miss.
func test_the_ancestor_repeats_the_smash() -> void:
	for smash: Array in [[InputFrame.C_NONE, 22, "fsmash"], [InputFrame.C_UP, 14, "usmash"]]:
		var got := []
		for coup in [0, 200]:
			var sim := _sim(200, 200 + smash[1])
			sim.fighters[0].coup = coup
			var seen := _step(sim, InputFrame.pack(InputFrame.SMASH, 0, 0, smash[0]), 1)
			seen.append_array(_step(sim, N, 60))
			var hits := _of(seen, "hit")
			assert_eq(int(hits[0].move), _id(sim, smash[2]))
			assert_eq(hits.size(), 2, "%s: %s" % [smash[2], hits])
			got.append(hits.back())
			assert_eq(sim.fighters[0].coup, 0)
		assert_eq(int(got[1].damage) - int(got[0].damage), 5040, "4 %, fresh, 1v1")
		assert_between(int(got[1].hitlag) - int(got[0].hitlag), 8, 11)
	var late := _sim(200, 420)
	late.fighters[0].coup = 100
	_step(late, _in(InputFrame.SMASH), 1)
	while late.fighters[0].state_frame < 28:
		_step(late)
	late.fighters[1].x = late.fighters[0].x + 24 * SUB
	assert_eq(_of(_step(late, N, 6), "hit").size(), 1, "after a miss the spot stays dangerous")


func test_a_knockdown_loses_the_coup() -> void:
	var sim := _sim()
	sim.fighters[0].coup = 300
	sim.fighters[0].take_hit(120000, 4500, 2, 1, 5)
	assert_eq(sim.fighters[0].state, S.TUMBLE)
	assert_eq(sim.fighters[0].coup, 0)


func test_the_forward_smash_can_hold_its_second_blow_back() -> void:
	var at := []
	for hold in [1, 90]:
		var sim := _sim(200, 420)
		sim.fighters[0].facing = 1
		_step(sim, _in(InputFrame.SMASH), 1)
		var k := 1
		while sim.fighters[0].state_frame < 10:  # past the charge
			_step(sim)
			k += 1
		while sim.fighters[0].state_frame < 22:
			_step(sim, _in(InputFrame.SMASH) if hold > 1 else N)
			k += 1
		at.append(k)
	assert_eq(at[1] - at[0], 14)


## A blow from the front is caught and given back x1.2, from 8 to 28 %; from behind it goes through, and so does a grab.
func test_the_counter() -> void:
	var sim := _sim(200, 226)
	var seen: Array[Dictionary] = []
	for k in 90:
		seen.append_array(_step(sim, _in(SP, 0, 127) if k == 0 else N, 1, _in(InputFrame.SMASH) if k == 1 else N))
	assert_eq(_of(seen, "counter").size(), 1)
	assert_eq(sim.fighters[0].percent, 0)
	var back := _of(seen, "hit").filter(func(e: Dictionary) -> bool: return e.attacker == 0)
	assert_eq(back.size(), 1)
	assert_almost_eq(int(back[0].damage), 23700, 200, "15 % fresh, back x1.2 and fresh, and the 1v1 x1.2")
	sim = _sim(200, 176)
	sim.fighters[1].facing = 1
	seen = []
	for k in 60:
		seen.append_array(_step(sim, _in(SP, 0, 127) if k == 0 else N, 1, _in(InputFrame.SMASH) if k == 1 else N))
	assert_eq(_of(seen, "counter").size(), 0)
	assert_gt(sim.fighters[0].percent, 0, "from behind")
	sim = _sim(200, 220)
	for k in 14:
		_step(sim, _in(SP, 0, 127) if k == 0 else N, 1, _in(InputFrame.GRAB) if k == 4 else N)
	assert_eq(sim.fighters[0].state, S.HELD, "a grab beats it")


## The owner, 23 December: some more moves may be turned round, as the Knight's burning sword.
func test_the_stick_turns_him_before_the_axe_flies() -> void:
	var ends := []
	for back: int in [0, -127]:
		var sim := _sim(200, 420)
		var f: Fighter = sim.fighters[0]
		sim.fighters[1].y -= 150 * SUB
		sim.fighters[1].ground = -1
		_step(sim, _in(SP), 12)
		var had: int = f.charge
		_step(sim, _in(SP, back))
		assert_eq([f.facing, f.charge], [-1 if back else 1, had + 1], "the hold goes on")
		_step(sim, N, 12)
		ends.append([f.shot_dir * f.facing, (f.shot_x - f.x) * f.facing, f.shot_left])
	assert_gt(ends[0][1], 0)
	assert_eq(ends[1], ends[0], "the same throw to the other side")
	for late in 2:
		var sim := _sim(200, 420)
		var f: Fighter = sim.fighters[0]
		_step(sim, _in(SP))
		while f.state_frame < 14 + late:
			_step(sim)
		_step(sim, _in(0, -127))
		assert_eq([f.state_frame, f.facing], [15 + late, 1 if late else -1], "up to the frame before he lets go")


## Turning neither lengthens the counter nor opens a hole in it: on each of its frames it takes a blow from the side he
## has just turned to, and none from the other.
func test_the_counter_turns_with_him() -> void:
	var sim := _sim(200, 420)
	var f: Fighter = sim.fighters[0]
	_step(sim, _in(SP, 0, 127))
	var on := []
	var turned := 0
	for k in 45:
		var was: int = f.facing
		_step(sim, _in(0, -127 if k / 5 % 2 == 0 else 127))
		turned += int(f.facing != was)
		if f.countering():
			on.append(f.state_frame)
	assert_eq(on, range(6, 25))
	assert_gt(turned, 3)
	for at in range(6, 27):
		for side: int in [-1, 1]:
			sim = _sim(200, 200 + side * 20)
			f = sim.fighters[0]
			f._start_special(_id(sim, "dspecial"))
			f.state_frame = at - 1
			var g: Fighter = sim.fighters[1]
			g.facing = -side
			g._start_attack(Moves.id_of("ftilt"), -side)
			g.state_frame = g._now().hitboxes[0].first - 1
			var seen := _step(sim, _in(0, -127))
			var takes: bool = at <= 24 and side < 0
			assert_eq(_of(seen, "counter").size(), int(takes), "frame %d, side %d" % [at, side])
			assert_eq(f.percent == 0, takes, "frame %d, side %d" % [at, side])


## His larger ancestor reaches 62 px (was 52): whoever hits him from the front with a weapon in the hand is hit back,
## at the tip of the Ronin's sword too and out of the air.
func test_the_answer_reaches_who_struck_him() -> void:
	for foe: String in ["ronin", "knight", "gladiator", "huscarl", "monk"]:
		var caught := 0
		for gap in range(16, 80 if foe == "ronin" else 90, 4):  # his fox bites from farther off than the club reaches, as other animals do
			for up in [0, 30]:
				var sim := _sim(200, 200 + gap, "", foe)
				if up > 0:
					sim.fighters[1].y -= up * SUB
					sim.fighters[1].ground = -1
					sim.fighters[1].state = S.AIR
				var blow: int = _in(InputFrame.ATTACK, -60)
				var seen := _step(sim, _in(SP, 0, 127), 1, blow if up > 0 else N)
				seen.append_array(_step(sim, N, 5))
				seen.append_array(_step(sim, N, 1, N if up > 0 else blow))
				seen.append_array(_step(sim, N, 70))
				if not _of(seen, "counter").is_empty():
					caught += 1
					assert_true(_of(seen, "hit").any(func(e: Dictionary) -> bool: return e.attacker == 0), "%s, %d px, %d up" % [foe, gap, up])
		assert_gt(caught, 3, "%s: some were caught" % foe)

## A foe who strikes from outside the ledge has dropped below the floor when the club comes down: it still finds him.
func test_the_answer_finds_who_drops_past_the_ledge() -> void:
	var sim := _sim(200, 240, "", "knight")
	sim.fighters[0].x = sim.stage.floor_right - 14 * SUB
	var foe: Fighter = sim.fighters[1]
	foe.x = sim.stage.floor_right + 22 * SUB
	foe.y -= 34 * SUB
	foe.ground = -1
	foe.state = S.AIR
	var seen := _step(sim, N, 2)
	seen.append_array(_step(sim, _in(SP, 0, 127), 1, _in(InputFrame.ATTACK, -60)))
	seen.append_array(_step(sim, N, 70))
	assert_eq(_of(seen, "counter").size(), 1)
	assert_true(_of(seen, "hit").any(func(e: Dictionary) -> bool: return e.attacker == 0))


func test_the_counter_stops_an_axe() -> void:
	var sim := _sim(200, 290, "", "chief")
	var seen: Array[Dictionary] = []
	for k in 90:
		seen.append_array(_step(sim, _in(SP, 0, 127) if k == 12 else N, 1, _in(SP) if k == 0 else N))
	assert_eq(_of(seen, "counter").size(), 1)
	assert_eq(_of(seen, "shot_hit").size(), 1)
	assert_eq(sim.fighters[0].percent, 0)


## Off the left end, `out` px from the edge and `down` px under it, facing the stage.
func _off(stage: String, out: int, down: int, side := 0) -> Sim:
	var sim := _sim(200, 240, stage)
	var f: Fighter = sim.fighters[0]
	f.x = sim.stage.ledge_x(side) - sim.stage.ledge_side(side) * out * SUB
	f.y = sim.stage.floor_y + down * SUB
	f.facing = sim.stage.ledge_side(side)
	f.ground = -1
	f.state = S.AIR
	return sim


## The vulture (redesigns/chief/up_b_vulture/VULTURE.md): let go 66 px up, 120 up and 63 ahead at the top, helpless on 74, 18 to land.
## The stick changes nothing: the throw always goes the clip's way.
func test_the_vulture_lifts_him_and_throws_him_at_a_slant() -> void:
	for side: int in [1, -1]:
		for stick: Vector2i in [Vector2i.ZERO, Vector2i(127, 0), Vector2i(-127, 0), Vector2i(0, -127), Vector2i(0, 127)]:
			var sim := _sim(240, 380 if side == 1 else 100)
			var f: Fighter = sim.fighters[0]
			f.facing = side
			var x0: int = f.x
			var y0: int = f.y
			_step(sim, _in(SP, 0, -127), 1)
			assert_eq([f.state, f.move], [S.SPECIAL, _id(sim, "uspecial")])
			var top: int = f.y
			while f.state == S.SPECIAL:
				var in_hand: bool = f.state_frame > Fighter.REVERSE_LAST
				_step(sim, _in(0, stick.x, stick.y) if in_hand else N)
				if f.state == S.SPECIAL and f.state_frame == 15:
					assert_eq([f.ground, f.x, f.y], [0, x0, y0], "he stands until it has his hands")
				if f.state == S.SPECIAL and f.state_frame == 48:
					assert_eq((y0 - f.y) / SUB, 66, "let go")
				if f.state == S.SPECIAL and f.state_frame == 73:
					top = f.y
					assert_almost_eq((f.x - x0) * side, 63 * SUB, SUB)
			assert_almost_eq(y0 - top, 120 * SUB, SUB)
			assert_eq(f.state, S.HELPLESS, "side %d, stick %s" % [side, stick])
			while f.ground < 0 and f.lives == 99:
				_step(sim)
			assert_eq([f.state, f.land_lag], [S.LANDING, 18])


## The tuning switch "steer" (content/moves/tomahawks.json) is off; on, the stick tilts the throw from 35 to 60 degrees.
func test_the_steering_switch() -> void:
	assert_false(_sim().fighters[0]._moves.list[18].throw_steer)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/moves/tomahawks.json"))
	data.specials.uspecial.throw.steer = true
	var ways := []
	for stick: Vector2i in [Vector2i(127, 0), Vector2i.ZERO, Vector2i(0, -127)]:
		var sim := Sim.new(2, 1, 99, Tuning.new(), Moves.from_dict(data))
		sim.start_left = 0
		var f: Fighter = sim.fighters[0]
		f.ground = -1
		f._start_special(18)
		_step(sim, _in(0, stick.x, stick.y), 49)
		ways.append(f.hook_angle)
	assert_eq(ways, [3500, 4700, 6000])


## Close over the floor he sinks onto it before it comes: it still takes him.
func test_a_floor_under_him_does_not_send_the_vulture_away() -> void:
	var sim := _sim()
	var f: Fighter = sim.fighters[0]
	f.y -= SUB
	f.ground = -1
	f.state = S.AIR
	_step(sim, _in(SP, 0, -127), 1)
	_step(sim, N, 14)
	assert_eq([f.ground, f.state], [0, S.SPECIAL])
	_step(sim, N, 30)
	assert_lt(f.y, sim.stage.floor_y - 50 * SUB)
	assert_false(f.has_up_special(), "once in the air")


## The ledge: from frame 49 and not before, on every map that has ledges, at both ends.
func test_the_vulture_brings_him_to_the_ledge_on_every_stage() -> void:
	for id: String in Stage.DECKS:
		if Stage.new(id).walk_off:
			continue
		for side in range(1 if Stage.OPEN_LEFT.has(id) else 0, 2):
			for at: Vector2i in [Vector2i(30, 60), Vector2i(60, 100), Vector2i(12, 120)]:  # the first throws him on top
				var sim := _off(id, at.x, at.y, side)
				var f: Fighter = sim.fighters[0]
				_step(sim, _in(SP, 0, -127), 1)
				var from := 0
				for k in 160:
					if f.state != S.SPECIAL and f.state != S.HELPLESS or f.lives < 99:
						break
					from = f.state_frame if f.state == S.SPECIAL else 99
					_step(sim)
				assert_eq(f.state, S.LANDING if at.y == 60 else S.LEDGE_HANG, "%s side %d from %s" % [id, side, at])
				assert_gte(from, 48)


## On the causeway there is no ledge: he lands on top, or not at all.
func test_the_vulture_on_the_causeway() -> void:
	for row: Array in [[30, 60, true], [30, 125, false]]:
		var sim := _off("causeway", row[0], row[1])
		var f: Fighter = sim.fighters[0]
		_step(sim, _in(SP, 0, -127), 1)
		for k in 200:
			if f.ground >= 0 or f.lives < 99:
				break
			_step(sim)
		assert_eq(f.ground >= 0 and f.lives == 99, row[2], "from %d px below" % row[1])


## No armour, all the way: a blow takes him out of its claws like any other, and he gets the move back.
func test_a_hit_takes_him_out_of_its_claws() -> void:
	for at: int in [5, 14, 25, 40, 48, 60]:
		var sim := _off("", 120, 0)
		var f: Fighter = sim.fighters[0]
		_step(sim, _in(SP, 0, -127), 1)
		_step(sim, N, at)
		assert_eq([f.state, f.state_frame], [S.SPECIAL, at])
		assert_false(f.has_up_special())
		f.take_hit(20000, 4500, 2, 1, 3)
		assert_true(f.has_up_special())
		_step(sim, N, 4)
		assert_true(f.state == S.TUMBLE or f.state == S.HITSTUN, "frame %d" % at)


## Its wings strike as it grips, frames 13 to 15: 3 %, a weak push, over his head only.
func test_the_wings_strike_as_it_grips() -> void:
	for row: Array in [[60, 1], [0, 0]]:  # the foe's px over the floor, the hits
		var sim := _sim(200, 210)
		var foe: Fighter = sim.fighters[1]
		_step(sim, _in(SP, 0, -127), 1)
		var seen: Array[Dictionary] = []
		for k in 40:
			if row[0] > 0 and k < 30:
				foe.y = sim.stage.floor_y - row[0] * SUB
				foe.ground = -1
				foe.vy = 0
				if foe.state == S.IDLE:
					foe.state = S.AIR
			var got := _of(_step(sim), "hit")
			if not got.is_empty():
				assert_between(sim.fighters[0].state_frame, 13, 15)
			seen.append_array(got)
		assert_eq(seen.size(), row[1])
		if row[1] == 1:
			assert_eq(int(seen[0].damage) * 100 / 126, 3000)
			assert_false(seen[0].tumble)


## Under the stage he goes up to its underside and along it, never through.
func test_a_roof_stops_him_and_not_the_vulture() -> void:
	var sim := _off("", -60, 90)
	var f: Fighter = sim.fighters[0]
	_step(sim, _in(SP, 0, -127), 1)
	while f.state == S.SPECIAL:
		_step(sim)
		assert_gte(f.y - Fighter.HEIGHT, sim.stage.floor_bottom)


## Going back to any frame of the move, with a foe's axe in the way or not, and playing on gives the same match.
func test_rollback_at_every_frame_of_the_vulture() -> void:
	for blow in 2:
		var sim := _sim(200, 300, "", "chief")
		var script: Array[PackedInt32Array] = []
		var states: Array[PackedInt64Array] = []
		var sums := PackedInt64Array()
		for k in 130:
			script.append(PackedInt32Array([_in(SP, 0, -127) if k == 0 else _in(0, 127 if k % 40 < 20 else -127),
				_in(SP, 0, -127) if k == 30 else (_in(InputFrame.JUMP | InputFrame.ATTACK) if blow == 1 and k == 8 else N)]))
			states.append(sim.save_state())
			sim.step(script[k])
			sums.append(sim.checksum())
		for at in 100:
			sim.load_state(states[at])
			for k in range(at, at + 30):
				sim.step(script[k])
			if sim.checksum() != sums[at + 29]:
				fail_test("differs after going back to %d" % at)
				return
	pass_test("same")


## Every button at random, two Warchiefs among four: loading any earlier state and playing on gives the same match.
func test_rollback_and_mirror_safe() -> void:
	var rng := RandomNumberGenerator.new()
	for m in 4:
		rng.seed = 100 + m
		var sim := Sim.new(4, m, 99, Tuning.new(), null, ["chief", "chief", "ronin", "knight"], ["", "causeway"][m % 2])
		sim.start_left = 0
		var script: Array[PackedInt32Array] = []
		var held := PackedInt32Array([N, N, N, N])
		var states: Array[PackedInt64Array] = []
		var sums := PackedInt64Array()
		var seen := {}
		for k in 1500:
			for i in 4:
				if rng.randi() % 9 == 0:
					held[i] = _in([0, SP, SP, SP, InputFrame.SMASH, InputFrame.ATTACK, InputFrame.JUMP, InputFrame.SHIELD, InputFrame.GRAB][rng.randi() % 9],
						[-127, 0, 0, 60, 127][rng.randi() % 5], [-127, 0, 0, 127][rng.randi() % 4])
			script.append(held.duplicate())
			states.append(sim.save_state())
			sim.step(script[k])
			sums.append(sim.checksum())
			for e in sim.events:
				seen[e.type] = seen.get(e.type, 0) + 1
			for f in sim.fighters:
				assert(f.state != S.SPECIAL or f.move >= 16)
		for back in 40:
			var at: int = rng.randi() % 1400
			sim.load_state(states[at])
			for k in range(at, at + 60):
				sim.step(script[k])
			if sim.checksum() != sums[at + 59]:
				fail_test("match %d differs after going back to %d" % [m, at])
				return
		gut.p("match %d: %s" % [m, seen])
	pass_test("same")


func test_set_knockback_pushes_and_the_first_blow_holds_him() -> void:
	var sim := _sim(200, 222)
	var m: Moves = sim.fighters[0]._moves
	for id in m.names.size():
		var mv: Moves.Move = m.get_move(id)
		if mv == null:
			continue
		for h in mv.hitboxes:
			if h.set_kb > 0:
				assert_gt(Combat.hit_knockback(h, 10000, 1000, false, 100000, sim.fighters[1]._t), 0, mv.name)
	var hits := 0
	var guard := N
	_step(sim, _in(InputFrame.SMASH), 1)
	for k in 60:
		var got: int = _of(_step(sim, N, 1, guard), "hit").size()
		hits += got
		if got > 0:
			guard = _in(InputFrame.SHIELD)  # he shields as soon as he can
	assert_eq(hits, 2, "the first blow holds him for the second")


func test_a_traded_roll_is_the_same_in_both_seats() -> void:
	var left := []
	for seat in 2:
		var sim := Sim.new(2, 1, 99, Tuning.new(), null, PackedStringArray(["chief", "chief"]))
		sim.start_left = 0
		var a: Fighter = sim.fighters[seat]
		var b: Fighter = sim.fighters[1 - seat]
		for f: Fighter in [a, b]:
			f.spawn(0, 0)
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = S.IDLE
		a.x = 200 * SUB
		a.facing = 1
		a.percent = 200000
		a._start_special(a._moves.names.find("sspecial"))
		a.state_frame = 14  # both blows are out on the next step
		b.x = 222 * SUB
		b.y -= 4 * SUB
		b.ground = -1
		b.facing = -1
		b._start_aerial(Moves.id_of("fair"))
		b.state_frame = 5
		sim.step(PackedInt32Array([N, N]))
		assert_eq(_of(sim.events, "hit").size(), 2, "a trade")
		assert_eq(a.state, S.TUMBLE)
		left.append(a.coup)
	assert_eq(left, [0, 0])


## Side special from any distance on its way: the ball strikes a foe who stands or walks at him.
func test_the_roll_strikes_a_foe_on_its_way() -> void:
	for foe: String in ["gladiator", "ronin", "knight", "chief", "huscarl", "monk"]:
		for stick: int in [0, -45]:
			for gap in range(20, 141, 12):
				var sim := _sim(100, 100 + gap, "", foe)
				assert_eq(_of(_side(sim, _in(0, stick))[1], "coup").size(), 1, "%s, stick %d, %d px" % [foe, stick, gap])


## Only a special he pressed turns round: a stick held back leaves the ancestor's answer its way. From step 16: the
## blow is caught by then. Held back sooner he turns in the stance itself, as he may now, and a blow from behind is not caught.
func test_the_answer_keeps_its_way() -> void:
	for at in range(16, 34, 2):
		var sim := _sim(200, 224)
		_step(sim, _in(SP, 0, 127), 1, _in(InputFrame.SMASH, 0, 0))
		var hits := 0
		for k in 90:
			for e in _of(_step(sim, _in(0, -127) if k >= at else N), "hit"):
				hits += int(e.attacker == 0)
		assert_eq(hits, 1, "back from step %d" % at)


## With a coup the down smash is repeated on both sides, so it is never spent for nothing.
func test_the_ancestors_down_smash_hits_on_both_sides() -> void:
	for side: int in [1, -1]:
		var damage := []
		for coup in [0, 200]:
			var sim := _sim(200, 200 + side * 24)
			sim.fighters[0].coup = coup
			var seen := _step(sim, _in(InputFrame.ATTACK, 0, 127), 1)
			seen.append_array(_step(sim, N, 60))
			var sum := 0
			for e in _of(seen, "hit"):
				sum += int(e.damage)
			damage.append(sum)
		assert_eq(damage[1] - damage[0], 5040, "side %d: 4 %% more" % side)
		var late := _sim(200, 420)
		late.fighters[0].coup = 100
		_step(late, _in(InputFrame.ATTACK, 0, 127), 1)
		while late.fighters[0].state_frame < 24:
			_step(late)
		late.fighters[1].x = late.fighters[0].x + side * 24 * SUB
		assert_eq(_of(_step(late, N, 6), "hit").size(), 1, "side %d: the spot stays dangerous" % side)


## Past the blast line the axe ends like anywhere else: gone for its rest, then back.
func test_an_axe_past_the_blast_line_rests_too() -> void:
	var sim := _sim(200, 100)
	sim.fighters[0].x = sim.stage.floor_right - 10 * SUB
	var seen := _step(sim, _in(SP), 40)
	for k in 60:
		if not _of(seen, "shot_end").is_empty():
			break
		seen = _step(sim)
	assert_eq(_of(seen, "shot_end").size(), 1)
	assert_ne(sim.fighters[0].shot, 0, "not back at once")
	assert_eq(_of(_step(sim, N, 30), "shot_back").size(), 1)


## Neutral air and up air: who takes the first blow takes the second.
func test_the_first_blow_of_the_air_moves_holds_for_the_second() -> void:
	for up: bool in [false, true]:
		var sim := _sim(200, 212)
		var f: Fighter = sim.fighters[0]
		var foe: Fighter = sim.fighters[1]
		for g: Fighter in [f, foe]:
			g.y -= 60 * SUB
			g.ground = -1
			g.state = S.AIR
		if up:
			foe.y -= 24 * SUB
		var seen := _step(sim, _in(InputFrame.ATTACK, 0, -127 if up else 0), 1)
		seen.append_array(_step(sim, N, 24))
		assert_eq(_of(seen, "hit").size(), 2, "up air" if up else "neutral air")


## On a shield the smash does its own damage only, and the ancestor's blow still comes, whether he drops the shield or not.
func test_a_shield_does_not_swallow_the_ancestor() -> void:
	var worn := []
	for coup in [0, 200]:
		var sim := _sim(200, 224)
		sim.fighters[0].coup = coup
		_step(sim, N, 8, _in(InputFrame.SHIELD))
		var seen := _step(sim, _in(InputFrame.SMASH), 1, _in(InputFrame.SHIELD))
		while sim.fighters[0].state_frame < 29 or sim.fighters[0].hitlag > 0:
			seen.append_array(_step(sim, N, 1, _in(InputFrame.SHIELD)))
		worn.append(sim.fighters[1].shield_hp)
		assert_eq(_of(seen, "shield_hit").size(), 2)
		sim.fighters[1].x = sim.fighters[0].x + 24 * SUB
		assert_eq(_of(_step(sim, N, 4, _in(InputFrame.SHIELD)), "shield_hit").size(), 1 if coup > 0 else 0)
	assert_eq(worn[0], worn[1], "no ancestor in the blocked blow")


## The axe's meeting with a foe who holds his shield, or lets go of it as it comes (`parry`): the sim on that step, and its event.
func _axe_on_shield(parry: bool) -> Array:
	var sim := _sim(110, 200)
	var foe: Fighter = sim.fighters[1]
	for k in 80:
		foe.state = S.SHIELD_DROP if parry else S.SHIELD
		foe.state_frame = 0 if parry else 5
		foe.parry_lock = 0
		foe.shield_hp = foe._t.shield_max  # the same bubble both times
		var seen := _step(sim, _in(SP) if k < 20 else N, 1, N if parry else InputFrame.NEUTRAL | InputFrame.SHIELD)
		var met := _of(seen, "parry" if parry else "shield_hit")
		if not met.is_empty():
			return [sim, met[0]]
	return [sim, {}]


func test_a_parried_axe_freezes_him_1_frame_less() -> void:
	var blocked := _axe_on_shield(false)
	var parried := _axe_on_shield(true)
	assert_false(blocked[1].is_empty() or parried[1].is_empty(), "both met")
	assert_eq(int(parried[1].hitlag) - int(blocked[1].hitlag), -1)
	assert_eq(parried[0].fighters[1].hitlag, int(parried[1].hitlag))
	assert_eq(parried[0].fighters[0].hitlag, 0, "the thrower does not freeze")


## Ultimate's 0.29 for projectiles: a 10 % axe holds a shield 4 frames, a blow as strong 10.
func test_a_blocked_axe_holds_the_shield_only_briefly() -> void:
	var t := Tuning.new()
	assert_eq([Combat.shieldstun(10000, Moves.Kind.SPECIAL, t, true), Combat.shieldstun(10000, Moves.Kind.SPECIAL, t)], [4, 10])
	var met := _axe_on_shield(false)
	assert_eq(met[0].fighters[1].stun, Combat.shieldstun(int(met[1].damage), Moves.Kind.SPECIAL, met[0].tuning, true))
