extends HBoxContainer
## Sekmeler: Araziler, Köy, Harita, Ordu, Raporlar, Görevler (kısayol 1–6).
## Şimdilik yalnızca Köy açık; diğerleri geleceği fazı ipucunda gösterir.

## [ad, gelecek faz (0 = hazır)]
const TABS: Array = [
	["Araziler", 2],
	["Köy", 0],
	["Harita", 4],
	["Ordu", 3],
	["Raporlar", 4],
	["Görevler", 5],
]
const ACTIVE_TAB := 1

var _buttons: Array[Button] = []


func _ready() -> void:
	var group := ButtonGroup.new()
	for i in TABS.size():
		var tab: Array = TABS[i]
		var button := Button.new()
		button.text = "%d  %s" % [i + 1, tab[0]]
		button.theme_type_variation = &"TabButton"
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_NONE
		var phase: int = tab[1]
		button.disabled = phase > 0
		if phase > 0:
			button.tooltip_text = "%s sekmesi Faz %d%s gelecek." % [tab[0], phase, UiText.locative_suffix(phase)]
		else:
			button.tooltip_text = "%s (%d)" % [tab[0], i + 1]
		add_child(button)
		_buttons.append(button)
	_buttons[ACTIVE_TAB].button_pressed = true


func _unhandled_input(event: InputEvent) -> void:
	for i in TABS.size():
		if event.is_action_pressed("tab_%d" % (i + 1)):
			get_viewport().set_input_as_handled()
			if _buttons[i].disabled:
				EventBus.notification_posted.emit(_buttons[i].tooltip_text, "info")
			else:
				_buttons[i].button_pressed = true
			return
