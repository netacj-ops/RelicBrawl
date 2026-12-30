extends GutTest
## The maps of 22 and 29 December (tools/art/stages/build_maps6.py). Their stage.json matches core/stage.gd, and the drawn deck and platforms lie on the layout
## within 4 art px (plain slabs stand in, "stand_in", until a deck is drawn).

const MAPS: PackedStringArray = ["cloudstep", "hotgates", "steppe", "citadel", "oldstones", "quay", "montsaintmichel",
	"harlech", "hohenwerfen", "malbork", "grove", "fleet"]
const NO_GRASS := {"montsaintmichel": 0, "steppe": 1, "oldstones": 1}  # depths of weather left since the blown grass is out
const TOL := 4  # art px, 2 a world px


## The maps that have their backdrop.
func _maps() -> Array:
	var have := Array(MAPS).filter(func(id: String) -> bool: return FileAccess.file_exists(StageView.DIR % id + "stage.json"))
	if have.size() < MAPS.size():
		pending("a map has no backdrop yet")
	return have


## The paint of the deck and the platforms over the whole screen, at rest.
func _paint(id: String) -> Image:
	var all := Image.create(960, 540, false, Image.FORMAT_RGBA8)
	for l: Dictionary in StageView.layers(id):
		if String(l.file) in ["main.png", "sling.png", "hung.png"]:
			var img := Image.load_from_file(ProjectSettings.globalize_path(StageView.DIR % id + String(l.file)))
			img.convert(Image.FORMAT_RGBA8)
			all.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(int(l.at[0]), int(l.at[1])))
	return all


## The longest painted stretch of row y from x0 to x1, gaps of up to 4 px closed: [first, last + 1].
func _run(img: Image, y: int, x0: int, x1: int) -> Vector2i:
	var best := Vector2i.ZERO
	var from := -1
	var last := -9
	for x in range(maxi(x0, 0), mini(x1, img.get_width())):
		if img.get_pixel(x, y).a < 0.5:
			continue
		if x - last > 5:
			from = x
		last = x
		if last + 1 - from > best.y - best.x:
			best = Vector2i(from, last + 1)
	return best


## The owner on 22 December: all of them, for everyone.
func test_all_of_them_are_in_the_select_and_in_random() -> void:
	var sel: StageSelect = add_child_autofree(StageSelect.new(""))
	for id in MAPS:
		assert_true(id in sel._ids, "%s in the select" % id)
		assert_true(Stage.DECKS.has(id), "%s has its layout" % id)
	var drawn := {}
	seed(5)
	for n in 400:
		drawn[StageSelect.draw("swamp")] = true
	for id in StageView.IDS:
		assert_eq(drawn.has(id), id != "swamp", "Random draws %s" % id)


## The loaded Truce's shade lies behind the deck, on no map in the mist or the grass at its foot.
func test_the_dark_is_drawn_on_the_deck_of_every_map() -> void:
	var tex := ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))
	for id in StageView.IDS:
		var view: StageView = autofree(StageView.new())
		view.show_stage(id)
		view.darken(tex, Vector2(400, 300), 0.5)
		var on: Array = view.get_children().filter(func(l: StageView.Layer) -> bool: return l.dark_strength > 0.0).map(
			func(l: StageView.Layer) -> String: return l.tex.resource_path.get_file())
		assert_eq(on, ["main.png"], id)


func test_the_select_has_room_for_all_of_them() -> void:
	var ids := StageView.IDS.duplicate()
	var sel: StageSelect = add_child_autofree(StageSelect.new("swamp", 3, 0, false, ids))
	assert_eq(sel._ids.size(), 20, "19 stages and Random")
	for k in 20:
		var r: Rect2 = sel._tile(k)
		assert_true(Rect2(StageSelect.PREVIEW.end.x, 0, StageView.SCREEN.x - StageSelect.PREVIEW.end.x, 500).encloses(r), "tile %d: right of the preview, over the hints" % k)
		assert_eq(sel._tile_at(r.get_center()), k)
		for j in k:
			assert_false(sel._tile(j).intersects(r), "tiles %d and %d" % [j, k])
		if k < 19:
			assert_lte(MapScreen._width(sel._labels[k]), r.size.x - 4.0, "%s fits its tile" % sel._labels[k])
	sel.cursor = 19
	sel.move(1, 0)
	assert_eq(sel.cursor, 16, "four across: right of Random wraps to its row's first")
	sel.move(0, 1)
	assert_eq(sel.cursor, 0, "down from the last row: the top")


