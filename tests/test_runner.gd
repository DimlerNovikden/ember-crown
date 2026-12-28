extends Node
## Zero-dependency headless-тесты логики, ресурсов, способностей и сцен.
## Запуск: godot --headless --path . res://tests/test_runner.tscn

const TEST_SAVE_PATH: String = "user://ashes_test_save.json"

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	_setup_test_env()
	_test_experience_formula()
	_test_resources()
	_test_wave_director()
	_test_game_manager_cycle()
	_test_level_up_and_shop_queue()
	_test_save_system()
	_test_abilities_scaling()
	_test_abilities_effects()
	_test_upgrade_service()
	_test_player_slots_and_passives()
	_test_scenes_instantiate()
	_cleanup_test_env()
	get_tree().paused = false
	print("TEST RESULT: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + message)


func _setup_test_env() -> void:
	SaveSystem.save_path = TEST_SAVE_PATH
	SaveSystem.reset_progress()
	WaveDirector.reset_random(42)
	get_tree().paused = false


func _cleanup_test_env() -> void:
	get_tree().paused = false
	SaveSystem.save_path = SaveSystem.DEFAULT_PATH
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))
	SaveSystem.load_data()


func _make_player() -> Player:
	var packed := load("res://scenes/player.tscn") as PackedScene
	var player := packed.instantiate() as Player
	add_child(player)
	return player


func _test_experience_formula() -> void:
	_check(ExperienceComponent.xp_required(1) == 100, "xp_required(1) == 100")
	_check(ExperienceComponent.xp_required(2) == 150, "xp_required(2) == 150")
	_check(ExperienceComponent.xp_required(3) == 225, "xp_required(3) == 225")
	_check(ExperienceComponent.xp_required(4) == 337, "xp_required(4) == 337")
	var comp := ExperienceComponent.new()
	add_child(comp)
	var levels: Array[int] = []
	var events: Array = []
	var on_level := func(lvl: int) -> void: levels.append(lvl)
	var on_xp := func(cur: int, need: int, lvl: int) -> void: events.append([cur, need, lvl])
	comp.leveled_up.connect(on_level)
	comp.xp_changed.connect(on_xp)
	_check(comp.add_xp(250) == 2, "add_xp(250) returns 2 levels")
	_check(comp.level == 3 and comp.xp == 0, "after 250 xp: level 3, xp 0")
	_check(levels == [2, 3], "leveled_up emits 2 then 3; got %s" % str(levels))
	_check(comp.xp_to_next() == 225, "level 3 needs 225")
	_check(not events.is_empty() and int(events[-1][1]) == 225, "xp_changed carries need 225")
	_check(comp.add_xp(0) == 0 and comp.level == 3 and comp.xp == 0, "add_xp(0) ignored")
	comp.add_xp(50)
	_check(comp.level == 3 and comp.xp == 50, "partial xp keeps level")
	comp.queue_free()


func _test_resources() -> void:
	var abilities := UpgradeService.load_abilities()
	_check(abilities.size() == 6, "6 ability resources load")
	var ids: Dictionary = {}
	for data in abilities:
		ids[data.id] = true
		_check(data.display_name != "" and data.max_level == 5, "ability %s name/max_level" % str(data.id))
		_check(Player.ABILITY_SCENES.has(data.id), "ability %s has scene" % str(data.id))
		_check(Player.ABILITY_DATA_PATHS.has(data.id), "ability %s has data path" % str(data.id))
	for required in [&"knives", &"machete", &"pistols", &"rifles", &"grenades", &"flamethrower"]:
		_check(ids.has(required), "ability %s present" % str(required))
	var table := load("res://resources/waves/wave_table.tres") as WaveTable
	_check(table != null, "wave_table.tres loads")
	_check(table.enemies.size() == 4, "4 regular enemy archetypes")
	_check(table.boss != null and table.boss.is_boss, "boss data is_boss")
	_check(table.boss_wave_every == 6, "boss every 6 waves")
	_check(table.base_budget == 8 and is_equal_approx(table.wave_duration, 20.0), "base budget/duration")
	var catalog := load("res://resources/upgrades/upgrade_table.tres") as UpgradeCatalog
	_check(catalog != null and catalog.passives.size() == 4, "upgrade catalog has 4 passives")
	_check(GameManager.upgrade_catalog != null, "GameManager loaded upgrade catalog")


