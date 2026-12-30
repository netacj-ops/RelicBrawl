extends SceneTree


func _init() -> void:
	for who: String in ["knight", "medjay", "monk", "huscarl"]:
		load("res://view/frame_player.gd").pack(who)
		print("PACKED ", who)
	quit()
