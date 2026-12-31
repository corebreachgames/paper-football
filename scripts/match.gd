extends Node

const Bot := preload("res://scripts/bot.gd")
const Settings := preload("res://scripts/settings.gd")
const StartMenu := preload("res://scripts/start_menu.gd")
const Preferences := preload("res://scripts/preferences.gd")
const MatchSave := preload("res://scripts/match_save.gd")
const FRICTION := [0.75, 1.0, 1.25]
const Session := preload("res://scripts/match_session.gd")
const Scoreboard := preload("res://scripts/scoreboard.gd")
const Table := preload("res://scripts/table.gd")
const Football := preload("res://scripts/football.gd")
const Shot := Session.Shot
const Phase := Session.Phase
const Result := Session.Result
const PAUSE_ICON := preload("res://assets/icons/pause.svg")

var preferences := Preferences.new()
var checkpoint := MatchSave.new()
var next_posts: Table.Kick
var session := Session.new()
var bot := Bot.new()
var vs_bot := false
var friction := 1
var bot_delay := Timer.new()
@onready var gear: Button = %Gear
@onready var settings: Settings = %Settings
@onready var start_menu: StartMenu = %StartMenu
@onready var table: Table = $Table
@onready var base_friction := table.tuning.linear_deceleration
@onready var hud: CanvasLayer = $HUD
@onready var card: PanelContainer = %Card
@onready var caption: Label = %Caption
@onready var heading: Label = %Heading
@onready var detail: Label = %Detail
@onready var action: Button = %Action
@onready var cancel: Button = %Cancel
@onready var restart: Button = %Restart
@onready var status: Label = %Status
@onready var hold: Timer = $Hold
@onready var frame: Control = %Frame
@onready var top_scores: Scoreboard = %TopScores
@onready var bottom_scores: Scoreboard = %BottomScores


func _ready() -> void:
	table.reset.hide()
	_on_layout(table.transform)
	table.layout_changed.connect(_on_layout)
	table.launched.connect(_on_launch)
	table.regular_finished.connect(_on_regular)
	table.kick_finished.connect(_on_kick)
	action.pressed.connect(_on_action)
	restart.pressed.connect(_on_restart)
	cancel.pressed.connect(_on_cancel)
	hold.timeout.connect(_handoff)
	bot_delay.one_shot = true
	bot_delay.wait_time = 0.75
	bot_delay.timeout.connect(_play_bot)
	add_child(bot_delay)
	gear.pressed.connect(_open_settings)
	settings.canceled.connect(_close_settings)
	settings.applied.connect(_apply_settings)
	status.draw.connect(_draw_pause)
	var saved := preferences.restore()
	if not saved.is_empty():
		vs_bot = saved.vs_bot
		bot.difficulty = int(saved.difficulty) as Bot.Difficulty
		session.target_score = int(saved.target_score)
		_set_friction(int(saved.friction))
	start_menu.human.pressed.connect(_choose_opponent.bind(false))
	start_menu.bot.pressed.connect(_choose_opponent.bind(true))
	start_menu.resume.pressed.connect(_continue_match)
	checkpoint.restore(table.tuning.post_spacing)
	table.set_single_seat(true)
	_refresh()
	start_menu.open(checkpoint.data, checkpoint.notice, vs_bot)


func _continue_match() -> void:
	var saved := checkpoint.data
	vs_bot = saved.vs_bot
	bot.difficulty = int(saved.difficulty) as Bot.Difficulty
	_set_friction(int(saved.friction))
	session.restore_handoff(saved)
	table.set_single_seat(vs_bot)
	if session.plays_from_rest():
		table.ball.center = Vector2(saved.x, saved.y)
		table.ball.angle = saved.angle
		table.ball.state = Football.State.SHORT
	elif session.shot != Shot.REGULAR:
		next_posts = Table.Kick.new(table.kick_rng, table.tuning.post_spacing, int(saved.left))
	start_menu.hide()
	_handoff()


func _choose_opponent(play_bot: bool) -> void:
	if play_bot != vs_bot:
		var result := preferences.save(play_bot, bot.difficulty, friction, session.target_score)
		if result != OK and result != ERR_UNAVAILABLE:
			preferences.notice = "Couldn’t save the selected mode."
	start_menu.hide()
	_new_match(play_bot, session.target_score)


func _new_match(play_bot: bool, target: int) -> void:
	bot_delay.stop()
	vs_bot = play_bot
	session = Session.new()
	session.target_score = target
	table.set_single_seat(vs_bot)
	_save_turn()
	_handoff()


func _active_player() -> int:
	if not hold.is_stopped():
		return session.last_player
	return -1 if session.phase == Phase.COMPLETE else session.player


func _draw_pause() -> void:
	if session.phase == Phase.CONFIRM_RESTART:
		status.draw_texture_rect(PAUSE_ICON, Rect2(9, 12, 24, 24), false)


func _on_layout(fit: Transform2D) -> void:
	hud.transform = fit
	# Anchor both ends to the safe area, including extra height on tall phones.
	var bounds := fit.affine_inverse() * table.safe_area
	frame.position.y = bounds.position.y
	frame.size.y = bounds.size.y


func _handoff() -> void:
	if session.ready_up():
		table.prepare_shot(next_posts, session.player == 1, session.plays_from_rest())
	_refresh()


func _save_turn() -> void:
	if session.phase == Phase.COMPLETE:
		checkpoint.clear()
		return
	# Pick the next target before the result hold so closing during it preserves the kick.
	next_posts = null
	if session.shot != Shot.REGULAR:
		next_posts = Table.Kick.new(table.kick_rng, table.tuning.post_spacing)
	checkpoint.capture(session, vs_bot, table.ball, next_posts)
	checkpoint.write(bot.difficulty, friction)


