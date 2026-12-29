class_name Cutscene
extends Control
## คัตซีนตอนจบ: ภาพหลายช็อตเล่นต่อกันเองพร้อมคำบรรยาย แตะ = ช็อตถัดไป

signal finished

# place = ภาพฉาก, dawn = แสงเช้าจากเท่าไรถึงเท่าไร (0 ถึง 1), motes = ของลอย, sound/shake/flash = เล่นตอน hit วินาที
# cast = [รูป, ตำแหน่งซ้ายขวา 0 ถึง 1, สูงกี่จุด, ท่า] ท่า: still ยืน, in เดินเข้า, fall ร่วง, fade จางหาย
# "spared" = บอสทุกตัวที่ผู้เล่นเคยไว้ชีวิต ไม่มีใครเลยก็ข้ามช็อตที่มีแต่พวกเขา
const FRIENDS := {"place": "dawn", "motes": "light", "text": "คนที่เราเคยไว้ชีวิต กลับมาช่วยสร้างบ้านใหม่", "cast": [["spared", 0.5, 150, "in"]]}
# ตอนจบที่หมอกยังอยู่ ฟ้าจึงยังไม่สว่าง
const NIGHT_FRIENDS := {"place": "village", "motes": "firefly", "text": "คนที่เราเคยไว้ชีวิต กลับมาช่วยสร้างบ้านใหม่", "cast": [["spared", 0.5, 150, "in"]]}
const FILMS := {
	"fall": [
		{"place": "lair", "motes": "ember", "text": "มังกรกางปีกเป็นครั้งสุดท้าย", "cast": [["dragon", 0.5, 250, "still"]], "sound": "roar", "shake": 1.2, "hit": 0.8},
		{"place": "lair", "motes": "ember", "text": "แล้วไฟที่เผาแผ่นดินมาแสนนาน ก็ดับลง", "cast": [["dragon", 0.5, 250, "fall"]], "sound": "thunder", "shake": 1.6, "flash": 0.8, "hit": 1.5},
		{"place": "lair", "motes": "wisp", "text": "เหลือเพียงหมอก กับเด็กหญิงคนหนึ่ง", "cast": [["knight", 0.3, 170, "in"], ["girl_sad", 0.68, 150, "still"]]},
	],
	"free": [
		{"place": "castle", "dawn": [0.0, 0.6], "motes": "light", "text": "หมอกจางลง พร้อมกับลมหายใจของนาง", "cast": [["girl_smile", 0.5, 170, "fade"]], "sound": "chime"},
		{"place": "dawn", "motes": "light", "text": "เช้าวันนั้น ทุกหมู่บ้านมีควันจากเตาไฟอีกครั้ง", "cast": [["farmer", 0.25, 140, "still"], ["refugee_glad", 0.45, 145, "in"], ["lumberjack", 0.75, 145, "still"]]},
		FRIENDS,
		{"place": "camp", "motes": "firefly", "text": "แต่ตะเกียงดวงหนึ่ง ยังจุดไว้ให้นางทุกคืน", "cast": [["knight_bow", 0.5, 180, "still"]]},
	],
	"keep": [
		{"place": "castle", "motes": "wisp", "text": "หมอกยังอยู่ และนางก็ยังอยู่", "cast": [["girl_smile", 0.6, 160, "still"], ["knight", 0.36, 180, "in"]], "sound": "chime"},
		{"place": "village", "motes": "firefly", "text": "ทุกบ้านแขวนตะเกียงไว้หน้าประตู", "cast": [["refugee_glad", 0.3, 145, "still"], ["guard", 0.5, 150, "in"], ["farmer", 0.72, 140, "still"]]},
		NIGHT_FRIENDS,
		{"place": "camp", "motes": "firefly", "text": "และผู้เฝ้าแสงสองคน เดินฝ่าหมอกไปด้วยกันทุกคืน", "cast": [["knight", 0.42, 180, "in"], ["girl_smile", 0.6, 150, "in"]]},
	],
	"share": [
		{"place": "castle", "dawn": [0.0, 0.3], "motes": "wisp", "text": "ผู้ที่เคยแพ้ ยื่นมือมารับหมอกไปคนละส่วน", "cast": [["spared", 0.5, 170, "in"]], "sound": "chime"},
		{"place": "dawn", "motes": "light", "text": "หมอกที่เคยกลืนแผ่นดิน เหลือเพียงไอจาง ๆ ในมือทุกคน", "cast": [["girl", 0.5, 170, "still"]]},
		{"place": "dawn", "motes": "light", "text": "ศัตรูเก่ากับชาวบ้าน หว่านข้าวในนาผืนเดียวกัน", "cast": [["farmer", 0.2, 140, "still"], ["goblin", 0.4, 120, "in"], ["refugee_glad", 0.6, 145, "still"], ["bandit", 0.8, 145, "in"]]},
		{"place": "dawn", "motes": "light", "text": "และเจ้าหญิงได้เห็นฤดูใบไม้ผลิ เป็นครั้งแรก", "cast": [["knight", 0.4, 180, "still"], ["girl_smile", 0.6, 150, "still"]]},
	],
	"dawn": [
		{"place": "castle", "dawn": [0.0, 0.5], "motes": "light", "text": "ลมหายใจของนาง ไหลเข้าไปอยู่ในเปลวไฟ", "cast": [["knight_raise", 0.38, 180, "still"], ["girl", 0.62, 150, "still"]], "sound": "chime", "flash": 0.6, "hit": 1.8},
		{"place": "dawn", "motes": "light", "text": "หมอกหมดไปจากแผ่นดิน โดยไม่มีใครต้องจากไป", "cast": [["refugee_glad", 0.25, 145, "still"], ["dwarf", 0.5, 135, "in"], ["farmer", 0.75, 140, "still"]]},
		FRIENDS,
		{"place": "dawn", "motes": "light", "text": "ครั้งแรกในรอบหลายปี ที่ไม่มีใครต้องเฝ้าไฟ", "cast": [["knight", 0.35, 180, "still"], ["girl_smile", 0.52, 150, "still"], ["dwarf", 0.7, 150, "still"]]},
	],
}
const NAMES := {"free": "แสงเช้า", "keep": "ผู้เฝ้าแสงสองคน", "share": "แบ่งกันแบก", "dawn": "ไม่มีใครต้องเฝ้าไฟ"}
const LASTS := 5.2     # ช็อตหนึ่งนานกี่วินาที
const FADE := 0.6
const BAR := 46.0      # แถบดำบนล่าง

