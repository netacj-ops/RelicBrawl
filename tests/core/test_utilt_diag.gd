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


func _doing(f: Fighter) -> String:
	return f._moves.names[f.move] if f.move >= 0 else ""


## Presses the side special `ways.size()` times, each as soon as the last blow has struck; the names of the blows that came.
func _chain(sim: Sim, ways: Array[Vector2i]) -> PackedStringArray:
	var f: Fighter = sim.fighters[0]
	var seen := PackedStringArray()
	_step(sim, _in(SP, 127), 1)
	for way in ways:
		seen.append(_doing(f))
		for n in 40:
			if f.state == S.SPECIAL and f.state_frame >= f._now().next_from - 1 and f.hitlag == 0:
				break
			_step(sim, N, 1)
		_step(sim, _in(SP, way.x, way.y), 1)
		for n in 6:
			if _doing(f) != seen[-1]:
				break
			_step(sim, _in(0, way.x, way.y), 1)
	seen.append(_doing(f))
	return seen


## As drawn: the one he throws back leaves his hand behind him and never comes through him.
func _chain_one(sim: Sim) -> Array[Dictionary]:
	return _step(sim, _in(SP, 127), 1) + _step(sim, N, 25)


## The owner's table: px from his middle to the end of what strikes.
## The first blow lifts whoever stands there into the second: the up tilt before him, the up smash on either side.

func test_diag() -> void:
	for way: Array in [[640, 427, 0, 0], [320, 853, 0, 0], [480, 640, 0, 0], [640, 427, 4, 0], [320, 853, 4, 0], [320, 853, 7, 2], [640, 427, 0, 4], [800, 213, 0, 0]]:
		for foe: String in ["knight", WHO, "huscarl"]:
			for d: int in [14, 18]:
				var sim := _sim(d, foe)
				_step(sim, N, 2)
				var f: Fighter = sim.fighters[0]
				var g: Fighter = sim.fighters[1]
				f._start_attack(Moves.id_of("utilt"), 1)
				var mv: Moves.Move = f._now()
				mv.movement[0].z = way[0] * 237 / 256
				mv.movement[2].z = way[1] * 237 / 256
				var h: Moves.Hitbox = mv.hitboxes[0]
				var was := [h.x2, h.stun]
				h.x2 += way[2] * SUB
				h.stun += way[3]
				var line := ""
				var n := 0
				for k in 45:
					for e: Dictionary in _step(sim, N, 1):
						if e.type == "hit" and e.attacker == 0:
							n += 1
							line += " HIT%d" % f.state_frame
					if f.state == S.ATTACK and f.state_frame in [4, 6, 8, 11, 13, 16] and f.hitlag == 0:
						line += " [%d: %d %d %s]" % [f.state_frame, (g.x - f.x) / SUB, (f.y - g.y) / SUB, S.keys()[g.state].left(5)]
				h.x2 = was[0]
				h.stun = was[1]
				gut.p("DIAG %s %s at %d: %d hits%s" % [way, foe, d, n, line])
	assert_true(true)
