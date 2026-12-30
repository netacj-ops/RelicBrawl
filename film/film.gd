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
var SCENES: Array = [
	["malbork", "knight", "shinobi", 300, [[5, 150, 0, -70, 0], [160, 290, SP, 0, 0]], [], 340, 150],
	["harlech", "knight", "shinobi", 170, [[5, 120, 0, -70, 0]], [[60, 64, SP, 0, DOWN]], 300, 330],
	["pyramid", "medjay", "knight", 240, [[20, 200, SP, 0, 0]], [[5, 150, 0, 70, 0]], 150, 330],
	["quay", "knight", "chief", 260, [[5, 240, 0, -70, 0]], [], 330, 120]]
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
	for scene: Array in SCENES:
		plan = scene
		for new: bool in [false, true]:
			Lighting.moving = new
			await _scene(String(scene[0]), 2)
	quit()
func _scene(stage: String, look: int) -> void:
	var level: int = Lighting.OFF if look == 0 else Lighting.FULL
	Lighting.mode = level
	said.text = "%s   %s" % [StageView.info(stage).name, "NEW: its own lights, from where they stand" if Lighting.moving else "TODAY: one light direction for the map"]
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
	var name := "%s_%s" % [stage, "new" if Lighting.moving else "today"]
	var most := 0.0
	var colour := Color.BLACK
	while game.at < int(plan[3]):
		game.draw_size._slow = 9.0  # filming is slow: keep the full picture, and the full light with it
		if root.size != Vector2i(960, 540): root.borderless = true; root.size = Vector2i(960, 540)
		await RenderingServer.frame_post_draw
		if game.sim != sim: print("SCENE SPOILED: another match")
		shadows += int(game.lighting._shadows[0].visible)
		var shot := ""
		if game.at == int(plan[3]) - 2: shot = "end"
		elif float(game.lighting._fire.get("strength", 0.0)) > most + 0.05: shot = "lit"; shots.erase("lit")
		if float(game.lighting._fire.get("strength", 0.0)) > most:
			most = float(game.lighting._fire.strength); colour = game.lighting._fire.colour
		lit = lit or not game.lighting._fire.is_empty()
		if shot != "" and not shots.has(shot):
			shots[shot] = true
			root.get_texture().get_image().save_png("res://_film/out/stills/%s_%s.png" % [name, shot])
	print("SCENE %s: level %d, met at %d, %d frames, strongest light %.2f in %s, frames with a cast shadow %d, attack light %s, stills %s, body material strong=%s" % [name, Lighting.level(), t0, game.at,
		most, colour.to_html(false), shadows, lit, shots.keys(), (game.frames[0].body.material as ShaderMaterial).get_shader_parameter("strong")])
