extends SceneTree
## ป่าและภูเขาในหมอก: ยอดโผล่พ้นทะเลหมอก รันในโฟลเดอร์เกม: godot --headless -s art_source/fog_tiles.gd
func _init() -> void:
	var dir: String = "res://assets/tiles/"
	for pair in [["forest", 0.5, 34.0, 84.0], ["hill", 0.42, 30.0, 74.0]]:
		var top := Image.load_from_file(dir + pair[0] + ".png")
		var deck := Image.load_from_file(dir + "fog3.png")
		top.convert(Image.FORMAT_RGBA8)
		deck.convert(Image.FORMAT_RGBA8)
		var out := Image.create(top.get_width(), top.get_height(), false, Image.FORMAT_RGBA8)
		var drop := top.get_height() - deck.get_height()
		out.blit_rect(deck, Rect2i(0, 0, deck.get_width(), deck.get_height()), Vector2i(0, drop))
		for y in out.get_height():
			# ขอบหมอกเป็นคลื่น ไม่ตัดตรง
			for x in out.get_width():
				var c := top.get_pixel(x, y)
				var line: float = y + 7.0 * sin(x * 0.12) + 4.0 * sin(x * 0.31 + 1.0)
				c = Color(c.lerp(Color("a9bdd4"), pair[1]), c.a * (1.0 - smoothstep(pair[2], pair[3], line)))
				out.set_pixel(x, y, out.get_pixel(x, y).blend(c))
		out.save_png(dir + "fog_" + pair[0] + ".png")
	quit()
