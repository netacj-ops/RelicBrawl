extends GutTest
## A win that is only a guess decides nothing (net/rollback.gd decided(), docs/net/DESIGN.md §3): the rematch waits
## for the win every peer will see. Tuning.new() and the fixture moveset, like tests/net/test_rollback.gd.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const N := InputFrame.NEUTRAL
const JUMP := N | InputFrame.JUMP


func test_a_guessed_win_decides_nothing_until_the_real_inputs_confirm_it() -> void:
	var r := Rollback.new(Sim.new(2, 5, 1, Tuning.new(), Fixture.moves()), 0, 0)
	r.bot = Bot.think.bind(Bot.Mode.FIGHT)
	var him: Fighter = r.sim.fighters[1]
	him.spawn(40, r.sim.tuning.blast_bottom - 5)  # left of the stage, 5 px above the bottom line, falling, on his last life, his air jump unused
	him.vy = 600
	# Nothing has come from him: his input is guessed neutral, and the guess drops him past the line.
	while r.sim.winner() == -1 and r.sim.frame < Rollback.MAX_ROLLBACK:
		r.tick(N)
	assert_eq(r.sim.winner(), 0, "the guess: he fell out")
	assert_false(r.decided(), "a guessed win decides nothing")
	# His real inputs arrive: he jumped on frame 0.
	for f in r.sim.frame:
		r._add_remote(1, f, JUMP)
	assert_false(r.decided(), "nor once they are here but the wrong guess is not re-stepped yet")
	r.tick(N)
	assert_eq(r.sim.winner(), -1, "the real input: he is still in the air")
	assert_false(r.decided())
	# He falls out for real, every input here as it is played.
	while r.sim.winner() == -1 and r.sim.frame < 600:
		r._add_remote(1, r.sim.frame, JUMP)
		r.tick(N)
	assert_eq(r.sim.winner(), 0, "the real win")
	assert_true(r.decided(), "every input up to the win is real: it stands on every peer")


func test_a_guessed_win_starts_no_rematch() -> void:
	var hub := LoopbackTransport.hub(31, 2, 2, 50)
	var games: Array[NetGame] = []
	for seat in 2:
		games.append(NetGame.new(Tuning.new(), Fixture.moves(), LoopbackTransport.new(hub, seat), Bot.think.bind(Bot.Mode.FIGHT)))
	for t in 200:
		if t == 60:
			games[0].confirm()  # the host starts the match
		LoopbackTransport.step(hub)
		for g in games:
			g.tick(N)
	var first: Rollback = games[0].session
	assert_gt(first.sim.frame, 60, "the match runs")
	first.sim.fighters[1].lives = 0  # the host's own sim shows a winner that no confirmed frame has
	games[0].confirm()
	assert_eq(games[0].session, first, "the host's Enter on a guessed win: no new match")
	games[0]._control(1, {"again": 1.0})
	assert_eq(games[0].session, first, "nor on the guest's asking")


## NetGame reads the packets before the session re-steps: the very packet that takes a guessed win back must not
## reopen the room (decision 167) in the middle of the match.
func test_a_win_taken_back_by_its_own_packet_does_not_reopen_the_room() -> void:
	var hub := LoopbackTransport.hub(31, 2, 2, 50)
	var games: Array[NetGame] = []
	for seat in 2:
		games.append(NetGame.new(Tuning.new(), Fixture.moves(), LoopbackTransport.new(hub, seat), Bot.think.bind(Bot.Mode.FIGHT)))
	for t in 100:
		if t == 60:
			games[0].confirm()
		LoopbackTransport.step(hub)
		for g in games:
			g.tick(N)
	var r := Rollback.new(Sim.new(2, 5, 1, Tuning.new(), Fixture.moves()), 0, 0)
	r.match_id = 99  # none of the old match's packets count
	var him: Fighter = r.sim.fighters[1]
	him.spawn(40, r.sim.tuning.blast_bottom - 5)  # as above: the guess drops him past the line, his real jump does not
	him.vy = 600
	games[0].session = r
	while r.sim.winner() == -1 and r.sim.frame < Rollback.MAX_ROLLBACK:
		games[0].tick(N)
	assert_eq(r.sim.winner(), 0, "the guess: he fell out")
	for f in r.sim.frame:
		r._add_remote(1, f, JUMP)
	games[0].tick(N)
	assert_eq(r.sim.winner(), -1, "taken back: the match goes on")
	assert_false(games[0]._reopened, "and the room stays shut")
