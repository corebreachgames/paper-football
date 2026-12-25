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
	var turns := [3, 3]
	var had_field_goal := false
	for turn in 6:
		var player := (turn + first) % 2
		var branch := (sequence >> (2 * turn)) & 3
		var outcome: Football.State = [State.SHORT, State.OFF, State.TOUCHDOWN, State.TOUCHDOWN][branch]
		if game.phase != Phase.HANDOFF or game.player != player or game.shot != Shot.REGULAR:
			return false
		if not game.ready_up() or not game.launch() or game.phase != Phase.IN_FLIGHT:
			return false
		turns[player] -= 1
		if game.remaining != turns or not game.resolve_regular(outcome) or game.last_player != player:
			return false
		if branch == 1:
			offs[player] += 1
		elif branch >= 2:
			scores[player] += 6
			offs.fill(0)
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
			if game.offs != offs or game.remaining != turns or game.phase != Phase.IN_FLIGHT:
				return false
			var good := field_good if field else branch == 3
			if good:
				scores[kicker] += 3 if field else 1
			if not game.resolve_kick(good) or game.last_player != kicker:
				return false
		if game.remaining != turns or game.scores != scores or game.offs != offs:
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
		and game.starter == first and game.remaining == [3, 3] and game.offs == [0, 0]
		and game.scores == [0, 0] and game.last_result == Session.Result.NONE and game.winner() == -1)


func _invalid_transitions() -> bool:
	var game := Session.new()
	_check(_fresh(game, 0), "Initial handoff")
	_check(not game.launch() and not game.restart() and not game.cancel_restart(), "Handoff gate")
	_check(not game.resolve_regular(State.OFF) and not game.resolve_kick(true), "No early result")
	_check(game.ready_up() and not game.ready_up() and not game.restart(), "One Ready")
	_check(not game.resolve_regular(State.TOUCHDOWN) and game.remaining == [3, 3], "Unlaunched shot")
	_check(game.launch() and not game.launch() and not game.ready_up(), "One launch")
	_check(not game.resolve_regular(State.READY) and not game.resolve_regular(State.SLIDING),
		"Unfinished motion rejected")
	_check(not game.resolve_kick(true) and not game.restart(), "Wrong result and forced restart")
	_check(game.resolve_regular(State.TOUCHDOWN) and not game.resolve_regular(State.TOUCHDOWN),
		"No duplicate touchdown")
	_check(game.ready_up() and not game.resolve_kick(true) and game.launch(), "Kick requires launch")
	_check(not game.resolve_regular(State.OFF) and not game.launch(), "Cannot treat kick as Off")
	_check(game.resolve_kick(true) and not game.resolve_kick(true), "One kick score")
	_check(game.scores == [7, 0] and game.remaining == [2, 3] and game.offs == [0, 0],
		"Rejected commands left scores and turns intact")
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
			var before := [game.player, game.scores, game.offs, game.remaining].duplicate(true)
			_check(game.request_restart() and game.phase == Phase.CONFIRM_RESTART, "Confirm restart")
			_check(not game.request_restart() and not game.launch() and not game.ready_up()
				and not game.resolve_regular(State.OFF) and not game.resolve_kick(false), "Paused")
			_check(game.cancel_restart() and game.phase == phase and game.shot == shot
				and before == [game.player, game.scores, game.offs, game.remaining], "Resume unchanged")
			_check(game.request_restart() and game.restart() and _fresh(game, 1), "Reset pending shot")
	return true


func _crossings() -> bool:
	var y := Kick.LINE_Y
	for x in [Kick.LEFT, Kick.RIGHT]:
		_check(Kick.judge(Vector2(x, y+1), Vector2(x, y), false) == Kick.Verdict.MISS, "On post")
	_check(Kick.judge(Vector2(188, y+2), Vector2(300, y-8), true) == Kick.Verdict.GOOD,
		"Cross inside then move outside in a single step")
	_check(Kick.judge(Vector2(90, y+2), Vector2(188, y-8), false) == Kick.Verdict.MISS,
		"Cross wide then move inside")
	_check(Kick.judge(Vector2(188, y+1), Vector2(188, y), true) == Kick.Verdict.GOOD, "Reach line")
	_check(Kick.judge(Vector2(188, y+5), Vector2(188, y+1), true) == Kick.Verdict.MISS, "Stop short")
	_check(Kick.judge(Vector2(188, y+5), Vector2(188, y+1), false) == Kick.Verdict.FLYING, "In flight")
	return true
