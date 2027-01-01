extends GutTest
## The hitbox-on-art gate (overhaul stream 3; audit ANIM-7, "attacks hit beyond anything drawn"): tools/art/model3d/
## hitfit.py's check inside the suite. Every hitbox centre of every fighter, on every frame it is out, sits within GAP
## art px of a pixel drawn that frame: his drawing, with the move's slash-effect cell over it. run_checks.ps1 also runs
## `python tools/art/model3d/hitfit.py --check`, which prints where each bad centre is and can fit it (--fit).

const GAP := 5  # hitfit.py's GAP
## "fighter move hitbox id" centres allowed off the art, each with the owner's word. The Knight's landing
## strikes 25 px to both sides of him with the dust and the broken floor (his clip of 22 Dec: "6 % beside him").
## The Knight's last slash upward sweeps through the one before him; the drawing already has the blade over his head, its flames show the way.
## His third and last slash hang a little under the blade, in the flames of their swing: a foe who has just landed crouches there, still held by the slash before.
## The fire of his burning sword
## runs along the floor past the point (view/sword_fire.gd draws it). The Shinobi's force field is one disc over the ring his burning ball draws: its middle is in the ring's hollow.
## The Medjay's and the Jaguar's ledge attacks are drawn from the stage's corner, not from their feet. The Jaguar's slam sends its
## wave along the floor to both sides of him. The Vanguard's thrown sword whirls ahead of him as a picture of its own (view/main.gd),
## and its cut and its landing strike first along the way the blade has just come. The Ronin's plunge throws embers and stone chips out to both sides as it
## lands: grains, not a picture; and his full flight's cuts open on the foes he has passed, who alone are struck, not on him.
## The light that bursts from the Immortal's shield in the air is grains, not a picture.
const ALLOWED: PackedStringArray = ["knight crash 0", "knight nspecial 1", "knight slash_4_up 1", "knight slash_3 0", "knight slash_4 0", "knight slash_4_back 0", "shinobi nspecial 0", "shinobi nspecial_air 0", "medjay ledge_attack 0",
	"jaguar ledge_attack 0", "jaguar slam_land 1", "celtic_champion ledge_attack 0", "han_vanguard uspecial 0", "han_vanguard sword_down 0",
	"ronin dspecial_land 0", "ronin dspecial_land 1", "ronin sspecial_full 1", "immortal dspecial_air 0", "immortal dspecial_air 1", "immortal dspecial_air 2"]

## The second gate: nor may an area's rim reach farther than RIM art px (9 px of the game) past everything drawn. Not yet for the
## Ronin and the Gladiator, nor for the Shinobi, whose moves are being changed.
const RIM := 18
const RIM_FIGHTERS: PackedStringArray = ["chief", "huscarl", "knight", "monk"]
## Meant to be wider than the drawing: the landing's 25 px to both sides, the turn of the neutral air and of the corkscrew, the
## cleave's first frames for the one still on his sword, the arm's side of the up tilt and of the forward smash. The Warchief's second up air blow stands above the drawn axe: lower it
## misses the one his first blow has just lifted. The Knight's slashes at the height of his helm reach a little under the blade, where their flames
## hang: the Shaolin and the Warchief stood under them.
const RIM_ALLOWED: PackedStringArray = ["chief uair 2", "knight utilt 0", "knight fsmash 1", "knight nair 1", "knight uspecial 0", "knight cleave 0", "knight crash 0", "knight nspecial 1", "knight slash_4_up 1", "knight slash_3 0", "knight slash_4 0", "knight slash_4_back 0"]
## "fighter move frame" where the blade may be bare: none.
const BARE_ALLOWED: PackedStringArray = []

var _images := {}  # res path -> Image
var _rides := {}  # content/move_fx.json's moves, and its sheets (_on_trail)
var _ride_sheets := {}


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


func test_no_area_reaches_far_past_the_drawing() -> void:
	var bad := PackedStringArray()
	for fighter in RIM_FIGHTERS:
		for line in _off_sheets(fighter, Moves.from_file(Sim.MOVES_DIR + str(Sim.fighter_def(fighter).moves) + ".json"), _manifest(fighter), true):
			if not RIM_ALLOWED.has(line.get_slice(":", 0)):
				bad.append(line)
	assert_true(bad.is_empty(), "areas that reach more than %d art px past the drawing:\n%s" % [RIM, "\n".join(bad)])


