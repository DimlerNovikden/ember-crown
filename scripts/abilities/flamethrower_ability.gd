class_name FlamethrowerAbility
extends AbilityBase
## Огнемёты: периодический AoE-урон вокруг игрока; +радиус/+частота тиков.

var current_radius: float = 96.0
var current_tick_interval: float = 0.35
var _timer: float = 0.0
var _anim: float = 0.0


func reset_timers() -> void:
	_timer = 0.0
	_anim = 0.0


func _apply_level() -> void:
	current_radius = data.radius * (1.0 + 0.10 * float(level - 1))
	current_tick_interval = data.cooldown * pow(0.88, float(level - 1))
	z_index = -1


func tick_damage() -> float:
	return _damage_of(data.damage)


func _physics_process(delta: float) -> void:
	if owner_player == null or data == null:
		return
	_anim += delta
	_timer -= delta
	if _timer <= 0.0:
		activate()
		_timer += current_tick_interval
	queue_redraw()


func activate() -> void:
	if owner_player == null or data == null:
		return
	var origin: Vector2 = owner_player.global_position
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if not is_instance_valid(node) or bool(node.get("dead")):
			continue
		var enemy := node as Node2D
		if enemy == null:
			continue
		var enemy_radius: float = float(node.get("radius")) if node.get("radius") != null else 0.0
		if enemy.global_position.distance_to(origin) <= current_radius + enemy_radius * 0.5:
			node.call("take_damage", tick_damage(), Vector2.ZERO)


func _draw() -> void:
	if data == null:
		return
	var pulse: float = 0.5 + 0.5 * sin(_anim * 11.0)
	draw_circle(Vector2.ZERO, current_radius, Color(data.color.r, data.color.g, data.color.b, 0.13 + 0.04 * pulse))
	draw_arc(Vector2.ZERO, current_radius * (0.94 + 0.06 * pulse), 0.0, TAU, 40, Color(1.0, 0.62, 0.25, 0.55), 3.0)
	draw_arc(Vector2.ZERO, current_radius * 0.62, 0.0, TAU, 28, Color(1.0, 0.85, 0.45, 0.22), 2.0)
