class_name FighterSelect
extends CanvasLayer
## Fighter select, before the stage select: a camp in the dark woods, everybody on logs round one fire pit (view/select_scene.gd; the owner,
## 2026-12-25: "The second but make the lighting really good and the whole thing feels good and interactive and animated",
## "Keep it in the spirit of our other menus too", "a refined good looking character selector").
## GRID is the roster: two even rows of ten faces in the fire's light, and Random beside them. All are in full colour (the
## owner: "Put them in full color"); one in content/fighters can be picked, one not in the game yet says "SOON" and refuses
## the chip; an empty name is a "?". Each player carries his own chip, an old iron coin in his colour: keys step it face to
## face, a stick or the mouse moves it freely, a finger drags it. Attack drops it on a fighter (never on one not in the game
## yet), Special lifts it again (or, with nothing picked, goes back). It has weight: it turns as it falls, bounces once,
## and the face under it gives way. The pick counts on the press; nothing that moves is ever waited for.
## His fighter sits by the fire, or stands while he has no seated drawings (view/seated.gd): in the dusk until his chip is down, then in its light, his name in
## metal over a blade as the menu's chosen word. Only those who joined have a place: another comes in, the rest glide aside.
## When everyone has dropped, a crimson ribbon shoots across with a ring of steel, READY TO FIGHT on it, the fire roars;
## Attack, Enter, Start or a click on it goes on, and it lights up over the change (MenuFx.Ribbon).
## Names (view/player_names.gd): with his chip down, up and down step through the saved names; a click types one.
## A name brings its own controls along, if it has them (view/bindings.gd).
## Colours: with his chip down, left and right (or a click on his fighter) step through his fighter's own (main.gd alt_count),
## past any that another seat on the same fighter holds; a chip that drops takes the first one free.
## CPU seats (offline): a click on the words at the foot, or anybody's Grab, adds one; the X by the last one's name, or Grab
## while editing it, takes it away. Anybody's Shield steps through the CPU seats, his own chip waiting where it is (an
## added seat is his to edit at once): left and right (stick, d-pad or keys) change that CPU's fighter, up and down his
## level, Attack his colour, Special lets go. A click or a drag lifts a CPU's chip; a click on a fighter, or letting go, drops it.
## The words, blades and hints are the other menus' (view/close_view.gd).

signal chosen(picks: PackedStringArray)
signal back
signal seat_toggled(p: int)  # keyboard 2's Attack, or a click on a seat's seal: CPU <-> person (attack audit #32)
signal seat_freed(p: int)  # nobody is at seat p: the CPU's (_free_idle)
signal invite  # the button for a friend online: a room, its link, or a seat each for who is here (view/main.gd _invite)
signal seats(n: int)  # the players wanted now: a CPU seat added or taken away; view/main.gd sets its count

const RANDOM := "random"
## The roster, row by row; "" is a sealed slot, as is any place left over. To grow it: add the id here (and its shown
## name to NAMES) (both rows are full: then COLS too, and narrower faces). A long name wants short
## neighbours (tests/view/test_fighter_select.gd checks).
const GRID: Array[String] = ["gladiator", "ronin", "knight", "huscarl", "shinobi", "medjay", "chief", "celtic_champion", "hoplite", "pirate",
	"horse_archer", "hussar", "immortal", "impi", "han_vanguard", "bestiarii", "napoleonic", "monk", "jaguar", "legionary"]
## The names players see (the owner: "Give them all cool names like that"), on every screen, through shown(). A fighter not
## listed shows his id. Change one here and nowhere else.
const NAMES := {"hoplite": "Spartan", "huscarl": "Jarl", "celtic_champion": "Highlander", "horse_archer": "Khan", "impi": "Impi",
	"chief": "Warchief", "monk": "Shaolin", "bestiarii": "Beastmaster", "han_vanguard": "Vanguard", "pirate": "Blackbeard",
	"napoleonic": "Grenadier"}
const COLS := 10
const SLOT := SelectScene.FACE_STEP  # a face and the air about it
const GRID_AT := SelectScene.FACES_AT
const BESIDE := 36.0  # the flames and his boots: how far from the middle the words of the man behind the fire begin
const FACE := Vector2(62, 68)  # the most a bust takes up, dot for dot (tools/art/ui/select_pack.py bakes it)
const TILE := 64.0
const RANDOM_SLOT := 2 * COLS  # the medallion under the open sky, between the lower row's halves
const WALL := Rect2(8, 28, 944, 180)  # where a free chip may go
const MOST := 8  # the seats this screen can lay out; how many the game holds is view/main.gd's MAX_PLAYERS (room)
const SEAT_Y := 252.0
const SEAT_H := 250.0
const FOOT_X := 24.0  # the foot's line: where it starts, where it ends, its middle
const FOOT_END := 936.0
const FOOT_Y := 530.0
const BANNER := Rect2(0, 189, 960, 42)  # READY TO FIGHT's ribbon: covers no face and no seat
## The colours of seats five to eight, after the game's own four: apart in lightness too, for eyes that see no red or green.
const MORE: Array[Color] = [Color("f0ece4"), Color("7fdcf0"), Color("e8843a"), Color("8a97a8")]
const ART := "res://art/ui/arena/%s.png"
const STEP := 2  # game frames a held frame of motion lasts: 30 a second
const SHAKE := [4, -4, 3, -3, 2, -2, 1, -1]  # a refused chip's head-shake, a STEP each
const COIN := 34.0  # a chip, px: its drawing dot for dot, in the hand and down
const HAND := Vector2(30, 36)  # it hangs down and right of its point: the face it is over stays in view
const DOCK_Y := 60.0  # where chips lie on a face: across the chest
const HIGH := 14.0  # px a chip in the hand is over the faces
const DRAG := 10.0  # px the mouse or a finger moves with the button down before it is a drag
const LIGHT := {"ambient": "#6f94a0", "ambient_strength": 0.34, "exposure": 0.92, "rim": "#ffb468", "rim_strength": 0.5, "rim_dir": [0.8, -0.6], "shade": 0.22}
## The faces: cool in the dusk, warm in a fire's light. The colour they are drawn with is the light on them, its alpha how
## near it is; it comes from below, catches their lower edges. Even dots at any size. One still downloading is dark and
## greyish and gets his colours from below as his files come in: UV.x is so many whole pictures too far, 1 none in yet to COMING all.
const COMING := 64
const FACES := """
shader_type canvas_item;
varying vec4 light;
void vertex() { light = COLOR; }
void fragment() {
	vec2 size = vec2(textureSize(TEXTURE, 0));
	float come = floor(UV.x);
	vec2 uv = vec2(fract(UV.x), UV.y) * size;
	vec2 seam = floor(uv + 0.5);
	vec2 even = seam + clamp((uv - seam) / max(fwidth(UV * size), vec2(1e-5)), -0.5, 0.5);
	vec4 c = texture(TEXTURE, even / size);
	vec2 here = (floor(uv) + 0.5) / size;
	float low = smoothstep(0.15, 0.95, here.y);
	vec3 lit = c.rgb * mix(vec3(0.84, 0.88, 0.98), vec3(1.1, 1.07, 1.02), light.a);
	lit += c.rgb * light.rgb * low * (0.22 + 0.75 * light.a);
	float edge = 1.0 - texture(TEXTURE, here + vec2(1.0, 1.0) / size).a;
	lit += light.rgb * edge * light.a * 0.45 * step(here.x, 0.96);
	if (come > 0.5) {
		float line = 1.0 - (come - 1.0) / 63.0 * 1.25;
		lit = mix(mix(lit, vec3(dot(lit, vec3(0.3, 0.59, 0.11))), 0.65) * vec3(0.46, 0.49, 0.52), lit, smoothstep(line, line + 0.25, here.y));
	}
	if (light.a <= 0.001) {
		lit = c.rgb * vec3(0.30, 0.25, 0.29);  // not in the game yet: no light reaches him
	}
	COLOR = vec4(lit, c.a);
}
"""
const HOLDERS := ["hold_left", "hold_right", "hold_ropes", "hold_title"]  # the war banners the faces hang on, one a side, what ties their poles to the trunks, and the strip of their cloth between them that says what to do here
const PIXELS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789?!-.' cpu:,/"  # font_5x7.png's letters, 6 px apart; cpu are 3 px wide
const PUSH := 64  # the stick steps a snapping chip once each time it is pushed past this
const DEAD := 24  # a free chip ignores a stick inside this
const SPEED := 7.0  # a free chip's pixels a frame at full stick: the wall in 1.7 s
const MIN_SEATS := 2
const SMALL := 0.5  # the line under the names from five seats on: the menus' letters at half their size
const MOUSE_RESTS := 180  # frames without the mouse after which it steers nobody's chip (_idle)
const ARROWS := {KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT, KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN}  # player 1's too, while seat 2 is no person's

var colours: Array[Color] = [Color.RED, Color.BLUE, Color.YELLOW, Color.GREEN, MORE[0], MORE[1], MORE[2], MORE[3]]:  # the game's (view/main.gd), and MORE after them
	set(v):
		colours.assign(v + MORE.slice(maxi(v.size() - 4, 0)))
var room := 4  # the seats there can be: the game's MAX_PLAYERS
var players: Callable  # () -> Array[bool]: one entry per player in the fight, true = the CPU plays him
var online := false  # only player 1 picks here (view/main.gd): nobody can join the empty seats, so they stay blank
var invites := false  # the foot offers `invite`
var together := false  # everybody here goes online with his own pad or keys: no CPU sits at the fire
var line := 0  # a line-up match: how many fighters each one picks, in order; 0: one
var lines: Array[PackedStringArray] = []  # each seat's so far, Random by its own name until confirm()
var own := 0  # the seats at this computer; behind them sit `away`
var away: Array[Dictionary] = []  # the friends online: [{"fighter", "name", "alt"}]
var code := ""  # the room's, over the fire
var wait := ""  # and what it waits for
var _told := ""  # tell()'s words
var _told_at := -999
var cursor := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0])  # each player's fighter: an index into _ids
var picked: Array[bool] = [false, false, false, false, false, false, false, false]
var _picked_at := PackedInt32Array([-1, -1, -1, -1, -1, -1, -1, -1])  # the frame each chip was dropped by hand, -1 = not on this screen
var _ids := Sim.fighter_list()
var _grid: Array[String] = []  # GRID, with any fighter it does not name put in a sealed slot
var _cpu: Array[bool] = []
var _focus: Array[int] = [-1, -1, -1, -1, -1, -1, -1, -1]  # the CPU seat each player edits by pad or keys (Shield steps it), -1 none
var _held: Array[Vector2i] = [Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO]  # the way each player pushes, stick, d-pad or keys
var _held_for := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0])  # and for how many frames
static var levels: Array[int] = [9, 9, 9, 9, 9, 9, 9, 9]  # each seat's CPU level, 1-9 (Bot.think's level); a click on it steps it
static var alts := PackedInt32Array([-1, -1, -1, -1, -1, -1, -1, -1])  # each seat's colour, 0 = as drawn; -1 = none picked, dealt out in the fight (main.gd alt_of)
static var _game: Variant = null  # view/main.gd, for its alt_look() and alt_count(); loaded when first needed, as main.gd names this class
var _worn := PackedInt32Array([-2, -2, -2, -2, -2, -2, -2, -2])  # the colour each seat's figure wears now
var _last := PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL, InputFrame.NEUTRAL])
var _previews: Array[FramePlayer] = [null, null, null, null, null, null, null, null]
var _scene: SelectScene = null  # the camp, the fire and its light, under everything

