class_name Training
extends RefCounted
## Training (the menu's Training): one fight that does not end, against a dummy, to try a fighter's moves. No
## countdown, no clock, 99 stocks. The pause panel gets its rows (add_rows): what the dummy does (the CPU modes that
## were the developer's F6), the damage he is kept at, and the hit areas (the developer's F1 boxes, without its text).
## Offline only: it sets a fighter's damage from the view, which no online match may do. view/main.gd holds the hooks.

const LIVES := 99  # the HUD writes "x99": nobody runs out
const DUMMY: Array[int] = [Bot.Mode.STAND, Bot.Mode.SHIELD, Bot.Mode.FIGHT, Bot.Mode.OFF]  # the row's order; it starts on the first
const DUMMY_NAMES: PackedStringArray = ["player 2 plays him", "stands", "shields", "fights"]  # by Bot.Mode
const DAMAGE: PackedInt32Array = [-1, 0, 50, 100, 150]  # % the dummy is put back to whenever he stands; -1 = as dealt

static var on := false
static var boxes := false  # the hit areas are drawn
static var damage := -1  # one of DAMAGE


## Training begins: its own settings, fresh. Returns the dummy's CPU mode.
static func start() -> int:
	on = true
	boxes = false
	damage = -1
	return DUMMY[0]


## Training is left: the next fight meets a CPU that fights (the mode is a static of view/main.gd and would stay).
static func leave() -> int:
	on = false
	boxes = false
	return Bot.Mode.FIGHT


static func damage_name(d: int) -> String:
	return "as dealt" if d < 0 else "%d%%" % d


## Before a step: every dummy (`cpu[i]`) who stands idle is put back to the damage picked.
static func hold_damage(sim: Sim, cpu: Array[bool]) -> void:
	if not on or damage < 0:
		return
	for i in mini(sim.fighters.size(), cpu.size()):
		var f: Fighter = sim.fighters[i]
		if cpu[i] and f.state == Fighter.State.IDLE:
			f.percent = damage * 1000


## The pause panel's training rows, over its Restart: Dummy and Damage, then Hit areas. `mode`: the dummy's CPU mode
## now; `set_mode` takes the next one.
static func add_rows(panel: PausePanel, mode: int, set_mode: Callable) -> void:
	var at: int = panel._restart_button.get_index()
	panel.box.add_theme_constant_override("separation", 5)  # two rows more, and still above the hint line
	(panel.box.get_child(1) as Control).visible = false  # the divider
	var state: Array[int] = [mode]
	var first := HBoxContainer.new()
	var second := HBoxContainer.new()
	for row: HBoxContainer in [second, first]:
		panel.box.add_child(row)
		panel.box.move_child(row, at)
	var dummy: Button = _button(first, "Dummy: " + DUMMY_NAMES[mode])
	dummy.pressed.connect(func() -> void:
		state[0] = DUMMY[(DUMMY.find(state[0]) + 1) % DUMMY.size()]
		set_mode.call(state[0])
		dummy.text = "Dummy: " + DUMMY_NAMES[state[0]])
	var hurt: Button = _button(second, "Damage: " + damage_name(damage))
	hurt.pressed.connect(func() -> void:
		damage = DAMAGE[(DAMAGE.find(damage) + 1) % DAMAGE.size()]
		hurt.text = "Damage: " + damage_name(damage))
	var areas: Button = _button(second, "Hit areas: " + ("on" if boxes else "off"))
	areas.pressed.connect(func() -> void:
		boxes = not boxes
		areas.text = "Hit areas: " + ("on" if boxes else "off"))


static func _button(row: HBoxContainer, text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b)
	return b
