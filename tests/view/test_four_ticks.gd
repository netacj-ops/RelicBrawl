extends GutTest
## The ticks4 trial (net/net_game.gd CATCH_UP_TRIAL, view/main.gd _show): off, every tick lays the screen out as
## before; on, online, a tick only notes it and the drawn frame does it once.

var _controls_path := ""


func before_all() -> void:
	_controls_path = Bindings.path
	Bindings.path = "user://test_four_ticks_%d.json" % OS.get_process_id()  # never the owner's user://controls.json


func after_each() -> void:
	NetGame.four_ticks = false


func after_all() -> void:
	if FileAccess.file_exists(Bindings.path):
		DirAccess.remove_absolute(Bindings.path)
	Bindings.path = _controls_path
	Bindings.players = Bindings.defaults()


func test_the_screen_is_laid_out_once_a_drawn_frame_only_under_the_trial_and_online() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	assert_false(NetGame.four_ticks, "off by default")
	game._go_online("", LoopbackTransport.new(LoopbackTransport.hub(1, 0, 0, 0), 0))
	game._physics_process(0.0)
	assert_false(game._show_due, "off: laid out on the tick, as before")
	NetGame.four_ticks = true
	var shown: int = game.hud._results_for
	game.hud.results = true  # Hud.tick() counts while it is true: a sign that the layout ran
	for t in 4:
		game._physics_process(0.0)
	assert_true(game._show_due, "on: four ticks, none laid out")
	assert_eq(game.hud._results_for, shown)
	game._process(0.0)
	assert_false(game._show_due)
	assert_eq(game.hud._results_for, shown + 1, "the drawn frame laid it out")
	game._process(0.0)
	assert_false(game._show_due, "and once only")
