extends GutTest
## The Shinobi (content/moves/kusarigama.json): his file, the reach of his smashes, the longest there
## is, and that they kill last or level with the last (the owner, 23 and 25 Dec 2026).

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const OTHERS: PackedStringArray = ["chief", "gladiator", "huscarl", "knight", "monk", "ronin"]
const ROSTER: PackedStringArray = ["celtic_champion", "chief", "huscarl", "jaguar", "knight", "medjay", "monk"]
const LEVEL := 8  # %: this near is level
const SMASHES := {"fsmash": InputFrame.C_RIGHT, "usmash": InputFrame.C_UP, "dsmash": InputFrame.C_DOWN}  # the right stick


func _sim(who: String, gap: int, percent := 0, at := 240) -> Sim:
	var sim := Sim.new(2, 1, 2, Tuning.from_file(), null, PackedStringArray([who, "gladiator"]))
	sim.start_left = 0
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = (at + i * gap) * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.invincibility = 0
		f.facing = 1 if i == 0 and gap > 0 else -1
	sim.fighters[0].facing = 1
	sim.fighters[1].percent = percent * 1000
	return sim


## The smash held `hold` frames; the foe does nothing. [his damage, the strongest launch, whether it threw him out: up or to a side, not a fall
## beside the stage, for this foe never tries to come back]
func _blow(who: String, smash: String, gap: int, percent: int, hold: int, at := 240, frames := 260) -> Array:
	var sim := _sim(who, gap, percent, at)
	var foe: Fighter = sim.fighters[1]
	var me: Fighter = sim.fighters[0]
	var launch := 0
	var last := 0
	for k in frames:
		sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SMASH, 0, 0, SMASHES[smash]) if k == 0 or (k < hold + 30 and me.charge < hold) else N, N]))
		if foe.lives < 2:
			return [0, launch, last < sim.stage.floor_y + 60 * SUB]
		last = foe.y
		launch = maxi(launch, foe.kb_speed)
	return [foe.percent / 1000 - percent, launch, false]


func test_his_file_is_good_and_he_is_in_the_game() -> void:
	assert_eq(Moves.from_file("res://content/moves/kusarigama.json").errors, PackedStringArray())
	assert_false(Sim.fighter_def("shinobi").is_empty())
	assert_true(Sim.fighter_list().has("shinobi"))


func _reach(who: String, smash: String) -> Vector3i:  # ahead, up, behind: the edge of the hit boxes, px
	var m := Moves.from_file(Sim.MOVES_DIR + Sim.fighter_def(who).moves + ".json")
	var out := Vector3i.ZERO
	for h: Moves.Hitbox in m.get_move(m.names.find(smash)).hitboxes:
		out = Vector3i(maxi(out.x, maxi(h.x, h.x2) + h.r), maxi(out.y, h.r - mini(h.y, h.y2)), maxi(out.z, h.r - mini(h.x, h.x2)))
	return out


func test_his_smashes_reach_farthest_of_all() -> void:
	assert_gte(_reach("shinobi", "fsmash").x, 79)
	assert_gte(_reach("shinobi", "usmash").y, 100)
	assert_gte(mini(_reach("shinobi", "dsmash").x, _reach("shinobi", "dsmash").z), 68)
	for who in OTHERS:
		assert_gt(_reach("shinobi", "fsmash").x, _reach(who, "fsmash").x, who)
		assert_gt(_reach("shinobi", "usmash").y, _reach(who, "usmash").y, who)
		assert_gt(_reach("shinobi", "dsmash").x, _reach(who, "dsmash").x, who)
		assert_gt(_reach("shinobi", "dsmash").z, _reach(who, "dsmash").z, who)


func test_each_blow_lands_near_and_far() -> void:
	for c: Array in [["fsmash", 20], ["fsmash", 60], ["fsmash", 90], ["usmash", 14], ["dsmash", 30], ["dsmash", 72], ["dsmash", -30], ["dsmash", -70]]:
		assert_gt(int(_blow("shinobi", c[0], c[1], 0, 0, 240, 70)[0]), 0, "%s at %d px" % c)


