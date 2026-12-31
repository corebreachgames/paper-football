extends RefCounted
## One stationary target for the duration of a bonus kick.

const Football := preload("res://scripts/football.gd")
const LINE_Y := 84.0
const SIDE_MARGIN := 24
enum Verdict { FLYING, GOOD, MISS }

var left: float
var right: float


func _init(rng: RandomNumberGenerator, spacing: int, saved_left := -1) -> void:
	left = saved_left
	if saved_left < 0:
		left = rng.randi_range(SIDE_MARGIN, int(Football.TABLE.x) - SIDE_MARGIN - spacing)
	right = left + spacing


func judge(previous: Vector2, current: Vector2, stopped: bool) -> Verdict:
	if previous.y > LINE_Y and current.y <= LINE_Y:
		var fraction := (previous.y - LINE_Y) / (previous.y - current.y)
		var x := lerpf(previous.x, current.x, fraction)
		return Verdict.GOOD if x > left and x < right else Verdict.MISS
	return Verdict.MISS if stopped else Verdict.FLYING