## That gate itself: a blow whose radius is a few px too big is caught.
func test_an_area_too_big_is_caught() -> void:
	var moves := Moves.from_file(Sim.MOVES_DIR + "dane_axe.json")
	for h in moves.get_move(Moves.id_of("fair")).hitboxes:
		h.r += 8
	var bad := _off_sheets("huscarl", moves, _manifest("huscarl"), true)
	assert_true(bad.size() > 0 and bad[0].begins_with("huscarl fair 0:"), "named: %s" % [bad])


## No hole in the blade: while a blow of the Knight is out, the outer two thirds of his drawn sword lie in its areas (his manifest
## has the blade of every drawing).
func test_the_drawn_blade_strikes() -> void:
	var moves := Moves.from_file(Sim.MOVES_DIR + "longsword.json")
	var man := _manifest("knight")
	var bad := PackedStringArray()
	for name in Moves.NAMES:
		var mv: Moves.Move = moves.get_move(Moves.id_of(name))
		var e: Dictionary = man.anims[name]
		for f in mv.len:
			var out := mv.hitboxes.filter(func(h: Moves.Hitbox) -> bool: return f >= h.first and f <= h.last)
			var blade: Variant = e.blades[FramePlayer.frame_at(e, f)] if e.has("blades") else null
			if out.is_empty() or blade == null:
				continue
			var hilt := Vector2(blade[0], blade[1]) / 2.0
			var tip := Vector2(blade[2], blade[3]) / 2.0
			for k in 5:
				var p := hilt.lerp(tip, 0.35 + 0.65 * k / 4.0)
				var covers := func(h: Moves.Hitbox) -> bool:
					return Geometry2D.get_closest_point_to_segment(p, Vector2(h.x, h.y), Vector2(h.x2, h.y2)).distance_to(p) <= h.r + 1.0
				if not out.any(covers):
					var where := "knight %s %d" % [name, f]
					if not BARE_ALLOWED.has(where) and not bad.has(where):
						bad.append(where)
	assert_true(bad.is_empty(), "frames with a piece of the blade outside every area: %s" % ", ".join(bad))


## The gate itself: a centre pushed off the drawing is caught, and named.
func test_a_hitbox_off_the_drawing_is_caught() -> void:
	var moves := Moves.from_file(Sim.MOVES_DIR + "tomahawks.json")
	var h: Moves.Hitbox = moves.get_move(Moves.id_of("ftilt")).hitboxes[0]
	h.x += 60
	h.x2 += 60
	var bad := _off_art("chief", moves)
	assert_true(bad.size() > 0 and bad[0].begins_with("chief ftilt %d:" % h.id), "named: %s" % [bad])


