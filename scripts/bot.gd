extends RefCounted
## Choose a center flick for the downward seat. The table resolves the actual shot.

const Football := preload("res://scripts/football.gd")
const Kick := preload("res://scripts/kick.gd")
enum Difficulty { EASY, MEDIUM, HARD }

# Standard deviations in table units at the opening mark and at the posts.
const DISTANCE_ERROR := [94.0, 45.0, 22.0]
const KICK_ERROR := [74.0, 42.0, 25.0]

var rng := RandomNumberGenerator.new()
var difficulty := Difficulty.MEDIUM


func impulse(ball: Football, target: Kick) -> Vector2:
	var travel: Vector2
	var distance: float
	if target:
		var x := rng.randfn((target.left + target.right) * 0.5, KICK_ERROR[difficulty])
		travel = Vector2(x, Football.TABLE.y - Kick.LINE_Y) - ball.center
		distance = travel.length() + 55.0
	else:
		# A center hit keeps the inherited angle. Aim to hang half the leading
		# corner over the lip, steering away from the sidelines.
		var reach := 0.0
		for vertex in ball.vertices():
			reach = maxf(reach, vertex.y - ball.center.y)
		var x := lerpf(ball.center.x, Football.TABLE.x * 0.5, 0.5) + rng.randf_range(-45, 45)
		travel = Vector2(x, Football.TABLE.y - reach * 0.5) - ball.center
		var spread: float = DISTANCE_ERROR[difficulty] * clampf(travel.length() / Football.START.y, 0.4, 1.3)
		distance = rng.randfn(travel.length(), spread)
	# Invert the simulation's constant braking distance, respecting launch limits
	# even for a handoff already at the scoring edge.
	var tuning := ball.tuning
	var stop := tuning.minimum_stopping_velocity
	var speed := sqrt(stop * stop + 2.0 * tuning.linear_deceleration * maxf(distance, 0.0))
	var direction := travel.normalized() if travel.length() > 0.001 else Vector2.RIGHT
	return direction * clampf(speed, tuning.minimum_flick_speed + 1.0, tuning.maximum_flick_speed)
