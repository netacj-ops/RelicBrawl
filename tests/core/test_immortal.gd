extends GutTest
## The Immortal (content/moves/sabre_shield.json): Unbroken, the Falcon, the Sultan's Charge, New Moon, the Lion, and that his jab holds.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL
const AT := InputFrame.ATTACK
const WHO := "immortal"
const FRESH := 126  # a fresh blow (105 %) with two in the match (120 %)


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
	data.specials.uspecial["rest"] = 40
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
	_step(sim, N, 2)
	f._start_special(f._moves.names.find("uspecial"))
	f.state_frame = 4
	var seen: Array[Dictionary] = []
	for n in 12:
		seen.append_array(_step(sim, N, 1))
		if _had(seen, "unbroken"):
			break
	assert_true(_had(seen, "unbroken"), "the shield takes the jab")
	assert_true(_had(seen, "damage") and seen.all(func(e: Dictionary) -> bool: return e.type != "damage" or Sim.striker(e) == 1), "half the jab is the other one's doing")
	assert_eq(_doing(f), "uspecial", "and he goes on")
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
				f._start_special(f._moves.names.find("uspecial"))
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


## Nothing touches one fresh from a respawn: his guard costs him nothing and owes him nothing.
func test_unbroken_while_invincible() -> void:
	var sim := _sim(34)
	var f: Fighter = sim.fighters[0]
	f.invincibility = 60
	_step(sim, N, 1, _in(AT))
	_step(sim, N, 2)
	f._start_special(f._moves.names.find("uspecial"))
	f.state_frame = 4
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
			["dsmash", smash.call(InputFrame.C_DOWN), 0, 0, -54, 0], ["uair", _in(AT, 0, -127), 90, 13, 13, 61], ["dspecial", _in(SP, 0, 127), 0, 0, 64, 0]]:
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
				seen.append_array(_step(sim, row[1] if n < 2 else N, 1))
			if not _hits(seen).is_empty():
				break
		assert_eq(_hits(seen).size(), 1, "%s at %d" % [row[0], row[4]])
		assert_true(_hits(seen).all(func(e: Dictionary) -> bool: return e.tags.has("spirit")), "%s at %d: the animal" % [row[0], row[4]])
	for gap: int in [30, -30]:
		var sim := _sim(gap)
		var seen := _step(sim, smash.call(InputFrame.C_DOWN), 2) + _step(sim, N, 60)
		assert_eq(_hits(seen).size(), 1)
		assert_true(_hits(seen).all(func(e: Dictionary) -> bool: return not e.tags.has("spirit")), "the blade wins")


## Thrown, she circles over the foe and hurts nobody; called, she stoops to where he stood, harder after a long hold.
func test_the_falcon() -> void:
	var dealt: Array[int] = []
	for held: int in [1, 80]:
		var sim := _sim(150)
		var f: Fighter = sim.fighters[0]
		var seen := _step(sim, _in(SP), 1) + _step(sim, N, 100)
		assert_true(_had(seen, "falcon_flies"))
		assert_eq([Falcon.mode(f), sim.fighters[1].percent], [Falcon.Mode.FLY, 0])
		var h: PackedInt32Array = Falcon.read(f)
		assert_lt(absi(h[Falcon.X] - sim.fighters[1].x), 45 * SUB, "over him")
		assert_between((sim.fighters[1].y - h[Falcon.Y]) / SUB, 55, 85)
		var hits := _hits(_step(sim, _in(SP), held) + _step(sim, N, 50))
		assert_eq(hits.size(), 1, "held %d" % held)
		if not hits.is_empty():
			dealt.append(int(hits[0].damage))
			assert_eq(f._moves.names[hits[0].move], "falcon_stoop")
		assert_eq(Falcon.mode(f), Falcon.Mode.REST)
		_step(sim, N, 20)
		_step(sim, _in(SP), 1)
		assert_ne(f.state, S.SPECIAL, "she rests")
	gut.p(str(dealt))
	assert_almost_eq(dealt[0], 130 * FRESH, 300)
	assert_almost_eq(dealt[1], 200 * FRESH, 300)


## She waits for a call he has begun, though her time runs out while he holds it.
func test_the_falcon_waits_for_a_held_call() -> void:
	var sim := _sim(150)
	var f: Fighter = sim.fighters[0]
	_step(sim, _in(SP), 1)
	_step(sim, N, 60)
	while Falcon.read(f)[Falcon.LEFT] > 20:
		_step(sim, N, 1)
	_step(sim, _in(SP), 36)
	assert_eq(Falcon.mode(f), Falcon.Mode.FLY)
	assert_eq(_hits(_step(sim, N, 50)).size(), 1)


