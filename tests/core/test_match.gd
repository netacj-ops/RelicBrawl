extends GutTest
## MVP §5 steps 1 and 8, §8.2 and §10 (test_match.gd): a KO, the end of the match, events, and rollback while
## fighting: replays, a load on every frame, a fresh Sim loaded mid-fight, every field saved, the step's budget.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const S := Fighter.State
const N := InputFrame.NEUTRAL
const SUB := Fighter.SUB

# "The fight script" (MVP §10). The seed and the rates were picked so that it fights: hits, shield hits and KOs.
const FIGHT_SEED := 8
const FIGHT_FRAMES := 1800
const CHANGE := 125  # per mille a frame: a player picks a new input, else he holds the one he has
const PRESS: Array[int] = [400, 50, 150, 250, 50, 30, 150, 50]  # per mille, button bits 0 to 7: Attack to JUMP_BOTH
# The 31 new fields of MVP §7.
const NEW_FIELDS: Array[StringName] = [&"percent", &"move", &"charge", &"hit_mask", &"hitlag", &"stun", &"kb_speed",
	&"kb_angle", &"shield_hp", &"dodged", &"land_lag", &"guard_hits", &"shield_wait", &"rebound", &"tilt_x", &"tilt_y",
	&"dodge_stale", &"dodge_tick", &"dodge_rest", &"locks", &"kb_from", &"fly_f0", &"fly_f", &"sdi_wait", &"sdi_buf",
	&"short_hop", &"stale", &"smash_dir", &"flicks", &"top_fall", &"invincibility"]


static func _neutral(sim: Sim, steps: int = 1) -> void:
	var row := PackedInt32Array()
	row.resize(sim.fighters.size())
	row.fill(N)
	for k in steps:
		sim.step(row)


static func _run(sim: Sim, script: Array[PackedInt32Array], from: int, to: int) -> void:
	for k in range(from, to):
		sim.step(script[k])


static func _stand(sim: Sim, i: int, px: int, facing: int) -> Fighter:
	var f: Fighter = sim.fighters[i]
	f.spawn(px, 200)
	f.ground = 0
	f.state = S.IDLE
	f.facing = facing
	return f


## MVP §10's common setup: the attacker at centre stage facing right, the victim standing in jab1's reach.
static func _common() -> Sim:
	var sim := Sim.new(2, 1, 9, Tuning.new(), Fixture.moves())
	_stand(sim, 0, 240, 1)
	_stand(sim, 1, 260, -1)
	return sim


