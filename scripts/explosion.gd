class_name Explosion
extends Node2D
## Короткий визуальный эффект взрыва мины.

var blast_radius: float = 80.0
var color: Color = Color(1, 0.6, 0.25)
var duration: float = 0.28
var _timer: float = 0.0


func setup(world_pos: Vector2, radius: float, fx_color: Color) -> void:
	global_position = world_pos
	blast_radius = radius
	color = fx_color
	queue_redraw()


func _process(delta: float) -> void:
	_timer += delta
	queue_redraw()
	if _timer >= duration:
		queue_free()


func _draw() -> void:
	var t: float = clampf(_timer / duration, 0.0, 1.0)
	var alpha: float = 1.0 - t
	draw_circle(Vector2.ZERO, blast_radius * (0.35 + 0.65 * t), Color(color.r, color.g, color.b, 0.28 * alpha))
	draw_arc(Vector2.ZERO, blast_radius * (0.5 + 0.5 * t), 0.0, TAU, 36, Color(1.0, 0.82, 0.45, alpha), 3.0)
