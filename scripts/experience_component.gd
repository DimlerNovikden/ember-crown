class_name ExperienceComponent
extends Node
## XP и уровень. Формула: xp_to_next = int(100 * pow(1.5, level - 1)).

signal xp_changed(current_xp: int, xp_to_next: int, level: int)
signal leveled_up(new_level: int)

var level: int = 1
var xp: int = 0


static func xp_required(for_level: int) -> int:
	return int(100.0 * pow(1.5, float(for_level - 1)))


func xp_to_next() -> int:
	return xp_required(level)


func add_xp(amount: int) -> int:
	if amount <= 0:
		return 0
	xp += amount
	var gained: int = 0
	while xp >= xp_to_next():
		xp -= xp_to_next()
		level += 1
		gained += 1
	xp_changed.emit(xp, xp_to_next(), level)
	for i in gained:
		leveled_up.emit(level - gained + 1 + i)
	return gained


func reset() -> void:
	level = 1
	xp = 0
	xp_changed.emit(xp, xp_to_next(), level)
