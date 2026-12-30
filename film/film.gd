extends SceneTree
## Still scenes, Full, 1920 x 1080: what a picture costs to draw.
var view: RID


func _init() -> void:
	_run()


func _cost(off: Array = []) -> float:
	var draw: Array = []
	for i in 44:
		await process_frame
		for n: Node in off:
			n.visible = false
		await RenderingServer.frame_post_draw
		if i >= 8:
			draw.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
		for n: Node in off:
			n.visible = true
	draw.sort()
	return draw[draw.size() / 2]


func _open() -> Node:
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
	return game


func _fight(game: Node, id: String, men: int) -> void:
	game.picks = PackedStringArray(["knight", "medjay", "monk", "huscarl"].slice(0, men))
	game._want = men
	game.seed_value = 5
	game._seed_given = true
	game._set_stage(id)
	game._restart()
	var none: Array[int] = []
	game.cpu_args.assign(none)
	game.sim.start_left = 0
	while game.sim.frame < 40:
		await process_frame


func _run() -> void:
	for round_of in 2:
		for commit: String in ["802fd01b2fc37cde6232cb86a137b51550fe6e21", "9cf4a0259bd13463ff5ae98a032a896e0981e0c3", "91abdc800ca6ef2f1b49f50eed82fc7c68f14732"]:
			_other(commit)
	var game: Node = await _open()
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://_film/old.json"))
	var grade: Shader = Lighting.GRADE
	var shadow: Shader = game.lighting._shadows[0].material.shader
	var was := [grade.code, shadow.code, ""]
	for id: String in ["montsaintmichel", "fleet"]:
		await _fight(game, id, 4)
		var body: Shader = game.frames[0].body.material.shader
		if was[2] == "":
			was[2] = body.code
		var line := "PART %s" % id
		for way: String in ["as it is", "shadow of 802", "no shadow", "UNDER off", "soft edge off", "body of 802", "body plain", "slope one read", "as it is", "clouds off", "light picture off", "grade plain", "no loops", "map off", "men off", "hud off", "as it is"]:
			grade.code = was[0]
			shadow.code = was[1]
			body.code = was[2]
			match way:
				"shadow of 802": shadow.code = old.shadow
				"no shadow": shadow.code = "shader_type canvas_item;\nvoid fragment() { COLOR = vec4(0.0); }"
				"UNDER off": shadow.code = was[1].replace("if (planted && w.y < 1.0", "if (false && w.y < 1.0")
				"soft edge off": shadow.code = was[1].replace("if (fine) {", "if (false) {")
				"body of 802": body.code = old.body
				"body plain": body.code = "shader_type canvas_item;"
				"slope one read": body.code = was[2].replace("if (form_size.x > 0.0 && reach >= 0.0) {", "if (false) {")
				"light picture off": grade.code = was[0].replace("if (any_light * takes > 0.0) {", "if (false) {")
				"grade plain": grade.code = was[0].replace("if (c.a > 0.0) {", "if (false) {")
			StageView._living.clear()
			await _fight(game, id, 4)
			var off: Array = []
			if way == "map off":
				off = [game.stage]
			elif way == "hud off":
				off = [game.hud._canvas]
			elif way == "men off":
				off = game.frames.filter(func(f: Variant) -> bool: return f != null)
			for l: Node in game.stage.get_children():
				if way == "no loops" and not l.loop.is_empty():
					l.full = false
					l.visible = false
				if way == "clouds off" and not l.alive.is_empty():
					l.material.set_shader_parameter("moves", null)
			var ms: float = await _cost(off)
			line += ", %s %.1f" % [way, ms]
		print(line)
	quit()


func _other(commit: String) -> void:
	var out: Array = []
	var game := ProjectSettings.globalize_path("res://")
	var f := FileAccess.open("res://_film/other.sh", FileAccess.WRITE)
	f.store_string("""
cd "$1/.."
if [ ! -d "v_$3" ]; then
git init -q "v_$3"; cd "v_$3"; git remote add origin https://github.com/netacj-ops/RelicBrawl.git
git sparse-checkout set --no-cone '/*' '!/art/reference/' '!/art/models/'
git fetch -q --depth 1 --filter=blob:none origin "$3" 2>&1 && git checkout -q FETCH_HEAD 2>&1
cp -r ../game/.godot .godot; mkdir -p _film; cp ../game/_film/one.gd _film/film.gd
"$2" --headless --path . --import > /dev/null 2>&1; cd ..
fi
"$2" --path "v_$3" --rendering-driver opengl3 --audio-driver Dummy --resolution 1920x1080 --write-movie /tmp/o.avi --fixed-fps 60 -s res://_film/film.gd 2>&1 | grep -aE "^ONE|SCRIPT ERROR|SHADER ERROR|fatal" -A2 | head -20
rm -f /tmp/o.avi
""")
	f.close()
	OS.execute("bash", [game + "_film/other.sh", game, OS.get_executable_path(), commit], out, true)
	print("VERSION ", commit.left(8), " ", "".join(out))
