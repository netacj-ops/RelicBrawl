extends SceneTree
# SCAN <map> <attacker> p <percent> rel <frames he takes it without a move>: today's lines -> new lines (KO frame, or frame back on the ground / at the ledge)
const N := InputFrame.NEUTRAL
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	for m: Array in [["montsaintmichel", "ronin", range(58, 79, 2)], ["colosseum", "knight", range(44, 59, 2)]]:
		for rel: int in [40, 50, 60, 70]:
			for p: int in m[2]:
				var a: String = _play(m[0], m[1], p, rel, [-60, 540, -70, 330])
				var b: String = _play(m[0], m[1], p, rel, [-100, 580, -100, 360])
				print("SCAN %s %s p %d rel %d: %s -> %s%s" % [m[0], m[1], p, rel, a, b, "  GOOD" if a.begins_with("KO") and b.begins_with("back") else ""])
	quit()
func _play(map: String, who: String, p: int, rel: int, lines: Array) -> String:
	var t := Tuning.from_file()
	for k in 4: t.set_value([&"blast_left", &"blast_right", &"blast_top", &"blast_bottom"][k], lines[k])
	var sim := Sim.new(2, 4, 3, t, null, PackedStringArray([who, "gladiator"]), map)
	sim.start_left = 0
	var edge: int = sim.stage.floor_right / Fighter.SUB
	for i in 2:
		var f: Fighter = sim.fighters[i]
		f.spawn(edge - 6 - (24 if i == 0 else 0), sim.stage.floor_y / Fighter.SUB)
		f.facing = 1 if i == 0 else -1
		f.state = Fighter.State.IDLE
		f.ground = 0
	sim.fighters[1].percent = p * 1000
	var struck := 0
	var far := 0
	for n in 360:
		var his: int = Bot.think(sim, 1, Bot.Mode.FIGHT, 9)
		if n < 140 and (struck == 0 or n < struck + rel): his = N
		sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT) if n == 40 else N, his]))
		var f: Fighter = sim.fighters[1]
		far = maxi(far, f.x / Fighter.SUB - edge)
		for e in sim.events:
			if e.type == "hit" and e.target == 1 and struck == 0: struck = n
			if e.type == "ko" and e.player == 1: return "KO %d" % (n - struck)
		if struck > 0 and n > struck + 30 and (f.ground >= 0 or f.state == Fighter.State.LEDGE_HANG): return "back %d far %d" % [n - struck, far]
	return "none"
