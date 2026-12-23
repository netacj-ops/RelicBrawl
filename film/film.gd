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
	var only: String = OS.get_environment("KO_SCENE")
	var up: int = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_UP)
	var side: int = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT)
	var all: Array = [
		["1  Off into the distance", "colosseum", ["gladiator", "knight"], [225, 243], 150, KoShow.Show.STAR, up, 0, 190],
		["2  Into the screen", "montsaintmichel", ["ronin", "chief"], [180, 198], 165, KoShow.Show.SCREEN, up, 0, 190],
		["3  Into the screen, others still fighting: smaller, away from them", "colosseum", ["knight", "monk", "gladiator", "huscarl"], [150, 172, 215, 330], 140, KoShow.Show.SCREEN, up, 0, 190],
		["4  Off into the distance", "montsaintmichel", ["gladiator", "huscarl"], [260, 278], 190, KoShow.Show.STAR, up, 0, 180],
		["5  Stamina, last life: drops, lies, then bursts", "colosseum", ["huscarl", "gladiator", "ronin"], [200, 224, 330], 149, KoShow.Show.LIE, side, 2, 200]]
	for k in all.size():
		if only == "" or str(k + 1) in only.split(","): await _scene(all[k])
	quit()
func _setup(sim: Sim, c: Array) -> void:
	sim.start_left = 0
	for i in sim.fighters.size():
		var f: Fighter = sim.fighters[i]
		f.x = int(c[3][i]) * Fighter.SUB; f.y = sim.stage.floor_y; f.vx = 0; f.vy = 0; f.ground = 0
		f.state = S.IDLE; f.state_frame = 0; f.move = -1; f.stun = 0; f.invuln = 0
		f.facing = 1 if i == 0 else -1
	sim.fighters[1].percent = int(c[4]) * 1000
func _scene(c: Array) -> void:
	game.plan = []; game.at = 0
	game.count = c[2].size()
	game.picks = PackedStringArray(c[2] + (["gladiator", "ronin", "knight", "chief"].slice(0, 4 - c[2].size())))
	game.rules.mode = c[7]
	game.lives_arg = 1 if c[7] == 2 else 3
	game._seed_given = true
	game._set_stage(c[1])
	var why := ""
	for s in range(1, 200):
		game.seed_value = s
		game._restart()
		_setup(game.sim, c)
		var row := PackedInt32Array(); row.resize(game.count)
		var e := {}
		for n in 160:
			row.fill(InputFrame.NEUTRAL)
			if n in [20, 21, 22]: row[0] = c[6]
			game.sim.step(row)
			for v in game.sim.events:
				if v.type == "ko": e = v; e["show"] = KoShow.kind(v, game.sim)
				if v.type in ["hit"] and s == 1: why += " hit%d kb%s" % [n, v.get("kb")]
			if not e.is_empty(): why = why.left(20) + " ko%d show%d up%d at %d%%" % [n, e.show, -int(e.dy), int(c[4])]; break
		if not e.is_empty() and int(e.show) == int(c[5]): break
		if not e.is_empty() and -int(e.dy) > KoShow.FAST: c[4] = int(c[4]) - 3  # too hard: always the burst
	if game.has_method("_show_fighters"): game._show_fighters()
	game._restart()
	_setup(game.sim, c)
	game.camera.reset(game.sim); game._look()
	game._ticks = game.HINT_FRAMES  # no key help under the label
	for w in c[2]: FramePlayer.warm(w)
	label.text = c[0]
	for i in 8: await process_frame
	game.plan = [c[6]]
	var from: int = Engine.get_frames_drawn()
	for i in int(c[8]): await process_frame
	print("SCENE %s | from %d to %d | seed %d |%s" % [c[0], from, Engine.get_frames_drawn(), game.seed_value, why])
