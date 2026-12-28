class_name RifleAbility
extends AbilityBase
## Винтовки: прицельный выстрел вперёд; +дальность/+урон за уровень.

var current_range: float = 560.0
var _timer: float = 0.0


func reset_timers() -> void:
	_timer = 0.0


func _apply_level() -> void:
	current_range = data.range * (1.0 + 0.15 * float(level - 1))


func shot_damage() -> float:
	return _damage_of(data.damage, 1.0 + 0.15 * float(level - 1))


func _physics_process(delta: float) -> void:
	if owner_player == null or data == null:
		return
	_timer -= delta
	if _timer <= 0.0:
		activate()
		_timer = data.cooldown


func activate() -> void:
	if owner_player == null or data == null:
		return
	var origin: Vector2 = owner_player.global_position
	var facing: Vector2 = owner_player.facing.normalized()
	if facing.length() < 0.01:
		facing = Vector2.UP
	var aim: Vector2 = facing
	var best_dist: float = INF
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if not is_instance_valid(node) or bool(node.get("dead")):
			continue
		var enemy := node as Node2D
		if enemy == null:
			continue
		var to_enemy: Vector2 = enemy.global_position - origin
		var dist: float = to_enemy.length()
		if dist <= current_range and dist > 0.01 and dist < best_dist and to_enemy.normalized().dot(facing) >= 0.0:
			best_dist = dist
			aim = to_enemy.normalized()
	var root := _get_projectile_root()
	if root == null:
		return
	var projectile := Projectile.new()
	root.add_child(projectile)
	projectile.setup(origin + aim * 18.0, aim, {
		"speed": data.projectile_speed,
		"damage": shot_damage(),
		"range": current_range,
		"pierce": 2,
		"hit_radius": 7.0,
		"knockback": 14.0,
		"kind": &"rifle",
		"color": data.color,
	})
