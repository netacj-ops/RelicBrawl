extends SceneTree


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	for file in ["test_web_perf", "test_menu", "test_packs"]:
		var out := []
		var f := FileAccess.open("res://%s.json" % file, FileAccess.WRITE)
		f.store_string(JSON.stringify({"tests": ["res://tests/view/%s.gd" % file], "should_exit": true, "log_level": 2}))
		f.close()
		OS.execute("bash", ["-c", "cd '%s'; timeout -s KILL 70 '%s' --headless --path . -s res://addons/gut/gut_cmdln.gd -gconfig=res://%s.json > /tmp/%s.txt 2>&1; echo code $?; grep -v '^$' /tmp/%s.txt | tail -25 | cut -c1-250" % [ProjectSettings.globalize_path("res://"), OS.get_executable_path(), file, file, file]], out, true)
		print("FILE ", file, "\n", out[0])
	quit()
