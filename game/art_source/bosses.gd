extends SceneTree
## ตัดบอส รัง ชาวเมือง ท่าทาง ท่าเดิน และรูปการ์ด ลบพื้นชมพู ย่อลงผืน 256 ยืนชิดล่าง
## รันในโฟลเดอร์เกม: godot --headless -s art_source/bosses.gd -- poses walk cards (ไม่ใส่ชื่อแผ่น = ทุกแผ่น)
const SHEETS := {
	"bosses": ["characters/goblin_king", "characters/skeleton_general", "characters/bandit_chief", "characters/black_knight",
		"characters/goblin_king_attack", "characters/skeleton_general_attack", "characters/bandit_chief_attack", "characters/black_knight_attack"],
	"nests": ["buildings/nest_goblin", "buildings/nest_skeleton", "buildings/nest_bandit", "buildings/nest_cursed",
		"buildings/lair", "characters/farmer", "characters/lumberjack", "characters/guard"],
	"poses": ["characters/dwarf_attack", "characters/skeleton_attack", "characters/bandit_attack", "characters/cursed_attack",
		"characters/dwarf_hit", "characters/soldier_hit", "characters/goblin_hit"],
	"walk": ["characters/soldier_walk0", "characters/dwarf_walk0", "characters/goblin_walk0", "characters/skeleton_walk0",
		"characters/soldier_walk1", "characters/dwarf_walk1", "characters/goblin_walk1", "characters/skeleton_walk1"],
	# ท่าเดิน 4 จังหวะ ทับสองรูปแรกของแผ่น walk จึงต้องอยู่ทีหลัง
	"steps": ["characters/soldier_walk0", "characters/soldier_walk1", "characters/soldier_walk2", "characters/soldier_walk3",
		"characters/dwarf_walk0", "characters/dwarf_walk1", "characters/dwarf_walk2", "characters/dwarf_walk3"],
	"faces": ["characters/girl_sad", "characters/girl_shock", "characters/girl_smile", "characters/girl_firm",
		"characters/knight_raise", "characters/knight_bow", "characters/refugee_fear", "characters/refugee_glad"],
	"cards": ["icons/card_shield", "icons/card_spoils", "icons/card_levy", "icons/card_plow", "icons/card_axe", "icons/card_wall",
		"icons/card_oil", "icons/card_holy", "icons/card_step"],
	"cards_big": ["icons/card_fire", "icons/card_veteran", "icons/card_captive", "icons/card_rush",
		"icons/card_crew", "icons/card_bounty", "icons/card_vault", "icons/card_rampart",
		"icons/card_eternal", "icons/card_fourth", "icons/card_guide", "icons/card_ghost"],
}
const SIDE := 256
const LAMPS := {"characters/knight_raise": Vector2(84, 207), "characters/knight_bow": Vector2(105, 297)}   # กลางตะเกียงในช่อง
const SPILL := {"characters/goblin_hit": Vector2i(0, 33)}   # รูปข้าง ๆ ล้นเข้ามา: ขยายซ้าย, ตัดขวา
# ขยายท่าใหม่ให้ตัวเท่ารูปยืนเดิม
const GROW := {"soldier": 1.08, "dwarf": 1.25, "goblin": 1.28, "skeleton": 1.2, "bandit": 1.28, "cursed": 1.2, "girl": 1.3, "knight": 1.2, "refugee": 1.28}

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
		var h := sheet.get_height() / ceili(count / float(across))
		for i in count:
			var more: Vector2i = SPILL.get(SHEETS[sheet_name][i], Vector2i.ZERO)
			var pic := sheet.get_region(Rect2i(i % across * w - more.x, i / across * h, w + more.x - more.y, h))
			cut(pic)
			if i == count - 1 and sheet_name in ["steps", "faces"]:   # เศษจุดที่มุมแผ่น จะทำให้วัดขนาดตัวผิด
				pic.fill_rect(Rect2i(w - 70, h - 70, 70, 70), Color.TRANSPARENT)
			if LAMPS.has(SHEETS[sheet_name][i]):
				amber(pic, LAMPS[SHEETS[sheet_name][i]], 62.0)
			var spot := pic.get_used_rect()
			pic = pic.get_region(spot)
			# ขนาดเดียวกันทั้งแผ่น ท่ายืนกับท่าฟันจึงตัวเท่ากัน
			var zoom := (SIDE - 8.0) / maxi(w, h)
			if sheet_name in ["poses", "walk", "steps", "faces"]:
				zoom *= GROW.get(SHEETS[sheet_name][i].get_file().get_slice("_", 0), 1.0)
			zoom = minf(zoom, (SIDE - 8.0) / maxi(pic.get_width(), pic.get_height()))
			pic.resize(roundi(pic.get_width() * zoom), roundi(pic.get_height() * zoom), Image.INTERPOLATE_LANCZOS)
			var out := Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
			out.blit_rect(pic, Rect2i(Vector2i.ZERO, pic.get_size()), Vector2i((SIDE - pic.get_width()) / 2, SIDE - 4 - pic.get_height()))
			out.save_png("res://assets/%s.png" % SHEETS[sheet_name][i])
			print(SHEETS[sheet_name][i], " ", spot, " of ", Vector2i(w, h))
	quit()

## แสงตะเกียงที่ติดสีพื้นหลังมา ย้อมกลับเป็นสีไฟ จางออกจากกลางตะเกียง
static func amber(pic: Image, lamp: Vector2, reach: float) -> void:
	for y in range(maxi(0, int(lamp.y - reach)), mini(pic.get_height(), int(lamp.y + reach))):
		for x in range(maxi(0, int(lamp.x - reach)), mini(pic.get_width(), int(lamp.x + reach))):
			var c := pic.get_pixel(x, y)
			if c.a > 0.0 and (c.a < 0.97 or Vector2(x, y).distance_to(lamp) < reach * 0.6) and c.r - c.g > 0.15 and c.b > c.g - 0.06:
				pic.set_pixel(x, y, Color(1.0, 0.66, 0.26, minf(c.a, 0.6 * maxf(0.0, 1.0 - Vector2(x, y).distance_to(lamp) / reach))))

## ขอบที่ติดชมพูจากพื้นหลัง: ของเย็นย้อมกลับเป็นฟ้า ของร้อนย้อมเป็นส้ม
static func unpink(pic: Image, warm := false) -> void:
	for y in pic.get_height():
		for x in pic.get_width():
			var c := pic.get_pixel(x, y)
			if c.a > 0.0 and minf(c.r, c.b) - c.g > 0.02:
				pic.set_pixel(x, y, Color(c.r, maxf(c.g, c.r * 0.6), c.g * 0.5, c.a) if warm else Color(c.g, c.g, maxf(c.g, minf(c.b, c.g + 0.15)), c.a))

## สีชมพูจัดคือพื้นหลัง ม่วงของเปลวไฟกับผ้าคลุมน้ำเงินมากกว่าแดงชัดเจน จึงเก็บไว้
static func cut(pic: Image) -> void:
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
