extends GutTest
## The Medjay's sand and sun: every blow shows its effect by its first live tick, on him, and none outlasts its drawing; the
## blaze round him is there exactly as long as the sun's power is.

const Main := preload("res://view/main.gd")
const DIR := "res://art/fx/medjay/"
## What has no blow of its own, and the tick by which it shows.
const SPECIALS := {"sspecial": 6, "sspecial_air": 6, "uspecial": 20, "uspecial_fwd": 5, "uspecial_bwd": 5, "let_go": 0,
		"dspecial": 20, "dspecial_air": 5, "sun_burst": 5}
const THROWS: PackedStringArray = ["throw_f", "throw_b", "throw_u", "throw_d"]  # in the order of Moves.Grab.throws
const NEAR := 10.0  # view px

var _images := {}  # file -> Image


func _player() -> FramePlayer:
	var p := FramePlayer.new("medjay")
	add_child_autofree(p)
	return p


func _moves() -> Moves:
	return Moves.from_file(Sim.MOVES_DIR + str(Sim.fighter_def("medjay").moves) + ".json")


## Animation -> the first tick its blow is live.
func _live() -> Dictionary:
	var out := {}
	for mv: Moves.Move in _moves().list:
		if mv != null and not mv.hitboxes.is_empty() and not mv.name in ["fist", "rain"]:  # these two: MoveFx, below
			out[mv.name] = mv.hitboxes.map(func(h: Moves.Hitbox) -> int: return h.first).min()
	for k in 4:
		out[THROWS[k]] = _moves().grab.throws[k][0]
	return out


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


func test_every_move_shows_its_effect_by_its_first_live_tick() -> void:
	var p := _player()
	var live := _live()
	assert_gt(live.size(), 16, "his attacks and throws were found")
	for anim: String in live:
		assert_true(p.play(anim, live[anim]), anim)
		assert_false(_drawn(p, anim).is_empty(), "%s: nothing shows on tick %d" % [anim, live[anim]])
	for anim: String in SPECIALS:
		var seen := false
		for t in int(SPECIALS[anim]) + 1:
			p.play(anim, t)
			seen = seen or not _drawn(p, anim).is_empty()
		assert_true(seen, "%s: nothing shows by tick %d" % [anim, SPECIALS[anim]])
	var rules: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MoveFx.RULES)).moves
	for m: String in ["medjay/fist", "medjay/rain"]:
		assert_true(rules.has(m), m)


func test_the_live_sand_is_where_the_blow_is() -> void:
	var p := _player()
	for mv: Moves.Move in _moves().list:
		if mv == null or mv.hitboxes.is_empty() or mv.name in ["fist", "rain", "ledge_attack"]:  # the last is drawn from the stage's corner
			continue
		var t: int = _live()[mv.name]
		p.play(mv.name, t)
		var near := false
		for box in _drawn(p, mv.name):
			for h: Moves.Hitbox in mv.hitboxes:
				if h.first <= t:
					near = near or box.grow(NEAR).has_point(Vector2(h.x, h.y) * 2.0) or box.grow(NEAR).has_point(Vector2(h.x2, h.y2) * 2.0)
		assert_true(near, "%s: its sand on tick %d is off its blow" % [mv.name, t])


## It moves with him to the last live tick; only then may it stay in the air where it is, whichever way he faces.
func test_the_live_sand_goes_with_him_and_only_then_stays_behind() -> void:
	var p := _player()
	var moves := _moves()
	var stays := 0
	for key: String in p._slashes:
		var s: Dictionary = p._slashes[key]
		if not s.has("stay"):
			continue
		stays += 1
		var anim := key.trim_suffix("_back")
		var last := -1
		for h: Moves.Hitbox in moves.get_move(moves.names.find(anim)).hitboxes:
			last = maxi(last, h.last)
		assert_gt(int(s.stay), last, "%s stays before its blow is over" % key)
		var node: Sprite2D = p.back if key.ends_with("_back") else p.slash
		for face: float in [1.0, -1.0]:
			p.scale.x = face
			p.position = Vector2.ZERO
			p.play(anim, last)
			p.position = Vector2(40, 8)
			p.play(anim, last)
			assert_eq(node.position, Vector2.ZERO, "%s: with him while it is live" % key)
			p.play(anim, int(s.stay))
			var at := p.transform * node.position
			p.position += Vector2(30, 12)
			p.play(anim, int(s.stay) + 1)
			assert_eq(p.transform * node.position, at, "%s: it stays where it was" % key)
	assert_gt(stays, 0, "some sand stays behind")


