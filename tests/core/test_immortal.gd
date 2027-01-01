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
		for gap: int in [14, 19, 24]:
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
		assert_eq(_hits(seen).size(), 2, "%s: %s, he %d, the foe %d" % [foe, _hits(seen).map(func(e: Dictionary) -> Array: return [e.n, e.damage, e.kb, e.x / SUB, e.y / SUB]), sim.fighters[0].x / SUB, sim.fighters[1].x / SUB])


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
	assert_true(_had(seen, "damage") and seen.all(func(e: Dictionary) -> bool: return e.type != "damage" or Sim.striker(e) == 1), "half the jab is the other one's doing")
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


## Turned round, the axe is his in every way: it breaks a shield, ends a life and passes his mate for him.
func test_a_turned_axe_is_his() -> void:
	var broken := 0
	var passed := 0
	for wait in range(8, 40):
		for mates: bool in [false, true]:
			var sim: Sim
			if mates:
				var r := MatchRules.new()
				r.teams = PackedInt32Array([0, 1, 0])
				sim = Sim.new(3, 1, 9, Tuning.from_file(), null, PackedStringArray([WHO, "chief", "knight"]), "", 0, r)
				sim.start_left = 0
			else:
				sim = _sim(110, "chief")
			var mid: int = (sim.stage.floor_left + sim.stage.floor_right) / 2 / SUB  # with three the stage is a wider one
			_put(sim, 0, mid - 55, 0)
			_put(sim, 1, mid + 55, 0)
			if mates:
				_put(sim, 2, mid - 90, 0)
			sim.fighters[0].facing = 1
			sim.fighters[1].facing = -1
			var his := N
			var seen: Array[Dictionary] = []
			for n in 90:
				var play := PackedInt32Array([_in(SP) if n == wait else N, _in(SP) if n == 0 else his])
				if mates:
					play.append(N)
				sim.step(play)
				seen.append_array(sim.events)
				if _had(sim.events, "shot_turned"):
					if mates:
						_put(sim, 2, mid + 7, 0)
					else:
						sim.fighters[1]._enter(S.SHIELD)
						sim.tuning.shield_damage = 2000  # any blow breaks it; a worn shield would be too small to meet the axe
						his = _in(InputFrame.SHIELD)
			if not _had(seen, "shot_turned"):
				continue
			if mates:
				passed += int(sim.fighters[1].percent > 0)
				assert_eq(sim.fighters[2].percent, 0, "past his mate, %d" % wait)
				for e: Dictionary in seen.filter(func(e: Dictionary) -> bool: return e.type == "hit"):
					assert_eq([e.attacker, e.by, e.target], [1, 0, 1], "the axe's own move, his blow")
			elif _had(seen, "shield_break"):
				broken += 1
				assert_eq(sim.fighters[1].hit_by, 1, "the shield's breaker, %d" % wait)
	assert_gt(broken, 0)
	assert_gt(passed, 0)


## Nothing touches one fresh from a respawn: his guard costs him nothing and owes him nothing.
func test_unbroken_while_invincible() -> void:
	var sim := _sim(34)
	var f: Fighter = sim.fighters[0]
	f.invincibility = 60
	_step(sim, N, 1, _in(AT))
	f._start_special(f._moves.names.find("dspecial"))
	f.state_frame = 3
	assert_false(_had(_step(sim, N, 12), "unbroken"))
	assert_eq([f.percent, f.resting, f.hit_by], [0, 0, 0])


## Up tilt after up tilt from 0 %: three at most, then the foe is out of it.
func test_up_tilts_do_not_go_on() -> void:
	for foe: String in Sim.fighter_list():
		var sim := _sim(20, foe)
		var run := 0
		var most := 0
		for n in 150:
			for e in _hits(_step(sim, _in(AT, 0, -60) if n % 2 == 0 else N, 1)):
				most = maxi(most, run + 1)
				run += 1
			if not sim.fighters[1].state in [S.HITSTUN, S.TUMBLE] and sim.fighters[1].hitlag == 0:
				run = 0
		assert_between(most, 1, 3, foe)


## His own blow has him up to 10 px over the floor: a blow or a grab from behind finds him there, and he comes down to it.
func test_struck_or_caught_at_the_top_of_his_lift() -> void:
	for what: Array in [[_in(AT, 0, -60), "utilt"], [InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_UP), "usmash"]]:
		for grab: bool in [false, true]:
			var high := 0
			for lead in range(-14, 24):
				var sim := _sim(-20)
				sim.fighters[1].facing = 1
				var f: Fighter = sim.fighters[0]
				for n in 120:
					var up: int = sim.stage.floor_y - f.y
					var met: int = _in(InputFrame.GRAB if grab else AT) if n == maxi(lead, 0) else N
					sim.step(PackedInt32Array([what[0] if n == maxi(-lead, 0) else N, met]))
					if up >= 4 * SUB and (f.state == S.HELD if grab else f.percent > 0):
						high += 1
						break
				if high > 0:
					for n in 200:
						sim.step(PackedInt32Array([N, N]))
					assert_eq([f.ground, f.y, f.lives], [0, sim.stage.floor_y, 9], "%s, grab %s, lead %d" % [what[1], grab, lead])
					break
			assert_gt(high, 0, "%s, grab %s" % [what[1], grab])


