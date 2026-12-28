class_name ShopScreen
extends OverlayBase
## Привал между волнами: 3 оффера за золото и кнопка «В бой!».

var _player
var _title: Label
var _subtitle: Label
var _gold_label: Label
var _cards_box: VBoxContainer
var _offers: Array[Dictionary] = []
var _bought: Array[bool] = []
var _buttons: Array[Button] = []
var _rng := RandomNumberGenerator.new()
var _open_generation: int = 0


func _ready() -> void:
	super._ready()
	_rng.randomize()
	var vbox := build_vbox()
	_title = UIStyle.make_label("Привал", 26, UIStyle.COL_ACCENT)
	vbox.add_child(_title)
	_subtitle = UIStyle.make_label("", 13, UIStyle.COL_MUTED)
	vbox.add_child(_subtitle)
	_gold_label = UIStyle.make_label("Золото: 0", 14, UIStyle.COL_GOLD)
	vbox.add_child(_gold_label)
	_cards_box = VBoxContainer.new()
	_cards_box.add_theme_constant_override("separation", 8)
	vbox.add_child(_cards_box)
	vbox.add_child(UIStyle.make_button("В бой!", _on_continue_pressed, UIStyle.COL_GREEN, 17, 46.0))


func bind(player) -> void:
	_player = player
	if not GameManager.gold_changed.is_connected(_on_gold_changed):
		GameManager.gold_changed.connect(_on_gold_changed)


func open() -> void:
	visible = true
	_open_generation += 1
	_offers = UpgradeService.roll_shop_choices(_player, GameManager.upgrade_catalog, _rng, GameManager.wave_number)
	_bought.clear()
	_buttons.clear()
	for child in _cards_box.get_children():
		_cards_box.remove_child(child)
		child.queue_free()
	if GameManager.last_shop_reason == &"boss":
		_title.text = "Босс повержен!"
		_subtitle.text = "Цикл %d · сложность +%d%% · впереди волна 1" % [
			GameManager.get_display_cycle(),
			int(round((GameManager.cycle_multiplier - 1.0) * 100.0)),
		]
	else:
		_title.text = "Привал"
		_subtitle.text = "Волна %d · Цикл %d" % [GameManager.wave_number, GameManager.get_display_cycle()]
	for i in _offers.size():
		var choice: Dictionary = _offers[i]
		_bought.append(false)
		var card: Dictionary = UIStyle.make_offer_card(
			str(choice["title"]), str(choice["category"]), str(choice["description"]),
			choice["color"], "Купить", _on_buy_pressed.bind(i), 88.0
		)
		card["price_label"].text = "%d з." % int(choice["price"])
		_cards_box.add_child(card["panel"])
		_buttons.append(card["button"])
	_refresh_buttons()
	_on_gold_changed(GameManager.gold)
	if GameManager.autopilot:
		_autocontinue()


func _autocontinue() -> void:
	var generation: int = _open_generation
	await get_tree().create_timer(0.35, true, false, true).timeout
	if not visible or generation != _open_generation:
		return
	# debug QA: купить первый доступный оффер и продолжить
	for i in _offers.size():
		if i < _bought.size() and not _bought[i] and _is_offer_available(i) and int(_offers[i]["price"]) <= GameManager.gold:
			_on_buy_pressed(i)
			break
	await get_tree().create_timer(0.2, true, false, true).timeout
	if not visible or generation != _open_generation:
		return
	_on_continue_pressed()


func _is_offer_available(index: int) -> bool:
	if index < 0 or index >= _offers.size() or _player == null:
		return false
	var choice: Dictionary = _offers[index]
	match choice.get("type", &""):
		&"new_ability":
			return _player.ability_order.size() < _player.MAX_ABILITY_SLOTS and not _player.abilities.has(choice["ability_id"])
		&"ability_upgrade":
			var id: StringName = choice["ability_id"]
			if not _player.abilities.has(id):
				return false
			var node := _player.abilities[id] as AbilityBase
			return node != null and node.data != null and node.level < node.data.max_level
		&"passive":
			return true
	return false


func _on_buy_pressed(index: int) -> void:
	if index < 0 or index >= _offers.size() or index >= _bought.size():
		return
	if _bought[index] or not _is_offer_available(index):
		return
	var price: int = int(_offers[index]["price"])
	if GameManager.gold < price:
		return
	if not GameManager.spend_gold(price):
		return
	UpgradeService.apply_choice(_player, _offers[index])
	_bought[index] = true
	_refresh_buttons()


func _refresh_buttons() -> void:
	for i in _buttons.size():
		if i >= _offers.size() or i >= _bought.size():
			continue
		var button: Button = _buttons[i]
		if _bought[i]:
			button.text = "Куплено"
			button.disabled = true
		elif not _is_offer_available(i):
			button.text = "Недоступно"
			button.disabled = true
		else:
			button.text = "Купить"
			button.disabled = GameManager.gold < int(_offers[i]["price"])


func _on_gold_changed(value: int) -> void:
	if _gold_label != null:
		_gold_label.text = "Золото: %d" % value
	_refresh_buttons()


func _on_continue_pressed() -> void:
	_open_generation += 1
	close()
	GameManager.start_next_wave()


func close() -> void:
	_open_generation += 1
	visible = false
