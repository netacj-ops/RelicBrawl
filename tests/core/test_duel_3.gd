extends GutTest
## Not for the game: computer against computer, all eight against each other. One line of JSON a match.
const PAIRS := [["ronin", "huscarl"]]


func test_duels() -> void:
	for pair: Array in PAIRS:
		for stage: String in ["swamp", "colosseum"]:
			for seat in 2:
				for sd in 8:
					for with: bool in [true]:
						_play(PackedStringArray(pair if seat == 0 else [pair[1], pair[0]]), stage, 1000 * sd + 11, with)
	assert_true(true)


func _in_armour(f: Fighter) -> bool:
	var mv: Moves.Move = f._moves.get_move(f.move) if f.clanks() else null
	return mv != null and mv.armour_from >= 0 and f.state_frame >= mv.armour_from and f.state_frame <= mv.armour_to


func _play(who: PackedStringArray, stage: String, sd: int, with: bool) -> void:
	var sim := Sim.new(2, sd, 3, Tuning.from_file(), null, who, stage)
	if not with:
		for f: Fighter in sim.fighters:
			for id in f._moves.names.size():
				var mv: Moves.Move = f._moves.get_move(id)
				if mv != null:
					mv.armour_from = -1
					mv.armour_to = -1
	var kos := [0, 0]
	var trail := []
	var held := [0, 0]  # blows his armour took
	var dealt := [0, 0]
	var n := 0
	var last := ["", ""]
	var hurt := [0, 0]  # the tick of the last blow or throw he took
	var own := ["", ""]  # the last move he did
	var did := [{}, {}]  # what each move of his did
	var ends := []  # each KO: by whom (-1 himself), his last hit, the percent of the one who fell
	for t in 25200:
		for i in 2:
			var m: int = sim.fighters[i].move
			if m >= 0 and m < sim.fighters[i]._moves.names.size():
				own[i] = sim.fighters[i]._moves.names[m]
		var was := [sim.fighters[0].percent, sim.fighters[1].percent]
		sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT, 9), Bot.think(sim, 1, Bot.Mode.FIGHT, 9)]))
		n = t + 1
		var me: int = who.find("ronin")
		var z: Fighter = sim.fighters[me]
		var o: Fighter = sim.fighters[1 - me]
		trail.append("%d s%d.%d %s c%d (%d,%d) v(%d,%d) j%d u%d foe s%d (%d,%d)" % [t, z.state, z.state_frame, own[me], z.charge, z.x / 256, (z.y - sim.stage.floor_y) / 256, z.vx, z.vy, z.jumps_left, z.air_used, o.state, o.x / 256, (o.y - sim.stage.floor_y) / 256])
		if trail.size() > 130:
			trail.pop_front()
		for i in 2:
			dealt[1 - i] += maxi(sim.fighters[i].percent - was[i], 0) / 100
		for e: Dictionary in sim.events:
			if e.type == "hit" and int(e.get("kb", -1)) == 0 and _in_armour(sim.fighters[int(e.target)]):
				held[int(e.target)] += 1
			if e.type == "hit":
				var by: int = int(e.attacker)
				var mid: int = int(e.move)
				var nm = sim.fighters[by]._moves.names
				var key: String = str(nm[mid]) if mid >= 0 and mid < nm.size() else str(mid)
				did[by][key] = int(did[by].get(key, 0)) + int(e.damage)
				var a: Fighter = sim.fighters[int(e.attacker)]
				last[int(e.target)] = a._moves.names[int(e.move)] if int(e.move) >= 0 and int(e.move) < a._moves.names.size() else str(e.move)
			if e.type in ["hit", "throw"]:
				hurt[int(e.target)] = t
			if e.type == "throw":
				last[int(e.target)] = "throw_%s" % e.dir
			if e.type == "ko":
				ends.append([int(e.attacker), last[int(e.player)], was[int(e.player)], int(e.player), str(e.line), t, t - hurt[int(e.player)], own[int(e.player)]])
				if int(e.player) == me and t - hurt[me] > 90:
					print("FALL ", who, " ", stage, " ", sd, " floor ", sim.stage.floor_left / 256, "-", sim.stage.floor_right / 256)
					for k in trail.size():
						if k % 3 == 0:
							print("FALL ", trail[k])
				last[int(e.player)] = ""
				kos[1 - int(e.player)] += 1
		if sim.winner() != -1:
			break
	var lost := [sim.fighters[0].lives, sim.fighters[1].lives]
	print("DUEL ", JSON.stringify({"who": who, "stage": stage, "seed": sd, "with": with, "win": sim.winner(), "ticks": n, "kos": kos, "lives": lost,
			"pct": [sim.fighters[0].percent, sim.fighters[1].percent], "dealt": dealt, "held": held, "did": did, "ends": ends}))
