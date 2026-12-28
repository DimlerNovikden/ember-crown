class_name VirtualJoystick
extends Control
## Визуализация плавающего джойстика свайпа.

var _player
var _was_active: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func bind(player) -> void:
	_player = player


func _process(_delta: float) -> void:
	var active: bool = _player != null and is_instance_valid(_player) and bool(_player.touch_active)
	if active or _was_active:
		_was_active = active
		queue_redraw()


func _draw() -> void:
	if _player == null or not is_instance_valid(_player) or not _player.touch_active:
		return
	var origin: Vector2 = _player.touch_origin
	var knob: Vector2 = origin + _player.get_touch_vector() * Player.TOUCH_RADIUS
	draw_circle(origin, Player.TOUCH_RADIUS, Color(0.91, 0.69, 0.29, 0.06))
	draw_arc(origin, Player.TOUCH_RADIUS, 0.0, TAU, 36, Color(0.91, 0.69, 0.29, 0.35), 2.5)
	draw_circle(knob, 22.0, Color(0.91, 0.69, 0.29, 0.4))
	draw_arc(knob, 22.0, 0.0, TAU, 24, Color(1.0, 0.9, 0.7, 0.75), 2.0)
