extends SceneTree

const Football := preload("res://scripts/football.gd")
const Flick := preload("res://scripts/flick.gd")
const Table := preload("res://scripts/table.gd")

# Keep regression trajectories stable while the playable .tres is tuned.
var baseline := Football.Tuning.new()
var passed := 0
var failed := 0


func _initialize() -> void:
	await process_frame
	var table := (load("res://scenes/table.tscn") as PackedScene).instantiate() as Table
	var active := table.tuning
	_check(active != null and active.linear_deceleration > 0.0, "Playable tuning loads")
	_check(active.maximum_flick_speed >= active.minimum_flick_speed
			and active.maximum_flick_speed > active.minimum_stopping_velocity, "Playable speed range")
	table.tuning = baseline
	root.add_child(table)
	await process_frame
	_test_motion()
	_test_gestures()
	_test_scene(table)
	_test_tuning()
	_test_stopping()
	_test_geometry()
	_test_resolution(table)
	_test_safe_area()
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 and passed > 0 else 1)


func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		push_error(label)


func _swipe(offset: float, distance: float, samples: int = 1) -> Football:
	var ball := Football.new(baseline)
	var flick := Flick.new()
	var start := ball.center + Vector2(offset, 40)
	flick.begin(0, start, 0.0, ball)
	for i in range(1, samples):
		var fraction := float(i) / samples
		flick.sample(0, start + Vector2.UP * distance * fraction, 0.2 * fraction, ball)
	flick.finish(0, start + Vector2.UP * distance, 0.2, ball)
	return ball


func _test_motion() -> void:
	var short := _swipe(0, 120)
	var edge := _swipe(0, 216)
	var long_shot := _swipe(0, 300)
	var left := _swipe(-24, 120)
	var right := _swipe(24, 120)
	_check(edge.spin == 0.0, "Centered shot spins")
	_check(left.spin > 0 and is_equal_approx(left.spin, -right.spin), "Mirrored spin")
	_check(edge.velocity.is_equal_approx(_swipe(0, 216, 24).velocity), "Sample rate")
	for ball: Football in [short, edge, long_shot, left, right]:
		for tick in 300:
			ball.step(1.0 / 120.0)
	_check(short.state == Football.State.SHORT, "Short flick")
	_check(edge.state == Football.State.TOUCHDOWN, "Supported overhang")
	_check(long_shot.state == Football.State.OFF, "Overshoot")
	_check(left.angle > 0 and is_equal_approx(left.angle, -right.angle), "Final angles")
	_check(left.spin == 0 and left.velocity == Vector2.ZERO, "Rest")
	var inner := _swipe(10, 150)
	var outer := _swipe(40, 150)
	var decelerating := true
	for tick in 300:
		if outer.state != Football.State.SLIDING:
			break
		var speed := outer.velocity.length()
		var rotation_speed := absf(outer.spin)
		inner.step(1.0 / 120.0)
		outer.step(1.0 / 120.0)
		decelerating = decelerating and outer.velocity.length() < speed and absf(outer.spin) < rotation_speed
	_check(decelerating and outer.state == Football.State.SHORT, "Slide and spin slow together")
	_check(inner.center.is_equal_approx(outer.center), "Offset preserves distance")
	_check(is_equal_approx(inner.angle * 4, outer.angle), "Offset controls turn proportionally")
	var slower_ticks := _swipe(40, 150)
	for tick in 60:
		slower_ticks.step(1.0 / 60.0)
	_check(slower_ticks.center.is_equal_approx(outer.center) and is_equal_approx(slower_ticks.angle, outer.angle), "Consistent rest at 60 and 120 Hz")
	var lip := Football.new(baseline)
	lip.center.y = 36
	lip.state = Football.State.SLIDING
	lip.step(0.01)
	_check(lip.state == Football.State.SHORT, "Flush tip")
	lip.center.y = 32
	lip.velocity = Vector2.UP * 15
	lip.spin = 1.0
	lip.state = Football.State.SLIDING
	lip.step(0.01)
	_check(lip.state == Football.State.SLIDING, "Still spinning over lip")
	lip.angle = PI
	lip.velocity = Vector2.ZERO
	lip.spin = 0.0
	lip.step(0.01)
	_check(lip.state == Football.State.SHORT, "Rotated back onto table")


