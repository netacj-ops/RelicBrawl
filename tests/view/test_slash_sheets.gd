extends GutTest
## Slash sheets (art/fx/<fighter>/<move>.png) stay within 4096 px, the WebGL texture limit; one over it is wrapped in
## rows of "cols" (tools/art/fx/wrap_slash.py) and view/frame_player.gd reads each frame from its row and column.

const MARGIN := 2  # wrap_slash.py's


## A trail fills about a tenth of the fighter's cell it was drawn in, and the rest was texture memory (230 MB over five
## fighters): wrap_slash.py's crop() cuts every sheet down to what its cells draw plus MARGIN, each with its own cell and anchor.
func test_no_slash_sheet_keeps_the_empty_space_round_its_trail() -> void:
	var loose := PackedStringArray()
	for who: String in DirAccess.get_directories_at("res://art/fx"):
		var path := "res://art/fx/%s/slash.json" % who
		if not FileAccess.file_exists(path):
			continue
		var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path)).slash
		for move: String in man:
			var e: Dictionary = man[move]
			if e.has("rects"):  # each picture is cut close by itself
				continue
			var img := Image.load_from_file(ProjectSettings.globalize_path("res://art/fx/%s/%s" % [who, e.file]))  # the PNG: headless has no texture data
			var cell := Vector2i(int(e.cell[0]), int(e.cell[1]))
			var cols := int(e.get("cols", 1 << 30))
			var drawn := Rect2i()
			for k in int(e.frames):
				var used := img.get_region(Rect2i(Vector2i(k % cols, k / cols) * cell, cell)).get_used_rect()
				if used.has_area():
					drawn = drawn.merge(used) if drawn.has_area() else used
			if drawn.has_area() and not drawn.grow(MARGIN).encloses(Rect2i(Vector2i.ZERO, cell)):
				loose.append("%s %s: cell %s, drawn %s" % [who, move, cell, drawn])
	assert_true(loose.is_empty(), "run python -B tools/art/fx/wrap_slash.py: %d sheets keep empty space, as %s" % [loose.size(), ", ".join(loose.slice(0, 5))])


func test_every_slash_sheet_is_at_most_4096_px_and_holds_its_frames_in_rows_of_cols() -> void:
	var seen := 0
	for who: String in DirAccess.get_directories_at("res://art/fx"):
		var path := "res://art/fx/%s/slash.json" % who
		if not FileAccess.file_exists(path):
			continue
		var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path)).slash
		for move: String in man:
			var e: Dictionary = man[move]
			var size := Vector2i((load("res://art/fx/%s/%s" % [who, e.file]) as Texture2D).get_size())
			if e.has("rects"):
				assert_true(size.x <= 2048 and size.y <= 2048, "%s %s is %s" % [who, move, size])
				assert_eq(e.rects.size(), int(e.frames), "%s %s: a box a frame" % [who, move])
				for r: Array in e.rects:
					assert_true(Rect2(Vector2.ZERO, size).encloses(Rect2(r[0], r[1], r[2], r[3])), "%s %s: %s is off its sheet" % [who, move, r])
				seen += 1
				continue
			var cols := int(e.get("cols", 1 << 30))
			var n := int(e.frames)
			var want := Vector2i(mini(n, cols) * int(e.cell[0]), ceili(float(n) / cols) * int(e.cell[1]))
			assert_true(size.x <= 4096 and size.y <= 4096, "%s %s is %s" % [who, move, size])
			assert_eq(size, want, "%s %s: %d cells in rows of %d" % [who, move, n, mini(n, cols)])
			seen += 1
	assert_gt(seen, 0, "art/fx has slash sheets")


## The Knight's burning blade is as fine as he is, and lies on his sword: the picture's box round the drawn blade.
func test_the_burning_sword_is_as_fine_as_the_knight_and_lies_on_his_blade() -> void:
	var p := FramePlayer.new("knight")
	add_child_autofree(p)
	assert_true(p.play("nspecial_hold", 60))
	assert_true(p.slash.visible)
	assert_eq(p.slash.scale, p.body.scale)
	var flames := Rect2(p.slash.offset * p.slash.scale, p.slash.region_rect.size * p.slash.scale)
	var blade: Array = p.anims.nspecial_hold.blades[p.shown[1]]
	assert_true(flames.grow(3.0).has_point(Vector2(blade[0] + blade[2], blade[1] + blade[3]) / 2.0), "%s, blade %s" % [flames, blade])
