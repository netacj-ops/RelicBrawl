class_name SquireScreen
extends Menu.ListScreen
## The first player's Squire (view/squire.gd; the Profile page's Squire): which fighter he is, his level, a fight against him, and
## whether he goes on learning. Another fighter is another Squire, from level 1: that is asked first.

signal play

const ASK := "Start again at level 1"

var _roster: PackedStringArray = Ladder.roster()
var _who := ""  # the fighter on show
var _card: SquireCard = null


func _init() -> void:
	var q: Squire = SquireKeep.mine()
	_who = q.fighter if q != null else Profile.best(Profile.look(Profile.name_of()))
	if not _who in _roster:
		_who = _roster[0]
	super("SQUIRE", "", true, 0.0)
	top = 226.0
	pitch = 50.0
	_rows()
	_deal()


## His card, or the one he would begin with.
func _deal() -> void:
	if _card != null:
		_card.queue_free()
	var q: Squire = SquireKeep.mine()
	var me: String = Profile.name_of()
	_card = SquireCard.new(q if q != null and q.fighter == _who else Squire.new(_who), me if me != "" else "P1",
			FighterSelect._main().alt_look(_who, Profile.colour(me, _who)))
	_card.position = Vector2(StageView.SCREEN.x - _card.size.x - 14.0, 14.0)
	add_child(_card)


func _rows() -> void:
	var q: Squire = SquireKeep.mine()
	row("Fighter", _step.bind(1)).mouse_filter = Control.MOUSE_FILTER_IGNORE  # its two arrows take the clicks
	if q == null:
		row("Take as Squire", _take)
	elif q.fighter != _who:
		row(ASK, _take)
	else:
		row("Spar", func() -> void:
			SoloScreen.leave()
			SquireKeep.spar = true
			play.emit())
		row("Learning", _pause)


func _again(at: int) -> void:
	drop()
	_rows()
	link()
	lines[at].grab_focus()
	_canvas.queue_redraw()


func _take() -> void:
	SquireKeep.choose(_who)
	_deal()
	_again(1)


func _pause() -> void:
	SquireKeep.mine().paused = not SquireKeep.mine().paused
	SquireKeep.save_file()
	_canvas.queue_redraw()


func _step(d: int) -> void:
	_who = _roster[posmod(_roster.find(_who) + d, _roster.size())]
	_deal()
	_again.call_deferred(0)  # not while the line's own press is still being told


func step_line(k: int, d: int) -> bool:
	if k != 0 and lines[k].text != "Learning":
		return false
	Tempest.Sound.play("move")
	if k == 0:
		_step(d)
	else:
		_pause()
	return true


func draw_head(_p: int) -> void:
	var q: Squire = SquireKeep.mine()
	if q == null:
		_pixels(LABEL_X, 104.0, "He learns from you, and fights more and more like you", Tempest.CREAM)
		_pixels(LABEL_X, 142.0, "The fighter of your first fight becomes yours. Or choose now", QUIET)
	elif q.fighter != _who:
		_pixels(LABEL_X, 104.0, "Your Squire: %s, level %d" % [FighterSelect.shown(q.fighter), q.level()], Tempest.CREAM)
		_pixels(LABEL_X, 142.0, "With another fighter he forgets all he has learned", Tempest.GOLD)
	else:
		_carve(LABEL_X, 112.0, "Level %d" % q.level(), 40, Tempest.GOLD)
		_pixels(LABEL_X, 160.0, "He learns whenever you play %s" % FighterSelect.shown(_who), QUIET)


func draw_line(k: int, r: Rect2, on: bool) -> void:
	match lines[k].text:
		"Fighter":
			draw_label(r, "Fighter", on, lines[0].grab_focus.call_deferred)
			draw_value(r, 240.0, FighterSelect.shown(_who), 28, on, _step)
		"Learning":
			draw_label(r, "Learning", on, Callable())
			_pixels(240.0, r.get_center().y, "paused" if SquireKeep.mine().paused else "on", Tempest.CREAM)
		_:
			super(k, r, on)
