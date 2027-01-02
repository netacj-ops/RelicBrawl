extends "res://tests/view/squire_gate.gd"


func test_probe() -> void:
	pass
	var q := trained("shinobi")
	var won := 0
	for n in 90:
		won += int(play(q, 301 + n, true, false) == 1)
	print("PROBE a shinobi: %d of 90, level %d" % [won, q.level()])
	assert_gt(won, 0)
