extends SceneTree
# The clip of the lights that moves throw, in the new look: the Knight's fire on the Colosseum and the Castle, the Medjay's sun,
# the Highlander's ghosts, the Shinobi's bomb on the stronger Quay. Stills to out/stills: both standing, and the light at its strongest.
var game: Node
var t0 := -1
var said: Label
const S := Fighter.State
const WHO_A := "knight"
const WHO_B := "shinobi"
const SP := InputFrame.SPECIAL
const DOWN := 110
# stage, the two fighters, frames it runs, player 1's and player 2's inputs as [from, to, buttons, stick x, stick y]
var SCENES: Array = [
	["castle", "knight", "shinobi", 210, [[20, 135, SP, 0, 0]], [], 272],
	["castle", "medjay", "knight", 190, [[20, 120, SP, 0, 0]], [], 272],
	["colosseum", "celtic_champion", "shinobi", 150, [[20, 24, SP, 0, 0]], [], 272],
	["castle", "knight", "shinobi", 170, [[20, 135, SP, 0, 0]], [[84, 88, InputFrame.ATTACK, 0, 0]], 238]]  # cut off by a jab
var plan: Array = []
# The mean brightness of a piece of the picture, every fourth px.
func _luma(img: Image, box: Rect2i) -> float:
	var sum := 0.0
	var n := 0
	for y in range(box.position.y, box.end.y, 4):
		for x in range(box.position.x, box.end.x, 4):
			sum += img.get_pixel(x, y).get_luminance()
			n += 1
	return sum / n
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
		await _scene(String(scene[0]), 2)
	quit()
func _scene(stage: String, look: int) -> void:
	var level: int = Lighting.OFF if look == 0 else Lighting.FULL
	Lighting.mode = level
	said.text = ""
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
		f.x = (212 if i == 0 else int(plan[6])) * Fighter.SUB; f.y = sim.stage.floor_y; f.vx = 0; f.vy = 0; f.ground = 0
		f.state = S.IDLE; f.state_frame = 0; f.move = -1; f.stun = 0; f.invuln = 0
		f.facing = 1 if i == 0 else -1
	sim.fighters[1].percent = 40 * 1000
	game.brain = _brain
	var shadows := 0
	var lit := false
	var shots := {}
	var name := "%s_%s_%d" % [stage, plan[1], SCENES.find(plan)]
	var most := 0.0
	var was := [-1.0, -1.0]
	var jump := [0.0, 0.0]
	var at_frame := [0, 0]
	var span := [[1.0, 0.0], [1.0, 0.0]]
	var colour := Color.BLACK
	while game.at < int(plan[3]):
		game.draw_size._slow = 9.0  # filming is slow: keep the full picture, and the full light with it
		if root.size != Vector2i(960, 540): root.borderless = true; root.size = Vector2i(960, 540)
		await RenderingServer.frame_post_draw
		if game.sim != sim: print("SCENE SPOILED: another match")
		shadows += int(game.lighting._shadows[0].visible)
		var img: Image = root.get_texture().get_image()
		var now := [_luma(img, Rect2i(380, 408, 220, 12)), _luma(img, Rect2i(620, 240, 160, 130))]  # the deck between them, the map beside them
		for k in 2:
			if was[k] >= 0.0 and absf(now[k] - was[k]) > jump[k]:
				jump[k] = absf(now[k] - was[k]); at_frame[k] = game.at
			was[k] = now[k]
			span[k] = [minf(span[k][0], now[k]), maxf(span[k][1], now[k])]
		print("LUMA %s %d %.4f %.4f %.3f" % [name, game.at, now[0], now[1], float(game.lighting._fire.get("strength", 0.0))])
		var shot := ""
		if game.at == 14: shot = "stand"
		elif float(game.lighting._fire.get("strength", 0.0)) > most + 0.05: shot = "lit"; shots.erase("lit")
		if float(game.lighting._fire.get("strength", 0.0)) > most:
			most = float(game.lighting._fire.strength); colour = game.lighting._fire.colour
		lit = lit or not game.lighting._fire.is_empty()
		if shot != "" and not shots.has(shot):
			shots[shot] = true
			root.get_texture().get_image().save_png("res://_film/out/stills/%s_%s.png" % [name, shot])
	print("JUMP %s: deck %.4f to %.4f, largest step %.4f at frame %d; map %.4f to %.4f, largest step %.4f at frame %d" % [name, span[0][0], span[0][1], jump[0], at_frame[0], span[1][0], span[1][1], jump[1], at_frame[1]])
	print("SCENE %s: level %d, met at %d, %d frames, strongest light %.2f in %s, frames with a cast shadow %d, attack light %s, stills %s, body material strong=%s" % [name, Lighting.level(), t0, game.at,
		most, colour.to_html(false), shadows, lit, shots.keys(), (game.frames[0].body.material as ShaderMaterial).get_shader_parameter("strong")])
