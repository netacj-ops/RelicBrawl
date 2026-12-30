extends GutTest
## Body push (MVP §5 step 2b, decision 75): fighters block and shove each other, as in Ultimate.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const StageFixture := preload("res://tests/core/stage_fixture.gd")
const REST := 16 * SUB  # two default bodies: 8 px and 8 px


func _in(buttons: int, sx := 0, sy := 0) -> int:
	return InputFrame.pack(buttons, sx, sy)


## Fighters standing at `xs` px on the main platform, facing right.
func _sim(xs: Array, names := PackedStringArray(), stage := "", tuning: Tuning = null) -> Sim:
	var sim := Sim.new(xs.size(), 1, 99, tuning, null, names, stage)
	sim.start_left = 0
	for i in xs.size():
		_stand(sim, i, int(xs[i]) * SUB)
	return sim


func _stand(sim: Sim, i: int, x: int, state: int = S.IDLE, facing := 1) -> void:
	var f: Fighter = sim.fighters[i]
	f.spawn(0, 0)
	f.x = x
	f.y = sim.stage.floor_y
	f.ground = 0
	f.vx = 0
	f.vy = 0
	f.state = state
	f.state_frame = 0
	f.facing = facing
	f.invuln = 0


func _step(sim: Sim, inputs: Array, frames := 1) -> void:
	for k in frames:
		sim.step(PackedInt32Array(inputs))


func test_nobody_walks_or_runs_through_a_stander() -> void:
	for names: Array in [["gladiator", "ronin"], ["ronin", "knight"], ["knight", "gladiator"], ["knight", "knight"]]:
		for stick: int in [80, 127]:
			for way: int in [1, -1]:
				var sim := _sim([240 - 60 * way, 240], PackedStringArray(names))
				var a: Fighter = sim.fighters[0]
				var b: Fighter = sim.fighters[1]
				var least := 1 << 30
				for t in 70 if stick == 127 else 160:  # the walks are slow (22 December)
					_step(sim, [_in(0, stick * way), N])
					least = mini(least, (b.x - a.x) * way)
				assert_true(least >= REST - 1, "%s stick %d way %d: %d" % [names, stick, way, least])
				assert_true((b.x - 240 * SUB) * way > 10 * SUB, "%s: he is shoved along" % [names])


func test_a_walker_shoves_at_his_share_of_the_weights() -> void:
	for names: Array in [["gladiator", "gladiator"], ["knight", "ronin"], ["ronin", "knight"]]:
		var sim := _sim([200, 215], PackedStringArray(names))
		var a: Fighter = sim.fighters[0]
		var b: Fighter = sim.fighters[1]
		_step(sim, [_in(0, 80), N], 40)
		var bx: int = b.x
		_step(sim, [_in(0, 80), N], 10)
		assert_almost_eq(b.x - bx, 10 * a.vx * a._t.push_weight / (a._t.push_weight + b._t.push_weight), 11, "%s" % [names])


func test_equal_runners_run_on_the_spot() -> void:
	var sim := _sim([150, 330])
	var a: Fighter = sim.fighters[0]
	var b: Fighter = sim.fighters[1]
	b.facing = -1
	_step(sim, [_in(0, 127), _in(0, -127)], 80)
	assert_eq(a.x + b.x, 480 * SUB, "in the middle")
	assert_eq(b.x - a.x, REST)
	var ax: int = a.x
	for t in 30:
		_step(sim, [_in(0, 127), _in(0, -127)])
		assert_eq(a.x, ax, "no drift, no jitter")


func test_weight_times_speed_decides_a_head_on_run() -> void:
	for names: Array in [["knight", "ronin"], ["knight", "gladiator"], ["ronin", "gladiator"], ["ronin", "knight"], ["gladiator", "knight"], ["gladiator", "ronin"]]:
		var sim := _sim([200, 280], PackedStringArray(names))
		var a: Fighter = sim.fighters[0]
		var b: Fighter = sim.fighters[1]
		_step(sim, [_in(0, 127), _in(0, -127)], 60)
		var ax: int = a.x
		_step(sim, [_in(0, 127), _in(0, -127)], 5)
		assert_almost_eq(b.x - a.x, REST, 2, "%s: chest to chest" % [names])
		assert_eq(signi(a.x - ax), signi(a.vx * a._t.push_weight + b.vx * b._t.push_weight), "%s" % [names])


