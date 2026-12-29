class_name Puppet
extends Control
## ตัวละครที่ประกอบจากชิ้นส่วน ขยับตามข้อต่อทุกเฟรม: ขาหลัง แขนไกล ขาหน้า ตัว หัว แขนถืออาวุธ
## ใช้เป็นโหนด (ยืนกลางล่างของกรอบ) หรือสั่ง paint() ลงในฉากอื่นก็ได้
## ตัวที่ไม่มีชิ้นส่วน (อัศวิน เด็กหญิง ผู้ลี้ภัย ยาม) ใช้รูปเดิมดัดเป็นตาข่ายให้หายใจและเอนตัว

# กรอบแต่ละชิ้นในรูป: หัว ตัว แขนถืออาวุธ แขนไกล ขา (พิมพ์จาก art_source/parts.gd)
const RECTS := {
	"soldier": [Rect2(6, 6, 89, 115), Rect2(101, 6, 116, 183), Rect2(223, 6, 197, 169), Rect2(426, 6, 104, 158), Rect2(536, 6, 71, 166)],
	"dwarf": [Rect2(6, 6, 100, 146), Rect2(112, 6, 129, 164), Rect2(247, 6, 113, 177), Rect2(366, 6, 74, 151), Rect2(446, 6, 74, 135)],
	"goblin": [Rect2(6, 6, 152, 110), Rect2(164, 6, 107, 179), Rect2(277, 6, 130, 187), Rect2(413, 6, 61, 142), Rect2(480, 6, 74, 138)],
	"skeleton": [Rect2(6, 6, 131, 131), Rect2(143, 6, 134, 169), Rect2(283, 6, 153, 160), Rect2(442, 6, 88, 153), Rect2(536, 6, 62, 153)],
	"bandit": [Rect2(6, 6, 126, 159), Rect2(138, 6, 114, 157), Rect2(258, 6, 112, 142), Rect2(376, 6, 61, 123), Rect2(443, 6, 62, 128)],
	"cursed": [Rect2(6, 6, 102, 127), Rect2(114, 6, 176, 194), Rect2(296, 6, 166, 190), Rect2(468, 6, 61, 153), Rect2(535, 6, 68, 137)],
	"goblin_king": [Rect2(6, 6, 130, 119), Rect2(142, 6, 173, 173), Rect2(321, 6, 140, 170), Rect2(467, 6, 61, 131), Rect2(534, 6, 66, 125)],
	"skeleton_general": [Rect2(6, 6, 106, 116), Rect2(118, 6, 164, 172), Rect2(288, 6, 178, 167), Rect2(472, 6, 40, 136), Rect2(518, 6, 54, 152)],
	"bandit_chief": [Rect2(6, 6, 128, 122), Rect2(140, 6, 137, 163), Rect2(283, 6, 119, 173), Rect2(408, 6, 98, 178), Rect2(512, 6, 64, 115)],
	"black_knight": [Rect2(6, 6, 97, 122), Rect2(109, 6, 167, 191), Rect2(282, 6, 190, 178), Rect2(478, 6, 71, 143), Rect2(555, 6, 65, 130)],
	"farmer": [Rect2(6, 6, 156, 130), Rect2(168, 6, 110, 152), Rect2(284, 6, 155, 136), Rect2(445, 6, 50, 119), Rect2(501, 6, 58, 124)],
	"lumberjack": [Rect2(6, 6, 99, 120), Rect2(111, 6, 110, 155), Rect2(227, 6, 154, 140), Rect2(387, 6, 59, 125), Rect2(452, 6, 62, 127)],
	"wolf": [Rect2(6, 6, 118, 125), Rect2(130, 6, 152, 191), Rect2(288, 6, 148, 148), Rect2(442, 6, 64, 137), Rect2(512, 6, 66, 126)],
	"troll": [Rect2(6, 6, 99, 124), Rect2(111, 6, 169, 204), Rect2(286, 6, 171, 185), Rect2(463, 6, 71, 154), Rect2(540, 6, 80, 152)],
	"witch": [Rect2(6, 6, 123, 165), Rect2(135, 6, 125, 173), Rect2(266, 6, 196, 176), Rect2(468, 6, 62, 133), Rect2(536, 6, 64, 125)],
	"frost_king": [Rect2(6, 6, 106, 169), Rect2(118, 6, 168, 194), Rect2(292, 6, 168, 193), Rect2(466, 6, 70, 150), Rect2(542, 6, 74, 153)],
}
# ข้อต่อ วัดจากมุมของชิ้นนั้น: บนตัว = คอ ไหล่ใกล้ ไหล่ไกล สะโพกใกล้ สะโพกไกล แล้วโคนหัว โคนแขนอาวุธ โคนแขนไกล
const JOINTS := {
	"soldier": [Vector2(63, 15), Vector2(18, 40), Vector2(97, 38), Vector2(36, 148), Vector2(80, 148), Vector2(52, 97), Vector2(60, 23), Vector2(15, 16)],
	"dwarf": [Vector2(62, 8), Vector2(17, 41), Vector2(113, 35), Vector2(32, 136), Vector2(89, 136), Vector2(51, 83), Vector2(56, 27), Vector2(25, 26)],
	"goblin": [Vector2(60, 12), Vector2(18, 42), Vector2(96, 36), Vector2(30, 126), Vector2(78, 126), Vector2(72, 98), Vector2(55, 18), Vector2(18, 17)],
	"skeleton": [Vector2(69, 13), Vector2(22, 34), Vector2(121, 34), Vector2(46, 136), Vector2(94, 136), Vector2(60, 116), Vector2(43, 11), Vector2(21, 10)],
	"bandit": [Vector2(58, 18), Vector2(14, 45), Vector2(100, 42), Vector2(32, 135), Vector2(75, 135), Vector2(63, 122), Vector2(38, 19), Vector2(17, 20)],
	"cursed": [Vector2(106, 22), Vector2(53, 31), Vector2(155, 31), Vector2(80, 142), Vector2(128, 142), Vector2(58, 113), Vector2(38, 26), Vector2(16, 25)],
	"goblin_king": [Vector2(102, 22), Vector2(48, 52), Vector2(150, 58), Vector2(72, 142), Vector2(126, 142), Vector2(54, 108), Vector2(50, 20), Vector2(20, 20)],
	"skeleton_general": [Vector2(113, 19), Vector2(62, 28), Vector2(149, 28), Vector2(95, 130), Vector2(134, 130), Vector2(56, 106), Vector2(47, 10), Vector2(10, 8)],
	"bandit_chief": [Vector2(70, 20), Vector2(22, 50), Vector2(115, 40), Vector2(37, 137), Vector2(85, 137), Vector2(79, 107), Vector2(54, 20), Vector2(55, 26)],
	"black_knight": [Vector2(99, 17), Vector2(51, 29), Vector2(147, 29), Vector2(75, 134), Vector2(123, 134), Vector2(56, 110), Vector2(47, 24), Vector2(25, 28)],
	"farmer": [Vector2(49, 8), Vector2(16, 50), Vector2(88, 50), Vector2(28, 134), Vector2(73, 134), Vector2(76, 120), Vector2(69, 16), Vector2(14, 14)],
	"lumberjack": [Vector2(62, 8), Vector2(15, 38), Vector2(99, 38), Vector2(42, 134), Vector2(87, 134), Vector2(59, 102), Vector2(57, 15), Vector2(17, 15)],
	"wolf": [Vector2(60, 28), Vector2(22, 50), Vector2(128, 50), Vector2(36, 162), Vector2(104, 162), Vector2(50, 102), Vector2(55, 20), Vector2(20, 20)],
	"troll": [Vector2(66, 44), Vector2(24, 66), Vector2(146, 66), Vector2(44, 176), Vector2(110, 176), Vector2(50, 84), Vector2(66, 24), Vector2(22, 24)],
	"witch": [Vector2(66, 26), Vector2(22, 48), Vector2(100, 48), Vector2(36, 146), Vector2(86, 146), Vector2(60, 134), Vector2(88, 22), Vector2(20, 20)],
	"frost_king": [Vector2(68, 34), Vector2(18, 58), Vector2(114, 62), Vector2(44, 172), Vector2(96, 172), Vector2(52, 118), Vector2(60, 24), Vector2(20, 26)],
}
enum {HEAD, BODY, ARM, FAR_ARM, LEG}
const HEAD_ZOOM := 1.15
const ELBOW := 55.0          # จากขอบบนของแขนถึงศอก
const FOLD: Array[float] = [-16.0, -5.0, 5.0, 16.0]   # แนวพับรอบข้อ ที่เหลือเป็นแผ่นแข็ง
const STRIDE := 9.0          # ความเร็วก้าว (เรเดียนต่อวินาที)

