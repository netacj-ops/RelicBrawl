class_name CareerScreen
extends Menu.ListScreen
## What the first player has collected (view/records.gd, career()), a page each: his fighters with their mastery marks, his service,
## his deeds, his last fights, the MMR, and the rivals he met online. Left and right turn the pages. Read only, but for the one
## line that forgets the rivals.

const PAGES: PackedStringArray = ["Fighters", "Service", "Deeds", "Last fights", "MMR", "Rivals"]
enum { FIGHTERS, SERVICE, DEEDS, LAST, RATING, RIVALS }
const SHOWN := 10  # rivals, those met most
const LINE := Rect2(64, 250, 544, 130)  # the last rated fights
const FORGET := "Forget them all"
const SURE := "Once more: they are gone for good"

var _p := {}  # his entry
var _c := {}  # its career
var _names: Array = []  # the rivals shown


func _init() -> void:
	super("CAREER", "")
	_p = Profile.look(Profile.name_of())
	_c = _p["career"]
	besides = PAGES
	_names = _c["rivals"].keys()
	_names.sort_custom(func(a: String, b: String) -> bool: return _met(a) > _met(b))
	_names = _names.slice(0, SHOWN)
	for p in PAGES.size():
		if p > 0:
			pages.append(lines.size())
		for text: String in _rows(p):
			row(text, _forget if text == FORGET else Callable())
	chosen = Ladder.roster().find(_best())
	stand(_best())


func _met(name: String) -> int:
	return int(_c["rivals"][name]["won"]) + int(_c["rivals"][name]["lost"])


func _best() -> String:
	var best: String = Profile.best(_p)
	return best if best in Ladder.roster() else Ladder.roster()[0]


## The lines of page p; one nobody sees where the page is only numbers.
func _rows(p: int) -> Array:
	match p:
		FIGHTERS:
			return Array(Ladder.roster()).map(FighterSelect.shown)
		LAST:
			return _c["last"].map(func(m: Dictionary) -> String: return FighterSelect.shown(m["who"])) if not _c["last"].is_empty() else [""]
		RIVALS:
			return _names + [FORGET] if not _names.is_empty() else [""]
	return [""]


func rect_of(k: int) -> Rect2:
	if lines[k].text == "":
		return Rect2()
	var p: int = page_of(k)
	var r: Rect2 = line_rect(k - pages[p], 1, 76.0 if p == FIGHTERS else 104.0 if p == LAST else 160.0, 29.0 if p == FIGHTERS else 34.0 if p == LAST else 28.0)
	if p == FIGHTERS:
		r.size.x = 284.0  # the blade ends before his numbers
	return r


## Each in the colour he keeps for him.
func stand(fighter: String) -> void:
	super(fighter)
	if _man != null:
		_man.set_alt(FighterSelect._main().alt_look(fighter, Profile.colour(Profile.name_of(), fighter)))


func who_of(k: int) -> String:
	match page_of(k):
		FIGHTERS:
			return Ladder.roster()[k]
		LAST:
			if lines[k].text != "":
				return _c["last"][k - pages[LAST]]["who"]
	return _best()


func step_line(k: int, d: int) -> bool:
	Tempest.Sound.play("move")
	var p: int = posmod(page_of(k) + d, pages.size())
	if p == FIGHTERS:
		lines[Ladder.roster().find(_best())].grab_focus.call_deferred()
	else:
		_turn_to(p)
	return true


func _forget() -> void:
	var b: Button = lines[chosen]
	if b.text == FORGET:
		b.text = SURE
	else:
		Profile.look(Profile.name_of())["career"]["rivals"].clear()
		Records.save_file()
		for k in range(lines.size() - 1, pages[RIVALS], -1):
			drop(lines[k])
		lines[-1].text = ""
		lines[-1].grab_focus()
		_names.clear()
		_lay()
		band_to(Rect2(), true)
	Tempest.Sound.play("click")
	_canvas.queue_redraw()


func hints() -> Array:
	var out: Array = super()
	if not Menu.on_pad:
		out.insert(1, ["Left, right", "page"])
	return out


## Numbers in rows: [what, number] each, large with its word under it.
func _numbers(all: Array, x: float, y: float, step: Vector2, across: int, size: int) -> void:
	for i in all.size():
		var at := Vector2(x + i % across * step.x, y + i / across * step.y)
		var z: int = size
		while z > 16 and _wide(all[i][1], z) > step.x - 14.0:
			z -= 2
		_carve(at.x, at.y, all[i][1], z, Tempest.CREAM)
		_pixels(at.x, at.y + size * 0.72 + 4.0, all[i][0], QUIET)


