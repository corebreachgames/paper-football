extends "res://scripts/menu_card.gd"

var resume: Button
var human: Button
var bot: Button
var _hint := Label.new()


func _ready() -> void:
	_build_card("Paper Football")
	resume = _button(_body, "Continue")
	human = _button(_body, "New game with a friend")
	bot = _button(_body, "New game with a bot")
	for button: Button in [resume, human, bot]:
		button.custom_minimum_size.y = 60
		button.add_theme_font_size_override("font_size", 19)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_color_override("font_color", PEN)
	_hint.add_theme_font_size_override("font_size", 16)
	_body.add_child(_hint)


func open(saved: Dictionary, notice: String, prefer_bot: bool) -> void:
	resume.visible = not saved.is_empty()
	_hint.text = notice
	if resume.visible:
		var score := "You %d – %d Bot" if saved.vs_bot else "P1 %d – %d P2"
		resume.text = "Continue    ·    " + score % saved.scores
		_hint.text = "A new game replaces this match."
		_light_button(human)
		_light_button(bot)
		resume.grab_focus()
	else:
		(bot if prefer_bot else human).grab_focus()
	_hint.visible = not _hint.text.is_empty()
