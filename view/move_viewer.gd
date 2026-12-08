extends Node2D
## Move viewer: play any warrior's animations at game speed, to judge how they look and feel (PLAN §12.6).
##   godot --path . res://view/move_viewer.tscn [-- warrior=ronin anim=fsmash kind=bare]
## Up/Down warrior, Left/Right animation, Space pause, , and . step a frame, S quarter speed, B bare body + items.

const PAUSE_AFTER := 20  # frames a one-shot animation waits before it restarts

var warrior_names: PackedStringArray = []
var anim_names: PackedStringArray = []
var w := 0
var a := 0
var kind := "full"
var frame := 0.0
var playing := true
var slow := false
var player: DollPlayer
var drawn: FramePlayer


func _ready() -> void:
	var reg: Dictionary = Doll.warriors().warriors
	for n: String in reg:
		if not (reg[n].full as Array).is_empty():
			warrior_names.append(n)
	var want_anim := ""
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=")
		if kv[0] == "warrior":
			w = maxi(warrior_names.find(kv[1]), 0)
		elif kv[0] == "anim":
			want_anim = kv[1]
		elif kv[0] == "kind":
			kind = kv[1]
	_load()
	a = maxi(anim_names.find(want_anim), 0)


func _load() -> void:
	if player:
		player.doll.queue_free()
		drawn.queue_free()
	drawn = FramePlayer.new(warrior_names[w])
	drawn.position = Vector2(480, 430)
	drawn.scale = Vector2(3, 3)
	add_child(drawn)
	player = DollPlayer.new(warrior_names[w], kind)
	player.doll.position = Vector2(480, 430)
	player.doll.scale = Vector2(3, 3)
	add_child(player.doll)
	anim_names = PackedStringArray(drawn.anims.keys())  # drawn frames first
	for n: String in DollAnim.library(Doll.warriors().warriors[warrior_names[w]].anims):
		if not drawn.anims.has(n):
			anim_names.append(n)
	for lib in DollPlayer.SHARED:
		for n: String in DollAnim.library(lib):
			if not anim_names.has(n):
				anim_names.append(n)
	a = clampi(a, 0, maxi(anim_names.size() - 1, 0))
	frame = 0.0


func _physics_process(_delta: float) -> void:
	if anim_names.is_empty():
		return
	var anim := _entry()
	if playing:
		frame += 0.25 if slow else 1.0
		var end := float(anim.get("len", 1)) + (0.0 if anim.get("loop", false) else float(PAUSE_AFTER))
		if frame >= end:
			frame = 0.0
	drawn.visible = drawn.play(anim_names[a], int(frame))
	player.doll.visible = not drawn.visible
	if not drawn.visible:
		player.show(anim_names[a], frame)
	queue_redraw()


## The animation's data: the drawn frames' entry when there is one, else the paper doll's.
func _entry() -> Dictionary:
	return drawn.anims[anim_names[a]] if drawn.anims.has(anim_names[a]) else player.find(anim_names[a])


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed):
		return
	match (event as InputEventKey).physical_keycode:
		KEY_UP, KEY_DOWN:
			w = posmod(w + (1 if event.physical_keycode == KEY_DOWN else -1), warrior_names.size())
			_load()
		KEY_LEFT, KEY_RIGHT:
			a = posmod(a + (1 if event.physical_keycode == KEY_RIGHT else -1), maxi(anim_names.size(), 1))
			frame = 0.0
		KEY_SPACE:
			playing = not playing
		KEY_COMMA, KEY_PERIOD:
			playing = false
			frame = maxf(frame + (1.0 if event.physical_keycode == KEY_PERIOD else -1.0), 0.0)
		KEY_S:
			slow = not slow
		KEY_B:
			kind = "bare" if kind == "full" else "full"
			_load()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 540), Color("b0b0ba"))
	draw_line(Vector2(0, 430), Vector2(960, 430), Color("6e6e7a"))
	if anim_names.is_empty():
		return
	var anim := _entry()
	var f := int(frame)
	var active := false
	for win: Array in anim.get("active", []):
		active = active or (f >= int(win[0]) and f <= int(win[1]))
	var text := "%s (%s)   %s   frame %d / %d%s%s" % [warrior_names[w], "drawn frames" if drawn.anims.has(anim_names[a]) else "paper doll " + kind, anim_names[a], f, int(anim.get("len", 0)),
		"   ACTIVE" if active else "", "   quarter speed" if slow else ""]
	draw_string(ThemeDB.fallback_font, Vector2(12, 22), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.RED if active else Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(12, 528), "Up/Down warrior   Left/Right animation   Space pause   , . step   S slow   B bare body + items",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.8))
