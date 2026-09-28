extends Node
## Oyun genelindeki sinyaller. Durum (GameState) değişince burada yayın yapılır,
## arayüz ve sahneler bu sinyalleri dinleyerek kendini günceller.
## Burada mantık yoktur; yalnızca sinyal tanımları durur.

@warning_ignore_start("unused_signal")

## Kayıt yüklendi veya yeni oyun kuruldu; her şey baştan çizilmeli.
signal state_loaded

## Simülasyon ilerledi (GameClock her adımda yayınlar). `now` Unix zaman damgasıdır.
signal simulation_advanced(now: float)

## Kaynak miktarları veya kapasiteleri değişti.
signal resources_changed

## Bir inşaat başladı, bitti veya iptal edildi.
signal construction_changed

## Oyuncuya kısa süreli bir bildirim gösterilmesi istendi.
## `kind`: "info", "success", "warning", "error"
signal notification_posted(text: String, kind: String)

@warning_ignore_restore("unused_signal")
