extends SceneTree
## Records a real CPU match, Gladiator against Ronin, for the title's background fight (view/title_screen.gd; the
## owner: "record a real cpu fight to use"). The game's own sim and bots play it; view/main.gd's _anim() names each
## frame's animation, as in a fight. Nothing is drawn. Writes art/ui/title/duel.json: per tick, per fighter,
## [anim (an index into "anims"), anim frame, facing, x, y (world px, x10), shake] or [] while he is not shown.
##   godot --headless --path . -s res://tools/art/ui/record_duel.gd -- cpu=1,2 lives=2 seed=N
## It keeps the first SECONDS of play, or up to the KO that ends it.

const SECONDS := 75
const OUT := "res://art/ui/title/duel.json"


var game: Node2D


func _initialize() -> void:
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	_run.call_deferred()


func _run() -> void:
	await process_frame  # the game's _ready has run: its sim and tuning exist
	game.picks = PackedStringArray(["gladiator", "ronin", "gladiator", "gladiator"])
	game._restart()
	game.sim.start_left = 0  # no countdown in the title duel
	var anims := PackedStringArray()
	var ticks: Array = []
	var hits := 0
	for n in SECONDS * 60:
		game._advance()
		var row: Array = []
		for i in 2:
			var f: Fighter = game.sim.fighters[i]
			var won: bool = game.sim.winner() == i
			if f.state == Fighter.State.OUT or (not won and f.state == Fighter.State.RESPAWN and f.state_frame < Fighter.RESPAWN_GONE):
				row.append([])
				continue
			var a: Array = game._anim(i, f)
			if not anims.has(a[0]):
				anims.append(a[0])
			var y := float(f.y) / Fighter.SUB
			if f.state == Fighter.State.RESPAWN and not won:
				y -= Hud.respawn_lift(f)
			hits += 1 if f.hitlag == 1 else 0
			row.append([anims.find(a[0]), int(a[1]), int(a[2]), roundi(float(f.x) / Fighter.SUB * 10), roundi(y * 10), 1 if a[3] and f.hitlag > 0 else 0])
		ticks.append(row)
		if game.sim.winner() != -1 and game.sim.frame - game._won_at > 90:
			break
	var file := FileAccess.open(OUT, FileAccess.WRITE)
	file.store_string(JSON.stringify({"anims": anims, "ticks": ticks}))
	print("recorded %d ticks, %d hit moments, winner %d, lives %s" % [ticks.size(), hits, game.sim.winner(), [game.sim.fighters[0].lives, game.sim.fighters[1].lives]])
	quit()
