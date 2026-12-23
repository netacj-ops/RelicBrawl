extends GutTest
## The Shaolin's Chi Aura: from 170 % he deals and takes double knockback (Combat.force), and gold light circles him (view/aura.gd).

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
var RIGHT := InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT)  # the right stick: a forward smash
var LEFT := InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_LEFT)


func _sim(names: Array, percents: Array, gap := 34, rules: MatchRules = null, aura := true) -> Sim:
	var sim := Sim.new(2, 1, 3, Tuning.from_file(), null, PackedStringArray(names), "", 0, rules)
	sim.start_left = 0
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = (200 + i * gap) * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1 - 2 * i
		f.percent = int(percents[i]) * 1000
		if not aura:
			f._t.aura_from = 0
	return sim


## The first event of `type` when fighter `by` presses `input` once, then lets go.
func _blow(sim: Sim, by: int, input: int, type := "hit") -> Dictionary:
	for k in 90:
		var pressed := [N, N]
		pressed[by] = input if k == 0 else N
		sim.step(PackedInt32Array(pressed))
		for e: Dictionary in sim.events:
			if e.type == type:
				return e
	return {}


func test_the_number() -> void:
	var monk: Tuning = _sim(["monk", "gladiator"], [0, 0]).fighters[0]._t
	var other: Tuning = _sim(["monk", "gladiator"], [0, 0]).fighters[1]._t
	assert_eq(Combat.force(169999, monk, 0, other), Combat.rage(169999), "below 170 %: rage alone")
	assert_eq(Combat.force(170000, monk, 0, other), 220000, "given")
	assert_eq(Combat.force(0, other, 170000, monk), 200000, "taken")
	assert_eq(Combat.force(170000, monk, 170000, monk), 220000, "both: double, not four times")
	assert_eq(Combat.force(300000, other, 300000, other), 110000, "nobody else has one")


func test_blows_given_and_taken_are_doubled_from_170_on() -> void:
	for row: Array in [["given", ["monk", "gladiator"], [170, 40], 0, 2.0], ["given, below", ["monk", "gladiator"], [169, 40], 0, 1.0],
			["taken", ["monk", "gladiator"], [170, 40], 1, 2.0], ["taken, below", ["monk", "gladiator"], [169, 40], 1, 1.0],
			["both", ["monk", "monk"], [200, 200], 0, 2.0], ["the same life, later", ["monk", "gladiator"], [400, 40], 0, 2.0]]:
		var input: int = RIGHT if row[3] == 0 else LEFT
		var kb := []
		var damage := []
		for aura: bool in [false, true]:
			var sim := _sim(row[1], row[2], 34, null, aura)
			var e := _blow(sim, row[3], input)
			assert_false(e.is_empty(), "%s: it lands" % row[0])
			kb.append(int(e.get("kb", 0)))
			damage.append(e.get("damage"))
		gut.p([row[0], kb])
		assert_almost_eq(float(kb[1]), kb[0] * float(row[4]), 1.0, row[0])
		assert_eq(damage[0], damage[1], "%s: the damage stays" % row[0])


func test_throws_count_and_the_cpu_reckons_the_same() -> void:
	for who in 2:
		var kb := []
		for aura: bool in [false, true]:
			var sim := _sim(["monk", "gladiator"], [180, 60], 16, null, aura)
			assert_false(_blow(sim, who, InputFrame.pack(InputFrame.GRAB, 0, 0), "grab").is_empty(), "he gets hold of him")
			var h: Fighter = sim.fighters[who]
			var guess: int = 0
			for k in 90:
				var pressed := [N, N]
				pressed[who] = InputFrame.pack(0, 127 * h.facing, 0) if k > 12 else N
				guess = Bot._throw_launch(h, sim.fighters[1 - who], 0)[0] / 1000 if h.partner > 0 else guess
				sim.step(PackedInt32Array(pressed))
				var thrown := sim.events.filter(func(e: Dictionary) -> bool: return e.type == "throw")
				if not thrown.is_empty():
					kb.append(int(thrown[0].kb))
					assert_almost_eq(float(guess), float(kb[-1]), 3.0, "the CPU's reckoning")  # it leaves out the 1v1's share of the damage
					break
		assert_eq(kb.size(), 2)
		assert_almost_eq(float(kb[-1]), kb[0] * 2.0, 1.0, "thrower %d" % who)


func test_a_shield_is_pushed_and_hurt_as_ever() -> void:
	var ends := []
	for aura: bool in [false, true]:
		var sim := _sim(["monk", "gladiator"], [200, 0], 34, null, aura)
		var blocked := 0
		for k in 60:
			sim.step(PackedInt32Array([RIGHT if k == 10 else N, InputFrame.pack(InputFrame.SHIELD, 0, 0)]))
			blocked += sim.events.filter(func(e: Dictionary) -> bool: return e.type == "shield_hit").size()
		assert_eq(blocked, 1, "it meets the shield")
		ends.append([sim.fighters[0].x, sim.fighters[1].x, sim.fighters[1].shield_hp, sim.fighters[1].percent])
	assert_eq(ends[0], ends[1])


