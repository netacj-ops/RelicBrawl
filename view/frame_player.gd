class_name FramePlayer
extends Sprite2D
## Shows a warrior's drawn animation frames (PLAN §2.2): art/frames/<warrior>/, one strip per animation, made by
## tools/art/frames.py from Higgsfield sheets. "at" lists the game frame each drawn frame starts on, so a move
## holds its poses the way its frame data says. The node's position is the fighter's ground point. View only.
## A warrior with art/fx/<warrior>/slash.json also gets his attacks' slash arcs over his frame (art/fx/<warrior>/<move>.png).
## A fighter packed by tools/art/atlas/pack.py has shared trimmed sheets instead: "sheets", "rects" for each anim, and
## "zoom", game px per drawn px (his drawings are finer than the game's). `body` then draws him, this node only holds him.
## A strip is a grid of "cols" cells a row (tools/art/model3d/strips.py): no strip is over 4096 px, the size every GPU takes.

const PATH := "res://art/frames/%s/%s"
const STAND_IN := "knight"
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
const FIRST: PackedStringArray = ["idle", "walk", "walk_start", "run", "dash", "skid", "turn", "jumpsquat", "jump", "fall", "double_jump", "land", "landing_lag", "crouch",
	"shield", "hit", "hurt_high", "hurt_low", "hurt_heavy", "hurt_air", "tumble", "jab1", "nair", "ftilt", "fair", "dash_attack", "roll_f", "roll_b", "spot_dodge", "air_dodge"]  # unpacked before the fight, as many as fit
const FULL_MOST := 4  # different fighters a browser page has the memory for at full size: eight take 2 GB
static var tight := OS.has_feature("web")  # a browser page; the game on a PC keeps every drawing whole
var _whole := false  # his own sheets are at full size all the same (whole())
static var half := false  # his sheets are read at half their width and height now (fit())
var slash: Sprite2D = null  # his slash arcs, a child so it moves, flips and blinks with him; null without slash.json
var status: StatusGlow = null  # what state he is in, once he has shown one (view/status_glow.gd)
var aura: Aura = null  # his chi aura, once he has had one (view/aura.gd)
var sun: SunLight = null  # the Medjay's sand and sun (view/sun_light.gd)
var wisps: Wisps = null  # the Highlander's ghostly particles (view/wisps.gd)
var fire: SwordFire = null  # the Knight's burning sword, once he has charged it (view/sword_fire.gd)
var _lit := false
var bright := 0.0  # 0 to 1: how bright the map is, by its light: the aura is a touch clearer there
var back: Sprite2D = null  # and what of a slash goes behind him: its sheet is the entry "<move>_back"
var slash_fade := 1.0  # the fight sets it before play(): how strong both show
var body: Sprite2D = self  # draws his frame: this node, or a child at `zoom` when he has sheets
var stripes: Stripes = null  # the Shaolin's, on his arm: a fighter with a stripes.json
var chain: ChainView = null  # the flying end of the Shinobi's: a fighter with a chain.json
var held := 0  # the fight sets it before play(): how long the smash he is in was held (Fighter.charge)
var shown: Array = []  # [animation, drawing] play() put up last
const DRILL := 26  # ticks of the Medjay's down air his sand turns: it unwinds if he lands before
const WINNER_BLOOD := false  # off: this one floats over him (the owner, 23 Dec 2026); on again with the one laid on each drawing
var alt := {}  # set_alt()'s
var late := false  # made while his pack was on its way: nothing of him is here
var _bloody := false  # set_blood() has put some on him
var _zoom := 1.0
var _came: Array = ["", 0]  # the animation before this one, and its last tick
var _t := 0
var _followed: Array = []  # the last `shown` whose next drawing is unpacked
var _left: Dictionary = {}  # a slash that stays where it was from its tick "stay" on: {anim, t, at}
var _drawings: Drawings = null  # his drawings one by one, in place of the textures of _sheets and _slashes; null: whole sheets
static var _maps: Dictionary = {}  # the sheets' light maps (tools/art/atlas/light_map.py), by the sheet's path: one for all who show that fighter; and their blood maps, that path + "blood"
var tip := Vector2.ZERO  # the lowest point of his weapon as he stands, game px from his ground point, facing right; zero: none known (blood.png)
var _gore := Vector2.ZERO  # set_gore()
var _worn: Dictionary = {}  # {tex, tip}: all the blood he can get (tools/art/atlas/blood_map.py); empty: he has none
var _gore_map: Texture2D = null  # where each place of his body lies on that, for the sheet or the drawing shown
var _map: Texture2D = null  # the one of the sheet shown, or the cut of it under the drawing shown
var _map_at := Vector2.ZERO  # where the texture shown begins in it, in the sheet's texels: in his blood map too
var _sheets: Array = []  # file names; their textures are in _strips too, by file name
var _slashes: Dictionary = {}  # move -> {file, cell, anchor, frames, ticks, start, cols?, tex}
## The fight sets it: his modulate (main.gd's alternate-player tint and invincibility blink) is undone on his slash, so
## it keeps the weapon's colours. Off elsewhere: the title's and results' grade and fade stay on the slash too.
var slash_untinted := false


