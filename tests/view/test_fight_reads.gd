extends GutTest
## A file read in the middle of a fight is a dropped frame (the owner, on update 10: "makes the game lag a little bit").
## Everything a fight needs is read before the countdown ends and kept. This test knows every function in view/ that
## reads a file: a new one fails here, so whoever adds it sees to it that it runs before the fight, and then lists it.

const Main := preload("res://view/main.gd")
const READS := "(?<![\\w.])load\\(|get_file_as_string|FileAccess\\.open|ResourceLoader\\.load"
const KNOWN: Array[String] = [
	"ahead.gd:come",
	"ahead.gd:finish",
	"ambience.gd:show_map",
	"announcer.gd:has",
	"archive_screen.gd:_init",
	"aura.gd:warm",
	"bindings.gd:load_file",
	"bindings.gd:save_file",
	"birds.gd:_cell",
	"birds.gd:load_file",
	"birds.gd:set_on",
	"camp_sound.gd:warm_next",
	"credits_screen.gd:_init",
	"decisive.gd:warm_next",
	"doll.gd:_init",
	"drawings.gd:_packed",
	"drawings.gd:of",
	"drawings.gd:pack",
	"doll.gd:_json",
	"effects.gd:load_sheets",
	"effects.gd:_read_slashes",
	"fighter_select.gd:_init",
	"fighter_select.gd:warm_next",
	"fighter_select.gd:_art",
	"fighter_select.gd:_main",
	"finisher.gd:drawn",
	"finisher.gd:warm_next",
	"frame_player.gd:_init",
	"frame_player.gd:_picture",
	"frame_player.gd:_read",
	"frame_player.gd:_sheet",
	"frame_player.gd:_slash_tex",
	"frame_player.gd:load_strip",
	"frame_player.gd:pack",
	"frame_player.gd:set_blood",
	"fx_layers.gd:_init",
	"gore.gd:load_file",  # as main.gd is built
	"gore.gd:set_mode",
	"hud.gd:_heads",
	"hud.gd:_fx",
	"ko_show.gd:warm",
	"lighting.gd:load_file",  # the Lighting setting, read once at the start and written from its settings row
	"lighting.gd:load_glows",  # which moves throw light, read once while a map is set up
	"lighting.gd:set_mode",
	"main.gd:(top)",
	"main.gd:_load_last",
	"main.gd:_save_last",
	"main.gd:_read_one",
	"line_row.gd:art",  # all of a line-up match's before its start
	"load_screen.gd:_init",
	"map_screen.gd:_init",
	"menu_scene.gd:cut",
	"moments.gd:takes",
	"move_fx.gd:_init",
	"move_fx.gd:_read_files",  # _init's, as the fight is made
	"move_fx.gd:keep",
	"music.gd:_init",
	"music.gd:_add",
	"music.gd:save",
	"music.gd:apply_volumes",
	"player_card.gd:_init",  # the room and the versus screen
	"player_names.gd:load_file",
	"player_names.gd:save_file",
	"rank.gd:picture",  # the room's cards and the results: never in a fight
	"records.gd:load_file",
	"records.gd:save_file",
	"records.gd:feats",
	"replays.gd:(top)",
	"replays.gd:save",
	"replays.gd:read",
	"replays.gd:watch",
	"replays.gd:open",
	"results_screen.gd:_place",
	"results_screen.gd:_weather_on",
	"rules_screen.gd:(top)",
	"rules_screen.gd:load_file",
	"rules_screen.gd:save_file",
	"rumble.gd:load_file",
	"rumble.gd:set_on",
	"seated.gd:mouth",  # the select's seats alone
	"select_scene.gd:place",
	"sfx.gd:_load_takes",
	"sfx.gd:ui_stream",
	"sound_test.gd:pieces",
	"stage_select.gd:thumb",
	"stage_select.gd:_read_next",
	"squire_card.gd:_paint",  # his page, in the menu
	"squire_keep.gd:load_file",  # as the game starts
	"squire_keep.gd:save_file",  # as the results open, or the fight is left
	"stage_view.gd:info",
	"stage_view.gd:_own",  # show_stage's, while a map is set up
	"stage_view.gd:_sharp_add",
	"stage_view.gd:show_stage",
	"sun_light.gd:warm",
	"sword_fire.gd:warm",
	"tempest.gd:painted",
	"tempest.gd:piece",
	"tempest.gd:box",
	"tempest.gd:play",
	"tempest.gd:_init",
	"title_screen.gd:_init",  # the title's map, still, kept from the first time
	"title_screen.gd:_read_map",  # what lives of it, beside the title
	"title_screen.gd:read",
	"title_screen.gd:words",  # the title's recordings, beside the title
	"tower_screen.gd:(top)",  # between the fights of Conquest, as it is made
	"tower_sky.gd:(top)",
	"training.gd:(top)",
	"tuning_panel.gd:_entries",
	"tuning_panel.gd:_save_file",
	"versus_screen.gd:tips",
	"wisps.gd:warm",
]


