extends CenterContainer
## Edit a draft while the match is paused. Only Apply commits changes.

signal applied
signal canceled

const Bot := preload("res://scripts/bot.gd")
const Preferences := preload("res://scripts/preferences.gd")
const CARD := preload("res://assets/art/card.svg")
const PEN := Color("#1d408c")
const INK := Color("#1d2c42")
const PAPER := Color("#fff9e7")
const LIGHT := Color("#e2ebf8")

var mode := ButtonGroup.new()
var difficulty := ButtonGroup.new()
var friction := ButtonGroup.new()
var points := HSlider.new()
var vs_bot: bool:
	get:
		return mode.get_pressed_button().get_index() == 1
var level: Bot.Difficulty:
	get:
		return difficulty.get_pressed_button().get_index() as Bot.Difficulty
var friction_index: int:
	get:
		return friction.get_pressed_button().get_index()
var target_score: int:
	get:
		return int(points.value)
var new_match: bool:
	get:
		return vs_bot != _original_mode or target_score != _original_target

var apply: Button
var cancel: Button
var _original_mode: bool
var _original_target: int
var _body := VBoxContainer.new()
var _target_label := Label.new()
var _hint := Label.new()


func _ready() -> void:
	_body.custom_minimum_size.x = 320
	_body.add_theme_constant_override("separation", 10)
	add_child(_body)
	var title := Label.new()
	title.text = "Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", PEN)
	_body.add_child(title)
	_choices("Game mode", mode, ["2 Players", "Vs Bot"])
	_choices("Bot difficulty", difficulty, ["Easy", "Medium", "Hard"])
	_choices("Table friction", friction, ["Low", "Normal", "High"])
	_target_label.add_theme_color_override("font_color", INK)
	_body.add_child(_target_label)
	var stepper := _row()
	_button(stepper, "−").pressed.connect(func(): points.value -= 1)
	points.min_value = Preferences.MIN_POINTS
	points.max_value = Preferences.MAX_POINTS
	points.step = 1
	points.size_flags_horizontal = SIZE_EXPAND_FILL
	points.size_flags_vertical = SIZE_EXPAND_FILL
	points.draw.connect(_draw_knob)
	points.add_theme_stylebox_override("slider", _box(Color("#b3c8df"), 4))
	points.add_theme_stylebox_override("grabber_area", _box(PEN, 4))
	points.add_theme_stylebox_override("grabber_area_highlight", _box(PEN, 4))
	stepper.add_child(points)
	_button(stepper, "+").pressed.connect(func(): points.value += 1)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 15)
	_hint.add_theme_color_override("font_color", PEN)
	_body.add_child(_hint)
	var actions := _row()
	cancel = _button(actions, "Cancel")
	apply = _button(actions, "Apply")
	cancel.size_flags_horizontal = SIZE_EXPAND_FILL
	_light_button(cancel)
	apply.size_flags_horizontal = SIZE_EXPAND_FILL
	cancel.pressed.connect(canceled.emit)
	apply.pressed.connect(applied.emit)
	mode.pressed.connect(func(_button): _update_labels())
	points.value_changed.connect(func(_value): _update_labels())
	_body.resized.connect(queue_redraw)


func open(bot: bool, bot_level: int, drag: int, target: int) -> void:
	_original_mode = bot
	_original_target = target
	mode.get_buttons()[int(bot)].button_pressed = true
	difficulty.get_buttons()[bot_level].button_pressed = true
	friction.get_buttons()[drag].button_pressed = true
	points.value = target
	_update_labels()
	show()
	mode.get_pressed_button().grab_focus()


func show_notice(message: String) -> void:
	_hint.text = message


func _update_labels() -> void:
	_target_label.text = "Points to win     %d" % points.value
	apply.text = "New match" if new_match else "Apply"
	_hint.text = "A new match clears both scores." if new_match else "Lower friction gives a longer slide."


func _choices(title: String, group: ButtonGroup, options: Array[String]) -> void:
	var label := Label.new()
	label.text = title
	label.add_theme_color_override("font_color", INK)
	_body.add_child(label)
	var row := _row()
	for option in options:
		var button := _button(row, option)
		button.toggle_mode = true
		button.button_group = group
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		_light_button(button)


func _light_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _box(LIGHT))
	button.add_theme_stylebox_override("hover", _box(Color("#cbdcf4")))
	button.add_theme_stylebox_override("hover_pressed", _box(PEN))
	button.add_theme_color_override("font_color", PEN)
	button.add_theme_color_override("font_hover_color", PEN)
	button.add_theme_color_override("font_focus_color", PEN)
	button.add_theme_color_override("font_pressed_color", PAPER)
	button.add_theme_color_override("font_hover_pressed_color", PAPER)


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_body.add_child(row)
	return row


func _button(row: HBoxContainer, title: String) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(48, 48)
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	row.add_child(button)
	return button


func _box(color: Color, radius := 7) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(4)
	return box


func _draw_knob() -> void:
	var inset := points.get_theme_icon("grabber").get_width() * 0.5
	var x := lerpf(inset, points.size.x - inset, points.ratio)
	var center := Vector2(x, points.size.y * 0.5)
	points.draw_circle(center, 11, PEN, true, -1, true)
	points.draw_circle(center, 6, PAPER, true, -1, true)


func _draw() -> void:
	draw_rect(get_global_transform_with_canvas().affine_inverse() * get_viewport_rect(), Color("#16254380"))
	# Keep the taped header and footer of the index card at their original height.
	var scale_y := CARD.get_height() / 211.0
	var paper := _body.get_rect().grow_individual(26, 13, 26, 32)
	for slice: Vector4 in [Vector4(0, 54, 0, 54), Vector4(55, 30, 54, paper.size.y - 74),
			Vector4(191, 20, paper.size.y - 20, 20)]:
		var dest := Rect2(paper.position + Vector2(0, slice.z), Vector2(paper.size.x, slice.w))
		draw_texture_rect_region(CARD, dest, Rect2(0, slice.x * scale_y, CARD.get_width(), slice.y * scale_y))


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		canceled.emit()
