extends GutTest
## A fighter's states at a glance (view/status_glow.gd, view/status_cues.gd): the glow is there on exactly the frames the sim
## protects him, armour shows only when it is struck, no two states look alike, and a blow on armour has its own mark.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
var SMASH_RIGHT := InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT)


func _sim(gap := 200) -> Sim:
	var sim := Sim.new(2, 1, 3, Tuning.from_file(), null, PackedStringArray(["knight", "chief"]))
	sim.start_left = 0
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = (sim.stage.floor_left + sim.stage.floor_right) / 2 + (i * gap - gap / 2) * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1 - 2 * i
	return sim


func _what(f: Fighter) -> String:
	return StatusGlow.look(f).get("what", "")


func test_a_dodge_glows_exactly_while_nothing_can_hit_him() -> void:
	for state: int in [S.SPOT_DODGE, S.ROLL_F, S.ROLL_B]:
		for stale: int in [0, Fighter.DODGE_STALE_MAX]:
			var sim := _sim()
			var f: Fighter = sim.fighters[0]
			f._enter(state)
			f.dodge_stale = stale
			var lit := 0
			for k in 60:
				assert_eq(_what(f) == "dodge", f.intangible(), "state %d stale %d frame %d" % [state, stale, f.state_frame])
				lit += int(f.intangible())
				if f.intangible():
					assert_almost_eq(float(StatusGlow.look(f).fill), StatusGlow.PALE * (1.0 if stale == 0 else StatusGlow.TIRED), 0.001, "a tired one is weaker")
				sim.step(PackedInt32Array([N, N]))
				if f.state != state:
					break
			assert_gt(lit, 3, "state %d: it was safe at all" % state)


func test_the_protection_ends_with_the_glow() -> void:
	var sim := _sim()
	var f: Fighter = sim.fighters[0]
	f.invincibility = 40
	for k in 50:
		assert_eq(_what(f) == "safe", f.invincibility > 0, "%d left" % f.invincibility)
		sim.step(PackedInt32Array([N, N]))
	assert_eq(_what(f), "")


func test_armour_alone_does_not_glow() -> void:
	var sim := _sim()
	var f: Fighter = sim.fighters[0]
	var lit := 0
	for k in 70:
		sim.step(PackedInt32Array([SMASH_RIGHT if k == 0 else N, N]))
		var mv: Moves.Move = f._now()
		var on: bool = mv != null and f.state_frame >= mv.armour_from and f.state_frame <= mv.armour_to and mv.armour_from >= 0
		if on:
			assert_eq(_what(f), "", "frame %d" % f.state_frame)
		lit += int(on)
	assert_gt(lit, 5)


func test_a_charge_draws_no_line_round_him() -> void:
	var sim := _sim()
	var f: Fighter = sim.fighters[0]
	f.state = S.ATTACK
	f.move = f._moves.names.find("fsmash")
	f.state_frame = f._now().charge
	f.charge = f._t.charge_max
	var now: Dictionary = StatusGlow.look(f)
	assert_eq(now.get("what", ""), "charge")
	assert_eq(float(now.edge), 0.0, "a line is the armour's, when it is struck")
	assert_gt(float(now.fill), 0.0, "but he does show it")


func test_the_full_sign_of_the_monkey_is_where_it_is_full() -> void:
	var sim := Sim.new(2, 1, 3, Tuning.from_file(), null, PackedStringArray(["pirate", "chief"]))
	var f: Fighter = sim.fighters[0]
	f.state = S.SPECIAL
	f.move = f._moves.names.find("nspecial")
	assert_eq(add_child_autofree(Effects.new()).status.full_at(0, f), Fighter.PET_FULL)


func test_no_circle_on_a_body_no_blow_has_struck() -> void:
	var fx := Effects.new()
	fx.colours = [Color.RED, Color.BLUE] as Array[Color]
	add_child_autofree(fx)
	var sim := _sim()
	var f: Fighter = sim.fighters[0]
	fx.status.heard([] as Array[Dictionary], sim)
	f.state = S.ATTACK
	f.move = f._moves.names.find("fsmash")
	f.state_frame = f._now().charge
	f.charge = f._t.charge_max
	fx.status.heard([] as Array[Dictionary], sim)
	assert_true(fx.status._full[0], "he is full")
	f.move = -1
	f.charge = 0
	f._enter(S.SPOT_DODGE)
	while not f.intangible():
		sim.step(PackedInt32Array([N, N]))
	fx.status.heard([{"type": "tech", "player": 0, "kind": 0, "x": f.x, "y": f.y}] as Array[Dictionary], sim)
	assert_true(fx.status._dodged[0], "he is safe in his dodge")
	assert_eq(fx._fx.size(), 0, "a full charge, a dodge and a tech draw nothing round him")


func test_a_blow_on_armour_has_its_own_mark() -> void:
	var fx := Effects.new()
	fx.colours = [Color.RED, Color.BLUE] as Array[Color]
	add_child_autofree(fx)
	var sim := _sim()
	var f: Fighter = sim.fighters[0]
	f.state = S.ATTACK
	f.move = f._moves.names.find("fsmash")
	f.state_frame = f._now().armour_from
	var e := {"type": "hit", "attacker": 1, "target": 0, "x": f.x, "y": f.y, "damage": 60, "kb": 0, "angle": 0, "hitlag": 6, "move": 0, "tags": PackedStringArray()}
	fx.step([e] as Array[Dictionary], sim.fighters, 5)
	assert_eq(fx._fx.map(func(x: Dictionary) -> String: return x.kind), ["shield_ring"], "the ring, no hit mark")
	assert_eq(fx.status.flash(0, 5), 0, "and he flashes")
	f.state = S.IDLE
	f.move = -1
	fx.clear()
	fx.step([e] as Array[Dictionary], sim.fighters, 20)
	assert_eq(fx._fx.filter(func(x: Dictionary) -> bool: return x.kind == "shield_ring").size(), 0, "without armour it is a hit as ever")


func test_no_two_states_look_alike() -> void:
	var all: Array[Color] = [StatusGlow.ARMOUR, StatusGlow.DODGE, StatusGlow.SAFE, StatusGlow.CHARGE, StatusGlow.DEADLY, StatusGlow.HELPLESS, StatusCues.DAZED]
	for i in all.size():
		for j in i:
			assert_gt(absf(all[i].get_luminance() - all[j].get_luminance()), 0.05, "%d and %d differ in brightness" % [i, j])


## The Ronin's opening goes through one who dodges near him only if he has cut him.
func test_an_opening_cut_goes_through_nobody_it_never_cut() -> void:
	var sim := Sim.new(2, 1, 3, Tuning.from_file(), null, PackedStringArray(["ronin", "knight"]))
	var f: Fighter = sim.fighters[0]
	var g: Fighter = sim.fighters[1]
	for i in 2:
		sim.fighters[i].spawn(0, 0)
		sim.fighters[i].x = (300 - 60 * i) * SUB
		sim.fighters[i].y = sim.stage.floor_y
	f.facing = 1
	f._start_special(f._moves.names.find("sspecial_full"))
	f.state_frame = 34
	var cues := StatusCues.new(null)
	assert_eq(cues._through(1, g, sim), Vector2.INF)
	f.hit_mask = 1 << 1
	assert_ne(cues._through(1, g, sim), Vector2.INF)