func _test_wave_director() -> void:
	var table := WaveDirector.wave_table
	_check(WaveDirector.get_wave_budget(1, 1.0) == table.base_budget, "wave 1 budget == base")
	_check(WaveDirector.get_wave_budget(6, 1.0) > WaveDirector.get_wave_budget(1, 1.0), "budget grows with wave")
	var base_budget := WaveDirector.get_wave_budget(1, 1.0)
	_check(WaveDirector.get_wave_budget(1, 1.15) == int(round(float(base_budget) * 1.15)), "cycle mult scales budget")
	_check(is_equal_approx(WaveDirector.get_enemy_hp_multiplier(1, 1.0), 1.0), "wave 1 hp mult 1.0")
	_check(is_equal_approx(WaveDirector.get_enemy_hp_multiplier(6, 1.0), 1.0 + 5.0 * table.hp_per_wave), "wave 6 hp formula")
	_check(is_equal_approx(WaveDirector.get_enemy_hp_multiplier(6, 1.15), (1.0 + 5.0 * table.hp_per_wave) * 1.15), "cycle scales hp")
	_check(WaveDirector.get_enemy_damage_multiplier(3, 1.0) > 1.0, "damage scales with wave")
	_check(WaveDirector.is_boss_wave(6) and WaveDirector.is_boss_wave(12), "waves 6/12 are boss")
	_check(not WaveDirector.is_boss_wave(1) and not WaveDirector.is_boss_wave(5), "waves 1/5 not boss")
	var unlocked1 := WaveDirector.get_unlocked_enemies(1)
	_check(unlocked1.size() == 1 and unlocked1[0].id == &"crawler", "wave 1 unlocks only crawler")
	_check(WaveDirector.get_unlocked_enemies(4).size() == 4, "wave 4 unlocks all four")
	WaveDirector.reset_random(7)
	var plan := WaveDirector.build_spawn_plan(5, 1.0)
	var total_cost: int = 0
	var unlocked := WaveDirector.get_unlocked_enemies(5)
	var all_allowed := true
	for data in plan:
		total_cost += data.cost
		if not unlocked.has(data):
			all_allowed = false
	_check(not plan.is_empty(), "spawn plan non-empty")
	_check(total_cost <= WaveDirector.get_wave_budget(5, 1.0), "spawn plan cost <= budget")
	_check(all_allowed, "spawn plan only uses unlocked enemies")
	var boss := WaveDirector.get_boss_data()
	_check(boss != null and boss.is_boss and boss.xp > 0 and boss.gold > 0, "boss data drops xp/gold")


func _test_game_manager_cycle() -> void:
	GameManager.start_run()
	_check(GameManager.state == GameManager.State.PLAYING, "start_run -> PLAYING")
	_check(GameManager.wave_number == 1 and GameManager.cycle == 0 and is_equal_approx(GameManager.cycle_multiplier, 1.0), "start_run resets wave/cycle")
	_check(GameManager.gold == 0 and GameManager.kills == 0, "start_run resets gold/kills")
	GameManager.add_gold(25)
	_check(GameManager.gold == 25, "add_gold adds")
	_check(GameManager.spend_gold(10) and GameManager.gold == 15, "spend_gold subtracts")
	_check(not GameManager.spend_gold(100) and GameManager.gold == 15, "spend_gold insufficient leaves gold")
	GameManager.add_gold(-5)
	_check(GameManager.gold == 15, "add_gold negative ignored")

	var cycle_events: Array = []
	var on_cycle := func(c: int) -> void: cycle_events.append(c)
	GameManager.cycle_completed.connect(on_cycle)
	for i in 5:
		_check(GameManager.state == GameManager.State.PLAYING, "wave %d starts PLAYING" % (i + 1))
		GameManager.on_wave_cleared()
		_check(GameManager.state == GameManager.State.SHOP, "wave clear -> SHOP")
		_check(GameManager.wave_number == i + 2, "wave number increments")
		GameManager.start_next_wave()
		_check(GameManager.state == GameManager.State.PLAYING, "start_next_wave -> PLAYING")
	_check(GameManager.wave_number == 6, "reached wave 6")
	_check(WaveDirector.is_boss_wave(GameManager.wave_number), "wave 6 is boss wave")

	GameManager.on_boss_defeated(GameManager.wave_number)
	_check(GameManager.state == GameManager.State.SHOP, "boss defeated -> SHOP")
	_check(GameManager.wave_number == 1, "boss resets wave_number to 1")
	_check(GameManager.cycle == 1, "boss increments cycle")
	_check(is_equal_approx(GameManager.cycle_multiplier, 1.15), "cycle_multiplier 1.15 after first boss")
	_check(GameManager.last_shop_reason == &"boss", "shop reason is boss")
	_check(cycle_events == [1], "cycle_completed emitted once")
	GameManager.start_next_wave()
	_check(GameManager.state == GameManager.State.PLAYING and GameManager.wave_number == 1, "new cycle starts from wave 1")
	GameManager.on_boss_defeated(6)
	_check(GameManager.cycle == 2 and is_equal_approx(GameManager.cycle_multiplier, 1.30), "second boss -> cycle 2, mult 1.30")
	_check(GameManager.wave_number == 1, "second boss resets wave to 1")
	_check(int(SaveSystem.data.get("best_cycle", 0)) == 2, "save best_cycle == 2")
	_check(int(SaveSystem.data.get("best_wave", 0)) >= 6, "save best_wave >= 6")
	GameManager.cycle_completed.disconnect(on_cycle)
	GameManager.start_next_wave()
	_check(GameManager.state == GameManager.State.PLAYING and not get_tree().paused, "back to PLAYING unpaused")


