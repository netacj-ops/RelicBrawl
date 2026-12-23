extends GutTest
## The Shaolin's follow-up tilts and four specials (content/moves/staff.json) and the parts of the sim they brought: a tilt's
## other end, a held breath that stays his, a sleeve for thrown weapons, golden ghosts that shove.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL
const AT := InputFrame.ATTACK
const SH := InputFrame.SHIELD


func _in(buttons: int, sx := 0, sy := 0) -> int:
	return InputFrame.pack(buttons, sx, sy)


func _sim(px := 200, other := 420, stage := "", foe := "gladiator") -> Sim:
	var sim := Sim.new(2, 1, 99, Tuning.from_file(), null, PackedStringArray(["monk", foe]), stage)
	sim.start_left = 0
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = [px, other][i] * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1 if i == 0 else -1
	return sim


func _step(sim: Sim, input := N, frames := 1, other := N) -> Array[Dictionary]:
	var seen: Array[Dictionary] = []
	for k in frames:
		sim.step(PackedInt32Array([input, other]))
		seen.append_array(sim.events)
	return seen


func _of(seen: Array[Dictionary], type: String) -> Array[Dictionary]:
	return seen.filter(func(e: Dictionary) -> bool: return e.type == type)


func _id(sim: Sim, who: String) -> int:
	return sim.fighters[0]._moves.names.find(who)


func test_his_file_is_good_and_he_is_on_the_list() -> void:
	assert_eq(Moves.from_file("res://content/moves/staff.json").errors, PackedStringArray())
	assert_true(Sim.fighter_list().has("monk"))
	assert_false(Sim.fighter_def("monk").is_empty())


## The other end of the staff: a fresh Attack after the tilt has hit a body, never after a miss, a shield or a held button.
func test_a_tilt_that_lands_has_a_second_end() -> void:
	for t: Array in [["ftilt", 24], ["utilt", 12], ["dtilt", 24]]:
		for how: String in ["hit", "miss", "shield", "held"]:
			var sim := _sim(200, 200 + int(t[1]) if how != "miss" else 420)
			var f: Fighter = sim.fighters[0]
			if how == "held":
				_step(sim, _in(AT))  # the press that starts it is used up; only the button stays down
			f._start_attack(Moves.id_of(t[0]), 1)
			var other := _in(SH) if how == "shield" else N
			if how == "shield":
				sim.fighters[1].state = S.SHIELD
			var second := false
			for k in 45:
				var press: bool = how == "held" or (k > 0 and f.hitlag == 0 and f.state_frame >= 11 and k % 2 == 0)
				_step(sim, _in(AT) if press else N, 1, other)
				second = second or f.move == _id(sim, t[0] + "2")
			assert_eq(second, how == "hit", "%s, %s" % [t[0], how])


## However it goes, a tilt without its second end is over when its frames are.
func test_a_tilt_ends_by_itself() -> void:
	for t: Array in [["ftilt", 24], ["utilt", 12], ["dtilt", 24]]:
		for how: String in ["hit", "miss", "shield", "held"]:
			var sim := _sim(200, 200 + int(t[1]) if how != "miss" else 420)
			var f: Fighter = sim.fighters[0]
			if how == "held":
				_step(sim, _in(AT))
			f._start_attack(Moves.id_of(t[0]), 1)
			if how == "shield":
				sim.fighters[1].state = S.SHIELD
			var landed := false
			var frozen := 0
			for k in f._now().len + 1:
				_step(sim, _in(AT) if how == "held" else N, 1, _in(SH) if how == "shield" else N)
				while f.hitlag > 0 and frozen < 60:
					frozen += 1
					_step(sim, _in(AT) if how == "held" else N, 1, _in(SH) if how == "shield" else N)
				landed = landed or f.hit_mask & Fighter.LANDED != 0
			assert_ne(f.state, S.ATTACK, "%s, %s" % [t[0], how])
			assert_eq(landed, how == "hit" or how == "held", "%s, %s" % [t[0], how])


