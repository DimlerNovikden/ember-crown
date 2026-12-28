# Пепел короны

2D arena-survival roguelite на **Godot 4.4** (GDScript, GL Compatibility, портрет 360×640). Бесконечный режим: волны врагов с бюджетом очков, 4 одновременные автоматические способности, босс на каждой 6-й волне и усложняющийся цикл после его убийства.

## Геймплей

- **Управление:** свайп/перетаскивание пальцем (плавающий джойстик) или WASD/стрелки на ПК. Атака — автоматическая.
- **Волны:** 1–5 обычные (20 с, спавн по бюджету очков), 6-я — босс «Король пепла». После победы над боссом номер волны сбрасывается на 1, а `cycle_multiplier` растёт на 15% (`1 + 0.15 * cycle`): больше HP, урона и бюджета врагов.
- **Опыт:** `xp_to_next = int(100 * pow(1.5, level - 1))`. Level-up ставит игру на паузу и предлагает 3 карты: новая способность / улучшение способности / пассивка.
- **Золото и привал:** между волнами открывается магазин из 3 офферов за золото; после привала — «В бой!». Отдых лечит 15% максимального HP.
- **Смерть:** экран статистики с рестартом и выходом в меню; рекорды сохраняются в `user://ashes_save.json`.

### Способности (6 типов, 4 слота одновременно)

| Способность | Поведение | Улучшения за уровень |
|---|---|---|
| Метательные ножи | Летят вперёд; со 2-го уровня — также назад | +1 нож, +10% урона |
| Мачете | Вращается вокруг игрока, рубит при касании | +12% радиус, +15% скорость вращения, +10% урон |
| Пистолеты | Стреляют в случайных врагов в радиусе | +1 ствол, +12% радиус, +10% урон |
| Винтовки | Прицельный выстрел вперёд, дальше пистолетов | +15% дальность, +15% урон |
| Гранатомёты | Оставляют мину позади, взрыв через время | +12% время жизни, +12% радиус взрыва, +10% урон |
| Огнемёты | Периодический AoE-урон вокруг игрока | +10% радиус, +12% частота тиков |

Весь баланс — в `.tres`-ресурсах: `resources/abilities/`, `resources/enemies/`, `resources/waves/wave_table.tres`, `resources/upgrades/`.

## Структура

```text
res://
├── autoload/            SaveSystem.gd, WaveDirector.gd, GameManager.gd
├── scenes/              main_menu.tscn, game.tscn, player.tscn
│   ├── enemies/         enemy.tscn, boss.tscn
│   ├── abilities/       6 сцен способностей
│   ├── pickups/         xp_gem.tscn, gold_coin.tscn
│   └── ui/              hud.tscn, level_up_screen.tscn, shop_screen.tscn, pause_screen.tscn, game_over_screen.tscn
├── scripts/             player.gd, enemy_base.gd, boss_enemy.gd, wave_manager.gd, ability_base.gd,
│                        experience_component.gd, upgrade_service.gd, projectile.gd, mine.gd, pickup.gd, ...
│   ├── abilities/       knife/machete/pistol/rifle/grenade/flamethrower
│   └── ui/              hud.gd, ui_style.gd, overlay_base.gd, экраны, джойстик, слоты
├── resources/           abilities/*.tres, enemies/*.tres, waves/wave_table.tres, upgrades/*.tres
├── tests/               test_runner.tscn (юнит-тесты), autoplay_runner.tscn (интеграция полного цикла)
├── tools/               build_android_debug.ps1
└── docs/                план, QA-отчёт, скриншоты
```

## Запуск и тесты

```powershell
$godot = "$env:LOCALAPPDATA\Temp\opencode\godot\Godot_v4.4-stable_win64_console.exe"
$proj  = "C:\path\to\EmberCrown"

# 236 проверок логики, ресурсов, способностей, сцен
& $godot --headless --path $proj res://tests/test_runner.tscn

# Интеграция: реальная game.tscn + автопилот + ускоренная копия таблицы волн (волны → босс → цикл 2)
& $godot --headless --path $proj --quit-after 3600 res://tests/autoplay_runner.tscn
```

## Android

```powershell
# Сборка debug APK (и установка/запуск с -Install)
.\tools\build_android_debug.ps1 -Install

# Вручную
& $godot --headless --path $proj --export-debug "Android" "$proj\build\ashes-crown-debug.apk"
adb install -r "$proj\build\ashes-crown-debug.apk"
adb shell am start -W -n com.embercrown.prototype/com.godot.game.GodotApp
adb logcat -s godot:V

# Автопрогон полного цикла на устройстве: tap Play → tap AUTO (debug-only кнопка)
```

- Пакет: `com.embercrown.prototype`, версия 1.0.0 (code 2), только `arm64-v8a`, разрешений нет (включая INTERNET).
- В debug-сборке в HUD есть кнопка **AUTO** (только при `OS.is_debug_build()`): автопилот движения/прицеливания, автовыбор карт и автопокупка в магазине для QA полного цикла. В release-сборке кнопка отсутствует.
- Подробности приёмки на устройстве — в [`docs/qa_report.md`](docs/qa_report.md).
