extends SceneTree
## SVG önizleme (oyuna dahil değil): verilen SVG dosyalarını Godot'nun kendi SVG okuyucusuyla PNG'ye çevirir ve
## yan yana bir sayfada birleştirir (oyunda nasıl görüneceğinin aynısı).
##   godot --headless --path . -s res://tools/svg_onizle.gd -- <çıktı.png> <boyut> <a.svg> [b.svg ...]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		printerr("kullanım: -- <çıktı.png> <boyut> <a.svg> ...")
		quit(1)
		return
	var out_path := args[0]
	var size := int(args[1])
	var images: Array[Image] = []
	for i in range(2, args.size()):
		var text := FileAccess.get_file_as_string(args[i])
		var image := Image.new()
		var err := image.load_svg_from_string(text, size / _design_size(text))
		if err != OK:
			printerr("okunamadı: ", args[i], " ", error_string(err))
			quit(1)
			return
		images.append(image)
	var sheet := Image.create(size * images.size() + 8 * (images.size() + 1), size + 16, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("#F3EEE3"))
	for i in images.size():
		images[i].convert(Image.FORMAT_RGBA8)
		sheet.blend_rect(images[i], Rect2i(Vector2i.ZERO, images[i].get_size()), Vector2i(8 + i * (size + 8), 8))
	sheet.save_png(out_path)
	print("yazıldı: ", out_path)
	quit(0)


## SVG'nin viewBox genişliği (yoksa 256).
static func _design_size(text: String) -> float:
	var re := RegEx.create_from_string('viewBox="[-0-9.]+ [-0-9.]+ ([0-9.]+)')
	var m := re.search(text)
	return float(m.get_string(1)) if m != null else 256.0
