class_name BuildId
extends RefCounted
## The same-build check (PLAN §8.2, docs/net/DESIGN.md §6): peers on different data or code would desync, so the
## room refuses them. A hash of the data files, the commit the export step wrote, and the net protocol's version.

const PROTOCOL := 1  # raise when packets or the start message change


static func value() -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(PackedByteArray([PROTOCOL]))
	for path: String in [Tuning.PATH, Moves.PATH, "res://build_id.json"]:  # the last is absent when run from source
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()
		if not bytes.is_empty():
			ctx.update(bytes)
	return ctx.finish().hex_encode().left(16)
