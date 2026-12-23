extends "res://view/main.gd"
const FIGHT := 780
const ONE := 400
const END := FIGHT + ONE + 260
var kv := {}
var go := false
var n := 0
var struck := 0  # frame the staged smash landed
func _advance() -> void:
	if not go: return
	for i in 2: inputs[i] = Bot.think(sim, i, Bot.Mode.FIGHT, 9)
	for at: Array in [[FIGHT, int(kv.p1)], [FIGHT + ONE, int(kv.p2)]]:
		if n == at[0]:
			struck = 0
			var edge: int = sim.stage.floor_right / Fighter.SUB
			for i in 2:
				sim.fighters[i].spawn(edge - 6 - (int(kv.gap) if i == 0 else 0), sim.stage.floor_y / Fighter.SUB)
				sim.fighters[i].facing = 1 if i == 0 else -1
				sim.fighters[i].state = Fighter.State.IDLE
				sim.fighters[i].ground = 0
				sim.fighters[i].lives = 3
			sim.fighters[1].percent = at[1] * 1000
		if n >= at[0] and n < at[0] + 40: inputs = PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL])
		if n == at[0] + 40: inputs[0] = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT)
		if n > at[0] + 40 and n < at[0] + 260: inputs[0] = InputFrame.NEUTRAL
		if n >= at[0] + 40 and n < at[0] + 140 and (struck == 0 or n < struck + int(kv.rel)): inputs[1] = InputFrame.NEUTRAL  # he stands and takes it, no DI
	n += 1
	sim.step(inputs)
	_after_step()
	for e in sim.events:
		if n > FIGHT and e.type == "hit" and e.target == 1 and struck == 0: struck = n
		if n > FIGHT and e.type == "hit": print("HIT n %d on %d" % [n, e.target])
		if e.type == "ko": print("KO n %d player %d x %d" % [n, e.player, e.x / Fighter.SUB])
