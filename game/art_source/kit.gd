extends SceneTree
## ตัดไอคอนและโจรชุดเดียวกันจาก kit.jpeg (5 ช่อง 3 แถว) วาดโดยใช้ตัวละครในเกมเป็นแบบ ลายเส้นและสีจึงเข้ากัน
## รันในโฟลเดอร์เกม: godot --headless -s art_source/kit.gd
const Cutter := preload("res://art_source/bosses.gd")
const SHEET := ["icons/boot", "icons/pennant", "icons/swords", "icons/lantern", "icons/candle",
	"icons/bread", "icons/logs", "icons/iron", "icons/helmet", "icons/moon",
	"icons/seal", "icons/shop", "icons/thief", "icons/tied", "icons/footprint"]
const SIDE := 256

func _initialize() -> void:
	var sheet := Image.load_from_file("res://art_source/kit.jpeg")
	sheet.convert(Image.FORMAT_RGBA8)
	var cell := Vector2i(sheet.get_width() / 5, sheet.get_height() / 3)
	for i in SHEET.size():
		var pic := sheet.get_region(Rect2i(Vector2i(i % 5, i / 5) * cell, cell))
		Cutter.cut(pic)
		Cutter.unpink(pic, true)
		if SHEET[i] in ["icons/bread", "icons/footprint"]:
			_earthy(pic)
		pic = pic.get_region(pic.get_used_rect())
		if SHEET[i] == "icons/candle":   # ตัดเดือยเหล็กใต้จานออก เทียนจึงใหญ่พออ่านออกบนปุ่ม
			pic = pic.get_region(Rect2i(0, 0, pic.get_width(), roundi(pic.get_height() * 0.72)))
		var zoom := (SIDE - 8.0) / maxi(pic.get_width(), pic.get_height())
		pic.resize(roundi(pic.get_width() * zoom), roundi(pic.get_height() * zoom), Image.INTERPOLATE_LANCZOS)
		var out := Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
		var low := (SIDE - pic.get_height()) / 2 if SHEET[i] == "icons/footprint" else SIDE - 4 - pic.get_height()
		out.blit_rect(pic, Rect2i(Vector2i.ZERO, pic.get_size()), Vector2i((SIDE - pic.get_width()) / 2, low))
		out.save_png("res://assets/%s.png" % SHEET[i])
		print(SHEET[i], " ", pic.get_size())
	quit()

## ขอบที่ติดสีพื้นหลังชมพู ลดแดงลงให้เป็นสีดิน
func _earthy(pic: Image) -> void:
	for y in pic.get_height():
		for x in pic.get_width():
			var c := pic.get_pixel(x, y)
			if c.a > 0.0:
				pic.set_pixel(x, y, Color(minf(c.r, c.g * 1.42), c.g, minf(c.b, c.g * 0.82), c.a))
