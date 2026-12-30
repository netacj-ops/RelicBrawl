extends GutTest
## A fighter's drawings packed one by one (view/drawings.gd) show exactly what his whole sheets show.

const WHO := "shinobi"


func after_each() -> void:
	Drawings.in_memory = false
	Drawings.from = Drawings.FILE
	FramePlayer._cache.erase(WHO)


func test_every_drawing_and_trail_is_the_sheets_own(web: bool = use_parameters([false, true])) -> void:
	Drawings.in_memory = web  # the browser's way of reading them
	FramePlayer._cache.erase(WHO)
	Drawings.from = "user://%s_%s.drawings"
	DirAccess.remove_absolute(Drawings.from % [WHO, WHO])
	var whole: FramePlayer = autofree(FramePlayer.new(WHO))
	assert_null(whole._drawings, "no such file: his sheets")
	FramePlayer.pack(WHO)
	FramePlayer._cache.erase(WHO)
	var one: FramePlayer = autofree(FramePlayer.new(WHO))
	assert_not_null(one._drawings)
	assert_eq(FramePlayer.left(WHO), 0, "nothing of him is read ahead")
	assert_false(FramePlayer.warm_next(WHO))
	var sheets := {}
	var wrong := []
	var seen := 0
	for anim: String in whole.anims:
		for t in int(whole.anims[anim].len):
			for p: FramePlayer in [whole, one]:
				p.position = Vector2.ZERO
				p.play(anim, t)
			for pair: Array in [[whole.body, one.body], [whole.slash, one.slash], [whole.back, one.back]]:
				var a: Sprite2D = pair[0]
				var b: Sprite2D = pair[1]
				if a == null or not a.visible:
					continue
				if not sheets.has(a.texture):
					sheets[a.texture] = a.texture.get_image()
				seen += 1
				if [a.visible, a.offset, a.scale, a.region_rect.size] != [b.visible, b.offset, b.scale, b.region_rect.size] \
						or (sheets[a.texture] as Image).get_region(Rect2i(a.region_rect)).get_data() != b.texture.get_image().get_region(Rect2i(b.region_rect)).get_data():
					wrong.append("%s %d" % [anim, t])
	assert_gt(seen, 500)
	assert_eq(wrong, [])
	assert_lte(one._drawings._held, Drawings.KEEP)
	DirAccess.remove_absolute(Drawings.from % [WHO, WHO])
