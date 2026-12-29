extends SceneTree
## ตัดเหรียญตราจาก medals.jpeg (4 ช่อง 3 แถว) เรียงตามแผ่น ไม่ใช่ตามหน้าในเกม
## รันในโฟลเดอร์เกม: godot --headless -s art_source/medals.gd
const Cutter := preload("res://art_source/bosses.gd")
const SHEET := ["king", "general", "chief", "black", "dragon", "frost", "swift", "eagle", "dark", "shield", "trap", "siege"]

func _initialize() -> void:
	var sheet := Image.load_from_file("res://art_source/medals.jpeg")
	sheet.convert(Image.FORMAT_RGBA8)
	var cell := Vector2i(sheet.get_width() / 4, sheet.get_height() / 3)
	for i in SHEET.size():
		var pic := sheet.get_region(Rect2i(Vector2i(i % 4, i / 4) * cell, cell))
		Cutter.cut(pic)
		Cutter.unpink(pic, true)
		pic = pic.get_region(pic.get_used_rect())
		pic.save_png("res://assets/icons/medal_%s.png" % SHEET[i])
		print(SHEET[i], " ", pic.get_size())
	quit()
