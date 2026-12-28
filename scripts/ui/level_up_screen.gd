class_name LevelUpScreen
extends OverlayBase
## Экран выбора улучшения: 3 карточки, игра на паузе.

var _player
var _title: Label
var _subtitle: Label
var _cards_box: VBoxContainer
var _choices: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _active: bool = false


func _ready() -> void:
	super._ready()
	_rng.randomize()
	var vbox := build_vbox()
	_title = UIStyle.make_label("Уровень!", 28, UIStyle.COL_ACCENT)
	vbox.add_child(_title)
	_subtitle = UIStyle.make_label("Выбери одно улучшение", 13, UIStyle.COL_MUTED)
	vbox.add_child(_subtitle)
	_cards_box = VBoxContainer.new()
	_cards_box.add_theme_constant_override("separation", 8)
	vbox.add_child(_cards_box)


func bind(player) -> void:
	_player = player


func open(level: int) -> void:
	_active = true
	visible = true
	_title.text = "Уровень %d" % level
	_subtitle.text = "Выбери одно улучшение"
	_clear_cards()
	_choices = UpgradeService.roll_choices(_player, GameManager.upgrade_catalog, _rng)
	for choice in _choices:
		var card: Dictionary = UIStyle.make_offer_card(
			str(choice["title"]), str(choice["category"]), str(choice["description"]),
			choice["color"], "Выбрать", _on_choice_pressed.bind(choice), 88.0
		)
		card["price_label"].text = "Бесплатно"
		_cards_box.add_child(card["panel"])
	if GameManager.autopilot:
		_autopick()


func _autopick() -> void:
	await get_tree().create_timer(0.25, true, false, true).timeout
	if not visible or not _active or _choices.is_empty():
		return
	# debug QA: приоритет новым способностям, затем улучшениям, затем пассивкам
	var chosen: Dictionary = _choices[0]
	for preferred in [&"new_ability", &"ability_upgrade", &"passive"]:
		var found: bool = false
		for choice in _choices:
			if choice["type"] == preferred:
				chosen = choice
				found = true
				break
		if found:
			break
	print("[Ashes] autopick %s: %s" % [str(chosen["category"]), str(chosen["title"])])
	_on_choice_pressed(chosen)


func _on_choice_pressed(choice: Dictionary) -> void:
	if not _active:
		return
	_active = false
	UpgradeService.apply_choice(_player, choice)
	GameManager.confirm_level_up()


func _clear_cards() -> void:
	for child in _cards_box.get_children():
		_cards_box.remove_child(child)
		child.queue_free()


func close() -> void:
	_active = false
	visible = false
