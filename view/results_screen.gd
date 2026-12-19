class_name ResultsScreen
extends CanvasLayer
## The results, open on the scene (the owner: no cards, frames or boxes): the stage they fought on sunk to dusk
## (VersusScreen.set_scene), everyone on its floor in place order, each in his own light with his name on a plaque, his
## place, stocks and falls under it; the winner, in his victory pose, stands first and is named in gilt over them. Two
## open words: again (Enter or Start) and choose a stage (Esc or Back) - online, again and leave. view/main.gd opens it
## after the last KO and acts on its signals. Calm: a fade, then the words one after another, nothing loud.

signal again
signal back

const FADE := 0.6  # seconds the screen fades in over the frozen fight
const POSE_AFTER_FADE := true  # decision 52: the winner's pose starts once the fade is done, so all of it is seen
const PLACES: PackedStringArray = ["1st", "2nd", "3rd", "4th"]
const FEET := VersusScreen.FEET
const TITLE_AT := 0.35  # seconds: the winner's name, then each fighter's words STAGGER apart, then the buttons
const STAGGER := 0.12
const COINS := 5  # more stocks than this are a number

var title := ""
var note := ""  # a message for the players (view/main.gd: the HUD's is under this screen)
var rows: Array[Dictionary] = []  # in place order: {i, place, left, falls, fighter, who, tag, x}
var _colours: Array[Color] = []
var _lives := 0
var _figure: FramePlayer  # the winner, null in a draw
var _others: Array[FramePlayer] = []
var _names := PackedStringArray()
var _sim_names := PackedStringArray()  # each player's fighter, "gladiator"
var _bots: Array[bool] = []  # who is a CPU: a typed name may start with "CPU" too
var _online := false
var _t := 0.0
var _armed: BaseButton = null
var _buttons: Array[Button] = []  # again, back: disabled until the reveal ends
var _sprig: Texture2D = Tempest.painted("results_laurel_small")  # held here: a texture let go of after _draw shows white
var _stage := StageView.new()
var _under := Node2D.new()  # the lights, under the fighters
var _over := Node2D.new()  # the plaques and the words


## sim: the ended match; colours: the players'; start_lives: each one's stocks at the start; online: the buttons say
## leave, not choose a stage.
## `names`: what each player is called (the HUD's tags: his name, or "CPU"); none = "Player N". `bots`: who is a CPU.
## `stage_id`: where they fought; `alts`: each player's second cloth (main.gd, alt_swap).
func _init(sim: Sim, colours: Array[Color], start_lives: int, online: bool, names := PackedStringArray(), bots: Array[bool] = [],
		stage_id := "", alts: Array[Dictionary] = []) -> void:
	_names = names
	_bots = bots
	_online = online
	_colours = colours
	_lives = start_lives
	for n in sim.fighter_names:
		_sim_names.append(String(n))
	layer = 8  # over the HUD (5), under the menus (10)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.modulate.a = 0.0
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(root)
	create_tween().tween_property(root, "modulate:a", 1.0, FADE)
	VersusScreen.set_scene(_stage, stage_id if stage_id in StageView.IDS else StageView.IDS[0])
	root.add_child(_stage)
	root.add_child(_under)
	var w: int = sim.winner()
	title = "DRAW" if w < 0 else "%s WINS" % _fighter(w).to_upper()
	var placed := placings(sim, start_lives)
	for k in placed.size():
		var i: int = placed[k][1]
		var cpu: bool = i < bots.size() and bots[i]
		var tag: String = "cpu" if cpu else "P%d" % (i + 1)
		var who: String = names[i] if i < names.size() and names[i].to_upper() != tag.to_upper() else ""  # an unnamed player's "P2" is on his coin
		var named: bool = i < _sim_names.size() and _sim_names[i] != ""
		rows.append({"i": i, "place": placed[k][0], "left": placed[k][2], "falls": placed[k][3], "who": who, "tag": tag,
			"fighter": _sim_names[i] if named else "Player %d" % (i + 1),
			"x": StageView.SCREEN.x / 2.0 + (k - (placed.size() - 1) / 2.0) * (300.0 if placed.size() == 2 else 200.0)})
		var f := FramePlayer.new(_sim_names[i] if named else "gladiator")
		f.position = Vector2(rows[k].x, FEET)
		var face: int = sim.fighters[i].facing if i == w else -1  # the winner is turned the way he won; the others face him
		if w < 0 and rows[k].x <= StageView.SCREEN.x / 2.0:
			face = 1
		f.scale = Vector2(2.0 if face >= 0 else -2.0, 2.0)  # twice his size
		root.add_child(f)
		f.set_light({})
		f.set_alt(alts[i] if i < alts.size() else {})
		if i == w:
			_figure = f
		else:
			_others.append(f)
	root.add_child(_over)
	_under.draw.connect(_draw_lights.bind(false))
	_over.draw.connect(_draw_over)
	_buttons = [Tempest.Word.add(root, Rect2(320, 484, 160, 26), "Again", again.emit),
		Tempest.Word.add(root, Rect2(468, 484, 200, 26), "Leave" if online else "Choose a stage", back.emit)]
	if online:  # Esc and Back ask first (view/main.gd _ask_leave): one press by mistake must not end the session
		root.add_child(Menu.OpenHint.new("Enter: again      Esc: leave, twice", "Start: again      Back: leave, twice", 524))
	else:  # decision 152
		root.add_child(Menu.OpenHint.new("Enter: again      Esc: choose a stage", "Start: again      Bottom button: choose a stage", 524))
	for b: Button in _buttons:
		b.disabled = true  # unseen results are not skipped: both wait for the reveal
		b.modulate.a = 0.0
	_show()
	Sfx.ui("results_reveal")