var _edit: LineEdit = null  # typing a name; the player it is for is _edit_for
var _edit_for := -1
var _canvas := Control.new()
var _head := FontVariation.new()  # Cinzel bold with hard edges: no half tones beside the pixel art
var _fx: Dictionary = {}  # art/ui/arena/fx/fx.json: the pixelfx strips
var _plays: Array = []  # effects playing now: [name, where, the frame it began, cells to play, on the canvas]
var _place := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])  # where each seat's fighter sits now: it glides to _spot
var _ribbon := MenuFx.Ribbon.new(BANNER, "READY TO FIGHT")
var _swapped := PackedInt32Array([-99, -99, -99, -99, -99, -99, -99, -99])  # when each seat got another man
var _seen: Array[String] = ["", "", "", "", "", "", "", ""]  # the fighter last shown in each seat: a new one raises dust
var _sat: Array[String] = ["knight", "knight", "knight", "knight", "knight", "knight", "knight", "knight"]  # the last man in each seat, over the ? too
var _faces := Control.new()  # the roster, in the light
var _warm := PackedFloat32Array()  # how near a hand's light is to each face, 0 to 1
var _hue: Array[Color] = []  # and its colour
var _dip := PackedFloat32Array()  # px a face gives way under a chip, and how fast
var _dip_by := PackedFloat32Array()
var _ready_burst := -999  # when the ribbon snapped tight
var _holders := Control.new()  # HOLDERS, behind the faces
var _cloth := Control.new()  # what shines on them: the light behind a face, the gold thread under it
var _swing := Vector2.ZERO  # px each side's banner leans at its foot: a chip that lands sets it going
var _swing_by := Vector2.ZERO
var _gold := PackedFloat32Array()  # how much each face is somebody's pick
var _high := PackedFloat32Array([HIGH, HIGH, HIGH, HIGH, HIGH, HIGH, HIGH, HIGH])  # how far each chip is over the faces
var _fall := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var _landed: Array[bool] = [true, true, true, true, true, true, true, true]  # it touched down since it was dropped
var _bursts := MenuFx.Bursts.new()  # what a chip, a colour, somebody joining knock loose
var _in: Array[float] = []  # how much of each face has its colours: his files that are in, eased
var _lit := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])  # how far each fighter is out of the dusk
var _names: Array[Label] = [null, null, null, null, null, null, null, null]  # each seat's big word
var _said: Array = [[], [], [], [], [], [], [], []]  # what it says: [word, ramp, size]
var _said_at := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0])
var _pressed := Vector2.INF  # where the mouse or a finger went down on a face or a CPU's chip
var _dragged := false
var _down := false  # and a chip went down with it
var _t := 0  # frames since the screen opened
static var _tex: Dictionary = {}  # art/ui/arena pieces by name; kept for the run (some 30 small files), as reading them again stopped the web's music
static var _crisp: FontFile = null  # Cinzel with hard edges, kept too: the copy takes 40 ms
var _dusk := ColorRect.new()  # the camp comes in by a plain fade, never moving
var _at := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0])  # the slot each chip is over: a place in _grid, RANDOM_SLOT, or -1 off the tiles
var _free: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]  # where a held chip is
var _coins: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]  # where each chip is drawn now
var _glide: Array[bool] = [false, false, false, false, false, false, false, false]  # a key step: the held chip glides; the stick or the mouse: it follows
var _dropped := PackedInt32Array([-99, -99, -99, -99, -99, -99, -99, -99])  # the frame each chip last dropped: its ring
var _refused := PackedInt32Array([-99, -99, -99, -99, -99, -99, -99, -99])  # the frame a drop was refused: the chip shakes its head
var _was_picked: Array[bool] = [false, false, false, false, false, false, false, false]
var _no_pad := PackedInt32Array([-999, -999, -999, -999, -999, -999, -999, -999])  # the frame a click asked a seat with no device to join
var _asked := PackedInt32Array([-999, -999, -999, -999, -999, -999, -999, -999])  # the frame somebody wanted to go on while this seat had no pick
var _played: Array[bool] = [false, false]  # each keyboard: one of its keys was pressed on this screen
var _moused := -999  # the frame the mouse last steered player 1's chip
var _cpu_added := -1  # the player whose Grab asked for a CPU seat: he edits it once it is there (_refresh)
var _mouse_cpu := -1  # the CPU seat whose chip the mouse has lifted
var again := false  # a paused fight waits behind this screen (view/main.gd): who keeps everybody as they were goes on with one press
var _start := PackedInt32Array()  # everybody's fighter as the screen opened
var _ready_at := -1  # the frame everyone was ready: the banner's sweep
var _name_up := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])  # from a name's foot up to its label's top
var _lights := PackedStringArray(["", "", "", "", "", "", "", ""])  # what each one's light was made for
var _figures := Control.new()  # the fighters, over their glows and under their plaques
var _top := Control.new()  # the plaques, the names, the chips and the banner


## `picks`: the fighters picked last time, so the chips start there.
## `line_size`, `kept`: a line-up match's, and the lines of the last one, which the CPUs keep.
func _init(picks: PackedStringArray, players_now: Callable, line_size := 0, kept: Array[PackedStringArray] = []) -> void:
	layer = 10
	players = players_now
	room = mini(_main().MAX_PLAYERS, MOST)
	line = line_size
	lines.resize(room)
	if line > 0:
		room = mini(room, MatchRules.LINE_MOST)
		for id in Sim.fighter_list():
			LineRow.art(id)
		for p in mini(room, kept.size()):
			lines[p] = kept[p].duplicate()
	_grid = GRID.duplicate()
	_grid.resize(RANDOM_SLOT)
	_in.assign(range(RANDOM_SLOT + 1).map(_fetched))
	Ahead.beside = false  # all of it now: with a thread reading, this would only turn until it is done
	while warm_next():
		pass
	_head.base_font = _crisp
	_head.variation_opentype = {2003265652: 700}  # "wght"
	_fx = JSON.parse_string(FileAccess.get_file_as_string("res://art/ui/arena/fx/fx.json")).fx
	for id in _ids:  # a fighter the table does not name yet still gets a tile
		if not id in _grid and "" in _grid:
			_grid[_grid.find("")] = id
	_ids.append(RANDOM)
	for p in room:
		cursor[p] = maxi(_ids.find(picks[p]), 0) if p < picks.size() else 0
		_at[p] = _slot_of(cursor[p])
		_free[p] = _slot(_at[p]).get_center()
		_coins[p] = _coin_at(p)
		_last[p] = InputReader.read(p)  # a button still held from the last screen is no fresh press
	_warm.resize(RANDOM_SLOT + 1)
	_dip.resize(RANDOM_SLOT + 1)
	_dip_by.resize(RANDOM_SLOT + 1)
	_gold.resize(RANDOM_SLOT + 1)
	_gold.fill(0.0)
	_warm.fill(0.0)
	_dip.fill(0.0)
	_dip_by.fill(0.0)
	_hue.resize(RANDOM_SLOT + 1)
	_hue.fill(SelectScene.FIRE)
	_scene = SelectScene.new(_tex)
	add_child(_scene)
	_canvas.size = StageView.SCREEN
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP  # a full screen: no click reaches the F4 panel under it
	_canvas.draw.connect(_draw_screen)
	add_child(_canvas)
	_holders.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holders.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var held := ShaderMaterial.new()
	held.shader = CloseView.SHARP
	_holders.material = held
	_holders.draw.connect(_draw_holders)
	add_child(_holders)
	_cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cloth.draw.connect(_draw_cloth)
	add_child(_cloth)
	_faces.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_faces.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # with FACES: even dots
	var look := ShaderMaterial.new()
	look.shader = Transition.shader(FACES)
	_faces.material = look
	_faces.draw.connect(_draw_faces)
	add_child(_faces)
	_figures.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_figures.y_sort_enabled = true  # who sits nearer to us is before the others
	_ribbon.snapped.connect(func() -> void:
		_scene.hearth.hush = 6
		_scene.hearth.whoosh()
		_ready_burst = _t
		Sfx.ui("ready", -4.0)
		_bursts.add("snap", Vector2(948, BANNER.get_center().y - 3.0), MenuFx.PALE))
	add_child(_ribbon)  # behind the men: a blade held up is before it
	add_child(_figures)
	_scene.near.draw.connect(_draw_near)
	_scene.grass.draw.connect(_draw_shade)
	add_child(_scene.hearth)
	add_child(_scene.near)
	add_child(_scene.fog)
	add_child(_scene.air[2])
	_top.size = StageView.SCREEN
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.draw.connect(_draw_top)
	add_child(_top)
	add_child(_bursts)
	_dusk.color = Color("05070c")
	_dusk.size = StageView.SCREEN
	_dusk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dusk)
	tree_entered.connect(func() -> void: get_tree().root.add_child.call_deferred(CampSound.new(self)))  # it fades out after this screen
	_refresh()
	_start = cursor.slice(0, _cpu.size())


## Reads the next of the screen's fonts and pictures not read yet, one a call, so the title and the menu can spread them
## over their frames (view/main.gd _process): in one block as the select opened, the web's music stopped for 0.3 s.
## False once all are read.
static func warm_next() -> bool:
	if _crisp == null:
		_crisp = Tempest.CINZEL.duplicate()
		_crisp.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		_crisp.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		return true
	for name: String in ["gate_dust"]:
		if not _tex.has(name):
			if Ahead.come("res://art/ui/arena/fx/%s.png" % name):
				_tex[name] = load("res://art/ui/arena/fx/%s.png" % name)
			return true
	for name: String in SelectScene.PARTS + HOLDERS + ["hold_title_3", "hold_title_5"] + GRID.map(func(id: String) -> String: return "face_" + id):
		if not _tex.has(name) and Tempest.has_file(SelectScene.DIR + name + ".png"):
			if Ahead.come(SelectScene.DIR + name + ".png"):
				_tex[name] = load(SelectScene.DIR + name + ".png")
				Transition.read(_tex[name])
			return true
	for id in GRID:
		for also: String in ["_l", "_r", "_c", "_l_pick", "_r_pick", "_c_pick"]:
			if not Seated.pictures.has(id + also) and Tempest.has_file(SelectScene.DIR + "sit_" + id + also + ".png"):
				if Ahead.come(SelectScene.DIR + "sit_" + id + also + ".png"):
					Seated.pictures[id + also] = load(SelectScene.DIR + "sit_" + id + also + ".png")
					Transition.read(Seated.pictures[id + also])
				return true
	if CampSound.warm_next():
		return true
	for name: String in ["font_5x7", "medallion"]:
		if not _tex.has(name) and (Tempest.has_file(ART % name) or Tempest.has_file("res://art/ui/painted/select_%s.png" % name)):
			_tex[name] = _art(name)
			return true
	return false


func _physics_process(_delta: float) -> void:
	_t += 1
	_seat()
	for p in room:
		var to := _coin_at(p)
		if (to == _free[p] and (p == _mouse_cpu or not _glide[p])) or Transition.reduced:
			_coins[p] = to.round()  # steered by the stick or the mouse: no lag behind the hand (select-sound review #9)
		else:
			_coins[p] = to if _coins[p].distance_to(to) < 0.6 else _coins[p].lerp(to, 0.38)
		var on: bool = p < _cpu.size() and picked[p]
		if on and not _was_picked[p]:
			_dropped[p] = _t
			_landed[p] = false
		elif _was_picked[p] and not on and p < _cpu.size():
			_bursts.add("lift", _coins[p], _light(p))
		_was_picked[p] = on
		_weigh(p)
	var ready := all_ready()
	if ready and _ready_at < 0:
		_ready_at = _t
	elif not ready:
		_ready_at = -1
	_shine(ready)
	_ribbon.on = ready
	_plays = _plays.filter(func(e: Array) -> bool: return _t - int(e[2]) < int(e[3]) * int(_fx[e[0]].ticks))
	_refresh()
	if _edit != null:
		return  # the keys are typing a name, not moving chips
	if not online:  # online every pad is player 1's
		for k in Bindings.KEYBOARDS:
			if _played[k]:  # keys of the fight before say nothing about who is here now
				InputReader.split(k)  # a keyboard and a pad both steering one seat are two people: the pad takes the next seat
	for p in own:
		if p >= own:
			break  # an empty seat went as somebody went on (_free_idle)
		if not _cpu[p]:
			feed(p, _device(p))
		elif p < Bindings.KEYBOARDS and not InputReader.has_pad(p):  # a keyboard seat the CPU holds: Attack takes it
			_ask_keys(p)
	if together and own < Bindings.KEYBOARDS and _cpu.size() < room:
		_ask_keys(own)


## Keyboard p has no player: its Attack makes it one.
func _ask_keys(p: int) -> void:
	var used: int = InputReader.keys_used[p]
	var input: int = InputReader.read(p)
	InputReader.keys_used[p] = used  # nobody's keyboard until then: player 1 steps with its arrows, and a pad may still sit here
	if InputFrame.pressed(input, _last[p], InputFrame.ATTACK):
		seat_toggled.emit(p)
	_last[p] = input


## A friend online sits on seat p.
func _is_away(p: int) -> bool:
	return p >= own and p - own < away.size()


## A line over the fire for a few seconds.
func tell(words: String) -> void:
	_told = words
	_told_at = _t


## Who sat on seat `from` sits on the empty seat `to` now, with his chip and his colour.
func shift(from: int, to: int) -> void:
	for list: Variant in [cursor, _at, _free, _last, picked, alts, lines]:
		list[to] = list[from]
	_focus[to] = -1
	picked[from] = false
	lines[from] = PackedStringArray()
	alts[from] = -1
	if to < _cpu.size():
		_cpu[to] = false


## The players now (a gamepad may join while the screen is open); a new CPU gets a fighter, shown on his card.
func _refresh() -> void:
	var now: Array[bool] = players.call()
	var were: int = own
	own = now.size()
	for p in range(were, mini(own, _cpu.size())):  # one more here, where a friend online sat: that one moves on
		picked[p] = false
		_last[p] = InputReader.read(p)
	for k in away.size():
		if now.size() < room:
			now.append(false)
	for p in now.size():
		if p >= _cpu.size() or now[p] != _cpu[p]:
			picked[p] = now[p]
			if now[p] and (p < _cpu.size() or _ids[cursor[p]] == RANDOM):  # on reopening, a CPU keeps his last fighter
				cursor[p] = _any()  # a fighter, not Random: his card shows whom he plays
				_at[p] = _slot_of(cursor[p])
				_free[p] = _slot(_at[p]).get_center()  # a person taking the seat later holds the chip there, not on Random
			elif p < _cpu.size():  # a pad took a CPU's seat: the button that seated it is no fresh press (audit #29)
				_last[p] = InputReader.read(p)
				_came(p)
				_at[p] = _slot_of(cursor[p])
				_free[p] = _slot(_at[p]).get_center()
			if line > 0 and p < own:
				if not now[p]:
					lines[p] = PackedStringArray()  # a person begins his anew
				elif lines[p].size() == line:
					_point(p, lines[p][-1])
				else:
					_deal(p)
	var before: int = _cpu.size()
	if _mouse_cpu >= now.size() or (_mouse_cpu >= 0 and not now[_mouse_cpu]):
		_mouse_cpu = -1  # the lifted chip's seat is gone or a person's now: the mouse lets go of it
	if _cpu_added >= 0 and now.size() > _cpu.size() and now[-1]:
		_focus[_cpu_added] = now.size() - 1
	_cpu_added = -1
	_cpu = now.duplicate()  # its own copy: a players() that hands back one array it grows would hide the change
	if _t == 0:
		_seat()
	for p in range(before, mini(now.size(), room)) if _t > 0 else []:
		_place[p] = _spot(p)  # he comes in where he belongs
		_came(p)
	for p in range(own, now.size()):  # his page picked for him
		var one: Dictionary = away[p - own]
		cursor[p] = maxi(_ids.find(one.get("fighter", "knight")), 0)
		_at[p] = _slot_of(cursor[p])
		picked[p] = true
		if line > 0:
			lines[p] = PackedStringArray(one.get("line", [])).slice(0, line)
			if not lines[p].is_empty():
				_point(p, lines[p][-1])
		alts[p] = one.get("alt", -1)
	_show()


