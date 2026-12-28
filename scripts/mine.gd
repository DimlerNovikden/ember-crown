class_name Mine
extends Node2D
## Мина гранатомёта: взрывается через lifetime и наносит AoE-урон.

var damage: float = 30.0
var lifetime: float = 1.5
var blast_radius: float = 80.0
var color: Color = Color(0.72, 0.9, 0.55, 1)
var _timer: float = 0.0
var _exploded: bool = false


func setup(world_pos: Vector2, cfg: Dictionary) -> void:
	global_position = world_pos
	damage = float(cfg.get("damage", 30.0))
	lifetime = maxf(float(cfg.get("lifetime", 1.5)), 0.1)
	blast_radius = float(cfg.get("blast_radius", 80.0))
	color = cfg.get("color", color)
	queue_redraw()


func _process(delta: float) -> void:
	if _exploded:
		return
	_timer += delta
	queue_redraw()
	if _timer >= lifetime:
		explode()


func explode() -> void:
	if _exploded:
		return
	_exploded = true
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if not is_instance_valid(node) or bool(node.get("dead")):
			continue
		var enemy := node as Node2D
		if enemy == null:
			continue
		var enemy_radius: float = _radius_of(node)
		if enemy.global_position.distance_to(global_position) <= blast_radius + enemy_radius:
			var push: Vector2 = (enemy.global_position - global_position).normalized() * 10.0
			node.call("take_damage", damage, push)
	var root := _effects_root()
	if root != null:
		var fx := Explosion.new()
		root.add_child(fx)
		fx.setup(global_position, blast_radius, color)
	queue_free()


func _effects_root() -> Node:
	if is_inside_tree():
		var node := get_tree().get_first_node_in_group(&"effects_container")
		if node != null:
			return node
	return get_parent()


func _radius_of(node: Node) -> float:
	var value: Variant = node.get("radius")
	return float(value) if value != null else 0.0


func _draw() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_timer * 14.0)
	draw_circle(Vector2.ZERO, 10.0, Color(0.15, 0.16, 0.18))
	draw_arc(Vector2.ZERO, 10.0, 0.0, TAU, 16, color, 2.0)
	draw_circle(Vector2.ZERO, 3.5, color.lightened(0.4 * pulse))
	draw_arc(Vector2.ZERO, blast_radius, 0.0, TAU, 40, Color(1.0, 0.6, 0.25, 0.1 + 0.1 * pulse), 1.5)