func _test_gestures() -> void:
	var ball := Football.new(baseline)
	var flick := Flick.new()
	var end := ball.center + Vector2.UP * 100
	flick.begin(2, ball.center, 0.0, ball)
	flick.finish(3, end, 0.1, ball)
	_check(ball.state == Football.State.READY and flick.pointer == 2, "Second finger")
	flick.cancel()
	flick.finish(2, end, 0.1, ball)
	_check(ball.state == Football.State.READY, "Canceled swipe")
	flick.begin(1, ball.center, 0.0, ball)
	flick.finish(1, ball.center, 0.0, ball)
	_check(ball.state == Football.State.READY, "Tap")
	for direction: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		var shot := Football.new(baseline)
		flick.begin(1, shot.center, 0.0, shot)
		flick.finish(1, shot.center + direction * 60, 0.1, shot)
		_check(shot.velocity.normalized().is_equal_approx(direction), "Flick direction")
	for hold: float in [0.0, 0.4]:
		var shot := Football.new(baseline)
		var from := shot.center
		flick.begin(0, from, 0.0, shot)
		for i in range(1, 6):
			flick.sample(0, from + Vector2.UP * 15 * i, hold + 0.015 * i, shot)
		flick.finish(0, from + Vector2.UP * 90, hold + 0.09, shot)
		_check(shot.velocity.is_equal_approx(Vector2.UP * 28 * sqrt(1000.0)), "Held flick")


func _test_scene(table: Table) -> void:
	var start := table.to_global(Table.ORIGIN + Football.START)
	var button := table.reset.get_global_rect().get_center()
	for point: Vector2 in [start, button]:
		for down: bool in [true, false]:
			var mouse := InputEventMouseButton.new()
			mouse.button_index = MOUSE_BUTTON_LEFT
			mouse.pressed = down
			mouse.position = point if down or point == button else start + Vector2.UP * 70
			root.push_input(mouse, true)
		if point == start:
			_check(table.ball.velocity.y < 0, "Mouse launch")
		else:
			_check(table.ball.state == Football.State.READY, "Reset during slide")
	for down: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.pressed = down
		touch.position = start + Vector2(14, 0 if down else -70)
		root.push_input(touch, true)
	_check(table.ball.velocity.y < 0 and table.ball.spin < 0, "Off-center touch launch")
	for outcome in [Football.State.SHORT, Football.State.TOUCHDOWN, Football.State.OFF]:
		table.ball.state = outcome
		var touch := InputEventScreenTouch.new()
		touch.position = start
		touch.pressed = false
		root.push_input(touch, true)
		_check(table.ball.state == outcome, "Stale release must not retry")
		touch.pressed = true
		root.push_input(touch, true)
		_check(table.ball.state == Football.State.READY and table.ball.center == Football.START,
				"Tap retries immediately")
		touch.position += Vector2.UP * 120
		touch.pressed = false
		root.push_input(touch, true)
		_check(table.ball.state == Football.State.READY and table.ball.spin == 0,
				"Retry release cannot reflick")


