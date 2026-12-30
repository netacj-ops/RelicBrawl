extends SceneTree
# The dynamic lights' trial on the new paintings: each scene twice, first with one light direction for the whole map (today),
# then with the map's own sources lighting each fighter from where they stand (new). A fighter walks through the light, a fire
# attack beside another fighter, a projectile flying past. A still of each scene's end to out/stills.
var game: Node
var t0 := -1
var said: Label
const S := Fighter.State
const WHO_A := "knight"
const WHO_B := "shinobi"
const SP := InputFrame.SPECIAL
const DOWN := 110
# stage, the two fighters, frames it runs, player 1's and player 2's inputs as [from, to, buttons, stick x, stick y], where they start
var SCENES: Array = []  # every map once: the Knight's fire charged and swung at the right end of its deck, the Shinobi beside him
var plan: Array = []
const A := InputFrame.ATTACK
const J := InputFrame.JUMP
const SM := InputFrame.SMASH
func _init() -> void:
	_run()
func _in(b: int, x := 0, y := 0, c := 0) -> int:
	return InputFrame.pack(b, x, y, c)
func _brain(_sim: Sim, t: int) -> Array:
	var out := [_in(0), _in(0)]
	for p in 2:
		for step: Array in plan[4 + p]:
			if t >= int(step[0]) and t < int(step[1]): out[p] = _in(int(step[2]), int(step[3]) * (1 if p == 0 else -1), int(step[4]))
	return out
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
	said.position = Vector2(16, 10)
	said.add_theme_font_size_override("font_size", 22)
	said.add_theme_color_override("font_outline_color", Color.BLACK)
	said.add_theme_constant_override("outline_size", 6)
	over.add_child(said)
	root.add_child(over)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://_film/out/stills"))
	for i in 30: await process_frame
	print("ADAPTER %s, window %s" % [RenderingServer.get_video_adapter_name(), root.size])
	DrawSize.held = true  # nothing here judges the pace: `low` is set by hand
	game.lighting.relit.connect(func() -> void: relits += 1)
	for id: String in ["fleet", "grove"]:
		for how: String in ["still", "alive", "arrives"]:
			await _part_b(id, how)
	DrawSize.low = false
	quit()
var relits := 0
func _stand(stage: String) -> void:
	Lighting.mode = Lighting.FULL
	game.brain = Callable(); game.at = 0; t0 = -1
	game.count = 2
	game.picks = PackedStringArray(["knight", "shinobi", "gladiator", "gladiator"])
	game.lives_arg = 3
	game._seed_given = true
	game._set_stage(stage)
	game.seed_value = 5
	game._restart()
	game.sim.start_left = 0
	game._ticks = 100000
	plan = [stage, "knight", "shinobi", 9999, [], [], 0, 0, ""]
	game.brain = _brain
func _still_of(name: String) -> void:
	var img: Image = root.get_texture().get_image()
	img.save_png("res://_film/out/stills/%s.png" % name)
	var sum := 0.0
	for y in range(60, img.get_height(), 6):
		for x in range(0, img.get_width(), 6):
			sum += img.get_pixel(x, y).get_luminance()
	print("STILL %s: sim frame %d, day %s, layers %d, mean brightness %.4f" % [name, game.sim.frame, game.lighting.grade.get_shader_parameter("day"), game.stage.get_child_count(), sum / (80.0 * 160.0)])
# Part B: the same 76 frames three times: the map standing still all along, alive all along, and its living part arriving at
# frame 20 under the fight that is seen. Each picture's summed brightness: "arrives" must lie between the other two, picture by picture.
func _part_b(id: String, how: String) -> void:
	_stand(id)
	if how != "alive":
		game.stage.show_stage(id, game.stage.platforms, true)
		game._look()
		game.stage.at_frame(game.sim.frame)
	var t := 0
	while t < 76:
		said.text = "%s   %s" % [StageView.info(id).name, how]
		if root.size != Vector2i(960, 540): root.borderless = true; root.size = Vector2i(960, 540)
		if how == "arrives" and t == 20:
			game.stage.show_stage(id, game.stage.platforms, false, true)
			game.stage.stage.hazards = game.sim.rules.hazards
			game._look()
			game.stage.at_frame(game.sim.frame)
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		var sum := Vector3.ZERO
		for y in range(60, img.get_height(), 4):
			for x in range(0, img.get_width(), 4):
				var c: Color = img.get_pixel(x, y)
				sum += Vector3(c.r, c.g, c.b)
		var fades: Array = game.stage.get_children().filter(func(l: Node2D) -> bool: return l.material is ShaderMaterial and l.material.get_shader_parameter("fade") != null).map(func(l: Node2D) -> float: return snappedf(l.material.get_shader_parameter("fade"), 0.01))
		print("SUM %s %s %d: sim frame %d, r %.2f g %.2f b %.2f, layers %d, fades %s" % [id, how, t, game.sim.frame, sum.x, sum.y, sum.z, game.stage.get_child_count(), fades])
		if how == "arrives" and t >= 18 and t <= 70:
			img.save_png("res://_film/out/stills/%s_arrives_%02d.png" % [id, t])
		t += 1
