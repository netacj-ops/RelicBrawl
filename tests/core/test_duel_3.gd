extends GutTest
## Not for the game: computer against computer. One DUEL line a match as before, and one STATS line for the pair: what each used, how often it
## landed, the percent it gave, and what he was doing when he was hurt (move and phase, or his state).
const PAIRS := [["jaguar", "gladiator"]]
var use := [{}, {}]   # 0 the Jaguar, 1 the other: move -> [uses, landed, tenths of a %, px between them at the start, summed]
var fell := [[], []]  # each KO: [frames since his last hurt, state or move, percent]
var hurt := [{}, {}]  # "move:phase" or state -> [times, tenths of a %]


func test_duels() -> void:
	for pair: Array in PAIRS:
		for stage: String in ["swamp", "colosseum"]:
			for seat in 2:
				for sd in 8:
					_play(PackedStringArray(pair if seat == 0 else [pair[1], pair[0]]), stage, 1000 * sd + 11)
		print("STATS ", JSON.stringify({"who": pair, "use": use, "hurt": hurt, "fell": fell}))
	assert_true(true)


func _doing(f: Fighter) -> String:
	if f.attacking() and f.move >= 0:
		return f._moves.names[f.move]
	if f.state == Fighter.State.GRAB:
		return ["grab", "grab_dash", "grab_pivot"][clampi(f.grab_kind, 0, 2)]
	return "throw" if f.state in [Fighter.State.THROW, Fighter.State.GRAB_PUMMEL] else ""


func _where(f: Fighter) -> String:
	if not f.attacking() or f.move < 0:
		return String(Fighter.State.find_key(f.state)).to_lower()
	var mv: Moves.Move = f._moves.get_move(f.move)
	var first := 999
	for h: Moves.Hitbox in mv.hitboxes:
		first = mini(first, h.first)
	if mv.seize != Moves.NONE:
		first = mini(first, mv.seize.x)
	return f._moves.names[f.move] + (":start" if f.state_frame < first else (":end" if Bot._lag(f) > 0 else ":out"))


func _play(who: PackedStringArray, stage: String, sd: int) -> void:
	var sim := Sim.new(2, sd, 3, Tuning.from_file(), null, who, stage)
	var j := who.find("jaguar")
	var kos := [0, 0]
	var dealt := [0, 0]
	var n := 0
	var last := ["", ""]
	var since := [0, 0]
	var ends := []
	var now := [["", 0, false], ["", 0, false]]  # what he does, its frame, has it landed
	for t in 25200:
		var was := [sim.fighters[0].percent, sim.fighters[1].percent]
		var at := [_where(sim.fighters[0]), _where(sim.fighters[1])]
		sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT, 9), Bot.think(sim, 1, Bot.Mode.FIGHT, 9)]))
		n = t + 1
		for i in 2:
			var f: Fighter = sim.fighters[i]
			var what := _doing(f)
			var k := 0 if i == j else 1
			if what != "" and (what != now[i][0] or f.state_frame < now[i][1]):
				var u: Array = use[k].get_or_add(what, [0, 0, 0, 0])
				u[0] += 1
				u[3] += absi(f.x - sim.fighters[1 - i].x) / Fighter.SUB
				now[i][2] = false
			now[i][0] = what
			now[i][1] = f.state_frame
		for i in 2:
			var got: int = maxi(sim.fighters[i].percent - was[i], 0) / 100
			dealt[1 - i] += got
			since[i] += 1
			if got == 0:
				continue
			since[i] = 0
			var k := 0 if i == j else 1
			var h: Array = hurt[k].get_or_add(at[i], [0, 0])
			h[0] += 1
			h[1] += got
			var by: String = now[1 - i][0] if now[1 - i][0] != "" else "other"
			var u: Array = use[1 - k].get_or_add(by, [0, 0, 0, 0])
			u[2] += got
			if not now[1 - i][2]:
				u[1] += 1
				now[1 - i][2] = true
		for e: Dictionary in sim.events:
			if e.type == "hit":
				var a: Fighter = sim.fighters[int(e.attacker)]
				last[int(e.target)] = a._moves.names[int(e.move)] if int(e.move) >= 0 and int(e.move) < a._moves.names.size() else str(e.move)
			elif e.type == "throw":
				last[int(e.target)] = "throw"
			if e.type == "ko":
				fell[0 if int(e.player) == j else 1].append([since[int(e.player)], at_of(at, int(e.player)), was[int(e.player)] / 1000])
				ends.append([int(e.attacker), last[int(e.player)], was[int(e.player)], int(e.player)])
				kos[1 - int(e.player)] += 1
		if sim.winner() != -1:
			break
	print("DUEL ", JSON.stringify({"who": who, "stage": stage, "seed": sd, "with": true, "win": sim.winner(), "ticks": n, "kos": kos,
			"lives": [sim.fighters[0].lives, sim.fighters[1].lives], "pct": [sim.fighters[0].percent, sim.fighters[1].percent], "dealt": dealt, "held": [0, 0], "ends": ends}))


func at_of(at: Array, i: int) -> String:
	return at[i]
