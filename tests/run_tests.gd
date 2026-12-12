extends SceneTree
## Headless test çalıştırıcı. tests/ altındaki tüm test_*.gd dosyalarını çalıştırır.
##   godot --headless --path . -s res://tests/run_tests.gd
## Bir test başarısız olursa çıkış kodu 1 olur. Yüklenemeyen test dosyası ve çalışırken betik hatası veren test
## (GDScript hatada fonksiyonu sessizce keser) da başarısız sayılır.

const TESTS_DIR := "res://tests"


## Hataları sayar (her testten önce sıfırlanır).
class ErrorCounter extends Logger:
	var count := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_ERROR or error_type == ERROR_TYPE_SCRIPT:
			count += 1

	func _log_message(_message: String, _error: bool) -> void:
		pass


func _initialize() -> void:
	# Veri bozuksa (ör. bir JSON yarım düzenlenmişken) testler çalıştırılmaz: bozuk veriyle bazı simülasyon döngüleri
	# hiç bitmiyor, süreç belleği doldurana kadar dönüyordu (2026-12-12, 9 GB).
	var data := GameDb.load_from_dir("res://data")
	if not data.is_valid():
		print("[HATA] Veri dosyalarında %d hata var, testler çalıştırılmadı:" % data.errors.size())
		for e in data.errors:
			print("  " + e)
		quit(1)
		return
	var total := 0
	var failed := 0
	var errors := ErrorCounter.new()
	OS.add_logger(errors)
	var files := Array(DirAccess.get_files_at(TESTS_DIR))
	files.sort()
	for file_name: String in files:
		if not (file_name.begins_with("test_") and file_name.ends_with(".gd")):
			continue
		print("\n%s" % file_name)
		var script: GDScript = load("%s/%s" % [TESTS_DIR, file_name])
		if script == null or not script.can_instantiate():
			total += 1
			failed += 1
			print("  [HATA] dosya yüklenemedi (ayrıştırma hatası)")
			continue
		for method: Dictionary in script.get_script_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_"):
				continue
			total += 1
			var test_case: TestCase = script.new()
			errors.count = 0
			test_case.call(method_name)
			if errors.count > 0:
				test_case.failures.append("%d hata yazıldı (yukarıdaki çıktıya bak)" % errors.count)
			if test_case.failures.is_empty():
				print("  [ OK ] %s" % method_name)
			else:
				failed += 1
				print("  [HATA] %s" % method_name)
				for f in test_case.failures:
					print("      - %s" % f)

	OS.remove_logger(errors)
	print("\n%d test, %d başarılı, %d başarısız" % [total, total - failed, failed])
	quit(1 if failed > 0 else 0)
