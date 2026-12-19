class_name FramePlayer
extends Sprite2D
## Shows a warrior's drawn animation frames (PLAN §2.2): art/frames/<warrior>/, one strip per animation, made by
## tools/art/frames.py from Higgsfield sheets. "at" lists the game frame each drawn frame starts on, so a move
## holds its poses the way its frame data says. The node's position is the fighter's ground point. View only.
## A warrior with art/fx/<warrior>/slash.json also gets his attacks' slash arcs over his frame (art/fx/<warrior>/<move>.png).
## A strip is a grid of "cols" cells a row (tools/art/model3d/strips.py): no strip is over 4096 px, the size every GPU takes.

const PATH := "res://art/frames/%s/%s"
const STAND_IN := "gladiator"
const SLASH_PATH := "res://art/fx/%s/%s"
const LIGHT := preload("res://art/shaders/fighter_light.gdshader")
const SHARP := preload("res://view/sharp_pixels.gdshader")  # the slash arcs: even pixels under the camera's zoom

var warrior := ""  # the name asked for, even when the stand-in shows
var anims: Dictionary = {}  # name -> {png, frames, at, len, loop, active?, charge?}; shared by every player of him
var _cell := Vector2i(192, 160)
var _cols := 1 << 30  # an old manifest without "cols" is one row
var _strips: Dictionary = {}  # anim -> texture, filled as he plays (strip()): shared with the cache
var _folder := ""
static var _cache: Dictionary = {}  # folder -> {man, strips, slashes}: a second player of a fighter loads no file
static var loads := 0  # files read for the cache, for the test
static var trails_off: Array[String] = ["knight"]  # fighters whose slash arcs stay hidden: take him out once the owner has approved them
var slash: Sprite2D = null  # his slash arcs, a child so it moves, flips and blinks with him; null without slash.json
var _slashes: Dictionary = {}  # move -> {file, cell, anchor, frames, ticks, start, cols?, tex}
## The fight sets it: his modulate (main.gd's alternate-player tint and invincibility blink) is undone on his slash, so
## it keeps the weapon's colours. Off elsewhere: the title's and results' grade and fade stay on the slash too.
var slash_untinted := false


func _init(warrior: String) -> void:
	centered = false
	region_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	self.warrior = warrior
	if not FileAccess.file_exists(PATH % [warrior, warrior + ".json"]) and FileAccess.file_exists(Sim.FIGHTERS_DIR + warrior + ".json"):
		warrior = STAND_IN  # a fighter whose drawings are not in yet
	var path := PATH % [warrior, warrior + ".json"]
	if not FileAccess.file_exists(path):
		return
	if not _cache.has(warrior):
		_cache[warrior] = _read(warrior, path)
	var c: Dictionary = _cache[warrior]
	_folder = warrior
	var man: Dictionary = c.man
	anims = man.anims
	_strips = c.strips
	_slashes = c.slashes
	_cell = Vector2i(int(man.cell[0]), int(man.cell[1]))
	_cols = int(man.get("cols", _cols))
	offset = -Vector2(float(man.anchor[0]), float(man.anchor[1]))
	if _slashes.is_empty():
		return
	slash = Sprite2D.new()
	slash.centered = false
	slash.region_enabled = true
	slash.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(slash)  # drawn after him: over his frame, and under the effects (a higher z_index)


## One fighter's manifest and slash list, read once; his strips and slash sheets load as they are first shown
## (strip()), or all at once by warm(): reading every strip at boot froze the web page 11 s (play audit #1).
## A missing strip is left out with a clear error now, a wrong-sized one when it is first loaded.
static func _read(folder: String, path: String) -> Dictionary:
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	loads += 1
	for anim: String in man.anims.keys():
		var file: String = ("res://art/frames/" + folder).path_join(man.anims[anim].png)
		if not ResourceLoader.exists(file):
			push_error("FramePlayer: %s: strip %s is missing" % [anim, file])
			man.anims.erase(anim)  # play() says false: main.gd shows his nearest drawing instead
	var slashes: Dictionary = {}
	var slash_path := SLASH_PATH % [folder, "slash.json"]
	if FileAccess.file_exists(slash_path):
		slashes = JSON.parse_string(FileAccess.get_file_as_string(slash_path)).slash
		loads += 1
	return {man = man, strips = {}, slashes = slashes}


