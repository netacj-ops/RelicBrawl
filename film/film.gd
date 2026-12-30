extends SceneTree
## The parts that fly at the camera: three finishing blows at normal speed.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
## map, fighters, the loser's %, gap, what is pressed
const SCENES := [
	["causeway", ["monk", "shinobi"], 260, 38, "smash"],
	["castle", ["knight", "jaguar"], 260, 38, "smash"],
	["cloudstep", ["monk", "shinobi"], 260, 38, "smash"]]
var game: Node


func _init() -> void:
	_run()


func _begin(map: String, men: Array) -> Sim:
	game._set_stage(map)
	game._seed_given = true
	game.seed_value = 3
	game.count = men.size()
	for i in men.size():
		game.picks[i] = men[i]
	game._restart()
	var sim: Sim = game.sim
	sim.start_left = 0
	game.hud.muted = true
	game._ticks = 99999
	Replays.play = {"fighters": men, "names": ["P1", "P2"], "cpus": [false, false], "inputs": PackedInt32Array()}
	Replays.play_sim = sim
	Replays.at = 0
	return sim


func _run() -> void:
	seed(3)
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.set_process_unhandled_key_input(false)
	for k in 3:
		await process_frame
	game._close_menu()
	Gore.mode = Gore.FULL
	Finisher.on = true
	Finisher._loaded = true
	Finisher.force = true
	root.borderless = true
	root.size = Vector2i(1920, 1080)
	var shown := 0
	for scene: Array in SCENES:
		var sim := _begin(scene[0], scene[1])
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.x = 240 * S + (2 * i - 1) * int(scene[3]) * S / 2
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = Fighter.State.IDLE
			f.facing = 1 - 2 * i
			f.lives = 1
			f.invuln = 0
		sim.fighters[1].percent = int(scene[2]) * 1000
		game.camera.reset(sim)
		print("SCENE %s frame %d" % [scene, shown])
		var was := -1
		var dir := "res://_film/out/frames_%d" % SCENES.find(scene)
		DirAccess.make_dir_recursive_absolute(dir)
		for n in 150:
			if "draw_size" in game:
				game.draw_size._slow = 9.0  # filming is slow: keep the full picture
			if root.size != Vector2i(1920, 1080):
				root.size = Vector2i(1920, 1080)
			var press: int = N
			if n >= 40 and n < 43:
				press = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT) if scene[4] == "smash" else InputFrame.pack(InputFrame.ATTACK, 0, -60) if scene[4] == "up" else InputFrame.pack(InputFrame.SPECIAL, 0, 0)
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / 2 <= Replays.at:
				all.append(press)
				all.append(N)
			Replays.play.inputs = all
			await process_frame
			shown += 1
			for e: Dictionary in sim.events:
				if e.type in ["hit", "ko", "throw"]:
					print("  %d %s kb %s" % [shown, e.type, e.get("kb", "")])
			var one: Dictionary = game.finisher._show
			if not one.is_empty() and sim.frame >= int(one.open) and int(one.flown) in [6, 9]:
				print("  held %d since open %d state %d" % [shown, sim.frame - int(one.open), sim.fighters[1].state])
				DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
				var mm: ShaderMaterial = (one.node.get_child(0) as FramePlayer).body.material as ShaderMaterial
				print("LIGHT %s pale %s tint %s material %s top %s ambient %s key %s exposure %s stage %s" % [scene[0], game.finisher._pale, game.finisher._rush.tint, mm, game.finisher._top.material, mm.get_shader_parameter("ambient") if mm else null, mm.get_shader_parameter("key") if mm else null, mm.get_shader_parameter("exposure") if mm else null, game.stage_id])
				root.get_texture().get_image().save_png("res://_film/out/stills/%d_%d.png" % [SCENES.find(scene), int(one.flown)])
			var show: Dictionary = game.finisher._show if "finisher" in game else {}
			if not show.is_empty() and int(show.flown) != was and int(show.flown) <= 26:
				was = int(show.flown)
				var rush: GoreRush = game.finisher._rush
				print("  %d flown %d things %d drops %d power %.2f %s" % [shown, was, rush.things.filter(func(t: Dictionary) -> bool: return not t.gone).size(), rush.drops.size(), show.power,
					rush.things.filter(func(t: Dictionary) -> bool: return t.drawn and not t.gone).map(func(t: Dictionary) -> String: return "x%.1f at %s" % [t.size, t.at.round()])])
	quit()