## What only another move leads to (test_fighters.gd starts the rest): each is over by itself, on the ground and in the air,
## with the button held or not. The gift and the palm fly on their own.
func test_every_follow_up_ends_by_itself() -> void:
	var names: PackedStringArray = _sim().fighters[0]._moves.names
	var tried := 0
	for id in range(Moves.NAMES.size() + Moves.SPECIALS.size(), names.size()):
		if names[id] in ["gift", "palm"]:
			continue
		tried += 1
		for up: int in [0, 150]:
			for input: int in [N, _in(AT | SP)]:
				for near: int in [400, 224]:
					var sim := _sim(200, near)
					var f: Fighter = sim.fighters[0]
					f.y -= up * SUB
					if up > 0:
						f.ground = -1
						f.state = S.AIR
					f._start_special(id)
					var left := 600
					while left > 0 and f.move == id and f.state == S.SPECIAL:
						_step(sim, input)
						left -= 1
					assert_gt(left, 0, "%s, %d up, foe at %d" % [names[id], up, near])
	assert_eq(tried, 5)


## Four Breaths: harder with each 20 frames held, by his palm on frame 13; a full one leaves his hand and he stays free.
func test_the_palm_hits_harder_the_longer_he_breathes() -> void:
	var found := []
	for hold: int in [1, 24, 45, 66]:
		var sim := _sim(200, 224)
		for k in 140:
			var hits := _of(_step(sim, _in(SP) if k < hold else N), "hit")
			if not hits.is_empty():
				found.append(int(hits[0].damage) * 100 / 126)
				if hold == 66:
					assert_eq(sim.fighters[0].hitlag, 0, "the wind hits, not his hand: he does not stop")
					assert_between(sim.fighters[1].hitlag, 10, 14, "he stands still for a moment, then flies")
				break
	assert_eq(found, [8000, 12000, 16000, 21000])


func test_shield_keeps_the_breath_and_a_hard_blow_costs_one() -> void:
	var sim := _sim()
	var f: Fighter = sim.fighters[0]
	_step(sim, _in(SP), 45)
	var kept: int = f.charge
	_step(sim, _in(SP | SH), 1)
	assert_eq([f.state == S.SPECIAL, f.breath], [false, kept])
	assert_between(kept, 38, 45)
	_step(sim, N, 30)
	_step(sim, _in(SP), 5)
	assert_gt(f.charge, kept, "he goes on where he was")
	_step(sim, _in(SP | SH), 1)
	var before: int = f.breath
	sim.fighters[1].x = f.x + 20 * SUB
	f.percent = 90000
	sim.fighters[1]._start_attack(Moves.id_of("fsmash"), -1)
	for k in 60:
		_step(sim)
		if f.state == S.TUMBLE:
			break
	assert_eq([f.state, f.breath], [S.TUMBLE, before - Fighter.BREATH_LOST])
	sim = _sim()
	f = sim.fighters[0]
	f.breath = 60
	_step(sim, _in(SP), 1)
	_step(sim, N, 60)
	assert_eq(f.breath, 0, "struck: they are gone")


## The Golden Ghosts: one shove on frame 26 all along the lane, hardest at the palms, nobody behind him; on the floor he stays put.
func test_the_golden_ghosts_shove_once() -> void:
	for row: Array in [[16, 10000], [38, 10000], [62, 13000], [74, 13000], [90, 0], [-16, 0]]:
		var sim := _sim(200, 200 + int(row[0]))
		var f: Fighter = sim.fighters[0]
		var got := []
		for k in 90:
			for e: Dictionary in _of(_step(sim, _in(SP, 127) if k == 0 else N), "hit"):
				got.append([f.state_frame, int(e.damage) * 100 / 126, int(e.hitlag)])
		assert_eq(got, [[26, row[1], 10]] if row[1] > 0 else [], "%d px" % row[0])
		assert_eq(f.x, 200 * SUB)


