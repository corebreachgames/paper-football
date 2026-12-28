extends Control

const Session := preload("res://scripts/match_session.gd")

@onready var names: Array[Label] = [%Player1, %Player2]
@onready var points: Array[Label] = [%Score1, %Score2]
@onready var counts: Array[Label] = [%Count1, %Count2]


func refresh(session: Session, active_player: int, vs_bot: bool) -> void:
	for i in 2:
		var title := "PLAYER %d" % (i + 1)
		if vs_bot:
			title = "YOU" if i == 0 else "BOT"
		names[i].text = ("›  " if i == active_player else "") + title
		points[i].add_theme_font_size_override("font_size", 20 if session.scores[i] >= 100 else 26)
		points[i].text = str(session.scores[i])
		counts[i].text = "Offs %d/%d" % [session.offs[i], Session.OFF_LIMIT]
