# Пепел короны — arena-survival roguelite: план реализации

> **For agentic workers:** выполняем inline (фоновые субагенты запрещены глобальным AGENTS.md). Чекбоксы ведём в этом файле.

**Goal:** Новый проект Godot 4.4 в `проекты/EmberCrown` по ТЗ: top-down arena-survival, 4 автоспособности, волны с бюджетом очков, босс на каждой 6-й волне и усложняющийся цикл.

**Architecture:** данные в `.tres` (`AbilityData`, `EnemyData`, `WaveTable`, `UpgradeCatalog`); автозагрузки `SaveSystem`, `WaveDirector`, `GameManager`; сцена `game.tscn` с `Player`, `WaveManager`, контейнерами и `HUD`; способности — `AbilityBase`-сцены; логика волн и прокачки тестируется headless.

**Tech Stack:** Godot 4.4 stable, GDScript, GL Compatibility, Android export (arm64-v8a), zero-dependency test scene.

## Global Constraints

- Формула XP: `xp_to_next = int(100 * pow(1.5, level - 1))`.
- 4 одновременных слота способностей; 6 типов способностей; поведение и улучшения — по ТЗ.
- Каждая 6-я волна — босс; после его смерти `wave_number = 1`, `cycle_multiplier` растёт на 15% (`1 + 0.15 * cycle`).
- Баланс — только в `.tres`, не в коде.
- Android: пакет `com.embercrown.prototype`, debug APK, установка и запуск через ADB.
- Без фоновых процессов.

## Review Focus

- Игрок умирает во время level-up/shop — оверлеи не должны оставлять игру в pauseable-ловушке.
- Убийство босса при одновременно накопленном level-up: сначала выбор карт, затем магазин, затем волна 1 нового цикла.
- Пустой пул карт (все способности максимальны) — пассивки всегда дают 3 варианта.
- Очистка enemies/projectiles/effects между волнами — без утечек и «застрявших» мин.
- Недостаточно золота в магазине — покупка не проходит, золото не уходит в минус.

---

### Task 1: Каркас проекта и ресурсы данных

**Files:** `project.godot`, `icon.svg`, `export_presets.cfg`, `scripts/ability_data.gd`, `scripts/enemy_data.gd`, `scripts/wave_table.gd`, `scripts/upgrade_data.gd`, `scripts/upgrade_catalog.gd`, `resources/**/*.tres`.

- [x] Создать project.godot (автозагрузки, 360×640, портрет, GL Compatibility).
- [x] Создать ресурсные классы и `.tres`: 6 способностей, 5 врагов (включая босса), `wave_table.tres`, `upgrade_table.tres`.
- [x] Проверить загрузку ресурсов headless-тестом.

### Task 2: Автозагрузки и чистая логика

**Files:** `autoload/SaveSystem.gd`, `autoload/WaveDirector.gd`, `autoload/GameManager.gd`, `scripts/experience_component.gd`, `scripts/upgrade_service.gd`.

- [x] SaveSystem: JSON `user://ashes_save.json`, рекорды, сброс.
- [x] WaveDirector: бюджет волны, масштабирование HP/урона, разблокировка врагов, план спавна, определение босс-волны.
- [x] GameManager: состояния, золото, волна/цикл, очередь level-up → shop, пауза, game over, InputMap.
- [x] ExperienceComponent и UpgradeService (3 карты, цены, применение).
- [x] Тесты: формулы, бюджеты, цикл боссов, очередь level-up, покупки, save/load.

### Task 3: Игровые сущности и способности

**Files:** `scripts/player.gd`, `scripts/enemy_base.gd`, `scripts/boss_enemy.gd`, `scripts/projectile.gd`, `scripts/mine.gd`, `scripts/explosion.gd`, `scripts/pickup.gd`, `scripts/abilities/*.gd`, `scenes/abilities/*.tscn`, `scenes/enemies/*.tscn`, `scenes/pickups/*.tscn`, `scenes/player.tscn`.

- [x] Player: движение (клавиатура + свайп), HP, i-frames, 4 слота, улучшения, пассивки, авто-пилот для debug QA.
- [x] EnemyBase/BossEnemy: преследование, контактный урон, урон/смерть, дроп XP/золота.
- [x] 6 способностей с поведением и масштабированием от уровня; проджектайлы, мины, взрывы, пламя.
- [x] Тесты: масштабирование способностей, лимит слотов, урон врагу, пассивки.

### Task 4: Волны и игровая сцена

**Files:** `scripts/wave_manager.gd`, `scripts/game.gd`, `scripts/arena.gd`, `scenes/game.tscn`, `scenes/main_menu.tscn`, `scripts/ui/main_menu.gd`.

- [x] WaveManager: план спавна по бюджету, таймер, босс на 6-й волне, очистка сущностей, сбор пикапов, отдых 15% HP.
- [x] Game: камера, привязка HUD, level-up → GameManager, смерть → game over.
- [x] Меню: заголовок, рекорды, старт.

### Task 5: UI

**Files:** `scripts/ui/*.gd`, `scenes/ui/*.tscn`.

- [x] HUD: HP, XP/уровень, волна/цикл, таймер/БОСС, золото, 4 иконки способностей, джойстик, пауза, debug AUTO.
- [x] LevelUpScreen: 3 карточки, пауза, применение.
- [x] ShopScreen: 3 оффера за золото, «В бой».
- [x] PauseScreen, GameOverScreen (статистика, рестарт, меню).
- [x] UI smoke headless.

### Task 6: Сборка, устройство, QA

**Files:** `tools/build_android_debug.ps1`, `tests/test_runner.gd`, `tests/test_runner.tscn`, `docs/qa_report.md`, `README.md`.

- [x] Headless: `--import`, TestRunner (все проверки), boot main_menu и game scene.
- [x] Экспорт debug APK, установка на устройство `942cda1c0221`, запуск, logcat.
- [x] Проверка полного цикла на устройстве (AUTO в debug): волны → босс на 6-й → сброс на волну 1 с циклом 2, чистый logcat.
- [x] Скриншоты/логи, итоговый отчёт.
