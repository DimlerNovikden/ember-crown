class_name UpgradeData
extends Resource
## Пассивное улучшение, выпадающее в карточках и магазине.

enum Kind { PASSIVE, ABILITY }

@export var id: StringName = &""
@export var title: String = ""
@export_multiline var description: String = ""
@export var kind: Kind = Kind.PASSIVE
@export var ability_id: StringName = &""
@export var stat: StringName = &""
@export var value: float = 0.0
@export var price: int = 10
@export var color: Color = Color.WHITE
