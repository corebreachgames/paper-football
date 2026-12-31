extends RefCounted
## One regular flick per possession. Bonus kicks never advance the turn order.

const Football := preload("res://scripts/football.gd")
const DEFAULT_TARGET := 42
const OFF_LIMIT := 3
const TOUCHDOWN_POINTS := 6

enum Phase { HANDOFF, READY, IN_FLIGHT, CONFIRM_RESTART, COMPLETE }
enum Shot { REGULAR, EXTRA_POINT, FIELD_GOAL }
enum Result { NONE, SHORT, OFF, TOUCHDOWN, GOOD, MISS }

var target_score := DEFAULT_TARGET
var phase := Phase.HANDOFF
var shot := Shot.REGULAR
var starter := 0
var player := 0
var scores: Array[int] = [0, 0]
var offs: Array[int] = [0, 0]
var last_result := Result.NONE
var last_player := -1
var last_points := 0
var _next_regular := 0
var _before_confirm := Phase.HANDOFF


func restore_handoff(data: Dictionary) -> void:
	target_score = int(data.target_score)
	starter = int(data.starter)
	player = int(data.player)
	shot = int(data.shot) as Shot
	for i in 2:
		scores[i] = int(data.scores[i])
		offs[i] = int(data.offs[i])
	last_result = int(data.last_result) as Result
	last_player = int(data.last_player)
	last_points = int(data.last_points)
	# A field goal leaves the kicker on offense. An extra point passes the turn.
	_next_regular = 1 - player if shot == Shot.EXTRA_POINT else player
	phase = Phase.HANDOFF


func ready_up() -> bool:
	if phase != Phase.HANDOFF:
		return false
	phase = Phase.READY
	return true


func plays_from_rest() -> bool:
	return shot == Shot.REGULAR and last_result == Result.SHORT


func launch() -> bool:
	if phase != Phase.READY:
		return false
	if shot == Shot.REGULAR:
		_next_regular = 1 - player
	elif shot == Shot.FIELD_GOAL:
		offs.fill(0)
	phase = Phase.IN_FLIGHT
	return true


func resolve_regular(outcome: Football.State) -> bool:
	if phase != Phase.IN_FLIGHT or shot != Shot.REGULAR:
		return false
	match outcome:
		Football.State.TOUCHDOWN:
			offs.fill(0)
			_record(Result.TOUCHDOWN, TOUCHDOWN_POINTS)
			shot = Shot.EXTRA_POINT
			phase = Phase.HANDOFF
		Football.State.OFF:
			offs[player] += 1
			_record(Result.OFF, 0)
			if offs[player] == OFF_LIMIT:
				player = 1 - player
				shot = Shot.FIELD_GOAL
				phase = Phase.HANDOFF
			else:
				_next_turn()
		Football.State.SHORT:
			_record(Result.SHORT, 0)
			_next_turn()
		_:
			return false
	return true


func kick_points() -> int:
	match shot:
		Shot.EXTRA_POINT:
			return 1
		Shot.FIELD_GOAL:
			return 3
	return 0


func resolve_kick(good: bool) -> bool:
	if phase != Phase.IN_FLIGHT or shot == Shot.REGULAR:
		return false
	_record(Result.GOOD if good else Result.MISS, kick_points() if good else 0)
	_next_turn()
	return true


func _record(result: Result, points: int) -> void:
	last_player = player
	last_result = result
	last_points = points
	scores[player] += points


func _next_turn() -> void:
	shot = Shot.REGULAR
	# Only a resolved kick can finish a scoring play, even when six was enough.
	if scores[player] >= target_score:
		phase = Phase.COMPLETE
	else:
		player = _next_regular
		phase = Phase.HANDOFF


func winner() -> int:
	if phase != Phase.COMPLETE or scores[0] == scores[1]:
		return -1
	return 0 if scores[0] > scores[1] else 1


func request_restart() -> bool:
	if phase == Phase.CONFIRM_RESTART or phase == Phase.COMPLETE:
		return false
	_before_confirm = phase
	phase = Phase.CONFIRM_RESTART
	return true


func cancel_restart() -> bool:
	if phase != Phase.CONFIRM_RESTART:
		return false
	phase = _before_confirm
	return true


func restart() -> bool:
	if phase != Phase.CONFIRM_RESTART and phase != Phase.COMPLETE:
		return false
	starter = 1 - starter
	player = starter
	_next_regular = starter
	scores.fill(0)
	offs.fill(0)
	last_result = Result.NONE
	last_player = -1
	last_points = 0
	shot = Shot.REGULAR
	phase = Phase.HANDOFF
	return true
