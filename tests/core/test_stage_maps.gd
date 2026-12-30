extends GutTest
## The new maps (core/stage.gd DECKS and THIN, redesigns/stages2): each layout builds, its thin
## platforms take a landing, a jump up through them and a drop with a down flick, its blast lines and spawns sit
## where the plan says; and the quay's moving platform (Stage.MOVING, Sim._move_platforms). Tuning.new(), no moves.

const S := Fighter.State
const SUB := Fighter.SUB
const N := InputFrame.NEUTRAL
const J := InputFrame.NEUTRAL | InputFrame.JUMP
const MAPS: PackedStringArray = ["cloudstep", "hotgates", "steppe", "citadel", "oldstones", "quay", "montsaintmichel",
	"harlech", "hohenwerfen", "malbork", "grove", "fleet"]
const SHIPPED: PackedStringArray = ["", "colosseum", "fjord", "temple", "castle", "pyramid", "causeway", "swamp"]


func _sim(id: String, players := 1) -> Sim:
	var sim := Sim.new(players, 1, 99, Tuning.new(), null, PackedStringArray(), id)
	sim.stage.hazards = false  # the quay's platform rests, but in the tests of its ride
	return sim


func _hold(sim: Sim, input: int, frames := 1) -> void:
	var all := PackedInt32Array()
	all.resize(sim.fighters.size())
	all.fill(input)
	for i in frames:
		sim.step(all)


func test_every_map_builds_and_the_shipped_stages_keep_no_platforms() -> void:
	for id in MAPS:
		var st := Stage.new(id)
		assert_eq(st.platforms.size(), Array(Stage.THIN.get(id, [])).size(), "%s: its thin platforms" % id)
		assert_eq(st.floor_y, 200 * SUB, "%s: the floor's top stays at 200" % id)
		assert_false(st.walk_off, "%s: two ledges" % id)
		for p in st.platforms:
			assert_between((p.y - p.x) / SUB, 70, 150, "%s: 70 to 150 px wide" % id)
			assert_gte((p.x - st.floor_left) / SUB, 10, "%s: 10 px in from the left ledge" % id)
			assert_gte((st.floor_right - p.y) / SUB, 10, "%s: and from the right" % id)
			assert_gt(p.z, 76 * SUB, "%s: under the respawn points" % id)
	for id in SHIPPED:
		assert_eq(Stage.new(id).platforms.size(), 0, "\"%s\" keeps no thin platform" % id)
		assert_false(Stage.MOVING.has(id), "and no moving one")


func test_the_side_lines_are_190_px_past_the_ledges_and_the_spawns_stand_on_the_floor() -> void:
	for id in MAPS:
		var sim := _sim(id, 4)
		var st: Stage = sim.stage
		assert_eq(st.floor_left - st.blast_left, 190 * SUB, "%s: the left line" % id)
		assert_eq(st.blast_right - st.floor_right, 190 * SUB, "%s: the right line" % id)
		assert_lt(st.blast_left, 0, "%s: off the screen" % id)
		assert_gt(st.blast_right, 480 * SUB, "%s: off the screen" % id)
		for p in st.spawns_px:
			assert_eq(p.y * SUB, st.floor_y, "%s: a spawn on the floor" % id)
			assert_gte(mini(p.x * SUB - st.floor_left, st.floor_right - p.x * SUB), 20 * SUB, "%s: 20 px from a ledge" % id)
		_hold(sim, N, 20)
		for f in sim.fighters:
			assert_eq(f.ground, 0, "%s: every fighter stands on the floor" % id)


## No respawn plate comes down onto a platform: 56 px over each one or 24 px outside its ends (the plate is 24 px wide,
## a drawn fighter 44.5 px tall), for 2 to 8 players.
func test_no_respawn_point_is_over_a_high_platform() -> void:
	for id in MAPS:
		for n in range(2, 9):
			var st: Stage = _sim(id, n).stage
			for i in n:
				var r: Vector2i = st.respawns_px[i]
				for p in st.platforms:
					assert_true(p.z / SUB - r.y >= 56 or r.x <= p.x / SUB - 24 or r.x >= p.y / SUB + 24,
						"%s, %d players, seat %d: x %d over platform %s" % [id, n, i, r.x, p / SUB])


