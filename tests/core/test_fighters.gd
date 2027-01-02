extends GutTest
## More than one fighter (content/fighters): each player's moves and tuning are his own, and a sim started with
## the same names steps the same way, also through a rollback.

const N := InputFrame.NEUTRAL
const NAMES := ["gladiator", "ronin"]


func _sim(names: Array = NAMES, tuning: Tuning = null) -> Sim:
	return Sim.new(names.size(), 1, 9, tuning if tuning != null else Tuning.new(), null, PackedStringArray(names))


## On the floor, standing, at x px: a fresh fighter is still on his spawn platform.
static func _place(g: Fighter, px: int, facing: int) -> void:
	g.spawn(px, 200)
	g.ground = 0
	g.state = Fighter.State.IDLE
	g.state_frame = 0
	g.facing = facing


func test_the_fighter_files_load() -> void:
	assert_eq(Sim.fighter_list(), PackedStringArray(["celtic_champion", "chief", "han_vanguard", "huscarl", "immortal", "impi", "jaguar", "knight", "legionary", "medjay", "monk", "pirate", "ronin", "shinobi"]))
	for name: String in Sim.fighter_list():
		var def: Dictionary = Sim.fighter_def(name)
		assert_false(def.is_empty(), name)
		var moves := Moves.from_file(Sim.MOVES_DIR + def.moves + ".json")
		assert_eq(moves.errors, PackedStringArray(), name + "'s moves")
		assert_false(moves.is_empty(), name + "'s moves")
	assert_eq(Sim.fighter_def("nobody"), {})
	assert_eq(Sim.fighter_def("../tuning"), {})


func test_each_fighter_has_his_own_moves_and_tuning() -> void:
	var sim := _sim()
	var g: Fighter = sim.fighters[0]
	var r: Fighter = sim.fighters[1]
	assert_eq(g._t.walk_speed, 264, "only his walk is his own")
	assert_eq([g._t.weight, g._t.run_speed], [sim.tuning.weight, sim.tuning.run_speed], "the rest is the sim's")
	assert_eq([r._t.weight, r._t.walk_speed, r._t.dash_speed, r._t.run_speed, r._t.air_speed], [90, 520, 1205, 1125, 650])
	assert_eq(r._t.gravity, sim.tuning.gravity, "the rest is the sim's")
	var jab := Moves.id_of("jab1")
	assert_ne(g._moves, r._moves)
	assert_eq(g._moves.get_move(jab).hitboxes[1].x, Moves.from_file(Sim.MOVES_DIR + "short_sword.json").get_move(jab).hitboxes[1].x)
	assert_eq(r._moves.get_move(jab).hitboxes[1].x, 35, "katana.json's jab tip on its first frame (on the drawn blade)")


func test_two_ronins_share_one_moves_file() -> void:
	var sim := _sim(["ronin", "ronin"])
	assert_same(sim.fighters[0]._moves, sim.fighters[1]._moves)


func test_a_tuning_change_reaches_the_overridden_fighter_but_keeps_his_values() -> void:
	var sim := _sim()
	sim.tuning.gravity += 7
	sim.tuning.walk_speed = 500
	sim.tuning.run_speed = 900
	sim.apply_tuning()  # what the F4 panel and F5 do
	var r: Fighter = sim.fighters[1]
	assert_eq(r._t.gravity, sim.tuning.gravity)
	assert_eq(r._t.walk_speed, 520, "his own walk stays on top")
	assert_eq([sim.fighters[0]._t.walk_speed, sim.fighters[0]._t.run_speed], [264, 900], "the Gladiator: his walk his own, the run the sim's")


func test_the_ronin_walks_faster_by_his_own_data() -> void:
	var sim := _sim()
	var from: Array[int] = [sim.fighters[0].x, sim.fighters[1].x]
	var walk := InputFrame.pack(0, 50, 0)  # a part push: a walk, not a dash
	for i in 40:
		sim.step(PackedInt32Array([walk, InputFrame.pack(0, -50, 0)]))
	var g: int = sim.fighters[0].x - from[0]
	var r: int = from[1] - sim.fighters[1].x
	assert_gt(g, 0)
	assert_gt(r, g, "750 against 618 sub-px a frame")


