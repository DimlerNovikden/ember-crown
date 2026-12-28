class_name UpgradeService
extends RefCounted
## Генерация карточек level-up/магазина и применение выбора.

const ABILITY_DATA_PATHS: Array[String] = [
	"res://resources/abilities/knives.tres",
	"res://resources/abilities/machete.tres",
	"res://resources/abilities/pistols.tres",
	"res://resources/abilities/rifles.tres",
	"res://resources/abilities/grenades.tres",
	"res://resources/abilities/flamethrower.tres",
]

const UPGRADE_TEXTS: Dictionary = {
	&"knives": "Ножи: +1 нож, +10% урона.",
	&"machete": "Мачете: +12% радиус, +15% скорость вращения, +10% урона.",
	&"pistols": "Пистолеты: +1 ствол, +12% радиус, +10% урона.",
	&"rifles": "Винтовки: +15% дальность, +15% урон.",
	&"grenades": "Гранатомёты: +12% время жизни мин, +12% радиус взрыва, +10% урон.",
	&"flamethrower": "Огнемёты: +10% радиус, +12% частота тиков.",
}


static func load_abilities() -> Array[AbilityData]:
	var result: Array[AbilityData] = []
	for path in ABILITY_DATA_PATHS:
		var data := load(path) as AbilityData
		if data != null:
			result.append(data)
	return result


static func find_ability(abilities: Array[AbilityData], id: StringName) -> AbilityData:
	for data in abilities:
		if data.id == id:
			return data
	return null


static func upgrade_description(ability_id: StringName, next_level: int) -> String:
	var base: String = str(UPGRADE_TEXTS.get(ability_id, "Улучшение способности."))
	if ability_id == &"knives" and next_level == 2:
		base += " Появляется бросок назад!"
	return base


static func _shuffle(list: Array, rng: RandomNumberGenerator) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Variant = list[i]
		list[i] = list[j]
		list[j] = tmp


static func roll_choices(player, catalog: UpgradeCatalog, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	var abilities: Array[AbilityData] = load_abilities()
	var owned: Dictionary = player.ability_levels

	if owned.size() < player.MAX_ABILITY_SLOTS:
		for data in abilities:
			if not owned.has(data.id):
				pool.append({
					"type": &"new_ability",
					"ability_id": data.id,
					"title": data.display_name,
					"category": "Новая способность",
					"description": data.description,
					"color": data.color,
					"price": 0,
				})

	for id in player.ability_order:
		var lvl: int = int(owned.get(id, 1))
		var data: AbilityData = find_ability(abilities, id)
		if data != null and lvl < data.max_level:
			pool.append({
				"type": &"ability_upgrade",
				"ability_id": id,
				"title": data.display_name,
				"category": "Улучшение · ур. %d → %d" % [lvl, lvl + 1],
				"description": upgrade_description(id, lvl + 1),
				"color": data.color,
				"price": 0,
			})

	if catalog != null:
		for entry in catalog.passives:
			var passive := entry as UpgradeData
			if passive == null:
				continue
			pool.append({
				"type": &"passive",
				"passive_id": passive.id,
				"title": passive.title,
				"category": "Пассивное умение",
				"description": passive.description,
				"color": passive.color,
				"stat": passive.stat,
				"value": passive.value,
				"price": 0,
			})

	_shuffle(pool, rng)
	var picked: Array[Dictionary] = []
	for i in mini(3, pool.size()):
		picked.append(pool[i])

	if owned.size() < player.MAX_ABILITY_SLOTS:
		var has_new: bool = false
		for choice in picked:
			if choice["type"] == &"new_ability":
				has_new = true
				break
		if not has_new:
			for i in range(3, pool.size()):
				if pool[i]["type"] == &"new_ability":
					if picked.is_empty():
						picked.append(pool[i])
					else:
						picked[picked.size() - 1] = pool[i]
					break
	return picked


static func price_choice(choice: Dictionary, catalog: UpgradeCatalog, wave_number: int) -> int:
	var base: int = catalog.base_price + catalog.price_per_wave * maxi(wave_number - 1, 0)
	if choice.get("type", &"") == &"new_ability":
		base += catalog.ability_price_bonus
	return base


static func roll_shop_choices(player, catalog: UpgradeCatalog, rng: RandomNumberGenerator, wave_number: int) -> Array[Dictionary]:
	var choices: Array[Dictionary] = roll_choices(player, catalog, rng)
	for choice in choices:
		choice["price"] = price_choice(choice, catalog, wave_number)
	return choices


static func apply_choice(player, choice: Dictionary) -> bool:
	match choice.get("type", &""):
		&"new_ability":
			return player.add_ability(choice.get("ability_id", &""))
		&"ability_upgrade":
			return player.upgrade_ability(choice.get("ability_id", &""))
		&"passive":
			player.apply_passive(choice.get("stat", &""), float(choice.get("value", 0.0)))
			return true
	return false
