extends GutTest
## The CPU on stages with thin platforms (view/bot.gd): it climbs to one above it and drops to one below, leaves its
## team-mates alone, techs; and the training dummy's fixed scripts (Bot.Mode JUMP, CROUCH and WALK, Bot.escape,
## tech, getup, di, after_shield). Tuning.new() and the fixture moveset.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const StageFixture := preload("res://tests/core/stage_fixture.gd")
const S := Fighter.State
const SUB := Fighter.SUB
const N := InputFrame.NEUTRAL
const OFF := Bot.Mode.OFF
const STAND := Bot.Mode.STAND
const FIGHT := Bot.Mode.FIGHT


func after_each() -> void:
	Bot.escape = 0
	Bot.tech = 0
	Bot.getup = 0
	Bot.di = 0
	Bot.after_shield = 0


func _sim(stage := "", seed_value := 1, lives := 3) -> Sim:
	return Sim.new(2, seed_value, lives, Tuning.new(), Fixture.moves(), PackedStringArray(), stage)


func _step(sim: Sim, mode0: int, mode1: int, level := 9) -> void:
	sim.step(PackedInt32Array([Bot.think(sim, 0, mode0, level), Bot.think(sim, 1, mode1, level)]))


## Fighter f standing on surface g (0 the floor, k + 1 thin platform k) at x px.
func _stand(sim: Sim, f: Fighter, g: int, px: int, facing := 1) -> Fighter:
	f.spawn(px, sim.stage.surface_y(g) / SUB)
	f.ground = g
	f.state = S.IDLE
	f.facing = facing
	return f


## Fighter f launched: in a tumble `stun` frames long, the freeze over.
func _tumble(f: Fighter, px: int, py: int, angle: int, speed: int, stun: int) -> void:
	f.spawn(px, py)
	f.state = S.TUMBLE
	f.state_frame = 5
	f.stun = stun
	f.hitlag = 0
	f.launched = 1
	f.kb_angle = angle
	f.kb_speed = speed


func test_the_cpu_climbs_to_a_foe_above_and_drops_to_one_below() -> void:
	for c: Array in [[3, 240, 0, 150], [1, 160, 0, 330], [3, 240, 2, 320], [0, 240, 3, 240], [0, 330, 1, 160], [2, 320, 3, 240]]:  # [his surface, x, the CPU's, x]
		var sim := _sim()
		StageFixture.add_thin_platforms(sim.stage)
		var t := _stand(sim, sim.fighters[0], c[0], c[1])
		var me := _stand(sim, sim.fighters[1], c[2], c[3], -1)
		var took := -1
		for n in 300:
			_step(sim, OFF, FIGHT)
			if me.ground == c[0] or t.percent > 0:
				took = n
				break
		assert_ne(took, -1, "%s: on his surface, or a hit on him, within 300 frames" % [c])
		assert_eq(me.lives, 3, "%s: and no Life lost on the way" % [c])


func test_no_cpu_stands_idle_on_a_map_with_platforms() -> void:
	var longest := 0
	var unended := 0
	for seed_value in range(1, 21):
		var sim := _sim(["cloudstep", "citadel", "oldstones", "quay"][seed_value % 4], seed_value, 2)
		var idle: Array[int] = [0, 0]
		for n in 4 * 60 * 60:
			if sim.winner() != -1:
				break
			_step(sim, FIGHT, FIGHT)
			for i in 2:
				var o: Fighter = sim.fighters[1 - i]  # one who cannot be hit (back from a KO) is waited for: that is not stuck
				var still: bool = sim.fighters[i].state in [S.IDLE, S.TEETER, S.CROUCH] and o.state != S.RESPAWN and not o.invincible()
				idle[i] = idle[i] + 1 if still else 0
				longest = maxi(longest, idle[i])
		unended += int(sim.winner() == -1)
	assert_lte(longest, 180, "the longest a CPU stood still before one it can hit, frames, over 20 matches")
	assert_eq(unended, 0, "matches without a winner after 4 minutes")


