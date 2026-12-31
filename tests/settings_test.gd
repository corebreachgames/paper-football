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
	_flick(SHORT)
	for i in 180:
		if game.session.player == 1:
			break
		await process_frame
	_check(game.session.player == 1 and not game.hold.is_stopped(), "Exit during the result hold")
	return true


func _choose_saved_mode() -> void:
	await _start_game()
	var choice := game.start_menu.bot if game.vs_bot else game.start_menu.human
	_check(game.start_menu.resume.has_focus(), "Offer the last game before starting fresh")
	await _click(choice)


func _reopen() -> bool:
	await _start_game()
	await create_timer(1.0).timeout
	_check(game.start_menu.resume.has_focus() and game.bot_delay.is_stopped(), "Bot waits for Continue")
	await _click(game.start_menu.resume)
	_check(game.vs_bot and game.session.player == 1 and not game.bot_delay.is_stopped(), "Resume bot turn")
	_check(game.table.ball.attacks_down and game.table.ball.center.y < Football.START.y,
		"Bot inherits the stopped ball")
	_check(game.bot.difficulty == Game.Bot.Difficulty.HARD and game.friction == 0
		and game.session.target_score == 21, "Continue with saved rules")
	game.free()
	await _choose_saved_mode()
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
	await _choose_saved_mode()
	_check(game.vs_bot and game.session.target_score == 21 and game.friction == 1, "Recover previous settings")
	await _click(game.gear)
	menu = game.settings
	await _click(menu.friction.get_buttons()[2])
	await _click(menu.apply)
	_check(game.friction == 2 and not menu.visible, "Can save after recovery")
	game.free()
	var future := '{"version":99}'
	_replace_file(future)
	await _choose_saved_mode()
	_check(not game.vs_bot and game.session.target_score == 42, "Unknown version uses defaults")
	await _click(game.gear)
	await _click(game.settings.apply)
	_check(FileAccess.get_file_as_string(profile) == future, "Preserve newer file")
	game.free()
	_replace_file('{"version":1,"vs_bot":true,"difficulty":3,"friction":-1,"target_score":0}')
	await _choose_saved_mode()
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
	await _choose_saved_mode()
	_check(not game.vs_bot and game.session.target_score == 99 and game.friction == 2
		and game.bot.difficulty == Game.Bot.Difficulty.EASY, "Two-player choices persist")
	return true


func _replace_file(contents: String) -> void:
	var file := FileAccess.open(profile, FileAccess.WRITE)
	_check(file != null and file.store_string(contents), "Write test fixture")
