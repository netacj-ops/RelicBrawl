extends GutTest
## Five to eight players on one computer: the fight display, the places, the rules' third page, the colours, the saved
## things that were four long, and a browser's half-size sheets (FramePlayer.fit). Up to four stay as they were.

const Main = preload("res://view/main.gd")
const ALL: PackedStringArray = ["knight", "huscarl", "shinobi", "medjay", "monk", "chief", "jaguar", "celtic_champion"]


class Names extends Hud:
	var said: Array = []  # [where, words, size, font]

	func _text(at: Vector2, s: String, size: int, _colour: Color, _outline := Color.BLACK, font: Font = null) -> void:
		said.append([at, s, size, font if font != null else _font])

	func _tag(_i: int) -> void:
		pass


func _hud(n: int) -> Names:
	var hud := Names.new()
	hud.sim = Sim.new(n, 1, 3, null, null, ALL.slice(0, n))
	hud.sim.start_left = 0
	hud.colours.assign(Main.PLAYER_COLOURS.slice(0, n))
	for i in n:
		hud.labels.append("P%d  WWWWWWWWWW" % (i + 1))
		hud.tags.append("WWWWWWWWWW")
		hud.sim.fighters[i].percent = 188800
	add_child_autofree(hud)
	hud.tick()
	return hud


func test_the_cards_and_names_of_eight_stand_clear_of_each_other() -> void:
	for n in range(5, 9):
		var hud := _hud(n)
		await wait_process_frames(3)
		for i in n:
			assert_true(Rect2(Vector2.ZERO, Hud.VIEW).encloses(hud.card(i)), "%d: card %d on the screen" % [n, i])
			for k in i:
				assert_false(hud.card(i).intersects(hud.card(k)), "%d: cards %d and %d" % [n, k, i])
		var names: Array = hud.said.filter(func(c: Array) -> bool: return "W" in c[1])
		assert_gte(names.size(), n, "%d names" % n)
		for i in n:
			var c: Array = names[i]
			var end: float = c[0].x + c[3].get_string_size(c[1], HORIZONTAL_ALIGNMENT_LEFT, -1, c[2]).x
			assert_lte(end, hud.card(i).end.x + 1.0 if n > 5 else hud.card(i).position.x + 960.0 / n - 6.0, "%d: name %d ends before the next man" % [n, i])


func test_every_fighters_name_fits_his_narrow_card_in_one_size() -> void:
	for n in range(6, 9):
		var hud := _hud(n)
		for i in n:
			hud.tags[i] = "CPU %d" % (i + 1)
			hud.labels[i] = "%s  %s" % [FighterSelect.shown(ALL[-1 - i]), hud.tags[i]]
		hud.said.clear()
		hud._canvas.queue_redraw()
		hud.tick()
		await wait_process_frames(3)
		for i in n:
			var his: String = FighterSelect.shown(ALL[-1 - i]).to_upper()
			var drawn: Array = hud.said.filter(func(c: Array) -> bool: return String(c[1]).begins_with(his + " ") and not String(c[1]).contains("…"))
			assert_gt(drawn.size(), 0, "%d fighters: %s" % [n, his])
			for c: Array in drawn:
				assert_eq(c[2], 13 if n == 6 else 12, "%d fighters: %s in the size of all" % [n, his])


## On the wide cards a long name lost to "CPU 4" (the Highlander's, the Warchief's): the fighter's name stays, whoever plays him.
func test_every_fighters_name_stays_on_his_wide_card() -> void:
	for n: int in [4, 5]:
		for who: String in ALL + PackedStringArray(["pirate", "ronin", "han_vanguard", "immortal", "legionary", "impi"]):
			for tag: String in ["CPU %d", "P%d"]:
				var hud := _hud(n)
				for i in n:
					hud.tags[i] = tag % (i + 1)
					hud.labels[i] = "%s  %s" % [FighterSelect.shown(who).to_upper(), hud.tags[i]]
					hud.bots.append(tag != "P%d")
				hud.said.clear()
				hud._canvas.queue_redraw()
				hud.tick()
				await wait_process_frames(2)
				var his: String = FighterSelect.shown(who).to_upper()
				for i in n:
					assert_true(hud.said.any(func(c: Array) -> bool: return String(c[1]).begins_with(his) and String(c[1]).ends_with(str(i + 1))), "%d fighters: %s as %s" % [n, his, hud.tags[i]])
				for c: Array in hud.said:
					assert_lte(c[0].x + c[3].get_string_size(c[1], HORIZONTAL_ALIGNMENT_LEFT, -1, c[2]).x, Hud.VIEW.x, "%d fighters: %s on the screen" % [n, c[1]])


