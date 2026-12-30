extends GutTest
## MVP §10, Track B: the content files are well made, agree with the animations, sit in the sword fighters' bands,
## and meet §14's feel targets on the built sim. The only file in tests/core/ that reads content/, so it is also the
## alarm when the owner's tweaks break a target.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const TIMINGS := "res://art/anims/timings.json"

# In Moves.NAMES order: each move's kind, and the flip Ultimate gives every one of its hitboxes.
const KINDS: PackedStringArray = ["jab", "jab", "jab", "tilt", "tilt", "tilt", "dash", "smash", "smash", "smash",
	"aerial", "aerial", "aerial", "aerial", "aerial", "getup"]
const FLIPS: PackedStringArray = ["F", "F", "F", "F", "POS", "POS", "F", "F", "POS", "POS", "POS", "F", "B", "POS", "POS",
	"POS"]

# §10's sword bands, in the table's columns: first hit, FAF, damage, bkb, kbg, hitlag, r, angles (whole angles or
# [lo, hi]; empty = any), hold (smashes), autocancel before + 1 and from + 1 (aerials). Both ends are inside.
const BANDS := {
	"jab1": [[2, 7], [20, 30], [15, 75], [15, 55], [10, 60], [70, 180], [3, 10], [38, 62, 69, 180, 361], [], []],
	"jab2": [[3, 7], [17, 34], [15, 60], [10, 62], [10, 75], [100, 170], [5, 9], [45, 180, 361], [], []],
	"jab3": [[3, 8], [31, 45], [30, 70], [50, 75], [50, 160], [150, 220], [5, 15], [[30, 70], 361], [], []],
	"ftilt": [[6, 15], [26, 45], [20, 135], [20, 55], [20, 105], [60, 130], [4, 13], [], [], []],
	"utilt": [[4, 11], [26, 52], [40, 140], [20, 80], [30, 140], [60, 160], [3, 18], [[65, 108]], [], []],
	"dtilt": [[3, 13], [20, 43], [30, 110], [15, 90], [25, 90], [70, 130], [2, 11], [], [], []],
	"dash_attack": [[6, 21], [33, 57], [30, 150], [35, 100], [50, 160], [70, 170], [3, 15], [], [], []],
	"fsmash": [[10, 31], [42, 84], [60, 360], [20, 80], [12, 122], [60, 200], [3, 13], [], [3, 25], []],
	"usmash": [[6, 25], [43, 78], [50, 320], [30, 85], [75, 148], [70, 200], [4, 15], [[60, 100]], [3, 13], []],
	"dsmash": [[4, 21], [38, 83], [40, 260], [10, 85], [50, 113], [70, 200], [2, 19], [[27, 78], 361], [1, 9], []],
	"nair": [[4, 13], [36, 60], [30, 110], [10, 105], [30, 150], [70, 180], [5, 27], [], [], [[2, 10], [16, 54]]],
	"fair": [[5, 18], [34, 54], [30, 140], [20, 68], [26, 147], [70, 220], [3, 17], [], [], [[0, 9], [20, 53]]],
	"bair": [[6, 19], [25, 55], [40, 150], [10, 80], [60, 198], [70, 200], [3, 17], [[28, 72], 361], [], [[0, 7], [26, 47]]],
	"uair": [[5, 16], [27, 60], [40, 160], [10, 90], [60, 143], [70, 200], [4, 14], [[50, 106]], [], [[2, 11], [16, 56]]],
	"dair": [[4, 22], [28, 80], [60, 190], [0, 97], [55, 108], [70, 150], [5, 14], [], [], [[2, 13], [26, 65]]],
	"getup_attack": [[18, 20], [45, 47], [70, 70], [80, 80], [48, 48], [100, 100], [10, 11], [48], [], []],
}

# §10 target 2's cases: the aerial, the left stick's x on frames 1 to 4, where the target stands (px; behind < 0).
const SHORT_HOPS := [["nair", 0, 0], ["nair", 0, 20], ["nair", 0, -20], ["fair", 64, 10], ["fair", 64, 25],
	["fair", 64, 40], ["bair", -64, -15], ["bair", -64, -25], ["bair", -64, -40]]  # -40: the late low hitbox under
# the chest-high thrust reaches him (the owner: "Gladiator back air")

const ENTRY_FIELDS: PackedStringArray = ["key", "value", "default", "min", "max", "step", "unit", "group", "label"]

var t: Tuning
var moves: Moves
var weapon := "short_sword"  # timings.json's class for `moves`

