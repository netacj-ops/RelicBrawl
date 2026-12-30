extends GutTest
## Every stage's floor runs along the middle of its painted deck, its ledges on the deck's painted sides there (the
## owner: "they are not in the middle of the 3d stage", "the ledging on the maps that looks 3d is broked"): core/stage.gd's
## DECKS against the measured row, for the ledges, grab, hang, getups and teeter. Ledge rules on the usual stage stay in
## tests/core/test_movement.gd and test_ledge.gd.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const TOL := 2 * SUB  # 2 game px
## The painted deck's sides on its middle row, art px (2 a game px): [left x, right x, the row halfway between the deck's
## back edge and the first row of its front face], read at 6x from far.png under main.png at their stage.json `at` (±1 to 2 art px). The causeway's ends lie off screen and
## are a walk-off: only its y counts.
const DECK_ART := {"colosseum": [196, 763, 404], "fjord": [192, 773, 398], "temple": [194, 768, 396],
	"castle": [188, 773, 402], "pyramid": [192, 770, 408], "swamp": [180, 780, 400], "causeway": [-16, 959, 400],
	# the seven new maps: fitted by tools/art/stages/build_maps6.py, measured by tests/view/test_new_maps.gd
	"cloudstep": [190, 770, 400], "hotgates": [240, 720, 400], "steppe": [120, 840, 400], "citadel": [160, 800, 400],
	"oldstones": [180, 780, 400], "quay": [-600, 900, 400], "montsaintmichel": [180, 780, 400],
	"harlech": [60, 900, 400], "hohenwerfen": [114, 846, 400], "malbork": [72, 888, 400], "grove": [64, 896, 400], "fleet": [150, 810, 400]}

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


## Deck side i (0 left, 1 right) of stage id, sub-pixels.
func _side(id: String, i: int) -> Vector2i:
	var l: Array = DECK_ART[id]
	return Vector2i(int(l[i]) * SUB / 2, int(l[2]) * SUB / 2)


func _ledge_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in StageView.IDS:
		if not Stage.new(id).walk_off:
			out.append(id)
	return out


## Stage id's ledges: a floor that runs on to the left past the kill line has the right one only (Stage.OPEN_LEFT).
func _ledges(id: String) -> Array:
	return [1] if Stage.OPEN_LEFT.has(id) else [0, 1]


## Falls into ledge i's grab box from 10 px out and 5 px below, as test_movement.gd's _hang_left.
func _hang(id: String, i: int) -> void:
	_on(id)
	var st: Stage = sim.stage
	f.spawn((st.ledge_x(i) - st.ledge_side(i) * 10 * SUB) / SUB, st.floor_y / SUB + 5)
	assert_true(_wait_for(S.LEDGE_HANG, 30), "%s: grabs ledge %d" % [id, i])
	_hold(N, Fighter.ledge_wait(1))  # snapped, and the options are open


func test_every_stage_is_measured() -> void:
	for id: String in StageView.IDS:
		assert_true(DECK_ART.has(id), "%s: its painted deck is measured here" % id)


func test_every_ledge_and_floor_sits_on_the_painted_side() -> void:
	for id: String in StageView.IDS:
		var st := Stage.new(id)
		assert_almost_eq(st.floor_y, _side(id, 0).y, TOL, "%s: the walking line is mid-deck" % id)
		if st.walk_off:
			continue
		for i in 2:
			assert_almost_eq(st.ledge_x(i), _side(id, i).x, TOL, "%s: ledge %d at the deck's side" % [id, i])
			assert_almost_eq(st.surface_end(0, -st.ledge_side(i)), _side(id, i).x, TOL, "%s: the edge stop %d" % [id, i])


func test_the_hang_holds_the_deck_side() -> void:
	for id in _ledge_ids():
		for i in _ledges(id):
			_hang(id, i)
			var side: int = sim.stage.ledge_side(i)
			assert_eq(f.state, S.LEDGE_HANG, "%s %d" % [id, i])
			var hand := Vector2i(f.x + side * Fighter.HANG_X, f.y - Fighter.HANG_Y)  # the hang point's grip
			assert_almost_eq(hand.x, _side(id, i).x, TOL, "%s: the grip on ledge %d's corner, x" % [id, i])
			assert_almost_eq(hand.y, _side(id, i).y, TOL, "%s: the grip on ledge %d's corner, y" % [id, i])
			assert_lt((f.x - _side(id, i).x) * side, 0, "%s: he hangs off the deck, not over it" % id)


## The getups (the neutral climb and the roll; no ledge attack exists yet) end standing on the painted deck.
func test_climb_and_roll_end_on_the_painted_deck() -> void:
	for id in _ledge_ids():
		for i in _ledges(id):
			for roll: bool in [false, true]:
				_hang(id, i)
				var side: int = sim.stage.ledge_side(i)
				_hold(InputFrame.pack(InputFrame.SHIELD, 0, 0) if roll else InputFrame.pack(0, 127 * side, 0))
				_hold(N, Fighter.ROLL_FRAMES if roll else Fighter.CLIMB_FRAMES)
				var what := "%s ledge %d %s" % [id, i, "roll" if roll else "climb"]
				assert_eq([f.state, f.ground], [S.IDLE, 0], what)
				assert_almost_eq(f.y, _side(id, i).y, TOL, what + ": on the deck's line")
				assert_gt(f.x - Fighter.HALF_W, _side(id, 0).x - TOL, what + ": inside the left corner")
				assert_lt(f.x + Fighter.HALF_W, _side(id, 1).x + TOL, what + ": inside the right corner")


## A slow walk stops and teeters at the painted corner, not past it on air.
func test_a_walk_teeters_at_the_painted_corner() -> void:
	for id in _ledge_ids():
		for i in _ledges(id):
			_on(id)
			var side: int = sim.stage.ledge_side(i)
			f.spawn((sim.stage.ledge_x(i) + side * 30 * SUB) / SUB, sim.stage.floor_y / SUB)
			_hold(N, 10)
			_hold(InputFrame.pack(0, -64 * side, 0), 90)
			assert_eq(f.state, S.TEETER, "%s: teeters at edge %d" % [id, i])
			assert_almost_eq(f.x, _side(id, i).x, TOL, "%s: at the painted corner %d" % [id, i])
			assert_eq(f.y, sim.stage.floor_y, id)
