extends GutTest
## Decisions 74 and 81: set knockback, a per-hitbox SDI strength and armour frames, read from move data.

const Fixture := preload("res://tests/core/combat_fixture.gd")

var t: Tuning


func before_each() -> void:
	t = Tuning.new()


func _with(move: String, box: Dictionary, armour: Variant = null) -> Moves:
	var data: Dictionary = Fixture.DATA.duplicate(true)
	data.moves[move].hitboxes[0].merge(box, true)
	if armour != null:
		data.moves[move]["armour"] = armour
	return Moves.from_dict(data)


func test_fields_default_to_off() -> void:
	var m: Moves = Fixture.moves()
	var h: Moves.Hitbox = m.get_move(Moves.id_of("jab1")).hitboxes[0]
	assert_eq(h.set_kb, 0)
	assert_eq(h.sdi, 100)
	var fs: Moves.Move = m.get_move(Moves.id_of("fsmash"))
	assert_false(Combat.armoured(0, fs, 10), "no armour field, no armour")


func test_loader_reads_and_checks_the_fields() -> void:
	var m: Moves = _with("jab1", {"set_kb": 30, "sdi": 80}, {"from": 3, "to": 9, "kb": 60})
	assert_eq(m.errors.size(), 0, ", ".join(m.errors))
	var h: Moves.Hitbox = m.get_move(Moves.id_of("jab1")).hitboxes[0]
	assert_eq(h.set_kb, 30)
	assert_eq(h.sdi, 80)
	var mv: Moves.Move = m.get_move(Moves.id_of("jab1"))
	assert_eq([mv.armour_from, mv.armour_to, mv.armour_kb], [3, 9, 60])
	assert_gt(_with("jab1", {"sdi": 301}).errors.size(), 0, "SDI strength over 3x")
	assert_gt(_with("jab1", {"set_kb": 0}).errors.size(), 0, "set_kb 0: leave it out")
	assert_gt(_with("jab1", {}, {"from": 3, "to": 99, "kb": 60}).errors.size(), 0, "armour past the move's end")
	assert_gt(_with("jab1", {}, {"from": 9, "to": 3, "kb": 60}).errors.size(), 0, "armour ending before it starts")
	assert_gt(_with("jab1", {}, {"from": 3, "to": 9}).errors.size(), 0, "armour with no kb")
	assert_gt(_with("jab1", {}, 5).errors.size(), 0, "armour not { ... }")


func test_set_knockback_is_ultimates_formula_at_10_percent() -> void:
	# ((1 + 30 / 2) * 200 / (100 + 100) * 1.4 + 18) * 100 / 100 + 0 = 40.4
	assert_eq(Combat.set_knockback(30, 100, 0, false, t), 40400)
	assert_eq(Combat.set_knockback(30, 100, 0, true, t), 40400 * 85 / 100, "crouch cancel still applies")


func test_set_knockback_ignores_percent_damage_and_rage() -> void:
	var h: Moves.Hitbox = _with("jab1", {"set_kb": 30, "kbg": 100, "bkb": 0}).get_move(Moves.id_of("jab1")).hitboxes[0]
	var low: int = Combat.hit_knockback(h, 0, 2500, false, 100000, t)
	assert_eq(low, 40400)
	assert_eq(Combat.hit_knockback(h, 150000, 9000, false, Combat.rage(150000), t), low, "same at 150 %, any damage, full rage")
	var plain: Moves.Hitbox = Fixture.moves().get_move(Moves.id_of("jab1")).hitboxes[0]
	assert_eq(Combat.hit_knockback(plain, 150000, 2500, false, 100000, t),
		Combat.knockback(150000, 2500, plain.kbg, plain.bkb, false, 100000, t), "no set_kb: the ordinary formula")
	assert_gt(Combat.hit_knockback(plain, 150000, 2500, false, 100000, t), Combat.hit_knockback(plain, 0, 2500, false, 100000, t))


func test_sdi_strength_scales_the_push() -> void:
	assert_eq(Combat.sdi(127, 0, 100), Vector2i(1071, 0))
	assert_eq(Combat.sdi(127, 0, 150), Vector2i(1606, 0))
	assert_eq(Combat.sdi(-127, -127, 80), Vector2i(-605, -605))
	assert_eq(Combat.sdi(127, 127, 0), Vector2i.ZERO, "strength 0: no SDI")


func test_armour_holds_up_to_its_knockback_on_its_frames() -> void:
	var mv: Moves.Move = _with("fsmash", {}, {"from": 3, "to": 9, "kb": 60}).get_move(Moves.id_of("fsmash"))
	assert_true(Combat.armoured(60000, mv, 3))
	assert_true(Combat.armoured(60000, mv, 9))
	assert_false(Combat.armoured(60001, mv, 5), "a stronger hit breaks through")
	assert_false(Combat.armoured(1000, mv, 2), "before its frames")
	assert_false(Combat.armoured(1000, mv, 10), "after its frames")
	assert_false(Combat.armoured(1000, null, 5), "not attacking")
	var sup: Moves.Move = _with("fsmash", {}, {"from": 3, "to": 9, "kb": 2500}).get_move(Moves.id_of("fsmash"))
	assert_true(Combat.armoured(Combat.KB_CAP, sup, 5), "kb 2500 is super armour")


## Fable combat review 2b #6: an armoured attacker hit on the frame his move hits keeps the longer freeze of the one he
## hit (he is still that hit's attacker), and the hit on him scores and shows no launch.
func test_an_armoured_attacker_keeps_his_own_hits_freeze() -> void:
	var sim := Sim.new(3, 1, 9, Tuning.new(), _with("fsmash", {}, {"from": 0, "to": 40, "kb": 2500}))
	var into := func(f: Fighter, move: String) -> void:
		f.state = Fighter.State.ATTACK
		f.move = Moves.id_of(move)
		f.state_frame = -1
		f.hit_mask = 0
	for i in 3:
		var f: Fighter = sim.fighters[i]
		f.spawn([240, 213, 268][i], 200)
		f.ground = 0
		f.state = Fighter.State.IDLE
		f.state_frame = 0
		f.facing = [1, 1, -1][i]
	into.call(sim.fighters[0], "fsmash")
	for k in 30:
		if k == 10:
			into.call(sim.fighters[1], "jab1")
		sim.step(PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL]))
		var hits: Array = sim.events.filter(func(e: Dictionary) -> bool: return e.type == "hit")
		if hits.is_empty():
			continue
		hits.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.target < y.target)
		assert_eq(hits.map(func(e: Dictionary) -> int: return e.target), [0, 2], "a trade: the jab hits him, his smash hits the third")
		var a: Fighter = sim.fighters[0]
		assert_eq([a.state, a.hit_by], [Fighter.State.ATTACK, 2], "armour: he stays in the move, the jabber scores")
		assert_gt(hits[1].hitlag, hits[0].hitlag)
		assert_eq(a.hitlag, hits[1].hitlag, "his freeze is his smash's, not the jab's")
		assert_eq(hits[0].kb, 0, "no launch in the event")
		return
	fail_test("no hit")