# katana.json's known departures from the bands, waiting on the owner (docs/handoff/hitbox-audit.md §4): the bair's
# approved spike, and the getup attack's reach.
const KATANA_OWNER_ITEMS: PackedStringArray = ["bair hitbox 0: angle 280 is not one of the band's [[28, 72], 361]", "bair hitbox 1: angle 280 is not one of the band's [[28, 72], 361]",
	"bair hitbox 2: angle 280 is not one of the band's [[28, 72], 361]", "bair hitbox 3: angle 280 is not one of the band's [[28, 72], 361]",
	"jab3: first hit (from + 1) is 10, outside the band 3 to 8",  # a wind-up that can be read (30 Dec 2026)
	"dtilt: first hit (from + 1) is 17, outside the band 3 to 13"]  # the serpent's wind-up (owner, 30 Dec 2026)
# longsword.json's: the get-up attack's blows are as thin as the drawn sword (the hit area review, 23 Dec 2026).
const LONGSWORD_ITEMS: PackedStringArray = ["getup_attack hitbox 0: r is 9, outside the band 10 to 11", "getup_attack hitbox 1: r is 9, outside the band 10 to 11"]


func before_all() -> void:
	t = Tuning.from_file()
	moves = Moves.from_file()


# --- the files ---

## Attack audit #57: the Ronin's katana.json gets the same file checks as short_sword.json.
func test_the_katana_meets_the_same_checks() -> void:
	var keep := moves
	moves = Moves.from_file(Sim.MOVES_DIR + "katana.json")
	moves.list.resize(Moves.NAMES.size())  # his specials: test_ronin.gd
	weapon = "katana"
	test_every_move_agrees_with_timings_json()
	test_every_move_is_well_formed()
	test_moves_sit_in_the_sword_bands()
	moves = keep
	weapon = "short_sword"


## The Knight's longsword.json gets the same file checks (docs/fighters/knight_moveset.md, "The data").
func test_the_longsword_meets_the_same_checks() -> void:
	var keep := moves
	moves = Moves.from_file(Sim.MOVES_DIR + "longsword.json")
	moves.list.resize(Moves.NAMES.size())  # his specials: test_knight_specials.gd
	weapon = "longsword"
	assert_true(_moves_loaded(), "all 16 moves loaded")
	test_every_move_agrees_with_timings_json()
	test_every_move_is_well_formed()
	test_moves_sit_in_the_sword_bands()
	moves = keep
	weapon = "short_sword"


func test_moves_file_loads_without_errors() -> void:
	assert_true(_moves_loaded(), "all 16 moves loaded")


func test_every_move_agrees_with_timings_json() -> void:
	if not _moves_loaded():
		return
	var timings: Dictionary = _json(TIMINGS).get("classes", {}).get(weapon, {})
	var bad := PackedStringArray()
	for mv in moves.list:
		var want: Dictionary = timings.get(mv.name, {})
		var windows := []
		for h in mv.hitboxes:
			windows.append([h.first, h.last])
		if int(want.get("len", -1)) != mv.len:
			bad.append("%s: len is %d, timings.json says %s" % [mv.name, mv.len, want.get("len")])
		if _frames(windows) != _frames(want.get("active", [])):
			bad.append("%s: the hitboxes are out on frames %s, timings.json's active frames are %s"
					% [mv.name, _frames(windows), _frames(want.get("active", []))])
		if int(want.get("charge", -1)) != mv.charge:
			bad.append("%s: charge is %d, timings.json says %s" % [mv.name, mv.charge, want.get("charge", "none")])
	assert_true(bad.is_empty(), "\n".join(bad))


## The loader's checks of §8.3 are _moves_loaded(); this adds what the loader cannot know.
func test_every_move_is_well_formed() -> void:
	if not _moves_loaded():
		return
	var air: Array = _json(TIMINGS).get("air", [])
	var bad := PackedStringArray()
	for mv in moves.list:
		var kind: String = Moves.KIND_NAMES[mv.kind]
		if kind != KINDS[mv.id]:
			bad.append("%s: kind is %s, should be %s" % [mv.name, kind, KINDS[mv.id]])
		if (kind == "aerial") != air.has(mv.name):
			bad.append("%s: kind is %s, but timings.json's air list %s it"
					% [mv.name, kind, "has" if air.has(mv.name) else "does not have"])
		for n in mv.hitboxes.size():
			var flip: String = Moves.FLIP_NAMES[mv.hitboxes[n].flip]
			if flip != FLIPS[mv.id]:
				bad.append("%s hitbox %d: flip is %s, should be %s" % [mv.name, n, flip, FLIPS[mv.id]])
	assert_true(bad.is_empty(), "\n".join(bad))


