extends RefCounted

enum State { READY, SLIDING, SHORT, TOUCHDOWN, OFF }

# The table stays fixed. Player 1 attacks y = 0, Player 2 attacks y = TABLE.y.
const TABLE := Vector2(376, 568)
const START := Vector2(188, 464)
const Tuning := preload("res://scripts/football_tuning.gd")
const DEFAULT_TUNING := preload("res://resources/football_tuning.tres")
const EDGE_TOLERANCE := 0.001

var tuning: Tuning
var center := START
var angle := 0.0
var velocity := Vector2.ZERO
var spin := 0.0
var state := State.READY
var attacks_down := false


func _init(settings: Tuning = DEFAULT_TUNING, down := false) -> void:
	tuning = settings
	attacks_down = down
	if down:
		center.y = TABLE.y - START.y
		angle = PI


func play_from_rest(down: bool) -> void:
	# A short shot is already stationary. Keep the exact pose for the next flick.
	if state == State.SHORT:
		attacks_down = down
		state = State.READY


func relative_to_goal(point: Vector2) -> Vector2:
	# Measure depth from the current target without moving the ball or touch coordinates.
	return Vector2(point.x, TABLE.y - point.y) if attacks_down else point


func launch(contact: Vector2, impulse: Vector2) -> void:
	if state != State.READY or not impulse.is_finite() or not contact.is_finite():
		return
	var limited := impulse.limit_length(tuning.maximum_flick_speed)
	var speed := limited.length()
	if speed < tuning.minimum_flick_speed or speed <= tuning.minimum_stopping_velocity:
		return
	velocity = limited
	var torque := (contact - center).cross(velocity) * tuning.spin_sensitivity
	spin = clampf(torque, -tuning.maximum_angular_velocity, tuning.maximum_angular_velocity)
	state = State.SLIDING


func local_vertices() -> PackedVector2Array:
	# The centroid of a uniform triangle is one third of its height above the base.
	var half_width := tuning.football_size.x * 0.5
	var base := tuning.football_size.y / 3.0
	return PackedVector2Array([Vector2(0, -2 * base), Vector2(half_width, base), Vector2(-half_width, base)])


func vertices() -> PackedVector2Array:
	return Transform2D(angle, center) * local_vertices()


func step(delta: float) -> void:
	if state != State.SLIDING or delta <= 0.0:
		return
	# Integrate each axis up to its stop time, including a fractional last tick.
	var speed := velocity.length()
	var stop_time := maxf(0.0, speed - tuning.minimum_stopping_velocity) / tuning.linear_deceleration
	var dt := minf(delta, stop_time)
	var fraction := 1.0 - tuning.linear_deceleration * dt / speed if speed > 0 else 0.0
	var travel_time := dt * (1.0 + fraction) * 0.5
	center += velocity * travel_time
	velocity = velocity * fraction if delta < stop_time else Vector2.ZERO
	if tuning.angular_deceleration > 0.0:
		var spin_time := minf(delta, absf(spin) / tuning.angular_deceleration)
		var end_spin := move_toward(spin, 0.0, tuning.angular_deceleration * delta)
		angle += (spin + end_spin) * 0.5 * spin_time
		spin = end_spin
	else:
		angle += spin * travel_time
		spin = spin * fraction if delta < stop_time else 0.0
	if center.x <= 0 or center.x >= TABLE.x or center.y <= 0 or center.y >= TABLE.y:
		velocity = Vector2.ZERO
		spin = 0.0
		state = State.OFF
	elif velocity == Vector2.ZERO and spin == 0.0:
		state = State.TOUCHDOWN if _overhangs() else State.SHORT


func _overhangs() -> bool:
	# Intersect the rotated triangle with y = 0, clipping the resulting
	# interval to the actual lip. A tip merely touching the lip is short.
	var points := vertices()
	var left := INF
	var right := -INF
	var depth := 0.0
	for i in points.size():
		var a := relative_to_goal(points[i])
		var b := relative_to_goal(points[(i + 1) % points.size()])
		depth = maxf(depth, -a.y)
		if (a.y < 0.0) == (b.y < 0.0):
			continue
		var x := lerpf(a.x, b.x, -a.y / (b.y - a.y))
		left = minf(left, x)
		right = maxf(right, x)
	var overlap := minf(right, TABLE.x) - maxf(left, 0.0)
	return depth > EDGE_TOLERANCE and overlap > EDGE_TOLERANCE
