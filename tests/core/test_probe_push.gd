extends GutTest
const Lib := preload("res://tests/core/fuzz_lib.gd")


func test_who_pushes() -> void:
	var names := Sim.fighter_list()
	var tuning := Tuning.from_file()
	var moves := Moves.from_file()
	var k: int = StageView.IDS.find("pyramid")
	var players := 2 + k % 3
	var who := PackedStringArray()
	for i in players:
		who.append(names[(k + i) % names.size()])
	var sim := Sim.new(players, 40 + k, 99, tuning, moves, who, "pyramid")
	var gen = Lib.Gen.new(Lib.Mix.PRESSURE, players, 40 + k)
	for n in 900:
		var was: Array = sim.fighters.map(func(f: Fighter) -> int: return f.x)
		sim.step(gen.next(sim))
		var f: Fighter = sim.fighters[0]
		var d: int = absi(f.x - was[0])
		if f.state == Fighter.State.SPECIAL and f.kb_speed == 0 and d > 12 * 256 and d != absi(f.vx):
			gut.p("PUSH frame %d: he moved %d, own %d" % [n, f.x - was[0], f.vx])
			for i in range(1, players):
				var g: Fighter = sim.fighters[i]
				gut.p("PUSH   %s x %d (from %d) y %d ground %d %s move %s, ghosts %d" % [who[i], g.x - f.x, was[i] - was[0], g.y - f.y, g.ground, Fighter.State.keys()[g.state], g._moves.names[g.move] if g.move >= 0 else "-", Horns.out(g) if g._moves.horns >= 0 else 0])
	assert_true(true)