## The lowest percent at which it takes the Gladiator's life, from the place where it launches him hardest; 400: never.
func _kills(who: String, smash: String, hold: int, at: int) -> int:
	var best := [0, 0]
	for gap: int in ([14, 22, 30, 38, 46, 56, 68, 80] if smash == "fsmash" else [10, 16, 24, 34, 48, 62, -12, -20, -30, -44, -60]):
		var got: int = _blow(who, smash, gap, 100, hold, at, 75 + hold)[1]
		if got > best[0]:
			best = [got, gap]
	var lo := 0
	var hi := 400
	while hi - lo > 3:
		var mid := (lo + hi) / 2
		if _blow(who, smash, best[1], mid, hold, at)[2]:
			hi = mid
		else:
			lo = mid
	return hi


func test_his_smashes_kill_last_or_level_with_the_last() -> void:
	for c: Array in [["fsmash", 0, 240], ["fsmash", 60, 240], ["fsmash", 0, 330], ["dsmash", 0, 330], ["usmash", 0, 240], ["usmash", 60, 240], ["dsmash", 0, 240], ["dsmash", 60, 240]]:
		var his: int = _kills("shinobi", c[0], c[1], c[2])
		var last := 0
		var line := "%s held %d at x %d: he %d" % [c[0], c[1], c[2], his]
		for who in ROSTER:
			var other: int = _kills(who, c[0], c[1], c[2])
			line += ", %s %d" % [who, other]
			if c[0] != "usmash" or who != "jaguar":  # his full hit goes over one who stands
				last = maxi(last, other)
		gut.p(line)
		assert_gte(his, last - LEVEL, line)


# --- his specials ---

func _in(b: int, x := 0, y := 0) -> int:
	return InputFrame.pack(b, x, y)


