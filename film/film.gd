extends SceneTree
# Scenes of the new knockouts, for Godot's --write-movie. Each: attacker 0 smashes victim 1; the seed is searched with
# the sim alone till its own dice show the wanted kind.
var game: Node
var label := Label.new()
const S := Fighter.State
func _init() -> void:
	_run()
func _run() -> void:
	KoShow.on = true
	Engine.max_fps = 0
	game = load("res://view/main.tscn").instantiate()
	game.set_script(load((get_script() as Script).resource_path.get_base_dir().path_join("film_main.gd")))
	game.last_path = ""  # the owner's own picks stay as they are
	root.add_child(game)
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	var layer := CanvasLayer.new(); layer.layer = 60; root.add_child(layer)
	label.add_theme_font_override("font", Tempest.BODY); label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8)); label.add_theme_constant_override("outline_size", 5)
	label.position = Vector2(24, 16); layer.add_child(label)
	for i in 30: await process_frame
	var all: Array = []
	for stage in ["montsaintmichel", "colosseum"]:
		for edge in ["left", "right", "top", "bottom"]: all.append([stage, edge])
	all.append(["montsaintmichel", "corner_low"])
	all.append(["colosseum", "corner_high"])
	for c in all: await _scene(c)
	quit()
func _scene(c: Array) -> void:
	game.plan = []; game.at = 0
	game.count = 2
	game.picks = PackedStringArray(["ronin", "knight", "gladiator", "chief"])
	game.lives_arg = 3
	game._seed_given = true
	game.seed_value = 1
	game._set_stage(c[0])
	if game.has_method("_show_fighters"): game._show_fighters()
	game._restart()
	var sim: Sim = game.sim
	sim.start_left = 0
	var left: bool = c[1] == "left"
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.x = (240 + (18 if i == 1 else 0) * (-1 if left else 1)) * Fighter.SUB
		f.y = sim.stage.floor_y; f.vx = 0; f.vy = 0; f.ground = 0
		f.state = S.IDLE; f.state_frame = 0; f.move = -1; f.stun = 0; f.invuln = 0
		f.facing = 1 if (i == 0) != left else -1
	var v: Fighter = sim.fighters[1]
	v.percent = 400000 if c[1] == "top" else 170000
	if c[1] == "bottom":
		v.x = sim.stage.floor_right + 60 * Fighter.SUB; v.y = sim.stage.floor_y - 60 * Fighter.SUB; v.ground = -1; v.state = S.AIR; v.hit_by = 0; v.hit_frame = sim.frame
	if c[1].begins_with("corner"):  # out near a corner, by his own way: he falls low on the right, or flies up on the left
		var low: bool = c[1] == "corner_low"
		v.x = (545 if low else -60) * Fighter.SUB; v.y = (sim.stage.floor_y - 20 * Fighter.SUB) if low else -20 * Fighter.SUB
		v.vy = 0 if low else -2600; v.ground = -1; v.state = S.AIR if low else S.TUMBLE; v.stun = 0 if low else 60; v.hit_by = 0; v.hit_frame = sim.frame
	game.camera.reset(sim); game._look()
	game._ticks = game.HINT_FRAMES
	for w in ["ronin", "knight"]: FramePlayer.warm(w)
	for i in 8: await process_frame
	game.plan = [InputFrame.NEUTRAL] if c[1] == "bottom" or c[1].begins_with("corner") else [InputFrame.pack(InputFrame.SMASH, 0, 0, {"left": InputFrame.C_LEFT, "right": InputFrame.C_RIGHT, "top": InputFrame.C_UP}[c[1]])]
	var from: int = Engine.get_frames_drawn()
	var ko := -1
	for i in 260:
		await process_frame
		if ko < 0 and game.effects._fx.any(func(fx: Dictionary) -> bool: return fx.has("blast")): ko = Engine.get_frames_drawn()
		if ko > 0 and Engine.get_frames_drawn() > ko + 45: break
	print("SCENE %s %s | from %d ko %d" % [c[0], c[1], from, ko])
