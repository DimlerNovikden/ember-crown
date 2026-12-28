class_name PauseScreen
extends OverlayBase
## Оверлей паузы.


func _ready() -> void:
	super._ready()
	var vbox := build_vbox()
	vbox.add_child(UIStyle.make_label("Пауза", 30, UIStyle.COL_ACCENT))
	vbox.add_child(UIStyle.make_label("Пепел ждёт своей минуты.", 13, UIStyle.COL_MUTED))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 8.0)
	vbox.add_child(spacer)
	vbox.add_child(UIStyle.make_button("Продолжить", _on_resume_pressed, UIStyle.COL_GREEN, 17, 46.0))
	vbox.add_child(UIStyle.make_button("В меню", _on_menu_pressed, UIStyle.COL_ACCENT, 15, 42.0))


func open() -> void:
	visible = true


func close() -> void:
	visible = false


func _on_resume_pressed() -> void:
	GameManager.toggle_pause()


func _on_menu_pressed() -> void:
	close()
	GameManager.go_to_menu()