## `bare`: none of his files is read, only `body` is there for a picture of its own (view/seated.gd).
func _init(warrior: String, bare := false) -> void:
	centered = false
	region_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	self.warrior = warrior
	if bare:
		region_enabled = false
		body = Sprite2D.new()
		body.centered = false
		body.region_enabled = true
		add_child(body)
		return
	if Packs.missing(warrior):
		late = true
		return  # his pack is still on its way (view/packs.gd): nothing is drawn, and nobody stands in for him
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
	_drawings = c.drawings
	_worn = c.worn
	if man.has("sheets"):
		_sheets = man.sheets
		_zoom = float(man.zoom)
		region_enabled = false  # no texture of its own
		body = Sprite2D.new()
		body.centered = false
		body.region_enabled = true
		body.scale = Vector2(_zoom, _zoom)
		body.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		body.use_parent_material = false
		add_child(body)
		if c.has("stripes"):
			if not c.has("stripe_tex"):
				c.stripe_tex = preload("res://view/_probe.gd").got(PATH % [warrior, "stripes.png"])
				loads += 1
			stripes = Stripes.new(c.stripe_tex, c.stripes)
			body.add_child(stripes)
		if c.has("chain"):
			chain = ChainView.new(c.chain, _sheet("chain.png"))
			body.add_child(chain)
	else:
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
	if body != self and _slashes.keys().any(func(k: String) -> bool: return k.ends_with("_back")):
		back = slash.duplicate()
		add_child(back)
		move_child(back, 0)


## He was late and his drawings are here now: who shows him makes him anew.
func came() -> bool:
	return late and not Packs.missing(warrior)


## One fighter's manifest and slash list, read once; his strips and slash sheets load as they are first shown
## (strip()), or all at once by warm(): reading every strip at boot froze the web page 11 s (play audit #1).
## A missing strip is left out with a clear error now, a wrong-sized one when it is first loaded.
static func _read(folder: String, path: String) -> Dictionary:
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	loads += 1
	for anim: String in man.anims.keys():
		if man.has("sheets"):
			break
		var file: String = ("res://art/frames/" + folder).path_join(man.anims[anim].png)
		if not ResourceLoader.exists(file):
			push_error("FramePlayer: %s: strip %s is missing" % [anim, file])
			man.anims.erase(anim)  # play() says false: main.gd shows his nearest drawing instead
	var slashes: Dictionary = {}
	var slash_path := SLASH_PATH % [folder, "slash.json"]
	if FileAccess.file_exists(slash_path):
		slashes = JSON.parse_string(FileAccess.get_file_as_string(slash_path)).slash
		loads += 1
	var out := {man = man, strips = {}, slashes = slashes, drawings = Drawings.of(folder) if man.has("sheets") else null, worn = {}}
	if man.has("sheets") and ResourceLoader.exists(PATH % [folder, "blood.png"]):
		var tex: Texture2D = preload("res://view/_probe.gd").got(PATH % [folder, "blood.png"])
		out.worn = {tex = tex, tip = _tip(tex.get_image(), man)}
	if FileAccess.file_exists(PATH % [folder, "stripes.json"]):
		out.stripes = JSON.parse_string(FileAccess.get_file_as_string(PATH % [folder, "stripes.json"]))
		loads += 1
	if FileAccess.file_exists(PATH % [folder, "chain.json"]):
		out.chain = JSON.parse_string(FileAccess.get_file_as_string(PATH % [folder, "chain.json"]))
		loads += 1
	return out


## Every strip and slash sheet of a warrior loaded now (the fight's warm-up, before GO): none loads mid-fight.
static func warm(warrior: String) -> void:
	Ahead.beside = false
	while warm_next(warrior):
		pass