var film := ""
var shots: Array = []
var at := -1
var clock := 0.0
var struck := false
var shaking := 0.0
var stage := Control.new()   # ทุกอย่างในช็อต ล้างทิ้งทุกช็อต
var sky: TextureRect
var warm: TextureRect
var actors: Array = []       # [รูปบนจอ, ข้อมูลจาก cast]
var words: Label
var title: VBoxContainer
var flash := ColorRect.new()
var veil := ColorRect.new()

func _init(name_of_film: String) -> void:
	film = name_of_film

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	clip_contents = true
	var spared := Story.spared()
	shots = FILMS[film].filter(func(s: Dictionary): return spared or s.cast.any(func(c: Array): return c[0] != "spared"))
	_cover(ColorRect.new(), Color.BLACK)
	stage.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(stage)
	stage.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_cover(flash, Color(1, 0.95, 0.85, 0))
	_cover(veil, Color.BLACK)
	for top in [true, false]:
		var bar := ColorRect.new()
		_cover(bar, Color.BLACK)
		bar.set_anchors_and_offsets_preset(PRESET_TOP_WIDE if top else PRESET_BOTTOM_WIDE)
		if top:
			bar.offset_bottom = BAR
		else:
			bar.offset_top = -BAR
	words = UiKit.label(self, 18, "", UiKit.CREAM)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	words.offset_top = -BAR
	var leave := UiKit.button(self, "ข้าม", finished.emit, Vector2(84, 40))
	leave.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	leave.offset_left = -92
	leave.offset_right = -8
	leave.offset_top = 3
	leave.offset_bottom = 43
	_shoot(0)

func _cover(r: ColorRect, color: Color) -> void:
	r.color = color
	r.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(r)
	r.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func advance() -> void:
	if at < shots.size():
		_shoot(at + 1)
	else:
		finished.emit()

func _shoot(n: int) -> void:
	at = n
	clock = 0.0
	struck = false
	shaking = 0.0
	flash.color.a = 0.0
	veil.color.a = 1.0
	actors.clear()
	sky = null
	for old in stage.get_children():
		old.queue_free()
	if n >= shots.size():
		_the_end()
		return
	var s: Dictionary = shots[n]
	words.text = s.text
	Sound.around(Story.AIR[s.place][1])
	sky = UiKit.image(stage, "res://assets/backgrounds/story_%s.jpg" % s.place, Vector2.ZERO)
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	sky.mouse_filter = MOUSE_FILTER_IGNORE
	warm = TextureRect.new()
	warm.texture = _sunrise()
	warm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	warm.mouse_filter = MOUSE_FILTER_IGNORE
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	warm.material = glow
	stage.add_child(warm)
	warm.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for c: Array in s.cast:
		if c[0] != "spared":
			_join(c)
			continue
		var list := Story.spared()
		for i in list.size():
			_join([list[i], 0.5 + (i - (list.size() - 1) / 2.0) * 0.2, c[2], c[3]])
	stage.add_child(Motes.new(s.motes))
	_place()

