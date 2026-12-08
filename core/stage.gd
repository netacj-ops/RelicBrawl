class_name Stage
extends RefCounted
## M1 test stage (PLAN §10): a solid main platform with a ledge at each top corner, three thin platforms,
## blast zones just off the fixed 480 x 270 screen. All in sub-pixels. G6 builds the real stages.

const SUB := Fighter.SUB
const TOP_KO_SPEED := 1285  # 2.4 u: the top line KOs only a launch rising faster than this (MVP §5 step 8)

var floor_y: int = 200 * SUB
var floor_left: int = 90 * SUB   # the main platform is 300 px wide and 40 px deep
var floor_right: int = 390 * SUB
var floor_bottom: int = 240 * SUB
## Thin platforms as (left, right, top): jump up through them, land on top, flick down to drop through.
var platforms: Array[Vector3i] = [Vector3i(120 * SUB, 200 * SUB, 152 * SUB), Vector3i(280 * SUB, 360 * SUB, 152 * SUB),
	Vector3i(200 * SUB, 280 * SUB, 104 * SUB)]  # products in plain int, never inside a Vector3i (MVP §13)
# The M2 KO % test tunes these so side and top KOs come at similar % (PLAN §3.4).
var blast_left: int = -60 * SUB
var blast_right: int = 540 * SUB
var blast_top: int = -70 * SUB
var blast_bottom: int = 330 * SUB
var spawns_px: Array[Vector2i] = [Vector2i(150, 200), Vector2i(330, 200), Vector2i(210, 200), Vector2i(270, 200)]
var respawns_px: Array[Vector2i] = [Vector2i(150, 56), Vector2i(330, 56), Vector2i(215, 40), Vector2i(265, 40)]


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
