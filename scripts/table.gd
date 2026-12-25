extends Node2D

const Football := preload("res://scripts/football.gd")
const Flick := preload("res://scripts/flick.gd")
const Kick := preload("res://scripts/kick.gd")

signal launched
signal regular_finished(outcome: Football.State)
signal kick_finished(good: bool)
signal layout_changed(fit: Transform2D)
const DESIGN := Vector2(432, 780)
const ORIGIN := Vector2(28, 128)
const PAPER := Color("#fff9e9")
const INK := Color("#102d50")
const CORAL := Color("#ff6956")
const BLUE := Color("#2266df")
const DROP_TIME := 0.24

@export var tuning: Football.Tuning = Football.DEFAULT_TUNING
@onready var ball := Football.new(tuning)
var flick := Flick.new()
var match_mode := false
var kicking := false
var _kick_decided := false
var _fall := 0.0
var _bold := FontVariation.new()
@onready var reset: Button = $Reset


func _ready() -> void:
	_bold.base_font = ThemeDB.fallback_font
	_bold.variation_embolden = 0.8
	reset.pressed.connect(_reset)
	reset.draw.connect(_draw_reset_icon)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	var area := get_viewport_rect()
	if OS.has_feature("mobile"):
		var safe := Rect2(DisplayServer.get_display_safe_area())
		if safe.has_area():
			area = area.intersection(get_viewport().get_screen_transform().affine_inverse() * safe)
	transform = fit_to_area(area)
	layout_changed.emit(transform)
	flick.cancel()
	queue_redraw()


static func fit_to_area(area: Rect2) -> Transform2D:
	var fit := minf(area.size.x / DESIGN.x, area.size.y / DESIGN.y)
	return Transform2D(0.0, Vector2.ONE * fit, 0.0, area.get_center() - DESIGN * fit * 0.5)


func table_point(viewport_point: Vector2) -> Vector2:
	# Godot already removed window stretch. Invert only the playfield fit
	# and origin here, before measuring either distances or velocities.
	return to_local(viewport_point) - ORIGIN


func prepare_shot(is_kick: bool) -> void:
	kicking = is_kick
	_kick_decided = false
	_reset()


func _reset() -> void:
	flick.cancel()
	ball = Football.new(tuning)
	_fall = 0.0
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		flick.cancel()
		queue_redraw()


func _input(event: InputEvent) -> void:
	if ball.state == Football.State.SLIDING or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var time := Time.get_ticks_usec() / 1000000.0
	var was_held := flick.has_contact
	if event is InputEventScreenTouch:
		_press(event.index, event.position, event.pressed, event.canceled, time)
	elif event is InputEventScreenDrag:
		flick.sample(event.index, table_point(event.position), time, ball)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_press(Flick.MOUSE, event.position, event.pressed, event.canceled, time)
	elif event is InputEventMouseMotion and flick.pointer == Flick.MOUSE:
		flick.sample(Flick.MOUSE, table_point(event.position), time, ball)
	if was_held != flick.has_contact:
		queue_redraw()


func _press(id: int, point: Vector2, pressed: bool, canceled: bool, time: float) -> void:
	var local := table_point(point)
	if ball.state != Football.State.READY:
		if match_mode:
			return
		# Only a fresh press can retry. Its release cannot launch another shot.
		if pressed and not canceled and Rect2(Vector2.ZERO, Football.TABLE).has_point(local):
			_reset()
		return
	if canceled and flick.pointer == id:
		flick.cancel()
	elif pressed:
		flick.begin(id, local, time, ball)
	else:
		flick.finish(id, local, time, ball)
		if ball.state == Football.State.SLIDING:
			launched.emit()


func _physics_process(delta: float) -> void:
	if _kick_decided:
		return
	if ball.state == Football.State.SLIDING:
		var previous := ball.center
		ball.step(delta)
		var stopped := ball.state != Football.State.SLIDING
		if kicking:
			var verdict := Kick.judge(previous, ball.center, stopped)
			if verdict != Kick.Verdict.FLYING:
				_kick_decided = true
				kick_finished.emit(verdict == Kick.Verdict.GOOD)
		elif stopped:
			regular_finished.emit(ball.state)
	elif ball.state == Football.State.OFF and _fall < 1.0:
		_fall = minf(1.0, _fall + delta / DROP_TIME)
	else:
		return
	queue_redraw()


