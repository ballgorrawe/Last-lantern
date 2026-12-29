extends SceneTree
## สร้างโลโก้ ไอคอน และกรอบแถบโหลด จากรูปและฟอนต์ที่มี: godot -s art_source/logo.gd (ต้องมีจอ ห้ามใส่ --headless)
## ได้ assets/ui/logo.png, assets/ui/icon.png, assets/ui/load_bar.png

var here := ProjectSettings.globalize_path("res://")

func _initialize() -> void:
	(await _shoot(Vector2i(1000, 540), _logo)).save_png(here + "assets/ui/logo.png")
	(await _shoot(Vector2i(512, 512), _icon)).save_png(here + "assets/ui/icon.png")
	var bar := Image.load_from_file(here + "art_source/ui_frames.jpeg").get_region(Rect2i(772, 599, 523, 93))
	bar.convert(Image.FORMAT_RGBA8)
	for i in bar.get_width() * bar.get_height():
		var p := Vector2i(i % bar.get_width(), i / bar.get_width())
		var c := bar.get_pixelv(p)
		if minf(c.r, c.b) - c.g > 0.16:   # ฉากหลังสีชมพูและขอบที่ชมพูปน
			bar.set_pixelv(p, Color.TRANSPARENT)
	bar.save_png(here + "assets/ui/load_bar.png")
	quit()

func _shoot(size: Vector2i, draw: Callable) -> Image:
	var v := SubViewport.new()
	v.size = size
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	draw.call(v)
	for i in 4:
		await process_frame
	RenderingServer.force_draw()
	var pic := v.get_texture().get_image()
	pic.convert(Image.FORMAT_RGBA8)
	v.queue_free()
	return pic

func _logo(v: Node) -> void:
	_picture(v, "assets/ui/emblem.png", Rect2(270, 0, 460, 409))
	_picture(v, "assets/ui/ribbon.png", Rect2(238, 398, 524, 141))
	_words(v, "LAST LANTERN", "Chonburi-Regular", 112, Vector2(500, 338))
	var small := _text(v, "แสงสุดท้ายในหมอก", "Chonburi-Regular", 32, Vector2(500, 446))
	small.add_theme_color_override("font_color", Color("fff0cf"))
	small.add_theme_color_override("font_outline_color", Color("5a1510"))
	small.add_theme_constant_override("outline_size", 8)

func _icon(v: Node) -> void:
	var back := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color("4a2c78"))
	g.gradient.set_color(1, Color("120a20"))
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.05, 0.9)
	back.texture = g
	back.size = Vector2(512, 512)
	v.add_child(back)
	_glow(v, Vector2(256, 290), 270, Color(1.0, 0.6, 0.18, 0.9))
	_picture(v, "assets/icons/lantern.png", Rect2(6, 0, 500, 500))

func _picture(v: Node, path: String, box: Rect2) -> void:
	var pic := Image.load_from_file(here + path)
	pic.resize(int(box.size.x), int(box.size.y), Image.INTERPOLATE_LANCZOS)
	var t := TextureRect.new()
	t.texture = ImageTexture.create_from_image(pic)
	t.position = box.position
	v.add_child(t)

func _glow(v: Node, at: Vector2, reach: float, color: Color) -> void:
	var g := GradientTexture2D.new()
	g.width = 256
	g.height = 256
	g.gradient = Gradient.new()
	g.gradient.set_color(0, color)
	g.gradient.set_color(1, Color(color, 0.0))
	g.gradient.add_point(0.45, Color(color, color.a * 0.3))
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	var t := TextureRect.new()
	t.texture = g
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.position = at - Vector2(reach, reach)
	t.size = Vector2(reach, reach) * 2
	v.add_child(t)

func _text(v: Node, words: String, font: String, size: int, center: Vector2) -> Label:
	var f := FontFile.new()
	f.load_dynamic_font(here + "fonts/%s.ttf" % font)
	var l := Label.new()
	l.text = words
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = Vector2(1000, size * 1.6)
	l.position = center - l.size / 2
	v.add_child(l)
	return l

## ตัวหนังสือทองหล่อ: เงา ขอบเข้ม ขอบทองแดง แล้วหน้าทองไล่สี
func _words(v: Node, words: String, font: String, size: int, center: Vector2) -> void:
	for layer: Array in [[Color(0, 0, 0, 0.55), 40, Vector2(0, 12)], [Color("1c0d06"), 38, Vector2.ZERO], [Color("6b3412"), 24, Vector2(0, 5)], [Color("c47a28"), 18, Vector2.ZERO], [Color("3a1a08"), 8, Vector2.ZERO]]:
		var l := _text(v, words, font, size, center + layer[2])
		l.add_theme_color_override("font_color", layer[0])
		l.add_theme_color_override("font_outline_color", layer[0])
		l.add_theme_constant_override("outline_size", layer[1])
	var face := _text(v, words, font, size, center)
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform float top; uniform float tall;
varying float y;
void vertex() { y = (VERTEX.y - top) / tall; }
void fragment() {
	vec3 light = vec3(1.0, 0.95, 0.72); vec3 gold = vec3(1.0, 0.76, 0.28); vec3 deep = vec3(0.80, 0.40, 0.10); vec3 rim = vec3(1.0, 0.70, 0.30);
	vec3 c = y < 0.45 ? mix(light, gold, y / 0.45) : y < 0.52 ? mix(gold, deep, (y - 0.45) / 0.07) : mix(deep, rim, (y - 0.52) / 0.48);
	COLOR = vec4(c, texture(TEXTURE, UV).a);
}"""
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("top", face.size.y / 2 - size * 0.36)
	m.set_shader_parameter("tall", size * 0.78)
	face.material = m
