extends GutTest
## The Impi (content/moves/iklwa.json, core/horns.gd): his ghost warriors, the spear they throw with him, the herd, the toss.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL
const AT := InputFrame.ATTACK
const WHO := "impi"


func _in(b: int, x := 0, y := 0) -> int:
	return InputFrame.pack(b, x, y)


## He at 200 px, the other one `gap` px ahead of him; they face each other on the floor.
func _sim(gap := 30, foe := "knight") -> Sim:
	var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray([WHO, foe]))
	sim.start_left = 0
	for i in 2:
		_put(sim, i, 200 + i * gap, 0)
		sim.fighters[i].facing = 1 - 2 * i
	return sim


func _put(sim: Sim, i: int, x: int, up: int) -> void:
	var f: Fighter = sim.fighters[i]
	f.spawn(0, 0)
	f.x = x * SUB
	f.y = sim.stage.floor_y - up * SUB
	f.ground = 0 if up == 0 else -1
	f.state = S.IDLE if up == 0 else S.AIR


func _step(sim: Sim, mine: int, frames: int, his := N) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in frames:
		sim.step(PackedInt32Array([mine, his]))
		out.append_array(sim.events)
	return out


func _of(seen: Array[Dictionary], type: String) -> int:
	return seen.filter(func(e: Dictionary) -> bool: return e.type == type).size()


func _hits(seen: Array[Dictionary]) -> int:
	return seen.filter(func(e: Dictionary) -> bool: return e.type == "hit" and e.attacker == 0).size()


func _doing(f: Fighter) -> String:
	return f._moves.names[f.move] if f.move >= 0 else ""


## He stands in `move` from its first frame.
func _begin(sim: Sim, move: String) -> Fighter:
	var f: Fighter = sim.fighters[0]
	f._start_attack(Moves.id_of(move), 1)
	return f


## What he deals, tenths of a %, before the 1v1 x1.2; a fresh move has 5 % more.
func _dealt(sim: Sim) -> int:
	return roundi(sim.fighters[1].percent / 120.0)



func test_his_file_is_good() -> void:
	assert_eq(Moves.from_file("res://content/moves/iklwa.json").errors, PackedStringArray())
	assert_eq(_sim().fighters[0]._t.weight, 87)
	assert_true(WHO in Sim.fighter_list(), "he can be picked")


func test_his_three_jabs_all_land_on_everybody() -> void:
	for foe in Sim.fighter_list():
		for gap: int in [22, 34]:
			var sim := _sim(gap, foe)
			var seen: Array[Dictionary] = []
			for n in 60:
				seen.append_array(_step(sim, _in(AT) if n % 2 == 0 and n < 44 else N, 1))
			assert_eq(_hits(seen), 3, "%s at %d" % [foe, gap])


## His steps end before the foe, struck or free: he never stands in him, and the spear does not come out behind. With nobody there
## he goes the whole way.
func test_his_steps_end_before_a_foe() -> void:
	for foe in Sim.fighter_list():
		for gap: int in [22, 30, 40, 48]:
			var sim := _sim(gap, foe)
			for n in 60:
				var f: Fighter = sim.fighters[0]
				var was: int = f.x
				_step(sim, _in(AT) if n % 2 == 0 and n < 44 else N, 1)
				if f.x > was and f.state == Fighter.State.ATTACK and f.move != Moves.id_of("jab1"):
					assert_true(sim.fighters[1].x - f.x >= 40 * SUB, "%s at %d, frame %d" % [foe, gap, n])
		for gap: int in [40, 60]:  # the dash attack too, shield and stab
			var sim := _sim(gap, foe)
			_begin(sim, "dash_attack")
			var seen: Array[Dictionary] = _step(sim, N, 50)
			assert_true(sim.fighters[1].x - sim.fighters[0].x >= 40 * SUB, "%s, the dash attack at %d" % [foe, gap])
			assert_true(_hits(seen) >= 2, "%s, both blows at %d" % [foe, gap])
	for side: int in [1, -1]:
		var miss := _sim(300)
		var g: Fighter = miss.fighters[0]
		g._start_attack(Moves.id_of("jab1"), side)
		var from: int = g.x
		var n := 0
		while n < 40 and not (g.move == Moves.id_of("jab2") and g.state_frame == 5):
			_step(miss, _in(AT) if n % 2 == 0 else N, 1)
			n += 1
		assert_eq((g.x - from) * side, 20 * SUB)


