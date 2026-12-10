extends SceneTree
## The roster fighter select picking, for the owner's sample: two people and a CPU; the coins move, drop, and READY TO
## FIGHT sweeps in. Record it with:
##   godot --path . --fixed-fps 60 --write-movie <dir>/f.png -s res://tools/art/ui/roster_shots.gd -- out=x

var screen: FighterSelect


func _initialize() -> void:
	screen = FighterSelect.new(PackedStringArray(["gladiator", "gladiator", "gladiator", "gladiator"]),
		func() -> Array[bool]: return [false, false, true])
	screen.colours = [Color(0.85, 0.2, 0.2), Color(0.25, 0.4, 0.9), Color.YELLOW, Color.GREEN]
	root.add_child(screen)
	_run.call_deferred()


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _push(p: int, x: int) -> void:  # one stick push or a button: the real reader sends neutral the next frame
	screen.feed(p, InputFrame.pack(0, x, 0) if x != 0 else InputFrame.NEUTRAL | InputFrame.ATTACK)
	await _wait(1)


func _run() -> void:
	await _wait(40)
	await _push(1, 127)
	await _wait(30)
	await _push(0, 127)
	await _wait(30)
	await _push(0, -127)
	await _wait(30)
	await _push(0, 0)  # P1 picks the Gladiator: his coin drops
	await _wait(40)
	await _push(1, 0)  # P2 picks the Ronin: everyone is ready
	await _wait(150)
	quit()
