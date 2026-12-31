extends GutTest
## A fighter's drawings packed one by one (view/drawings.gd) show exactly what his whole sheets show.

var who := ""
var _compared := {}  # fighter -> pictures of his compared with his sheets


func after_each() -> void:
	Drawings.in_memory = false
	Drawings.from = Drawings.FILE
	FramePlayer._cache.erase(who)


## [fighter, read as in the browser]
func _all() -> Array:
	var out: Array = [["shinobi", false]]
	for id in DirAccess.get_directories_at("res://art/frames"):
		if FileAccess.file_exists(FramePlayer.PATH % [id, id + ".json"]):
			out.append([id, true])
	return out


func test_every_drawing_and_trail_is_the_sheets_own(of: Array = use_parameters(_all())) -> void:
	who = of[0]
	Drawings.in_memory = of[1]  # the browser's way of reading them
	FramePlayer._cache.erase(who)
	Drawings.from = "user://%s_%s.drawings"
	DirAccess.remove_absolute(Drawings.from % [who, who])
	var whole: FramePlayer = autofree(FramePlayer.new(who))
	assert_null(whole._drawings, "no such file: his sheets")
	if whole._sheets.is_empty():
		pass_test(who + " has strips, no sheets")
		return
	FramePlayer.pack(who)
	FramePlayer._cache.erase(who)
	var one: FramePlayer = autofree(FramePlayer.new(who))
	assert_not_null(one._drawings)
	assert_eq(FramePlayer.left(who), 0, "nothing of him is read ahead")
	assert_false(FramePlayer.warm_next(who))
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
	var files := {}
	for k: String in one._drawings._where.keys().filter(func(n: String) -> bool: return not (n.begins_with("light|") or n.begins_with("blood|"))):  # and all that is packed, shown in play() or not, with the clear border
		var p: PackedStringArray = k.split("|")
		if not files.has(p[0]):
			var path: String = FramePlayer.SLASH_PATH % [who, p[0].trim_prefix("fx/")] if p[0].begins_with("fx/") else FramePlayer.PATH % [who, p[0]]
			files[p[0]] = (load(path) as Texture2D).get_image()
			files[p[0]].convert(Image.FORMAT_RGBA8)
		var part := Rect2i(int(p[1]), int(p[2]), int(p[3]), int(p[4]))
		var alone: Image = one._drawings.picture(p[0], part).get_image()
		var clear := Image.create_empty(alone.get_width(), alone.get_height(), false, Image.FORMAT_RGBA8)
		clear.blit_rect(files[p[0]], part, Vector2i.ONE * Drawings.EDGE)
		if clear.get_data() != alone.get_data():
			wrong.append(k)
		if p[0].begins_with("fx/"):
			continue
		for what: String in ["light", "blood"]:  # his light's and his blood's
			if not files.has(what + p[0]):
				files[what + p[0]] = (load(FramePlayer.PATH % [who, p[0].get_basename() + "_%s.png" % what]) as Texture2D).get_image()
				files[what + p[0]].convert(Image.FORMAT_RGBA8)
			var map: Image = files[what + p[0]]
			var cut: Image = one._drawings.light(p[0], part, what).get_image()
			var at: Vector2i = Vector2i(Drawings.light_at(part))
			for q: Vector2i in [Vector2i.ZERO, part.size / 2, part.size - Vector2i.ONE]:  # the texels round three of his: the sheet's
				var there: Vector2i = (part.position + q) / Drawings.LIGHT
				var here: Vector2i = (at + Vector2i.ONE * Drawings.EDGE + q) / Drawings.LIGHT
				for d: Vector2i in [Vector2i(-1, -1), Vector2i.ZERO, Vector2i(1, 1)]:
					if Rect2i(Vector2i.ZERO, map.get_size()).has_point(there + d) and map.get_pixelv(there + d) != cut.get_pixelv(here + d):
						wrong.append(what + " " + k)
	_compared[who] = one._drawings._where.size()
	one.set_light({"dir": [1, 0]})  # and his light is given the drawing's blood map with its place on it
	one.play("idle", 0)
	var m: ShaderMaterial = one.body.material
	assert_null(one._gore_map, "none unpacked for a clean man")
	one.set_gore(Vector2(0.5, 0))
	assert_eq([m.get_shader_parameter("gore_map"), m.get_shader_parameter("gore_worn"), m.get_shader_parameter("form_at")], [one._gore_map, one._worn.tex, one._map_at])
	assert_not_null(one._gore_map, "his blood")
	assert_eq(one.tip, whole._worn.tip, "his weapon drips the same")
	assert_gt(seen, 500)
	assert_eq(wrong, [])
	assert_lte(one._drawings._held, Drawings.KEEP)
	DirAccess.remove_absolute(Drawings.from % [who, who])


