extends SceneTree
## qa_sim'in izleme kaydını (hour.json) açıp küçük adımlarla ilerletir; takılan anı bulmak için (oyuna dahil değil).
## Çalıştırma: godot --headless --path . -s res://tools/qa_step.gd -- <hour.json> [adım_sn] [adım_sayısı]
## Her adımdan önce "STEP i t=..." yazılır; takılırsa son satır takılan aralıktır.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var db := GameDb.load_from_dir("res://data")
	var text := FileAccess.get_file_as_string(args[0])
	var d: Dictionary = JSON.parse_string(text)
	var warnings := PackedStringArray()
	var s := SaveCodec.decode(db, d, float(d.get("last", 0.0)), warnings)
	var step := float(args[1]) if args.size() > 1 else 30.0
	var count := int(args[2]) if args.size() > 2 else 120
	print("LOADED last=%.1f warnings=%d" % [s.last, warnings.size()])
	var now := s.last
	for i in count:
		now += step
		print("STEP %d t=%.1f" % [i, now])
		var t0 := Time.get_ticks_msec()
		var events := Simulation.advance(db, s, now)
		var kinds := {}
		for e in events:
			kinds[str(e.get("type", "?"))] = int(kinds.get(str(e.get("type", "?")), 0)) + 1
		print("  done %d ms %s" % [Time.get_ticks_msec() - t0, str(kinds)])
	quit(0)
