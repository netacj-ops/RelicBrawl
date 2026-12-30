extends GutTest
## Living maps (view/stage_view.gd): everything from the game frame alone, and the wind travels.


func _stage(id: String) -> StageView:
	var view := StageView.new()
	view.living = true
	var m := ShaderMaterial.new()
	m.shader = preload("res://view/sharp_pixels.gdshader")
	view.material = m
	add_child_autofree(view)
	view.show_stage(id)
	return view


func test_a_gust_travels_over_the_map() -> void:
	for way: float in [1.0, -1.0]:
		var best := []
		for k: int in [4, 28]:
			var top := 0
			for f in range(StageView.GUST_FIRST, StageView.GUST_FIRST + 600):
				if StageView.blow(f, way)[k] > StageView.blow(top, way)[k]:
					top = f
			best.append(top)
		assert_true((best[1] - best[0]) * way > 90, "it reaches the far side later: %s" % [best])


func test_what_flies_goes_by_the_frame_alone() -> void:
	for id in StageView.IDS:
		var view := _stage(id)
		var other := _stage(id)
		for f in range(0, 900, 90):
			view.at_frame(f)
		other.at_frame(810)
		for n in view.get_child_count():
			var a := view.get_child(n) as StageView.Layer
			var b := other.get_child(n) as StageView.Layer
			if not a.bits.is_empty():
				assert_eq(a.bits_now(), b.bits_now(), "%s %d" % [id, n])
				for bit: Array in a.bits_now():
					assert_between(int(bit[1]), 0, a.cells - 1, "%s %d" % [id, n])


func test_living_ground_has_its_shader() -> void:
	for id in StageView.IDS:
		for c in _stage(id).get_children():
			var layer := c as StageView.Layer
			if not layer.alive.is_empty():
				var code: String = (layer.material as ShaderMaterial).shader.code
				assert_true(code.contains("alive(uv, bright)") and code.contains("living.gdshaderinc") and code.contains("vec3(bright)"), id)


func test_the_menus_maps_stand_without_it() -> void:
	var view := StageView.new()
	add_child_autofree(view)
	view.show_stage("montsaintmichel")
	for c in view.get_children():
		assert_true((c as StageView.Layer).bits.is_empty() and c.material == null)
