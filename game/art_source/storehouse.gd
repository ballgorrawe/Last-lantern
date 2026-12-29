extends SceneTree
## รูปคลังเก็บของ: บ้านไม้หลังเดิมเอาป้ายเหล้าออก แล้ววางไม้กับอาหารไว้หน้าบ้าน รันในโฟลเดอร์เกม: godot --headless -s art_source/storehouse.gd
func _init() -> void:
	var house := _load("buildings/tavern")
	var w := house.get_width()
	var h := house.get_height()
	for y in range(int(h * 0.45), int(h * 0.80)):   # ป้ายที่ยื่นออกมาทางซ้าย
		for x in int(w * 0.175):
			house.set_pixel(x, y, Color.TRANSPARENT)
	for put in [["icons/logs", 0.36, 0.60, 0.60], ["icons/bread", 0.34, 0.06, 0.64]]:
		var pic := _load(put[0])
		pic = pic.get_region(pic.get_used_rect())
		var size := int(w * put[1])
		pic.resize(size, size * pic.get_height() / pic.get_width(), Image.INTERPOLATE_LANCZOS)
		house.blend_rect(pic, Rect2i(Vector2i.ZERO, pic.get_size()), Vector2i(int(w * put[2]), int(h * put[3])))
	house.save_png("res://assets/buildings/storehouse.png")
	quit()

func _load(name: String) -> Image:
	var i := Image.load_from_file("res://assets/%s.png" % name)
	i.convert(Image.FORMAT_RGBA8)
	return i
