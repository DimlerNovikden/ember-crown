extends Node
## Генерация волн: бюджет очков, разблокировка врагов, масштабирование, босс-волна.

const WAVE_TABLE_PATH: String = "res://resources/waves/wave_table.tres"

var wave_table: WaveTable
var current_wave: int = 1
var cycle_multiplier: float = 1.0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	wave_table = load(WAVE_TABLE_PATH) as WaveTable
	reset_random(0)


func set_wave_table(table: WaveTable) -> void:
	wave_table = table


func reset_random(seed_value: int = 0) -> void:
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value


func is_boss_wave(wave: int = -1) -> bool:
	if wave_table == null:
		return false
	var w: int = current_wave if wave < 0 else wave
	return wave_table.boss_wave_every > 0 and w > 0 and w % wave_table.boss_wave_every == 0


func get_wave_budget(wave: int, cycle_mult: float) -> int:
	if wave_table == null:
		return 0
	var raw: float = float(wave_table.base_budget + wave_table.budget_per_wave * maxi(wave - 1, 0))
	return maxi(1, int(round(raw * cycle_mult)))


func get_enemy_hp_multiplier(wave: int, cycle_mult: float) -> float:
	if wave_table == null:
		return 1.0
	return (1.0 + wave_table.hp_per_wave * maxi(wave - 1, 0)) * cycle_mult


func get_enemy_damage_multiplier(wave: int, cycle_mult: float) -> float:
	if wave_table == null:
		return 1.0
	return (1.0 + wave_table.damage_per_wave * maxi(wave - 1, 0)) * cycle_mult


func get_unlocked_enemies(wave: int) -> Array[EnemyData]:
	var result: Array[EnemyData] = []
	if wave_table == null:
		return result
	for entry in wave_table.enemies:
		var data := entry as EnemyData
		if data != null and not data.is_boss and data.unlock_wave <= wave:
			result.append(data)
	return result


func get_boss_data() -> EnemyData:
	if wave_table == null:
		return null
	return wave_table.boss


func build_spawn_plan(wave: int, cycle_mult: float) -> Array[EnemyData]:
	var plan: Array[EnemyData] = []
	var unlocked: Array[EnemyData] = get_unlocked_enemies(wave)
	if unlocked.is_empty():
		return plan
	var budget: int = get_wave_budget(wave, cycle_mult)
	var guard: int = 0
	while budget > 0 and guard < 1000:
		guard += 1
		var candidates: Array[EnemyData] = []
		for enemy in unlocked:
			if enemy.cost <= budget:
				candidates.append(enemy)
		if candidates.is_empty():
			break
		var pick: EnemyData = candidates[rng.randi_range(0, candidates.size() - 1)]
		plan.append(pick)
		budget -= maxi(pick.cost, 1)
	return plan


func begin_wave(wave: int, cycle_mult: float) -> Array[EnemyData]:
	current_wave = wave
	cycle_multiplier = cycle_mult
	return build_spawn_plan(wave, cycle_mult)


func get_rest_heal_percent() -> float:
	return wave_table.rest_heal_percent if wave_table != null else 0.0
