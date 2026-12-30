extends Node
# Test copy only: Blackbeard's moves one after the other, held for a picture each; his win and his lose pose; the select with his pack held back.
# probe=fly: one monkey thrown in the air with all it can gather, a picture every few steps of its flight.
# word probe=fight (all of it), probe=time (600 steps CPU against CPU, timed), probe=start (says when the fight stands with him in it), probe=select
const N := InputFrame.NEUTRAL
const SUB := Fighter.SUB
var main: Node
var mode := ""
var phase := 0
var t := 0
var hold := 0  # msec until which the fight stands for a picture
var due: Array = []  # [[step, name]]
var said := ""
var pics := 0
var shots: Array[String] = []
var step := 0
var at := 0
var seen_sim: Sim = null
var dry: bool = DisplayServer.get_name() == "headless"
var results_at := 0
var lost := false
var last := 0  # usec of the last picture
var held := 0
var after := 3  # pictures not counted after a held one
var runs := 0  # pictures of the running fight, their usec, the longest
var run_sum := 0
var run_max := 0

func _ready() -> void:
	process_priority = 10000

func shot(what: String) -> void:
	shots.append(what)
	pics = 0
	hold = Time.get_ticks_msec() + (50 if dry else 5000)

func wait() -> bool:
	return mode in ["fight", "time", "fly"] and Time.get_ticks_msec() < hold

func _process(_d: float) -> void:
	var took: int = Time.get_ticks_usec() - last
	last += took
	if not shots.is_empty():
		pics += 1
		if pics == 1: held = 0
		if pics > 2: held += took
		if pics == 8:
			print("SHOT " + shots[0])
			print("TIME held %s: %.1f ms a picture, %d calls, %d items" % [shots.pop_front(), held / 6000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)])
			pics = 0
			after = 3
	elif mode in ["fight", "time"] and Time.get_ticks_msec() > hold and main.sim.start_left == 0 and main.sim.winner() == -1 and not main._screen_open() and t > 0:
		after -= 1
		if after < 0:
			runs += 1
			run_sum += took
			run_max = maxi(run_max, took)
	match mode:
		"select": _select()
		"start", "fight", "time": _look()

func _whole() -> String:
	var who: Array = []
	for i in main.sim.fighters.size():
		who.append("%s drawn %s doll %s strips %d" % [main.frames[i].warrior, main.frames[i].visible, main.dolls[i].doll.visible, main.frames[i].anims.size()])
	return "; ".join(who)

func _look() -> void:
	if mode == "start":
		if at == 0 and main.sim.frame >= 30:
			at = 1
			print("TEST the fight runs: " + _whole() + "; " + _sheet())
			shot("start_30")
		elif at == 1 and main.sim.frame >= Sim.START_COUNT + 60:
			at = 2
			print("TEST after GO: " + _whole())
			shot("start_go")
			print("TEST end start")
			if dry:
				get_tree().quit()
		return
	if main.results == null:
		results_at = 0
	elif results_at == 0:
		results_at = Time.get_ticks_msec()
		print("TEST results, winner %s, poses %s" % [main.sim.winner(), main.results.men.values().map(func(f: FramePlayer) -> String: return "%s %s" % [f.warrior, f.get_meta("pose", "?")])])
	elif results_at > 0 and Time.get_ticks_msec() - results_at > (200 if dry else 10000):
		results_at = -1
		shot("lose" if lost else "win")
	elif results_at == -1 and shots.is_empty() and Time.get_ticks_msec() > hold:
		results_at = -2
		if lost:
			print("TEST end")
			if dry:
				get_tree().quit()
		else:
			lost = true
			main._confirm()

func _put(gap: int) -> void:
	var sim: Sim = main.sim
	var mid: int = (sim.stage.floor_left + sim.stage.floor_right) / 2 / SUB
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = (mid - gap / 2 + i * gap) * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = Fighter.State.IDLE
		f.invuln = 0
		f.facing = 1 - 2 * i

func _next() -> void:
	_told_time()
	phase += 1
	t = 0
	said = ""
	due.clear()

