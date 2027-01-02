extends GutTest
## MVP §5 steps 1 and 8, §8.2 and §10 (test_match.gd): a KO, the end of the match, events, and rollback while
## fighting: replays, a load on every frame, a fresh Sim loaded mid-fight, every field saved, the step's budget.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const S := Fighter.State
const N := InputFrame.NEUTRAL
const SUB := Fighter.SUB

# "The fight script" (MVP §10). The seed and the rates were picked so that it fights: hits, shield hits and KOs.
static var seeded := 8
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
	var r := Rng.new(seeded)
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
func test_seeds() -> void:
	var said := ""
	for s in range(1, 31):
		seeded = s
		var counts := {"hit": 0, "shield_hit": 0, "ko": 0}
		var sim := _fight_sim()
		for row in _fight_script():
			sim.step(row)
			_tally(counts, sim)
		said += " %d:%d/%d/%d" % [s, counts.hit, counts.shield_hit, counts.ko]
	assert_eq(said, "", "MATCH" + said)


