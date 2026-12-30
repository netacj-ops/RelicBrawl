extends GutTest
## Temporary: what the frames of a finishing blow cost in the script.
func _us(f: Callable) -> float:
	var t := Time.get_ticks_usec()
	f.call()
	return (Time.get_ticks_usec() - t) / 1000.0


func test_time() -> void:
	for who: String in ["huscarl", "pirate", "medjay", "knight"]:
		for again in 2:
			var names := PackedStringArray(["knight" if who != "knight" else "chief", who])
			var sim := Sim.new(2, 5, 1, Tuning.new(), null, names, "")
			if again == 0:
				FramePlayer.new(who).free()
				while FramePlayer.warm_next(who) or Finisher.warm_next(who):
					pass
			var fx := Effects.new()
			add_child_autofree(fx)
			fx.names = names
			fx.ground = "montsaintmichel"
			fx.stage = sim.stage
			fx.view = Effects.SCREEN
			var show := Finisher.new()
			show.fx = fx
			add_child_autofree(show)
			var out := []
			out.append(["limits", _us(func() -> void: Finisher._limits(sim.fighters[0], names[0]))])
			sim.fighters[1].percent = 260000
			var state := sim.save_state()
			out.append(["flight", _us(func() -> void: Finisher.flight(sim, state, 1))])
			out.append(["state", _us(func() -> void: sim.save_state())])
			out.append(["light", _us(func() -> void: Lighting.of("montsaintmichel"))])
			out.append(["one new", _us(func() -> void: FramePlayer.new(who).free())])
			var node := FramePlayer.new(who)
			out.append(["one lit", _us(func() -> void: node.set_light(Lighting.of("montsaintmichel")))])
			node.free()
			show._blow = {who = 1, by = 0, f = 0, across = true, torn = false, above = false, power = 1.6, seed = 7, kb = 220.0, way = Vector2.from_angle(-0.6)}
			var dress := func(_i: int, n: FramePlayer) -> void:
				n.set_light(Lighting.of("montsaintmichel"))
				n.set_alt({})
			out.append(["begin", _us(func() -> void: show._begin(sim, 0, 0, dress))])
			show._show.at = Vector2(240, sim.stage.floor_y / 256.0 - 30.0)
			show._show.sure = true
			show._show.done = 1
			out.append(["cues", _us(func() -> void: show._cues(sim))])
			out.append(["part", _us(func() -> void: show._part(sim))])
			show._show.done = 2
			out.append(["fly", _us(func() -> void: show._fly(sim, 1.0))])
			out.append(["place", _us(func() -> void: show.place(sim))])
			await get_tree().process_frame
			out.append(["place 2", _us(func() -> void: show.place(sim))])
			for s: String in ["finish_cut", "finish_smack", "finish_poosh", "ko", "thump"]:
				out.append([s, _us(func() -> void: fx._play(s, 0.0, 1, Vector2(240, 135)))])
			gut.p("TIME %s %d: %s" % [who, again, out.map(func(o: Array) -> String: return "%s %.2f" % o)])
	assert_true(true)
