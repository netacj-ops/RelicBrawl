class_name Birds
extends RefCounted
## The small birds that cross back and forth high over a map the whole match. Where one is follows from the stage, the
## match's seed and the frame alone, so nothing is saved, every peer sees the same bird and a rollback finds it again.
## Sim._hit_birds() tells who struck one as a "bird" event; nothing in core/ reads that back, so a bird never touches the match.

const FROM := -100  # world px: a flight starts here, off the widest map's view (the causeway's ends at -64), and crosses ACROSS px to the other side
const ACROSS := 680
const FIRST := Sim.START_COUNT  # none in the countdown
const PAUSE := 90  # frames between two flights, about, and
const LATE := 150  # up to so many more
## They fly over the picture of a fight on the ground, the widest (one fighter at each ledge) and one single jump
## included, and under the highest the camera goes (y -27, on a map with platforms -48): who goes up finds them there.
## None on the steppe and the causeway: that picture reaches the camera's top itself (the owner: "No birds there at all").
## stage: [the bird's sheet, its length in art px (2 a world px), speed in sub-pixels a frame, its height's highest and
## lowest world y, how far it sways up and down (px) and in how many frames, how many fly together]
const KINDS := {
	"montsaintmichel": ["gull", 22, 340, -7, -3, 2, 240, 1],
	"colosseum": ["kite", 23, 320, -5, 3, 2, 300, 1],
	"fjord": ["raven", 20, 350, -9, -7, 2, 200, 2],
	"temple": ["ibis", 22, 360, -6, 0, 2, 220, 1],
	"castle": ["crane", 23, 330, -6, 1, 2, 180, 1],
	"pyramid": ["quetzal", 23, 380, -4, 3, 4, 110, 1],
	"swamp": ["owl", 20, 280, -7, -3, 2, 170, 1],
	"hotgates": ["hoopoe", 18, 330, 8, 15, 4, 80, 1],
	"citadel": ["pigeon", 18, 460, -32, -29, 2, 130, 2],
	"cloudstep": ["magpie", 21, 350, -15, -11, 3, 140, 1],
	"oldstones": ["lapwing", 19, 340, -22, -18, 3, 95, 1],
	"quay": ["pelican", 23, 320, -24, -20, 2, 260, 1],
}


## The birds over stage `id` as the picture of game frame `frame` shows them, each [its number in the match, x, y in
## sub-pixels, the way it flies (1 right, -1 left), its frames in the air so far].
static func flying(id: String, seed_value: int, frame: int) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	var k: Array = KINDS.get(id, [])
	if k.is_empty() or frame < FIRST:
		return out
	var long: int = ACROSS * Fighter.SUB / int(k[2])
	var each: int = long + PAUSE + LATE
	var n: int = (frame - FIRST) / each
	var dice: int = _dice(seed_value, n)
	var dir: int = 1 if (n + _dice(seed_value, -1)) & 1 == 0 else -1  # there and back
	for mate in int(k[7]):
		var age: int = (frame - FIRST) % each - dice % LATE - mate * 21
		if age < 0 or age > long:
			continue
		var x: int = FROM * Fighter.SUB + age * int(k[2])
		var y: int = (int(k[3]) + (dice >> 13) % (int(k[4]) - int(k[3]) + 1) + mate * 7) * Fighter.SUB
		y += int(k[5]) * Fighter.SUB * Fixed.isin(age * 36000 / int(k[6])) / 10000
		out.append(PackedInt32Array([n * 2 + mate, x if dir > 0 else (2 * FROM + ACROSS) * Fighter.SUB - x, y, dir, age]))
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
