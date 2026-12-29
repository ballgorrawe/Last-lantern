class_name Story
extends Control
## ฉากเล่าเรื่อง: ตัวละครเดินเข้าฉาก พูดพร้อมเสียงพากย์ ตัวหนังสือค่อย ๆ ขึ้น แตะที่ไหนก็ไปต่อ

signal finished
signal alone   # ขอเล่นเอง ไม่เรียนต่อ

# รูป ชื่อ คำพูด (ขึ้นบรรทัดเอง เว็บตัดคำไทยไม่ได้) เสียงของบรรทัดที่ n คือ voice/<ชื่อฉาก>_<n>.wav
const TALES := {
	"t1": [
		["knight", "อัศวินเฝ้าตะเกียง", "แผ่นดินนี้เคยสว่างไสว\nมีเมืองหลวง มีผู้คน มีพระราชา"],
		["knight", "อัศวินเฝ้าตะเกียง", "แล้วคืนหนึ่ง มังกรเผาเมืองหลวง\nหมอกคำสาปไหลมากลืนทุกอย่าง"],
		["knight", "อัศวินเฝ้าตะเกียง", "เหล่าปีศาจตั้งฐานอยู่ในหมอกนั้น\nคนที่เดินเข้าไป ไม่เคยได้กลับมา"],
		["refugee", "ชาวบ้าน", "พวกเราหนีมาจนถึงกองไฟกองนี้\nมันคือแสงสุดท้ายที่เหลืออยู่"],
		["knight", "อัศวินเฝ้าตะเกียง", "และเจ้าคืออัศวินฝึกหัดคนสุดท้าย\nช่วยข้าเปิดหมอก แล้วล้มราชาก็อบลิน"],
		["refugee", "ชาวบ้าน", "พวกเราจะปลูกข้าว ตัดไม้ให้\nขอแค่อย่าให้ไฟกองนี้ดับ"],
	],
	"l1": [
		["refugee", "ชาวบ้าน", "เมื่อคืนมีเสียงคำรามใกล้ค่ายมาก\nในหมอกต้องมีฐานศัตรูซ่อนอยู่แน่"],
		["knight", "อัศวินเฝ้าตะเกียง", "หมอกหลอกตาเราได้ แต่ตัวเลขไม่หลอก\nมันคือรอยเท้าศัตรู ข้าจะสอนเจ้าอ่าน"],
	],
	"l2": [
		["refugee", "ชาวบ้าน", "ฐานมันแตกแล้ว! แสงไฟไปถึงตรงนั้น\nข้าเพิ่งเคยเห็นหมอกถอยเป็นครั้งแรก"],
		["knight", "อัศวินเฝ้าตะเกียง", "พวกที่เหลือจะกลับมาแก้แค้นแน่\nเราต้องมีไม้ ไว้สร้างและซ่อมค่าย"],
	],
	"l3": [
		["refugee", "ชาวบ้าน", "ถ้าพวกมันมาถึงกองไฟ...\nใครจะปกป้องพวกเราล่ะ"],
		["knight", "อัศวินเฝ้าตะเกียง", "เจ้ากับข้านี่แหละ มารวบรวมทหารกัน\nแต่ก่อนอื่น ส่องหาก่อนว่ามันอยู่ไหน"],
	],
	"t2": [
		["knight", "อัศวินเฝ้าตะเกียง", "เมืองแรกปลอดภัยแล้ว ทหารส่วนใหญ่\nอยู่เฝ้าที่นั่น มีสามคนมากับเรา"],
		["girl", "เด็กหญิง", "ข้าเห็นแสงไฟ เลยเดินตามมา\nขออยู่ด้วยได้ไหม"],
		["knight", "อัศวินเฝ้าตะเกียง", "เด็กคนเดียวกลางหมอก?\nแล้วตราที่เจ้าถือ... นั่นตราราชวงศ์"],
		["dwarf", "ช่างตีเหล็กคนแคระ", "มีไฟ มีคน ก็ต้องมีค้อน!\nหาเหล็กมา ข้าจะช่วยรบเอง"],
	],
	"t3": [
		["refugee", "ชาวบ้าน", "โจรยึดหมู่บ้านของเราไว้\nช่วยพวกเราด้วย!"],
		["girl", "เด็กหญิง", "ท่านอัศวิน ทำไมหมอก\nถึงไม่เคยทำร้ายข้าเลย"],
		["knight", "อัศวินเฝ้าตะเกียง", "ข้าก็สงสัยเหมือนกัน...\nอยู่ใกล้แสงตะเกียงไว้นะ"],
	],
	"t4": [
		["cursed", "อัศวินต้องสาป", "ข้าเคยเป็นองครักษ์ของพระราชา\nก่อนที่หมอกจะมา"],
		["cursed", "อัศวินต้องสาป", "เมื่อเจ้าหญิงสิ้นใจ พระราชาทำสัญญา\nกับมังกร แลกชีวิตนางคืนมา"],
		["girl", "เด็กหญิง", "เจ้าหญิงองค์นั้น...\nถือตราแบบเดียวกับข้าหรือเปล่า"],
	],
	"t5": [
		["girl", "เจ้าหญิง", "ข้าจำได้แล้ว\nหมอกนี้คือลมหายใจของข้าเอง"],
		["knight", "อัศวินเฝ้าตะเกียง", "ถ้ามังกรล้ม ชะตาของหมอก\nจะอยู่ในมือพวกเรา"],
		["girl", "เจ้าหญิง", "ไปกันเถอะ\nมีท่านอยู่ ข้าไม่กลัวแล้ว"],
	],
	# หลังล้มบอสแต่ละด่าน
	"w1": [
		["refugee", "ชาวบ้าน", "ราชาก็อบลินล้มแล้ว!\nคืนนี้พวกเราจะได้นอนหลับเสียที"],
		["knight", "อัศวินเฝ้าตะเกียง", "หมอกถอยไปแล้ว แต่ข้างหน้ายังมืด\nพักให้พอ แล้วเราจะไปต่อ"],
	],
	"w2": [
		["dwarf", "ช่างตีเหล็กคนแคระ", "แม่ทัพกองเป็นกระดูกแล้ว!\nค้อนข้าได้พักเสียที"],
		["girl", "เด็กหญิง", "ก่อนล้มลง เขาก้มหัวให้ข้า\nทำไมกันนะ"],
	],
	"w3": [
		["refugee", "ชาวบ้าน", "หมู่บ้านเป็นของพวกเราอีกครั้ง\nขอบคุณท่านอัศวิน"],
		["girl", "เด็กหญิง", "หัวหน้าโจรเห็นตราของข้า\nแล้วเขาก็หน้าซีด... เขารู้อะไรนะ"],
	],
	"w4": [
		["cursed", "อัศวินต้องสาป", "อัศวินดำได้พักแล้ว\nแต่สัญญากับมังกรยังไม่จบ"],
		["girl", "เด็กหญิง", "งั้นเราไปหามังกรกัน\nข้าอยากรู้ว่าข้าเป็นใคร"],
	],
	"end": [
		["girl", "เจ้าหญิง", "มังกรล้มแล้ว...\nแต่ถ้าหมอกหายไป ข้าก็จะหายไปด้วย"],
		["girl", "เจ้าหญิง", "ท่านเลือกเถอะ\nข้าเชื่อใจท่าน"],
	],
	"free": [["girl", "เจ้าหญิง", "ขอบคุณนะ ท่านอัศวิน\nแสงเช้าอุ่นจัง"]],
	"keep": [["girl", "เจ้าหญิง", "งั้นตะเกียงดวงนี้\nข้าจะช่วยท่านเฝ้าเอง"]],
	"dawn": [
		["knight", "อัศวินเฝ้าตะเกียง", "ตะเกียงดวงนี้จุดจากไฟมังกร\nมันเก็บหมอกไว้ข้างในได้"],
		["girl", "เจ้าหญิง", "ลมหายใจของข้า... อยู่ในตะเกียง\nข้ายังอยู่ และฟ้าก็สว่างแล้ว"],
		["knight", "อัศวินเฝ้าตะเกียง", "งั้นเรากลับบ้านกันเถอะ\nครั้งนี้ไม่ต้องมีใครเฝ้าไฟอีก"],
	],
}
# สีของฉาก
const MOOD := {"t1": Color("ff9a6b"), "l1": Color("a9b8ff"), "l2": Color("ffd59a"), "l3": Color("c8a6ff"), "t2": Color("a9b8ff"), "t3": Color("ffb27a"), "t4": Color("9a8cff"),
	"t5": Color("ff8a7a"), "w1": Color("a9b8ff"), "w2": Color("a9b8ff"), "w3": Color("ffb27a"), "w4": Color("9a8cff"), "end": Color("c8b6ff"), "free": Color("ffe9b0"), "keep": Color("9fb6e8"), "dawn": Color("fff0c8")}
