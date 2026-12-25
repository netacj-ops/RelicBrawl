class_name Training
extends RefCounted
## Training (the menu's Training): one fight that does not end, against one to three dummies, to try a fighter's
## moves. No countdown, no clock, 99 stocks. The pause panel gets one row, "Training options" (add_rows), which opens
## the page of rows (rows()): what the dummies do, how many, the damage they are kept at, how they answer a hit (the
## Bot's training vars, a row each where the Bot has the var), the speed, the frame step, the combo counter, player
## 1's inputs, the launch line and the hit areas. Its own overlay draws the counter, the inputs and the line.
## Offline only: it sets a fighter's damage from the view, which no online match may do. view/main.gd's _advance
## holds the hooks (runs, show, hold_damage, heard).

const LIVES := 99  # the HUD writes "x99": nobody runs out
const MODES: Array = [["STAND", "stands"], ["SHIELD", "shields"], ["JUMP", "jumps"], ["CROUCH", "crouches"], ["WALK", "walks"],
	["FIGHT", "fights"], ["OFF", "player 2 plays him"]]  # the Dummy row's order; a Bot.Mode the Bot lacks is left out
const DAMAGE: PackedInt32Array = [-1, 0, 50, 100, 150]  # % the dummy is put back to whenever he stands; -1 = as dealt
const BOT_ROWS: Array = [  # [row, the Bot's static var, its values by number]
	["After a hit", "escape", ["nothing", "air dodge", "jump", "attack"]],
	["Tech", "tech", ["never", "in place", "toward", "away", "random"]],
	["Getup", "getup", ["stand", "roll in", "roll out", "attack", "random"]],
	["DI", "di", ["none", "in", "out", "up", "down", "random"]],
	["After shield", "after_shield", ["holds", "grab", "attack", "jump", "roll"]]]
const SPEEDS: PackedInt32Array = [1, 2, 4]  # the sim steps every this many frames
const SPEED_NAMES: PackedStringArray = ["1", "1/2", "1/4"]
const COMBO_END := 30  # frames a dummy has had control again before the counter clears
const STUNNED: Array[int] = [Fighter.State.HITSTUN, Fighter.State.TUMBLE, Fighter.State.DOWN_DAMAGE, Fighter.State.HELD]
const HITS: PackedStringArray = ["hit", "throw", "pummel"]  # the events that count
const LOG := 12  # input changes shown
const LINE_FRAMES := 90  # the launch line's length
const AHEAD := 10  # frames of it worked out a tick: all at once stopped the picture at every launch
const BUTTONS: Array = [[InputFrame.ATTACK, "attack"], [InputFrame.SPECIAL, "special"], [InputFrame.JUMP, "jump"],
	[InputFrame.SHIELD, "shield"], [InputFrame.GRAB, "grab"], [InputFrame.SMASH, "smash"], [InputFrame.TAUNT, "taunt"]]
const TILT := 40  # a stick past this is a direction in the input list

static var bot: GDScript = load("res://view/bot.gd")  # tests point it at a script that has the vars
static var on := false
static var boxes := false  # the hit areas are drawn
static var damage := -1  # one of DAMAGE
static var dummies := 1
static var speed := 1  # one of SPEEDS
static var frame_step := false  # the fight stands; step() lets one frame through
static var combo_on := true
static var inputs_on := false
static var line_on := false
static var charges_on := false  # the Shaolin's whirls cost no charge
static var combo := 0  # hits in the running combo
static var combo_damage := 0  # thousandths of a %, as the events and Fighter.percent
static var last_hit := 0  # the same
static var seen: Array = []  # player 1's input changes, newest first: [key, frames held]
static var line := PackedVector2Array()  # the launched dummy's path, world px, a point a frame
static var line_ko := -1  # the point where it crosses a blast line, -1 = it does not
static var _who := -1  # the dummy the counter follows: the last one hit
static var _free := 0  # frames he has not been stunned
static var _tick := 0
static var _step := false
static var _kept: Array[String] = []  # taps of the frames a slow fight did not step
static var _overlay: Node2D = null
static var _sim: Sim = null  # the fight the counter and the line are of
static var _ahead := PackedInt64Array()  # the launch line's own state of the fight, while it is worked out
static var _ahead_left := 0  # sim steps it may still take
static var _before: Dictionary = {}  # the game, its number of seats and players 3 and 4's fighters before the Dummies row changed them


## Training begins: its own settings, fresh. Returns the dummy's CPU mode.
static func start() -> int:
	leave()
	on = true
	return Bot.Mode.STAND