func _manifest(fighter: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/%s/%s.json" % [fighter, fighter]))


## One line per centre off the drawing on one frame: "fighter move id: frame f, centre (x,y)".
func _off_art(fighter: String, moves: Moves) -> PackedStringArray:
	var dir := "res://art/frames/%s/" % fighter
	var man := _manifest(fighter)
	if man.has("sheets"):
		return _off_sheets(fighter, moves, man)
	var fx: Dictionary = {}
	if FileAccess.file_exists("res://art/fx/%s/slash.json" % fighter):
		fx = JSON.parse_string(FileAccess.get_file_as_string("res://art/fx/%s/slash.json" % fighter)).slash
	var cell := Vector2i(int(man.cell[0]), int(man.cell[1]))
	var anchor := Vector2i(int(man.anchor[0]), int(man.anchor[1]))
	var cols := int(man.get("cols", 1 << 30))
	var bad := PackedStringArray()
	for mv in moves.list:
		if mv == null:  # a special he does not have yet
			continue
		var e: Dictionary = man.anims[mv.name]
		var strip := _image(dir + str(e.png))
		var s: Dictionary = fx.get(mv.name, {})
		var sheet: Image = _image("res://art/fx/%s/%s" % [fighter, s.file]) if not s.is_empty() else null
		for h in mv.hitboxes:
			for f in range(h.first, h.last + 1):
				var i := FramePlayer.frame_at(e, f)
				var at := Vector2i(i % cols * cell.x, i / cols * cell.y)
				var area := Rect2i()  # the slash cell out on this frame, on its sheet: its own cell, in rows of its cols
				var corner := Vector2i.ZERO  # and where that cell's corner lies in the drawing's cell (their anchors meet)
				if sheet != null and f >= int(s.start) and (f - int(s.start)) / int(s.ticks) < int(s.frames):
					var k: int = (f - int(s.start)) / int(s.ticks)
					var size := Vector2i(int(s.cell[0]), int(s.cell[1]))
					var per_row := int(s.get("cols", 1 << 30))
					area = Rect2i(Vector2i(k % per_row, k / per_row) * size, size)
					corner = anchor - Vector2i(int(s.anchor[0]), int(s.anchor[1]))
				for p: Vector2i in [Vector2i(h.x, h.y), Vector2i(h.x2, h.y2)]:
					var c := Vector2i(anchor.x + 2 * p.x, anchor.y - 1 + 2 * p.y)  # hitfit.py's art px
					if not _drawn_near(strip, at, sheet, area, corner, cell, c):
						bad.append("%s %s %d: frame %d, centre (%d,%d)" % [fighter, mv.name, h.id, f, p.x, p.y])
	return bad


## WHIRLS: a staff, or the Legionary with his blade out, that turns a full circle has the ring it sweeps for its area, though one drawing shows it edge on: each
## centre is on it at one time of the move at least.
const WHIRLS: PackedStringArray = ["monk/nair", "monk/dsmash", "monk/uspecial", "monk/nspecial", "legionary/uspecial", "legionary/uspecial_air"]


## The same for a fighter packed on sheets (tools/art/atlas/pack.py): each drawing has its own place and size there, in
## texels of `zoom` art px. Left out: the thrown weapon's own move, and the ancestor's blows, which are no drawing of his.
## `rim`: not the centres and GAP, but the points of the area's rim and RIM.
func _off_sheets(fighter: String, moves: Moves, man: Dictionary, rim := false) -> PackedStringArray:
	var gap := RIM if rim else GAP
	var step := 2 if rim else 1
	var own := "res://art/fx/%s/slash.json" % fighter
	var fx: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(own)).slash if FileAccess.file_exists(own) else {}
	var chain: Dictionary = {}
	if FileAccess.file_exists("res://art/frames/%s/chain.json" % fighter):
		chain = JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/%s/chain.json" % fighter))
	var bad := PackedStringArray()
	for mv in moves.list:
		if mv == null or mv.pet or mv.name in ["axe", "answer", "pot", "blast", "fist", "rain", "bottle", "beam", "beam_full", "falcon_stoop", "loose_horse", "pilum", "pilum_on", "isijula", "isijula_on", "herd", "horn_run", "horn_spear", "horns_shut"]:  # not his body: test_fighter_props.gd, test_shinobi.gd
			continue
		var s: Dictionary = fx.get(mv.name, fx.get(mv.name + "_back", {}))
		var met := {}  # the centres that are on the drawing at some time,
		var off := []  # and those that are not: [centre, what to say]
		for h in mv.hitboxes:
			if fighter == "pirate" and (h.burn > 0 or (h.pet == 1 and mv.name in ["ftilt", "bair"]) or mv.name == "utilt"):  # the ball of fire, his monkey out on his fist or foot, the ghost ship and its wave: pictures of their own (content/move_fx.json, FighterProps)
				continue
			if "%s/%s" % [fighter, mv.name] == "immortal/lance":  # shortcut: a stand-in picture without a lance, until his ride is drawn
				continue
			if h.ghost or "%s/%s" % [fighter, mv.name] == "chief/uspecial" or (mv.name == "slam" and h.id == 3):  # the vulture's wings: test_fighter_props.gd; the slam's wave is the floor's dust
				continue
			var anim: String = mv.name
			if h.aim > 0 and man.anims.has("%s_%s" % [anim, Moves.AIM_NAMES[h.aim]]):  # aimed up or down: its own drawings
				anim += "_" + Moves.AIM_NAMES[h.aim]
			var e: Dictionary = man.anims[anim]
			for f in range(h.first, h.last + 1):
				var r: Array = e.rects[FramePlayer.frame_at(e, f)]
				var sheet := _image("res://art/frames/%s/%s" % [fighter, man.sheets[int(r[0])]])
				var k: int = (f - int(s.start)) / int(s.ticks) if not s.is_empty() and f >= int(s.start) else -1
				if s.has("loop") and k >= int(s.frames):  # FramePlayer._show_slash
					k = int(s.frames) - int(s.loop) + (k - int(s.frames)) % int(s.loop)
				var points: Array = [Vector2(h.x, h.y) * 2.0, Vector2(h.x2, h.y2) * 2.0]
				if rim:
					points = _rim(h)
				for p: Vector2 in points:
					if _any_near(sheet, Rect2i(int(r[1]), int(r[2]), int(r[3]), int(r[4])), p / float(man.zoom) - Vector2(r[5], r[6]), gap / float(man.zoom), step):
						met[p] = true
						continue
					if s.has("rects"):  # each picture its own box, before him and behind
						var near := false
						var fine := float(s.get("zoom", 1.0))
						var shown := "%s_%d" % [mv.name, Effects.bear_step(h.held.x)]  # the Highlander's bear has its own pictures for every step of the hold
						if not fx.has(shown + "_back"):
							shown = mv.name
						for part: String in [shown, shown + "_back"]:
							var q: Dictionary = fx.get(part, {})
							var n: int = (f - int(q.get("start", 0))) / int(q.get("ticks", 1))
							if q.is_empty() or f < int(q.start) or n >= int(q.frames):
								continue
							var c: Array = q.rects[n]
							near = near or _any_near(_image("res://art/fx/%s/%s" % [fighter, q.file]), Rect2i(int(c[0]), int(c[1]), int(c[2]), int(c[3])), p / fine - Vector2(c[4], c[5]), gap / fine, step)
						if near:
							met[p] = true
							continue
					elif k >= 0 and k < int(s.frames):
						var cell := Vector2i(int(s.cell[0]), int(s.cell[1]))
						var cols := int(s.get("cols", 1 << 30))
						var fine := float(s.get("zoom", 1.0))
						if _any_near(_image("res://art/fx/%s/%s" % [fighter, s.file]), Rect2i(Vector2i(k % cols, k / cols) * cell, cell), p / fine + Vector2(s.anchor[0], s.anchor[1]), gap / fine, step):
							met[p] = true
							continue
					if fx.is_empty() and _on_trail("%s/%s" % [fighter, mv.name], f, p, gap, step):
						met[p] = true
						continue
					if h.tags.has("spirit") and _on_spirit("%s/%s" % [fighter, mv.name], f, p, gap, step):
						met[p] = true
						continue
					if _on_chain(chain, anim, f, p / float(man.zoom), gap / float(man.zoom)) or (fighter == "chief" and _on_tossed_axe(anim, f, p, gap)):
						met[p] = true
						continue
					off.append([p, "%s %s %d: frame %d, centre (%d,%d)" % [fighter, mv.name, h.id, f, p.x / 2, p.y / 2]])
		for o: Array in off:
			if not ("%s/%s" % [fighter, mv.name] in WHIRLS and met.has(o[0])):
				bad.append(o[1])
	return bad


