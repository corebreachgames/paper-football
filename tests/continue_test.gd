extends "res://tests/match_scene_test.gd"


func _initialize() -> void:
	await process_frame
	await _load_game()
	await _shoot(SHORT, Result.SHORT, false, 12.0)
	var center := game.table.ball.center
	var angle := game.table.ball.angle
	_flick(-OFF)
	_check(game.session.phase == Phase.IN_FLIGHT, "Interrupt a moving shot")
	await _resume()
	_check(game.table.ball.center == center and is_equal_approx(game.table.ball.angle, angle)
		and game.table.ball.attacks_down and game.session.player == 1, "Retry from inherited pose")

	await _click(game.restart)
	await _click(game.action)
	for i in 3:
		await _shoot(SHORT, Result.SHORT)
		await _shoot(OFF, Result.OFF)
	var left := game.table.target.left
	await _resume()
	_check(game.session.starter == 1 and game.session.offs == [3, 0] and game.table.target.left == left,
		"Preserve swapped opener, third Off and goalposts")
	_flick(-OFF)
	await _click(game.gear)
	await _click(game.settings.difficulty.get_buttons()[2])
	await _click(game.settings.apply)
	await _resume()
	_check(game.session.offs == [3, 0] and game.table.target.left == left,
		"Settings during flight preserve pre-kick counts and target")
	await _kick(true)
	_check(game.session.player == 1 and game.session.scores == [0, 3], "Field goal keeps possession")
	await _click(game.restart)
	await _click(game.action)
	await _shoot(SCORE, Result.TOUCHDOWN)
	left = game.table.target.left
	var invalid := game.checkpoint.data.duplicate(true)
	invalid.left = -10
	await _resume()
	_check(game.session.scores == [6, 0] and game.table.target.left == left, "Restore pending extra point")
	await _kick(true)
	_check(game.session.player == 1 and game.session.scores == [7, 0], "Pass after extra point")

	await _click(game.gear)
	game.settings.points.value = 6
	await _click(game.settings.apply)
	await _shoot(SCORE, Result.TOUCHDOWN)
	await _resume()
	await _kick(false)
	_check(game.session.phase == Phase.COMPLETE, "Finish the winning kick after relaunch")
	game.free()
	await _start_game()
	_check(not game.start_menu.resume.visible, "No Continue after a win")
	game.free()

	for contents: String in ["{", '{"version":1}', JSON.stringify(invalid), '{"version":99}']:
		var file := FileAccess.open(profile + ".match", FileAccess.WRITE)
		file.store_string(contents)
		file.close()
		await _start_game()
		_check(not game.start_menu.resume.visible, "Reject invalid or newer saves")
		await _click(game.start_menu.human)
		_check(game.table.is_processing_input(), "New game still works")
		if contents.contains("99"):
			_check(FileAccess.get_file_as_string(profile + ".match") == contents, "Keep a newer save intact")
		game.free()
	print("Continue: %d failures" % failures)
	quit(1 if failures else 0)


func _resume() -> void:
	game.free()
	await _start_game()
	_check(game.start_menu.resume.has_focus(), "Continue the last match")
	await _click(game.start_menu.resume)
	_check(not game.vs_bot and game.bottom_scores.visible and game.session.phase == Phase.READY,
		"Restore a playable local match")
	_check_scores()
