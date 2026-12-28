class_name GrenadeAbility
extends AbilityBase
## Гранатомёты: оставляют мину позади игрока; +время жизни/+радиус взрыва.

var current_lifetime: float = 1.5
var current_blast_radius: float = 78.0
var _timer: float = 0.0


func reset_timers() -> void:
	_timer = 0.0


func _apply_level() -> void:
	current_lifetime = data.lifetime * (1.0 + 0.12 * float(level - 1))
	current_blast_radius = data.radius * (1.0 + 0.12 * float(level - 1))


func mine_damage() -> float:
	return _damage_of(data.damage, 1.0 + 0.10 * float(level - 1))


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
	var origin: Vector2 = owner_player.global_position
	var drop_pos: Vector2 = origin - facing * 32.0
	drop_pos.x = clampf(drop_pos.x, 20.0, owner_player.arena_size.x - 20.0)
	drop_pos.y = clampf(drop_pos.y, 20.0, owner_player.arena_size.y - 20.0)
	var root := _get_effects_root()
	if root == null:
		return
	var mine := Mine.new()
	root.add_child(mine)
	mine.setup(drop_pos, {
		"damage": mine_damage(),
		"lifetime": current_lifetime,
		"blast_radius": current_blast_radius,
		"color": data.color,
	})
