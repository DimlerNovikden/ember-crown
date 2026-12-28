class_name UIStyle
extends RefCounted
## Единый стиль UI: цвета, кнопки, панели, карточки.

const COL_BG := Color(0.08, 0.11, 0.17, 0.97)
const COL_BORDER := Color(0.91, 0.69, 0.29, 0.55)
const COL_TEXT := Color(0.96, 0.94, 0.88, 1.0)
const COL_MUTED := Color(0.65, 0.69, 0.78, 1.0)
const COL_ACCENT := Color(0.91, 0.69, 0.29, 1.0)
const COL_DANGER := Color(0.86, 0.3, 0.3, 1.0)
const COL_GREEN := Color(0.55, 0.85, 0.5, 1.0)
const COL_GOLD := Color(0.95, 0.72, 0.25, 1.0)


static func stylebox(bg: Color, border: Color, border_width: int = 1, corner: int = 10, margin: float = 8.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(corner)
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = margin
	sb.content_margin_bottom = margin
	return sb


static func make_label(text: String, font_size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func style_button(button: Button, color: Color = COL_ACCENT, font_size: int = 15) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", COL_TEXT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", COL_TEXT)
	button.add_theme_color_override("font_disabled_color", COL_MUTED)
	button.add_theme_stylebox_override("normal", stylebox(color.darkened(0.6), color, 1, 9, 6.0))
	button.add_theme_stylebox_override("hover", stylebox(color.darkened(0.48), color, 1, 9, 6.0))
	button.add_theme_stylebox_override("pressed", stylebox(color.darkened(0.68), color, 2, 9, 6.0))
	button.add_theme_stylebox_override("disabled", stylebox(Color(0.14, 0.16, 0.22, 0.95), Color(0.3, 0.33, 0.42, 0.8), 1, 9, 6.0))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


static func make_button(text: String, callback: Callable, color: Color = COL_ACCENT, font_size: int = 15, min_height: float = 42.0) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0.0, min_height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	style_button(button, color, font_size)
	if callback.is_valid():
		button.pressed.connect(callback)
	return button


static func make_panel(bg: Color = COL_BG, border: Color = COL_BORDER, margin: float = 8.0) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", stylebox(bg, border, 1, 10, margin))
	return panel


static func make_offer_card(title: String, category: String, description: String, color: Color, button_text: String, on_press: Callable, button_width: float = 92.0) -> Dictionary:
	var panel := make_panel()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(hbox)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 2)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(left)
	var title_label := make_label(title, 15, color.lightened(0.25), HORIZONTAL_ALIGNMENT_LEFT)
	title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	title_label.clip_text = true
	title_label.custom_minimum_size = Vector2(120.0, 0.0)
	left.add_child(title_label)
	var cat_label := make_label(category, 11, COL_MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	left.add_child(cat_label)
	var desc_label := make_label(description, 12, COL_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	left.add_child(desc_label)
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(button_width, 0.0)
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 4)
	hbox.add_child(right)
	var price_label := make_label("", 11, COL_ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	right.add_child(price_label)
	var button := make_button(button_text, on_press, color, 13, 36.0)
	button.custom_minimum_size = Vector2(button_width, 36.0)
	right.add_child(button)
	return {"panel": panel, "button": button, "price_label": price_label}