## Every strip and slash sheet of a warrior loaded now (the fight's warm-up, before GO): none loads mid-fight.
static func warm(warrior: String) -> void:
	while warm_next(warrior):
		pass


## Loads the next of a warrior's strips and slash sheets still unread, one file, so a caller can spread them over
## frames; false once none is left.
static func warm_next(warrior: String) -> bool:
	var f := FramePlayer.new(warrior)
	var found := false
	for anim: String in f.anims.keys():
		if not f._strips.has(anim):
			f.strip(anim)
			found = true
			break
	if not found and not warrior in trails_off:  # hidden ones are never read
		for move: String in f._slashes:
			if not f._slashes[move].has("tex"):
				f._slash_tex(f._slashes[move])
				found = true
				break
	f.free()
	return found


## The texture of one of his strips, loaded and checked on first use and kept in the cache; null (and the anim
## dropped, with an error) when it is broken.
func strip(anim: String) -> Texture2D:
	if not _strips.has(anim) and anims.has(anim):
		var got: Variant = load_strip("res://art/frames/" + _folder, {cell = [_cell.x, _cell.y], cols = _cols, anims = anims}, anim)
		if got is String:
			push_error("FramePlayer: " + got)
			anims.erase(anim)
		else:
			_strips[anim] = got
	return _strips.get(anim)


func _slash_tex(s: Dictionary) -> Texture2D:
	if not s.has("tex"):
		s.tex = load(SLASH_PATH % [_folder, s.file])
		loads += 1
	return s.tex


## Loads a manifest's strips from dir and checks each: {strips: anim -> texture, errors: one line per broken strip,
## naming it}. A strip is missing, or its size is not its cell count in rows of "cols".
static func load_strips(dir: String, man: Dictionary) -> Dictionary:
	var strips: Dictionary = {}
	var errors := PackedStringArray()
	for anim: String in man.anims:
		var got: Variant = load_strip(dir, man, anim)
		if got is String:
			errors.append(got)
		else:
			strips[anim] = got
	return {strips = strips, errors = errors}


## One strip of a manifest, loaded and checked: its texture, or the line saying why it is broken.
static func load_strip(dir: String, man: Dictionary, anim: String) -> Variant:
	var cell := Vector2i(int(man.cell[0]), int(man.cell[1]))
	var cols := int(man.get("cols", 1 << 30))
	var e: Dictionary = man.anims[anim]
	var file: String = dir.path_join(e.png)
	if not ResourceLoader.exists(file):
		return "%s: strip %s is missing" % [anim, file]
	var tex: Texture2D = load(file)
	loads += 1
	var n := int(e.frames)
	var want := Vector2i(mini(n, cols) * cell.x, ceili(float(n) / cols) * cell.y)
	if Vector2i(tex.get_size()) != want:
		return "%s: strip %s is %s, not %d cells of %s in rows of %d (%s)" % [anim, file, Vector2i(tex.get_size()), n, cell, mini(n, cols), want]
	return tex


## slash_untinted: his modulate undone on the slash. Runs after main.gd sets it (in its physics step, or in its
## _process, which runs before ours: a parent first).
func _process(_delta: float) -> void:
	if slash != null and slash_untinted:
		slash.modulate = Color(_undo(modulate.r), _undo(modulate.g), _undo(modulate.b), _undo(modulate.a))


static func _undo(v: float) -> float:
	return 1.0 / v if v > 0.0 else 1.0  # a channel at 0 hides the slash anyway


