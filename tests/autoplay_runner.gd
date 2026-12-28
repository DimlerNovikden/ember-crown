extends Node
## Интеграционный прогон реальной сцены game.tscn с автопилотом и ускоренной копией таблицы волн.
## Проверяет: волны → босс на 6-й → сброс на волну 1 → старт волны 1 нового цикла.

const AUTO_SAVE_PATH: String = "user://ashes_auto_test_save.json"

var _cycles_completed: int = 0
var _fail_reasons: Array[String] = []
var _started_ms: int = 0
var _boss_seen: bool = false


func _ready() -> void:
	_started_ms = Time.get_ticks_msec()
	SaveSystem.save_path = AUTO_SAVE_PATH
	SaveSystem.reset_progress()
	var table := WaveDirector.wave_table.duplicate(true) as WaveTable
	table.wave_duration = 3.0
	table.spawn_interval = 0.2
	table.rest_heal_percent = 0.25
	for entry in table.enemies:
		var enemy_data := entry as EnemyData
		if enemy_data != null:
			enemy_data.max_hp = 4.0
			enemy_data.xp = 55
			enemy_data.gold = 6
	if table.boss != null:
		table.boss.max_hp = 40.0
		table.boss.damage = 6.0
		table.boss.xp = 120
		table.boss.gold = 100
	WaveDirector.set_wave_table(table)
	WaveDirector.reset_random(1234)
	GameManager.cycle_completed.connect(_on_cycle_completed)
	GameManager.game_over_triggered.connect(_on_game_over)
	var game_scene := load("res://scenes/game.tscn") as PackedScene
	var game := game_scene.instantiate()
	add_child(game)
	await get_tree().process_frame
	GameManager.autopilot = true
	_run_watchdog()


func _on_cycle_completed(completed_cycle: int) -> void:
	_cycles_completed = completed_cycle
	print("[AutoplayTest] cycle_completed=%d wave=%d elapsed=%.1fs" % [
		completed_cycle, GameManager.wave_number, (Time.get_ticks_msec() - _started_ms) / 1000.0
	])


func _on_game_over() -> void:
	_fail_reasons.append("game_over at wave %d cycle %d" % [GameManager.wave_number, GameManager.cycle + 1])


func _run_watchdog() -> void:
	var deadline: int = Time.get_ticks_msec() + 40000
	var ticks: int = 0
	while Time.get_ticks_msec() < deadline and _fail_reasons.is_empty():
		if _cycles_completed >= 1 and GameManager.state == GameManager.State.PLAYING and GameManager.cycle >= 1 and GameManager.wave_number == 1:
			break
		if WaveDirector.is_boss_wave(GameManager.wave_number) and GameManager.state == GameManager.State.PLAYING:
			_boss_seen = true
		ticks += 1
		if ticks % 40 == 0:
			var player = get_tree().get_first_node_in_group(&"player")
			var enemy_info: String = ""
			for enemy in get_tree().get_nodes_in_group(&"enemies"):
				if is_instance_valid(enemy) and bool(enemy.get("is_boss")):
					enemy_info += " boss=%.1f/%.1f" % [float(enemy.get("hp")), float(enemy.get("max_hp"))]
			if player != null:
				print("[AutoplayTest] t=%.1f state=%d auto=%s wave=%d cycle=%d kills=%d lvl=%d hp=%.0f abilities=%d enemies=%d%s" % [
					GameManager.run_time, int(GameManager.state), str(GameManager.autopilot), GameManager.wave_number,
					GameManager.cycle + 1, GameManager.kills, player.experience.level, player.current_health,
					player.ability_order.size(), get_tree().get_nodes_in_group(&"enemies").size(), enemy_info,
				])
		await get_tree().create_timer(0.2, true, false, true).timeout
	get_tree().paused = false
	var new_cycle_started: bool = _cycles_completed >= 1 and GameManager.state == GameManager.State.PLAYING and GameManager.cycle >= 1 and GameManager.wave_number == 1
	if not _boss_seen:
		_fail_reasons.append("boss wave was not observed")
	var ok: bool = new_cycle_started and _fail_reasons.is_empty()
	print("[AutoplayTest] finished ok=%s cycles=%d cycle=%d wave=%d mult=%.2f state=%d boss_seen=%s reasons=%s elapsed=%.1fs" % [
		str(ok), _cycles_completed, GameManager.cycle, GameManager.wave_number, GameManager.cycle_multiplier,
		int(GameManager.state), str(_boss_seen), str(_fail_reasons),
		(Time.get_ticks_msec() - _started_ms) / 1000.0,
	])
	SaveSystem.save_path = SaveSystem.DEFAULT_PATH
	if FileAccess.file_exists(AUTO_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(AUTO_SAVE_PATH))
	SaveSystem.load_data()
	get_tree().quit(0 if ok else 1)
