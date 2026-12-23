extends GutTest
## The gusts of view/stage_view.gd: no jump from one frame to the next, and the picture depends on the frame alone.


func test_the_wind_never_jumps() -> void:
	var last: Vector3 = StageView.gust(0)
	assert_eq(last, Vector3(0, 0, -1))
	var sum := 0.0
	for f in range(1, 6000):
		var now: Vector3 = StageView.gust(f)
		sum += (now.x + last.x) / 2.0
		if absf(now.x - last.x) > 0.02 or absf(now.y - sum) > 0.05 or now.x < 0.0 or now.x > 1.0:
			fail_test("frame %d: %s after %s, sum %.3f" % [f, now, last, sum])
			return
		last = now
	pass_test("even")


func test_a_frame_looks_the_same_however_it_was_reached() -> void:
	var a := StageView.new()
	var b := StageView.new()
	a.show_stage("quay")
	b.show_stage("quay")
	for f in 900:
		a.at_frame(f)
	b.at_frame(2000)
	b.at_frame(899)
	for k in a.get_child_count():
		var x := a.get_child(k) as StageView.Layer
		var y := b.get_child(k) as StageView.Layer
		assert_eq([x._shift, x.visible, x.modulate], [y._shift, y.visible, y.modulate])
		if x.visible:
			assert_eq(x._cell, y._cell)
	a.free()
	b.free()