static func _of_type(sim: Sim, type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in sim.events:
		if e.type == type:
			out.append(e)
	return out


## Adds this step's hit, shield_hit and ko events to `counts`.
static func _tally(counts: Dictionary, sim: Sim) -> void:
	for e in sim.events:
		if counts.has(e.type):
			counts[e.type] += 1


## The fight script must really fight (MVP §10, §13): at least 10 hits, a shield hit and a KO.
func _assert_it_fights(counts: Dictionary) -> void:
	gut.p("the fight script: %s" % counts)
	assert_gte(counts.hit, 10, "it fights")
	assert_gte(counts.shield_hit, 1, "it fights")
	assert_gte(counts.ko, 1, "it fights")


## Four fighters, Lives 9, the fixture moves, standing 10 px apart at centre stage, the two pairs facing each other.
static func _fight_sim() -> Sim:
	var sim := Sim.new(4, 1, 9, Tuning.new(), Fixture.moves())
	for i in 4:
		_stand(sim, i, 225 + 10 * i, 1 if i < 2 else -1)
	return sim


## The fight script: seeded random inputs on every button bit, both sticks and the right stick's direction, with
## Tap Jump on for fighters 0 and 2. A player holds each input for a while, so shields stay up, smashes charge and
## runs reach the edges.
static func _fight_script(frames: int = FIGHT_FRAMES) -> Array[PackedInt32Array]:
	var r := Rng.new(FIGHT_SEED)
	var held := PackedInt32Array([N, N, N, N])
	var out: Array[PackedInt32Array] = []
	for k in frames:
		for p in 4:
			if r.chance_permille(CHANGE):
				held[p] = _random_input(r, p % 2 == 0)
		out.append(held.duplicate())
	return out


static func _random_input(r: Rng, tap_jump: bool) -> int:
	var buttons := 0
	for bit in PRESS.size():
		if r.chance_permille(PRESS[bit]):
			buttons |= 1 << bit
	var c: int = r.range_int(0, 4) if buttons & InputFrame.SMASH else InputFrame.C_NONE
	var sx: int = 0 if r.chance_permille(500) else _axis(r)  # often still, so the four stay close
	if buttons & InputFrame.SHIELD and r.chance_permille(500):
		return InputFrame.pack(InputFrame.SHIELD, 0, 0, InputFrame.C_NONE, tap_jump)  # a plain shield, there to be hit
	return InputFrame.pack(buttons, sx, _axis(r), c, tap_jump)


## A stick axis: at rest, pushed all the way, or anywhere.
static func _axis(r: Rng) -> int:
	var k: int = r.range_int(0, 3)
	if k == 0:
		return 0
	if k == 1:
		return 127 if r.chance_permille(500) else -127
	return r.range_int(-127, 127)


# --- KO and the end of the match (§5 steps 1 and 8) ---

## A review case (the full audit's MOVE-6): the stage is its own mirror, so the start must be too. Every fighter
## starts facing the middle; before, all faced right, and player 2 needed a dash back (2 frames) to run at player 1.
func test_every_fighter_starts_facing_the_middle() -> void:
	var s4 := Sim.new(4, 1, 3, Tuning.new(), Fixture.moves())
	var mid: int = (s4.stage.floor_left + s4.stage.floor_right) / 2
	for i in 4:
		assert_eq(s4.fighters[i].facing, 1 if s4.fighters[i].x < mid else -1, "player %d at %d px" % [i + 1, s4.fighters[i].x / SUB])
	var s2 := Sim.new(2, 1, 3, Tuning.new(), Fixture.moves())
	for i in 30:
		s2.step(PackedInt32Array([N, N]))
	var first: Array[int] = [-1, -1]  # the step each reaches dash speed on, both pushing toward the other
	for n in 10:
		s2.step(PackedInt32Array([InputFrame.pack(0, 127, 0), InputFrame.pack(0, -127, 0)]))
		for i in 2:
			if first[i] < 0 and absi(s2.fighters[i].vx) >= 1000:
				first[i] = n + 1
	assert_eq(first[1], first[0], "both dash at the other on the same frame")


func test_a_ko_takes_a_life_and_clears_percent() -> void:
	var sim := Sim.new(2, 1, 3, Tuning.new(), Fixture.moves())
	var f: Fighter = sim.fighters[0]
	f.x = sim.stage.blast_right + 10 * SUB
	f.y = 100 * SUB
	f.state = S.TUMBLE
	f.hitlag = 5  # frozen, so he is where he was put when the KO check runs
	f.percent = 87000
	f.stun = 40
	f.kb_speed = 2000
	f.kb_angle = 3000
	f.kb_from = 2
	f.fly_f0 = 9000
	f.fly_f = 9000
	f.invincibility = 50
	f.stale = Combat.push_stale(0, Moves.id_of("fsmash"), false)
	f.short_hop = 1
	f.sdi_wait = 2
	f.sdi_buf = 2
	var x := f.x
	var y := f.y
	_neutral(sim)
	var ko := _of_type(sim, "ko")
	assert_eq(ko.size(), 1)
	if ko.size() == 1:
		assert_eq([ko[0].player, ko[0].x, ko[0].y, ko[0].lives], [0, x, y, 2], "his position before the respawn")
	assert_eq([f.lives, f.percent, f.state], [2, 0, S.RESPAWN])
	assert_eq([f.hitlag, f.kb_speed, f.stun, f.invincibility], [0, 0, 0, 0])
	assert_eq([f.stale, f.kb_from, f.fly_f, f.short_hop, f.sdi_buf, f.sdi_wait], [0, 0, 0, 0, 0, -1])


## The Fable audit's L6: a KO also clears the ledge lockout, the waiting presses and the ledge drop's harder
## fast-fall flick (spawn(), MVP §7). The stick's ages and prev_input go on: they follow the hand, and an age set back
## to 0 under a held stick would read as a new flick.
func test_a_ko_clears_the_ledge_lockout_and_the_presses() -> void:
	var sim := Sim.new(2, 1, 3, Tuning.new(), Fixture.moves())
	var f: Fighter = sim.fighters[0]
	f.ledge_cooldown = 25
	f.ledge_drop = 9
	f.buffer = 0
	f.x_age = 3
	f.ko(Vector2i(240, 100))
	assert_eq([f.ledge_cooldown, f.ledge_drop, f.buffer, f.x_age], [0, 0, Fighter.BUFFER_EMPTY, 3])


func test_last_fighter_standing_wins() -> void:
	var sim := Sim.new(3, 1, 1)
	_neutral(sim, 10)
	assert_eq(sim.winner(), -1, "three fight")
	sim.fighters[0].spawn(700, 100)  # past the right line
	_neutral(sim)
	assert_eq(sim.winner(), -1, "two still fight")
	sim.fighters[2].spawn(-220, 100)  # past the left line
	_neutral(sim)
	assert_eq(sim.winner(), 1, "the survivor")
	sim = Sim.new(2, 1, 1)
	_neutral(sim, 10)
	sim.fighters[0].spawn(700, 100)
	sim.fighters[1].spawn(-220, 100)
	_neutral(sim)
	assert_eq(_of_type(sim, "ko").size(), 2, "both KO'd on one frame")
	assert_eq(sim.winner(), -2, "a draw, the stand-in for Sudden Death")
	sim = Sim.new(1, 1, 1)
	var seen: Array[int] = []
	for k in 30:
		if k == 10:
			sim.fighters[0].spawn(700, 100)
		_neutral(sim)
		if sim.winner() != -1:
			seen.append(k)
	assert_eq(sim.fighters[0].state, S.OUT)
	assert_eq(seen, [] as Array[int], "-1 for ever with one fighter")


func test_the_match_ends_at_the_last_ko() -> void:
	var sim := Sim.new(2, 1, 1)
	_neutral(sim, 10)
	sim.fighters[0].spawn(700, 100)  # past the right line
	_neutral(sim)
	var ko := _of_type(sim, "ko")
	assert_eq(ko.size(), 1)
	assert_eq(ko[0].player if ko.size() == 1 else -1, 0)
	assert_eq(sim.winner(), 1)
	var s := sim.save_state()
	var r := Rng.new(5)
	var wrong: Array[int] = []
	for k in 60:
		sim.step(PackedInt32Array([_random_input(r, true), _random_input(r, false)]))
		if not sim.events.is_empty() or sim.winner() != 1:
			wrong.append(k)
	assert_eq(wrong, [] as Array[int], "no event and the same winner on every step")
	var want := s.duplicate()
	want[0] = s[0] + 60
	assert_eq(sim.save_state(), want, "only the frame counts on")


# --- events (§8.2) ---

func test_events_are_cleared_every_step_and_not_saved() -> void:
	var sim := _common()
	var a: Fighter = sim.fighters[0]
	var v: Fighter = sim.fighters[1]
	sim.step(PackedInt32Array([InputFrame.pack(InputFrame.ATTACK, 0, 0), N]))
	for k in 20:
		if not sim.events.is_empty():
			break
		_neutral(sim)
	assert_eq(sim.events.size(), 1)
	assert_eq(_of_type(sim, "hit").size(), 1, "jab1's hit event on the hit step")
	var s := sim.save_state()
	var kept: Array[Dictionary] = sim.events.duplicate()
	sim.events.clear()
	assert_eq(sim.save_state(), s, "events are not state")
	sim.events = kept
	sim.load_state(s)
	assert_true(sim.events.is_empty(), "a load empties them")
	_neutral(sim)
	assert_true(a.hitlag > 0 and v.hitlag > 0, "both frozen")
	assert_true(sim.events.is_empty(), "the next step: nothing new")


# --- replays and rollback (§8.3) ---

func test_replay_with_attacks_gives_the_same_checksum_twice() -> void:
	var script := _fight_script()
	var a := _fight_sim()
	var xs: Array[int] = []
	for f in a.fighters:
		xs.append(f.x)
	assert_lte(xs.max() - xs.min(), 40 * SUB, "the four start within 40 px")
	var counts := {"hit": 0, "shield_hit": 0, "ko": 0}
	for k in FIGHT_FRAMES:
		a.step(script[k])
		_tally(counts, a)
	_assert_it_fights(counts)
	var b := _fight_sim()
	_run(b, script, 0, FIGHT_FRAMES)
	assert_eq(b.checksum(), a.checksum())
	assert_eq(b.save_state(), a.save_state())


func test_rollback_on_every_frame() -> void:
	var script := _fight_script()  # 1200 fought too little once Jump and a tap up became one jump (8 hits, TW1)
	var sim := _fight_sim()
	var counts := {"hit": 0, "shield_hit": 0, "ko": 0}
	var wrong: Array[int] = []
	for k in FIGHT_FRAMES:
		var s := sim.save_state()
		sim.step(script[k])
		var c := sim.checksum()
		sim.load_state(s)
		sim.step(script[k])
		_tally(counts, sim)
		if sim.checksum() != c:
			wrong.append(k)
	_assert_it_fights(counts)
	assert_eq(wrong, [] as Array[int], "frames whose second run differs")


func test_a_fresh_sim_loaded_mid_fight_stays_in_step() -> void:
	var script := _fight_script()
	var sim := _fight_sim()
	var copy: Sim = null
	var left := 0
	var counts := {"hit": 0, "shield_hit": 0, "ko": 0}
	var wrong: Array[int] = []
	for k in FIGHT_FRAMES:
		if k > 0 and k % 97 == 0:
			copy = Sim.new(4, 99, 1, sim.tuning, sim.moves)  # another seed and Lives: the load must bring both
			copy.load_state(sim.save_state())
			left = 60
		sim.step(script[k])
		_tally(counts, sim)
		if left > 0:
			copy.step(script[k])
			left -= 1
			if copy.checksum() != sim.checksum():
				wrong.append(k)
	_assert_it_fights(counts)
	assert_eq(wrong, [] as Array[int], "frames where the fresh Sim differs")


func test_every_public_fighter_variable_is_a_saved_field() -> void:
	var missing: Array[String] = []
	var seen := 0
	for prop in Fighter.new().get_property_list():
		if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not String(prop.name).begins_with("_"):
			seen += 1
			if not Fighter.FIELDS.has(StringName(prop.name)):
				missing.append(prop.name)
	assert_gt(seen, NEW_FIELDS.size(), "the list really holds Fighter's variables")
	assert_eq(missing, [] as Array[String])


func test_save_and_load_mid_combo() -> void:
	var sim := _common()
	var a: Fighter = sim.fighters[0]
	var v: Fighter = sim.fighters[1]
	var mash: Array[PackedInt32Array] = []  # Attack pressed every 4 frames
	for k in 100:
		mash.append(PackedInt32Array([InputFrame.pack(InputFrame.ATTACK, 0, 0) if k % 4 < 2 else N, N]))
	var k := 0
	while k < 30 and _of_type(sim, "hit").is_empty():
		sim.step(mash[k])
		k += 1
	assert_eq(_of_type(sim, "hit").size(), 1, "jab1 lands")
	assert_true(a.hitlag > 0 and v.hitlag > 0, "both frozen")
	var s := sim.save_state()
	var jab2 := 0
	for j in range(k, k + 60):
		sim.step(mash[j])
		for e in _of_type(sim, "hit"):
			jab2 += 1 if e.move == Moves.id_of("jab2") else 0
	assert_eq(jab2, 1, "jab2 lands after the save")
	var expected := sim.checksum()
	sim.load_state(s)
	for j in range(k, k + 60):
		sim.step(mash[j])
	assert_eq(sim.checksum(), expected)
	# test_sim.gd's rollback test, with the fight script.
	var script := _fight_script(900)  # 600 fought too little once Grab in the air air-dodges (attack audit #16)
	sim = _fight_sim()
	_run(sim, script, 0, 300)
	var saved := sim.save_state()
	_run(sim, script, 300, 600)
	expected = sim.checksum()
	sim.load_state(saved)
	assert_eq(sim.frame, 300)
	_run(sim, script, 300, 600)
	assert_eq(sim.checksum(), expected)


func test_every_new_field_survives_save_and_load() -> void:
	for name in NEW_FIELDS:
		assert_true(Fighter.FIELDS.has(name), "%s is saved" % name)
	var sim := _fight_sim()
	_run(sim, _fight_script(), 0, FIGHT_FRAMES)
	var copy := Sim.new(4, 99, 1, sim.tuning, sim.moves)
	copy.load_state(sim.save_state())
	for i in 4:
		for name in NEW_FIELDS:
			assert_eq(copy.fighters[i].get(name), sim.fighters[i].get(name), "P%d %s" % [i + 1, name])


func test_step_with_fighting_fits_the_budget() -> void:
	# PLAN §8.3: 4 fighters under 1 ms a step, so 8 re-simulated frames fit in a 16.7 ms frame.
	var script := _fight_script()
	var sim := _fight_sim()
	var start: int = Time.get_ticks_usec()
	_run(sim, script, 0, FIGHT_FRAMES)
	var used: int = Time.get_ticks_usec() - start
	gut.p("sim step with fighting: %d us" % (used / FIGHT_FRAMES))
	assert_lt(used, 1000 * FIGHT_FRAMES, "under 1 ms a step")


## Attack audit #41: rollback through a grab, pummel and throw, a clank and a footstool. Each frame is first stepped on a
## wrong guess of player 2's input, loaded back and stepped right; it must end exactly as a run that never guessed.
func test_rollback_through_grabs_clanks_and_footstools() -> void:
	var seen := {}
	for scene in 3:
		var sim := Sim.new(2, 1, 9, Tuning.new(), Fixture.moves())
		var a := _stand(sim, 0, 220, 1)
		var t := _stand(sim, 1, 240, -1)
		var script: Array[PackedInt32Array] = []
		for k in 60:
			script.append(PackedInt32Array([N, N]))
		if scene == 0:  # grab, pummel, then a forward throw
			script[0][0] = N | InputFrame.GRAB
			script[10][0] = N | InputFrame.ATTACK
			for k in range(40, 56):
				script[k][0] = InputFrame.pack(0, 127, 0)  # pushed until the pummel ends and the throw starts
				script[k][1] = InputFrame.pack(0, 0, -127)  # DI on the throw
		elif scene == 1:  # two ftilts meet
			t.x = 250 * SUB
			for f: Fighter in [a, t]:
				f.state = S.ATTACK
				f.move = Moves.id_of("ftilt")
				f.state_frame = -1
		else:  # a jump off his head
			a.x = t.x
			a.y = t.y - 44 * SUB
			a.ground = -1
			a.state = S.AIR
			a.jumps_left = 0
			script[0][0] = N | InputFrame.JUMP
		var start := sim.save_state()
		var ref := Sim.new(2, 1, 9, Tuning.new(), Fixture.moves())
		ref.load_state(start)
		for k in script.size():
			ref.step(script[k])
			for e in ref.events:
				seen[e.type] = true
			var s := sim.save_state()
			var wrong := script[k].duplicate()
			wrong[1] = N | InputFrame.SHIELD | InputFrame.JUMP
			sim.step(wrong)
			sim.load_state(s)
			sim.step(script[k])
			assert_eq(sim.checksum(), ref.checksum(), "scene %d frame %d" % [scene, k])
			if sim.checksum() != ref.checksum():
				break
	for type: String in ["grab", "pummel", "throw", "clank", "rebound", "footstool"]:
		assert_true(seen.has(type), type)


## Three players start and come back evenly spread (150, 240, 330 px), not on 4 players' third spot (210); four
## players keep 150, 210, 270, 330.
func test_three_players_spawn_and_respawn_evenly_spread() -> void:
	var sim := Sim.new(3, 1, 3, Tuning.new(), Fixture.moves())
	var xs := []
	var back := []
	for i in 3:
		xs.append(sim.fighters[i].x / SUB)
		back.append(sim.stage.respawns_px[i].x)
	xs.sort()
	back.sort()
	assert_eq(xs, [150, 240, 330])
	assert_eq(back, [150, 240, 330])
	var f: Fighter = sim.fighters[2]
	f.x = sim.stage.blast_right + 10 * SUB
	f.y = 100 * SUB
	f.state = S.TUMBLE
	f.hitlag = 5
	_neutral(sim)
	assert_eq([f.state, f.x / SUB], [S.RESPAWN, 240], "his respawn point too")
	var s4 := Sim.new(4, 1, 3, Tuning.new(), Fixture.moves())
	assert_eq([s4.fighters[2].x / SUB, s4.stage.respawns_px[2].x], [210, 215], "a 3-player match changed no other stage")
