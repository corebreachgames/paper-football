extends Node2D

const Football := preload("res://scripts/football.gd")
const Flick := preload("res://scripts/flick.gd")
const Kick := preload("res://scripts/kick.gd")
const Feedback := preload("res://scripts/shot_feedback.gd")

signal launched
signal regular_finished(outcome: Football.State)
signal kick_finished(good: bool)
signal layout_changed(fit: Transform2D)

const DESK := preload("res://assets/art/desk.svg")
const NOTEBOOK := preload("res://assets/art/notebook.svg")
const FIELD := preload("res://assets/art/field.svg")
const POSTS := preload("res://assets/art/posts.svg")
const BOUNDARY := preload("res://assets/art/boundary.svg")
const FLICK_CUE := preload("res://assets/art/flick.svg")
const STATUS := preload("res://assets/art/status.svg")
const BALL_ART := preload("res://assets/art/football.svg")

const DESIGN := Vector2(432, 812)
# Reserve room below the bottom lip for the second scoreboard and controls.
const MATCH_DESIGN := Vector2(432, 888)
const ORIGIN := Vector2(28, 128)
const PAPER := Color("#fffaed")
const INK := Color("#1d2c42")
const CORAL := Color("#b53d42")
const PEN := Color("#1d408c")
const DROP_TIME := 0.24
const CLOSE_GAP := 14.0

@export var tuning: Football.Tuning = Football.DEFAULT_TUNING
@onready var ball := Football.new(tuning)
var flick := Flick.new()
@onready var _page := Node2D.new()
@onready var feedback := Feedback.new()
@export var match_mode := false
var single_seat := false
var safe_area: Rect2
var kick_rng := RandomNumberGenerator.new()
var target: Kick
var kicking: bool:
	get:
		return target != null
var _kick_decided := false
var _fall := 0.0
var _previous_accumulation := true
var _bold := FontVariation.new()
var _ball_art_uv := PackedVector2Array([Vector2(0.5, 0), Vector2(1, 1), Vector2(0, 1)])
@onready var reset: Button = $Reset


func _ready() -> void:
	# Retain the desk and ruled field draw commands between moving frames.
	_page.name = "Page"
	_page.show_behind_parent = true
	_page.draw.connect(_draw_page)
	add_child(_page)
	add_child(feedback)
	# Preserve individual drag samples, including fast swipes between frames.
	_previous_accumulation = Input.use_accumulated_input
	Input.use_accumulated_input = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bold.base_font = ThemeDB.fallback_font
	_bold.variation_embolden = 0.8
	reset.pressed.connect(_reset)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _exit_tree() -> void:
	Input.use_accumulated_input = _previous_accumulation


func _layout() -> void:
	var area := get_viewport_rect()
	if OS.has_feature("mobile"):
		area = safe_view_area(area, get_viewport().get_screen_transform(),
				Rect2(DisplayServer.get_display_safe_area()))
	safe_area = area
	transform = fit_to_area(area, MATCH_DESIGN if match_mode and not single_seat else DESIGN)
	layout_changed.emit(transform)
	_page.queue_redraw()
	flick.cancel()
	queue_redraw()


static func safe_view_area(view: Rect2, screen: Transform2D, safe_pixels: Rect2) -> Rect2:
	# Insets arrive in screen pixels. Ignore empty or stale bounds during a resize.
	var usable := view.intersection(screen.affine_inverse() * safe_pixels)
	return usable if usable.has_area() else view


static func fit_to_area(area: Rect2, design := DESIGN) -> Transform2D:
	var fit := minf(area.size.x / design.x, area.size.y / design.y)
	return Transform2D(0.0, Vector2.ONE * fit, 0.0, area.get_center() - design * fit * 0.5)


func table_point(viewport_point: Vector2) -> Vector2:
	# Godot already removed window stretch. Invert only the playfield fit
	# and origin here, before measuring either distances or velocities.
	return to_local(viewport_point) - ORIGIN


func set_single_seat(enabled: bool) -> void:
	single_seat = enabled
	_layout()


func prepare_shot(is_kick: bool, down: bool, from_rest: bool) -> void:
	target = Kick.new(kick_rng, tuning.post_spacing) if is_kick else null
	_kick_decided = false
	if from_rest:
		flick.cancel()
		ball.tuning = tuning
		ball.play_from_rest(down)
		_page.queue_redraw()
		queue_redraw()
	else:
		_reset(down)


func _reset(down := false) -> void:
	flick.cancel()
	feedback.clear()
	_page.queue_redraw()
	ball = Football.new(tuning, down)
	_fall = 0.0
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		_layout.call_deferred()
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
		_notify_launch()


func launch_center(impulse: Vector2) -> void:
	if ball.state != Football.State.READY:
		return
	ball.launch(ball.center, impulse)
	_notify_launch()


