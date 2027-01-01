class_name ResultsScreen
extends CanvasLayer
## The win screen (the owner, 2026-12-23, of its picture: "A looks way better, where he's standing in the forefront and they're behind
## him"): the map they fought on from close by, in its weather; the winner in front, large, in his victory pose, the
## others behind him; on the left who won and everybody's place and numbers, the rest behind "Details"; the choices along
## the foot. view/main.gd opens it a second after the last KO and acts on its signals. Letters, blades and hints: view/close_view.gd.

signal again
signal back
signal fighters  # the fighter select: offline for everyone, with no trip through the stage select; online for this player
signal maps  # online: the stage select for the next match, for whoever is in charge of the room
signal menu

const FADE := 0.6  # seconds the screen fades in over the frozen fight
const POSE_AFTER_FADE := true  # decision 52: the winner's pose starts once the fade is done, so all of it is seen
const PLACES: PackedStringArray = ["1st", "2nd", "3rd", "4th", "5th", "6th", "7th", "8th"]
const LOOK := {  # map: [the dark under the words, in its own tone; how strong]
	"colosseum": [Color("1a110c"), 0.81], "fjord": [Color("121415"), 0.9], "temple": [Color("16130f"), 0.9], "castle": [Color("11131c"), 0.78],
	"pyramid": [Color("15140f"), 0.82], "causeway": [Color("1b110f"), 0.78], "swamp": [Color("121511"), 0.83], "montsaintmichel": [Color("121411"), 0.9],
	"hotgates": [Color("19120d"), 0.84], "citadel": [Color("11141b"), 0.81], "cloudstep": [Color("131412"), 0.9], "oldstones": [Color("141315"), 0.86],
	"steppe": [Color("16130e"), 0.85], "quay": [Color("100f10"), 0.85],
	"harlech": [Color("121516"), 0.86], "hohenwerfen": [Color("12151a"), 0.9], "malbork": [Color("15100e"), 0.78], "grove": [Color("101510"), 0.82], "fleet": [Color("121015"), 0.8]}
const STAND := 471.0  # where the winner stands, view px, and the others behind him
const FAR := 449.0
const SPOTS := [[], [860.0], [562.0, 860.0], [562.0, 808.0, 880.0], [600.0, 690.0, 780.0, 870.0],
	[590.0, 640.0, 780.0, 835.0, 890.0], [580.0, 625.0, 770.0, 812.0, 854.0, 896.0], [570.0, 610.0, 650.0, 765.0, 810.0, 855.0, 900.0]]  # the others', by how many
## A pose played to its end goes on breathing: over and over from this drawing on, that many times slower. The rest hold their last one.
const BREATH := {"chief/victory": [6, 3], "huscarl/victory": [17, 3], "monk/victory": [8, 4], "shinobi/victory": [13, 4], "medjay/victory": [7, 3], "jaguar/victory": [5, 4], "celtic_champion/victory": [13, 1], "pirate/victory": [1, 1], "ronin/victory": [7, 3],
	"chief/lose": [3, 3], "huscarl/lose": [1, 2], "monk/lose": [6, 3], "knight/lose": [5, 1], "medjay/lose": [3, 2], "pirate/lose": [1, 1], "ronin/lose": [2, 1]}
const HEAD := 104.0  # px before the winner's middle where the title ends: clear of his head as he rests
const NAME_ROOM := 172.0  # a name's widest: clear of a two-figure number in the first column of either page
const COLUMNS: Array[float] = [306.0, 386.0, 474.0, 290.0, 386.0, 480.0]  # the middles of the numbers, and of those behind Details
const ASIDE := {"shinobi": 50.0}  # px further left as the winner: his pose steps back over the one behind him
const GLINT := 7.0  # seconds from one light over the title to the next
const DARK := """
shader_type canvas_item;
// The dark beside and below the words, in flat tones woven into each other on the pixel grid. `head`: over the lines under the title too.
uniform vec3 tone;
uniform float strong = 0.8;
uniform float head = 0.0;
const float weave[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};
varying vec2 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec2 p = floor(at);
	float end = 590.0 + (strong - 0.75) * 400.0 + head * 260.0 * (1.0 - smoothstep(130.0, 200.0, p.y));
	float q = clamp((end - p.x) / 400.0, 0.0, 1.0);
	float a = strong * (1.0 - (1.0 - q) * (1.0 - q)) * min(1.0, q * 4.0);
	a = 1.0 - (1.0 - a) * (1.0 - 0.86 * clamp((p.y - 456.0) / 36.0, 0.0, 1.0));
	a = floor(a * 40.0 + weave[int(p.y) % 4 * 4 + int(p.x) % 4] / 16.0) / 40.0;
	COLOR = vec4(tone, a * COLOR.a);
}
"""

## Set before the screen is made, by whoever hears view/main.gd's `match_over` (the ladder, a replay): main puts them
## back to these values before each match_over.
const ROW_END := 920.0  # where the row of choices has to end, view px
static var next_label := "Rematch"  # the first button's word
static var notes := PackedStringArray()  # lines under the title
static var more: Array = []  # extra buttons: [label: String, pressed: Callable] each

static var _warm := {}  # the words warm_next() has drawn in this run

