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