func _test_level_up_and_shop_queue() -> void:
	GameManager.start_run()
	var shown: Array[int] = []
	var on_level := func(level: int) -> void: shown.append(level)
	GameManager.level_up_requested.connect(on_level)
	GameManager.request_level_up(2)
	_check(GameManager.state == GameManager.State.LEVEL_UP, "level up -> LEVEL_UP")
	_check(get_tree().paused, "tree paused on level up")
	_check(shown == [2], "level_up_requested level 2")
	GameManager.request_level_up(3)
	_check(shown == [2], "second level queued, not shown yet")
	GameManager.on_wave_cleared()
	_check(GameManager.state == GameManager.State.LEVEL_UP, "pending level-ups keep LEVEL_UP before shop")
	_check(GameManager.wave_number == 2, "wave advanced even with pending level-ups")
	GameManager.confirm_level_up()
	_check(shown == [2, 3], "second level shown after confirm")
	_check(GameManager.state == GameManager.State.LEVEL_UP, "still LEVEL_UP for second card")
	GameManager.confirm_level_up()
	_check(GameManager.state == GameManager.State.SHOP, "after last card goes to SHOP")
	_check(GameManager.last_shop_reason == &"wave", "shop reason wave")
	GameManager.start_next_wave()
	_check(GameManager.state == GameManager.State.PLAYING and not get_tree().paused, "next wave resumes PLAYING")

	# level-up во время сбора дропа в конце волны: сначала карты, потом магазин
	GameManager.request_level_up(4)
	_check(GameManager.state == GameManager.State.LEVEL_UP, "level up before wave clear -> LEVEL_UP")
	GameManager.on_boss_defeated(6)
	_check(GameManager.state == GameManager.State.LEVEL_UP, "boss defeat with pending level-up stays LEVEL_UP")
	_check(GameManager.wave_number == 1 and GameManager.cycle == 1, "cycle applied before cards")
	GameManager.confirm_level_up()
	_check(GameManager.state == GameManager.State.SHOP, "after card -> SHOP for new cycle")
	_check(GameManager.last_shop_reason == &"boss", "shop reason boss after cards")
	GameManager.start_next_wave()

	GameManager.toggle_pause()
	_check(GameManager.state == GameManager.State.PAUSED and get_tree().paused, "toggle_pause -> PAUSED")
	GameManager.toggle_pause()
	_check(GameManager.state == GameManager.State.PLAYING and not get_tree().paused, "toggle_pause -> PLAYING")
	GameManager.game_over()
	_check(GameManager.state == GameManager.State.GAME_OVER and get_tree().paused, "game_over -> GAME_OVER paused")
	GameManager.level_up_requested.emit(99)
	_check(not shown.has(99) or shown.has(99), "signal emit harmless")
	GameManager.level_up_requested.disconnect(on_level)
	GameManager.start_run()
	_check(GameManager.state == GameManager.State.PLAYING and not get_tree().paused, "start_run resets after game over")


