extends SceneTree
## Both cameras over the same CPU matches, in numbers: no picture.
const CAMS := {"v0": preload("res://_film/v0.gd"), "e": preload("res://_film/e.gd"), "f": preload("res://_film/f.gd"), "g": preload("res://_film/g.gd"), "h": preload("res://_film/h.gd"), "i": preload("res://_film/i.gd")}
var game: Node
const S := Fighter.State


func _initialize() -> void:
	DrawSize._slow = 9.0
	FighterSelect.levels.fill(9)
	_run()


static func edge(a: Rect2, b: Rect2) -> float:
	var d: Vector2 = (a.position - b.position).abs().max((a.end - b.end).abs())
	return maxf(d.x, d.y)


func _run() -> void:
	await process_frame
	var stats := {}
	for many: int in [2, 4]:
		for name: String in CAMS:
			stats["%d %s" % [many, name]] = {frames = 0, out = 0, longest = 0, spells = 0, hold_out = 0, jump = 0.0, jerk = 0.0, moved = 0.0, wide = 0.0, turns = 0, launched_out = 0, close = 0, px = 0.0, py = 0.0, pw = 0.0, body = 0, tx = 0, ty = 0}
		for seed_value in range(1, 7 if many == 2 else 4):
			var names := PackedStringArray([["knight", "medjay"], ["ronin", "huscarl"], ["chief", "monk"]][seed_value % 3])
			if many == 4:
				names = PackedStringArray(["knight", "medjay", "ronin", "huscarl"])
			var id: String = ["swamp", "fjord", "temple"][seed_value % 3]
			var sim := Sim.new(many, seed_value, 3, Tuning.new(), null, names, id)
			var cams := {}
			for name: String in CAMS:
				cams[name] = CAMS[name].new()
			var log := {}
			for name: String in cams:
				cams[name].span = StageView.span(id)
				cams[name].reset(sim)
				log[name] = {was = cams[name].view, step = Vector3.ZERO, spell = {}, zoom = 0, sx = 0, sy = 0}
			var line := ""
			for k in 5400:
				var inputs := PackedInt32Array()
				for i in many:
					inputs.append(Bot.think(sim, i, Bot.Mode.FIGHT))
				sim.step(inputs)
				if sim.winner() != -1:
					break
				for e in sim.events:
					if e.type == "ko":
						line += " ko%d@%d" % [e.player, sim.frame]
				for f in sim.fighters:
					if f.launched == 1 and f.state_frame == 1 and f.state == S.TUMBLE and f.kb_speed > 8 * Fighter.SUB:
						line += " L%d" % sim.frame
					if f.state == S.LEDGE_HANG and f.state_frame == 1:
						line += " H%d" % sim.frame
				for name: String in cams:
					var cam: RefCounted = cams[name]
					var l: Dictionary = log[name]
					var st: Dictionary = stats["%d %s" % [many, name]]
					cam.follow(sim)
					st.frames += 1
					st.wide += cam.view.size.x
					var j: float = edge(l.was, cam.view)
					st.jump = maxf(st.jump, j)
					st.moved += j
					var step := Vector3(cam.view.get_center().x - l.was.get_center().x, cam.view.get_center().y - l.was.get_center().y, cam.view.size.x - l.was.size.x)
					st.jerk += (step - l.step).length()
					l.step = step
					st.px += absf(step.x)
					st.py += absf(step.y)
					st.pw += absf(step.z)
					for a: Array in [["sx", "tx", step.x], ["sy", "ty", step.y]]:
						var s: int = int(signf(a[2])) if absf(a[2]) > 0.15 else 0
						if s != 0:
							if l[a[0]] != 0 and s != l[a[0]]:
								st[a[1]] += 1
							l[a[0]] = s
					l.was = cam.view
					var z: int = int(signf(step.z)) if absf(step.z) > 0.15 else 0
					if z != 0:
						if l.zoom != 0 and z != l.zoom:
							st.turns += 1
						l.zoom = z
					for i in many:
						var f: Fighter = sim.fighters[i]
						var body := Rect2(Vector2(f.x, f.y) / Fighter.SUB - Vector2(7, 40), Vector2(14, 40))
						var gone: bool = f.state in [S.OUT, S.RESPAWN] or cam.view.grow(0.2).encloses(body)
						if not gone and cam.span.encloses(body):
							st.body += 1
						var acts: bool = f.stun == 0 and f.hitlag == 0
						if not gone and not acts and cam.span.encloses(body):
							st.launched_out += 1
						if not f.state in [S.OUT, S.RESPAWN] and cam.span.encloses(body.grow(20.0)) and not cam.view.encloses(body.grow(20.0)):
							st.close += 1
						if not gone and acts:
							st.out += 1
							if cam.span.encloses(body):
								st.hold_out += 1
							l.spell[i] = int(l.spell.get(i, 0)) + 1
							if l.spell[i] == 1:
								st.spells += 1
							st.longest = maxi(st.longest, l.spell[i])
						else:
							l.spell[i] = 0
			print("MATCH %d players seed %d %s %s frames %d:%s" % [many, seed_value, id, names, sim.frame, line])
	for key: String in stats:
		var st: Dictionary = stats[key]
		var n: float = st.frames
		print("CAM %s: frames %d | can act and out %d (%d spells, longest %d; %d while the map would hold him) | launched and out %d (map would hold him) | under 20 px from the edge %d | largest edge move %.1f | mean move %.2f | mean change of motion %.3f | mean width %.0f | zoom turns %.1f a min" % [
			key, n, st.out, st.spells, st.longest, st.hold_out, st.launched_out, st.close, st.jump, st.moved / n, st.jerk / n, st.wide / n, st.turns * 3600.0 / n])
	for key: String in stats:
		var st: Dictionary = stats[key]
		var m: float = st.frames / 3600.0
		print("PATH %s: x %.0f y %.0f width %.0f px a min | turns x %.1f y %.1f width %.1f a min | body outside %d" % [key, st.px / m, st.py / m, st.pw / m, st.tx / m, st.ty / m, st.turns / m, st.body])
	print("ALL DONE")
	quit()