# ภาพฉากหลัง ฉากที่ไม่มีในนี้ใช้หมอกย้อมสีตาม MOOD
const PLACES := {"t1": "city", "l1": "camp", "l2": "camp", "l3": "camp", "t2": "camp", "t3": "village", "t4": "castle", "w1": "camp", "w2": "camp", "w3": "village", "w4": "castle", "keep": "camp"}
const FLOOR := 0.84            # เส้นที่ตัวละครยืน วัดจากบนลงล่างของภาพฉาก
const DRAGON := ["t1", "t5"]   # ฉากที่มีเงามังกรบินอยู่ข้างหลัง
const IN_LESSON := ["l1", "l2", "l3"]   # ฉากคั่นในบทสอน มีปุ่มให้เลิกเรียนได้
const LETTERS := 26.0          # ตัวหนังสือต่อวินาที
const TALL := 215.0

var scene := ""
var at := -1
var clock := 0.0
var shaking := 0.0   # จอสั่นอีกกี่วินาที
var look := 0.0      # กล้องหันไปทางไหน -1 ขวา ถึง 1 ซ้าย
var zoomed := 0.0    # กล้องเดินเข้าใกล้แล้วแค่ไหน
var typed := 0.0
var actor := TextureRect.new()
var other := TextureRect.new()   # คนที่พูดก่อนหน้า ยืนฟัง
var sky: TextureRect
var mists: Array[TextureRect] = []
var dragon: TextureRect
var who: Label
var words: Label
var next_button: Button