## The stage's light on these frames (stage.json "light", fable-refine's art/shaders/fighter_light.gdshader): {} is unlit.
## For the fight only: the fighter select and the move viewer leave him nearest, with no material.
## Keys left out keep the shader's defaults, which light nothing. The slash arcs, a child, stay unlit like the effects.
func set_light(light: Dictionary) -> void:
	# The shader also keeps his pixels even under the camera's zoom (it samples sharp bilinear), so he keeps it unlit too,
	# with its neutral defaults, and is filtered linearly; at 1x it draws exactly as nearest did.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if slash != null:
		var s := ShaderMaterial.new()
		s.shader = SHARP
		slash.material = s
		slash.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ShaderMaterial.new()
	m.shader = LIGHT
	for key: String in light:
		var v: Variant = light[key]
		if v is String:
			v = Color(v)
		elif v is Array:
			v = Vector2(v[0], v[1])
		m.set_shader_parameter(key, v)
	m.set_shader_parameter("cell", Vector2(_cell))  # the shade and the contact shadow work in cell px
	m.set_shader_parameter("anchor", -offset)
	material = m


## A mirror match's later player: main.gd alt_swap()'s {from, to} drawn colours swapped by the light shader; {} none.
func set_alt(swap: Dictionary) -> void:
	if material is ShaderMaterial:
		var m := material as ShaderMaterial
		m.set_shader_parameter("alt_count", (swap.get("from", PackedVector3Array()) as PackedVector3Array).size())
		m.set_shader_parameter("alt_from", swap.get("from", PackedVector3Array()))
		m.set_shader_parameter("alt_to", swap.get("to", PackedVector3Array()))


## Whether he stands on something this frame: the contact shadow shows only then.
func set_grounded(on: bool) -> void:
	if material is ShaderMaterial:
		(material as ShaderMaterial).set_shader_parameter("grounded", 1.0 if on else 0.0)

## Which drawn frame shows on game frame t. tools/art/frames.py frame_at() does the same.
static func frame_at(entry: Dictionary, t: int) -> int:
	var length := int(entry.len)
	t = posmod(t, length) if entry.loop else clampi(t, 0, length - 1)
	var at: Array = entry.at
	var i := at.size() - 1
	while i > 0 and int(at[i]) > t:
		i -= 1
	return i


## Show game frame t of an animation; false when this warrior has no drawn frames for it.
## charging = a smash attack held on its charge frame (the sim holds t there; the fighter trembles). `clock`: the sim
## frame the tremble follows, so it stops with the sim; left out (-1), the engine's physics frame as before.
## `with_slash`: only a real move (ATTACK, AIR_ATTACK) not charging shows its slash; the grab, hold, pummel and throw
## borrow jab1 and the tilts' frames, and a held smash charge would freeze a cell (attack audit #24, #54).
func play(anim: String, t: int, charging := false, with_slash := true, clock := -1) -> bool:
	if strip(anim) == null:
		return false
	var entry: Dictionary = anims[anim]
	texture = _strips[anim]
	var i := frame_at(entry, t)
	region_rect = Rect2(i % _cols * _cell.x, i / _cols * _cell.y, _cell.x, _cell.y)
	position = position.round() + Vector2(tremble(clock if clock >= 0 else Engine.get_physics_frames()) if charging else 0.0, 0.0)
	if slash != null:  # a move's slash: one cell every `ticks` game frames from state_frame `start`
		var s: Dictionary = _slashes.get(anim, {})
		var k: int = t - int(s.get("start", 0))
		slash.visible = with_slash and not warrior in trails_off and not charging and not s.is_empty() and k >= 0 and k < int(s.frames) * int(s.ticks)
		if slash.visible:
			slash.texture = _slash_tex(s)
			slash.offset = -Vector2(float(s.anchor[0]), float(s.anchor[1]))
			var n := k / int(s.ticks)
			var cols := int(s.get("cols", 1 << 30))  # a sheet over 4096 px is wrapped in rows (tools/art/fx/wrap_slash.py)
			slash.region_rect = Rect2(n % cols * float(s.cell[0]), n / cols * float(s.cell[1]), float(s.cell[0]), float(s.cell[1]))
	return true


## The charge tremble: 1 px right for two frames, then left for two. DollPlayer uses the same.
static func tremble(clock: int) -> float:
	return 1.0 if (clock / 2) % 2 == 0 else -1.0