func _bot_turn() -> bool:
	return vs_bot and session.player == 1


func _play_bot() -> void:
	if _bot_turn() and session.phase == Phase.READY and not settings.visible:
		table.launch_center(bot.impulse(table.ball, table.target))


func _open_settings() -> void:
	settings.open(vs_bot, bot.difficulty, friction, session.target_score)
	if not preferences.notice.is_empty():
		settings.show_notice(preferences.notice)
	elif not checkpoint.notice.is_empty():
		settings.show_notice(checkpoint.notice)
	_refresh()


func _close_settings() -> void:
	settings.hide()
	_refresh()
	gear.grab_focus()


func _set_friction(index: int) -> void:
	if friction == index:
		return
	friction = index
	# A shot in flight keeps its original resource until the next handoff.
	table.tuning = table.tuning.duplicate()
	table.tuning.linear_deceleration = base_friction * FRICTION[friction]
	if session.phase == Phase.READY:
		table.ball.tuning = table.tuning


func _apply_settings() -> void:
	var result := preferences.save(settings.vs_bot, settings.level,
		settings.friction_index, settings.target_score)
	if result != OK:
		var message := "Couldn’t save settings. Try again."
		settings.show_notice(preferences.notice if result == ERR_UNAVAILABLE else message)
		return
	bot.difficulty = settings.level
	_set_friction(settings.friction_index)
	if settings.new_match:
		settings.hide()
		_new_match(settings.vs_bot, settings.target_score)
	else:
		checkpoint.write(bot.difficulty, friction)
		_close_settings()


func _on_action() -> void:
	if session.restart():
		bot_delay.stop()
		hold.stop()
		_save_turn()
		_handoff()


func _on_restart() -> void:
	if session.request_restart():
		_refresh()


func _on_cancel() -> void:
	if session.cancel_restart():
		_refresh()
		restart.grab_focus()


func _on_launch() -> void:
	if session.launch():
		_refresh()


func _on_regular(outcome: Football.State) -> void:
	if session.resolve_regular(outcome):
		_show_result()


func _on_kick(good: bool) -> void:
	if session.resolve_kick(good):
		_show_result()


func _show_result() -> void:
	_save_turn()
	if session.last_points > 0:
		table.feedback.score(Table.ORIGIN + table.ball.center, Table.DESIGN.x,
			session.last_points, table.kicking)
	# Keep the decisive pose visible briefly before enabling the next flick.
	var duration := 0.50 if session.last_points > 0 else 0.40
	hold.start(0.30 if session.phase == Phase.COMPLETE else duration)
	_refresh()


func _shot_text() -> String:
	if session.shot == Shot.REGULAR:
		return "Bot’s turn" if _bot_turn() else "First to %d" % session.target_score
	var label := "Extra point" if session.shot == Shot.EXTRA_POINT else "Field goal"
	if _bot_turn():
		return "Bot · " + label
	return "%s  ·  +%d" % [label, session.kick_points()]


func _result_text() -> String:
	var label := ""
	match session.last_result:
		Result.NONE:
			return "PAPER FOOTBALL"
		Result.SHORT:
			label = "Short"
		Result.OFF:
			label = "Off"
		Result.TOUCHDOWN:
			label = "Touchdown"
		Result.GOOD:
			label = "Kick good"
		Result.MISS:
			label = "Kick missed"
	if session.last_points > 0:
		label += "  +%d" % session.last_points
	if vs_bot:
		return ("You" if session.last_player == 0 else "Bot") + " · " + label
	return "P%d  ·  %s" % [session.last_player + 1, label]


func _refresh() -> void:
	var phase := session.phase
	var confirming := phase == Phase.CONFIRM_RESTART
	var complete := phase == Phase.COMPLETE
	var holding := not hold.is_stopped()
	var paused := confirming or settings.visible or start_menu.visible
	var ready := phase == Phase.READY and not paused
	bot_delay.paused = paused
	if ready and _bot_turn() and bot_delay.is_stopped():
		bot_delay.start()
	table.set_process_input(ready and not _bot_turn())
	table.set_physics_process(not paused)
	if not table.is_processing_input():
		table.flick.cancel()
	table.queue_redraw()
	var active := _active_player()
	top_scores.refresh(session, active, vs_bot)
	top_scores.visible = not start_menu.visible
	status.visible = not start_menu.visible
	bottom_scores.visible = not vs_bot and not start_menu.visible
	if not vs_bot:
		bottom_scores.refresh(session, active, false)

	card.visible = confirming or (complete and not holding and not settings.visible)
	gear.visible = not paused and not holding
	restart.visible = gear.visible and not complete
	cancel.visible = confirming
	status.text = _shot_text()
	if holding:
		status.text = _result_text()
	elif confirming:
		status.text = "Match paused"
	elif complete:
		status.text = "Player %d starts next" % (2 - session.starter)
		if vs_bot:
			status.text = "Bot starts next" if session.starter == 0 else "You start next"
	if not card.visible:
		return
	caption.text = _result_text()
	if confirming:
		caption.text = "RESTART MATCH"
		heading.text = "Start over?"
		detail.text = "Restart clears both scores."
		action.text = "Restart"
		cancel.grab_focus()
	elif complete:
		var winner := session.winner()
		heading.text = "Player %d wins!" % (winner + 1)
		if vs_bot:
			heading.text = "You win!" if winner == 0 else "Bot wins!"
		detail.text = "Final score    %d  –  %d" % [session.scores[0], session.scores[1]]
		action.text = "Play again"
		action.grab_focus()
