extends SceneTree
# What a picture costs at each lighting level, on this machine: four fighters close together on the Castle (its light
# reads the most), the fight held still, the same picture drawn 40 times at each level, three rounds, two sizes.
var game: Node
const S := Fighter.State
const DRAMA := {
	"colosseum": {"mute": 0.12, "contrast": 0.35, "sink": 0.16, "shade": 0.6, "edges": 0.62, "front": 0.46, "pool": 0.24},
	"castle": {"mute": 0.1, "contrast": 0.4, "sink": 0.12, "shade": 0.6, "edges": 0.68, "front": 0.48, "pool": 0.24, "outline": 0.7},
	"quay": {"mute": 0.15, "contrast": 0.35, "sink": 0.15, "shade": 0.6, "edges": 0.55, "front": 0.44, "pool": 0.26, "wet": 0.4}}
var _kept := {}
# The "new" look's values go into the map's block for one scene, and out again: the game's own files stay update 15's.
func _look(stage: String, new: bool) -> void:
	var info: Dictionary = StageView.info(stage)
	if not _kept.has(stage): _kept[stage] = (info.mood as Dictionary).duplicate(true)
	info.mood = (_kept[stage] as Dictionary).duplicate(true)
	if new: (info.mood as Dictionary).merge(DRAMA[stage], true)
func _init() -> void:
	_run()
func _brain(_sim: Sim, _t: int) -> Array:
	return [InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL]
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
	for i in 30: await process_frame
	print("ADAPTER %s" % RenderingServer.get_video_adapter_name())
	game.count = 4
	game.picks = PackedStringArray(["knight", "chief", "huscarl", "shinobi"])
	game.lives_arg = 3
	game._seed_given = true
	game._set_stage("castle")
	game.seed_value = 5
	game._restart()
	var sim: Sim = game.sim
	sim.start_left = 0
	game._ticks = 100000
	for i in 4:
		var f: Fighter = sim.fighters[i]
		f.x = (165 + 50 * i) * Fighter.SUB; f.y = sim.stage.floor_y; f.vx = 0; f.vy = 0; f.ground = 0
		f.state = S.IDLE; f.state_frame = 0; f.move = -1; f.stun = 0; f.invuln = 0
		f.facing = 1 if i < 2 else -1
	game.brain = _brain
	root.borderless = true
	root.size = Vector2i(1920, 1080)
	for i in 40:
		game.draw_size._slow = 9.0  # keep the full picture and the full light
		await RenderingServer.frame_post_draw
	game.brain = Callable()  # the fight stands still from here
	print("SIZE window %s, picture %s, low %s" % [root.size, root.get_texture().get_size(), DrawSize.low])
	await process_frame  # out of the draw itself before drawing by hand
	var light: Lighting = game.lighting
	# Off, Simple, Full, then Full with one part more switched off each time: which part costs what
	for lap in 3:
		for part: String in ["Off", "Simple", "Full, update 15", "Full, new", "Full, new, the burning sword"]:
			Lighting.mode = Lighting.NAMES.find(part.get_slice(",", 0))
			_look("castle", part.contains("new"))
			var f0: Fighter = sim.fighters[0]
			f0.state = S.SPECIAL if part.contains("sword") else S.IDLE
			f0.move = f0._moves.names.find("nspecial") if part.contains("sword") else -1
			f0.charge = 100 if part.contains("sword") else 0
			light.show_stage("castle", game.stage.stage)
			game._relight()
			for i in 4: game._place(i)
			light.follow(game.frames, sim)
			if lap == 0: print("PART %s: level %d, grade %s, attack light %s" % [part, Lighting.level(), light.grade.get_shader_parameter("grade"), not light._fire.is_empty()])
			var took := PackedFloat64Array()
			for n in 40:
				var from := Time.get_ticks_usec()
				RenderingServer.force_draw(true, 0.0)
				if n >= 10: took.append((Time.get_ticks_usec() - from) / 1000.0)
			took.sort()
			var mean := 0.0
			for v in took: mean += v / took.size()
			print("COST lap %d %s: mean %.2f ms, middle %.2f, 95th %.2f" % [lap, part, mean, took[took.size() / 2], took[int(took.size() * 0.95)]])
	quit()