## The dust on the ground is the fight's own (view/effects.gd) and not in here.
func test_nothing_is_left_after_the_drawing() -> void:
	var p := _player()
	for key: String in p._slashes:
		var s: Dictionary = p._slashes[key]
		var anim := key.trim_suffix("_back")
		if not p.anims.has(anim):  # shown by its name over another drawing (play's slash_key)
			assert_eq(anim, "dair_land_drill")
			anim = "dair_land"
		if not s.has("loop"):
			assert_lte(int(s.start) + int(s.frames) * int(s.ticks), int(p.anims[anim].len), "%s outlasts its drawing" % key)
		p.play(anim, int(s.start), false, true, -1, -1, key)
		p.play("idle", 0)
		assert_false(p.slash.visible or p.back.visible, "%s: gone when he stands" % key)


func test_the_blaze_is_round_him_exactly_while_the_power_is_on() -> void:
	var sim := Sim.new(2, 1, 3, Tuning.from_file(), null, PackedStringArray(["medjay", "knight"]))
	sim.start_left = 0
	var f: Fighter = sim.fighters[0]
	var p := _player()
	var ran := 0
	var off := 0
	for power: int in [0, Fighter.SUN_FULL, -40]:  # empty, full but not set off, on and running out
		f.sleeve_blow = power
		for k in (80 if power < 0 else 3):
			var before := f.powered()
			p.play("idle", k)
			SunLight.follow(p, f, "idle", k, sim.frame, true)
			var names: Array = p.sun._parts.map(func(part: Array) -> String: return part[1])
			if f.powered():
				ran += 1
				assert_true(names.has("blaze_back") and names.has("blaze_front"), "behind and before him with %d left" % f.sun_bar())
			else:
				off = off + 1 if ran > 0 else 0
				if ran == 0 or off > SunLight.PUFF:  # its last puff, fading
					assert_false(names.has("blaze_back") or names.has("blaze_front"), "no blaze without the power")
				elif off > 0:
					for part: Array in p.sun._parts:
						assert_lt(float(part[4]), 0.61, "only the puff that fades")
			sim.step(PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL]))
			if before and not f.powered():
				assert_eq(f.sun_bar(), 0, "it ran out by itself")
	assert_eq(ran, 40, "a tick of the blaze for each tick of the power")
	assert_gt(off, SunLight.PUFF, "and it was watched to its end")
	SunLight.follow(p, f, "idle", 0, sim.frame, false)
	assert_false(p.sun.visible, "hidden with him")


func test_no_picture_is_missing() -> void:
	var p := _player()
	for key: String in p._slashes:
		assert_true(ResourceLoader.exists(DIR + str(p._slashes[key].file)), key)
	SunLight.warm()
	assert_not_null(SunLight._tex)
	var sheet := Rect2(Vector2.ZERO, SunLight._tex.get_size())
	for part: String in ["blaze_back", "blaze_front", "sand_back", "sand_front", "sun", "motes_back", "motes_front", "threads", "point", "gone"]:
		assert_true(SunLight._light.has(part), part)
		for r: Array in SunLight._light.get(part, {rects = []}).rects:
			assert_true(sheet.encloses(Rect2(r[0], r[1], r[2], r[3])), "%s: %s is off its sheet" % [part, r])
	var fx := Effects.new()
	add_child_autofree(fx)
	var rules: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MoveFx.RULES)).moves
	for m: String in rules:
		if m.begins_with("medjay/"):
			for r: Dictionary in rules[m]:
				assert_has(fx.moving.sheets, r.sheet, m)


## His own large sheets are in memory only while he plays, and all are read before the fight.
func test_his_sheets_are_held_only_for_his_matches() -> void:
	var fx := Effects.new()
	add_child_autofree(fx)
	assert_null(fx.moving.sheets.mdj_fist.tex, "not in a match without him")
	fx.moving.keep(PackedStringArray(["knight", "medjay"]))
	var used: Array = [DIR + "light.png"]
	for s: Dictionary in fx.moving.sheets.values():
		if s.who == "medjay":
			assert_not_null(s.tex, s.path)
			if not used.has(s.path):
				used.append(s.path)
	used.sort()
	var ahead: Array = Main.OWN_FX.medjay.duplicate()
	ahead.sort()
	assert_eq(ahead, used, "all are read ahead")
	fx.moving.keep(PackedStringArray(["knight"]))
	assert_null(fx.moving.sheets.mdj_fist.tex, "let go")


func test_every_drawing_has_its_place_for_the_golden_eyes() -> void:
	var eyes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/fx/medjay/eyes.json"))
	var anims: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/medjay/medjay.json")).anims
	for a: String in eyes:
		assert_eq(eyes[a].size(), int(anims[a].frames), a)
	for a in ["skid2", "skid_run"]:
		assert_true(eyes.has(a), a)
