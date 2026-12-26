extends SceneTree

const Session := preload("res://scripts/match_session.gd")
const Football := preload("res://scripts/football.gd")
const Kick := preload("res://scripts/kick.gd")
const Phase := Session.Phase
const Shot := Session.Shot
const State := Football.State
var failures := 0
var games := 0


func _initialize() -> void:
	_check(_invalid_transitions(), "Invalid transition checks finished")
	_check(_restart_cases(), "Restart checks finished")
	_check(_crossings(), "Crossing checks finished")
	_check(_long_exchange(), "Unlimited handoffs")
	_check(_winning_kicks(), "Winning kicks")
	# Exhaust six-flick openings, then alternate seven-point plays until a winner.
	# Four branches per regular turn: Short, Off, TD + miss, TD + make.
	# A third Off adds a separate branch for the two field goal results.
	for starter in 2:
		for sequence in 4096:
			if not _play(starter, sequence, false):
				_check(false, "Failed match %d starting with %d" % [sequence, starter])
				break
	print("Match rules: %d complete games, %d failures" % [games, failures])
	quit(1 if failures > 0 or games < 8192 else 0)


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 10:
			push_error(label)


func _play(first: int, sequence: int, field_good: bool) -> bool:
	var game := Session.new()
	if first == 1:
		game.request_restart()
		game.restart()
	var scores := [0, 0]
	var offs := [0, 0]
	var had_field_goal := false
	for turn in 12:
		var player := (turn + first) % 2
		var branch := ((sequence >> (2 * turn)) & 3) if turn < 6 else 3
		var outcome: Football.State = [State.SHORT, State.OFF, State.TOUCHDOWN, State.TOUCHDOWN][branch]
		if game.phase != Phase.HANDOFF or game.player != player or game.shot != Shot.REGULAR:
			return false
		if not game.ready_up() or not game.launch() or game.phase != Phase.IN_FLIGHT:
			return false
		if not game.resolve_regular(outcome) or game.last_player != player:
			return false
		if branch == 1:
			offs[player] += 1
		elif branch >= 2:
			scores[player] += 6
			offs.fill(0)
		if game.plays_from_rest() != (outcome == State.SHORT):
			return false
		if game.offs != offs or game.scores != scores:
			return false
		var field: bool = offs[player] == 3
		if branch >= 2 or field:
			var kicker := 1 - player if field else player
			var kind := Shot.FIELD_GOAL if field else Shot.EXTRA_POINT
			if game.phase != Phase.HANDOFF or game.shot != kind or game.player != kicker:
				return false
			if not game.ready_up() or game.offs != offs or not game.launch():
				return false
			if field:
				had_field_goal = true
				offs.fill(0)
			if game.offs != offs or game.phase != Phase.IN_FLIGHT:
				return false
			var good := field_good if field else branch == 3
			if good:
				scores[kicker] += 3 if field else 1
			if not game.resolve_kick(good) or game.last_player != kicker:
				return false
		if game.scores != scores or game.offs != offs:
			return false
		if scores.max() >= 21:
			break
		if game.phase != Phase.HANDOFF or game.winner() != -1:
			return false
	if scores.max() < 21:
		return false
	var winner := -1 if scores[0] == scores[1] else (0 if scores[0] > scores[1] else 1)
	if game.phase != Phase.COMPLETE or game.winner() != winner:
		return false
	if game.launch() or game.ready_up() or game.request_restart() or game.resolve_kick(true) or game.resolve_regular(State.OFF):
		return false
	if not game.restart() or not _fresh(game, 1 - first):
		return false
	games += 1
	if had_field_goal and not field_good:
		return _play(first, sequence, true)
	return true


func _fresh(game: Session, first: int) -> bool:
	return (game.phase == Phase.HANDOFF and game.shot == Shot.REGULAR and game.player == first
		and game.starter == first and not game.plays_from_rest() and game.offs == [0, 0]
		and game.scores == [0, 0] and game.last_result == Session.Result.NONE and game.winner() == -1)


func _long_exchange() -> bool:
	var game := Session.new()
	for n in 1000:
		if game.player != n % 2 or not game.ready_up() or not game.launch():
			return false
		if not game.resolve_regular(State.SHORT) or not game.plays_from_rest():
			return false
	return game.phase == Phase.HANDOFF and game.winner() == -1 and game.scores == [0, 0]


func _winning_kicks() -> bool:
	for good in [false, true]:
		var game := Session.new()
		game.scores[0] = 15
		if not game.ready_up() or not game.launch() or not game.resolve_regular(State.TOUCHDOWN):
			return false
		if game.scores[0] != 21 or game.winner() != -1 or game.shot != Shot.EXTRA_POINT:
			return false
		if not game.ready_up() or not game.launch() or not game.resolve_kick(good):
			return false
		if game.winner() != 0 or game.scores[0] != (22 if good else 21):
			return false
		game = Session.new()
		game.scores[1] = 18
		game.offs[0] = 2
		if not game.ready_up() or not game.launch() or not game.resolve_regular(State.OFF):
			return false
		if game.shot != Shot.FIELD_GOAL or not game.ready_up() or not game.launch() or not game.resolve_kick(good):
			return false
		if game.winner() != (1 if good else -1) or game.player != 1:
			return false
	return true


