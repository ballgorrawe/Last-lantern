extends SceneTree
## ตัดพื้นแมปของด่าน 2 ถึง 5 จาก lands.jpeg ได้ไฟล์ assets/tiles/grass2.png ถึง hill5.png (ด่าน 6 ตัดด้วย ice.gd)
## รันในโฟลเดอร์เกม: godot --headless -s art_source/lands.gd
const Cutter := preload("res://art_source/bosses.gd")
const WIDE := 152   # กว้างเท่าพื้นของด่าน 1

func _init() -> void:
	var sheet := Image.load_from_file("res://art_source/lands.jpeg")
	sheet.convert(Image.FORMAT_RGBA8)
	for row in 3:
		for column in 4:
			var pic := sheet.get_region(Rect2i(column * 288 + 14, row * 288, 260, 288))
			Cutter.cut(pic)
			pic = pic.get_region(pic.get_used_rect())
			pic.resize(WIDE, roundi(pic.get_height() * WIDE / float(pic.get_width())), Image.INTERPOLATE_LANCZOS)
			var name := "%s%d" % [["grass", "forest", "hill"][row], column + 2]
			pic.save_png("res://assets/tiles/%s.png" % name)
			print(name, " ", pic.get_size())
	quit()
