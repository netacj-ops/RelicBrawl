extends GutTest
const Lib := preload("res://tests/core/fuzz_lib.gd")


## Throwaway: one match of the later nine-fighter list on the base, with the base's own checker.
func test_shinobi_chief_gladiator_on_montsaintmichel() -> void:
	var tuning := Tuning.from_file()
	var moves := Moves.from_file()
	var who := PackedStringArray(["shinobi", "chief", "gladiator"])
	var sim := Sim.new(3, 47, 99, tuning, moves, who, "montsaintmichel")
	var gen = Lib.Gen.new(Lib.Mix.PRESSURE, 3, 47)
	var chk = Lib.Checker.new(sim, "montsaintmichel " + " v ".join(who))
	for f in 900:
		var ended: bool = sim.winner() != -1
		chk.before_step()
		sim.step(gen.next(sim))
		chk.after_step(ended)
	gut.p("OLD count %d hits %d" % [chk.count, chk.hits])
	gut.p(chk.report())
	assert_eq(chk.count, 0, chk.label)
