class_name BoardView
extends Node2D
## วาดกระดานมุมไอโซเมตริกและรับการแตะ

signal tapped(cell: Vector2i)
signal flag_requested(cell: Vector2i)

const HALF_W := 36.0
const HALF_H := 18.0
const ORIGIN := Vector2(422, 66)   # มุมบนสุดของกระดาน
const TILE_W := 73.0
const DEPTH := 13.0
const SHADOW := Color("6f86a8")   # สีเงาภูมิประเทศในหมอก
const NUMBER_COLORS := [Color("fff1c4"), Color("ffc857"), Color("ff8367"), Color("e7a6ff")]

var board: Board
var font: Font
var highlight: Array[Vector2i] = []   # ช่องที่สร้างได้ในโหมดสร้าง
var reveal := {}   # ช่อง -> เวลาที่เหลือของหมอกที่กำลังลอยหายไป

var tex := {}

func _ready() -> void:
	for n in ["grass", "flower", "path", "fog1", "forest", "hill", "nest"]:
		tex[n] = load("res://assets/tiles/%s.png" % n)
	tex["flag"] = load("res://assets/buildings/flag.png")
	for n in ["tent", "farm", "mill"]:
		tex[n] = load("res://assets/buildings/%s.png" % n)

func animate(cells: Array[Vector2i]) -> void:
	for p in cells:
		reveal[p] = 0.45
	queue_redraw()

func _process(delta: float) -> void:
	if reveal.is_empty():
		return
	for p in reveal.keys():
		reveal[p] -= delta
		if reveal[p] <= 0.0:
			reveal.erase(p)
	queue_redraw()

## จุดบนสุดของช่อง
func top_of(p: Vector2i) -> Vector2:
	return ORIGIN + Vector2((p.x - p.y) * HALF_W, (p.x + p.y) * HALF_H)

func cell_at(pos: Vector2) -> Vector2i:
	var d := pos - ORIGIN
	var u := d.x / HALF_W
	var v := d.y / HALF_H
	return Vector2i(floori((v + u) / 2.0), floori((v - u) / 2.0))

func _tile(name: String, top: Vector2, lift := 0.0, color := Color.WHITE) -> void:
	var t: Texture2D = tex[name]
	var h := t.get_height() * TILE_W / t.get_width()
	var bottom := top.y + HALF_H * 2 + DEPTH - lift
	draw_texture_rect(t, Rect2(top.x - TILE_W / 2, bottom - h, TILE_W, h), false, color)

## หมอกกับเงาภูมิประเทศ ให้รู้ค่าเปิดก่อนจ่าย
func _fog(c: CellData, top: Vector2, lift := 0.0, alpha := 1.0) -> void:
	if c.terrain == CellData.Terrain.GRASS:
		_tile("fog1", top, lift, Color(1, 1, 1, alpha))
	else:
		var shape := "forest" if c.terrain == CellData.Terrain.FOREST else "hill"
		_tile(shape, top, lift, Color(SHADOW, alpha))

func _sprite(name: String, top: Vector2, size: float, dy := 0.0) -> void:
	draw_texture_rect(tex[name], Rect2(top.x - size / 2, top.y + 27 - size + dy, size, size), false)

func _draw() -> void:
	if board == null:
		return
	# วาดจากหลังมาหน้า
	for s in Board.SIZE * 2 - 1:
		for x in Board.SIZE:
			var p := Vector2i(x, s - x)
			if board.inside(p):
				_draw_cell(p)

func _draw_cell(p: Vector2i) -> void:
	var c := board.at(p)
	var top := top_of(p)
	var show_nest := c.nest and (c.opened or board.lost)
	if c.opened or show_nest:
		if show_nest:
			_tile("nest", top)
			_text("!", top, 26, Color("ffe1b0"))
		else:
			var v := (p.y * 7 + p.x * 3) % 11
			var ground := "flower" if v == 2 or v == 7 else "grass"
			if p == Board.CAMP:
				ground = "path"
			elif c.terrain == CellData.Terrain.HILL:
				ground = "hill"
			elif c.terrain == CellData.Terrain.FOREST and c.building == CellData.Building.NONE:
				ground = "forest"
			_tile(ground, top)
			if p == Board.CAMP:
				_sprite("tent", top, 68, 4)
			elif c.building != CellData.Building.NONE:
				_sprite("farm" if c.building == CellData.Building.FARM else "mill", top, 60, 4)
				if c.number > 0:
					_text(str(c.number), top + Vector2(20, 6), 14, NUMBER_COLORS[mini(c.number, 4) - 1])
			elif c.number > 0:
				_text(str(c.number), top, 21, NUMBER_COLORS[mini(c.number, 4) - 1])
		if reveal.has(p):
			var k: float = reveal[p] / 0.45
			_fog(c, top, (1.0 - k) * 30.0, k)
	else:
		_fog(c, top)
		if c.flagged:
			_sprite("flag", top, 42, -2)
	if highlight.has(p):
		draw_polyline([top, top + Vector2(HALF_W, HALF_H), top + Vector2(0, HALF_H * 2),
			top + Vector2(-HALF_W, HALF_H), top], Color("ffe27a"), 2.0, true)

func _text(s: String, top: Vector2, size: int, color: Color) -> void:
	var pos := Vector2(top.x - HALF_W, top.y + HALF_H + size * 0.36)
	draw_string_outline(font, pos, s, HORIZONTAL_ALIGNMENT_CENTER, HALF_W * 2, size, 5, Color("2a1b10"))
	draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_CENTER, HALF_W * 2, size, color)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var p := cell_at(to_local(get_canvas_transform().affine_inverse() * event.position))
		if board == null or not board.inside(p):
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			tapped.emit(p)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			flag_requested.emit(p)
