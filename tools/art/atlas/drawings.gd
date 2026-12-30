extends SceneTree
## Packs every fighter's drawings for an export (view/drawings.gd): godot --headless --path . -s tools/art/atlas/drawings.gd


func _init() -> void:
	for who in DirAccess.get_directories_at("res://art/frames"):
		var path := Drawings.FILE % [who, who]
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		if FileAccess.file_exists(FramePlayer.PATH % [who, who + ".json"]):
			FramePlayer.pack(who)
			print("%s %.1f MB" % [who, FileAccess.get_file_as_bytes(path).size() / 1048576.0] if FileAccess.file_exists(path) else who + ": strips, left as they are")
	quit()
