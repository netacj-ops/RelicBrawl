extends SceneTree
# what a frame costs: the camp and a four-fighter fight on every map; then the first map with one part hidden at a time
const P := preload("res://view/stage_view.gd")
var vp: RID
func _init() -> void:
	_run()
func wait(n: int) -> void:
	for i in n:
		await process_frame
func mid(a: Array) -> float:
	a.sort()
	return a[a.size() / 2]
func cost(name: String, n: int) -> void:
	var pro := []
	var phy := []
	var cpu := []
	var gpu := []
	var calls := []
	var top := 0.0
	for i in n:
		await process_frame
		pro.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		phy.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		top = maxf(top, phy[-1])
	print("COST %-22s step %.2f (worst %.1f) process %.2f draw-cpu %.2f gpu %.2f calls %d objects %d nodes %d tex %d MB" % [name, mid(phy), top, mid(pro), mid(cpu), mid(gpu), mid(calls),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
func _run() -> void:
	Rumble._loaded = true
	Rumble.on = false
	DrawSize._slow = 9.0
	vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var game: Node = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	await wait(40)
	await cost("title", 40)
	if game.title != null:
		game.title.start.emit()
	await wait(60)
	await cost("menu", 40)
	game._want = 1
	game.menu.local.emit()
	for i in 200:
		if game.ruler != null:
			break
		await physics_frame
	await wait(30)
	game.ruler.done.emit()
	for i in 200:
		if game.chooser != null:
			break
		await physics_frame
	await wait(30)
	await cost("camp, one", 60)
	for k in 3:
		game.chooser.add_cpu()
	await wait(60)
	await cost("camp, four", 60)
	game.cpu_args = [0, 1, 2, 3] as Array[int]
	game.chooser.chosen.emit(PackedStringArray(["knight", "medjay", "shinobi", "chief"]))
	await wait(60)
	await cost("stage select", 40)
	game.picker.chosen.emit("colosseum")
	await wait(60)
	for id: String in P.IDS:
		game._set_stage(id)
		game._restart()
		game.sim.start_left = 0
		await wait(90)
		await cost("fight " + id, 90)
	for id: String in ["colosseum", P.IDS[1]]:
		game._set_stage(id)
		game._restart()
		game.sim.start_left = 0
		await wait(60)
		for part: String in ["stage", "effects", "hud", "over", "birds"]:
			game.get(part).visible = false
			await wait(3)
			await cost(id + " no " + part, 40)
			game.get(part).visible = true
	quit()
