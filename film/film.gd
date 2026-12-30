extends SceneTree
func _init() -> void:
	var home: String = ProjectSettings.globalize_path("res://")
	DirAccess.make_dir_recursive_absolute(home + "_film/out/stills")
	for level: int in [3, 19, 22]:
		var f := FileAccess.open("res://override.cfg", FileAccess.WRITE)
		f.store_string("[compression]\nformats/zstd/compression_level=%d\n" % level)
		f.close()
		var said: Array = []
		var t: int = Time.get_ticks_msec()
		OS.execute(OS.get_executable_path(), ["--headless", "--path", home, "-s", "tools/art/atlas/drawings.gd"], said, true)
		print("ZST level %d, %.0f s: %s" % [level, (Time.get_ticks_msec() - t) / 1000.0, " ".join(Array(String(said[0]).split("\n")).filter(func(l: String) -> bool: return l.contains(" MB")))])
		for w in ["jaguar", "chief"]:
			var d := Drawings.of(w)
			var ms := 0.0
			var most := 0.0
			for k: String in d._where:
				var p: PackedStringArray = k.split("|")
				var from := Time.get_ticks_usec()
				d.picture(p[0], Rect2i(int(p[1]), int(p[2]), int(p[3]), int(p[4])))
				ms += (Time.get_ticks_usec() - from) / 1000.0
				most = maxf(most, (Time.get_ticks_usec() - from) / 1000.0)
			print("ZST level %d %s: %.3f ms each, dearest %.2f" % [level, w, ms / d._where.size(), most])
	quit()