## The Wrench: the drawn point reaches 9 px past the drawn sole, so it draws in whom only the point has met, and the kick lands too.
func test_the_wrench_draws_in_for_the_kick() -> void:
	for foe in Sim.fighter_list():
		for gap: int in [24, 40, 50, 58]:
			var sim := _sim(gap, foe)
			_begin(sim, "fsmash")
			var kicked := false
			for e in _step(sim, N, 60):
				kicked = kicked or e.type == "hit" and e.attacker == 0 and e.get("damage", 0) >= 130
			assert_true(kicked, "%s at %d" % [foe, gap])


## One the drawn point of the first stab reaches is still caught by the shield and the last stab. At its very last px a heavy one may
## slip out of the third: the areas are as long as the drawn spear and no longer, and he is pushed twice before it comes.
func test_the_jabs_hold_one_at_the_very_tip() -> void:
	for foe in Sim.fighter_list():
		var far := 0
		for gap in range(50, 90):
			var one := _sim(gap, foe)
			if _hits(_step(one, _in(AT), 1) + _step(one, N, 12)) == 1:
				far = gap
		assert_gt(far, 49, foe)
		for gap: int in [far, far - 4, far - 10]:  # the very tip, and inside it
			var sim := _sim(gap, foe)
			var seen: Array[Dictionary] = []
			for n in 60:
				seen.append_array(_step(sim, _in(AT) if n % 2 == 0 and n < 44 else N, 1))
			assert_between(_hits(seen), 2 if gap == far else 3, 3, "%s at %d" % [foe, gap])


## A ghost of his at x px on the floor, standing or on its way.
func _ghost(sim: Sim, k: int, x: int, runs := 0) -> void:
	Horns._keep(sim.fighters[0], k, PackedInt32Array([x * SUB, sim.stage.floor_y, 90 if runs == 1 else 400, runs, 0, 1, 0, 0]))


func _special(sim: Sim, move: String) -> Fighter:
	var f: Fighter = sim.fighters[0]
	f._start_special(f._moves.names.find(move))
	return f


func test_a_ghost_keeps_its_place() -> void:
	var sim := _sim(200)
	var f: Fighter = sim.fighters[0]
	for h: PackedInt32Array in [PackedInt32Array([-512 * SUB, -1000 * SUB, 420, 1, 255, -1, 31, 35]), PackedInt32Array([1000 * SUB, 900 * SUB, 1, 0, 0, 1, 0, 0])]:
		for k in 2:
			Horns._keep(f, k, h)
			assert_eq(Horns.read(f, k), h)


func test_he_leaves_two_and_waits_when_they_are_gone() -> void:
	var sim := _sim(200)
	var f: Fighter = sim.fighters[0]
	for n in 2:
		assert_eq(_of(_step(sim, _in(SP, 0, 127), 1) + _step(sim, N, 40), "horn_stands"), 1)
		assert_eq(Horns.out(f), n + 1)
		f.x += 40 * SUB
	_step(sim, N, 420)
	assert_eq(Horns.out(f), 0, "7 s, no more")
	assert_gt(f.resting, 0)
	assert_eq(_of(_step(sim, _in(SP, 0, 127), 1) + _step(sim, N, 40), "horn_stands"), 0, "too soon")
	_step(sim, N, 240)
	assert_eq(_of(_step(sim, _in(SP, 0, 127), 1) + _step(sim, N, 40), "horn_stands"), 1)
	_put(sim, 0, 200, 60)
	assert_eq(_of(_step(sim, _in(SP, 0, 127), 2), "horn_stands"), 0, "none in the air")


