extends GutTest
## Not for the game: computer against computer, all eight against each other. One line of JSON a match.
const PAIRS := [["ronin", "celtic_champion"]]


func test_duels() -> void:
	for pair: Array in PAIRS:
		for stage: String in ["swamp", "colosseum"]:
			for seat in 2:
				for sd in 5:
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
	var held := [0, 0]  # blows his armour took
	var dealt := [0, 0]
	var n := 0
	var last := ["", ""]
	var hurt := [0, 0]  # the tick of the last blow or throw he took
	var own := ["", ""]  # the last move he did
	var ends := []
	var from: Array = [null, null]  # him, as his stun ended off the stage
	var stun := [0, 0]
	#  # each KO: by whom (-1 himself), his last hit, the percent of the one who fell
	for t in 25200:
		for i in 2:
			var m: int = sim.fighters[i].move
			if m >= 0 and m < sim.fighters[i]._moves.names.size():
				own[i] = sim.fighters[i]._moves.names[m]
		var was := [sim.fighters[0].percent, sim.fighters[1].percent]
		sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT, 9), Bot.think(sim, 1, Bot.Mode.FIGHT, 9)]))
		n = t + 1
		for i in 2:
			var g: Fighter = sim.fighters[i]
			if stun[i] > 0 and g.stun == 0 and g.ground < 0 and (g.x < sim.stage.floor_left or g.x > sim.stage.floor_right):
				from[i] = Bot._copy(g)
			elif g.stun > 0 or g.ground >= 0 or g.state == Fighter.State.LEDGE_HANG:
				from[i] = null
			stun[i] = g.stun
		for i in 2:
			dealt[1 - i] += maxi(sim.fighters[i].percent - was[i], 0) / 100
		for e: Dictionary in sim.events:
			if e.type == "hit" and int(e.get("kb", -1)) == 0 and _in_armour(sim.fighters[int(e.target)]):
				held[int(e.target)] += 1
			if e.type == "hit":
				var a: Fighter = sim.fighters[int(e.attacker)]
				last[int(e.target)] = a._moves.names[int(e.move)] if int(e.move) >= 0 and int(e.move) < a._moves.names.size() else str(e.move)
			if e.type in ["hit", "throw"]:
				hurt[int(e.target)] = t
			if e.type == "throw":
				last[int(e.target)] = "throw_%s" % e.dir
			if e.type == "ko":
				var g: Fighter = from[int(e.player)]
				if str(e.line) == "3" and g != null:
					var out: int = maxi(sim.stage.floor_left - g.x, g.x - sim.stage.floor_right) / 256
					print("WAY ", JSON.stringify({"who": who[int(e.player)], "out": out, "under": (g.y - sim.stage.floor_y) / 256, "vx": g.vx, "vy": g.vy, "kb": g.kb_speed, "jumps": g.jumps_left, "used": g.air_used, "way": _way(g, sim.stage), "own": own[int(e.player)], "last": last[int(e.player)]}))
				from[int(e.player)] = null
				ends.append([int(e.attacker), last[int(e.player)], was[int(e.player)], int(e.player), str(e.line), t, t - hurt[int(e.player)], own[int(e.player)]])
				last[int(e.player)] = ""
				kos[1 - int(e.player)] += 1
		if sim.winner() != -1:
			break
	var lost := [sim.fighters[0].lives, sim.fighters[1].lives]
	print("DUEL ", JSON.stringify({"who": who, "stage": stage, "seed": sd, "with": with, "win": sim.winner(), "ticks": n, "kos": kos, "lives": lost,
			"pct": [sim.fighters[0].percent, sim.fighters[1].percent], "dealt": dealt, "held": held, "ends": ends}))

## The first plan of many that brings him home from where his stun ended, "" if none does.
func _way(f0: Fighter, st: Stage) -> String:
	var home: int = 1 if f0.x < 240 * 256 else -1
	var ups := [[60 * home, -127], [0, -127], [127 * home, -60], [20 * home, -127]]
	for kind in 6:  # 0 to 3: the climb, 4 the side special, 5 no special but the dodge
		for wait in ([0] if f0.jumps_left == 0 else [0, 4, 8, 14, 20, 28, 36, 46]):
			for more in [0, 4, 8, 12, 16, 20, 26, 32, 38, 46, 54, 62]:
				var f: Fighter = Bot._copy(f0)
				var jumped := f.jumps_left == 0
				var did := false
				for k in 230:
					var inp := InputFrame.pack(0, 127 * home, 0)
					if not jumped and k >= wait and k % 2 == 0:
						inp = InputFrame.pack(InputFrame.JUMP, 127 * home, 0)
						jumped = true
					elif jumped and not did and k >= wait + more + 2 and k % 2 == 0:
						did = true
						if kind < 4:
							inp = InputFrame.pack(InputFrame.SPECIAL, ups[kind][0], ups[kind][1])
						elif kind == 4:
							inp = InputFrame.pack(InputFrame.SPECIAL, 127 * home, 0)
						else:
							inp = InputFrame.pack(InputFrame.SHIELD, 90 * home, -90)
					elif did and kind == 4 and f.state == Fighter.State.SPECIAL:
						inp = InputFrame.pack(InputFrame.SPECIAL, 127 * home, 0)
					f.step(inp, st)
					if f.state == Fighter.State.LEDGE_HANG or f.ground >= 0:
						return "%d after %d and %d" % [kind, wait, more]
					if f.y > st.blast_bottom:
						break
	return ""
