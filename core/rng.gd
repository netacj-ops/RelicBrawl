class_name Rng
extends RefCounted
## The only randomness the simulation may use (PLAN §12.2). xorshift32: shifts and xors only, masked to
## 32 bits, so every machine produces the same sequence. Never call randf()/randi() in game logic.

const MASK := 0xFFFFFFFF

var state: int = 1


func _init(seed_value: int = 1) -> void:
	set_seed(seed_value)


func set_seed(seed_value: int) -> void:
	state = seed_value & MASK
	if state == 0:
		state = 0x9E3779B9  # xorshift must never hold 0


func next_u32() -> int:
	var x: int = state
	x = (x ^ (x << 13)) & MASK
	x = x ^ (x >> 17)
	x = (x ^ (x << 5)) & MASK
	state = x
	return x


## Integer in [lo, hi], both inclusive.
## shortcut: modulo has a tiny bias for huge ranges, irrelevant below ~65k; switch to rejection sampling if needed.
func range_int(lo: int, hi: int) -> int:
	assert(hi >= lo)
	return lo + next_u32() % (hi - lo + 1)


## True with probability permille / 1000.
func chance_permille(permille: int) -> bool:
	return range_int(0, 999) < permille
