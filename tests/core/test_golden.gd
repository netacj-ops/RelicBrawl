extends GutTest
## The golden replays (overhaul Stream 0): three recorded matches on the real content/, one per match-up, replayed
## from their inputs as data. Each frame's hash (the sim's checksum and its events) must equal the committed baseline,
## so any change to how the game plays shows up here. A fix that is meant to change play regenerates the baseline:
## run this file with RELIC_GOLDEN_WRITE=1 (only the coordinator does, at that merge).
##
## Replay file (tests/fixtures/replays/<name>.json): format, build, seed, fighters, stage, lives, inputs (one array of
## each player's packed input per frame) and hashes (one per frame).

const Lib := preload("res://tests/core/fuzz_lib.gd")
const DIR := "res://tests/fixtures/replays/"
const FORMAT := 1
const FRAMES := 2400
const MATCHES := [
	{"name": "ronin_ronin", "fighters": ["ronin", "ronin"], "stage": "colosseum", "seed": 22},
	{"name": "ronin_gladiator", "fighters": ["ronin", "gladiator"], "stage": "causeway", "seed": 31},
	{"name": "gladiator_gladiator", "fighters": ["gladiator", "gladiator"], "stage": "swamp", "seed": 14},
]
const LIVES := 3


func before_all() -> void:
	if OS.get_environment("RELIC_GOLDEN_WRITE") == "1":
		for m: Dictionary in MATCHES:
			_record(m)


## A fresh sim for a replay's start.
static func _sim(r: Dictionary) -> Sim:
	return Sim.new(r.fighters.size(), int(r.seed), int(r.lives), Tuning.from_file(), Moves.from_file(),
		PackedStringArray(r.fighters), String(r.stage))


## This frame's hash: the whole saved state and the events the step made.
static func _hash(sim: Sim) -> int:
	return hash([sim.checksum(), str(sim.events)])


static func _inputs(row: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for v in row:
		out.append(int(v))
	return out


## Plays the replay's inputs on a fresh sim; the per-frame hashes.
static func play(r: Dictionary) -> Array[int]:
	var sim := _sim(r)
	var out: Array[int] = []
	for row: Array in r.inputs:
		sim.step(_inputs(row))
		out.append(_hash(sim))
	return out


## Records match m: the fuzz generator's pressure mix drives both players, and its inputs are saved as data.
func _record(m: Dictionary) -> void:
	var r := {"format": FORMAT, "build": _build(), "seed": m.seed, "fighters": m.fighters, "stage": m.stage,
		"lives": LIVES, "inputs": [], "hashes": []}
	var sim := _sim(r)
	var gen = Lib.Gen.new(Lib.Mix.PRESSURE, m.fighters.size(), int(m.seed))
	for f in FRAMES:
		var inputs: PackedInt32Array = gen.next(sim)
		sim.step(inputs)
		r.inputs.append(Array(inputs))
		r.hashes.append(_hash(sim))
	var file := FileAccess.open(DIR + m.name + ".json", FileAccess.WRITE)
	file.store_string(JSON.stringify(r))
	file.close()
	gut.p("golden: wrote %s, %d frames" % [m.name, FRAMES])


static func _build() -> String:
	var out := []
	OS.execute("git", ["rev-parse", "--short", "HEAD"], out)
	return String(out[0]).strip_edges() if not out.is_empty() else ""


static func load_replay(name: String) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + name + ".json"))
	return data if data is Dictionary else {}


func test_every_golden_replay_plays_to_its_baseline() -> void:
	for m: Dictionary in MATCHES:
		var r := load_replay(m.name)
		assert_eq(int(r.get("format", -1)), FORMAT, "%s: the replay's format" % m.name)
		if r.is_empty():
			continue
		var got := play(r)
		var want: Array = r.hashes
		assert_eq(got.size(), want.size(), "%s: every frame" % m.name)
		var first := -1
		for f in mini(got.size(), want.size()):
			if got[f] != int(want[f]):
				first = f
				break
		assert_eq(first, -1, "%s: play changed from frame %d (regenerate only if the change is meant)" % [m.name, first])


func test_a_replay_plays_the_same_twice() -> void:
	var r := load_replay(MATCHES[1].name)
	assert_false(r.is_empty(), "the replay is there")
	assert_eq(play(r), play(r), "two runs, the same hashes")


func test_the_matches_really_fight() -> void:
	for m: Dictionary in MATCHES:
		var r := load_replay(m.name)
		var sim := _sim(r)
		var hits := 0
		var kos := 0
		for row: Array in r.inputs:
			sim.step(_inputs(row))
			for e in sim.events:
				hits += 1 if e.type == "hit" else 0
				kos += 1 if e.type == "ko" else 0
		assert_gt(hits, 10, "%s: hits" % m.name)
		assert_gt(kos, 0, "%s: a KO" % m.name)


## Rollback: from frame 30 on, a re-step of 1 to 8 frames (a load of the saved state, then the same inputs again) at
## places a seeded draw picks. The hashes must equal the straight run's.
func test_re_steps_on_the_golden_change_nothing() -> void:
	var rng := RandomNumberGenerator.new()
	for m: Dictionary in MATCHES:
		var r := load_replay(m.name)
		var want := play(r)
		rng.seed = int(r.seed)
		var sim := _sim(r)
		var states: Array[PackedInt64Array] = [sim.save_state()]  # states[k]: the state before frame k's step
		var got: Array[int] = []
		var f := 0
		var n: int = r.inputs.size()
		var re_steps := 0
		while f < n:
			if f >= 30 and rng.randi_range(0, 9) == 0:
				var back := rng.randi_range(1, 8)
				sim.load_state(states[f - back])
				states.resize(f - back + 1)
				got.resize(f - back)
				f -= back
				re_steps += 1
			sim.step(_inputs(r.inputs[f]))
			got.append(_hash(sim))
			states.append(sim.save_state())
			f += 1
		assert_gt(re_steps, 20, "%s: re-steps happened" % m.name)
		assert_eq(got, want, "%s: with re-steps, the same hashes" % m.name)
