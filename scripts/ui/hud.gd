class_name HUD
extends CanvasLayer
## HUD забега: HP, XP/уровень, волна/цикл, таймер, золото, 4 слота способностей, оверлеи.

const LEVEL_UP_SCENE: PackedScene = preload("res://scenes/ui/level_up_screen.tscn")
const SHOP_SCENE: PackedScene = preload("res://scenes/ui/shop_screen.tscn")
const PAUSE_SCENE: PackedScene = preload("res://scenes/ui/pause_screen.tscn")
const GAME_OVER_SCENE: PackedScene = preload("res://scenes/ui/game_over_screen.tscn")

var _player: Player
var _wave_manager: WaveManager
var _root: Control
var _health_bar: ProgressBar
var _health_label: Label
var _xp_bar: ProgressBar
var _level_label: Label
var _wave_label: Label
var _timer_label: Label
var _gold_label: Label
var _auto_button: Button
var _slots: Array[AbilitySlot] = []
var _joystick: VirtualJoystick
var _level_up_screen: LevelUpScreen
var _shop_screen: ShopScreen
var _pause_screen: PauseScreen
var _game_over_screen: GameOverScreen


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_hud()
	_joystick = VirtualJoystick.new()
	add_child(_joystick)
	_level_up_screen = LEVEL_UP_SCENE.instantiate() as LevelUpScreen
	add_child(_level_up_screen)
	_shop_screen = SHOP_SCENE.instantiate() as ShopScreen
	add_child(_shop_screen)
	_pause_screen = PAUSE_SCENE.instantiate() as PauseScreen
	add_child(_pause_screen)
	_game_over_screen = GAME_OVER_SCENE.instantiate() as GameOverScreen
	add_child(_game_over_screen)
	GameManager.gold_changed.connect(_on_gold_changed)
	GameManager.wave_changed.connect(_on_wave_changed)
	GameManager.state_changed.connect(_on_state_changed)
	GameManager.level_up_requested.connect(_on_level_up_requested)
	_on_gold_changed(GameManager.gold)
	_on_wave_changed(GameManager.wave_number, GameManager.cycle, GameManager.cycle_multiplier)


