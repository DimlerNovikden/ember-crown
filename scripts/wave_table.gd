class_name WaveTable
extends Resource
## Таблица волн: бюджет очков, длительность, босс-волна, масштабирование.

@export var enemies: Array = []
@export var boss: EnemyData
@export var base_budget: int = 8
@export var budget_per_wave: int = 5
@export var wave_duration: float = 20.0
@export var spawn_interval: float = 0.9
@export var boss_wave_every: int = 6
@export var hp_per_wave: float = 0.18
@export var damage_per_wave: float = 0.10
@export var max_alive: int = 60
@export var spawn_radius_min: float = 240.0
@export var spawn_radius_max: float = 330.0
@export var rest_heal_percent: float = 0.15
@export var cycle_multiplier_step: float = 0.15