func _step(sim: Sim, mine: int, frames: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in frames:
		sim.step(PackedInt32Array([mine, N]))
		out.append_array(sim.events)
	return out


func _of(seen: Array[Dictionary], what: String) -> Array[Dictionary]:
	return seen.filter(func(e: Dictionary) -> bool: return e.type == what)


const SP := InputFrame.SPECIAL


func test_the_sickle_catches_and_sends_him_up() -> void:
	for gap: int in [40, 60, 70]:
		var sim := _sim("shinobi", gap)
		var seen := _step(sim, _in(SP, 100), 2)
		seen.append_array(_step(sim, N, 70))
		var thrown := _of(seen, "throw")
		assert_eq(thrown.size(), 1, "from %d px" % gap)
		if thrown.size() == 1:
			assert_between(int(thrown[0].angle), 7000, 9000, "up")
	var far := _sim("shinobi", 120)
	var none := _step(far, _in(SP, 100), 2)
	none.append_array(_step(far, N, 80))
	assert_eq(_of(none, "throw").size() + _of(none, "hit").size(), 0, "out of its reach")
	assert_eq(far.fighters[0].state, S.IDLE)


func test_the_sickle_catches_a_foe_in_the_air() -> void:
	for gap: int in [40, 60, 70]:
		for under: int in [0, 15]:  # how far under him the foe is
			var sim := _sim("shinobi", gap)
			for i in 2:
				var f: Fighter = sim.fighters[i]
				f.y -= (110 - i * under) * SUB
				f.ground = -1
				f.state = S.AIR
			var seen := _step(sim, _in(SP, 100), 2)
			seen.append_array(_step(sim, N, 70))
			assert_eq(_of(seen, "throw").size(), 1, "from %d px, %d under him" % [gap, under])


func _teleport(x: int, y: int, facing: int, up: int, at: int, floor_i := -1) -> Array:  # [the sim, how far he went, px]
	var sim := _sim("shinobi", 300, 0, 120)
	var me: Fighter = sim.fighters[0]
	me.x = at * SUB
	me.facing = facing
	if floor_i < 0:
		me.y = sim.stage.floor_y - up * SUB
		me.ground = -1
		me.state = S.AIR
	_step(sim, _in(SP, 0, -100), 2)
	_step(sim, _in(0, x, y), 11)
	var from := Vector2i(me.x, me.y)
	_step(sim, _in(0, x, y), 17)
	return [sim, Vector2(Vector2i(me.x, me.y) - from) / SUB]


func test_the_teleport_goes_the_sticks_way_equally_far() -> void:
	for way: Vector2i in [Vector2i(0, 0), Vector2i(0, -100), Vector2i(100, 0), Vector2i(-100, 0), Vector2i(80, -80), Vector2i(-80, -80)]:
		var got: Array = _teleport(way.x, way.y, 1, 60, 240)
		assert_almost_eq(got[1].length(), 118.0, 6.0, str(way))
		if way != Vector2i.ZERO:
			assert_almost_eq(Vector2(way).angle_to(got[1]), 0.0, 0.1, str(way))
		assert_eq(got[0].fighters[0].move, got[0].fighters[0]._moves.names.find("uspecial_air"))


func test_the_teleport_never_ends_inside_the_stage() -> void:
	for x in range(20, 470, 15):
		for up in [2, 40, 90]:
			for way: Vector2i in [Vector2i(0, 100), Vector2i(90, 60), Vector2i(-90, 60)]:
				var sim: Sim = _teleport(way.x, way.y, 1, up, x)[0]
				var me: Fighter = sim.fighters[0]
				var st: Stage = sim.stage
				assert_false(me.x > st.floor_left and me.x < st.floor_right and me.y > st.floor_y and me.y - Fighter.HEIGHT < st.floor_bottom,
					"from %d, %d over the floor, %s" % [x, up, way])
	for x in [Vector2i(100, 0), Vector2i(100, 100), Vector2i(-100, 100)]:
		var sim: Sim = _teleport(x.x, x.y, 1, 0, 240, 0)[0]
		assert_lt(sim.fighters[0].y, sim.stage.floor_y + 1, "from the floor never into it")


func test_after_the_teleport_he_is_helpless() -> void:
	var sim: Sim = _teleport(0, -100, 1, 60, 240)[0]
	_step(sim, N, 18)
	assert_eq(sim.fighters[0].state, S.HELPLESS)


func _bomb(x: int, y: int, gap := 300, at := 200) -> Array:  # [its places px from him, the events]
	var sim := _sim("shinobi", gap, 0, at)
	if gap == 300:  # out of its way
		sim.fighters[1].x = 500 * SUB
		sim.fighters[1].y -= 200 * SUB
	var me: Fighter = sim.fighters[0]
	var seen: Array[Dictionary] = []
	var way: Array[Vector2i] = []
	var from: int = me.x
	for k in 130:
		seen.append_array(_step(sim, _in(SP if k < 2 else 0, 0 if k < 2 else x, 100 if k < 2 else y) if k < 16 else N, 1))
		if me.shot != 0 and me._moves.names[me.shot] == "pot":
			way.append(Vector2i(me.shot_x - from, me.shot_y - sim.stage.floor_y) / SUB)
	return [way, seen]


func test_the_bomb_flies_where_the_stick_points_bounces_and_rolls() -> void:
	var ends := {}
	for aim: String in ["ahead", "back", "up", "down", "none"]:
		var stick: Vector2i = {"ahead": Vector2i(100, 0), "back": Vector2i(-100, 0), "up": Vector2i(0, -100), "down": Vector2i(0, 100), "none": Vector2i.ZERO}[aim]
		var got: Array = _bomb(stick.x, stick.y, 300, 340 if aim == "back" else 140)  # room on the floor for the whole way
		var way: Array = got[0]
		ends[aim] = way[-1].x
		assert_between(_of(got[1], "bomb_bounce").size(), 2, 4, aim)
		assert_eq(_of(got[1], "bomb_burst").size(), 1, aim)
		assert_almost_eq(way[-1].y, -4, 1, aim + ": it lies on the floor in the end")
		assert_lte(absi(way[-1].x - way[-2].x), 2, aim + ": and rolls slowly")
		if aim == "up":
			assert_lt(way.map(func(p: Vector2i) -> int: return p.y).min(), -75)
	assert_gt(ends.ahead, 180, "a third farther (the owner, 23 Dec 2026: a little too short)")
	assert_lt(ends.back, -190)
	assert_eq(ends.down, ends.none)


## The speed it leaves his hand with, facing `side`, off the ground or on it.
func _thrown(stick: Vector2i, air := false, side := 1) -> Vector2i:
	var sim := _sim("shinobi", 300, 0, 240)
	var me: Fighter = sim.fighters[0]
	sim.fighters[1].y -= 200 * SUB
	me.facing = side
	if air:
		me.y -= 120 * SUB
		me.ground = -1
		me.state = S.AIR
	_step(sim, _in(SP, 0, 100), 2)
	for k in 20:
		if me.shot != 0:
			break
		_step(sim, _in(0, stick.x * side, stick.y) if k >= 5 else N, 1)  # aimed once the first frames are over: a push back in them turns him round
	assert_ne(me.shot, 0, "it was thrown")
	return Vector2i(me.hook_x * side, me.hook_y)


func test_the_bomb_goes_at_the_angle_of_the_stick() -> void:
	for air: bool in [false, true]:
		for side: int in [1, -1]:
			var said := "air %s, side %d" % [air, side]
			var ahead := _thrown(Vector2i(127, 0), air, side)
			var up := _thrown(Vector2i(0, -127), air, side)
			for c: Array in [[Vector2i(127, 0), 0], [Vector2i(-127, 0), 1], [Vector2i(0, -127), 2], [Vector2i(0, 127), 3],
					[Vector2i(123, -30), 0], [Vector2i(30, -123), 2], [Vector2i(-30, 123), 3]]:  # a thumb is never exact
				assert_eq(_thrown(c[0], air, side), _move("pot").throws[c[1]] + Vector2i(0, _move("pot").bomb[0]), "straight, %s: %s" % [c[0], said])
			var steep := 0.0
			for lean: Vector2i in [Vector2i(127, 0), Vector2i(117, -48), Vector2i(127, -127), Vector2i(48, -117), Vector2i(0, -127)]:  # the d-pad's corner too
				var to := _thrown(lean, air, side)
				var angle := atan2(-to.y, to.x)
				assert_gt(angle, steep, "steeper the higher he aims: %s, %s" % [lean, said])
				steep = angle
			assert_eq(_thrown(Vector2i(127, -127), air, side), (ahead + up) / 2, "the corner: half way, " + said)
			assert_lt(_thrown(Vector2i(-127, -127), air, side).x, -300, "up and back, " + said)
			assert_gt(_thrown(Vector2i(127, 127), air, side).y, ahead.y, "down and ahead is flatter, " + said)
			assert_eq(_thrown(Vector2i(0, 127), air, side), _thrown(Vector2i.ZERO, air, side), "a stick left down is no aim, " + said)


func test_the_bomb_goes_off_on_a_foe_and_there_is_one() -> void:
	var got: Array = _bomb(100, 0, 70)
	assert_eq(_of(got[1], "bomb_burst").size(), 1)
	assert_eq(_of(got[1], "hit").size(), 1)
	assert_lt(got[0].size(), 60, "at his touch, not at the end of its fuse")
	assert_eq(_of(got[1], "shot_hit").size(), 0, "the blast is seen to its end")
	var sim := _sim("shinobi", 300)
	_step(sim, _in(SP, 0, 100), 2)
	_step(sim, N, 45)
	assert_ne(sim.fighters[0].shot, 0)
	_step(sim, _in(SP, 0, 100), 2)
	assert_ne(sim.fighters[0].state, S.SPECIAL, "one bomb at a time")


func test_a_bomb_that_rolls_slowly_off_the_edge_falls_beside_the_stage() -> void:
	for side: int in [1, -1]:
		for back in range(140, 201, 10):  # so far before the edge he throws it
			var sim := _sim("shinobi", -200, 0, 400)
			var me: Fighter = sim.fighters[0]
			var st: Stage = sim.stage
			sim.fighters[1].y -= 200 * SUB
			me.facing = side
			me.x = (st.floor_right if side > 0 else st.floor_left) - side * back * SUB
			_step(sim, _in(SP, 0, 100), 2)
			var last := 0
			var most := 0
			for k in 110:
				_step(sim, _in(0, 100 * side) if k < 15 else N, 1)
				if me.shot != 0 and me._moves.names[me.shot] == "pot" and me.shot_left > 0:
					if last != 0:
						most = maxi(most, absi(me.shot_y - last))
					last = me.shot_y
			assert_gt(last, 0, "it was thrown")
			assert_lt(most, 7 * SUB, "no jump under the stage, %d px before the edge, side %d" % [back, side])


func test_the_bomb_falls_over_the_edge_and_stays_out_of_the_stage() -> void:
	var sim := _sim("shinobi", -200, 0, 400)
	var me: Fighter = sim.fighters[0]
	var st: Stage = sim.stage
	me.x = st.floor_right - 20 * SUB
	_step(sim, _in(SP, 0, 100), 2)
	var fell := false
	for k in 110:
		_step(sim, _in(0, 100) if k < 15 else N, 1)
		if me.shot != 0 and me._moves.names[me.shot] == "pot":
			fell = fell or me.shot_y > st.floor_y
			assert_false(me.shot_x > st.floor_left and me.shot_x < st.floor_right and me.shot_y > st.floor_y and me.shot_y < st.floor_bottom, "inside the stage")
	assert_true(fell)


# --- his ball strikes along its whole way (the owner, 23 Dec 2026) ---

func _move(name: String) -> Moves.Move:
	var m := Moves.from_file("res://content/moves/kusarigama.json")
	return m.get_move(m.names.find(name))


## Out, at the end and back (in the air as long as its fire burns, in a smash from where the ball no longer
## comes from another place after a charge, chain.json "release"): no frame between without the ball's area, a little larger than the ball (3), and nothing
## but the ball: "make the hitbox smaller and make the chain not hit, only follow the ball" (the owner, 23 Dec 2026).
func test_only_the_ball_strikes_on_every_frame_of_its_way() -> void:
	for c: Array in [["jab3", 5, 16], ["ftilt", 8, 22], ["fsmash", 16, 41], ["usmash", 11, 34], ["dsmash", 8, 41], ["fair", 9, 16], ["bair", 8, 15], ["uair", 7, 13], ["dair", 13, 16], ["nair", 5, 16], ["nspecial", 16, 81], ["nspecial_air", 16, 81]]:
		var mv := _move(c[0])
		for aim: int in ([0, 1, 2] if c[0] in ["fair", "bair"] else [-1]):
			var ball := mv.hitboxes.filter(func(h: Moves.Hitbox) -> bool: return h.aim == aim)
			var most: int = ball.map(func(h: Moves.Hitbox) -> int: return h.damage).max()
			var first: Array = ball.filter(func(h: Moves.Hitbox) -> bool: return h.first == c[1])
			assert_true(first.all(func(h: Moves.Hitbox) -> bool: return h.damage * 100 >= most * 90), c[0] + ": the way out is the full blow from its first frame")
			for t in range(c[1], int(c[2]) + 1):
				var out := mv.hitboxes.filter(func(h: Moves.Hitbox) -> bool: return h.first <= t and h.last >= t and h.aim == aim)
				assert_false(out.is_empty(), "%s frame %d, aim %d" % [c[0], t, aim])
				for h: Moves.Hitbox in out:
					assert_eq(h.r, 4, "%s frame %d" % [c[0], t])


## Both in the air, the foe comes in `at` px from him on the blow's frame `from`. [the frame that struck him, the damage, how often]
func _air_blow(stick: int, at: Vector2i, from := 0, fall := 0) -> Array:
	var sim := _sim("shinobi", 300)
	var me: Fighter = sim.fighters[0]
	var foe: Fighter = sim.fighters[1]
	for f: Fighter in [me, foe]:
		f.y = sim.stage.floor_y - 150 * SUB
		f.ground = -1
		f.state = S.AIR
	var got := [-1, 0, 0]
	for k in 40:
		var t: int = me.state_frame + 1 if me.state == S.AIR_ATTACK else 0
		if t <= from:
			foe.x = me.x + at.x * SUB
			foe.y = me.y + at.y * SUB - (from - t) * fall
			foe.vx = 0
			foe.vy = fall
			if t < from:
				foe.x += 200 * SUB
		sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SMASH, 0, 0, stick) if k < 2 else N, N]))
		for e: Dictionary in sim.events:
			if e.type == "hit":
				got = [me.state_frame if got[0] < 0 else got[0], maxi(got[1], foe.percent), got[2] + 1]
	return got


