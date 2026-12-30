class_name Drawings
extends RefCounted
## A fighter's drawings one by one instead of his whole sheets: eight fighters' sheets are 2000 MB on the graphics card.
## tools/art/atlas/drawings.gd cuts every sheet and trail into its drawings before an export and packs each without loss into
## art/frames/<fighter>/<fighter>.drawings; one is unpacked as it is first shown, and the last ones stay. Without such a
## file (the tests, the editor) the whole sheets are used as before. View only.

const FILE := "res://art/frames/%s/%s.drawings"
const EDGE := 5  # clear texels round each drawing: the light looks 4 texels past his outline (fighter_light.gdshader)
const LIGHT := 4  # a light picture is a quarter of its sheet each way (tools/art/atlas/light_map.py)
const UNLIT := Color(0.5, 0.5, 0.0, 0.02)  # flat, no rim: past the light picture's end
const UNDER := {"light": UNLIT, "blood": Color.TRANSPARENT}  # what is packed with a drawing, and what lies past its end
const KEEP := 40 << 20  # bytes of unpacked drawings a fighter keeps: some 170, more than the longest held move goes round in (37 MB)
const ALL := 160 << 20  # and all fighters together: over it the longest unseen goes, whoever's, so a move that runs stays whole

static var from := FILE  # the tests' own place
static var in_memory := OS.has_feature("web")  # the browser holds the game's files in memory already: no second copy of them
var _file: FileAccess
var _start := 0  # where the packed drawings begin in it
var _bytes: PackedByteArray  # elsewhere they are read once, so that no fight waits for the disk
var _where: Dictionary  # "<sheet>|x|y|w|h" -> [offset, packed size]
var _shown: Dictionary = {}  # key -> texture, the longest unseen first
var _seen: Dictionary = {}  # key -> when it was last shown, on _clock
static var _clock := 0
static var _stores: Array[WeakRef] = []  # every fighter's
var _held := 0
var todo: Variant = null  # [sheet, part] of what is to be unpacked before the fight, the first one last (FramePlayer.unpack_next); null: not listed
static var _unpacks := -1  # the picture (Engine.get_process_frames()) in which one was last unpacked, whoever's


## Fighter `who`'s drawings, or null: he has no such file.
static func of(who: String) -> Drawings:
	var path: String = from % [who, who]
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	var d := Drawings.new()
	_stores = _stores.filter(func(w: WeakRef) -> bool: return w.get_ref() != null)
	_stores.append(weakref(d))
	d._where = file.get_var()
	d._start = file.get_position()
	if in_memory:
		d._file = file
	else:
		d._bytes = file.get_buffer(file.get_length() - d._start)
	return d


static func key(sheet: String, part: Rect2i) -> String:
	return "%s|%d|%d|%d|%d" % [sheet, part.position.x, part.position.y, part.size.x, part.size.y]


## The drawing in `part` of a sheet, EDGE texels in from its picture's corner. Null: not packed.
func picture(sheet: String, part: Rect2i) -> Texture2D:
	return _unpacked(key(sheet, part), part.size + Vector2i.ONE * EDGE * 2)


## The cut of his light picture (a texel for LIGHT x LIGHT of the sheet's) that lies under that picture; "blood": of
## his blood map, laid the same way (tools/art/atlas/blood_map.py). Null: he has none.
func light(sheet: String, part: Rect2i, what := "light") -> Texture2D:
	return _unpacked(what + "|" + key(sheet, part), light_cut(part).size)


## A drawing soon to be shown is unpacked in a picture that has nothing else to unpack. False: not yet. No blood where it is switched off.
func ahead(sheet: String, part: Rect2i) -> bool:
	for what: String in ["", "light", "blood"] if Gore.mode != Gore.OFF else ["", "light"]:
		var k: String = key(sheet, part) if what == "" else what + "|" + key(sheet, part)
		if _where.has(k) and not _shown.has(k):
			if _unpacks == Engine.get_process_frames():
				return false
			if what == "":
				picture(sheet, part)
			else:
				light(sheet, part, what)
	return true