## A raised shield slides far back from the palms, and stays in reach close in.
func test_the_ghosts_push_a_shield_away() -> void:
	for row: Array in [[62, 38, 42], [20, 5, 15]]:
		var sim := _sim(150, 150 + int(row[0]))
		var g: Fighter = sim.fighters[1]
		g.state = S.SHIELD
		sim.fighters[0]._start_special(_id(sim, "sspecial"))
		_step(sim, N, 70, _in(SH))
		assert_eq(g.percent, 0)
		assert_between(g.x / SUB - 150 - int(row[0]), row[1], row[2], "from %d px" % row[0])


## Struck before frame 26, early or at the last moment, he leaves no ghost behind that could still hit.
func test_a_blow_before_the_shove_ends_the_ghosts() -> void:
	for at: int in [5, 16]:  # the Gladiator's forward tilt hits 8 frames later
		var sim := _sim(200, 224)
		var f: Fighter = sim.fighters[0]
		_step(sim, _in(SP, 127))
		_step(sim, N, at)
		assert_eq([f.move, f.state_frame], [_id(sim, "sspecial"), at])
		sim.fighters[1]._start_attack(Moves.id_of("ftilt"), -1)
		_step(sim, N, 90)
		assert_gt(f.percent, 0)
		assert_eq(sim.fighters[1].percent, 0, "struck from frame %d" % at)


## In the air the shove draws him 30 px on, once until he lands; from 55 px out, where no hand reaches (33 px does), to the ledge.
func test_the_ghosts_draw_him_on_in_the_air() -> void:
	var sim := _sim()
	var f: Fighter = sim.fighters[0]
	f.y -= 100 * SUB
	f.ground = -1
	f.state = S.AIR
	_step(sim, _in(SP, 127))
	assert_eq(f.move, _id(sim, "sspecial"))
	_step(sim, N, 56)
	assert_eq([f.state, f.x], [S.AIR, 230 * SUB])
	_step(sim, _in(SP, 127))
	assert_eq(f.state, S.AIR, "not a second time")
	sim = _sim()
	f = sim.fighters[0]
	f.x = sim.stage.ledge_x(0) - 55 * SUB
	f.y += 8 * SUB
	f.ground = -1
	f.state = S.AIR
	_step(sim, _in(SP, 127))
	for k in 45:
		if f.state == S.LEDGE_HANG:
			break
		_step(sim)
	assert_eq([f.state, f.ledge], [S.LEDGE_HANG, 0])


## His down air at a foe in the air, his feet `dy` under the monk's: the hit event, and the way he flies.
func _dair(dy: int) -> Array:
	var sim := _sim(200, 206)
	for f: Fighter in sim.fighters:
		f.ground = -1
		f.state = S.AIR
	sim.fighters[0].y -= 100 * SUB
	sim.fighters[0]._start_attack(Moves.id_of("dair"), 1)
	for k in 30:
		sim.fighters[1].x = sim.fighters[0].x + 6 * SUB
		sim.fighters[1].y = sim.fighters[0].y + dy * SUB
		var hits := _of(_step(sim), "hit")
		if not hits.is_empty():
			_step(sim, N, 20)
			return [hits[0], sim.fighters[1].kb_angle]
	return []


## Only the staff's lower tip spikes, and only by itself: a foe the shaft reaches too is knocked up and away.
func test_the_tip_of_his_staff_spikes() -> void:
	var tip := _dair(43)  # the foe's head is at the tip
	assert_true(tip.size() == 2 and (tip[0].tags as PackedStringArray).has("meteor"))
	assert_eq(tip[1], 27000)  # straight down
	for dy: int in [22, 0]:  # half way up the staff, level with him
		var shaft := _dair(dy)
		assert_true(shaft.size() == 2 and not (shaft[0].tags as PackedStringArray).has("meteor"), "shaft, %d" % dy)
		assert_between(int(shaft[1]), 1, 17999)


