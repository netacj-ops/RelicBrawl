extends GutTest
## The hitbox-on-art gate (overhaul stream 3; audit ANIM-7, "attacks hit beyond anything drawn"): tools/art/model3d/
## hitfit.py's check inside the suite. Every hitbox centre of every fighter, on every frame it is out, sits within GAP
## art px of a pixel drawn that frame: his drawing, with the move's slash-effect cell over it. run_checks.ps1 also runs
## `python tools/art/model3d/hitfit.py --check`, which prints where each bad centre is and can fit it (--fit).

const GAP := 5  # hitfit.py's GAP
## "fighter move hitbox id" centres allowed off the art, each with the owner's word. Empty: both fighters are on the art.
const ALLOWED: PackedStringArray = []

var _images := {}  # res path -> Image


func test_every_hitbox_centre_sits_on_the_drawing() -> void:
	var bad := PackedStringArray()
	for fighter in Sim.fighter_list():
		var moves := Moves.from_file(Sim.MOVES_DIR + str(Sim.fighter_def(fighter).moves) + ".json")
		assert_true(moves.errors.is_empty(), fighter + ": " + "\n".join(moves.errors))
		for line in _off_art(fighter, moves):
			if not ALLOWED.has(line.get_slice(":", 0)):
				bad.append(line)
	assert_true(bad.is_empty(), "hitbox centres more than %d art px off the drawing (python tools/art/model3d/hitfit.py --check):\n%s"
			% [GAP, "\n".join(bad)])


## The gate itself: a centre pushed off the drawing is caught, and named.
func test_a_hitbox_off_the_drawing_is_caught() -> void:
	var moves := Moves.from_file(Sim.MOVES_DIR + "katana.json")
	var h: Moves.Hitbox = moves.get_move(Moves.id_of("ftilt")).hitboxes[0]
	h.x += 60
	h.x2 += 60
	var bad := _off_art("ronin", moves)
	assert_false(bad.is_empty(), "60 px past the blade")
	assert_true(bad.size() > 0 and bad[0].begins_with("ronin ftilt %d:" % h.id), "named: %s" % [bad])


## One line per centre off the drawing on one frame: "fighter move id: frame f, centre (x,y)".
func _off_art(fighter: String, moves: Moves) -> PackedStringArray:
	var dir := "res://art/frames/%s/" % fighter
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + fighter + ".json"))
	var fx: Dictionary = {}
	if FileAccess.file_exists("res://art/fx/%s/slash.json" % fighter):
		fx = JSON.parse_string(FileAccess.get_file_as_string("res://art/fx/%s/slash.json" % fighter)).slash
	var cell := Vector2i(int(man.cell[0]), int(man.cell[1]))
	var anchor := Vector2i(int(man.anchor[0]), int(man.anchor[1]))
	var cols := int(man.get("cols", 1 << 30))
	var bad := PackedStringArray()
	for mv in moves.list:
		var e: Dictionary = man.anims[mv.name]
		var strip := _image(dir + str(e.png))
		var s: Dictionary = fx.get(mv.name, {})
		var sheet: Image = _image("res://art/fx/%s/%s" % [fighter, s.file]) if not s.is_empty() else null
		for h in mv.hitboxes:
			for f in range(h.first, h.last + 1):
				var i := FramePlayer.frame_at(e, f)
				var at := Vector2i(i % cols * cell.x, i / cols * cell.y)
				var k := -1  # the slash cell out on this frame
				if sheet != null and f >= int(s.start) and (f - int(s.start)) / int(s.ticks) < int(s.frames):
					k = (f - int(s.start)) / int(s.ticks)
				for p: Vector2i in [Vector2i(h.x, h.y), Vector2i(h.x2, h.y2)]:
					var c := Vector2i(anchor.x + 2 * p.x, anchor.y - 1 + 2 * p.y)  # hitfit.py's art px
					if not _drawn_near(strip, at, sheet, Vector2i(k * cell.x, 0), k >= 0, cell, c):
						bad.append("%s %s %d: frame %d, centre (%d,%d)" % [fighter, mv.name, h.id, f, p.x, p.y])
	return bad


## A pixel with any alpha within GAP of c, in the cell at `at` of the strip or (with `fx`) at `fx_at` of the sheet.
static func _drawn_near(strip: Image, at: Vector2i, sheet: Image, fx_at: Vector2i, fx: bool, cell: Vector2i, c: Vector2i) -> bool:
	for dy in range(-GAP, GAP + 1):
		for dx in range(-GAP, GAP + 1):
			var q := c + Vector2i(dx, dy)
			if dx * dx + dy * dy > GAP * GAP or q.x < 0 or q.y < 0 or q.x >= cell.x or q.y >= cell.y:
				continue
			if strip.get_pixelv(at + q).a8 > 0 or (fx and sheet.get_pixelv(fx_at + q).a8 > 0):
				return true
	return false


## The PNG as it is on disk (not the imported texture: headless runs have no texture data).
func _image(path: String) -> Image:
	if not _images.has(path):
		_images[path] = Image.load_from_file(ProjectSettings.globalize_path(path))
	return _images[path]