static var cuts := {}         # จุดบนรูปของแต่ละชิ้น คิดครั้งเดียว

var puppet := ""             # ชื่อตัว หรือชื่อรูปที่ไม่มีชิ้นส่วน
var clock := randf() * 6.0   # แต่ละตัวหายใจไม่พร้อมกัน
var walk := 0.0
var talk := 0.0
var left := false

func _init(who := "") -> void:
	puppet = who
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	if puppet == "":
		return
	var feet := Vector2(size.x / 2, size.y)
	if RECTS.has(puppet):
		paint(self, puppet, feet, size.y * 0.94, clock, {"walk": walk, "talk": talk, "left": left})
	else:
		var pic := UiKit.trimmed(puppet)
		var tall := minf(size.y, size.x * pic.get_height() / pic.get_width())
		sway(self, pic, Rect2(feet.x - tall * pic.get_width() / pic.get_height() / 2, feet.y - tall, tall * pic.get_width() / pic.get_height(), tall), clock, walk, talk)

## ความสูงตัวในหน่วยของรูป
static func _height(who: String) -> float:
	var r: Array = RECTS[who]
	var j: Array = JOINTS[who]
	return j[5].y * HEAD_ZOOM - j[0].y + j[3].y + r[LEG].size.y * 0.86

## how: walk 0-1 เดินเต็มก้าวแค่ไหน, strike 0-1 ความคืบหน้าของการฟันหนึ่งครั้ง (ฟันโดนที่ 0.55), hurt 0-1 เซหงาย,
## talk 0-1 ขยับมือพูด, turn = ล้มไปข้างหน้ากี่เรเดียน (ลบ = หงายหลัง), pace = ก้าวเร็วกี่เท่า, left = หันซ้าย
static func paint(on: CanvasItem, who: String, feet: Vector2, tall: float, t: float, how := {}, color := Color.WHITE) -> void:
	var r: Array = RECTS[who]
	var j: Array = JOINTS[who]
	var zoom := tall / _height(who)
	var walk: float = how.get("walk", 0.0)
	var hurt: float = how.get("hurt", 0.0)
	var talk: float = how.get("talk", 0.0)
	var strike: float = how.get("strike", 0.0)
	var step: float = t * STRIDE * how.get("pace", 1.0)
	var breath := sin(t * 2.4)

	# เงื้อไปข้างหลัง ฟันลงเร็ว แล้วค่อยคืนท่า
	var wind := smoothstep(0.0, 0.38, strike) * (1.0 - smoothstep(0.42, 0.56, strike))
	var chop := smoothstep(0.42, 0.56, strike) * (1.0 - smoothstep(0.66, 1.0, strike))
	var lean := 0.02 * breath + 0.10 * walk + 0.05 * sin(t * 1.3) * talk - 0.20 * wind + 0.30 * chop - 0.40 * hurt
	var arm := 0.05 * breath - 0.25 + 0.45 * walk * sin(step) - 2.75 * wind - 1.0 * chop + 0.9 * hurt - 0.30 * talk * (0.5 + 0.5 * sin(t * 3.1))
	var elbow := -0.15 - 0.25 * walk + 0.45 * wind + 0.2 * chop - 0.5 * hurt - 0.35 * talk * (0.5 + 0.5 * sin(t * 4.3))
	var far := -0.04 * breath - 0.1 - 0.45 * walk * sin(step) + 0.5 * wind - 0.35 * chop - 1.1 * hurt - 0.45 * talk * (0.5 + 0.5 * sin(t * 2.3 + 1.0))
	var far_elbow := -0.15 - 0.3 * walk - 0.5 * hurt - 0.5 * talk * (0.5 + 0.5 * sin(t * 3.7 + 1.0))
	# ขาข้างที่แกว่งไปข้างหน้างอเข่า ข้างที่ยันพื้นเหยียดตรง
	var legs := [0.55 * walk * -sin(step) + 0.35 * wind + 0.12 - 0.30 * hurt, 0.55 * walk * sin(step) - 0.45 * chop - 0.12 + 0.15 * hurt]
	var knees := [0.95 * walk * maxf(0.0, cos(step)) + 0.25 * wind + 0.4 * hurt, 0.95 * walk * maxf(0.0, -cos(step)) + 0.35 * chop + 0.3 * hurt]
	var head := -lean * 0.6 + 0.025 * sin(t * 1.7) + 0.06 * talk * sin(t * 5.0) - 0.15 * hurt

	# สะโพกอยู่สูงพอให้เท้าที่ต่ำสุดแตะพื้นพอดี
	var shin: float = r[LEG].size.y * 0.42
	var low := 0.0
	for i in 2:
		low = maxf(low, shin * cos(legs[i]) + (r[LEG].size.y * 0.86 - shin) * cos(legs[i] + knees[i]))
	var side := -1.0 if how.get("left", false) else 1.0
	var base := Transform2D(how.get("turn", 0.0) as float, Vector2.ZERO).scaled(Vector2(zoom, zoom))
	if side < 0.0:
		base = Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2.ZERO) * base
	base.origin = feet
	var hips := (j[3] + j[4]) / 2 as Vector2
	# ตัวหมุนรอบสะโพก ของบนตัวทั้งหมดตามไปด้วย
	var body := base * Transform2D(lean, Vector2(0, -low - 2.0 * absf(breath) * (1.0 - walk)))
	var torso := func(p: Vector2) -> Vector2: return body * (p - hips)
	var chest := 1.0 + 0.012 * breath

	if how.get("shadow", true):
		var wide := tall * 0.62
		on.draw_texture_rect(Motes.soft(), Rect2(feet - Vector2(wide / 2, wide * 0.13), Vector2(wide, wide * 0.26)), false, Color(0, 0, 0, 0.45 * color.a))
	var art := UiKit.icon(who + "_parts")
	var dim := color * Color(0.72, 0.70, 0.76)
	var foot := Vector2(r[LEG].size.x * 0.45, r[LEG].size.y * 0.14)
	_limb(on, art, r[FAR_ARM], j[7], Transform2D(far, Vector2.ZERO), body, j[2] - hips, ELBOW, far_elbow, dim)
	for i in [1, 0]:
		# ขาไม่เอนตามตัว
		var hip: Vector2 = j[3 + i] - hips
		_limb(on, art, r[LEG], foot, Transform2D(legs[i], Vector2.ZERO), base * Transform2D(0.0, Vector2(0, -low)), hip, foot.y + shin, knees[i], dim if i == 1 else color)
	# ชายเสื้อกับผ้าคลุมแกว่งตามจังหวะ
	var flutter := (0.03 * sin(t * 2.0) + 0.09 * walk * sin(step * 2.0) + 0.10 * walk + 0.16 * wind - 0.14 * chop)
	_limb(on, art, r[BODY], hips, Transform2D(0.0, Vector2(1.0, chest), 0.0, Vector2.ZERO), body, Vector2.ZERO, hips.y * 0.8, flutter, color)
	_limb(on, art, r[HEAD], j[5], Transform2D(head, Vector2(HEAD_ZOOM, HEAD_ZOOM), 0.0, Vector2.ZERO), body, (j[0] - hips) * Vector2(1.0, chest), INF, 0.0, color)
	_limb(on, art, r[ARM], j[6], Transform2D(arm, Vector2.ZERO), body, j[1] - hips, ELBOW, elbow, color)