# Two of `who` on the Castle, standing or running at each other: one still, for the feet and their shadows.
func _feet(who: String, what: String) -> void:
	Lighting.mode = Lighting.FULL
	said.text = ""
	game.brain = Callable(); game.at = 0
	game.count = 2
	game.picks = PackedStringArray([who, who, "gladiator", "gladiator"])
	game.lives_arg = 3
	game._seed_given = true
	game._set_stage("castle")
	game.seed_value = 5
	game._restart()
	var sim: Sim = game.sim
	sim.start_left = 0
	game._ticks = 100000
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.x = ((205 if i == 0 else 285) if what == "stand" else (150 if i == 0 else 340)) * Fighter.SUB; f.y = sim.stage.floor_y; f.vx = 0; f.vy = 0; f.ground = 0
		f.state = S.IDLE; f.state_frame = 0; f.move = -1; f.stun = 0; f.invuln = 0
		f.facing = 1 if i == 0 else -1
	plan = ["castle", who, who, 20, [[0, 99, 0, 127 if what == "run" else 0, 0]], [[0, 99, 0, 127 if what == "run" else 0, 0]], 0, 0]
	game.brain = _brain
	while game.at < 19:
		game.draw_size._slow = 9.0
		if root.size != Vector2i(1920, 1080): root.borderless = true; root.size = Vector2i(1920, 1080)
		await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img.get_width() > 1920: img.resize(1920, 1080, Image.INTERPOLATE_NEAREST)
	img.save_png("res://_film/out/stills/feet_%s_%s.png" % [who, what])
	print("FEET %s %s" % [who, what])
func _scene(stage: String, look: int) -> void:
	var level: int = [Lighting.OFF, Lighting.SIMPLE, Lighting.FULL][look]
	Lighting.mode = level
	said.text = "%s   %s" % [StageView.info(stage).name, "NEW" if Lighting.moving else "TODAY"]
	game.brain = Callable(); game.at = 0; t0 = -1
	game.count = 2
	game.picks = PackedStringArray([String(plan[1]), String(plan[2]), "gladiator", "gladiator"])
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
		f.x = int(plan[6 + i]) * Fighter.SUB; f.y = sim.stage.floor_y; f.vx = 0; f.vy = 0; f.ground = 0
		f.state = S.IDLE; f.state_frame = 0; f.move = -1; f.stun = 0; f.invuln = 0
		f.facing = 1 if i == 0 else -1
	sim.fighters[1].percent = 40 * 1000
	game.brain = _brain
	var shadows := 0
	var lit := false
	var shots := {}
	var name := "%s%s_%s" % [stage, String(plan[8]) if plan.size() > 8 else "", "new" if Lighting.moving else "today"]
	var most := 0.0
	var colour := Color.BLACK
	var began := 0
	while game.at < int(plan[3]):
		game.draw_size._slow = 9.0  # filming is slow: keep the full picture, and the full light with it
		if root.size != Vector2i(960, 540): root.borderless = true; root.size = Vector2i(960, 540)
		await RenderingServer.frame_post_draw
		if game.sim != sim: print("SCENE SPOILED: another match")
		shadows += int(game.lighting._shadows[0].visible)
		if game.at == 30: began = Time.get_ticks_usec()
		if game.at == 180: print("COST %s: %.2f ms a frame" % [name, (Time.get_ticks_usec() - began) / 150000.0])
		var shot := ""
		if game.at == int(plan[3]) - 2: shot = "end"
		elif float(game.lighting._fire.get("strength", 0.0)) > most + 0.05: shot = "lit"; shots.erase("lit")
		elif game.at == 60: shot = "far"
		elif game.at == 185: shot = "near"
		elif game.at == 212: shot = "swing"
		elif game.at == 140: shot = "charged"
		if float(game.lighting._fire.get("strength", 0.0)) > most:
			most = float(game.lighting._fire.strength); colour = game.lighting._fire.colour
		lit = lit or not game.lighting._fire.is_empty()
		if shot != "" and not shots.has(shot) and (shot == "near" or not String(plan[8]) in ["_all", "_simple"]):
			shots[shot] = true
			if shot == "near" or shot == "lit":  # is the light picture drawn at all, and how bright
				var buf: Image = game.lighting._buf.get_texture().get_image()
				var top := 0.0
				for y in range(0, buf.get_height(), 3):
					for x in range(0, buf.get_width(), 3):
						top = maxf(top, buf.get_pixel(x, y).get_luminance())
				buf.save_png("res://_film/out/stills/%s_%s_buf.png" % [name, shot])
				print("LIGHT PICTURE %s %s: brightest %.3f, spots %d, grade has it %s, lights %d" % [name, shot, top, game.lighting._lamps.spots.size(), game.lighting.grade.get_shader_parameter("lights") != null, game.lighting._lights.size()])
			root.get_texture().get_image().save_png("res://_film/out/stills/%s_%s.png" % [name, shot])
	print("SCENE %s: level %d, met at %d, %d frames, strongest light %.2f in %s, frames with a cast shadow %d, attack light %s, stills %s, body material strong=%s" % [name, Lighting.level(), t0, game.at,
		most, colour.to_html(false), shadows, lit, shots.keys(), (game.frames[0].body.material as ShaderMaterial).get_shader_parameter("strong")])