## "Kinda under him, it skips him": his feet, a foe's head just under them, at rest and falling.
func test_the_forward_air_strikes_one_right_under_the_balls_way() -> void:
	for c: Array in [[Vector2i(6, 36), 9], [Vector2i(20, 38), 10], [Vector2i(40, 32), 10], [Vector2i(62, 0), 11], [Vector2i(66, 8), 12]]:
		for fall: int in [0, 1200]:
			var got: Array = _air_blow(InputFrame.C_RIGHT, c[0], c[1], fall)
			assert_eq(got[2], 1, "%s, falling %d: once" % [c[0], fall])
			assert_between(int(got[0]), int(c[1]), int(c[1]) + 1, "%s, falling %d" % [c[0], fall])


## A weak ball on its way out struck him first and took the full blow from him.
func test_the_forward_smash_strikes_fully_from_near_to_far() -> void:
	for gap: int in [50, 60, 70, 80]:  # nearer the ball flies over his head and strikes on its way back
		var sim := _sim("shinobi", gap)
		var hits := []
		for k in 60:
			sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT) if k == 0 else N, N]))
			hits.append_array(_of(sim.events, "hit"))
		assert_eq(hits.size(), 1, "%d px" % gap)
		assert_between(sim.fighters[1].percent, 16000, 18000, "14 %%, 1.2 times between two: %d px" % gap)