func test_up_to_four_cards_stand_where_they_stood() -> void:
	for n in range(2, 5):
		for i in n:
			assert_eq(_hud(n).card(i), Rect2(Vector2(960.0 * (i + 1) / (n + 1), 503.0) - Hud.METER / 2.0, Hud.METER))


func test_everybody_casts_a_shadow() -> void:
	assert_eq((autofree(Lighting.new()) as Lighting)._shadows.size(), Main.MAX_PLAYERS)


func test_the_results_place_all_eight() -> void:
	var sim := Sim.new(8, 1, 3, null, null, ALL)
	for i in range(1, 8):
		sim.fighters[i].lives = 0
		sim.fighters[i].state = Fighter.State.OUT
		sim.fighters[i].out_frame = i * 100
	assert_eq(ResultsScreen.placings(sim, 3).map(func(r: Array) -> int: return r[1]), [0, 7, 6, 5, 4, 3, 2, 1])
	assert_eq(ResultsScreen.PLACES.size(), 8)
	assert_eq(ResultsScreen.SPOTS.size(), 8, "a place behind the winner for each of the seven")
	for k in ResultsScreen.SPOTS.size():
		assert_eq(ResultsScreen.SPOTS[k].size(), k)
	var colours: Array[Color] = []
	colours.assign(Main.PLAYER_COLOURS)
	var s := ResultsScreen.new(sim, colours, 3, false)
	add_child_autofree(s)
	assert_eq(s.men.size(), 8)
	var words: Array = s.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.text in ["1", "2", "3", "4", "5", "6", "7", "8"] and l.position.x == CloseView.X)
	assert_eq(words.size(), 8, "eight rows")
	for l: Label in words:
		assert_lt(l.position.y + CloseView.face().get_ascent(28), 440.0, "over the choices")
	var labels: Array = s.find_children("*", "Label", true, false)
	var names: Array = labels.filter(func(l: Label) -> bool: return l.position.x == CloseView.X + 44.0 and not l is CloseView.Small)
	var tags: Array = labels.filter(func(l: Label) -> bool: return l.position.x == CloseView.X + 45.0 and l is CloseView.Small and l.is_visible_in_tree())
	assert_eq([names.size(), tags.size()], [8, 8])
	for k in 8:
		var z: int = names[k].get_theme_font_size("font_size")
		var base: float = names[k].position.y + roundf(CloseView.face().get_ascent(z))
		assert_gt(tags[k].position.y, base, "row %d: who plays him stands under his name" % k)
		if k > 0:
			assert_gte(base - 0.75 * z, tags[k - 1].position.y + 13.0, "row %d: his name is clear of the row over it" % k)


func test_the_rules_have_a_third_page_for_more_than_four() -> void:
	var s := RulesScreen.new(MatchRules.new(), 3, PackedStringArray(["knight", "huscarl"]), 8)
	add_child_autofree(s)
	s.change("teams", 1)
	s.change("handicap", 1)
	var list := s.rows()
	assert_true("each" in list and list.find("team7") > list.find("set") and list.find("start7") > list.find("set"))
	s.cursor = list.find("each")
	assert_eq(s.page(), Vector2i(list.find("more") + 1, list.find("set") + 1))
	s._confirm()
	assert_eq(s.rows()[s.cursor], "team0", "opened")
	assert_eq(s.page(), Vector2i(list.find("set") + 1, list.size()))
	assert_lte(s._rect(list.size() - 1).end.y, 460.0, "all sixteen over the foot")
	s.change("team4", 1)
	assert_eq(Array(s.rules.teams), [0, 1, 0, 1, 1, 1, 0, 1])
	s._back()
	assert_eq(s.rows()[s.cursor], "each", "back a page")
	s._back()
	assert_eq(s.rows()[s.cursor], "more", "and the first")
	s.cursor = 0
	s._turn(true)
	assert_eq(s.rows()[s.cursor], list[list.find("more") + 1], "a click on More rules from any line")