## A blow through her takes her the long rest, but not once her own stoop is over.
func test_a_blow_after_her_stoop_costs_nothing() -> void:
	for left: int in [1, 2]:
		var longest := 0
		for n in 14:
			var sim := _sim(150)
			var f: Fighter = sim.fighters[0]
			_step(sim, N, n, _in(AT))
			var x: int = sim.fighters[1].x - 22 * SUB
			var y: int = sim.fighters[1].y - 26 * SUB
			Falcon._keep(f, PackedInt32Array([x, y, Falcon.Mode.STOOP, left, 0, 1, 0, x, y]))
			while Falcon.mode(f) != Falcon.Mode.REST:
				_step(sim, N, 1, _in(AT))
			longest = maxi(longest, Falcon.read(f)[Falcon.LEFT])
		assert_eq(longest, 90 if left == 1 else 180, "%d left" % left)


## She does not follow: one who has walked off is missed. A shield stops her, a blow sends her home, and so does his own death.
func test_the_falcon_can_be_answered() -> void:
	for what: String in ["leaves", "shields", "strikes", "his death", "time"]:
		var sim := _sim(150)
		var f: Fighter = sim.fighters[0]
		var g: Fighter = sim.fighters[1]
		_step(sim, _in(SP), 1)
		_step(sim, N, 60)
		var seen: Array[Dictionary] = []
		match what:
			"leaves":
				seen = _step(sim, _in(SP), 1) + _step(sim, N, 50, _in(0, 127))
			"shields":
				seen = _step(sim, _in(SP), 1, _in(InputFrame.SHIELD)) + _step(sim, N, 30, _in(InputFrame.SHIELD))
				assert_true(_had(seen, "shield_hit"))
			"strikes":
				for n in 90:
					var h: PackedInt32Array = Falcon.read(f)
					if Falcon.mode(f) == Falcon.Mode.FLY:
						g.x = h[Falcon.X]
						g.y = h[Falcon.Y] + 45 * SUB
						g.vy = 0
						if g.ground >= 0:
							g.ground = -1
							g._enter(S.AIR)
					seen.append_array(_step(sim, N, 1, _in(AT, 0, -127) if n % 2 == 0 else N))
				assert_true(seen.any(func(e: Dictionary) -> bool: return e.type == "falcon_home" and e.hit))
			"his death":
				f._enter(S.AIR)
				f.ground = -1
				f.x = sim.stage.blast_left - 10 * SUB
				_step(sim, N, 2)
				assert_eq(Falcon.mode(f), Falcon.Mode.HOME)
				continue
			"time":
				seen = _step(sim, N, 200)
		assert_eq(_hits(seen).size(), 0, what)
		assert_ne(Falcon.mode(f), Falcon.Mode.FLY, what)


## The horse alone pushes, the lance kills, and a foe's shield brings him down off it.
func test_the_charge() -> void:
	for foe: String in Sim.fighter_list():
		var sim := _sim(110, foe)
		var hits := _hits(_step(sim, _in(SP, 127), 1) + _step(sim, N, 70))
		assert_eq(hits.map(func(e: Dictionary) -> String: return sim.fighters[0]._moves.names[e.move]), ["sspecial"], foe)
		sim = _sim(110, foe)
		_step(sim, N, 20, _in(0, 0, 127))
		hits = _hits(_step(sim, _in(SP, 127), 1, _in(0, 0, 127)) + _step(sim, N, 70, _in(0, 0, 127)))
		assert_eq(hits.size(), 1, "%s, crouching" % foe)
		sim = _sim(110, foe)
		hits = _hits(_step(sim, _in(SP, 127), 1) + _step(sim, N, 18) + _step(sim, _in(AT), 1) + _step(sim, N, 50))
		assert_eq(hits.map(func(e: Dictionary) -> String: return sim.fighters[0]._moves.names[e.move]), ["lance"], foe)
	var sim := _sim(110)
	_step(sim, _in(SP, 127), 1, _in(InputFrame.SHIELD))
	_step(sim, N, 40, _in(InputFrame.SHIELD))
	assert_eq(_doing(sim.fighters[0]), "slide_off")
	assert_eq(sim.fighters[1].percent, 0)


## Jump takes him off, and the horse runs on alone and tramples. Left alone the ride goes some 155 px, and ends where the floor does.
func test_the_ride_and_the_leap() -> void:
	var sim := _sim(140)
	var f: Fighter = sim.fighters[0]
	var seen := _step(sim, _in(SP, 127), 1) + _step(sim, N, 20) + _step(sim, _in(InputFrame.JUMP), 1)
	assert_eq(_doing(f), "leap_off")
	seen += _step(sim, N, 30)
	assert_eq(_hits(seen).map(func(e: Dictionary) -> String: return f._moves.names[e.move]), ["loose_horse"])
	sim = _sim(-100)
	f = sim.fighters[0]
	f.x = sim.stage.floor_left + 30 * SUB
	_put(sim, 1, sim.stage.floor_right / SUB - 10, 0)
	var from: int = f.x
	_step(sim, _in(SP, 127), 1)
	_step(sim, N, 44)
	assert_between((f.x - from) / SUB, 140, 175)
	_step(sim, N, 30)
	assert_between((f.x - from) / SUB, 165, 180, "no long slide on his feet")
	f.x = sim.stage.floor_right - 60 * SUB
	_step(sim, _in(SP, 127), 1)
	_step(sim, N, 70)
	assert_eq(f.ground, 0, "he halts at the edge")


