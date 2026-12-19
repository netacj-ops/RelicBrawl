extends GutTest
## Every stage's ledges sit on its painted lip (the owner: "the ledging on the maps that looks 3d is broked"). The
## perspective decks drew their front lip 5 to 13 px below the old walking line; core/stage.gd's LIPS now puts each
## floor, so its ledges, grab, hang, getups and teeter, on the measured lip. Ledge rules on the usual stage stay in
## tests/core/test_movement.gd and test_ledge.gd.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const TOL := 2 * SUB  # 2 game px
## The painted deck's front-lip corners, art px (2 a game px): [left x, right x, first row of the front face], read at
## 6x from far.png under main.png at their stage.json `at` (±1 to 2 art px). The causeway's ends lie off screen and
## are a walk-off: only its y counts.
const LIP_ART := {"colosseum": [183, 776, 420], "fjord": [181, 778, 419], "temple": [178, 786, 410],
	"castle": [173, 791, 419], "pyramid": [170, 791, 426], "swamp": [180, 780, 400], "causeway": [-16, 959, 410]}

var sim: Sim
var f: Fighter


func _on(id: String) -> void:
	sim = Sim.new(1, 1, 99, null, null, PackedStringArray(), id)
	f = sim.fighters[0]


func _hold(input: int, frames: int = 1) -> void:
	for k in frames:
		sim.step(PackedInt32Array([input]))


func _wait_for(state: int, limit: int) -> bool:
	for k in limit:
		if f.state == state:
			return true
		_hold(N)
	return f.state == state


## Lip corner i (0 left, 1 right) of stage id, sub-pixels.
func _lip(id: String, i: int) -> Vector2i:
	var l: Array = LIP_ART[id]
	return Vector2i(int(l[i]) * SUB / 2, int(l[2]) * SUB / 2)


func _ledge_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in StageView.IDS:
		if not Stage.new(id).walk_off:
			out.append(id)
	return out


## Falls into ledge i's grab box from 10 px out and 5 px below, as test_movement.gd's _hang_left.
func _hang(id: String, i: int) -> void:
	_on(id)
	var st: Stage = sim.stage
	f.spawn((st.ledge_x(i) - st.ledge_side(i) * 10 * SUB) / SUB, st.floor_y / SUB + 5)
	assert_true(_wait_for(S.LEDGE_HANG, 30), "%s: grabs ledge %d" % [id, i])
	_hold(N, Fighter.ledge_wait(1))  # snapped, and the options are open


func test_every_stage_is_measured() -> void:
	for id: String in StageView.IDS:
		assert_true(LIP_ART.has(id), "%s: its painted lip is measured here" % id)


func test_every_ledge_and_floor_sits_on_the_painted_lip() -> void:
	for id: String in StageView.IDS:
		var st := Stage.new(id)
		assert_almost_eq(st.floor_y, _lip(id, 0).y, TOL, "%s: the walking line is the lip" % id)
		if st.walk_off:
			continue
		for i in 2:
			assert_almost_eq(st.ledge_x(i), _lip(id, i).x, TOL, "%s: ledge %d at the lip's corner" % [id, i])
			assert_almost_eq(st.surface_end(0, -st.ledge_side(i)), _lip(id, i).x, TOL, "%s: the edge stop %d" % [id, i])


func test_the_hang_holds_the_lip_corner() -> void:
	for id in _ledge_ids():
		for i in 2:
			_hang(id, i)
			var side: int = sim.stage.ledge_side(i)
			assert_eq(f.state, S.LEDGE_HANG, "%s %d" % [id, i])
			var hand := Vector2i(f.x + side * Fighter.HANG_X, f.y - Fighter.HANG_Y)  # the hang point's grip
			assert_almost_eq(hand.x, _lip(id, i).x, TOL, "%s: the grip on ledge %d's corner, x" % [id, i])
			assert_almost_eq(hand.y, _lip(id, i).y, TOL, "%s: the grip on ledge %d's corner, y" % [id, i])
			assert_lt((f.x - _lip(id, i).x) * side, 0, "%s: he hangs off the deck, not over it" % id)


## The getups (the neutral climb and the roll; no ledge attack exists yet) end standing on the painted deck.
func test_climb_and_roll_end_on_the_painted_deck() -> void:
	for id in _ledge_ids():
		for i in 2:
			for roll: bool in [false, true]:
				_hang(id, i)
				var side: int = sim.stage.ledge_side(i)
				_hold(InputFrame.pack(InputFrame.SHIELD, 0, 0) if roll else InputFrame.pack(0, 127 * side, 0))
				_hold(N, Fighter.ROLL_FRAMES if roll else Fighter.CLIMB_FRAMES)
				var what := "%s ledge %d %s" % [id, i, "roll" if roll else "climb"]
				assert_eq([f.state, f.ground], [S.IDLE, 0], what)
				assert_almost_eq(f.y, _lip(id, i).y, TOL, what + ": on the lip's line")
				assert_gt(f.x - Fighter.HALF_W, _lip(id, 0).x - TOL, what + ": inside the left corner")
				assert_lt(f.x + Fighter.HALF_W, _lip(id, 1).x + TOL, what + ": inside the right corner")


## A slow walk stops and teeters at the painted corner, not past it on air.
func test_a_walk_teeters_at_the_painted_corner() -> void:
	for id in _ledge_ids():
		for i in 2:
			_on(id)
			var side: int = sim.stage.ledge_side(i)
			f.spawn((sim.stage.ledge_x(i) + side * 30 * SUB) / SUB, sim.stage.floor_y / SUB)
			_hold(N, 10)
			_hold(InputFrame.pack(0, -64 * side, 0), 90)
			assert_eq(f.state, S.TEETER, "%s: teeters at edge %d" % [id, i])
			assert_almost_eq(f.x, _lip(id, i).x, TOL, "%s: at the painted corner %d" % [id, i])
			assert_eq(f.y, sim.stage.floor_y, id)