func _told_time() -> void:
	if runs > 0:
		print("TIME phase %d: %d pictures, mean %.1f ms, longest %.1f ms" % [phase, runs, run_sum / 1000.0 / runs, run_max / 1000.0])
	runs = 0
	run_sum = 0
	run_max = 0
	after = 3

func _sheet() -> String:
	return "bb.png read ahead %s, in memory %s" % [main._ahead.get("res://art/fx/move/bb.png") != null, ResourceLoader.has_cached("res://art/fx/move/bb.png")]

func _when(after: int, what: String) -> void:
	due.append([t + after, what])

func _name(id: int) -> String:
	return main.sim.fighters[0]._moves.names[id] if id > 0 else ""

func _fly(inputs: PackedInt32Array) -> void:
	var sim: Sim = main.sim
	var me: Fighter = sim.fighters[0]
	var foe: Fighter = sim.fighters[1]
	if t < 0 or sim.start_left > 0 or Packs.coming("fighter/pirate") or Packs.coming("map/" + main.stage_id):
		return
	inputs[0] = N
	inputs[1] = N
	foe.invuln = 60
	if t == 0:
		_put(0)
		me.x = sim.stage.floor_left + 20 * SUB
		foe.x = sim.stage.floor_right - 20 * SUB
		me.y = sim.stage.floor_y - 230 * SUB
		me.ground = -1
		me.state = Fighter.State.AIR
	elif me.shot == 0 and me.charge < Fighter.PET_FULL and said == "":
		inputs[0] = InputFrame.pack(InputFrame.SPECIAL, 0, 0)
		if me.charge == 58:
			shot("held")
	var way: String = _name(me.shot)
	if way == "monkey_air":
		said = way
		if me.shot_age in [1, 2, 3, 4, 5, 6, 8, 10, 12, 15, 20, 25, 30, 35, 40, 45, 50, 53, 54, 55]:
			print("TEST flight age %d, gathered %d, left %d, at %d %d" % [me.shot_age, me.pet_charge(), me.shot_left, me.shot_x / SUB, me.shot_y / SUB])
			shot("fly_%02d" % me.shot_age)
	elif said != "" or t > 400:
		print("TEST end fly, last '%s', now '%s', step %d" % [said, way, t])
		t = -2
		if dry:
			get_tree().quit()
	t += 1

func feed(inputs: PackedInt32Array) -> void:
	if mode == "fly":
		_fly(inputs)
		return
	if not mode in ["fight", "time"]:
		return
	var sim: Sim = main.sim
	if sim != seen_sim:
		seen_sim = sim
		phase = 9 if lost else 0
		t = 0
	if sim.start_left > 0 or sim.winner() != -1:
		return
	var me: Fighter = sim.fighters[0]
	var foe: Fighter = sim.fighters[1]
	for d: Array in due.duplicate():
		if t >= d[0]:
			due.erase(d)
			shot(d[1])
	if phase > 0:
		inputs[0] = N
		inputs[1] = N
	match phase:
		0:  # a real fight: both by the CPU
			inputs[0] = Bot.think(sim, 0, Bot.Mode.FIGHT, 9)
			if t == 0:
				if mode == "fight":
					_when(150, "fight_a")
					_when(300, "fight_b")
				else:
					_when(600, "time")
				print("TEST fight: " + _whole() + "; " + _sheet())
			if t == 610 and mode == "time":
				_told_time()
				print("TEST end time")
				mode = "done"
				return
			if t == 310 and mode == "fight":
				_next()
				return
		1:  # the monkey thrown, on him, and home
			if t == 0: _put(90)
			if t < 2: inputs[0] = InputFrame.pack(InputFrame.SPECIAL, 0, 0)
			var now: String = _name(me.shot)
			if now != said:
				print("TEST monkey: step %d '%s' -> '%s'" % [t, said, now])
				if now != "": _when(6, now)
				else: _when(3, "monkey_back")
				said = now
			if t == 260:
				_next()
				return
		2:  # the bottle
			if t == 0: _put(90)
			if t < 2: inputs[0] = InputFrame.pack(InputFrame.SPECIAL, 0, 127)
			if me.shot != 0 and said == "":
				said = _name(me.shot)
				_when(6, "bottle_flies")
			if sim.events.any(func(e: Dictionary) -> bool: return e.type == "soaked"):
				print("TEST soaked at step %d, wet %d" % [t, me.wet(1)])
				_when(4, "bottle_breaks")
				_when(30, "soaked")
			if t == 70:
				_next()
				return
		3:  # the pistol lights the rum
			if t == 0:
				_put(40)
				me.set_wet(1, 400)
			if t < 2: inputs[0] = InputFrame.pack(InputFrame.SPECIAL, 100, 0)
			if sim.events.any(func(e: Dictionary) -> bool: return e.type == "ignite"):
				print("TEST ignited at step %d" % t)
				_when(1, "pistol_a")
				_when(6, "pistol_b")
				_when(30, "burning")
			if t == 80:
				_next()
				return
		4:  # the ghost ship
			if t == 0:
				_put(38)
				me._start_attack(Moves.id_of("utilt"), 1)
				for k: int in [8, 14, 20, 30]: _when(k, "ship_%d" % k)
			if t == 60:
				_next()
				return
		5, 9:  # one falls for good: the results
			var down: Fighter = foe if phase == 5 else me
			if t == 0 and phase == 9: _put(60)
			if t == 20:
				down.lives = 1
				down.y = sim.stage.floor_y + 3000 * SUB
				down.ground = -1
				down.state = Fighter.State.AIR
				print("TEST %s falls" % sim.fighter_names[1 if phase == 5 else 0])
	t += 1

