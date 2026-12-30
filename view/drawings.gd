class_name Drawings
extends RefCounted
## A fighter's drawings one by one instead of his whole sheets: eight fighters' sheets are 2000 MB on the graphics card.
## tools/art/atlas/drawings.gd cuts every sheet and trail into its drawings before an export and packs each without loss into
## art/frames/<fighter>/<fighter>.drawings; one is unpacked as it is first shown, and the last ones stay. Without such a
## file (the tests, the editor) the whole sheets are used as before. View only.

const FILE := "res://art/frames/%s/%s.drawings"
const EDGE := 5  # clear texels round each drawing: the light looks 4 texels past his outline (fighter_light.gdshader)
const KEEP := 12 << 20  # bytes of unpacked drawings a fighter keeps: some fifty

static var from := FILE  # the tests' own place
static var in_memory := OS.has_feature("web")  # the browser holds the game's files in memory already: no second copy of them
var _file: FileAccess
var _start := 0  # where the packed drawings begin in it
var _bytes: PackedByteArray  # elsewhere they are read once, so that no fight waits for the disk
var _where: Dictionary  # "<sheet>|x|y|w|h" -> [offset, packed size]
var _shown: Dictionary = {}  # key -> texture, the longest unseen first
var _held := 0


## Fighter `who`'s drawings, or null: he has no such file.
static func of(who: String) -> Drawings:
	var path: String = from % [who, who]
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	var d := Drawings.new()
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
	var k: String = key(sheet, part)
	var tex: Texture2D = _shown.get(k)
	if tex != null:
		_shown.erase(k)  # to the end: seen last
	else:
		if not _where.has(k):
			return null
		var size: Vector2i = part.size + Vector2i.ONE * EDGE * 2
		var at: Array = _where[k]
		var raw: PackedByteArray = _packed(at[0], at[1]).decompress(size.x * size.y * 4, FileAccess.COMPRESSION_ZSTD)
		tex = ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, raw))
		_held += raw.size()
		while _held > KEEP and not _shown.is_empty():
			var old: Texture2D = _shown[_shown.keys()[0]]
			_held -= old.get_width() * old.get_height() * 4
			_shown.erase(_shown.keys()[0])
	_shown[k] = tex
	return tex


func _packed(at: int, size: int) -> PackedByteArray:
	if _file == null:
		return _bytes.slice(at, at + size)
	_file.seek(_start + at)
	return _file.get_buffer(size)


## Cuts and packs: `parts` is sheet -> its rects, `picture_of` gives a sheet's image.
static func pack(who: String, parts: Dictionary, picture_of: Callable) -> void:
	var where := {}
	var all := PackedByteArray()
	for sheet: String in parts:
		var whole: Image = picture_of.call(sheet)
		whole.convert(Image.FORMAT_RGBA8)
		for part: Rect2i in parts[sheet]:
			if where.has(key(sheet, part)):
				continue
			var one := Image.create_empty(part.size.x + EDGE * 2, part.size.y + EDGE * 2, false, Image.FORMAT_RGBA8)
			one.blit_rect(whole, part, Vector2i.ONE * EDGE)
			var small: PackedByteArray = one.get_data().compress(FileAccess.COMPRESSION_ZSTD)
			where[key(sheet, part)] = [all.size(), small.size()]
			all.append_array(small)
	var file := FileAccess.open(from % [who, who], FileAccess.WRITE)
	file.store_var(where)
	file.store_buffer(all)
	file.close()