func test_moves_sit_in_the_sword_bands() -> void:
	if not _moves_loaded():
		return
	var bad := PackedStringArray()
	for mv in moves.list:
		var b: Array = BANDS[mv.name]
		var first := mv.len
		for h in mv.hitboxes:
			first = mini(first, h.first)
		_band(bad, mv.name, "first hit (from + 1)", first + 1, b[0])
		_band(bad, mv.name, "FAF (iasa + 1, 1 frame of slack)", mv.iasa + 1, [b[1][0] - 1, b[1][1] + 1])
		for n in mv.hitboxes.size():
			var h: Moves.Hitbox = mv.hitboxes[n]
			var at := "%s hitbox %d" % [mv.name, n]
			_band(bad, at, "damage", h.damage, b[2])
			_band(bad, at, "bkb", h.bkb, b[3])
			_band(bad, at, "kbg", h.kbg, b[4])
			_band(bad, at, "hitlag", h.hitlag, b[5])
			_band(bad, at, "r", h.r, b[6])
			if not _angle_in(h.angle, b[7]):
				bad.append("%s: angle %d is not one of the band's %s" % [at, h.angle, b[7]])
		if mv.kind == Moves.Kind.SMASH:
			_band(bad, mv.name, "charge + 1", mv.charge + 1, b[8])
		if mv.kind == Moves.Kind.AERIAL:
			_band(bad, mv.name, "landing_lag", mv.landing_lag, [7, 14])
			_band(bad, mv.name, "autocancel_before + 1", mv.autocancel_before + 1, b[9][0])
			_band(bad, mv.name, "autocancel_from + 1", mv.autocancel_from + 1, b[9][1])
	for item: String in {"katana": KATANA_OWNER_ITEMS, "longsword": LONGSWORD_ITEMS}.get(weapon, PackedStringArray()):
		var at: int = bad.find(item)
		assert_gte(at, 0, "still a departure, or take it off the list: " + item)
		if at >= 0:
			bad.remove_at(at)
	assert_true(bad.is_empty(), "\n".join(bad))


func test_tuning_file_has_every_key_once() -> void:
	var entries: Array = _json(Tuning.PATH).get("entries", [])
	var keys := PackedStringArray()
	var bad := PackedStringArray()
	for e: Dictionary in entries:
		var key := str(e.get("key"))
		keys.append(key)
		for field in ENTRY_FIELDS:
			if not e.has(field):
				bad.append("%s: \"%s\" is missing" % [key, field])
		for field in ["value", "default", "min", "max", "step"]:
			if e.has(field) and not _whole(e[field]):
				bad.append("%s: \"%s\" is %s, not a whole number" % [key, field, e[field]])
		for field in ["value", "default"]:
			var v := int(e.get(field, 0))
			if v < int(e.get("min", 0)) or v > int(e.get("max", 0)):
				bad.append("%s: \"%s\" %d is outside min %s to max %s" % [key, field, v, e.get("min"), e.get("max")])
	assert_eq(Tuning.KEYS.size(), 107, "§3.3's 105 keys and the two of the Knight's start and stop")
	for key in Tuning.KEYS:
		if keys.count(String(key)) != 1:
			bad.append("%s is in the file %d times" % [key, keys.count(String(key))])
	for key in keys:
		if not Tuning.KEYS.has(StringName(key)):
			bad.append("%s is not one of Tuning.KEYS" % key)
	assert_true(bad.is_empty(), "\n".join(bad))


func test_tuning_defaults_equal_the_code() -> void:
	var shipped := {}
	for e: Dictionary in _json(Tuning.PATH).get("entries", []):
		shipped[str(e.get("key"))] = int(e.get("default", 0))
	var code := Tuning.new()
	var bad := PackedStringArray()
	for key in Tuning.KEYS:
		var k := String(key)
		if not shipped.has(k) or shipped[k] != code.get_value(key):
			bad.append("%s: the file's default is %s, Tuning.new() has %d"
					% [k, shipped.get(k, "missing"), code.get_value(key)])
	assert_true(bad.is_empty(), "\n".join(bad))


# --- KOs (§10's KO test, §14 target 6) ---

func test_forward_smash_kos_between_90_and_150_at_centre_stage() -> void:
	if not _moves_loaded():
		return
	assert_between(_lowest_ko(215, InputFrame.C_RIGHT), 90, 150,  # 25 px: inside the drawn stab (hitbox pick 2)
			"fsmash's lowest KO % at centre stage (the model: 128; -1 = none up to 200)")


## Measured with the bigger maps' kill lines of 29 December.
func test_other_kill_moves_ko_in_their_bands() -> void:
	if not _moves_loaded():
		return
	assert_between(_lowest_ko(236, InputFrame.C_UP), 130, 155, "usmash's lowest KO % (the model: 125, before the kill lines went out; -1 = none)")
	assert_between(_lowest_ko(210, InputFrame.C_DOWN), 160, 190, "dsmash's lowest KO % (the model: 145; -1 = none)")
	assert_between(_lowest_ko(215, InputFrame.C_LEFT, true), 140, 172,
			"bair's lowest KO % from the air (the model: 136; -1 = none)")