## Lets go of every fighter's art but these: with twenty fighters of 150 MB each it cannot all stay.
static func keep(warriors: PackedStringArray) -> void:
	for folder: String in _cache.keys():
		if not folder in warriors:
			_cache.erase(folder)
		elif _cache[folder].get("drawings") != null:
			_cache[folder].drawings.todo = null  # listed anew: with fewer fighters each has more room


## Before the fighters of a match are read: with more than FULL_MOST different ones a browser gets their sheets at half
## size. True when that changed: what was read goes, and is read again as it is needed.
static func fit(warriors: PackedStringArray) -> bool:
	var who := {}
	for id in warriors:
		if not FileAccess.file_exists(Drawings.from % [id, id]):  # his drawings come one by one: never at half size
			who[id] = true
	if (tight and who.size() > FULL_MOST) == half:
		return false
	half = not half
	for c: Dictionary in _cache.values():  # emptied in place: the players on show hold them
		c.strips.clear()
		for s: Dictionary in c.slashes.values():
			s.erase("tex")
	return true


## A sheet, whole or with `half` at a quarter of its memory. It says its full size all the same, so every place on it
## stays as it is. Read from the imported file itself: load() would put all of it on the graphics card first.
static func _t__picture(path: String, full := false) -> Texture2D:
	if full or not half:
		return preload("res://view/_probe.gd").got(path)
	var from := ConfigFile.new()
	from.load(path + ".import")
	var bytes := FileAccess.get_file_as_bytes(String(from.get_value("remap", "path", "")))
	var image := Image.new()
	# Godot's lossless texture file: a head of 52 bytes, the length of the WebP, the WebP
	if bytes.size() < 60 or bytes.slice(0, 4).get_string_from_ascii() != "GST2" or bytes.slice(56, 60).get_string_from_ascii() != "RIFF" \
			or image.load_webp_from_buffer(bytes.slice(56, 56 + bytes.decode_u32(52))) != OK:
		push_error("FramePlayer: %s cannot be read at half size" % path)
		return preload("res://view/_probe.gd").got(path)
	image.convert(Image.FORMAT_RGBA8)
	var whole := Vector2i(image.get_width() + image.get_width() % 2, image.get_height() + image.get_height() % 2)
	image.crop(whole.x, whole.y)
	image.shrink_x2()
	var tex := ImageTexture.create_from_image(image)
	tex.set_size_override(whole)
	return tex


## Loads the next of a warrior's strips and slash sheets still unread, one file, so a caller can spread them over
## frames; false once none is left.
static func warm_next(warrior: String) -> bool:
	if not _comes(warrior):
		return true
	var f := FramePlayer.new(warrior)
	var found := false
	for anim: String in f._files():
		if not f._strips.has(anim):
			found = true
			var sheeted: bool = not f._sheets.is_empty()
			if not (half and sheeted) and not Ahead.come(PATH % [warrior, anim if sheeted else String(f.anims[anim].png)]):
				break
			if sheeted:
				f._sheet(anim)
			else:
				f.strip(anim)
			break
	if not found:
		for move: String in f._slashes:
			if not f._slashes[move].has("tex") and f._drawings == null:
				found = true
				if half or Ahead.come(SLASH_PATH % [warrior, f._slashes[move].file]):
					f._slash_tex(f._slashes[move])
				break
	f.free()
	return found


## Unpacks the next of his most used drawings (FIRST) under the versus screen; false once they are in, or he has sheets.
static func _t_unpack_next(warrior: String) -> bool:
	var f := FramePlayer.new(warrior)
	var d: Drawings = f._drawings
	if d != null and d.todo == null:
		d.todo = []
		var bytes := 0
		var most: int = Drawings.share()
		for anim: String in FIRST:
			for r: Array in f.anims[anim].rects if f.anims.has(anim) else []:
				bytes += int(r[3]) * int(r[4]) * 5  # with his light picture and the clear edges
				if bytes <= most:
					d.todo.append([f._sheets[int(r[0])], Rect2i(r[1], r[2], r[3], r[4])])
		d.todo.reverse()
	f.free()
	var until: int = Time.get_ticks_usec() + 2000
	while d != null and not d.todo.is_empty():
		var one: Array = d.todo.pop_back()
		if d._shown.has(Drawings.key(one[0], one[1])):
			continue
		d.picture(one[0], one[1])
		d.light(one[0], one[1])
		if Gore.mode != Gore.OFF:  # ready for the first hit
			d.light(one[0], one[1], "blood")
		if Time.get_ticks_usec() > until:
			return true
	if d != null:
		d.todo = null  # looked at anew before the next match: some of them may have gone by then
	return false