func _notify_launch() -> void:
	if ball.state == Football.State.SLIDING:
		if kicking:
			_page.queue_redraw()
		launched.emit()
		queue_redraw()


func _physics_process(delta: float) -> void:
	if _kick_decided:
		return
	if ball.state == Football.State.SLIDING:
		var previous := ball.center
		ball.step(delta)
		var stopped := ball.state != Football.State.SLIDING
		if kicking:
			var verdict := target.judge(ball.relative_to_goal(previous), ball.relative_to_goal(ball.center), stopped)
			if verdict != Kick.Verdict.FLYING:
				_kick_decided = true
				kick_finished.emit(verdict == Kick.Verdict.GOOD)
		elif stopped:
			regular_finished.emit(ball.state)
			if not match_mode and ball.state == Football.State.TOUCHDOWN:
				feedback.score(ORIGIN + ball.center, DESIGN.x, 0)
	elif ball.state == Football.State.OFF and _fall < 1.0:
		_fall = minf(1.0, _fall + delta / DROP_TIME)
	else:
		return
	queue_redraw()


func _draw() -> void:
	if not match_mode:
		draw_string(_bold, Vector2(26, 59), "Paper Football", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, INK)
	# Leave room for an overhanging tip at either end of the fixed table.
	var depth := ball.relative_to_goal(ball.center).y
	if not kicking and ball.state == Football.State.SHORT and depth <= tuning.football_size.length():
		_draw_short_gap()
	elif (kicking and not _kick_decided) or (not kicking and depth > tuning.football_size.y):
		_draw_edge_label()
	if flick.has_contact:
		_draw_contact()
	elif ball.state == Football.State.READY and is_processing_input():
		draw_set_transform(ORIGIN + ball.center, PI if ball.attacks_down else 0.0)
		# At the lip, move the arrow behind the paper without reversing it.
		var cue_y := -75 if depth >= 100 else 75
		draw_circle(Vector2(0, cue_y), 21, Color(PAPER, 0.82))
		draw_texture_rect(FLICK_CUE, Rect2(-20, cue_y - 17, 40, 34), false)
		draw_set_transform(Vector2.ZERO)
	elif ball.state == Football.State.SLIDING and not _kick_decided:
		_draw_slipstream()
	_draw_football()
	if match_mode:
		return
	var status := "" if flick.has_contact else "Flick the football"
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
	if not status.is_empty():
		draw_texture_rect(STATUS, Rect2(28, 751, 376, 48), false)
		draw_string(_bold, Vector2(0, 781), status, HORIZONTAL_ALIGNMENT_CENTER, DESIGN.x, 18, INK)


func _draw_edge_label() -> void:
	# Rotate only the edge banner around its center for the opposite seat.
	if ball.attacks_down:
		if single_seat:
			return
		draw_set_transform(Vector2(DESIGN.x, 739), PI)
	else:
		draw_set_transform(Vector2(0, 93))
	if kicking:
		draw_rect(Rect2(125, 0, 182, 34), PAPER)
		draw_string(_bold, Vector2(0, 22), "AIM BETWEEN POSTS",
			HORIZONTAL_ALIGNMENT_CENTER, DESIGN.x, 14, PEN)
	else:
		draw_rect(Rect2(144, 0, 144, 34), PAPER)
		for x in [149, 274]:
			draw_line(Vector2(x, 20), Vector2(x + 6, 13), CORAL, 1.5, true)
			draw_line(Vector2(x + 3, 23), Vector2(x + 9, 16), CORAL, 1.5, true)
		draw_string(_bold, Vector2(0, 22), "SCORING EDGE", HORIZONTAL_ALIGNMENT_CENTER, DESIGN.x, 14, CORAL)
	draw_set_transform(Vector2.ZERO)


func _draw_short_gap() -> void:
	var vertices := ball.vertices()
	var tip := ball.relative_to_goal(vertices[0])
	for point in vertices:
		var relative := ball.relative_to_goal(point)
		if relative.y < tip.y:
			tip = relative
	# Only annotate a visible gap to the actual scoring segment.
	if tip.y < 0 or tip.y > CLOSE_GAP or tip.x < 0 or tip.x > Football.TABLE.x:
		return
	var x := ORIGIN.x + tip.x
	var label_x := clampf(x, 64, DESIGN.x - 64)
	var y := 710 if ball.attacks_down else 89
	draw_rect(Rect2(label_x - 56, y, 112, 26), PAPER)
	draw_string(_bold, Vector2(label_x - 56, y + 19), "Just short", HORIZONTAL_ALIGNMENT_CENTER, 112, 16, PEN)
	var lip := ORIGIN.y + Football.TABLE.y if ball.attacks_down else ORIGIN.y
	var outside := 1 if ball.attacks_down else -1
	for dx in [-6, 6]:
		draw_line(Vector2(x + dx, lip + 11 * outside), Vector2(x, lip + 4 * outside), PEN, 2.5, true)


