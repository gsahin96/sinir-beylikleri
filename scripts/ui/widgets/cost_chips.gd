class_name CostChips
extends HFlowContainer
## Maliyeti kaynak rengiyle küçük çipler olarak gösterir. Yetmeyen kaynak kırmızı yazılır.

## Kaynak simgesi (piksel).
const ICON_SIZE := 18

var _labels: Dictionary[String, Label] = {}


func _init() -> void:
	add_theme_constant_override("h_separation", 6)
	add_theme_constant_override("v_separation", 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `cost` gösterilir; `available` verilirse (kaynak → miktar) yetmeyenler vurgulanır.
func show_cost(db: GameDb, cost: Dictionary[String, int], available: Dictionary[String, float] = {}) -> void:
	if _labels.is_empty():
		_build(db)
	for res_id: String in _labels:
		var label := _labels[res_id]
		var amount: int = cost.get(res_id, 0)
		label.text = UiText.number(amount)
		var short: bool = not available.is_empty() and available.get(res_id, 0.0) < amount
		label.theme_type_variation = &"DangerLabel" if short else &""


func _build(db: GameDb) -> void:
	for res_id in db.resource_ids:
		var chip := PanelContainer.new()
		chip.theme_type_variation = &"ChipPanel"
		chip.tooltip_text = db.resources[res_id].name
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var label := Label.new()
		row.add_child(Icons.rect(db, res_id, ICON_SIZE, db.resources[res_id].color))
		row.add_child(label)
		chip.add_child(row)
		add_child(chip)
		_labels[res_id] = label