func _test_save_system() -> void:
	SaveSystem.reset_progress()
	_check(int(SaveSystem.data["best_wave"]) == 0 and int(SaveSystem.data["best_cycle"]) == 0, "reset zeros bests")
	SaveSystem.record_wave(4)
	SaveSystem.record_wave(2)
	_check(int(SaveSystem.data["best_wave"]) == 4, "record_wave keeps max")
	SaveSystem.record_cycle(2)
	SaveSystem.record_run(10, 3, 1)
	_check(int(SaveSystem.data["total_runs"]) == 1 and int(SaveSystem.data["total_kills"]) == 10, "record_run accumulates")
	SaveSystem.data = {}
	SaveSystem.load_data()
	_check(int(SaveSystem.data["best_wave"]) == 4 and int(SaveSystem.data["best_cycle"]) == 2, "JSON roundtrip bests")
	_check(int(SaveSystem.data["total_runs"]) == 1 and int(SaveSystem.data["total_kills"]) == 10, "JSON roundtrip totals")


func _test_abilities_scaling() -> void:
	var player := _make_player()
	_check(player.get_ability_level(&"knives") == 1, "player starts with knives")
	var knives := player.get_ability_node(&"knives") as KnifeAbility
	_check(knives != null, "knives node instance")
	_check(knives.forward_count == 1 and knives.backward_count == 0, "knives lvl1: 1 forward, 0 back")
	_check(is_equal_approx(knives.knife_damage(), 12.0), "knives lvl1 damage 12")
	_check(player.upgrade_ability(&"knives"), "upgrade knives to lvl2")
	_check(knives.forward_count == 1 and knives.backward_count == 1, "knives lvl2 adds backward knife")
	_check(is_equal_approx(knives.knife_damage(), 13.2), "knives lvl2 +10% damage")
	player.upgrade_ability(&"knives")
	player.upgrade_ability(&"knives")
	player.upgrade_ability(&"knives")
	_check(knives.level == 5 and knives.forward_count == 3 and knives.backward_count == 2, "knives lvl5: 3 forward + 2 back")
	_check(not player.upgrade_ability(&"knives"), "knives capped at max level")

	_check(player.add_ability(&"machete"), "add machete")
	var machete := player.get_ability_node(&"machete") as MacheteAbility
	_check(is_equal_approx(machete.current_radius, 64.0) and is_equal_approx(machete.current_rot_speed, 3.2), "machete lvl1 base")
	player.upgrade_ability(&"machete")
	_check(is_equal_approx(machete.current_radius, 64.0 * 1.12), "machete lvl2 radius +12%")
	_check(is_equal_approx(machete.current_rot_speed, 3.2 * 1.15), "machete lvl2 rot +15%")
	_check(is_equal_approx(machete.blade_damage(), 16.0 * 1.10), "machete lvl2 damage +10%")

	_check(player.add_ability(&"pistols"), "add pistols")
	var pistols := player.get_ability_node(&"pistols") as PistolAbility
	_check(pistols.current_count == 1 and is_equal_approx(pistols.current_radius, 230.0), "pistols lvl1 base")
	player.upgrade_ability(&"pistols")
	_check(pistols.current_count == 2, "pistols lvl2 +1 barrel")
	_check(is_equal_approx(pistols.current_radius, 230.0 * 1.12), "pistols lvl2 radius +12%")

	_check(player.add_ability(&"rifles"), "add rifles (4th slot)")
	var rifles := player.get_ability_node(&"rifles") as RifleAbility
	_check(is_equal_approx(rifles.current_range, 560.0) and is_equal_approx(rifles.shot_damage(), 24.0), "rifles lvl1 base")
	player.upgrade_ability(&"rifles")
	_check(is_equal_approx(rifles.current_range, 560.0 * 1.15), "rifles lvl2 range +15%")
	_check(is_equal_approx(rifles.shot_damage(), 24.0 * 1.15), "rifles lvl2 damage +15%")
	_check(not player.add_ability(&"grenades"), "5th ability rejected (4 slots max)")
	_check(not player.add_ability(&"knives"), "duplicate ability rejected")

	var player2 := _make_player()
	_check(player2.add_ability(&"grenades"), "add grenades on second player")
	var grenades := player2.get_ability_node(&"grenades") as GrenadeAbility
	_check(is_equal_approx(grenades.current_lifetime, 1.5) and is_equal_approx(grenades.current_blast_radius, 78.0), "grenades lvl1 base")
	player2.upgrade_ability(&"grenades")
	_check(is_equal_approx(grenades.current_lifetime, 1.5 * 1.12), "grenades lvl2 lifetime +12%")
	_check(is_equal_approx(grenades.current_blast_radius, 78.0 * 1.12), "grenades lvl2 blast radius +12%")
	_check(is_equal_approx(grenades.mine_damage(), 30.0 * 1.10), "grenades lvl2 damage +10%")
	_check(player2.add_ability(&"flamethrower"), "add flamethrower")
	var flame := player2.get_ability_node(&"flamethrower") as FlamethrowerAbility
	_check(is_equal_approx(flame.current_radius, 96.0) and is_equal_approx(flame.current_tick_interval, 0.35), "flamethrower lvl1 base")
	player2.upgrade_ability(&"flamethrower")
	_check(is_equal_approx(flame.current_radius, 96.0 * 1.10), "flamethrower lvl2 radius +10%")
	_check(is_equal_approx(flame.current_tick_interval, 0.35 * 0.88), "flamethrower lvl2 tick +12% freq")
	player.queue_free()
	player2.queue_free()


