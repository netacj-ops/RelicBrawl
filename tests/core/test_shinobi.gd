extends GutTest
## The Shinobi (content/moves/kusarigama.json), not in the game yet: his file, the reach of his smashes, the longest there
## is, and that they kill later than everybody's (the owner, 23 Dec 2026).

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const OTHERS: PackedStringArray = ["chief", "gladiator", "huscarl", "knight", "monk", "ronin"]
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


func test_his_file_is_good_and_he_is_not_in_the_game_yet() -> void:
	assert_eq(Moves.from_file("res://content/moves/kusarigama.json").errors, PackedStringArray())
	assert_false(Sim.fighter_def("shinobi").is_empty())
	assert_false(Sim.fighter_list().has("shinobi"), "a draft: nobody can pick him")


func _reach(who: String, smash: String) -> Vector3i:  # ahead, up, behind: the edge of the hit boxes, px
	var m := Moves.from_file(Sim.MOVES_DIR + Sim.fighter_def(who).moves + ".json")
	var out := Vector3i.ZERO
	for h: Moves.Hitbox in m.get_move(m.names.find(smash)).hitboxes:
		out = Vector3i(maxi(out.x, maxi(h.x, h.x2) + h.r), maxi(out.y, h.r - mini(h.y, h.y2)), maxi(out.z, h.r - mini(h.x, h.x2)))
	return out


func test_his_smashes_reach_farthest_of_all() -> void:
	assert_gte(_reach("shinobi", "fsmash").x, 82)
	assert_gte(_reach("shinobi", "usmash").y, 104)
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


func test_his_smashes_kill_latest_of_all() -> void:
	for c: Array in [["fsmash", 0, 240], ["fsmash", 60, 240], ["fsmash", 0, 330], ["dsmash", 0, 330], ["usmash", 0, 240], ["usmash", 60, 240], ["dsmash", 0, 240], ["dsmash", 60, 240]]:
		var his: int = _kills("shinobi", c[0], c[1], c[2])
		var line := "%s held %d at x %d: he %d" % [c[0], c[1], c[2], his]
		for who in OTHERS:
			var other: int = _kills(who, c[0], c[1], c[2])
			line += ", %s %d" % [who, other]
			assert_gt(his, other, "%s, held %d, x %d: %s" % [c[0], c[1], c[2], who])
		gut.p(line)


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
		var got: Array = _bomb(stick.x, stick.y, 300, 340 if aim == "back" else 200)  # room behind him on the floor
		var way: Array = got[0]
		ends[aim] = way[-1].x
		assert_between(_of(got[1], "bomb_bounce").size(), 2, 4, aim)
		assert_eq(_of(got[1], "bomb_burst").size(), 1, aim)
		assert_almost_eq(way[-1].y, -4, 1, aim + ": it lies on the floor in the end")
		assert_lte(absi(way[-1].x - way[-2].x), 2, aim + ": and rolls slowly")
		if aim == "up":
			assert_lt(way.map(func(p: Vector2i) -> int: return p.y).min(), -60)
	assert_gt(ends.ahead, ends.none + 40)
	assert_lt(ends.back, -60)
	assert_eq(ends.down, ends.none)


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
		for back in range(90, 151, 10):  # so far before the edge he throws it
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