## The reveal is over: the buttons work, Again has the focus.
func _unlock() -> void:
	for b: Button in _buttons:
		b.disabled = false
	_buttons[0].grab_focus()


## [place, player index, stocks left, falls]: the winner first, then by stocks left, then the last one out before the
## first (attack audit #23), then by player. Fighters level on all of those share a place (a draw: a shared 1st).
static func placings(sim: Sim, start_lives: int) -> Array:
	var rows: Array = []
	var w: int = sim.winner()
	for i in sim.fighters.size():
		var f: Fighter = sim.fighters[i]
		var left: int = maxi(f.lives, 0)
		var out: int = f.out_frame if f.out_frame >= 0 else 1 << 30  # still in: after everyone out
		rows.append([0, i, left, maxi(start_lives - left, 0), 1 if i == w else 0, out])
	rows.sort_custom(func(a: Array, b: Array) -> bool:
		if a[4] != b[4]:
			return a[4] > b[4]
		if a[2] != b[2]:
			return a[2] > b[2]
		if a[5] != b[5]:
			return a[5] > b[5]
		return a[1] < b[1])
	for k in rows.size():
		var tie: bool = k > 0 and rows[k].slice(4) == rows[k - 1].slice(4) and rows[k][2] == rows[k - 1][2]
		rows[k][0] = rows[k - 1][0] if tie else k + 1
	for r in rows:
		r.resize(4)
	return rows


## Ticks since the part that comes up at `at` seconds did, -1 before.
func _since(at: float) -> int:
	return maxi(int((_t - at) * 60.0), -1) if _t >= at else -1


## How far below its place a part still is: it settles from 8 px low in held drawings, as VS does.
func _low(since: int) -> int:
	var rise: Array = Tempest.Motion.RISE[0 if Transition.reduced else 8]
	return rise[mini(since / Tempest.Motion.TICKS, rise.size() - 1)]


func _words_at(k: int) -> float:
	return TITLE_AT + (k + 1) * STAGGER


func _draw_lights(front: bool) -> void:
	for k in rows.size():
		Tempest.field(_over if front else _under, Vector2(rows[k].x, FEET), Tempest.CPU_LIGHT if rows[k].tag == "cpu" else _colours[rows[k].i],
			int(_t * 60.0), _since(_words_at(k)), true, front)


func _draw_over() -> void:
	_draw_lights(true)
	for k in rows.size():
		var since := _since(_words_at(k))
		if since >= 0:
			_draw_words(rows[k], _low(since))
	var up := _since(TITLE_AT)
	if up < 0:
		return
	var mid := Vector2(StageView.SCREEN.x / 2.0, 40 + _low(up))
	var size: int = 30 if Tempest.carve_width(title, 30) < 800.0 else 22
	if _figure != null:  # his seal before his name
		var w: float = Tempest.carve_width(title, size)
		Tempest.seal(_over, Vector2(roundf(mid.x - w / 2.0 - 4), mid.y), _colours[rows[0].i], rows[0].tag)
		mid.x += 15
	Tempest.carve(_over, mid, title, size, Tempest.PLAQUE_INK, Tempest.UNDER)
	var under := Vector2(StageView.SCREEN.x / 2.0, 70 + _low(up))
	var half: float = Tempest.pixels(_over, under, "V I C T O R Y" if _figure != null else "N O   V I C T O R", Tempest.CREAM, Tempest.UNDER) / 2.0
	if note != "":
		Tempest.pixels(_over, Vector2(under.x, 96), note.to_upper(), Tempest.GOLD, Tempest.UNDER)
	if _figure != null and _sprig != null:  # a gilt laurel sprig either side of VICTORY
		_over.draw_texture_rect(_sprig, Rect2(roundf(under.x - half - 34), under.y - 12, -24, 24), false)
		_over.draw_texture(_sprig, Vector2(roundf(under.x + half + 10), under.y - 12))


