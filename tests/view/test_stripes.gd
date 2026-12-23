extends GutTest
## The Shaolin's five arm stripes (view/stripes.gd): every drawing he has is in their list, one goes out with each
## whirl, and all are back in a new life.


func _shown(p: FramePlayer) -> int:
	return p.stripes.get_children().filter(func(s: Sprite2D) -> bool: return s.visible).size()


func test_every_drawing_he_has_is_marked() -> void:
	var p := FramePlayer.new("monk")
	add_child_autofree(p)
	var size := (p.stripes.get_child(0) as Sprite2D).texture.get_size()
	var bad := PackedStringArray()
	for anim: String in p.anims:
		var e: Dictionary = p.anims[anim]
		if not e.has("cuts") or e.cuts.size() != e.rects.size():
			bad.append(anim + ": pack him again (tools/art/atlas/pack.py) with stripes.json in place")
			continue
		for i in e.cuts.size():
			var five: Array = p.stripes._rects.get(e.cuts[i], [])
			if five.size() != Stripes.ALL:
				bad.append("%s %s: not marked" % [anim, e.cuts[i]])
				continue
			var man := Rect2(e.rects[i][5], e.rects[i][6], e.rects[i][3], e.rects[i][4])
			for r: Variant in five:
				if r is Array and not (Rect2(Vector2.ZERO, size).encloses(Rect2(r[0], r[1], r[2], r[3])) and man.encloses(Rect2(r[4], r[5], r[2], r[3]))):
					bad.append("%s %s: a stripe beside him" % [anim, e.cuts[i]])
	assert_eq("\n".join(bad), "")


func test_a_used_stripe_goes_out_and_a_new_life_brings_all_back() -> void:
	var p := FramePlayer.new("monk")
	add_child_autofree(p)
	p.set_light({})
	assert_true(p.play("idle", 0))
	assert_eq(_shown(p), 5, "the menus count nothing: all five")
	p.stripes.count(4, 100)
	p.play("idle", 0)
	assert_eq(_shown(p), 5, "the used one lights up")
	assert_eq((p.stripes.get_child(4) as Sprite2D).material, p.stripes._spend, "the one nearest his hand")
	p.stripes.count(4, 100 + Stripes.SPENT)
	p.play("idle", 0)
	assert_eq(_shown(p), 4)
	p.stripes.count(0, 200)
	p.stripes.count(0, 300)
	p.play("idle", 0)
	assert_eq(_shown(p), 0)
	p.stripes.count(5, 301)
	p.play("idle", 0)
	assert_eq(_shown(p), 5, "a new life")
	assert_ne((p.stripes.get_child(4) as Sprite2D).material, p.stripes._spend, "and nothing lights up")


func test_another_fighter_has_none() -> void:
	var p := FramePlayer.new("chief")
	add_child_autofree(p)
	assert_null(p.stripes)
