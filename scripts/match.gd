extends Node

const Session := preload("res://scripts/match_session.gd")
const Table := preload("res://scripts/table.gd")
const Football := preload("res://scripts/football.gd")
const Shot := Session.Shot
const Phase := Session.Phase
const Result := Session.Result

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
@onready var names: Array[Label] = [%Player1, %Player2]
@onready var points: Array[Label] = [%Score1, %Score2]
@onready var counts: Array[Label] = [%Count1, %Count2]


func _ready() -> void:
	table.match_mode = true
	table.reset.hide()
	hud.transform = table.transform
	table.layout_changed.connect(_on_layout)
	table.launched.connect(_on_launch)
	table.regular_finished.connect(_on_regular)
	table.kick_finished.connect(_on_kick)
	action.pressed.connect(_on_action)
	restart.pressed.connect(_on_restart)
	cancel.pressed.connect(_on_cancel)
	hold.timeout.connect(_refresh)
	_refresh()


func _on_layout(fit: Transform2D) -> void:
	hud.transform = fit


func _on_action() -> void:
	if session.ready_up():
		table.prepare_shot(session.shot != Shot.REGULAR)
	elif session.restart():
		hold.stop()
		table.prepare_shot(false)
	else:
		return
	_refresh()


func _on_restart() -> void:
	if session.request_restart():
		_refresh()


func _on_cancel() -> void:
	if session.cancel_restart():
		_refresh()
		if not card.visible:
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
	# Keep the decisive pose visible before the handoff covers the table.
	hold.start()
	_refresh()


func _shot_text() -> String:
	if session.shot == Shot.REGULAR:
		return "Regular flick"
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
	for i in 2:
		var active := not complete and i == session.player
		names[i].text = ("›  " if active else "") + "PLAYER %d" % (i + 1)
		names[i].modulate = Color("#82deff") if active else Table.PAPER
		points[i].text = str(session.scores[i])
		var left := session.remaining[i]
		counts[i].text = "%d %s left   ·   %d Off" % [
			left, "turn" if left == 1 else "turns", session.offs[i]]

	card.visible = confirming or (not holding and (phase == Phase.HANDOFF or complete))
	restart.visible = not confirming and not complete and not holding
	cancel.visible = confirming
	status.text = "P%d   ·   %s" % [session.player + 1, _shot_text()]
	if holding:
		status.text = _result_text()
	elif confirming:
		status.text = "Match paused"
	elif complete:
		status.text = "Match complete"
	elif phase == Phase.HANDOFF:
		status.text = "Both players flick up"
	if not card.visible:
		return
	caption.text = _result_text()
	if confirming:
		caption.text = "RESTART MATCH"
		heading.text = "Start over?"
		detail.text = "Scores and turns will reset."
		action.text = "Restart"
		cancel.grab_focus()
	elif complete:
		var winner := session.winner()
		heading.text = "Draw" if winner < 0 else "Player %d wins!" % (winner + 1)
		detail.text = "Final score    %d  –  %d" % [session.scores[0], session.scores[1]]
		action.text = "Play again"
		action.grab_focus()
	else:
		heading.text = "Player %d" % (session.player + 1)
		detail.text = _shot_text()
		action.text = "Ready"
		action.grab_focus()
