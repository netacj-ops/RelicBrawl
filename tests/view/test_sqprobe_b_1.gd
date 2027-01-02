extends GutTest
const Gate := preload("res://tests/view/squire_gate.gd")


func test_g() -> void:
	Squire.k_sharp = false
	Squire.k_half = false
	var q: Squire = Squire.from_data(JSON.parse_string(JSON.stringify(Gate.trained("knight").to_data())))
	var won := 0
	for n in 120:
		won += int(Gate.play(q, 301 + n, true, false) == 1)
	print("PROBE b knight %d of 120" % won)
	Squire.k_sharp = false
	Squire.k_half = false
	assert_true(true)