## The rules as the CPU reads them (core/match_rules.gd), for a sim that has none yet.
class Rules extends RefCounted:
	var teams := PackedInt32Array()
	var team_attack := false


## Four fighters with the teams set, whether this build's Sim has `rules` or not.
func _team_sim(teams: Array, team_attack := false) -> Sim:
	var script := GDScript.new()
	script.source_code = "extends Sim\n" + ("" if &"rules" in Sim.new() else "var rules: RefCounted\n")
	script.reload()
	var sim: Sim = script.new(4, 1, 3, Tuning.new(), Fixture.moves())
	if sim.get("rules") == null:
		sim.set("rules", Rules.new())
	var rules: Variant = sim.get("rules")
	rules.teams = PackedInt32Array(teams)
	rules.team_attack = team_attack
	return sim


func test_the_cpu_never_targets_a_team_mate() -> void:
	# 150, 330, 210, 270 px: fighter 1's nearest is fighter 3, 60 px off
	for c: Array in [[[], 2, "free for all: the nearest"], [[0, 1, 0, 1], 3, "his mate is passed over: the nearest foe"],
			[[0, 1, 0, 0], 1, "two mates: the one foe"], [[0, 0, 0, 0], -1, "nobody but mates: no target"]]:
		var sim := _team_sim(c[0])
		for n in 30:
			sim.step(PackedInt32Array([N, N, N, N]))
		assert_eq(Bot._target(sim, 0), c[1], c[2])


## With team attack off a mate's swing and thrown weapon pass him: they change nothing in what he does.
func test_a_mates_blows_do_not_make_him_defend() -> void:
	for team_attack: bool in [false, true]:
		var calm := _team_sim([0, 0, 1, 1], team_attack)
		var busy := _team_sim([0, 0, 1, 1], team_attack)
		var changed := 0
		for sim: Sim in [calm, busy]:
			_stand(sim, sim.fighters[0], 0, 240, 1)
			_stand(sim, sim.fighters[1], 0, 265, -1)
			_stand(sim, sim.fighters[2], 0, 370, -1)
			_stand(sim, sim.fighters[3], 0, 380, -1)
		var mate: Fighter = busy.fighters[1]
		for how in ["a swing", "a thrown weapon"]:
			mate.state = S.ATTACK if how == "a swing" else S.IDLE
			mate.move = Moves.NAMES.find("fsmash")
			mate.state_frame = 8
			if how != "a swing":
				mate.shot = 1
				mate.shot_x = mate.x
				mate.shot_y = mate.y - Fighter.HEIGHT / 2
				mate.shot_dir = -1
				mate.shot_age = 10
				mate.shot_left = 60
			changed = 0
			for k in range(0, 1600, 7):
				calm.frame = k
				busy.frame = k
				changed += int(Bot.think(busy, 0, FIGHT) != Bot.think(calm, 0, FIGHT))
			if team_attack:
				assert_gt(changed, 0, how + ", team attack on: it can hit him, so he minds it")
			else:
				assert_eq(changed, 0, how + ", team attack off: the same input on every frame")


## Smash plan 1.5: out of a run an Attack press is the dash attack only with the stick forward.
func test_the_cpu_holds_the_stick_forward_for_the_dash_attack() -> void:
	var sim := _sim()
	var t := _stand(sim, sim.fighters[0], 0, 150)
	var me := _stand(sim, sim.fighters[1], 0, 200, -1)
	t.state = S.ATTACK
	t.move = Moves.NAMES.find("fsmash")
	t.state_frame = 18  # its hitboxes are over: he is stuck in it
	me.state = S.RUN
	var presses := 0
	for k in range(0, 64, 2):
		sim.frame = k
		var input := Bot.think(sim, 1, FIGHT)
		if InputFrame.held(input, InputFrame.ATTACK):
			presses += 1
			assert_eq(InputFrame.stick_x(input), -127, "frame %d: the stick is full forward with the press" % k)
	assert_gt(presses, 0, "he presses Attack in his run")