static func share(won: int, of: int) -> String:
	return "%d%%" % roundi(100.0 * won / of) if of > 0 else "-"


## The press that makes move `name`, in words; a follow-up of a special is that special's.
static func press(name: String) -> String:
	for entry: Array in MovesList.SHOWN:
		if entry[0] == name:
			return Bindings.action_name(entry[1]) + ("" if entry[2] == "" else ", " + entry[2])
	return {"throw": "Throw", "getup_attack": "Getting up", "ledge_attack": "From the ledge"}.get(name, "Special")


func draw_head(p: int) -> void:
	var did: Dictionary = _p["did"]
	match p:
		FIGHTERS:
			_draw_fighter(Ladder.roster()[chosen])
		SERVICE:
			var n: int = _p["matches"]
			_numbers([["matches", str(n)], ["wins", str(_p["wins"])], ["win share", share(_p["wins"], n)],
				["time fought", Records.clock(_p["frames"])], ["longest streak", str(did.get("streak", 0))], ["streak now", str(_p["streak"])],
				["damage dealt", "%d%%" % _c["dealt"]], ["damage taken", "%d%%" % _c["taken"]], ["KOs a fight", "%.1f" % (float(_p["kos"]) / n) if n > 0 else "-"]],
				LABEL_X, 132.0, Vector2(196, 104), 3, 42)
		DEEDS:
			_numbers([["hardest blow", "%d%%" % _c["hit"]], ["longest combo", str(_c["combo"])], ["KOs in one fight", str(_c["most"])],
				["comebacks", str(did.get("comeback", 0))], ["perfect fights", str(did.get("flawless", 0))], ["parries", str(did.get("parry", 0))],
				["finishing blows", str(did.get("finish", 0))], ["Decisive Victories", str(did.get("decisive", 0))], ["without a scratch", str(did.get("untouched", 0))]],
				LABEL_X, 132.0, Vector2(196, 104), 3, 42)
		LAST:
			if _c["last"].is_empty():
				_pixels(LABEL_X, 120.0, "No fight yet", QUIET)
		RATING:
			_draw_rating()
		RIVALS:
			if _names.is_empty():
				_pixels(LABEL_X, 120.0, "Nobody met online yet", QUIET)
				return
			for one: Array in [["Your nemesis", Records.nemesis(_c), LABEL_X], ["Your prey", Records.nemesis(_c, true), LABEL_X + 290.0]]:
				_pixels(one[2], 84.0, one[0], QUIET)
				_carve(one[2], 112.0, one[1] if one[1] != "" else "-", 32, Tempest.PLAQUE_INK)
			for head: Array in [["won", 400.0], ["lost", 490.0], ["last", VALUE_END]]:
				draw_right(head[1], 148.0, head[0], QUIET)
	if p in [SERVICE, DEEDS]:
		_pixels(LABEL_X, 452.0, "Blows and damage are counted since there is a career", CALM)


func _draw_fighter(id: String) -> void:
	var f: Dictionary = _p["fighters"].get(id, {"matches": 0, "wins": 0, "kos": 0})
	var kos := int(f.get("kos", 0))
	var n: int = Records.marks(kos)
	var x := 300.0
	PageScreen.draw_marks(_canvas, Vector2(x, 112.0), n, 5.0)
	_pixels(x, 156.0, "%d KOs to the next mark" % (Records.MARKS[n] - kos) if n < Records.MARKS.size() else "Every mark is his", QUIET)
	_numbers([["wins", str(int(f["wins"]))], ["win share", share(int(f["wins"]), int(f["matches"]))], ["KOs", str(kos)], ["time with him", Records.clock(int(_c["frames"].get(id, 0)))]],
		x, 212.0, Vector2(160, 92), 2, 38)
	var by: Dictionary = _c["fatal"].get(id, {})
	var top := ""
	for move: String in by:
		if top == "" or by[move] > by[top]:
			top = move
	_pixels(x, 396.0, "Most KOs with", QUIET)
	_carve(x, 422.0, press(top) if top != "" else "-", 26, Tempest.CREAM)