## Ultimate's edge rule: a standing, crouching, shielding, attacking or landing fighter stops at the edge ...
func test_a_shove_stops_at_the_edge() -> void:
	for stage: String in ["", "colosseum", "castle"]:
		for held: Array in [[N, S.TEETER], [_in(0, 0, 127), S.CROUCH], [_in(InputFrame.SHIELD), S.SHIELD]]:
			for way: int in [1, -1]:
				var sim := _sim([240, 240], PackedStringArray(), stage)
				var end: int = sim.stage.surface_end(0, way)
				_stand(sim, 1, end - 15 * SUB * way, S.IDLE, way)
				_stand(sim, 0, end - 45 * SUB * way, S.IDLE, way)
				var a: Fighter = sim.fighters[0]
				var b: Fighter = sim.fighters[1]
				for t in 120:
					_step(sim, [_in(0, 127 * way), held[0]])
					assert_true((b.x - a.x) * way >= REST - 1, "never inside him")
				assert_eq([b.x, b.ground, b.state], [end, 0, held[1]], "%s way %d" % [stage, way])


func test_attackers_hold_the_edge() -> void:
	var sim := _sim([345, 380], PackedStringArray(["knight", "knight"]))
	var b: Fighter = sim.fighters[1]
	b._start_attack(Moves.id_of("usmash"), 1)  # it stays where it is: only the shove moves him
	for t in 50:
		_step(sim, [_in(0, 127), N])
		assert_eq([b.state, b.ground], [S.ATTACK, 0])
	assert_eq(b.x, sim.stage.floor_right, "shoved to it, and no further")


## ... and so does one who walks, dashes or runs at the pusher, or stands and then runs at him: the push alone never
## takes him over. Both seats, both edges.
func test_running_at_the_pusher_at_the_edge() -> void:
	for names: Array in [["knight", "gladiator"], ["gladiator", "ronin"], ["ronin", "knight"]]:
		for seat: int in [0, 1]:
			for way: int in [1, -1]:
				for back: int in [60, 80, 127]:
					for wait: int in [0, 40]:
						var sim := _sim([240, 240], PackedStringArray(names))
						var end: int = sim.stage.surface_end(0, way)
						_stand(sim, 1 - seat, end - 2 * SUB * way, S.IDLE, -way)
						_stand(sim, seat, end - 40 * SUB * way, S.IDLE, way)
						for t in 150:
							var row: Array = [0, 0]
							row[seat] = _in(0, 127 * way)
							row[1 - seat] = _in(0, -back * way) if t >= wait else N
							_step(sim, row)
							if sim.fighters[0].ground < 0 or sim.fighters[1].ground < 0:
								fail_test("%s pusher in seat %d, edge %d, stick %d after %d: off on frame %d" % [names, seat, way, back, wait, t])
								break
	pass_test("nobody went over")


## A runner shoved from behind, or on his own, still runs off by his own steps.
func test_his_own_run_takes_him_off() -> void:
	for other: int in [300, 100]:
		var sim := _sim([other, 340])
		var fell := false
		for t in 60:
			_step(sim, [_in(0, 127), _in(0, 127)])
			fell = fell or sim.fighters[1].ground < 0
		assert_true(fell)


## ... a lying, dizzy or hit one goes over it, or nobody does with push_off_edge 0.
func test_who_is_shoved_off() -> void:
	for state: int in [S.KNOCKDOWN, S.DIZZY, S.HITSTUN, S.DOWN_DAMAGE]:
		for off: int in [1, 0]:
			var t := Tuning.new()
			t.push_off_edge = off
			var sim := _sim([355, 385], PackedStringArray(), "", t)
			var b: Fighter = sim.fighters[1]
			b.state = state
			b.stun = 300
			var fell := false
			for k in 90:
				_step(sim, [_in(0, 127), N])
				fell = fell or b.ground < 0
			assert_eq(fell, off == 1, "state %s, push_off_edge %d" % [S.find_key(state), off])


func test_a_teetering_fighter_shoved_inward_stands() -> void:
	var sim := _sim([300, 390])
	var b: Fighter = sim.fighters[1]
	b.state = S.TEETER
	_stand(sim, 0, 390 * SUB, S.IDLE, 1)
	b.x = 389 * SUB
	_step(sim, [N, N], 10)
	assert_eq(b.state, S.IDLE)
	assert_true(b.x < 389 * SUB)