func test_the_cpu_techs_some_launches_and_misses_some() -> void:
	var techs := 0
	var lies := 0
	var rolls := 0
	for seed_value in range(1, 41):
		var sim := _sim("", seed_value)
		var me: Fighter = sim.fighters[1]
		_tumble(me, 200 + seed_value * 2, 150, 27000 + (seed_value % 5 - 2) * 500, 900, 60)
		for n in 60:
			_step(sim, OFF, FIGHT, 5)
			if me.state != S.TUMBLE:
				break
		techs += int(me.state == S.GETUP or me.state == S.GETUP_ROLL_F or me.state == S.GETUP_ROLL_B)
		rolls += int(me.state == S.GETUP_ROLL_F or me.state == S.GETUP_ROLL_B)
		lies += int(me.state == S.KNOCKDOWN)
	assert_eq(techs + lies, 40, "every launch ends in a tech or lying")
	assert_gt(techs, 5, "of 40 launches at level 5: techs")
	assert_gt(lies, 5, "and misses")
	assert_gt(rolls, 0, "some techs roll")
	assert_lt(rolls, techs, "and some stay in place")


func test_the_tech_is_pressed_before_a_wall_too() -> void:
	Bot.tech = 1
	var sim := _sim()
	var st: Stage = sim.stage
	var left: int = st.floor_left / SUB
	for c: Array in [[left - 30, 225, 0, true], [left - 30, 320, 0, false], [left - 200, 225, 0, false], [left - 30, 225, 18000, false],
			[st.floor_right / SUB + 30, 225, 18000, true]]:  # [x, y, the launch's angle, a wall within the window]
		_tumble(sim.fighters[1], c[0], c[1], c[2], 2000, 60)
		assert_eq(InputFrame.held(Bot.think(sim, 1, STAND), InputFrame.SHIELD), c[3], "%s" % [c])


func test_the_dummy_jumps_crouches_and_walks() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[1]
	for n in 30:
		_step(sim, OFF, OFF)
	var hops := 0
	var top: int = me.y
	var was: int = me.state
	for n in 240:
		_step(sim, OFF, Bot.Mode.JUMP)
		hops += int(me.state == S.JUMPSQUAT and was != S.JUMPSQUAT)
		was = me.state
		top = mini(top, me.y)
	assert_eq(hops, 4, "JUMP: a hop every 60 frames")
	var full := _sim()
	for n in 30:
		_step(full, OFF, OFF)
	full.step(PackedInt32Array([N, InputFrame.pack(InputFrame.JUMP, 0, 0)]))
	var high: int = full.fighters[1].y
	for n in 40:
		full.step(PackedInt32Array([N, InputFrame.pack(InputFrame.JUMP, 0, 0)]))
		high = mini(high, full.fighters[1].y)
	assert_eq(top, high, "as high as a held jump: full hops")
	sim = _sim()
	me = sim.fighters[1]
	var crouched := 0
	for n in 120:
		_step(sim, OFF, Bot.Mode.CROUCH)
		crouched += int(me.state == S.CROUCH)
	assert_gt(crouched, 80, "CROUCH: he stays down")
	sim = _sim()
	me = sim.fighters[1]
	var st: Stage = sim.stage
	var third: int = (st.floor_right - st.floor_left) / 3
	var lo: int = me.x
	var hi: int = 0
	var turns := 0
	var faced: int = me.facing
	for n in 900:
		_step(sim, OFF, Bot.Mode.WALK)
		if n >= 120:
			lo = mini(lo, me.x)
			hi = maxi(hi, me.x)
		turns += int(me.facing != faced)
		faced = me.facing
		assert_true(me.state in [S.IDLE, S.WALK, S.TURN, S.AIR, S.LANDING], "WALK: he walks and turns, nothing else (%d)" % me.state)
		if not me.state in [S.IDLE, S.WALK, S.TURN, S.AIR, S.LANDING]:
			break
	assert_gte(turns, 3, "WALK: to and fro")
	assert_almost_eq(float(lo), float(st.floor_left + third), 12.0 * SUB, "its left turn, at the floor's first third")
	assert_almost_eq(float(hi), float(st.floor_right - third), 12.0 * SUB, "its right turn, at the second")