# --- §14's targets ---

func test_a_missed_smash_can_be_punished() -> void:
	if not _moves_loaded():
		return
	for mv in moves.list:
		if mv.kind == Moves.Kind.SMASH:
			var last := 0
			for h in mv.hitboxes:
				last = maxi(last, h.last)
			assert_gte(mv.iasa - last, 20, "%s: frames from its last hitbox frame to iasa" % mv.name)


## Target 1.
func test_jab_combo_connects_at_every_range() -> void:
	if not _moves_loaded():
		return
	var bad := PackedStringArray()
	for d in [0, 4, 8, 12, 16, 20, 24, 28, 32, 35]:
		for p in [0, 60, 120, 180]:
			var sim := _fight(200, 200 + d)
			sim.fighters[1].percent = p * 1000
			var hits := []
			for frame in 120:
				_step(sim, InputFrame.pack(InputFrame.ATTACK, 0, 0) if frame < 60 and frame % 2 == 0 else N, N)  # tapped: jab 3 needs a fresh press (decision 77)
				var hit := _victim_event(sim, "hit")
				if not hit.is_empty():
					hits.append(Moves.NAMES[hit.move])
			if hits != ["jab1", "jab2", "jab3"]:
				bad.append("%d px, %d %%: the hits were %s" % [d, p, hits])
	assert_true(bad.is_empty(), "tapped Attack should hit with jab1, jab2, jab3:\n" + "\n".join(bad))


## The full audit's DATA-5: the test above stops at 35 px, from before the longer sword. This one finds the farthest
## distance at which jab1 touches a standing fighter (37 px with the shipped data) and checks the combo there and
## 1 px nearer, so a change of reach cannot leave the far end unchecked.
func test_jab_combo_connects_at_the_longest_reach() -> void:
	if not _moves_loaded():
		return
	var reach := -1
	var hits_at := {}  # [d, p] -> the moves that hit
	for d in range(30, 46):
		for p in [0, 60, 120, 180]:
			var sim := _fight(200, 200 + d)
			sim.fighters[1].percent = p * 1000
			var hits := []
			for frame in 120:
				_step(sim, InputFrame.pack(InputFrame.ATTACK, 0, 0) if frame < 60 and frame % 2 == 0 else N, N)  # tapped: jab 3 needs a fresh press (decision 77)
				var hit := _victim_event(sim, "hit")
				if not hit.is_empty():
					hits.append(Moves.NAMES[hit.move])
			hits_at[[d, p]] = hits
			if not hits.is_empty() and hits[0] == "jab1":  # past it only jab3, which steps in, touches
				reach = d
	assert_gt(reach, 35, "jab1 reaches past the old test's last distance")
	for d: int in [reach - 1, reach]:
		for p in [0, 60, 120, 180]:
			assert_eq(hits_at[[d, p]], ["jab1", "jab2", "jab3"], "%d px, %d %%" % [d, p])



## Target 2.
func test_short_hop_aerials_hit_a_standing_fighter() -> void:
	if not _moves_loaded():
		return
	var bad := PackedStringArray()
	for c: Array in SHORT_HOPS:
		var sim := _fight(200, 200 + c[2])
		sim.fighters[1].invuln = 600  # nothing connects, so he stays put
		var id := Moves.id_of(c[0])
		var touching := 0
		for frame in 60:  # the hop has landed by then
			var buttons: int = (InputFrame.JUMP | InputFrame.ATTACK) if frame == 0 else 0
			_step(sim, InputFrame.pack(buttons, c[1] if frame < 4 else 0, 0), N)
			var a: Fighter = sim.fighters[0]
			if a.state == S.AIR_ATTACK and a.move == id and _touching(sim):
				touching += 1
		if touching < 2:
			bad.append("%s, the target at %d px: it touches on %d frames" % [c[0], c[2], touching])
	assert_true(bad.is_empty(), "a short-hop aerial should touch on 2 or more frames:\n" + "\n".join(bad))