func test_eight_on_one_fighter_have_eight_colours() -> void:
	for id in ALL:
		var looks := {}
		for pick in Main.MAX_PLAYERS:
			looks[str(Main.alt_look(id, pick))] = true
		assert_eq(looks.size(), 8, id)


func test_the_layers_of_eight_are_ones_the_engine_has() -> void:
	for i in range(1, 8):
		assert_gt(Doll.layer(i), Doll.layer(i - 1))
	assert_lt(Doll.layer(7), Doll.Z_SPAN * 5 - 2, "under what lies over all fighters")
	assert_lte(Doll.Z_SPAN * 5, RenderingServer.CANVAS_ITEM_Z_MAX)
	for i in 4:
		assert_eq(Doll.layer(i), Doll.Z_SPAN * (i + 1), "the first four as they were")


func test_what_was_saved_for_four_still_opens() -> void:
	var real := Bindings.path
	Bindings.path = "user://test_eight_%d.json" % OS.get_process_id()
	Bindings.players = Bindings.defaults()
	assert_eq(Bindings.players.size(), 8)
	Bindings.save_file()
	var text := FileAccess.get_file_as_string(Bindings.path)
	var old: Dictionary = JSON.parse_string(text)
	old.players = (old.players as Array).slice(0, 4)
	FileAccess.open(Bindings.path, FileAccess.WRITE).store_string(JSON.stringify(old))
	assert_eq(Bindings.load_file(), "", "no message")
	assert_eq(Bindings.players.size(), 8)
	DirAccess.remove_absolute(Bindings.path)
	Bindings.path = real
	Bindings.players = Bindings.defaults()
	var r := MatchRules.from_dict({"teams": [1, 0, 0, 1]})
	assert_eq(Array(RulesScreen._plain(r).teams), [1, 0, 0, 1, 0, 1, 0, 1], "four teams saved: the others in turn")


## A browser holds eight different fighters only at half size; the sheets say their full size, so nothing moves on them.
func test_a_browser_reads_more_than_four_fighters_at_half_size() -> void:
	FramePlayer._cache.clear()
	assert_false(FramePlayer.fit(ALL), "on a PC always whole")
	FramePlayer.tight = true
	assert_false(FramePlayer.fit(ALL.slice(0, 4) + ALL.slice(0, 4)), "eight players on four fighters: whole")
	var p := FramePlayer.new("knight")
	add_child_autofree(p)
	p.play("idle", 0)
	var whole: Texture2D = p.body.texture
	var rect := p.body.region_rect
	assert_true(FramePlayer.fit(ALL))
	p.play("idle", 0)
	var small: Texture2D = p.body.texture
	assert_ne(small, whole)
	assert_eq(p.body.region_rect, rect)
	assert_eq(small.get_width(), whole.get_width() + whole.get_width() % 2, "its full size, made even")
	assert_eq((small as ImageTexture).get_image().get_width(), small.get_width() / 2, "half of it held")
	var winner := FramePlayer.new("knight")
	add_child_autofree(winner)
	winner.whole("victory")
	winner.play("victory", 0)
	assert_false(winner.body.texture is ImageTexture, "the winner on the win screen: whole")
	p.play("victory", 0)
	assert_true(p.body.texture is ImageTexture, "the match's own stay at half")
	FramePlayer.warm("knight")
	assert_eq(FramePlayer.left("knight"), 0, "his slashes too")
	assert_true(FramePlayer.fit(ALL.slice(0, 2)), "fewer again: whole")
	FramePlayer.tight = false
	assert_false(FramePlayer.half)
	FramePlayer._cache.clear()


## The owner: "maybe they should go into a larger ring": one fire, however many come.
func test_eight_sit_in_one_ring() -> void:
	var cpu: Array[bool] = [false, true, true, true]
	var s := FighterSelect.new(ALL, func() -> Array[bool]: return cpu)
	add_child_autofree(s)
	s._refresh()
	cpu.append_array([true, true, true, true])
	s._refresh()
	for k in 90:
		s._physics_process(0.0)
	assert_eq(s._scene.hearth.position, SelectScene.HEARTH, "the fire stays")
	for p in 8:
		assert_eq(s._feet(p), SelectScene.seat(p, 8), "seat %d has glided to its place" % p)
	assert_eq(range(8).map(s._colours), [8, 8, 8, 8, 8, 8, 8, 8])
