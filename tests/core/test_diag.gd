extends GutTest
## Not for the game: from which % his two greatest blows finish a foe who fights his way home, and how he loses to three foes.
const S := Fighter.State


func test_push() -> void:
	for what: Array in [["nspecial", 0, [[44, 60], [42, 52], [40, 46], [38, 40], [36, 34]]], ["lion", 127, [[44, 64], [42, 54], [40, 46], [36, 40], [34, 34]]]]:
		for foe: String in ["pirate", "medjay", "celtic_champion", "ronin", "knight"]:
			for push: Array in what[2]:
				var line := []
				for side: int in [0, 1]:  # from the middle, 60 px before the edge
					var first := 999
					for pct in range(0, 160, 10):
						if _falls(foe, what[0], what[1], push, pct, side):
							first = pct
							break
					line.append(first)
				print("TR push ", what[0], " ", foe, " ", push, " middle/edge ", line)
	assert_true(true)


func _falls(foe: String, move: String, x: int, push: Array, pct: int, side: int) -> bool:
	var sim := Sim.new(2, 1, 2, Tuning.from_file(), null, PackedStringArray(["immortal", foe]), "colosseum")
	sim.start_left = 0
	var at: int = (sim.stage.floor_left + sim.stage.floor_right) / 2 if side == 0 else sim.stage.floor_right - 60 * Fighter.SUB
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = at + (i * 44 - 44) * Fighter.SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1 - 2 * i
		f.invuln = 0
	sim.fighters[1].percent = pct * 1000
	var mv: Moves.Move = sim.fighters[0]._moves.get_move(sim.fighters[0]._moves.names.find(move))
	for h: Moves.Hitbox in mv.hitboxes:
		if not h.tags.has("spirit") and h.held.y >= 45:
			h.bkb = push[0]
			h.kbg = push[1]
	var struck := false
	for n in 700:
		var press: int = InputFrame.pack(InputFrame.SPECIAL, x if n < 4 else 0, 0) if n < 150 and not struck else InputFrame.NEUTRAL
		sim.step(PackedInt32Array([press, Bot.think(sim, 1, Bot.Mode.FIGHT, 9) if struck else InputFrame.NEUTRAL]))
		struck = struck or sim.events.any(func(e: Dictionary) -> bool: return e.type == "hit" and e.attacker == 0)
		if sim.fighters[1].lives < 2:
			return true
	return false


func _phase(f: Fighter) -> String:
	if f.state in [S.ATTACK, S.SPECIAL] and f.move >= 0:
		var mv: Moves.Move = f._moves.get_move(f.move)
		var last := 0
		for h: Moves.Hitbox in mv.hitboxes:
			last = maxi(last, h.last)
		return str(f._moves.names[f.move]) + ("+" if f.state_frame > last else "")
	return str(S.keys()[f.state])


func test_watch() -> void:
	for foe: String in ["medjay", "han_vanguard", "chief", "shinobi"]:
		var struck := {}
		var by := {}
		var time := {}
		var reach := {}
		for sd in 6:
			var sim := Sim.new(2, 1000 * sd + 11, 3, Tuning.from_file(), null, PackedStringArray(["immortal", foe]), "colosseum")
			var doing := ["", ""]
			var from := 0
			var hit := false
			for t in 15000:
				var f: Fighter = sim.fighters[0]
				var o: Fighter = sim.fighters[1]
				var was := _phase(f)
				var gap: int = absi(o.x - f.x) / Fighter.SUB
				sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT, 9), Bot.think(sim, 1, Bot.Mode.FIGHT, 9)]))
				time[was] = int(time.get(was, 0)) + 1
				for e: Dictionary in sim.events:
					if e.type != "hit":
						continue
					if Sim.striker(e) == 1:
						struck[was] = int(struck.get(was, 0)) + int(e.damage)
						var k := "%s@%d" % [o._moves.names[int(e.move)], gap / 15 * 15]
						by[k] = int(by.get(k, 0)) + int(e.damage)
					else:
						hit = true
				var name := _phase(f).trim_suffix("+")
				if name != doing[0]:
					if doing[0] != "":
						var r: Array = reach.get_or_add(doing[0], [0, 0, 0])
						r[0] += 1
						r[1] += int(hit)
						r[2] += from
					doing[0] = name if f.state in [S.ATTACK, S.SPECIAL] else ""
					from = absi(o.x - f.x) / Fighter.SUB
					hit = false
				if sim.winner() != -1:
					break
		for d: Array in [["struck while", struck], ["struck by", by], ["time", time]]:
			var keys: Array = d[1].keys()
			keys.sort_custom(func(a: String, b: String) -> bool: return d[1][a] > d[1][b])
			print("TM ", foe, " ", d[0], " ", keys.slice(0, 16).map(func(k: String) -> String: return "%s %d" % [k, d[1][k]]))
		print("TM ", foe, " his moves [used, hit, gap] ", reach.keys().map(func(k: String) -> String: return "%s %d %d %d" % [k, reach[k][0], reach[k][1], reach[k][2] / reach[k][0]]))
	assert_true(true)
