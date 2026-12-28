class_name MacheteAbility
extends AbilityBase
## Мачете вращается вокруг игрока и рубит врагов при касании.

var current_radius: float = 64.0
var current_rot_speed: float = 3.2
var hit_interval: float = 0.38
var _angle: float = 0.0
var _blade_local: Vector2 = Vector2.RIGHT
var _hit_timers: Dictionary = {}


func reset_timers() -> void:
	_angle = 0.0
	_hit_timers.clear()


func _apply_level() -> void:
	current_radius = data.radius * (1.0 + 0.12 * float(level - 1))
	current_rot_speed = 3.2 * (1.0 + 0.15 * float(level - 1))
	hit_interval = data.cooldown


func blade_damage() -> float:
	return _damage_of(data.damage, 1.0 + 0.10 * float(level - 1))


func _physics_process(delta: float) -> void:
	if owner_player == null or data == null:
		return
	_angle = wrapf(_angle + current_rot_speed * delta, 0.0, TAU)
	for key in _hit_timers.keys():
		var left: float = float(_hit_timers[key]) - delta
		if left <= 0.0:
			_hit_timers.erase(key)
		else:
			_hit_timers[key] = left
	_blade_local = Vector2(cos(_angle), sin(_angle)) * current_radius
	var origin: Vector2 = owner_player.global_position
	var blade_pos: Vector2 = origin + _blade_local
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if not is_instance_valid(node) or bool(node.get("dead")):
			continue
		var enemy := node as Node2D
		if enemy == null:
			continue
		var id: int = node.get_instance_id()
		if _hit_timers.has(id):
			continue
		var enemy_radius: float = float(node.get("radius")) if node.get("radius") != null else 0.0
		if enemy.global_position.distance_to(blade_pos) <= 22.0 + enemy_radius:
			_hit_timers[id] = hit_interval
			node.call("take_damage", blade_damage(), _blade_local.normalized() * 6.0)
	queue_redraw()


func activate() -> void:
	pass


func _draw() -> void:
	if data == null:
		return
	var dir: Vector2 = _blade_local.normalized()
	var inner: Vector2 = dir * (current_radius - 20.0)
	var outer: Vector2 = dir * (current_radius + 16.0)
	draw_arc(Vector2.ZERO, current_radius, _angle - 0.9, _angle, 18, Color(data.color.r, data.color.g, data.color.b, 0.25), 3.0)
	draw_line(inner, outer, data.color, 6.0)
	draw_line(outer - dir * 10.0, outer, Color(1, 1, 1, 0.85), 3.0)
	draw_line(inner - dir * 4.0, inner + dir * 2.0, Color(0.45, 0.3, 0.15), 8.0)
