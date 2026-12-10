extends GutTest
## The shield bubble (art/shaders/shield_bubble.gdshader; the owner: "also the bubble shield looks bad", then "Yes, wire it"):
## shown only while shielding, sized and placed by Fighter.shield_circle(), darker as the shield weakens.

const S := Fighter.State


func test_the_bubble_follows_the_shield() -> void:
	var game: Node2D = load("res://view/main.tscn").instantiate()
	add_child_autofree(game)
	game.count = 2
	game._restart()
	var f: Fighter = game.sim.fighters[0]
	game._draw_over()
	assert_false(game.bubbles[0].visible, "standing: no bubble")
	f.state = S.SHIELD
	f.shield_hp = game.sim.tuning.shield_max / 2
	game._draw_over()
	var b: ColorRect = game.bubbles[0]
	var c: Vector3i = f.shield_circle()
	var sub := float(Fighter.SUB)
	assert_true(f.shielding() and b.visible, "shielding: his bubble")
	assert_almost_eq(b.position + b.size / 2.0, Vector2(c.x, c.y) / sub, Vector2(0.01, 0.01), "centred on the shield")
	assert_almost_eq(b.size.x * game.VIEW_SCALE, roundf(4.0 * c.z / sub + 2.0), 0.01, "as wide as the shield")
	assert_almost_eq(float((b.material as ShaderMaterial).get_shader_parameter("health")), 0.5, 0.001, "half strength")
	assert_false(game.bubbles[1].visible or game.bubbles[2].visible, "nobody else's")
	f.state = S.OUT
	game._draw_over()
	assert_false(b.visible, "out: none")
