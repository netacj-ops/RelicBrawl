extends GutTest
## Not for the game: from which % a held special, let go at full, or a smash knocks a Knight out from the stage's middle, him holding nothing.

func test_kills() -> void:
	var b := InputFrame.SPECIAL
	for row: Array in [["immortal", "nspecial", 0], ["immortal", "lion", 127], ["knight", "nspecial", 0], ["celtic_champion", "nspecial", 0], ["pirate", "nspecial", 0], ["ronin", "nspecial", 0], ["immortal", "fsmash", -1], ["knight", "fsmash", -1], ["immortal", "dspecial", -2], ["immortal", "tap", 0]]:
		var best := 999
		var most := 0
		for gap: int in [28, 40, 52, 64]:
			for pct in range(0, 200, 10):
				if pct >= best and most > 0:
					break
				var sim := Sim.new(2, 1, 2, Tuning.from_file(), null, PackedStringArray([row[0], "knight"]), "colosseum")
				sim.start_left = 0
				var mid: int = (sim.stage.floor_left + sim.stage.floor_right) / 2
				for i in 2:
					var f: Fighter = sim.fighters[i]
					f.spawn(0, 0)
					f.x = mid + (i * gap - gap / 2) * Fighter.SUB
					f.y = sim.stage.floor_y
					f.ground = 0
					f.state = Fighter.State.IDLE
					f.facing = 1 - 2 * i
					f.invuln = 0
				sim.fighters[1].percent = pct * 1000
				for n in 420:
					var press := InputFrame.NEUTRAL
					if row[2] == -1:
						press = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT) if n < 2 else press
					elif row[2] == -2:
						press = InputFrame.pack(b, 0, 127) if n < 2 else press
					elif n < (2 if row[1] == "tap" else 150):
						press = InputFrame.pack(b, row[2] if n < 4 else 0, 0)
					sim.step(PackedInt32Array([press, InputFrame.NEUTRAL]))
					for e: Dictionary in sim.events:
						if e.type == "hit" and e.attacker == 0:
							most = maxi(most, int(e.damage))
					if sim.fighters[1].lives < 2:
						best = mini(best, pct)
						break
		print("KILL ", row[0], " ", row[1], " from ", best, " %, most ", most)
	assert_true(true)
