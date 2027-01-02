class_name ClimbScreen
extends Menu.ListScreen
## Squire Conquest's page (view/squire_climb.gd): how many stand above him, what his Squire did while he was away, and the way in.

signal play

var _n: SquireClimb = SquireClimb.now


func _init() -> void:
	Packs.hurry(TowerScreen.PACK)
	super("SQUIRE CONQUEST", "", true, 0.0)
	top = 300.0
	pitch = 50.0
	row("Climb", _climb)
	row("The world's best", func() -> void: Menu.over(self, TopScreen.new()))
	var q: Squire = SquireKeep.mine()
	if q != null:
		var name: String = Profile.name_of()
		var card := SquireCard.new(q, name, FighterSelect._main().alt_look(q.fighter, Profile.colour(name, q.fighter)))
		card.position = Vector2(StageView.SCREEN.x - card.size.x - 14.0, 14.0)
		add_child(card)
	if _n != null:
		_n.told.connect(_canvas.queue_redraw)
		_n.look()


func _climb() -> void:
	if _n == null or _n.busy() or _n.foe.is_empty() or SquireKeep.mine() == null:
		return
	SoloScreen.leave()
	SquireClimb.on = true
	play.emit()


func draw_head(_p: int) -> void:
	if _n == null or _n.me.is_empty():
		_pixels(LABEL_X, 112.0, SquireClimb.AWAY if _n == null else _n.said if _n.said != "" else "...", Tempest.CREAM)
		return
	_carve(LABEL_X, 112.0, SquireClimb.heading(_n.above()), 30, Tempest.GOLD)
	_pixels(LABEL_X, 150.0, "Place %d of %d" % [_n.me.place, _n.all] + ("" if _n.away.x == 0 else "      %s %d since your last visit" % ["Up" if _n.away.x > 0 else "Down", absi(_n.away.x)]), Tempest.CREAM)
	var fought: int = _n.away.y + _n.away.z
	_pixels(LABEL_X, 180.0, "Beat the next above and you go up. Lose and you go down" if fought <= 0
			else "While you were away he fought %d time%s, and won %d" % [fought, "" if fought == 1 else "s", _n.away.y], QUIET)
	if not _n.foe.is_empty():
		_pixels(LABEL_X, 224.0, "Next: %s, %s, level %d" % [SquireClimb.whose(_n.foe), FighterSelect.shown(_n.foe.fighter), _n.foe.level], QUIET)
	if _n.said != "":
		_pixels(LABEL_X, 254.0, _n.said, Tempest.GOLD)