## Training is left: the next fight meets a CPU that fights (the mode is a static of view/main.gd and would stay,
## as the Bot's training vars would).
static func leave() -> int:
	on = false
	boxes = false
	damage = -1
	dummies = 1
	speed = 1
	frame_step = false
	combo_on = true
	inputs_on = false
	line_on = false
	charges_on = false
	for row: Array in BOT_ROWS:
		if bot.get(row[1]) != null:
			bot.set(row[1], 0)
	clear()
	_sim = null
	var was: Dictionary = _before
	_before = {}
	if is_instance_valid(was.get("main")):  # local play opens with the seats it had, and a fight of that many stands behind the menu
		for i in was.picks.size():
			was.main.picks[2 + i] = was.picks[i]
		was.main._want = was.count
		was.main._restart()
	return Bot.Mode.FIGHT


## The counter, the input list and the line, empty: a new fight.
static func clear() -> void:
	combo = 0
	combo_damage = 0
	last_hit = 0
	seen.clear()
	line.clear()
	line_ko = -1
	_who = -1
	_free = 0
	_ahead.clear()
	_step = false
	_kept.clear()


static func damage_name(d: int) -> String:
	return "as dealt" if d < 0 else "%d%%" % d


## The Dummy row's [Bot.Mode, words], for the modes this build's Bot has.
static func dummy_modes() -> Array:
	return MODES.filter(func(m: Array) -> bool: return Bot.Mode.has(m[0])).map(func(m: Array) -> Array: return [Bot.Mode.get(m[0]), m[1]])


## Before a step: every dummy (all but player 1, a person's too) who stands idle is put back to the damage picked.
static func hold_damage(sim: Sim) -> void:
	if on and charges_on:
		for f in sim.fighters:
			f.charges = Fighter.CHARGES
	if not on or damage < 0:
		return
	for i in range(1, sim.fighters.size()):
		var f: Fighter = sim.fighters[i]
		if f.state == Fighter.State.IDLE:
			f.percent = damage * 1000


## True if the fight steps on this frame: always outside training; in it by the Speed row, or with Frame step on
## only once for each step(). The taps of a frame that does not step wait for the one that does.
static func runs() -> bool:
	if not on:
		return true
	if frame_step:
		var go: bool = _step
		_step = false
		return go
	_tick += 1
	if _tick % speed != 0:
		_kept.append_array(InputReader.taps)
		return false
	InputReader.taps.append_array(_kept)
	_kept.clear()
	return true


## Frame step: the next frame is let through.
static func step() -> void:
	_step = true


## Everybody to his spawn, standing, the dummies at the Damage row's value (hold_damage), the player at 0 %: a fresh
## fight with the picked number of dummies.
static func reset(main: Node) -> void:
	clear()
	if main == null or not main.has_method("_restart"):
		return
	main._want = dummies + 1
	main._restart()


## After a step: the combo counter, player 1's input list and, on a launching hit, the launch line. A combo is what
## the people playing do to one dummy: the dummies' blows at each other are none, and a hit on another dummy begins his.
static func heard(sim: Sim, cpu: Array[bool], mine: int) -> void:
	if not on:
		return
	dummies = sim.fighters.size() - 1  # as the fighter select or a joining pad made it
	var key: int = input_key(mine)
	if seen.is_empty() or seen[0][0] != key:
		seen.push_front([key, 0])
		seen.resize(mini(seen.size(), LOG))
	seen[0][1] += 1
	var hits: Array[Dictionary] = sim.events.filter(func(e: Dictionary) -> bool:
		return e.type in HITS and e.target < cpu.size() and cpu[e.target] and e.attacker >= 0 and e.attacker < cpu.size() and not cpu[e.attacker])
	if not hits.is_empty() and not hits.any(func(e: Dictionary) -> bool: return e.target == _who):
		_who = hits[0].target
		combo = 0
		combo_damage = 0
	var stunned: bool = _who >= 0 and _who < sim.fighters.size() and is_stunned(sim.fighters[_who])
	for e in hits:
		if e.target == _who:
			combo += 1
			last_hit = e.damage
			combo_damage += last_hit
			stunned = true
			if line_on and e.get("tumble", false):
				forecast(sim)
	_free = 0 if stunned else _free + 1
	if _free > COMBO_END:
		combo = 0
		combo_damage = 0


## True while he can do nothing about the next hit, a knockdown's bound too.
static func is_stunned(f: Fighter) -> bool:
	return f.state in STUNNED or (f.state == Fighter.State.KNOCKDOWN and f.state_frame < Fighter.DOWN_BOUND)


## The line under "Training".
static func combo_text() -> String:
	return "Combo %d   Damage %s %%   Last hit %s %%" % [combo, tenths(combo_damage), tenths(last_hit)]


