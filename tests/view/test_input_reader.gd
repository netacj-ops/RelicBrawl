extends GutTest
## Gamepad seats (view/input_reader.gd): a pad joins with a button press and keeps its seat through hot-plugs.


func before_each() -> void:
	InputReader.seats.fill(-1)
	InputReader.keys_used.fill(false)  # no keyboard used: a pad takes the lowest free seat (InputReader.free_seat)
	InputReader.keyboard_2 = false


func after_all() -> void:
	InputReader.seats.fill(-1)


func test_pads_take_the_lowest_free_seat_once() -> void:
	assert_eq(InputReader.join(7), 0, "the first pad to press a button is player 1, whatever its device number")
	assert_eq(InputReader.join(2), 1)
	assert_eq(InputReader.join(7), -1, "a seated pad does not join again")
	assert_true(InputReader.has_pad(0) and InputReader.has_pad(1) and not InputReader.has_pad(2))
	assert_eq(InputReader.device_name(1), "keys 2 + pad 2")
	assert_eq(InputReader.device_name(2), "none")


func test_unplugging_one_pad_moves_nobody_else() -> void:
	for d in [0, 1, 2]:
		InputReader.join(d)
	InputReader._attack[3] = [2, true]  # player 2's pad held Attack (light attack's memory: slot seat * 2 + 1)
	assert_eq(InputReader.leave(1), 1)
	assert_eq(InputReader.leave(1), -1)
	assert_false(InputReader._attack.has(3), "its light-attack memory went with it: the next pad there starts fresh")
	assert_eq(InputReader.seats, [0, -1, 2, -1] as Array[int], "players 1 and 3 keep their pads")
	assert_eq(InputReader.join(5), 1, "the pad that comes back takes the free seat")


func test_a_fifth_pad_gets_no_seat() -> void:
	for d in 4:
		InputReader.join(d)
	assert_eq(InputReader.join(4), -1)


func test_no_pad_reads_as_keys_or_neutral() -> void:
	assert_eq(InputReader.read(3), InputFrame.NEUTRAL, "players 3 and 4 have no keyboard")