## Under a fighter's feet: his plaque, then his place and who played him, then his stocks and falls.
func _draw_words(row: Dictionary, low: int) -> void:
	var feet := Vector2(row.x, FEET + low)
	var first: bool = row.place == 1
	Tempest.nameplate(_over, feet, row.fighter, _colours[row.i], row.tag, first)
	var place: String = PLACES[row.place - 1].to_upper()
	var wide: int = Tempest.pixel_width(place) + (Tempest.pixel_width(row.who) + 12 if row.who != "" else 0)
	var x: float = roundf(feet.x - wide / 2.0)
	Tempest.pixels(_over, Vector2(x, feet.y + 53), place, Tempest.GOLD if first else Tempest.CREAM, Tempest.UNDER, -1)
	Tempest.pixels(_over, Vector2(x + Tempest.pixel_width(place) + 12, feet.y + 53), String(row.who).to_upper(), Tempest.CREAM, Tempest.UNDER, -1)
	var falls := "FALLS %d" % row.falls
	if _lives > COINS:
		Tempest.pixels(_over, feet + Vector2(0, 66), "STOCKS %d  %s" % [row.left, falls], Tempest.CREAM, Tempest.UNDER)
		return
	x = roundf(feet.x - (_lives * 10 + 6 + Tempest.pixel_width(falls)) / 2.0)
	for s in _lives:  # a stock left is a small coin in his colour with a gold rim; a spent one is bare stone
		var at := Vector2(x + s * 10 + 4, feet.y + 66)
		var live: bool = s < row.left
		var face: Color = (Tempest.CPU_SEAL.lightened(0.3) if row.tag == "cpu" else _colours[row.i]) if live else Tempest.PANEL_OFF
		for band: Array in [[4, 2, Tempest.GOLD if live else Tempest.RING], [3, 1, face]]:  # a round of stacked strips: whole pixels
			_over.draw_rect(Rect2(at - Vector2(band[0], band[1]), Vector2(band[0] * 2, band[1] * 2)), band[2])
			_over.draw_rect(Rect2(at - Vector2(band[1], band[0]), Vector2(band[1] * 2, band[0] * 2)), band[2])
		_over.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), face)
	Tempest.pixels(_over, Vector2(x + _lives * 10 + 6, feet.y + 66), falls, Tempest.CREAM, Tempest.UNDER, -1)


## The fighter's name; in a mirror match with the HUD's tag first, "CPU Gladiator" or "P1 Gladiator".
func _fighter(i: int) -> String:
	return fighter_name(_sim_names, _names, i, _bots)


## _fighter's rule for any screen: the HUD's win banner names him the same way. `bots`: who is a CPU.
static func fighter_name(sim_names: PackedStringArray, names: PackedStringArray, i: int, bots: Array[bool] = []) -> String:
	if i >= sim_names.size() or sim_names[i] == "":  # "" = the sim's own moves: no fighter name
		return "Player %d" % (i + 1)
	var f: String = sim_names[i].capitalize()
	var tag: String = names[i] if i < names.size() and i < bots.size() and bots[i] else "P%d" % (i + 1)  # "CPU 3" with two CPUs
	return "%s %s" % [tag, f] if sim_names.count(sim_names[i]) > 1 else f


func _process(delta: float) -> void:
	_t += delta
	_show()
	var shown := _since(_words_at(rows.size()))
	for b: Button in _buttons:
		b.modulate.a = 1.0 if shown >= 0 else 0.0
	if _buttons[0].disabled and shown >= 18:
		_unlock()


func _show() -> void:
	var t := int(_t * 60.0)
	_stage.at_frame(t)
	if _figure != null and not _figure.play("victory", pose_frame()):
		_figure.play("idle", t)
	for k in _others.size():
		_others[k].play("idle", t + (k + 1) * 11)  # out of step with each other
	_under.queue_redraw()
	_over.queue_redraw()


## The frame of the winner's pose now: once in full from the end of the fade (decision 52), held on its first until then.
func pose_frame() -> int:
	return maxi(int((_t - (FADE if POSE_AFTER_FADE else 0.0)) * 60.0), 0)


func _input(event: InputEvent) -> void:
	if _buttons[0].disabled and _confirms(event):
		get_viewport().set_input_as_handled()  # before view/main.gd's Enter and Start, and the GUI's Space and pad A
		return
	if Menu.is_back(event):  # decision 152: the one back, Esc or the pad's bottom button
		if _online and event is InputEventKey:
			return  # online Esc reaches view/main.gd, which asks first; a second press leaves
		get_viewport().set_input_as_handled()  # the bottom button is ui_accept too: it must not press Again
		if not _online:
			back.emit()
		return
	_armed = Menu.pad_confirm(event, get_viewport(), _armed)


## A press or release that would pick a button: Enter, Space, the pad's A, B or Start.
static func _confirms(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key != null:
		return key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	var b := event as InputEventJoypadButton
	return b != null and b.button_index in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_START]
