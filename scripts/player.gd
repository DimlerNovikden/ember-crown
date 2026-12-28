class_name Player
extends CharacterBody2D
## Игрок: движение (WASD/стрелки + свайп), HP, 4 слота способностей, пассивки.

signal health_changed(current: float, maximum: float)
signal abilities_changed
signal died

const MAX_ABILITY_SLOTS: int = 4
const TOUCH_RADIUS: float = 60.0
const TOUCH_DEADZONE: float = 0.12
const ABILITY_SCENES: Dictionary = {
	&"knives": "res://scenes/abilities/knife_ability.tscn",
	&"machete": "res://scenes/abilities/machete_ability.tscn",
	&"pistols": "res://scenes/abilities/pistol_ability.tscn",
	&"rifles": "res://scenes/abilities/rifle_ability.tscn",
	&"grenades": "res://scenes/abilities/grenade_ability.tscn",
	&"flamethrower": "res://scenes/abilities/flamethrower_ability.tscn",
}
const ABILITY_DATA_PATHS: Dictionary = {
	&"knives": "res://resources/abilities/knives.tres",
	&"machete": "res://resources/abilities/machete.tres",
	&"pistols": "res://resources/abilities/pistols.tres",
	&"rifles": "res://resources/abilities/rifles.tres",
	&"grenades": "res://resources/abilities/grenades.tres",
	&"flamethrower": "res://resources/abilities/flamethrower.tres",
}

@export var move_speed: float = 175.0
@export var max_health: float = 100.0
@export var pickup_radius: float = 110.0
@export var arena_size: Vector2 = Vector2(720.0, 1100.0)
@export var arena_margin: float = 22.0

var current_health: float = 100.0
var facing: Vector2 = Vector2.UP
var speed_multiplier: float = 1.0
var damage_multiplier: float = 1.0
var pickup_multiplier: float = 1.0
var ability_levels: Dictionary = {}
var ability_order: Array[StringName] = []
var abilities: Dictionary = {}
var invulnerable_time: float = 0.0
var touch_active: bool = false
var touch_origin: Vector2 = Vector2.ZERO
var touch_current: Vector2 = Vector2.ZERO
var touch_index: int = -1
var _dead: bool = false

@onready var experience: ExperienceComponent = $Experience
@onready var ability_container: Node2D = $Abilities
@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	add_to_group(&"player")
	current_health = max_health
	if camera != null:
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = int(arena_size.x)
		camera.limit_bottom = int(arena_size.y)
		camera.enabled = true
		camera.make_current()
	if ability_order.is_empty():
		add_ability(&"knives")


func is_dead() -> bool:
	return _dead


func add_ability(ability_id: StringName) -> bool:
	if _dead:
		return false
	if abilities.has(ability_id):
		return false
	if ability_order.size() >= MAX_ABILITY_SLOTS:
		return false
	var data_path: String = str(ABILITY_DATA_PATHS.get(ability_id, ""))
	var scene_path: String = str(ABILITY_SCENES.get(ability_id, ""))
	if data_path.is_empty() or scene_path.is_empty():
		return false
	var data := load(data_path) as AbilityData
	var packed := load(scene_path) as PackedScene
	if data == null or packed == null:
		return false
	var node := packed.instantiate() as AbilityBase
	if node == null:
		return false
	node.name = "Ability_%s" % String(ability_id)
	ability_container.add_child(node)
	node.setup(data, 1, self)
	node.damage_multiplier = damage_multiplier
	abilities[ability_id] = node
	ability_order.append(ability_id)
	ability_levels[ability_id] = 1
	abilities_changed.emit()
	return true


func upgrade_ability(ability_id: StringName) -> bool:
	if not abilities.has(ability_id):
		return false
	var node := abilities[ability_id] as AbilityBase
	if node == null or node.data == null:
		return false
	if node.level >= node.data.max_level:
		return false
	node.set_level(node.level + 1)
	ability_levels[ability_id] = node.level
	abilities_changed.emit()
	return true


func get_ability_node(ability_id: StringName) -> AbilityBase:
	return abilities.get(ability_id) as AbilityBase


func get_ability_level(ability_id: StringName) -> int:
	return int(ability_levels.get(ability_id, 0))


func apply_passive(stat: StringName, value: float) -> void:
	match stat:
		&"max_hp":
			max_health += float(int(round(value)))
			current_health = minf(max_health, current_health + value)
			health_changed.emit(current_health, max_health)
		&"speed":
			speed_multiplier += value
		&"damage":
			damage_multiplier += value
			_refresh_ability_multipliers()
		&"pickup_radius":
			pickup_multiplier += value


func _refresh_ability_multipliers() -> void:
	for id in abilities.keys():
		var node := abilities[id] as AbilityBase
		if node != null:
			node.damage_multiplier = damage_multiplier


func take_damage(amount: float) -> void:
	if _dead or invulnerable_time > 0.0:
		return
	invulnerable_time = 0.5
	current_health = maxf(0.0, current_health - amount)
	health_changed.emit(current_health, max_health)
	queue_redraw()
	if current_health <= 0.0:
		_dead = true
		died.emit()


func heal(amount: float) -> void:
	if _dead or amount <= 0.0:
		return
	current_health = minf(max_health, current_health + amount)
	health_changed.emit(current_health, max_health)


