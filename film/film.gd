extends SceneTree
## No film: CPU level 9 against CPU level 9, Blackbeard against every fighter on the roster, sides swapped each seed. Printed: wins, falls by hits of his, the moves that hit.
const MATCHES := 10

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var all := Array(Sim.fighter_list()).filter(func(w: String) -> bool: return w != "pirate")
	for who: String in all:
		_one(who)
	print("BOTS done")
	quit()

func _one(who: String) -> void:
	var won := 0
	var lost := 0
	var none := 0
	var dealt := 0
	var took := 0
	var frames := 0
	var used := {}
	for s in MATCHES:
		var me: int = s % 2
		var names := PackedStringArray([who, who])
		names[me] = "pirate"
		var sim := Sim.new(2, 700 + s, 2, Tuning.new(), null, names, "")
		var had := [0, 0]
		for n in 4 * 60 * 60:
			if sim.winner() != -1:
				break
			sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT, 9), Bot.think(sim, 1, Bot.Mode.FIGHT, 9)]))
			frames += 1
			for i in 2:
				var up: int = sim.fighters[i].percent - had[i]
				if up > 0:
					if i == me:
						took += up
					else:
						dealt += up
						var f: Fighter = sim.fighters[me]
						var name: String = f._moves.names[f.move] if f.attacking() and f.move >= 0 else "thrown or loose"
						used[name] = used.get(name, 0) + up
				had[i] = sim.fighters[i].percent
		var w: int = sim.winner()
		won += int(w == me)
		lost += int(w == 1 - me)
		none += int(w != 0 and w != 1)
	var top := used.keys()
	top.sort_custom(func(a: String, b: String) -> bool: return used[a] > used[b])
	print("BOTS v %s: won %d lost %d none %d, dealt %d took %d, %d s a match; %s" % [who, won, lost, none, dealt / 1000, took / 1000, frames / 60 / MATCHES,
			", ".join(top.map(func(k: String) -> String: return "%s %d" % [k, used[k] / 1000]))])