## Both run to him, each strikes once, in at the button held too.
func test_the_call() -> void:
	for both: bool in [true, false]:
		var sim := _sim(60)
		_ghost(sim, 0, 330)
		if both:
			_ghost(sim, 1, 370)
		var seen := _step(sim, _in(SP, 0, 127), 1 if both else 30)
		seen.append_array(_step(sim, N, 90))
		assert_eq(_hits(seen), 2 if both else 1)
		assert_eq(_of(seen, "horns_shut"), 0, "both from the same side")
		assert_eq(Horns.out(sim.fighters[0]), 0)
		assert_gt(sim.fighters[0].resting, 0)


func test_a_blow_scatters_a_ghost_and_one_in_the_call_all() -> void:
	var sim := _sim(100)
	_ghost(sim, 0, 270)
	_ghost(sim, 1, 120)
	sim.fighters[1]._start_attack(Moves.id_of("ftilt"), -1)
	_step(sim, N, 40)
	assert_eq(Horns.out(sim.fighters[0]), 1)
	sim = _sim(30)
	_ghost(sim, 0, 330)
	_ghost(sim, 1, 120)
	sim.fighters[1]._start_attack(Moves.id_of("jab1"), -1)
	var f := _special(sim, "horns_call")
	_step(sim, N, 14)
	assert_eq(f.state, S.HITSTUN)
	assert_eq(Horns.out(f), 0)


## A ghost from behind them and his own blow from before, however he times it: once in it, then not again for 5 s.
func test_struck_from_both_sides() -> void:
	var shut := 0
	for wait in range(0, 24, 2):
		var sim := _sim(34)
		_ghost(sim, 0, 340, 1)
		var seen := _step(sim, N, wait)
		sim.fighters[0]._start_attack(Moves.id_of("ftilt"), 1)
		seen.append_array(_step(sim, N, 40))
		assert_lte(_of(seen, "horns_shut"), 1)
		if _of(seen, "horns_shut") == 0:
			continue
		shut += 1
		assert_between(sim.fighters[1].percent, 17000, 23100, "10.5 + 4 + 4 %, the two blows fresh x1.05, all x1.2 = 23.07 %")
		var stats := MatchStats.new()
		stats.heard(seen)
		assert_eq(stats.dealt[0], sim.fighters[1].percent, "the results credit him with all of it")
		assert_eq(_of(seen, "ko"), 0)
		_put(sim, 1, 234, 0)
		_put(sim, 0, 200, 0)
		sim.fighters[0].sleeve_blow = (Horns.SHUT_IN + 40) << Horns.FOE_BITS
		_ghost(sim, 0, 250, 1)
		sim.fighters[0]._start_attack(Moves.id_of("ftilt"), 1)
		assert_eq(_of(_step(sim, N, 30), "horns_shut"), 0, "left alone for a while")
	gut.p("shut in at %d of 12 moments" % shut)
	assert_gt(shut, 0)


func test_two_ghosts_shut_him_in_too() -> void:
	for called: bool in [false, true]:  # already running, and as a player has it: he stands by the foe and presses
		var sim := _sim(8)
		_ghost(sim, 0, 208 - 70, int(not called))
		_ghost(sim, 1, 208 + 70, int(not called))
		var seen := _step(sim, _in(SP, 0, 127) if called else N, 1) + _step(sim, N, 60)
		assert_eq(_hits(seen), 2)
		assert_eq(_of(seen, "horns_shut"), 1, "called: %s" % called)
		assert_between(sim.fighters[1].percent, 14000, 15500, "12 %, x1.2")


