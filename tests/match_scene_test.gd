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
const WIDE := Vector2(10, -29)

var game: Game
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
	_check(game.session.remaining == [2, 3], "Fresh scene consumed exactly one turn")
	game.free()
	print("Match scene: %d shots, %d failures" % [shots, failures])
	quit(1 if failures > 0 or shots != 22 else 0)


func _load_game() -> void:
	game = (load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	_check(game.card.visible and game.action.has_focus(), "Opening handoff with focus")
	_check(game.session.player == 0 and game.session.phase == Phase.HANDOFF, "Player one starts")
	_check(not game.table.reset.visible, "Practice reset hidden")
	var area := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	for button: Button in [game.action, game.restart]:
		var bounds := button.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, button.size)
		_check(area.encloses(bounds), "Reachable button at %s" % root.size)


func _play() -> bool:
	var session := game.session
	await _capture("handoff")
	_flick(SCORE)
	_check(session.phase == Phase.HANDOFF and game.table.ball.state == Football.State.READY,
		"Flick blocked before Ready")
	await _shoot(SCORE, Result.TOUCHDOWN, true)
	_check(session.player == 0 and session.scores == [6, 0] and session.shot == Shot.EXTRA_POINT,
		"Touchdown earns same player a kick")
	await _shoot(SCORE, Result.GOOD)
	_check(session.player == 1 and session.scores == [7, 0], "Possession changes after extra point")
	for i in 4:
		await _shoot(SHORT, Result.SHORT)
	await _shoot(SCORE, Result.TOUCHDOWN)
	_check(session.remaining == [0, 0] and session.phase == Phase.HANDOFF, "Final kick pending")
	await _shoot(WIDE, Result.MISS)
	_check(session.phase == Phase.COMPLETE and session.scores == [7, 6] and session.winner() == 0,
		"Wide extra point leaves a 7–6 winner")
	_check(game.heading.text == "Player 1 wins!" and game.action.text == "Play again", "Shown winner")
	await _capture("final")
	_flick(OFF)
	_check(session.phase == Phase.COMPLETE, "No input after full time")
	await _click(game.action)
	_check(session.player == 1 and session.scores == [0, 0], "Rematch swaps opener")

	# Player 1 goes Off on the sixth regular flick. No regular turns remain.
	for i in 3:
		await _shoot(SHORT, Result.SHORT)
		await _shoot(OFF, Result.OFF)
	_check(session.offs == [3, 0] and session.shot == Shot.FIELD_GOAL and session.player == 1,
		"Final Off earns the opponent a field goal")
	await _click(game.restart)
	_check(game.cancel.has_focus(), "Safe default for confirmation")
	await _click(game.cancel)
	_check(session.offs == [3, 0] and game.action.has_focus(), "Cancel preserves pending kick")
	await _shoot(SCORE, Result.GOOD)
	_check(session.scores == [0, 3] and session.winner() == 1, "Bonus field goal decides match")
	await _click(game.action)
	for i in 6:
		await _shoot(SHORT, Result.SHORT)
	_check(session.phase == Phase.COMPLETE and game.heading.text == "Draw", "Draw displayed")
	await _click(game.action)
	await _click(game.action)
	_touch(Vector2.ZERO, true)
	await _click(game.restart)
	_touch(SCORE, false)
	_check(session.phase == Phase.CONFIRM_RESTART and session.remaining == [3, 3], "Stale lift ignored")
	await _click(game.action)
	_check(session.phase == Phase.HANDOFF and session.player == 0 and session.offs == [0, 0],
		"Confirmed restart swaps player")
	return true


func _shoot(delta: Vector2, expected: Session.Result, pause := false) -> void:
	var session := game.session
	var kicker := session.player
	var kind := session.shot
	var old_turns := session.remaining.duplicate()
	_check(session.phase == Phase.HANDOFF and game.card.visible, "Ready requested")
	await _click(game.action)
	_check(session.phase == Phase.READY and game.table.ball.center == Football.START
		and game.table.ball.angle == 0.0 and not game.card.visible, "Same upright mark for both players")
	_check(game.table.kicking == (kind != Shot.REGULAR), "Correct target")
	if kind == Shot.FIELD_GOAL:
		_touch(Vector2.ZERO, true)
		_touch(SCORE, false, true)
		_flick(Vector2.ZERO)
		_check(session.phase == Phase.READY and session.offs == [3, 0], "Canceled and tapped kick")
		await _capture("kick")
	_flick(delta)
	_check(session.phase == Phase.IN_FLIGHT and game.table.ball.velocity.y < 0, "Upward launch")
	if kind != Shot.REGULAR:
		_check(session.remaining == old_turns and session.offs == [0, 0], "Bonus launch")
	if pause:
		await process_frame
		await _click(game.restart)
		var frozen := game.table.ball.center
		_flick(OFF)
		await process_frame
		_check(session.phase == Phase.CONFIRM_RESTART and game.table.ball.center == frozen, "Paused")
		await _click(game.cancel)
		_check(session.phase == Phase.IN_FLIGHT, "Resumed")
	for i in 360:
		if game.card.visible:
			break
		await process_frame
	shots += 1
	_check(game.card.visible and session.last_result == expected and session.last_player == kicker,
		"Shot %d expected %s got %s" % [shots, Result.keys()[expected], Result.keys()[session.last_result]])
	_check(game.points[kicker].text == str(session.scores[kicker]), "HUD reflects score")


func _flick(delta: Vector2) -> void:
	# Same-frame events exercise the same 25 ms timing floor as frame_rate_test.
	_touch(Vector2.ZERO, true)
	_touch(delta, false)


func _touch(delta: Vector2, down: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = game.table.to_global(Table.ORIGIN + Football.START + delta)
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
