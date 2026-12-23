class_name Birds
extends RefCounted
## The small birds that now and then cross high over a map. Where one is follows from the stage, the match's seed and the
## frame alone, so nothing is saved, every peer sees the same bird and a rollback finds it again. Sim._hit_birds() tells
## who struck one as a "bird" event; nothing in core/ reads that back, so a bird never touches the match.

const FROM := -100  # world px: a flight starts here, off the widest map's view, and crosses ACROSS px
const ACROSS := 680
const FIRST := Sim.START_COUNT  # none in the countdown
## They fly over the picture of a close fight on the ground (its top is at about y 54) and low enough that the camera,
## which eases after a jump, has them in the picture when two jumps get there (its top is then at about y 5). Two far
## apart on the ground would see them too: the view hides them while nobody is up (BirdView.UP).
## stage: [the bird's sheet, its length in art px (2 a world px), speed in sub-pixels a frame, its height's highest and
## lowest world y, how far it sways up and down (px) and in how many frames, one flight in this many frames, how many fly together]
const KINDS := {
	"montsaintmichel": ["gull", 48, 340, 14, 20, 2, 240, 1700, 1],
	"colosseum": ["kite", 54, 320, 14, 20, 2, 300, 1900, 1],
	"fjord": ["raven", 46, 350, 12, 14, 2, 200, 2000, 2],
	"temple": ["ibis", 50, 360, 14, 20, 2, 220, 1800, 1],
	"castle": ["crane", 60, 330, 14, 20, 2, 180, 2000, 1],
	"pyramid": ["quetzal", 56, 380, 14, 20, 4, 110, 1800, 1],
	"causeway": ["cormorant", 50, 450, 14, 20, 1, 160, 1700, 1],
	"swamp": ["owl", 44, 280, 14, 20, 2, 170, 2000, 1],
	"hotgates": ["hoopoe", 38, 330, 14, 20, 4, 80, 1700, 1],
	"citadel": ["pigeon", 36, 460, 12, 14, 2, 130, 1800, 2],
	"cloudstep": ["magpie", 52, 350, 14, 20, 3, 140, 1800, 1],
	"oldstones": ["lapwing", 40, 340, 14, 20, 3, 95, 1700, 1],
	"steppe": ["eagle", 64, 290, 14, 20, 2, 420, 2200, 1],
	"quay": ["pelican", 60, 320, 14, 20, 2, 260, 2000, 1],
}


## The birds over stage `id` as the picture of game frame `frame` shows them, each [its number in the match, x, y in
## sub-pixels, the way it flies (1 right, -1 left), its frames in the air so far].
static func flying(id: String, seed_value: int, frame: int) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	var k: Array = KINDS.get(id, [])
	if k.is_empty() or frame < FIRST:
		return out
	var n: int = (frame - FIRST) / int(k[7])
	var dice: int = _dice(seed_value, n)
	var long: int = ACROSS * Fighter.SUB / int(k[2])
	for mate in int(k[8]):
		var age: int = (frame - FIRST) % int(k[7]) - dice % (int(k[7]) - long - 60) - mate * 21
		if age < 0 or age > long:
			continue
		var dir: int = 1 if (dice >> 12) & 1 == 0 else -1
		var x: int = FROM * Fighter.SUB + age * int(k[2])
		var y: int = (int(k[3]) + (dice >> 13) % (int(k[4]) - int(k[3]) + 1) + mate * 7) * Fighter.SUB
		y += int(k[5]) * Fighter.SUB * Fixed.isin(age * 36000 / int(k[6])) / 10000
		out.append(PackedInt32Array([n * 2 + mate, x if dir > 0 else (2 * FROM + ACROSS) * Fighter.SUB - x, y, dir, age]))
	return out


## Where bird `b` (from flying()) can be struck, as a hurtbox for Combat.touches(): its body and the roots of its wings.
static func body(id: String, b: PackedInt32Array) -> PackedInt32Array:
	var r: int = int(KINDS[id][1]) * Fighter.SUB / 6
	return PackedInt32Array([b[1] - r, b[2], b[1] + r, b[2], r, 0, 0])


## 31 even bits for flight n of a match. Its own dice: the sim's rng is never drawn from.
static func _dice(seed_value: int, n: int) -> int:
	var h: int = (seed_value ^ (n + 1) * 0x9E3779B1) & 0xFFFFFFFF
	for i in 3:
		h = ((h ^ (h >> 15)) * 0x2C1B3C6D) & 0xFFFFFFFF
	return (h ^ (h >> 16)) >> 1
