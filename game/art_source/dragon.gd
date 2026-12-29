extends SceneTree
## ตัดชิ้นส่วนมังกร: ตัว ปีก ไฟ และรูปหัวสำหรับปุ่ม ตัวเกมประกอบชิ้นใน scripts/dragon.gd
## รันในโฟลเดอร์เกม: godot --headless -s art_source/dragon.gd
const Cutter := preload("res://art_source/bosses.gd")
const Rig := preload("res://scripts/dragon.gd")
const FINE := 0.7   # ย่อจากต้นฉบับ พอดีกับขนาดบนจอ

func _init() -> void:
	for id: String in ["body", "wing"]:
		var pic := _load(id)
		Cutter.cut(pic)
		_save(pic.get_region(Rig.PARTS[id]), "dragon_" + id)
	var fire := _load("fire").get_region(Rect2i(672, 0, 672, 756))   # ใช้แค่ครึ่งขวา
	for y in fire.get_height():
		for x in fire.get_width():
			var c := fire.get_pixel(x, y)
			var a := maxf(c.r, maxf(c.g, c.b))   # พื้นดำ: ยิ่งมืดยิ่งใส
			a = clampf((a - 0.06) / 0.94, 0.0, 1.0)
			var thin := smoothstep(0.0, 300.0, x) * smoothstep(0.0, 90.0, minf(y, 755 - y))   # ขอบเปลวจางหาย ไม่ขาดเป็นเส้นตรง
			var half := lerpf(34.0, 400.0, smoothstep(672.0, 250.0, x))   # บีบเป็นกรวย ต้นเปลวแคบเท่าปาก
			thin *= 1.0 - smoothstep(half * 0.65, half, absf(y - 390.0))
			fire.set_pixel(x, y, Color(c.r / maxf(a, 0.05), c.g / maxf(a, 0.05), c.b / maxf(a, 0.05), a * thin).clamp())
	_save(fire, "dragon_flame")
	var head := _load("whole")
	Cutter.cut(head)
	head = head.get_region(Rect2i(95, 205, 310, 310))
	for y in 310:   # คอจางหายไปทางขวา
		for x in range(215, 310):
			var c := head.get_pixel(x, y)
			c.a *= 1.0 - (x - 215) / 95.0
			head.set_pixel(x, y, c)
	head.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	head.save_png("res://assets/characters/dragon.png")
	quit()

func _load(id: String) -> Image:
	var pic := Image.load_from_file("res://art_source/dragon_%s.jpeg" % id)
	pic.convert(Image.FORMAT_RGBA8)
	return pic

func _save(pic: Image, name: String) -> void:
	pic.resize(roundi(pic.get_width() * FINE), roundi(pic.get_height() * FINE), Image.INTERPOLATE_LANCZOS)
	pic.save_png("res://assets/characters/%s.png" % name)
	print(name, " ", pic.get_size())