func _join(c: Array) -> void:
	var a := UiKit.image(stage, "", Vector2.ZERO)
	a.texture = UiKit.trimmed(c[0])
	a.mouse_filter = MOUSE_FILTER_IGNORE
	actors.append([a, c])

## หน้าสุดท้าย: ชื่อตอนจบ (คัตซีนมังกรล้มยังมีเรื่องต่อ จึงจบเลย)
func _the_end() -> void:
	if not NAMES.has(film):
		finished.emit()
		return
	words.text = ""
	Sound.around("")
	stage.add_child(Motes.new("light"))
	title = VBoxContainer.new()
	title.alignment = BoxContainer.ALIGNMENT_CENTER
	title.mouse_filter = MOUSE_FILTER_IGNORE
	stage.add_child(title)
	title.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for line: Array in [["ตอนจบ", 20, UiKit.CREAM], [NAMES[film], 44, UiKit.GOLD]]:
		var l := UiKit.label(title, line[1], line[0], line[2])
		l.add_theme_font_override("font", UiKit.title_font())
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

static func _sunrise() -> GradientTexture2D:
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(0.30, 0.24, 0.20))
	g.gradient.add_point(0.6, Color(0.55, 0.36, 0.16))
	g.gradient.set_color(g.gradient.get_point_count() - 1, Color(0.16, 0.12, 0.05))
	g.fill_to = Vector2(0, 1)
	return g

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()

func _process(delta: float) -> void:
	clock += delta
	shaking = maxf(0.0, shaking - delta)
	flash.color.a = maxf(0.0, flash.color.a - delta * 0.9)
	var more := at < shots.size()
	# หน้าชื่อตอนจบค้างไว้จนกว่าจะแตะ
	veil.color.a = maxf(1.0 - clock / FADE, clampf((clock - LASTS + FADE) / FADE, 0.0, 1.0) if more else 0.0)
	words.modulate.a = 1.0 - veil.color.a
	if not more:
		return
	var s: Dictionary = shots[at]
	if not struck and clock >= s.get("hit", 0.4):
		struck = true
		shaking = s.get("shake", 0.0)
		flash.color.a = s.get("flash", 0.0)
		if s.has("sound"):
			Sound.play(s.sound)
	if clock >= LASTS:
		_shoot(at + 1)
		return
	_place()

## กล้องเลื่อนช้า ๆ สลับทิศทุกช็อต
func _place() -> void:
	var s: Dictionary = shots[at]
	var u := clampf(clock / LASTS, 0.0, 1.0)
	var jolt := Vector2(randf_range(-10, 10), randf_range(-7, 7)) * minf(shaking, 1.0)
	var ground := size.y - BAR - 14
	var tall := maxf((size.x + 90) * 9 / 16, ground / Story.FLOOR) * (1.03 + 0.09 * u)
	var way := 1.0 if at % 2 == 0 else -1.0
	sky.size = Vector2(tall * 16 / 9, tall)
	sky.position = Vector2((size.x - sky.size.x) / 2 + way * lerpf(-28, 28, u), ground - tall * Story.FLOOR) + jolt
	var light: Array = s.get("dawn", [0.0, 0.0])
	warm.modulate.a = lerpf(light[0], light[1], u)
	for pair in actors:
		var a: TextureRect = pair[0]
		var c: Array = pair[1]
		var h: float = c[2]
		a.size = Vector2(h, h)
		a.pivot_offset = Vector2(h / 2, h)
		a.scale = Vector2(1.0, 1.0 + 0.012 * sin(clock * 2.2 + c[1] * 9))
		var spot := Vector2(size.x * c[1] - h / 2 + way * lerpf(-12, 12, u), ground - h)
		match c[3]:
			"in":
				var walk := 1.0 - pow(1.0 - clampf(clock / 1.8, 0.0, 1.0), 2)
				spot.x += (1.0 - walk) * (-220 if c[1] <= 0.5 else 220)
				spot.y -= absf(sin(clock * 9.0)) * 5 * (1.0 - walk)
				a.modulate.a = clampf(clock / 0.8, 0.0, 1.0)
			"fade":
				a.modulate = Color(1.0 + u, 1.0 + u, 1.0 + 0.6 * u, 1.0 - clampf((u - 0.3) / 0.55, 0.0, 1.0))
				spot.y -= 26 * u
			"fall":
				var drop := pow(clampf(clock / 1.5, 0.0, 1.0), 2)
				a.pivot_offset = Vector2(h / 2, h / 2)
				a.rotation = lerpf(0.0, 0.5, drop)
				spot.y += lerpf(-90, 36, drop)
				a.modulate = Color(1, 1, 1).lerp(Color(0.16, 0.1, 0.12), clampf((clock - 1.5) / 1.6, 0.0, 1.0))
		if c[0] == "dragon" and c[3] == "still":
			spot.y += -90 + 12 * sin(clock * 3.0)
		a.position = spot + jolt
