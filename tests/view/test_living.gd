extends GutTest
## Living maps (view/stage_view.gd): everything from the game frame alone.


func _stage(id: String) -> StageView:
	var view := StageView.new()
	view.living = true
	var m := ShaderMaterial.new()
	m.shader = preload("res://view/sharp_pixels.gdshader")
	view.material = m
	add_child_autofree(view)
	view.show_stage(id)
	return view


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
			assert_true(code.contains("living.gdshaderinc") and code.contains("looped(mix(" if loop else "over(textureLod("), "%s, a loop: %s" % [shader.resource_path, loop])
	for id in StageView.IDS:
		for l: Dictionary in StageView.layers(id):
			if l.has("alive"):
				var far: Texture2D = load(StageView.DIR % id + String(l.file))
				var mask: Image = (load(StageView.DIR % id + String(l.alive.mask)) as Texture2D).get_image()
				assert_eq(Vector2(mask.get_size()), far.get_size(), "%s: its mask is as large" % id)
				var held := 0
				var both: Array = l.alive.moving + l.alive.still
				for k in range(0, both.size(), 4):
					held += int(both[k + 2] * both[k + 3])
				assert_eq(held, int(far.get_width() * far.get_height()), "%s: its moving and still parts are all of it" % id)
				mask.convert(Image.FORMAT_RGB8)
				for k in range(0, l.alive.still.size(), 4):
					var still: PackedByteArray = mask.get_region(Rect2i(l.alive.still[k], l.alive.still[k + 1], l.alive.still[k + 2], l.alive.still[k + 3])).get_data()
					assert_eq(still.count(0), still.size(), "%s: nothing moves in a still part: run tools/art/stages/filled.py" % id)


## Behind the deck, a sea and the fleet's fire the painting is not drawn: whatever is left out lies under one of them, and where
## the seas are not there (reduced motion), all of it is drawn. Of the other loops only one that is fully opaque where it covers the painting counts:
## no see-through colour in its palette, and not clear (0) at that px.
func test_the_painting_is_left_out_only_where_something_hides_it() -> void:
	for id: String in ["fjord", "causeway", "fleet", "harlech"]:
		var view := _stage(id)
		var far := view.get_child(0) as StageView.Layer
		var drawn := Image.create_empty(int(far.tex.get_width()), int(far.tex.get_height()), false, Image.FORMAT_L8)
		for list: Array in far.alive.seen:
			for k in range(0, list.size(), 4):
				drawn.fill_rect(Rect2i(list[k], list[k + 1], list[k + 2], list[k + 3]), Color.WHITE)
		var over: Array = view.get_children().filter(func(l: StageView.Layer) -> bool: return l.tex.resource_path.ends_with("/main.png") or l.loop.get("water", false) or (l.loop.has("palette") and (load(StageView.DIR % id + String(l.loop.palette)) as Texture2D).get_image().detect_alpha() == Image.ALPHA_NONE))
		var pictures: Array = over.map(func(l: StageView.Layer) -> Image:
			var img: Image = l.tex.get_image()
			img.decompress()
			return img)
		var left_out := 0
		var bare := 0
		for y in range(3, drawn.get_height(), 7):
			for x in range(3, drawn.get_width(), 7):
				if drawn.get_pixel(x, y).r > 0.5:
					continue
				left_out += 1
				var hides := false
				for n in over.size():
					var p := Vector2i(Vector2(x, y) + far.at - over[n].at)
					if Rect2i(Vector2i.ZERO, Vector2i(over[n].cell_size())).has_point(p):
						var c: Color = pictures[n].get_pixelv(p)  # a sea's first picture: 0 is clear
						hides = hides or (c.r > 0.0 if not over[n].loop.is_empty() else c.a == 1.0)
				bare += int(not hides)
		assert_gt(left_out, 0, id)
		assert_eq(bare, 0, "%s: run tools/art/stages/filled.py" % id)
		far.leave_out(true)
		assert_true(far._seen, id)
		far.leave_out(false)
		assert_false(far._seen, "%s: whole again" % id)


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
	layer.paint(sheet)
	var m: ShaderMaterial = layer._paint
	assert_eq(layer.cell_size(), Vector2(20, 10), "drawn as large as one picture")
	assert_true(layer.full, "Simple shows the still painting")
	assert_false((autofree(StageView.Layer.new(sheet, {"file": "x_0.png", "at": [3, 4], "full": false, "loop": {"cell": [20, 10], "count": 5, "ticks": 5, "palette": "x"}}, false)) as StageView.Layer).full, "unless its map says it moves there too")
	var seen := []
	for f in [0, 4, 5, 10, 15, 20, 25]:
		layer.live(f, 1.0, [] as Array[Vector4])
		assert_eq(layer.now.render_target_update_mode == SubViewport.UPDATE_ONCE, f != 4, "frame %d: drawn when it changes, and only then" % f)
		layer.now.render_target_update_mode = SubViewport.UPDATE_DISABLED
		seen.append([[sheet, more].find(m.get_shader_parameter("sheet")), m.get_shader_parameter("corner")])
	assert_eq(seen, [[0, Vector2(0, 0)], [0, Vector2(0, 0)], [0, Vector2(20, 0)], [0, Vector2(0, 10)], [0, Vector2(20, 10)], [1, Vector2(0, 0)], [0, Vector2(0, 0)]])


## Steam painted as a loop once lay over the map as a grey box: its empty places had a colour, and its colours were solid.
func test_a_see_through_loop_is_mostly_empty() -> void:
	var code: String = (load("res://view/loop_picture.gdshader") as Shader).code
	assert_true(code.contains("vec4(k.rgb * k.a, k.a)"), "a loop's colours keep the alpha of their palette")
	for id in StageView.IDS:
		for l: Dictionary in StageView.layers(id):
			if not l.has("loop") or l.loop.get("water", false):  # a sea with its steam in it is full
				continue
			var palette: Image = (load(StageView.DIR % id + String(l.loop.palette)) as Texture2D).get_image()
			if palette.detect_alpha() == Image.ALPHA_NONE:
				continue
			var sheet: Image = (load(StageView.DIR % id + String(l.file)) as Texture2D).get_image()
			var clear := 0
			var all := 0
			for y in range(0, sheet.get_height(), 31):
				for x in range(0, sheet.get_width(), 31):
					all += 1
					clear += int(sheet.get_pixel(x, y).r8 == 0)
			assert_gt(clear, all / 2, "%s %s: clear where nothing is" % [id, l.file])


## The owner: "Those little animated grass things you added look bad. I said to get rid of those a long time ago."
func test_no_map_has_little_grass_pieces() -> void:
	for id in StageView.IDS:
		for l: Dictionary in StageView.layers(id):
			assert_ne(String(l.get("bits", {}).get("does", "")), "bend", "%s %s" % [id, l.file])
		for file in DirAccess.get_files_at(StageView.DIR % id):
			for grass: String in ["tuft", "reed", "blades", "fern"]:
				assert_false(file.begins_with(grass), "%s: %s" % [id, file])


func test_the_menus_maps_stand_without_it() -> void:
	var view := StageView.new()
	add_child_autofree(view)
	view.show_stage("montsaintmichel")
	for c in view.get_children():
		var layer := c as StageView.Layer
		assert_true(layer.bits.is_empty() and layer.loop.is_empty() and layer.material == null)
	assert_eq((view.get_child(0) as StageView.Layer).tex.resource_path.get_file(), "far.png", "the painting itself, clouds and all")
