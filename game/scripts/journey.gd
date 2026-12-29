class_name Journey
extends Control
## แผนที่การเดินทางก่อนเริ่มด่าน: คณะเดินจากจุดก่อนหน้าไปจุดของด่านนี้ หมอกเปิดเมื่อถึง

signal finished

const MAP := Vector2(1344, 756)
const SETS_OUT := 1.0
const ARRIVES := 4.4
const LEAVES := 7.0
# จุดหยุดในภาพ: เมืองหลวง แล้วด่าน 1 ถึง 6 (กลางภาพสถานที่ ไว้วางหมอก)
const PLACES := [Vector2(210, 525), Vector2(335, 315), Vector2(510, 490), Vector2(670, 275), Vector2(855, 540), Vector2(985, 365), Vector2(1135, 185)]
# ทางเดินของแต่ละด่าน เริ่มที่หน้าประตูของด่านก่อน
const ROADS := [
	[Vector2(250, 592), Vector2(345, 585), Vector2(330, 500), Vector2(255, 440), Vector2(250, 400), Vector2(330, 375)],
	[Vector2(330, 375), Vector2(385, 420), Vector2(365, 500), Vector2(400, 580), Vector2(480, 605), Vector2(560, 570)],
	[Vector2(560, 570), Vector2(660, 560), Vector2(690, 470), Vector2(640, 400), Vector2(655, 335)],
	[Vector2(655, 335), Vector2(740, 385), Vector2(775, 450), Vector2(790, 530), Vector2(850, 588)],
	[Vector2(850, 588), Vector2(960, 620), Vector2(1040, 560), Vector2(1030, 490), Vector2(1010, 445)],
	[Vector2(1010, 445), Vector2(1120, 450), Vector2(1175, 380), Vector2(1110, 320), Vector2(1135, 262)],
]
const INK := Color("5a1f14")

var stage := 1
var clock := 0.0
var chart := Control.new()
var roads: Array[Curve2D] = []
var fog := GradientTexture2D.new()   # ก้อนหมอกขอบนุ่ม
var map: Texture2D = load("res://assets/backgrounds/journey.jpg")
var banner := PanelContainer.new()

func _init(to_stage: int, name_of_stage: String) -> void:
	stage = to_stage
	fog.fill = GradientTexture2D.FILL_RADIAL
	fog.fill_from = Vector2(0.5, 0.5)
	fog.fill_to = Vector2(1.0, 0.5)
	fog.gradient = Gradient.new()
	fog.gradient.set_color(0, Color(0.36, 0.27, 0.47, 0.8))
	fog.gradient.set_color(1, Color(0.36, 0.27, 0.47, 0.0))
	for points: Array in ROADS:
		var c := Curve2D.new()
		for i in points.size():
			var bend: Vector2 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
			c.add_point(points[i], -bend, bend)
		roads.append(c)
	banner.add_theme_stylebox_override("panel", UiKit.box("panel", 18, 24))
	var words := UiKit.label(banner, 22, name_of_stage)
	words.add_theme_font_override("font", UiKit.title_font())

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	clip_contents = true
	chart.size = MAP
	chart.mouse_filter = MOUSE_FILTER_IGNORE
	chart.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	chart.draw.connect(_paint)
	add_child(chart)
	banner.mouse_filter = MOUSE_FILTER_IGNORE
	banner.modulate.a = 0.0
	add_child(banner)
	banner.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	banner.grow_horizontal = GROW_DIRECTION_BOTH
	banner.grow_vertical = GROW_DIRECTION_BEGIN
	banner.offset_top = -18
	banner.offset_bottom = -18
	Sound.around("wind")
	_look()

## แตะครั้งแรกถึงที่หมายเลย แตะอีกครั้งไปต่อ
func advance() -> void:
	if clock < ARRIVES:
		clock = ARRIVES
	else:
		finished.emit()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()

