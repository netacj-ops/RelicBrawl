extends SceneTree
# The "more dramatic" sample: Colosseum, Castle and Quay, each as the live game (Lighting.OFF), as update 15 (Lighting.FULL)
# and with the new values; one still of both standing, one of the Knight's burning sword. To out/stills.
var game: Node
var t0 := -1
var said: Label
const S := Fighter.State
const WHO_A := "knight"
const WHO_B := "shinobi"
const DRAMA := {
	"colosseum": {"mute": 0.1, "contrast": 0.55, "sink": 0.3, "shade": 0.6, "edges": 0.7, "front": 0.5, "pool": 0.28},
	"castle": {"mute": 0.05, "contrast": 0.55, "sink": 0.26, "shade": 0.6, "edges": 0.7, "front": 0.5, "pool": 0.28, "outline": 0.7},
	"quay": {"mute": 0.1, "contrast": 0.5, "sink": 0.3, "shade": 0.6, "edges": 0.6, "front": 0.48, "pool": 0.28, "wet": 0.6}}
var _kept := {}
# The "new" look's values go into the map's block for one scene, and out again: the game's own files stay update 15's.
func _look(stage: String, new: bool) -> void:
	var info: Dictionary = StageView.info(stage)
	if not _kept.has(stage): _kept[stage] = (info.mood as Dictionary).duplicate(true)
	info.mood = (_kept[stage] as Dictionary).duplicate(true)
	if new: (info.mood as Dictionary).merge(DRAMA[stage], true)
	Lighting._glows = {} if new else {"_note": ""}  # update 15 has no attack light
const A := InputFrame.ATTACK
const J := InputFrame.JUMP
const SM := InputFrame.SMASH
func _init() -> void:
	_run()
func _in(b: int, x := 0, y := 0, c := 0) -> int:
	return InputFrame.pack(b, x, y, c)
# Both stand; from frame 20 the Knight holds his neutral special: the burning sword, up to its hot flames.
func _brain(_sim: Sim, t: int) -> Array:
	return [_in(InputFrame.SPECIAL) if t >= 20 else _in(0), _in(0)]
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
	for stage: String in ["colosseum", "castle", "quay"]:
		for look: int in 3:
			await _scene(stage, look)
	quit()
func _scene(stage: String, look: int) -> void:
	var level: int = Lighting.OFF if look == 0 else Lighting.FULL
	Lighting.mode = level
	_look(stage, look == 2)
	said.text = StageView.info(stage).name + ["  -  LIVE TODAY", "  -  UPDATE 15", "  -  NEW"][look]
	game.brain = Callable(); game.at = 0; t0 = -1
	game.count = 2
	game.picks = PackedStringArray([WHO_A, WHO_B, "gladiator", "gladiator"])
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
		f.x = (212 if i == 0 else 272) * Fighter.SUB; f.y = sim.stage.floor_y; f.vx = 0; f.vy = 0; f.ground = 0
		f.state = S.IDLE; f.state_frame = 0; f.move = -1; f.stun = 0; f.invuln = 0
		f.facing = 1 if i == 0 else -1
	sim.fighters[1].percent = 40 * 1000
	game.brain = _brain
	var shadows := 0
	var lit := false
	var shots := {}
	var name := "%s_%d" % [stage, look]
	while game.at < 190 and not shots.has("fire"):
		game.draw_size._slow = 9.0  # filming is slow: keep the full picture, and the full light with it
		if root.size != Vector2i(960, 540): root.borderless = true; root.size = Vector2i(960, 540)
		await RenderingServer.frame_post_draw
		if game.sim != sim: print("SCENE SPOILED: another match")
		shadows += int(game.lighting._shadows[0].visible)
		var shot := ""
		if game.at == 14: shot = "stand"
		elif sim.fighters[0].charge >= 100: shot = "fire"
		lit = lit or not game.lighting._fire.is_empty()
		if shot != "" and not shots.has(shot):
			shots[shot] = true
			root.get_texture().get_image().save_png("res://_film/out/stills/%s_%s.png" % [name, shot])
	print("SCENE %s: level %d, met at %d, %d frames, charge %d, frames with a cast shadow %d, attack light %s, stills %s, body material strong=%s" % [name, Lighting.level(), t0, game.at,
		sim.fighters[0].charge, shadows, lit, shots.keys(), (game.frames[0].body.material as ShaderMaterial).get_shader_parameter("strong")])
