class_name BazaarDef
extends RefCounted
## Çarşı. Kaynak: data/bazaar.json (açıklama orada). Kurallar: Bazaar.

var name: String = ""
var requires: Dictionary[String, int] = {}
var tax: float = 0.0
var max_listings: int = 0
var min_price: int = 1
var max_price: int = 100000
## Değer: derece başına altın, artı çarpanı (değer × çarpan^artı), parşömen.
var tier_values: Array[float] = []
var plus_factor: float = 1.0
## Parşömen değeri derece başına.
var scroll_values: Array[float] = []
## Canlandırma parşömeninin değeri (altın; Görkem, 2026-12-16).
var revive_value: float = 0.0
## Sıfırlama parşömeninin değeri (altın; Görkem, 2026-12-18).
var reset_value: float = 0.0
## Gezgin tüccarlar.
var merchant_interval_hours: float = 0.0
var merchant_count_min: int = 0
var merchant_count_max: int = 0
var merchant_markup: float = 1.0
var merchant_lifetime_hours: float = 0.0
var merchant_max_listings: int = 0
var merchant_scroll_share: float = 0.0
## Tüccar malının Canlandırma parşömeni olma olasılığı (scroll_share'den önce bakılır).
var merchant_revive_share: float = 0.0
## Tüccar malının Sıfırlama parşömeni olma olasılığı (revive_share'den sonra bakılır).
var merchant_reset_share: float = 0.0
var merchant_tier_weights: Array[float] = []
var merchant_plus_weights: Array[float] = []
var buy_max_ratio: float = 0.0
var buy_wait_min_hours: float = 0.0
var buy_wait_max_hours: float = 0.0


static func parse(d: Dictionary, check: DataCheck, building_ids: Array[String], tier_count: int) -> BazaarDef:
	var def := BazaarDef.new()
	check.check_keys(d, "", ["name", "requires", "tax", "max_listings", "min_price", "max_price", "values", "merchants"])
	def.name = check.get_string(d, "name", "")
	def.requires = check.get_id_int_map(d, "requires", "", building_ids, 1)
	def.tax = check.get_number(d, "tax", "", 0.0, 0.95)
	def.max_listings = check.get_int(d, "max_listings", "", 1)
	def.min_price = check.get_int(d, "min_price", "", 1)
	def.max_price = check.get_int(d, "max_price", "", def.min_price)
	var values := check.get_dict(d, "values", "")
	check.check_keys(values, "values", ["tiers", "plus_factor", "scroll", "revive", "reset"])
	def.tier_values = check.get_number_list(values, "tiers", "values", tier_count, 0.0)
	def.plus_factor = check.get_number(values, "plus_factor", "values", 1.0)
	def.scroll_values = check.get_number_list(values, "scroll", "values", -1, 0.0)
	def.revive_value = check.get_number(values, "revive", "values", 0.0) if values.has("revive") else 0.0
	def.reset_value = check.get_number(values, "reset", "values", 0.0) if values.has("reset") else 0.0
	var m := check.get_dict(d, "merchants", "")
	check.check_keys(m, "merchants", ["interval_hours", "count_min", "count_max", "markup", "lifetime_hours",
			"max_listings", "scroll_share", "revive_share", "reset_share", "tier_weights", "plus_weights", "buy_max_ratio", "buy_wait_min_hours",
			"buy_wait_max_hours"])
	def.merchant_interval_hours = check.get_number(m, "interval_hours", "merchants", 0.0)
	def.merchant_count_min = check.get_int(m, "count_min", "merchants", 0)
	def.merchant_count_max = check.get_int(m, "count_max", "merchants", def.merchant_count_min)
	def.merchant_markup = check.get_number(m, "markup", "merchants", 0.0)
	def.merchant_lifetime_hours = check.get_number(m, "lifetime_hours", "merchants", 0.001)
	def.merchant_max_listings = check.get_int(m, "max_listings", "merchants", 0)
	def.merchant_scroll_share = check.get_number(m, "scroll_share", "merchants", 0.0, 1.0)
	def.merchant_revive_share = check.get_number(m, "revive_share", "merchants", 0.0, 1.0) if m.has("revive_share") else 0.0
	def.merchant_reset_share = check.get_number(m, "reset_share", "merchants", 0.0, 1.0) if m.has("reset_share") else 0.0
	def.merchant_tier_weights = check.get_number_list(m, "tier_weights", "merchants", tier_count, 0.0)
	def.merchant_plus_weights = check.get_number_list(m, "plus_weights", "merchants", -1, 0.0)
	def.buy_max_ratio = check.get_number(m, "buy_max_ratio", "merchants", 0.0)
	def.buy_wait_min_hours = check.get_number(m, "buy_wait_min_hours", "merchants", 0.0)
	def.buy_wait_max_hours = check.get_number(m, "buy_wait_max_hours", "merchants", def.buy_wait_min_hours)
	return def
