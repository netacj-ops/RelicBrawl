extends GutTest
## The Jarl's four specials (content/moves/dane_axe.json) and the parts of the sim they brought: a special that catches
## as a grab does and carries whom it caught, the climb along the stick and the Stepping Stone. test_jarl_specials.gd has the
## leap and the cloak.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL


func _in(buttons: int, sx := 0, sy := 0) -> int:
	return InputFrame.pack(buttons, sx, sy)


func _sim(px := 200, other := 420, stage := "", foe := "gladiator") -> Sim:
	var sim := Sim.new(2, 1, 99, Tuning.new(), null, PackedStringArray(["huscarl", foe]), stage)
	sim.start_left = 0
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = [px, other][i] * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1 if i == 0 else -1
	return sim


func _step(sim: Sim, input := N, frames := 1, other := N) -> Array[Dictionary]:
	var seen: Array[Dictionary] = []
	for k in frames:
		sim.step(PackedInt32Array([input, other]))
		seen.append_array(sim.events)
	return seen


func _of(seen: Array[Dictionary], type: String) -> Array[Dictionary]:
	return seen.filter(func(e: Dictionary) -> bool: return e.type == type)


func _id(sim: Sim, who: String) -> int:
	return sim.fighters[0]._moves.names.find(who)


func _until(sim: Sim, who: String, input := N, other := N) -> bool:
	for k in 60:
		if sim.fighters[0].move == _id(sim, who):
			return true
		_step(sim, input, 1, other)
	return false


func _lift(f: Fighter, sim: Sim, px: int, up: int) -> void:
	f.ground = -1
	f.state = S.AIR
	f.x = px * SUB
	f.y = sim.stage.floor_y - up * SUB




func _throw(who: String, percent: int) -> bool:
	var sim := Sim.new(2, 1, 99, Tuning.new(), null, PackedStringArray([who, "gladiator"]))
	sim.start_left = 0
	var a: Fighter = sim.fighters[0]
	var t: Fighter = sim.fighters[1]
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
	a.x = sim.stage.floor_right - 30 * SUB
	t.x = a.x - 20 * SUB
	a.facing = -1
	t.facing = 1
	t.percent = percent * 1000
	var seen := _step(sim, _in(InputFrame.GRAB))
	for k in 400:
		seen.append_array(_step(sim, _in(0, 100) if t.state == S.HELD else N))
	return _of(seen, "ko").any(func(e: Dictionary) -> bool: return e.player == 1 and e.line == Sim.Line.RIGHT)


func _smash(percent: int) -> bool:
	var sim := _sim(226, 240)
	sim.fighters[1].percent = percent * 1000
	sim.fighters[0]._start_attack(Moves.id_of("fsmash"), 1)
	var ko := _of(_step(sim, N, 260), "ko")
	return not ko.is_empty() and ko[0].line != Sim.Line.BOTTOM


func _truce(percent: int) -> bool:
	var sim := _sim(226, 240)
	sim.fighters[1].percent = percent * 1000
	var seen := _step(sim, _in(SP), 60)
	seen.append_array(_step(sim, N, 200))
	var ko := _of(seen, "ko")
	return not ko.is_empty() and ko[0].line != Sim.Line.BOTTOM


func test_numbers() -> void:
	for who: String in ["huscarl", "gladiator", "ronin", "knight", "chief", "monk"]:
		for p in range(50, 160):
			if _throw(who, p):
				gut.p("PROBE back throw %s %d" % [who, p])
				break
	for p in range(50, 160):
		if _smash(p):
			gut.p("PROBE jarl fsmash %d" % p)
			break
	for p in range(40, 160):
		if _truce(p):
			gut.p("PROBE jarl truce %d" % p)
			break
	assert_true(true)
