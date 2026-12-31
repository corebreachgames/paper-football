extends "res://tests/match_scene_test.gd"


func _initialize() -> void:
	await process_frame
	await _start_game()
	_check(not game.start_menu.resume.visible and game.start_menu.human.has_focus(), "First launch offers local play first")
	await _capture("opponents")
	await _click(game.start_menu.bot)
	_check(game.vs_bot and game.table.single_seat and not game.bottom_scores.visible, "Bot takes the second seat")
	_check(game.session.player == 0 and game.table.is_processing_input(), "Human opens against the bot")
	await _capture("solo")
	_flick(SHORT)
	for i in 180:
		if game.session.phase == Phase.READY:
			break
		await process_frame
	await process_frame
	_check(game.session.player == 1 and not game.bot_delay.is_stopped(), "Bot takes the next flick")
	game.free()

	await _start_game()
	_check(game.start_menu.resume.has_focus() and game.start_menu.resume.text.contains("Bot"), "Continue bot game first")
	await _capture("continue-bot")
	await _click(game.start_menu.human)
	_check(not game.vs_bot and game.bottom_scores.visible and not game.table.single_seat, "Return to two seats")
	_check(game.session.player == 0 and game.session.scores == [0, 0], "New game starts fresh")
	await _capture("local")
	await _shoot(SCORE, Result.TOUCHDOWN)
	game.free()

	await _start_game()
	_check(game.start_menu.resume.has_focus() and game.start_menu.resume.text.contains("P2"), "Continue local game first")
	_check(game.start_menu.resume.text.contains("6 – 0"), "Show the saved score")
	await _capture("continue-local")
	await _key(KEY_DOWN)
	_check(game.start_menu.human.has_focus(), "Move focus to local game")
	await _key(KEY_DOWN)
	_check(game.start_menu.bot.has_focus(), "Move focus to bot")
	await _key(KEY_ENTER)
	_check(not game.start_menu.visible and game.vs_bot, "Activate focused choice")
	game.free()
	print("Start menu: %d failures" % failures)
	quit(1 if failures else 0)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event, true)
		await process_frame