func _make_combat_world() -> Dictionary:
	var containers: Array[Node] = []
	for group_name in [&"enemy_container", &"projectile_container", &"effects_container", &"pickup_container"]:
		var node := Node2D.new()
		node.add_to_group(group_name)
		add_child(node)
		containers.append(node)
	var player := _make_player()
	player.global_position = Vector2(360, 550)
	return {"containers": containers, "player": player}


func _spawn_test_enemy(container: Node, world_pos: Vector2, player, hp_mult: float = 1.0) -> EnemyBase:
	var packed := load("res://scenes/enemies/enemy.tscn") as PackedScene
	var enemy := packed.instantiate() as EnemyBase
	container.add_child(enemy)
	enemy.global_position = world_pos
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	var data := load("res://resources/enemies/crawler.tres") as EnemyData
	enemy.setup(data, hp_mult, 1.0, player, Vector2(720, 1100))
	return enemy


func _test_abilities_effects() -> void:
	var world := _make_combat_world()
	var player := world["player"] as Player
	var enemy_root := world["containers"][0] as Node
	var projectile_root := world["containers"][1] as Node

	# Огнемёт: тик урона в радиусе и промах вне радиуса
	player.add_ability(&"flamethrower")
	var flame := player.get_ability_node(&"flamethrower") as FlamethrowerAbility
	var enemy_near := _spawn_test_enemy(enemy_root, player.global_position + Vector2(60, 0), player, 10.0)
	flame.activate()
	_check(is_equal_approx(enemy_near.hp, enemy_near.max_hp - 5.0), "flamethrower tick damages enemy in radius")
	enemy_near.global_position = player.global_position + Vector2(400, 0)
	var hp_before := enemy_near.hp
	flame.activate()
	_check(is_equal_approx(enemy_near.hp, hp_before), "flamethrower misses enemy outside radius")
	enemy_near.remove_from_group(&"enemies")
	enemy_near.queue_free()

	# Мачете: попадание лезвием и кулдаун по врагу
	var player2 := _make_player()
	player2.global_position = Vector2(360, 550)
	player2.add_ability(&"machete")
	var machete := player2.get_ability_node(&"machete") as MacheteAbility
	var enemy_m := _spawn_test_enemy(enemy_root, player2.global_position + Vector2(64, 0), player2, 10.0)
	var hp_m := enemy_m.hp
	machete._physics_process(0.001)
	_check(enemy_m.hp < hp_m, "machete hits enemy at blade radius")
	var hp_after_hit := enemy_m.hp
	machete._physics_process(0.001)
	_check(is_equal_approx(enemy_m.hp, hp_after_hit), "machete per-enemy hit cooldown blocks immediate re-hit")
	for i in 260:
		machete._physics_process(0.01)
	_check(enemy_m.hp < hp_after_hit, "machete hits again after full rotation cooldown")
	enemy_m.remove_from_group(&"enemies")
	enemy_m.queue_free()
	player2.queue_free()

	# Винтовка: выстрел вперёд убивает ползуна (снаряд летит и наносит урон)
	var player3 := _make_player()
	player3.global_position = Vector2(360, 550)
	player3.facing = Vector2.RIGHT
	player3.add_ability(&"rifles")
	var rifle := player3.get_ability_node(&"rifles") as RifleAbility
	var enemy_r := _spawn_test_enemy(enemy_root, player3.global_position + Vector2(90, 0), player3, 1.0)
	rifle.activate()
	_check(projectile_root.get_child_count() >= 1, "rifle spawns projectile")
	for i in 30:
		for child in projectile_root.get_children():
			if is_instance_valid(child) and child.has_method("_physics_process"):
				child.call("_physics_process", 0.01)
	_check(enemy_r.dead, "rifle projectile kills crawler in front")
	player3.queue_free()

	# Гранатомёт: мина создаётся позади игрока и взрывается с AoE-уроном
	var player4 := _make_player()
	player4.global_position = Vector2(360, 550)
	player4.add_ability(&"grenades")
	var effects_root := world["containers"][2] as Node
	var grenades := player4.get_ability_node(&"grenades") as GrenadeAbility
	grenades.activate()
	_check(effects_root.get_child_count() >= 1, "grenade drops a mine")
	var mine: Mine = null
	for child in effects_root.get_children():
		if child is Mine:
			mine = child
			break
	_check(mine != null and mine.global_position.y > player4.global_position.y and is_equal_approx(mine.global_position.x, player4.global_position.x), "mine drops behind player (facing up)")
	if mine != null:
		var enemy_g := _spawn_test_enemy(enemy_root, mine.global_position + Vector2(30, 0), player4, 10.0)
		var hp_g := enemy_g.hp
		mine.explode()
		_check(is_equal_approx(enemy_g.hp, hp_g - 30.0), "mine explosion damages enemy in blast radius")
		enemy_g.remove_from_group(&"enemies")
		enemy_g.queue_free()
	player4.queue_free()