func test_an_overlap_slides_apart_and_never_pops() -> void:
	var sim := _sim([240, 240])
	var a: Fighter = sim.fighters[0]
	var b: Fighter = sim.fighters[1]
	var gap := 0
	for t in 12:
		_step(sim, [N, N])
		assert_true(b.x - a.x <= gap + 375 and b.x - a.x >= gap, "frame %d" % t)
		gap = b.x - a.x
	assert_almost_eq(gap, REST, 2)
	assert_almost_eq(a.x + b.x, 480 * SUB, 2, "alike: a full tie sends only the lower number left")


## Every mix of 3 and 4 players on one spot ends spread out, one body apart, and still.
func test_three_and_four_on_one_spot() -> void:
	for names: Array in [["gladiator", "gladiator", "gladiator"], ["knight", "ronin", "gladiator"], ["gladiator", "gladiator", "gladiator", "gladiator"],
			["ronin", "knight", "gladiator", "knight"]]:
		for x: int in [240, 389, 91]:
			var held: Array = names.map(func(_n: String) -> int: return N)
			var sim := _sim(names.map(func(_n: String) -> int: return x), PackedStringArray(names))
			_step(sim, held, 90)
			var xs: Array = sim.fighters.map(func(f: Fighter) -> int: return f.x)
			for i in xs.size():
				assert_eq(sim.fighters[i].ground, 0)
				for j in range(i + 1, xs.size()):
					assert_true(absi(xs[i] - xs[j]) >= REST - 4, "%s at %d: %s" % [names, x, xs])
			_step(sim, held, 20)
			assert_eq(sim.fighters.map(func(f: Fighter) -> int: return f.x), xs, "still")


## Player numbers decide nothing: a pile with a little space between ends the same whoever is player 1.
func test_a_pile_does_not_depend_on_the_player_order() -> void:
	var spots := [236 * SUB, 239 * SUB, 241 * SUB, 246 * SUB]
	var want: Array = []
	for order: Array in [[0, 1, 2, 3], [3, 2, 1, 0], [1, 3, 0, 2], [2, 0, 3, 1]]:
		var sim := _sim([0, 0, 0, 0])
		for i in 4:
			_stand(sim, i, spots[order[i]])
		_step(sim, [N, N, N, N], 60)
		var xs: Array = sim.fighters.map(func(f: Fighter) -> int: return f.x)
		xs.sort()
		if want.is_empty():
			want = xs
		assert_eq(xs, want, "%s" % [order])


func test_a_chain_against_the_edge() -> void:
	var sim := _sim([300, 340, 355, 370])
	_step(sim, [_in(0, 127), N, N, N], 200)
	for i in 4:
		assert_eq(sim.fighters[i].ground, 0)
		if i > 0:
			assert_true(sim.fighters[i].x - sim.fighters[i - 1].x >= REST - 2, "link %d" % i)
	assert_eq(sim.fighters[3].x, sim.stage.floor_right)


func test_rolls_and_dodges_have_no_body() -> void:
	var sim := _sim([225, 240])
	var a: Fighter = sim.fighters[0]
	var b: Fighter = sim.fighters[1]
	_step(sim, [_in(InputFrame.SHIELD), N], 4)
	_step(sim, [_in(InputFrame.SHIELD, 127), N])
	assert_eq(a.state, S.ROLL_F)
	var bx: int = b.x
	while a.state == S.ROLL_F:
		_step(sim, [N, N])
	assert_true(a.x > b.x, "behind him")
	assert_eq(b.x, bx, "who never moved")


## The way out of the corner: a roll through a cornered fighter ends on the inside, from either seat, at either edge,
## and he keeps the edge.
func test_a_roll_out_of_the_corner() -> void:
	for who: String in ["gladiator", "ronin", "knight"]:
		for way: int in [1, -1]:
			for seat: int in [0, 1]:
				for hold: int in [N, _in(InputFrame.SHIELD)]:
					var sim := _sim([240, 240], PackedStringArray([who, who]))
					var end: int = sim.stage.surface_end(0, way)
					var f: Fighter = sim.fighters[seat]
					var g: Fighter = sim.fighters[1 - seat]
					_stand(sim, 1 - seat, end, S.IDLE, -way)
					_stand(sim, seat, end - REST * way, S.IDLE, way)
					var rolled := false
					for t in 70:
						var mine: int = _in(InputFrame.SHIELD, 127 * way if t == 4 else 0) if t < 5 else N
						_step(sim, [mine, hold] if seat == 0 else [hold, mine])
						rolled = rolled or f.state == S.ROLL_F
					assert_true(rolled)
					assert_eq([(end - f.x) * way, g.x], [REST, end], "%s, edge %d, seat %d" % [who, way, seat])