## `d` thousandths of a %, written to the tenth.
static func tenths(d: int) -> String:
	return ("%.1f" % (d / 1000.0)).trim_suffix(".0")


## What the input list tells apart in a packed input: the buttons, the stick as one of eight directions and the
## right stick's direction.
static func input_key(input: int) -> int:
	var x: int = InputFrame.stick_x(input)
	var y: int = InputFrame.stick_y(input)
	var dir: int = (1 if x > TILT else (2 if x < -TILT else 0)) + (3 if y > TILT else (6 if y < -TILT else 0))
	return (InputFrame.buttons(input) & ~InputFrame.JUMP_BOTH) | (dir << 8) | (InputFrame.c_dir(input) << 12)


## The stick's direction of an input_key(), screen y; zero = neutral.
static func key_dir(key: int) -> Vector2:
	var dir: int = (key >> 8) & 15
	return Vector2([0, 1, -1][dir % 3], [0, 1, -1][dir / 3])


## The words of an input_key(): the buttons by their names, then the right stick.
static func key_words(key: int) -> String:
	var words := PackedStringArray()
	for b: Array in BUTTONS:
		if key & int(b[0]) != 0:
			words.append(Bindings.action_name(b[1]))
	var c: int = (key >> 12) & 7
	if c != InputFrame.C_NONE:
		words.append("right stick " + ["", "up", "down", "left", "right"][c])
	return " + ".join(words)


## The path of the dummy the counter follows, from now, without DI: LINE_FRAMES frames of flight, and where it crosses
## a blast line. It begins here; look_ahead() draws it out.
static func forecast(sim: Sim) -> void:
	line.clear()
	line_ko = -1
	_ahead = sim.save_state()
	_ahead_left = LINE_FRAMES * 2  # the hit's freeze and a finishing blow's hold are not flight


## A tick's share of the launch line, AHEAD frames: the sim itself steps on from the line's own state on neutral
## inputs, and its state and events are put back, as a rollback does.
static func look_ahead(sim: Sim) -> void:
	if _ahead.is_empty():
		return
	var keep: PackedInt64Array = sim.save_state()
	var events: Array[Dictionary] = sim.events.duplicate()
	var none := PackedInt32Array()
	none.resize(sim.fighters.size())
	none.fill(InputFrame.NEUTRAL)
	var f: Fighter = sim.fighters[_who]
	sim.load_state(_ahead)
	for k in AHEAD:
		var still: bool = f.hitlag > 0 or sim.finish_hold > 0
		sim.step(none)
		for e: Dictionary in sim.events:
			if e.type == "ko" and e.player == _who:
				line.append(Vector2(e.x, e.y - Fighter.HEIGHT / 2) / Fighter.SUB)
				line_ko = line.size() - 1
		if line_ko < 0 and not still:
			line.append(Vector2(f.x, f.y - Fighter.HEIGHT / 2) / Fighter.SUB)
		_ahead_left -= 1
		if line.size() >= LINE_FRAMES or line_ko >= 0 or _ahead_left <= 0:
			break
	_ahead = PackedInt64Array() if line.size() >= LINE_FRAMES or line_ko >= 0 or _ahead_left <= 0 else sim.save_state()
	sim.load_state(keep)
	sim.events = events


## The overlay is in the fight while training is on (view/main.gd's _advance asks every frame), and the launch line
## goes on: also while the fight itself waits for a frame step.
static func show(main: Node) -> void:
	if not on:
		return
	if not is_instance_valid(_overlay):
		_overlay = Overlay.new()
		main.add_child(_overlay)
	if main.sim != _sim:  # a new fight (the pause panel's Restart): the last one's counter and line are not its own
		_sim = main.sim
		clear()
	look_ahead(main.sim)


