extends RefCounted
static var t := {}
static func add(k: String, us: int) -> void:
	var r: Array = t.get_or_add(k, [0, 0])
	r[0] += us
	r[1] += 1
