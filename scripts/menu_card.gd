extends CenterContainer

const CARD := preload("res://assets/art/card.svg")
const PEN := Color("#1d408c")
const PAPER := Color("#fff9e7")
const LIGHT := Color("#e2ebf8")

var _body := VBoxContainer.new()


func _build_card(heading: String) -> void:
	_body.custom_minimum_size.x = 320
	_body.add_theme_constant_override("separation", 10)
	add_child(_body)
	var title := Label.new()
	title.text = heading
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", PEN)
	_body.add_child(title)
	_body.item_rect_changed.connect(queue_redraw)


func _light_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _box(LIGHT))
	button.add_theme_stylebox_override("hover", _box(Color("#cbdcf4")))
	button.add_theme_stylebox_override("hover_pressed", _box(PEN))
	button.add_theme_color_override("font_color", PEN)
	button.add_theme_color_override("font_hover_color", PEN)
	button.add_theme_color_override("font_focus_color", PEN)
	button.add_theme_color_override("font_pressed_color", PAPER)
	button.add_theme_color_override("font_hover_pressed_color", PAPER)


func _button(row: BoxContainer, title: String) -> Button:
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


func _draw() -> void:
	draw_rect(get_global_transform_with_canvas().affine_inverse() * get_viewport_rect(), Color("#16254380"))
	# Keep the taped header and footer of the index card at their original height.
	var scale_y := CARD.get_height() / 211.0
	var paper := _body.get_rect().grow_individual(26, 13, 26, 32)
	for slice: Vector4 in [Vector4(0, 54, 0, 54), Vector4(55, 30, 54, paper.size.y - 74),
			Vector4(191, 20, paper.size.y - 20, 20)]:
		var dest := Rect2(paper.position + Vector2(0, slice.z), Vector2(paper.size.x, slice.w))
		draw_texture_rect_region(CARD, dest, Rect2(0, slice.x * scale_y, CARD.get_width(), slice.y * scale_y))
