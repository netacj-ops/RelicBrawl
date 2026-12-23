extends SceneTree
# Lowest KO % of fsmash / usmash (uncharged, no DI) on the Gladiator (weight 100) from the centre and the ledge, and the
# farthest place beside the stage the level 9 bot gets home from. Lines from the args: L,R,T,B per set.
const N := InputFrame.NEUTRAL
const SUB := Fighter.SUB
const WHO := ["gladiator", "ronin", "knight", "chief", "huscarl", "monk"]
var lines: Array

func _sim(who: String, foe := "gladiator") -> Sim:
	var t := Tuning.from_file()
	var k := 0
	for key: StringName in [&"blast_left", &"blast_right", &"blast_top", &"blast_bottom"]:
		t.set_value(key, int(lines[k]))
		k += 1
	return Sim.new(2, 1, 9, t, null, PackedStringArray([who, foe]))

func _kills(who: String, vx: int, gap: int, c: int, p: int) -> String:
	var sim := _sim(who)
	sim.fighters[0].spawn(vx - gap, 200)
	sim.fighters[1].spawn(vx, 200)
	for f in sim.fighters:
		f.facing = 1
	for i in 10:
		sim.step(PackedInt32Array([N, N]))
	sim.fighters[1].percent = p * 1000
	var hit := false
	for k in 420:
		sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SMASH, 0, 0, c) if k == 0 else N, N]))
		for e in sim.events:
			if e.type == "hit" and e.target == 1: hit = true
			if e.type == "ko" and e.player == 1:
				return "" if e.y > sim.stage.blast_bottom else ("top" if e.y < sim.stage.blast_top else "side")
		if k > 60 and not hit:
			return ""
	return ""

func _ko(who: String, vx: int, c: int) -> String:
	var best := 999
	var how := ""
	for gap: int in [16, 24, 32]:
		var lo := 20
		var hi := 300
		if _kills(who, vx, gap, c, hi) == "": continue
		while lo < hi:
			var mid: int = (lo + hi) / 2
			if _kills(who, vx, gap, c, mid) != "": hi = mid
			else: lo = mid + 1
		if lo < best:
			best = lo
			how = _kills(who, vx, gap, c, lo)
	return "%d %s" % [best, how]

# spawns `out` px past the right ledge and `down` px under the floor, slow, with his air jump; the foe stands far off
func _home(who: String, out: int, down: int) -> bool:
	var back := 0
	for seed_n in 2:
		var t := _sim(who)
		var sim := Sim.new(2, 1 + seed_n, 9, t.tuning, null, PackedStringArray(["gladiator", who]))
		var f: Fighter = sim.fighters[1]
		f.spawn(390 + out, 200 + down)
		f.jumps_left = 1
		f.facing = -1
		f.vy = 0
		for n in 240:
			sim.step(PackedInt32Array([N, Bot.think(sim, 1, Bot.Mode.FIGHT)]))
			if f.lives < 9: break
			if f.ground >= 0 or f.state == Fighter.State.LEDGE_HANG:
				back += 1
				break
	return back == 2

func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	for a: String in OS.get_cmdline_user_args():
		var home: bool = a.begins_with("home:")
		lines = a.trim_prefix("home:").split(",")
		print("SET ", a)
		for who: String in WHO:
			var row := "%-10s" % who
			if home:
				for down: int in [-40, 0, 40]:
					var far := -1
					for out in range(int(lines[1]) - 390 - 5, 0, -10):
						if _home(who, out, down):
							far = out
							break
					row += " | %4d" % far
			else:
				for vx: int in [240, 384]:
					for c: int in [InputFrame.C_RIGHT, InputFrame.C_UP]:
						row += " | %8s" % _ko(who, vx, c)
			print("ROW ", row)
	quit()
