class_name Boxes
extends RefCounted
## A fighter's baked boxes (FEEL_SPEC_v2 2.2; decisions 63, 64): content/boxes/<fighter>.json, made from his drawings
## by tools/art/boxes/bake.py and checked by check_boxes.py. Per animation and drawing: the body you can hit as capsules
## with one radius per part, the blade as a hilt-to-tip line, and the in-between blades from the drawing before.
## Fighter.hurtboxes() reads the bodies of the fighters in DRAWN; the blades are only the F1 overlay's (view/main.gd).
## Version 2 (tools/art/boxes/bodies.py) has bodies only, a radius on every capsule, the loops, and for the ledge drawings
## the stage corner they hang from. The file holds whole art px from the feet, x forward, y up negative; everything
## here is sub-pixels (art px * SUB / scale), integers only. A file with any error loads as no boxes at all.

const DIR := "res://content/boxes/"
const VERSION := 2  # and 1, the Ronin's and the Gladiator's
const DRAWN: PackedStringArray = ["celtic_champion", "chief", "han_vanguard", "huscarl", "immortal", "impi", "jaguar", "knight", "legionary", "medjay", "monk", "pirate", "ronin", "shinobi"]  # the Gladiator keeps the column until he is cut
const MAX_CELLS := 255  # a frame's drawing is one byte

static var _kept: Dictionary = {}  # fighter -> Boxes, read once for every Sim

var errors := PackedStringArray()
var fighter := ""
var parts := PackedStringArray()
var radii := PackedInt32Array()  # one per part, sub-pixels
var anims: Dictionary = {}  # name -> Anim


class Anim:
	var length := 1
	var loop := false
	var corner := PackedInt32Array()  # its feet from the stage's corner, sub-pixels, x forward; and the frame from which he is at his own place again
	var steady := false  # one set for the whole animation (stand, walk, jump...)
	var cell_at := PackedByteArray()  # game frame -> drawing
	var hurt := PackedInt32Array()  # rows of 6: ax, ay, bx, by, radius, part; facing right, from the feet
	var hurt_from := PackedInt32Array()  # drawing -> its first row; one more entry than drawings
	var box := PackedInt32Array()  # 4 a drawing: left, top, right, bottom of its hurt set
	var blade := PackedInt32Array()  # 4 a drawing: hilt x, y, tip x, y
	var has_blade := PackedByteArray()
	var sweep := PackedInt32Array()  # rows of 4, as blade
	var sweep_from := PackedInt32Array()


## The body his hurtboxes follow, or null: he keeps the column.
static func of(who: String) -> Boxes:
	if not who in DRAWN:
		return null
	if not _kept.has(who):
		_kept[who] = from_file(who)
	var b: Boxes = _kept[who]
	return b if b.errors.is_empty() else null


## His body in his taunt (content/boxes/taunt/), or null.
static func of_taunt(who: String) -> Boxes:
	var key := "taunt/" + who
	if not _kept.has(key):
		_kept[key] = from_file(key)
	var b: Boxes = _kept[key]
	return b if b.has("taunt") else null


static func from_file(who: String, dir: String = DIR) -> Boxes:
	var path: String = dir + who + ".json"
	var b := Boxes.new()
	b.fighter = who
	if not FileAccess.file_exists(path):
		b.errors.append("%s was not found." % path)
		return b
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		b.errors.append("%s, line %d: %s" % [path.get_file(), json.get_error_line() + 1, json.get_error_message()])
		return b
	if typeof(json.data) != TYPE_DICTIONARY:
		b.errors.append("%s is not a boxes file." % path.get_file())
		return b
	return from_dict(json.data)


## The parsed JSON. Tests build theirs in code.
static func from_dict(data: Dictionary) -> Boxes:
	var b := Boxes.new()
	b.fighter = str(data.get("fighter", ""))
	b._read(data)
	if not b.errors.is_empty():  # half a table would be boxes nobody baked
		b.anims = {}
	return b


