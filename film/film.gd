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
	if doing == "run": return [InputFrame.pack(0, 127, 0), InputFrame.pack(0, -127, 0)]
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
		for what: String in ["stand", "run", "land"]:
			await _scene(who, "castle", Lighting.FULL, [-1, 1], what)
	thin = 3
	await _scene("knight", "cloudstep", Lighting.FULL, [-1, 1], "stand")
	await _scene("monk", "cloudstep", Lighting.SIMPLE, [-1, 1], "stand")
	thin = -1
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
		if what == "run": f.x = (150 if i == 0 else 340) * Fighter.SUB
		if what == "land": f.y -= 40 * Fighter.SUB; f.ground = -1; f.state = S.AIR
		f.facing = 1 if i == 0 else -1
	hold = what == "stand"
	doing = what
	game.brain = _brain
	var name := "%s_%s_%s" % [who, stage, tag]
	var landed := false
	while game.at < {"stand": 50, "run": 20, "land": 90}[what] and not landed:
		game.draw_size._slow = 9.0  # filming is slow: keep the full picture, and the full light with it
		if root.size != Vector2i(1920, 1080): root.borderless = true; root.size = Vector2i(1920, 1080)
		await RenderingServer.frame_post_draw
		var shot := ""
		if what == "land":
			if sim.fighters[0].state == S.LANDING or game.at == 88: shot = what; landed = true
		elif game.at == {"stand": 9, "run": 18}[what]: shot = what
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
