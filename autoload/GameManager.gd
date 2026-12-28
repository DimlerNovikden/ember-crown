extends Node
## Состояние забега: золото, волна, цикл боссов, очередь level-up → магазин.

signal gold_changed(value: int)
signal wave_changed(wave: int, cycle: int, cycle_multiplier: float)
signal state_changed(state: State)
signal level_up_requested(level: int)
signal cycle_completed(cycle: int)
signal run_started
signal wave_start_requested
signal game_over_triggered

enum State { MENU, PLAYING, LEVEL_UP, SHOP, PAUSED, GAME_OVER }

const UPGRADE_CATALOG_PATH: String = "res://resources/upgrades/upgrade_table.tres"

var upgrade_catalog: UpgradeCatalog
var state: State = State.MENU
var gold: int = 0
var wave_number: int = 1
var cycle: int = 0
var cycle_multiplier: float = 1.0
var kills: int = 0
var run_time: float = 0.0
var pending_level_ups: Array[int] = []
var last_shop_reason: StringName = &""
var autopilot: bool = false
var _pending_shop: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	upgrade_catalog = load(UPGRADE_CATALOG_PATH) as UpgradeCatalog
	_ensure_input_actions()


func _process(delta: float) -> void:
	if state == State.PLAYING:
		run_time += delta


func _cycle_step() -> float:
	if WaveDirector.wave_table != null:
		return WaveDirector.wave_table.cycle_multiplier_step
	return 0.15


func _set_state(new_state: State) -> void:
	state = new_state
	get_tree().paused = state in [State.LEVEL_UP, State.SHOP, State.PAUSED, State.GAME_OVER]
	state_changed.emit(state)


func start_run() -> void:
	gold = 0
	wave_number = 1
	cycle = 0
	cycle_multiplier = 1.0
	kills = 0
	run_time = 0.0
	pending_level_ups.clear()
	_pending_shop = false
	last_shop_reason = &""
	autopilot = false
	get_tree().paused = false
	state = State.PLAYING
	gold_changed.emit(gold)
	wave_changed.emit(wave_number, cycle, cycle_multiplier)
	state_changed.emit(state)
	run_started.emit()
	print("[Ashes] run_started wave=%d cycle=%d mult=%.2f" % [wave_number, cycle + 1, cycle_multiplier])


func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount
	gold_changed.emit(gold)


func spend_gold(amount: int) -> bool:
	if amount < 0 or gold < amount:
		return false
	gold -= amount
	gold_changed.emit(gold)
	return true


func add_kill() -> void:
	kills += 1


func request_level_up(level: int) -> void:
	if state == State.GAME_OVER:
		return
	pending_level_ups.append(level)
	print("[Ashes] level_up queued level=%d pending=%d" % [level, pending_level_ups.size()])
	if state == State.PLAYING:
		_show_next_level_up()


func _show_next_level_up() -> void:
	if pending_level_ups.is_empty():
		return
	_set_state(State.LEVEL_UP)
	level_up_requested.emit(pending_level_ups[0])


func confirm_level_up() -> void:
	if pending_level_ups.is_empty():
		return
	pending_level_ups.pop_front()
	if not pending_level_ups.is_empty():
		level_up_requested.emit(pending_level_ups[0])
		return
	if _pending_shop:
		_pending_shop = false
		_enter_shop()
	else:
		_set_state(State.PLAYING)


func _queue_shop() -> void:
	_pending_shop = true
	if not pending_level_ups.is_empty():
		if state != State.LEVEL_UP:
			_show_next_level_up()
	else:
		_enter_shop()


func _enter_shop() -> void:
	_pending_shop = false
	_set_state(State.SHOP)


func on_wave_cleared() -> void:
	if state == State.GAME_OVER:
		return
	last_shop_reason = &"wave"
	wave_number += 1
	SaveSystem.record_wave(wave_number)
	wave_changed.emit(wave_number, cycle, cycle_multiplier)
	print("[Ashes] wave_cleared next_wave=%d cycle=%d" % [wave_number, cycle + 1])
	_queue_shop()


func on_boss_defeated(defeated_wave: int = 6) -> void:
	if state == State.GAME_OVER:
		return
	last_shop_reason = &"boss"
	cycle += 1
	cycle_multiplier = 1.0 + _cycle_step() * cycle
	wave_number = 1
	SaveSystem.record_wave(defeated_wave)
	SaveSystem.record_cycle(cycle)
	wave_changed.emit(wave_number, cycle, cycle_multiplier)
	cycle_completed.emit(cycle)
	print("[Ashes] boss_defeated -> wave=%d cycle=%d mult=%.2f" % [wave_number, cycle + 1, cycle_multiplier])
	_queue_shop()


func start_next_wave() -> void:
	if state != State.SHOP:
		return
	_pending_shop = false
	_set_state(State.PLAYING)
	wave_start_requested.emit()
	print("[Ashes] wave_start_requested wave=%d cycle=%d" % [wave_number, cycle + 1])


func toggle_pause() -> void:
	if state == State.PLAYING:
		_set_state(State.PAUSED)
	elif state == State.PAUSED:
		_set_state(State.PLAYING)


func game_over() -> void:
	if state == State.GAME_OVER:
		return
	pending_level_ups.clear()
	_pending_shop = false
	SaveSystem.record_run(kills, wave_number, cycle)
	_set_state(State.GAME_OVER)
	game_over_triggered.emit()
	print("[Ashes] game_over wave=%d cycle=%d kills=%d time=%.1f" % [wave_number, cycle + 1, kills, run_time])


func go_to_menu() -> void:
	get_tree().paused = false
	state = State.MENU
	state_changed.emit(state)
	get_tree().call_deferred("change_scene_to_file", "res://scenes/main_menu.tscn")


func get_display_cycle() -> int:
	return cycle + 1


func _ensure_input_actions() -> void:
	_register_action(&"move_left", [KEY_A, KEY_LEFT])
	_register_action(&"move_right", [KEY_D, KEY_RIGHT])
	_register_action(&"move_up", [KEY_W, KEY_UP])
	_register_action(&"move_down", [KEY_S, KEY_DOWN])


func _register_action(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		if not InputMap.action_has_event(action, event):
			InputMap.action_add_event(action, event)
