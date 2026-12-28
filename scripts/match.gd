extends Node

const Session := preload("res://scripts/match_session.gd")
const Scoreboard := preload("res://scripts/scoreboard.gd")
const Table := preload("res://scripts/table.gd")
const Football := preload("res://scripts/football.gd")
const Shot := Session.Shot
const Phase := Session.Phase
const Result := Session.Result
const PAUSE_ICON := preload("res://assets/icons/pause.svg")

var session := Session.new()
@onready var table: Table = $Table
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
	status.draw.connect(_draw_pause)
	_handoff()


func _active_player() -> int:
	if not hold.is_stopped():
		return session.last_player
	return -1 if session.phase == Phase.COMPLETE else session.player


func _draw_pause() -> void:
	if session.phase == Phase.CONFIRM_RESTART:
		status.draw_texture_rect(PAUSE_ICON, Rect2(24, 12, 24, 24), false)


func _on_layout(fit: Transform2D) -> void:
	hud.transform = fit
	# Anchor both ends to the safe area, including extra height on tall phones.
	var bounds := fit.affine_inverse() * table.safe_area
	frame.position.y = bounds.position.y
	frame.size.y = bounds.size.y


func _handoff() -> void:
	if session.ready_up():
		table.prepare_shot(session.shot != Shot.REGULAR, session.player == 1, session.plays_from_rest())
	_refresh()


func _on_action() -> void:
	if session.restart():
		hold.stop()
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
	if session.last_points > 0:
		table.feedback.score(Table.ORIGIN + table.ball.center, Table.DESIGN.x,
			session.last_points, table.kicking)
	# Keep the decisive pose visible briefly before enabling the next flick.
	var duration := 0.50 if session.last_points > 0 else 0.40
	hold.start(0.30 if session.phase == Phase.COMPLETE else duration)
	_refresh()


func _shot_text() -> String:
	if session.shot == Shot.REGULAR:
		return "First to %d" % Session.TARGET_SCORE
	var label := "Extra point" if session.shot == Shot.EXTRA_POINT else "Field goal"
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
	return "P%d  ·  %s" % [session.last_player + 1, label]


func _refresh() -> void:
	var phase := session.phase
	var confirming := phase == Phase.CONFIRM_RESTART
	var complete := phase == Phase.COMPLETE
	var holding := not hold.is_stopped()
	table.set_process_input(phase == Phase.READY)
	table.set_physics_process(not confirming)
	if phase != Phase.READY:
		table.flick.cancel()
	table.queue_redraw()
	var active := _active_player()
	top_scores.refresh(session, active)
	bottom_scores.refresh(session, active)

	card.visible = confirming or (complete and not holding)
	restart.visible = not confirming and not complete and not holding
	cancel.visible = confirming
	status.text = _shot_text()
	if holding:
		status.text = _result_text()
	elif confirming:
		status.text = "Match paused"
	elif complete:
		status.text = "Player %d starts next" % (2 - session.starter)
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
		detail.text = "Final score    %d  –  %d" % [session.scores[0], session.scores[1]]
		action.text = "Play again"
		action.grab_focus()