func _test_tuning() -> void:
	var config := baseline.duplicate() as Football.Tuning
	config.minimum_flick_speed = 300
	config.maximum_flick_speed = 600
	config.flick_sensitivity = 20
	config.spin_sensitivity = 0.0005
	config.maximum_angular_velocity = 2.5
	var ball := Football.new(config)
	var flick := Flick.new()
	var point := ball.center + Vector2(10, 0)
	flick.begin(0, point, 0, ball)
	flick.finish(0, point + Vector2.UP * 20, 0.1, ball)
	_check(ball.state == Football.State.READY, "Weak gesture below launch threshold")
	flick.begin(0, point, 0, ball)
	flick.finish(0, point + Vector2.UP * 40, 0.1, ball)
	_check(is_equal_approx(ball.velocity.length(), 400), "Flick sensitivity")
	_check(is_equal_approx(ball.spin, -2), "Spin sensitivity")
	var fast := Football.new(config)
	flick.begin(1, point, 0, fast)
	flick.finish(1, point + Vector2.UP * 10000, 0.001, fast)
	_check(fast.velocity == Vector2.UP * 600, "Extreme flick speed limited")
	_check(is_equal_approx(fast.spin, -2.5), "Angular velocity limited")
	_check(baseline.maximum_flick_speed == 1350, "Shared resource unchanged")
	config.football_size = Vector2(208, 108)
	var large := Football.new(config)
	var corners := large.local_vertices()
	_check(corners[0] + corners[1] + corners[2] == Vector2.ZERO, "Triangle centered on mass")
	_check(corners[0].y == -72 and corners[1].x == 104, "Resource sets triangle dimensions")
	flick.begin(0, large.center + Vector2(75, 22), 0, large)
	_check(flick.has_contact, "Larger triangle expands hit area")
	large.center.y = 60
	large.state = Football.State.SLIDING
	large.step(0.01)
	_check(large.state == Football.State.TOUCHDOWN, "Scoring uses resized geometry")


func _test_stopping() -> void:
	var config := baseline.duplicate() as Football.Tuning
	config.linear_deceleration = 1000
	config.minimum_stopping_velocity = 20
	config.angular_deceleration = 4
	config.spin_sensitivity = 0.0005
	var ball := Football.new(config)
	ball.launch(ball.center + Vector2(20, 0), Vector2.UP * 400)
	ball.step(0.1)
	_check(ball.velocity == Vector2.UP * 300 and is_equal_approx(ball.spin, -3.6),
			"Independent linear and angular deceleration")
	ball.step(0.3)
	_check(ball.velocity == Vector2.ZERO and ball.spin < 0 and ball.state == Football.State.SLIDING,
			"Spin continues after translation stops")
	_check(is_equal_approx(Football.START.y - ball.center.y, 79.8), "Exact threshold stopping distance")
	ball.step(0.7)
	_check(ball.spin == 0 and is_equal_approx(ball.angle, -2.0), "Spin stops without reversing")
	_check(ball.state == Football.State.SHORT, "Resolve only after both components stop")
	var diagonal := Football.new(config)
	diagonal.launch(diagonal.center, Vector2(300, -400))
	diagonal.step(0.6)
	var expected := Football.START + Vector2(0.6, -0.8) * 124.8
	_check(diagonal.center.is_equal_approx(expected) and diagonal.spin == 0, "Diagonal stopping point")
	diagonal.step(1.0)
	_check(diagonal.center.is_equal_approx(expected), "No drift after settling")
	for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT]:
		var side := Football.new(baseline)
		side.launch(side.center, direction * 900)
		side.step(0.4)
		_check(side.state == Football.State.OFF, "Side exit")


func _at_rest(pos: Vector2, rotation: float = 0.0, down := false) -> Football.State:
	var ball := Football.new(baseline, down)
	ball.center = pos
	ball.angle = rotation
	ball.state = Football.State.SLIDING
	ball.step(1.0 / 120.0)
	return ball.state