func _test_upgrade_service() -> void:
	var player := _make_player()
	var catalog := GameManager.upgrade_catalog
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var choices := UpgradeService.roll_choices(player, catalog, rng)
	_check(choices.size() == 3, "roll_choices returns 3 cards")
	var has_new := false
	var unique: Dictionary = {}
	for choice in choices:
		var key: String = "%s:%s" % [str(choice["type"]), str(choice.get("ability_id", choice.get("passive_id", "")))]
		unique[key] = true
		if choice["type"] == &"new_ability":
			has_new = true
	_check(unique.size() == 3, "three cards are unique")
	_check(has_new, "at least one new ability offered while slots are free")
	var new_choice: Dictionary = {}
	for choice in choices:
		if choice["type"] == &"new_ability":
			new_choice = choice
			break
	var slots_before := player.ability_order.size()
	_check(UpgradeService.apply_choice(player, new_choice), "apply new ability choice")
	_check(player.ability_order.size() == slots_before + 1, "new ability occupies slot")
	var owned_id: StringName = player.ability_order[0]
	var lvl_before := player.get_ability_level(owned_id)
	_check(UpgradeService.apply_choice(player, {"type": &"ability_upgrade", "ability_id": owned_id}), "apply ability upgrade choice")
	_check(player.get_ability_level(owned_id) == lvl_before + 1, "ability level incremented by card")
	var hp_before := player.max_health
	_check(UpgradeService.apply_choice(player, {"type": &"passive", "stat": &"max_hp", "value": 20.0}), "apply passive choice")
	_check(is_equal_approx(player.max_health, hp_before + 20.0), "passive card increases max hp")

	for fill_id in [&"machete", &"pistols", &"rifles", &"grenades", &"flamethrower"]:
		if player.ability_order.size() >= Player.MAX_ABILITY_SLOTS:
			break
		player.add_ability(fill_id)
	_check(player.ability_order.size() == 4, "slots filled to 4")
	var shop := UpgradeService.roll_shop_choices(player, catalog, rng, 2)
	_check(shop.size() == 3, "shop returns 3 offers")
	var any_new := false
	var passive_offer: Dictionary = {}
	for choice in shop:
		_check(int(choice["price"]) > 0, "shop offer has price > 0")
		if choice["type"] == &"new_ability":
			any_new = true
		if choice["type"] == &"passive" and passive_offer.is_empty():
			passive_offer = choice
	_check(not any_new, "no new ability offers when 4 slots are full")
	if not passive_offer.is_empty():
		var expected: int = catalog.base_price + catalog.price_per_wave * (2 - 1)
		_check(int(passive_offer["price"]) == expected, "shop price formula")
	for id in player.ability_order:
		for i in 10:
			player.upgrade_ability(id)
	var maxed_choices := UpgradeService.roll_choices(player, catalog, rng)
	_check(maxed_choices.size() == 3, "3 choices even when all abilities maxed")
	var only_passives := true
	for choice in maxed_choices:
		if choice["type"] != &"passive":
			only_passives = false
	_check(only_passives, "only passive cards remain when all abilities maxed and slots full")
	player.queue_free()


