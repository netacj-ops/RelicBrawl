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
	f.vy = 300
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


## The up special alone, stick held home: px up from the press, px in at the top and when he is back at the height of the press.
func _climb(who: String) -> Array:
	var sim := Sim.new(2, 11, 3, Tuning.from_file(), null, PackedStringArray([who, "knight"]), "colosseum")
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
	var top_in := 0
	var back := -1
	for t in 200:
		sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SPECIAL if t < 2 else 0, -90, -127 if t < 20 else 0), InputFrame.NEUTRAL]))
		if f.y < top:
			top = f.y
			top_in = x - f.x
		if t > 20 and f.y >= y and back < 0:
			back = x - f.x
		if f.lives < 3 or f.ground >= 0:
			break
	return [(y - top) / SUB, top_in / SUB, back / SUB]


func test_reach() -> void:
	for who: String in ALL:
		print("CLIMB ", who, " ", _climb(who))
		for jumps in [0, 1]:
			for under in [-40, 0, 20, 40, 60, 80, 100, 120]:
				var row := ""
				for out in range(10, 191, 10):
					row += _home(who, out, under, jumps)
				print("REACH %s jumps %d under %4d  %s" % [who, jumps, under, row])
	assert_true(true)


func test_misses() -> void:
	for foe: String in ["celtic_champion", "chief", "jaguar"]:
		for sd in 4:
			var sim := Sim.new(2, 1000 * sd + 11, 3, Tuning.from_file(), null, PackedStringArray(["knight", foe]), "colosseum")
			var f: Fighter = sim.fighters[0]
			var log := []
			var was := ""
			var blow := 0
			for t in 25200:
				sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT, 9), Bot.think(sim, 1, Bot.Mode.FIGHT, 9)]))
				for e: Dictionary in sim.events:
					if e.type == "hit" and int(e.target) == 0:
						blow = t
						log = [["blow", f.percent / 1000]]
						was = ""
					if e.type == "ko" and int(e.player) == 0:
						print("MISS ", foe, " ", sd, " after ", t - blow, " line ", e.line, " ", JSON.stringify(log.slice(-14)))
						log = []
				var now: String = "%s%s j%d a%d" % [S.keys()[f.state], (":" + f._moves.names[f.move]) if f.state == S.SPECIAL else "", f.jumps_left, f.air_used]
				if now != was:
					was = now
					log.append([t - blow, now, _out(f, sim.stage), (f.y - sim.stage.floor_y) / SUB, f.vx, f.vy, f.kb_speed])
				if sim.winner() != -1:
					break
	assert_true(true)
