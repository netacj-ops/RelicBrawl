extends SceneTree
## Sample S0: the F1 box overlay on the live game, a Ronin against a Gladiator (both CPUs), as PNG frames.
## Not headless (it draws); through the slot script:
##   godot --path . --write-movie <folder>/s0.png --fixed-fps 60 --quit-after 900 -s res://tools/art/boxes/s0_capture.gd -- cpu=1,2 overlay=1 stage=swamp
## main.gd has no command-line word for who fights, so this sets the picks before the game starts.


func _initialize() -> void:
	var main: Node = (load("res://view/main.tscn") as PackedScene).instantiate()
	main.picks = PackedStringArray(["ronin", "gladiator", "ronin", "gladiator"])
	root.add_child(main)
