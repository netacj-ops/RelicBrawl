extends SceneTree
# Part 2's screens as the game draws them, 1920 x 1080. Nothing of the owner's read or saved (own APPDATA).

func _initialize() -> void:
	_run.call_deferred()
	create_timer(60.0).timeout.connect(quit)

func _shot(name: String, ticks := 14) -> void:
	for i in ticks + 16:  # held a little, so the film's frame is clean
		await process_frame
	print("SHOT %s %d" % [name, Engine.get_process_frames()])
	for i in 4:
		await process_frame

func _replay(k: int, fighters: Array, frames: int, stage: String) -> Dictionary:
	return {"path": "user://replays/202612%02d_%02d3012.json" % [22 - k, 20 - k], "fighters": fighters, "names": ["Ace", "Viper", "Raven", "CPU"].slice(0, fighters.size()), "stage": stage, "frames": frames}

func _run() -> void:
	var menu: GDScript = load("res://view/menu.gd")
	var cr: Node = load("res://view/credits_screen.gd").new()
	root.add_child(cr)
	await _shot("credits_top")
	for at: int in [560, 100000]:
		cr._scroll.scroll_vertical = at
		await process_frame
		cr._scroll.scroll_vertical = at
		await _shot("credits_%d" % at)
	cr.free()
	var c: Node = load("res://view/controls_screen.gd").new()
	root.add_child(c)
	await _shot("controls_1")
	c._rows["attack"].grab_focus()
	await _shot("controls_1b")
	c._capture("attack")
	await _shot("controls_1c")
	c._end("")
	c._turn_to(1)
	await _shot("controls_2")
	c._turn_to(2)
	await _shot("controls_3")
	c._pick_kind("pad")
	menu.on_pad = true
	c._turn_to(0)
	await _shot("controls_pad")
	c._turn_to(1)
	await _shot("controls_pad_2")
	menu.on_pad = false
	c.free()
	var m: Node = load("res://view/moves_screen.gd").new()
	root.add_child(m)
	await _shot("how_rules")
	m.turn(1)
	await _shot("how_tips")
	for who: String in ["gladiator", "monk"]:
		m.show_page(who)
		await _shot("how_" + who, 24)
		m.lines[m.pages[1]].grab_focus()
		await _shot("how_%s_2" % who, 24)
		m.lines[m.pages[2]].grab_focus()
		await _shot("how_%s_3" % who, 24)
	m.free()
	var rs: GDScript = load("res://view/replays.gd")
	var r: Node = load("res://view/replay_screen.gd").new()
	root.add_child(r)
	await _shot("replays_none")
	var list: Array = [_replay(0, ["ronin", "gladiator"], 9000, "fjord"), _replay(1, ["monk", "huscarl", "ronin", "gladiator"], 14000, "montsaintmichel"),
		{"path": "user://replays/20261219_101010.json", "error": rs.OTHER_BUILD}, _replay(3, ["gladiator", "monk"], 5000, "colosseum"), _replay(4, ["ronin", "ronin", "monk"], 7300, "swamp"),
		_replay(5, ["huscarl", "ronin"], 8000, "quay"), _replay(6, ["huscarl", "ronin"], 8000, "quay")]
	r.drop()
	r.rows.assign(list)
	r.pages = PackedInt32Array([0, 5])
	for row: Dictionary in list:
		r.row(rs.row_text(row))
	r.link()
	r.lines[0].grab_focus()
	r.band_to(r.rect_of(0), true)
	await _shot("replays")
	r.ask()
	await _shot("replays_ask")
	r.free()
	quit()
