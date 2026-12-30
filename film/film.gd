extends SceneTree
# Prints the import file Godot made for a new picture.
func _init() -> void:
	for l in FileAccess.get_file_as_string("res://art/fx/knight/fire.png.import").split("\n"):
		print("IMP|", l)
	quit()
