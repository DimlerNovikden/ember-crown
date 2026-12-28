class_name KnifeAbility
extends AbilityBase
## Метательные ножи: летят вперёд, со 2-го уровня — также назад.

var forward_count: int = 1
var backward_count: int = 0
var _timer: float = 0.0


func reset_timers() -> void:
	_timer = 0.0


func _apply_level() -> void:
	forward_count = 1 + int((level - 1) / 2)
	backward_count = int(level / 2)


func knife_damage() -> float:
	return _damage_of(data.damage, 1.0 + 0.10 * float(level - 1))


func knife_pierce() -> int:
	return 1 + int((level - 1) / 3)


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
	var facing: Vector2 = owner_player.facing.normalized()
	if facing.length() < 0.01:
		facing = Vector2.UP
	var perp := Vector2(-facing.y, facing.x)
	var origin: Vector2 = owner_player.global_position
	for i in forward_count:
		var spread: float = (float(i) - float(forward_count - 1) * 0.5)
		_spawn(origin + facing * 16.0 + perp * spread * 10.0, facing.rotated(spread * 0.05))
	for i in backward_count:
		var spread: float = (float(i) - float(backward_count - 1) * 0.5)
		_spawn(origin - facing * 16.0 + perp * spread * 10.0, -facing.rotated(spread * 0.05))


func _spawn(start: Vector2, dir: Vector2) -> void:
	var root := _get_projectile_root()
	if root == null:
		return
	var projectile := Projectile.new()
	root.add_child(projectile)
	projectile.setup(start, dir, {
		"speed": data.projectile_speed,
		"damage": knife_damage(),
		"range": data.range,
		"pierce": knife_pierce(),
		"hit_radius": 8.0,
		"knockback": 8.0,
		"kind": &"knife",
		"color": data.color,
	})