func test_the_dummy_escapes_as_told() -> void:
	for c: Array in [[0, S.KNOCKDOWN], [1, S.AIR_DODGE], [2, S.AIR], [3, S.AIR_ATTACK]]:  # [Bot.escape, the state it brings]
		Bot.escape = c[0]
		var sim := _sim()
		var me: Fighter = sim.fighters[1]
		_tumble(me, 240, 60, 9000, 300, 4)
		var jumps: int = me.jumps_left
		var seen := false
		for n in 120:
			_step(sim, OFF, STAND)
			seen = seen or me.state == c[1]
			if me.ground >= 0:
				break
		assert_true(seen, "escape %d: state %d after the stun" % c)
		assert_eq(me.jumps_left < jumps or me.ground >= 0 and c[0] == 2, c[0] == 2, "escape %d: the air jump only when told" % c[0])


func test_the_dummy_techs_as_told() -> void:
	# [Bot.tech, the state at the floor with the other one on his left; random: any of the three]
	for c: Array in [[0, [S.KNOCKDOWN]], [1, [S.GETUP]], [2, [S.GETUP_ROLL_F, S.GETUP_ROLL_B]], [3, [S.GETUP_ROLL_F, S.GETUP_ROLL_B]],
			[4, [S.GETUP, S.GETUP_ROLL_F, S.GETUP_ROLL_B]]]:
		Bot.tech = c[0]
		var sim := _sim()
		var me: Fighter = sim.fighters[1]
		_tumble(me, 300, 150, 27000, 900, 60)
		me.facing = 1
		var from: int = me.x
		for n in 60:
			_step(sim, OFF, STAND)
			if me.state != S.TUMBLE:
				break
		assert_true(me.state in c[1], "tech %d: state %d at the floor" % [c[0], me.state])
		if c[0] == 2 or c[0] == 3:
			for n in 40:
				_step(sim, OFF, STAND)
			assert_eq(signi(me.x - from), -1 if c[0] == 2 else 1, "tech %d: toward the other one, or away" % c[0])


func test_the_dummy_gets_up_as_told() -> void:
	for c: Array in [[0, [S.GETUP]], [1, [S.GETUP_ROLL_F, S.GETUP_ROLL_B]], [2, [S.GETUP_ROLL_F, S.GETUP_ROLL_B]], [3, [S.ATTACK]],
			[4, [S.GETUP, S.GETUP_ROLL_F, S.GETUP_ROLL_B, S.ATTACK]]]:
		Bot.getup = c[0]
		var sim := _sim()
		var me := _stand(sim, sim.fighters[1], 0, 300)
		me._enter(S.KNOCKDOWN)
		me.stun = 220
		var from: int = me.x
		var first := -1
		for n in Fighter.DOWN_BOUND + 4:
			_step(sim, OFF, STAND)
			if me.state != S.KNOCKDOWN:
				first = n
				break
		assert_between(first, Fighter.DOWN_BOUND - 1, Fighter.DOWN_BOUND + 2, "getup %d: as soon as the bound is over" % c[0])
		assert_true(me.state in c[1], "getup %d: state %d" % [c[0], me.state])
		if c[0] == 1 or c[0] == 2:
			for n in 40:
				_step(sim, OFF, STAND)
			assert_eq(signi(me.x - from), -1 if c[0] == 1 else 1, "getup %d: the roll in, or out" % c[0])