## Five to eight start in a row on the floor, apart and off the ledges, and come back apart; which maps have the room.
func test_every_map_places_eight() -> void:
	for id: String in Array(SHIPPED) + Array(MAPS):
		for n in range(5, 9):
			var sim := _sim(id, n)
			var st: Stage = sim.stage
			for i in n:
				assert_eq(st.spawns_px[i].y * SUB, st.floor_y)
				assert_gte(mini(st.spawns_px[i].x * SUB - st.floor_left, st.floor_right - st.spawns_px[i].x * SUB), 20 * SUB, "%s, %d: 20 px from a ledge" % [id, n])
				for k in i:
					assert_gte(absi(st.spawns_px[i].x - st.spawns_px[k].x), 28, "%s, %d: seats %d and %d" % [id, n, k, i])
					assert_gte(absi(st.respawns_px[i].x - st.respawns_px[k].x), 24, "%s, %d: back, seats %d and %d" % [id, n, k, i])
	var all: Array = Array(SHIPPED.slice(1)) + Array(MAPS)
	assert_eq(all.filter(Stage.holds.bind(4)).size(), 19)
	assert_eq(all.filter(Stage.holds.bind(5)).size(), 19)
	assert_eq(all.filter(func(id: String) -> bool: return not Stage.holds(id, 6)), ["hotgates"])
	assert_eq(all.filter(Stage.holds.bind(8)), ["causeway", "cloudstep", "steppe", "citadel", "oldstones", "quay", "harlech", "hohenwerfen", "malbork", "grove"])
	assert_eq(all.filter(Stage.holds.bind(7)), all.filter(Stage.holds.bind(8)) + ["fleet"])


func test_a_fighter_lands_on_each_platform_jumps_up_through_it_and_drops_with_a_flick() -> void:
	for id: String in Stage.THIN:
		for k: int in Stage.THIN[id].size():
			var sim := _sim(id)
			var f: Fighter = sim.fighters[0]
			var p: Vector3i = sim.stage.platforms[k]
			var mid: int = (p.x + p.y) / 2 / SUB
			var what := "%s platform %d" % [id, k]
			f.spawn(mid, p.z / SUB - 12)
			_hold(sim, N, 20)
			assert_eq(f.ground, k + 1, what + ": dropped on it, he lands")
			assert_eq(f.y, p.z, what + ": on its top")
			_hold(sim, InputFrame.pack(0, 0, 127))
			_hold(sim, N, 60)
			assert_ne(f.ground, k + 1, what + ": a down flick drops through")
			assert_gte(f.ground, 0, what + ": onto the surface below")
			assert_gt(f.y, p.z, what + ": which is lower")
			for n in 120:  # up again: a full hop, and the air jump at its top if the platform is still above
				if f.ground == k + 1:
					break
				var up: bool = (f.ground >= 0 and n % 2 == 0) or f.state == S.JUMPSQUAT or (f.ground < 0 and f.vy >= 0 and f.y > p.z and n % 2 == 0)
				_hold(sim, J if up else N)
			assert_eq(f.ground, k + 1, what + ": jumped up through it from below")


func test_the_moving_platform_is_where_the_frame_says() -> void:
	var st := Stage.new("quay")
	for c: Array in [[0, 204], [399, 104.25], [400, 104], [450, 104], [900, 204], [1350, 304], [1799, 204.25], [1800, 204], [3600 + 900, 204]]:
		st.at_frame(c[0])
		assert_eq(st.platforms[0].x, int(c[1] * SUB), "frame %d: its left end" % c[0])
		assert_eq(st.platforms[0].y - st.platforms[0].x, 72 * SUB, "frame %d: 72 px wide" % c[0])
		assert_eq(st.platforms[0].z, 154 * SUB, "frame %d: its top" % c[0])
	for t in 1800:
		assert_lte(absi(st.moving_left(t + 1) - st.moving_left(t)), Stage.MOVE_STEP, "frame %d: never more than its step" % t)
		if absi(st.moving_left(t + 1) - st.moving_left(t)) > Stage.MOVE_STEP:
			break
	st.hazards = false
	for t: int in [0, 399, 900, 1350]:
		st.at_frame(t)
		assert_eq(st.platforms[0].x, 204 * SUB, "hazards off, frame %d: it stands at its rest place" % t)
	var sim := _sim("swamp")
	var before := sim.checksum()
	sim._move_platforms()
	assert_eq(sim.checksum(), before, "a stage without one: nothing moves")


func test_who_stands_lies_or_shields_on_it_is_carried() -> void:
	for how: String in ["stands", "lies", "shields"]:
		var sim := _sim("quay", 2)
		sim.stage.hazards = true
		var f: Fighter = sim.fighters[0]
		f.spawn(240, 150)
		_hold(sim, N, 20)
		assert_eq(f.ground, 1, "on the platform")
		var input := N
		if how == "lies":
			f._enter(S.KNOCKDOWN)
			f.stun = 400
		elif how == "shields":
			input = InputFrame.pack(InputFrame.SHIELD, 0, 0)
		var off: int = f.x - sim.stage.platforms[0].x
		var other: int = sim.fighters[1].x
		for n in 60:
			_hold(sim, input)
			if f.x - sim.stage.platforms[0].x != off or f.ground != 1:
				break
		assert_eq(f.ground, 1, "he %s: still on it" % how)
		assert_eq(f.x - sim.stage.platforms[0].x, off, "he %s: carried with it, step for step" % how)
		assert_eq(f.y, sim.stage.platforms[0].z, "he %s: neither lifted nor dropped" % how)
		assert_lt(sim.stage.platforms[0].x, 204 * SUB, "it has moved")
		assert_eq(sim.fighters[1].x, other, "the one on the floor is not moved")
		if how == "shields":
			assert_eq(f.state, S.SHIELD)
		elif how == "lies":
			assert_eq(f.state, S.KNOCKDOWN)