var wait: Ticker = null  # beside its second line while a rematch waits for the others
var line: Label = null  # online: who is choosing a fighter, who has taken another (view/main.gd writes it)
var men := {}  # player -> his FramePlayer here; view/main.gd gives them the colours they fought in
var _figure: FramePlayer  # the winner's
var _stage := "causeway"
var _bare := false  # it was fought without the stage's platforms
var _stats: MatchStats = null  # the match's numbers (view/match_stats.gd), or null
var _won: Control  # where it stands
var _shown_won := 0  # how many of Records.gained it has told
var _lines: Array[PackedStringArray] = []  # a line-up match's
var _cards: Array = []  # by player: [his card, {} none; his name]
var _big := false  # the winner's lies large under the title, and the table is lower
var _tally: Array = []  # [KOs scored, falls nobody caused] by player (the HUD's count), or empty
var _hurt := PackedInt32Array()  # each player's damage when the clock ended the match (it decides between level stocks), or empty
var _names := PackedStringArray()
var _sim_names := PackedStringArray()  # each player's fighter, "gladiator"
var _bots: Array[bool] = []  # who is a CPU: a typed name may start with "CPU" too
var _online := false
var _t := 0.0
var _from := 0  # the fight's last frame: the weather goes on from it
var _buttons: Array[Button] = []  # again, back, change fighters, the extra ones, menu, details: disabled until the reveal ends
var _menu: Button
var _details: Button
var _maps: Button = null  # online only: pick_map()
var _pages: Array[Control] = [Control.new(), Control.new()]  # the numbers at first, and those behind Details
var _parts: Array[Control] = []  # what the reveal brings in, one after the other
var _title: Label
var _told := CloseView.Small.new("", Tempest.GOLD, Vector2(334, 446), 600, HORIZONTAL_ALIGNMENT_RIGHT)  # the HUD's short messages: it lies under this screen
var _corner := CloseView.Small.new("", CloseView.QUIET, Vector2(334, 12), 600, HORIZONTAL_ALIGNMENT_RIGHT)  # and its corner: the room's code
var _hints := Control.new()
var _aside: Button = null  # aside()'s
var _aside_now := []
var _weather: Array[Node2D] = []


