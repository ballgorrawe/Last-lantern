extends SceneTree
## ตัดบอสจาก bosses.jpeg กับรังและชาวเมืองจาก nests.jpeg ลบพื้นชมพู ย่อลงผืน 256 ยืนชิดล่าง
## รันในโฟลเดอร์เกม: godot --headless -s art_source/bosses.gd
const SHEETS := {
	"bosses": ["characters/goblin_king", "characters/skeleton_general", "characters/bandit_chief", "characters/black_knight",
		"characters/goblin_king_attack", "characters/skeleton_general_attack", "characters/bandit_chief_attack", "characters/black_knight_attack"],
	"nests": ["buildings/nest_goblin", "buildings/nest_skeleton", "buildings/nest_bandit", "buildings/nest_cursed",
		"buildings/lair", "characters/farmer", "characters/lumberjack", "characters/guard"],
}
const SIDE := 256

func _init() -> void:
	for sheet_name in SHEETS:
		var sheet := Image.load_from_file("res://art_source/%s.jpeg" % sheet_name)
		sheet.convert(Image.FORMAT_RGBA8)
		var w := sheet.get_width() / 4
		var h := sheet.get_height() / 2
		for i in 8:
			var pic := sheet.get_region(Rect2i(i % 4 * w, i / 4 * h, w, h))
			_cut(pic)
			var spot := pic.get_used_rect()
			pic = pic.get_region(spot)
			# ขนาดเดียวกันทั้งแผ่น ท่ายืนกับท่าฟันจึงตัวเท่ากัน
			var zoom := (SIDE - 8.0) / maxi(w, h)
			pic.resize(roundi(pic.get_width() * zoom), roundi(pic.get_height() * zoom), Image.INTERPOLATE_LANCZOS)
			var out := Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
			out.blit_rect(pic, Rect2i(Vector2i.ZERO, pic.get_size()), Vector2i((SIDE - pic.get_width()) / 2, SIDE - 4 - pic.get_height()))
			out.save_png("res://assets/%s.png" % SHEETS[sheet_name][i])
			print(SHEETS[sheet_name][i], " ", spot, " of ", Vector2i(w, h))
	quit()

## สีชมพูจัดคือพื้นหลัง ม่วงของเปลวไฟกับผ้าคลุมน้ำเงินมากกว่าแดงชัดเจน จึงเก็บไว้
func _cut(pic: Image) -> void:
	for y in pic.get_height():
		for x in pic.get_width():
			var c := pic.get_pixel(x, y)
			var pink := minf(c.r, c.b) - c.g
			if pink < 0.14 or c.b - c.r > 0.16:
				if y > pic.get_height() * 0.8 and pink > 0.03 and c.r > c.b:   # ดินที่อมชมพู
					pic.set_pixel(x, y, Color(c.r - pink, c.g, c.b - pink, c.a))
				continue
			var a := clampf((0.86 - pink) / 0.66, 0.0, 1.0)
			if a < 0.14:
				pic.set_pixel(x, y, Color.TRANSPARENT)
				continue
			c.r = clampf((c.r - (1.0 - a)) / a, 0.0, 1.0)
			c.b = clampf((c.b - (1.0 - a)) / a, 0.0, 1.0)
			c.g = clampf(c.g / a, 0.0, 1.0)
			var spill := maxf(0.0, minf(c.r, c.b) - c.g)
			pic.set_pixel(x, y, Color(c.r - spill, c.g, c.b - spill, a))
