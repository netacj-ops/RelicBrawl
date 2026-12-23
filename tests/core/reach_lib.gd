extends RefCounted
## Scratch: how far below and out the up special brings the Warchief home: pressed at rest, no jump left, the best of some sticks, then the stick held home.
const SUB := 256
const FAR := 200


static func put(id: String, side: int) -> Array:
	var sim := Sim.new(2, 1, 99, Tuning.from_file(), null, PackedStringArray(["chief", "gladiator"]), id)
	sim.start_left = 0
	for f: Fighter in sim.fighters:
		f.spawn(0, 0)
		f.x = (sim.stage.floor_left + sim.stage.floor_right) / 2
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = Fighter.State.IDLE
	var me: Fighter = sim.fighters[0]
	me.facing = sim.stage.ledge_side(side)
	me.ground = -1
	me.state = Fighter.State.AIR
	me.jumps_left = 0
	return [sim, sim.save_state()]


static func home(s: Array, side: int, out: int, down: int, sticks: Array) -> bool:
	var sim: Sim = s[0]
	var way: int = sim.stage.ledge_side(side)
	for stick: Vector2i in sticks:
		sim.load_state(s[1])
		var f: Fighter = sim.fighters[0]
		f.x = sim.stage.ledge_x(side) - way * out * SUB
		f.y = sim.stage.floor_y + down * SUB
		sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SPECIAL, 0, -127), InputFrame.NEUTRAL]))
		for k in 260:
			var held: Vector2i = stick if k < 30 else Vector2i(127, 0)
			sim.step(PackedInt32Array([InputFrame.pack(0, held.x * way, held.y), InputFrame.NEUTRAL]))
			if f.lives < 99:  # first: the plate he comes back on is ground too
				break
			if f.state == Fighter.State.LEDGE_HANG or f.ground >= 0:
				return true
			if (f.state == Fighter.State.HELPLESS and f.vy > 0 and f.y > sim.stage.floor_y + 70 * SUB):
				break
	return false


static func run(sticks: Array) -> void:
	for id: String in Stage.DECKS:
		for side in (2 if id == "colosseum" else 1):
			var s := put(id, side)
			var st: Stage = s[0].stage
			var edge := PackedStringArray()
			for down: int in [-60, -30, 0, 30, 60, 90, 120]:
				var out: int = FAR
				while out > 0 and not home(s, side, out, down, sticks):
					out -= 10
				edge.append("%d:%d" % [down, out])
			var deep := PackedStringArray()
			for out: int in [10, 30, 50, 70, 90, 110]:
				var low: int = 125
				while low >= 0 and not home(s, side, out, low, sticks):
					low -= 5
				deep.append("%d:%d" % [out, low])
			print("REACH %s side %d (blast %d below, %d out) out by below [%s] below by out [%s]" % [id, side,
				(st.blast_bottom - st.floor_y) / SUB, (st.floor_left - st.blast_left) / SUB, " ".join(edge), " ".join(deep)])
