extends GutTest
## The press buffer in Fighter._read (core/fighter_input.gd) was rewritten for speed: no calls in its loop, and no loop
## when nothing waits and nothing is held. It must leave the very same buffer as the old loop, written out here.


func _old(f: Fighter, buffer: int, prev: int, input: int, hitlag: int) -> int:
	var grow: int = 0 if hitlag > 0 else 1
	var out: int = buffer & Fighter.HOP_BOTH
	for slot in Fighter.BUFFERED:
		var age: int = (buffer >> (slot * 4)) & Fighter.NO_PRESS
		if InputFrame.pressed(input, prev, 1 << slot):
			age = 0
		elif age < Fighter.NO_PRESS:
			age += grow
		out |= f._held_age(age, InputFrame.held(input, 1 << slot)) << (slot * 4)
	return out


func test_the_buffer_is_read_as_the_old_loop_read_it() -> void:
	var f: Fighter = Sim.new(2, 1, 3, Tuning.new()).fighters[0]
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var wrong := 0
	var quiet := 0
	for k in 60000:
		var buffer: int = Fighter.BUFFER_EMPTY if k % 3 == 0 else dice.randi() & (Fighter.BUFFER_EMPTY | Fighter.HOP_BOTH)
		if k % 6 == 0:
			buffer |= Fighter.HOP_BOTH
		var input: int = InputFrame.NEUTRAL | (dice.randi() & (0x80 if k % 4 == 0 else 0xFF))
		var prev: int = InputFrame.NEUTRAL | (dice.randi() & 0xFF)
		var hitlag: int = dice.randi() % 2
		var want: int = _old(f, buffer, prev, input, hitlag)
		f.buffer = buffer
		f.prev_input = prev
		f.hitlag = hitlag
		f._read(input)
		wrong += int(f.buffer != want)
		quiet += int((buffer & Fighter.BUFFER_EMPTY) == Fighter.BUFFER_EMPTY and (input & Fighter.BUTTONS) == 0)
	assert_eq(wrong, 0, "of 60000 buffers, inputs and freezes")
	assert_gt(quiet, 3000, "the quiet case was among them")
