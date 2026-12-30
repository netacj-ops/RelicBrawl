extends SceneTree
## The export's own way run for real (pack tool, preset filters), its size against the sheets', and what weather layers cost.


func _init() -> void:
	_run()


func _say(name: String, exe: String, args: Array, lines := 12) -> void:
	var said: Array = []
	var code: int = OS.execute(exe, args, said, true)
	var rows: PackedStringArray = String(said[0]).strip_edges().split("\n")
	for row in rows.slice(maxi(0, rows.size() - lines)):
		print("LAST %s: %s" % [name, row])
	print("LAST %s ended %d" % [name, code])


func _pack(name: String) -> void:
	var exe: String = OS.get_executable_path()
	var home: String = ProjectSettings.globalize_path("res://")
	_say("export " + name, exe, ["--headless", "--path", home, "--export-pack", "Web", "/tmp/%s.pck" % name], 3)
	_say("inside " + name, "python3", ["-c", """
import sys,re,os
sys.path.insert(0,'tools/net')
import cut_pck
p=open('/tmp/%s.pck','rb').read()
_,_,f=cut_pck.entries(p)
n=[(cut_pck.name_of(x[0]),x[2]) for x in f]
mb=lambda t: round(sum(s for a,s in n if re.search(t,a))/2**20,1)
print('whole',round(len(p)/2**20,1),'MB; drawings',mb(r'\\.drawings$'),'in',sum(a.endswith('.drawings') for a,_ in n),'files; sheets',mb(r'imported/(sheet|on)_\\d+\\.png-'),'in',sum(bool(re.search(r'imported/(sheet|on)_\\d+\\.png-',a)) for a,_ in n))
""" % name], 6)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://_film/out/stills"))
	var home: String = ProjectSettings.globalize_path("res://")
	_say("tool", OS.get_executable_path(), ["--headless", "--path", home, "-s", "tools/art/atlas/drawings.gd"], 9)
	_pack("new")
	_say("old preset", "sed", ["-i", "s/, \\*\\.drawings//; s#, art/frames/\\*/sheet_\\*\\.png, art/fx/\\*/on_\\*\\.png##", home + "export_presets.cfg"], 2)
	_pack("old")
	var pixels := ShaderMaterial.new()
	pixels.shader = load("res://view/sharp_pixels.gdshader")
	for id in ["quay", "oldstones"]:
		var view := StageView.new()
		view.material = pixels
		view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		view.scale = Vector2(1.1, 1.1)
		root.add_child(view)
		view.show_stage(id)
		await process_frame
		var kinds: Array = StageView.layers(id).map(func(l: Dictionary) -> String: return l.file)
		var kids: Array = view.get_children()
		print("LAST %s: %d layers, %d nodes: %s" % [id, kinds.size(), kids.size(), kinds])
		for off: String in ["none", "far rain", "all rain", "mist", "rain and mist"]:
			var ms: Array = []
			for turn in 5:
				for t in 12:
					view.at_frame(260 + t)
					for i in mini(kids.size(), kinds.size()):
						var rain: bool = kinds[i].begins_with("weather")
						var hide: bool = (off == "far rain" and kinds[i] == "weather_far.png") or (off in ["all rain", "rain and mist"] and rain) or (off in ["mist", "rain and mist"] and kinds[i] == "mist.png")
						RenderingServer.canvas_item_set_visible(kids[i].get_canvas_item(), not hide)
					await process_frame
					var from := Time.get_ticks_usec()
					RenderingServer.force_draw(false)
					root.get_texture().get_image()
					if t >= 2:
						ms.append((Time.get_ticks_usec() - from) / 1000.0)
			ms.sort()
			print("LAST %s without %s: %.2f ms" % [id, off, ms[ms.size() / 2]])
		view.free()
	quit()
