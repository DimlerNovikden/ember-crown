class_name Pickup
extends Node2D
## Дроп с врага: XP-гемма или золотая монета. Притягивается к игроку в радиусе сбора.

@export var pickup_kind: StringName = &"xp"
var amount: int = 1
var target
var _collected: bool = false
var _speed: float = 0.0


func _ready() -> void:
	add_to_group(&"pickups")


func setup(kind: StringName, reward: int, player_target, spawn_pos: Vector2) -> void:
	pickup_kind = kind
	amount = reward
	target = player_target
	global_position = spawn_pos
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _collected:
		return
	if target == null or not is_instance_valid(target):
		return
	var target_pos: Vector2 = target.global_position
	var to_target: Vector2 = target_pos - global_position
	var dist: float = to_target.length()
	var base_radius: float = 100.0
	var radius_value: Variant = target.get("pickup_radius")
	if radius_value != null:
		base_radius = float(radius_value)
	var mult: float = 1.0
	var mult_value: Variant = target.get("pickup_multiplier")
	if mult_value != null:
		mult = float(mult_value)
	if dist <= base_radius * mult:
		_speed = minf(_speed + 900.0 * delta, 620.0)
		if dist > 0.01:
			global_position += (to_target / dist) * _speed * delta
	if global_position.distance_to(target_pos) <= 18.0:
		collect()


func collect() -> void:
	if _collected:
		return
	_collected = true
	if target != null and is_instance_valid(target):
		if pickup_kind == &"xp":
			target.call("add_xp", amount)
		elif pickup_kind == &"gold":
			GameManager.add_gold(amount)
	queue_free()


func _draw() -> void:
	if pickup_kind == &"xp":
		var diamond := PackedVector2Array([Vector2(0, -6), Vector2(5, 0), Vector2(0, 6), Vector2(-5, 0)])
		draw_colored_polygon(diamond, Color(0.45, 0.9, 1.0))
		draw_polyline(PackedVector2Array([Vector2(0, -6), Vector2(5, 0), Vector2(0, 6), Vector2(-5, 0), Vector2(0, -6)]), Color(0.85, 0.98, 1.0), 1.5)
	else:
		draw_circle(Vector2.ZERO, 5.0, Color(0.95, 0.72, 0.25))
		draw_arc(Vector2.ZERO, 5.0, 0.0, TAU, 12, Color(1, 0.9, 0.55), 1.5)
