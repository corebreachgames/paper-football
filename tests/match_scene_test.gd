extends SceneTree

const Game := preload("res://scripts/match.gd")
const Session := Game.Session
const Phase := Session.Phase
const Shot := Session.Shot
const Result := Session.Result
const Football := Game.Football
const Table := Game.Table
const SHORT := Vector2(0, -15)
const SCORE := Vector2(0, -27)
const OFF := Vector2(0, -40)

var game: Game
var profile := "user://match_test_%d.json" % OS.get_process_id()
var failures := 0
var shots := 0
var capture_dir := OS.get_environment("PAPER_FOOTBALL_CAPTURE")


func _initialize() -> void:
	await process_frame
	await _load_game()
	_check(await _play(), "Scene replay completed")
	game.free()
	await _load_game()
	await _shoot(SHORT, Result.SHORT)
	_check(game.session.player == 1 and game.session.last_player == 0, "Fresh scene consumed exactly one turn")
	game.free()
	print("Match scene: %d shots, %d failures" % [shots, failures])
	quit(1 if failures > 0 or shots != 37 else 0)


func _finalize() -> void:
	if profile.is_empty():
		return
	for suffix in ["", ".tmp", ".bak", ".match", ".match.tmp"]:
		if FileAccess.file_exists(profile + suffix):
			DirAccess.remove_absolute(profile + suffix)


func _start_game() -> void:
	game = (load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene).instantiate()
	game.preferences.path = profile
	game.checkpoint.path = profile + ".match"
	root.add_child(game)
	game.table.kick_rng.seed = 2103
	await process_frame
	await process_frame
	var menu := game.start_menu
	_check(menu.visible and not game.table.is_processing_input(), "Choose an opponent before playing")
	_check(not game.gear.visible and not game.restart.visible and game.bot_delay.is_stopped(),
		"Only opponent choices available")
	for button: Button in [menu.human, menu.bot]:
		_check(game.table.safe_area.encloses(_bounds(button)), "Reachable " + button.text)
	_flick(SHORT)
	_check(game.session.phase == Phase.HANDOFF and game.table.ball.state == Football.State.READY,
		"Opening popup blocks flicks")


func _load_game() -> void:
	await _start_game()
	await _click(game.start_menu.human)
	_check(not game.start_menu.visible and not game.vs_bot, "Friend plays from the opposite end")
	_check(not game.card.visible and game.table.is_processing_input(), "Ready after choosing a friend")
	_check(game.session.player == 0 and game.session.phase == Phase.READY, "Player one starts")
	_check(not game.table.reset.visible, "Practice reset hidden")
	var area := game.table.safe_area
	_check(area.encloses(_bounds(game.restart)), "Reachable restart at %s" % root.size)
	_check(game.status.text == "First to 42", "Opening target")
	var top := game.top_scores
	var bottom := game.bottom_scores
	_check(top.rotation == 0 and is_equal_approx(bottom.rotation, PI), "Opposite seats")
	for board in [top, bottom]:
		_check(area.encloses(_bounds(board)), "Visible scores at %s" % root.size)
		for label in board.names:
			_check(label.get_theme_color("font_color").get_luminance() < 0.3, "Dark player names on paper")
	_check(top.position.y < 10 and game.frame.size.y - game.restart.get_rect().end.y < 13,
		"Scoreboard and controls near the safe edges")
	var field := game.table.transform * Rect2(Table.ORIGIN, Football.TABLE)
	_check(_bounds(top).end.y + 40 < field.position.y and field.end.y + 40 < _bounds(bottom).position.y,
		"Clear space for the scoring edge at both ends")
	_check(_bounds(bottom).end.y < _bounds(game.status).position.y and game.status.position.y == game.restart.position.y,
		"Rotated scores above controls")
	_check_scores()


func _bounds(control: Control) -> Rect2:
	return control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)


func _check_scores() -> void:
	var session := game.session
	for board in [game.top_scores, game.bottom_scores]:
		for i in 2:
			_check(board.points[i].text == str(session.scores[i]), "Both seats see points")
			_check(board.counts[i].text == "Offs %d/3" % session.offs[i], "Only Off counts below names")
			_check(board.names[i].text.begins_with("›") == (i == session.player and session.phase != Phase.COMPLETE),
				"Both seats see the active player")


