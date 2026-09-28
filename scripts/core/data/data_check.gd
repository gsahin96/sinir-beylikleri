class_name DataCheck
extends RefCounted
## JSON verisini okurken alanları ve tipleri denetler.
## Hataları "dosya › yol: açıklama" biçiminde biriktirir. Hiçbir zaman çökmez;
## hatalı veya eksik alan için güvenli bir varsayılan döndürür.
## "_" ile başlayan anahtarlar (ör. "_aciklama") her yerde serbesttir ve yok sayılır.

var errors: PackedStringArray = []
var file_name: String = ""


func _init(p_file_name: String = "") -> void:
	file_name = p_file_name


static func join(path: String, key: String) -> String:
	return key if path.is_empty() else "%s.%s" % [path, key]


## Veri anahtarlarını döndürür ("_" ile başlayan açıklama anahtarları hariç).
static func data_keys(d: Dictionary) -> Array[String]:
	var keys: Array[String] = []
	for key: Variant in d.keys():
		var k := str(key)
		if not k.begins_with("_"):
			keys.append(k)
	return keys


func error(path: String, message: String) -> void:
	var where := file_name if path.is_empty() else "%s › %s" % [file_name, path]
	errors.append("%s: %s" % [where, message])


func has_errors() -> bool:
	return not errors.is_empty()


## Sözlükte izin verilmeyen anahtar varsa hata yazar (yazım hatalarını yakalar).
func check_keys(d: Dictionary, path: String, allowed: Array[String]) -> void:
	for key in data_keys(d):
		if key not in allowed:
			error(join(path, key), "bilinmeyen alan (yazım hatası olabilir). Geçerli alanlar: %s" % ", ".join(allowed))


func get_dict(d: Dictionary, key: String, path: String) -> Dictionary:
	if not _require(d, key, path):
		return {}
	return as_dict(d[key], join(path, key))


func get_array(d: Dictionary, key: String, path: String, expected_size: int = -1, min_size: int = 0) -> Array:
	if not _require(d, key, path):
		return []
	var p := join(path, key)
	var v: Variant = d[key]
	if not v is Array:
		_type_error(p, "liste [ ]", v)
		return []
	var arr: Array = v
	if expected_size >= 0 and arr.size() != expected_size:
		error(p, "%d eleman olmalı, %d bulundu" % [expected_size, arr.size()])
	elif arr.size() < min_size:
		error(p, "en az %d eleman olmalı, %d bulundu" % [min_size, arr.size()])
	return arr


func get_string(d: Dictionary, key: String, path: String, allow_empty: bool = false) -> String:
	if not _require(d, key, path):
		return ""
	return _as_string(d[key], join(path, key), allow_empty)


func get_number(d: Dictionary, key: String, path: String, min_value: float = -INF, max_value: float = INF) -> float:
	if not _require(d, key, path):
		return 0.0
	return _as_number(d[key], join(path, key), min_value, max_value)


func get_int(d: Dictionary, key: String, path: String, min_value: float = -INF, max_value: float = INF) -> int:
	if not _require(d, key, path):
		return 0
	return _as_int(d[key], join(path, key), min_value, max_value)


func get_bool(d: Dictionary, key: String, path: String) -> bool:
	if not _require(d, key, path):
		return false
	var v: Variant = d[key]
	if not v is bool:
		_type_error(join(path, key), "true veya false", v)
		return false
	return v


func get_color(d: Dictionary, key: String, path: String) -> Color:
	var s := get_string(d, key, path)
	if s.is_empty():
		return Color.MAGENTA
	if not Color.html_is_valid(s):
		error(join(path, key), "geçerli bir renk değil: '%s' (#RRGGBB biçiminde olmalı)" % s)
		return Color.MAGENTA
	return Color.html(s)


func get_number_list(d: Dictionary, key: String, path: String, expected_size: int = -1,
		min_value: float = -INF, max_value: float = INF) -> Array[float]:
	var result: Array[float] = []
	var arr := get_array(d, key, path, expected_size)
	var p := join(path, key)
	for i in arr.size():
		result.append(_as_number(arr[i], "%s[%d]" % [p, i], min_value, max_value))
	return result


func get_int_list(d: Dictionary, key: String, path: String, expected_size: int = -1,
		min_value: float = -INF, max_value: float = INF) -> Array[int]:
	var result: Array[int] = []
	var arr := get_array(d, key, path, expected_size)
	var p := join(path, key)
	for i in arr.size():
		result.append(_as_int(arr[i], "%s[%d]" % [p, i], min_value, max_value))
	return result


