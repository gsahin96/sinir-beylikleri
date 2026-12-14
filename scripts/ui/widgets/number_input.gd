class_name NumberInput
extends RefCounted
## Elle yazılan adet/miktar kutuları (SpinBox) için ortak ayar. Arkadaş denemesi (2026-12-13): "askerde ve pazarda elle
## girilen değerler çalışmıyor". Godot'da yazılan metin Enter'a ya da odak kaybına kadar değere geçmez, odak kaybı da bir
## kare sonra işlenir; düğmeler odak almadığı için "Eğit"e basınca eski değer okunuyordu. Pazarda adım 50 olduğundan
## yazılan sayı ayrıca 50'ye yuvarlanıyordu. Burada adım 1 (yazılan sayı aynen kalır), oklar `arrow_step` kadar ilerler,
## yazılan her rakam hemen değere geçer, kutuya tıklayınca içindeki sayı seçilir (üstüne yazılır).


static func setup(spin: SpinBox, arrow_step: float = 0.0) -> void:
	spin.step = 1
	spin.rounded = true
	if arrow_step > 0.0:
		spin.custom_arrow_step = arrow_step
	spin.select_all_on_focus = true
	spin.update_on_text_changed = true
	# Satır uzasa da (yanındaki yazı ikinci satıra geçince) kutu uzayıp okları kaymasın (Görkem, 2026-12-13: ok
	# tıklaması kutunun eski yerine düşüp boşa gidiyordu).
	spin.size_flags_vertical = Control.SIZE_SHRINK_BEGIN


## Yazılmış ama henüz işlenmemiş metni değere geçirir ve değeri döndürür (yalnızca komut göndermeden hemen önce,
## düğmeye basınca). Kutunun value_changed'ine bağlı canlı güncellemede ÇAĞIRMA: değer oklarla ya da "Tümü" ile
## değişirken kutunun yazısı henüz eskisidir, apply() eski yazıyı geri yazar ve yeni değer anında kaybolur
## (Görkem, 2026-12-14: "asker yollarken ok tuşları ve Tümü çalışmıyor"). Canlı güncellemede value() kullan.
static func read(spin: SpinBox) -> int:
	spin.apply()
	return int(spin.value)


## Kutunun şu anki değeri (yazıyı uygulamadan; update_on_text_changed açık olduğu için yazılan rakam zaten değerde).
static func value(spin: SpinBox) -> int:
	return int(spin.value)
