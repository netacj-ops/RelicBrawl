extends SceneTree
## The Knight's side special, before (one thrust) or after (the chain). Nothing is written on the picture.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
const A := InputFrame.ATTACK
const B := InputFrame.SPECIAL
const ME := "knight"
## [name, gap to the foe in px, his own height over the floor, the foe's height, ticks]
const SCENES := [["ahead", 60, 0, 0, 230, "monk"], ["back", -36, 0, 0, 230, "huscarl"], ["up", 60, 0, 0, 230, "chief"], ["down", 60, 0, 0, 230, "monk"], ["air", 60, 44, 0, 130, "huscarl"], ["slow", 60, 0, 0, 470, "monk"], ["slowback", -36, 0, 0, 470, "chief"]]
const WAYS := {"back": -127, "slowback": -127}
const BEFORE := [["ahead", 60, 0, 0, 110, "monk"], ["held", 60, 0, 0, 130, "huscarl"]]
var _asked := ""

var game: Node

func _init() -> void:
	_run()

func _doing(f: Fighter) -> String:
	var move: String = f._moves.names[f.move] if f.attacking() and f.move >= 0 and f.move < f._moves.names.size() else ""
	return Fighter.State.keys()[f.state] + (" " + move if move != "" else "")

func _press(name: String, t: int, me: Fighter) -> int:
	if t < 8:
		return N
	if name in ["air", "held"]:
		return InputFrame.pack(B, 127, 0) if t < 30 else N
	var at: String = me._moves.names[me.move] if me.state == Fighter.State.SPECIAL else ""
	var last := at == "slash_3"
	var x: int = WAYS.get(name, 0 if name in ["up", "down"] else 127) if last else (127 if at == "" else 0)
	var y: int = {"up": -127, "down": 127}.get(name, 0) if last else 0
	if (t == 8) or (at in ["sspecial", "slash_2", "slash_3"] and at != _asked and me.state_frame >= 17 and me._now().next >= 0):
		_asked = at
		return InputFrame.pack(B, x, y)
	return InputFrame.pack(0, x, y) if last else N

## The Jaguar stands still but for the blow into the counter.
func _foe(name: String, t: int) -> int:
	if name in ["back", "slowback"]:  # he comes after the Knight from behind
		var gap: int = (game.sim.fighters[0].x - game.sim.fighters[1].x) / S
		return InputFrame.pack(0, 127 if t < 115 and gap > 30 else 0, 0) if t > 8 else N
	return InputFrame.pack(A, 0, 0) if (name == "counter" and t in [18, 19]) or (name == "counter_air" and t in [4, 5]) else N

var _page_of: Image
var _on_page := 0
var _pages := 0

## Every picture with the swing's fire in it, enlarged, twelve on a page.
func _keep(name: String, t: int) -> void:
	var fire: SwordFire = game.frames[0].fire
	if fire == null or fire._flames.is_empty() or name.begins_with("slow"):
		return
	await RenderingServer.frame_post_draw
	var shot: Image = root.get_texture().get_image()
	shot.convert(Image.FORMAT_RGB8)
	var at: Vector2 = fire.get_screen_transform() * fire._at
	if _pages == 0 and _on_page == 0:
		print("LOOK ", at, " scale ", fire.get_screen_transform().get_scale(), " of ", shot.get_size())
	var cut := Rect2i(clampi(int(at.x) - 190, 0, shot.get_width() - 380), clampi(int(at.y) - 260, 0, shot.get_height() - 290), 380, 290)
	if _page_of == null:
		_page_of = Image.create(380 * 4, 290 * 3, false, Image.FORMAT_RGB8)
	_page_of.blit_rect(shot, cut, Vector2i(_on_page % 4 * 380, _on_page / 4 * 290))
	print("LOOK ", name, " tick ", t, " page ", _pages, " place ", _on_page)
	_on_page += 1
	if _on_page == 12:
		_page(name)

func _page(name: String) -> void:
	if _on_page > 0:
		_page_of.save_png("res://_film/out/stills/%02d_%s.png" % [_pages, name])
		_pages += 1
	_page_of = null
	_on_page = 0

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
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	var shown := 0
	for scene: Array in (SCENES if Moves.from_file("res://content/moves/longsword.json").names.has("slash_2") else BEFORE):
		var name: String = scene[0]
		game._set_stage("montsaintmichel" if name in ["ahead", "up", "slow"] else "colosseum")
		game._seed_given = true
		game.seed_value = 3
		game.count = 2
		game.picks[0] = ME
		game.picks[1] = scene[5]
		Engine.time_scale = 1.0
		game._restart()
		var sim: Sim = game.sim
		sim.start_left = 0
		var middle: int = (sim.stage.floor_left + sim.stage.floor_right) / 2
		var me: Fighter = sim.fighters[0]
		var foe: Fighter = sim.fighters[1]
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.spawn(0, 0)
			var up: int = scene[2 + i]
			f.x = middle + (-40 + i * int(scene[1])) * S * (1 if true else -1)
			f.y = sim.stage.floor_y - up * S
			f.ground = -1 if up > 0 else 0
			f.state = Fighter.State.AIR if up > 0 else Fighter.State.IDLE
			f.facing = 1 if i == 0 or int(scene[1]) < 0 else -1
		if int(scene[1]) >= 200:  # room to move
			me.x = sim.stage.floor_left + 40 * S
			foe.x = sim.stage.floor_right - 25 * S
		if name == "steps_ledge":  # beside the stage and under its edge, no jump left
			me.x = sim.stage.floor_left - 70 * S
			me.y = sim.stage.floor_y + 60 * S
			me.ground = -1
			me.state = Fighter.State.AIR
			me.jumps_left = 0
		foe.percent = 40000
		if name == "win":
			foe.lives = 1
			foe.percent = 170000
		game.camera.reset(sim)
		Engine.time_scale = 1.0 if true else 0.5
		game.hud.muted = true
		game._ticks = 99999
		Replays.play = {"fighters": [ME, scene[5]], "names": ["P1", "P2"], "cpus": [false, false], "inputs": PackedInt32Array()}
		Replays.play_sim = sim
		Replays.at = 0
		print("FILM scene ", name, " from %.1f s" % (shown / 60.0))
		var last := ""
		_asked = ""
		Engine.time_scale = 0.35 if name.begins_with("slow") else 1.0
		var most: int = scene[4]
		for n in most:
			var t: int = Replays.at
			var all: PackedInt32Array = Replays.play.inputs
			while all.size() / 2 <= t:
				all.append(_press(name, all.size() / 2, me))
				all.append(_foe(name, all.size() / 2))
			Replays.play.inputs = all
			await process_frame
			shown += 1
			var now := "%s | %s" % [_doing(me), _doing(foe)]
			if now != last:
				print("  ", t, " ", now, " x ", me.x / S, " y ", (me.y - sim.stage.floor_y) / S, " foe ", foe.percent / 1000, " % won ", sim.winner())
			last = now
			await _keep(name, t)
		_page(name)
	quit()