func test_no_new_place_in_the_view_reads_a_file() -> void:
	var reads := RegEx.create_from_string(READS)
	var head := RegEx.create_from_string("^\\s*(?:static )?func (\\w+)")
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at("res://view"):
		if not file.ends_with(".gd"):
			continue
		var fn := "(top)"
		for line: String in FileAccess.get_file_as_string("res://view/" + file).split("\n"):
			var m := head.search(line)
			if m != null:
				fn = m.get_string(1)
			if reads.search(line.get_slice("#", 0)) != null and not found.has(file + ":" + fn):
				found.append(file + ":" + fn)
	assert_gt(found.size(), 40, "the view's files were read")
	for place: String in found:
		assert_true(KNOWN.has(place), place + " reads a file: make sure it runs before the countdown ends, then list it here")


## Every sheet of a fighter that is read is handed on to be drawn once (Transition.Toucher): none waits for his move.
func test_every_picture_read_is_drawn_once_before_it_is_needed() -> void:
	FramePlayer._cache.erase("knight")
	Transition.touching = true
	Transition.fresh.clear()
	var before: int = FramePlayer.loads
	while FramePlayer.warm_next("knight"):
		pass
	var p: FramePlayer = autofree(FramePlayer.new("knight"))
	assert_gt(Transition.fresh.size(), 5, "his sheets and his trails")
	for file: String in p._sheets:
		assert_true(Transition.fresh.has(p._sheet(file)), file)
	for move: String in p._slashes:
		assert_true(Transition.fresh.has(p._slashes[move].tex), move + "'s trail")
	assert_lte(Transition.fresh.size(), FramePlayer.loads - before, "each once")
	Transition.touching = false
	Transition.fresh.clear()
	FramePlayer._cache.erase("knight")


## A breeze between two screens is 0.4 s: a sheet read under it stops a frame and eats it. The reading waits for it.
func test_nothing_is_read_while_a_breeze_plays() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	FramePlayer._cache.erase("knight")
	game._warming = PackedStringArray(["knight"])
	var breeze: Transition = Transition.play(game, Transition.Kind.DRIFT)
	breeze.shot = ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	var before: int = FramePlayer.loads
	game._process(0.0)
	assert_eq(FramePlayer.loads, before, "not under the breeze")
	breeze.free()
	game._process(0.0)
	assert_gt(FramePlayer.loads, before, "right after it")
	game._warm_all()
	FramePlayer._cache.erase("knight")
	await wait_process_frames(1)  # let queue_free()d nodes go before GUT counts orphans


## A shader drawn only as a dot is not ready for triangle meshes: the boot draws one triangle with the move effects'
## shader and one with the plain one. And a fight's warm-up reads its map's birds and the HUD's bursts.
func test_the_boot_draws_a_mesh_and_the_warm_up_reads_the_maps_small_pictures() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	var meshes: Node = game.get_node("MeshWarmUp")
	var shaders: Array = meshes.get_children().slice(0, 8).map(func(tri: Node2D) -> Shader: return (tri.material as ShaderMaterial).shader if tri.material != null else null)
	assert_eq(shaders, [MoveFx.GRID, preload("res://art/shaders/spirit.gdshader"), Beast.SHADER, FramePlayer.LIGHT, null, Transition.shader(MenuStorm.FIRE_CODE), Transition.shader(SelectScene.FIRE_CODE), Transition.shader(CampFire.FLAMES)])
	assert_true(meshes.get_child(8).material is CanvasItemMaterial and meshes.get_child(9) is ShockWave, "the finishing blow's: blood added up, the wave")
	game._ahead.clear()
	game._warming = PackedStringArray(["gladiator"])
	game._warm_all()
	for path: String in Main.stage_files(game.stage_id).slice(StageView.layers(game.stage_id).size()):
		assert_true(game._ahead.has(path), path)
	assert_true(game._ahead.has(Hud.FX % "burst" + ".png"))
	await wait_process_frames(1)  # let queue_free()d nodes go before GUT counts orphans


## The title and the menu paint the whole screen: the map's layers under them were drawn and covered, every frame.
func test_the_fight_under_the_title_and_the_menu_is_not_drawn() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game._process(0.0)
	assert_true(game.title != null or game.menu != null, "a run starts on one of them")
	assert_false(game.visible, "nothing of the fight under it")
	if game.menu == null:
		game._open_menu()
		game._process(0.0)
		assert_false(game.visible, "nor under the menu")
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))
	game.picker.chosen.emit("swamp")
	game._process(0.0)
	assert_true(game.visible and game.hud.visible, "the fight")
	await wait_process_frames(1)  # let queue_free()d nodes go before GUT counts orphans


func test_a_map_and_a_fighters_trails_are_parsed_once() -> void:
	assert_same(StageView.info("swamp"), StageView.info("swamp"), "stage.json: a knockout asks three times")
	var fx: Effects = autofree(Effects.new())
	fx.names = PackedStringArray(["knight", "huscarl"])
	assert_eq(fx.slash_reads, 2, "read when the fighters are known, before the fight")
	for move in Moves.NAMES.size():
		fx._slash_start(0, move)
		fx._slash_start(1, move)
	assert_eq(fx.slash_reads, 2, "and never again, a move without a trail too")
