extends GutTest
## The Jaguar's trails, dust and spirits: every blow shows its effect by its first live tick, on the blow; none outlasts its
## drawing; his large sheets are in memory only while he plays.

const Main := preload("res://view/main.gd")
const DIR := "res://art/fx/jaguar/"
## What has no blow of its own in the rules, and the tick by which it shows.
const OTHERS := {"nspecial": 27, "nspecial_air": 9, "leap_catch": 15, "leap_catch_air": 11, "uspecial": 10,
		"throw_f": 11, "throw_b": 14, "throw_u": 10, "throw_d": 16}
const NEAR := 10.0  # view px

var _images := {}  # file -> Image


func _player() -> FramePlayer:
	var p := FramePlayer.new("jaguar")
	add_child_autofree(p)
	return p


func _moves() -> Moves:
	return Moves.from_file(Sim.MOVES_DIR + str(Sim.fighter_def("jaguar").moves) + ".json")


## The boxes of what is drawn of his effect now, in view px from his ground point; a blank picture is none.
func _drawn(p: FramePlayer, anim: String) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for half: Array in [[p.back, anim + "_back"], [p.slash, anim]]:
		var n: Sprite2D = half[0]
		if n == null or not n.visible:
			continue
		var file: String = p._slashes[half[1]].file
		if not _images.has(file):
			_images[file] = Image.load_from_file(ProjectSettings.globalize_path(DIR + file))  # the PNG: headless has no texture data
		if not _images[file].get_region(Rect2i(n.region_rect)).is_invisible():
			out.append(Rect2(n.position + n.offset * n.scale, n.region_rect.size * n.scale))
	return out


func test_every_blow_shows_its_effect_in_time_and_in_place() -> void:
	var p := _player()
	var blows := 0
	for mv: Moves.Move in _moves().list:
		if mv == null or mv.hitboxes.is_empty() or OTHERS.has(mv.name):
			continue
		blows += 1
		var t: int = mv.hitboxes.map(func(h: Moves.Hitbox) -> int: return h.first).min()
		assert_true(p.play(mv.name, t), mv.name)
		var drawn := _drawn(p, mv.name)
		assert_false(drawn.is_empty(), "%s: nothing shows on tick %d" % [mv.name, t])
		if mv.name == "ledge_attack":  # drawn from the stage's corner
			continue
		var near := false
		for box in drawn:
			for h: Moves.Hitbox in mv.hitboxes:
				if h.first <= t:
					near = near or box.grow(NEAR).has_point(Vector2(h.x, h.y) * 2.0) or box.grow(NEAR).has_point(Vector2(h.x2, h.y2) * 2.0)
		assert_true(near, "%s: its effect on tick %d is off its blow" % [mv.name, t])
	assert_gt(blows, 18, "his attacks were found")
	for anim: String in OTHERS:
		var seen := false
		for t in int(OTHERS[anim]) + 1:
			p.play(anim, t)
			seen = seen or not _drawn(p, anim).is_empty()
		assert_true(seen, "%s: nothing shows by tick %d" % [anim, OTHERS[anim]])


func test_nothing_is_left_after_the_drawing_and_nothing_stays_before_the_blow_is_over() -> void:
	var p := _player()
	var moves := _moves()
	for key: String in p._slashes:
		var s: Dictionary = p._slashes[key]
		var anim := key.trim_suffix("_back")
		assert_true(ResourceLoader.exists(DIR + str(s.file)), key)
		assert_true(p.anims.has(anim), "%s: he has no such drawing" % key)
		if not s.has("loop") and p.anims.has(anim):
			assert_lte(int(s.start) + int(s.frames) * int(s.ticks), int(p.anims[anim].len), "%s outlasts its drawing" % key)
		var mv: Moves.Move = moves.get_move(moves.names.find(anim)) if moves.names.has(anim) else null
		if s.has("stay") and mv != null:
			for h: Moves.Hitbox in mv.hitboxes:
				assert_gt(int(s.stay), h.last, "%s stays before its blow is over" % key)
		p.play(anim, int(s.start), false, true, -1, -1, key)
		p.play("idle", 0)
		assert_false(p.slash.visible or p.back.visible, "%s: gone when he stands" % key)


## His own large sheets are in memory only while he plays, and all are read before the fight.
func test_his_sheets_are_held_only_for_his_matches() -> void:
	var fx := Effects.new()
	add_child_autofree(fx)
	var rules: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MoveFx.RULES)).moves
	for m: String in rules:
		if m.begins_with("jaguar/"):
			for r: Dictionary in rules[m]:
				assert_has(fx.moving.sheets, r.sheet, m)
	assert_null(fx.moving.sheets.jag_land.tex, "not in a match without him")
	fx.moving.keep(PackedStringArray(["knight", "jaguar"]))
	var used: Array = []
	for s: Dictionary in fx.moving.sheets.values():
		if s.who == "jaguar":
			assert_not_null(s.tex, s.path)
			if not used.has(s.path):
				used.append(s.path)
	used.sort()
	assert_eq(Main.OWN_FX.jaguar, used, "all are read ahead")
	fx.moving.keep(PackedStringArray(["knight"]))
	assert_null(fx.moving.sheets.jag_land.tex, "let go")
