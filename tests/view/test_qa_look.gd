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
	assert_gt(p2.cloth, 0.0, "his cloth as marked in his sheets")
	var c := Color("3a5ee0")
	assert_eq(p2.to[0], Vector3(c.r, c.g, c.b), "P2 takes indigo")
	c = Color("3f9c3c")
	assert_eq(game.alt_swap(3).to[0], Vector3(c.r, c.g, c.b), "P4 takes olive")
	game.sim.fighter_names = PackedStringArray(["gladiator", "ronin", "gladiator", "gladiator"])
	c = Color("d62b26")
	assert_eq(game.alt_swap(2).to[0], Vector3(c.r, c.g, c.b), "P3 (gold) takes the first ramp left")
	assert_true((load("res://art/shaders/fighter_light.gdshader") as Shader).code.contains("alt_from"))
	game.sim.fighter_names = PackedStringArray(["chief", "chief", "ronin", "gladiator"])
	var two: Dictionary = game.alt_swap(1)
	assert_gt(two.cloth, 0.0, "the second Warchief's buckskin")
	var drawn: FramePlayer = add_child_autofree(FramePlayer.new("chief"))
	drawn.set_light({})  # as in the fight: the swap is in the light's shader
	drawn.set_alt(two)
	assert_eq((drawn.body.material as ShaderMaterial).get_shader_parameter("alt_cloth"), two.cloth)
	drawn.set_alt({})
	assert_eq((drawn.body.material as ShaderMaterial).get_shader_parameter("alt_cloth"), 0.0, "the first as drawn")


## His cloth is marked in his sheets (tools/art/atlas/cloth.py, alpha 254 for 255): new sheets that were not run through it would
## leave his other colours as drawn. The Ronin's go by exact colours still, and his sheets have no mark.
func test_every_fighters_cloth_is_marked_in_his_drawings() -> void:
	var alts: Dictionary = preload("res://view/main.gd").ALTS
	for who: String in alts:
		var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/%s/%s.json" % [who, who]))
		for anim: String in ["idle", "run", "hit", "fsmash"]:
			var e: Dictionary = man.anims[anim]
			var at := Rect2i(int(e.rects[0][1]), int(e.rects[0][2]), int(e.rects[0][3]), int(e.rects[0][4])) if e.has("rects") else Rect2i(0, 0, int(man.cell[0]), int(man.cell[1]))
			var img := _image("res://art/frames/%s/%s" % [who, man.sheets[int(e.rects[0][0])] if e.has("rects") else e.png]).get_region(at)
			var marked := 0
			var drawn := 0
			for y in img.get_height():
				for x in img.get_width():
					var a := img.get_pixel(x, y).a8
					marked += int(a == 254)
					drawn += int(a > 0)
			if alts[who].has("cloth"):
				assert_between(marked / float(drawn), 0.015 if who in ["medjay", "jaguar"] else 0.04, 0.6, "%s %s" % [who, anim])  # a kilt, a belt: small
			else:
				assert_eq(marked, 0, "%s %s" % [who, anim])


## Play audit #16: every walk picture has a foot on the ground row (the idle's lowest drawn row).
func test_the_walk_keeps_a_foot_down() -> void:
	for fighter: String in ["gladiator", "ronin"]:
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
