extends GutTest
## The Immortal (content/moves/sabre_shield.json): Unbroken, Damascus, the Royal Hunt, New Moon, the Rim Vault, and that his jab holds.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL
const AT := InputFrame.ATTACK
const WHO := "immortal"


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


func _hits(seen: Array[Dictionary]) -> Array[Dictionary]:
	return seen.filter(func(e: Dictionary) -> bool: return e.type == "hit" and e.attacker == 0)


func _had(seen: Array[Dictionary], what: String) -> bool:
	return seen.any(func(e: Dictionary) -> bool: return e.type == what)


func _doing(f: Fighter) -> String:
	return f._moves.names[f.move] if f.move >= 0 else ""


func test_his_file_is_good() -> void:
	assert_eq(Moves.from_file("res://content/moves/sabre_shield.json").errors, PackedStringArray())
	assert_eq(_sim().fighters[0]._t.weight, 112)


## A guard and a `rest` would count in the same number: the loader says so.
func test_a_guard_and_a_rest_do_not_go_together() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/moves/sabre_shield.json"))
	data.specials.nspecial["rest"] = 40
	assert_false(Moves.from_dict(data).errors.is_empty())


func test_every_blow_of_the_jab_strikes_every_foe() -> void:
	for foe: String in Sim.fighter_list():
		for gap: int in [16, 22, 30]:
			var sim := _sim(gap, foe)
			var got := {}
			for n in 90:
				for e in _hits(_step(sim, _in(AT) if n % 3 == 0 and n < 45 else N, 1)):
					got[sim.fighters[0]._moves.names[e.move]] = e.damage
			assert_true(got.has("jab1") and got.has("jab2") and got.has("jab3"), "%s from %d px: %s" % [foe, gap, got.keys()])


func test_the_ram_and_the_lid_both_strike() -> void:
	for foe: String in Sim.fighter_list():
		var sim := _sim(75, foe)
		_step(sim, _in(0, 127), 12)
		var seen := _step(sim, _in(AT, 127), 1) + _step(sim, N, 40)
		assert_eq(_hits(seen).size(), 2, foe)


## The dash attack's shield takes one light blow from the front, for half, and goes on; his next sabre blow is harder.
func test_unbroken() -> void:
	var sim := _sim(34)
	var f: Fighter = sim.fighters[0]
	_step(sim, N, 1, _in(AT))
	f._start_special(f._moves.names.find("dspecial"))
	f.state_frame = 3
	var seen: Array[Dictionary] = []
	for n in 12:
		seen.append_array(_step(sim, N, 1))
		if _had(seen, "unbroken"):
			break
	assert_true(_had(seen, "unbroken"), "the shield takes the jab")
	assert_eq(_doing(f), "dspecial", "and he goes on")
	assert_between(f.percent, 1, 2500, "for half of it")
	assert_gt(f.resting, 0)
	assert_false(f.guarding(), "one blow in each move")


func test_unbroken_covers_neither_his_back_nor_a_heavy_blow() -> void:
	for behind: bool in [true, false]:
		var sim := _sim(30)
		var f: Fighter = sim.fighters[0]
		if behind:
			f.facing = -1
			_step(sim, N, 1, _in(AT))
		else:
			_step(sim, N, 40, _in(InputFrame.SMASH, 0, 0))
			_step(sim, N, 1, _in(InputFrame.SMASH, -127, 0))
		var seen: Array[Dictionary] = []
		for n in 90:
			if f.state != S.HITSTUN and f.state != S.TUMBLE and f.hitlag == 0:
				f._start_special(f._moves.names.find("dspecial"))
				f.state_frame = 5
			seen.append_array(_step(sim, N, 1))
			if f.percent > 0:
				break
		assert_gt(f.percent, 0)
		assert_false(_had(seen, "unbroken"), "behind" if behind else "heavy")


func test_the_owed_blow_is_harder_and_only_once() -> void:
	var dealt: Array[int] = []
	for owed: int in [0, 90]:
		var sim := _sim(34)
		sim.fighters[0].resting = owed
		dealt.append(int(_hits(_step(sim, _in(AT, 60), 1) + _step(sim, N, 25))[0].damage))
		assert_eq(sim.fighters[0].resting, 0)
	assert_gt(dealt[1], dealt[0])