## CPU p's line at random, each fighter once: his chip stands for the last of them.
func _deal(p: int) -> void:
	lines[p] = PackedStringArray()
	while lines[p].size() < line:
		var id: String = _ids[_any()]
		while id in lines[p] and lines[p].size() < range(_ids.size() - 1).filter(func(k: int) -> bool: return not Packs.missing(_ids[k])).size():
			id = _ids[_any()]
		lines[p].append(id)
	_point(p, lines[p][-1])


## Seat p's chip goes to fighter `id`.
func _point(p: int, id: String) -> void:
	if _ids[cursor[p]] != id and id in _ids:
		cursor[p] = _ids.find(id)
		_at[p] = _slot_of(cursor[p])
		_free[p] = _slot(_at[p]).get_center()


## Takes the last fighter of player p's line away again. False: there is none.
func take_back(p: int) -> bool:
	if line == 0 or lines[p].is_empty():
		return false
	lines[p].remove_at(lines[p].size() - 1)
	picked[p] = false
	Sfx.ui("chip_lift")
	_show()
	return true


## Every seat a tick on: the rest glide aside for one who comes and close up behind one who goes; the fire is the middle for all.
func _seat() -> void:
	for p in room:
		var here: bool = p < _cpu.size()
		if here:
			var to := _spot(p)
			_place[p] = to if _t == 0 or _scene.here[p] <= 0.0 or Transition.reduced or _place[p].distance_to(to) < 0.5 else _place[p].lerp(to, 0.2)
		_scene.here[p] = float(here) if _t == 0 or Transition.reduced else move_toward(_scene.here[p], float(here), 0.06)
		_scene.feet[p] = _place[p].round()
		if here:
			_scene.sizes[p] = _size(p)


## Somebody took seat p, or a CPU was put there: his place on a log, and the fire shoots up.
func _came(p: int) -> void:
	_scene.hearth.whoosh()
	_bursts.add("whoosh", SelectScene.HEARTH - Vector2(0, 30), SelectScene.FIRE)
	CampSound.whoosh()
	_bursts.add("join", _feet(p), colours[p])


## Starts a pixelfx strip at `at` (its anchor goes there): all of it, or its first `cells`; under the fighters
## (on the canvas) or over the fighters.
func play(name: String, at: Vector2, cells: int, on_canvas: bool) -> void:
	_plays.append([name, at.round(), _t, cells if cells > 0 else int(_fx[name].frames), on_canvas])


func _draw_plays(on: CanvasItem, on_canvas: bool) -> void:
	for e in _plays:
		if e[4] != on_canvas:
			continue
		var f: Dictionary = _fx[e[0]]
		var k: int = (_t - int(e[2])) / int(f.ticks)
		var cell := Vector2(f.cell[0], f.cell[1])
		on.draw_texture_rect_region(_tex[e[0]], Rect2(Vector2(e[1]) - Vector2(f.anchor[0], f.anchor[1]), cell), Rect2(Vector2(k * cell.x, 0), cell))


## Chip p's weight: in the hand it hangs HIGH over the faces; dropped it falls, lands once with all that shows it, bounces.
func _weigh(p: int) -> void:
	if p >= _cpu.size() or not _is_down(p):
		_high[p] = HIGH if Transition.reduced else lerpf(_high[p], HIGH, 0.3)
		_fall[p] = 0.0
		_landed[p] = false
		return
	_fall[p] -= 1.3
	_high[p] += _fall[p]
	if _high[p] > 0.0 and not Transition.reduced:
		return
	_high[p] = 0.0
	_fall[p] = -_fall[p] * 0.38 if _fall[p] < -2.5 else 0.0
	if _landed[p]:
		return
	_landed[p] = true
	if _t < 20:
		return  # down since the screen opened
	var at := _coin_at(p)
	_bursts.add("land", at, _light(p))
	if _at[p] >= 0:
		_dip_by[_at[p]] += 2.6
		if _at[p] != RANDOM_SLOT:
			_swing_by[int(_right(_at[p]))] += 0.75 if at.x < 480.0 else -0.75
		_warm[_at[p]] = 1.0


## True if chip p lies on a face: dropped or a CPU's, in nobody's hand and not the one somebody changes now.
func _is_down(p: int) -> bool:
	return (picked[p] or _cpu[p]) and p != _mouse_cpu and not p in _focus


## How much of the fighter on slot n is in, 0 to 1; not all of it until he can be picked.
func _fetched(n: int) -> float:
	return minf(Packs.part(PackedStringArray([_grid[n]])) / 100.0, 0.9) if n < RANDOM_SLOT and Packs.missing(_grid[n]) else 1.0


## The light a tick on: every value eases from where it is.
func _shine(ready: bool) -> void:
	var over := {}  # the faces under a chip still in the hand
	for p in _cpu.size():
		if not _is_down(p):
			over[_at[p]] = p
	for n in _warm.size():
		var on: bool = n in over
		_warm[n] += (float(on) - _warm[n]) * (0.4 if on else 0.09)
		_hue[n] = _hue[n].lerp(SelectScene.FIRE.lerp(_light(over[n]), 0.6) if on else SelectScene.FIRE, 0.3 if on else 0.06)
		_in[n] = _fetched(n) if Transition.reduced else move_toward(lerpf(_in[n], _fetched(n), 0.06), _fetched(n), 0.002)
		_dip_by[n] = (_dip_by[n] - _dip[n] * 0.3) * 0.72
		_dip[n] = 0.0 if Transition.reduced else _dip[n] + _dip_by[n]
		_gold[n] = move_toward(_gold[n], float(range(_cpu.size()).any(func(p: int) -> bool: return _is_down(p) and _slot_of(cursor[p]) == n)), 0.12)
	_swing_by = (_swing_by - _swing * 0.05) * 0.95
	_swing = Vector2.ZERO if Transition.reduced else _swing + _swing_by
	for p in room:
		var here: bool = p < _cpu.size()
		if here and _dropped[p] == _t:
			_scene.hearth.puff(_light(p))
			_bursts.add("embers", SelectScene.HEARTH - Vector2(0, 30), _light(p))
		_lit[p] += (float(here and picked[p]) - _lit[p]) * 0.16
	_scene.hearth.low = float(_cpu.size() % 2)
	_scene.hearth.want = 0.3 + 0.075 * (_cpu.size() - 1) + 0.02 * picked.slice(0, _cpu.size()).count(true) + 0.06 * float(ready)
	if ready and _ready_at == _t:
		_scene.hearth.puff(SelectScene.FIRE)
		for side: float in [-30.0, 0.0, 30.0]:
			_bursts.add("embers", SelectScene.HEARTH + Vector2(side, -30), SelectScene.FIRE)
	_scene.tick()
	_dusk.modulate.a = 1.0 - minf(_t / 14.0, 1.0)


## The select's piece `name`: the painted art/ui/painted/select_<name>.png when it exists and is safe, else the
## code-drawn art/ui/arena/<name>.png, else null. Same size, same place: the layout does not change.
static func _art(name: String) -> Texture2D:
	var twin: Texture2D = load(ART % name) if Tempest.has_file(ART % name) else null
	var paint := Tempest.painted("select_" + name)
	if paint != null:
		var fault := painted_fault(name, paint, twin)
		if fault == "":
			return paint
		push_warning("select_%s.png not used: %s (cut it with tools/art/ui/painted_finish.py)" % [name, fault])
	return twin


## Why a painted piece may not stand in for its code-drawn twin, or "": it must be the twin's size and clear wherever
## the twin is clear (the gate's arch opening, the top plate's margins), and a frame must leave its tile's window
## clear, so a painted plate can never cover a fighter or a portrait.
static func painted_fault(name: String, paint: Texture2D, twin: Texture2D) -> String:
	var window := Rect2i()
	if name.contains("_frame"):
		window = Rect2i(3, 3, TILE, paint.get_height() - 6)
		if paint.get_width() != TILE + 6:
			return "a frame is %d px wide" % (TILE + 6)
	elif twin == null:
		return ""  # a backdrop or side plate: nothing shows through it
	elif paint.get_size() != twin.get_size():
		return "size %s, wants %s" % [paint.get_size(), twin.get_size()]
	var img := paint.get_image()
	img.convert(Image.FORMAT_RGBA8)
	var mine := img.get_data()
	var theirs := PackedByteArray()
	if twin != null and window.size == Vector2i():
		var timg := twin.get_image()
		timg.convert(Image.FORMAT_RGBA8)
		theirs = timg.get_data()
	var w: int = img.get_width()
	for i in range(3, mine.size(), 4):
		if mine[i] == 0:
			continue
		var at := Vector2i((i / 4) % w, (i / 4) / w)
		if (theirs.size() > 0 and theirs[i] == 0) or (window.size != Vector2i() and window.has_point(at)):
			return "opaque at %s, inside a live area" % at
	return ""


## True if seat p's chip steps tile to tile (the keys, a pad with its stick off); a pad's stick moves it freely.
func snaps(p: int) -> bool:
	return not InputReader.has_pad(p) or InputReader.stick_off(InputReader.seats[p], JOY_AXIS_LEFT_X)


## Player p's input now. With one seat (online, solo) every pad is his, as in the fight: a pad may sit in seat 2 (decision 156).
func _device(p: int) -> int:
	return InputReader.read_online() if online else InputReader.read(p)


## One player's input for this frame (an InputFrame int).
func feed(p: int, input: int) -> void:
	var was: int = _last[p]
	_last[p] = input
	if _edit_cpu(p, input, was):
		_show()
		return
	var free: bool = _focus[p] < 0 and not picked[p] and not snaps(p)  # his stick carries his chip
	var dpad: Vector2i = _dpad(p)  # _input took its press: bound to the directions too, it is no second step
	var push := Vector2i.ZERO if free or dpad != Vector2i.ZERO else _pushed(input)
	if push != Vector2i.ZERO and push != _pushed(was):
		_nudge(p, push)
	if free and dpad == Vector2i.ZERO:
		var to := Vector2(InputFrame.stick_x(input), InputFrame.stick_y(input))
		if maxf(absf(to.x), absf(to.y)) > DEAD:
			hold(p, (_free[p] + (to / 127.0).limit_length(1.0) * SPEED).clamp(WALL.position, WALL.end))
	_repeat(p, push if push != Vector2i.ZERO else dpad)
	if _focus[p] >= 0:
		_show()
		return  # Attack and Special were the CPU's (_edit_cpu)
	if InputFrame.pressed(input, was, InputFrame.ATTACK):
		if picked[p]:
			go_on(p)
		else:
			_put(p)
	elif picked[p] and InputReader.has_pad(p) and InputFrame.pressed(input, was, InputFrame.JUMP):
		edit_name(p, true)
	elif picked[p] and not InputReader.has_pad(p) and InputFrame.pressed(was, input, InputFrame.TAUNT):
		edit_name(p)  # as the key comes up: held, it would type itself
	elif InputFrame.pressed(input, was, InputFrame.SPECIAL):
		Tempest.Sound.play("back")
		if take_back(p):
			pass
		elif picked[p]:
			picked[p] = false
			Sfx.ui("chip_lift")
		else:
			back.emit()
	_show()


## The way an input's stick is pushed, one step's worth: its larger axis.
static func _pushed(input: int) -> Vector2i:
	var x: int = InputFrame.stick_x(input)
	var y: int = InputFrame.stick_y(input)
	if maxi(absi(x), absi(y)) <= PUSH:
		return Vector2i.ZERO
	return Vector2i(signi(x), 0) if absi(x) >= absi(y) else Vector2i(0, signi(y))


## The d-pad direction player p holds: _input takes its press, this its repeat.
func _dpad(p: int) -> Vector2i:
	for device: int in (InputReader.seats if online else InputReader.seats.slice(p, p + 1)):
		for b: int in StageSelect.PAD_MOVES:
			if device >= 0 and Input.is_joy_button_pressed(device, b as JoyButton):
				return StageSelect.PAD_MOVES[b]
	return Vector2i.ZERO


