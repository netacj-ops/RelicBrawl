extends SceneTree
# Large stills of the lighting prototype: the same short fight four times, on the Colosseum and the Castle, each as today
# (Lighting.OFF) and then with the new light (Lighting.FULL). Stills of a jump, a hit and the smash go to out/stills.
var game: Node
var t0 := -1
var said: Label
const S := Fighter.State
const WHO_A := "medjay"
const WHO_B := "shinobi"
const A := InputFrame.ATTACK
const J := InputFrame.JUMP
const SM := InputFrame.SMASH
func _init() -> void:
	_run()
func _in(b: int, x := 0, y := 0, c := 0) -> int:
	return InputFrame.pack(b, x, y, c)
# Player 1 hops on the spot, walks up, jabs three times and smashes; player 2 walks a little and uses his special.
func _brain(sim: Sim, t: int) -> Array:
	var d: int = (sim.fighters[1].x - sim.fighters[0].x) / Fighter.SUB
	var me := _in(0)
	var foe := _in(0, -60) if t >= 20 and t < 50 else _in(0)
	if t >= 20 and t < 28:
		me = _in(J)
	elif t >= 66 and t0 < 0:
		if d > 26 and t < 110: me = _in(0, 127)
		else: t0 = t
	if t0 >= 0:
		var k := t - t0
		if k in [2, 3, 16, 17, 30, 31]: me = _in(A)
		if k >= 60 and k < 64: foe = _in(InputFrame.SPECIAL)
		if k >= 110 and k < 126: me = _in(SM, 0, 0, InputFrame.C_RIGHT)
	return [me, foe]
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
	for stage: String in ["castle", "citadel", "pyramid", "swamp"]:
		for level: int in [Lighting.OFF, Lighting.FULL]:
			await _scene(stage, level)
	quit()
func _scene(stage: String, level: int) -> void:
	Lighting.mode = level
	said.text = "TODAY" if level == Lighting.OFF else "NEW LIGHTING"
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
		f.x = (190 if i == 0 else 300) * Fighter.SUB; f.y = sim.stage.floor_y; f.vx = 0; f.vy = 0; f.ground = 0
		f.state = S.IDLE; f.state_frame = 0; f.move = -1; f.stun = 0; f.invuln = 0
		f.facing = 1 if i == 0 else -1
	sim.fighters[1].percent = 40 * 1000
	game.brain = _brain
	var shadows := 0
	var lit := false
	var shots := {}
	var name := "%s_%s_%s_%s" % [WHO_A, WHO_B, stage, Lighting.NAMES[level].to_lower()]
	while game.at < (300 if t0 < 0 else t0 + 45):
		game.draw_size._slow = 9.0  # filming is slow: keep the full picture, and the full light with it
		if root.size != Vector2i(1920, 1080): root.borderless = true; root.size = Vector2i(1920, 1080)
		await RenderingServer.frame_post_draw
		if game.sim != sim: print("SCENE SPOILED: another match")
		shadows += int(game.lighting._shadows[0].visible)
		var shot := ""
		if game.at == 40: shot = "jump"
		elif t0 >= 0 and game.at == t0 + 20: shot = "jab"
		elif t0 >= 0 and sim.fighters[1].percent > 60000 and not shots.has("smash"): shot = "smash"
		lit = lit or game.lighting.flash_now() > 0.0
		if shot != "" and not shots.has(shot):
			shots[shot] = true
			root.get_texture().get_image().save_png("res://_film/out/stills/%s_%s.png" % [name, shot])
	print("SCENE %s: level %d, met at %d, %d frames, foe at %d %%, frames with a cast shadow %d, hit light %s, stills %s, body material strong=%s" % [name, Lighting.level(), t0, game.at,
		sim.fighters[1].percent / 1000, shadows, lit, shots.keys(), (game.frames[0].body.material as ShaderMaterial).get_shader_parameter("strong")])