## False while the two pictures his making reads (his stripes, his chain) are on their way.
static func _comes(warrior: String) -> bool:
	return _cache.has(warrior) or (Ahead.come(PATH % [warrior, "stripes.png"]) and Ahead.come(PATH % [warrior, "chain.png"]))


## His standing drawing read for a menu; false: it is on its way, ask again next frame.
static func warm_idle(warrior: String) -> bool:
	if not _comes(warrior):
		return false
	var f := FramePlayer.new(warrior)
	var file: String = "" if not f.anims.has("idle") else String(f.anims.idle.png) if f._sheets.is_empty() else String(f._sheets[int(f.anims.idle.rects[0][0])])
	var here: bool = file == "" or f._drawings != null or f._strips.has(file if not f._sheets.is_empty() else "idle") or Ahead.come(PATH % [warrior, file])
	if here:
		f.strip("idle")
	f.free()
	return here


## How many of them warm_next() has still to read.
static func left(warrior: String) -> int:
	var f := FramePlayer.new(warrior)
	var n := 0
	for anim: String in f._files():
		if not f._strips.has(anim):
			n += 1
	for move: String in f._slashes:
		if not f._slashes[move].has("tex") and f._drawings == null:
			n += 1
	f.free()
	return n


## What warm_next() reads of him: his sheets, or his strips; nothing when his drawings come one by one.
func _files() -> Array:
	if _drawings != null:
		return []
	return _sheets if not _sheets.is_empty() else anims.keys()


## Cuts his sheets and trails into their drawings (tools/art/atlas/drawings.gd).
static func pack(who: String) -> void:
	var f := FramePlayer.new(who)
	if f._sheets.is_empty() or f._folder != who:
		f.free()
		return
	var parts := {}
	for anim: String in f.anims:
		for r: Array in f.anims[anim].rects:
			_add_part(parts, f._sheets[int(r[0])], Rect2i(r[1], r[2], r[3], r[4]))
	for move: String in f._slashes:
		for n in int(f._slashes[move].frames):
			_add_part(parts, "fx/" + String(f._slashes[move].file), _slash_part(f._slashes[move], n))
	var drawn := func(sheet: String) -> Image:
		return (preload("res://view/_probe.gd").got(SLASH_PATH % [who, sheet.trim_prefix("fx/")] if sheet.begins_with("fx/") else PATH % [who, sheet]) as Texture2D).get_image()
	var lights := func(sheet: String, what: String) -> Image:
		var path: String = PATH % [who, sheet.get_basename() + "_%s.png" % what]
		return (preload("res://view/_probe.gd").got(path) as Texture2D).get_image() if not sheet.begins_with("fx/") and ResourceLoader.exists(path) else null
	Drawings.pack(who, parts, drawn, lights)
	f.free()


static func _add_part(parts: Dictionary, sheet: String, part: Rect2i) -> void:
	if not parts.has(sheet):
		parts[sheet] = []
	parts[sheet].append(part)


## Picture n of a slash on its sheet.
static func _slash_part(s: Dictionary, n: int) -> Rect2i:
	if s.has("rects"):  # each picture its own box, as his drawings (tools/art/fx/knight_specials.py)
		return Rect2i(s.rects[n][0], s.rects[n][1], s.rects[n][2], s.rects[n][3])
	var cols := int(s.get("cols", 1 << 30))  # a sheet over 4096 px is wrapped in rows (tools/art/fx/wrap_slash.py)
	return Rect2i(n % cols * int(s.cell[0]), n / cols * int(s.cell[1]), int(s.cell[0]), int(s.cell[1]))


## The texture of one of his strips, loaded and checked on first use and kept in the cache; null (and the anim
## dropped, with an error) when it is broken.
func strip(anim: String) -> Texture2D:
	if _drawings != null:
		return _drawing(anims[anim].rects[0]) if anims.has(anim) else null
	if not _sheets.is_empty():
		return _sheet(_sheets[int(anims[anim].rects[0][0])]) if anims.has(anim) else null
	if not _strips.has(anim) and anims.has(anim):
		var got: Variant = load_strip("res://art/frames/" + _folder, {cell = [_cell.x, _cell.y], cols = _cols, anims = anims}, anim)
		if got is String:
			push_error("FramePlayer: " + got)
			anims.erase(anim)
		else:
			_strips[anim] = got
	return _strips.get(anim)