func test_a_foe_who_comes_in_on_the_way_back_is_struck_more_weakly() -> void:
	var out: Array = _air_blow(InputFrame.C_RIGHT, Vector2i(62, -6), 12)
	var back: Array = _air_blow(InputFrame.C_RIGHT, Vector2i(48, -10), 16)
	assert_eq([out[2], back[2]], [1, 1])
	assert_gt(int(back[0]), 14)
	assert_between(float(back[1]) / maxf(float(out[1]), 1.0), 0.6, 0.8)

## He starts his up special `up` px over a foe who stands `aside` px beside the place under him, or hangs in the air.
func _over(up: int, aside := 0, high := 0, percent := 0) -> Sim:
	var sim := _sim("shinobi", 0, percent)
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.y -= (high + (up if i == 0 else 0)) * SUB
		if f.y < sim.stage.floor_y:
			f.ground = -1
			f.state = S.AIR
	sim.fighters[1].x += aside * SUB
	return sim


func test_the_teleport_catches_one_right_under_him_strikes_four_times_and_sends_him_up() -> void:
	for up: int in [30, 45, 55]:
		for high: int in [0, 60]:
			var what := "%d px over him, %d over the floor" % [up, high]
			var sim := _over(up, 0, high)
			var seen := _step(sim, _in(SP, 0, -100), 2)
			seen.append_array(_step(sim, _in(0, 0, -100), 36))
			assert_eq(_of(seen, "pummel").size(), 4, what)
			var thrown := _of(seen, "throw")
			assert_eq(thrown.size(), 1, what)
			if thrown.size() == 1:
				assert_almost_eq(int(thrown[0].angle), 9000, 300, what)
			assert_almost_eq(sim.fighters[1].percent, 12000, 300, "10 %, 12 between two: " + what)
			assert_lt(sim.fighters[1].y, sim.stage.floor_y - high * SUB, what)


