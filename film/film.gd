extends SceneTree
# The clip of the lights that moves throw, in the new look: the Knight's fire on the Colosseum and the Castle, the Medjay's sun,
# the Highlander's ghosts, the Shinobi's bomb on the stronger Quay. Stills to out/stills: both standing, and the light at its strongest.
var game: Node
var t0 := -1
var said: Label
const S := Fighter.State
const WHO_A := "knight"
const WHO_B := "shinobi"
const DRAMA := {
	"colosseum": {"mute": 0.1, "contrast": 0.55, "sink": 0.3, "shade": 0.6, "edges": 0.7, "front": 0.5, "pool": 0.28},
	"castle": {"mute": 0.05, "contrast": 0.55, "sink": 0.26, "shade": 0.6, "edges": 0.7, "front": 0.5, "pool": 0.28, "outline": 0.7},
	"quay": {"mute": 0.1, "contrast": 0.5, "sink": 0.18, "sky": 0.45, "shade": 0.6, "edges": 0.7, "front": 0.5, "pool": 0.4}}
const SP := InputFrame.SPECIAL
const DOWN := 110
# stage, the two fighters, frames it runs, player 1's and player 2's inputs as [from, to, buttons, stick x, stick y]
var SCENES: Array = [
	["colosseum", "knight", "shinobi", 200, [[20, 135, SP, 0, 0]], []],
	["castle", "knight", "shinobi", 200, [[20, 135, SP, 0, 0]], []],
	["castle", "medjay", "knight", 170, [[20, 150, SP, 0, 0]], []],
	["colosseum", "celtic_champion", "shinobi", 170, [[20, 24, SP, 0, 0], [95, 99, SP, 110, 0]], []],
	["quay", "knight", "shinobi", 150, [], [[30, 34, SP, 0, DOWN]]]]
var plan: Array = []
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
	_look(stage, look == 2)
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
		f.x = (212 if i == 0 else 272) * Fighter.SUB; f.y = sim.stage.floor_y; f.vx = 0; f.vy = 0; f.ground = 0
		f.state = S.IDLE; f.state_frame = 0; f.move = -1; f.stun = 0; f.invuln = 0
		f.facing = 1 if i == 0 else -1
	sim.fighters[1].percent = 40 * 1000
	game.brain = _brain
	var shadows := 0
	var lit := false
	var shots := {}
	var name := "%s_%s" % [stage, plan[1]]
	var most := 0.0
	var colour := Color.BLACK
	while game.at < int(plan[3]):
		game.draw_size._slow = 9.0  # filming is slow: keep the full picture, and the full light with it
		if root.size != Vector2i(960, 540): root.borderless = true; root.size = Vector2i(960, 540)
		await RenderingServer.frame_post_draw
		if game.sim != sim: print("SCENE SPOILED: another match")
		shadows += int(game.lighting._shadows[0].visible)
		var shot := ""
		if game.at == 14: shot = "stand"
		elif float(game.lighting._fire.get("strength", 0.0)) > most + 0.05: shot = "lit"; shots.erase("lit")
		if float(game.lighting._fire.get("strength", 0.0)) > most:
			most = float(game.lighting._fire.strength); colour = game.lighting._fire.colour
		lit = lit or not game.lighting._fire.is_empty()
		if shot != "" and not shots.has(shot):
			shots[shot] = true
			root.get_texture().get_image().save_png("res://_film/out/stills/%s_%s.png" % [name, shot])
	print("SCENE %s: level %d, met at %d, %d frames, strongest light %.2f in %s, frames with a cast shadow %d, attack light %s, stills %s, body material strong=%s" % [name, Lighting.level(), t0, game.at,
		most, colour.to_html(false), shadows, lit, shots.keys(), (game.frames[0].body.material as ShaderMaterial).get_shader_parameter("strong")])
