extends "res://view/main.gd"
# The game itself, fed by the film: `brain` says each player's input for fight frame `at`, from the sim alone, so the
# same fight plays at every lighting level.
var brain := Callable()
var at := 0
func _advance() -> void:
	if not brain.is_valid(): return
	var want: Array = brain.call(sim, at)
	for i in count: inputs[i] = want[i] if i < want.size() else InputFrame.NEUTRAL
	at += 1
	sim.step(inputs)
	_after_step()
func _process(delta: float) -> void:
	super(delta)
	hud.tags = PackedStringArray()  # no name plates in the film