## Which texels of a sheet's light picture a drawing takes: those under it and its clear edge, and one more all round,
## for the filter between them.
static func light_cut(part: Rect2i) -> Rect2i:
	var from_texel := Vector2i((Vector2(part.position - Vector2i.ONE * EDGE) / float(LIGHT)).floor()) - Vector2i.ONE
	var to: Vector2i = Vector2i((Vector2(part.end + Vector2i.ONE * EDGE) / float(LIGHT)).ceil()) + Vector2i.ONE
	return Rect2i(from_texel, to - from_texel)


## Where a drawing's picture begins in that cut, in the sheet's texels.
static func light_at(part: Rect2i) -> Vector2:
	return part.position - Vector2i.ONE * EDGE - light_cut(part).position * LIGHT


func _unpacked(k: String, size: Vector2i) -> Texture2D:
	var tex: Texture2D = _shown.get(k)
	if tex != null:
		_shown.erase(k)  # to the end: seen last
	else:
		if not _where.has(k):
			return null
		_unpacks = Engine.get_process_frames()
		var at: Array = _where[k]
		var raw: PackedByteArray = _packed(at[0], at[1]).decompress(size.x * size.y * 4, FileAccess.COMPRESSION_ZSTD)
		tex = ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, raw))
		_held += raw.size()
		while _held > KEEP and not _shown.is_empty():
			_drop()
		while true:
			var sum := 0
			var last: Drawings = null
			for w in _stores:
				var d: Drawings = w.get_ref()
				if d == null:
					continue
				sum += d._held
				if not d._shown.is_empty() and (last == null or d._oldest() < last._oldest()):
					last = d
			if sum <= ALL or last == null:
				break
			last._drop()
	_clock += 1
	_seen[k] = _clock
	_shown[k] = tex
	return tex


## When the longest unseen was last shown.
func _oldest() -> int:
	for k: String in _shown:
		return _seen[k]
	return _clock


## The longest unseen goes.
func _drop() -> void:
	for k: String in _shown:
		_held -= _shown[k].get_width() * _shown[k].get_height() * 4
		_shown.erase(k)
		_seen.erase(k)
		return


## How much of him is unpacked before a fight: a quarter of his share stays free for his moves.
static func share() -> int:
	return mini(KEEP, ALL / maxi(1, _stores.filter(func(w: WeakRef) -> bool: return w.get_ref() != null).size())) * 3 / 4


func _packed(at: int, size: int) -> PackedByteArray:
	if _file == null:
		return _bytes.slice(at, at + size)
	_file.seek(_start + at)
	return _file.get_buffer(size)


## Cuts and packs: `parts` is sheet -> its rects, `picture_of` gives a sheet's image, `light_of` its light or its blood picture (UNDER) or null.
static func pack(who: String, parts: Dictionary, picture_of: Callable, light_of: Callable) -> void:
	var where := {}
	var all := PackedByteArray()
	for sheet: String in parts:
		var whole: Image = picture_of.call(sheet)
		whole.convert(Image.FORMAT_RGBA8)
		var under_it := {}
		for what: String in UNDER:
			var lights: Image = light_of.call(sheet, what)
			if lights != null:
				lights.convert(Image.FORMAT_RGBA8)
				under_it[what] = lights
		for part: Rect2i in parts[sheet]:
			if where.has(key(sheet, part)):
				continue
			var one := Image.create_empty(part.size.x + EDGE * 2, part.size.y + EDGE * 2, false, Image.FORMAT_RGBA8)
			one.blit_rect(whole, part, Vector2i.ONE * EDGE)
			_add(where, all, key(sheet, part), one)
			for what: String in under_it:
				var lights: Image = under_it[what]
				var cut: Rect2i = light_cut(part)
				var under := Image.create_empty(cut.size.x, cut.size.y, false, Image.FORMAT_RGBA8)
				under.fill(UNDER[what])
				var there: Rect2i = cut.intersection(Rect2i(Vector2i.ZERO, lights.get_size()))
				under.blit_rect(lights, there, there.position - cut.position)
				_add(where, all, what + "|" + key(sheet, part), under)
	var file := FileAccess.open(from % [who, who], FileAccess.WRITE)
	file.store_var(where)
	file.store_buffer(all)
	file.close()


static func _add(where: Dictionary, all: PackedByteArray, k: String, one: Image) -> void:
	var small: PackedByteArray = one.get_data().compress(FileAccess.COMPRESSION_ZSTD)
	where[k] = [all.size(), small.size()]
	all.append_array(small)
