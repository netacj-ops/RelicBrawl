extends GutTest
## Smugglers' Cave: the wharf runs on to the left past the kill line, its one ledge is at the right (Stage.OPEN_LEFT; the owner:
## "the bridge goes all the way to the left"). To be thrown over that line costs what it costs on the causeway, from as far in.

const S := Fighter.State
const N := InputFrame.NEUTRAL
const SUB := Fighter.SUB
const MAP := "quay"
const MOST := 400  # %


func _sim(id: String, who: PackedStringArray) -> Sim:
	var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, who, id)
	sim.start_left = 0
	sim.stage.hazards = false
	return sim


func _on_floor(f: Fighter, x: int, facing: int) -> void:
	f.spawn(x, 200)
	f.ground = 0
	f.state = S.IDLE
	f.state_frame = 0
	f.facing = facing



func test_the_left_line_lies_on_the_planks_and_only_the_right_end_is_a_ledge() -> void:
	var sim := _sim(MAP, [])
	var st: Stage = sim.stage
	assert_eq([st.blast_left, st.blast_right], [-210 * SUB, 690 * SUB])
	assert_lt(st.floor_left, st.blast_left - 40 * SUB)
	for p in st.spawns_px + st.respawns_px:
		assert_between(p.x, 100, 380, "a start or a respawn over the middle, not worked out from the long floor's")
	assert_eq([sim.fighters[0].facing, sim.fighters[1].facing], [1, -1])
	var f: Fighter = sim.fighters[0]
	_on_floor(f, st.blast_left / SUB + 10, -1)
	var lowest := 0
	for k in 60:
		sim.step(PackedInt32Array([InputFrame.pack(0, -80, 0), N]))
		if f.lives < 9:
			break
		lowest = maxi(lowest, f.y)
	assert_eq([f.lives, lowest], [8, 200 * SUB], "he walks over the line, on the planks to the last")


func test_a_sudden_death_closes_in_on_the_same_wharf() -> void:
	var sim := _sim(MAP, [])
	sim.rules.sudden = true
	sim.frame = 100000
	sim._shrink_blast()
	assert_eq(sim.stage.blast_left, sim.stage.deck_left() - Sim.SUDDEN_SIDE, "round the wharf's counted end, not its true one")


## The least % (in tens) at which `how` sends the other over the left line, from `x`; MOST: never.
func _kills_at(id: String, who: String, how: String, x: int) -> int:
	var lo := 0
	var hi := MOST / 10
	while lo < hi:
		var mid: int = (lo + hi) / 2
		if _over(id, who, how, x, mid * 10):
			hi = mid
		else:
			lo = mid + 1
	return lo * 10


func _over(id: String, who: String, how: String, x: int, percent: int) -> bool:
	var sim := _sim(id, [who, "gladiator"])
	var me: Fighter = sim.fighters[0]
	var t: Fighter = sim.fighters[1]
	var way: int = 1 if how == "back" else -1  # he faces the other
	_on_floor(me, x - way * 18, way)
	_on_floor(t, x, -way)
	t.percent = percent * 1000
	for k in 300:
		var input: int = N
		if how == "side":
			input = InputFrame.pack(InputFrame.SPECIAL, -127, 0) if k == 0 else N
		elif k == 0:
			input = InputFrame.pack(InputFrame.GRAB, 0, 0)
		elif me.state == S.GRAB_HOLD and k % 2 == 0:
			input = InputFrame.pack(0, -127, 0)
		sim.step(PackedInt32Array([input, N]))
		for e: Dictionary in sim.events:
			if e.type == "ko" and e.player == 1:
				return e.line == Sim.Line.LEFT
			if e.type == "ko":
				return false
	return false


func test_a_throw_over_the_left_line_costs_what_it_costs_on_the_causeway() -> void:
	var edge: int = int(StageView.span(MAP).position.x)
	var end: int = Stage.OPEN_LEFT[MAP]
	for who: String in Sim.fighter_list():
		for how: String in ["forward", "back", "side"]:
			var out: int = _kills_at(MAP, who, how, edge + 20)
			var here: int = _kills_at(MAP, who, how, end + 60)
			var there: int = _kills_at("causeway", who, how, 60)
			gut.p("CARRY %s %s: cave %d, causeway %d; from the counted end: %d; from the picture's edge: %d" % [who, how, here, there, _kills_at(MAP, who, how, end), out])
			assert_gte(out, 30, "%s %s: from the picture's edge" % [who, how])
			assert_gte(here, mini(there, 100) - 20, "%s %s" % [who, how])


