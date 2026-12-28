class_name Arena
extends Node2D
## Процедурный фон арены: сетка, рамка, искры.

@export var arena_size: Vector2 = Vector2(720.0, 1100.0)


func _ready() -> void:
	z_index = -10
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, arena_size), Color(0.07, 0.09, 0.14), true)
	var grid := Color(0.16, 0.2, 0.3, 0.35)
	var step: float = 60.0
	var x: float = step
	while x < arena_size.x:
		draw_line(Vector2(x, 0), Vector2(x, arena_size.y), grid, 1.0)
		x += step
	var y: float = step
	while y < arena_size.y:
		draw_line(Vector2(0, y), Vector2(arena_size.x, y), grid, 1.0)
		y += step
	draw_rect(Rect2(Vector2.ZERO, arena_size), Color(0.91, 0.69, 0.29, 0.7), false, 4.0)
	for i in 40:
		var px: float = fmod(float(i * 173 + 37), arena_size.x)
		var py: float = fmod(float(i * 281 + 91), arena_size.y)
		var alpha: float = 0.08 + 0.05 * float(i % 3)
		draw_circle(Vector2(px, py), 2.0 + float(i % 3), Color(1.0, 0.5, 0.2, alpha))