## A direction held on steps again and again (Menu.Held.WAIT).
func _repeat(p: int, d: Vector2i) -> void:
	_held_for[p] = _held_for[p] + 1 if d == _held[p] and d != Vector2i.ZERO else 0
	_held[p] = d
	if _held_for[p] >= Menu.Held.WAIT.x and (_held_for[p] - Menu.Held.WAIT.x) % Menu.Held.WAIT.y == 0:
		_nudge(p, d)


## One step of player p's stick, d-pad or keys: the CPU he edits (his fighter, his level), else his own chip in the hand
## (a tile), or down (his colour, his name).
func _nudge(p: int, d: Vector2i) -> void:
	var c: int = _focus[p]
	if c >= 0 and c < _cpu.size() and _cpu[c]:
		if d.x != 0:
			move(c, d.x)
			if _ids[cursor[c]] == RANDOM:
				move(c, d.x)
		else:
			levels[c] = clampi(levels[c] - d.y, 1, 9)  # up raises it
			Tempest.Sound.play("move")
	elif not picked[p]:
		step(p, d.x, d.y)
	elif d.x != 0:
		step_colour(p, d.x)
	else:
		PlayerNames.cycle(p, d.y)
		_last[p] = _device(p)  # his own controls from here on: the key still held is no fresh press in them


## Player p's held chip goes to `at`: the tile under it is his fighter, if it is one he can play.
func hold(p: int, at: Vector2) -> void:
	_free[p] = at
	_glide[p] = false
	var s := _slot_at(at)
	if s != _at[p] and s >= 0:
		Tempest.Sound.play("move")
	_at[p] = s
	if _id_at(s) >= 0:
		cursor[p] = _id_at(s)


## A snapping chip steps one tile: along its row and round its end, between the two rows, and in the lower one over Random in the middle.
func step(p: int, dx: int, dy: int) -> void:
	var s: int = _at[p] if _at[p] >= 0 else _slot_of(cursor[p])
	if s == RANDOM_SLOT:
		s = (COLS if dx != 0 else 0) + COLS / 2 - int(dx <= 0)
	else:
		var col: int = s % COLS
		if s / COLS == 1 and dx != 0 and mini(col, col + dx) == COLS / 2 - 1 and maxi(col, col + dx) == COLS / 2:
			s = RANDOM_SLOT
		else:
			s = posmod(s / COLS + dy, 2) * COLS + posmod(col + dx, COLS)
	hold(p, _slot(s).get_center())
	_glide[p] = true  # a whole tile: the gold frame moves at once, the chip glides after it


## Player p's chip drops where it is: on a fighter (or Random) it picks him; on one not in the game yet, or a block, it will not go down.
func drop(p: int) -> bool:
	if _id_at(_at[p]) >= 0:
		Packs.want(_ids[_id_at(_at[p])])  # one still downloading is fetched next
	if _id_at(_at[p]) < 0 or Packs.missing(_ids[_id_at(_at[p])]):  # or still downloading (view/packs.gd)
		_refused[p] = _t
		if Sfx.UI_SOUNDS:
			Sfx.ui("chip_blocked")  # it will not go down there
		else:
			Tempest.Sound.play("back")
		picked[p] = line > 0 and lines[p].size() == line  # his line stays as it was
		return false
	cursor[p] = _id_at(_at[p])
	if line > 0:
		if lines[p].size() >= line:
			lines[p].remove_at(line - 1)  # a click on another face with the line full: the last one is he
		lines[p].append(_ids[cursor[p]])
		_dropped[p] = _t
	picked[p] = line == 0 or lines[p].size() == line
	_settle(p)
	_picked_at[p] = _t  # his fighter answers the pick (view/poses.gd)
	Sfx.ui("chip_drop")
	if _ids[cursor[p]] != RANDOM:  # Random keeps its secret
		Moments.play("pick_" + _ids[cursor[p]])
	Tempest.Sound.play("click")
	return true


## True if another seat whose chip is down on seat p's fighter holds colour `c`. A CPU's colour holds nothing
## against a person: he takes it, and the CPU moves to a free one (_show).
func _colour_held(p: int, c: int) -> bool:
	for q in _cpu.size():
		if q != p and (picked[q] or not lines[q].is_empty()) and (_cpu[p] or not _cpu[q]) and _meets(p, q) and alts[q] == c:
			return true
	return false


## Whether seats p and q may wear the same clothes: one fighter, or in a line-up match one anywhere in both lines, for which Random counts.
func _meets(p: int, q: int) -> bool:
	if line == 0:
		return cursor[q] == cursor[p]
	var mine: PackedStringArray = lines[p] + PackedStringArray([_ids[cursor[p]]])
	return RANDOM in mine or RANDOM in lines[q] or Array(mine).any(func(id: String) -> bool: return id in lines[q])


static func _main() -> Variant:
	if _game == null:
		_game = load("res://view/main.gd")
	return _game


## How many colours the fighter under seat p's chip has: with more than four players one for each of them.
func _colours(p: int) -> int:
	return (_main().alt_count(_ids[cursor[p]]) if line == 0 or _ids[cursor[p]] != RANDOM else 8) if _cpu.size() <= 4 else _main().MAX_PLAYERS


## Seat p's colour is one nobody else on his fighter holds: his own if it is free, else the first free. Random has
## none until the confirm deals the fighters out.
func _settle(p: int) -> void:
	if _ids[cursor[p]] == RANDOM and line == 0:
		alts[p] = -1
	else:
		if not _cpu[p]:
			alts[p] = Profile.colour(Profile.name_of(p), _ids[cursor[p]], alts[p])  # the one he wears with this fighter
		alts[p] = _free_colour(p)


func _free_colour(p: int) -> int:
	if alts[p] >= 0 and alts[p] < _colours(p) and not _colour_held(p, alts[p]):
		return alts[p]
	for c in _colours(p):
		if not _colour_held(p, c):
			return c
	return alts[p]


## Left or right on a dropped chip: his fighter's next colour that is free.
func step_colour(p: int, d: int) -> void:
	if alts[p] < 0:
		return
	for k in range(1, _colours(p)):
		var c: int = posmod(alts[p] + d * k, _colours(p))
		if not _colour_held(p, c):
			alts[p] = c
			if not _cpu[p]:
				Profile.keep_colour(Profile.name_of(p), _ids[cursor[p]], c)
			_bursts.add("colour", _feet(p) - Vector2(0, 50), colours[p])
			Tempest.Sound.play("move")
			return


## The next fighter for seat p (a CPU's, by the stick or a click): his chip goes with it.
func move(p: int, dx: int) -> void:
	cursor[p] = posmod(cursor[p] + dx, _ids.size())
	if line > 0 and _cpu[p] and lines[p].size() == line:
		lines[p][line - 1] = _ids[cursor[p]]
	_at[p] = _slot_of(cursor[p])
	_free[p] = _slot(_at[p]).get_center()
	Tempest.Sound.play("move")
	_show()


## The buttons a person works the CPU seats with, his own chip in the hand or down: Shield goes to the next CPU seat,
## and past the last one back to his chip; Grab adds a CPU, his to edit at once. On the last CPU seat Grab takes it away
## (can_remove); on any, Attack gives it its next colour, Special lets go; the directions are _nudge's. True when a button was used.
func _edit_cpu(p: int, input: int, was: int) -> bool:
	if _focus[p] >= 0 and (_focus[p] >= _cpu.size() or not _cpu[_focus[p]]):
		_focus[p] = -1  # the seat is gone, or a person's now
	if online or together:
		return false
	var c: int = _focus[p]
	if InputFrame.pressed(input, was, InputFrame.GRAB):
		if c >= 0 and can_remove(c):
			_focus[p] = -1
			remove_cpu()
		elif _cpu.size() < room:
			add_cpu()
			_cpu_added = p
		return true
	if InputFrame.pressed(input, was, InputFrame.SHIELD):
		_focus[p] = _cpu.find(true, c + 1)
		Tempest.Sound.play("move" if _focus[p] >= 0 else "back")
		return true
	if c >= 0 and InputFrame.pressed(input, was, InputFrame.SPECIAL):
		_focus[p] = -1
		Tempest.Sound.play("back")
		return true
	if c >= 0 and InputFrame.pressed(input, was, InputFrame.ATTACK):
		step_colour(c, 1)
		return true
	return false


## A CPU in the first empty seat (offline, up to what the game holds).
func add_cpu() -> void:
	if online or together or _cpu.size() >= room:
		return
	Tempest.Sound.play("click")
	seats.emit(_cpu.size() + 1)


## True if seat p can go: the last seat, a CPU, with more than two seats.
func can_remove(p: int) -> bool:
	return not online and not together and p == _cpu.size() - 1 and p >= MIN_SEATS and _cpu[p]


## The last seat goes, if it is a CPU.
func remove_cpu() -> void:
	if not can_remove(_cpu.size() - 1):
		return
	Tempest.Sound.play("back")
	seats.emit(_cpu.size() - 1)


func all_ready() -> bool:
	for p in _cpu.size():
		if not picked[p]:
			return false
	return true


## Player p's chip is the last one in the hand, over the fighter he had, and nobody changed anything since the paused fight:
## his press puts it down and goes on at once, else the first one seemed to do nothing.
func _goes_on(p: int) -> bool:
	return again and line == 0 and _cpu.size() == _start.size() and p < _cpu.size() and not _cpu[p] and not picked[p] and _id_at(_at[p]) == _start[p] \
			and range(_cpu.size()).all(func(q: int) -> bool: return cursor[q] == _start[q] and (q == p or picked[q]))


## Player p presses to put his chip down.
func _put(p: int) -> void:
	if _goes_on(p):
		go_on(p)
	else:
		drop(p)


## Player p, his chip down, wants to go on: a pad's player does not wait for a keyboard nobody is at; anybody else still
## to pick is asked to.
func go_on(p: int) -> void:
	if _goes_on(p):
		drop(p)
	if InputReader.has_pad(p) and _only_idle():
		_free_idle()
	if all_ready():
		confirm()
	else:
		ask()


## The seats that hold everybody up react: the chip shakes its head, the words stand over the fighter.
func ask() -> void:
	for q in _cpu.size():
		if not picked[q]:
			_asked[q] = _t
			_refused[q] = _t
	if Sfx.UI_SOUNDS:
		Sfx.ui("chip_blocked")
	else:
		Tempest.Sound.play("back")


## True if seat q waits for a person at a keyboard who gave no sign on this screen.
func _idle(q: int) -> bool:
	return q < Bindings.KEYBOARDS and not online and not _cpu[q] and not InputReader.has_pad(q) and not _played[q] \
			and (q > 0 or _t - _moused >= MOUSE_RESTS)


func _only_idle() -> bool:
	return range(_cpu.size()).all(func(q: int) -> bool: return picked[q] or _idle(q))


## Nobody is at the keyboards still to pick: seat 2 is the CPU's, and seat 1, always a person's, the last pad's.
func _free_idle() -> void:
	for q in range(mini(_cpu.size(), Bindings.KEYBOARDS) - 1, -1, -1):
		if picked[q]:
			continue
		var from: int = q
		if q == 0:
			from = range(own).filter(InputReader.has_pad).max()
			InputReader.move(from, 0)
			cursor[0] = cursor[from]
			_at[0] = _at[from]
			_free[0] = _free[from]
			_last[0] = _last[from]
			_focus[0] = -1
			picked[0] = true
			lines[0] = lines[from]
			alts[0] = alts[from]
			alts[from] = -1
		seat_freed.emit(from)
		_refresh()
		if can_remove(from):
			seats.emit(from)  # it was there for his pad only
			_refresh()
		elif from < own and not _cpu[from] and not (together and picked[from]):
			drop(from)  # the CPU is off (F6): this one stands still, and needs a fighter all the same


## Every player's fighter, Random settled now: the same names for the sim and the view.
func confirm() -> void:
	Tempest.Sound.play("click")
	var out := PackedStringArray()
	for p in _cpu.size():
		for k in lines[p].size():
			if lines[p][k] == RANDOM:
				lines[p][k] = _ids[_any()]
		var id: String = lines[p][0] if line > 0 and not lines[p].is_empty() else _ids[cursor[p]]
		out.append(id if id != RANDOM else _ids[_any()])
	for p in range(out.size(), alts.size()):
		alts[p] = -1  # an empty seat has none
	for p in out.size():  # Random's fighter is known now: he takes the first colour free on it
		var free: Array = range(_main().alt_count(out[p]) if _cpu.size() <= 4 else _main().MAX_PLAYERS).filter(func(c: int) -> bool:
			return not range(out.size()).any(func(q: int) -> bool: return q != p and out[q] == out[p] and alts[q] == c))
		if alts[p] < 0 and not free.is_empty():
			alts[p] = free[0]
	PlayerNames.save_file()
	_ribbon.light()  # it alone goes on over the next screen; the fire stays with its camp
	chosen.emit(out)


## Types player p's name in a box over his card: Enter keeps it, Esc or a click elsewhere drops it. With `by_pad` he picks
## its letters (Menu.Letters).
func edit_name(p: int, by_pad := false) -> void:
	_close_edit()
	_edit_for = p
	_edit = LineEdit.new()
	_edit.max_length = PlayerNames.MAX
	_edit.text = PlayerNames.list[p]
	_edit.placeholder_text = PlayerNames.shown(p)
	_edit.position = _name_rect(p).position
	_edit.size = _name_rect(p).size
	_edit.self_modulate.a = 0.0  # it only takes the keys: _draw_seat writes its text as the name will stand there
	_edit.text_submitted.connect(func(text: String) -> void:
		PlayerNames.rename(p, text)
		PlayerNames.save_file()
		_last[p] = _device(p)  # as after cycle(): Enter is still held
		_close_edit())
	add_child(_edit)
	if by_pad:
		var letters := Menu.Letters.new(_edit)
		letters.back.connect(_close_edit)
		Menu.over(self, letters)
		return
	_edit.focus_exited.connect(_close_edit.call_deferred)
	_edit.grab_focus()
	_edit.select_all()


