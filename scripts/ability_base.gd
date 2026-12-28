class_name AbilityBase
extends Node2D
## Базовый интерфейс способности: setup(), activate(), _physics_process().

var data: AbilityData
var level: int = 1
var damage_multiplier: float = 1.0
var owner_player
var rng := RandomNumberGenerator.new()


func setup(ability_data: AbilityData, start_level: int = 1, player = null) -> void:
	data = ability_data
	owner_player = player
	level = maxi(1, start_level)
	rng.randomize()
	reset_timers()
	_apply_level()
	set_physics_process(true)
	queue_redraw()


func reset_timers() -> void:
	pass


func set_level(new_level: int) -> void:
	level = maxi(1, new_level)
	_apply_level()
	queue_redraw()


func _apply_level() -> void:
	pass


func activate() -> void:
	pass


func _physics_process(_delta: float) -> void:
	pass


func _damage_of(base_damage: float, local_mult: float = 1.0) -> float:
	return base_damage * local_mult * damage_multiplier


func _get_projectile_root() -> Node:
	if is_inside_tree():
		var node := get_tree().get_first_node_in_group(&"projectile_container")
		if node != null:
			return node
	if get_parent() != null:
		return get_parent()
	return self


func _get_effects_root() -> Node:
	if is_inside_tree():
		var node := get_tree().get_first_node_in_group(&"effects_container")
		if node != null:
			return node
	if get_parent() != null:
		return get_parent()
	return self
