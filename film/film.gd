extends SceneTree
## Packs, a real export cut title first, and a fight of eight: memory, frame times.
const MEN: Array[String] = ["jaguar", "celtic_champion", "medjay", "chief", "knight", "huscarl", "monk", "shinobi"]
var from := 0
var spent := 0.0


func _init() -> void:
	process_frame.connect(func() -> void: from = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void: spent = (Time.get_ticks_usec() - from) / 1000.0)
	_run()


func _say(name: String, exe: String, args: Array, lines: int) -> void:
	var said: Array = []
	var code: int = OS.execute(exe, args, said, true)
	var rows: PackedStringArray = String(said[0]).strip_edges().split("\n")
	for row in rows.slice(maxi(0, rows.size() - lines)):
		print("EIGHT %s: %s" % [name, row])
	print("EIGHT %s ended %d" % [name, code])


func _run() -> void:
	var home: String = ProjectSettings.globalize_path("res://")
	DirAccess.make_dir_recursive_absolute(home + "_film/out/stills")
	var exe: String = OS.get_executable_path()
	_say("tool", exe, ["--headless", "--path", home, "-s", "tools/art/atlas/drawings.gd"], 9)
	_say("export", exe, ["--headless", "--path", home, "--export-pack", "Web", "/tmp/index.pck"], 2)
	_say("cut", "python3", ["-c", """
import sys,pathlib,shutil,re
sys.path.insert(0,'tools/net')
import cut_pck as c
d=pathlib.Path('/tmp/web'); shutil.rmtree(d,ignore_errors=True); d.mkdir(); shutil.move('/tmp/index.pck',d/'index.pck')
shutil.copy('tools/net/web_shell.html',d/'index.html')
_,_,f=c.entries((d/'index.pck').read_bytes()); n=[(c.name_of(x[0]),x[2]) for x in f]
fat=[(a,round(s/1e6,1)) for a,s in n if re.search(r'art/frames|imported/(on_|sheet_|between|stuck|hold|side_b)',a) and s>1e6]
print('large fighter files left in', fat)
c.cut_first(d,pathlib.Path('.'))
print('largest piece MB', round(max(p.stat().st_size for p in (d/'pck').iterdir())/2**20,2), 'pieces', len(list((d/'pck').iterdir())))
print([(g,round(b/1e6,1)) for g,b,_,_ in c.read_later(d) if g.startswith('fighter')])
"""], 8)
	Rumble._loaded = true
	Rumble.on = false
	DrawSize._slow = 9.0
	var game: Node = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	for i in 60:
		await process_frame
	Drawings.in_memory = true
	game._close_menu()
	if game.title != null:
		game.title.start.emit()
		for i in 60:
			await process_frame
		game._close_menu()
	game.picks = PackedStringArray(MEN)
	game._want = 8
	game.seed_value = 5
	game._seed_given = true
	game._set_stage("temple")
	var t := Time.get_ticks_usec()
	game._restart()
	print("EIGHT fight of %d made in %.0f ms" % [game.sim.fighters.size(), (Time.get_ticks_usec() - t) / 1000.0])
	game.cpu_args.assign([0, 1, 2, 3, 4, 5, 6, 7])
	game.sim.start_left = 0
	var times: Array = []
	var most := 0.0
	for i in 900:
		await process_frame
		await RenderingServer.frame_post_draw
		times.append(spent)
		most = maxf(most, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0)
		if i == 300:
			root.get_texture().get_image().save_png("res://_film/out/stills/eight.png")
	times.sort()
	var held := 0
	for w in MEN:
		held += FramePlayer._cache[w].drawings._held if FramePlayer._cache.has(w) and FramePlayer._cache[w].drawings != null else 0
	print("EIGHT 900 frames: script usual %.2f, 99 of 100 under %.2f, worst %.1f ms; textures most %.0f MB, the drawings %.0f of them" % [times[450], times[891], times[-1], most, held / 1048576.0])
	quit()
