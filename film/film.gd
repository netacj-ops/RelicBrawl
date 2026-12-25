extends SceneTree
# which art is still read in the middle of a fight: every tick on which the texture memory or a step's time jumps
func _init() -> void:
	_run()
func wait(n: int) -> void:
	for i in n:
		await process_frame
func _run() -> void:
	Rumble._loaded = true
	Rumble.on = false
	DrawSize._slow = 9.0
	var game: Node = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	await wait(5)
	if game.title != null:
		game.title.start.emit()
	await wait(40)
	game.cpu_args = [0, 1, 2, 3] as Array[int]
	game.menu.local.emit()
	for i in 200:
		if game.ruler != null:
			break
		await physics_frame
	await wait(10)
	game.ruler.done.emit()
	for i in 200:
		if game.chooser != null:
			break
		await physics_frame
	await wait(5)
	for k in 3:
		game.chooser.add_cpu()
	await wait(10)
	game.cpu_args = [0, 1, 2, 3] as Array[int]
	for who: Array in [["knight", "medjay", "shinobi", "chief"], ["huscarl", "monk", "jaguar", "celtic_champion"]]:
		if game.chooser != null:
			game.chooser.chosen.emit(PackedStringArray(who.slice(0, game.count)))
			await wait(20)
			game.picker.chosen.emit("colosseum")
			await wait(5)
		game.count = 4
		game.picks = PackedStringArray(who)
		game._set_stage("fjord" if who[0] == "huscarl" else "colosseum")
		game._restart()
		var mem := 0.0
		var res := 0.0
		var big := 0
		for t in 1500:
			await process_frame
			if game.sim.start_left > 0 or not game.visible:
				mem = Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
				res = Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
				continue
			var m := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
			var r := Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
			if m - mem > 60000.0:
				big += 1
				var doing := PackedStringArray()
				for i in game.sim.fighters.size():
					doing.append("%s:%s@%d" % [who[i], str(game.frames[i].shown), game.sim.fighters[i].state_frame])
				print("READ f%d +%.2f MB res %+d step %.1f ms | %s | fx %s" % [game.sim.frame, (m - mem) / 1048576.0, r - res, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, " ".join(doing), str(game.effects._fx.slice(-2)).left(260)])
			mem = m
			res = r
		print("FIGHT %s frame %d reads %d" % [who, game.sim.frame, big])
	quit()
