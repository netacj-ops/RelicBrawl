class_name Stage
extends RefCounted
## The stage's layout (MVP §1.3, §4.7): a solid main platform with a ledge at each top corner and no thin platforms
## (the owner's pick), blast zones well off the camera's widest view (view/fight_camera.gd). All in sub-pixels. Every stage in
## view/stage_view.gd's IDS has this layout, at the middle of its painted deck (DECKS), but the causeway: its floor runs from screen edge to
## screen edge and its ends are no ledges, a walk-off (MVP §1.3). Its art/stages/<id>/stage.json `geometry` matches (tests/view/test_stages.gd).

const SUB := Fighter.SUB
const TOP_KO_SPEED := 1285  # 2.4 u: the top line KOs only a launch rising faster than this (MVP §5 step 8)
const FLOOR_LEFT := 90 * SUB  # the usual main platform, 300 px wide and 40 px deep: the tuning's blast lines are for it
const FLOOR_RIGHT := 390 * SUB

var floor_y: int = 200 * SUB
var floor_left: int = FLOOR_LEFT
var floor_right: int = FLOOR_RIGHT
var floor_bottom: int = 240 * SUB
## Thin platforms as (left, right, top): jump up through them, land on top, flick down to drop through. None here
## (MVP §1.3); the platform tests add the old three (tests/core/stage_fixture.gd).
var platforms: Array[Vector3i] = []  # products in plain int, never inside a Vector3i (MVP §13)
# The M2 KO % test tunes these so side and top KOs come at similar % (PLAN §3.4).
var blast_left: int = -150 * SUB
var blast_right: int = 630 * SUB
var blast_top: int = -150 * SUB
var blast_bottom: int = 410 * SUB
var spawns_px: Array[Vector2i] = [Vector2i(150, 200), Vector2i(330, 200), Vector2i(210, 200), Vector2i(270, 200)]
var respawns_px: Array[Vector2i] = [Vector2i(150, 76), Vector2i(330, 76), Vector2i(215, 76), Vector2i(265, 76)]  # 76: his head, tag and a margin fit under the top (the visual audit)
## The main platform's ends are no ledges: a walk goes off them, none is grabbed, and the side blast lines move out
## with them (Sim.apply_tuning).
var walk_off := false
var id := ""  # the layout's name (DECKS, THIN, MOVING)
## Settings, not state: with hazards off the moving platform stands at its rest place (the rules' Hazards row).
var hazards := true


## Each painted stage's main platform, px: [left, right, top]. The top is the row halfway between the drawn deck's back
## edge and its front lip, as Ultimate's fighters stand mid-stage (the owner: "they are not in the middle of the 3d
## stage"), and the ends are the deck's painted sides on that row (far.png and main.png together, art px / 2), so the
## ledges, the hang, the getups, the edge stop and the teeter sit on the paint (the owner: "the ledging on the maps that
## looks 3d is broked"). tests/core/test_ledges.gd holds the measured row. The swamp's flat
## front already is the usual layout, which the default id "" keeps.
const DECKS := {"colosseum": [98, 382, 202], "fjord": [96, 386, 199], "temple": [97, 384, 198],
	"castle": [94, 387, 201], "pyramid": [96, 385, 204], "causeway": [0, 480, 200],
	# the seven maps of 22 December: their drawings are fitted to these numbers (tools/art/stages/build_maps6.py)
	"cloudstep": [95, 385, 200], "hotgates": [120, 360, 200], "steppe": [60, 420, 200],
	"citadel": [80, 400, 200], "oldstones": [90, 390, 200], "quay": [-300, 450, 200], "montsaintmichel": [90, 390, 200],
	# the five large maps of 29 December, by the same script
	"harlech": [30, 450, 200], "hohenwerfen": [57, 423, 200], "malbork": [36, 444, 200], "grove": [32, 448, 200], "fleet": [75, 405, 200]}
