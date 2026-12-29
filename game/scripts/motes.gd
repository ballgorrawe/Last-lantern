class_name Motes
extends Control
## ของลอยในฉาก: สะเก็ดไฟ หิ่งห้อย ใบไม้ ไอคำสาป ละอองแสง ตำแหน่งคิดจากเวลาล้วน ๆ ไม่ต้องจำอะไร

# จำนวน, ความเร็วแนวตั้งต่อวินาที (ลบ = ลอยขึ้น), แกว่ง, ขนาด, สี
const KINDS := {
	"ember": [46, -62.0, 26.0, 7.0, Color("ff9a3c")],
	"firefly": [22, -5.0, 46.0, 9.0, Color("d8ff8a")],
	"leaf": [20, 34.0, 44.0, 7.0, Color("e8853a")],
	"wisp": [28, -26.0, 34.0, 15.0, Color("a86bff")],
	"snow": [90, 46.0, 34.0, 5.0, Color("e8f6ff")],
	"light": [54, -30.0, 20.0, 10.0, Color("ffe7a0")],
}
static var dot: GradientTexture2D

var kind := ""
var clock := 0.0

func _init(what: String) -> void:
	kind = what
	mouse_filter = MOUSE_FILTER_IGNORE
	if kind != "leaf":
		var glow := CanvasItemMaterial.new()
		glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = glow

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

## จุดแสงนุ่ม ๆ ใช้ร่วมกันทุกที่
static func soft() -> GradientTexture2D:
	if dot == null:
		dot = GradientTexture2D.new()
		dot.gradient = Gradient.new()
		dot.gradient.set_color(0, Color.WHITE)
		dot.gradient.set_color(1, Color(1, 1, 1, 0))
		dot.fill = GradientTexture2D.FILL_RADIAL
		dot.fill_from = Vector2(0.5, 0.5)
		dot.fill_to = Vector2(1.0, 0.5)
	return dot

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	var k: Array = KINDS[kind]
	for i in int(k[0]):
		var a := fposmod(i * 0.6180339, 1.0)
		var b := fposmod(i * 0.7548777 + 0.31, 1.0)
		var c := fposmod(i * 0.5698403 + 0.77, 1.0)
		var tall := size.y + 40
		var life := fposmod(b + clock * k[1] * (0.6 + 0.8 * c) / tall, 1.0)
		var at := Vector2(a * size.x + sin(clock * (0.5 + c) + i) * k[2], life * tall - 20)
		# จางเข้าออกที่ขอบบนล่าง และกะพริบคนละจังหวะ
		var color: Color = k[4]
		color.a = minf(1.0, minf(life, 1.0 - life) * 5.0) * (0.55 + 0.45 * sin(clock * (2.0 + 3.0 * c) + i * 1.7)) if kind != "leaf" else 0.85
		var big: float = k[3] * (0.6 + 0.9 * c)
		if kind == "leaf":
			draw_set_transform(at, clock * (0.6 + c) + i, Vector2(1.0, 0.35 + 0.3 * sin(clock * 2.0 + i)))
			draw_colored_polygon(PackedVector2Array([Vector2(-big, 0), Vector2(0, -big * 0.55), Vector2(big, 0), Vector2(0, big * 0.55)]), color.darkened(0.35 * a))
			continue
		draw_texture_rect(soft(), Rect2(at - Vector2(big, big), Vector2(big, big) * 2), false, color)