func test_none_in_a_decider_or_a_stamina_match() -> void:
	for d: Dictionary in [{"sudden": true}, {"mode": MatchRules.Mode.STAMINA, "hp": 300}]:
		var sim := _sim(["monk", "gladiator"], [250, 250], 34, MatchRules.from_dict(d))
		assert_false(Combat.aura(sim.fighters[0].percent, sim.fighters[0]._t), str(d))
	assert_true(Combat.aura(250000, _sim(["monk", "gladiator"], [0, 0], 34, MatchRules.from_dict({"mode": MatchRules.Mode.TIME, "time": 3600})).fighters[0]._t))


func test_a_rollback_over_the_line_gives_the_same() -> void:
	var sim := _sim(["monk", "gladiator"], [165, 40])
	var kept := sim.save_state()
	var ends := []
	for run in 2:
		sim.load_state(kept)
		var crossed := false
		for k in 240:
			sim.step(PackedInt32Array([RIGHT if k == 100 else N, LEFT if k in [0, 60, 160] else N]))
			crossed = crossed or Combat.aura(sim.fighters[0].percent, sim.fighters[0]._t)
		assert_true(crossed, "he passes 170 % on the way")
		ends.append(sim.checksum())
	assert_eq(ends[0], ends[1])


func test_the_light_shows_with_it_and_goes_with_it() -> void:
	var game: Node2D = load("res://view/main.tscn").instantiate()
	add_child_autofree(game)
	game.set_physics_process(false)
	game.count = 2
	game.picks = PackedStringArray(["monk", "monk", "gladiator", "gladiator"])
	game._restart()
	game.sim.start_left = 0
	var f: Fighter = game.sim.fighters[0]
	var drawn: FramePlayer = game.frames[0]
	f.percent = 169999
	game._place(0)
	assert_null(drawn.aura, "nothing is made before he needs it")
	f.percent = 170000
	for k in 100:
		game.sim.frame += 1
		game._place(0)
		game._place(1)
	assert_true(drawn.aura.visible and drawn.aura._glow.visible)
	assert_eq(drawn.aura._strips.size(), Aura.STRIPS)
	assert_true(drawn.aura._strips.any(func(s: Dictionary) -> bool: return s.behind) and drawn.aura._strips.any(func(s: Dictionary) -> bool: return not s.behind), "before him and behind")
	assert_eq(drawn.aura.scale.x * drawn.scale.x, 1.0, "never mirrored")
	assert_null(game.frames[1].aura, "the other Shaolin has none")
	f.state = S.OUT
	game._place(0)
	assert_false(drawn.visible, "out: he and his light are gone")
	f.state = S.IDLE
	f.percent = 0
	game._place(0)
	assert_true(drawn.visible and not drawn.aura.visible and not drawn.aura._glow.visible and not drawn.aura._back.visible, "a new life, no aura")


func test_every_drawing_has_been_measured() -> void:
	Aura.warm()
	var p := FramePlayer.new("monk")
	var bad := PackedStringArray()
	for anim: String in p.anims:
		if Aura._bodies.get(anim, []).size() != int(p.anims[anim].frames):
			bad.append(anim)
	p.free()
	assert_eq(bad, PackedStringArray(), "run tools/art/fx/monk_aura.py")


## The blows that lead into the next (jabs, both two-part tilts) still do with the aura: as many land as without it, and
## the foe gets no frame more of his own between them.
func test_his_strings_still_link() -> void:
	for foe: String in Sim.fighter_list():
		for percent: int in [0, 60, 120, 170]:
			for first: String in ["jab1", "ftilt", "utilt"]:
				for gap: int in [16, 24]:
					var ends := []
					for aura: bool in [false, true]:
						var sim := _sim(["monk", foe], [175, percent], gap, null, aura)
						var g: Fighter = sim.fighters[1]
						sim.fighters[0]._start_attack(Moves.id_of(first), 1)
						var hits := 0
						var free := 0
						var between := 0
						for k in 80:
							sim.step(PackedInt32Array([InputFrame.pack(InputFrame.ATTACK, 0, 0) if k % 3 == 0 and k < 45 else N, N]))
							for e: Dictionary in sim.events:
								if e.type == "hit" and e.attacker == 0:
									hits += 1
									between += free if hits > 1 else 0
									free = 0
							free += int(hits > 0 and g.stun == 0 and g.hitlag == 0)
						ends.append([hits, between])
					var told := "%s on %s at %d %%, %d px: %s" % [first, foe, percent, gap, ends]
					if ends[0] != ends[1]:
						gut.p("LINK " + told)
					assert_true(ends[1][0] >= ends[0][0] and ends[1][1] <= ends[0][1], told)