func test_every_fighter_was_compared() -> void:
	var men := ["celtic_champion", "chief", "han_vanguard", "huscarl", "immortal", "impi", "jaguar", "knight", "legionary", "medjay", "monk", "pirate", "ronin", "shinobi"]
	for id: String in men:
		assert_gt(int(_compared.get(id, 0)), 300, id)


## The web export leaves out every sheet that is packed, by its name; one it does not know would go up twice. What is no
## sheet of drawings (a chain, stripes) must stay in.
func test_the_web_export_leaves_out_the_packed_sheets_only() -> void:
	var presets := ConfigFile.new()
	assert_eq(presets.load("res://export_presets.cfg"), OK)
	var out := PackedStringArray()
	for section in presets.get_sections():
		if presets.get_value(section, "platform", "") == "Web":
			out = String(presets.get_value(section, "exclude_filter")).split(", ")
			assert_string_contains(String(presets.get_value(section, "include_filter")), "*.drawings")
	var left_out := func(path: String) -> bool:
		return Array(out).any(func(f: String) -> bool: return path.match(f))
	for id in DirAccess.get_directories_at("res://art/frames"):
		if not FileAccess.file_exists(FramePlayer.PATH % [id, id + ".json"]):
			continue
		var f: FramePlayer = autofree(FramePlayer.new(id))
		if f._sheets.is_empty():
			continue
		for file in DirAccess.get_files_at("res://art/frames/" + id):
			if file.ends_with(".png"):
				assert_eq(left_out.call("art/frames/%s/%s" % [id, file]), file.replace("_light.png", ".png").replace("_blood.png", ".png") in f._sheets, id + "/" + file)
		var trails := {}
		for s: Dictionary in f._slashes.values():
			trails[s.file] = true
		if not DirAccess.dir_exists_absolute("res://art/fx/" + id):
			continue  # no trail of his own yet
		for file in DirAccess.get_files_at("res://art/fx/" + id):
			if file.ends_with(".png") and left_out.call("art/fx/%s/%s" % [id, file]):
				assert_true(trails.has(file), "%s: %s is left out, so it must be packed" % [id, file])


## His most used drawings are unpacked under the versus screen, the next one of a move before it is shown, and a held
## move's loop stays unpacked.
func test_nothing_common_is_unpacked_in_the_fight() -> void:
	who = "shinobi"
	FramePlayer._cache.erase(who)
	Drawings.from = "user://%s_%s.drawings"
	FramePlayer.pack(who)
	FramePlayer._cache.erase(who)
	var calls := 0
	while FramePlayer.unpack_next(who) and calls < 500:
		calls += 1
	assert_between(calls, 1, 499)
	var one: FramePlayer = autofree(FramePlayer.new(who))
	var store: Drawings = one._drawings
	assert_lte(store._held, Drawings.KEEP)
	var before: int = Drawings._unpacks
	await wait_process_frames(2)
	for t in int(one.anims.idle.len):
		one.play("idle", t)
	assert_eq(Drawings._unpacks, before, "the idle was ready")
	store._shown.clear()
	store._held = 0
	one._followed = []
	one.play("usmash", 0)
	await wait_process_frames(2)
	one.play("usmash", 0)
	await wait_process_frames(2)
	one.play("usmash", 0)
	var r: Array = one.anims.usmash.rects[1]
	assert_true(store._shown.has(Drawings.key(one._sheets[int(r[0])], Rect2i(r[1], r[2], r[3], r[4]))), "the next one waits")
	DirAccess.remove_absolute(Drawings.from % [who, who])


## Eight fighters share one store: over it the longest unseen goes, whoever's, and what was shown last stays.
func test_all_fighters_share_one_store() -> void:
	var kept: Array[WeakRef] = Drawings._stores
	Drawings._stores = []
	var men: Array[Drawings] = []
	var size := Vector2i(512, 512)  # 1 MB each
	var small: PackedByteArray = Image.create_empty(512, 512, false, Image.FORMAT_RGBA8).get_data().compress(FileAccess.COMPRESSION_ZSTD)
	for i in 8:
		var d := Drawings.new()
		d._bytes = small
		for n in 40:
			d._where[str(n)] = [0, small.size()]
		Drawings._stores.append(weakref(d))
		men.append(d)
	assert_eq(Drawings.share(), 15 << 20)
	for d in men:
		for n in 40:
			d._unpacked(str(n), size)
	var sum := 0
	for d in men:
		sum += d._held
		assert_eq(d._held, d._shown.size() << 20)
		assert_eq(d._seen.size(), d._shown.size())
	assert_eq(sum, Drawings.ALL)
	assert_eq(men[7]._shown.size(), 40, "the last one's loop is whole")
	assert_eq(men[0]._shown.size(), 0)
	Drawings._stores = kept
