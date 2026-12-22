extends GutTest
## The swarm's art repairs to the Gladiator's and the Ronin's strips (no new drawing): stray drawings cut out of the
## rolls, drawings lifted onto the ground row, trails that lay off their blow hidden, and the Gladiator's taunt.

const FEET_ROW := 143  # the manifests' anchor y - 1, as tools/art/boxes/bake.py's feet_row


## Drawing i of a strip fighter's animation, cut out of its strip (rows of 16 cells of 256 x 160).
func _cell(p: FramePlayer, anim: String, i: int) -> Image:
	var img := p.strip(anim).get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img.get_region(Rect2i(i % 16 * 256, i / 16 * 160, 256, 160))


## Each roll had a tumbling drawing after he stood: he rose, lay on his back for 2 to 4 frames, and stood again.
func test_a_roll_ends_standing_without_a_stray_tumble() -> void:
	for c: Array in [["gladiator", "roll_f"], ["gladiator", "roll_b"], ["ronin", "roll_f"], ["ronin", "roll_b"], ["ronin", "getup_roll_b"]]:
		var p := FramePlayer.new(c[0])
		add_child_autofree(p)
		var n := int(p.anims[c[1]].frames)
		var tops: Array[int] = []
		var areas: Array[int] = []
		for i in range(n - 4, n):
			var img := _cell(p, c[1], i)
			tops.append(img.get_used_rect().position.y)
			var bits := BitMap.new()
			bits.create_from_image_alpha(img)
			areas.append(bits.get_true_bit_count())
		for k in range(1, 4):
			var what := "%s %s drawing %d" % [c[0], c[1], n - 4 + k]
			assert_lt(tops[k], tops[k - 1] + 10, what + ": once risen he does not sink again")
			assert_lt(areas[k - 1] * 10, areas[3] * 13, what + ": the drawing before is no bigger than the last, standing one")


## A shield rim, a knee or a blade under the ground row hangs out below a thin platform. The catch hangs from the
## ledge and a held man is carried: those stand on nothing.
func test_no_drawing_stands_more_than_four_px_under_the_ground_row() -> void:
	var bad := PackedStringArray()
	for who: String in ["gladiator", "ronin"]:
		var p := FramePlayer.new(who)
		add_child_autofree(p)
		for anim: String in p.anims:
			if anim in ["ledge_catch", "held", "held_hit"]:
				continue
			var img := p.strip(anim).get_image()
			img.convert(Image.FORMAT_RGBA8)
			for i in int(p.anims[anim].frames):
				var low: int = img.get_region(Rect2i(i % 16 * 256, i / 16 * 160, 256, 160)).get_used_rect().end.y - 1 - FEET_ROW
				if low > 4:
					bad.append("%s %s drawing %d: %d px under" % [who, anim, i, low])
	assert_true(bad.is_empty(), "\n".join(bad))


## FramePlayer.TRAIL_FROM: the shield ram and the back stab draw no arc, and the Ronin's getup cut none before its
## front blow; a trail outside the list shows as before.
func test_a_trail_that_lay_off_its_blow_stays_hidden() -> void:
	var g := FramePlayer.new("gladiator")
	add_child_autofree(g)
	assert_not_null(g.slash)
	if g.slash == null:
		return
	for move: String in ["dash_attack", "bair"]:
		for t in int(g.anims[move].len):
			g.play(move, t)
			assert_false(g.slash.visible, "gladiator %s frame %d" % [move, t])
	var r := FramePlayer.new("ronin")
	add_child_autofree(r)
	var s: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/fx/ronin/slash.json")).slash.getup_attack
	var first: int = FramePlayer.TRAIL_FROM["ronin/getup_attack"]
	for t in range(int(s.start), int(s.start) + int(s.frames)):
		r.play("getup_attack", t)
		assert_eq(r.slash.visible, t >= first, "ronin getup_attack frame %d" % t)
	r.play("getup_attack", first)
	assert_eq(r.slash.region_rect.position.x, float(s.cell[0]) * (first - int(s.start)), "the cell of that frame, none skipped")
	r.play("ftilt", int(JSON.parse_string(FileAccess.get_file_as_string("res://art/fx/ronin/slash.json")).slash.ftilt.start))
	assert_true(r.slash.visible, "a move outside the list keeps its trail")


## content/moves/short_sword.json "taunt": the button raises his sword (drawings pasted from his victory), to its end.
func test_the_gladiator_taunts_for_as_long_as_his_strip() -> void:
	var sim := Sim.new(2, 1, 3, Tuning.from_file(), Moves.from_file(), PackedStringArray(["gladiator", "gladiator"]), "colosseum")
	sim.start_left = 0
	var none := InputFrame.NEUTRAL
	for k in 20:
		sim.step(PackedInt32Array([none, none]))
	sim.step(PackedInt32Array([InputFrame.pack(InputFrame.TAUNT, 0, 0), none]))
	var f: Fighter = sim.fighters[0]
	assert_eq(f.state, Fighter.State.TAUNT, "the taunt button, standing free")
	var p := FramePlayer.new("gladiator")
	add_child_autofree(p)
	assert_true(p.play("taunt", 0), "art/frames/gladiator/taunt.png")
	assert_eq(int(p.anims.get("taunt", {}).get("len", 0)), f._moves.taunt, "the strip is as long as the taunt")