## Metin listesi. `allowed` boş değilse her eleman o listede olmalıdır.
func get_string_list(d: Dictionary, key: String, path: String, allowed: Array[String] = [],
		min_size: int = 0) -> Array[String]:
	var result: Array[String] = []
	var arr := get_array(d, key, path, -1, min_size)
	var p := join(path, key)
	for i in arr.size():
		var s := _as_string(arr[i], "%s[%d]" % [p, i], false)
		if not allowed.is_empty() and not s.is_empty() and s not in allowed:
			error("%s[%d]" % [p, i], "'%s' tanımlı değil. Geçerli değerler: %s" % [s, ", ".join(allowed)])
		result.append(s)
	return result


## Her kaynak için bir tam sayı içeren sözlük (maliyet, başlangıç kaynağı vb.).
## Tüm kaynaklar bulunmalı, fazladan anahtar olmamalı.
func get_amounts(d: Dictionary, key: String, path: String, resource_ids: Array[String]) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	var p := join(path, key)
	var src := get_dict(d, key, path)
	if not d.has(key):
		return result
	check_keys(src, p, resource_ids)
	for res_id in resource_ids:
		result[res_id] = get_int(src, res_id, p, 0)
	return result


## Kimlik → tam sayı sözlüğü (ör. gereksinimler: {"konak": 3}).
## Anahtarlar `allowed_ids` içinde olmalıdır.
func get_id_int_map(d: Dictionary, key: String, path: String, allowed_ids: Array[String],
		min_value: float = -INF) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	var p := join(path, key)
	var src := get_dict(d, key, path)
	for id in data_keys(src):
		if id not in allowed_ids:
			error(join(p, id), "'%s' tanımlı değil. Geçerli değerler: %s" % [id, ", ".join(allowed_ids)])
			continue
		result[id] = get_int(src, id, p, min_value)
	return result


# --- iç yardımcılar ---

func _require(d: Dictionary, key: String, path: String) -> bool:
	if d.has(key):
		return true
	error(join(path, key), "alan eksik")
	return false


## İki sayılık bir liste ([x, z]) → Vector2.
func as_vec2(v: Variant, path: String) -> Vector2:
	if not v is Array or (v as Array).size() != 2:
		error(path, "iki sayılık bir liste olmalı, ör. [3, -4]")
		return Vector2.ZERO
	var arr: Array = v
	return Vector2(_as_number(arr[0], path + "[0]", -INF, INF), _as_number(arr[1], path + "[1]", -INF, INF))


func as_dict(v: Variant, path: String) -> Dictionary:
	if v is Dictionary:
		return v
	_type_error(path, "nesne { }", v)
	return {}


func _as_string(v: Variant, path: String, allow_empty: bool) -> String:
	if not v is String:
		_type_error(path, "metin", v)
		return ""
	var s: String = v
	if s.strip_edges().is_empty() and not allow_empty:
		error(path, "boş olamaz")
	return s


func _as_number(v: Variant, path: String, min_value: float, max_value: float) -> float:
	if typeof(v) != TYPE_FLOAT and typeof(v) != TYPE_INT:
		_type_error(path, "sayı", v)
		return 0.0
	var n: float = v
	if n < min_value or n > max_value:
		if max_value == INF:
			error(path, "en az %s olmalı, %s bulundu" % [_fmt(min_value), _fmt(n)])
		elif min_value == -INF:
			error(path, "en fazla %s olmalı, %s bulundu" % [_fmt(max_value), _fmt(n)])
		else:
			error(path, "%s ile %s arasında olmalı, %s bulundu" % [_fmt(min_value), _fmt(max_value), _fmt(n)])
	return n


func _as_int(v: Variant, path: String, min_value: float, max_value: float) -> int:
	var n := _as_number(v, path, min_value, max_value)
	if n != floorf(n):
		error(path, "tam sayı olmalı, %s bulundu" % _fmt(n))
	return int(n)


func _type_error(path: String, expected: String, v: Variant) -> void:
	error(path, "%s olmalı, %s bulundu" % [expected, _type_name(v)])


static func _type_name(v: Variant) -> String:
	match typeof(v):
		TYPE_NIL:
			return "boş (null)"
		TYPE_BOOL:
			return "doğru/yanlış"
		TYPE_INT, TYPE_FLOAT:
			return "sayı (%s)" % _fmt(v)
		TYPE_STRING:
			return "metin (\"%s\")" % v
		TYPE_ARRAY:
			return "liste"
		TYPE_DICTIONARY:
			return "nesne"
		_:
			return type_string(typeof(v))


static func _fmt(n: float) -> String:
	return str(int(n)) if n == floorf(n) and absf(n) < 1e15 else str(n)
