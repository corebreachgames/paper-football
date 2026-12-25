extends SceneTree

const Table := preload("res://scripts/table.gd")
const Football := preload("res://scripts/football.gd")


# Run with --fixed-fps to vary the render loop without changing the physics rate.
func _initialize() -> void:
	await process_frame
	var table := (load("res://scenes/table.tscn") as PackedScene).instantiate() as Table
	var args := OS.get_cmdline_user_args()
	if "--baseline" in args:
		table.tuning = Football.Tuning.new()
	root.add_child(table)
	await process_frame
	var first_tick := Engine.get_physics_frames()
	# Same-frame press and release use the gesture's 25 ms timing floor.
	# Send window coordinates through Godot's viewport stretch and input dispatch.
	var start := table.to_global(Table.ORIGIN + Football.START + Vector2(16, 0))
	for down: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.pressed = down
		touch.position = root.get_final_transform() * (start if down else start + Vector2.UP * 27)
		root.push_input(touch, false)
	var frames := 0
	var elapsed := 0.0
	while table.ball.state == Football.State.SLIDING and frames < 500:
		await process_frame
		elapsed += table.get_process_delta_time()
		frames += 1
	var ticks := Engine.get_physics_frames() - first_tick
	var ball := table.ball
	var rate := frames / maxf(elapsed, 0.00001)
	print("FPS %.1f | window %s | frames %d | physics ticks %d | center %s | angle %.6f | %s" % [
		rate, root.size, frames, ticks, ball.center, ball.angle, Football.State.keys()[ball.state]])
	# At the 1080 u/s reference speed both response curves have unit gain.
	var tuning := table.tuning
	var speed_squared := tuning.flick_sensitivity * tuning.flick_sensitivity * 1080.0
	var stop := tuning.minimum_stopping_velocity
	var distance := (speed_squared - stop * stop) / (2.0 * tuning.linear_deceleration)
	var expected := Football.START + Vector2.UP * distance
	var ok := frames > 0 and ball.state == Football.State.TOUCHDOWN
	if not args.is_empty() and args[0].is_valid_float():
		ok = ok and absf(rate - float(args[0])) < 1.0
	ok = ok and ball.center.distance_to(expected) < 0.01
	ok = ok and absf(ball.angle + 16 * tuning.spin_sensitivity * distance) < 0.0001
	print("Frame test passed" if ok else "Frame test failed")
	quit(0 if ok else 1)