## Seats decide nothing at an edge either: 3 and 4 moving fighters, each run seated two ways.
func test_the_edge_does_not_depend_on_the_player_order() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var met := 0
	for run in 60:
		var n: int = 3 + run % 2
		var x: Array[int] = []
		var stick: Array[int] = []
		var way: int = 1 if run % 4 < 2 else -1
		for i in n:
			x.append((390 * SUB if way == 1 else 90 * SUB) - way * rng.randi_range(0, 45 * SUB))
			stick.append(_in(0, way * [127, 127, 80, 0][rng.randi_range(0, 3)]))
		var one := _sim(x.map(func(_x: int) -> int: return 0))
		var two := _sim(x.map(func(_x: int) -> int: return 0))
		for i in n:
			_stand(one, i, x[i], S.IDLE, way)
			_stand(two, n - 1 - i, x[i], S.IDLE, way)
		var back: Array = stick.duplicate()
		back.reverse()
		for t in 40:
			_step(one, stick)
			_step(two, back)
			for i in n:
				met += 1 if one.fighters[i].ground == 0 and one.fighters[i].x - one.fighters[i]._x0 != one.fighters[i].vx else 0
				if one.fighters[i].x != two.fighters[n - 1 - i].x:
					fail_test("run %d frame %d fighter %d: %d and %d" % [run, t, i, one.fighters[i].x, two.fighters[n - 1 - i].x])
					return
	assert_gt(met, 500, "they really pushed")


## A landing on top of someone, and a ledge climb that ends inside someone, slide apart without a pop.
func test_arrivals_inside_someone_slide_apart() -> void:
	for how: String in ["landing", "climb"]:
		var sim := _sim([240, 240])
		var f: Fighter = sim.fighters[0]
		var g: Fighter = sim.fighters[1]
		if how == "landing":
			f.x -= SUB
			f.y -= 20 * SUB
			f.ground = -1
			f.state = S.AIR
		else:
			_stand(sim, 1, sim.stage.floor_right - 14 * SUB, S.IDLE, 1)  # the climb ends 11 px in
			f.x = sim.stage.floor_right + Fighter.HANG_X
			f.y = sim.stage.floor_y + Fighter.HANG_Y
			f.ground = -1
			f.ledge = 1
			f.facing = -1
			f.state = S.LEDGE_HANG
			f.state_frame = 30
		var least := 1 << 30
		for t in 120:
			var gx: int = g.x
			_step(sim, [_in(0, -127) if how == "climb" and t == 1 else N, N])
			assert_true(absi(g.x - gx) <= 375, "%s: no pop, frame %d" % [how, t])
			if f.ground == 0 and f.pushes():
				least = mini(least, absi(f.x - g.x))
		assert_eq([f.ground, g.ground], [0, 0], how)
		assert_true(least < REST - 100, "%s: he did arrive inside him (%d)" % [how, least])
		assert_true(absi(f.x - g.x) >= REST - 2 and absi(f.x - g.x) < REST + 2 * SUB, "%s: beside him, %d" % [how, f.x - g.x])


## Only fighters on one surface meet; on a thin platform a shove ends at its end.
func test_thin_platforms() -> void:
	var sim := _sim([150, 170])
	StageFixture.add_thin_platforms(sim.stage)
	var b: Fighter = sim.fighters[1]
	b.ground = 1
	b.y = sim.stage.surface_y(1)
	_step(sim, [_in(0, 80), N], 20)
	assert_eq(b.x, 170 * SUB, "he walks past under him")
	var a: Fighter = sim.fighters[0]
	_stand(sim, 0, 140 * SUB)
	a.ground = 1
	a.y = b.y
	_step(sim, [_in(0, 127), N], 90)
	assert_eq([b.x, b.ground, b.state], [sim.stage.surface_end(1, 1), 1, S.TEETER])


