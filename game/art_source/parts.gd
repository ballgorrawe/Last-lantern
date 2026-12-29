extends SceneTree
## ตัดชิ้นส่วนตัวละคร (หัว ตัว แขนถืออาวุธ แขนอีกข้าง ขา) รวมเป็นรูปเดียวต่อตัว ให้ scripts/puppet.gd ประกอบ
## รันในโฟลเดอร์เกม: godot --headless -s art_source/parts.gd แล้วเอาตารางที่พิมพ์ออกมาไปใส่ RECTS ใน puppet.gd
const Cutter := preload("res://art_source/bosses.gd")
const SHEETS := {
	"soldier_dwarf": ["soldier", "dwarf"], "goblin_skeleton": ["goblin", "skeleton"], "bandit_cursed": ["bandit", "cursed"],
	"goblin_king_skeleton_general": ["goblin_king", "skeleton_general"], "bandit_chief_black_knight": ["bandit_chief", "black_knight"],
	"farmer_lumberjack": ["farmer", "lumberjack"], "wolf_troll": ["wolf", "troll"], "witch_frost_king": ["witch", "frost_king"],
}
const USED := [0, 1, 2, 3, 5]   # ขาในแผ่นมีสองข้าง ใช้ข้างที่หันขวาข้างเดียว
const TURN := {"goblin_king": [0, 1], "skeleton_general": [0, 1], "lumberjack": [0, 1], "bandit_chief": [3], "wolf": [0], "troll": [0], "witch": [0], "frost_king": [0]}   # ชิ้นที่วาดหันซ้าย
const ZOOM := 0.6
const GAP := 6

func _init() -> void:
	for sheet_name: String in SHEETS:
		var sheet := Image.load_from_file("res://art_source/parts_%s.jpeg" % sheet_name)
		sheet.convert(Image.FORMAT_RGBA8)
		Cutter.cut(sheet)
		if sheet_name == "witch_frost_king":
			Cutter.unpink(sheet)
		var rows: Array = [[], []]
		for piece: Dictionary in _pieces(sheet):
			rows[0 if piece.rect.get_center().y < sheet.get_height() / 2 else 1].append(piece)
		for r in 2:
			var row: Array = rows[r]
			row.sort_custom(func(a: Dictionary, b: Dictionary): return a.rect.position.x < b.rect.position.x)
			assert(row.size() == 6, "%s row %d has %d pieces" % [sheet_name, r, row.size()])
			_save(SHEETS[sheet_name][r], row)
	quit()

func _save(name: String, row: Array) -> void:
	var pics: Array[Image] = []
	var wide := GAP
	var tall := 0
	for i in USED.size():
		var pic: Image = row[USED[i]].picture
		if i in TURN.get(name, []):
			pic.flip_x()
		pic.resize(roundi(pic.get_width() * ZOOM), roundi(pic.get_height() * ZOOM), Image.INTERPOLATE_LANCZOS)
		pics.append(pic)
		wide += pic.get_width() + GAP
		tall = maxi(tall, pic.get_height())
	var out := Image.create(wide, tall + GAP * 2, false, Image.FORMAT_RGBA8)
	var x := GAP
	var rects: Array[String] = []
	for pic in pics:
		out.blit_rect(pic, Rect2i(Vector2i.ZERO, pic.get_size()), Vector2i(x, GAP))
		rects.append("Rect2(%d, %d, %d, %d)" % [x, GAP, pic.get_width(), pic.get_height()])
		x += pic.get_width() + GAP
	out.fix_alpha_edges()
	out.save_png("res://assets/characters/%s_parts.png" % name)
	print("\t\"%s\": [%s]," % [name, ", ".join(rects)])

## แยกชิ้นที่ไม่ติดกัน ทิ้งเศษเล็ก ๆ
func _pieces(sheet: Image) -> Array:
	var w := sheet.get_width()
	var h := sheet.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var found := []
	for start in w * h:
		if seen[start] or sheet.get_pixel(start % w, start / w).a < 0.2:
			continue
		var stack := PackedInt32Array([start])
		var mine := PackedInt32Array()
		seen[start] = 1
		var box := Rect2i(start % w, start / w, 1, 1)
		while stack:
			var p := stack[-1]
			stack.resize(stack.size() - 1)
			mine.append(p)
			var at := Vector2i(p % w, p / w)
			box = box.expand(at).expand(at + Vector2i.ONE)
			for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var q := at + way
				if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or seen[q.y * w + q.x] or sheet.get_pixelv(q).a < 0.1:
					continue
				seen[q.y * w + q.x] = 1
				stack.append(q.y * w + q.x)
		if mine.size() < 2500:
			continue
		var pic := Image.create(box.size.x, box.size.y, false, Image.FORMAT_RGBA8)
		for p in mine:
			pic.set_pixelv(Vector2i(p % w, p / w) - box.position, sheet.get_pixel(p % w, p / w))
		found.append({"rect": box, "picture": pic})
	return found
