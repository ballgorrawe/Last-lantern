class_name Dragon
extends Control
## มังกรประกอบจากชิ้นส่วน: ปีกหลัง ตัว ปีกหน้า ไฟ แต่ละชิ้นดัดเป็นตาข่ายให้คอ หาง และปีกขยับ
## ใช้เป็นโหนด (ยืนกลางล่างของกรอบ) หรือสั่ง paint() ลงในฉากอื่นก็ได้

# ตำแหน่งทั้งหมดในไฟล์นี้วัดเป็นจุดของรูปต้นฉบับ 1344x756
const PARTS := {"body": Rect2i(96, 200, 1184, 540), "wing": Rect2i(496, 34, 756, 404)}
const FEET := Vector2(660, 722)      # พื้นใต้ตัว
const TALL := 690.0                  # จากพื้นถึงปลายปีก
const NECK := Vector2(560, 440)
const TAIL := Vector2(860, 500)
const SHOULDER := Vector2(548, 392)
const MOUTH := Vector2(168, 432)
const FLAME := Vector2(664, 390)    # ต้นเปลวในรูปไฟ
const GRID := Vector2i(24, 12)

var clock := 0.0

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	paint(self, Vector2(size.x / 2, size.y), size.y / TALL, clock)

## feet = จุดที่ยืน, zoom = ขนาดเทียบรูปต้นฉบับ, rage 0 ถึง 1 = เงื้อคอแล้วพ่นไฟ, limp 0 ถึง 1 = หมดแรง ปีกตก
static func paint(on: CanvasItem, feet: Vector2, zoom: float, t: float, color := Color.WHITE, rage := 0.0, limp := 0.0) -> void:
	var place := func(p: Vector2) -> Vector2: return feet + (p - FEET) * zoom
	var flap := (0.5 + 0.5 * sin(t * 2.0)) * (1.0 - limp)
	# ปีกหลังใช้รูปเดียวกับปีกหน้า กลับด้าน เล็กกว่า และมืดกว่า
	_sheet(on, "wing", func(p: Vector2) -> Vector2:
		var d := _wing(p, 1.0 - flap * 0.8, limp) - SHOULDER
		return place.call(SHOULDER + Vector2(-20, -34) + Vector2(-d.x, d.y) * 0.8), color * Color(0.42, 0.36, 0.42))
	_sheet(on, "body", func(p: Vector2) -> Vector2: return place.call(_body(p, t, rage, limp)), color)
	_sheet(on, "wing", func(p: Vector2) -> Vector2: return place.call(_wing(p, flap, limp) + _breath(SHOULDER, t)), color)

## ปากอยู่ตรงไหนบนจอ
static func mouth(feet: Vector2, zoom: float, t: float, rage := 0.0) -> Vector2:
	return feet + (_body(MOUTH, t, rage, 0.0) - FEET) * zoom

## ไฟจากปากไปถึงเป้า สองชั้นไหลสวนกันให้ดูลุกอยู่ตลอด power 0 ถึง 1
static func breathe(on: CanvasItem, from: Vector2, to: Vector2, t: float, power: float) -> void:
	var fire := UiKit.icon("dragon_flame")
	var way := (from - to).angle()
	var reach := from.distance_to(to) * 1.35 * power / 672.0
	for i in 2:
		var puff := 1.0 + 0.09 * sin(t * (21.0 + i * 8) + i * 2)
		var turn := 1.0 if i == 0 else -1.0
		on.draw_set_transform(from, way + 0.05 * sin(t * 17.0 + i), Vector2(reach * puff, reach * turn * (0.62 - i * 0.2) * (2.0 - puff)))
		on.draw_texture_rect(fire, Rect2(-FLAME, Vector2(672, 756)), false, Color(1, 1, 1, minf(1.0, power * 1.6) * (1.0 - i * 0.25)))
	var glow := 90.0 * power
	on.draw_set_transform(Vector2.ZERO)
	on.draw_texture_rect(Motes.soft(), Rect2(from - Vector2(glow, glow) / 2, Vector2(glow, glow)), false, Color(1.0, 0.8, 0.4, 0.8 * power))

static func _breath(p: Vector2, t: float) -> Vector2:
	return Vector2(0, -7.0 * sin(t * 1.6) * clampf((600.0 - p.y) / 160.0, 0.0, 1.0) * smoothstep(1000.0, 620.0, p.x))

## คอกับหัวงอจากโคนคอ หางแกว่งเป็นคลื่น เท้าอยู่กับที่
static func _body(p: Vector2, t: float, rage: float, limp: float) -> Vector2:
	var q := p + _breath(p, t)
	var neck := smoothstep(560.0, 210.0, p.x) * smoothstep(610.0, 520.0, p.y)
	if neck > 0.0:
		# ก่อนพ่นไฟเงยขึ้น พ่นแล้วพุ่งคอไปข้างหน้า
		var lift := 0.05 * sin(t * 1.25) + 0.42 * sin(minf(rage * 2.0, 1.0) * PI) - 0.10 * rage - 0.5 * limp
		q = NECK + (q - NECK).rotated(lift * neck) + Vector2(-46.0 * rage * neck, 0)
	var tail := smoothstep(860.0, 1270.0, p.x) * smoothstep(690.0, 640.0, p.y)
	if tail > 0.0:
		q = TAIL + (q - TAIL).rotated((0.11 * sin(t * 1.4 - tail * 2.2) + 0.16 * rage) * tail * (1.0 - limp))
	return q

## ยิ่งไกลไหล่ยิ่งงอมาก ปีกจึงโบกเหมือนผืนหนัง
static func _wing(p: Vector2, flap: float, limp: float) -> Vector2:
	var d := p - SHOULDER
	var far := clampf(d.length() / 700.0, 0.0, 1.0)
	return SHOULDER + (d * Vector2(1.0, 1.0 - 0.12 * flap)).rotated((-0.10 + 0.24 * flap) * (0.35 + far) + 0.55 * limp)

static func _sheet(on: CanvasItem, id: String, warp: Callable, color: Color) -> void:
	var part := Rect2(PARTS[id])
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var corners := PackedInt32Array()
	for y in GRID.y + 1:
		for x in GRID.x + 1:
			var uv := Vector2(x, y) / Vector2(GRID)
			uvs.append(uv)
			points.append(warp.call(part.position + part.size * uv))
			if x < GRID.x and y < GRID.y:
				var i := y * (GRID.x + 1) + x
				corners.append_array([i, i + 1, i + GRID.x + 1, i + 1, i + GRID.x + 2, i + GRID.x + 1])
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), corners, points, PackedColorArray([color]), uvs, PackedInt32Array(), PackedFloat32Array(), UiKit.icon("dragon_" + id).get_rid())