func _process(delta: float) -> void:
	var before := clock
	clock += delta
	if before < ARRIVES and clock >= ARRIVES:
		Sound.play("horn")
	banner.modulate.a = clampf((clock - ARRIVES) / 0.5, 0.0, 1.0)
	_look()
	chart.queue_redraw()
	if clock >= LEAVES:
		set_process(false)
		finished.emit()

## เดินไปแล้วกี่ส่วนของทาง 0-1
func _gone() -> float:
	return smoothstep(SETS_OUT, ARRIVES, clock)

func _spot(back := 0.0) -> Vector2:
	var road := roads[stage - 1]
	return road.sample_baked(maxf(0.0, road.get_baked_length() * _gone() - back), true)

## กล้องเข้าใกล้แล้วตามคณะ ไม่เลื่อนเลยขอบแผนที่
func _look() -> void:
	var k := maxf(size.x / MAP.x, size.y / MAP.y) * lerpf(1.0, 1.55, smoothstep(0.2, 2.2, clock))
	chart.scale = Vector2(k, k)
	var aim := _spot().lerp(PLACES[stage], 0.4)
	chart.position = (size / 2 - aim * k).clamp(size - MAP * k, Vector2.ZERO)

func _paint() -> void:
	chart.draw_texture_rect(map, Rect2(Vector2.ZERO, MAP), false)
	for i in stage:
		_road(roads[i], _gone() if i == stage - 1 else 1.0)
	for i in range(1, PLACES.size()):   # ที่ที่ยังไปไม่ถึงอยู่ใต้หมอก
		if i >= stage:
			_mist(PLACES[i], 1.0 if i > stage else 1.0 - smoothstep(0.65, 1.0, _gone()), i)
		else:
			var flag := UiKit.icon("pennant")
			var foot: Vector2 = roads[i - 1].get_point_position(roads[i - 1].point_count - 1)
			chart.draw_texture_rect(flag, Rect2(foot + Vector2(-20, -44), Vector2(40, 40)), false)
	var walk := smoothstep(0.0, 0.1, _gone()) * smoothstep(1.0, 0.9, _gone())
	for i in [2, 1, 0]:
		var at := _spot(i * 24.0)
		var left := _spot(i * 24.0 - 6.0).x < at.x - 0.5 and _gone() < 1.0
		chart.draw_set_transform(at, 0, Vector2(1, 0.4))
		chart.draw_circle(Vector2.ZERO, 11, Color(0, 0, 0, 0.35))
		chart.draw_set_transform(Vector2.ZERO)
		if i == 0:
			var pic := UiKit.trimmed("knight")
			var wide := 50.0 * pic.get_width() / pic.get_height()
			Puppet.sway(chart, pic, Rect2(at.x - wide / 2, at.y - 50, wide, 50), clock, walk)
		else:
			Puppet.paint(chart, "soldier", at, 40, clock + i * 0.4, {"walk": walk, "left": left})
	chart.draw_set_transform(Vector2.ZERO)

## รอยหมึกเป็นขีด ๆ ตามทางที่เดินแล้ว
func _road(road: Curve2D, part: float) -> void:
	var far := road.get_baked_length() * part
	var at := 0.0
	while at + 9.0 <= far:
		var a := road.sample_baked(at, true)
		var b := road.sample_baked(at + 9.0, true)
		chart.draw_line(a, b, Color(INK, 0.9), 4.0, true)
		at += 17.0

func _mist(at: Vector2, thick: float, n: int) -> void:
	for i in 9:
		var turn := i * TAU / 8.0
		var drift := Vector2(95 * cos(turn), 58 * sin(turn)) * float(i < 8) + Vector2(10 * sin(clock * 0.6 + n + i * 2.1), 6 * cos(clock * 0.5 + n * 2 + i))
		var wide := Vector2(190, 140) * (1.0 + 0.15 * sin(i * 1.7 + n))
		chart.draw_texture_rect(fog, Rect2(at + drift - wide / 2, wide), false, Color(1, 1, 1, thick))
