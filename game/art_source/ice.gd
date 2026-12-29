extends SceneTree
## ตัดรูปของด่าน 6 จาก ice.jpeg (4 ช่อง 3 แถว): พื้น 4 แบบ รังศัตรู ประตูน้ำแข็ง กองไฟ ไฟมังกร ก้อนน้ำแข็งที่ทับตัวเลข และเทียน (แรงของวัน)
## และทำรูปยืนของศัตรูใหม่จากชิ้นส่วนของ puppet.gd
## รันในโฟลเดอร์เกม (ต้องมีหน้าจอ): godot -s art_source/ice.gd
const Cutter := preload("res://art_source/bosses.gd")
const SHEET := ["tiles/grass6", "tiles/forest6", "tiles/hill6", "tiles/ice",
	"buildings/nest_wolf", "buildings/nest_troll", "buildings/nest_witch", "buildings/lair6",
	"buildings/bonfire", "icons/card_ember", "icons/frozen", "icons/candle"]
const WARM := ["buildings/bonfire", "icons/card_ember", "icons/candle"]
const STANDING := ["wolf", "troll", "witch", "frost_king"]
const WIDE := 152   # กว้างเท่าพื้นของด่านอื่น
const SIDE := 256

func _initialize() -> void:
	var sheet := Image.load_from_file("res://art_source/ice.jpeg")
	sheet.convert(Image.FORMAT_RGBA8)
	var cell := Vector2i(sheet.get_width() / 4, sheet.get_height() / 3)
	for i in SHEET.size():
		var pic := sheet.get_region(Rect2i(Vector2i(i % 4, i / 4) * cell, cell))
		Cutter.cut(pic)
		Cutter.unpink(pic, SHEET[i] in WARM)
		pic = pic.get_region(pic.get_used_rect())
		if SHEET[i].begins_with("tiles"):
			pic.resize(WIDE, roundi(pic.get_height() * WIDE / float(pic.get_width())), Image.INTERPOLATE_LANCZOS)
			pic.save_png("res://assets/%s.png" % SHEET[i])
		else:
			_stand(pic, SHEET[i])
		print(SHEET[i], " ", pic.get_size())
	_four_candles()
	var view := SubViewport.new()
	view.size = Vector2i(512, 512)
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	for who: String in STANDING:
		if not Puppet.RECTS.has(who):
			continue
		var actor := Puppet.new(who)
		actor.set_process(false)
		actor.clock = 0.0
		actor.size = Vector2(440, 440)
		actor.position = Vector2(36, 50)
		view.add_child(actor)
		for i in 4:
			await process_frame
		var pic := view.get_texture().get_image()
		pic.convert(Image.FORMAT_RGBA8)
		_stand(pic.get_region(pic.get_used_rect()), "characters/" + who)
		actor.free()
	quit()

## รูปการ์ด "เทียนเล่มที่สี่": เทียนสี่เล่มสูงต่ำไม่เท่ากัน
func _four_candles() -> void:
	var one := Image.load_from_file("res://assets/icons/candle.png")
	one = one.get_region(one.get_used_rect())
	var out := Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	for spot: Vector3 in [Vector3(96, 0.62, 226), Vector3(160, 0.55, 230), Vector3(62, 0.46, 246), Vector3(128, 0.5, 252)]:   # กลาง, ขนาด, พื้น
		var pic := one.duplicate() as Image
		pic.resize(roundi(one.get_width() * spot.y), roundi(one.get_height() * spot.y), Image.INTERPOLATE_LANCZOS)
		out.blend_rect(pic, Rect2i(Vector2i.ZERO, pic.get_size()), Vector2i(roundi(spot.x - pic.get_width() / 2.0) + 12, roundi(spot.z) - pic.get_height()))
	out.save_png("res://assets/icons/card_fourth.png")

## ย่อลงผืน 256 ยืนชิดล่าง
func _stand(pic: Image, path: String) -> void:
	var zoom := (SIDE - 8.0) / maxi(pic.get_width(), pic.get_height())
	pic.resize(roundi(pic.get_width() * zoom), roundi(pic.get_height() * zoom), Image.INTERPOLATE_LANCZOS)
	var out := Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	out.blit_rect(pic, Rect2i(Vector2i.ZERO, pic.get_size()), Vector2i((SIDE - pic.get_width()) / 2, SIDE - 4 - pic.get_height()))
	out.save_png("res://assets/%s.png" % path)