## sim: the ended match; colours: the players'; start_lives: each one's stocks at the start; online: the buttons say
## leave, not choose a stage.
## `names`: what each player is called (the HUD's tags: his name, or "CPU"); none = "P1". `bots`: who is a CPU.
## `tally`: [KOs each player scored, his falls nobody caused] as the HUD counted them, shown with 3 or 4 fighters where there are no
## stats (with 2 they only repeat the other's falls); view only: online a late joiner may have heard fewer.
## `extra`, all optional: "stage": the map; "stats": MatchStats, every row gets its numbers; "frames": the fight's length, shown as
## Time m:ss; "header": a line of the set ("Set 1 - 0"); "rows": the places to show instead of this sim's (a
## decider: the first match's, its winner first); "rated": the two rows stand higher, over view/rating_line.gd;
## "cards": by player [Profile.card or {}, his name].
func _init(sim: Sim, colours: Array[Color], start_lives: int, online: bool, names := PackedStringArray(), bots: Array[bool] = [],
		tally: Array = [], extra := {}) -> void:
	_stage = extra.get("stage", _stage)
	_bare = not sim.rules.platforms
	_stats = extra.get("stats")
	_tally = tally if sim.fighters.size() > 2 and tally.size() == 2 else []
	if sim.timed_out():
		for f: Fighter in sim.fighters:
			_hurt.append(f.percent)
	_names = names
	_bots = bots
	_online = online
	_from = sim.frame
	_sim_names = standing(sim)
	_lines = sim.lines
	_cards = extra.get("cards", [])
	layer = 8  # over the HUD (5), under the menus (10)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.modulate.a = 0.0
	add_child(root)
	create_tween().tween_property(root, "modulate:a", 1.0, FADE)
	var w: int = sim.winner()
	var rows: Array = extra.get("rows", placings(sim, start_lives))
	_place(root)
	_weather_on(root, false)
	_stand(root, sim, w, rows)
	_weather_on(root, true)
	var under := PackedStringArray()  # the lines under the title
	var head := PackedStringArray()
	if extra.has("frames"):
		head.append("Time %d:%02d" % [int(extra.frames) / 3600, int(extra.frames) / 60 % 60])
	if str(extra.get("header", "")) != "":
		head.append(str(extra.header))
	if online:
		head.append_array(notes)
	elif not notes.is_empty():
		under.append(notes[0])
		if notes.size() > 1:
			under.append("      ".join(notes.slice(1)))
	var low: float = 32.0 if online or not under.is_empty() else 0.0
	_big = w >= 0 and rows.size() <= (2 if low > 0.0 else 3) and not extra.get("rated", false) and _lines.is_empty() and _has_card(w)
	var dark := ColorRect.new()
	dark.size = StageView.SCREEN
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ink := ShaderMaterial.new()
	ink.shader = Transition.shader(DARK)
	var tone: Color = LOOK.get(_stage, LOOK.causeway)[0]
	ink.set_shader_parameter("tone", Vector3(tone.r, tone.g, tone.b))
	ink.set_shader_parameter("strong", LOOK.get(_stage, LOOK.causeway)[1])
	ink.set_shader_parameter("head", 1.0 if low > 0.0 else 0.0)
	dark.material = ink
	root.add_child(dark)
	var title: String = "DRAW" if w < 0 else "%s WINS" % fighter_name(_sim_names, _names, w, _bots).to_upper()
	if w >= 0 and w < sim.rules.teams.size():
		title = "TEAM %s WINS" % "AB"[sim.rules.teams[w]]
	var z: int = _title_size(title, 780.0 if w < 0 else _middle(sim.fighters.size()) - HEAD - CloseView.X)
	var top: Control = _part(root)
	_title = CloseView.word(title, z, "metal", CloseView.X, 84)
	top.add_child(_title)
	var reach: float = minf(CloseView.X + CloseView.wide(title, z) + 70.0, 960.0)
	top.draw.connect(func() -> void: CloseView.blade(top, reach, 98.0))
	top.add_child(_small("      ".join(head), CloseView.QUIET, 108))
	_won = Control.new()
	_won.position = Vector2(CloseView.X + (MapScreen._width("      ".join(head)) + 36.0 if not head.is_empty() else 0.0), 115)
	top.add_child(_won)
	tell_won()
	if online:
		line = _small("", Tempest.CREAM, 128)
		top.add_child(line)
		wait = Ticker.new(Vector2(CloseView.X, 146))
		wait.bare = true
		top.add_child(wait)
	elif not under.is_empty():
		top.add_child(_small("\n".join(under), Tempest.CREAM, 128))
	if _big:
		PlayerCard.put(_part(root), _cards[w][0], _cards[w][1], Vector2(CloseView.X - 6.0, 130.0 + low), colours[w], PlayerCard.LARGE)
		low += 92.0
	var score: Variant = extra.get("score")  # after a decider the first match's, as its rows
	if score == null and sim.rules.mode == MatchRules.Mode.TIME:
		score = sim.get("score")  # part 2's, a number a fighter
	_table(root, rows, colours, score, low, extra.get("rated", false))
	_choices(root)
	root.add_child(_told)
	root.add_child(_corner)
	for b: Button in _buttons:
		b.disabled = true  # unseen results are not skipped: all wait for the reveal
	var reveal := create_tween().set_parallel()  # the reveal: the name, then the places one by one, the choices
	for k in _parts.size():
		_parts[k].modulate.a = 0.0
		reveal.tween_property(_parts[k], "modulate:a", 1.0, 0.15).set_delay(0.2 + k * 0.06)  # the choices are there after 0.6 to 0.7 s
	reveal.finished.connect(_unlock)
	visibility_changed.connect(func() -> void:  # back from the fighter select (view/main.gd _show_results)
		if visible and not _buttons[0].disabled:
			_buttons[0].grab_focus())
	Sfx.ui("results_reveal")
	_buttons[0].pressed.connect(Moments.play.bind("rematch"))
	Moments.play("draw" if w < 0 else "win_" + (_sim_names[w] if not _sim_names.is_empty() else "gladiator"))
	if w >= 0 and w < _sim_names.size():
		var team: int = sim.rules.teams[w] if w < sim.rules.teams.size() else -1
		var spotless: bool = _stats != null and w < _stats.taken.size() and _stats.taken[w] == 0 and sim.fighters[w].lives == sim.start_lives \
				and sim.rules.mode != MatchRules.Mode.TIME
		create_tween().tween_callback(Announcer.results.bind(_sim_names[w], team, spotless)).set_delay(0.9)  # after his own tune's first notes
	for k in rows.size():  # a small stroke as each place comes up, after the title and the headings
		create_tween().tween_callback(Moments.play.bind("tally", k)).set_delay(0.35 + (k + 2) * 0.12)  # not the reveal's: the buttons do not wait for it
	if Array(notes).any(func(n: String) -> bool: return "A new best" in n) and Records.gained.is_empty():  # a title won has a sound of its own
		create_tween().tween_callback(Moments.play.bind("record")).set_delay(1.6)


static func _title_size(title: String, room: float) -> int:
	var z := 58
	while z > 30 and CloseView.wide(title, z) > room:
		z -= 2
	return z


## Draws the next word of these fighters' results once, out of sight on `on`; false when none is left. The letters of a size
## are made and go to the graphics card at their first use: all of them at once were most of the stall as the first results opened.
static func _t_warm_next(on: Node, ids: PackedStringArray, n: int) -> bool:
	var sizes: Array = [28, 22, 20] if n > 4 else [46, 38, 30, 27, 26, 24]  # _table()'s
	var words: Array = [["REMATCH STAGES CHANGE FIGHTERS MENU", CloseView.Choice.Z]]
	words.append_array(sizes.map(func(z: int) -> Array: return ["0123456789", z]))
	for id in ids:
		var who: String = FighterSelect.shown(id).to_upper()
		words.append([who + " WINS", 0])
		for z: int in [20] if n > 4 else [27, 24]:
			words.append([who, z])
	for one: Array in words:
		var key: String = "%s %d %s" % [one[0], one[1], n > 2]
		if _warm.has(key):
			continue
		_warm[key] = true
		var z: int = one[1] if one[1] > 0 else _title_size(one[0], _middle(n) - HEAD - CloseView.X)
		var word := CloseView.word(one[0], z, "stone", -4000.0, 0.0)
		on.add_child(word)
		RenderingServer.frame_post_draw.connect(word.queue_free, CONNECT_ONE_SHOT)
		return true
	return false