func _invalid_transitions() -> bool:
	var game := Session.new()
	_check(_fresh(game, 0), "Initial handoff")
	_check(not game.launch() and not game.restart() and not game.cancel_restart(), "Handoff gate")
	_check(not game.resolve_regular(State.OFF) and not game.resolve_kick(true), "No early result")
	_check(game.ready_up() and not game.ready_up() and not game.restart(), "One Ready")
	_check(not game.resolve_regular(State.TOUCHDOWN) and game.winner() == -1, "Unlaunched shot")
	_check(game.launch() and not game.launch() and not game.ready_up(), "One launch")
	_check(not game.resolve_regular(State.READY) and not game.resolve_regular(State.SLIDING),
		"Unfinished motion rejected")
	_check(not game.resolve_kick(true) and not game.restart(), "Wrong result and forced restart")
	_check(game.resolve_regular(State.TOUCHDOWN) and not game.resolve_regular(State.TOUCHDOWN),
		"No duplicate touchdown")
	_check(game.ready_up() and not game.resolve_kick(true) and game.launch(), "Kick requires launch")
	_check(not game.resolve_regular(State.OFF) and not game.launch(), "Cannot treat kick as Off")
	_check(game.resolve_kick(true) and not game.resolve_kick(true), "One kick score")
	_check(game.scores == [7, 0] and game.player == 1 and game.offs == [0, 0],
		"Rejected commands left scores and possession intact")
	return true


func _restart_cases() -> bool:
	for shot in [Shot.REGULAR, Shot.EXTRA_POINT, Shot.FIELD_GOAL]:
		for phase in [Phase.HANDOFF, Phase.READY, Phase.IN_FLIGHT]:
			var game := Session.new()
			for i in 5:
				game.ready_up()
				game.launch()
				if i < 4 or shot == Shot.FIELD_GOAL:
					game.resolve_regular(State.OFF)
				elif shot == Shot.EXTRA_POINT:
					game.resolve_regular(State.TOUCHDOWN)
				else:
					game.resolve_regular(State.SHORT)
			if phase != Phase.HANDOFF:
				game.ready_up()
			if phase == Phase.IN_FLIGHT:
				game.launch()
			var before := [game.player, game.scores, game.offs, game.plays_from_rest()].duplicate(true)
			_check(game.request_restart() and game.phase == Phase.CONFIRM_RESTART, "Confirm restart")
			_check(not game.request_restart() and not game.launch() and not game.ready_up()
				and not game.resolve_regular(State.OFF) and not game.resolve_kick(false), "Paused")
			_check(game.cancel_restart() and game.phase == phase and game.shot == shot
				and before == [game.player, game.scores, game.offs, game.plays_from_rest()], "Resume unchanged")
			_check(game.request_restart() and game.restart() and _fresh(game, 1), "Reset pending shot")
	return true


func _crossings() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2103
	var spacing := Football.DEFAULT_TUNING.post_spacing
	var positions := {}
	var center_hits := 0
	var y := Kick.LINE_Y
	for i in 1000:
		var goal := Kick.new(rng, spacing)
		positions[goal.left] = true
		_check(goal.left >= 24 and goal.right <= Football.TABLE.x - 24, "Uprights stay on the page")
		_check(goal.right - goal.left == spacing and spacing < 136, "Narrow opening")
		for x: float in [goal.left, goal.right]:
			_check(goal.judge(Vector2(x, y+1), Vector2(x, y), false) == Kick.Verdict.MISS, "On post")
		var middle := (goal.left + goal.right) * 0.5
		_check(goal.judge(Vector2(middle, y+1), Vector2(middle, y), true) == Kick.Verdict.GOOD, "Reach line")
		var straight := goal.judge(Vector2(188, y+1), Vector2(188, y-1), false)
		if straight == Kick.Verdict.GOOD:
			center_hits += 1
		_check((straight == Kick.Verdict.GOOD) == (goal.left < 188 and goal.right > 188),
			"Straight shot depends on placement")
	_check(positions.size() > 100 and center_hits > 0 and center_hits < 1000, "Targets vary horizontally")
	print("Kick sample: %d positions, %d/1000 straight shots good" % [positions.size(), center_hits])
	var kick := Kick.new(rng, spacing)
	var x := (kick.left + kick.right) * 0.5
	_check(kick.judge(Vector2(x, y+2), Vector2(x+112, y-8), true) == Kick.Verdict.GOOD,
		"Cross inside then move outside in a single step")
	_check(kick.judge(Vector2(x-98, y+2), Vector2(x, y-8), false) == Kick.Verdict.MISS,
		"Cross wide then move inside")
	_check(kick.judge(Vector2(x, y+5), Vector2(x, y+1), true) == Kick.Verdict.MISS, "Stop short")
	_check(kick.judge(Vector2(x, y+5), Vector2(x, y+1), false) == Kick.Verdict.FLYING, "In flight")
	return true
