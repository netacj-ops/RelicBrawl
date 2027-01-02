extends GutTest
## The Squire's gate: trained in fights of his own, he beats the level 9 CPU with the same fighter in at least 22 of 36 matches on
## seeds he never trained on, sides swapped each seed. All 36 are played, so the number in the log is the true one.
## A measuring script, not in the suite while it is not won: a file tests/view/test_*.gd that extends this one and calls _gate("knight")
## runs it. tests/view/test_squire.gd uses its fights.

const FIGHT := Bot.Mode.FIGHT
const MATCHES := 36
const NEEDED := 22
const SHOWN := 10    # fights of his player's, here the level 9 CPU,
const SPARRED := 220  # and his own against it, at most: he is trained at level 50


static func fight(who: String, seed_value: int) -> Sim:
	var sim := Sim.new(2, seed_value, 2, Tuning.from_file(), null, PackedStringArray([who, who]))
	sim.start_left = 0
	return sim


## One match: the Squire's seat won (1), lost (-1) or neither in 5 minutes (0). `plays`: he plays it himself, else the CPU does and he looks on.
static func play(q: Squire, seed_value: int, plays: bool, learns: bool) -> int:
	var sim := fight(q.fighter, seed_value)
	var seat: int = seed_value % 2
	for n in 5 * 60 * 60:
		if learns:
			q.learn(sim, seat, plays)
		if sim.winner() != -1:
			break
		var inputs := PackedInt32Array([0, 0])
		for i in 2:
			inputs[i] = q.think(sim, i) if plays and i == seat else Bot.think(sim, i, FIGHT, 9)
		sim.step(inputs)
	var w: int = sim.winner()
	return 0 if w < 0 or w > 1 else (1 if w == seat else -1)


static func trained(who: String, shown := SHOWN, sparred := SPARRED) -> Squire:
	var q := Squire.new(who)
	for n in shown:
		play(q, 5001 + n, false, true)
	var won := 0
	for n in sparred:
		if q.level() == Squire.MAX_LEVEL:
			break
		won += int(play(q, 6001 + n, true, true) == 1)
		if n % 20 == 19:
			print("  %s, sparring to %d: %d of the last 20 won, level %d" % [who, n + 1, won, q.level()])
			won = 0
	return q


func _gate(who: String) -> void:
	var q := Squire.from_data(JSON.parse_string(JSON.stringify(trained(who).to_data())))  # as he comes out of his file
	assert_not_null(q)
	if q == null:
		return
	var won := 0
	var drawn := 0
	for n in MATCHES:
		var r: int = play(q, 201 + n, true, false)
		won += int(r == 1)
		drawn += int(r == 0)
	print("GATE %s: won %d of %d, %d without a winner, level %d, %d bytes" % [who, won, MATCHES, drawn, q.level(), JSON.stringify(q.to_data()).length()])
	assert_gte(won, NEEDED, "%s: the Squire beat the level 9 CPU in %d of %d" % [who, won, MATCHES])
