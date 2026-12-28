class_name PistolAbility
extends AbilityBase
## Пистолеты: стреляют в случайных врагов в радиусе; +ствол/+радиус за уровень.

var current_count: int = 1
var current_radius: float = 230.0
var _timer: float = 0.0


func reset_timers() -> void:
	_timer = 0.0


func _apply_level() -> void:
	current_count = data.count + (level - 1)
	current_radius = data.radius * (1.0 + 0.12 * float(level - 1))


func bullet_damage() -> float:
	return _damage_of(data.damage, 1.0 + 0.10 * float(level - 1))


func _physics_process(delta: float) -> void:
	if owner_player == null or data == null:
		return
	_timer -= delta
	if _timer <= 0.0:
		var fired: bool = _try_fire()
		_timer = data.cooldown if fired else 0.15


func activate() -> void:
	_try_fire()


func _try_fire() -> bool:
	if owner_player == null or data == null:
		return false
	var targets: Array[Node2D] = _enemies_in_radius()
	if targets.is_empty():
		return false
	var origin: Vector2 = owner_player.global_position
	var root := _get_projectile_root()
	if root == null:
		return false
	for i in current_count:
		var enemy: Node2D = targets[rng.randi_range(0, targets.size() - 1)]
		var dir: Vector2 = enemy.global_position - origin
		if dir.length() < 0.01:
			dir = Vector2.RIGHT
		dir = dir.normalized().rotated(rng.randf_range(-0.12, 0.12))
		var projectile := Projectile.new()
		root.add_child(projectile)
		projectile.setup(origin + dir * 16.0, dir, {
			"speed": data.projectile_speed,
			"damage": bullet_damage(),
			"range": data.range,
			"pierce": 1,
			"hit_radius": 6.0,
			"knockback": 6.0,
			"kind": &"bullet",
			"color": data.color,
		})
	return true


func _enemies_in_radius() -> Array[Node2D]:
	var result: Array[Node2D] = []
	var origin: Vector2 = owner_player.global_position
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if not is_instance_valid(node) or bool(node.get("dead")):
			continue
		var enemy := node as Node2D
		if enemy != null and enemy.global_position.distance_to(origin) <= current_radius:
			result.append(enemy)
	return result