## Overhaul stream 3: every sweetspot of every fighter can land, on a band of 4 px or more. A standing target is moved
## past the attacker 1/4 px at a time, sideways on his floor, and up and down through the sweetspot's own x (the dair's
## meteor and the up-moves' tips only land on a target above or below). Where the move's first touch is the
## sweetspot, it lands; its band is how wide those places are, added up along the scan (stream 1's measure: the
## fsmash tip lands 3 px out on frame 13 and 2 px further on frame 14, a band of 5). A sweetspot is an id with its
## "back" and "late" tags: the entries that split it by drawing are one sweetspot, and so is a piece that fills the ball's way
## from the ball's own place with its blow (the Shinobi's id 5). Geometry only, frame by frame through the move, as
## Sim.hitboxes() (without the sweep) and Sim._first_touch() (file order) see it. A shot flies on past him meanwhile.
func test_every_sweetspot_can_land() -> void:
	var bad := PackedStringArray()
	for fighter in Sim.fighter_list() + PackedStringArray(["ronin"]):  # he is still a draft
		var mvs := Moves.from_file(Sim.MOVES_DIR + str(Sim.fighter_def(fighter).moves) + ".json")
		for mv in mvs.list:
			var sweet := {}  # "id [back] [late]" -> its entries
			for n in mv.hitboxes.size():
				var h: Moves.Hitbox = mv.hitboxes[n]
				if h.tags.has("sweetspot"):
					var key := "id %d%s%s" % [h.id, " back" if h.tags.has("back") else "", " late" if h.tags.has("late") else ""]
					for o: Moves.Hitbox in mv.hitboxes:
						if o.id < h.id and o.tags == h.tags and o.aim == h.aim and o.first <= h.first and o.last >= h.first \
								and [o.x, o.y, o.damage, o.angle, o.bkb, o.kbg] == [h.x, h.y, h.damage, h.angle, h.bkb, h.kbg]:
							key = key.replace("id %d" % h.id, "id %d" % o.id)
							break
					sweet[key] = sweet.get(key, []) + [n]
			if sweet.is_empty():
				continue
			var fly: int = mv.movement[0].z if mvs.list.any(func(o: Moves.Move) -> bool: return o.shot >= 0 and mvs.get_move(o.shot) == mv) and not mv.movement.is_empty() else 0
			var boxes := _boxes_by_frame(mv, fly)
			var scans := [_first_touches(boxes, range(-100 * SUB, 100 * SUB + 1, SUB / 4).map(
					func(x: int) -> Vector2i: return Vector2i(x, 0)))]
			for key: String in sweet:
				var band := 0
				for n: int in sweet[key]:
					var x: int = mv.hitboxes[n].x * SUB
					scans.append(_first_touches(boxes, range(-120 * SUB, 80 * SUB + 1, SUB / 4).map(
							func(y: int) -> Vector2i: return Vector2i(x, y))))
				for scan: Array in scans:
					band = maxi(band, _landings(scan, sweet[key]))
				if band < 16:
					bad.append("%s %s sweetspot %s: its widest band is %.2f px" % [fighter, mv.name, key, band / 4.0])
	assert_true(bad.is_empty(), "every sweetspot should land on a band of 4 px or more:\n" + "\n".join(bad))


## Per move frame, the move's hitboxes out then, as Sim.hitboxes() makes them for an attacker at (0, 0) facing right.
static func _boxes_by_frame(mv: Moves.Move, fly := 0) -> Array:
	var out := []
	for f in mv.len:
		var boxes: Array[PackedInt32Array] = []
		for n in mv.hitboxes.size():
			var h: Moves.Hitbox = mv.hitboxes[n]
			if f >= h.first and f <= h.last:
				boxes.append(PackedInt32Array([h.x * SUB + fly * f, h.y * SUB, h.x2 * SUB + fly * f, h.y2 * SUB, h.r * SUB, n]))
		if not boxes.is_empty():
			out.append(boxes)
	return out


## For a standing target's feet at each place (sub-pixels), the hitbox entry of the move's first touch, or -1.
static func _first_touches(boxes: Array, places: Array) -> Array:
	var out := []
	for p: Vector2i in places:
		var hurts: Array[PackedInt32Array] = []
		var hs: Array[int] = Fighter.HURT_STAND
		for part in 3:
			var i: int = part * 4
			hurts.append(PackedInt32Array([p.x + hs[i] * SUB, p.y + hs[i + 1] * SUB, p.x + hs[i + 2] * SUB,
				p.y + hs[i + 3] * SUB, hs[12] * SUB, part, 0]))
		var first := -1
		for frame_boxes: Array[PackedInt32Array] in boxes:
			var touch := Sim._first_touch(frame_boxes, hurts)
			if not touch.is_empty():
				first = touch[0][5]
				break
		out.append(first)
	return out


## How many of the places a scan tried had one of these entries as the first touch.
static func _landings(values: Array, entries: Array) -> int:
	var n := 0
	for v: int in values:
		n += int(entries.has(v))
	return n