## The kill check flew his launch with nobody near, so nobody pushes him in it.
func test_a_launch_that_kos_is_not_pushed() -> void:
	for doomed: int in [0, 1]:
		var sim := _sim([240, 242])
		for f: Fighter in sim.fighters:
			f.y -= 60 * SUB
			f.ground = -1
			f.state = S.AIR
		sim.fighters[0].state = S.TUMBLE
		sim.fighters[0].state_frame = 20
		sim.fighters[0].stun = 60
		sim.fighters[0].doomed = doomed
		_step(sim, [N, N])
		assert_eq(sim.fighters[0].x == 240 * SUB, doomed == 1)


## Rolled back on every frame of a shove, a head-on run and a fight at the edge, it ends exactly as it would have.
func test_rollback_through_pushing() -> void:
	var a := _sim([300, 330, 350], PackedStringArray(["knight", "ronin", "gladiator"]))
	var b := _sim([300, 330, 350], PackedStringArray(["knight", "ronin", "gladiator"]))
	var shoved := 0
	for t in 200:
		var row: Array = [_in(0, 127), _in(0, -127) if t < 70 else N, _in(InputFrame.JUMP if t % 50 == 0 else 0, -60)]
		_step(a, row)
		var s := b.save_state()
		_step(b, [N, _in(0, 127), _in(0, 127)], 3)
		b.load_state(s)
		_step(b, row)
		shoved += 1 if a.fighters[0].x - a.fighters[0]._x0 != a.fighters[0].vx else 0
		assert_eq(b.checksum(), a.checksum(), "frame %d" % t)
	assert_gt(shoved, 60, "they really pushed")


## The Knight's forward tilt and forward smash step in close (`close_in`): at contact the weak inner hit lands, from 20 to 23 px
## the strong one, facing either way. His up and down smash are weak at contact only.
func test_the_knight_is_weak_right_against_him() -> void:
	for c: Array in [["ftilt", 80, 110, 22], ["fsmash", 135, 185, 23], ["usmash", 120, 160, 20], ["dsmash", 95, 135, 20]]:
		for foe: String in ["gladiator", "ronin", "knight"]:
			for way: int in [1, -1]:
				for d: int in [16, c[3], 28]:
					var sim := _sim([240, 240 + d * way], PackedStringArray(["knight", foe]))
					sim.fighters[1].facing = -way
					sim.fighters[0]._start_attack(Moves.id_of(c[0]), way)
					var got := 0
					for t in 40:
						_step(sim, [N, N])
						for e in sim.events:
							if e.type == "hit" and got == 0:
								got = sim.fighters[0]._moves.get_move(Moves.id_of(c[0])).hitboxes[e.n].damage
					assert_eq(got, c[1] if d == 16 else c[2], "%s on the %s, %d px, way %d" % [c[0], foe, d, way])


## Close, but never through: whoever walks or runs at him while he steps in stays on his side, and is not carried along.
func test_nobody_passes_through_the_knights_step() -> void:
	for name: String in ["ftilt", "fsmash"]:
		for foe: String in ["gladiator", "ronin", "knight"]:
			for way: int in [1, -1]:
				for d: int in [16, 40, 70]:
					for stick: int in [0, 60, 127]:
						var sim := _sim([240, 240 + d * way], PackedStringArray(["knight", foe]))
						sim.fighters[1].facing = -way
						sim.fighters[0]._start_attack(Moves.id_of(name), way)
						var hit := false
						for t in 60:
							_step(sim, [N, _in(0, -stick * way)])
							hit = hit or sim.fighters[1].state == S.HITSTUN or sim.fighters[1].state == S.TUMBLE
							if not hit:
								assert_gt((sim.fighters[1].x - sim.fighters[0].x) * way, 0, "%s, %s from %d, stick %d, way %d, frame %d" % [name, foe, d, stick, way, t])


func test_two_knights_stepping_in_do_not_swap() -> void:
	for name: String in ["ftilt", "fsmash"]:
		var sim := _sim([240, 256], PackedStringArray(["knight", "knight"]))
		sim.fighters[1].facing = -1
		sim.fighters[0]._start_attack(Moves.id_of(name), 1)
		sim.fighters[1]._start_attack(Moves.id_of(name), -1)
		for t in 60:
			_step(sim, [N, N])
			assert_gt(sim.fighters[1].x - sim.fighters[0].x, 0, "%s, frame %d" % [name, t])