func test_damascus_is_harder_the_longer_it_is_held() -> void:
	var dealt: Array[int] = []
	for held: int in [1, 30, 80]:
		var sim := _sim(40)
		var hits := _hits(_step(sim, _in(SP), held) + _step(sim, N, 80))
		assert_eq(hits.size(), 1, "held %d" % held)
		dealt.append(0 if hits.is_empty() else int(hits[0].damage))
	assert_true(dealt[0] < dealt[1] and dealt[1] < dealt[2], str(dealt))


## The Warchief's axe comes back to him and hurts him; the Immortal is not touched.
func test_damascus_turns_a_thrown_axe_round() -> void:
	var turned := 0
	for wait in 40:
		var sim := _sim(110, "chief")
		var seen: Array[Dictionary] = []
		for n in 90:
			seen.append_array(_step(sim, _in(SP) if n == wait else N, 1, _in(SP) if n == 0 else N))
		if _had(seen, "shot_turned"):
			turned += 1
			assert_gt(sim.fighters[1].percent, 0, "it strikes the one who threw it")
			assert_eq(sim.fighters[0].percent, 0)
			assert_eq(sim.fighters[1].hit_by, 1, "and it is his blow now")
	gut.p("turned at %d of 40 moments" % turned)
	assert_gt(turned, 1)


## Let go at once the hound, a little later the falcon, held to the end the lion: each strikes one who stands where it goes.
func test_the_hunt_by_how_long_it_is_held() -> void:
	var beasts := {1: ["saluki", 80], 30: ["saker", 62], 80: ["lion", 42]}
	for held: int in beasts:
		for up: int in [0, 1]:
			var sim := _sim(beasts[held][1])
			if up == 1 and held != 80:
				_put(sim, 0, 200, 14)
			var seen := _step(sim, _in(SP, 127), 1) + _step(sim, _in(SP), held - 1) + _step(sim, N, 80)
			var hits := _hits(seen)
			assert_eq(hits.size(), 1, "%s, %d" % [beasts[held][0], up])
			if not hits.is_empty():
				assert_eq(sim.fighters[0]._moves.names[hits[0].move], beasts[held][0])
				gut.p("%s: %.1f %%" % [beasts[held][0], hits[0].damage / 1000.0])


func test_the_hound_keeps_to_the_floor_and_falls_beyond_its_end() -> void:
	var sim := _sim(400)
	var f: Fighter = sim.fighters[0]
	_step(sim, _in(SP, 127), 1)
	_step(sim, N, 20)
	assert_ne(f.shot, 0)
	assert_eq(f.shot_y, sim.stage.floor_y)
	var from: int = f.shot_x
	_step(sim, N, 15)
	assert_gt(f.shot_x - from, 50 * SUB)
	sim = _sim(-150)
	f = sim.fighters[0]
	f.x = sim.stage.floor_right - 20 * SUB
	_step(sim, _in(SP, 127), 1)
	_step(sim, N, 32)
	assert_gt(f.shot_y, sim.stage.floor_y + 10 * SUB, "past the edge it falls")


func test_only_one_beast_at_a_time() -> void:
	var sim := _sim(400)
	var f: Fighter = sim.fighters[0]
	_step(sim, _in(SP, 127), 1)
	_step(sim, N, 20)
	var out: int = f.shot
	assert_ne(out, 0)
	f._enter(S.IDLE)
	_step(sim, _in(SP, 127), 1)
	assert_ne(f.state, S.SPECIAL)


## The sabre comes out when Attack is pressed, or at the top; he comes down helpless and can do it again once he has landed.
func test_new_moon() -> void:
	var tops: Array[int] = []
	for press: int in [14, 20, 99]:
		var sim := _sim(300)
		var f: Fighter = sim.fighters[0]
		_step(sim, _in(SP, 0, -127), 1)
		var cut := -1
		var top := 0
		var helpless := false
		var ahead := 0
		for n in 160:
			_step(sim, _in(AT) if n == press else N, 1)
			if cut < 0 and _doing(f) == "moon_cut":
				cut = n
			if sim.stage.floor_y - f.y > top:
				top = sim.stage.floor_y - f.y
				ahead = f.x - 200 * SUB
			helpless = helpless or f.state == S.HELPLESS
			if f.ground >= 0 and n > 30:
				break
		assert_almost_eq(cut, mini(press, 27), 2, "the cut comes as it is called")
		assert_true(helpless)
		gut.p("cut at %d: %d px up, %d ahead" % [press, top / SUB, ahead / SUB])
		tops.append(top / SUB)
	assert_between(tops[2], 80, 105)
	assert_gt(tops[2], tops[0], "waiting takes him higher")