## The Ronin has no slash sheet: his blade's sweep between two drawings, and his serpent, are pictures that ride on him (content/move_fx.json).
func _on_trail(move: String, f: int, p: Vector2, gap: float, step: int) -> bool:
	if _rides.is_empty():
		_rides = JSON.parse_string(FileAccess.get_file_as_string(MoveFx.RULES)).moves
		_ride_sheets = JSON.parse_string(FileAccess.get_file_as_string("res://art/fx/move/fx.json")).fx
	for r: Dictionary in _rides.get(move, []):
		var n: int = f - int(r.get("from", 0))
		var q: Dictionary = _ride_sheets.get(r.sheet, {})
		if not (r.get("ride", false) or r.get("runs", false)) or not q.has("rects") or n < 0 or n >= int(r.ticks[-1]):
			continue
		var c: Array = q.rects[r.ticks.rfind_custom(func(t: float) -> bool: return t <= n)]
		if _any_near(_image("res://art/fx/move/%s" % q.file), Rect2i(int(c[0]), int(c[1]), int(c[2]), int(c[3])), p / float(q.px) - Vector2(c[4], c[5]), gap / float(q.px), step):
			return true
	return false


## His animal of content/spirits.json, as view/spirit.gd lays it: whole while it strikes, and with him so long.
func _on_spirit(move: String, f: int, p: Vector2, gap: float, step: int) -> bool:
	for r: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(MoveFx.RULES)).moves.get(move, []):
		if not r.has("spirit"):
			continue
		var how: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/spirits.json")).spirits[r.spirit]
		var q: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/fx/move/fx.json")).fx[r.sheet]
		var n: int = f - int(r.get("from", 0))
		if n < int(how.come[1]) or n >= int(how.go[0]) or n >= int(how.get("with", 0)):
			continue  # another of the move's may be there
		var c: Array = q.rects[Spirit._pose(how, n)]
		var at := Spirit.place(how, n)
		var side := Vector2(-p.x if r.get("back", false) else p.x, p.y)  # one that runs behind him is drawn turned round
		var on := (side - Vector2(at.x, at.y)).rotated(-deg_to_rad(at.z)) / float(q.px) - Vector2(c[4], c[5])
		if _any_near(_image("res://art/fx/move/%s" % q.file), Rect2i(int(c[0]), int(c[1]), int(c[2]), int(c[3])), on, gap / float(q.px), step):
			return true
	return false


