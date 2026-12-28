class_name WaveManager
extends Node
## Спавн волн по плану WaveDirector, таймер, босс на 6-й волне, очистка между волнами.

signal wave_started(wave: int, is_boss_wave: bool)
signal wave_cleared(wave: int, was_boss: bool)

const XP_GEM_SCENE: PackedScene = preload("res://scenes/pickups/xp_gem.tscn")
const GOLD_COIN_SCENE: PackedScene = preload("res://scenes/pickups/gold_coin.tscn")

@export var enemy_scene: PackedScene
@export var boss_scene: PackedScene

var _player
var _enemy_root: Node
var _pickup_root: Node
var _projectile_root: Node
var _effects_root: Node
var _spawn_plan: Array[EnemyData] = []
var _wave_time_left: float = 0.0
var _spawn_timer: float = 0.0
var _wave_active: bool = false
var _current_wave: int = 1
var _is_boss_wave: bool = false
var _boss: EnemyBase
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	GameManager.run_started.connect(_on_run_started)
	GameManager.wave_start_requested.connect(_on_wave_start_requested)


func _on_run_started() -> void:
	start_wave()


func _on_wave_start_requested() -> void:
	start_wave()


func _resolve_nodes() -> bool:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player")
	if _enemy_root == null or not is_instance_valid(_enemy_root):
		_enemy_root = get_tree().get_first_node_in_group(&"enemy_container")
	if _pickup_root == null or not is_instance_valid(_pickup_root):
		_pickup_root = get_tree().get_first_node_in_group(&"pickup_container")
	if _projectile_root == null or not is_instance_valid(_projectile_root):
		_projectile_root = get_tree().get_first_node_in_group(&"projectile_container")
	if _effects_root == null or not is_instance_valid(_effects_root):
		_effects_root = get_tree().get_first_node_in_group(&"effects_container")
	return _player != null and _enemy_root != null


func start_wave() -> void:
	if not _resolve_nodes():
		push_error("WaveManager: player or enemy container not found")
		return
	_current_wave = GameManager.wave_number
	_is_boss_wave = WaveDirector.is_boss_wave(_current_wave)
	_wave_active = true
	_spawn_timer = 0.0
	_boss = null
	_spawn_plan = WaveDirector.begin_wave(_current_wave, GameManager.cycle_multiplier)
	var table := WaveDirector.wave_table
	_wave_time_left = table.wave_duration if table != null else 20.0
	if _is_boss_wave:
		_wave_time_left = -1.0
		_spawn_boss()
	wave_started.emit(_current_wave, _is_boss_wave)
	print("[Ashes] wave_started wave=%d cycle=%d boss=%s spawn_plan=%d" % [
		_current_wave, GameManager.cycle + 1, str(_is_boss_wave), _spawn_plan.size()
	])


func _process(delta: float) -> void:
	if not _wave_active or GameManager.state != GameManager.State.PLAYING:
		return
	if not _is_boss_wave:
		_wave_time_left -= delta
		if _wave_time_left <= 0.0:
			_finish_wave(false)
			return
	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return
	if _spawn_plan.is_empty():
		return
	var table := WaveDirector.wave_table
	var interval: float = table.spawn_interval if table != null else 0.9
	var cap: int = table.max_alive if table != null else 60
	if _alive_count() >= cap:
		_spawn_timer = 0.2
		return
	var batch: int = 1 if _is_boss_wave else 1 + int(_current_wave / 3)
	for i in batch:
		if _spawn_plan.is_empty() or _alive_count() >= cap:
			break
		var data: EnemyData = _spawn_plan.pop_front()
		_spawn_enemy(data)
	_spawn_timer = interval


func _spawn_boss() -> void:
	var data: EnemyData = WaveDirector.get_boss_data()
	if data == null or boss_scene == null:
		return
	var arena: Vector2 = _player.arena_size
	var pos: Vector2 = _player.global_position + Vector2(0.0, -220.0)
	pos.x = clampf(pos.x, 40.0, arena.x - 40.0)
	pos.y = clampf(pos.y, 40.0, arena.y - 40.0)
	var hp_mult: float = WaveDirector.get_enemy_hp_multiplier(_current_wave, GameManager.cycle_multiplier)
	var dmg_mult: float = WaveDirector.get_enemy_damage_multiplier(_current_wave, GameManager.cycle_multiplier)
	var boss := boss_scene.instantiate() as EnemyBase
	if boss == null:
		return
	_enemy_root.add_child(boss)
	boss.position = pos
	boss.setup(data, hp_mult, dmg_mult, _player, arena)
	boss.died.connect(_on_enemy_died)
	_boss = boss