func _drawing(r: Array) -> Texture2D:
	return _drawings.picture(_sheets[int(r[0])], Rect2i(r[1], r[2], r[3], r[4]))


## His light map of the sheet shown goes to his light (art/shaders/fighter_light.gdshader): how his parts are rounded.
func _form(m: ShaderMaterial) -> void:
	m.set_shader_parameter("form_map", _map)
	m.set_shader_parameter("form_size", _map.get_size() if _map != null else Vector2.ZERO)
	m.set_shader_parameter("gore_map", _gore_map)
	m.set_shader_parameter("gore_size", _gore_map.get_size() if _gore_map != null and not _worn.is_empty() else Vector2.ZERO)
	m.set_shader_parameter("gore_worn", _worn.get("tex"))
	m.set_shader_parameter("form_at", _map_at)


## His own copy of the sheets of `anim` at full size, where the match's are at half (fit()): the win screen shows him twice
## as large. They go when he does.
func _t_whole(anim: String) -> void:
	if not half or _sheets.is_empty() or not anims.has(anim):
		return
	_whole = true
	_strips = {}
	for r: Array in anims[anim].rects:
		_sheet(_sheets[int(r[0])])


func _t__sheet(file: String) -> Texture2D:
	if not _strips.has(file):
		_strips[file] = _picture(PATH % [_folder, file], _whole)
		var map: String = PATH % [_folder, file.get_basename() + "_light.png"]  # read with its sheet, never in the middle of a fight
		if ResourceLoader.exists(map):
			_maps[PATH % [_folder, file]] = preload("res://view/_probe.gd").got(map)
		map = PATH % [_folder, file.get_basename() + "_blood.png"]  # and where each place of his body lies on the picture of his blood (tools/art/atlas/blood_map.py)
		if ResourceLoader.exists(map):
			_maps[PATH % [_folder, file] + "blood"] = preload("res://view/_probe.gd").got(map)
		Transition.read(_strips[file])
		loads += 1
	return _strips[file]


func _slash_tex(s: Dictionary) -> Texture2D:
	if not s.has("tex"):
		for other: Dictionary in _slashes.values():  # many moves on one sheet: it goes to the graphics card once
			if other.file == s.file and other.has("tex"):
				s.tex = other.tex
				return s.tex
		s.tex = _picture(SLASH_PATH % [_folder, s.file])
		Transition.read(s.tex)
		loads += 1
	return s.tex


## One strip of a manifest, loaded and checked: its texture, or the line saying why it is broken.
static func load_strip(dir: String, man: Dictionary, anim: String) -> Variant:
	var cell := Vector2i(int(man.cell[0]), int(man.cell[1]))
	var cols := int(man.get("cols", 1 << 30))
	var e: Dictionary = man.anims[anim]
	var file: String = dir.path_join(e.png)
	if not ResourceLoader.exists(file):
		return "%s: strip %s is missing" % [anim, file]
	var tex: Texture2D = preload("res://view/_probe.gd").got(file)
	Transition.read(tex)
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
		if back != null:
			back.modulate = slash.modulate


static func _undo(v: float) -> float:
	return 1.0 / v if v > 0.0 else 1.0  # a channel at 0 hides the slash anyway


## The stage's light on these frames (stage.json "light", fable-refine's art/shaders/fighter_light.gdshader): {} is unlit.
## For the fight only: the fighter select and the move viewer leave him nearest, with no material.
## Keys left out keep the shader's defaults, which light nothing. The slash arcs, a child, stay unlit like the effects.
func _t_set_light(light: Dictionary) -> void:
	bright = smoothstep(0.4, 0.7, Color(String(light.get("ambient", "#000000"))).get_luminance())
	# The shader also keeps his pixels even under the camera's zoom (it samples sharp bilinear), so he keeps it unlit too,
	# with its neutral defaults, and is filtered linearly; at 1x it draws exactly as nearest did.
	body.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if slash != null:
		var s := ShaderMaterial.new()
		s.shader = SHARP
		slash.material = s
		slash.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		if back != null:
			back.material = s
			back.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := light_material(light)
	_form(m)
	m.set_shader_parameter("zoom", _zoom)  # the shade works in game px from the ground point (play())
	body.material = m
	if stripes != null:
		stripes.set_light(m)
	if chain != null:
		chain.set_light(m)
	m.set_shader_parameter("gore", _gore)  # last: the stripes and the chain are copies, and have none


