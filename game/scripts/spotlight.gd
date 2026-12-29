class_name Spotlight
extends Control
## บทสอน: ทำจอมืด เหลือช่องสว่างจุดเดียว มีลูกศรชี้ และกดได้เฉพาะจุดนั้น

signal tapped_anywhere
signal skipped

const ARROW := 44.0
var hole := Rect2()
var where: Callable      # ถามตำแหน่งใหม่ทุกเฟรม แถบบนขยับเองเมื่อตัวเลขเปลี่ยน
var look_only := false   # ขั้นที่ให้ดูเฉย ๆ แตะตรงไหนก็ไปต่อ
var allow: Control       # ปุ่มพักเกม กดได้เสมอ
var bubble := PanelContainer.new()
var text: Label
var count: Label
var skip: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bubble.add_theme_stylebox_override("panel", UiKit.box("panel", 14, 24))
	bubble.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bubble)
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	bubble.add_child(row)
	UiKit.image(row, "res://assets/characters/knight.png", Vector2(56, 56)).mouse_filter = MOUSE_FILTER_IGNORE
	var words := VBoxContainer.new()
	words.mouse_filter = MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", -4)
	row.add_child(words)
	text = UiKit.label(words, 15)
	text.custom_minimum_size.x = 190
	text.add_theme_constant_override("line_spacing", -4)
	count = UiKit.label(words, 12, "", Color("a3301e"))
	skip = UiKit.button(self, "ข้ามบทสอน", skipped.emit)
	skip.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	skip.offset_left = 8
	skip.offset_top = -44
	skip.offset_right = 122
	skip.offset_bottom = -8

func point_at(target: Callable, words: String, progress: String, look: bool) -> void:
	where = target
	hole = where.call().grow(4)
	look_only = look
	text.text = words
	count.text = progress + ("  แตะเพื่อไปต่อ" if look else "")
	bubble.reset_size()
	visible = true

func _has_point(p: Vector2) -> bool:
	if allow and allow.get_global_rect().has_point(p):
		return false
	return look_only or not hole.has_point(p)

func _gui_input(event: InputEvent) -> void:
	if look_only and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tapped_anywhere.emit()

func _process(_delta: float) -> void:
	if visible:
		hole = where.call().grow(4)
		queue_redraw()

## ทิศจากจุดที่ชี้ไปหากล่องคำพูด เลือกด้านที่มีที่ว่าง
func _side() -> Vector2:
	var c := hole.get_center()
	if hole.position.y < 40:
		return Vector2.DOWN
	if c.x > size.x * 0.7:
		return Vector2.LEFT
	if c.x < size.x * 0.22:
		return Vector2.RIGHT
	var best := Vector2.DOWN if c.y < size.y * 0.5 else Vector2.UP
	# ด้านแรกที่กล่องลงได้พอดีโดยไม่ทับลูกศร
	for side in [best, -best, Vector2.LEFT, Vector2.RIGHT]:
		if Rect2(8, 50, size.x - 16, size.y - 58).encloses(Rect2(_bubble_center(side) - bubble.size * 0.5, bubble.size)):
			return side
	return best

func _bubble_center(side: Vector2) -> Vector2:
	return hole.get_center() + side * (hole.size * 0.5 + bubble.size * 0.5 + Vector2.ONE * (ARROW + 14))

func _draw() -> void:
	var dark := Color(0.04, 0.03, 0.08, 0.66)
	draw_rect(Rect2(0, 0, size.x, hole.position.y), dark)
	draw_rect(Rect2(0, hole.end.y, size.x, size.y - hole.end.y), dark)
	draw_rect(Rect2(0, hole.position.y, hole.position.x, hole.size.y), dark)
	draw_rect(Rect2(hole.end.x, hole.position.y, size.x - hole.end.x, hole.size.y), dark)
	draw_rect(hole, UiKit.GOLD, false, 3.0)
	var side := _side()
	var bob := 5.0 + 5.0 * sin(Time.get_ticks_msec() * 0.008)
	var tip := hole.get_center() + side * (hole.size * 0.5 + Vector2(bob, bob))
	var across := side.orthogonal()
	var shape := PackedVector2Array([tip, tip + side * 20 + across * 18, tip + side * 20 + across * 8,
		tip + side * ARROW + across * 8, tip + side * ARROW - across * 8,
		tip + side * 20 - across * 8, tip + side * 20 - across * 18])
	draw_colored_polygon(shape, Color("ffcf4a"))
	shape.append(tip)
	draw_polyline(shape, Color("3a1f08"), 3.0, true)
	var center := _bubble_center(side)
	var low := center.y + bubble.size.y * 0.5 > size.y - 48   # หลบปุ่มข้ามบทสอนมุมล่างซ้าย
	bubble.position = (center - bubble.size * 0.5).clamp(Vector2(130 if low else 8, 50), size - bubble.size - Vector2(8, 8))
