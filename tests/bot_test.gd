extends "res://tests/match_scene_test.gd"
## Reuse the match replay's synthetic pointer helpers and optional screenshots.

const Bot := Game.Bot
const Kick := Table.Kick


func _initialize() -> void:
	await process_frame
	_check(_accuracy(), "Bot shot samples completed")
	await _load_game()
	_check(await _play_bot_match(), "Bot match completed")
	game.free()
	await process_frame
	print("Bot match: %d failures" % failures)
	quit(1 if failures else 0)


func _accuracy() -> bool:
	var bot := Bot.new()
	var previous_scores := Vector2i.ZERO
	for level in Bot.Difficulty.values():
		bot.difficulty = level
		bot.rng.seed = 5678
		var posts := RandomNumberGenerator.new()
		posts.seed = 2103
		var made := Vector2i.ZERO
		for factor: float in Game.FRICTION:
			var tuning: Football.Tuning = Football.DEFAULT_TUNING.duplicate()
			tuning.linear_deceleration *= factor
			for n in 200:
				var ball := Football.new(tuning, true)
				if n % 2 == 0:
					# Include short handoffs at the corners facing the wrong way.
					ball.center = Vector2(0.1, lerpf(0.1, Football.TABLE.y - 0.1, n / 198.0))
					ball.angle = n * 0.17
				ball.launch(ball.center, bot.impulse(ball, null))
				if ball.state != Football.State.SLIDING:
					return false
				ball.step(3)
				if ball.state == Football.State.TOUCHDOWN:
					made.x += 1
				ball = Football.new(tuning, true)
				var kick := Kick.new(posts, tuning.post_spacing)
				ball.launch(ball.center, bot.impulse(ball, kick))
				ball.step(3)
				if kick.judge(Football.START, ball.relative_to_goal(ball.center), true) == Kick.Verdict.GOOD:
					made.y += 1
		print(Bot.Difficulty.keys()[level], " / 600 each: ", made.x, " touchdowns, ", made.y, " kicks")
		_check(made.x > previous_scores.x and made.y > previous_scores.y, "Difficulty affects both shots")
		previous_scores = made
	return true


func _play_bot_match() -> bool:
	var menu := game.settings
	var table := game.table
	var base := Football.DEFAULT_TUNING.linear_deceleration
	await _capture("opening")
	await _click(game.gear)
	_check(menu.visible and menu.points.value == 42 and not menu.vs_bot, "Default match settings")
	_check(menu.mode.get_pressed_button().has_focus() and not table.is_processing_input(), "Popup owns input")
	await _click(menu.mode.get_buttons()[1])
	_check(menu.apply.text == "New match", "Mode switch warns about reset")
	await _capture("settings")
	for control: Control in menu.find_children("*", "Control", true, false):
		_check(table.safe_area.encloses(_bounds(control)), "Reachable " + control.name)
	await _click(menu.cancel)
	_check(not game.vs_bot and game.gear.has_focus(), "Cancel discards draft")
	await _click(game.gear)
	await _click(menu.mode.get_buttons()[1])
	await _click(menu.difficulty.get_buttons()[2])
	# Tap near the left end of the slider, then fine-tune using the stepper.
	var inset := menu.points.get_theme_icon("grabber").get_width() * 0.5
	var x := lerpf(inset, menu.points.size.x - inset, 4.0 / 98.0)
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = menu.points.get_global_transform_with_canvas() * Vector2(x, menu.points.size.y / 2)
		click.pressed = down
		root.push_input(click, true)
	_check(menu.target_score == 5, "Slider sets the target")
	await _click(menu.points.get_parent().get_child(2))
	_check(menu.target_score == 6, "Plus adjusts by one point")
	await _click(menu.apply)
	_check(game.vs_bot and game.session.target_score == 6 and game.status.text == "First to 6", "Custom target")
	_check(game.bot.difficulty == Bot.Difficulty.HARD and table.single_seat and not game.bottom_scores.visible,
		"Bot replaces the opposite seat")
	_check(game.top_scores.names[1].text == "BOT" and table.is_processing_input(), "Human opens")
	await _capture("player")
	game.bot.rng.seed = 5
	var ball := table.ball
	_flick(SHORT)
	await _wait_for_turn()
	_check(game.session.player == 1 and table.ball == ball and table.ball.attacks_down, "Bot inherits the short")
	_check(game.status.text == "Bot’s turn" and not table.is_processing_input(), "No human bot input")
	await _capture("bot")
	_flick(OFF)
	await _click(game.gear)
	await _capture("bot-settings")
	await create_timer(1.0).timeout
	_check(game.session.phase == Phase.READY and ball.state == Football.State.READY, "Bot waits behind popup")
	await _click(menu.cancel)
	await _wait_for_turn()
	_check(game.session.scores[1] == 6 and game.session.shot == Shot.EXTRA_POINT, "Bot still gets winning kick")
	await _capture("extra")
	await _wait_for_turn()
	_check(game.session.winner() == 1 and game.session.scores[1] == 7 and game.heading.text == "Bot wins!",
		"Automatic extra point and finish")
	await _capture("final")
	await _click(game.action)
	_check(game.session.player == 1 and game.session.target_score == 6, "Bot opens rematch")
	await _click(game.restart)
	await create_timer(1.0).timeout
	_check(table.ball.state == Football.State.READY, "Restart confirmation suspends bot")
	game.bot.rng.seed = 0
	await _click(game.cancel)
	await _wait_for_turn()
	if game.session.shot == Shot.EXTRA_POINT:
		await _wait_for_turn()
	_check(game.session.player == 0 and table.is_processing_input(), "Bot returns control to the human")
	await _click(game.restart)
	await _click(game.action)
	game.session.offs[0] = 2
	_flick(OFF)
	await _wait_for_turn()
	_check(game.session.shot == Shot.FIELD_GOAL and game.session.player == 1, "Bot awarded third-Off kick")
	var target := table.target
	await _click(game.gear)
	await _click(menu.friction.get_buttons()[2])
	await _click(menu.apply)
	_check(table.target == target and table.ball.tuning.linear_deceleration > base, "New friction, same posts")
	await _wait_for_turn()
	_check(game.session.player == 1 and game.session.offs == [0, 0] and game.session.shot == Shot.REGULAR,
		"Field goal preserves bot possession")
	await _click(game.gear)
	await _click(menu.mode.get_buttons()[0])
	await _click(menu.friction.get_buttons()[0])
	await _click(menu.apply)
	_check(game.bottom_scores.visible and not game.vs_bot and table.ball.tuning.linear_deceleration < base,
		"Return to two seats with low friction")
	await create_timer(1.0).timeout
	_check(game.bot_delay.is_stopped() and table.is_processing_input(), "No stale bot timer")
	_flick(SHORT)
	await _click(game.gear)
	var frozen := table.ball.center
	await _click(menu.friction.get_buttons()[1])
	_check(table.ball.center == frozen, "Settings freeze flight")
	await _click(menu.apply)
	_check(table.ball.tuning.linear_deceleration < base, "In-flight shot keeps friction")
	await _wait_for_turn()
	_check(table.ball.tuning.linear_deceleration == base and Football.DEFAULT_TUNING.linear_deceleration == base,
		"Next shot uses restored friction without changing the shared resource")
	return true


func _wait_for_turn() -> void:
	# Wait for a new result and the end of its display, including bot think time.
	for i in 300:
		if not game.hold.is_stopped():
			await game.hold.timeout
			await process_frame
			return
		await process_frame
	_check(false, "Timed out waiting for shot")
