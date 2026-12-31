extends GutTest
const S := Fighter.State
const N := InputFrame.NEUTRAL
const SUB := Fighter.SUB
var _met := ""
var _free := ""


func _put(f: Fighter, x: int, up: int, facing: int) -> void:
	f.spawn(0, 0)
	f.x = x * SUB
	f.y = 200 * SUB - up * SUB
	f.ground = 0 if up == 0 else -1
	f.state = S.IDLE if up == 0 else S.AIR
	f.state_frame = 0
	f.facing = facing


## foe at x px; how: roll, ball (out of the air), bounce. The line he goes over, or -1.
func _over(foe: String, how: String, x: int, up: int, mine: int, percent: int) -> int:
	var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray(["chief", foe]), "")
	sim.start_left = 0
	var me: Fighter = sim.fighters[0]
	_put(me, x - (24 if how == "bounce" else 70), 0 if how != "ball" else 30 + up, 1)
	_put(sim.fighters[1], x, up, -1)
	me.percent = mine * 1000
	sim.fighters[1].percent = percent * 1000
	var hit := false
	for k in 260:
		if k == 0 and how != "ball":
			me._start_special(me._moves.names.find("sspecial" if how == "roll" else "bounce"))
		sim.step(PackedInt32Array([InputFrame.pack(InputFrame.SPECIAL, 127, 0) if k == 0 and how == "ball" else N, N]))
		var g: Fighter = sim.fighters[1]
		if hit and _free == "never" and g.stun == 0 and g.hitlag == 0:
			_free = "can act %d px past the ledge, %d px over the floor, ground %d, attacker does %s" % [(g.x - sim.stage.floor_right) / SUB, (sim.stage.floor_y - g.y) / SUB, g.ground, me._moves.names[me.move] if me.move >= 0 else S.keys()[me.state]]
		for e: Dictionary in sim.events:
			if e.type == "hit" and e.attacker == 0 and not hit:
				hit = true
				_met = "%s %d %d px" % [me._moves.names[e.move], e.damage, e.x / SUB]
			if e.type == "ko" and e.player == 1:
				return e.line if hit and e.line != Sim.Line.BOTTOM else -1
	return -1


func test_side_b() -> void:
	for foe: String in ["gladiator", "shinobi"]:
		for mine: int in [0, 150]:
			for how: String in ["roll", "ball", "bounce"]:
				for at: Array in [["middle", 240, 0], ["edge", 384, 0], ["beside the stage", 430, 40]]:
					if how != "ball" and at[2] > 0:
						continue
					_met = "no hit"
					var least := -1
					for p in range(0, 340, 3):
						var line: int = _over(foe, how, at[1], at[2], mine, p)
						if line >= 0:
							least = p
							break
					gut.p("SIDEB %s, his own %d %%, %s, %s: %d (%s)" % [foe, mine, how, at[0], least, _met])
	for foe: String in ["gladiator", "shinobi"]:
		for how: String in ["roll", "ball", "bounce"]:
			for percent: int in [0, 30, 60]:
				_met = "no hit"
				_free = "never"
				_over(foe, how, 384, 0, 0, percent)
				gut.p("FREE %s, %s at the edge, %d %%: %s (%s)" % [foe, how, percent, _free, _met])
	assert_true(true)