func _read(data: Dictionary) -> void:
	if not Tuning._whole(data.get("version")) or int(data.version) < 1 or int(data.version) > VERSION:
		errors.append("The boxes file is version %s; this build reads up to %d." % [str(data.get("version")), VERSION])
		return
	if not Tuning._whole(data.get("scale")) or int(data.scale) < 1 or Fighter.SUB % int(data.scale) != 0:
		errors.append("\"scale\" must be a whole number that divides %d." % Fighter.SUB)
		return
	var k: int = Fighter.SUB / int(data.scale)
	if int(data.version) == 2:
		_read_anims(data.get("anims"), k, true)
		return
	var names: Variant = data.get("parts")
	var sizes: Variant = data.get("radii")
	if typeof(names) != TYPE_ARRAY or typeof(sizes) != TYPE_ARRAY or names.size() != sizes.size() or names.is_empty():
		errors.append("\"parts\" and \"radii\" must be lists of the same length.")
		return
	for i: int in names.size():
		parts.append(str(names[i]))
		if not Tuning._whole(sizes[i]) or int(sizes[i]) < 1:
			errors.append("radii: %s must be a whole number above 0." % str(sizes[i]))
			return
		radii.append(int(sizes[i]) * k)
	_read_anims(data.get("anims"), k, false)


func _read_anims(list: Variant, k: int, bodies: bool) -> void:
	if typeof(list) != TYPE_DICTIONARY:
		errors.append("There is no \"anims\" list.")
		return
	for key: Variant in list:
		var a: Anim = _read_anim(str(key), list[key], k, bodies)
		if a != null:
			anims[str(key)] = a


func _read_anim(anim: String, e: Variant, k: int, bodies: bool) -> Anim:
	if typeof(e) != TYPE_DICTIONARY or typeof(e.get("at")) != TYPE_ARRAY or typeof(e.get("cells")) != TYPE_ARRAY or not Tuning._whole(e.get("len")):
		errors.append("%s: needs \"at\", \"len\" and \"cells\"." % anim)
		return null
	var a := Anim.new()
	a.length = int(e.len)
	a.steady = e.get("static", false) == true
	a.loop = e.get("loop", false) == true
	for v: Variant in e.get("corner", []):
		if not Tuning._whole(v):
			errors.append("%s: \"corner\" must be whole numbers." % anim)
			return null
		a.corner.append(int(v) * (k if a.corner.size() < 2 else 1))
	var at: Array = e.at
	var cells: Array = e.cells
	if a.length < 1 or cells.is_empty() or cells.size() != at.size() or cells.size() > MAX_CELLS:
		errors.append("%s: %d drawings for %d start frames (1 to %d of each, and a len of 1 or more)." % [anim, cells.size(), at.size(), MAX_CELLS])
		return null
	for i: int in at.size():
		if not Tuning._whole(at[i]) or int(at[i]) != (0 if i == 0 else maxi(int(at[i]), int(at[i - 1]) + (0 if bodies else 1))) or (int(at[i]) >= a.length and not bodies):
			errors.append("%s: \"at\" must start at 0, rise, and stay under len." % anim)
			return null
	a.cell_at.resize(a.length)
	var c := 0
	for t: int in a.length:
		while c + 1 < at.size() and int(at[c + 1]) <= t:  # of two bodies from the same frame on, the view shows the last too
			c += 1
		a.cell_at[t] = c
	for i: int in cells.size():
		var where: String = "%s drawing %d" % [anim, i]
		var cell: Variant = cells[i]
		if bodies:
			if not _read_body(a, cell, k, where):
				return null
			continue
		if typeof(cell) != TYPE_DICTIONARY or typeof(cell.get("hurt")) != TYPE_ARRAY or typeof(cell.get("sweep")) != TYPE_ARRAY:
			errors.append("%s: needs \"hurt\", \"box\", \"blade\" and \"sweep\"." % where)
			return null
		a.hurt_from.append(a.hurt.size() / 6)
		for row: Variant in cell.hurt:
			if not _row(row, 5, where + " hurt") or int(row[4]) < 0 or int(row[4]) >= radii.size():
				errors.append("%s: a hurt row is [ax, ay, bx, by, part] with a part from 0 to %d." % [where, radii.size() - 1])
				return null
			for j: int in 4:
				a.hurt.append(int(row[j]) * k)
			a.hurt.append(radii[int(row[4])])
			a.hurt.append(int(row[4]))
		if not _row(cell.get("box"), 4, where + " box"):
			return null
		for j: int in 4:
			a.box.append(int(cell.box[j]) * k)
		var blade: Variant = cell.get("blade")
		a.has_blade.append(0 if blade == null else 1)
		if blade != null and not _row(blade, 4, where + " blade"):
			return null
		for j: int in 4:
			a.blade.append(0 if blade == null else int(blade[j]) * k)
		a.sweep_from.append(a.sweep.size() / 4)
		for row: Variant in cell.sweep:
			if not _row(row, 4, where + " sweep"):
				return null
			for j: int in 4:
				a.sweep.append(int(row[j]) * k)
	a.hurt_from.append(a.hurt.size() / 6)
	a.sweep_from.append(a.sweep.size() / 4)
	return a