static func light_material(light: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = LIGHT
	for key: String in light:
		var v: Variant = light[key]
		if v is String:
			var c := Color(v)
			v = Vector3(c.r, c.g, c.b)  # as the shader has it: a Color there reads white after duplicate(), and the copy (his chain, his stripes) is drawn so
		elif v is Array:
			v = Vector2(v[0], v[1])
		m.set_shader_parameter(key, v)
	return m


## A mirror match's later player: main.gd alt_swap()'s {from, to} drawn colours swapped by the light shader; {} none.
func _t_set_alt(swap: Dictionary) -> void:
	alt = swap
	if body.material is ShaderMaterial:
		var m := body.material as ShaderMaterial
		m.set_shader_parameter("alt_count", (swap.get("from", PackedVector3Array()) as PackedVector3Array).size())
		m.set_shader_parameter("alt_from", swap.get("from", PackedVector3Array()))
		m.set_shader_parameter("alt_to", swap.get("to", PackedVector3Array()))
		m.set_shader_parameter("alt_cloth", swap.get("cloth", 0.0))
		m.set_shader_parameter("alt_base", swap.get("base", PackedVector3Array()))
		m.set_shader_parameter("alt_gold", swap.get("cloth", 0.0) > 0.0 and swap.to.size() > 1)


## Stuck in a floor `deep` game px: he is drawn that much lower and cut off at the floor line. 0: not.
func set_sunk(deep: float) -> void:
	if body.material is ShaderMaterial:
		(body.material as ShaderMaterial).set_shader_parameter("sunk", deep)
	if stripes != null:
		stripes.set_sunk(deep)


## The light of a burning sword (view/sword_fire.gd) on the side of him toward it. `to`: the way there on the screen.
func set_fire(to: Vector2, strong: float) -> void:
	if body.material is ShaderMaterial and (strong > 0.0 or _lit):
		_lit = strong > 0.0
		(body.material as ShaderMaterial).set_shader_parameter("fire", strong)
		(body.material as ShaderMaterial).set_shader_parameter("fire_near", 1.0 if Lighting.moving else 0.0)
		(body.material as ShaderMaterial).set_shader_parameter("fire_dir", to)


## The blood of a finishing blow on his front and his weapon, 0 to 1.
func _t_set_blood(much: float) -> void:
	if WINNER_BLOOD and body.material is ShaderMaterial and (much > 0.0 or _bloody):
		if _bloody != (much > 0.0):
			_bloody = much > 0.0
			(body.material as ShaderMaterial).set_shader_parameter("worn", preload("res://view/_probe.gd").got("res://art/fx/finish/worn.png") if _bloody else null)
		(body.material as ShaderMaterial).set_shader_parameter("blood", much)


## The blood on his body, 1 as at 100 %, and on his weapon, 0 to 1 (view/gore.gd).
func _t_set_gore(much: Vector2) -> void:
	if body.material is ShaderMaterial and much != _gore:
		var first: bool = _gore == Vector2.ZERO
		_gore = much
		(body.material as ShaderMaterial).set_shader_parameter("gore", much)
		if first and not shown.is_empty() and not _sheets.is_empty():  # the drawing on show came without it
			_gore_map = _bled(anims[shown[0]].rects[shown[1]])
			_form(body.material)


## Where the blood goes on drawing r: null while none is on him, so that nothing is unpacked for it.
func _bled(r: Array) -> Texture2D:
	if _worn.is_empty() or _gore == Vector2.ZERO:
		return null
	var sheet: String = _sheets[int(r[0])]
	return _drawings.light(sheet, Rect2i(r[1], r[2], r[3], r[4]), "blood") if _drawings != null else _maps.get(PATH % [_folder, sheet] + "blood")


## The lowest texel of blood.png marked as his weapon: that picture lies over the first drawing of his idle.
static func _tip(image: Image, man: Dictionary) -> Vector2:
	var r: Array = man.anims.idle.rects[0]
	for y in range(image.get_height() - 1, -1, -1):
		for x in range(image.get_width() - 1, -1, -1):
			var c := image.get_pixel(x, y)
			if c.a > 0.5 and c.b > 0.5:
				return Vector2(x + r[5], y + r[6]) * float(man.zoom)
	return Vector2.ZERO


## Far off: the air's colour over him, its alpha how much. Transparent: none.
func set_haze(air: Color) -> void:
	if body.material is ShaderMaterial:
		(body.material as ShaderMaterial).set_shader_parameter("haze", air)


## Which drawn frame shows on game frame t. tools/art/frames.py frame_at() does the same.
static func frame_at(entry: Dictionary, t: int) -> int:
	var length := int(entry.len)
	t = posmod(t, length) if entry.loop else clampi(t, 0, length - 1)
	var at: Array = entry.at
	var i := at.size() - 1
	while i > 0 and int(at[i]) > t:
		i -= 1
	return i


## A walk or run cycle's place (drawing + how far through it) after `px` more of ground. `ground`: the px every drawing covers,
## or a list with each drawing's own (what its planted foot moves back to the next), so the foot stays put through uneven steps.
static func walk_on(ground: Variant, phase: float, px: float) -> float:
	if not ground is Array:
		return phase + px / float(ground)
	var each: Array = ground
	while true:
		var g: float = maxf(float(each[int(phase) % each.size()]), 0.01)
		var room: float = (floorf(phase) + 1.0 - phase) * g
		if px < room:
			return phase + px / g
		phase = floorf(phase) + 1.0
		px -= room
	return phase


## Show game frame t of an animation; false when this warrior has no drawn frames for it.
## charging = a smash attack held on its charge frame (the sim holds t there; the fighter trembles). `clock`: the sim
## frame the tremble follows, so it stops with the sim; left out (-1), the engine's physics frame as before.
## `with_slash`: only a real move (ATTACK, AIR_ATTACK) not charging shows its slash; the grab, hold, pummel and throw
## borrow jab1 and the tilts' frames (but "any": a trail made for his own grab, throw or special), and a held smash charge would freeze a cell (attack audit #24, #54).
## `slash_t`: the slash's own frame where it runs on while the drawing waits (a second blow held back); -1 = t.
## `slash_key`: the slash of this name, if he has it, in place of the animation's own (the Truce's, by how long he leaned).
func _t_play(anim: String, t: int, charging := false, with_slash := true, clock := -1, slash_t := -1, slash_key := "") -> bool:
	if not anims.has(anim) if _drawings != null else strip(anim) == null:
		return false
	var entry: Dictionary = anims[anim]
	var i := frame_at(entry, t)
	if not shown.is_empty() and shown[0] != anim:
		_came = [shown[0], _t]
	_t = t
	if anim == "dair_land" and _came[0] == "dair" and _came[1] < DRILL:
		slash_key = "dair_land_drill"
	shown = [anim, i]
	if _sheets.is_empty():
		texture = _strips[anim]
		region_rect = Rect2(i % _cols * _cell.x, i / _cols * _cell.y, _cell.x, _cell.y)
	else:
		var r: Array = entry.rects[i]
		var map: Texture2D = null
		var bled: Texture2D = _bled(r)
		if _drawings != null:
			var part := Rect2i(r[1], r[2], r[3], r[4])
			map = _drawings.light(_sheets[int(r[0])], part)
			_map_at = Drawings.light_at(part)
			body.texture = _drawing(r)
			body.region_rect = Rect2(Drawings.EDGE, Drawings.EDGE, r[3], r[4])
		else:
			body.texture = _sheet(_sheets[int(r[0])])
			map = _maps.get(PATH % [_folder, _sheets[int(r[0])]])
			body.region_rect = Rect2(r[1], r[2], r[3], r[4])
		if _map != map or _gore_map != bled:
			_map = map
			_gore_map = bled
			if body.material is ShaderMaterial:
				_form(body.material)
		if _drawings != null and _followed != shown:  # the next one, before it is wanted
			var next: Array = entry.rects[i + 1 if i + 1 < entry.rects.size() else 0 if entry.loop else i]
			if _drawings.ahead(_sheets[int(next[0])], Rect2i(next[1], next[2], next[3], next[4])):
				_followed = shown
		body.offset = Vector2(r[5], r[6])
		tip = _worn.get("tip", Vector2.ZERO) if anim == "idle" else Vector2.ZERO
		if stripes != null:
			stripes.show_on(entry.cuts[i] if entry.has("cuts") else "")
		if chain != null:
			chain.show_on(anim, t, held)
	if body.material is ShaderMaterial:
		(body.material as ShaderMaterial).set_shader_parameter("ground", body.region_rect.position - body.offset)
		var r: Rect2 = body.region_rect  # the key light looks along his outline: not into the next drawing on the sheet
		(body.material as ShaderMaterial).set_shader_parameter("region", Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
	position = position.round() + Vector2(tremble(clock if clock >= 0 else Engine.get_physics_frames()) if charging else 0.0, 0.0)
	if back != null:
		_show_slash(back, _slashes.get(slash_key + "_back", _slashes.get(anim + "_back", {})), anim, t, charging, with_slash)
	if slash != null:
		_show_slash(slash, _slashes.get(slash_key, _slashes.get(anim, {})), anim, slash_t if slash_t >= 0 else t, charging, with_slash)
	return true


## A move's slash on its sprite: one cell every `ticks` game frames from state_frame `start`. With a "len" it shows that many
## frames, its last "loop" cells over and over.
func _show_slash(node: Sprite2D, s: Dictionary, anim: String, st: int, charging: bool, with_slash: bool) -> void:
	var k: int = st - int(s.get("start", 0))
	node.visible = (with_slash or s.get("any", false)) and not charging and not s.is_empty() and k >= 0 and k < int(s.get("len", int(s.get("frames", 0)) * int(s.get("ticks", 1))))
	var soon: int = k / int(s.get("ticks", 1)) + 1 if k >= 0 else 0
	if _drawings != null and with_slash and k >= -8 and soon < int(s.get("frames", 0)):
		_drawings.ahead("fx/" + String(s.file), _slash_part(s, soon))
	node.position = Vector2.ZERO
	if node.visible and st >= int(s.get("stay", 1 << 30)):  # the blow is over: its sand and dust do not go on with him
		if _left.get("anim", "") != anim or int(_left.t) > st:
			_left = {anim = anim, t = st, at = position}
		_left.t = st
		node.position = (_left.at - position) * Vector2(signf(scale.x), 1.0)
	if node.visible:
		if _drawings == null:
			node.texture = _slash_tex(s)
		node.scale = Vector2.ONE * float(s.get("zoom", 1.0))  # view px a sheet px
		var n := k / int(s.ticks)
		if n >= int(s.frames):
			n = int(s.frames) - int(s.loop) + (n - int(s.frames)) % int(s.loop)
		node.self_modulate.a = slash_fade
		var part: Rect2i = _slash_part(s, n)
		node.region_rect = Rect2(part)
		if _drawings != null:
			node.texture = _drawings.picture("fx/" + String(s.file), part)
			node.region_rect.position = Vector2.ONE * Drawings.EDGE
		node.offset = Vector2(s.rects[n][4], s.rects[n][5]) if s.has("rects") else -Vector2(float(s.anchor[0]), float(s.anchor[1]))


## The charge tremble: 1 px right for two frames, then left for two. DollPlayer uses the same.
static func tremble(clock: int) -> float:
	return 1.0 if (clock / 2) % 2 == 0 else -1.0


func set_light(light: Dictionary) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_set_light(light)
	preload("res://view/_probe.gd").add("frame_player.set_light", Time.get_ticks_usec() - _t0)


func set_alt(swap: Dictionary) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_set_alt(swap)
	preload("res://view/_probe.gd").add("frame_player.set_alt", Time.get_ticks_usec() - _t0)


func play(anim: String, t: int, charging := false, with_slash := true, clock := -1, slash_t := -1, slash_key := "") -> bool:
	var _t0 := Time.get_ticks_usec()
	var _r: bool = _t_play(anim, t, charging, with_slash, clock, slash_t, slash_key)
	preload("res://view/_probe.gd").add("frame_player.play", Time.get_ticks_usec() - _t0)
	return _r


func set_gore(much: Vector2) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_set_gore(much)
	preload("res://view/_probe.gd").add("frame_player.set_gore", Time.get_ticks_usec() - _t0)


func set_blood(much: float) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_set_blood(much)
	preload("res://view/_probe.gd").add("frame_player.set_blood", Time.get_ticks_usec() - _t0)


static func unpack_next(warrior: String) -> bool:
	var _t0 := Time.get_ticks_usec()
	var _r: bool = _t_unpack_next(warrior)
	preload("res://view/_probe.gd").add("frame_player.unpack_next", Time.get_ticks_usec() - _t0)
	return _r


func whole(anim: String) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_whole(anim)
	preload("res://view/_probe.gd").add("frame_player.whole", Time.get_ticks_usec() - _t0)


func _sheet(file: String) -> Texture2D:
	var _t0 := Time.get_ticks_usec()
	var _r: Texture2D = _t__sheet(file)
	preload("res://view/_probe.gd").add("frame_player._sheet", Time.get_ticks_usec() - _t0)
	return _r


static func _picture(path: String, full := false) -> Texture2D:
	var _t0 := Time.get_ticks_usec()
	var _r: Texture2D = _t__picture(path, full)
	preload("res://view/_probe.gd").add("frame_player._picture", Time.get_ticks_usec() - _t0)
	return _r