func test_the_dummy_dis_as_told() -> void:
	# a launch up and to the right (45 degrees): [Bot.di, the stick]
	for c: Array in [[0, 0, 0], [1, -127, 0], [2, 127, 0], [3, 0, -127], [4, 0, 127]]:
		Bot.di = c[0]
		var sim := _sim()
		var me: Fighter = sim.fighters[1]
		_tumble(me, 240, 120, 4500, 2000, 40)
		me.hitlag = 3
		me.launched = 0
		var input := Bot.think(sim, 1, STAND)
		assert_eq([InputFrame.buttons(input), InputFrame.stick_x(input), InputFrame.stick_y(input)], [0, c[1], c[2]], "di %d" % c[0])
		assert_eq(Bot.think(sim, 1, FIGHT), Bot.think(sim, 1, FIGHT), "the fighting CPU keeps its own DI")
	Bot.di = 5
	var kinds := {}
	for k in range(0, 1600, 16):
		var sim := _sim()
		_tumble(sim.fighters[1], 240, 120, 4500, 2000, 40)
		sim.fighters[1].hitlag = 3
		sim.fighters[1].launched = 0
		sim.frame = k
		kinds[Bot.think(sim, 1, STAND)] = true
	assert_eq(kinds.size(), 4, "random: all four, and nothing else")
	Bot.di = 2
	var bent := _sim()
	_tumble(bent.fighters[1], 240, 120, 4500, 2000, 40)
	bent.fighters[1].state_frame = 0
	bent.fighters[1].hitlag = 1
	bent.fighters[1].launched = 0
	bent.step(PackedInt32Array([N, Bot.think(bent, 1, STAND)]))
	assert_lt(bent.fighters[1].kb_angle, 4500, "out: the launch is bent flatter")


func test_the_dummy_acts_out_of_shieldstun_as_told() -> void:
	# [Bot.after_shield, the states that may come within 12 frames of the stun's end]
	for c: Array in [[0, []], [1, [S.GRAB]], [2, [S.ATTACK]], [3, [S.JUMPSQUAT]], [4, [S.ROLL_F, S.ROLL_B]]]:
		Bot.after_shield = c[0]
		var sim := _sim()
		var me := _stand(sim, sim.fighters[1], 0, 300, -1)
		_stand(sim, sim.fighters[0], 0, 270)
		for n in 6:
			_step(sim, OFF, Bot.Mode.SHIELD)
		assert_eq(me.state, S.SHIELD, "his shield is up")
		me.state = S.SHIELD_STUN
		me.stun = 6
		var seen := {}
		var from: int = me.x
		for n in 6 + 12:
			_step(sim, OFF, Bot.Mode.SHIELD)
			seen[me.state] = true
		var other: Array = seen.keys().filter(func(s: int) -> bool: return s != S.SHIELD and s != S.SHIELD_STUN)
		if c[1].is_empty():
			assert_eq(other, [], "after_shield 0: the shield stays up")
		else:
			assert_true(other.any(func(s: int) -> bool: return s in c[1]), "after_shield %d: states %s" % [c[0], other])
		if c[0] == 2:
			assert_eq(me.move, Moves.NAMES.find("usmash"), "the attack out of shield is the up smash")
		if c[0] == 4:
			for n in 30:
				_step(sim, OFF, Bot.Mode.SHIELD)
			assert_gt(me.x, from, "the roll goes away from the other one")


