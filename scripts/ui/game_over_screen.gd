class_name GameOverScreen
extends OverlayBase
## Экран смерти: статистика забега, рестарт, выход в меню.

var _stats_label: Label
var _record_label: Label


func _ready() -> void:
	super._ready()
	var vbox := build_vbox()
	vbox.add_child(UIStyle.make_label("Пепел остыл", 30, UIStyle.COL_DANGER))
	_stats_label = UIStyle.make_label("", 15, UIStyle.COL_TEXT)
	vbox.add_child(_stats_label)
	_record_label = UIStyle.make_label("", 13, UIStyle.COL_MUTED)
	vbox.add_child(_record_label)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 8.0)
	vbox.add_child(spacer)
	vbox.add_child(UIStyle.make_button("Заново", _on_restart_pressed, UIStyle.COL_GREEN, 17, 46.0))
	vbox.add_child(UIStyle.make_button("В меню", _on_menu_pressed, UIStyle.COL_ACCENT, 15, 42.0))


func open() -> void:
	visible = true
	var total_seconds: int = int(GameManager.run_time)
	var minutes: int = total_seconds / 60
	var seconds: int = total_seconds % 60
	_stats_label.text = "Волна: %d\nЦикл: %d\nУбийств: %d\nВремя: %02d:%02d\nЗолото: %d" % [
		GameManager.wave_number,
		GameManager.get_display_cycle(),
		GameManager.kills,
		minutes,
		seconds,
		GameManager.gold,
	]
	var best_cycle: int = int(SaveSystem.data.get("best_cycle", 0))
	var best_wave: int = int(SaveSystem.data.get("best_wave", 0))
	_record_label.text = "Рекорд: волна %d · пройдено циклов %d" % [best_wave, best_cycle]


func close() -> void:
	visible = false


func _on_restart_pressed() -> void:
	close()
	get_tree().paused = false
	get_tree().call_deferred("reload_current_scene")


func _on_menu_pressed() -> void:
	close()
	GameManager.go_to_menu()
