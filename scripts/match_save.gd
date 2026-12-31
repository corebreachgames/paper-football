extends RefCounted
## One local checkpoint. Only capture settled turns, never a gesture or flight.

const Session := preload("res://scripts/match_session.gd")
const Preferences := preload("res://scripts/preferences.gd")
const Football := Session.Football
const Kick := preload("res://scripts/kick.gd")
const VERSION := 1

var path := "user://match.json"
var data := {}
var notice := ""
var _newer_version := false


func restore(spacing: int) -> void:
	if not FileAccess.file_exists(path):
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary:
		var version: Variant = json.data.get("version")
		if version is float and version > VERSION:
			_newer_version = true
			notice = "Saved match needs a newer app."
			return
		if version is float and version == VERSION and _valid(json.data, spacing):
			data = json.data
			return
	notice = "Couldn’t load the saved match."


func _integer(value: Variant, low: int, high: int) -> bool:
	return value is float and value >= low and value <= high and floorf(value) == value


func _valid(saved: Dictionary, spacing: int) -> bool:
	if not (Preferences.valid_options(saved)
			and _integer(saved.get("starter"), 0, 1)
			and _integer(saved.get("player"), 0, 1)
			and _integer(saved.get("shot"), 0, Session.Shot.FIELD_GOAL)
			and _integer(saved.get("last_result"), 0, Session.Result.MISS)
			and _integer(saved.get("last_player"), -1, 1)
			and _integer(saved.get("last_points"), 0, Session.TOUCHDOWN_POINTS)):
		return false
	if not (saved.get("scores") is Array and saved.scores.size() == 2
			and saved.get("offs") is Array and saved.offs.size() == 2):
		return false
	var player := int(saved.player)
	var extra: bool = saved.shot == Session.Shot.EXTRA_POINT
	var field: bool = saved.shot == Session.Shot.FIELD_GOAL
	for i in 2:
		var max_score := int(saved.target_score) - 1
		if extra and player == i:
			max_score += Session.TOUCHDOWN_POINTS
		if not _integer(saved.scores[i], 0, max_score) or not _integer(saved.offs[i], 0, Session.OFF_LIMIT):
			return false
		if (saved.offs[i] == Session.OFF_LIMIT) != (field and player != i):
			return false
	if extra != (saved.last_result == Session.Result.TOUCHDOWN):
		return false
	if extra and (saved.scores[player] < Session.TOUCHDOWN_POINTS or saved.offs != [0.0, 0.0]):
		return false
	if field and saved.last_result != Session.Result.OFF:
		return false
	if extra or field:
		return _integer(saved.get("left"), Kick.SIDE_MARGIN, int(Football.TABLE.x) - spacing - Kick.SIDE_MARGIN)
	if saved.last_result == Session.Result.SHORT:
		return (saved.get("x") is float and saved.x > 0 and saved.x < Football.TABLE.x
			and saved.get("y") is float and saved.y > 0 and saved.y < Football.TABLE.y
			and saved.get("angle") is float and is_finite(saved.angle))
	return true


func capture(session: Session, vs_bot: bool, ball: Football, posts: Kick) -> void:
	data = {"version": VERSION, "vs_bot": vs_bot, "target_score": session.target_score,
		"starter": session.starter, "player": session.player, "shot": session.shot,
		"scores": session.scores.duplicate(), "offs": session.offs.duplicate(),
		"last_result": session.last_result, "last_player": session.last_player,
		"last_points": session.last_points}
	if posts:
		data.left = posts.left
	elif session.plays_from_rest():
		data.x = ball.center.x
		data.y = ball.center.y
		data.angle = ball.angle


func write(difficulty: int, friction: int) -> void:
	if _newer_version or data.is_empty():
		return
	# Applying settings during a flight must keep the pre-launch checkpoint.
	data.difficulty = difficulty
	data.friction = friction
	notice = "Couldn’t save match progress."
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return
	var written := file.store_string(JSON.stringify(data, "", true, true))
	file.close()
	if written and DirAccess.rename_absolute(temp, path) == OK:
		notice = ""


func clear() -> void:
	data = {}
	if _newer_version:
		return
	notice = ""
	if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
		notice = "Couldn’t clear the finished match."