## One part of the reveal, over the whole screen.
func _part(root: Control) -> Control:
	var c := Control.new()
	c.size = StageView.SCREEN
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(c)
	_parts.append(c)
	return c


func _t__small(text: String, ink: Color, y: float) -> Label:
	return CloseView.Small.new(text, ink, Vector2(CloseView.X, y))


## The file of map `id` from close by; `bare`: without its platforms.
static func close_up(id: String, bare: bool) -> String:
	var own: String = id + "_bare" if bare and ResourceLoader.exists(CloseView.DIR + id + "_bare.png") else id
	return CloseView.DIR + (own if ResourceLoader.exists(CloseView.DIR + own + ".png") else "causeway") + ".png"


## The map from close by.
func _t__place(root: Control) -> void:
	var sharp := ShaderMaterial.new()
	sharp.shader = CloseView.SHARP
	Lighting.dress(sharp, Lighting.block(_stage))
	var s := Sprite2D.new()
	if Packs.coming("map/" + _stage):  # a slow line: his map's far painting till then
		s.texture = preload("res://view/_probe.gd").got(StageView.DIR % _stage + "far.png")
		s.scale = Vector2(1.5, 1.5)
		s.position = _stand_in(_stage, s.texture.get_width())
	else:
		s.texture = preload("res://view/_probe.gd").got(close_up(_stage, _bare))
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.material = sharp
	root.add_child(s)


## Where a map's far painting, half as large again, lies so that its deck runs under them all: its right end past the screen's, its line where the winner stands.
static func _stand_in(id: String, wide: float) -> Vector2:
	var deck: Array = StageView.info(id).geometry.main  # world px: left, top, right, bottom; the painting has 2 px to each
	var from: Array = StageView.info(id).layers[0].at
	return Vector2(maxf(975.0 - (deck[2] * 2.0 - from[0]) * 1.5, DrawSize.VIEW.x - wide * 1.5), STAND - 4.0 - (deck[1] * 2.0 - from[1]) * 1.5).round()


## The map's weather, what of it is far off or what is near: the moving layers of the fight.
func _t__weather_on(root: Control, near: bool) -> void:
	var holder := Node2D.new()
	holder.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	holder.material = ShaderMaterial.new()
	(holder.material as ShaderMaterial).shader = CloseView.SHARP
	root.add_child(holder)
	for l: Dictionary in StageView.layers(_stage):
		var air: bool = (l.has("scroll") or l.has("scroll_y") or String(l.file).begins_with("fireflies") or String(l.file).begins_with("weather")) \
				and not String(l.file).begins_with("foot") and not l.has("wrap")
		if not air or (float(l.get("parallax", 1.0)) >= 0.7) != near:
			continue
		var layer := StageView.Layer.new(preload("res://view/_probe.gd").got(StageView.DIR % _stage + String(l.file)), l, false)
		if layer.at.y > 200.0:
			layer.at.y += 50.0  # what lies on the floor: it is that much lower here
		layer.use_parent_material = true
		holder.add_child(layer)
		_weather.append(layer)


## Where the winner stands among `n` fighters, view px.
static func _middle(n: int) -> float:
	return 700.0 if n > 2 else 720.0


## The fighters: the winner in front, twice as large as the others behind him, all turned to each other. Every dot of a drawing covers whole view px.
func _t__stand(root: Control, sim: Sim, w: int, rows: Array) -> void:
	var light: Dictionary = StageView.info(_stage).get("light", {}).duplicate()
	var bright: bool = LOOK.get(_stage, LOOK.causeway)[1] >= 0.88
	var air := Color(LOOK.get(_stage, LOOK.causeway)[0], 0.3)
	var others: Array = rows.map(func(r: Array) -> int: return r[1]).filter(func(i: int) -> bool: return i != w)
	var at: Array = SPOTS[mini(others.size(), SPOTS.size() - 1)]
	var middle: float = _middle(rows.size())
	var teams: PackedInt32Array = sim.rules.teams
	for k in mini(others.size(), at.size()):
		var i: int = others[k]
		var won: bool = w >= 0 and w < teams.size() and teams[i] == teams[w]
		light.rim_strength = 0.5
		_man(root, i, light, Vector2(at[k], FAR), 1.0, at[k] > middle, won).set_haze(air)
	if w >= 0:
		light.rim_strength = 0.28 if bright else 0.45
		_figure = _man(root, w, light, Vector2(middle - ASIDE.get(_sim_names[w] if w < _sim_names.size() else "", 0.0), STAND), 2.0, true, true)


