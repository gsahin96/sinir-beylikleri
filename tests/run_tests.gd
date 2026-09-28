extends SceneTree
## Headless test çalıştırıcı. tests/ altındaki tüm test_*.gd dosyalarını çalıştırır.
##   godot --headless --path . -s res://tests/run_tests.gd
## Bir test başarısız olursa çıkış kodu 1 olur.

const TESTS_DIR := "res://tests"


func _initialize() -> void:
	var total := 0
	var failed := 0
	var files := Array(DirAccess.get_files_at(TESTS_DIR))
	files.sort()
	for file_name: String in files:
		if not (file_name.begins_with("test_") and file_name.ends_with(".gd")):
			continue
		print("\n%s" % file_name)
		var script: GDScript = load("%s/%s" % [TESTS_DIR, file_name])
		for method: Dictionary in script.get_script_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_"):
				continue
			total += 1
			var test_case: TestCase = script.new()
			test_case.call(method_name)
			if test_case.failures.is_empty():
				print("  [ OK ] %s" % method_name)
			else:
				failed += 1
				print("  [HATA] %s" % method_name)
				for f in test_case.failures:
					print("      - %s" % f)

	print("\n%d test, %d başarılı, %d başarısız" % [total, total - failed, failed])
	quit(1 if failed > 0 else 0)