func test_the_ghosts_throw_with_him() -> void:
	var sim := _sim(100)
	_ghost(sim, 0, 230)
	_ghost(sim, 1, 380)
	var seen := _step(sim, _in(SP), 1) + _step(sim, N, 90)
	assert_eq(_hits(seen), 3)
	assert_eq(_dealt(sim), 126, "8 + 2 + 2 %, each with a fresh move's 5 % more")
	assert_eq(_of(seen, "horns_shut"), 0, "a spear shuts nobody in")
	assert_eq(Horns.out(sim.fighters[0]), 2)


func test_the_full_spear_nails_them_down() -> void:
	var sim := _sim(90)
	sim.fighters[0].x = 120 * SUB
	sim.fighters[1].x = 220 * SUB
	var seen := _step(sim, _in(SP), 90) + _step(sim, N, 60)
	assert_eq(_hits(seen), 2)
	assert_between(_dealt(sim), 215, 235)
	var g: Fighter = sim.fighters[1]
	for n in 60:
		if g.ground >= 0:
			break
		if n % 10 == 0:
			gut.p("%d: state %d, %d px over the floor, x %d, freeze %d, stun %d, lives %d" % [n, g.state, (sim.stage.floor_y - g.y) / SUB, g.x / SUB, g.hitlag, g.stun, g.lives])
		_step(sim, N, 1)
	assert_eq(sim.fighters[1].ground, 0, "he stays on the floor")


## His hand is drawn farther out than one who stands against him: the spear must not begin behind that one.
func test_the_spear_hits_one_who_stands_against_him() -> void:
	for foe in Sim.fighter_list():
		for held: int in [1, 90]:
			var sim := _sim(10, foe)
			assert_eq(_hits(_step(sim, _in(SP), held) + _step(sim, N, 60)), 1 if held == 1 else 2, "%s, held %d" % [foe, held])


## The longer the run, the harder the ram; with both ghosts the hardest.
func test_the_herd() -> void:
	var dealt := []
	for row: Array in [[13, 0], [19, 0], [28, 0], [38, 0], [38, 1], [38, 2]]:
		var sim := _sim(200)
		_put(sim, 0, 100, 0)
		for k in row[1]:
			_ghost(sim, k, 140 + 20 * k)
		var f := _special(sim, "sspecial")
		_step(sim, N, row[0])
		sim.fighters[1].x = f.x + 60 * SUB
		var seen := _step(sim, _in(AT), 1) + _step(sim, N, 30)
		assert_eq(_hits(seen), 1, str(row))
		assert_eq(Horns.out(f), 0)
		dealt.append(roundi(_dealt(sim) / 10.5))
	assert_eq(dealt, [10, 12, 15, 18, 18, 28])


func test_he_stops_and_the_herd_runs_on() -> void:
	for how: Array in [[N, 0], [_in(InputFrame.SHIELD), 0], [_in(InputFrame.SHIELD), 1]]:
		var sim := _sim(200)
		_put(sim, 0, 100, 0)
		var f := _special(sim, "sspecial")
		_step(sim, N, 24)
		sim.fighters[1].x = f.x + 150 * SUB
		if how[1] == 1:
			_put(sim, 1, f.x / SUB + 150, 50)
			sim.fighters[1].hitlag = 60
		var seen := _step(sim, how[0], 1) + _step(sim, N, 70)
		assert_eq(_hits(seen), 1 - how[1], str(how))
		assert_lt(f.x, sim.fighters[1].x)


func test_the_leap_comes_down_behind_them() -> void:
	var sim := _sim(180)
	_put(sim, 0, 110, 0)
	var f := _special(sim, "sspecial")
	_step(sim, N, 20)
	sim.fighters[1].x = f.x + 50 * SUB
	_step(sim, _in(InputFrame.JUMP), 1)
	assert_eq(_doing(f), "stampede_leap")
	assert_eq(_hits(_step(sim, N, 60)), 1, "he turns in the air and stabs back at them")
	assert_gt(f.x, sim.fighters[1].x)
	assert_eq(f.ground, 0)


