extends "res://tools/art/ui/record_duel.gd"


func _finalize() -> void:
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	for file: String in DirAccess.get_files_at("res://build"):
		if file.begins_with("duel_"):
			DirAccess.copy_absolute("res://build/" + file, "res://_film/out/stills/" + file)