func _spawn_enemy(data: EnemyData) -> EnemyBase:
	if enemy_scene == null or data == null or _enemy_root == null:
		return null
	var packed: PackedScene = boss_scene if data.is_boss else enemy_scene
	if packed == null:
		return null
	var hp_mult: float = WaveDirector.get_enemy_hp_multiplier(_current_wave, GameManager.cycle_multiplier)
	var dmg_mult: float = WaveDirector.get_enemy_damage_multiplier(_current_wave, GameManager.cycle_multiplier)
	var enemy := packed.instantiate() as EnemyBase
	if enemy == null:
		return null
	_enemy_root.add_child(enemy)
	enemy.position = _random_spawn_position()
	enemy.setup(data, hp_mult, dmg_mult, _player, _player.arena_size)
	enemy.died.connect(_on_enemy_died)
	return enemy


func _random_spawn_position() -> Vector2:
	var table := WaveDirector.wave_table
	var min_r: float = table.spawn_radius_min if table != null else 240.0
	var max_r: float = table.spawn_radius_max if table != null else 330.0
	var angle: float = _rng.randf_range(0.0, TAU)
	var dist: float = _rng.randf_range(min_r, max_r)
	var arena: Vector2 = _player.arena_size
	var pos: Vector2 = _player.global_position + Vector2(cos(angle), sin(angle)) * dist
	return Vector2(clampf(pos.x, 28.0, arena.x - 28.0), clampf(pos.y, 28.0, arena.y - 28.0))


func _alive_count() -> int:
	var count: int = 0
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if is_instance_valid(node) and not bool(node.get("dead")):
			count += 1
	return count


func _on_enemy_died(enemy, xp: int, gold: int, was_boss: bool) -> void:
	GameManager.add_kill()
	var death_pos: Vector2 = Vector2.ZERO
	if is_instance_valid(enemy):
		death_pos = enemy.global_position
	_spawn_pickup(&"xp", xp, death_pos + Vector2(_rng.randf_range(-8.0, 8.0), _rng.randf_range(-8.0, 8.0)))
	_spawn_pickup(&"gold", gold, death_pos + Vector2(_rng.randf_range(-8.0, 8.0), _rng.randf_range(-8.0, 8.0)))
	if was_boss and enemy == _boss:
		_boss = null
		_finish_wave(true)


func _spawn_pickup(kind: StringName, amount: int, pos: Vector2) -> void:
	if _pickup_root == null or amount <= 0:
		return
	var packed: PackedScene = XP_GEM_SCENE if kind == &"xp" else GOLD_COIN_SCENE
	var pickup := packed.instantiate() as Pickup
	if pickup == null:
		return
	_pickup_root.add_child(pickup)
	pickup.setup(kind, amount, _player, pos)


func _finish_wave(was_boss: bool) -> void:
	if not _wave_active:
		return
	_wave_active = false
	_boss = null
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if is_instance_valid(node):
			node.queue_free()
	_clear_children(_projectile_root)
	_clear_children(_effects_root)
	_collect_all_pickups()
	if _player != null and is_instance_valid(_player):
		_player.call("heal", _player.max_health * WaveDirector.get_rest_heal_percent())
	wave_cleared.emit(_current_wave, was_boss)
	print("[Ashes] wave_finished wave=%d boss=%s" % [_current_wave, str(was_boss)])
	if was_boss:
		GameManager.on_boss_defeated(_current_wave)
	else:
		GameManager.on_wave_cleared()


func _clear_children(root: Node) -> void:
	if root == null or not is_instance_valid(root):
		return
	for child in root.get_children():
		child.queue_free()


func _collect_all_pickups() -> void:
	for node in get_tree().get_nodes_in_group(&"pickups"):
		if is_instance_valid(node) and node.has_method("collect"):
			node.call("collect")


func get_time_left() -> float:
	return maxf(_wave_time_left, 0.0)


func is_boss_wave_active() -> bool:
	return _is_boss_wave


func is_wave_active() -> bool:
	return _wave_active