func test_the_toss_and_the_dive() -> void:
	for dive: bool in [false, true]:
		var sim := _sim(200)
		var f := _special(sim, "uspecial")
		_step(sim, N, 24)
		assert_gt(sim.stage.floor_y - f.y, 110 * SUB)
		_step(sim, _in(SP) if dive else N, 1)
		var doing := _doing(f)
		assert_eq(doing, "toss_dive" if dive else "uspecial")
		var at: int = f.x
		_step(sim, N, 30)
		assert_eq(f.x > at + 20 * SUB, dive)
		_step(sim, N, 120)
		assert_eq(f.ground, 0)


func test_all_of_it_goes_with_him() -> void:
	var sim := _sim(200)
	_put(sim, 0, -200, 100)
	_ghost(sim, 0, 230)
	_ghost(sim, 1, 260)
	_step(sim, N, 3)
	assert_eq(sim.fighters[0].lives, 8)
	assert_eq(Horns.out(sim.fighters[0]), 0)


func test_all_of_it_is_saved() -> void:
	var sim := _sim(60)
	var pads: Array[int] = [_in(SP, 0, 127), N, _in(SP), N, _in(SP, 0, 127), N, _in(SP, 127, 0), _in(AT), _in(SP), _in(SP, 0, 127), _in(SP, 60, 0), N, _in(SP, 0, -127), N]
	for k in 200:
		_step(sim, pads[(k / 12) % pads.size()], 1, _in(AT if k % 40 < 2 else 0, -127 if k % 80 < 40 else 127))
	var kept := sim.save_state()
	var sums: Array[int] = []
	for round_n in 2:
		sim.load_state(kept)
		for k in range(200, 420):
			_step(sim, pads[(k / 12) % pads.size()], 1, _in(AT if k % 40 < 2 else 0, -127 if k % 80 < 40 else 127))
		sums.append(sim.checksum())
	assert_eq(sums[0], sums[1])


func test_his_throws_all_let_go() -> void:
	for way: Vector2i in [Vector2i(127, 0), Vector2i(-127, 0), Vector2i(0, -127), Vector2i(0, 127)]:
		var sim := _sim(30)
		var f: Fighter = sim.fighters[0]
		for i in 2:
			sim.fighters[i].x += sim.stage.floor_right - 232 * SUB  # the foe two px from the edge
		_step(sim, _in(InputFrame.GRAB), 1)
		_step(sim, N, 16)
		assert_eq(sim.fighters[1].state, S.HELD, "a grab reaches 29 px")
		_step(sim, _in(0, way.x, way.y), 1)
		var seen := _step(sim, N, 50)
		assert_eq(_of(seen, "throw"), 1, str(way))
		assert_eq(f.ground, 0, str(way))


## His spear, out and far from everybody; turned round by the other one if `by` is 2.
func _spear_out(sim: Sim, by := 0) -> int:
	var f: Fighter = sim.fighters[0]
	f.shot = f._moves.names.find("isijula")
	f.shot_x = f.x
	f.shot_y = f.y - 250 * SUB
	f.shot_dir = 1
	f.shot_age = 0
	f.shot_left = 40
	f.shot_mask = by << Fighter.TURNED
	return f.shot


func test_a_turned_spear_does_not_take_his_ghosts_along() -> void:
	var sim := _sim(30, "immortal")
	_spear_out(sim, 2)
	_ghost(sim, 0, 290, 1)
	_ghost(sim, 1, 340)
	_step(sim, N, 1)
	assert_eq(Horns.read(sim.fighters[0], 1)[Horns.AGE], 0, "nor does the one that stands throw again")
	var seen := _step(sim, N, 40)
	assert_eq(_hits(seen), 1)
	assert_eq(sim.fighters[0].percent, 0)


func test_no_herd_while_his_spear_is_out() -> void:
	var sim := _sim(300)
	_put(sim, 0, 100, 0)
	var f := _special(sim, "sspecial")
	_step(sim, N, 24)
	var spear := _spear_out(sim)
	_step(sim, _in(InputFrame.SHIELD), 1)
	assert_eq(_doing(f), "stampede_halt")
	_step(sim, N, 8)
	assert_eq(f.shot, spear)
	assert_eq(f.shot_age, 9)


