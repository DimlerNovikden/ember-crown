extends Node2D
## Корневая сцена забега: связывает игрока, волны, HUD и GameManager.

@onready var player: Player = $Player
@onready var wave_manager: WaveManager = $WaveManager
@onready var hud: HUD = $HUD


func _ready() -> void:
	player.experience.leveled_up.connect(_on_leveled_up)
	player.died.connect(_on_player_died)
	hud.bind(player, wave_manager)
	GameManager.start_run()


func _on_leveled_up(new_level: int) -> void:
	GameManager.request_level_up(new_level)


func _on_player_died() -> void:
	GameManager.game_over()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		if GameManager.state == GameManager.State.PLAYING or GameManager.state == GameManager.State.PAUSED:
			GameManager.toggle_pause()
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if GameManager.state == GameManager.State.PLAYING or GameManager.state == GameManager.State.PAUSED:
			GameManager.toggle_pause()
