extends SceneTree


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	for file in ["test_web_perf", "test_menu", "test_packs"]:
		var out := []
		OS.execute("bash", ["-c", "cd '%s'; timeout -s KILL 100 '%s' --headless --path . -s res://addons/gut/gut_cmdln.gd -gtest=res://tests/view/%s.gd -gexit > /tmp/%s.txt 2>&1; echo code $?; grep -v '^$' /tmp/%s.txt | tail -25 | cut -c1-250" % [ProjectSettings.globalize_path("res://"), OS.get_executable_path(), file, file, file]], out, true)
		print("FILE ", file, "\n", out[0])
	quit()