func _t__man(root: Control, i: int, light: Dictionary, at: Vector2, dot: float, turned: bool, won: bool) -> FramePlayer:
	var f := FramePlayer.new(_sim_names[i] if i < _sim_names.size() and _sim_names[i] != "" else "knight")
	f.set_light(light)
	Lighting.Shade.under(f, _stage)
	f.position = at
	f.set_meta("pose", "victory" if won else ("lose" if Poses.DEFEAT and f.anims.has("lose") else "dizzy"))
	if dot > 1.0:
		f.whole(f.get_meta("pose"))
		var tall := 0.0
		for r: Array in f.anims.get("victory", {}).get("rects", []):
			tall = maxf(tall, -float(r[6]))
		if tall * dot > at.y:  # too tall: the whole pose one step smaller (whole px on a screen of 720, 1080, 1440 and 2160 lines), on the same floor
			dot = 1.5  # shortcut: the tip of the Knight's raised blade still leaves the top for one drawing; a taller pose fails test_results_places.gd
	var size: float = dot / f.body.scale.x if f.body != f else dot * 2.0  # the oldest drawings have dots twice as large
	f.scale = Vector2(-size if turned else size, size)
	root.add_child(f)
	men[i] = f
	return f


## The places: who, and his numbers in three columns. Behind Details: his falls, whom he knocked out.
func _t__table(root: Control, rows: Array, colours: Array[Color], score: Variant, low: float, rated := false) -> void:
	var few: bool = rows.size() <= 2
	var many: bool = rows.size() > 4  # smaller words, closer rows, no line of whom he knocked out
	if rated:
		low = 0.0
	var y0: float = (222.0 if few else 196.0) + low * (1.0 if few or _big else 0.8)
	var pitch: float = 78.0 if rated or few and _big else 88.0 if few else (66.0 if low == 0.0 else 62.0)
	if rated:
		y0 -= 10.0
	elif not few and not many and _lines.is_empty() and rows.any(func(r: Array) -> bool: return _has_card(r[1])):  # air between a card and the next name
		pitch = minf(74.0, floorf((426.0 - y0) / (rows.size() - 1)))
	if many:
		y0 = 180.0 + low * 0.8
		pitch = minf(floorf((434.0 - y0) / (rows.size() - 1)), 50.0)
	elif not few and not _lines.is_empty():
		pitch += 5.0  # the heads stand between two names
	var close: bool = pitch < 50.0  # seven or eight: his name and who plays him nearer together, clear of the next row
	var heads: Control = _part(root)
	for page: Control in _pages:
		page.size = StageView.SCREEN
		page.mouse_filter = Control.MOUSE_FILTER_IGNORE
		heads.add_child(page)
	_pages[1].hide()
	var shown := PackedStringArray()
	for f in _sim_names:
		shown.append(FighterSelect.shown(f))
	for k in rows.size():
		var row: Array = rows[k]
		var i: int = row[1]
		var y: float = y0 + k * pitch
		var first: bool = row[0] == 1
		var plain: String = "cream" if first else "stone"
		var part: Control = _part(root)
		part.add_child(CloseView.word(str(row[0]), 28 if many else 46 if first else 38, "metal" if first else "stone", CloseView.X, y))
		var who: String = FighterSelect.shown(_sim_names[i]) if i < _sim_names.size() and _sim_names[i] != "" else "Player %d" % (i + 1)
		var z: int = 16 if close else 20 if many else 27 if first else 24
		while CloseView.wide(who.to_upper(), z) > NAME_ROOM:
			z -= 1
		part.add_child(CloseView.word(who.to_upper(), z, plain, CloseView.X + 44.0, y - (9.0 if close else 6.0)))
		var tag := CloseView.Small.new(_tag(i), colours[i].lightened(0.25), Vector2(CloseView.X + 45.0, y + (-5.0 if close else 3.0)))
		if not many and _lines.is_empty() and _has_card(i) and not (_big and first):  # it says his name; behind Details the words are there again
			PlayerCard.put(_pages[0], _cards[i][0], _cards[i][1], Vector2(CloseView.X + 26.0, y + 2.0), colours[i])
			_pages[1].add_child(tag)
		else:
			part.add_child(tag)
		var all: Array = _numbers(row, score)
		for n in all.size():
			if all[n][1] == "":
				continue
			var page: Control = _pages[n / 3]
			var x: float = COLUMNS[n]
			if k == 0:
				page.add_child(CloseView.Small.new(all[n][0], CloseView.QUIET, Vector2(x - 60.0, 166.0 if rated else 140.0 + low), 120, HORIZONTAL_ALIGNMENT_CENTER))
			page.add_child(CloseView.word(all[n][1], 22 if many else 30 if first else 26, plain, x, y, true))
		if i < _hurt.size() and row[2] > 0 and score == null:  # the clock decided by it between level stocks; a Time match goes by its score
			_pages[0].add_child(CloseView.Small.new("At " + Hud.percent_text(_hurt[i]), CloseView.QUIET, Vector2(COLUMNS[2] - 60.0, y + 3.0), 120, HORIZONTAL_ALIGNMENT_CENTER))
		if i < _lines.size():
			var line := Heads.new()
			line.who = _lines[i]
			line.fell = row[3]
			line.position = Vector2(CloseView.X + 45.0, y + 15.0)
			_pages[0].add_child(line)
			if _stats != null:
				_pages[1].add_child(CloseView.Small.new(_stats.fell_line(i), CloseView.QUIET, Vector2(CloseView.X + 45.0, y + 21.0)))
		elif _stats != null and rows.size() > 2 and not many:
			_pages[1].add_child(CloseView.Small.new(_stats.kod_line(i, shown), CloseView.QUIET, Vector2(CloseView.X + 45.0, y + 19.0)))


