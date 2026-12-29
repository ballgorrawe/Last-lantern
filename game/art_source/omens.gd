extends SceneTree
## ตัดรูปภัยเฉพาะด่านจาก omens.jpeg (3 ช่อง 2 แถว): กับดัก โจรถูกมัด รอยเท้า หมอกคำสาป 2 แบบ และโจรแบกถุง
## รันในโฟลเดอร์เกม: godot --headless -s art_source/omens.gd
const Cutter := preload("res://art_source/bosses.gd")
const SHEET := ["buildings/trap", "icons/tied", "icons/footprint", "icons/curse", "icons/curse2", "icons/thief"]
const SIDE := 256

func _initialize() -> void:
	var sheet := Image.load_from_file("res://art_source/omens.jpeg")
	sheet.convert(Image.FORMAT_RGBA8)
	var cell := Vector2i(sheet.get_width() / 3, sheet.get_height() / 2)
	for i in SHEET.size():
		var pic := sheet.get_region(Rect2i(Vector2i(i % 3, i / 3) * cell, cell))
		Cutter.cut(pic)
		Cutter.unpink(pic, not SHEET[i].begins_with("icons/curse"))
		pic = pic.get_region(pic.get_used_rect())
		var zoom := (SIDE - 8.0) / maxi(pic.get_width(), pic.get_height())
		pic.resize(roundi(pic.get_width() * zoom), roundi(pic.get_height() * zoom), Image.INTERPOLATE_LANCZOS)
		var out := Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
		var low := (SIDE - pic.get_height()) / 2 if SHEET[i] == "icons/footprint" else SIDE - 4 - pic.get_height()
		out.blit_rect(pic, Rect2i(Vector2i.ZERO, pic.get_size()), Vector2i((SIDE - pic.get_width()) / 2, low))
		out.save_png("res://assets/%s.png" % SHEET[i])
		print(SHEET[i], " ", pic.get_size())
	quit()
