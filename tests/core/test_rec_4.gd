extends GutTest
## Not for the game: from where a fighter gets back. From a place beside and under the usual stage, still, in the air: the deepest start
## from which some tick for the up special brings him to the floor or the ledge. One REC line a fighter and way.
const S := Fighter.State
const SUB := Fighter.SUB
const N := InputFrame.NEUTRAL
const WHO := ["gladiator"]


func test_reach() -> void:
	for who: String in WHO:
		for side in 2:
			for mode: String in (["none", "jump", "leap"] if who == "jaguar" else ["none", "jump"]):
				if side == 1 and mode != "none":
					continue
				var row := []
				for out in range(10, 251, 20):
					row.append(_deepest(who, side, mode, out))
				print("REC ", JSON.stringify({"who": who, "side": side, "mode": mode, "row": row}))
	assert_true(true)


func _deepest(who: String, side: int, mode: String, out: int) -> int:
	var down := 230
	while down >= -100:
		if _some(who, side, mode, out, down):
			return down
		down -= 10
	return -999


func _some(who: String, side: int, mode: String, out: int, down: int) -> bool:
	var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray([who, "knight"]))
	var st: Stage = sim.stage
	var f: Fighter = sim.fighters[0]
	var home: int = st.ledge_side(side)
	f.spawn(0, 0)
	f.x = st.ledge_x(side) - home * out * SUB
	f.y = st.floor_y + down * SUB
	f.ground = -1
	f.state = S.AIR
	f.facing = home
	f.jumps_left = 1 if mode == "jump" else 0
	f.dodged = 0
	var ups: Array = [[60, -127, 127, 0]]
	if who == "shinobi":
		ups = [[60, -127, 127, 0], [0, -127, 127, 0], [100, -127, 127, 0]]
	elif who == "medjay":
		ups = [[60, -127, 127, 0], [60, -127, 60, -127]]
	for up: Array in ups:
		for at in range(0, 81, 4):
			var g: Fighter = Bot._copy(f)
			for k in 260:
				var press: int = InputFrame.pack(0, 127 * home, 0)
				if mode == "jump" and k == 0:
					press = InputFrame.pack(InputFrame.JUMP, 127 * home, 0)
				elif mode == "leap" and k == 0:
					press = InputFrame.pack(InputFrame.SPECIAL, 40 * home, 0)
				elif k == at + int(mode != "none") * 2:
					press = InputFrame.pack(InputFrame.SPECIAL, up[0] * home, up[1])
				elif k > at + int(mode != "none") * 2:
					press = InputFrame.pack(InputFrame.SPECIAL if who == "monk" else 0, up[2] * home, up[3])
				g.step(press, st)
				if g.ground >= 0 or g.state == S.LEDGE_HANG or (g.state == S.SPECIAL and g._now().climb > 0):
					return true
				if g.y > st.floor_y + 250 * SUB:
					break
	return false