func _mouse(point: Vector2, press := 0) -> void:
	var to: Vector2 = main.get_viewport().get_final_transform() * point
	var e: InputEventMouse
	if press == 0:
		e = InputEventMouseMotion.new()
	else:
		e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = press == 1
	e.position = to
	e.global_position = to
	Input.parse_input_event(e)

func _select() -> void:
	at += 1
	var c: Node = main.chooser
	var ready: bool = step in [0, 5] or Time.get_ticks_msec() > hold
	if not ready:
		return
	var pause := func(ms: int) -> void: hold = Time.get_ticks_msec() + ms
	var his := func() -> Vector2: return c._slot(c._grid.find("pirate")).get_center()
	var tell := func(what: String) -> void: print("TEST %s: picked %s, under the chip '%s', says '%s', missing %s" % [what, c.picked[0], c._grid[c._at[0]] if c._at[0] >= 0 and c._at[0] < c._grid.size() else "?", c._soon(0), Packs.missing("pirate")])
	match step:
		0:
			if at < 60: return
			main._pick_fighters(main._pick_stage)
			pause.call(6000)
		1:
			_mouse(his.call())
			pause.call(2500)
		2:
			tell.call("over him, held")
			shots.append("select_loading")
			_mouse(his.call(), 1)
			_mouse(his.call(), 2)
			pause.call(4000)
		3:
			tell.call("clicked, held")
			shots.append("select_refused")
			pause.call(4000)
		4:
			print("TEST let him in")
		5:
			if Packs.missing("pirate"): return
			pause.call(4000)
		6:
			tell.call("over him, here")
			shots.append("select_here")
			pause.call(4000)
		7:
			_mouse(his.call())
			_mouse(his.call(), 1)
			_mouse(his.call(), 2)
			pause.call(1500)
		8:
			tell.call("clicked, here")
			shots.append("seat_a")
			pause.call(5000)
		9:
			shots.append("seat_b")
			pause.call(4000)
		10:
			c.go_on(0)
			pause.call(5000)
		11:
			print("TEST stage select open: %s, picks %s" % [main.picker != null, main.picks.slice(0, 2)])
			shots.append("stage_select")
			pause.call(4000)
		12:
			main._pick_rules()
			pause.call(4000)
		13:
			shots.append("rules")
			pause.call(4000)
		14:
			main._stage_chosen("montsaintmichel", false)
			pause.call(1500)
		15:
			shots.append("versus")
			mode = "start"
			at = 0
			return
	step += 1
