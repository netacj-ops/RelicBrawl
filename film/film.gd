extends SceneTree
## How long the beasts' grains take to make, before and now, and that they are the same.
func _init() -> void:
	_run()

func _run() -> void:
	var fx := Effects.new()
	root.add_child(fx)
	await process_frame
	var old: Script = load("res://_film/old.gd")
	old.set("stuffs", Beast.stuffs)
	old.set("gaits", Beast.gaits)
	for round in 3:
		var all := [0.0, 0.0]
		for who: String in ["lg_", "ip_", "im_"]:
			var took := [0.0, 0.0]
			var worst := 0.0
			var same := true
			Beast._of.clear()
			for id: String in fx.moving.spirits:
				if not id.begins_with(who):
					continue
				var how: Dictionary = fx.moving.spirits[id]
				var a := Time.get_ticks_usec()
				var one: ArrayMesh = old._build(how, true)
				var b := Time.get_ticks_usec()
				var two: ArrayMesh = Beast._build(how, true)
				var c := Time.get_ticks_usec()
				took[0] += (b - a) / 1000.0
				took[1] += (c - b) / 1000.0
				worst = maxf(worst, (c - b) / 1000.0)
				same = same and one.surface_get_arrays(0) == two.surface_get_arrays(0)
			all[0] += took[0]
			all[1] += took[1]
			print("GRAINS ", round, " ", who, " before ", took[0], " now ", took[1], " worst animal ", worst, " same ", same)
		print("GRAINS ", round, " all three before ", all[0], " now ", all[1])
	quit()