## The Gladiator's inner hitboxes that a standing enemy's push body (MVP §5 step 2b) keeps out of: they hit one who is
## airborne, landing or just hit.
const INSIDE := ["ftilt hitbox 2", "fsmash hitbox 2"]


## Target 4.
func test_no_ground_attack_is_punishable_on_hit() -> void:
	if not _moves_loaded():
		return
	var bad := PackedStringArray()
	for mv in moves.list:
		if mv.kind == Moves.Kind.AERIAL:
			continue
		var closest := {1: _closest(mv, 1), -1: _closest(mv, -1)}
		for n in mv.hitboxes.size():
			var side: int = -1 if mv.hitboxes[n].x < 0 else 1
			var at := "%s hitbox %d" % [mv.name, n]
			if not closest[side].has(n):
				if at in INSIDE:
					continue
				if _repeats_earlier(mv, n):
					continue  # a later window of the same hit that reaches no further: it only hits a late arrival
				bad.append("%s: at no distance from 0 to 80 px is it the first hit" % at)
				continue
			var d: int = closest[side][n]
			var percents: Array = [0, 5, 10, 15, 20, 25, 30, 60, 100, 150] if mv.name == "fsmash" else [0, 30, 60, 100, 150]
			for p: int in percents:
				var r := _punish(mv.id, side * d, p)
				if r.ko:
					continue
				if r.a < 0 or r.v < 0:
					bad.append("%s at %d %%, %d px: %s" % [at, p, d, "no hit" if r.a < 0 else "the target never attacked"])
				elif r.k <= r.a - r.v:
					bad.append("%s at %d %%, %d px: the target acts %d frames before the attacker is free and needs %d"
							% [at, p, d, r.a - r.v, r.k])
	assert_true(bad.is_empty(), "\n".join(bad))


## Target 5.
func test_tilts_start_combos() -> void:
	if not _moves_loaded():
		return
	var bad := PackedStringArray()
	for move_name in ["dtilt", "utilt"]:
		for p in [0, 30, 60]:
			var r := _punish(Moves.id_of(move_name), 10, p)
			if r.a < 0 or r.v < 0:
				bad.append("%s at %d %%: %s" % [move_name, p, "no hit" if r.a < 0 else "the target never attacked"])
			elif r.v - r.a < 6 or r.carried >= 20 * SUB:
				bad.append("%s at %d %%: the attacker is free %d frames first (needs 6), the hit carried the target %d px"
						% [move_name, p, r.v - r.a, r.carried / SUB] + " (needs under 20)")
	assert_true(bad.is_empty(), "\n".join(bad))


## Target 7: a defender who drops his shield is free 5 frames (a jab) before the attacker.
func test_a_blocked_smash_can_be_punished() -> void:
	if not _moves_loaded():
		return
	for move_name in ["jab3", "dash_attack", "fsmash", "usmash", "dsmash"]:
		var mv := moves.get_move(Moves.id_of(move_name))
		for n in mv.hitboxes.size():
			var h: Moves.Hitbox = mv.hitboxes[n]
			var d := Combat.staled(Combat.charged(h.damage, 0, false, t), Combat.stale_factor(0, mv.id, false))
			assert_gte(mv.iasa - h.first - Combat.shieldstun(d, mv.kind, t) - 12, 5,
					"%s hitbox %d, fresh and uncharged on a shield: iasa - first - shieldstun - 12" % [move_name, n])


## Target 8: arithmetic, no sim.
func test_a_held_shield_breaks_under_pressure() -> void:
	if not _moves_loaded():
		return
	var id := Moves.id_of("ftilt")
	var h: Moves.Hitbox = moves.get_move(id).hitboxes[0]
	var hp := t.shield_max
	var q := 0
	var still := 0  # frozen and shieldstun steps left, which do not drain
	var broke := -1
	for step in 150:
		if step % 32 == 0:
			var d := Combat.staled(h.damage * 100, Combat.stale_factor(q, id, false))
			hp -= d * t.shield_damage / 100 + t.shield_drain
			q = Combat.push_stale(q, id, true)
			still = Combat.hitlag(d, h.hitlag, true, 2, false, true, t) + Combat.shieldstun(d, Moves.Kind.TILT, t)
		elif still > 0:
			still -= 1
		else:
			hp -= t.shield_drain
		if hp <= 0:
			broke = step
			break
	assert_between(broke, 0, 149, "the step a blocked ftilt every 32 frames breaks the shield (the model: 128)")


# --- helpers ---

## Asserts that content/moves passed the loader's checks (§8.3); the tests that need the moves stop if not.
func _moves_loaded() -> bool:
	assert_true(moves.errors.is_empty(), "Moves.from_file():\n" + "\n".join(moves.errors))
	return moves.list.size() == Moves.NAMES.size()