## The Shaolin's whirl lets go of whom it carries at the wharf's counted end, as at the causeway's.
func test_a_whirl_carries_nobody_over_the_left_line() -> void:
	var sim := _sim(MAP, ["monk", "gladiator"])
	var me: Fighter = sim.fighters[0]
	var line: int = sim.stage.blast_left / SUB
	_on_floor(me, line + 110, -1)
	_on_floor(sim.fighters[1], line + 90, 1)
	var hits := 0
	for k in 200:
		var input: int = InputFrame.pack(InputFrame.SPECIAL, 0, 0) if k == 0 else InputFrame.pack(0, 127 if me.x < (line + 15) * SUB else -127, 0)
		sim.step(PackedInt32Array([input, N]))
		hits += sim.events.filter(func(e: Dictionary) -> bool: return e.type == "hit").size()
	assert_gt(hits, 0)
	assert_eq(sim.fighters[1].lives, 9, "a foe at 0 % stays in")


## Steered back inward he carries whom he struck, from outside the counted end too.
func test_a_whirl_back_inward_carries_its_foe() -> void:
	var sim := _sim(MAP, ["monk", "gladiator"])
	var me: Fighter = sim.fighters[0]
	var foe: Fighter = sim.fighters[1]
	var from: int = sim.stage.deck_left() - (Sim.DRAG_OUT + 40) * SUB
	_on_floor(me, from / SUB, 1)
	_on_floor(foe, from / SUB + 18, -1)
	var carried := 0
	for k in 60:
		sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SPECIAL, 0, 0) if k == 0 else InputFrame.pack(0, 127, 0), N]))
		if me.whirling() and me.hitlag == 0 and me.x < sim.stage.deck_left() - Sim.DRAG_OUT * SUB and me.x > me._x0 and foe.state == S.HITSTUN and foe.kb_from == 1:
			carried += int(foe.kb_speed == 0)
	assert_gt(carried, 0, "drawn along, not launched")


func test_the_cpu_comes_to_one_who_stands_near_the_left_line() -> void:
	var sim := _sim(MAP, ["knight", "gladiator"])
	_on_floor(sim.fighters[0], sim.stage.blast_left / SUB + 40, 1)
	_on_floor(sim.fighters[1], 60, -1)
	var hit := false
	for k in 600:
		sim.step(PackedInt32Array([N, Bot.think(sim, 1, Bot.Mode.FIGHT)]))
		hit = hit or sim.events.any(func(e: Dictionary) -> bool: return e.type == "hit" and e.attacker == 1)
	assert_true(hit)
	assert_eq(sim.fighters[1].lives, 9)


func test_no_cpu_runs_or_strikes_itself_over_the_left_line() -> void:
	for who: String in Sim.fighter_list():
		for at: int in [40, 15]:  # px from the line
			for seed_value in [1, 2, 3]:
				var sim := Sim.new(2, seed_value, 9, Tuning.from_file(), null, ["knight", who], MAP)
				sim.start_left = 0
				_on_floor(sim.fighters[1], 60, -1)
				var way := []  # what he did on the way out, and from where
				for k in 600:
					if k % 60 == 0:
						_on_floor(sim.fighters[0], sim.stage.blast_left / SUB + at, 1)
					var f: Fighter = sim.fighters[1]
					var doing: String = f._moves.names[f.move] if f.move >= 0 else S.keys()[f.state]
					if f.lives == 9 and (way.is_empty() or way[-1][0] != doing):
						way.append([doing, f.x / SUB])
					sim.step(PackedInt32Array([N, Bot.think(sim, 1, Bot.Mode.FIGHT)]))
				assert_eq(sim.fighters[1].lives, 9, "%s, the other at %d, seed %d: %s" % [who, at, seed_value, way.slice(-8)])


func test_the_cpu_keeps_off_the_left_line() -> void:
	for seed_value in [1, 2, 3]:
		var sim := Sim.new(2, seed_value, 9, Tuning.from_file(), null, ["knight", "shinobi"], MAP)
		sim.start_left = 0
		var me: Fighter = sim.fighters[1]
		var least := 0
		var near := 0
		for k in 900:
			if k % 300 == 0:
				_on_floor(sim.fighters[0], sim.stage.blast_left / SUB + 50, 1)
				_on_floor(me, 60, -1)
			sim.fighters[0].percent = 0
			me.percent = 0
			sim.step(PackedInt32Array([N, Bot.think(sim, 1, Bot.Mode.FIGHT)]))
			if me.ground >= 0 and me.state in [S.IDLE, S.WALK, S.RUN, S.DASH]:
				least = mini(least, me.x)
				near += int(me.x < sim.stage.blast_left + 60 * SUB)
		assert_eq(me.lives, 9, "seed %d: he went over it after one who stands there" % seed_value)
		assert_lt(near, 30, "seed %d: frames he stood within 60 px of the line; nearest %d" % [seed_value, least / SUB])
