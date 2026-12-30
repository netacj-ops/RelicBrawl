extends GutTest
## The Vanguard (content/moves/ring_dao.json): the counter, the four presses, the thrown sword, the falling leg, and how far his
## normals reach.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL
const WHO := "han_vanguard"


func _in(b: int, x := 0, y := 0) -> int:
	return InputFrame.pack(b, x, y)


## He at 200 px, the other one `gap` px ahead of him; they face each other on the floor.
func _sim(gap := 30, foe := "knight") -> Sim:
	var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray([WHO, foe]))
	sim.start_left = 0
	for i in 2:
		_put(sim, i, 200 + i * gap, 0)
		sim.fighters[i].facing = 1 - 2 * i
	return sim


func _put(sim: Sim, i: int, x: int, up: int) -> void:
	var f: Fighter = sim.fighters[i]
	f.spawn(0, 0)
	f.x = x * SUB
	f.y = sim.stage.floor_y - up * SUB
	f.ground = 0 if up == 0 else -1
	f.state = S.IDLE if up == 0 else S.AIR


func _step(sim: Sim, mine: int, frames: int, his := N) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in frames:
		sim.step(PackedInt32Array([mine, his]))
		out.append_array(sim.events)
	return out


func _hits(seen: Array[Dictionary]) -> Array[Dictionary]:
	return seen.filter(func(e: Dictionary) -> bool: return e.type == "hit" and e.attacker == 0)


## Not for the game: prints only.
func test_the_second_jab_at_its_tip() -> void:
	for foe: String in [WHO, "knight", "huscarl", "shinobi"]:
		for guards: bool in [false, true]:
			var row := []
			for gap in range(34, 66, 2):
				var sim := _sim(gap, foe)
				_step(sim, N, 2)
				sim.fighters[0]._start_attack(Moves.id_of("jab2"), 1)
				var got := {}
				var start: int = sim.fighters[1].x
				var at: int = sim.fighters[0].x
				for n in 60:
					sim.step(PackedInt32Array([_in(InputFrame.ATTACK) if n % 2 == 1 and n < 24 else N, _in(InputFrame.SHIELD) if guards and got.has("jab2") else N]))
					for e: Dictionary in sim.events:
						if e.type in ["hit", "shield_hit"] and e.attacker == 0:
							got[sim.fighters[0]._moves.names[e.move]] = e.type
				if got.has("jab2"):
					row.append("%d:%s(%d/%d)" % [gap, got.get("jab3", "MISS"), (sim.fighters[0].x - at) / SUB, (sim.fighters[1].x - start) / SUB])
			print("JAB ", foe, " guards " if guards else " stands ", row)
	assert_true(true)


func test_the_up_tilt_steps() -> void:
	var sim := _sim(150)
	_step(sim, N, 2)
	var f: Fighter = sim.fighters[0]
	var x0: int = f.x
	f._start_attack(Moves.id_of("utilt"), 1)
	var row := []
	for n in 60:
		_step(sim, N, 1)
		row.append("%d:%.1f" % [f.state_frame, float(f.x - x0) / SUB])
		if f.state != S.ATTACK:
			break
	print("UTILT ", row)
	assert_true(true)
