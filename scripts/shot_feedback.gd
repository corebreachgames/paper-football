extends Node2D
## A brief ink annotation beside a settled shot, on the portrait design canvas.

const PEN := Color("#1d408c")
const PAPER := Color("#fffaed")
const DURATION := 0.28
var _elapsed := 0.0
var _label := ""
var _font := FontVariation.new()


func _ready() -> void:
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = 0.9
	clear()


func clear() -> void:
	hide()
	set_process(false)


func score(center: Vector2, width: float, points: int, kick := false) -> void:
	_label = "+%d" % points if points > 0 else "✓"
	var side := 1.0 if center.x < width * 0.5 else -1.0
	position = center + Vector2(side * 102, 24)
	if kick:
		position = Vector2(width * 0.5 + side * 124, center.y - 42)
	_elapsed = 0.0
	show()
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed = minf(_elapsed + delta, DURATION)
	queue_redraw()
	if _elapsed >= DURATION:
		set_process(false)


func _draw() -> void:
	var t := _elapsed / DURATION
	var circle := PackedVector2Array()
	for i in 49:
		var angle := -2.0 + 7.0 * minf(1.0, t * 1.45) * i / 48.0
		var radius := 29.0 + sin(angle * 3.0) * 0.65
		circle.append(Vector2(cos(angle) * radius, sin(angle) * 21.0 - cos(angle) * 4))
	draw_circle(Vector2.ZERO, 22, PAPER)
	if t > 0.0:
		draw_polyline(circle, PEN, 2.5, true)
	draw_string(_font, Vector2(-26, 8), _label, HORIZONTAL_ALIGNMENT_CENTER, 52, 22, PEN)
	var burst := smoothstep(0.42, 1.0, t)
	for i in [-1, 1]:
		for j in [-1, 0, 1]:
			var ray := Vector2(i, j * 0.45)
			draw_line(ray * 33, ray * (35 + (10 if j == 0 else 5) * burst),
				Color(PEN, burst), 2.3, true)
