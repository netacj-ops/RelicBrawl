extends SceneTree
# How the light looks on every fighter: each of the eight on five maps, Lighting Off and Full. One picture of two of him
# standing, the left one turned right, the right one turned left (and in his next costume colour); one of his neutral special
# with its light; on a warm and a cold map two more costume colours. Cut close round them, four screen px a game px. To out/stills.
var game: Node
var said: Label
const S := Fighter.State
const WHO: PackedStringArray = ["knight", "chief", "huscarl", "monk", "shinobi", "medjay", "jaguar", "celtic_champion"]
const MAPS: PackedStringArray = ["castle", "colosseum", "quay", "hotgates"]
const CUT := Rect2i(620, 420, 720, 440)
const OUT := "res://_film/out/stills/"
var hold := false
var doing := ""
var thin := -1  # the platform both stand on, -1: the floor
func _init() -> void:
	_run()
func _brain(_sim: Sim, t: int) -> Array:
	if doing == "crouch": return [InputFrame.pack(0, 0, 127), InputFrame.pack(0, 0, 127)]
	if doing == "walk": return [InputFrame.pack(0, 40, 0), InputFrame.pack(0, -40, 0)]
	return [InputFrame.pack(InputFrame.SPECIAL if hold and t >= 10 else 0, 0, 0), InputFrame.pack(0, 0, 0)]
func _run() -> void:
	Engine.max_fps = 0
	game = load("res://view/main.tscn").instantiate()
	game.set_script(load("res://_film/film_main.gd"))
	game.last_path = ""
	root.gui_disable_input = true  # no controller reaches this game
	Rumble._loaded = true; Rumble.on = false
	Lighting._loaded = true
	root.add_child(game)
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	var over := CanvasLayer.new()
	over.layer = 50
	said = Label.new()
	said.position = Vector2(CUT.position) / 2.0 + Vector2(4, 2)
	said.add_theme_font_size_override("font_size", 11)
	said.add_theme_color_override("font_outline_color", Color.BLACK)
	said.add_theme_constant_override("outline_size", 4)
	over.add_child(said)
	root.add_child(over)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for i in 30: await process_frame
	for who: String in WHO:
		for what: String in ["stand", "crouch", "walk"]:
			await _scene(who, "castle", Lighting.FULL, [-1, 1], what)
	thin = 3
	await _scene("knight", "cloudstep", Lighting.FULL, [-1, 1], "stand")
	await _scene("monk", "cloudstep", Lighting.SIMPLE, [-1, 1], "stand")
	thin = -1
	for who: String in ["knight", "chief"]:
		for level: int in [Lighting.FULL, Lighting.OFF]:
			await _scene(who, "quay", level, [-1, 1], "stand")
	Lighting.mode = Lighting.FULL
	var seats: Array[Dictionary] = []
	for i in 2:
		seats.append({"fighter": ["knight", "shinobi"][i], "colour": game.PLAYER_COLOURS[i], "cpu": i == 1, "words": "PLAYER A" if i == 0 else "LV 5"})
	var versus := VersusScreen.new("castle", seats)
	root.add_child(versus)
	for i in 60: await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img.get_width() > 1920: img.resize(1920, 1080, Image.INTERPOLATE_NEAREST)
	img.save_png(OUT + "screen_versus.png")
	quit()
# What a frame costs with four fighters standing: Off against Full, 120 frames each (no GPU here: it compares, no more).
func _cost(stage: String) -> void:
	for level: int in [Lighting.OFF, Lighting.FULL, Lighting.OFF, Lighting.FULL]:
		Lighting.mode = level
		game.brain = Callable(); game.at = 0
		game.count = 4
		game.picks = PackedStringArray(["knight", "chief", "monk", "celtic_champion"])
		game._set_stage(stage)
		game._restart()
		game.sim.start_left = 0
		hold = false
		game.brain = _brain
		for i in 30: await RenderingServer.frame_post_draw
		var t := Time.get_ticks_usec()
		for i in 120:
			game.draw_size._slow = 9.0
			await RenderingServer.frame_post_draw
		print("COST %s level %d: %.2f ms a frame" % [stage, level, (Time.get_ticks_usec() - t) / 120000.0])
func _scene(who: String, stage: String, level: int, alts: Array, what: String) -> void:
	Lighting.mode = level
	var tag: String = ["off", "simple", "full"][level]
	game.brain = Callable(); game.at = 0
	game.count = 2
	game.picks = PackedStringArray([who, who, "knight", "knight"])
	FighterSelect.alts[0] = alts[0]; FighterSelect.alts[1] = alts[1]
	game.lives_arg = 3
	game._seed_given = true
	game._set_stage(stage)
	game.seed_value = 5
	game._restart()
	var sim: Sim = game.sim
	sim.start_left = 0
	game._ticks = 100000
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.x = ((205 if i == 0 else 285) if thin < 0 else (222 if i == 0 else 258)) * Fighter.SUB; f.y = sim.stage.floor_y if thin < 0 else sim.stage.surface_y(thin); f.vx = 0; f.vy = 0; f.ground = maxi(thin, 0)
		f.state = S.IDLE; f.state_frame = 0; f.move = -1; f.stun = 0; f.invuln = 0
		f.facing = 1 if i == 0 else -1
	hold = what == "stand"
	doing = what
	game.brain = _brain
	var name := "%s_%s_%s" % [who, stage, tag]
	while game.at < {"stand": 50, "crouch": 32, "walk": 16}[what]:
		game.draw_size._slow = 9.0  # filming is slow: keep the full picture, and the full light with it
		if root.size != Vector2i(1920, 1080): root.borderless = true; root.size = Vector2i(1920, 1080)
		await RenderingServer.frame_post_draw
		var shot := ""
		if game.at == {"stand": 9, "crouch": 30, "walk": 14}[what]: shot = what
		elif game.at == 48 and what == "stand": shot = "attack"
		if shot != "":
			said.text = "%s  %s  %s  %s  colours %d %d" % [who, StageView.info(stage).name, tag.to_upper(), shot, game.alt_of(0), game.alt_of(1)]
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			var k: int = maxi(img.get_width() / 1920, 1)  # a machine may draw the picture at twice the window
			var cut: Image = img.get_region(Rect2i(CUT.position * k, CUT.size * k))
			if k > 1: cut.resize(CUT.size.x, CUT.size.y, Image.INTERPOLATE_NEAREST)
			cut.save_png(OUT + "%s_%s.png" % [name, shot])
			said.text = ""
	print("SCENE %s %s: level %d, picture %s, colours %d %d, attack light %s, strong=%s" % [name, what, Lighting.level(), root.get_texture().get_size(), game.alt_of(0), game.alt_of(1),
		not game.lighting._fire.is_empty(), (game.frames[0].body.material as ShaderMaterial).get_shader_parameter("strong")])
