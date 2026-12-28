extends "res://tests/match_scene_test.gd"
## tests/run.sh passes a shared, disposable profile to two separate game processes.


func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not args[1].is_valid_int() or args[0] not in ["save", "reopen"]:
		quit(1)
		return
	profile = "user://settings_test_%d.json" % int(args[1])
	if args[0] == "save":
		_check(await _save(), "Settings saved")
		if failures == 0:
			profile = "" # Leave the test file for the second process.
	else:
		_check(await _reopen(), "Settings restored")
	game.free()
	print("Settings %s: %d failures" % [args[0], failures])
	quit(1 if failures else 0)


func _save() -> bool:
	await _load_game()
	var menu := game.settings
	await _click(game.gear)
	await _click(menu.mode.get_buttons()[1])
	menu.points.value = 21
	await _click(menu.apply)
	_check(FileAccess.file_exists(profile), "New match writes immediately")
	await _click(game.gear)
	await _click(menu.difficulty.get_buttons()[2])
	await _click(menu.friction.get_buttons()[0])
	await _click(menu.apply)
	_check(FileAccess.file_exists(profile + ".bak"), "Apply retains the previous settings")
	await _click(game.gear)
	await _click(menu.mode.get_buttons()[0])
	menu.points.value = 99
	await _click(menu.cancel)
	game.session.scores[0] = 14
	return true


func _reopen() -> bool:
	await _start_game()
	_check(game.vs_bot and game.table.single_seat and not game.bottom_scores.visible, "Restored bot mode")
	_check(game.session.target_score == 21 and game.status.text == "First to 21", "Restored target")
	_check(game.session.scores == [0, 0] and game.table.is_processing_input(), "Fresh match")
	_check(game.bot.difficulty == Game.Bot.Difficulty.HARD, "Restored difficulty")
	_check(game.table.ball.tuning.linear_deceleration == Football.DEFAULT_TUNING.linear_deceleration * 0.75,
		"Restored friction on first shot")
	await _click(game.gear)
	var menu := game.settings
	_check(menu.vs_bot and menu.level == 2 and menu.friction_index == 0 and menu.target_score == 21,
		"Popup reflects restored choices")
	game.free()
	_replace_file("{")
	await _start_game()
	_check(game.vs_bot and game.session.target_score == 21 and game.friction == 1, "Recover previous settings")
	await _click(game.gear)
	menu = game.settings
	await _click(menu.friction.get_buttons()[2])
	await _click(menu.apply)
	_check(game.friction == 2 and not menu.visible, "Can save after recovery")
	game.free()
	var future := '{"version":99}'
	_replace_file(future)
	await _start_game()
	_check(not game.vs_bot and game.session.target_score == 42, "Unknown version uses defaults")
	await _click(game.gear)
	await _click(game.settings.apply)
	_check(FileAccess.get_file_as_string(profile) == future, "Preserve newer file")
	game.free()
	_replace_file('{"version":1,"vs_bot":true,"difficulty":3,"friction":-1,"target_score":0}')
	await _start_game()
	_check(game.vs_bot and game.friction == 1 and game.session.target_score == 21, "Invalid values use backup")
	game.free()
	_check(DirAccess.remove_absolute(profile + ".bak") == OK, "Remove test backup")
	await _load_game()
	_check(game.friction == 1 and game.bot.difficulty == Game.Bot.Difficulty.MEDIUM, "Safe defaults")
	await _click(game.gear)
	menu = game.settings
	menu.points.value = 99
	await _click(menu.difficulty.get_buttons()[0])
	await _click(menu.friction.get_buttons()[2])
	await _click(menu.apply)
	game.free()
	await _start_game()
	_check(not game.vs_bot and game.session.target_score == 99 and game.friction == 2
		and game.bot.difficulty == Game.Bot.Difficulty.EASY, "Two-player choices persist")
	return true


func _replace_file(contents: String) -> void:
	var file := FileAccess.open(profile, FileAccess.WRITE)
	_check(file != null and file.store_string(contents), "Write test fixture")