func _close_edit() -> void:
	if _edit_for >= 0:
		_last[_edit_for] = _device(_edit_for)  # the button that closed it is no fresh press here
	if _edit != null:
		_edit.queue_free()
	_edit = null
	_edit_for = -1
	_show()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		Menu.saw.call_deferred(event)  # after the click, which is on the foot as it stands now
	else:
		Menu.saw(event)  # the foot's hints follow the device last used
	var key := event as InputEventKey
	if _edit != null:
		if key != null and key.pressed and key.physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_close_edit()
		return  # the name box takes the keys and its own clicks
	if key != null and key.pressed and not key.echo:
		for k in Bindings.KEYBOARDS:
			var code := "key:%d" % key.physical_keycode
			_played[k] = _played[k] or Bindings.device(k, "keys").binds.values().any(func(codes: Array) -> bool: return code in codes)
		if key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER] and all_ready():
			get_viewport().set_input_as_handled()
			confirm()
		elif key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER] and not _cpu.is_empty() and not _cpu[0] and not picked[0]:
			get_viewport().set_input_as_handled()  # keyboard 1's Attack is the mouse, which this screen keeps: Enter picks (audit #31)
			_played[0] = true
			InputReader.keys_used[0] = Engine.get_process_frames()  # somebody is at keyboard 1: a pad pressed beside it is a second person (split())
			if _focus[0] >= 0:
				_focus[0] = -1  # the CPU's seat first: back to his own chip
			else:
				_put(0)
			_show()
		elif key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER] and not _cpu.is_empty():
			get_viewport().set_input_as_handled()
			ask()
		elif key.physical_keycode in ARROWS and not _cpu.is_empty() and not _cpu[0] and (own < 2 or _cpu[1]):
			var d: Vector2i = ARROWS[key.physical_keycode]  # the menu before said "Arrows": they are keyboard 2's, whose seat is the CPU's
			_played[0] = true
			InputReader.keys_used[0] = Engine.get_process_frames()  # as Enter above
			_nudge(0, d)
			_show()
		elif key.physical_keycode == KEY_C and _invites() != "":
			get_viewport().set_input_as_handled()
			invite.emit()
		elif key.physical_keycode == KEY_ESCAPE:
			Tempest.Sound.play("back")
			get_viewport().set_input_as_handled()
			if _focus[0] >= 0:
				_focus[0] = -1
			elif _cpu.is_empty() or not take_back(0):
				back.emit()
		return
	var button := event as InputEventJoypadButton  # not marked handled: main.gd seats a pad on its first press
	if button != null and button.pressed and button.button_index == JOY_BUTTON_START \
			and button.device in InputReader.seats:  # a pad not yet seated is joining, not confirming (audit #30)
		get_viewport().set_input_as_handled()  # else the fight that starts now takes this Start for a pause
		go_on(0 if online else InputReader.seats.find(button.device))
		return
	if button != null and button.pressed and button.button_index == JOY_BUTTON_BACK and button.device in InputReader.seats and _invites() != "":
		get_viewport().set_input_as_handled()
		invite.emit()
		return
	if button != null and button.pressed and button.button_index in StageSelect.PAD_MOVES:  # the d-pad steps, as on the stage select
		var p: int = InputReader.seats.find(button.device)
		if online and p > 0:
			p = 0
		if p >= 0 and p < own and not _cpu[p]:
			_nudge(p, StageSelect.PAD_MOVES[button.button_index])
			_show()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and absf(motion.position.x - SelectScene.HEARTH.x) < 90.0 and motion.position.y > 290.0:
		_scene.hearth.gust(motion.relative.x)
	if motion != null and WALL.has_point(motion.position):  # the mouse carries player 1's chip, or the CPU chip it lifted
		if motion.button_mask & MOUSE_BUTTON_MASK_LEFT and _pressed != Vector2.INF and motion.position.distance_to(_pressed) > DRAG and not _dragged:
			_dragged = true
			if _mouse_cpu < 0 and not _cpu.is_empty() and not _cpu[0] and _down:
				if line > 0:
					lines[0].remove_at(lines[0].size() - 1)
				picked[0] = false  # the chip that went down with the press comes along
				Sfx.ui("chip_lift")
		if _mouse_cpu >= 0 and _mouse_cpu < _cpu.size() and _cpu[_mouse_cpu]:
			_free[_mouse_cpu] = motion.position
			_at[_mouse_cpu] = _slot_at(motion.position)
		elif not _cpu.is_empty() and not _cpu[0] and not picked[0]:
			hold(0, motion.position)
			_moused = _t
		return
	var click := event as InputEventMouseButton
	if click != null and not click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		if _dragged and _mouse_cpu >= 0:
			_put_cpu(_slot_at(click.position))
		elif _dragged and not _cpu.is_empty() and not _cpu[0] and not picked[0] and _slot_at(click.position) >= 0:
			hold(0, click.position)
			drop(0)
			_show()
		_pressed = Vector2.INF
		_dragged = false
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		if _foot_rect("back").has_point(click.position):
			Tempest.Sound.play("back")
			if _cpu.is_empty() or _cpu[0] or not take_back(0):
				back.emit()
			return
		if all_ready() and BANNER.has_point(click.position):  # before the ribbon is across too
			confirm()
			return
		var s := _slot_at(click.position)
		if _mouse_cpu >= 0:  # the lifted CPU chip drops on a fighter, or goes back where it was
			_put_cpu(s)
			return
		var picking: bool = not _cpu.is_empty() and not _cpu[0] and not picked[0]
		for p in _cpu.size():  # a click on a CPU's chip lifts it, but player 1's own pick comes first: the chip sits on the bust
			if _cpu[p] and not picking and (_coins[p] + HAND * clampf(_high[p] / HIGH, 0.0, 1.0)).distance_to(click.position) < COIN / 2.0:
				_pressed = click.position
				_mouse_cpu = p
				_down = false
				_free[p] = click.position
				Tempest.Sound.play("click")
				_show()
				return
		if s >= 0 and not _cpu.is_empty() and not _cpu[0]:
			_pressed = click.position
			picked[0] = false
			hold(0, click.position)
			_down = drop(0)
		if _open() and _foot_rect("join").has_point(click.position):
			add_cpu()
			return
		if _invites() != "" and _foot_rect(_invites()).has_point(click.position):
			invite.emit()
			return
		if can_remove(_cpu.size() - 1) and _remove_rect(_cpu.size() - 1).has_point(click.position):
			remove_cpu()
			return
		for p in own:
			if not _cpu[p] and _name_rect(p).has_point(click.position):
				edit_name(p)
				return
			if p > 0 and _chip(p).has_point(click.position):
				if _cpu[p] and p >= Bindings.KEYBOARDS and not InputReader.has_pad(p):
					_no_pad[p] = _t  # no keyboard or pad to pick with: say so, keep the CPU
				else:
					seat_toggled.emit(p)
				return
			if _cpu[p] and _level_rect(p).has_point(click.position):
				levels[p] = levels[p] % 9 + 1
				return
			if _cpu[p] and _card(p).has_point(click.position):
				move(p, 1)
				if _ids[cursor[p]] == RANDOM:
					move(p, 1)  # a CPU's seat cycles the fighters
				return
			if p == 0 and picked[0] and not _cpu[0] and _card(0).has_point(click.position):
				step_colour(0, 1)  # a finger has no left and right
		_show()


## The CPU's chip the mouse holds drops on slot s, or goes back where it was.
func _put_cpu(s: int) -> void:
	var held := _mouse_cpu
	_mouse_cpu = -1
	if held < _cpu.size() and _id_at(s) >= 0 and _ids[_id_at(s)] != RANDOM:
		cursor[held] = _id_at(s)
		if line > 0:  # he comes last, and the first one goes
			lines[held].append(_ids[cursor[held]])
			lines[held].remove_at(0)
		_dropped[held] = _t
		Tempest.Sound.play("click")
	_at[held] = _slot_of(cursor[held])
	_show()


## A fighter at random, as a place in _ids: one whose files are here (view/packs.gd), unless none is yet.
func _any() -> int:
	var here: Array = range(_ids.size() - 1).filter(func(k: int) -> bool: return not Packs.missing(_ids[k]))
	return here.pick_random() if not here.is_empty() else randi() % (_ids.size() - 1)


func _show() -> void:
	for p in room:
		var want: String = _ids[cursor[p]] if p < _cpu.size() and _ids[cursor[p]] != RANDOM else ""
		var gone: bool = p < _cpu.size() and _soon(p) == "SOON"  # nobody to sit there yet: the last man stays, in the dark
		if gone and want == "":  # he came by the ?, whose seat is empty
			want = _sat[p]
		if Packs.missing(want):
			if _cpu[p] and Array(_ids).any(func(id: String) -> bool: return id != RANDOM and not Packs.missing(id)):  # a packed array has no any()
				cursor[p] = _any()  # a CPU does not wait: he plays one who is here
				want = _ids[cursor[p]]
			else:
				Packs.want(want)  # the one a player points at is fetched next
				if not Seated.has(want, _side(p)):
					want = ""  # nobody stands in his place: his tile says he is loading
		var sits: bool = Seated.has(want, _side(p))
		if _previews[p] != null and (want == "" or _previews[p].warrior != want):
			_previews[p].queue_free()
			_previews[p] = null
		if p < _cpu.size() and _cpu[p]:
			_settle(p)  # a CPU's fighter may have changed under him, or a person's chip came down on it
		if want != "" and _previews[p] == null:
			_worn[p] = -2
			_previews[p] = FramePlayer.new(want, sits)
			_figures.add_child(_previews[p])
			_lights[p] = ""
		if want != _seen[p]:  # another man in the seat
			_swapped[p] = _t
			if want != "" and _seen[p] == "" and _t > 0:  # the seat's first: dust at his feet
				play("gate_dust", _feet(p) + Vector2(0, 2), -1, true)
			_seen[p] = want
			_sat[p] = want if want != "" else _sat[p]
		if _previews[p] != null:
			_previews[p].scale = Vector2(2, 2) if sits else Vector2(1.7 if _side(p) <= 0.0 else -1.7, 1.7) * _size(p)  # who has no seated picture yet stands before his seat
			_previews[p].position = _feet(p)
			var by := "%s %s %d" % [sits, _spot(p), Lighting.level()]
			if by != _lights[p]:  # his place in the ring or the setting is another
				_lights[p] = by
				_worn[p] = -2  # the light's material swaps his colours too
				_previews[p].set_light(Seated.light(_spot(p), _size(p)) if sits else LIGHT)
			var wear: int = alts[p] if picked[p] or _cpu[p] else _free_colour(p)  # in the hand he wears what he will be put down in
			if wear != _worn[p]:
				_worn[p] = wear
				var look: Dictionary = _main().alt_look(want, wear)
				if sits and look.has("cloth"):
					look.base = PackedVector3Array((Seated.BASE.get(want, _main().ALTS[want].base) as Array).map(_main()._rgb))
					look.to = PackedVector3Array(Array(look.to).map(func(to: Vector3) -> Vector3: return _main()._rgb(Seated.GOLD) if to == _main()._rgb(_main().DYES.gold) else to))
				_previews[p].set_alt(look)
			var since: int = _t - _picked_at[p] if picked[p] and _picked_at[p] >= 0 else -1
			if not Seated.play(_previews[p], _side(p), SelectScene.cut(p, _cpu.size()), maxi(since, 99) if _cpu[p] and _is_down(p) else since, _t - _swapped[p]):
				Poses.answer(_previews[p], since, _t)
			_previews[p].modulate = (Color(0.17, 0.2, 0.25) if gone else Color(0.84, 0.84, 0.87)).lerp(Color.WHITE, 0.0 if gone else clampf(_lit[p] + 0.6 * maxf(_scene.hearth.surge(), 0.0), 0.0, 1.0)) * Color(1, 1, 1, _scene.here[p])  # in the dusk until his chip is down
			if sits:
				Seated.shine(_previews[p].body.material as ShaderMaterial, _scene.hearth.fire() * (0.85 + 0.25 * _lit[p]))
		_scene.cast(p, _previews[p] if sits else null)
	_say_names()
	_canvas.queue_redraw()
	_faces.queue_redraw()
	_holders.queue_redraw()
	_cloth.queue_redraw()
	_top.queue_redraw()


## Slot n: a place in _grid, five on each side of the open sky; RANDOM_SLOT the medallion between them.
func _slot(n: int) -> Rect2:
	if n == RANDOM_SLOT:
		return Rect2(Vector2(SelectScene.MIDDLE - SLOT.x / 2.0, GRID_AT.y + SLOT.y), SLOT)
	var col: int = n % COLS
	return Rect2(GRID_AT + Vector2(col * SLOT.x + (SelectScene.SKY if col >= COLS / 2 else 0.0), n / COLS * SLOT.y), SLOT)


