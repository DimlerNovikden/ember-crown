class_name AbilitySlot
extends Control
## Иконка слота способности в HUD (процедурная отрисовка).

var ability_id: StringName = &""
var ability_data: AbilityData
var level: int = 0


func _ready() -> void:
	custom_minimum_size = Vector2(46.0, 46.0)
	size = Vector2(46.0, 46.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_ability(data: AbilityData, lvl: int) -> void:
	ability_data = data
	ability_id = data.id if data != null else &""
	level = lvl
	queue_redraw()


func clear_ability() -> void:
	ability_data = null
	ability_id = &""
	level = 0
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.07, 0.09, 0.14, 0.88), true)
	var border: Color = UIStyle.COL_ACCENT if ability_data != null else Color(0.35, 0.4, 0.5, 0.6)
	draw_rect(rect, border, false, 2.0)
	var c: Vector2 = size * 0.5
	if ability_data == null:
		draw_line(c + Vector2(-6, 0), c + Vector2(6, 0), Color(0.45, 0.5, 0.6), 2.0)
		draw_line(c + Vector2(0, -6), c + Vector2(0, 6), Color(0.45, 0.5, 0.6), 2.0)
		return
	var color: Color = ability_data.color
	match ability_id:
		&"knives":
			for i in 3:
				var offset := Vector2(-8.0 + float(i) * 8.0, 6.0 - float(i) * 3.0)
				draw_line(c + offset + Vector2(-4, 7), c + offset + Vector2(4, -7), color, 2.0)
		&"machete":
			draw_arc(c, 12.0, -1.2, 1.4, 14, color, 3.0)
			draw_line(c + Vector2(9, 9), c + Vector2(14, 14), Color(0.55, 0.38, 0.2), 4.0)
		&"pistols":
			draw_circle(c + Vector2(-6, -2), 4.0, color)
			draw_rect(Rect2(c + Vector2(-3, -1), Vector2(8, 4)), color.darkened(0.25))
			draw_circle(c + Vector2(9, 5), 3.5, color)
		&"rifles":
			draw_line(c + Vector2(-13, 4), c + Vector2(13, -4), color, 3.0)
			draw_line(c + Vector2(8, -3), c + Vector2(14, -5), Color(1, 0.95, 0.8), 2.0)
			draw_line(c + Vector2(-8, 2), c + Vector2(-12, 9), Color(0.55, 0.38, 0.2), 3.0)
		&"grenades":
			draw_circle(c + Vector2(0, 3), 8.0, Color(0.2, 0.22, 0.24))
			draw_arc(c + Vector2(0, 3), 8.0, 0.0, TAU, 16, color, 2.0)
			draw_line(c + Vector2(4, -5), c + Vector2(9, -10), color, 2.0)
			draw_circle(c + Vector2(10, -11), 2.5, Color(1, 0.65, 0.25))
		&"flamethrower":
			draw_arc(c, 13.0, 0.0, TAU, 20, Color(color.r, color.g, color.b, 0.6), 2.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -12), c + Vector2(7, 4), c + Vector2(0, 11), c + Vector2(-7, 4)]), color)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4), c + Vector2(3, 5), c + Vector2(0, 9), c + Vector2(-3, 5)]), Color(1, 0.9, 0.5))
		_:
			draw_circle(c, 10.0, color)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(2, size.y - 4), "Ур.%d" % level, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 4, 10, Color(1, 0.95, 0.8))
