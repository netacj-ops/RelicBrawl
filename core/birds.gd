class_name Birds
extends RefCounted
## The small birds that cross back and forth high over a map the whole match. Where one is follows from the stage, the
## match's seed and the frame alone, so nothing is saved, every peer sees the same bird and a rollback finds it again.
## Sim._hit_birds() tells who struck one as a "bird" event; nothing in core/ reads that back, so a bird never touches the match.

const FROM := -100  # world px: a flight starts here, off the older maps' view, and crosses ACROSS px to the other side
const ACROSS := 680
const FIRST := Sim.START_COUNT  # none in the countdown
## Fast, some 4 seconds from side to side: a bird keeps its place in the world, as it is struck there on every PC, and the
## slower it flew the more its slide against the far sky looked like the camera carrying it (the owner: "The birds should not move with the camera").
const PAUSE := 90  # frames between two flights, about, and
const LATE := 150  # up to so many more, or less: 1.5 to 6.5 seconds
const SWAY := 1  # world px it goes up and down in SWAY_FRAMES: hardly any, or its path looks like the camera's move (the owner)
const SWAY_FRAMES := 300
## They fly over the picture of a fight on the ground, the widest (one fighter at each ledge) and one single jump
## included, and under the highest the camera goes (y -27, on a map with platforms -48): who goes up finds them there.
## None over the burning fleet, and none on the steppe and the causeway: that picture reaches the camera's top itself (the owner: "No birds there at all").
## stage: [the bird's sheet, its length in art px (2 a world px), speed in sub-pixels a frame, its height's highest and
## lowest world y, how many fly together, and where the view is wider how many world px further out a flight starts and ends]
const KINDS := {
	"montsaintmichel": ["gull", 22, 680, -7, -3, 1, 18],
	"colosseum": ["kite", 23, 640, -5, 3, 1, 18],
	"fjord": ["raven", 20, 700, -9, -7, 2, 18],
	"temple": ["ibis", 22, 720, -6, 0, 1, 18],
	"castle": ["crane", 23, 660, -6, 1, 1, 18],
	"pyramid": ["quetzal", 23, 760, -4, 3, 1, 18],
	"swamp": ["owl", 20, 560, -7, -3, 1, 18],
	"hotgates": ["hoopoe", 18, 660, 8, 15, 1, 18],
	"citadel": ["pigeon", 18, 920, -32, -29, 2, 18],
	"cloudstep": ["magpie", 21, 700, -15, -11, 1, 18],
	"oldstones": ["lapwing", 19, 680, -22, -18, 1, 18],
	"harlech": ["gull", 22, 680, -46, -36, 1, 50],
	"hohenwerfen": ["raven", 20, 700, -29, -23, 2, 50],
	"malbork": ["owl", 20, 560, -44, -34, 1, 50],
	"grove": ["magpie", 21, 640, -46, -38, 1, 50],
}


## The birds over stage `id` as the picture of game frame `frame` shows them, each [its number in the match, x, y in
## sub-pixels, the way it flies (1 right, -1 left), its frames in the air so far].
static func flying(id: String, seed_value: int, frame: int) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	var k: Array = KINDS.get(id, [])
	if k.is_empty() or frame < FIRST:
		return out
	var past: int = k[6] if k.size() > 6 else 0
	var from: int = FROM - past
	var across: int = ACROSS + 2 * past
	var long: int = across * Fighter.SUB / int(k[2])
	var each: int = long + PAUSE + LATE
	var n: int = (frame - FIRST) / each
	var dice: int = _dice(seed_value, n)
	var dir: int = 1 if (n + _dice(seed_value, -1)) & 1 == 0 else -1  # there and back
	for mate in int(k[5]):
		var age: int = (frame - FIRST) % each - dice % LATE - mate * 11
		if age < 0 or age > long:
			continue
		var x: int = from * Fighter.SUB + age * int(k[2])
		var y: int = (int(k[3]) + (dice >> 13) % (int(k[4]) - int(k[3]) + 1) + mate * 7) * Fighter.SUB
		y += SWAY * Fighter.SUB * Fixed.isin(age * 36000 / SWAY_FRAMES) / 10000
		out.append(PackedInt32Array([n * 2 + mate, x if dir > 0 else (2 * from + across) * Fighter.SUB - x, y, dir, age]))
	return out


## Where bird `b` (from flying()) can be struck, as a hurtbox for Combat.touches(): twice the tiny picture's length, so it can still be met.
static func body(id: String, b: PackedInt32Array) -> PackedInt32Array:
	var r: int = int(KINDS[id][1]) * Fighter.SUB / 4
	return PackedInt32Array([b[1] - r, b[2], b[1] + r, b[2], r, 0, 0])


## 31 even bits for flight n of a match. Its own dice: the sim's rng is never drawn from.
static func _dice(seed_value: int, n: int) -> int:
	var h: int = (seed_value ^ (n + 1) * 0x9E3779B1) & 0xFFFFFFFF
	for i in 3:
		h = ((h ^ (h >> 15)) * 0x2C1B3C6D) & 0xFFFFFFFF
	return (h ^ (h >> 16)) >> 1