func test_the_teleport_catches_nobody_beside_over_or_far_under_him_nor_a_shield() -> void:
	for at: Array in [[45, 40], [45, -40], [0, 0], [-45, 0], [100, 0]]:
		var sim := _over(at[0], at[1], 60)
		var seen := _step(sim, _in(SP, 0, -100), 2)
		seen.append_array(_step(sim, _in(0, 0, -100), 40))
		assert_eq(_of(seen, "grab").size() + _of(seen, "damage").size(), 0, str(at))
	var sim := _over(45)
	for k in 40:
		sim.step(PackedInt32Array([_in(SP, 0, -100) if k > 1 and k < 4 else N, _in(InputFrame.SHIELD)]))
		assert_ne(sim.fighters[1].state, S.HELD, "a shield")


## With a catch he comes as far as without, is helpless after it, and the foe can act before he can.
func test_after_the_catch_the_teleport_is_the_same() -> void:
	var sim := _over(45)
	var me: Fighter = sim.fighters[0]
	var foe: Fighter = sim.fighters[1]
	_step(sim, _in(SP, 0, -100), 2)
	var from := Vector2i.ZERO
	var free := -1
	for k in 110:
		_step(sim, _in(0, 0, -100) if k < 60 else N, 1)
		if me.state == S.SPECIAL and me.state_frame == 27:
			from = Vector2i(me.x, me.y)
		if me.state == S.SPECIAL and me.state_frame == 44:
			assert_almost_eq((Vector2(Vector2i(me.x, me.y) - from) / SUB).length(), 118.0, 6.0)
		if me.state == S.SPECIAL and me.state_frame == 57:
			free = k
		if free == k - 2 and free >= 0:
			assert_eq(me.state, S.HELPLESS)
			assert_true(foe.stun <= 25, "%d frames left" % foe.stun)
	assert_ne(free, -1)


