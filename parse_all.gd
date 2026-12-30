extends SceneTree
# Loads every script of the game, its tests and tools once: Godot prints each one it cannot read.
func _process(_d: float) -> bool:
	var n := 0
	var dirs := ["res://core", "res://net", "res://view", "res://tests", "res://tools"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(d):
			dirs.append(d + "/" + sub)
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				n += 1
				if load(d + "/" + f) == null:
					print("PARSE cannot load %s/%s" % [d, f])
	print("PARSE read %d scripts" % n)
	return true