## Fighter k's tile (k an index into _ids).
func _tile(k: int) -> Rect2:
	return _slot(_slot_of(k))


func _slot_of(k: int) -> int:
	return RANDOM_SLOT if _ids[k] == RANDOM else _grid.find(_ids[k])


## The slot at a point, -1 between or off the tiles.
func _slot_at(at: Vector2) -> int:
	for n in RANDOM_SLOT + 1:
		if _slot(n).has_point(at):
			return n
	return -1


## The fighter (an index into _ids) on slot s, -1 if nobody can be picked there.
func _id_at(s: int) -> int:
	if s == RANDOM_SLOT:
		return _ids.size() - 1
	return _ids.find(_grid[s]) if s >= 0 and _grid[s] != "" else -1


## Where player p's chip belongs: in his hand while he chooses, across his face's chest once it is down.
func _coin_at(p: int) -> Vector2:
	var cpu: bool = p < _cpu.size() and _cpu[p]
	if (not cpu and not picked[p]) or p == _mouse_cpu:
		return _free[p]
	var i := 0  # his place among the chips down on this face
	var n := 0  # all of them: they fan out from its middle
	for q in _cpu.size():
		if cursor[q] == cursor[p] and (picked[q] or _cpu[q]) and q != _mouse_cpu:
			i += int(q < p)
			n += 1
	var r := _tile(cursor[p])
	var row: int = mini(n, 4) if n <= 4 else ceili(n / 2.0)  # four side by side, their numbers clear of each other; more in two rows
	var apart: float = minf(COIN - 4.0, 60.0 / maxi(row - 1, 1))
	var side: float = 0.0 if _ids[cursor[p]] == RANDOM or row > 1 else 23.0  # one lies beside his chin, more across his chest
	var y: float = r.get_center().y + 16.0 if _ids[cursor[p]] == RANDOM else r.position.y + DOCK_Y
	return Vector2(roundf(r.get_center().x + side + (i % maxi(row, 1) - (row - 1) / 2.0) * apart), y - i / maxi(row, 1) * 26.0)


## True while one more can join.
func _open() -> bool:
	return not online and not together and _cpu.size() < room


## How large seat p's fighter is, 1 the nearest of up to four: smaller farther back and as more join (his picture is packed at each size).
func _size(p: int) -> float:
	return SelectScene.SIZE[SelectScene.cut(p, _cpu.size())]


func _seat_w() -> float:
	return SelectScene.SEAT_W[SelectScene.ring(_cpu.size())]


## Which side of the fire seat p is on: -1 left, 1 right, 0 behind it. They take turns, so nobody ever has to cross it.
func _side(p: int) -> float:
	if SelectScene.behind(p, _cpu.size()):
		return 0.0
	return -1.0 if p % 2 == 0 else 1.0


## Where seat p's fighter belongs in the ring.
func _spot(p: int) -> Vector2:
	return SelectScene.seat(p, _cpu.size())


## Seat p's share of the ground, as wide as his words may be.
func _card(p: int) -> Rect2:
	return Rect2(_words_x(p) - _seat_w() / 2.0, SEAT_Y, _seat_w(), SEAT_H)


## Where seat p's fighter has his feet.
func _feet(p: int) -> Vector2:
	return _place[p].round()


## The middle of the words under him.
func _words_x(p: int) -> float:
	return _feet(p).x + SelectScene.aside(p, _cpu.size())


## Where seat p's fighter's name stands, under his feet.
func _plaque(p: int) -> Rect2:
	var size := Vector2(minf(_seat_w() - 4.0, 2.0 * (absf(_words_x(p) - SelectScene.MIDDLE) - (SelectScene.MIDDLE - SelectScene.PIT_LEFT if _side(p) != 0.0 else BESIDE))), 20)
	return Rect2(Vector2(_words_x(p) - size.x / 2.0, _feet(p).y + (2.0 if line > 0 else 6.0)), size)


## The one small line under the name: [where it starts, how wide P1 or CPU is, how wide what follows is, in the SMALL letters].
func _row(p: int) -> Array:
	var tag: String = _tag(p)
	var said: String = _says(p)[0]
	var more: float = PixelLetters.wide(said) if said != "" else 0.0
	if _writes(p) != "":
		more = MapScreen.hints_width([[_writes(p), "name"]])
	var small: bool = _cpu.size() > 4 or line > 0 or PixelLetters.wide(tag) + 8.0 + more > _seat_w() - 4.0
	var first: float = PixelLetters.wide(tag) * (SMALL if small else 1.0)
	more = PixelLetters.wide(said) * SMALL if small else more
	return [roundf(_words_x(p) - (first + (8.0 + more if more > 0.0 else 0.0)) / 2.0), first, more, small]


## The middle of that line; with the heads of his line-up under it, it is nearer to the name.
func _tag_y(p: int) -> float:
	return _feet(p).y + (26.0 if line > 0 else 37.0)


## Seat p's heads: [the first one's left top, how far apart, whether they are the large ones]. Small where five would
## reach the next seat's or the fire's stones.
func _heads(p: int) -> Array:
	var wide: float = minf(2.0 * (absf(_words_x(p) - SelectScene.MIDDLE) - (SelectScene.MIDDLE - SelectScene.PIT_LEFT)), 230.0 if _cpu.size() < 4 else 160.0)
	var large: bool = line * 44.0 <= wide
	var step: float = 44.0 if large else 30.0
	return [Vector2(roundf(_words_x(p) - (line * step - (step - 28.0 if not large else -7.0)) / 2.0), _feet(p).y + 32.0), step, large]


## Seat p's line so far, in order, the number beside each head; the place to fill is bright, those after it dim.
func _draw_line(p: int) -> void:
	var how := _heads(p)
	var size: Vector2 = LineRow.LARGE if how[2] else LineRow.SIZE
	for k in line:
		var at: Vector2 = how[0] + Vector2(k * how[1], 0)
		var on := Color(1, 1, 1, _scene.here[p])
		var number: Vector2 = at + (Vector2(-5, size.y - 9.0) if how[2] else Vector2(size.x / 2.0 - 2.0, size.y + 1.0))
		if k < lines[p].size():
			if lines[p][k] == RANDOM:
				_carve(_top, at + size / 2.0, "?", 24 if how[2] else 18, Color(Color("e3d3a0"), on.a), CloseView.UNDER)
			else:
				LineRow.head(_top, at, lines[p][k], false, on, how[2])
			Tempest.pixels(_top, number + Vector2(2, 3), str(k + 1), Color(Tempest.CREAM, on.a), Color("120a0c"), 1)
		else:
			PixelLetters.say(_top, at.x + size.x / 2.0 - PixelLetters.wide(str(k + 1)) / 2.0, at.y + size.y / 2.0, str(k + 1), Color(Tempest.CREAM if k == lines[p].size() else CloseView.QUIET, on.a * (1.0 if k == lines[p].size() else 0.45)))


## Seat p's small X, after its CPU's level: a click takes the seat away.
func _remove_rect(p: int) -> Rect2:
	if _cpu.size() > 4 and _side(p) < 0.0:  # on the outer side: the next one's words are near
		return Rect2(_chip(p).position.x - 23.0, _tag_y(p) - 10.0, 22, 20)
	return Rect2(_level_rect(p).end.x + 1.0, _tag_y(p) - 10.0, 22, 20)


## Seat p's CPU level, under his fighter's name: a click steps it.
func _level_rect(p: int) -> Rect2:
	return Rect2(_chip(p).end.x, _tag_y(p) - 10.0, maxf(_row(p)[2], 20.0) + 8.0, 20)


## Seat p's P1 or CPU, before it: a click switches the seat between CPU and person.
func _chip(p: int) -> Rect2:
	var row := _row(p)
	return Rect2(row[0] - 6.0, _tag_y(p) - 10.0, row[1] + 10.0, 20)


## A person's own name, beside his P1: a click there types it.
func _name_rect(p: int) -> Rect2:
	var from: float = _chip(p).end.x
	return Rect2(from, _tag_y(p) - 10.0, minf(126.0, _card(p).end.x - from), 20)


## The name players see for a fighter's id.
static func shown(id: String) -> String:
	return NAMES.get(id, id.capitalize())


func _name(k: int) -> String:
	return shown(_ids[k])


## On the stones, under the fighters.
func _draw_screen() -> void:
	for p in _cpu.size():
		if _ids[cursor[p]] == RANDOM and _soon(p) == "":
			_carve(_canvas, _feet(p) - Vector2(0, 66) * _size(p), "?", int(96 * _size(p)), CloseView.RAMPS.metal[2] if picked[p] else CloseView.QUIET, CloseView.UNDER)
	_draw_plays(_canvas, true)


## True for a slot right of the open sky.
static func _right(n: int) -> bool:
	return n % COLS >= COLS / 2


## px the foot of banner k is aside now: the wind, in whole dots, and a chip that landed on it.
func _wind(k: int) -> float:
	return 0.0 if Transition.reduced else roundf(_swing[k] + 1.3 * sin(_t * 0.017 + k * 2.1) + 0.6 * sin(_t * 0.041 + k))


## How far a point at height y goes with its side's banner.
func _lean(n: int, y: float) -> float:
	if n == RANDOM_SLOT or not _tex.has("hold_left"):
		return 0.0
	var k := int(_right(n))
	return roundf(_wind(k) * (y - SelectScene.place(HOLDERS[k]).y) / _tex[HOLDERS[k]].get_height())


func _draw_holders() -> void:
	for k in 2 if _tex.has("hold_left") else 0:
		var t: Texture2D = _tex[HOLDERS[k]]
		var size := Vector2(t.get_size())
		var wind := _wind(k)
		var at := SelectScene.place(HOLDERS[k])
		var dark := Color(0, 0.02, 0.03, 0.42)  # its shadow, where it shows: under the foot and at the side
		_holders.draw_texture_rect_region(t, Rect2(at + Vector2(5 + wind, size.y - 31), Vector2(size.x, 40)), Rect2(0, size.y - 40, size.x, 40), dark)
		_holders.draw_texture_rect_region(t, Rect2(at + Vector2(size.x - 19 + roundf(wind / 2.0), 9), Vector2(24, size.y - 40)), Rect2(size.x - 24, 0, 24, size.y - 40), dark)
		const ROWS := 11
		var high: float = size.y / ROWS
		var fire: float = _scene.hearth.fire()
		for j in ROWS:  # its rows go aside by whole dots, none at the pole, most at the foot; the fire's light flickers up it
			var part := Rect2(0, roundf(j * high), size.x, roundf((j + 1) * high) - roundf(j * high))
			var warm: float = 0.42 * fire * pow((j + 1.0) / ROWS, 2.0)
			_holders.draw_texture_rect_region(t, Rect2(at + Vector2(roundf(wind * (j + 0.5) / ROWS), part.position.y), part.size), part, Color(0.84 + 1.3 * warm, 0.88 + 0.7 * warm, 0.97 + 0.15 * warm))
	if _tex.has("hold_ropes"):
		_holders.draw_texture(_tex.hold_ropes, SelectScene.place("hold_ropes"))
	if _tex.has("hold_title"):
		var warm: float = 0.12 * _scene.hearth.fire()
		_holders.draw_texture(_tex.get("hold_title_%d" % line, _tex.hold_title), SelectScene.place("hold_title"), Color(0.84 + 1.3 * warm, 0.88 + 0.7 * warm, 0.97 + 0.15 * warm))


func _draw_cloth() -> void:
	for n in RANDOM_SLOT:
		var at := _slot(n).get_center()
		var much: float = maxf(0.60 * _gold[n], 0.34 * _warm[n])
		MenuFx.glow(_cloth, at + Vector2(_lean(n, at.y), 2), Vector2(96, 104), Color("e8964a"), much)
		var on: float = maxf(_gold[n], 0.45 * _warm[n])
		if on > 0.02:
			var line := PackedVector2Array()
			for v: Array in SelectScene.thread(n):  # it hangs with the cloth
				line.append(Vector2(v[0] + _lean(n, v[1]), v[1]))
			line.resize(ceili(line.size() * clampf(on * 1.3, 0.0, 1.0)))  # the light runs along it
			if line.size() > 1:
				for way: Array in [[Vector2(0, 1), Color("a4682a")], [Vector2.ZERO, Color("f0c05c")]]:
					_cloth.draw_polyline(Transform2D(0.0, way[0]) * line, Color(way[1], on), 1.0)


## The roster: each face with the light on it.
func _draw_faces() -> void:
	for n in RANDOM_SLOT + 1:
		var id: String = RANDOM if n == RANDOM_SLOT else _grid[n]
		var art: Texture2D = _tex.medallion if id == RANDOM else _tex.get("face_" + id)
		if art == null:
			continue
		var size := Vector2(54, 54) if id == RANDOM else Vector2(art.get_size())
		var at := _slot(n).get_center() - size / 2.0 if id == RANDOM else SelectScene.place("face_" + id)
		var far: float = 0.0 if Transition.reduced else 0.03 * sin(_t * 0.11 + n * 1.3)  # the fires' flicker, a breath apart
		var near: float = clampf(_warm[n] + 0.10 + far + 0.10 * maxf(_scene.hearth.surge(), 0.0), 0.0, 1.0)
		var come: float = 1.0 + roundf(_in[n] * (COMING - 1)) if _in[n] < 1.0 else 0.0
		_faces.draw_texture_rect_region(art, Rect2(at + Vector2(_lean(n, at.y + size.y / 2.0), roundf(_dip[n] - 3.0 * _warm[n])), size), Rect2(Vector2(come * art.get_width(), 0), art.get_size()), Color(_hue[n], near) if _id_at(n) >= 0 else Color(0, 0, 0, 0), false, false)