## One player rides the platform, walks on it and hops; the other runs about under it.
func _script(frame: int, i: int) -> int:
	if i == 0:
		return InputFrame.pack(InputFrame.JUMP if frame % 97 < 3 else 0, 60 if frame % 240 < 30 else (-60 if frame % 240 < 60 else 0), 0)
	return InputFrame.pack(InputFrame.JUMP if frame % 71 < 2 else 0, 127 if (frame / 50) % 2 == 0 else -127, 0)


func _run(sim: Sim, to: int) -> void:
	while sim.frame < to:
		sim.step(PackedInt32Array([_script(sim.frame, 0), _script(sim.frame, 1)]))


func test_a_rollback_over_the_moving_platform_gives_the_same_checksum() -> void:
	var sim := _sim("quay", 2)
	sim.stage.hazards = true
	sim.fighters[0].spawn(240, 150)
	_run(sim, 700)
	var saved := sim.save_state()
	_run(sim, 900)
	var at_900 := sim.checksum()
	var rider: int = sim.fighters[0].x
	_run(sim, 1000)  # the platform is somewhere else now
	sim.load_state(saved)
	assert_eq(sim.frame, 700)
	_run(sim, 900)
	assert_eq(sim.checksum(), at_900, "frame 700 loaded and stepped to 900 again: the same state")
	assert_eq(sim.fighters[0].x, rider)
	var fresh := _sim("quay", 2)  # a peer that never rolled back
	fresh.stage.hazards = true
	fresh.fighters[0].spawn(240, 150)
	_run(fresh, 900)
	assert_eq(fresh.checksum(), at_900, "and the same as one that never rolled back")
	var still := _sim("quay", 2)
	still.fighters[0].spawn(240, 150)
	_run(still, 900)
	assert_eq(still.stage.platforms[0].x, 204 * SUB, "hazards off: it never left")


## A CPU who plays a dropped player looks at the stage before the next step moves the platform (net/rollback.gd _step), so
## a loaded state has it where it stood when that state was made.
func test_a_loaded_state_shows_the_cpu_the_platform_where_it_stood() -> void:
	var sim := _sim("quay", 2)
	sim.stage.hazards = true
	assert_eq(sim.stage.platforms[0].x, 204 * SUB)
	var saved := sim.save_state()
	_run(sim, 7)
	sim.load_state(saved)
	assert_eq(sim.stage.platforms[0].x, 204 * SUB, "the start state: at its rest place")
	_run(sim, 160)
	var f: Fighter = sim.fighters[1]
	f.spawn(163, 120)  # just left of the platform now at 164: seven frames on, it is under him
	f.state = S.TUMBLE
	f.state_frame = 5
	f.stun = 60
	f.launched = 1
	f.kb_angle = 27000
	f.kb_speed = 900
	saved = sim.save_state()
	var there: Vector3i = sim.stage.platforms[0]
	var differs := false
	for x in range(150, 180):  # both sides of the platform's end
		sim.load_state(saved)
		f.x = x * SUB
		var state := sim.save_state()
		var input := Bot.think(sim, 1, Bot.Mode.FIGHT)
		for n in 7:
			sim.step(PackedInt32Array([N, N]))
		assert_ne(sim.stage.platforms[0], there, "it moves on")
		var late: Vector3i = sim.stage.platforms[0]
		sim.load_state(state)
		assert_eq(sim.stage.platforms[0], there, "x %d: loaded, it is back" % x)
		assert_eq(Bot.think(sim, 1, Bot.Mode.FIGHT), input, "x %d: and the CPU's input is the same" % x)
		sim.stage.platforms[0] = late
		differs = differs or Bot.think(sim, 1, Bot.Mode.FIGHT) != input
	assert_true(differs, "with the platform 7 frames on he would have pressed something else")


func test_no_platform_covers_the_spot_an_aimed_up_special_goes_for() -> void:
	for id in MAPS:
		var sim := _sim(id)
		sim.stage.hazards = true
		var st: Stage = sim.stage
		for n in Stage.MOVE_ROUND if Stage.MOVING.has(id) else 1:
			st.at_frame(n)
			for p in st.platforms:  # Bot._in_special: 12 px in from the ledge
				if p.x <= st.floor_left + 12 * SUB or p.y >= st.floor_right - 12 * SUB:
					fail_test("%s, frame %d: a platform over the spot" % [id, n])
	pass_test("none on any map")
