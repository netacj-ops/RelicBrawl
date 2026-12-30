extends GutTest

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL


func _in(buttons: int, sx := 0, sy := 0) -> int:
	return InputFrame.pack(buttons, sx, sy)


func _does(f: Fighter) -> String:
	return f._now().name if f.state == S.SPECIAL else ""


func _sim(at: Array, names: Array = ["knight", "huscarl"]) -> Sim:
	var sim := Sim.new(names.size(), 1, 99, Tuning.new(), null, PackedStringArray(names))
	sim.start_left = 0
	for i in names.size():
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = at[i] * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1 if i == 0 or at[i] < at[0] else -1
	return sim


func _step(sim: Sim, inputs: Array) -> Array[Dictionary]:
	sim.step(PackedInt32Array(inputs))
	return sim.events


func test_trace() -> void:
	for who: String in ["monk", "shinobi"]:
		var sim := _sim([150, 210], ["knight", who])
		var f: Fighter = sim.fighters[0]
		var g: Fighter = sim.fighters[1]
		var was := ""
		var struck := false
		for t in 130:
			var press: int = _in(SP, 127) if t == 0 or f.state_frame == (22 if _does(f) == "sspecial" else 20) and f.hitlag == 0 and not _does(f).begins_with("slash_4") else N
			for e in _step(sim, [press, _in(InputFrame.SHIELD) if struck else N]):
				if e.has("type") and e.type in ["hit", "shield_hit", "parry"]:
					struck = true
					gut.p("MEASURE trace %s %d %s at %s" % [who, t, e.type, e.get("damage")])
			var now := "%s %s" % [_does(f), S.keys()[g.state]]
			if now != was or t % 6 == 0:
				gut.p("MEASURE trace %s %03d %s %d | foe x %d y %d stun %d lag %d me x %d" % [who, t, now, f.state_frame, g.x / SUB, (g.y - sim.stage.floor_y) / SUB, g.stun, g.hitlag, f.x / SUB])
			was = now
	assert_true(true)


func test_measure() -> void:
	for set: Array in [["old", 0, 0], ["kbg", 72, 110], ["kbg", 84, 110], ["kbg", 96, 110]]:
		for way: String in ["slash_4", "slash_4_back", "slash_4_up", "slash_4_down"]:
			var out_at := []
			for who: String in ["shinobi", "monk", "huscarl", "jaguar"]:
				var from := 200
				for p in range(70, 200, 5):
					var sim := _sim([180, 240], ["knight", who])
					var g: Fighter = sim.fighters[1]
					g.percent = p * 1000
					var f: Fighter = sim.fighters[0]
					if way == "slash_4_back":
						f.x = 235 * SUB
						f.facing = -1
					if way == "slash_4_up":
						f.x = 178 * SUB
					var mv: Moves.Move = f._moves.get_move(f._moves.names.find(way))
					var kept := []
					for h: Moves.Hitbox in mv.hitboxes:
						kept.append([h.damage, h.kbg])
						var side: bool = way in ["slash_4", "slash_4_back"]
						h.damage = (75 if side else 70) if set[0] == "old" else (110 if side else 105)
						h.kbg = (58 if way == "slash_4_down" else 62) if set[0] == "old" else set[1]
					f._start_special(f._moves.names.find(way))
					var out := false
					for t in 300:
						_step(sim, [N, Bot.think(sim, 1, Bot.Mode.STAND) if t > 34 else N])
						out = out or g.state == S.RESPAWN or g.state == S.OUT
						if out:
							break
					for k in mv.hitboxes.size():
						mv.hitboxes[k].damage = kept[k][0]
						mv.hitboxes[k].kbg = kept[k][1]
					if out:
						from = p
						break
				out_at.append(from)
			gut.p("MEASURE %s %d %s shinobi/monk/huscarl/jaguar %s" % [set[0], set[1], way, out_at])
	assert_true(true)
