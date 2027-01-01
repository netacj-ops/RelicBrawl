extends Node
# Measuring copy only: knockouts with fixed presses, one game step a picture; what each part costs, in the browser. ?case=
const S := Fighter.SUB
## The fighters, how hurt the struck one is, the stick, pictures kept from 30 before the press, lives, game steps from blow to blow (0: a new match each), what the last blow does.
const CASES := {
	"results": [["knight", "huscarl"], 150, InputFrame.C_RIGHT, 470, 1, 0, "burst"],
	"blow": [["knight", "huscarl"], 150, InputFrame.C_RIGHT, 200, 1, 0, "burst"],
	"line": [["knight", "huscarl"], 150, InputFrame.C_RIGHT, 220, 1, 0, "line"],
	"decisive": [["knight", "huscarl"], 260, InputFrame.C_UP, 330, 1, 0, "decisive"],
	"melee": [["knight", "huscarl", "chief", "gladiator"], 150, InputFrame.C_RIGHT, 200, 1, 400, "burst"],
	"zoomknight": [["knight", "huscarl"], 150, InputFrame.C_RIGHT, 120, 1, 0, "plain"],
	"zoomchief": [["chief", "knight"], 150, InputFrame.C_RIGHT, 120, 1, 0, "plain"],
	"zoomgladiator": [["gladiator", "knight"], 150, InputFrame.C_RIGHT, 120, 1, 0, "plain"],
	"heavyknight": [["knight", "huscarl"], 80, InputFrame.C_RIGHT, 110, 3, 300, "plain"],
	"heavychief": [["chief", "knight"], 80, InputFrame.C_RIGHT, 110, 3, 300, "plain"],
	"heavygladiator": [["gladiator", "knight"], 80, InputFrame.C_RIGHT, 110, 3, 300, "plain"]}
const PRESS := 160
var game: Node
var probe: GDScript
var rows: Array = []
var on := false
var last := 0

func _ready() -> void:
	RenderingServer.frame_post_draw.connect(_drawn)
	_run()

func _drawn() -> void:
	if not on:
		return
	var row := {"f": game.sim.frame, "res": 1 if game.results != null else 0, "s": [game.finisher._show.get("done", -1), game.finisher._grip, game.decisive._f, game.sim.finish_left, game.sim.fighters.map(func(f: Fighter) -> int: return f.hitlag), snappedf(game.camera.view.size.x, 0.1)]}
	for key: String in probe.t:
		if probe.t[key][0] >= 60 or key.begins_with("snd:"):
			row[key] = probe.t[key]
	probe.t.clear()
	rows.append(row)
	JavaScriptBridge.eval("window._m(%d)" % rows.size())