## From frame 39 of a slow tumble Shield is an air dodge (Fighter.CANCEL_DODGE_FROM), and so is a press still waiting when
## the stun ends: he presses only where a tech comes of it.
func test_he_never_presses_the_tech_where_it_would_be_an_air_dodge() -> void:
	var techs := 0
	var lies := 0
	for from: int in [5, 25, 32, 36, 45, 80]:
		for speed: int in [500, 900, 1300, 1500, 2200]:
			for stun: int in [4, 8, 12, 20, 60]:
				for angle: int in [27000, 31500, 4500]:
					var sim := _sim()
					var me: Fighter = sim.fighters[1]
					_tumble(me, 240, 165, angle, speed, stun)
					me.state_frame = from
					var pressed := false
					for n in 60:
						var input := Bot.think(sim, 1, FIGHT)
						pressed = pressed or InputFrame.held(input, InputFrame.SHIELD)
						sim.step(PackedInt32Array([N, input]))
						if me.state != S.TUMBLE or (me.stun == 0 and not pressed):
							break
					var up: bool = me.state in [S.GETUP, S.GETUP_ROLL_F, S.GETUP_ROLL_B]
					if pressed != up:
						fail_test("frame %d, speed %d, stun %d, angle %d: pressed %s, then state %d" % [from, speed, stun, angle, pressed, me.state])
					techs += int(up)
					lies += int(not pressed)
	assert_gt(techs, 50, "he techs what he can")
	assert_gt(lies, 50, "and leaves the rest")
	var late := _sim()
	_tumble(late.fighters[1], 240, 165, 27000, 900, 60)
	late.fighters[1].state_frame = 45
	for n in 60:
		var input := Bot.think(late, 1, FIGHT)
		late.step(PackedInt32Array([N, input]))
		if late.fighters[1].state != S.TUMBLE:
			break
	assert_has([S.GETUP, S.GETUP_ROLL_F, S.GETUP_ROLL_B], late.fighters[1].state,
		"a late, slow tumble: Shield waits for the step he lands on, where the dodge is a tech (Fighter.DODGE_TECH_FRAMES)")


func test_the_walking_dummy_leaves_a_platform_in_the_middle() -> void:
	for c: Array in [["cloudstep", 3], ["quay", 1]]:  # [the map, its platform inside the floor's middle third]
		var sim := _sim(c[0])
		sim.stage.hazards = false
		var me := _stand(sim, sim.fighters[1], c[1], 240)
		var still := 0
		var longest := 0
		var turns := 0
		for n in 900:
			var faced: int = me.facing
			_step(sim, OFF, Bot.Mode.WALK)
			still = still + 1 if me.state == S.TEETER or me.state == S.IDLE else 0
			longest = maxi(longest, still)
			turns += int(me.facing != faced)
		assert_eq(me.ground, 0, "%s: he walked off it, onto the floor" % c[0])
		assert_lt(longest, 30, "%s: and never stood for long" % c[0])
		assert_gte(turns, 2, "%s: to and fro down there" % c[0])


## A throw has no freeze: it reads his stick on the frame it lets him go (Sim._throw_release).
func test_the_dummy_dis_a_throw_as_told() -> void:
	for kind in [0, 2]:  # forward, up
		var angles := {}
		for how in 5:
			Bot.di = how
			var sim := _sim()
			var holder := _stand(sim, sim.fighters[0], 0, 240)
			_stand(sim, sim.fighters[1], 0, 258, -1)
			sim.fighters[1].percent = 60000
			for n in 90:
				var press: int = InputFrame.pack(InputFrame.GRAB, 0, 0) if n == 1 else N
				if holder.state == S.GRAB_HOLD:
					press = InputFrame.pack(0, 127, 0) if kind == 0 else InputFrame.pack(0, 0, -127)
				sim.step(PackedInt32Array([press, Bot.think(sim, 1, STAND)]))
				if sim.events.any(func(e: Dictionary) -> bool: return e.type == "throw"):
					angles[how] = sim.fighters[1].kb_angle
					break
		assert_eq(angles.size(), 5, "every throw came")
		assert_ne(angles.get(1), angles.get(0), "throw %d, in: bent (%s)" % [kind, angles])
		assert_ne(angles.get(2), angles.get(0), "throw %d, out: bent" % kind) if kind == 2 else assert_ne(angles.get(3), angles.get(0), "throw %d, up: bent" % kind)
		if kind == 2:
			assert_lt((angles[1] - angles[0]) * (angles[2] - angles[0]), 0, "in and out bend an up throw opposite ways")