func test_his_jab_swings_his_own_hitboxes() -> void:
	var sim := _sim()
	_place(sim.fighters[0], 100, 1)
	_place(sim.fighters[1], 250, 1)
	var press := InputFrame.pack(InputFrame.ATTACK, 0, 0)
	sim.step(PackedInt32Array([press, press]))
	var seen := [0, 0]
	for i in 12:
		sim.step(PackedInt32Array([N, N]))
		for p in 2:
			var out := {}  # by id: one that changes its place also has the ways of its two ends
			for b in sim.hitboxes(p):
				out[sim.fighters[p]._now().hitboxes[b[5]].id] = true
			seen[p] = maxi(seen[p], out.size())
	for p in 2:  # one box a hit id at a time: a box that follows the drawn blade is one entry a drawing
		var ids := {}
		for h: Moves.Hitbox in sim.fighters[p]._moves.get_move(Moves.id_of("jab1")).hitboxes:
			ids[h.id] = true
		assert_eq(seen[p], ids.size())


## The victim's weight sets the launch: the lighter Ronin flies faster from the same hit.
func test_knockback_uses_the_victims_weight() -> void:
	var speeds: Array[int] = []
	for victim: String in ["gladiator", "ronin"]:
		var sim := _sim(["gladiator", victim])
		var a: Fighter = sim.fighters[0]
		var t: Fighter = sim.fighters[1]
		_place(a, 150, 1)
		_place(t, 174, -1)
		t.percent = 100000
		sim.step(PackedInt32Array([InputFrame.pack(InputFrame.ATTACK, 0, 0), N]))
		var speed := 0
		for i in 20:
			sim.step(PackedInt32Array([N, N]))
			speed = maxi(speed, t.kb_speed)
		speeds.append(speed)
	assert_gt(speeds[0], 0, "the jab landed")
	assert_gt(speeds[1], speeds[0], "weight 90 against 100")


## A save, steps, a load and the same steps again: the same state, with two different fighters.
func test_rollback_with_two_fighters_replays_exactly() -> void:
	var sim := _sim(["ronin", "gladiator"])
	var plan: Array[PackedInt32Array] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 400:
		plan.append(PackedInt32Array([InputFrame.pack(rng.randi() & 0x4F, rng.randi_range(-127, 127), rng.randi_range(-127, 127)),
			InputFrame.pack(rng.randi() & 0x4F, rng.randi_range(-127, 127), rng.randi_range(-127, 127))]))
	for i in 100:
		sim.step(plan[i])
	var saved := sim.save_state()
	for i in range(100, 400):
		sim.step(plan[i])
	var end := sim.checksum()
	sim.load_state(saved)
	for i in range(100, 400):
		sim.step(plan[i])
	assert_eq(sim.checksum(), end)
	var straight := _sim(["ronin", "gladiator"])
	for i in 400:
		straight.step(plan[i])
	assert_eq(straight.checksum(), end, "a new sim with the same names and inputs")
	var swapped := _sim(["gladiator", "ronin"])
	for i in 400:
		swapped.step(plan[i])
	assert_ne(swapped.checksum(), end, "the names matter: they are start state")


## A fighter file's tuning is checked as it loads: an unknown key and a value that is not a whole number are both
## refused (int() would cut 92.5 to 92), and his other values still apply.
func test_a_bad_tuning_override_is_refused() -> void:
	var sim := _sim()
	sim._overrides[1] = {"no_such_value": 5, "weight": 92.5, "walk_speed": 800.0}
	sim.apply_tuning()
	assert_push_error("Fighter ronin's tuning")
	var r: Fighter = sim.fighters[1]
	assert_eq(r._t.errors.size(), 2, str(r._t.errors))
	assert_eq(r._t.weight, sim.tuning.weight, "92.5 refused: the sim's weight stays")
	assert_eq(r._t.walk_speed, 800, "800.0 is a whole number: JSON gives every number as a float")