## A version 2 drawing: a list of [ax, ay, bx, by, r], at least one.
func _read_body(a: Anim, cell: Variant, k: int, where: String) -> bool:
	if typeof(cell) != TYPE_ARRAY or cell.is_empty():
		errors.append("%s: needs a list of capsules." % where)
		return false
	a.hurt_from.append(a.hurt.size() / 6)
	a.sweep_from.append(0)
	a.has_blade.append(0)
	for row: Variant in cell:
		if not _row(row, 5, where) or int(row[4]) < 1:
			errors.append("%s: a capsule is [ax, ay, bx, by, r] with r above 0." % where)
			return false
		for v: Variant in row:
			a.hurt.append(int(v) * k)
		a.hurt.append(0)
	return true


## A list of `n` whole numbers, or an error line: 10.5 art px would be a fraction of a sub-pixel on some other scale.
func _row(row: Variant, n: int, where: String) -> bool:
	if typeof(row) != TYPE_ARRAY or row.size() != n:
		errors.append("%s: must be a list of %d numbers." % [where, n])
		return false
	for v: Variant in row:
		if not Tuning._whole(v):
			errors.append("%s: %s must be a whole number." % [where, str(v)])
			return false
	return true


func has(anim: String) -> bool:
	return anims.has(anim)


## One set for the whole animation: his place in it need not be known.
func steady(anim: String) -> bool:
	return anims.has(anim) and anims[anim].steady


func length(anim: String) -> int:
	return anims[anim].length if anims.has(anim) else 1


## The drawing on game frame t of an animation (a loop goes round, the others hold their last one, as the view); 0 for a steady one.
func cell(anim: String, t: int) -> int:
	var a: Anim = anims[anim]
	return 0 if a.steady else a.cell_at[posmod(t, a.length) if a.loop else clampi(t, 0, a.length - 1)]


## The body on that drawing, for a fighter with his feet at (x, y) drawn facing `face`: rows
## [ax, ay, bx, by, r, part], world sub-pixels, the first six of Fighter.hurtboxes()'s seven.
func hurt_rows(anim: String, c: int, x: int, y: int, face: int) -> Array[PackedInt32Array]:
	var a: Anim = anims[anim]
	var out: Array[PackedInt32Array] = []
	for n: int in range(a.hurt_from[c], a.hurt_from[c + 1]):
		var i: int = n * 6
		out.append(PackedInt32Array([x + face * a.hurt[i], y + a.hurt[i + 1], x + face * a.hurt[i + 2], y + a.hurt[i + 3],
			a.hurt[i + 4], a.hurt[i + 5]]))
	return out


## The blade on that drawing as [hilt x, hilt y, tip x, tip y], or empty when none is drawn. It has no radius: a
## move's hitbox brings its own.
func blade_row(anim: String, c: int, x: int, y: int, face: int) -> PackedInt32Array:
	var a: Anim = anims[anim]
	if a.has_blade[c] == 0:
		return PackedInt32Array()
	var i: int = c * 4
	return PackedInt32Array([x + face * a.blade[i], y + a.blade[i + 1], x + face * a.blade[i + 2], y + a.blade[i + 3]])


## The in-between blades from the drawing before this one, same row as blade_row(); none unless both are swing drawings.
func sweep_rows(anim: String, c: int, x: int, y: int, face: int) -> Array[PackedInt32Array]:
	var a: Anim = anims[anim]
	var out: Array[PackedInt32Array] = []
	for n: int in range(a.sweep_from[c], a.sweep_from[c + 1]):
		var i: int = n * 4
		out.append(PackedInt32Array([x + face * a.sweep[i], y + a.sweep[i + 1], x + face * a.sweep[i + 2], y + a.sweep[i + 3]]))
	return out
