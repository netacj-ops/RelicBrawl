extends SceneTree
# one fight of the game itself without a picture, as fast as it goes: who wins with this seed
func _initialize() -> void:
	var main: Node = load("res://view/main.tscn").instantiate()
	main.match_over.connect(func(s: Dictionary) -> void:
		print("SEED %s winner %d frames %d" % [" ".join(OS.get_cmdline_user_args()), s.winner, s.frames])
		quit())
	root.add_child.call_deferred(main)