static func _json(path: String) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}


static func _whole(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or (typeof(v) == TYPE_FLOAT and v == int(v))


## The frames that [from, to] windows cover, sorted, each once.
static func _frames(windows: Array) -> Array:
	var seen := {}
	for w: Array in windows:
		for f in range(int(w[0]), int(w[1]) + 1):
			seen[f] = true
	var out := seen.keys()
	out.sort()
	return out


static func _band(bad: PackedStringArray, at: String, what: String, value: int, band: Array) -> void:
	if value < band[0] or value > band[1]:
		bad.append("%s: %s is %d, outside the band %d to %d" % [at, what, value, band[0], band[1]])


## Whether the angle is allowed: a whole angle of the list, or inside one of its [lo, hi]. An empty list allows any.
static func _angle_in(angle: int, allowed: Array) -> bool:
	for a: Variant in allowed:
		if (a is Array and angle >= a[0] and angle <= a[1]) or (a is int and angle == a):
			return true
	return allowed.is_empty()


static func _step(sim: Sim, attacker: int, victim: int) -> void:
	sim.step(PackedInt32Array([attacker, victim]))


## §10's set-up: 2 fighters, the content files, Lives 9; the attacker at (attacker_x, 200) and the victim at
## (victim_x, 200), both facing right, after 10 neutral frames so both stand.
func _fight(attacker_x: int, victim_x: int) -> Sim:
	var sim := Sim.new(2, 1, 9, t, moves)
	sim.fighters[0].spawn(attacker_x, 200)
	sim.fighters[1].spawn(victim_x, 200)
	for f in sim.fighters:
		f.facing = 1
	for i in 10:
		_step(sim, N, N)
	return sim


## §10's "set into a move": the next step shows the move's frame 0, with no press and no smash window.
static func _set_into(f: Fighter, id: int) -> void:
	f.state = S.ATTACK
	f.move = id
	f.state_frame = -1
	f.charge = 0
	f.hit_mask = 0


## This step's first event of this type about the victim (player 1: a hit's target, a KO's player), or {}.
static func _victim_event(sim: Sim, type: String) -> Dictionary:
	for e in sim.events:
		if e.type == type and e.get("target", e.get("player")) == 1:
			return e
	return {}


## Whether one of the attacker's hitboxes out now touches one of the victim's hurtboxes.
static func _touching(sim: Sim) -> bool:
	for h in sim.hitboxes(0):
		for b in sim.fighters[1].hurtboxes():
			if Combat.touches(h, b):
				return true
	return false


## §10's KO test: the lowest p from 50 to 200 at which the smash on the right stick `c` KOs the victim standing at
## (240, 200) off the top or the side, or -1. With `bair` the attacker is first put in the air 25 px past the victim,
## facing away from him, and the left line counts too.
func _lowest_ko(attacker_x: int, c: int, bair: bool = false) -> int:
	for p in range(50, 201):
		var sim := _fight(attacker_x, 240)
		if bair:
			sim.fighters[0].spawn(265, 170)
		sim.fighters[1].percent = p * 1000
		if _kos(sim, InputFrame.pack(InputFrame.SMASH, 0, 0, c), bair):
			return p
	return -1


## Steps 300 frames: `press` on the first, nothing after. Whether the victim's first KO is off the top or the right
## side (or the left one, with `left`); falling off the bottom does not count.
static func _kos(sim: Sim, press: int, left: bool) -> bool:
	for frame in 300:
		_step(sim, press if frame == 0 else N, N)
		var ko := _victim_event(sim, "ko")
		if not ko.is_empty():
			return ko.y < sim.stage.blast_top or ko.x > sim.stage.blast_right or (left and ko.x < sim.stage.blast_left)
		if frame >= 10 and _settled(sim):
			return false  # saves the rest of the 300 frames: nothing can launch him any more
	return false


## The attack is over and the victim is on the ground, not frozen and not flying.
static func _settled(sim: Sim) -> bool:
	var v: Fighter = sim.fighters[1]
	return (not sim.fighters[0].attacking() and v.ground >= 0 and v.hitlag == 0 and v.kb_speed == 0
			and v.state != S.HITSTUN and v.state != S.TUMBLE)


## For each hitbox entry n on this side (behind = x below 0), the smallest d from 0 to 80 at which the move's first
## hit on a victim d px that way is n. Entries that are never the first hit are left out.
func _closest(mv: Moves.Move, side: int) -> Dictionary:
	var wanted := 0
	for h in mv.hitboxes:
		if (h.x < 0) == (side < 0):
			wanted += 1
	var found := {}
	for d in 81:
		if found.size() == wanted:
			break
		var n := _first_hit(mv, side * d)
		if n >= 0 and not found.has(n) and (mv.hitboxes[n].x < 0) == (side < 0):
			found[n] = d
	return found


## The hitbox entry n of the move's first hit on a victim standing d px away (behind when d < 0), or -1.
func _first_hit(mv: Moves.Move, d: int) -> int:
	var sim := _fight(200, 200 + d)
	_set_into(sim.fighters[0], mv.id)
	for frame in mv.len:
		_step(sim, N, N)
		var hit := _victim_event(sim, "hit")
		if not hit.is_empty():
			return int(hit.n)
	return -1


## §10 targets 4 and 5: the attacker, set into move `id`, hits the victim standing d px in front (behind when d < 0)
## at p %, who holds Attack from the next step. Returns the steps "a" (A) and "v" (V), "k" (K), "carried" (how far the
## hit has moved the victim by step A, sub-pixels) and "ko" (a KO came first). a = -1: nothing hit; v = -1: he did not
## act within 600 frames.
func _punish(id: int, d: int, p: int) -> Dictionary:
	var sim := _fight(200, 200 + d)
	var att: Fighter = sim.fighters[0]
	var vic: Fighter = sim.fighters[1]
	vic.percent = p * 1000
	_set_into(att, id)
	var r := {"a": -1, "v": -1, "k": 0, "carried": 0, "ko": false}
	var hit_step := 0
	var hit_x := 0
	for step in range(1, 601):
		var began: int = vic.state
		var began_stun: int = vic.stun
		_step(sim, N, InputFrame.pack(InputFrame.ATTACK, 0, 0) if hit_step > 0 else N)
		if r.v < 0 and not _victim_event(sim, "ko").is_empty():
			r.ko = true
			return r
		if hit_step == 0:
			if not _victim_event(sim, "hit").is_empty():
				hit_step = step
				hit_x = vic.x
				r.a = step + att.hitlag + moves.get_move(id).iasa_hit - att.state_frame  # a hit ends at iasa_hit
			elif not att.attacking():
				return r  # the move ended without a hit
		elif r.v < 0 and _acts(vic, began, began_stun):
			r.v = step
			var g: int = absi(vic.x - att.x) / SUB
			r.k = 6 if vic.state == S.AIR_ATTACK or vic.state == S.LANDING else 5 + (maxi(g - 36, 0) + 3) / 4
		if step == r.a:
			r.carried = absi(vic.x - hit_x)
		if r.v > 0 and step >= r.a:
			return r
	return r


## §10's V: the victim attacks, or an aerial he started this step landed on its first frame (he began the step in
## TUMBLE, or in HITSTUN with no stun left, and ended it in LANDING).
static func _acts(f: Fighter, began: int, began_stun: int) -> bool:
	if f.state == S.ATTACK or f.state == S.AIR_ATTACK:
		return true
	return f.state == S.LANDING and (began == S.TUMBLE or (began == S.HITSTUN and began_stun == 0))


## Hitbox n is a later window of an earlier entry with the same id and damage.
static func _repeats_earlier(mv: Moves.Move, n: int) -> bool:
	var h: Moves.Hitbox = mv.hitboxes[n]
	for e in mv.hitboxes:
		if e != h and e.id == h.id and (e.damage == h.damage or h.tags.has("late")) and e.last < h.first:
			return true
	return false


## The owner's hitbox-audit pick 4: a whiff plays the slower ending, a hit on a body ends at iasa_hit, and a hit on a
## shield counts as a whiff (Ultimate's shield safety uses the move's whole ending).
func test_a_hit_ends_the_move_sooner_than_a_whiff_or_a_shield() -> void:
	if not _moves_loaded():
		return
	var mv := moves.get_move(Moves.id_of("fsmash"))
	assert_lt(mv.iasa_hit, mv.iasa, "fsmash has a shorter ending on hit")
	for shielding in [false, true]:
		var sim := _fight(200, 215)
		var att: Fighter = sim.fighters[0]
		_set_into(att, mv.id)
		var held: int = InputFrame.pack(InputFrame.SHIELD, 0, 0) if shielding else N
		for k in 6:
			_step(sim, N, held)  # the shield is up before the hit
		var steps := 0
		while att.state == S.ATTACK and steps < 200:
			_step(sim, N, held)
			steps += 1
		assert_eq(att.hit_mask & Fighter.LANDED != 0, not shielding, "LANDED only on a body hit")
		assert_eq(att.state_frame if att.state == S.ATTACK else -1, -1, "the move ended")
		var cut: int = att._hit_cut(mv)
		assert_eq(cut, 0 if shielding else mv.iasa - mv.iasa_hit, "the shield keeps the whole ending")