## ชิ้นเดียว หมุนรอบ pivot ไปวางที่ joint ส่วนที่ต่ำกว่า bend_at งอเพิ่มอีก bend (ข้อศอก เข่า ชายผ้า)
static func _limb(on: CanvasItem, art: Texture2D, part: Rect2, pivot: Vector2, pose: Transform2D, base: Transform2D, joint: Vector2, bend_at: float, bend: float, color: Color) -> void:
	var key := [art, part]
	if not cuts.has(key):
		var downs := PackedFloat32Array([0.0])
		if is_finite(bend_at):
			for d in FOLD:
				downs.append(clampf(bend_at + d, 0.0, part.size.y))
		downs.append(part.size.y)
		var uvs := PackedVector2Array()
		var corners := PackedInt32Array()
		for i in downs.size():
			for x: float in [0.0, part.size.x]:
				uvs.append((part.position + Vector2(x, downs[i])) / art.get_size())
			if i > 0:
				var k := i * 2 - 2
				corners.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
		cuts[key] = [downs, uvs, corners]
	var cut: Array = cuts[key]
	var points := PackedVector2Array()
	var hinge := Vector2(pivot.x, bend_at)
	for down: float in cut[0]:
		var from := Vector2(0, down) - pivot
		var across := Vector2(part.size.x, 0)
		var turn := bend * smoothstep(-16.0, 16.0, down - bend_at) if down > bend_at - 16.0 else 0.0
		if turn != 0.0:
			from = hinge - pivot + (Vector2(0, down) - hinge).rotated(turn)
			across = across.rotated(turn)
		points.append(from)
		points.append(from + across)
	var place := base * Transform2D(0.0, joint) * pose
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), cut[2], place * points, PackedColorArray([color]), cut[1], PackedInt32Array(), PackedFloat32Array(), art.get_rid())