## The staff turns over his head and lifts him: about two and a half bodies, then he sinks slowly while Special is held.
func test_the_staff_lifts_him() -> void:
	var rise := []
	for air in 2:
		var sim := _sim(200, 420)
		var f: Fighter = sim.fighters[0]
		var from: int = sim.stage.floor_y
		if air:
			f.ground = -1
			f.state = S.AIR
			f.y -= 40 * SUB
			from = f.y
		var top := 0
		for k in 60:
			_step(sim, _in(SP, 0, -127) if k == 0 else N)
			top = maxi(top, from - f.y)
		rise.append(top / SUB)
	assert_between(rise[0], 85, 108)
	assert_between(rise[1], 80, 108)
	var held := []
	for hold in 2:
		var sim := _sim(200, 420)
		_step(sim, _in(SP, 0, -127))
		for k in 200:
			_step(sim, _in(SP) if hold else N)
			if k > 20 and sim.fighters[0].ground >= 0:
				held.append(k)
				break
	assert_gt(held[1], held[0] + 15, "held, he comes down later")


## Empty Sleeve: a thrown axe goes in and comes out harder; a blow is only slapped away, a hard one knocks it out of him.
func test_his_sleeve_takes_a_thrown_axe_and_gives_it_back() -> void:
	var sim := _sim(200, 320, "", "chief")
	var f: Fighter = sim.fighters[0]
	var g: Fighter = sim.fighters[1]
	_step(sim, N, 1, _in(SP))
	var took := false
	for k in 120:
		var near: bool = g.shot != 0 and absi(g.shot_x - f.x) < 70 * SUB
		_step(sim, _in(SP, 0, 127) if near and f.state != S.SPECIAL else N)
		if f.sleeve > 0:
			took = true
			break
	assert_true(took)
	assert_eq(f.percent, 0)
	_step(sim, N, 60)
	g.state = S.IDLE
	g.x = 290 * SUB
	_step(sim, _in(SP, 0, 127))
	assert_eq(f.move, _id(sim, "bow"))
	var hits := _of(_step(sim, N, 45), "hit")
	assert_eq([hits.size(), f.sleeve], [1, 0])
	assert_gt(int(g.percent), 6000)
	sim = _sim(200, 222)
	f = sim.fighters[0]
	f._start_special(_id(sim, "dspecial"))
	assert_eq(_of(_step(sim, N, 30), "hit").size(), 1, "a body in front of it is slapped")
	assert_eq(f.sleeve, 0)


## A late flick back turns the palm round, with breaths kept or without.
func test_he_turns_his_palm_round_with_a_breath_kept() -> void:
	for kept: int in [0, 40]:
		for up: int in [0, 60]:
			for late: int in [1, 2, 3]:
				var sim := _sim()
				var f: Fighter = sim.fighters[0]
				if up > 0:
					f.y -= up * SUB
					f.ground = -1
					f.state = S.AIR
				f.breath = kept
				_step(sim, _in(SP), late)
				_step(sim, _in(0, -127))
				assert_eq(f.facing, -1, "%d kept, %d up, %d late" % [kept, up, late])


## Every one of his fields is saved: a fight cut in two and put together again goes on the same.
func test_a_saved_fight_goes_on_the_same() -> void:
	var sim := _sim(200, 260, "", "chief")
	var other := Sim.new(2, 1, 99, Tuning.from_file(), null, PackedStringArray(["monk", "chief"]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 1500:
		var a := _in([0, SP, SP, AT, SP | SH, InputFrame.JUMP][rng.randi() % 6], [0, 127, -127][rng.randi() % 3], [0, 0, 127, -127][rng.randi() % 4])
		var b := _in([0, SP, AT][rng.randi() % 3], [0, 127, -127][rng.randi() % 3])
		var steps: int = rng.randi() % 12 + 1
		if k % 25 == 0:
			other.load_state(sim.save_state())
		for n in steps:
			sim.step(PackedInt32Array([a, b]))
			other.step(PackedInt32Array([a, b]))
		if sim.checksum() != other.checksum():
			fail_test("apart at %d" % k)
			return
	pass_test("1500 presses")
