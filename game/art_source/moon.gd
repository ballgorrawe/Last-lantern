extends SceneTree
## ไอคอนพระจันทร์เสี้ยว 1 ดวง = 1 คืน รันในโฟลเดอร์เกม: godot --headless -s art_source/moon.gd
func _init() -> void:
	var big := Image.create(384, 384, false, Image.FORMAT_RGBA8)
	for y in 384:
		for x in 384:
			var p := Vector2(x, y)
			# ระยะลึกจากขอบเสี้ยว: ในวงใหญ่แต่นอกวงที่กัดออก
			var deep := minf(170.0 - p.distance_to(Vector2(192, 192)), p.distance_to(Vector2(262, 150)) - 128.0)
			if deep < 0.0:
				continue
			var gold := Color("fff0b0").lerp(Color("d98a1e"), clampf((y - x * 0.4 + 20.0) / 330.0, 0.0, 1.0))
			big.set_pixel(x, y, Color("3a2210") if deep < 20.0 else gold)
	big.resize(96, 96, Image.INTERPOLATE_LANCZOS)
	big.save_png("res://assets/icons/moon.png")
	quit()