## รูปเดียวทั้งตัว ดัดเป็นตาข่าย: อกขยายตามลมหายใจ ตัวช่วงบนเอนช้า ๆ ชายผ้าแกว่ง เท้าอยู่กับที่
static func sway(on: CanvasItem, pic: Texture2D, box: Rect2, t: float, walk := 0.0, talk := 0.0, color := Color.WHITE) -> void:
	var art := pic
	var cell := Rect2(Vector2.ZERO, pic.get_size())
	if pic is AtlasTexture:
		art = pic.atlas
		cell = pic.region
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var corners := PackedInt32Array()
	const COLS := 6
	const LINES := 12
	for y in LINES + 1:
		for x in COLS + 1:
			var uv := Vector2(x / float(COLS), y / float(LINES))
			var up := 1.0 - uv.y
			var side := uv.x - 0.5
			var p := uv
			p.x += (0.016 * sin(t * 1.1) + 0.014 * talk * sin(t * 3.0) + 0.030 * walk * sin(t * STRIDE * 0.5)) * up * up
			p.x += side * 0.022 * sin(t * 2.2) * exp(-pow((up - 0.5) * 5.0, 2))                 # อก
			p.y -= (0.013 * sin(t * 2.2) + 0.012 * talk * absf(sin(t * 4.0))) * smoothstep(0.1, 0.6, up)
			p.y -= 0.022 * walk * absf(sin(t * STRIDE * 0.5)) + 0.03 * walk * maxf(0.0, sin(t * STRIDE * 0.5) * side * 2.0) * (1.0 - up)
			p.x += 0.014 * sin(t * 1.9 + uv.y * 4.0) * absf(side) * 2.0 * smoothstep(0.0, 0.15, up) * smoothstep(0.7, 0.3, up)   # ชายผ้า
			points.append(box.position + p * box.size)
			uvs.append((cell.position + uv * cell.size) / art.get_size())
			if x < COLS and y < LINES:
				var i := y * (COLS + 1) + x
				corners.append_array([i, i + 1, i + COLS + 1, i + 1, i + COLS + 2, i + COLS + 1])
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), corners, points, PackedColorArray([color]), uvs, PackedInt32Array(), PackedFloat32Array(), art.get_rid())