func test_new_moon_strikes_one_over_him() -> void:
	var sim := _sim(30)
	_put(sim, 1, 236, 70)
	var seen: Array[Dictionary] = _step(sim, _in(SP, 0, -127), 1)
	for n in 60:
		seen.append_array(_step(sim, N, 1))
	assert_gt(_hits(seen).size(), 0)


func test_the_vault_kicks_every_foe_with_both_boots() -> void:
	for foe: String in Sim.fighter_list():
		for gap: int in [24, 45]:
			var sim := _sim(gap, foe)
			var hits := _hits(_step(sim, _in(SP, 0, 127), 1) + _step(sim, N, 45))
			assert_true(hits.any(func(e: Dictionary) -> bool: return e.n == 1), "%s from %d px: %d hits" % [foe, gap, hits.size()])


## No special of his takes a foe of 40 % off a stage's end into his death by carrying him.
func test_none_of_his_ways_leaves_the_floor_by_itself() -> void:
	for way: Vector2i in [Vector2i(127, 0), Vector2i(0, 127), Vector2i.ZERO]:
		var sim := _sim(30)
		var f: Fighter = sim.fighters[0]
		f.x = sim.stage.floor_right - 6 * SUB
		_put(sim, 1, 100, 0)
		_step(sim, _in(SP, way.x, way.y), 1)
		_step(sim, N, 70)
		assert_ne(f.state, S.OUT)
		gut.p("%s at the edge: %d px past it, %d px down" % [way, (f.x - sim.stage.floor_right) / SUB, (f.y - sim.stage.floor_y) / SUB])


func test_a_saved_match_goes_on_the_same() -> void:
	var a := _sim(60, "chief")
	var b := _sim(60, "chief")
	for n in 400:
		var mine: int = [_in(SP, 127), _in(SP), N, _in(AT), _in(SP, 0, -127), N, _in(SP, 0, 127), N][(n / 9) % 8]
		var his: int = _in(SP) if n % 50 < 3 else N
		a.step(PackedInt32Array([mine, his]))
		b.load_state(b.save_state())
		b.step(PackedInt32Array([mine, his]))
	assert_eq(a.checksum(), b.checksum())


## The small carries of his blows are his own body's: on in the down tilt, up in the up tilt, and down again after it.
func test_his_blows_carry_him() -> void:
	var sim := _sim(300)
	var f: Fighter = sim.fighters[0]
	_step(sim, _in(AT, 0, 80), 1)
	_step(sim, N, 12)
	assert_almost_eq(f.x - 200 * SUB, 10 * SUB, SUB)
	sim = _sim(300)
	f = sim.fighters[0]
	_step(sim, _in(AT, 0, -60), 1)
	var top := 0
	for n in 40:
		_step(sim, N, 1)
		top = maxi(top, sim.stage.floor_y - f.y)
	assert_eq(top, 8 * SUB)
	assert_eq(f.y, sim.stage.floor_y)
	assert_eq(f.ground, 0)


## The forward air pushes him 8 px on, once until he lands.
func test_the_forward_air_pushes_him_once() -> void:
	var way: Array[int] = []
	var sim := _sim(300)
	var f: Fighter = sim.fighters[0]
	_put(sim, 0, 200, 120)
	for k in 2:
		var from: int = f.x
		_step(sim, _in(AT, 100), 1)
		_step(sim, N, 30)
		way.append((f.x - from) / SUB)
		_put_up(f, sim)
	assert_gt(way[0], way[1] + 5, str(way))


func _put_up(f: Fighter, sim: Sim) -> void:
	f.y = sim.stage.floor_y - 120 * SUB
	f.vx = 0
	f.vy = 0
	f._enter(S.AIR)
