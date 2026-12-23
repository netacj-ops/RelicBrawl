extends "res://view/main.gd"
var go := false
var n := 0
func _advance() -> void:
	if not go: return
	n += 1
	sim.start_left = 0
	var st: Stage = sim.stage
	var l: int = st.floor_left / Fighter.SUB
	var r: int = st.floor_right / Fighter.SUB
	var at := [Vector2i(l - 40, 150), Vector2i(r + 40, 150), Vector2i((l + r) / 2, 60), Vector2i((l + r) / 2 + 40, st.floor_y / Fighter.SUB)]
	for i in 4:
		sim.fighters[i].spawn(at[i].x, at[i].y)
	inputs = PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL])
	sim.step(inputs)
	_after_step()
