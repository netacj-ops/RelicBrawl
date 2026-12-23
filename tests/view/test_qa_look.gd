extends GutTest
## The QA style audit's visual fixes (D:/RelicBrawl-work/overhaul/QA/style_audit_1.md and play_audit_1.md #16): each
## test fails on master addaed6.


static func _lum(c: Color) -> float:
	var l := func(v: float) -> float: return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * l.call(c.r) + 0.7152 * l.call(c.g) + 0.0722 * l.call(c.b)


static func _image(path: String) -> Image:
	return Image.load_from_file(ProjectSettings.globalize_path(path))


func _game() -> Node2D:
	return add_child_autofree(load("res://view/main.tscn").instantiate())


## #7: each stage-select tile is cut to the stage's own colours, not smoothed into thousands.
func test_stage_thumbs_keep_the_stages_colours() -> void:
	for id: String in StageView.IDS:
		var img := _image("res://art/stages/%s/thumb.png" % id)
		assert_eq(img.get_size(), Vector2i(160, 90), id)
		var seen := {}
		for y in img.get_height():
			for x in img.get_width():
				seen[img.get_pixel(x, y).to_html(false)] = true
		assert_lte(seen.size(), 128, "%s: %d colours" % [id, seen.size()])


## #10: off screen, his arrow carries his tag's words beside it, inside the view and clear of the triangle.
func test_an_arrow_carries_his_tag() -> void:
	var hud := Hud.new()
	add_child_autofree(hud)
	hud.sim = Sim.new(2, 1, 3)
	hud.tags = PackedStringArray(["P1", "CPU"])
	var f: Fighter = hud.sim.fighters[1]
	f.x = -40 * Fighter.SUB  # off the left edge
	f.y = 150 * Fighter.SUB
	var tri: PackedVector2Array = hud.arrow(1)
	assert_eq(tri.size(), 3)
	var at: Vector2 = hud.arrow_label(1)
	assert_true(at.is_finite(), "a label beside the arrow")
	assert_true(Rect2(Vector2.ZERO, Hud.VIEW).has_point(at))
	var half: float = Tempest.BODY.get_string_size("CPU", HORIZONTAL_ALIGNMENT_LEFT, -1, Hud.TAG_SIZE).x / 2.0
	var words := Rect2(at - Vector2(half, 6), Vector2(half * 2.0, 10))
	var box := Rect2(tri[0], Vector2.ZERO).expand(tri[1]).expand(tri[2])
	assert_false(words.intersects(box), "the words clear of the triangle")
	f.x = 240 * Fighter.SUB  # back in view: no arrow, no label
	assert_false(hud.arrow_label(1).is_finite())


## #14: the dark weather layers are faded, and a layer's `alpha` is drawn.
func test_the_weather_is_faded() -> void:
	for id: String in ["causeway", "pyramid", "temple"]:
		var view := StageView.new()
		add_child_autofree(view)
		view.show_stage(id)
		var faded := false
		for c in view.get_children():
			var layer := c as StageView.Layer
			if layer.move != Vector2.ZERO:  # the scrolling weather tile
				faded = layer.modulate.a < 0.65  # modulate holds 32-bit floats: 0.6 reads back a hair over
		assert_true(faded, id)


## #16: the swamp slab's pale top lip is not in the added glow (the glow on it made a pure white line).
func test_the_swamp_lip_is_not_glowing() -> void:
	var glow := _image("res://art/stages/swamp/main_glow.png")
	var top := {}  # where each layer's picture starts
	for l: Dictionary in StageView.layers("swamp"):
		top[l.file] = int(l.at[1])
	for y in maxi(4 - (top["main_glow.png"] - top["main.png"]), 0):
		for x in glow.get_width():
			if glow.get_pixel(x, y).a > 0.0:
				fail_test("glow on the lip at %d, %d" % [x, y])
				return
	pass_test("no glow on the lip")


## #22: a mirror match's later player has only his cloth swapped to a ramp; the first is as drawn.
func test_a_mirror_swaps_cloth_not_skin() -> void:
	var game := _game()
	game.sim = Sim.new(4, 1, 3)
	game.sim.fighter_names = PackedStringArray(["gladiator", "gladiator", "ronin", "gladiator"])
	assert_eq(game.alt_swap(0), {}, "the first Gladiator as drawn")
	assert_eq(game.alt_swap(2), {}, "the only Ronin as drawn")
	var p2: Dictionary = game.alt_swap(1)
	assert_eq((p2.from as PackedVector3Array).size(), 1, "the shield's colour only")
	var c := Color("373b61")
	assert_eq(p2.to[0], Vector3(c.r, c.g, c.b), "P2 takes indigo")
	c = Color("42421e")
	assert_eq(game.alt_swap(3).to[0], Vector3(c.r, c.g, c.b), "P4 takes olive")
	game.sim.fighter_names = PackedStringArray(["gladiator", "ronin", "gladiator", "gladiator"])
	c = Color("903636")
	assert_eq(game.alt_swap(2).to[0], Vector3(c.r, c.g, c.b), "P3 (gold) takes the first ramp left")
	assert_true((load("res://art/shaders/fighter_light.gdshader") as Shader).code.contains("alt_from"))
	game.sim.fighter_names = PackedStringArray(["chief", "chief", "ronin", "gladiator"])
	var two: Dictionary = game.alt_swap(1)
	assert_lt((two.hues as Vector2).x, (two.hues as Vector2).y, "the second Warchief's buckskin is found by its hue")
	var drawn: FramePlayer = add_child_autofree(FramePlayer.new("chief"))
	drawn.set_light({})  # as in the fight: the swap is in the light's shader
	drawn.set_alt(two)
	assert_eq((drawn.body.material as ShaderMaterial).get_shader_parameter("alt_hues"), two.hues)
	drawn.set_alt({})
	assert_eq((drawn.body.material as ShaderMaterial).get_shader_parameter("alt_hues"), Vector2.ZERO, "the first as drawn")


## Play audit #16: every walk picture has a foot on the ground row (the idle's lowest drawn row).
func test_the_walk_keeps_a_foot_down() -> void:
	for fighter: String in ["gladiator"]:  # the last one with strips
		var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/%s/%s.json" % [fighter, fighter]))
		var cell := Vector2i(int(man.cell[0]), int(man.cell[1]))
		var ground := _lowest(_image("res://art/frames/%s/%s" % [fighter, man.anims.idle.png]), Vector2i.ZERO, cell)
		var walk := _image("res://art/frames/%s/%s" % [fighter, man.anims.walk.png])
		for k in int(man.anims.walk.frames):
			var at := Vector2i(k % int(man.cols) * cell.x, k / int(man.cols) * cell.y)
			assert_eq(_lowest(walk, at, cell), ground, "%s walk %d" % [fighter, k])


func _lowest(img: Image, at: Vector2i, cell: Vector2i) -> int:
	for y in range(cell.y - 1, -1, -1):
		for x in cell.x:
			if img.get_pixel(at.x + x, at.y + y).a > 0.0:
				return y
	return -1
