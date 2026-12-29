extends SceneTree
## ตัดบอส รัง ชาวเมือง ท่าทาง ท่าเดิน และรูปการ์ด ลบพื้นชมพู ย่อลงผืน 256 ยืนชิดล่าง
## รันในโฟลเดอร์เกม: godot --headless -s art_source/bosses.gd -- poses walk cards (ไม่ใส่ชื่อแผ่น = ทุกแผ่น)
const SHEETS := {
	"bosses": ["characters/goblin_king", "characters/skeleton_general", "characters/bandit_chief", "characters/black_knight",
		"characters/goblin_king_attack", "characters/skeleton_general_attack", "characters/bandit_chief_attack", "characters/black_knight_attack"],
	"nests": ["buildings/nest_goblin", "buildings/nest_skeleton", "buildings/nest_bandit", "buildings/nest_cursed",
		"buildings/lair", "characters/farmer", "characters/lumberjack", "characters/guard"],
	"poses": ["characters/dwarf_attack", "characters/skeleton_attack", "characters/bandit_attack", "characters/cursed_attack",
		"characters/dwarf_hit", "characters/soldier_hit", "characters/goblin_hit", "characters/dragon_fire"],
	"walk": ["characters/soldier_walk0", "characters/dwarf_walk0", "characters/goblin_walk0", "characters/skeleton_walk0",
		"characters/soldier_walk1", "characters/dwarf_walk1", "characters/goblin_walk1", "characters/skeleton_walk1"],
	"cards": ["icons/card_shield", "icons/card_spoils", "icons/card_levy", "icons/card_plow", "icons/card_axe", "icons/card_wall",
		"icons/card_oil", "icons/card_holy", "icons/card_step"],
}
const SIDE := 256
const SPILL := {"characters/dragon_fire": Vector2i(33, 0), "characters/goblin_hit": Vector2i(0, 33)}   # ไฟมังกรล้นไปช่องซ้าย: ขยายซ้าย, ตัดขวา
# ขยายท่าใหม่ให้ตัวเท่ารูปยืนเดิม
const GROW := {"soldier": 1.08, "dwarf": 1.25, "goblin": 1.28, "skeleton": 1.2, "bandit": 1.28, "cursed": 1.2}

func _init() -> void:
	var only := OS.get_cmdline_user_args()
	for sheet_name in SHEETS:
		if only and not sheet_name in only:
			continue
		var sheet := Image.load_from_file("res://art_source/%s.jpeg" % sheet_name)
		sheet.convert(Image.FORMAT_RGBA8)
		var count: int = SHEETS[sheet_name].size()
		var across := 3 if count == 9 else 4
		var w := sheet.get_width() / across
		var h := sheet.get_height() * across / count
		for i in count:
			var more: Vector2i = SPILL.get(SHEETS[sheet_name][i], Vector2i.ZERO)
			var pic := sheet.get_region(Rect2i(i % across * w - more.x, i / across * h, w + more.x - more.y, h))
			_cut(pic)
			var spot := pic.get_used_rect()
			pic = pic.get_region(spot)
			# ขนาดเดียวกันทั้งแผ่น ท่ายืนกับท่าฟันจึงตัวเท่ากัน
			var zoom := (SIDE - 8.0) / maxi(w, h)
			if sheet_name in ["poses", "walk"]:
				zoom *= GROW.get(SHEETS[sheet_name][i].get_file().get_slice("_", 0), 1.0)
			zoom = minf(zoom, (SIDE - 8.0) / maxi(pic.get_width(), pic.get_height()))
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
