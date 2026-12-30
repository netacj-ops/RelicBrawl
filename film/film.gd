extends SceneTree
## test_drawings with its own words, then every fighter's pack size.
func _init() -> void:
	var home: String = ProjectSettings.globalize_path("res://")
	DirAccess.make_dir_recursive_absolute(home + "_film/out/stills")
	for args: Array in [["-s", "addons/gut/gut_cmdln.gd", "-gtest=res://tests/view/test_drawings.gd", "-gexit"], ["-s", "tools/art/atlas/drawings.gd"]]:
		var said: Array = []
		var t: int = Time.get_ticks_msec()
		var code: int = OS.execute(OS.get_executable_path(), ["--headless", "--path", home] + args, said, true)
		for line: String in String(said[0]).split("\n"):
			if line.contains("shown,") or line.contains("strips") or line.contains(" MB") or line.contains("Failed") or line.contains("assing") or line.contains("sserts") or line.contains("ERROR"):
				print("EIGHT ", line)
		print("EIGHT ended %d in %.0f s" % [code, (Time.get_ticks_msec() - t) / 1000.0])
	quit()