func _has_card(i: int) -> bool:
	return i < _cards.size() and not _cards[i][0].is_empty()


## A line-up under its player's name: the small heads in order, the fallen ones grey.
class Heads:
	extends Control

	var who: PackedStringArray
	var fell := 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for k in who.size():
			LineRow.head(self, Vector2(k * 30.0, 0), who[k], k < fell)


## A row's numbers, [name, number] each, three to a page; "" = not known. A time match (`score`: each fighter's) has no stocks.
func _numbers(row: Array, score: Variant) -> Array:
	var i: int = row[1]
	var last := ["Stocks" if _lines.is_empty() else "Left", str(row[2])]
	if typeof(score) in [TYPE_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY] and i < score.size():
		last = ["Score", "%+d" % int(score[i])]
	if _stats != null:
		return [["KOs", str(_stats.kos[i])], ["Damage", str(MatchStats.percent(_stats.dealt[i]))], last,
			["Falls", str(_stats.falls[i])], ["Self-KOs", str(_stats.sds[i])], ["Taken", str(MatchStats.percent(_stats.taken[i]))]]
	var counted: bool = not _tally.is_empty() and i < _tally[0].size() and i < _tally[1].size()
	return [["KOs", str(_tally[0][i]) if counted else ""], ["Damage", ""], last,
		["Falls", str(row[3])], ["Self-KOs", str(_tally[1][i]) if counted else ""], ["Taken", ""]]


## Who played him: "P1 Neta", "P2", "CPU 3".
func _tag(i: int) -> String:
	var who: String = _names[i] if i < _names.size() else ""
	var port := "P%d" % (i + 1)
	return port if who == "" or who == port else (who if i < _bots.size() and _bots[i] else "%s %s" % [port, who])


## The choices in one row over the foot, the small ones last; the hints under them. Again is first, then what the three other screens always were.
func _t__choices(root: Control) -> void:
	var part: Control = _part(root)
	var foot := HBoxContainer.new()
	foot.position = Vector2(CloseView.X, 464)
	foot.add_theme_constant_override("separation", 30)
	part.add_child(foot)
	_buttons = [_choice(foot, next_label, again.emit), _choice(foot, "Leave" if _online else "Stages", back.emit),
		_choice(foot, "Change fighter" if _online else "Change fighters", fighters.emit)]
	foot.move_child(_buttons[2], 1)  # right beside Again, which stays first: the focus and Enter or Start do not change
	if _online:
		_maps = _choice(foot, "Change map", maps.emit)
		foot.move_child(_maps, 1)
		_maps.hide()  # until view/main.gd says he is in charge
	_menu = _choice(foot, "Menu", menu.emit)
	_details = _choice(foot, "Details", _turn, true)
	for pair: Array in more:
		_buttons.append(_choice(foot, str(pair[0]), pair[1], true))
	_menu.visible = not _online  # Leave is the menu
	_buttons.append(_menu)
	_buttons.append(_details)
	if _online:
		_buttons.append(_maps)
	_hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hints.draw.connect(func() -> void:
		CloseView.hints(_hints, 920, MapScreen.FOOT.get_center().y - 13.0, _buttons[1].text if _buttons[1].text == "Leave" else "Back")
		if not _aside_now.is_empty():
			var y: float = MapScreen.FOOT.get_center().y - 6.0
			var x: float = CloseView.X
			if _aside_now[1]:
				x = PixelLetters.sign(_hints, x, y, MapScreen.button(JOY_BUTTON_X) if Menu.on_pad else "F") + 8.0
			PixelLetters.say(_hints, x, y, _aside_now[0], CloseView.QUIET if _aside_now[1] else Tempest.GOLD))
	part.add_child(_hints)


static func _choice(row: Control, words: String, act: Callable, small := false) -> Button:
	var b := CloseView.Choice.new(words, act, small)
	row.add_child(b)
	return b


## A hint of its own at the left of the foot, for a key that view/main.gd hears: `words` [what it does, whether it still does], empty: none.
func aside(words: Array, act: Callable) -> void:
	if words == _aside_now:
		return
	_aside_now = words
	if _aside == null:
		_aside = Button.new()
		_aside.self_modulate.a = 0.0
		_aside.set_meta(CloseView.OWN_LIGHT, true)
		_aside.focus_mode = Control.FOCUS_NONE
		_aside.position = Vector2(CloseView.X - 8.0, MapScreen.FOOT.position.y)
		_aside.size = Vector2(190, MapScreen.FOOT.size.y)
		_aside.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_aside.pressed.connect(act)
		_hints.add_child(_aside)
	_aside.visible = not words.is_empty() and words[1]
	_hints.queue_redraw()


## Online: Change map is there for whoever is in charge of the room, and nobody else.
func pick_map(on: bool) -> void:
	if on == _maps.visible:
		return
	if _maps.has_focus():
		_buttons[0].grab_focus()
	_maps.visible = on
	_buttons[2].text = "Fighter" if on else "Change fighter"  # shorter beside Change map, or the row runs off the screen
	_buttons[2].custom_minimum_size.x = _buttons[2]._wide()
	var row: Array = _maps.get_parent().get_children().filter(func(b: Button) -> bool: return b.visible)
	var words: float = row.reduce(func(sum: float, b: Button) -> float: return sum + b.custom_minimum_size.x, 0.0)
	_maps.get_parent().add_theme_constant_override("separation", int(clampf((ROW_END - CloseView.X - words) / (row.size() - 1), 12.0, 30.0)))
	_neighbours()


