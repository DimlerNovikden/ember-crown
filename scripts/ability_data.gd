class_name AbilityData
extends Resource
## Данные способности. Балансируется в .tres без правки кода.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var damage: float = 10.0
@export var cooldown: float = 1.0
@export var projectile_speed: float = 400.0
@export var range: float = 300.0
@export var radius: float = 0.0
@export var count: int = 1
@export var lifetime: float = 0.0
@export var color: Color = Color.WHITE
@export var max_level: int = 5