func _init(name_of_scene: String) -> void:
	scene = name_of_scene

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	clip_contents = true
	if PLACES.has(scene):
		var dark := ColorRect.new()
		dark.color = Color("0b0a10")
		dark.mouse_filter = MOUSE_FILTER_IGNORE
		dark.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		add_child(dark)
		sky = UiKit.image(self, "res://assets/backgrounds/story_%s.jpg" % PLACES[scene], Vector2.ZERO)
		sky.stretch_mode = TextureRect.STRETCH_SCALE
		sky.mouse_filter = MOUSE_FILTER_IGNORE
	else:
		sky = _layer("res://assets/backgrounds/menu.jpg", MOOD[scene])
	if scene in DRAGON:
		dragon = UiKit.image(self, "res://assets/characters/dragon.png", Vector2(300, 300))
		dragon.modulate = Color(0.12, 0.05, 0.1, 0.75)
		dragon.mouse_filter = MOUSE_FILTER_IGNORE
	for i in 2:
		mists.append(_layer("res://assets/backgrounds/fog.png", Color(1, 1, 1, 0.22 if PLACES.has(scene) else 0.5)))
	for a: TextureRect in [other, actor]:
		a.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		a.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		a.size = Vector2(TALL, TALL)
		a.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(a)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.box("window", 26, 28))
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(frame)
	frame.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	frame.offset_left = 70
	frame.offset_right = -70
	frame.offset_top = -148
	frame.offset_bottom = -6
	frame.grow_vertical = GROW_DIRECTION_BEGIN
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	frame.add_child(row)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	text.mouse_filter = MOUSE_FILTER_IGNORE
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	who = UiKit.label(text, 18, "", Color("b02a1a"))
	words = UiKit.label(text, 19)
	var choices := VBoxContainer.new()
	choices.alignment = BoxContainer.ALIGNMENT_CENTER
	choices.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(choices)
	next_button = UiKit.button(choices, "ต่อไป", advance, Vector2(130, 46))
	UiKit.set_gold(next_button, true)
	if scene in IN_LESSON:
		UiKit.button(choices, "ขอเล่นเอง", alone.emit, Vector2(130, 40))
	var leave := UiKit.button(self, "ข้ามเรื่อง", finished.emit, Vector2(130, 42))
	leave.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	leave.offset_left = -142
	leave.offset_right = -12
	leave.offset_top = 10
	leave.offset_bottom = 52
	if scene.begins_with("t"):
		_title(int(scene.substr(1)))
	_say(0)