func _build_hud() -> void:
	var top_bg := ColorRect.new()
	top_bg.position = Vector2(0, 0)
	top_bg.size = Vector2(360, 96)
	top_bg.color = Color(0.04, 0.06, 0.1, 0.88)
	top_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(top_bg)
	var bottom_line := ColorRect.new()
	bottom_line.position = Vector2(0, 96)
	bottom_line.size = Vector2(360, 2)
	bottom_line.color = Color(0.91, 0.69, 0.29, 0.35)
	bottom_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bottom_line)

	_health_bar = ProgressBar.new()
	_health_bar.position = Vector2(12, 10)
	_health_bar.size = Vector2(280, 18)
	_health_bar.min_value = 0.0
	_health_bar.max_value = 100.0
	_health_bar.value = 100.0
	_health_bar.show_percentage = false
	_health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_health_bar.add_theme_stylebox_override("background", UIStyle.stylebox(Color(0.15, 0.08, 0.1, 0.95), Color(0.45, 0.22, 0.22, 0.8), 1, 6, 0.0))
	_health_bar.add_theme_stylebox_override("fill", UIStyle.stylebox(Color(0.85, 0.32, 0.28, 1.0), Color(0, 0, 0, 0), 0, 6, 0.0))
	_root.add_child(_health_bar)
	_health_label = UIStyle.make_label("100 / 100", 12, Color(1, 0.97, 0.92))
	_health_label.position = Vector2(12, 10)
	_health_label.size = Vector2(280, 18)
	_health_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_health_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_root.add_child(_health_label)

	var pause_button := UIStyle.make_button("II", _on_pause_pressed, UIStyle.COL_ACCENT, 15, 34.0)
	pause_button.position = Vector2(302, 8)
	pause_button.size = Vector2(46, 34)
	pause_button.custom_minimum_size = Vector2(46, 34)
	_root.add_child(pause_button)

	_xp_bar = ProgressBar.new()
	_xp_bar.position = Vector2(12, 34)
	_xp_bar.size = Vector2(280, 10)
	_xp_bar.min_value = 0.0
	_xp_bar.max_value = 100.0
	_xp_bar.value = 0.0
	_xp_bar.show_percentage = false
	_xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_xp_bar.add_theme_stylebox_override("background", UIStyle.stylebox(Color(0.1, 0.12, 0.17, 0.95), Color(0.25, 0.3, 0.4, 0.8), 1, 4, 0.0))
	_xp_bar.add_theme_stylebox_override("fill", UIStyle.stylebox(Color(0.45, 0.85, 0.95, 1.0), Color(0, 0, 0, 0), 0, 4, 0.0))
	_root.add_child(_xp_bar)
	_level_label = UIStyle.make_label("Ур. 1 · 0/100", 12, UIStyle.COL_ACCENT, HORIZONTAL_ALIGNMENT_LEFT)
	_level_label.position = Vector2(12, 46)
	_level_label.size = Vector2(180, 18)
	_level_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_root.add_child(_level_label)

	_wave_label = UIStyle.make_label("Волна 1 · Цикл 1", 14, UIStyle.COL_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_wave_label.position = Vector2(12, 66)
	_wave_label.size = Vector2(176, 22)
	_wave_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_root.add_child(_wave_label)
	_timer_label = UIStyle.make_label("00", 17, UIStyle.COL_ACCENT)
	_timer_label.position = Vector2(186, 64)
	_timer_label.size = Vector2(68, 24)
	_timer_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_root.add_child(_timer_label)
	_gold_label = UIStyle.make_label("Золото: 0", 12, UIStyle.COL_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_gold_label.position = Vector2(252, 66)
	_gold_label.size = Vector2(98, 22)
	_gold_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_root.add_child(_gold_label)

	for i in Player.MAX_ABILITY_SLOTS:
		var slot := AbilitySlot.new()
		slot.position = Vector2(10.0 + float(i) * 52.0, 584.0)
		slot.size = Vector2(46.0, 46.0)
		_root.add_child(slot)
		_slots.append(slot)

	var hint := UIStyle.make_label("Свайп — движение · Атака автоматическая", 11, UIStyle.COL_MUTED)
	hint.position = Vector2(8, 558)
	hint.size = Vector2(344, 18)
	hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	_root.add_child(hint)

	if OS.is_debug_build():
		_auto_button = UIStyle.make_button("AUTO", _on_auto_pressed, Color(0.4, 0.75, 0.95), 11, 28.0)
		_auto_button.position = Vector2(276, 602)
		_auto_button.size = Vector2(74, 28)
		_auto_button.custom_minimum_size = Vector2(74, 28)
		_root.add_child(_auto_button)


func bind(player: Player, wave_manager: WaveManager) -> void:
	_player = player
	_wave_manager = wave_manager
	if not _player.health_changed.is_connected(_on_health_changed):
		_player.health_changed.connect(_on_health_changed)
	if not _player.abilities_changed.is_connected(_refresh_ability_slots):
		_player.abilities_changed.connect(_refresh_ability_slots)
	if not _player.experience.xp_changed.is_connected(_on_xp_changed):
		_player.experience.xp_changed.connect(_on_xp_changed)
	_joystick.bind(_player)
	_level_up_screen.bind(_player)
	_shop_screen.bind(_player)
	_on_health_changed(_player.current_health, _player.max_health)
	_on_xp_changed(_player.experience.xp, _player.experience.xp_to_next(), _player.experience.level)
	_refresh_ability_slots()


func _process(_delta: float) -> void:
	if _wave_manager == null or not is_instance_valid(_wave_manager) or _timer_label == null:
		return
	if _wave_manager.is_boss_wave_active():
		_timer_label.text = "БОСС"
		_timer_label.add_theme_color_override("font_color", UIStyle.COL_DANGER)
	else:
		_timer_label.text = "%02d" % int(ceil(_wave_manager.get_time_left()))
		_timer_label.add_theme_color_override("font_color", UIStyle.COL_ACCENT)


func _on_health_changed(current: float, maximum: float) -> void:
	_health_bar.max_value = maximum
	_health_bar.value = current
	_health_label.text = "%d / %d" % [int(ceil(current)), int(round(maximum))]


func _on_xp_changed(current_xp: int, xp_next: int, level: int) -> void:
	_xp_bar.max_value = maxi(1, xp_next)
	_xp_bar.value = current_xp
	_level_label.text = "Ур. %d · %d/%d" % [level, current_xp, xp_next]


func _refresh_ability_slots() -> void:
	if _player == null:
		return
	for i in _slots.size():
		var slot: AbilitySlot = _slots[i]
		if i < _player.ability_order.size():
			var id: StringName = _player.ability_order[i]
			var node := _player.get_ability_node(id)
			if node != null and node.data != null:
				slot.set_ability(node.data, node.level)
			else:
				slot.clear_ability()
		else:
			slot.clear_ability()


func _on_wave_changed(wave: int, cycle: int, _multiplier: float) -> void:
	_wave_label.text = "Волна %d · Цикл %d" % [wave, cycle + 1]


func _on_gold_changed(value: int) -> void:
	_gold_label.text = "Золото: %d" % value


func _on_state_changed(state: int) -> void:
	match state:
		GameManager.State.PLAYING:
			_hide_all_overlays()
		GameManager.State.LEVEL_UP:
			_shop_screen.close()
			_pause_screen.close()
			_game_over_screen.close()
		GameManager.State.SHOP:
			_level_up_screen.close()
			_pause_screen.close()
			_game_over_screen.close()
			_shop_screen.open()
		GameManager.State.PAUSED:
			_pause_screen.open()
		GameManager.State.GAME_OVER:
			_level_up_screen.close()
			_shop_screen.close()
			_pause_screen.close()
			_game_over_screen.open()
		_:
			_hide_all_overlays()


func _hide_all_overlays() -> void:
	_level_up_screen.close()
	_shop_screen.close()
	_pause_screen.close()
	_game_over_screen.close()


func _on_level_up_requested(level: int) -> void:
	_level_up_screen.open(level)


func _on_pause_pressed() -> void:
	GameManager.toggle_pause()


func _on_auto_pressed() -> void:
	GameManager.autopilot = not GameManager.autopilot
	if _auto_button != null:
		_auto_button.text = "АВТО ✓" if GameManager.autopilot else "AUTO"
	print("[Ashes] autopilot=%s" % str(GameManager.autopilot))