func test_every_new_map_matches_its_layout_and_has_its_pictures() -> void:
	for id: String in _maps():
		var st := Stage.new(id)
		var d: Dictionary = StageView.info(id)
		assert_false(String(d.get("name", "")).is_empty(), "%s has a name" % id)
		assert_true(d.get("light", {}).has("ambient"), "%s lights the fighters" % id)
		assert_true(Effects.GROUNDS.has(id), "%s names its floor's dust" % id)
		var g: Dictionary = d.geometry
		assert_eq(PackedInt32Array(g.main), PackedInt32Array([st.floor_left / Stage.SUB, st.floor_y / Stage.SUB, st.floor_right / Stage.SUB, st.floor_bottom / Stage.SUB]), "%s: the floor" % id)
		assert_eq(Array(g.platforms).size(), st.platforms.size(), "%s: its platforms" % id)
		for k in st.platforms.size():
			var p: Vector3i = st.platforms[k] / Stage.SUB
			assert_eq(PackedInt32Array(g.platforms[k]), PackedInt32Array([p.x, p.y, p.z]), "%s platform %d" % [id, k])
		var thumb := Image.load_from_file(ProjectSettings.globalize_path(StageView.DIR % id + "thumb.png"))
		assert_eq(Vector2(thumb.get_size()), StageSelect.TILE, "%s: a 160 x 90 picture for the select" % id)
		var seen := {}
		for y in thumb.get_height():
			for x in thumb.get_width():
				seen[thumb.get_pixel(x, y).to_rgba32()] = true
		assert_lte(seen.size(), 128, "%s: its select picture in the map's own colours" % id)
		var view: StageView = autofree(StageView.new())
		view.show_stage(id)
		var still: Array = StageView.layers(id).filter(func(l: Dictionary) -> bool: return not l.has("bits") and not l.has("loop"))  # those only in a fight
		assert_eq(view.get_child_count(), still.size(), "%s: every picture loads" % id)
		var over: Array = still.map(func(l: Dictionary) -> String: return String(l.file))
		over = over.slice(over.find("main.png") + 1).filter(func(f: String) -> bool: return f not in ["foot_far.png", "foot.png", "wave.png"])
		assert_eq(over, ["sling.png"] if Stage.MOVING.has(id) else [], "%s: only what lives at its foot is drawn over the deck" % id)
		for l: Dictionary in StageView.layers(id):
			if String(l.file) == "wave.png":  # it breaks on the posts, well under the fighters' feet (2 art px a world px)
				assert_gte(float(l.at[1]), st.floor_y / Stage.SUB * 2.0 + 32.0, "%s: a wave under the walking line" % id)


func test_the_drawn_deck_and_platforms_lie_on_the_layout() -> void:
	for id: String in _maps():
		var img := _paint(id)
		var st := Stage.new(id)
		var deck := _run(img, 400, 0, 960)
		assert_almost_eq(deck.x, maxi(st.floor_left * 2 / Stage.SUB, 0), TOL, "%s: the deck's left end" % id)
		assert_almost_eq(deck.y, st.floor_right * 2 / Stage.SUB, TOL, "%s: the deck's right end" % id)
		var back := 400  # up from the walking row to the deck's back edge: he stands on its top, not on its rim
		while back > 330 and _run(img, back - 1, 0, 960).y - _run(img, back - 1, 0, 960).x > (deck.y - deck.x) * 3 / 4:
			back -= 1
		assert_almost_eq(back, 400 - int(StageView.info(id).lift), 12 if id == "grove" else TOL, "%s: the deck's back edge is `lift` over the walking row" % id)  # the Grove's is moss, in mounds
		for k in st.platforms.size():
			var p: Vector3i = st.platforms[k] * 2 / Stage.SUB  # art px
			var on := _run(img, p.z, p.x - 30, p.y + 30)
			assert_almost_eq(on.x, p.x, TOL, "%s platform %d: its left end" % [id, k])
			assert_almost_eq(on.y, p.y, TOL, "%s platform %d: its right end" % [id, k])
			var top: int = p.z
			while top > p.z - 30 and _run(img, top - 1, p.x - 30, p.y + 30).y - _run(img, top - 1, p.x - 30, p.y + 30).x > (p.y - p.x) * 3 / 4:
				top -= 1
			assert_between(top, p.z - 16, p.z - 1, "%s platform %d: its back edge just over the walking row" % [id, k])


func test_every_kill_line_is_outside_the_widest_view() -> void:
	for id: String in StageView.IDS:
		var span: Rect2 = StageView.span(id)
		var st: Stage = Sim.new(2, 1, 2, null, null, PackedStringArray(), id).stage
		var lines := Rect2(Vector2(st.blast_left, st.blast_top) / Stage.SUB, Vector2(st.blast_right - st.blast_left, st.blast_bottom - st.blast_top) / Stage.SUB)
		assert_true(lines.encloses(span.grow(40.0)), "%s: 40 px of border and more, %s round %s" % [id, lines, span])