func test_no_body_in_a_hits_freeze_nor_eight_frames_after() -> void:
	var sim := _sim([240, 243])
	var b: Fighter = sim.fighters[1]
	b.state = S.HITSTUN
	b.stun = 40
	b.hitlag = 5
	for t in 5 + 7:
		_step(sim, [N, N])
		assert_eq(b.x, 243 * SUB, "frame %d" % t)
	_step(sim, [N, N], 3)
	assert_true(b.x > 243 * SUB)


## A holder and his catch have no body: the hold keeps its distance, and a third fighter walks past them.
func test_a_grab_holds_its_distance() -> void:
	var sim := _sim([200, 215, 170], PackedStringArray(["knight", "gladiator", "ronin"]))
	var a: Fighter = sim.fighters[0]
	var b: Fighter = sim.fighters[1]
	_step(sim, [_in(InputFrame.GRAB), N, N])
	for t in 30:
		if a.state == S.GRAB_HOLD:
			break
		_step(sim, [N, N, N])
	assert_eq([a.state, b.state], [S.GRAB_HOLD, S.HELD])
	var gap: int = b.x - a.x
	var ax: int = a.x
	for t in 20:
		_step(sim, [N, N, _in(0, 127)])
		if a.state == S.GRAB_HOLD:
			assert_eq(b.x - a.x, gap)
			assert_eq(a.x, ax, "nobody shoves a grab")


## The causeway's floor ends are a walk-off: a standing fighter shoved to one is held there.
func test_the_causeway() -> void:
	var sim := _sim([430, 465], PackedStringArray(), "causeway")
	_step(sim, [_in(0, 80), N], 160)
	assert_eq([sim.fighters[1].ground, sim.fighters[1].x], [0, sim.stage.floor_right])
	assert_true(sim.fighters[1].x - sim.fighters[0].x >= REST - 1)


## A fighter who falls onto another slides off him, slowly, and never into the stage.
func test_the_air_push_is_soft() -> void:
	for on: int in [1, 0]:
		var t := Tuning.new()
		t.push_air = on
		var sim := _sim([240, 242], PackedStringArray(), "", t)
		var a: Fighter = sim.fighters[0]
		a.y -= 30 * SUB
		a.ground = -1
		a.state = S.AIR
		var ax: int = a.x
		var bx: int = sim.fighters[1].x
		_step(sim, [N, N])
		assert_eq([a.x - ax, sim.fighters[1].x - bx], [-321, 80] if on == 1 else [0, 0])
	var sim := _sim([240, 0])
	_stand(sim, 0, sim.stage.floor_right + 9 * SUB)
	_stand(sim, 1, sim.stage.floor_right + 11 * SUB)
	for f: Fighter in sim.fighters:
		f.ground = -1
		f.state = S.AIR
		f.y += 20 * SUB
	_step(sim, [N, N], 5)
	assert_true(sim.fighters[0].x >= sim.stage.floor_right + Fighter.HALF_W, "beside the platform, not in it")


func test_off_switches() -> void:
	for key: StringName in [&"push_speed", &"body"]:
		var t := Tuning.new()
		if key == &"body":
			t.push_front = 0
			t.push_back = 0
		else:
			t.push_speed = 0
		var sim := _sim([200, 240], PackedStringArray(), "", t)
		_step(sim, [_in(0, 100), N], 100)
		assert_eq(sim.fighters[1].x, 240 * SUB, key)
		assert_true(sim.fighters[0].x > sim.fighters[1].x, key)


## A long body, for the beasts to come: 20 px in front, 6 px behind.
func test_a_body_may_be_longer_in_front() -> void:
	var t := Tuning.new()
	t.push_front = 20
	t.push_back = 6
	for case: Array in [[1, -1, 40], [1, 1, 26], [-1, 1, 12]]:
		var sim := _sim([240, 240], PackedStringArray(), "", t)
		sim.fighters[1].x += SUB
		sim.fighters[0].facing = case[0]
		sim.fighters[1].facing = case[1]
		_step(sim, [N, N], 60)
		assert_almost_eq(sim.fighters[1].x - sim.fighters[0].x, int(case[2]) * SUB, 2, "%s" % [case])