## Eight points round each end of the area, without those on the side of its other end; art px from his feet.
static func _rim(h: Moves.Hitbox) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var a := Vector2(h.x, h.y)
	var b := Vector2(h.x2, h.y2)
	for ends: Array in [[a, b], [b, a]]:
		for k in 8:
			var d := Vector2.from_angle(k * PI / 4.0)
			if d.dot(ends[1] - ends[0]) <= 0.001:
				out.append((ends[0] + d * h.r) * 2.0)
	return out


## Within `gap` art px of the axe the Warchief's up air throws over his head (view/fighter_props.gd draws it; 17 art px to its rim at his size).
static func _on_tossed_axe(anim: String, f: int, p: Vector2, gap: float) -> bool:
	if anim != "uair" or f <= FighterProps.TOSS[0] or f >= FighterProps.TOSS[1]:
		return false
	var u := float(f - FighterProps.TOSS[0]) / (FighterProps.TOSS[1] - FighterProps.TOSS[0])
	return p.distance_to(FighterProps.TOSS_PATH[0].bezier_interpolate(FighterProps.TOSS_PATH[1], FighterProps.TOSS_PATH[2], FighterProps.TOSS_PATH[3], u)) <= gap + 17.0


## Within `gap` texels of the chain the game lays that frame, or of the ball or its trail (view/chain_view.gd).
func _on_chain(chain: Dictionary, anim: String, f: int, p: Vector2, gap: float) -> bool:
	var rows: Array = chain.get("anims", {}).get(anim, [])
	if rows.is_empty() or not rows[mini(f, rows.size() - 1)] is Array:
		return false
	var row: Array = rows[mini(f, rows.size() - 1)]
	var hand := Vector2(row[ChainView.HAND_X], row[ChainView.HAND_Y])
	var ball := Vector2(row[ChainView.BALL_X], row[ChainView.BALL_Y])
	var bow := Vector2(row[ChainView.BOW_X], row[ChainView.BOW_Y])
	if row.size() > ChainView.PIECE and int(row[ChainView.PIECE]) >= 0 and _on_piece(chain, row, p, gap):
		return true
	if p.distance_to(ball) <= gap + float(chain.balls[0][2]) / 2.0:
		return true
	for i in ChainView.STEPS + 1:
		var u := float(i) / ChainView.STEPS
		if p.distance_to(hand.lerp(ball, u) + bow * 4.0 * u * (1.0 - u)) <= gap:
			return true
	if int(row[ChainView.TRAIL]) < 0:
		return false
	var t: Array = chain.trails[int(row[ChainView.TRAIL])]
	var size: float = float(t[6]) if t.size() > 6 else 2.0
	return _any_near(_image("res://art/frames/shinobi/chain.png"), Rect2i(int(t[0]), int(t[1]), int(t[2]), int(t[3])),
			(p - Vector2(t[4], t[5])) / size, gap / size)


## Within `gap` texels of the sickle at the chain's end, as ChainView._put lays it.
func _on_piece(chain: Dictionary, row: Array, p: Vector2, gap: float) -> bool:
	var q: Array = chain.pieces[int(row[ChainView.PIECE])]
	var corner := Vector2(row[ChainView.BALL_X], row[ChainView.BALL_Y]) + Vector2(q[4], q[5]) - Vector2(q[2], q[3]) / 2.0
	return _any_near(_image("res://art/frames/shinobi/chain.png"), Rect2i(int(q[0]), int(q[1]), int(q[2]), int(q[3])), p - corner, gap)


