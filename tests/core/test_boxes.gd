extends GutTest
## The baked boxes (core/boxes.gd, content/boxes/): the loader takes the committed sidecars whole, refuses bad ones,
## and the sidecars agree with the drawings' timing and have a blade wherever a move can hit (decisions 63, 64).


func _tiny() -> Dictionary:
	return {"version": 1, "fighter": "t", "scale": 2, "parts": ["body", "legs", "head"], "radii": [14, 12, 12],
		"anims": {"jab1": {"at": [0, 3], "len": 6, "static": false, "cells": [
			{"hurt": [[1, -30, 2, -50, 0]], "box": [-13, -64, 16, -16], "blade": null, "sweep": []},
			{"hurt": [[1, -30, 2, -50, 0], [3, -10, 1, -30, 1]], "box": [-13, -64, 16, 2], "blade": [10, -40, 60, -42], "sweep": [[10, -40, 50, -70]]}]}}}


## The fighters baked by tools/art/boxes/bake.py, with a blade; the others (tools/art/boxes/bodies.py) have bodies only.
func _baked() -> Array:
	return ["gladiator", "ronin"]


## Every drawing the sim can ask for has a body, on the timing of his strips, and a corner where the picture has one.
func test_the_bodies_follow_the_strips() -> void:
	for who in ["celtic_champion", "chief", "huscarl", "jaguar", "knight", "medjay", "monk", "shinobi"]:
		var b := Boxes.from_file(who)
		assert_eq(b.errors, PackedStringArray(), who)
		var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/%s/%s.json" % [who, who]))
		var bad := PackedStringArray()
		for anim: String in b.anims:
			var a: Boxes.Anim = b.anims[anim]
			var e: Dictionary = man.anims[anim]
			if a.length != int(e.len) or a.corner.is_empty() == e.has("corner"):
				bad.append(anim)
			if not a.steady:
				for t in a.length + 3:
					if b.cell(anim, t) != FramePlayer.frame_at(e, t):
						bad.append("%s frame %d" % [anim, t])
						break
		for anim: String in Moves.NAMES + PackedStringArray(["idle", "walk", "run", "jump", "fall", "crouch", "shield", "hit", "tumble", "knockdown", "getup", "ledge_hang", "grab", "held"]):
			if man.anims.has(anim) and not b.has(anim):
				bad.append("%s is not baked" % anim)
		assert_true(bad.is_empty(), "%s, bake again (tools/art/boxes/bodies.py): %s" % [who, ", ".join(bad)])


func test_every_fighter_has_a_boxes_file_that_loads() -> void:
	for who in _baked():
		var b := Boxes.from_file(who)
		assert_eq(b.errors, PackedStringArray(), who)
		assert_gt(b.anims.size(), 20, "%s: his attacks, dodges, hit and getup are baked" % who)
		for anim: String in ["idle", "walk", "jump", "fall", "crouch"]:
			assert_true(b.has(anim) and b.anims[anim].steady, "%s %s is one steady set" % [who, anim])
		for anim: String in ["shield", "tumble", "knockdown", "ledge_hang", "grab", "throw_f", "held"]:
			assert_false(b.has(anim), "%s %s stays on the fixed boxes" % [who, anim])


func test_art_px_become_sub_pixels_and_mirror_with_the_facing() -> void:
	var b := Boxes.from_dict(_tiny())
	assert_eq(b.errors, PackedStringArray())
	assert_eq(b.radii, PackedInt32Array([14 * 128, 12 * 128, 12 * 128]))
	assert_eq([b.cell("jab1", 0), b.cell("jab1", 2), b.cell("jab1", 3), b.cell("jab1", 99)], [0, 0, 1, 1], "frame to drawing, held on the last")
	assert_eq(b.hurt_rows("jab1", 0, 1000, 2000, 1), [PackedInt32Array([1000 + 128, 2000 - 30 * 128, 1000 + 2 * 128, 2000 - 50 * 128, 14 * 128, 0])])
	assert_eq(b.hurt_rows("jab1", 1, 1000, 2000, -1)[1], PackedInt32Array([1000 - 3 * 128, 2000 - 10 * 128, 1000 - 128, 2000 - 30 * 128, 12 * 128, 1]))
	assert_eq(b.blade_row("jab1", 0, 0, 0, 1), PackedInt32Array(), "no blade drawn")
	assert_eq(b.blade_row("jab1", 1, 0, 0, -1), PackedInt32Array([-10 * 128, -40 * 128, -60 * 128, -42 * 128]))
	assert_eq(b.sweep_rows("jab1", 0, 0, 0, 1).size(), 0)
	assert_eq(b.sweep_rows("jab1", 1, 5, 7, 1), [PackedInt32Array([5 + 10 * 128, 7 - 40 * 128, 5 + 50 * 128, 7 - 70 * 128])])


func test_a_bad_file_loads_as_no_boxes() -> void:
	var cases: Array = []
	var d := _tiny()
	d.anims.jab1.cells[1].blade[0] = 10.5
	cases.append([d, "whole number"])
	d = _tiny()
	d.anims.jab1.cells[0].hurt[0][4] = 3
	cases.append([d, "part"])
	d = _tiny()
	d.version = 3
	cases.append([d, "version"])
	d = _tiny()
	d.anims.jab1.at = [0, 6]
	cases.append([d, "under len"])
	d = _tiny()
	d.scale = 3
	cases.append([d, "scale"])
	for c: Array in cases:
		var b := Boxes.from_dict(c[0])
		assert_eq(b.errors.size(), 1, c[1])
		assert_string_contains(b.errors[0] if b.errors.size() > 0 else "", c[1])
		assert_eq(b.anims.size(), 0, "nothing of a bad file is used")
	assert_eq(Boxes.from_file("nobody").errors.size(), 1, "a missing file says so")


## A retimed or redrawn strip with no re-bake would put boxes on the wrong drawing.
func test_the_sidecars_follow_the_strips_timing() -> void:
	for who in _baked():
		var b := Boxes.from_file(who)
		var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/%s/%s.json" % [who, who]))
		for anim: String in b.anims:
			var a: Boxes.Anim = b.anims[anim]
			var e: Dictionary = man.anims[anim]
			assert_eq(a.length, int(e.len), "%s %s len" % [who, anim])
			if a.steady:
				continue
			var off := 0
			for t in a.length:
				off += int(b.cell(anim, t) != FramePlayer.frame_at(e, t))
			assert_eq(off, 0, "%s %s: frames on another drawing than the view shows" % [who, anim])


## The gate of decision 63: on every frame a hitbox is out, the drawing on screen has a blade to follow.
func test_every_active_frame_has_a_blade() -> void:
	for who in _baked():
		var b := Boxes.from_file(who)
		var moves := Moves.from_file(Sim.MOVES_DIR + str(Sim.fighter_def(who).moves) + ".json")
		var frames := 0
		for id in Moves.NAMES.size():
			var mv: Moves.Move = moves.get_move(id)
			if mv == null or mv.hitboxes.is_empty():
				continue
			var anim: String = Moves.NAMES[id]
			assert_true(b.has(anim), "%s %s is baked" % [who, anim])
			if not b.has(anim):
				continue
			for h: Moves.Hitbox in mv.hitboxes:
				for t in range(h.first, h.last + 1):
					frames += 1
					if b.blade_row(anim, b.cell(anim, t), 0, 0, 1).is_empty():
						fail_test("%s %s frame %d: no blade on its drawing" % [who, anim, t])
		assert_gt(frames, 50, "%s: his hitbox frames were checked" % who)