func _test_geometry() -> void:
	_check(_at_rest(Vector2(188, 540), PI, true) == Football.State.TOUCHDOWN, "Bottom overhang")
	_check(_at_rest(Vector2(188, 532), PI, true) == Football.State.SHORT, "Flush bottom tip")
	_check(_at_rest(Vector2(188, 528), PI / 2, true) == Football.State.TOUCHDOWN, "Bottom rotated corner")
	_check(_at_rest(Vector2(188, 568), PI, true) == Football.State.OFF, "Bottom centroid lost")
	_check(_at_rest(Vector2(188, 20), 0, true) == Football.State.SHORT, "P2 cannot score at top")
	_check(_at_rest(Vector2(188, 540), PI) == Football.State.SHORT, "P1 cannot score at bottom")
	var down := Football.new(baseline, true)
	var flick := Flick.new()
	flick.begin(0, down.center + Vector2.UP * 70, 0, down)
	flick.finish(0, down.center + Vector2.DOWN * 40, 0.15, down)
	_check(down.velocity.y > 0 and down.spin == 0, "Flick through the ball from above")
	_check(_at_rest(Vector2(188, 35.99)) == Football.State.TOUCHDOWN, "Small supported overhang")
	_check(_at_rest(Vector2(188, 36.01)) == Football.State.SHORT, "Just inside lip")
	_check(_at_rest(Vector2(188, -30)) == Football.State.OFF, "Entire triangle beyond lip")
	_check(_at_rest(Vector2(188, 0)) == Football.State.OFF, "Centroid on edge")
	_check(_at_rest(Vector2(188, 40), PI / 2) == Football.State.TOUCHDOWN, "Rotated base corner")
	_check(_at_rest(Vector2(188, 40)) == Football.State.SHORT, "Unrotated at same center")
	_check(_at_rest(Vector2(4, 40), PI / 2) == Football.State.SHORT, "Crossing beyond left corner")
	_check(_at_rest(Vector2(372, 40), -PI / 2) == Football.State.SHORT, "Crossing beyond right corner")
	_check(_at_rest(Vector2(6, 40), PI / 2) == Football.State.TOUCHDOWN, "Partial overlap at corner")
	_check(_at_rest(Vector2(4, 100)) == Football.State.SHORT, "Side overhang alone")


func _test_resolution(table: Table) -> void:
	var original := table.transform
	# Same timed diagonal gesture in physical pixels on three different surfaces.
	for area: Rect2 in [Rect2(0, 0, 432, 780), Rect2(0, 0, 864, 1560), Rect2(12, 80, 1080, 2200)]:
		table.transform = Table.fit_to_area(area)
		var scale_factor := minf(area.size.x / 432.0, area.size.y / 812.0)
		var from := area.get_center() + Vector2(16, 186) * scale_factor
		var to := from + Vector2(30, -40) * scale_factor
		var ball := Football.new(baseline)
		var flick := Flick.new()
		flick.begin(0, table.table_point(from), 0.0, ball)
		flick.finish(0, table.table_point(to), 0.1, ball)
		var expected := Vector2(0.6, -0.8) * (28.0 * sqrt(500.0))
		_check(ball.velocity.is_equal_approx(expected), "Normalized direction and speed %s" % area.size)
		_check(is_equal_approx(ball.spin, 16 * expected.y * 0.00023), "Normalized contact %s" % area.size)
	table.transform = original


func _test_safe_area() -> void:
	var view := Rect2(0, 0, 432, 936)
	var screen := Transform2D(0.0, Vector2(3, 3), 0.0, Vector2(6, 12))
	var safe := Table.safe_view_area(view, screen, Rect2(6, 192, 1296, 2526))
	_check(safe.is_equal_approx(Rect2(0, 60, 432, 842)), "Notch and home inset in view units")
	_check(Table.safe_view_area(view, screen, Rect2()) == view, "No safe area reported")
	_check(Table.safe_view_area(view, screen, Rect2(2000, 0, 200, 200)) == view, "Stale insets")
	var partial := Table.safe_view_area(view, screen, Rect2(-30, 12, 1206, 3000))
	_check(partial.is_equal_approx(Rect2(0, 0, 390, 936)), "Clip safe bounds to viewport")
	for area: Rect2 in [safe, partial, Rect2(0, 24, 768, 980), Rect2(0, 44, 320, 492)]:
		var fitted := Table.fit_to_area(area) * Rect2(Vector2.ZERO, Table.DESIGN)
		_check(area.grow(0.001).encloses(fitted) and fitted.get_center().is_equal_approx(area.get_center()),
				"Entire board and HUD fit safe area %s" % area)