func _run() -> void:
	for k in 90:
		await get_tree().process_frame
	game = get_tree().current_scene
	probe = load("res://view/_probe.gd")
	var what: String = str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('case')"))
	if not CASES.has(what):  # a page of the online check
		_listen()
		return
	var c: Array = CASES[what]
	var men: Array = c[0]
	for id: String in men:
		Packs.want(id)
	while not Packs.late(PackedStringArray(men)).is_empty() or Packs.coming("map/montsaintmichel"):
		Packs.hurry("map/montsaintmichel")
		await get_tree().create_timer(0.5).timeout
	print("PROBE here %s, packs %s" % [what, Packs.on])
	game._close_menu()
	Engine.max_physics_steps_per_frame = 1
	Gore._loaded = true
	Gore.mode = Gore.FULL
	Lighting.only = Lighting.FULL
	Finisher.on = true
	Finisher._loaded = true
	Finisher.force = c[6] != "plain"
	if c[6] == "plain":
		Finisher.drawn()["chance"] = {}
	Decisive.force = c[6] == "decisive"
	Finisher.probe_line = c[6] == "line"
	DrawSize.held = true
	for no in 3:
		if no == 0 or c[5] == 0:
			seed(3)
			game._set_stage("montsaintmichel")
			game._seed_given = true
			game.seed_value = 3
			game.count = men.size()
			for i in men.size():
				game.picks[i] = men[i]
			probe.t.clear()
			JavaScriptBridge.eval("window._open('load %d')" % no)
			var t0 := Time.get_ticks_usec()
			game._restart()
			var t1 := Time.get_ticks_usec()
			for k in 5:
				await get_tree().process_frame
			print("LOADED %d restart %.1f five pictures on %.1f letters %s" % [no, (t1 - t0) / 1000.0, (Time.get_ticks_usec() - t0) / 1000.0, probe.t.get("results_screen.warm_next")])
			JavaScriptBridge.eval("window._close()")
			game._restart()
			game.sim.start_left = 0
			game._ticks = 99999
			Replays.play_sim = game.sim
			Replays.at = 0
			var all := PackedInt32Array()
			for n in 2000:
				for i in men.size():
					all.append(InputFrame.pack(InputFrame.SMASH, 0, 0, c[2]) if i == 0 and (posmod(n, c[5]) if c[5] > 0 else n) >= PRESS and (posmod(n, c[5]) if c[5] > 0 else n) < PRESS + 3 else InputFrame.NEUTRAL)
			Replays.play = {"fighters": men, "names": ["P1", "P2", "P3", "P4"].slice(0, men.size()), "cpus": [false, false, false, false].slice(0, men.size()), "inputs": all}
			game.gore._dice.seed = 3
			_stand(game.sim, 1, int(c[1]), int(c[4]), 16 if what == "decisive" else 34)
			game.camera.reset(game.sim)
		var sim: Sim = game.sim
		var from: int = int(c[5]) * no + PRESS - 30
		while sim.frame < from - 40:
			await get_tree().process_frame
		if c[5] > 0:
			_stand(sim, no + 1 if what == "melee" else 1, int(c[1]), int(c[4]))
		while sim.frame < from:
			await get_tree().process_frame
		probe.t.clear()
		rows = []
		on = true
		JavaScriptBridge.eval("window._open('%s %d')" % [what, no])
		while rows.size() < int(c[3]):
			if what == "results" and sim.winner() != -1:  # as after a fight of its own, not a replay
				Replays.play_sim = null
			await get_tree().process_frame
		on = false
		JavaScriptBridge.eval("window._close()")
		for k in rows.size():
			print("ROW %s %d %d %s" % [what, no, k + 1, JSON.stringify(rows[k])])
		await get_tree().process_frame
	print("PROBE end")

## Fighter 0 and his target stand ready, the rest far off behind him.
func _stand(sim: Sim, t: int, hurt: int, lives: int, apart := 34) -> void:
	sim.start_lives = maxi(lives, 2)
	for i in sim.fighters.size():
		var f: Fighter = sim.fighters[i]
		if f.lives <= 0:
			continue
		f.lives = lives
		f.invuln = 0
		f.x = (223 if i == 0 else 223 + apart if i == t else 90 + 20 * i) * S
		f.y = sim.stage.floor_y
		f.vx = 0
		f.ground = 0
		f.stun = 0
		f.hitlag = 0
		f.state = Fighter.State.IDLE
		f.facing = -1 if i == t else 1
		f.percent = hurt * 1000 if i == t else 0

## Online: each picture round a hard blow, its game steps and repeats, what it cost, which sounds began and how the camera stands.
func _listen() -> void:
	var said := 0
	var n := 0
	var after := 0
	while said < 700:
		await get_tree().process_frame
		n += 1
		var sum: Dictionary = probe.t.duplicate(true)
		probe.t.clear()
		if game.net == null or game.net.session == null:
			continue
		var sim: Sim = game.sim
		var hard: bool = sim.finish_left > 0 or sim.fighters.any(func(f: Fighter) -> bool: return f.hitlag >= 10) or (not game.finisher._show.is_empty() and game.finisher._show.flown < 60)
		after = 20 if hard else maxi(after - 1, 0)
		if after == 0 and n % 60 != 0:
			continue
		said += 1
		var keys: Array = sum.keys().filter(func(k: String) -> bool: return k.begins_with("snd:") or sum[k][0] >= 300 or k in ["sim.step", "rollback._resim"])
		keys.sort_custom(func(a: String, b: String) -> bool: return sum[a][0] > sum[b][0])
		print("NET row %s f%d finish %d grip %d seen %d near %.2f | %s" % ["hard" if hard else "after" if after > 0 else "calm", sim.frame, sim.finish_frame, game.finisher._grip, game.camera._finish_seen, game.camera._weight.x,
				" ".join(keys.slice(0, 22).map(func(k: String) -> String: return "%s:%.1f/%d" % [k, sum[k][0] / 1000.0, sum[k][1]]))])