## His animals strike where they are drawn: a foe the blade misses takes one blow of theirs, one it finds only the blade's.
func test_his_animals_strike_once_and_after_the_blade() -> void:
	var smash := func(c: int) -> int: return InputFrame.pack(InputFrame.SMASH, 0, 0, c)
	# his move, the press, how high he is, the tick from which the foe hangs at (ahead, up)
	for row: Array in [["fsmash", smash.call(InputFrame.C_RIGHT), 0, 26, 45, 0], ["usmash", smash.call(InputFrame.C_UP), 0, 0, 20, 68], ["dsmash", smash.call(InputFrame.C_DOWN), 0, 0, 54, 0],
			["dsmash", smash.call(InputFrame.C_DOWN), 0, 0, -54, 0], ["uair", _in(AT, 0, -127), 90, 13, 13, 61], ["lion", _in(SP, 127), 0, 0, 62, 0]]:
		var seen: Array[Dictionary] = []
		for lower in range(0, 40 if row[5] > 0 else 1, 2):  # let down on him from above: the animal must reach him first
			var sim := _sim(300)
			var f: Fighter = sim.fighters[0]
			if row[2] > 0:
				_put(sim, 0, 200, row[2])
			seen = []
			for n in 110:
				if _hits(seen).is_empty():  # held there until he is struck
					var there: bool = _doing(f) == row[0] and f.state_frame >= row[3]
					_put(sim, 1, f.x / SUB + (row[4] if there else 230), (sim.stage.floor_y - f.y) / SUB + (row[5] - lower if there else 0))
				seen.append_array(_step(sim, row[1] if n < 2 or row[0] == "lion" else N, 1))
			if not _hits(seen).is_empty():
				break
		assert_eq(_hits(seen).size(), 1, "%s at %d" % [row[0], row[4]])
		assert_true(_hits(seen).all(func(e: Dictionary) -> bool: return e.tags.has("spirit")), "%s at %d: the animal" % [row[0], row[4]])
	for gap: int in [30, -30]:
		var sim := _sim(gap)
		var seen := _step(sim, smash.call(InputFrame.C_DOWN), 2) + _step(sim, N, 60)
		assert_eq(_hits(seen).size(), 1)
		assert_true(_hits(seen).all(func(e: Dictionary) -> bool: return not e.tags.has("spirit")), "the blade wins")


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
	var sim := _sim(300)
	var f: Fighter = sim.fighters[0]
	var seen: Array[Dictionary] = _step(sim, _in(SP, 0, -127), 1)
	for n in 60:
		var was := _doing(f)
		seen.append_array(_step(sim, N, 1))
		if was != "moon_cut" and _doing(f) == "moon_cut":  # beside his head as the blade comes over
			_put(sim, 1, f.x / SUB + 24, (sim.stage.floor_y - f.y) / SUB + 24)
	assert_eq(_hits(seen).size(), 1)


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
	assert_eq(top, 7 * SUB)
	assert_eq(f.y, sim.stage.floor_y)
	assert_eq(f.ground, 0)


## He steps into the forward tilt and the forward smash, and never off the floor.
func test_he_steps_into_his_forward_blows() -> void:
	for row: Array in [["ftilt", 10], ["fsmash", 14]]:
		var sim := _sim(300)
		var f: Fighter = sim.fighters[0]
		f._start_attack(Moves.id_of(row[0]), 1)
		_step(sim, N, 24)
		assert_almost_eq(f.x - 200 * SUB, int(row[1]) * SUB, SUB, row[0])
		sim = _sim(300)
		f = sim.fighters[0]
		f.x = sim.stage.floor_right - 4 * SUB
		f._start_attack(Moves.id_of(row[0]), 1)
		_step(sim, N, 24)
		assert_eq([f.ground, f.x <= sim.stage.floor_right], [0, true], "%s at the edge" % row[0])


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


func test_the_blade_strikes_to_its_tip() -> void:
	for row: Array in [["nair", 24, 48], ["ftilt", 42, 60]]:  # px from his feet to the drawn tip, and his step into the blow
		for foe: String in Sim.fighter_list():
			var far := 0
			for gap in range(20, 80):
				var sim := _sim(gap, foe)
				if row[0] == "nair":
					_put(sim, 0, 200, 10)
					sim.fighters[0].facing = 1
					sim.fighters[0].vy = -300
					sim.fighters[0]._start_aerial(Moves.id_of("nair"))
				else:
					sim.fighters[0]._start_attack(Moves.id_of("ftilt"), 1)
				if not _hits(_step(sim, N, 20)).is_empty():
					far = gap
			gut.p("%s strikes the %s from %d px" % [row[0], foe, far])
			assert_between(far, int(row[1]), int(row[2]), "%s, %s" % [row[0], foe])


## The sabre wheel: one before him takes the first and the last cut, one behind him only the cut that passes there.
func test_the_sabre_wheel() -> void:
	for foe: String in Sim.fighter_list():
		for row: Array in [[22, [30, 70]], [-22, [30]]]:
			var sim := _sim(300, foe)
			_put(sim, 0, 200, 120)
			_put(sim, 1, 200 + row[0], 120)
			sim.fighters[0].facing = 1
			sim.fighters[0]._start_aerial(Moves.id_of("nair"))
			assert_eq(_hits(_step(sim, N, 30)).map(func(e: Dictionary) -> int: return e.damage / 126), row[1], "%s at %d" % [foe, row[0]])


## Nine tenths of his first size, and no animal of his stands much over him.
func test_his_size_and_his_animals() -> void:
	var fx: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/fx/move/fx.json")).fx
	assert_almost_eq(float(JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/immortal/immortal.json")).zoom), 0.4328, 0.0001)
	for r: Array in fx.im_beasts.rects:
		assert_lt(float(r[3]) * float(fx.im_beasts.px) / 2.0, 39.6 * 1.23)