func _play() -> bool:
	var session := game.session
	await _capture("opening")
	# Eight alternating flicks on the same piece of paper, beyond the old limit.
	for n in 8:
		await _shoot(SHORT, Result.SHORT, n == 1, 12.0 if n == 0 else 0.0)
		_check(session.player == (n + 1) % 2 and session.scores == [0, 0], "Unlimited exchange")
		if n == 0:
			_check(absf(game.table.ball.angle) > 0.1, "Inherited rotation")
			await _capture("inherit")
			await _click(game.restart)
			await _click(game.cancel)
	_check(game.table.ball.center.distance_to(Football.START) < 0.05, "Eight equal and opposite flicks")
	await _shoot(SHORT, Result.SHORT)
	await _shoot(Vector2(0, -20.7), Result.TOUCHDOWN)
	_check(session.player == 1 and session.scores == [0, 6] and session.shot == Shot.EXTRA_POINT,
		"Player 2 scores at bottom from inherited spot")
	await _kick(false)
	_check(session.player == 0 and session.scores == [0, 6], "Miss passes to Player 1")
	for n in 6:
		await _shoot(SCORE, Result.TOUCHDOWN)
		_check(session.shot == Shot.EXTRA_POINT and session.player == 0, "Scorer keeps the kick")
		await _kick(true)
		if n == 2:
			_check(session.scores == [21, 6] and session.phase == Phase.READY, "Play continues at 21")
		if n < 5:
			await _shoot(OFF, Result.OFF)
	_check(session.phase == Phase.COMPLETE and session.scores == [42, 6] and session.winner() == 0,
		"Sixth extra point wins")
	_check(game.heading.text == "Player 1 wins!" and game.action.text == "Play again", "Shown winner")
	await _capture("final")
	_flick(OFF)
	_check(session.phase == Phase.COMPLETE, "No input after full time")
	await _click(game.action)
	_check(session.player == 1 and session.scores == [0, 0], "Rematch swaps opener")

	for i in 3:
		await _shoot(SHORT, Result.SHORT)
		await _shoot(OFF, Result.OFF)
	_check(session.offs == [3, 0] and session.shot == Shot.FIELD_GOAL and session.player == 1,
		"Third Off awards Player 2 a field goal")
	var target := game.table.target
	await _click(game.restart)
	_check(game.cancel.has_focus(), "Safe default for confirmation")
	await _click(game.cancel)
	_check(session.offs == [3, 0] and session.phase == Phase.READY and not game.card.visible, "Cancel preserves pending kick")
	_check(game.table.target == target, "Restart cancellation keeps the posts")
	await _kick(true)
	_check(session.scores == [0, 3] and session.player == 1, "Field goal preserves normal possession")
	await _shoot(SHORT, Result.SHORT)
	_touch(Vector2.ZERO, true)
	await _click(game.restart)
	_touch(SCORE, false)
	_check(session.phase == Phase.CONFIRM_RESTART and session.scores == [0, 3], "Stale lift ignored")
	await _click(game.action)
	_check(session.phase == Phase.READY and not game.card.visible and session.player == 0 and session.offs == [0, 0]
		and session.scores == [0, 0] and game.table.ball.center == Football.START, "Restart swaps player")
	_check_scores()
	return true


func _kick(aim_inside: bool) -> void:
	var target := game.table.target
	var x := (target.left + target.right) * 0.5
	if not aim_inside:
		x = target.left - 12 if x >= Football.START.x else target.right + 12
	# Aim for a known crossing point using the actual target for this attempt.
	var toward := Vector2(x, Table.Kick.LINE_Y) - Football.START
	await _shoot(toward.normalized() * 29, Result.GOOD if aim_inside else Result.MISS)