# --- the Knight (docs/fighters/knight_moveset.md): a heavyweight, slow and committal ---

func test_the_knights_data() -> void:
	var def: Dictionary = Sim.fighter_def("knight")
	assert_eq(def.get("moves"), "longsword")
	var moves := Moves.from_file(Sim.MOVES_DIR + "longsword.json")
	assert_eq(moves.errors, PackedStringArray())
	assert_eq(moves.list.size(), Moves.NAMES.size() + 15, "all 16 moves, four specials and what they go on to")
	assert_eq(Array(moves.grab.boxes[0]).slice(0, 3), [8, 9, 37], "his standing grab: out on 8 and 9, 37 long")


## His body is his own file's: knight_moveset.md, "Body".
func test_the_knight_is_a_heavyweight_by_his_own_data() -> void:
	var sim := _sim(["gladiator", "knight"])
	var k: Fighter = sim.fighters[1]
	var want := {"weight": 130, "walk_speed": 420, "dash_speed": 990, "run_speed": 777, "air_speed": 536, "gravity": 63,
		"fall_max": 1010, "fast_fall": 1615, "short_hop": 943, "full_hop_boost": 1830, "full_hop_rise": 911,
		"air_jump": 1373, "landing_frames": 2, "heavy_landing_frames": 5, "traction": 48,
		"walk_accel_base": 75, "walk_accel_add": 60, "air_accel_add": 44}
	for key: String in want:
		assert_eq(k._t.get(key), want[key], key)
	assert_eq(k._t.errors, PackedStringArray(), "every value is inside content/tuning.json's limits")
	assert_eq(k._moves.get_move(Moves.id_of("fsmash")).charge, 9, "longsword.json: the Zornhau's guard")


## In the game everybody starts, stops and turns as quickly as he did alone; the Immortal a little slower.
func test_everybody_starts_and_stops_quickly() -> void:
	var usual := Tuning.from_file()
	assert_eq(usual.errors, PackedStringArray())
	for who in Sim.fighter_list():
		var sim := Sim.new(2, 1, 3, usual, null, PackedStringArray([who, who]))
		var t: Tuning = sim.fighters[0]._t
		assert_eq([t.dash_first, t.stop_brake, t.run_turn_brake, t.skid_dash_frame, t.run_accel_base, t.run_accel_add, t.turn_frames],
			[60, 170 if who == "immortal" else 200, 400, 4, 40, 80, 4 if who == "immortal" else 3], who)


func test_nobody_is_as_heavy_as_the_knight() -> void:
	var his: int = Sim.fighter_def("knight").tuning.weight
	for who in Sim.fighter_list():
		if who != "knight":
			assert_lt(int(Sim.fighter_def(who).get("tuning", {}).get("weight", 100)), his, who)


## The same jab sends the 130 Knight away slower than the 100 Gladiator.
func test_the_knight_flies_less_far_from_the_same_hit() -> void:
	var speeds: Array[int] = []
	for victim: String in ["gladiator", "knight"]:
		var sim := _sim(["gladiator", victim])
		var t: Fighter = sim.fighters[1]
		_place(sim.fighters[0], 150, 1)
		_place(t, 174, -1)
		t.percent = 100000
		sim.step(PackedInt32Array([InputFrame.pack(InputFrame.ATTACK, 0, 0), N]))
		var speed := 0
		for i in 20:
			sim.step(PackedInt32Array([N, N]))
			speed = maxi(speed, t.kb_speed)
		speeds.append(speed)
	assert_gt(speeds[1], 0, "the jab landed")
	assert_lt(speeds[1], speeds[0], "weight 130 against 100")