## A floor that runs on to the left past its kill line, with a ledge at the right only (the owner: "the bridge goes all the way
## to the left"): the px where its left end counts to be, for the kill line, the starts and the way to face. 88, about
## the usual floor's: the kill line lies at -152, 40 px outside the widest picture, so nobody fights on far outside it.
const OPEN_LEFT := {"quay": 88}
## Each stage's thin platforms, px: [left, right, top]. At most 46 px over the surface below (one full hop for every
## fighter) or 78 and more (two jumps for everybody), 10 px or more in from the ledges, none over a ledge.
const THIN := {"cloudstep": [[125, 195, 156], [285, 355, 156], [205, 275, 112]], "citadel": [[96, 179, 157], [299, 374, 120]],
	"oldstones": [[106, 178, 155], [301, 375, 155]], "quay": [[204, 276, 154]],
	"hohenwerfen": [[166, 314, 154]], "malbork": [[57, 152, 154], [328, 423, 154]], "grove": [[56, 196, 154]],
	"fleet": [[110, 180, 154], [300, 370, 154]]}
## Respawn x per seat where the usual four would come down onto a high platform (the plate is 24 px wide, a drawn
## fighter 44.5 px tall): 56 px above every platform, or 24 px outside its ends (tests/core/test_stage_maps.gd).
const RESPAWN_X := {"citadel": [150, 264, 214, 239], "cloudstep": [150, 330, 180, 300]}
## The same for five to eight fighters, left to right; a stage that is not here has them CROWD_BACK apart round the middle.
const CROWD_X := {"citadel": [105, 129, 153, 177, 201, 225, 249, 273], "cloudstep": [109, 133, 157, 181, 299, 323, 347, 371]}
const CROWD_GAP := 44  # px between two of five to eight fighters at the start, closer where the floor is short,
const CROWD_IN := 20   # whose outer ones stand this far from its ends
const CROWD_BACK := 26
const CROWD_ROOM := 45  # px of floor and platforms each of them needs: a map with less is not offered (holds())
## The one moving platform a stage may have: its number in `platforms`. It rides from MOVE_ENDS.x to MOVE_ENDS.y (its
## left end, px) and back in MOVE_ROUND frames, MOVE_STEP sub-pixels a frame, resting MOVE_REST frames at each end.
const MOVING := {"quay": 0}
const MOVE_ENDS := Vector2i(104, 304)
const MOVE_STEP := 64  # a quarter px: a quarter of walking pace
const MOVE_REST := 100
const MOVE_ROUND := 1800  # 400 out to the left end, the rest, 800 across, the rest, 400 back to the middle


## Stage `id`'s layout (StageView.IDS); any other id, or none, is the usual one. `thin` false (the rules' platforms): its
## main deck alone, with the usual places to come back.
func _init(id := "", thin := true) -> void:
	var l: Array = DECKS.get(id, [])
	if not l.is_empty():
		floor_left = l[0] * SUB
		floor_right = l[1] * SUB
		floor_y = l[2] * SUB
		for i in spawns_px.size():
			spawns_px[i] = Vector2i(spawns_px[i].x, l[2])
	self.id = id
	for p: Array in (THIN.get(id, []) if thin else []):
		platforms.append(Vector3i(p[0] * SUB, p[1] * SUB, p[2] * SUB))
	var rx: Array = RESPAWN_X.get(id, []) if thin else []
	for i in rx.size():
		respawns_px[i] = Vector2i(rx[i], respawns_px[i].y)
	# the Drowned Causeway: one floor from screen edge to screen edge (MVP §1.3); its painted ends lie off screen
	walk_off = id == "causeway"


## Where the floor's left end counts to be: its own, or OPEN_LEFT's.
func deck_left() -> int:
	return int(OPEN_LEFT[id]) * SUB if OPEN_LEFT.has(id) else floor_left


## Whether stage `id` has the room for `n` fighters: always for up to four. Its platforms count, also for who plays without them.
static func holds(id: String, n: int) -> bool:
	var d: Array = DECKS.get(id, [90, 390])
	var room: int = d[1] - d[0]
	for p: Array in THIN.get(id, []):
		room += p[1] - p[0]
	return n <= 4 or room >= CROWD_ROOM * n


