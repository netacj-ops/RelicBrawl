extends GutTest
## The stage's light on the fighters' drawn frames (fable-refine's art/shaders/fighter_light.gdshader).


func test_a_stage_light_sets_the_shader_and_none_clears_it() -> void:
	var p := FramePlayer.new("knight")
	add_child_autofree(p)
	p.set_light({"ambient": "#925c3b", "ambient_strength": 0.42, "exposure": 0.92, "rim": "#f5c9a1",
		"rim_strength": 0.75, "rim_dir": [0.28, -0.75], "feet_dark": 0.14})
	var m := p.body.material as ShaderMaterial
	assert_not_null(m, "lit")
	assert_eq(m.get_shader_parameter("ambient"), Color("#925c3b"))
	assert_eq(m.get_shader_parameter("rim_dir"), Vector2(0.28, -0.75))
	assert_almost_eq(float(m.get_shader_parameter("exposure")), 0.92, 0.001)
	assert_eq(m.get_shader_parameter("zoom"), p._zoom, "his sheets are drawn finer than the game")
	p.play("idle", 0)
	assert_eq(m.get_shader_parameter("ground"), p.body.region_rect.position - p.body.offset, "his ground point in the sheet, for the shade and the shadow")
	p.set_grounded(true)
	assert_eq(float(m.get_shader_parameter("grounded")), 1.0, "the contact shadow shows on the ground")
	p.set_grounded(false)
	assert_eq(float(m.get_shader_parameter("grounded")), 0.0, "and not in the air")
	p.set_light({})
	m = p.body.material as ShaderMaterial
	assert_not_null(m, "a stage with no light keeps the shader: it also samples sharp under the camera's zoom")
	assert_eq(m.shader, FramePlayer.LIGHT)
	assert_null(m.get_shader_parameter("ambient_strength"), "unlit: the shader's neutral defaults (strengths 0)")
	assert_null(m.get_shader_parameter("rim_strength"))
	assert_eq(p.body.texture_filter, CanvasItem.TEXTURE_FILTER_LINEAR, "filtered linearly, for the shader's sharp sample")


func test_every_stage_light_is_gentle() -> void:
	for id in StageView.IDS:
		var light: Dictionary = StageView.info(id).get("light", {})
		if light.is_empty():
			continue
		assert_true(float(light.get("ambient_strength", 0.0)) <= 0.5, id + ": a clear tint, the shield still red (the owner: \"2\")")
		assert_true(float(light.get("exposure", 1.0)) >= 0.85, id + ": he stays readable")
		assert_true(float(light.get("exposure", 1.0)) <= 1.0, id + ": never brighter than drawn (the owner: \"not brighter\")")
		assert_true(float(light.get("rim_strength", 0.0)) <= 0.85, id)