## His jumps are lower than the Gladiator's (knight_moveset.md, "Body": hops about 77 %, the double jump about 80 %).
## Measured 2026-12-18: short hop 76 %, full hop 77 %, double jump 79 %. full_hop_boost was trimmed from the doc's
## starting 2392 to 1830 for it, as the doc asks ("measure the real heights in the sim and trim").
func test_the_knight_jumps_lower() -> void:
	var rise := {}  # fighter -> [short hop, full hop, double jump] in sub-pixels
	for who: String in ["gladiator", "knight"]:
		rise[who] = []
		for kind: String in ["short", "full", "double"]:
			var sim := _sim(["ronin", who])
			var f: Fighter = sim.fighters[1]
			_place(sim.fighters[0], 60, 1)
			_place(f, 240, 1)
			var jump := PackedInt32Array([N, InputFrame.pack(InputFrame.JUMP, 0, 0)])
			var none := PackedInt32Array([N, N])
			for i in (2 if kind == "short" else 12):  # let go in the jumpsquat: a short hop
				sim.step(jump)
			for i in 3:
				sim.step(none)
			var top := f.y
			while f.vy < 0:
				sim.step(none)
				top = mini(top, f.y)
			if kind == "double":
				var from := f.y
				sim.step(jump)  # the air jump, at the top of the hop
				for i in 60:
					sim.step(none)
					top = mini(top, f.y)
				rise[who].append(from - top)
			else:
				rise[who].append(200 * Fighter.SUB - top)
	var pct: Array[int] = []
	for k in 3:
		pct.append(rise.knight[k] * 100 / rise.gladiator[k])
	assert_between(pct[0], 72, 82, "short hop: %d %% of the Gladiator's" % pct[0])
	assert_between(pct[1], 72, 82, "full hop: %d %% of the Gladiator's" % pct[1])
	assert_between(pct[2], 74, 86, "double jump: %d %% of the Gladiator's" % pct[2])


## One Knight forward smash on a standing Gladiator 58 px ahead (past the haft): the edge of the arc hits once, and the blade's
## late hit in the floor does not hit him again. A Gladiator that was intangible through the arc takes the late hit.
func test_the_forward_smash_late_floor_hit_lands_only_when_the_arc_missed() -> void:
	var t := Tuning.new()
	var hits: Array = []  # [the damages with him tangible, the damages with him intangible through the arc]
	for dodge: bool in [false, true]:
		var sim := _sim(["knight", "gladiator"])
		var k: Fighter = sim.fighters[0]
		var g: Fighter = sim.fighters[1]
		_place(k, 150, 1)
		_place(g, 208, -1)
		var got: Array[int] = []
		sim.step(PackedInt32Array([InputFrame.pack(InputFrame.ATTACK, 127, 0), N]))
		assert_eq(k._moves.get_move(k.move).name, "fsmash")
		for i in 70:
			if dodge and k.state_frame <= 27:
				g.invuln = 2  # a spot dodge's intangible frames, without the dodge
			sim.step(PackedInt32Array([N, N]))
			for e in sim.events:
				if e.type == "hit" and e.attacker == 0:
					got.append(e.damage)
		hits.append(got)
	var edge: int = Combat.staled(Combat.charged(185, 0, false, t), Combat.FRESH) * 12 / 10  # 18.5 %, fresh, one on one
	var late: int = Combat.staled(Combat.charged(110, 0, false, t), Combat.FRESH) * 12 / 10  # 11 %
	assert_eq(hits[0], [edge], "the edge, once")
	assert_eq(hits[1], [late], "the floor hit, once")


## His jab string is a sword jab string, three slashes (knight_moveset.md, "Tuning pass 1"): long, and
## it pays for the reach with damage. Tapped Attack lands all three on a fighter standing anywhere from against him to
## 40 px away (tapped: jab 3 needs a fresh press, decision 77): 2.5, 2.5, then the finisher's 4 % (its edge; its 3 % haft
## is inside a standing enemy's push body, MVP §5 step 2b). Fresh, one on one: x 1.2.
func test_his_jabs_are_three_slashes_that_link_at_any_range() -> void:
	var t := Tuning.new()
	var dmg: Array = []
	for d: int in [25, 40]:
		dmg.append(Combat.staled(Combat.charged(d, 0, false, t), Combat.FRESH) * 12 / 10)
	for gap: int in [0, 12, 24, 40]:
		var sim := _sim(["knight", "gladiator"])
		_place(sim.fighters[0], 150, 1)
		_place(sim.fighters[1], 150 + gap, -1)
		var got: Array = []
		for i in 80:
			sim.step(PackedInt32Array([InputFrame.pack(InputFrame.ATTACK, 0, 0) if i % 2 == 0 else N, N]))  # tapped: jab 3 needs a fresh press (decision 77)
			for e in sim.events:
				if e.type == "hit" and e.attacker == 0:
					got.append(e.damage)
		assert_eq(got, [dmg[0], dmg[0], dmg[1]], "from %d px" % gap)


