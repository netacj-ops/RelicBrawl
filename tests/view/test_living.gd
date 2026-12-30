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


func test_what_lives_has_its_shader() -> void:
	for shader: Shader in [preload("res://view/sharp_pixels.gdshader"), Lighting.GRADE]:
		for loop: bool in [false, true]:
			var code: String = StageView._alive(shader, loop).code
			assert_true(code.contains("living.gdshaderinc") and code.contains("looped(mix(" if loop else "over(texture("), "%s, a loop: %s" % [shader.resource_path, loop])
	for id in StageView.IDS:
		for l: Dictionary in StageView.layers(id):
			if l.has("alive"):
				var far: Texture2D = load(StageView.DIR % id + String(l.file))
				assert_eq((load(StageView.DIR % id + String(l.alive.mask)) as Texture2D).get_size(), far.get_size(), "%s: its mask is as large" % id)


func test_the_clouds_pass_inside_the_paintings_own_draw() -> void:
	var view := _stage("montsaintmichel")
	var far := view.get_child(0) as StageView.Layer
	assert_not_null(far.clouds)
	assert_eq(far.tex.resource_path.get_file(), "sky.png", "without its painted clouds")
	view.at_frame(100)
	var before: Vector3 = (far.material as ShaderMaterial).get_shader_parameter("drift")
	view.at_frame(200)
	var after: Vector3 = (far.material as ShaderMaterial).get_shader_parameter("drift")
	assert_almost_eq(fposmod(after.x - before.x, far.clouds.get_width()), 18.0, 0.01)
	assert_almost_eq(fposmod(after.y - before.y, far.clouds.get_width()), 7.2, 0.01, "the bank behind goes slower")


## A loop of 5 pictures, 4 on a sheet of 2 by 2, 5 frames each.
func test_a_loop_shows_picture_after_picture_and_closes() -> void:
	var sheet := ImageTexture.create_from_image(Image.create(40, 20, false, Image.FORMAT_L8))
	var layer := StageView.Layer.new(sheet, {"file": "x_0.png", "at": [3, 4], "loop": {"cell": [20, 10], "count": 5, "ticks": 5, "palette": "x"}}, false)
	autofree(layer)
	var more := ImageTexture.create_from_image(Image.create(20, 10, false, Image.FORMAT_L8))
	layer.sheets = [sheet, more]
	var m := ShaderMaterial.new()
	m.shader = StageView._alive(Lighting.GRADE, true)
	layer.material = m
	assert_eq(layer.cell_size(), Vector2(20, 10), "drawn as large as one picture")
	assert_true(layer.full, "Simple shows the still painting")
	var seen := []
	for f in [0, 4, 5, 10, 15, 20, 25]:
		layer.live(f, PackedFloat32Array(), 1.0, [] as Array[Vector4], [] as Array[Vector3])
		seen.append([[sheet, more].find(m.get_shader_parameter("sheet")), m.get_shader_parameter("corner")])
	assert_eq(seen, [[0, Vector2(0, 0)], [0, Vector2(0, 0)], [0, Vector2(20, 0)], [0, Vector2(0, 10)], [0, Vector2(20, 10)], [1, Vector2(0, 0)], [0, Vector2(0, 0)]])


## The owner: "The grass looks bad". No tuft stands still, not in calm air nor in a gust, and neighbours do not move as one.
func test_the_tufts_never_stand_still() -> void:
	var none: Array[Vector3] = []
	for from: int in [0, 200, 920]:  # calm, and two gusts
		var paths := []
		for own: float in [0.13, 0.48, 0.81]:
			var path := []
			for f in range(from, from + 200, StageView.BEAT):
				path.append(roundi(StageView.bend_of(f, StageView.blow(f, 1.0), 1.0, 480.0, own, none)))
			paths.append(path)
			for n in path.size() - 13:
				assert_gt(path.slice(n, n + 14).max(), path.slice(n, n + 14).min(), "never still for much over a second, from %d: %s" % [from, path])
		assert_ne(paths[0], paths[1], "neighbours apart")
		assert_ne(paths[1], paths[2], "neighbours apart")


func test_a_landing_shakes_the_tufts_near_it() -> void:
	var winds: PackedFloat32Array = StageView.blow(40, 1.0)
	var stirs: Array[Vector3] = [Vector3(400, 36, 1.0)]
	var none: Array[Vector3] = []
	assert_gt(StageView.bend_of(40, winds, 1.0, 420.0, 0.3, stirs), StageView.bend_of(40, winds, 1.0, 420.0, 0.3, none) + 0.5, "near")
	assert_eq(StageView.bend_of(40, winds, 1.0, 700.0, 0.3, stirs), StageView.bend_of(40, winds, 1.0, 700.0, 0.3, none), "far off")


func test_the_menus_maps_stand_without_it() -> void:
	var view := StageView.new()
	add_child_autofree(view)
	view.show_stage("montsaintmichel")
	for c in view.get_children():
		var layer := c as StageView.Layer
		assert_true(layer.bits.is_empty() and layer.loop.is_empty() and layer.material == null)
	assert_eq((view.get_child(0) as StageView.Layer).tex.resource_path.get_file(), "far.png", "the painting itself, clouds and all")
