extends SceneTree

## Repeatable pointer traces through the real gesture, simulation and scoring code.
const Football := preload("res://scripts/football.gd")
const Flick := preload("res://scripts/flick.gd")
const STEP := 1.0 / 120.0

var failed := false
var rows := 0
var tuning := Football.DEFAULT_TUNING
var verify := false
var edge_scores := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "--baseline" in args:
		tuning = Football.Tuning.new()
	verify = "--verify" in args
	print("case,start_x,start_y,swipe_u_s,aim_deg,contact_x,samples,release_lag_ms,distance_u,turn_deg,seconds,outcome,end_x,end_y,drag_ms,lift_travel_u")
	if "--sweep" in args:
		for speed in range(950, 1250):
			_shot("sweep", speed, 0, 0, Football.START, 9, 0, 130)
		failed = failed or rows != 300
	else:
		_suite()
		failed = failed or rows != 96
		if verify and edge_scores < 30:
			push_error("Only %d/45 edge shots scored" % edge_scores)
			failed = true
	quit(1 if failed else 0)


func _suite() -> void:
	for speed in [0, 60, 80, 100, 160, 240, 400, 700, 900, 1080, 1200, 1600, 2600]:
		_shot("straight", speed)
	for offset in [-20, -6, 6, 20]:
		_shot("spin", 700, 0, offset)
	for side in [-1, 1]:
		_shot("diagonal", 700, 20 * side, 6 * side)
		_shot("side_exit", 900, 45 * side, 0, Vector2(188 + 80 * side, 464))
		_shot("near", 520, 8 * side, 0, Vector2(188 - 60 * side, 230))
		_shot("deep", 1280, 9 * side, 0, Vector2(188 - 80 * side, 536))
	for speed in [1000, 1040, 1080, 1120, 1160]:
		for aim in [-6, 0, 6]:
			for offset in [-6, 0, 6]:
				_shot("edge", speed, aim, offset)
	for samples in [5, 9, 18]:
		for delay in [0, 8, 16, 40, 140]:
			_shot("release", 1080, 0, 0, Football.START, samples, delay)
	for duration in [60, 80, 100, 120]:
		_shot("light", 100, 0, 0, Football.START, 9, 0, duration)
	for extra in [0.5, 0.6, 1.0, 2.0, 4.0, 8.0, 17.28]:
		_shot("lift", 1080, 0, 0, Football.START, 9, 16, 150, extra)


func _shot(label: String, speed: float, aim: float = 0, contact_x: float = 0,
		start: Vector2 = Football.START, samples: int = 9, lag_ms: int = 0,
		drag_ms: int = 150, extra: float = 0.0) -> void:
	var ball := Football.new(tuning)
	ball.center = start
	var flick := Flick.new()
	var contact := start + Vector2(contact_x, 6)
	var duration := drag_ms / 1000.0
	var direction := Vector2.UP.rotated(deg_to_rad(aim))
	var swipe := direction * speed * duration
	flick.begin(0, contact, 0, ball)
	for i in range(1, samples + 1):
		var fraction := float(i) / samples
		flick.sample(0, contact + swipe * fraction, duration * fraction, ball)
	flick.finish(0, contact + swipe + direction * extra, duration + lag_ms / 1000.0, ball)
	var ticks := 0
	while ball.state == Football.State.SLIDING and ticks < 1200:
		ball.step(STEP)
		ticks += 1
	if ball.state == Football.State.SLIDING or not ball.center.is_finite() or not is_finite(ball.angle):
		failed = true
		push_error("Invalid trajectory for %s at %s" % [label, speed])
	var distance := start.distance_to(ball.center)
	var turn := rad_to_deg(ball.angle)
	print("%s,%d,%d,%d,%d,%d,%d,%d,%.3f,%.3f,%.4f,%s,%.3f,%.3f,%d,%.2f" % [
		label, start.x, start.y, speed, aim, contact_x, samples, lag_ms,
		distance, turn, ticks * STEP, Football.State.keys()[ball.state],
		ball.center.x, ball.center.y, drag_ms, extra])
	rows += 1
	if not verify:
		return
	# Broad movement targets leave room for tuning after device playtests.
	var ok := true
	match label:
		"straight":
			if speed <= 60:
				ok = ball.state == Football.State.READY
			elif speed == 700:
				ok = absf(distance - Football.TABLE.y * 0.5) < 14.2
			elif speed == 1080:
				ok = ball.state == Football.State.TOUCHDOWN
			elif speed >= 1200:
				ok = ball.state == Football.State.OFF
		"light":
			ok = distance == 0.0 if drag_ms == 60 else distance > 0.0 and distance < 22.0
		"spin":
			ok = turn * contact_x < 0 and (absf(contact_x) > 6 or absf(turn) < 18.0)
		"edge":
			if ball.state == Football.State.TOUCHDOWN:
				edge_scores += 1
		"release", "lift":
			if lag_ms <= 16:
				ok = ball.state == Football.State.TOUCHDOWN
			elif lag_ms == 140:
				ok = ball.state == Football.State.READY
			else:
				ok = ball.state == Football.State.SHORT
		"near", "deep":
			ok = ball.state == Football.State.TOUCHDOWN
		"side_exit":
			ok = ball.state == Football.State.OFF
	if not ok:
		failed = true
		push_error("Movement target missed on shot %d (%s)" % [rows, label])