## Jab 1 holds him until jab 2 arrives (its 25/15 launch, as the other fighters' first jab): a Gladiator who holds
## Shield from the first hit on still takes the second on the body.
func test_his_second_jab_beats_a_shield_raised_after_the_first() -> void:
	for gap: int in [0, 12, 24, 40]:
		var sim := _sim(["knight", "gladiator"])
		_place(sim.fighters[0], 150, 1)
		_place(sim.fighters[1], 150 + gap, -1)
		var got := PackedStringArray()
		for i in 40:
			var guard: int = N if got.is_empty() else InputFrame.pack(InputFrame.SHIELD, 0, 0)
			sim.step(PackedInt32Array([InputFrame.pack(InputFrame.ATTACK, 0, 0) if i % 2 == 0 else N, guard]))
			for e in sim.events:
				if e.type == "hit" and e.attacker == 0:
					got.append(Moves.NAMES[e.move])
		assert_eq(got.slice(0, 2), PackedStringArray(["jab1", "jab2"]), "from %d px" % gap)


## His up tilt's blade rises through whoever stands right in front of him (it once passed over another Knight's head).
func test_his_up_tilt_hits_a_fighter_standing_against_him() -> void:
	for other: String in ["knight", "gladiator", "ronin"]:
		for gap: int in [0, 12, 24]:
			var sim := _sim(["knight", other])
			_place(sim.fighters[0], 150, 1)
			_place(sim.fighters[1], 150 + gap, -1)
			sim.fighters[0]._start_attack(Moves.id_of("utilt"), 1)
			var hits := 0
			for i in 30:
				sim.step(PackedInt32Array([N, N]))
				for e in sim.events:
					if e.type == "hit" and e.attacker == 0:
						hits += 1
			assert_eq(hits, 1, "%s from %d px" % [other, gap])


## His back air's blade comes down low behind him: from a short hop it hits a standing fighter 40 px back (it once
## swung over his head).
func test_his_short_hop_back_air_hits_a_standing_fighter_behind_him() -> void:
	for other: String in ["knight", "gladiator", "ronin"]:
		for gap: int in [24, 40]:
			var sim := _sim(["knight", other])
			_place(sim.fighters[0], 200, 1)
			_place(sim.fighters[1], 200 - gap, 1)
			var hits := PackedStringArray()
			for i in 60:
				var press: int = InputFrame.JUMP | InputFrame.ATTACK if i == 0 else 0
				sim.step(PackedInt32Array([InputFrame.pack(press, -127 if i < 4 else 0, 0), N]))
				for e in sim.events:
					if e.type == "hit" and e.attacker == 0:
						hits.append(Moves.NAMES[e.move])
			assert_eq(hits, PackedStringArray(["bair"]), "%s from %d px" % [other, gap])


## The forward smash holds its guard (frame 9, the sword drawn back over his shoulder) while Attack is held.
func test_the_forward_smash_holds_its_guard_while_charging() -> void:
	var sim := _sim(["knight", "gladiator"])
	var k: Fighter = sim.fighters[0]
	_place(k, 150, 1)
	_place(sim.fighters[1], 300, -1)
	var smash := InputFrame.pack(InputFrame.ATTACK, 127, 0)
	var at_guard := 0
	for i in 40:
		sim.step(PackedInt32Array([smash if i == 0 else InputFrame.pack(InputFrame.ATTACK, 0, 0), N]))
		at_guard += int(k.state == Fighter.State.ATTACK and k.state_frame == 9)
	assert_eq(at_guard, 40 - 9, "every step from frame 9 on")