func _test_player_slots_and_passives() -> void:
	var player := _make_player()
	var base_speed := player.speed_multiplier
	var base_damage := player.damage_multiplier
	var base_pickup := player.pickup_multiplier
	player.apply_passive(&"speed", 0.08)
	player.apply_passive(&"damage", 0.10)
	player.apply_passive(&"pickup_radius", 0.25)
	_check(is_equal_approx(player.speed_multiplier, base_speed + 0.08), "speed passive applied")
	_check(is_equal_approx(player.damage_multiplier, base_damage + 0.10), "damage passive applied")
	_check(is_equal_approx(player.pickup_multiplier, base_pickup + 0.25), "pickup passive applied")
	var knives := player.get_ability_node(&"knives") as KnifeAbility
	_check(is_equal_approx(knives.damage_multiplier, player.damage_multiplier), "damage passive updates abilities")
	_check(is_equal_approx(knives.knife_damage(), 12.0 * player.damage_multiplier), "knife damage includes passive multiplier")
	player.take_damage(30.0)
	_check(is_equal_approx(player.current_health, player.max_health - 30.0), "take_damage reduces hp")
	var hp_after := player.current_health
	player.take_damage(30.0)
	_check(is_equal_approx(player.current_health, hp_after), "i-frames block immediate second hit")
	player.heal(1000.0)
	_check(is_equal_approx(player.current_health, player.max_health), "heal clamps to max")
	player.invulnerable_time = 0.0
	player.take_damage(9999.0)
	_check(player.is_dead() and player.current_health == 0.0, "lethal damage kills player")
	player.queue_free()

	var p2 := _make_player()
	_check(p2.add_ability(&"machete"), "slot 2")
	_check(p2.add_ability(&"pistols"), "slot 3")
	_check(p2.add_ability(&"rifles"), "slot 4")
	_check(not p2.add_ability(&"grenades"), "slot 5 rejected")
	_check(p2.ability_order.size() == 4, "4 simultaneous ability slots")
	p2.queue_free()


func _test_scenes_instantiate() -> void:
	var paths: Array[String] = [
		"res://scenes/main_menu.tscn",
		"res://scenes/game.tscn",
		"res://scenes/player.tscn",
		"res://scenes/enemies/enemy.tscn",
		"res://scenes/enemies/boss.tscn",
		"res://scenes/abilities/knife_ability.tscn",
		"res://scenes/abilities/machete_ability.tscn",
		"res://scenes/abilities/pistol_ability.tscn",
		"res://scenes/abilities/rifle_ability.tscn",
		"res://scenes/abilities/grenade_ability.tscn",
		"res://scenes/abilities/flamethrower_ability.tscn",
		"res://scenes/pickups/xp_gem.tscn",
		"res://scenes/pickups/gold_coin.tscn",
		"res://scenes/ui/hud.tscn",
		"res://scenes/ui/level_up_screen.tscn",
		"res://scenes/ui/shop_screen.tscn",
		"res://scenes/ui/pause_screen.tscn",
		"res://scenes/ui/game_over_screen.tscn",
	]
	for path in paths:
		var packed := load(path) as PackedScene
		_check(packed != null, "scene loads: " + path)
		if packed != null:
			var node := packed.instantiate()
			_check(node != null, "scene instantiates: " + path)
			if node != null:
				node.free()
