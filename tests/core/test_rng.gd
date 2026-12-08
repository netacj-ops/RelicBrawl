extends GutTest


func test_same_seed_same_sequence() -> void:
	var a := Rng.new(42)
	var b := Rng.new(42)
	for i in 1000:
		assert_eq(a.next_u32(), b.next_u32())


func test_values_stay_32_bit_and_nonzero() -> void:
	var r := Rng.new(0)  # 0 must be remapped, xorshift would stick at 0
	for i in 10000:
		var v: int = r.next_u32()
		assert_true(v > 0 and v <= 0xFFFFFFFF, "value %d out of range" % v)


func test_restoring_state_repeats_the_sequence() -> void:
	var r := Rng.new(7)
	for i in 50:
		r.next_u32()
	var saved: int = r.state
	var first: Array[int] = []
	for i in 20:
		first.append(r.next_u32())
	r.state = saved
	for i in 20:
		assert_eq(r.next_u32(), first[i])


func test_range_int_bounds_and_spread() -> void:
	var r := Rng.new(99)
	var counts: Array[int] = [0, 0, 0, 0, 0, 0]
	for i in 60000:
		var v: int = r.range_int(1, 6)
		assert_between(v, 1, 6)
		counts[v - 1] += 1
	for c in counts:
		assert_between(c, 9000, 11000, "a die face is badly skewed")


func test_known_first_value() -> void:
	# Pins the algorithm: if this changes, every saved seed and replay breaks.
	assert_eq(Rng.new(1).next_u32(), 270369)
