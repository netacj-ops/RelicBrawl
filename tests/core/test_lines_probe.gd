extends GutTest
## Not for the game: kill percents under several sets of kill lines.
const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SMASHES := {"fsmash": InputFrame.C_RIGHT, "usmash": InputFrame.C_UP, "dsmash": InputFrame.C_DOWN}
const SETS := {"old": [-100, 580, -100, 360, 100], "a": [-130, 610, -130, 390, 100], "b": [-150, 630, -150, 410, 100], "b105": [-150, 630, -150, 410, 105], "c": [-170, 650, -170, 430, 100]}
const WHO: PackedStringArray = ["gladiator", "ronin", "chief", "monk", "huscarl", "knight", "medjay", "jaguar", "shinobi", "celtic_champion"]


static func tune(k: String) -> Tuning:
	var t := Tuning.from_file()
	t.set_value(&"blast_left", SETS[k][0])
	t.set_value(&"blast_right", SETS[k][1])
	t.set_value(&"blast_top", SETS[k][2])
	t.set_value(&"blast_bottom", SETS[k][3])
	t.set_value(&"launch_rate", SETS[k][4])
	return t


func _blow(k: String, who: String, foe_name: String, smash: String, gap: int, percent: int, at: int) -> Array:
	var sim := Sim.new(2, 1, 2, tune(k), null, PackedStringArray([who, foe_name]), "")
	sim.start_left = 0
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = (at + i * gap) * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.invincibility = 0
		f.facing = 1 if i == 0 and gap > 0 else -1
	sim.fighters[0].facing = 1
	var foe: Fighter = sim.fighters[1]
	foe.percent = percent * 1000
	var launch := 0
	var last := 0
	for t in 260:
		sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SMASH, 0, 0, SMASHES[smash]) if t == 0 else N, N]))
		if foe.lives < 2:
			return [launch, last < sim.stage.floor_y + 60 * SUB]
		last = foe.y
		launch = maxi(launch, foe.kb_speed)
	return [launch, false]


func _kills(who: String, foe: String, smash: String, at: int) -> Dictionary:
	var best := [0, 0]
	for gap: int in ([14, 22, 30, 38, 46, 56, 68, 80] if smash == "fsmash" else [10, 16, 24, 34, 48, 62, -12, -20, -30, -44, -60]):
		var got: int = _blow("old", who, foe, smash, gap, 100, at)[0]
		if got > best[0]:
			best = [got, gap]
	var out := {}
	for k: String in SETS:
		var lo := 0
		var hi := 400
		while hi - lo > 1:
			var mid := (lo + hi) / 2
			if _blow(k, who, foe, smash, best[1], mid, at)[1]:
				hi = mid
			else:
				lo = mid
		out[k] = hi
	return out


func test_kills() -> void:
	for who in WHO:
		for smash: String in SMASHES:
			print("KILL ", JSON.stringify({"who": who, "foe": "gladiator", "move": smash, "at": 240, "k": _kills(who, "gladiator", smash, 240)}))
		print("KILL ", JSON.stringify({"who": who, "foe": "gladiator", "move": "fsmash", "at": 345, "k": _kills(who, "gladiator", "fsmash", 345)}))
	for foe in WHO:
		for smash: String in ["fsmash", "usmash"]:
			print("KILL ", JSON.stringify({"who": "gladiator", "foe": foe, "move": smash, "at": 240, "k": _kills("gladiator", foe, smash, 240)}))
	assert_true(true)