## Where a map's camera may go ("wide") its base has paint, the still sky its parallax share, and no KO line is on screen.
func test_the_new_maps_are_painted_where_the_camera_goes() -> void:
	for id: String in _maps():
		var span: Rect2 = StageView.span(id)
		var st: Stage = Sim.new(2, 1, 2, null, null, PackedStringArray(), id).stage
		assert_gt(span.position.x, float(st.blast_left) / Stage.SUB, "%s: the left KO line" % id)
		assert_lt(span.end.x, float(st.blast_right) / Stage.SUB, "%s: the right one" % id)
		assert_gt(span.position.y, float(st.blast_top) / Stage.SUB, "%s: the top one" % id)
		var side: float = -span.position.x * 2.0
		var up: float = -span.position.y * 2.0
		var layers: Array = StageView.layers(id)
		for n in mini(2, layers.size()):
			var l: Dictionary = layers[n]
			if l.has("scroll") or l.has("pulse") or l.has("loop") or String(l.file) == "main.png":
				continue
			var p: float = 1.0 if n == 0 else float(l.parallax)
			var tex: Texture2D = load(StageView.DIR % id + String(l.file))
			var k: Array[PackedVector2Array] = StageView.stretch(id)
			var cells: int = int(Dictionary(l.get("frames", {})).get("cells", 1))
			assert_lte(StageView.Layer._drawn(float(l.at[0]), k[0]), -ceilf(side * p), "%s %s: left" % [id, l.file])
			assert_gte(StageView.Layer._drawn(float(l.at[0]) + tex.get_width() / cells, k[0]), 960.0 + ceilf(side * p), "%s %s: right" % [id, l.file])
			assert_lte(StageView.Layer._drawn(float(l.at[1]), k[1]), -ceilf(up * p), "%s %s: top" % [id, l.file])


## A map with room below the old picture is painted to the widest view's edge on every side.
func test_a_map_with_room_is_painted_to_the_edge_of_the_widest_view() -> void:
	for id: String in StageView.IDS:
		if not StageView.info(id).get("wide", {}).has("art_px_bottom"):
			continue
		var span: Rect2 = StageView.span(id)
		var l: Dictionary = StageView.layers(id)[0]
		var tex: Texture2D = load(StageView.DIR % id + String(l.file))
		assert_true(Rect2(Vector2(l.at[0], l.at[1]) / 2.0, tex.get_size() / 2.0).encloses(span), "%s: its painting covers the view" % id)
		assert_true(span.encloses(FightCamera.FRAME), "%s: as wide as the view gets" % id)


## The owner: "Make sure every map has lighting and FX like the originals". Every map, old and new: moving weather, its deck
## over it, dust, a select picture and the fighters' light, the one in fighter_lights.json. The new ones have weather in two
## depths, mist and a slow added glow besides (of the seven only the swamp has those).
func test_every_map_has_its_light_and_effects() -> void:
	var lights: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/art/stages/fighter_lights.json"))
	for id: String in StageView.IDS:
		var fresh: bool = id in MAPS
		var d: Dictionary = StageView.info(id)
		assert_eq(d.get("light", {}), lights.get(id), "%s: the light of fighter_lights.json" % id)
		for key: String in ["ambient", "ambient_strength", "exposure", "rim", "rim_strength", "rim_dir", "feet_dark", "shade"]:
			assert_true(d.get("light", {}).has(key), "%s: its light has %s" % [id, key])
		assert_true(Effects.GROUNDS.has(id), "%s: its floor's dust" % id)
		assert_true(FileAccess.file_exists(StageView.DIR % id + String(d.get("thumb", "-"))), "%s: its select picture" % id)
		var all: Array = StageView.layers(id)
		var files: Array = all.map(func(l: Dictionary) -> String: return String(l.file))
		var deck: int = files.find("main.png")
		assert_eq(files[0], "far.png", id)
		assert_gt(deck, 0, "%s: its deck" % id)
		var depths := {}
		for n in all.size():
			var l: Dictionary = all[n]
			var adds: bool = l.get("blend", "") == "add"
			if String(l.file).begins_with("foot"):
				continue
			if (l.has("scroll") or l.has("pulse")) and not adds:
				assert_lt(n, deck, "%s %s: behind the deck" % [id, l.file])
				if String(l.file) not in ["mist.png", "wisps.png", "tide.png"]:
					depths[float(l.parallax)] = true
			if adds and not l.has("wind"):  # a gust swells and dies in 5 s: no flash either
				assert_gte(int(l.pulse.period), 120, "%s %s: a slow pulse, no flash" % [id, l.file])
		assert_gte(depths.size(), int(NO_GRASS.get(id, 2 if fresh else 1)), "%s: weather, how many depths" % id)
		if fresh:
			assert_has(files, "mist.png", id)
			if files.has("glow.png"):  # where clouds pass, the painted light swells instead
				assert_eq(String(all[files.find("glow.png")].get("blend", "")), "add", "%s: its glow" % id)