## The Knight in a rollback: a save, steps, a load and the same steps again give the same state.
func test_rollback_with_the_knight_replays_exactly() -> void:
	var sim := _sim(["knight", "ronin"])
	var plan: Array[PackedInt32Array] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 400:
		plan.append(PackedInt32Array([InputFrame.pack(rng.randi() & 0x4F, rng.randi_range(-127, 127), rng.randi_range(-127, 127)),
			InputFrame.pack(rng.randi() & 0x4F, rng.randi_range(-127, 127), rng.randi_range(-127, 127))]))
	for i in 100:
		sim.step(plan[i])
	var saved := sim.save_state()
	for i in range(100, 400):
		sim.step(plan[i])
	var end := sim.checksum()
	sim.load_state(saved)
	for i in range(100, 400):
		sim.step(plan[i])
	assert_eq(sim.checksum(), end)


## Every move of every fighter ends by itself: on a miss, on a shield, with its button held, and in the air. A new
## fighter's file is in here as soon as he is no draft.
func test_every_move_ends_by_itself() -> void:
	var stuck := PackedStringArray()
	for who: String in Sim.fighter_list():
		var sim := _sim([who, "gladiator"])
		sim.start_left = 0
		var f: Fighter = sim.fighters[0]
		var foe: Fighter = sim.fighters[1]
		for id in Moves.NAMES.size() + (Moves.SPECIALS.size() if f._moves.has_specials else 0):
			var special: bool = id >= Moves.NAMES.size()
			var aerial: bool = id < Moves.NAMES.size() and Moves.NAME_KINDS[id] == Moves.Kind.AERIAL
			var button: int = InputFrame.SPECIAL if special else InputFrame.ATTACK
			for way: String in ["miss", "shield", "held", "air"]:
				if f._moves.get_move(id) == null or (way == "air" and not (special or aerial)):
					continue
				_place(f, 200, 1)
				_place(foe, 400 if way == "miss" or way == "air" else 224, -1)
				f.stun = 0
				if way == "air" or aerial:
					f.ground = -1
					f.state = Fighter.State.AIR
					f.y -= (180 if way == "air" else 30) * Fighter.SUB
				if special:
					f._start_special(id)
				elif aerial:
					f._start_aerial(id)
				else:
					f._start_attack(id, 1)
				var left: int = Fighter.SUN_FULL + 300 if way == "held" and f._moves.sun >= 0 else 600  # the sun is gathered as long as he holds
				while left > 0 and f.state in [Fighter.State.ATTACK, Fighter.State.AIR_ATTACK, Fighter.State.SPECIAL]:
					var on: bool = way == "held" and not (left <= 300 and f._moves.get_move(f.move).hold_keep)  # what waits for the button is let go in the end
					sim.step(PackedInt32Array([InputFrame.pack(button, 0, 0) if on else N,
							InputFrame.pack(InputFrame.SHIELD, 0, 0) if way == "shield" else N]))
					left -= 1
				if left == 0:
					stuck.append("%s %s (%s)" % [who, f._moves.names[id], way])
	assert_eq(stuck, PackedStringArray(), "moves that never end")


## The stage select reads the picks' moves before the fight (Sim.read_ahead): the fight is the same to the last number.
func test_moves_read_ahead_change_nothing() -> void:
	var hashes := []
	for ahead in [false, true]:
		Sim._read.clear()
		if ahead:
			assert_true(Sim.read_ahead("knight"))
			assert_false(Sim.read_ahead("knight"), "once")
			assert_false(Sim.read_ahead("nobody"))
		var sim := Sim.new(2, 7, 3, null, null, PackedStringArray(["knight", "monk"]), "temple")
		sim.start_left = 0
		for t in 600:
			var stick: int = [128, 255, 255, 1][t / 40 % 4]
			sim.step(PackedInt32Array([[0, InputFrame.ATTACK, InputFrame.SPECIAL][t / 25 % 3] | (stick << 8) | (128 << 16), N]))
		hashes.append(sim.checksum())
	assert_eq(hashes[0], hashes[1])
	Sim._read.clear()
