extends SceneTree

func _initialize() -> void:
	await process_frame
	root.add_child((load("res://_film/shots.gd") as GDScript).new())
