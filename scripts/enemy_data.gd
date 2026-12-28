class_name EnemyData
extends Resource
## Данные архетипа врага. Характеристики и масштабирование — в .tres.

@export var id: StringName = &""
@export var display_name: String = ""
@export var max_hp: float = 20.0
@export var damage: float = 6.0
@export var speed: float = 70.0
@export var radius: float = 12.0
@export var xp: int = 12
@export var gold: int = 2
@export var cost: int = 1
@export var unlock_wave: int = 1
@export var contact_cooldown: float = 0.7
@export var is_boss: bool = false
@export var color: Color = Color(0.7, 0.3, 0.2)
