extends ColorRect
## Bir arayüz sayfası (Ordu; ileride Raporlar, Görevler) açıkken arkadaki 3B görünümü karartır
## ve boş alanlara yapılan tıklamaların dünyaya geçmesini engeller.


func _ready() -> void:
	hide()
	mouse_filter = Control.MOUSE_FILTER_STOP
	EventBus.view_changed.connect(func(view_id: String) -> void: visible = view_id in Main.PAGE_TABS)