## Places for `n` fighters, five to eight: a row on the floor and one over it, the seats dealt from the outside in and
## left, right in turn, as the usual four are.
func crowd(n: int) -> void:
	var middle: int = (deck_left() + floor_right) / SUB  # twice the middle: whole numbers
	var gap: int = mini(CROWD_GAP, ((floor_right - deck_left()) / SUB - 2 * CROWD_IN) / (n - 1)) / 2 * 2  # even: the row is its own mirror
	var up: int = respawns_px[0].y
	var back: Array = CROWD_X.get(id, []) if not platforms.is_empty() else []
	spawns_px.clear()
	respawns_px.clear()
	for i in n:
		var k: int = i / 2 if i % 2 == 0 else n - 1 - i / 2  # his place from the left
		spawns_px.append(Vector2i((middle + (2 * k - n + 1) * gap) / 2, floor_y / SUB))
		var b: int = i / 2 if i % 2 == 0 else 7 - i / 2
		respawns_px.append(Vector2i(back[b] if not back.is_empty() else (middle + (2 * k - n + 1) * CROWD_BACK) / 2, up))


## The moving platform's left end at `frame`, sub-pixels: its rest place with hazards off. A function of the frame
## alone, so nothing of it is saved: Sim.load_state puts it back by the frame.
func moving_left(frame: int) -> int:
	var rest: int = THIN[id][MOVING[id]][0] * SUB
	if not hazards:
		return rest
	var t: int = posmod(frame, MOVE_ROUND)
	var out: int = (rest - MOVE_ENDS.x * SUB) / MOVE_STEP  # frames from the rest place to the left end
	var across: int = (MOVE_ENDS.y - MOVE_ENDS.x) * SUB / MOVE_STEP
	if t < out:
		return rest - t * MOVE_STEP
	if t < out + MOVE_REST:
		return MOVE_ENDS.x * SUB
	if t < out + MOVE_REST + across:
		return MOVE_ENDS.x * SUB + (t - out - MOVE_REST) * MOVE_STEP
	if t < out + 2 * MOVE_REST + across:
		return MOVE_ENDS.y * SUB
	return MOVE_ENDS.y * SUB - (t - out - 2 * MOVE_REST - across) * MOVE_STEP


## Puts the moving platform where it is at `frame`; a stage without one, nothing. Sim.step calls it first, Sim.load_state last.
func at_frame(frame: int) -> void:
	if not MOVING.has(id) or platforms.is_empty():
		return
	var p: Vector3i = platforms[MOVING[id]]
	var left: int = moving_left(frame)
	platforms[MOVING[id]] = Vector3i(left, left + p.y - p.x, p.z)


## Past the left, right or bottom line, or above the top one while launched upward faster than 2.4 u (MVP §5 step 8).
## A directional air dodge moves by kb_speed but is not a launch.
func outside_blast_zone(f: Fighter) -> bool:
	if f.x < blast_left or f.x > blast_right or f.y > blast_bottom:
		return true
	return (f.y < blast_top and f.kb_speed * Fixed.isin(f.kb_angle) / 10000 > TOP_KO_SPEED
		and not (f.state == Fighter.State.AIR_DODGE and f.dodged == 2))


## The highest surface a point falling from from_y to to_y crossed: 0 main, k + 1 thin platform k, or -1.
## With thin false only the main platform counts (holding down passes through the others).
func landing(x: int, from_y: int, to_y: int, thin := true) -> int:
	var found := -1
	var found_y := to_y + 1
	if from_y <= floor_y and to_y >= floor_y and x >= floor_left and x <= floor_right:
		found = 0
		found_y = floor_y
	if not thin:
		return found
	for k in platforms.size():
		var p: Vector3i = platforms[k]
		if from_y <= p.z and to_y >= p.z and x >= p.x and x <= p.y and p.z < found_y:
			found = k + 1
			found_y = p.z
	return found


func surface_y(ground: int) -> int:
	return floor_y if ground == 0 else platforms[ground - 1].z


## The x of surface g's left end (dir < 0) or right end (dir > 0).
func surface_end(g: int, dir: int) -> int:
	if g == 0:
		return floor_left if dir < 0 else floor_right
	var p: Vector3i = platforms[g - 1]
	return p.x if dir < 0 else p.y


func on_surface(ground: int, x: int) -> bool:
	if ground == 0:
		return x >= floor_left and x <= floor_right
	var p: Vector3i = platforms[ground - 1]
	return x >= p.x and x <= p.y


## Ledges are the main platform's top corners: 0 left, 1 right.
func ledge_x(i: int) -> int:
	return floor_left if i == 0 else floor_right


## Which way the stage is from ledge i.
func ledge_side(i: int) -> int:
	return 1 if i == 0 else -1
