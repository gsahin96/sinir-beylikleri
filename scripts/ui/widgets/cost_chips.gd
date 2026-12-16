class_name CostChips
extends HFlowContainer
## Maliyeti kaynak rengiyle küçük çipler olarak gösterir. Yetmeyen kaynak kırmızı yazılır.

## Kaynak simgesi (piksel).
const ICON_SIZE := 18

var _labels: Dictionary[String, Label] = {}
## Geliştirmenin kattığı nüfus çipi (show_cost'un `population`'ı > 0 ise görünür; Görkem 2026-12-15).
var _population_chip: PanelContainer
var _population_label: Label
## Altın çipi (maliyette Gold.ID varsa; seçkin birlikler, hükümdarlar, ganimet).
var _gold_chip: PanelContainer
var _gold_label: Label
## Hayvan ve hayvan ürünü çipleri (maliyette ya da ganimette varsa; atlılar at, tarla ve kuşatma öküz, Tabakhane deri,
## Aşhane et; Livestock, Workshop).
var _animal_chips: Dictionary[String, PanelContainer] = {}
var _animal_labels: Dictionary[String, Label] = {}


func _init() -> void:
	add_theme_constant_override("h_separation", 6)
	add_theme_constant_override("v_separation", 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `cost` gösterilir; `available` verilirse (kaynak → miktar) yetmeyenler vurgulanır.
## `population` > 0: geliştirmenin kattığı nüfus ("+2" nüfus simgesiyle).
func show_cost(db: GameDb, cost: Dictionary[String, int], available: Dictionary[String, float] = {},
		population: int = 0) -> void:
	if _labels.is_empty():
		_build(db)
	_population_chip.visible = population > 0
	_population_label.text = "+%d" % population
	var gold: int = cost.get(Gold.ID, 0)
	_gold_chip.visible = gold > 0
	_gold_label.text = UiText.number(gold)
	_gold_label.theme_type_variation = &"DangerLabel" if available.has(Gold.ID) and available[Gold.ID] < gold else &""
	for animal: String in _animal_chips:
		var n: int = cost.get(animal, 0)
		_animal_chips[animal].visible = n > 0
		_animal_labels[animal].text = UiText.number(n)
		_animal_labels[animal].theme_type_variation = &"DangerLabel" \
				if available.has(animal) and available[animal] < n else &""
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
	_gold_chip = PanelContainer.new()
	_gold_chip.theme_type_variation = &"ChipPanel"
	_gold_chip.tooltip_text = "%s (hazineden)" % db.gold.name
	var gold_row := HBoxContainer.new()
	gold_row.add_theme_constant_override("separation", 6)
	gold_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gold_label = Label.new()
	gold_row.add_child(Icons.rect(db, Gold.ID, ICON_SIZE, db.gold.color))
	gold_row.add_child(_gold_label)
	_gold_chip.add_child(gold_row)
	_gold_chip.hide()
	add_child(_gold_chip)
	var extra_ids: Array[String] = db.livestock.ids.duplicate()
	extra_ids.append_array(db.livestock.product_ids)   # deri, et (Tabakhane, Aşhane), süt
	for animal in extra_ids:
		var is_product := db.livestock.products.has(animal)
		var animal_chip := PanelContainer.new()
		animal_chip.theme_type_variation = &"ChipPanel"
		animal_chip.tooltip_text = db.livestock.product_name(animal) if is_product else db.livestock.name_of(animal)
		var animal_row := HBoxContainer.new()
		animal_row.add_theme_constant_override("separation", 6)
		animal_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var animal_label := Label.new()
		animal_row.add_child(Icons.rect(db, animal, ICON_SIZE,
				db.livestock.product_color(animal) if is_product else db.livestock.color_of(animal)))
		animal_row.add_child(animal_label)
		animal_chip.add_child(animal_row)
		animal_chip.hide()
		add_child(animal_chip)
		_animal_chips[animal] = animal_chip
		_animal_labels[animal] = animal_label
	_population_chip = PanelContainer.new()
	_population_chip.theme_type_variation = &"ChipPanel"
	_population_chip.tooltip_text = "Bu geliştirme nüfusu bu kadar artırır (nüfus tahıl tüketir)"
	var pop_row := HBoxContainer.new()
	pop_row.add_theme_constant_override("separation", 6)
	pop_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_population_label = Label.new()
	pop_row.add_child(Icons.rect(db, "population", ICON_SIZE))
	pop_row.add_child(_population_label)
	_population_chip.add_child(pop_row)
	_population_chip.hide()
	add_child(_population_chip)
