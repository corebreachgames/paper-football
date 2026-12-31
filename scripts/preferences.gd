extends RefCounted
## Local match options only. Never serialize a running game or its scores.

const VERSION := 1
const MIN_POINTS := 1
const MAX_POINTS := 99

var path := "user://settings.json"
var notice := ""
var _valid_primary := false
var _newer_version := false


func restore() -> Dictionary:
	_valid_primary = false
	_newer_version = false
	notice = ""
	for candidate: String in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(candidate)) != OK or not json.data is Dictionary:
			notice = "Couldn’t read settings. Using defaults."
			continue
		var data: Dictionary = json.data
		var version: Variant = data.get("version")
		if version is float and version > VERSION:
			_newer_version = true
			notice = "Settings need a newer app version."
			return {}
		if not version is float or version != VERSION or not valid_options(data):
			notice = "Invalid settings. Using defaults."
			continue
		_valid_primary = candidate == path
		if not _valid_primary:
			notice = "Restored previous settings."
		return data
	return {}


static func valid_options(data: Dictionary) -> bool:
	var score: Variant = data.get("target_score")
	# JSON parses all numbers as floats. Reject fractional values before casting.
	return (data.get("vs_bot") is bool
		and data.get("difficulty") in [0.0, 1.0, 2.0]
		and data.get("friction") in [0.0, 1.0, 2.0]
		and score is float and score >= MIN_POINTS and score <= MAX_POINTS and floorf(score) == score)


func save(vs_bot: bool, difficulty: int, friction: int, target_score: int) -> Error:
	if _newer_version:
		return ERR_UNAVAILABLE
	var data := {"version": VERSION, "vs_bot": vs_bot, "difficulty": difficulty,
		"friction": friction, "target_score": target_score}
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	var written := file.store_string(JSON.stringify(data))
	file.close()
	if not written:
		return ERR_FILE_CANT_WRITE
	# Never replace a good backup with a damaged primary.
	if _valid_primary:
		var moved := DirAccess.rename_absolute(path, path + ".bak")
		if moved != OK:
			return moved
		_valid_primary = false
	var result := DirAccess.rename_absolute(temp, path)
	if result == OK:
		_valid_primary = true
		notice = ""
	return result