## Details: the other page of numbers, and back.
func _turn() -> void:
	_pages[1].visible = not _pages[1].visible
	_pages[0].visible = not _pages[1].visible
	_details.text = "Less" if _pages[1].visible else "Details"


## In solo and over a replay: the way back is the menu, so Menu is not there twice.
func only_leave() -> void:
	_buttons[1].text = "Leave"
	_menu.hide()
	_hints.queue_redraw()


## What the HUD under this screen has to say: its message ("Press Esc or Back again to leave") and its corner (the room's code).
func _t_tell(message: String, corner: String) -> void:
	for pair: Array in [[_told, message], [_corner, corner]]:
		if pair[0].text != pair[1]:
			pair[0].text = pair[1]


static func _quiet(text: String, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", colour)
	return l


## The line of what was won, and anew when a rating that the room has just settled gave more: then of that.
func _t_tell_won() -> void:
	if Records.gained.size() <= _shown_won:
		return
	for old in _won.get_children():
		old.queue_free()
	_won.add_child(Rarity.Won.new(Records.gained.slice(_shown_won), Vector2.ZERO))
	_shown_won = Records.gained.size()


## The reveal is over: the buttons work, Again has the focus.
func _unlock() -> void:
	if not _buttons[0].disabled:
		return
	for b: Button in _buttons:
		b.disabled = false
	_neighbours()
	_buttons[0].grab_focus()


## Left and right go along the choices that are there.
func _neighbours() -> void:
	var on: Array = _details.get_parent().get_children().filter(func(b: Button) -> bool: return b.visible)
	for k in on.size():
		on[k].focus_neighbor_left = on[k].get_path_to(on[maxi(k - 1, 0)])
		on[k].focus_neighbor_right = on[k].get_path_to(on[mini(k + 1, on.size() - 1)])


## [place, player index, stocks left, falls]: the winner first, then by stocks left, on the clock by damage, then the last one out before the
## first (attack audit #23), then by player. Fighters level on all of those share a place (a draw: a shared 1st).
## With teams the winner's whole side comes first; a time match goes by the score.
static func placings(sim: Sim, start_lives: int) -> Array:
	var rows: Array = []
	var w: int = sim.winner()
	var teams: PackedInt32Array = sim.rules.teams
	var score: Variant = sim.get("score") if sim.rules.mode == MatchRules.Mode.TIME else null
	for i in sim.fighters.size():
		var f: Fighter = sim.fighters[i]
		var left: int = maxi(f.lives, 0)
		var out: int = f.out_frame if f.out_frame >= 0 else 1 << 30  # still in: after everyone out
		var first: bool = i == w or (w >= 0 and w < teams.size() and teams[i] == teams[w])
		var hurt: int = f.percent if sim.timed_out() and left > 0 and score == null else 0  # as Sim._leaders
		rows.append([0, i, left, maxi(start_lives - left, 0), 1 if first else 0, score[i] if score is PackedInt32Array else 0, -hurt, out])
	rows.sort_custom(func(a: Array, b: Array) -> bool:
		if a[4] != b[4]:
			return a[4] > b[4]
		if a[2] != b[2]:
			return a[2] > b[2]
		if a[5] != b[5]:
			return a[5] > b[5]
		if a[6] != b[6]:
			return a[6] > b[6]
		if a[7] != b[7]:
			return a[7] > b[7]
		return a[1] < b[1])
	for k in rows.size():
		var tie: bool = k > 0 and rows[k].slice(4) == rows[k - 1].slice(4) and rows[k][2] == rows[k - 1][2]
		rows[k][0] = rows[k - 1][0] if tie else k + 1
	for r in rows:
		r.resize(4)
	return rows


## Who each player is now: in a line-up match the one of his line who fights, else whom he picked.
static func standing(sim: Sim) -> PackedStringArray:
	return PackedStringArray(range(sim.fighter_names.size()).map(sim.who))


## A fighter's name for any screen; in a mirror match with the HUD's tag first, "CPU Gladiator" or "P1 Gladiator": the HUD's win banner names him the same way. `bots`: who is a CPU.
static func fighter_name(sim_names: PackedStringArray, names: PackedStringArray, i: int, bots: Array[bool] = []) -> String:
	if i >= sim_names.size() or sim_names[i] == "":  # "" = the sim's own moves: no fighter name
		return "Player %d" % (i + 1)
	var f: String = FighterSelect.shown(sim_names[i])
	var tag: String = names[i] if i < names.size() and i < bots.size() and bots[i] else "P%d" % (i + 1)  # "CPU 3" with two CPUs
	return "%s %s" % [tag, f] if sim_names.count(sim_names[i]) > 1 else f


func _t__process(delta: float) -> void:
	_t += delta
	var t: int = pose_frame()
	for f: FramePlayer in men.values():
		var pose: String = f.get_meta("pose")
		if not f.anims.has(pose):
			pose = "idle"
		f.play(pose, pose_tick(f.anims.get(pose, {}), "%s/%s" % [f.warrior, pose], t), false, false)
		if f.back != null:
			f.back.hide()  # what stands behind him in the fight's win is wider than his side of this screen
	var now: int = _from + int(_t * 60.0)
	for node: Node2D in _weather:
		if node is TitleRain:
			(node as TitleRain).at(now)
		else:
			(node as StageView.Layer).at_frame(now, StageView.gust(now))
	if not Transition.reduced:
		var pass_at: float = fmod(_t + GLINT - 2.0, GLINT)
		(_title.material as ShaderMaterial).set_shader_parameter("band", floorf(pass_at * 60.0 / Tempest.Motion.TICKS) * Tempest.Motion.TICKS * 14.0 - 20.0)


## The tick of a pose at frame `t`: once through, then its last drawings again and again (BREATH), or its last one held.
static func pose_tick(anim: Dictionary, key: String, t: int) -> int:
	if anim.is_empty() or t < int(anim.len) or key.ends_with("/idle") or key.ends_with("/dizzy"):
		return t
	var rest: Array = BREATH.get(key, [])
	if rest.is_empty() or int(rest[0]) >= anim.at.size():
		return int(anim.len) - 1
	var start := int(anim.at[rest[0]])
	return start + (t - int(anim.len)) / int(rest[1]) % (int(anim.len) - start)


## The frame of the winner's pose now: once in full from the end of the fade (decision 52), held on its first until then.
func pose_frame() -> int:
	return maxi(int((_t - (FADE if POSE_AFTER_FADE else 0.0)) * 60.0), 0)


func _input(event: InputEvent) -> void:
	if not visible:
		return  # the fighter select is up
	if Menu.saw(event):
		_hints.queue_redraw()
	if _buttons[0].disabled and _confirms(event):
		get_viewport().set_input_as_handled()  # before view/main.gd's Enter and Start, and the GUI's Space and pad A
		return
	if event is InputEventKey and Menu.is_back(event):  # a pad's bottom button: Menu.pad_confirm, in two steps, so Change fighters is never left by surprise
		if _online:
			return  # online Esc reaches view/main.gd, which asks first; a second press leaves
		get_viewport().set_input_as_handled()
		back.emit()
		return
	if Menu.refocus(event, get_viewport(), _buttons[0]):
		return
	Menu.wasd(event, get_viewport())
	Menu.pad_confirm(event, get_viewport(), _buttons[1])


## A press or release that would pick a button: Enter, Space, the pad's A, B or Start.
static func _confirms(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key != null:
		return key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	var b := event as InputEventJoypadButton
	return b != null and b.button_index in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_START]


func _place(root: Control) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__place(root)
	preload("res://view/_probe.gd").add("results_screen._place", Time.get_ticks_usec() - _t0)


func _weather_on(root: Control, near: bool) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__weather_on(root, near)
	preload("res://view/_probe.gd").add("results_screen._weather_on", Time.get_ticks_usec() - _t0)


func _stand(root: Control, sim: Sim, w: int, rows: Array) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__stand(root, sim, w, rows)
	preload("res://view/_probe.gd").add("results_screen._stand", Time.get_ticks_usec() - _t0)


func _man(root: Control, i: int, light: Dictionary, at: Vector2, dot: float, turned: bool, won: bool) -> FramePlayer:
	var _t0 := Time.get_ticks_usec()
	var _r: FramePlayer = _t__man(root, i, light, at, dot, turned, won)
	preload("res://view/_probe.gd").add("results_screen._man", Time.get_ticks_usec() - _t0)
	return _r


func _table(root: Control, rows: Array, colours: Array[Color], score: Variant, low: float, rated := false) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__table(root, rows, colours, score, low, rated)
	preload("res://view/_probe.gd").add("results_screen._table", Time.get_ticks_usec() - _t0)


func _choices(root: Control) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__choices(root)
	preload("res://view/_probe.gd").add("results_screen._choices", Time.get_ticks_usec() - _t0)


func _process(delta: float) -> void:
	var _t0 := Time.get_ticks_usec()
	_t__process(delta)
	preload("res://view/_probe.gd").add("results_screen._process", Time.get_ticks_usec() - _t0)


func tell(message: String, corner: String) -> void:
	var _t0 := Time.get_ticks_usec()
	_t_tell(message, corner)
	preload("res://view/_probe.gd").add("results_screen.tell", Time.get_ticks_usec() - _t0)


func tell_won() -> void:
	var _t0 := Time.get_ticks_usec()
	_t_tell_won()
	preload("res://view/_probe.gd").add("results_screen.tell_won", Time.get_ticks_usec() - _t0)


func _small(text: String, ink: Color, y: float) -> Label:
	var _t0 := Time.get_ticks_usec()
	var _r: Label = _t__small(text, ink, y)
	preload("res://view/_probe.gd").add("results_screen._small", Time.get_ticks_usec() - _t0)
	return _r


static func warm_next(on: Node, ids: PackedStringArray, n: int) -> bool:
	var _t0 := Time.get_ticks_usec()
	var _r: bool = _t_warm_next(on, ids, n)
	preload("res://view/_probe.gd").add("results_screen.warm_next", Time.get_ticks_usec() - _t0)
	return _r