func test_struck_while_he_holds_him_he_lets_go() -> void:
	var sim := Sim.new(3, 1, 3, Tuning.from_file(), null, PackedStringArray(["shinobi", "gladiator", "knight"]))
	sim.start_left = 0
	for i in 3:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = (240 + (70 if i == 2 else 0)) * SUB
		f.y = sim.stage.floor_y - (45 * SUB if i == 0 else 0)
		f.ground = -1 if i == 0 else 0
		f.state = S.AIR if i == 0 else S.IDLE
		f.invincibility = 0
	var me: Fighter = sim.fighters[0]
	for k in 12:
		sim.step(PackedInt32Array([_in(SP, 0, -100) if k < 2 else N, N, N]))
	assert_eq(sim.fighters[1].state, S.HELD)
	me.take_hit(90000, 4500, 3, 1, 0)
	sim.step(PackedInt32Array([N, N, N]))
	assert_ne(sim.fighters[1].state, S.HELD)
	assert_eq([me.partner, sim.fighters[1].partner], [0, 0])


## Under the stage's end, close to the bottom line: nobody is carried down.
func test_the_catch_takes_nobody_lower() -> void:
	var sim := _over(25)
	for i in 2:
		sim.fighters[i].x = (sim.stage.floor_left / SUB - 60) * SUB
		sim.fighters[i].y = sim.stage.blast_bottom - (30 if i == 0 else 5) * SUB
		sim.fighters[i].ground = -1
		sim.fighters[i].state = S.AIR
	sim.fighters[1].vy = -40
	var held := 0
	for k in 28:
		_step(sim, _in(SP, 0, -100) if k < 2 else N, 1)
		held += int(sim.fighters[1].state == S.HELD)
		if held > 1:
			assert_lte(sim.fighters[1].y, sim.stage.blast_bottom)
	assert_gt(held, 15)


func test_rollback_at_every_frame_of_the_catch() -> void:
	for blow in 2:
		var sim := _over(45)
		var script: Array[PackedInt32Array] = []
		var states: Array[PackedInt64Array] = []
		var sums := PackedInt64Array()
		for k in 110:
			script.append(PackedInt32Array([_in(SP, 0, -127) if k < 2 else _in(0, 127 if k % 40 < 20 else -127, -60), _in(InputFrame.JUMP | InputFrame.ATTACK) if blow == 1 and k % 9 == 0 else N]))
			states.append(sim.save_state())
			sim.step(script[k])
			sums.append(sim.checksum())
		for at in 80:
			sim.load_state(states[at])
			for k in range(at, at + 30):
				sim.step(script[k])
			if sim.checksum() != sums[at + 29]:
				fail_test("differs after going back to %d" % at)
				return
	pass_test("same")


func test_the_cpu_swings_the_long_smash_from_afar_at_a_worn_foe() -> void:
	for c: Array in [[60, 90, true], [60, 40, false], [100, 90, false]]:
		var swung := 0
		for at in 100:
			var sim := _sim("shinobi", c[0], c[1])
			var press: int = Bot._use_special(sim.fighters[0], sim.fighters[1], c[0], 0, 200, at, true, sim.frame)
			swung += int(press != -1 and InputFrame.held(press, InputFrame.SMASH))
		assert_eq(swung > 0, c[2], "%d px, %d %%" % [c[0], c[1]])