func test_his_stop_does_not_hold_him_against_a_push_back() -> void:
	var sim := _sim(30)
	var f := _begin(sim, "dash_attack")
	assert_gt(f._moves.get_move(f.move).stop, 0)
	f._x0 = f.x
	f.x -= 3 * SUB
	var x: int = f.x
	sim._stop_short()
	assert_eq(f.x, x)
	f.x += 6 * SUB
	sim._stop_short()
	assert_eq(f.x, x + 3 * SUB, "but not a step nearer")


func test_a_ghost_between_two_foes_takes_the_one_it_looks_to() -> void:
	for right: int in [1, 2]:
		var sim := Sim.new(3, 1, 3, Tuning.from_file(), null, PackedStringArray([WHO, "knight", "knight"]))
		_put(sim, 0, 100, 0)
		_put(sim, right, 350, 0)
		_put(sim, 3 - right, 250, 0)
		_ghost(sim, 0, 300)
		assert_eq(Horns._nearest(sim, 0, Horns.read(sim.fighters[0], 0)), right)


func test_the_file_must_fit_his_ghosts() -> void:
	var good: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/moves/iklwa.json"))
	assert_eq(Moves.from_dict(good).errors, PackedStringArray())
	for k in 5:
		var d: Dictionary = good.duplicate(true)
		match k:
			0: d.specials.horn_spear.hitboxes = []
			1: d.specials.horn_run.hitboxes[0].erase("apart")
			2: d.specials.dspecial.hold = 3
			3: d.specials.dspecial.horns.shut = "nobody"
			4: d.specials.nspecial.rest = 30
		assert_gt(Moves.from_dict(d).errors.size(), 0, str(k))


## The owner, 31 Dec: he and all he calls were too large. He is as tall as the others, no ghost taller, no animal much.
func test_he_and_what_he_calls_are_no_giants() -> void:
	var fx: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/fx/move/fx.json")).fx.ip_beasts
	var spirits: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/spirits.json")).spirits
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/impi/impi.json"))
	var tall: float = -float(man.anims.idle.rects[0][6]) * float(man.zoom) / 2.0
	assert_between(tall, 40.0, 45.0, "he himself, as the others")
	assert_almost_eq(float(man.anims.ghost_stand.rects[0][6]), float(man.anims.idle.rects[0][6]), 1.0, "a ghost is as tall as he, but for his black edge")
	for name: String in spirits:
		if name.begins_with("ip_"):
			for p: Array in spirits[name].poses:
				assert_lt(float(fx.rects[p[1]][3]) * float(fx.px) / 2.0, tall * (1.3 if name == "ip_elephant" else 1.2), name)
	assert_almost_eq(float(Boxes.from_file(WHO).anims.ledge_hang.corner[1]) / SUB, float(man.anims.ledge_hang.corner[1]) / 2.0, 1.0, "his body hangs where he is drawn")


## A runner strikes with the spear as it is drawn that frame: far out at one end of his stride, near him at the other.
func test_a_runner_strikes_as_far_as_his_spear_is_drawn() -> void:
	var sim := _sim(200)
	var f: Fighter = sim.fighters[0]
	var life: int = Horns._row(f)[Horns.Row.RUN]
	for row: Array in [[0, 36], [9, 25], [13, 23], [22, 36], [24, 36]]:
		Horns._keep(f, 0, PackedInt32Array([0, 0, life - int(row[0]), 1, 0, 1, 0, 0]))
		var far: int = Horns.blows(sim, 0)[0].boxes.reduce(func(n: int, b: PackedInt32Array) -> int: return maxi(n, maxi(b[0], b[2]) + b[4]), 0) / SUB
		assert_eq(far, row[1], "frame %d of his run" % row[0])
