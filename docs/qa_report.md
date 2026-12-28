# QA-отчёт: «Пепел короны» (arena-survival roguelite)

Дата: 2026-12-28. Устройство: `942cda1c0221` — Xiaomi M2010J19CG (Redmi 9T), Android 12, 1080×2340.

## Сборка и установка

| Параметр | Значение |
|---|---|
| APK | `build/ashes-crown-debug.apk` (25.94 МБ) |
| SHA-256 | `C711E85B24C66F25A79C9AE7FF46A3EBF81A13673CD8884850D2004F5D2D9919` |
| Пакет | `com.embercrown.prototype`, versionName `1.0.0`, versionCode `2` |
| Архитектура | `arm64-v8a`, minSdk 21, targetSdk 34, разрешений нет |
| Установка | `adb install -r` → `Success`; холодный запуск `TotalTime: 5701 ms` |
| Лог устройства | `docs/device_logcat.txt` (сессия после переустановки, PID 17961) |

Команда пересборки: `tools/build_android_debug.ps1 -Install`.

## Автотесты (хост, Godot 4.4 headless)

| Прогон | Команда | Результат |
|---|---|---|
| Юнит/логика/ресурсы/сцены | `godot --headless --path . res://tests/test_runner.tscn` | **236 passed / 0 failed** |
| Интеграция полного цикла (реальная `game.tscn`, автопилот, ускоренная копия таблицы волн) | `godot --headless --path . --quit-after 3600 res://tests/autoplay_runner.tscn` | **ok=true**, `cycle_completed=1`, `boss_seen=true`, `wave=1`, `mult=1.15`, 22.0 с; без ошибок и утечек ObjectDB |
| Загрузка меню | `godot --headless --path . --quit-after 60` | exit 0, без ошибок |

Юнит-тестами покрыты: формула XP `int(100 * pow(1.5, level-1))`, загрузка всех `.tres`, бюджет волн/масштабирование HP и урона/разблокировка архетипов/босс-волны, цикл босса (`1.15`, `1.30`, сброс волны на 1), очередь level-up → магазин (включая убийство босса при накопленном level-up), покупки/недостаток золота, save/load JSON, масштабирование всех 6 способностей, урон огнемёта/мачете/винтовки/мины, 4 слота, пассивки, генерация 3 карт (включая «все способности максимальны»), загрузка/инстанцирование всех сцен.

## Чек-лист приёмки на устройстве

| Пункт | Статус | Доказательство |
|---|---|---|
| Игра запускается без немедленного краша | ✅ | `am start -W` → `Status: ok`, PID 17961; `docs/screenshots/01_menu_device.png` |
| Игрок двигается свайпом, враги появляются волнами, урон и смерть работают | ✅ | Свайп вправо: `03_swipe_before_device.png` → `04_swipe_after_device.png` (герой/камера сместились, нож летит вправо). При бездействии: `[Ashes] game_over wave=1 cycle=1 kills=0 time=15.4`; экран смерти `09_game_over_device.png` |
| Опыт падает с врагов, level-up открывает выбор из 3 карт | ✅ | В логе: `level_up queued level=2..6`, `autopick Новая способность: Винтовки/Мачете/Огнемёты`; HUD `Ур. 6` на `06_cycle2_wave2_device.png`. Автопилот выбирает карту из 3 (приоритет: новая способность → улучшение → пассивка) |
| 4 способности активны одновременно и визуально различимы | ✅ | `06_cycle2_wave2_device.png`: слоты «Ножи Ур.3», «Винтовки Ур.1», «Мачете Ур.2», «Огнемёты Ур.2»; на арене видны кольцо пламени, вращающееся мачете, ножи/снаряды. В логах волны 1–5: 4 слота заполнены (`autopick` 4 способностей) |
| На 6-й волне появляется босс; после его убийства номер волны сбрасывается, сложность цикла растёт | ✅ | `docs/device_logcat.txt`: `12:17:30 [Ashes] wave_started wave=6 cycle=1 boss=true` → `12:18:02 [Ashes] wave_finished wave=6 boss=true` → `boss_defeated -> wave=1 cycle=2 mult=1.15` → `12:18:03 wave_started wave=1 cycle=2` → далее `Волна 2 · Цикл 2`. Бой с боссом: `05_boss_wave6_device.png`; HUD цикла 2: `06_cycle2_wave2_device.png` |
| `adb logcat` без критических ошибок GDScript | ✅ | После переустановки и `logcat -c`: ни одной строки `E/W godot`, `SCRIPT ERROR`, `AndroidRuntime:E`. Ранее возникавшая ошибка `can_process` при смене сцены устранена отложенным `change_scene_to_file`/`reload_current_scene` |
| Нет утечек нод/памяти при переходе между волнами | ✅ (косвенно) | Интеграционный headless-прогон завершился без `ObjectDB instances leaked at exit`; `WaveManager._finish_wave` очищает врагов, снаряды, эффекты и собирает пикапы; между волнами 1→2→…→6→цикл 2→волна 3 на устройстве процесс стабилен (PID не менялся, крашей/ANR нет). Remote-монитор Godot к устройству не подключался |
| Пауза, возврат в меню, сохранение рекордов | ✅ | `07_pause_device.png`; после «В меню» — `08_menu_record_device.png`: «Пройдено циклов: 1», «Лучшая волна: 6» (JSON `user://ashes_save.json`) |

## Найденные и исправленные при отладке дефекты

1. **`ERROR: Condition "!is_inside_tree()" ... can_process`** при переходе меню → игра и при рестарте: смена сцены вызывалась прямо в обработчике нажатия кнопки. Исправлено: `call_deferred("change_scene_to_file", ...)` / `call_deferred("reload_current_scene")` в `main_menu.gd`, `game_over_screen.gd`, `GameManager.go_to_menu()`. После пересборки ошибка в logcat отсутствует.
2. **Перекрытие XP-бара и кнопки паузы** в HUD: ширина XP-бара уменьшена до 280 px (по ширине полосы HP).

## Скриншоты устройства (`docs/screenshots/`)

- `01_menu_device.png` — главное меню
- `02_game_start_device.png` — старт забега, HUD, 1 способность, враги
- `03_swipe_before_device.png`, `04_swipe_after_device.png` — движение свайпом
- `05_boss_wave6_device.png` — 6-я волна, босс «Король пепла», 4 способности
- `06_cycle2_wave2_device.png` — «Волна 2 · Цикл 2», уровень 6, 4 способности
- `07_pause_device.png` — пауза
- `08_menu_record_device.png` — меню с сохранённым рекордом
- `09_game_over_device.png` — экран смерти

## Ограничения

- `godot-editor-mcp` и аддон Godot MCP не подключались: в окружении нет живого редактора с MCP-сервером; инспекция и проверка выполнялись через headless-Godot и ADB.
- Release APK/AAB не собирались (в ТЗ этой сессии — debug APK).
- Remote-монитор утечек Godot на устройстве не подключался; отсутствие утечек подтверждено headless-интеграцией и стабильностью процесса.
- На соотношении 19.5:9 (1080×2340) при `stretch/aspect=keep` сверху/снизу остаются чёрные поля (игровое поле 9:16).