## The page's rows: [name, values, what it is on now (Callable -> index), take this one (Callable(index))].
## `mode`: the dummy's CPU mode in a one-item array; `set_mode` takes the next one; `main`: the game, for the rows
## that start the fight again.
static func rows(mode: Array[int], set_mode: Callable, main: Node) -> Array:
	var modes: Array = dummy_modes()
	var set_dummy := func(k: int) -> void:
		mode[0] = modes[k][0]
		set_mode.call(mode[0])
	var set_count := func(k: int) -> void:
		if main != null and _before.is_empty():
			_before = {"main": main, "count": main.count, "picks": main.picks.slice(2)}
		for i in range(dummies + 1, k + 2) if main != null else []:
			main.picks[i] = main.picks[1]  # a new one is the first dummy's fighter
		dummies = k + 1
		reset(main)
	var out: Array = [
		["Dummy", modes.map(func(m: Array) -> String: return m[1]),
			func() -> int: return maxi(modes.map(func(m: Array) -> int: return m[0]).find(mode[0]), 0), set_dummy],
		["Dummies", ["1", "2", "3"], func() -> int: return dummies - 1, set_count],
		["Damage", Array(DAMAGE).map(func(d: int) -> String: return damage_name(d)), func() -> int: return DAMAGE.find(damage),
			func(k: int) -> void: damage = DAMAGE[k]]]
	for row: Array in BOT_ROWS:
		if bot.get(row[1]) != null:  # part 3's var: without it the row is not shown
			out.append([row[0], row[2], func() -> int: return int(bot.get(row[1])), func(k: int) -> void: bot.set(row[1], k)])
	out.append(["Speed", Array(SPEED_NAMES), func() -> int: return SPEEDS.find(speed), func(k: int) -> void: speed = SPEEDS[k]])
	out.append(_switch("Frame step", func() -> bool: return frame_step, func(v: bool) -> void: frame_step = v))
	out.append(_switch("Combo counter", func() -> bool: return combo_on, func(v: bool) -> void: combo_on = v, ["on", "off"]))
	out.append(_switch("Inputs", func() -> bool: return inputs_on, func(v: bool) -> void: inputs_on = v))
	out.append(_switch("Launch line", func() -> bool: return line_on, func(v: bool) -> void: line_on = v))
	out.append(_switch("Endless whirls", func() -> bool: return charges_on, func(v: bool) -> void: charges_on = v))
	out.append(_switch("Hit areas", func() -> bool: return boxes, func(v: bool) -> void: boxes = v))
	return out


## An off / on row (`names`: its two values in the row's order).
static func _switch(name: String, now: Callable, take: Callable, names: Array = ["off", "on"]) -> Array:
	return [name, names, func() -> int: return names.find("on" if now.call() else "off"), func(k: int) -> void: take.call(names[k] == "on")]


## The pause panel's training row, over its Restart: "Training options" opens the page. `mode`: the dummy's CPU mode
## now; `set_mode` takes the next one.
static func add_rows(panel: PausePanel, mode: int, set_mode: Callable) -> void:
	var state: Array[int] = [mode]
	var open: Button = panel.row("Training options", Callable(), panel.lines.find(panel._restart_button))
	open.pressed.connect(func() -> void:
		var page := Page.new(rows(state, set_mode, panel.get_parent()))
		page.reset.connect(func() -> void:
			panel.resume.emit()
			reset(panel.get_parent()))
		for part: Control in [panel._canvas, panel._words, panel._warm]:  # the page has its place; its words would shine through
			part.hide()
		(panel._shade.material as ShaderMaterial).set_shader_parameter("hero", Vector3.ZERO)  # no light under the values
		panel.set_process_input(false)  # or it hears the same presses as the page: every row would step twice
		page.tree_exited.connect(func() -> void:
			panel.set_process_input(true)
			for part: Control in [panel._canvas, panel._words, panel._warm]:
				part.show()
			panel._canvas.queue_redraw()
			if is_instance_valid(open) and open.is_inside_tree():
				open.grab_focus())
		panel.add_child(page))  # the panel's child: its keys come here first, and it goes when the panel does


## The page "Training options" over the pause's shade: a label and its value a line, stepped with left and right or
## Enter, the dummies' first; then Reset positions and Back. Esc, Start or the pad's bottom button go back to the pause panel.
class Page extends Menu.ListScreen:
	signal reset

	const VALUE_X := 292.0
	const FIRST := 8  # lines on the first page: the dummies' own

	var _list: Array

	func _init(list: Array) -> void:
		super("TRAINING OPTIONS", "", false)
		layer = 11  # over the pause panel
		pitch = 44.0
		_list = list
		for k in list.size():
			row(_text(k), _step.bind(k, 1)).mouse_filter = Control.MOUSE_FILTER_IGNORE  # its value takes the clicks
		row("Reset positions", reset.emit)
		row("Back", queue_free)
		pages = PackedInt32Array([0, mini(FIRST, list.size() - 1)])
		back.connect(queue_free)

	func _text(k: int) -> String:
		return "%s: %s" % [_list[k][0], _value(k)]

	func _value(k: int) -> String:
		return str(_list[k][1][_list[k][2].call()])

	func _step(k: int, d: int) -> void:
		_list[k][3].call(posmod(_list[k][2].call() + d, _list[k][1].size()))
		for i in _list.size():
			lines[i].text = _text(i)
		lines[k].grab_focus.call_deferred()  # a click beside a button drops the focus
		_canvas.queue_redraw()

	func step_line(k: int, d: int) -> bool:
		if k >= _list.size():
			return false
		Tempest.Sound.play("move")
		_step(k, d)
		return true

	func draw_line(k: int, r: Rect2, on: bool) -> void:
		if k >= _list.size():
			draw_word(r, lines[k].text, 24, Tempest.PLAQUE_INK if on else Tempest.CREAM)
			return
		draw_label(r, _list[k][0], on, lines[k].grab_focus.call_deferred)
		draw_value(r, VALUE_X, _value(k), 24, on, func(d: int) -> void: _step(k, d))

	func hints() -> Array:
		var out: Array = super()
		if chosen < _list.size():
			out[1] = ["Left, right", "change"]
		return out

	func _input(event: InputEvent) -> void:
		var pad := event as InputEventJoypadButton
		if pad != null and pad.button_index == JOY_BUTTON_START and not is_queued_for_deletion():
			get_viewport().set_input_as_handled()  # the pause panel under it would resume the fight
			if event.is_pressed():
				_go_back()
			return
		super(event)


