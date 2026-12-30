extends SceneTree
# How the light looks on every fighter: each of the eight on five maps, Lighting Off and Full. One picture of two of him
# standing, the left one turned right, the right one turned left (and in his next costume colour); one of his neutral special
# with its light; on a warm and a cold map two more costume colours. Cut close round them, four screen px a game px. To out/stills.
var game: Node
var said: Label
const S := Fighter.State
const WHO: PackedStringArray = ["knight", "chief", "huscarl", "monk", "shinobi", "medjay", "jaguar", "celtic_champion"]
const MAPS: PackedStringArray = ["colosseum", "castle", "swamp", "montsaintmichel", "causeway"]
const CUT := Rect2i(620, 420, 720, 440)
const OUT := "res://_film/out/stills/"
var hold := false
func _init() -> void:
	_run()
func _brain(_sim: Sim, t: int) -> Array:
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
		for stage: String in MAPS:
			for level: int in [Lighting.OFF, Lighting.FULL]:
				await _scene(who, stage, level, [-1, -1], "stand")
				if stage == "colosseum" or stage == "castle":
					await _scene(who, stage, level, [1, 2], "colours")
	quit()
func _scene(who: String, stage: String, level: int, alts: Array, what: String) -> void:
	Lighting.mode = level
	var tag: String = "off" if level == Lighting.OFF else "full"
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
		f.x = (205 if i == 0 else 285) * Fighter.SUB; f.y = sim.stage.floor_y; f.vx = 0; f.vy = 0; f.ground = 0
		f.state = S.IDLE; f.state_frame = 0; f.move = -1; f.stun = 0; f.invuln = 0
		f.facing = 1 if i == 0 else -1
	hold = what == "stand"
	game.brain = _brain
	var name := "%s_%s_%s" % [who, stage, tag]
	while game.at < (50 if what == "stand" else 10):
		game.draw_size._slow = 9.0  # filming is slow: keep the full picture, and the full light with it
		if root.size != Vector2i(1920, 1080): root.borderless = true; root.size = Vector2i(1920, 1080)
		await RenderingServer.frame_post_draw
		var shot := ""
		if game.at == 9: shot = what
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
