class_name EnemyBase
extends CharacterBody2D
## Базовый враг: преследует игрока, наносит контактный урон, при смерти роняет XP/золото.

signal died(enemy, xp: int, gold: int, was_boss: bool)

var data: EnemyData
var max_hp: float = 20.0
var hp: float = 20.0
var damage: float = 6.0
var move_speed: float = 70.0
var radius: float = 12.0
var xp_value: int = 12
var gold_value: int = 2
var is_boss: bool = false
var target
var contact_timer: float = 0.0
var arena_size: Vector2 = Vector2(720, 1100)
var dead: bool = false
var hit_flash: float = 0.0


func _ready() -> void:
	add_to_group(&"enemies")


func setup(enemy_data: EnemyData, hp_multiplier: float, damage_multiplier: float, player_target, arena: Vector2 = Vector2(720, 1100)) -> void:
	data = enemy_data
	max_hp = enemy_data.max_hp * hp_multiplier
	hp = max_hp
	damage = enemy_data.damage * damage_multiplier
	move_speed = enemy_data.speed
	radius = enemy_data.radius
	xp_value = enemy_data.xp
	gold_value = enemy_data.gold
	is_boss = enemy_data.is_boss
	target = player_target
	arena_size = arena
	queue_redraw()


func _physics_process(delta: float) -> void:
	if dead:
		return
	var was_flash: bool = hit_flash > 0.0
	hit_flash = maxf(0.0, hit_flash - delta)
	if was_flash and hit_flash <= 0.0:
		queue_redraw()
	contact_timer = maxf(0.0, contact_timer - delta)
	if target == null or not is_instance_valid(target):
		return
	var target_pos: Vector2 = target.global_position
	var to_target: Vector2 = target_pos - global_position
	var dist: float = to_target.length()
	if dist > 0.01:
		velocity = (to_target / dist) * move_speed
		global_position += velocity * delta
	global_position.x = clampf(global_position.x, radius, arena_size.x - radius)
	global_position.y = clampf(global_position.y, radius, arena_size.y - radius)
	if dist <= radius + 12.0 and contact_timer <= 0.0:
		contact_timer = data.contact_cooldown if data != null else 0.7
		target.call("take_damage", damage)


func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO) -> void:
	if dead or amount <= 0.0:
		return
	hp -= amount
	hit_flash = 0.12
	if knockback.length() > 0.0:
		var push: float = 0.15 if is_boss else 0.5
		global_position += knockback * push
		global_position.x = clampf(global_position.x, radius, arena_size.x - radius)
		global_position.y = clampf(global_position.y, radius, arena_size.y - radius)
	queue_redraw()
	if hp <= 0.0:
		dead = true
		died.emit(self, xp_value, gold_value, is_boss)
		queue_free()


func _draw() -> void:
	var body_color: Color = data.color if data != null else Color(0.7, 0.3, 0.2)
	if hit_flash > 0.0:
		body_color = Color(1, 1, 1)
	draw_circle(Vector2(0, 2), radius * 0.9, Color(0, 0, 0, 0.25))
	draw_circle(Vector2.ZERO, radius, body_color)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 20, body_color.darkened(0.45), 2.0)
	var eye_y: float = -radius * 0.15
	var eye_r: float = maxf(1.8, radius * 0.14)
	draw_circle(Vector2(-radius * 0.35, eye_y), eye_r, Color(1, 0.92, 0.7))
	draw_circle(Vector2(radius * 0.35, eye_y), eye_r, Color(1, 0.92, 0.7))
	if hp < max_hp and not is_boss:
		var w: float = radius * 2.0
		var y: float = -radius - 8.0
		draw_rect(Rect2(-radius, y, w, 3.5), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-radius, y, w * clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0), 3.5), Color(0.95, 0.4, 0.3))
