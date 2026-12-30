extends SceneTree
## What each layer of three maps costs to draw, Full, the picture at 1920 x 1080.
var view: RID


func _init() -> void:
	_run()


func _cost(off: Array) -> float:
	var draw: Array = []
	for i in 44:
		await process_frame
		for n: CanvasItem in off:
			n.visible = false
		await RenderingServer.frame_post_draw
		if i >= 8:
			draw.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
		for n: CanvasItem in off:
			n.visible = true
	draw.sort()
	return draw[draw.size() / 2]


func _run() -> void:
	_live("before")
	Rumble._loaded = true
	Rumble.on = false
	DrawSize._slow = 9.0
	var game: Node = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	for i in 60:
		await process_frame
	game._close_menu()
	if game.title != null:
		game.title.start.emit()
		for i in 60:
			await process_frame
		game._close_menu()
	view = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var paper := CanvasLayer.new()  # the same work in both versions: how fast this machine is
	var speck := ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))
	for k in 12:
		var t := TextureRect.new()
		t.texture = speck
		t.size = Vector2(960, 540)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		paper.add_child(t)
	for round_of in 1:
		for id: String in ["harlech", "causeway", "fleet"]:
			_fight(game, id, [])
			while game.sim.frame < 20:
				await process_frame
			var ms: float = await _cost([])
			print("NEW %s %.1f" % [id, ms])
		game.visible = false
		root.add_child(paper)
		var same: float = await _cost([])
		print("NEW reference %.1f" % same)
		root.remove_child(paper)
		game.visible = true
	var was: String = JSON.parse_string(FileAccess.get_file_as_string("res://_film/old.json")).inc
	for id: String in ["harlech", "causeway", "fleet", "fjord", "quay"]:
		var shots: Array[Image] = []
		var costs := ""
		var kept := {}
		for l: Dictionary in StageView.info(id).layers:
			if l.has("loop") and l.has("filled"):
				kept[l.file] = l.filled
		for way: String in ["old", "new", "old", "no cover", "still", "new"]:
			StageView._living.clear()
			for l: Dictionary in StageView.info(id).layers:
				if kept.has(l.file):
					l.erase("filled")
					if way != "old":
						l.filled = kept[l.file]
			if way == "old":
				for loop: bool in [true, false]:
					var s: Shader = StageView._alive(Lighting.GRADE, loop)
					s.code = s.code.replace("#include \"res://view/living.gdshaderinc\"", was).replace("behind_px = VERTEX * to_cover.z + to_cover.xy;", "").replace("hidden() ? vec4(0.0) : ", "")
			_fight(game, id, [])
			for l: Node in game.stage.get_children():
				if way in ["still", "no cover"] and l.alive.has("covered"):
					l.alive = l.alive.duplicate()
					l.alive.covered = []
				if way == "still" and not l.loop.is_empty():
					l.full = false
					l.visible = false
			while game.sim.frame < 60:
				await process_frame
			await RenderingServer.frame_post_draw
			if shots.size() < 3:
				shots.append(root.get_texture().get_image())
				if way == "new":
					DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
					shots[-1].save_png("res://_film/out/stills/%s.png" % id)
			var ms: float = await _cost([])
			costs += " %s %.1f," % [way, ms]
		print("SAME %s old/new %s, old/old %s |%s" % [id, _differ(shots[0], shots[1]), _differ(shots[0], shots[2]), costs])
	_live("after")
	quit()


func _fight(game: Node, id: String, cpu: Array[int]) -> void:
	game.picks = PackedStringArray(["knight", "medjay"])
	game._want = 2
	game.seed_value = 5
	game._seed_given = true
	game._set_stage(id)
	game._restart()
	game.cpu_args.assign(cpu)
	game.sim.start_left = 0


## The release on this very machine: fetched, imported from this one's own cache, and measured by the same script.
func _live(step: String) -> void:
	var out: Array = []
	var game := ProjectSettings.globalize_path("res://")
	var sh := """
cd "$1/.."
if [ ! -d live ]; then
git init -q live; cd live; git remote add origin https://github.com/netacj-ops/RelicBrawl.git
git sparse-checkout set --no-cone '/*' '!/art/reference/' '!/art/models/'
git fetch -q --depth 1 --filter=blob:none origin 802fd01b2fc37cde6232cb86a137b51550fe6e21 2>&1 || true
git checkout -q FETCH_HEAD 2>&1; git log -1 --format=%h
cp -r ../game/.godot .godot; mkdir -p _film; cp ../game/_film/live.gd _film/film.gd
"$2" --headless --path . --import > /dev/null 2>&1; cd ..
fi
"$2" --path live --rendering-driver opengl3 --audio-driver Dummy --resolution 1920x1080 --write-movie /tmp/live.avi --fixed-fps 60 -s res://_film/film.gd 2>&1 | grep -aE "LIVE|ERROR|OpenGL" | head -60
rm -f /tmp/live.avi
"""
	var f := FileAccess.open("res://_film/live.sh", FileAccess.WRITE)  # OS.execute hands its words to a shell, which ate the $ in them
	f.store_string(sh)
	f.close()
	OS.execute("bash", [game + "_film/live.sh", game, OS.get_executable_path()], out, true)
	print("== live ", step, "\n", "".join(out))


## [pixels that differ, by how much at most]
func _differ(a: Image, b: Image) -> Array:
	a.convert(Image.FORMAT_RGB8)
	b.convert(Image.FORMAT_RGB8)
	var x: PackedByteArray = a.get_data()
	var y: PackedByteArray = b.get_data()
	if x == y:
		return [0, 0]
	var n := 0
	var most := 0
	for k in x.size():
		if x[k] != y[k]:
			n += 1
			most = maxi(most, absi(x[k] - y[k]))
	return [n, most]