## The owner, 23 Dec 2026: "the sickle and the chain are detached". On every frame the chain ends on the sickle it draws and begins at
## the drawn body, within 1 px of the game (4.5 texels).
func test_the_chain_holds_the_sickle_and_his_hand_holds_the_chain() -> void:
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/shinobi/shinobi.json"))
	var chain: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/frames/shinobi/chain.json"))
	var seen := 0
	for move: String in ["sspecial", "throw_air", "reel", "reel_air"]:
		var e: Dictionary = man.anims[move]
		for f in chain.anims[move].size():
			if not chain.anims[move][f] is Array:
				continue
			var row: Array = chain.anims[move][f]
			assert_true(_on_piece(chain, row, Vector2(row[ChainView.BALL_X], row[ChainView.BALL_Y]), 4.5), "%s frame %d: the ring" % [move, f])
			var r: Array = e.rects[FramePlayer.frame_at(e, f)]
			assert_true(_any_near(_image("res://art/frames/shinobi/%s" % man.sheets[int(r[0])]), Rect2i(int(r[1]), int(r[2]), int(r[3]), int(r[4])),
					Vector2(row[ChainView.HAND_X] - r[5], row[ChainView.HAND_Y] - r[6]), 4.5), "%s frame %d: his hand" % [move, f])
			seen += 1
	assert_gt(seen, 100)


## The owner, 23 Dec 2026: "he grabs the ledge in the wrong area". Every fighter's hang is drawn with something of him (hand, blade) within
## 3 px of the stage's corner, where the game draws him (view/main.gd _at_corner()).
func test_every_fighter_hangs_on_the_corner() -> void:
	for fighter in Sim.fighter_list():
		var dir := "res://art/frames/%s/" % fighter
		var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + fighter + ".json"))
		var e: Dictionary = man.anims.ledge_hang
		var from := Vector2(Fighter.HANG_X, -Fighter.HANG_Y) * 2.0 / Fighter.SUB  # the corner from his ground point, art px
		if e.has("corner"):
			from = -Vector2(e.corner[0], e.corner[1])
		for k in int(e.frames):
			if man.has("sheets"):
				var r: Array = e.rects[k]
				assert_true(_any_near(_image(dir + str(man.sheets[int(r[0])])), Rect2i(int(r[1]), int(r[2]), int(r[3]), int(r[4])),
						from / float(man.zoom) - Vector2(r[5], r[6]), 6.0 / float(man.zoom)), "%s, drawing %d" % [fighter, k + 1])
			else:
				var cell := Vector2i(int(man.cell[0]), int(man.cell[1]))
				var cols := int(man.get("cols", 1 << 30))
				assert_true(_any_near(_image(dir + str(e.png)), Rect2i(Vector2i(k % cols, k / cols) * cell, cell),
						from + Vector2(man.anchor[0], man.anchor[1]), 6.0), "%s, drawing %d" % [fighter, k + 1])


## A pixel with any alpha (a sheet with a colour table: any number but 0) within `gap` of c (from the corner of `area`), inside `area` of the image; every `step`th pixel is looked at.
static func _any_near(image: Image, area: Rect2i, c: Vector2, gap: float, step := 1) -> bool:
	var table: bool = image.get_format() == Image.FORMAT_L8
	for y in range(maxi(0, floori(c.y - gap)), mini(area.size.y, ceili(c.y + gap) + 1), step):
		for x in range(maxi(0, floori(c.x - gap)), mini(area.size.x, ceili(c.x + gap) + 1), step):
			if Vector2(x, y).distance_to(c) <= gap and image.get_pixel(area.position.x + x, area.position.y + y)[0 if table else 3] > 0.0:
				return true
	return false


## A pixel with any alpha within GAP of c, in the cell at `at` of the strip or in the slash cell `area` of the sheet,
## whose corner lies at `corner` of the strip's cell (no slash: an empty area).
static func _drawn_near(strip: Image, at: Vector2i, sheet: Image, area: Rect2i, corner: Vector2i, cell: Vector2i, c: Vector2i) -> bool:
	for dy in range(-GAP, GAP + 1):
		for dx in range(-GAP, GAP + 1):
			var q := c + Vector2i(dx, dy)
			if dx * dx + dy * dy > GAP * GAP or q.x < 0 or q.y < 0 or q.x >= cell.x or q.y >= cell.y:
				continue
			var on_sheet := area.position + q - corner
			if strip.get_pixelv(at + q).a8 > 0 or (area.has_point(on_sheet) and sheet.get_pixelv(on_sheet).a8 > 0):
				return true
	return false


## The PNG as it is on disk (not the imported texture: headless runs have no texture data).
func _image(path: String) -> Image:
	if not _images.has(path):
		_images[path] = Image.load_from_file(ProjectSettings.globalize_path(path))
	return _images[path]
