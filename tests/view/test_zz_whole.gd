extends GutTest
## Not for the game: why the CPU's Ronin comes to no full charge.
const S := Fighter.State
const SUB := Fighter.SUB


func test_why() -> void:
	var c := {}
	var add := func(k: String) -> void: c[k] = c.get(k, 0) + 1
	var ends := []
	for m in 60:
		var foe: String = ["gladiator", "knight", "medjay", "chief", "huscarl", "monk", "shinobi"][m % 7]
		var sim := Sim.new(2, m + 1, 2, Tuning.from_file(), null, PackedStringArray(["ronin", foe]), ["", "fjord", "swamp", "colosseum"][m % 4])
		var f: Fighter = sim.fighters[0]
		var t: Fighter = sim.fighters[1]
		var done := -1
		var was := ""
		for n in 9000:
			if sim.winner() != -1:
				break
			var name: String = f._moves.names[f.move] if f.state == S.SPECIAL else ""
			if name in ["nspecial", "sspecial"] and f.state_frame <= f._now().hold_at + 1:
				done = f.state_frame + f.charge
				was = name
			elif done >= 0:
				var why := "hit" if f.state != S.SPECIAL else ("full" if name.ends_with("_full") else ("comes" if Bot._threat(sim, 0, 0) >= 0 or Bot._shot_comes(sim, 0, 0) else "gap"))
				ends.append("%s %s@%d gap%d dy%d t%d" % [was, why, done, absi(t.x - f.x) / SUB, (t.y - f.y) / SUB, t.state])
				done = -1
			var st: Stage = sim.stage
			var out: int = maxi(st.floor_left - t.x, t.x - st.floor_right) / SUB
			if out >= 25 and t.state != S.RESPAWN and t.state != S.OUT:
				add.call("off")
				if f.ground < 0:
					add.call("off: he in the air")
				elif not f.state in Bot.ACT_STATES:
					add.call("off: he busy %d" % f.state)
				else:
					var w: int = Bot._whole(sim, 0, t, 0)
					add.call("off: free, whole %d" % w)
					if w < 0:
						var way: int = signi(t.x - f.x)
						var room: int = (st.floor_right - f.x if way > 0 else f.x - st.floor_left) / SUB
						add.call("off: free, room %d" % (room / 50 * 50))
			if t.state in Bot.BROKEN:
				add.call("broken %d, whole %d" % [t.state, Bot._whole(sim, 0, t, 0)])
			sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT, 9), Bot.think(sim, 1, Bot.Mode.FIGHT, 9)]))
	print("WHY ", JSON.stringify(c))
	for e: String in ends:
		print("END ", e)
	assert_true(true)
