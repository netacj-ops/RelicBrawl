extends GutTest
## Not for the game: computer against computer. One line of JSON a match.
const FOE := "celtic_champion"
const ME := "immortal"


func test_duels() -> void:
	for stage: String in ["swamp", "colosseum"]:
		for seat in 2:
			for sd in 8:
				_play(PackedStringArray([ME, FOE] if seat == 0 else [FOE, ME]), stage, 1000 * sd + 11)
	assert_true(true)


func _play(who: PackedStringArray, stage: String, sd: int) -> void:
	var sim := Sim.new(2, sd, 3, Tuning.from_file(), null, who, stage)
	var me: int = who.find(ME)
	var kos := [0, 0]
	var dealt := [0, 0]
	var n := 0
	var last := ["", ""]
	var hurt := [0, 0]
	var out := [false, false]
	var guarded := 0
	var used := {}
	var hits := {}
	var did := {}
	var ends := []
	var was_move := -1
	var was_frame := 0
	for t in 25200:
		var was := [sim.fighters[0].percent, sim.fighters[1].percent]
		sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT, 9), Bot.think(sim, 1, Bot.Mode.FIGHT, 9)]))
		n = t + 1
		var f: Fighter = sim.fighters[me]
		var doing: int = f.move if f.state in [Fighter.State.ATTACK, Fighter.State.SPECIAL] else (900 + f.grab_kind if f.state == Fighter.State.GRAB else -1)
		if doing >= 0 and (doing != was_move or f.state_frame < was_frame):
			var nm: String = "grab" if doing >= 900 else str(f._moves.names[doing])
			used[nm] = int(used.get(nm, 0)) + 1
		was_move = doing
		was_frame = f.state_frame
		for i in 2:
			dealt[1 - i] += maxi(sim.fighters[i].percent - was[i], 0) / 100
		for e: Dictionary in sim.events:
			guarded += int(e.type == "unbroken")
			if e.type in ["hit", "throw"]:
				var v: Fighter = sim.fighters[int(e.target)]
				out[int(e.target)] = v.x < sim.stage.floor_left or v.x > sim.stage.floor_right
			if e.type == "hit":
				var by: int = Sim.striker(e)
				if by < 0 or by > 1:
					continue
				var names = sim.fighters[by]._moves.names
				var key: String = str(names[int(e.move)]) if int(e.move) >= 0 and int(e.move) < names.size() else str(e.move)
				last[int(e.target)] = key
				if by == me:
					hits[key] = int(hits.get(key, 0)) + 1
					did[key] = int(did.get(key, 0)) + int(e.damage)
			if e.type in ["hit", "throw"]:
				hurt[int(e.target)] = t
			if e.type == "throw":
				last[int(e.target)] = "throw_%s" % e.dir
			if e.type == "ko":
				var p: int = int(e.player)
				ends.append({"fell": who[p], "by": last[p], "pct": was[p] / 1000, "line": str(e.line), "since": t - hurt[p], "out": out[p]})
				last[p] = ""
				kos[1 - p] += 1
		if sim.winner() != -1:
			break
	print("DUEL ", JSON.stringify({"foe": FOE, "seat": me, "stage": stage, "seed": sd, "win": sim.winner() == me, "none": sim.winner() == -1, "ticks": n, "kos": kos[me], "lost": kos[1 - me],
			"dealt": dealt[me], "took": dealt[1 - me], "used": used, "hits": hits, "did": did, "guarded": guarded, "ends": ends}))
