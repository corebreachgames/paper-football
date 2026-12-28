extends Control

const Session := preload("res://scripts/match_session.gd")

@onready var names: Array[Label] = [%Player1, %Player2]
@onready var points: Array[Label] = [%Score1, %Score2]
@onready var counts: Array[Label] = [%Count1, %Count2]


func refresh(session: Session, active_player: int) -> void:
	for i in 2:
		names[i].text = ("›  " if i == active_player else "") + "PLAYER %d" % (i + 1)
		points[i].text = str(session.scores[i])
		counts[i].text = "Offs %d/%d" % [session.offs[i], Session.OFF_LIMIT]