## Over the fight while training is on: the launch line in the world, the combo counter under the word "Training"
## and player 1's inputs down the left edge; and the keys of the fight itself: "." or the pad's Select steps one
## frame with Frame step on, Backspace or Select with Shield held resets the positions.
class Overlay extends Node2D:
	const FONT: Font = Tempest.HEAD

	func _process(_delta: float) -> void:
		if not Training.on:
			queue_free()
		queue_redraw()

	func _unhandled_input(event: InputEvent) -> void:
		var main: Node = get_parent()
		if not Training.on or not event.is_pressed() or event.is_echo() or (main.has_method("_screen_open") and main._screen_open()):
			return
		var key := event as InputEventKey
		var pad := event as InputEventJoypadButton
		var select: bool = pad != null and pad.button_index == JOY_BUTTON_BACK
		var shield: bool = select and "inputs" in main and main.inputs.size() > 0 and InputFrame.held(main.inputs[0], InputFrame.SHIELD)
		if (key != null and key.physical_keycode == KEY_BACKSPACE) or shield:
			get_viewport().set_input_as_handled()
			Training.reset(main)
		elif Training.frame_step and (select or (key != null and key.physical_keycode == KEY_PERIOD)):
			get_viewport().set_input_as_handled()  # the developer's "." would step a second frame
			Training.step()

	func _draw() -> void:
		var zoom: float = 2.0  # view/main.gd VIEW_SCALE: its own px are the world's x2
		if Training.line_on:
			for at in Training.line:  # a dot a frame: the wider apart, the faster he flies
				draw_circle(at * zoom, 2.0, Color(Tempest.CREAM, 0.85))
			if Training.line_ko >= 0:
				_text(Training.line[Training.line_ko] * zoom + Vector2(-8, -6), "KO", 14, Tempest.GOLD)
		draw_set_transform_matrix(get_global_transform().affine_inverse())  # the rest in screen px: the camera moves the world
		if Training.combo_on:
			var s: String = Training.combo_text()
			var hud: Hud = get_parent().hud
			var top: float = 40.0 if hud.debug else 62.0 if hud.hint else 6.0  # under the HUD's corner word, wherever its bands put it (view/hud.gd)
			if hud.debug:
				top += 15 + hud.overlay.size() * 13 + 8
			_text(Vector2(Hud.VIEW.x - 12 - FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x, top + 36), s, 14,
				Tempest.GOLD if Training.combo > 1 else Tempest.CREAM)
		if Training.inputs_on and get_parent().get("pause") == null:  # they stand where the pause has its lines
			for k in Training.seen.size():
				var row: Array = Training.seen[k]
				var at := Vector2(20, 150 + k * 16)
				var dir: Vector2 = Training.key_dir(row[0])
				var colour: Color = Tempest.CREAM if k == 0 else Tempest.MUTED
				if dir == Vector2.ZERO:
					draw_circle(at, 1.5, colour)
				else:  # an arrow drawn, not a letter: the fonts have none
					var tip: Vector2 = at + dir.normalized() * 6
					draw_line(at - dir.normalized() * 6, tip, colour, 1.5)
					for side: float in [2.5, -2.5]:
						draw_line(tip, tip + dir.normalized().rotated(side) * 4, colour, 1.5)
				_text(at + Vector2(14, 5), "%s  %d" % [Training.key_words(row[0]), row[1]], 13, colour)

	func _text(at: Vector2, s: String, size: int, colour: Color) -> void:
		draw_string_outline(FONT, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, Color(Color.BLACK, colour.a))
		draw_string(FONT, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour)
