extends GutTest
## Not for the game: how far each fighter gets home, and how the Knight misses the stage.
const S := Fighter.State
const SUB := Fighter.SUB
const ALL := ["knight", "huscarl", "chief", "celtic_champion", "monk", "shinobi", "medjay", "jaguar"]


func _out(f: Fighter, st: Stage) -> int:
	return maxi(st.floor_left - f.x, f.x - st.floor_right) / SUB


## From `out` px past the edge and `under` px below the floor, falling at `vy`: does the CPU get home?
func _home(who: String, out: int, under: int, jumps: int) -> String:
	var sim := Sim.new(2, 11, 3, Tuning.from_file(), null, PackedStringArray([who, "knight"]), "colosseum")
	for t in 200:
		sim.step(PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL]))
	var f: Fighter = sim.fighters[0]
	var st: Stage = sim.stage
	f.x = st.floor_right + out * SUB
	f.y = st.floor_y + under * SUB
	f.ground = -1
	f.state = S.AIR
	f.state_frame = 0
	f.facing = -1
	f.vx = 0
	f.vy = f._t.fall_max
	f.jumps_left = jumps
	var top: int = f.y
	var far: int = f.x
	var used := ""
	for t in 400:
		sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT, 9), InputFrame.NEUTRAL]))
		if f.state == S.SPECIAL and used == "":
			used = f._moves.names[f.move].left(1)
		top = mini(top, f.y)
		far = mini(far, f.x)
		if f.state == S.LEDGE_HANG or f.ground >= 0:
			return used.to_upper() if used != "" else "+"
		if f.lives < 3 or f.state == S.OUT or f.state == S.RESPAWN:
			return "."
	return "?"


## The same with one special pressed at once: 1 the thrust held, 2 the climb.
func _alone(out: int, under: int, how: int) -> bool:
	var sim := Sim.new(2, 11, 3, Tuning.from_file(), null, PackedStringArray(["knight", "knight"]), "colosseum")
	for t in 200:
		sim.step(PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL]))
	var f: Fighter = sim.fighters[0]
	f.x = sim.stage.floor_right + out * SUB
	f.y = sim.stage.floor_y + under * SUB
	f.ground = -1
	f.state = S.AIR
	f.state_frame = 0
	f.facing = -1
	f.vy = f._t.fall_max
	f.jumps_left = 0
	var y: int = f.y
	var top: int = y
	for t in 200:
		var on: bool = t == 0 or f.state == S.SPECIAL
		var input: int = InputFrame.pack(InputFrame.SPECIAL if on else 0, -127, 0) if how == 1 else InputFrame.pack(InputFrame.SPECIAL if t == 0 else 0, -60 if t == 0 else -127, -127 if t == 0 else 0)
		sim.step(PackedInt32Array([input, InputFrame.NEUTRAL]))
		if f.state == S.LEDGE_HANG or f.ground >= 0:
			return true
		if f.lives < 3:
			return false
		if f.y < top:
			top = f.y
		if out == 200 and under == -40 and f.state == S.HELPLESS and f.state_frame == 1:
			print("RISE ", how, " ", (y - top) / SUB, " in ", out - _out(f, sim.stage))
	return false


func test_reach() -> void:
	for under in range(-40, 101, 10):
		var row := ""
		for out in range(10, 201, 10):
			row += [".", "T", "C", "b"][int(_alone(out, under, 1)) + 2 * int(_alone(out, under, 2))]
		var cpu := ""
		for out in range(10, 201, 10):
			cpu += _home("knight", out, under, 0)
		print("REACH under %4d  %s   cpu %s" % [under, row, cpu])
	assert_true(true)


func test_climb() -> void:
	var sim := Sim.new(2, 11, 3, Tuning.from_file(), null, PackedStringArray(["knight", "knight"]), "colosseum")
	for t in 200:
		sim.step(PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL]))
	var f: Fighter = sim.fighters[0]
	f.x = sim.stage.floor_right + 170 * SUB
	f.y = sim.stage.floor_y - 60 * SUB
	f.ground = -1
	f.state = S.AIR
	f.facing = -1
	f.vx = 0
	f.vy = 0
	f.jumps_left = 0
	var x: int = f.x
	var y: int = f.y
	var top: int = y
	for t in 100:
		sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SPECIAL if t < 2 else 0, -90, -127 if t < 20 else 0), InputFrame.NEUTRAL]))
		top = mini(top, f.y)
		if t > 20 and f.y >= y:
			break
	print("CLIMB up ", (y - top) / SUB, " across ", (x - f.x) / SUB, " lives ", f.lives)
	assert_eq(f.lives, 3)