## ชื่อด่านลอยขึ้นกลางฟ้าแล้วจางไป ไม่ขวางการแตะ
func _title(stage: int) -> void:
	var sign := VBoxContainer.new()
	sign.mouse_filter = MOUSE_FILTER_IGNORE
	sign.add_theme_constant_override("separation", -4)
	add_child(sign)
	sign.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	sign.offset_top = 14
	for line: Array in [["ด่าน %d" % stage, 18, Color("ffeccb")], [Game.STAGES[stage].name, 38, UiKit.GOLD]]:
		var l := UiKit.label(sign, line[1], line[0], line[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", UiKit.title_font())
		l.add_theme_constant_override("outline_size", 10)
		l.add_theme_color_override("font_outline_color", Color("1c0f08"))
	sign.modulate.a = 0.0
	var t := sign.create_tween()
	t.tween_property(sign, "modulate:a", 1.0, 0.7)
	t.tween_interval(2.2)
	t.tween_property(sign, "modulate:a", 0.0, 0.9)
	t.tween_callback(sign.queue_free)

func _layer(path: String, color: Color) -> TextureRect:
	var t := UiKit.image(self, path, Vector2.ZERO)
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	t.mouse_filter = MOUSE_FILTER_IGNORE
	t.modulate = color
	return t

## แตะครั้งแรกให้ตัวหนังสือขึ้นครบ แตะอีกครั้งไปบรรทัดถัดไป
func advance() -> void:
	if words.visible_characters >= 0:   # ยังขึ้นไม่ครบ
		typed = INF
		words.visible_characters = -1
		return
	_say(at + 1)

func _say(n: int) -> void:
	var lines: Array = TALES[scene]
	if n >= lines.size():
		finished.emit()
		return
	var changed: bool = n == 0 or lines[n][0] != lines[n - 1][0]
	if changed and n > 0:
		other.texture = actor.texture
	at = n
	actor.texture = UiKit.trimmed(lines[n][0])
	if changed:
		clock = 0.0
	who.text = lines[n][1]
	words.text = lines[n][2]
	words.visible_characters = 0
	typed = 0.0
	Sound.speak("%s_%d" % [scene, n])
	if scene in DRAGON and "มังกร" in lines[n][2]:
		Sound.play("roar")
		shaking = 0.8

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()

func _process(delta: float) -> void:
	clock += delta
	typed += delta * LETTERS
	words.visible_characters = -1 if typed >= words.text.length() else int(typed)
	var t := Time.get_ticks_msec() / 1000.0
	shaking = maxf(0.0, shaking - delta)
	var jolt := Vector2(randf_range(-9, 9), randf_range(-6, 6)) * shaking
	# ฟ้าค่อย ๆ ซูม หมอกลอยสวนกัน
	if PLACES.has(scene):
		_camera(delta)
	else:
		sky.pivot_offset = size / 2
		sky.scale = Vector2.ONE * (1.12 + 0.06 * sin(t * 0.25))
		sky.position = Vector2.ZERO
	sky.position += jolt
	for i in mists.size():
		mists[i].pivot_offset = size / 2
		mists[i].scale = Vector2.ONE * 1.35
		mists[i].position.x = (0.14 if i == 0 else -0.14) * size.x * sin(t * 0.3 + i)
	if dragon:
		dragon.position = Vector2(size.x * (0.5 + 0.22 * sin(t * 0.35)) - 150, -40 + 14 * sin(t * 1.7))
	# คนพูดสลับยืนซ้ายขวา คนฟังยืนมืดอีกฝั่ง
	var left := _side(at)
	var enter := 1.0 - pow(1.0 - clampf(clock / 0.45, 0.0, 1.0), 3)
	var ground := size.y - 144 - TALL
	var talking := absf(sin(t * 7.0)) * 5 if words.visible_characters >= 0 else 0.0
	actor.position = Vector2(_spot(left) + (-260 if left else 260) * (1.0 - enter), ground - talking)
	actor.modulate.a = enter
	# หายใจ: ยืดหดนิดเดียว เท้าอยู่ที่เดิม
	for a: TextureRect in [actor, other]:
		a.pivot_offset = Vector2(TALL / 2, TALL)
		a.scale = Vector2(1.0, 1.0 + 0.012 * sin(t * 2.2 + (0.0 if a == actor else 1.5)))
	other.position = Vector2(_spot(not left), ground + 6)
	other.modulate = Color(0.42, 0.4, 0.55)
	for a: TextureRect in [actor, other]:
		a.position += jolt

## กล้องค่อย ๆ หันไปหาคนพูด พื้นในภาพตรงกับเท้าตัวละครเสมอ ไม่ว่าจออัตราส่วนไหน
func _camera(delta: float) -> void:
	look = lerpf(look, 1.0 if _side(at) else -1.0, 1.0 - exp(-delta * 1.6))
	zoomed = minf(1.0, zoomed + delta / 14.0)
	var ground := size.y - 150
	var tall := maxf((size.x + 80) * 9 / 16, ground / FLOOR) * (1.02 + 0.08 * zoomed)
	sky.size = Vector2(tall * 16 / 9, tall)
	sky.position = Vector2((size.x - sky.size.x) / 2 + look * 22, ground - tall * FLOOR)

func _spot(left: bool) -> float:
	return size.x * (0.27 if left else 0.73) - TALL / 2

func _side(n: int) -> bool:
	var left := true
	for i in range(1, n + 1):
		if TALES[scene][i][0] != TALES[scene][i - 1][0]:
			left = not left
	return left