func _draw_reset_icon() -> void:
	var center := Vector2(25, 23)
	reset.draw_arc(center, 8, -PI * 0.84, PI * 0.99, 32, PAPER, 2.2, true)
	reset.draw_colored_polygon(PackedVector2Array([
		Vector2(15, 21), Vector2(15, 13), Vector2(23, 21)]), PAPER)


func _draw() -> void:
	if not match_mode:
		draw_string(_bold, Vector2(26, 59), "Paper Football", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, PAPER)
	if not kicking:
		draw_string(_bold, Vector2(0, 111), "SCORING EDGE", HORIZONTAL_ALIGNMENT_CENTER, DESIGN.x, 14, CORAL)
	_draw_table()
	if ball.state == Football.State.READY:
		for y: int in [516, 528]:
			draw_polyline(PackedVector2Array([Vector2(205, y), Vector2(216, y - 9),
				Vector2(227, y)]), BLUE, 3.5, true)
	_draw_football()
	if match_mode:
		return
	var status := "Release to flick" if flick.has_contact else "Flick the football"
	match ball.state:
		Football.State.SLIDING:
			status = ""
		Football.State.SHORT:
			status = "Short"
		Football.State.TOUCHDOWN:
			status = "Touchdown!"
		Football.State.OFF:
			status = "Off"
	if ball.state != Football.State.READY and ball.state != Football.State.SLIDING:
		status += "  ·  Tap table to reset"
	draw_string(_bold, Vector2(0, 748), status, HORIZONTAL_ALIGNMENT_CENTER, DESIGN.x, 19, PAPER)


func _draw_table() -> void:
	draw_set_transform(ORIGIN)
	var size := Football.TABLE
	draw_rect(Rect2(0, 8, size.x, size.y), Color("#caac7d"))
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	var rule := Color("#cadce2")
	for y in range(28, int(size.y), 32):
		draw_line(Vector2(0, y), Vector2(size.x, y), rule, 1.0)
		for x: float in [0.0, size.x - 12]:
			draw_line(Vector2(x, y), Vector2(x + 12, y), Color("#81a6bd"), 2.0)
	var mid := size * 0.5
	draw_line(Vector2(0, mid.y), Vector2(size.x, mid.y), Color("#91b4cb"), 2)
	draw_circle(mid, 41.0, PAPER)
	draw_circle(mid, 41.0, Color("#91b4cb"), false, 2.0, true)
	draw_circle(mid, 4.0, Color("#91b4cb"), true, -1, true)
	if kicking:
		var y := Kick.LINE_Y
		draw_line(Vector2(Kick.LEFT, y), Vector2(Kick.RIGHT, y), CORAL, 5)
		for x: float in [Kick.LEFT, Kick.RIGHT]:
			draw_line(Vector2(x, y - 56), Vector2(x, y + 6), INK, 6)
		draw_string(_bold, Vector2(0, y - 19), "KICK", HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, INK)
	else:
		draw_rect(Rect2(0, 0, size.x, 8), CORAL)
		for x: float in [0.0, size.x - 8]:
			draw_rect(Rect2(x, 0, 8, 21), CORAL)
	draw_set_transform(Vector2.ZERO)


func _draw_football() -> void:
	if _fall >= 1.0:
		return
	var offset := Vector2.DOWN * 24.0 * _fall
	draw_set_transform(ORIGIN + ball.center + offset, ball.angle, Vector2.ONE * (1.0 - _fall))
	var points := ball.local_vertices()
	var fold := points[2].lerp(points[1], 40.0 / 104.0)
	var shadow := Transform2D(0.0, Vector2(2, 5).rotated(-ball.angle))
	draw_colored_polygon(shadow * points, Color("#9fb3bf"))
	draw_colored_polygon(points, Color("#48a4ff") if flick.has_contact else BLUE)
	draw_colored_polygon(PackedVector2Array([points[0], points[1], fold]), Color("#1748ad"))
	draw_line(points[0], fold, PAPER, 2.0, true)
	points.append(points[0])
	draw_polyline(points, INK, 3.0, true)
	draw_set_transform(Vector2.ZERO)