## The owner, 2026-12-30: "Some of the mist effects move around with the screen when they shouldn't." A bank of mist goes with the map
## (its painting moves at 1.0 whatever far.png's own number says), drifts one way, and no gust drives it off.
func test_the_mist_stays_on_the_map() -> void:
	for id: String in StageView.IDS:
		for l: Dictionary in StageView.layers(id):
			var bank: bool = ["mist", "wisps", "gust_wisps", "haze", "foot"].any(func(s: String) -> bool: return String(l.file).begins_with(s))
			if not bank or not l.has("scroll"):
				continue
			var push: float = l.get("wind", {}).get("push", 0.0)
			assert_eq(float(l.parallax), 1.0, "%s %s: it goes with the map" % [id, l.file])
			assert_true(absf(push) <= 0.4 and push * float(l.scroll) >= 0.0, "%s %s: a gust only hurries it a little" % [id, l.file])


## The owner: "the mont saint Michael one has grass that makes the bottom of the stage better I want more stuff like that".
## Grass, foam, cloud or mist lies over the deck's foot (waiting while its drawings are not there yet): under the walking edge, and still against the deck when the camera moves.
func test_something_lives_at_every_new_decks_foot() -> void:
	for id: String in _maps():
		var feet: Array = StageView.layers(id).filter(func(l: Dictionary) -> bool: return String(l.file).begins_with("foot"))
		if feet.is_empty() and not StageView.layers(id).any(func(l: Dictionary) -> bool: return l.has("loop")):  # a living sea is enough
			pending("%s: the drawings of its moving grass or water are not there yet" % id)
		for l: Dictionary in feet:
			assert_eq(float(l.parallax), 1.0, "%s %s: it moves with the deck" % [id, l.file])
			assert_true(l.has("scroll") or int(l.get("frames", {}).get("cells", 0)) in range(3, 7), "%s %s: it moves" % [id, l.file])
			if l.has("frames"):  # cut from the painting: under the deck and the weather
				assert_eq(StageView.layers(id).find(l), 2, "%s: right over the painting and its glow" % id)
				continue
			var img := Image.load_from_file(ProjectSettings.globalize_path(StageView.DIR % id + String(l.file)))
			assert_gte(int(l.at[1]) + img.get_used_rect().position.y, 424, "%s %s: 12 px under the walking row" % [id, l.file])


## Mont-Saint-Michel (the owner: "It should be pale green with grass and wind"): all that blows goes the same way, in gusts of
## one beat, never backwards.
func test_the_wind_on_mont_saint_michel_blows_one_way() -> void:
	var view: StageView = autofree(StageView.new())
	view.show_stage("montsaintmichel")
	var blown := 0
	for l: StageView.Layer in view.get_children():
		if l.move.x == 0.0:
			continue  # the still pictures and the drawn grass
		if l.gust.is_empty():
			assert_gt(l.move.x, 0.0, "the clouds too")
			continue
		blown += 1
		assert_eq(int(l.gust.period), 540, "one beat")
		assert_gt(l.move.x - float(l.gust.px) * TAU / float(l.gust.period), 0.0, "never backwards")
		l.at_frame(135)
		assert_almost_eq(l._shift.x, fposmod(l.move.x * 135 + float(l.gust.px), l.cell_size().x), 0.01, "the gust carries it ahead")
	assert_gte(blown, 2, "mist in two depths")


## The quay's grating is a layer of its own that goes where the sim's platform goes.
func test_the_quays_grating_follows_its_platform() -> void:
	var view: StageView = autofree(StageView.new())
	view.show_stage("quay")
	var sling: StageView.Layer = view.get_child(view.get_child_count() - 1)
	assert_eq(sling.follow, 0)
	view.at_frame(1351)
	assert_almost_eq(sling._shift.x, 200.0, 0.001, "at the right stop")


## The command line starts one, for the clips; the online room is in tests/net/test_net_game.gd.
func test_a_fight_runs_on_each_new_map() -> void:
	for id: String in _maps():
		var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
		game._set_stage(id)
		game._restart()
		assert_eq(game.sim.stage.platforms.size(), Array(Stage.THIN.get(id, [])).size(), id)
		assert_eq(game.camera.span, StageView.span(id), id)