## The light over the fighters: a little of his colour at each one's feet, the hands' on the faces, a landing's ring and sparks.
func _draw_near() -> void:
	for n in _warm.size():
		MenuFx.glow(_scene.near, _slot(n).position + Vector2(SLOT.x / 2.0, _slot(n).size.y / 2.0 + 6.0), Vector2(120, 116), _hue[n], (0.12 if _id_at(n) >= 0 else 0.06) * _warm[n])
	for p in _cpu.size():
		var ink := Color(_light(p), 1.0)
		var since: int = _t - _dropped[p]
		var bloom: float = clampf(1.0 - since / 26.0, 0.0, 1.0) if picked[p] else 0.0
		var much: float = (0.04 + 0.12 * _lit[p] + 0.35 * bloom) * (0.75 + 0.25 * _scene.hearth.fire())  # little: it lay on the ground like fog and lifted him off it
		var k: float = _size(p)
		much *= _scene.here[p]
		MenuFx.glow(_scene.near, _feet(p) + Vector2(0, 2), Vector2(230 + 60 * bloom, 46) * k, ink, much)
		MenuFx.glow(_scene.near, _feet(p) - Vector2(0, 60) * k, Vector2(210, 250) * k, ink, 0.02 * _lit[p] + 0.14 * bloom)
		if picked[p]:  # the fire's light on the name that is chosen, as on the menus' line
			MenuFx.glow(_scene.near, _plaque(p).get_center(), Vector2(_plaque(p).size.x + 50.0, 40), MenuFx.EMBER, 0.22 * _scene.here[p])
		var age: int = _t - _swapped[p]
		var u: float = Seated.breath(p, _t)
		if u >= 0.0 and age > Seated.SETTLE and not Transition.reduced and _previews[p] != null and Seated.has(_previews[p].warrior, _side(p)):
			var mouth: Vector2 = _previews[p].position + Seated.mouth(_previews[p].warrior, _side(p), picked[p]) * k
			for q in 3:  # his breath in the cold: small and clear, then wide and thin, off with the wind
				var on: float = clampf(u * 1.3 - q * 0.12, 0.0, 1.0)
				MenuFx.glow(_scene.near, mouth + Vector2(4.0 + (34.0 + 5.0 * q + 26.0 * _scene._blow) * on, 5.0 - 17.0 * on) * k, Vector2(12, 9).lerp(Vector2(40, 28), on) * k, Color(0.72, 0.84, 0.95), 0.42 * sin(PI * pow(on, 0.8)) * _scene.here[p])
		if age < 8 and not Transition.reduced:
			for q in 6:  # a few sparks as another man sits down
				var fly := Vector2(((q * 37) % 70 - 35) * k - _side(p) * 14.0, -20.0 - (q * 29) % 90 * k) + Vector2(_side(p) * 2.0, -2.2) * age
				MenuFx.speck(_scene.near, _feet(p) + fly.round(), Color(MenuFx.PALE, 1.0 - age / 8.0))
	var rise: float = (_t - _ready_burst) / 100.0
	if rise < 1.0 and not Transition.reduced:  # everybody ready: embers go up across the whole picture, behind the ribbon
		for k in 48:
			var u: float = clampf(rise * 1.5 - (k % 8) / 16.0, 0.0, 1.0)
			var at := Vector2(480.0 + ((k * 97) % 960 - 480.0) * (0.35 + 0.65 * u) + 9.0 * sin(u * 9.0 + k), 470.0 - (300.0 + (k * 31) % 200) * u)
			if k % 3 == 0:
				MenuFx.speck(_scene.near, at, Color(MenuFx.PALE, sin(PI * u)))
			else:
				_scene.near.draw_rect(Rect2(at.round(), Vector2.ONE), Color(MenuFx.EMBER, sin(PI * u)))
	if _ready_at >= 0:
		MenuFx.glow(_scene.near, BANNER.get_center(), Vector2(620, 110), SelectScene.FIRE, 0.22 * clampf((_t - _ready_at) / 14.0, 0.0, 1.0))


## The ground is darker under the words at each one's feet, over all that lies there.
func _draw_shade() -> void:
	for p in _cpu.size():
		MenuFx.glow(_scene.grass, Vector2(_words_x(p), _feet(p).y + 26.0), Vector2(_plaque(p).size.x + 80.0, 84), Color.BLACK, 0.62 * _scene.here[p])


## Why nobody stands in seat p's place under his held chip, or "".
func _soon(p: int) -> String:
	if _cpu[p] or picked[p] or _at[p] < 0:
		return ""
	if _at[p] != RANDOM_SLOT and _id_at(_at[p]) < 0:
		return "SOON"  # not in the game yet
	return "LOADING" if Packs.missing(_ids[cursor[p]]) else ""


## Seat p's big word: the fighter under his chip, one not in the game yet too.
func _word_of(p: int) -> String:
	var soon: bool = _soon(p) == "SOON" and _grid[_at[p]] != ""
	return (shown(_grid[_at[p]]) if soon else _name(cursor[p])).to_upper()


## The names under the fighters, in the menu's letters: stone while he chooses, metal once his chip is down. From five on they would be
## so small that their thin strokes break up: the bold pixel letters then (_draw_seat).
func _say_names() -> void:
	var z := 16  # one size for all: the longest name's
	for p in _cpu.size():
		while z > 10 and CloseView.wide(_word_of(p), z) > _plaque(p).size.x:
			z -= 1
	for p in room:
		var say: Array = []
		if p < _cpu.size() and _cpu.size() <= 4:
			var word := _word_of(p)
			say = [word, "metal" if picked[p] else "stone", z]
		if say != _said[p]:
			if _names[p] != null:
				_names[p].queue_free()
				_names[p] = null
			if not say.is_empty():
				_names[p] = CloseView.word(say[0], say[2], say[1], 0.0, 0.0)
				_name_up[p] = _names[p].position.y
				add_child(_names[p])
				move_child(_names[p], _top.get_index())
				if _said[p].is_empty() or _said[p][0] != say[0]:
					_said_at[p] = _t
			_said[p] = say
		if _names[p] != null:
			var u: float = 1.0 if Transition.reduced else 1.0 - pow(1.0 - clampf((_t - _said_at[p]) / 12.0, 0.0, 1.0), 3.0)
			_names[p].position.y = _feet(p).y + (18.0 if line > 0 else 22.0) + _name_up[p]
			_names[p].position.x = roundf(_words_x(p) - CloseView.wide(say[0], say[2]) / 2.0 - 14.0 * (1.0 - u))
			_names[p].modulate.a = (0.35 + 0.65 * u) * _scene.here[p]
			_sweep(_names[p], _t - _dropped[p] if picked[p] else -1)


## The light that runs once over a word as it is chosen, as on the menu's.
func _sweep(word: Label, since: int) -> void:
	var on: bool = since >= 0 and since <= MenuScene.GLINT and not Transition.reduced
	(word.material as ShaderMaterial).set_shader_parameter("band", floorf(lerpf(-20.0, word.size.x + 40.0, float(since) / MenuScene.GLINT)) if on else -999.0)


## The foot, each [where it starts, the button, what it does], four at most: the way back and how one more joins at the left, what
## counts now at the right. What everybody finds out by himself goes first: how to choose, then how to change a CPU.
func foot() -> Array:
	var rows := hint_rows()
	var key := _back_key()
	var way: int = rows.find_custom(func(row: Array) -> bool: return row[0] == key and row[1] in ["back", "lift", "take back", "done"])
	var left: Array = [[key, String(rows.pop_at(way)[1]).capitalize() if way >= 0 else "Back"]]
	if _focus[_me()] < 0:
		if _open():
			left.append(join_rows()[1])
		if _open() or (together and _cpu.size() < room):
			if Array(Input.get_connected_joypads()).any(func(d: int) -> bool: return not d in InputReader.seats):
				left.append(join_rows()[0])
		if _invites() != "":
			left.append(["Back" if Menu.on_pad else "C", _invites()])
		if true in _cpu and _changes() != "":
			rows.append([_changes(), "change"])
		if line > 0 and not _cpu.is_empty() and not picked[_me()]:
			rows.append(["", "fighter %d of %d" % [lines[_me()].size() + 1, line]])
	var spare: Array[String] = ["choose", "change", "colour", "level"]
	while left.size() + rows.size() > 4 or FOOT_X + MapScreen.hints_width(left) + 24.0 + MapScreen.hints_width(rows) > FOOT_END:
		var next: int = -1
		while next < 0 and not spare.is_empty():
			var word: String = spare.pop_front()
			next = rows.find_custom(func(row: Array) -> bool: return row[1] == word)
		if next < 0:
			break
		rows.remove_at(next)
	var out := []
	for side: Array in [[FOOT_X, left], [FOOT_END - MapScreen.hints_width(rows), rows]]:
		var x: float = side[0]
		for h: Array in side[1]:
			out.append([x, h[0], h[1]])
			x = _foot_end(out[-1]) + 24.0
	return out


## Where one of the foot's hints ends.
static func _foot_end(h: Array) -> float:
	return h[0] + (PixelLetters.sign_wide(h[1]) + 8.0 if h[1] != "" else 0.0) + PixelLetters.wide(h[2])


## What the button for friends online does now; "": nothing.
func _invites() -> String:
	if not invites:
		return ""
	if online:
		return "more players here"
	return "invite online" if not together else ("copy the link" if code != "" and Menu.web else "")


## For the mouse and a finger: "back", one of _invites(), or "join", the words for one more (a click adds a CPU), where they stand now.
func _foot_rect(which: String) -> Rect2:
	var all := foot()
	if which == _invites() and which != "":
		var k: int = all.find_custom(func(h: Array) -> bool: return h[2] == which)
		return Rect2(all[k][0] - 12.0, 502, _foot_end(all[k]) - all[k][0] + 24.0, 38) if k >= 0 else Rect2()
	var joins: int = all.find_custom(func(h: Array) -> bool: return h[2] == "add a CPU")
	if which == "join" and joins < 0:
		return Rect2()
	var from: float = 0.0 if which == "back" else _foot_end(all[0]) + 12.0
	var to: float = _foot_end(all[0 if which == "back" else joins]) + 12.0
	return Rect2(from, 502, to - from, 38)


## The words for one more player, at the foot's other end.
func join_rows() -> Array:
	var pad: bool = Menu.on_pad
	var add: String = _first(Bindings.device(_me(), "pad" if pad else "keys").binds.grab, not pad, InputReader.seats[_me()] if pad else -1)
	return [["", "Press a button to join"], [add if add != "" else "Click", "add a CPU"]]


## The foot's hints, four at most, each [the button, what it does], for the device last used (Menu.on_pad) and its player
## (_me). What belongs to a seat (its name, adding or changing a CPU) is said there (_draw_seat, _draw_top).
func hint_rows() -> Array:
	var pad: bool = Menu.on_pad
	var me: int = _me()
	var b: Dictionary = Bindings.device(me, "pad" if pad else "keys").binds
	var joy: int = InputReader.seats[me] if pad else -1  # his pad's own button names (Bindings.face_name)
	var attack: String = _first(b.attack, not pad, joy)
	var special: String = _back_key()
	var sides: String = "Left, right" if pad else Bindings.codes_name(b.left + b.right, " ")
	var rows: Array = [["D-pad" if pad and InputReader.stick_off(joy, JOY_AXIS_LEFT_X) else "Stick" if pad else Bindings.codes_name(b.up + b.left + b.down + b.right, " "), "choose"], [attack if pad else "Enter", "choose a stage" if _goes_on(me) else "drop"], [special, "back"]]
	if _focus[me] >= 0:
		rows = [[sides, "fighter"], ["Up, down" if pad else Bindings.codes_name(b.up + b.down, " "), "level"], [attack, "colour"], [special, "done"]]
	elif me < _cpu.size() and not _cpu[me] and picked[me]:
		rows = [[sides, "colour"], [special, "lift"]]
		if all_ready() or (pad and _only_idle()):
			rows.push_front(["Start" if pad else "Enter", "go on" if online or (together and code == "") else "choose a stage"])
	if line > 0 and me < _cpu.size() and not lines[me].is_empty() and _focus[me] < 0:
		for row: Array in rows:
			if row[1] in ["back", "lift"]:
				row[1] = "take back"
	return rows.filter(func(row: Array) -> bool: return row[0] != "")


## The key that leads back, by name; with a chip down it lifts that first.
func _back_key() -> String:
	var pad: bool = Menu.on_pad
	var me: int = _me()
	return _first(Bindings.device(me, "pad" if pad else "keys").binds.special, not pad, InputReader.seats[me] if pad else -1)


## The player whose controls the hints name: the one whose pad was used last, or player 1 (at the keyboard, or alone).
func _me() -> int:
	return maxi(InputReader.seats.find(Menu.last_pad), 0) if Menu.on_pad and Menu.last_pad >= 0 and not online else 0


