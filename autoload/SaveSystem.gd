extends Node
## Локальное сохранение рекордов в JSON (user://ashes_save.json).

const DEFAULT_PATH: String = "user://ashes_save.json"

var save_path: String = DEFAULT_PATH
var data: Dictionary = {}


func _ready() -> void:
	load_data()


func _defaults() -> Dictionary:
	return {
		"best_wave": 0,
		"best_cycle": 0,
		"total_kills": 0,
		"total_runs": 0,
	}


func load_data() -> void:
	data = _defaults()
	if not FileAccess.file_exists(save_path):
		return
	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		for key in data.keys():
			if parsed.has(key):
				data[key] = int(parsed[key])


func save_data() -> void:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_warning("SaveSystem: cannot write %s" % save_path)
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()


func record_wave(wave: int) -> void:
	if wave > int(data.get("best_wave", 0)):
		data["best_wave"] = wave
		save_data()


func record_cycle(cycle: int) -> void:
	if cycle > int(data.get("best_cycle", 0)):
		data["best_cycle"] = cycle
		save_data()


func record_run(kills: int, wave: int, cycle: int) -> void:
	data["total_runs"] = int(data.get("total_runs", 0)) + 1
	data["total_kills"] = int(data.get("total_kills", 0)) + maxi(kills, 0)
	data["best_wave"] = maxi(int(data.get("best_wave", 0)), wave)
	data["best_cycle"] = maxi(int(data.get("best_cycle", 0)), cycle)
	save_data()


func reset_progress() -> void:
	data = _defaults()
	save_data()
