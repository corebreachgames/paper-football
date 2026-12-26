extends RefCounted

const Football := preload("res://scripts/football.gd")
const WINDOW := 0.10
const NO_POINTER := -2
const MOUSE := -1

var pointer := NO_POINTER
var _start: Vector2
var _contact: Vector2
var has_contact := false
# Keep single-precision sample times relative to the current gesture.
var _started_at: float
var _samples: Array[Vector3] = []


func cancel() -> void:
	pointer = NO_POINTER
	_samples.clear()
	has_contact = false


func begin(id: int, point: Vector2, time: float, ball: Football) -> void:
	if pointer != NO_POINTER or ball.state != Football.State.READY:
		return
	var corners := ball.vertices()
	var bounds := Rect2(corners[0], Vector2.ZERO).expand(corners[1]).expand(corners[2])
	var above := 78 if ball.attacks_down else 2
	var below := 2 if ball.attacks_down else 78
	if not bounds.grow_individual(10, above, 10, below).has_point(point):
		return
	pointer = id
	_start = point
	_started_at = time
	has_contact = Geometry2D.is_point_in_polygon(point, corners)
	_contact = point
	_samples.append(Vector3(point.x, point.y, 0.0))


func sample(id: int, point: Vector2, time: float, ball: Football) -> void:
	if id != pointer:
		return
	if not has_contact:
		var previous := Vector2(_samples.back().x, _samples.back().y)
		var corners := ball.vertices()
		var nearest := INF
		for i in corners.size():
			var hit: Variant = Geometry2D.segment_intersects_segment(
				previous, point, corners[i], corners[(i + 1) % 3])
			if hit != null and previous.distance_squared_to(hit) < nearest:
				_contact = hit
				has_contact = true
				nearest = previous.distance_squared_to(hit)
	var elapsed := time - _started_at
	_samples.append(Vector3(point.x, point.y, elapsed))
	while _samples.size() > 2 and _samples[1].z <= elapsed - WINDOW:
		_samples.pop_front()


func finish(id: int, point: Vector2, time: float, ball: Football) -> void:
	if id != pointer:
		return
	if _samples.size() > 1 and ball.tuning.release_grace_ms > 0.0:
		time -= _lift_delay(point, time, ball.tuning.release_grace_ms / 1000.0)
	sample(id, point, time, ball)
	if has_contact and _start.distance_to(point) >= ball.tuning.minimum_swipe_distance:
		var elapsed := time - _started_at
		var first := _samples[0]
		var second := _samples[1]
		# A stationary finger sends no motion events. Ignore the hold when
		# there are enough moving samples to estimate release speed.
		if _samples.size() > 2 and second.z - first.z > WINDOW and elapsed - second.z >= 0.025:
			first = second
		elif first.z < elapsed - WINDOW and second.z > first.z:
			first = first.lerp(second, (elapsed - WINDOW - first.z) / (second.z - first.z))
		var travel := point - Vector2(first.x, first.y)
		var speed := travel.length() / maxf(elapsed - first.z, 0.025)
		if travel.length() >= 3.0:
			var strength := _launch_speed(speed, ball.tuning)
			ball.launch(_contact, travel.normalized() * strength)
	cancel()


func _lift_delay(point: Vector2, time: float, grace: float) -> float:
	var first := _samples[0]
	var last: Vector3 = _samples.back()
	var lag := time - _started_at - last.z
	if lag <= 0.0 or lag >= WINDOW or last.z <= first.z:
		return 0.0
	# Only discount the idle part of the last interval. A moving release still
	# needs time to cover the distance since the last sampled drag.
	var end := Vector2(last.x, last.y)
	var speed := end.distance_to(Vector2(first.x, first.y)) / (last.z - first.z)
	if speed <= 0.0:
		return 0.0
	var idle := lag - end.distance_to(point) / speed
	return clampf(idle, 0.0, grace) * (1.0 - smoothstep(grace, WINDOW, lag))


static func _launch_speed(speed: float, tuning: Football.Tuning) -> float:
	var gain := lerpf(tuning.light_gain, 1.0, smoothstep(0.0, 500.0, speed))
	# Flatten the slope around strong flicks, fading back to normal for hard hits.
	# This response depends only on swipe speed, regardless of position or aim.
	var difference := speed - 1080.0
	var weight := 1.0 - smoothstep(0.0, 300.0, absf(difference))
	var adjusted := speed * gain - difference * tuning.strong_compression * weight
	return tuning.flick_sensitivity * sqrt(adjusted)