func add_xp(amount: int) -> void:
	experience.add_xp(amount)


func get_touch_vector() -> Vector2:
	if not touch_active:
		return Vector2.ZERO
	var delta_vec: Vector2 = (touch_current - touch_origin) / TOUCH_RADIUS
	var length: float = delta_vec.length()
	if length < TOUCH_DEADZONE:
		return Vector2.ZERO
	if length > 1.0:
		delta_vec = delta_vec / length
	return delta_vec


func get_move_direction() -> Vector2:
	var keyboard: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if keyboard.length() > 0.1:
		return keyboard
	return get_touch_vector()


func _unhandled_input(event: InputEvent) -> void:
	if _dead:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and not touch_active:
			touch_active = true
			touch_index = touch.index
			touch_origin = touch.position
			touch_current = touch.position
		elif not touch.pressed and touch_active and touch.index == touch_index:
			touch_active = false
			touch_index = -1
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if touch_active and drag.index == touch_index:
			touch_current = drag.position
	elif event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_LEFT:
			if mouse_button.pressed and not touch_active:
				touch_active = true
				touch_index = 0
				touch_origin = mouse_button.position
				touch_current = mouse_button.position
			elif not mouse_button.pressed and touch_active and touch_index == 0:
				touch_active = false
				touch_index = -1
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if touch_active and touch_index == 0:
			touch_current = motion.position


func _physics_process(delta: float) -> void:
	if _dead:
		return
	invulnerable_time = maxf(0.0, invulnerable_time - delta)
	var move_dir: Vector2 = Vector2.ZERO
	if GameManager.autopilot:
		move_dir = _autopilot_direction()
		var aim: Vector2 = _autopilot_aim_direction()
		if aim.length() > 0.01:
			facing = aim
		elif move_dir.length() > 0.05:
			facing = move_dir.normalized()
	else:
		move_dir = get_move_direction()
		if move_dir.length() > 0.05:
			facing = move_dir.normalized()
	if move_dir.length() > 0.05:
		velocity = move_dir.normalized() * move_speed * speed_multiplier
	else:
		velocity = Vector2.ZERO
	global_position += velocity * delta
	global_position.x = clampf(global_position.x, arena_margin, arena_size.x - arena_margin)
	global_position.y = clampf(global_position.y, arena_margin, arena_size.y - arena_margin)
	queue_redraw()


func _autopilot_aim_direction() -> Vector2:
	var nearest: Node2D = null
	var best: float = INF
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if not is_instance_valid(node) or bool(node.get("dead")):
			continue
		var enemy := node as Node2D
		if enemy == null:
			continue
		var dist: float = enemy.global_position.distance_to(global_position)
		if bool(node.get("is_boss")):
			return (enemy.global_position - global_position).normalized()
		if dist < best:
			best = dist
			nearest = enemy
	if nearest == null:
		return Vector2.ZERO
	return (nearest.global_position - global_position).normalized()


func _autopilot_direction() -> Vector2:
	var center: Vector2 = arena_size * 0.5
	var to_center: Vector2 = center - global_position
	var dir: Vector2 = Vector2.ZERO
	if to_center.length() > 1.0:
		dir += Vector2(-to_center.y, to_center.x).normalized() * 0.75
		if to_center.length() > 270.0:
			dir += to_center.normalized()
		elif to_center.length() < 120.0:
			dir -= to_center.normalized() * 0.8
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if not is_instance_valid(node) or bool(node.get("dead")):
			continue
		var enemy := node as Node2D
		if enemy == null:
			continue
		var away: Vector2 = global_position - enemy.global_position
		var dist: float = away.length()
		var radius_value: Variant = node.get("radius")
		var enemy_radius: float = float(radius_value) if radius_value != null else 12.0
		var risk: float = 155.0 + enemy_radius
		if dist < risk and dist > 0.01:
			dir += (away / dist) * (1.7 * (1.0 - dist / risk) + 0.45)
	var edge: float = 70.0
	if global_position.x < edge:
		dir.x += 1.0
	if global_position.x > arena_size.x - edge:
		dir.x -= 1.0
	if global_position.y < edge:
		dir.y += 1.0
	if global_position.y > arena_size.y - edge:
		dir.y -= 1.0
	return dir.normalized() if dir.length() > 0.05 else Vector2.ZERO


func _draw() -> void:
	draw_circle(Vector2(0, 4), 12.0, Color(0, 0, 0, 0.35))
	var body_color := Color(0.25, 0.45, 0.85)
	if invulnerable_time > 0.0:
		body_color = Color(0.72, 0.86, 1.0)
	if _dead:
		body_color = Color(0.35, 0.35, 0.4)
	draw_circle(Vector2.ZERO, 12.0, body_color)
	draw_arc(Vector2.ZERO, 12.0, 0.0, TAU, 20, Color(0.95, 0.9, 0.8), 2.0)
	var crown := PackedVector2Array([
		Vector2(-7, -8), Vector2(-8, -17), Vector2(-3, -12), Vector2(0, -19),
		Vector2(3, -12), Vector2(8, -17), Vector2(7, -8),
	])
	draw_colored_polygon(crown, Color(0.91, 0.69, 0.29))
	draw_circle(facing.normalized() * 17.0, 3.0, Color(1.0, 0.72, 0.3))
