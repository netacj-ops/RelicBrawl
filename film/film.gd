extends SceneTree
## Looks for good moments: four headless games, each a share of the matches, no picture.
func _init() -> void:
	_run()
func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://_film/out/stills"))
	var a := OS.get_cmdline_user_args()
	var pids: Array[int] = []
	for i in 4:
		var log := ProjectSettings.globalize_path("res://_film/out/stills/scan%d.txt" % i)
		pids.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "res://_film/scan.gd", "--log-file", log.replace(".txt", ".log"), "--", "part=%d" % i, "out=" + log] + Array(a)))
	while pids.any(func(p: int) -> bool: return OS.is_process_running(p)):
		OS.delay_msec(1000)
		await process_frame
	quit()
