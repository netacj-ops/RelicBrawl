extends RefCounted
static var t := {}
static func add(k: String, us: int) -> void:
	var r: Array = t.get_or_add(k, [0, 0])
	r[0] += us
	r[1] += 1
static func got(path: String) -> Variant:
	var t0 := Time.get_ticks_usec()
	var had: bool = ResourceLoader.has_cached(path)
	var out: Variant = load(path)
	add("LOAD%s %s" % ["" if had else " COLD", path.get_file()], Time.get_ticks_usec() - t0)
	return out
