extends GutTest
const N := InputFrame.NEUTRAL
const SUB := Fighter.SUB


func test_trial() -> void:
	for by: Array in [["knight", "usmash"], ["knight", "utilt"], ["chief", "usmash"], ["chief", "utilt"]]:
		for foe: String in ["knight", "huscarl", "monk", "shinobi", "medjay", "jaguar", "chief", "celtic_champion"]:
			for way: int in [1, -1]:
				var row := []
				for d in range(16, 29, 2):
					var sim := Sim.new(2, 1, 99, null, null, PackedStringArray([by[0], foe]), "")
					sim.start_left = 0
					for i in 2:
						var f: Fighter = sim.fighters[i]
						f.spawn(0, 0)
						f.x = (240 + d * way * i) * SUB
						f.y = sim.stage.floor_y
						f.ground = 0
						f.vx = 0
						f.vy = 0
						f.state = Fighter.State.IDLE
						f.state_frame = 0
						f.facing = way if i == 0 else -way
						f.invuln = 0
					var id: int = Moves.id_of(by[1])
					sim.fighters[0]._start_attack(id, way)
					var got := []
					for t in 60:
						sim.step(PackedInt32Array([N, N]))
						for e in sim.events:
							if e.type == "hit" and e.attacker == 0:
								got.append(sim.fighters[0]._moves.get_move(id).hitboxes[e.n].damage)
					row.append("%d:%s" % [d, "+".join(got.map(func(x: int) -> String: return str(x))) if got else "-"])
				gut.p("TRIAL %s %s on %s way %d | %s" % [by[0], by[1], foe, way, " ".join(row)])
	pass_test("printed")
