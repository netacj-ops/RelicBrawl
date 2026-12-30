extends Node2D
## How long the script takes to draw the Ronin's loose bits: the drawing code before and after, in one build.
const OLD := preload("res://view/move_fx_old.gd")
const NONE: Array[Dictionary] = []

func _ready() -> void:
	await get_tree().create_timer(2.0).timeout
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MoveFx.RULES)).moves
	for round_ in 3:
		for c: Array in [["sspecial", 14, 30, 4000, 0], ["dspecial_air", 13, 40, 500, 1900], ["dspecial", 7, 30, 0, 0], ["fair", 6, 26, 300, 0], ["fsmash", 13, 30, 0, 0], ["uspecial_chain", 1, 24, 1700, 0]]:
			for old: bool in [true, false]:
				var sim := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray(["ronin", "knight"]))
				var fx := Effects.new()
				fx.names = PackedStringArray(["ronin", "knight"])
				fx.stage = sim.stage
				add_child(fx)
				var m: Node2D = OLD.new(fx) if old else MoveFx.new(fx)
				m.take({"ronin/" + c[0]: all["ronin/" + c[0]]}, true)
				m.keep(PackedStringArray(["ronin"]))
				add_child(m)
				for i in 2:
					sim.fighters[i].spawn(150 + i * 100, 200)
				var f: Fighter = sim.fighters[0]
				f.ground = -1 if c[0] in ["dspecial_air", "fair", "uspecial_chain"] else 0
				f.state = Fighter.State.SPECIAL if f._moves.names.find(c[0]) >= Moves.NAMES.size() else Fighter.State.AIR_ATTACK if f.ground < 0 else Fighter.State.ATTACK
				f.move = f._moves.names.find(c[0])
				var most := 0
				var sum := 0
				for t in range(c[1], c[2]):
					f.x += c[3]
					f.y += c[4]
					f.vx = c[3]
					f.vy = c[4]
					f.state_frame = t
					m.follow(sim.fighters)
					var least := 1 << 30
					for again in 5:
						var at := Time.get_ticks_usec()
						m._draw_on(m, false)
						m._draw_on(m.back, true)
						least = mini(least, Time.get_ticks_usec() - at)
					most = maxi(most, least)
					sum += least
				_tell("TIMING %s %s: worst picture %d us, middle %d us" % [c[0], "before" if old else "after", most, sum / (c[2] - c[1])])
				m.queue_free()
				fx.queue_free()
				await get_tree().process_frame
	_tell("TIMING done")

## A headless Edge keeps its console to itself: the page asks a second server on this machine for the line instead, which writes it down.
func _tell(line: String) -> void:
	print(line)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("new Image().src='http://127.0.0.1:8776/" + line.uri_encode() + "'")
