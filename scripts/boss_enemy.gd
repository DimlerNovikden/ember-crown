class_name BossEnemy
extends EnemyBase
## Босс «Король пепла»: отличающаяся отрисовка (корона, шипы, полоса HP).


func _draw() -> void:
	var body_color: Color = data.color if data != null else Color(0.86, 0.22, 0.24)
	if hit_flash > 0.0:
		body_color = Color(1, 1, 1)
	draw_circle(Vector2(0, 4), radius * 0.95, Color(0, 0, 0, 0.3))
	for i in 8:
		var ang: float = TAU * float(i) / 8.0
		var p1 := Vector2(cos(ang), sin(ang)) * radius
		var p2 := Vector2(cos(ang + 0.22), sin(ang + 0.22)) * radius
		var tip := Vector2(cos(ang + 0.11), sin(ang + 0.11)) * (radius + 10.0)
		draw_colored_polygon(PackedVector2Array([p1, p2, tip]), body_color.darkened(0.2))
	draw_circle(Vector2.ZERO, radius, body_color)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(0.91, 0.69, 0.29), 3.0)
	draw_circle(Vector2(-10, -4), 4.0, Color(1, 0.85, 0.3))
	draw_circle(Vector2(10, -4), 4.0, Color(1, 0.85, 0.3))
	var crown := PackedVector2Array([
		Vector2(-14, -radius + 4), Vector2(-16, -radius - 10), Vector2(-6, -radius - 2),
		Vector2(0, -radius - 14), Vector2(6, -radius - 2), Vector2(16, -radius - 10),
		Vector2(14, -radius + 4),
	])
	draw_colored_polygon(crown, Color(0.95, 0.75, 0.3))
	var w: float = radius * 2.4
	var y: float = -radius - 24.0
	draw_rect(Rect2(-w * 0.5, y, w, 5.0), Color(0, 0, 0, 0.65))
	draw_rect(Rect2(-w * 0.5, y, w * clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0), 5.0), Color(0.95, 0.3, 0.25))