func _draw_contact() -> void:
	# Radiate outside the finger instead of obscuring the contact point.
	var center := ORIGIN + ball.center
	for side in [-1.0, 1.0]:
		var edge := center + Vector2(side * (tuning.football_size.x * 0.5 + 7), 4)
		for i in [-1, 0, 1]:
			var ray := Vector2(side, i * 0.62)
			draw_line(edge + ray * 5, edge + ray * (21 if i == 0 else 14), PEN, 2.6, true)
	var hint := Vector2(clampf(center.x, 90, DESIGN.x - 90) - 80, center.y - 66)
	if hint.y < ORIGIN.y + 22:
		hint.y = center.y + 85
	draw_string(_bold, hint, "Release to flick",
		HORIZONTAL_ALIGNMENT_CENTER, 160, 17, PEN)


func _draw_slipstream() -> void:
	var strength := smoothstep(140.0, 850.0, ball.velocity.length())
	if strength <= 0.0:
		return
	var back := -ball.velocity.normalized()
	var side := back.orthogonal() * tuning.football_size.x
	var ink := Color(PEN, 0.56 * strength)
	var center := ORIGIN + ball.center
	for mark: Vector2 in [Vector2(-0.27, 43), Vector2(-0.19, 24), Vector2(0.23, 34)]:
		var start := center + side * mark.x + back * 24.0
		var end := start + back * mark.y * strength
		draw_line(start, end, ink, 1.8, true)


func _draw_page() -> void:
	# Cover the full screen, even when the play area is inset for a notch.
	var view := transform.affine_inverse() * get_viewport_rect()
	var size := DESK.get_size()
	size *= maxf(view.size.x / size.x, view.size.y / size.y)
	_page.draw_texture_rect(DESK, Rect2(view.get_center() - size * 0.5, size), false)
	_page.draw_set_transform(ORIGIN)
	var page := Rect2(Vector2.ZERO, Football.TABLE)
	_page.draw_rect(Rect2(Vector2(3, 9), page.size), Color("#64371944"))
	_page.draw_rect(Rect2(Vector2(1, 6), page.size), Color("#bea57b"))
	_page.draw_rect(Rect2(Vector2(-1, 4), page.size), Color("#f8edd4"))
	_page.draw_rect(Rect2(Vector2(0, 2), page.size), Color("#dac9ac"))
	_page.draw_texture_rect(NOTEBOOK, page, false)
	_page.draw_texture_rect(FIELD, page, false)
	if ball.attacks_down:
		_page.draw_set_transform(ORIGIN + Vector2.DOWN * page.size.y, 0, Vector2(1, -1))
	if kicking:
		# Uprights sit at (12, 84) and (148, 84) in the 160 × 92 drawing.
		var span := target.right - target.left
		var scale_x := span / 136.0
		var origin := Vector2(target.left - 12 * scale_x, Kick.LINE_Y - 84)
		_page.draw_texture_rect(POSTS, Rect2(origin, Vector2(160 * scale_x, 92)), false)
		if ball.state == Football.State.READY:
			for side in [-1, 1]:
				var tip := Vector2(target.left + span * 0.5 + side * span * 0.16, Kick.LINE_Y - 25)
				_page.draw_line(tip, tip + Vector2(span * 0.20 * side, 0), PEN, 2, true)
				for dy in [-5, 5]:
					_page.draw_line(tip, tip + Vector2(7 * side, dy), PEN, 2, true)
	else:
		_page.draw_texture_rect(BOUNDARY, Rect2(0, 0, page.size.x, 24), false)
	_page.draw_set_transform(Vector2.ZERO)


func _draw_football() -> void:
	if _fall >= 1.0:
		return
	var offset := Vector2.DOWN * 24.0 * _fall
	draw_set_transform(ORIGIN + ball.center + offset, ball.angle, Vector2.ONE * (1.0 - _fall))
	var points := ball.local_vertices()
	# Keep the light fixed to the desk as the football rotates.
	var down := Vector2(0.45, 1).rotated(-ball.angle)
	var height := 0.55 if flick.has_contact else 1.0
	for distance in [5.0, 3.0, 1.5]:
		var shadow := Transform2D(0.0, down * height * distance)
		draw_colored_polygon(shadow * points, Color("#35281314"))
	# Map the SVG tip and base corners directly onto the simulation triangle.
	# The local origin remains the centroid even when size or angle changes.
	draw_colored_polygon(points, Color("#152f61"))
	var tint := Color("#97d4ff") if flick.has_contact else Color.WHITE
	draw_polygon(points, PackedColorArray([tint]), _ball_art_uv, BALL_ART)
	draw_set_transform(Vector2.ZERO)
