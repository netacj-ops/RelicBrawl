extends GutTest
## Not for the game: computer against computer, with and without the armour, the same seeds. One line of JSON a match.
const PAIRS := [["knight", "huscarl"], ["huscarl", "chief"], ["gladiator", "shinobi"]]


func test_duels() -> void:
	for pair: Array in PAIRS:
		for stage: String in ["swamp", "colosseum"]:
			for seat in 2:
				for sd in 4:
					for with: bool in [false, true]:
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
	for t in 25200:
		var was := [sim.fighters[0].percent, sim.fighters[1].percent]
		sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT, 9), Bot.think(sim, 1, Bot.Mode.FIGHT, 9)]))
		n = t + 1
		for i in 2:
			dealt[1 - i] += maxi(sim.fighters[i].percent - was[i], 0) / 100
		for e: Dictionary in sim.events:
			if e.type == "hit" and int(e.get("kb", -1)) == 0 and _in_armour(sim.fighters[int(e.target)]):
				held[int(e.target)] += 1
			if e.type == "ko":
				kos[1 - int(e.player)] += 1
		if sim.winner() != -1:
			break
	var lost := [sim.fighters[0].lives, sim.fighters[1].lives]
	print("DUEL ", JSON.stringify({"who": who, "stage": stage, "seed": sd, "with": with, "win": sim.winner(), "ticks": n, "kos": kos, "lives": lost,
			"pct": [sim.fighters[0].percent, sim.fighters[1].percent], "dealt": dealt, "held": held}))
