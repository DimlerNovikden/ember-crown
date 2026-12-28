extends Control
## Главное меню: заголовок, рекорды, старт забега.


func _ready() -> void:
	get_tree().paused = false
	GameManager.state = GameManager.State.MENU
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()
	_build_ui()


func _draw() -> void:
	var w: float = 360.0
	var h: float = 640.0
	draw_rect(Rect2(0.0, 0.0, w, h), Color(0.05, 0.07, 0.11), true)
	for i in 5:
		draw_circle(Vector2(w * 0.5, 120.0), 170.0 - float(i) * 28.0, Color(0.95, 0.5, 0.2, 0.035 + float(i) * 0.015))
	for i in 34:
		var px: float = fmod(float(i * 97 + 23), w)
		var py: float = fmod(float(i * 151 + 41), h)
		draw_circle(Vector2(px, py), 1.5 + float(i % 3), Color(1.0, 0.55, 0.2, 0.15 + 0.05 * float(i % 4)))
	draw_rect(Rect2(8.0, 8.0, w - 16.0, h - 16.0), Color(0.91, 0.69, 0.29, 0.45), false, 2.0)
	var c := Vector2(w * 0.5, 108.0)
	var crown := PackedVector2Array([
		c + Vector2(-30, 20), c + Vector2(-34, -14), c + Vector2(-14, 2), c + Vector2(0, -26),
		c + Vector2(14, 2), c + Vector2(34, -14), c + Vector2(30, 20),
	])
	draw_colored_polygon(crown, Color(0.91, 0.69, 0.29))
	draw_rect(Rect2(c.x - 30.0, c.y + 24.0, 60.0, 7.0), Color(0.72, 0.5, 0.18))
	draw_circle(Vector2(c.x, c.y + 48.0), 7.0, Color(1.0, 0.45, 0.2, 0.9))
	draw_circle(Vector2(c.x, c.y + 48.0), 3.5, Color(1.0, 0.85, 0.45, 1.0))


func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 176)
	margin.add_theme_constant_override("margin_bottom", 22)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var title := UIStyle.make_label("ПЕПЕЛ КОРОНЫ", 32, UIStyle.COL_ACCENT)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	vbox.add_child(title)
	vbox.add_child(UIStyle.make_label("arena-survival roguelite", 13, UIStyle.COL_MUTED))
	vbox.add_child(UIStyle.make_label("Выживай в волнах. Каждая 6-я волна — босс.\nОдолей его — и цикл станет сложнее.", 13, UIStyle.COL_TEXT))

	var stats_panel := UIStyle.make_panel()
	vbox.add_child(stats_panel)
	var best_cycle: int = int(SaveSystem.data.get("best_cycle", 0))
	var best_wave: int = int(SaveSystem.data.get("best_wave", 0))
	var stats_text := "Пройдено циклов: %d\nЛучшая волна: %d\nУбийств: %d · Забегов: %d" % [
		best_cycle,
		best_wave,
		int(SaveSystem.data.get("total_kills", 0)),
		int(SaveSystem.data.get("total_runs", 0)),
	]
	stats_panel.add_child(UIStyle.make_label(stats_text, 13, UIStyle.COL_TEXT))

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 8.0)
	vbox.add_child(spacer)
	vbox.add_child(UIStyle.make_button("ИГРАТЬ", _on_play_pressed, UIStyle.COL_ACCENT, 22, 56.0))
	vbox.add_child(UIStyle.make_label("Свайп — движение · Атака автоматическая", 12, UIStyle.COL_MUTED))
	vbox.add_child(UIStyle.make_label("v1.0.0 · Godot 4.4", 10, Color(0.45, 0.5, 0.6, 0.8)))


func _on_play_pressed() -> void:
	get_tree().paused = false
	get_tree().call_deferred("change_scene_to_file", "res://scenes/game.tscn")