## Through the air it goes level, and once until he lands.
func test_the_ride_through_the_air() -> void:
	var sim := _sim(300)
	var f: Fighter = sim.fighters[0]
	_put(sim, 0, 200, 100)
	_step(sim, _in(SP, 127), 1)
	_step(sim, N, 15)
	var at := Vector2i(f.x, f.y)
	_step(sim, N, 27)
	assert_gt(f.x - at.x, 130 * SUB)
	assert_almost_eq(f.y, at.y, SUB)
	_put_up(f, sim)
	_step(sim, _in(SP, 127), 1)
	assert_ne(f.state, S.SPECIAL)


## The lion goes where the stick points, harder after a long hold.
func test_the_lion() -> void:
	var dealt: Array[int] = []
	for held: int in [1, 30, 90]:
		var sim := _sim(70)
		var hits := _hits(_step(sim, _in(SP, 0, 127), held) + _step(sim, N, 50))
		assert_eq(hits.size(), 1, "held %d" % held)
		dealt.append(0 if hits.is_empty() else int(hits[0].damage))
	gut.p(str(dealt))
	assert_almost_eq(dealt[0], 120 * FRESH, 300)
	assert_true(dealt[0] < dealt[1] and dealt[1] < dealt[2], str(dealt))
	assert_almost_eq(dealt[2], 220 * FRESH, 300)
	var sim := _sim(-70)
	assert_eq(_hits(_step(sim, _in(SP, 0, 127), 10) + _step(sim, _in(0, -127), 50)).size(), 1, "behind him")
	sim = _sim(300)
	var seen := _step(sim, _in(SP, 0, 127), 10)
	_put(sim, 1, 235, 40)
	sim.fighters[1].vy = -250
	assert_eq(_hits(seen + _step(sim, _in(0, 0, -127), 50)).size(), 1, "up at a slant")


## Held, the shield takes one blow of any strength and from any side: he feels it whole, does not flinch, and the lion is harder for it.
func test_the_planted_shield() -> void:
	for behind: bool in [false, true]:
		for smash: bool in [false, true]:
			var sim := _sim(28)
			var f: Fighter = sim.fighters[0]
			if behind:
				f.facing = -1
			_step(sim, _in(SP, 0, 127), 12)
			var seen := _step(sim, _in(SP), 1, _in(InputFrame.SMASH, -127) if smash else _in(AT))
			for n in 45:
				if _had(seen, "unbroken"):
					break
				seen.append_array(_step(sim, _in(SP), 1))
			assert_true(_had(seen, "unbroken"), "behind %s, smash %s" % [behind, smash])
			assert_eq(_doing(f), "dspecial")
			assert_gt(f.percent, 8000 if smash else 1000)
			assert_eq(f.resting, 0, "nothing owed to his sabre")
			var held: int = f.charge
			var hits := _hits(_step(sim, _in(0, 127 if not behind else 127), 40))
			if not hits.is_empty():
				assert_almost_eq(int(hits[0].damage), (180 + 100 * mini(held, 60) / 60) * FRESH, 600, "six more")


func test_a_second_blow_breaks_the_planted_shield_and_a_grab_goes_through() -> void:
	var sim := _sim(28)
	var f: Fighter = sim.fighters[0]
	_step(sim, _in(SP, 0, 127), 10)
	f.hit_mask |= Fighter.GUARDED
	_step(sim, _in(SP), 12, _in(AT))
	assert_ne(f.state, S.SPECIAL)
	sim = _sim(24)
	f = sim.fighters[0]
	_step(sim, _in(SP, 0, 127), 10)
	_step(sim, _in(SP), 14, _in(InputFrame.GRAB))
	assert_eq(f.state, S.HELD)


## In the air light bursts from his shield at one below him, once until he lands: the middle sends down, the rim out to its side.
func test_the_light_below_him() -> void:
	for ahead: int in [0, 18, -18]:
		var sim := _sim(300)
		_put(sim, 0, 200, 90)
		_put(sim, 1, 200 + ahead, 45)
		var f: Fighter = sim.fighters[0]
		f.facing = 1
		var hits := _hits(_step(sim, _in(SP, 0, 127), 1) + _step(sim, N, 20))
		assert_eq(hits.map(func(e: Dictionary) -> Array: return [f._moves.names[e.move], e.damage / 126]), [["dspecial_air", 140]], "%d ahead" % ahead)
		if ahead != 0:
			assert_eq(signi(sim.fighters[1].x - 200 * SUB), signi(ahead), "out to his side")
	var alone := _sim(300)
	_put(alone, 0, 200, 200)
	_step(alone, _in(SP, 0, 127), 1)
	assert_eq(_doing(alone.fighters[0]), "dspecial_air")
	_step(alone, N, 46)
	_step(alone, _in(SP, 0, 127), 1)
	assert_ne(_doing(alone.fighters[0]), "dspecial_air", "once in the air")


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


## His sabre strikes as far as it is drawn, in the air and on the ground, and no farther.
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