func _draw_rating() -> void:
	var now: int = Profile.rating if Profile.rating >= 0 else _c["rated"][0][0] if not _c["rated"].is_empty() else -1
	if now < 0:
		_pixels(LABEL_X, 120.0, "No rated fight yet", QUIET)
		return
	var k: int = Rank.of(now)
	Rank.draw(_canvas, k, Vector2(LABEL_X + 30.0, 128.0), 5.0)
	_carve(LABEL_X + 80.0, 116.0, str(now), 48, Tempest.CREAM)
	_carve(LABEL_X + 80.0, 156.0, Rank.name_of(now), 26, Tempest.PLAQUE_INK)
	draw_right(VALUE_END, 116.0, "highest %d" % maxi(_c["mmr"], now), Tempest.CREAM)
	draw_right(VALUE_END, 136.0, Rank.name_of(maxi(_c["mmr"], now)), QUIET)
	_pixels(LABEL_X, 420.0, "Honor Duels   %d won   %d lost" % [_c["duels"], _c["duels_lost"]], Tempest.CREAM)
	_pixels(LABEL_X, 442.0, "Most won in one   %d MMR" % _c["took"], QUIET)
	var all: Array = _c["rated"].duplicate()
	if all.size() < 2:
		return
	all.reverse()
	var low: int = all.map(func(r: Array) -> int: return r[0]).min() - 20
	var high: int = all.map(func(r: Array) -> int: return r[0]).max() + 20
	for r in range(1, Rank.ALL.size()):  # where a rank begins
		if Rank.begins(r) > low and Rank.begins(r) < high:
			var y: float = roundf(remap(Rank.begins(r), low, high, LINE.end.y, LINE.position.y))
			for x in range(int(LINE.position.x), int(LINE.end.x), 8):
				_canvas.draw_rect(Rect2(x, y, 3, 1), Color(CALM, 0.5))
			_pixels(LINE.position.x, y - 9.0, Rank.ALL[r][0], Color(CALM, 0.8))
	var was := Vector2.INF
	for i in all.size():
		var at := Vector2(remap(i, 0, all.size() - 1, LINE.position.x, LINE.end.x), remap(all[i][0], low, high, LINE.end.y, LINE.position.y)).round()
		if was != Vector2.INF:
			_canvas.draw_line(was, at, Color("140c0c"), 4.0)
			_canvas.draw_line(was, at, Color("e0813a") if all[i][0] >= all[i - 1][0] else Color("77706c"), 2.0)
		was = at
	for i in all.size():
		var at := Vector2(remap(i, 0, all.size() - 1, LINE.position.x, LINE.end.x), remap(all[i][0], low, high, LINE.end.y, LINE.position.y)).round()
		var d: float = 3.0 if all[i][2] == 1 or i == all.size() - 1 else 1.5  # a duel stands out
		_canvas.draw_rect(Rect2(at - Vector2.ONE * d, Vector2.ONE * d * 2.0), Tempest.GOLD)


func draw_line(k: int, r: Rect2, on: bool) -> void:
	var ink: Color = Tempest.PLAQUE_INK if on else Tempest.CREAM
	var y: float = r.get_center().y
	var at: int = k - pages[page_of(k)]
	if lines[k].text == "":
		return
	match page_of(k):
		FIGHTERS:
			draw_word(r, lines[k].text, 21, ink if on or _p["fighters"].has(Ladder.roster()[k]) else QUIET, LABEL_X, 262.0)
		LAST:
			var m: Dictionary = _c["last"][at]
			_pixels(LABEL_X, y, "Won" if m["won"] == 1 else "Lost", Tempest.PLAQUE_INK if m["won"] == 1 else CALM)
			_pixels(LABEL_X + 52.0, y, lines[k].text, ink)
			var foes: Array = m["foes"]
			_pixels(LABEL_X + 180.0, y, "%d others" % foes.size() if foes.size() != 1 else FighterSelect.shown(foes[0]), QUIET)
			_pixels(LABEL_X + 302.0, y, str(StageView.info(m["map"]).get("name", "")).left(21) if m["map"] != "" else "", QUIET)
			draw_right(VALUE_END, y, Records.clock(m["frames"]), ink)
		RIVALS:
			if at >= _names.size():
				_pixels(LABEL_X, y, lines[k].text, ink if on else CALM)
				return
			var v: Dictionary = _c["rivals"][_names[at]]
			draw_word(r, lines[k].text, 23, ink, LABEL_X, 320.0)
			draw_right(400.0, y, str(v["won"]), ink)
			draw_right(490.0, y, str(v["lost"]), ink)
			draw_right(VALUE_END, y, "won" if v["last"] == 1 else "lost", Tempest.PLAQUE_INK if v["last"] == 1 else CALM)
