extends SceneTree
## ตัดคลังกับตึกพังจาก buildings_broken.jpeg ย่อให้กว้างและยืนที่เดียวกับตึกปกติ
## รันในโฟลเดอร์เกม: godot --headless -s art_source/broken_buildings.gd
const NAMES := ["storehouse", "storehouse_broken", "farm_broken", "mill_broken",
	"mine_broken", "barracks_broken", "tower_broken", "mage_broken"]
const DIR := "res://assets/buildings/"

func _init() -> void:
	var sheet := Image.load_from_file("res://art_source/buildings_broken.jpeg")
	sheet.convert(Image.FORMAT_RGBA8)
	var w := sheet.get_width() / 4
	var h := sheet.get_height() / 2
	for i in NAMES.size():
		var pic := sheet.get_region(Rect2i(i % 4 * w, i / 4 * h, w, h))
		_cut(pic)
		pic = pic.get_region(pic.get_used_rect())
		# ตึกปกติเป็นแบบ คลังไม่มีแบบเดิม ใช้ขนาดของฟาร์ม
		var normal: String = NAMES[i].trim_suffix("_broken")
		var model := Image.load_from_file(DIR + ("farm" if normal == "storehouse" else normal) + ".png")
		model.convert(Image.FORMAT_RGBA8)
		var spot := model.get_used_rect()
		var zoom := float(spot.size.x) / pic.get_width()
		if normal in ["tower", "mage"]:   # เศษไม้ทำให้กว้างขึ้น เทียบจากความสูงแทน
			zoom = spot.size.y * (0.88 if normal == "tower" else 0.97) / pic.get_height()
		pic.resize(roundi(pic.get_width() * zoom), roundi(pic.get_height() * zoom), Image.INTERPOLATE_LANCZOS)
		var out := Image.create(model.get_width(), model.get_height(), false, Image.FORMAT_RGBA8)
		out.blit_rect(pic, Rect2i(Vector2i.ZERO, pic.get_size()), Vector2i(spot.get_center().x - pic.get_width() / 2, spot.end.y - pic.get_height()))
		out.save_png(DIR + NAMES[i] + ".png")
		print(NAMES[i], " canvas ", model.get_size(), " model ", spot, " new ", out.get_used_rect())
	quit()

## ลบสีชมพู และล้างสีชมพูที่เปื้อนขอบ
func _cut(pic: Image) -> void:
	for y in pic.get_height():
		for x in pic.get_width():
			var c := pic.get_pixel(x, y)
			var pink := minf(c.r, c.b) - c.g
			if pink < 0.14:
				if pink > 0.0 and c.r > c.b:   # ดินที่อมชมพู (หลังคาม่วงมีน้ำเงินมากกว่า จึงไม่โดน)
					pic.set_pixel(x, y, Color(c.r - pink, c.g, c.b - pink))
				continue
			var a := clampf((0.80 - pink) / 0.66, 0.0, 1.0)
			if a < 0.12:
				pic.set_pixel(x, y, Color.TRANSPARENT)
				continue
			c.r = clampf((c.r - (1.0 - a)) / a, 0.0, 1.0)
			c.b = clampf((c.b - (1.0 - a)) / a, 0.0, 1.0)
			c.g = clampf(c.g / a, 0.0, 1.0)
			var spill := maxf(0.0, minf(c.r, c.b) - c.g)
			pic.set_pixel(x, y, Color(c.r - spill, c.g, c.b - spill, a))
