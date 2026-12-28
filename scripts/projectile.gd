class_name Projectile
extends Node2D
## Летящий снаряд (нож, пуля, винтовочный выстрел).

var direction: Vector2 = Vector2.RIGHT
var speed: float = 400.0
var damage: float = 10.0
var max_range: float = 300.0
var pierce: int = 1
var hit_radius: float = 7.0
var knockback: float = 0.0
var kind: StringName = &"bullet"
var color: Color = Color.WHITE
var _traveled: float = 0.0
var _hit_ids: Dictionary = {}
var _done: bool = false


func setup(start: Vector2, dir: Vector2, cfg: Dictionary) -> void:
	global_position = start
	direction = dir.normalized() if dir.length() > 0.001 else Vector2.RIGHT
	speed = float(cfg.get("speed", 400.0))
	damage = float(cfg.get("damage", 10.0))
	max_range = float(cfg.get("range", 300.0))
	pierce = int(cfg.get("pierce", 1))
	hit_radius = float(cfg.get("hit_radius", 7.0))
	knockback = float(cfg.get("knockback", 0.0))
	kind = cfg.get("kind", &"bullet")
	color = cfg.get("color", Color.WHITE)
	rotation = direction.angle()
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _done:
		return
	var step: Vector2 = direction * speed * delta
	global_position += step
	_traveled += step.length()
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if _done:
			break
		if not is_instance_valid(node) or bool(node.get("dead")):
			continue
		var enemy := node as Node2D
		if enemy == null:
			continue
		var id: int = node.get_instance_id()
		if _hit_ids.has(id):
			continue
		var enemy_radius: float = _get_radius(node)
		if global_position.distance_to(enemy.global_position) <= hit_radius + enemy_radius:
			_hit_ids[id] = true
			node.call("take_damage", damage, direction * knockback)
			pierce -= 1
			if pierce <= 0:
				_done = true
				queue_free()
				return
	if _traveled >= max_range:
		_done = true
		queue_free()


func _get_radius(node: Node) -> float:
	var value: Variant = node.get("radius")
	return float(value) if value != null else 0.0


func _draw() -> void:
	match kind:
		&"knife":
			draw_line(Vector2(-10, 0), Vector2(8, 0), color, 3.0)
			draw_colored_polygon(PackedVector2Array([Vector2(8, -4), Vector2(17, 0), Vector2(8, 4)]), color)
			draw_line(Vector2(-13, 0), Vector2(-8, 0), Color(0.35, 0.3, 0.25), 4.0)
		&"rifle":
			draw_line(Vector2(-14, 0), Vector2(12, 0), color, 3.0)
			draw_line(Vector2(8, 0), Vector2(17, 0), Color(1, 0.95, 0.8), 2.0)
		_:
			draw_circle(Vector2.ZERO, hit_radius, color)
			draw_circle(Vector2(-hit_radius * 0.3, -hit_radius * 0.3), hit_radius * 0.35, Color(1, 1, 1, 0.6))