## The name of the first of these codes (`keys_only`: the first key, as the mouse is the chip's here), or "".
static func _first(codes: Array, keys_only := false, joy := -1) -> String:
	for code: String in codes:
		if not keys_only or code.begins_with("key:"):
			return Bindings.code_name(code, joy)
	return ""


## Seat p's colour, or pale steel for a CPU.
func _light(p: int) -> Color:
	return Tempest.CPU_LIGHT if _cpu[p] else colours[p]


## Whether a hand or a chip lies over the small word at the foot of face n.
func _covered(n: int, over: Array) -> bool:
	var word := Rect2(_slot(n).get_center().x + _lean(n, _slot(n).end.y) - 16.0, _slot(n).end.y - 20.0, 32, 12)
	return over.any(func(r: Rect2) -> bool: return r.intersects(word))


## What player p's chip lies over, with the glove that holds it.
func _lies(p: int) -> Rect2:
	var up: float = clampf(_high[p] / HIGH, 0.0, 1.0)
	var at: Vector2 = _coins[p] + HAND * up
	var r := Rect2(at - Vector2(COIN, COIN) / 2.0, Vector2(COIN, COIN))
	if not _cpu[p] and _cpu.size() <= 4 and up > 0.05:
		r = r.merge(Rect2(at + Vector2(-35, -19 - _high[p] * 0.3), Vector2(67, 92)))
	return r.grow(2.0)


func _draw_top() -> void:
	var over: Array = range(_cpu.size()).map(_lies)
	for n in RANDOM_SLOT:
		if _covered(n, over):  # no number over another word
			continue
		if _grid[n] == "":
			_carve(_top, _slot(n).position + Vector2(SLOT.x / 2.0, 34), "?", 30, CloseView.QUIET, CloseView.UNDER)
		elif _id_at(n) < 0:
			_pixels(_top, Vector2(_slot(n).get_center().x + _lean(n, _slot(n).end.y), _slot(n).end.y - 14.0), "SOON", Color("a88f62"), CloseView.UNDER)
	_carve(_top, _slot(RANDOM_SLOT).get_center() + Vector2(0, -1 + _dip[RANDOM_SLOT] - 4.0 * _warm[RANDOM_SLOT]), "?", 28, Color("e3d3a0"), Color("1e0a0c"))
	for p in _cpu.size():
		_draw_seat(p)
	for p in range(_cpu.size() - 1, -1, -1):  # the chips, P1 on top, the ones in a hand over the ones down
		if _is_down(p):
			_coin(p)
	_draw_plays(_top, false)
	for p in range(_cpu.size() - 1, -1, -1):
		if not _is_down(p):
			_coin(p)
	if code != "":  # in the open sky between the faces, over the cloth, large enough to read out
		_line(Vector2(SelectScene.MIDDLE, 28.0), "Room code", CloseView.QUIET)
		_carve(_top, Vector2(SelectScene.MIDDLE, 63.0), code, 36, Color("f0dca4"), CloseView.UNDER)
	var told: bool = _t - _told_at < 240
	if told or wait != "":
		_line(Vector2(SelectScene.MIDDLE, 186.0 if _ready_at < 0 else BANNER.end.y + 6.0), _told if told else wait, Tempest.GOLD if told else Tempest.CREAM)
	for h: Array in foot():
		var x: float = h[0]
		if h[1] != "":
			x = PixelLetters.sign(_top, x, FOOT_Y, h[1]) + 8.0
		PixelLetters.say(_top, x, FOOT_Y, h[2], CloseView.QUIET)


## Small words centred on `at`, in the menus' pixel letters; half the size where a seat is too narrow for them.
func _line(at: Vector2, text: String, ink: Color) -> void:
	text = text.to_upper()
	if MapScreen._width(text) > _seat_w() - 4.0:
		_pixels(_top, at + Vector2(0, 7), text, ink, CloseView.UNDER)
	else:
		CloseView.say(_top, roundf(at.x - MapScreen._width(text) / 2.0), at.y, text, ink)


## Seat p's words about his fighter: who plays him over his head, the blade under his name once he is ready, his colour or
## level and what changes it under that. An empty seat asks to be joined.
func _draw_seat(p: int) -> void:
	var row := _row(p)
	var y: float = _tag_y(p)
	if line > 0:
		_draw_line(p)
	var ink: Color = colours[p].lerp(Color.WHITE, 0.18) if not _cpu[p] else Color("a8b0be")
	var from: float = row[0] + row[1] + 8.0
	var said := _says(p)
	if _cpu.size() > 4:
		var word := _word_of(p)
		_top.draw_set_transform(Vector2(roundf(_words_x(p) - PixelLetters.wide(word) / PixelLetters.DOT / 2.0), _feet(p).y + 21.0), 0.0, Vector2.ONE / PixelLetters.DOT)
		PixelLetters.say(_top, 0.0, 0.0, word, Color(Tempest.GOLD if picked[p] else CloseView.QUIET, _scene.here[p]))
		_top.draw_set_transform(Vector2.ZERO)
	if row[3]:
		for word: Array in [[row[0], _tag(p), ink], [from, said[0], said[1]]]:
			_top.draw_set_transform(Vector2(word[0], y).snappedf(0.75), 0.0, Vector2(SMALL, SMALL))
			PixelLetters.say(_top, 0.0, 0.0, word[1], word[2])
		_top.draw_set_transform(Vector2.ZERO)
	else:
		PixelLetters.say(_top, row[0], y, _tag(p), ink)
		if _writes(p) != "":
			PixelLetters.say(_top, PixelLetters.sign(_top, from, y, _writes(p)) + 8.0, y, "name", CloseView.QUIET)
		else:
			PixelLetters.say(_top, from, y, said[0], said[1])
	if p == _edit_for and _t % 60 < 36:  # where the next letter goes
		var typed: String = _edit.text.left(_edit.caret_column)
		var at: float = from + (PixelLetters.wide(typed + ".") - PixelLetters.wide(".")) * (SMALL if row[3] else 1.0)
		_top.draw_rect(Rect2(roundf(at) + 1.0, y - 8.0, 2, 16), Tempest.CREAM)
	if can_remove(p):
		var at := _remove_rect(p).get_center()
		for way: Array in [[Vector2(1, 1), CloseView.UNDER], [Vector2.ZERO, CloseView.QUIET]]:
			_top.draw_line(at + way[0] + Vector2(-3, -3), at + way[0] + Vector2(4, 4), way[1], 2.0)
			_top.draw_line(at + way[0] + Vector2(-3, 4), at + way[0] + Vector2(4, -3), way[1], 2.0)
	for q in _cpu.size():  # a player changes this CPU now: the thin gold line, his colour under it
		if _focus[q] == p:
			CloseView.edge(_top, row[0], from + row[2], y + (5.0 if line > 0 else 12.0))
			_top.draw_rect(Rect2(row[0], y + (7.0 if line > 0 else 14.0), from + row[2] - row[0], 1), colours[q])


## Who plays seat p.
func _tag(p: int) -> String:
	return "CPU" if _cpu[p] else "P%d" % (p + 1)


## What stands beside it, [the words, their ink]: a CPU's level, a person's own name or colour, or what is still to do.
func _says(p: int) -> Array:
	if p == _edit_for:  # as he types it; gold while the next letter replaces it all
		return [_edit.text, Tempest.GOLD if _edit.has_selection() else Tempest.CREAM]
	var colour: String = "%d/%d" % [alts[p] + 1, _colours(p)] if alts[p] >= 0 else ""
	if _t - _asked[p] < 90 and not picked[p]:  # somebody wants to go on: his pick is missing
		return ["Pick a fighter" if _cpu.size() <= 4 else "Pick one", Tempest.GOLD]
	if _t - _no_pad[p] < 150:  # a click on a seat with no device for it: how to join instead
		return ["Press a gamepad" if _cpu.size() <= 4 else "Use a pad", Tempest.CREAM]
	if _is_away(p):
		return [away[p - own].name if away[p - own].get("name", "") != "" else "Online", Tempest.CREAM]
	if _cpu[p]:
		return [("Level %d" if _cpu.size() <= 4 else "Lv %d") % levels[p], CloseView.QUIET]
	if _soon(p) != "":
		return [_soon(p), Tempest.CREAM]
	if p < PlayerNames.list.size() and PlayerNames.list[p] != "":
		return [PlayerNames.shown(p), Tempest.CREAM]
	return ["Colour " + colour if picked[p] and colour != "" else "", CloseView.QUIET]


## The button that writes the name of the player at the controls, said beside his P1 while he has none; else "".
func _writes(p: int) -> String:
	if _cpu[p] or _is_away(p) or not picked[p] or p != _me() or p == _edit_for or PlayerNames.list[p] != "" or _cpu.size() > 4 or _t - _no_pad[p] < 150:
		return ""
	return _first(Bindings.device(p, "pad").binds.jump, false, InputReader.seats[p]) if Menu.on_pad else _first(Bindings.device(p, "keys").binds.taunt, true)


## The button that changes a CPU, for the foot.
func _changes() -> String:
	if online:
		return ""
	return _first(Bindings.device(_me(), "pad" if Menu.on_pad else "keys").binds.shield, not Menu.on_pad, InputReader.seats[_me()] if Menu.on_pad else -1)


## Player p's chip. In his gloved hand, his number on the cuff, its front, a crested helmet, over its own shadow; as it falls it turns, and down on a face
## its plain back shows his number large. A CPU's is bare iron.
func _coin(p: int) -> void:
	var up: float = clampf(_high[p] / HIGH, 0.0, 1.0)
	var at: Vector2 = _coins[p] + HAND * up
	if not _is_down(p):
		if not Transition.reduced:
			at.y += roundf(sin(_t * 0.07 + p * 1.6) * 1.4)
		var no: int = (_t - _refused[p]) / STEP
		if no < SHAKE.size():  # a drop refused: it shakes its head, or slides off one who is not there yet
			if _at[p] >= 0 and _id_at(_at[p]) < 0 and not Transition.reduced:
				at += Vector2(16, 24) * sin(PI * (_t - _refused[p]) / (SHAKE.size() * STEP))
			else:
				at.x += SHAKE[no]
	at = at.round()
	var turn := 3
	if not _landed[p]:
		turn = (0 if up > 0.75 else (1 if up > 0.5 else 2)) if _is_down(p) else (0 if up > 0.9 else (5 if up > 0.6 else 4))
	var held: bool = not _cpu[p] and _cpu.size() <= 4 and up > 0.05  # a gloved hand has it
	var ink: Color = Color("aab0ba") if _cpu[p] else colours[p].lerp(Color.WHITE, 0.12)
	var foot := at + Vector2(0, COIN / 2.0)
	_scene.cell(_top, "coin", turn, foot + Vector2(2, 2 + roundf(_high[p] * 0.7)), COIN, Color(0, 0, 0, 0.42))
	foot.y -= roundf(_high[p] * 0.3)
	var glove := Rect2(foot + Vector2(-35, -19 - COIN / 2.0), Vector2(67, 92))  # as it is drawn, the chip's middle at 35, 19
	if held:
		_top.draw_texture_rect_region(_tex.hand, glove, Rect2(67 if picked[p] else 0, 0, 67, 92), Color(1, 1, 1, up))
	_scene.cell(_top, "coin", turn, foot, COIN, Color(ink * 1.45, 1.0))
	if held:
		if not picked[p]:  # the thumb lies over the chip
			_top.draw_texture_rect_region(_tex.hand, glove, Rect2(134, 0, 67, 92), Color(1, 1, 1, up))
		Tempest.pixels(_top, glove.position + Vector2(52, 74), str(p + 1), Color(colours[p].lerp(Color.WHITE, 0.35), up), Color("120a0c"), 2)
	elif turn in [0, 3]:
		Tempest.pixels(_top, foot - Vector2(0, COIN / 2.0), str(p + 1), Color("fff6dc"), Color("120a0c"), 2)


## Letters cut into stone or bronze, centred on `at`: the ink, and the same letters a pixel down and right.
func _carve(on: CanvasItem, at: Vector2, text: String, size: int, ink: Color, under: Color) -> void:
	if size < 12:  # small letters are the 5 x 7 pixel face: Cinzel falls apart under 12 px
		_pixels(on, at, text, ink, under)
		return
	var font: Font = _head
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var from := Vector2(roundf(at.x - w / 2.0), roundf(at.y + (font.get_ascent(size) - font.get_descent(size)) / 2.0))
	on.draw_string(font, from + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, under)
	on.draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)


## Small letters in the 5 x 7 pixel face, centred on `at`, with the same letters a pixel down and right under them.
## A letter the face does not have leaves a gap.
func _pixels(on: CanvasItem, at: Vector2, text: String, ink: Color, under: Color) -> void:
	var widths := PackedInt32Array()
	var total := -1
	for ch in text:
		widths.append(4 if ch in "cpu" else 6)
		total += widths[-1]
	var x: float = roundf(at.x - total / 2.0)
	var y: float = roundf(at.y - 3.5)
	for i in text.length():
		var k: int = PIXELS.find(text[i])
		if k >= 0:
			var src := Rect2(k * 6, 0, 5, 7)
			on.draw_texture_rect_region(_tex.font_5x7, Rect2(x + 1, y + 1, 5, 7), src, under)
			on.draw_texture_rect_region(_tex.font_5x7, Rect2(x, y, 5, 7), src, ink)
		x += widths[i]