func _shoot(delta: Vector2, expected: Session.Result, pause := false, offset := 0.0) -> void:
	var session := game.session
	var kicker := session.player
	var kind := session.shot
	var ball := game.table.ball
	var start := ball.center
	var angle := ball.angle
	var down := kicker == 1
	var inherited := session.plays_from_rest()
	_check(session.phase == Phase.READY and not game.card.visible and game.table.is_processing_input()
		and ball.state == Football.State.READY, "Automatic handoff")
	_check_scores()
	_check(ball.attacks_down == down, "Correct target edge")
	if not inherited:
		_check(start == (Vector2(188, 104) if down else Football.START)
			and is_equal_approx(angle, PI if down else 0.0), "Fresh shot on own mark")
	if shots == 1:
		_touch(Vector2.ZERO, true)
		_touch(Vector2(0, 40), false, true)
		_check(ball.state == Football.State.READY and session.player == 1, "Canceled inherited shot")
	_check(game.table.kicking == (kind != Shot.REGULAR), "Correct target")
	var goal := game.table.target
	if kind == Shot.EXTRA_POINT and not down and shots == 12:
		await _capture("extra")
	if kind == Shot.FIELD_GOAL:
		_touch(Vector2.ZERO, true)
		_touch(SCORE, false, true)
		_flick(Vector2.ZERO)
		_check(session.phase == Phase.READY and session.offs == [3, 0], "Canceled and tapped kick")
		game.table._layout()
		_check(game.table.target == goal, "Canceled touches and resize keep the posts")
		await _capture("kick")
	var contact := Vector2(offset, 0)
	_touch(contact, true)
	_touch(contact + Vector2(delta.x, -delta.y if down else delta.y), false)
	_check(session.phase == Phase.IN_FLIGHT and (ball.velocity.y > 0 if down else ball.velocity.y < 0),
		"Launch toward active edge")
	if kind != Shot.REGULAR:
		_check(session.offs == [0, 0], "Bonus launch")
	if pause:
		await process_frame
		await _click(game.restart)
		var frozen := game.table.ball.center
		_flick(OFF)
		await process_frame
		_check(session.phase == Phase.CONFIRM_RESTART and game.table.ball.center == frozen, "Paused")
		await _click(game.cancel)
		_check(session.phase == Phase.IN_FLIGHT, "Resumed")
	for i in 300:
		if not game.hold.is_stopped():
			break
		await process_frame
	_check(goal == game.table.target, "Target stays fixed through the crossing")
	var settled := ball.center
	var rotation := ball.angle
	if expected == Result.TOUCHDOWN and down:
		await _capture("bottom")
	_check(not game.card.visible and not game.table.is_processing_input(), "Result hold gates input")
	_touch(Vector2.ZERO, true)
	for i in 60:
		if game.hold.is_stopped():
			break
		await process_frame
	_touch(SCORE, false)
	_check(game.card.visible == (session.phase == Phase.COMPLETE), "Only the final result opens a card")
	_check(session.phase in [Phase.READY, Phase.COMPLETE], "Stale lift did not take the next shot")
	if expected == Result.SHORT:
		_check(game.table.ball == ball and ball.center == settled and ball.angle == rotation
			and ball.velocity == Vector2.ZERO and ball.spin == 0.0, "No repositioning after rest")
	shots += 1
	_check(session.last_result == expected and session.last_player == kicker,
		"Shot %d expected %s got %s" % [shots, Result.keys()[expected], Result.keys()[session.last_result]])
	_check_scores()


func _flick(delta: Vector2) -> void:
	# Same-frame events exercise the same 25 ms timing floor as frame_rate_test.
	_touch(Vector2.ZERO, true)
	_touch(delta, false)


func _touch(delta: Vector2, down: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = game.table.to_global(Table.ORIGIN + game.table.ball.center + delta)
	event.index = 1
	event.pressed = down
	event.canceled = canceled
	root.push_input(event, true)


func _click(button: Button) -> void:
	var point := button.get_global_transform_with_canvas() * (button.size * 0.5)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = down
		root.push_input(event, true)
	await process_frame
	await process_frame


func _capture(label: String) -> void:
	if capture_dir.is_empty():
		return
	await RenderingServer.frame_post_draw
	var path := capture_dir.path_join(label + ".png")
	_check(root.get_texture().get_image().save_png(path) == OK, "Capture " + label)


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 8:
			push_error(label)
