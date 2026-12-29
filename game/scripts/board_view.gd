class_name BoardView
extends Node2D
## วาดกระดานมุมไอโซเมตริกและรับการแตะ

signal tapped(cell: Vector2i)
signal flag_requested(cell: Vector2i)
signal hovered(cell: Vector2i)
signal panned(by: Vector2)
signal zoomed(factor: float, at: Vector2)

const HALF_W := 36.0
const HALF_H := 18.0
const ORIGIN := Vector2(422, 66)   # มุมบนสุดของกระดาน
const TILE_W := 73.0
const DEPTH := 13.0
const FOGS := {CellData.Terrain.GRASS: "fog1", CellData.Terrain.FOREST: "fog_forest", CellData.Terrain.HILL: "fog_hill"}
const NUMBER_COLORS := [Color("fff1c4"), Color("ffc857"), Color("ff8367"), Color("e7a6ff")]

var board: Board
var font: Font
var highlight: Array[Vector2i] = []   # ช่องที่สร้างได้ในโหมดสร้าง
var reveal := {}   # ช่อง -> เวลาที่เหลือของหมอกที่กำลังลอยหายไป

var pop := {}      # ช่อง -> เวลาที่เหลือของตึกที่กำลังเด้งขึ้น
var floats: Array[Dictionary] = []   # ข้อความที่ลอยขึ้นจากช่อง
var threats: Array = []   # ตึกที่จะโดนโจมตีครั้งถัดไป
var warn: Array[Vector2i] = []       # รังที่คืนนี้จะออกมาตีตึก
var target := Vector2i(-1, -1)       # ช่องที่บทสอนชี้
var hover := Vector2i(-1, -1)
var by_touch := false   # การแตะล่าสุดมาจากนิ้ว ไม่ใช่เมาส์
var plan: Array[Vector2i] = []       # ช่องที่ตึกจะกินถ้าแตะตรงที่ชี้
var holding := CellData.Building.NONE   # ตึกที่ซื้อมา รอวาง
var hint := ""                       # ข้อความเหนือช่องที่เมาส์ชี้
var clock := 0.0
var clash := {}         # ช่องรังที่ทหารกำลังบุก -> เวลาที่เหลือ
var clash_kind := CellData.Nest.GOBLIN
var clash_hero := "soldier_attack"   # ใครนำหน้าตอนบุก
var fire := Vector2i(-1, -1)         # กลางพื้นที่ที่มังกรจะพ่นไฟ
var boss_text := ""
var fire_text := ""
var held := false       # กดเมาส์ซ้ายค้างอยู่บนกระดาน
var dragged := false
var press_at := Vector2.ZERO
var touches := {}       # นิ้วที่แตะจออยู่ -> ตำแหน่ง

var tex := {}

func _ready() -> void:
	for n in ["grass", "flower", "path", "fog1", "fog_forest", "fog_hill", "forest", "hill", "nest"]:
		tex[n] = load("res://assets/tiles/%s.png" % n)
	tex["flag"] = load("res://assets/buildings/flag.png")
	tex["fire"] = load("res://assets/buildings/fire.png")
	for n in ["farmer", "lumberjack", "guard"]:
		tex[n] = load("res://assets/characters/%s.png" % n)
	for n in ["nest_goblin", "nest_skeleton", "nest_bandit", "nest_cursed", "lair"]:
		tex[n] = load("res://assets/buildings/%s.png" % n)
	tex["seal"] = load("res://assets/icons/seal.png")
	for n in ["goblin", "soldier_attack", "skeleton", "dwarf", "bandit", "cursed", "dragon"]:
		tex[n] = load("res://assets/characters/%s.png" % n)
	for n in ["tent", "farm", "mill", "mine", "barracks", "tower", "mage", "storehouse"]:
		tex[n] = load("res://assets/buildings/%s.png" % n)
		if n != "tent":
			tex[n + "_broken"] = load("res://assets/buildings/%s_broken.png" % n)

const BUILDINGS := {CellData.Building.FARM: "farm", CellData.Building.SAWMILL: "mill",
	CellData.Building.MINE: "mine", CellData.Building.BARRACKS: "barracks",
	CellData.Building.TOWER: "tower", CellData.Building.MAGE: "mage",
	CellData.Building.STOREHOUSE: "storehouse"}
const DWELLERS := {CellData.Nest.GOBLIN: "goblin", CellData.Nest.SKELETON: "skeleton",
	CellData.Nest.BANDIT: "bandit", CellData.Nest.CURSED: "cursed", CellData.Nest.SEAL: "seal", CellData.Nest.BOSS: "lair"}
const HOMES := {CellData.Nest.GOBLIN: "nest_goblin", CellData.Nest.SKELETON: "nest_skeleton",
	CellData.Nest.BANDIT: "nest_bandit", CellData.Nest.CURSED: "nest_cursed"}
# กรอบหัวในรูปตัวละคร ไว้วางข้างตัวเลข ก็อบลินไม่มีรูปเพราะเป็นศัตรูทั่วไป
const HEADS := {CellData.Nest.SKELETON: Rect2(62, 2, 104, 104), CellData.Nest.BANDIT: Rect2(74, 2, 100, 100),
	CellData.Nest.CURSED: Rect2(94, 2, 100, 100)}
const WORKERS := {CellData.Building.FARM: "farmer", CellData.Building.SAWMILL: "lumberjack"}
const FADE := 0.35
const POP := 0.4
const FLOAT := 1.5
const CLASH := 1.0
const DRAG_START := 10.0   # ขยับเกินนี้ถือว่าลาก ไม่ใช่แตะ

func clear_effects() -> void:
	reveal.clear()
	pop.clear()
	clash.clear()
	floats.clear()

## หมอกจางเป็นวงออกจากช่องที่แตะ
func animate(cells: Array[Vector2i], from: Vector2i) -> void:
	for p in cells:
		reveal[p] = FADE + 0.07 * Vector2(p - from).length()

func pop_building(p: Vector2i) -> void:
	pop[p] = POP

## ทหารพุ่งเข้าฟันมอนสเตอร์ในรังกระเด็น
func fight(p: Vector2i, kind: int, dwarf: bool) -> void:
	clash_hero = "dwarf" if dwarf else "soldier_attack"
	clash[p] = CLASH
	clash_kind = kind

func say(p: Vector2i, text: String, color: Color) -> void:
	floats.clear()   # ทีละข้อความ จะได้ไม่ทับกัน
	var top := top_of(p)
	top.y = maxf(top.y, ORIGIN.y + 30)
	floats.append({"at": top, "text": text, "color": color, "left": FLOAT})

func _process(delta: float) -> void:
	clock += delta
	for timers in [reveal, pop, clash]:
		for p in timers.keys():
			timers[p] -= delta
			if timers[p] <= 0.0:
				timers.erase(p)
	for f in floats:
		f.left -= delta
	floats = floats.filter(func(f: Dictionary): return f.left > 0.0)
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
	_tile(FOGS[c.terrain], top, lift, Color(1, 1, 1, alpha))

func _sprite(name: String, top: Vector2, size: float, dy := 0.0, color := Color.WHITE) -> void:
	draw_texture_rect(tex[name], Rect2(top.x - size / 2, top.y + 27 - size + dy, size, size), false, color)

func _draw() -> void:
	if board == null or board.cells.is_empty():
		return
	# วาดจากหลังมาหน้า
	for s in Board.SIZE * 2 - 1:
		for x in Board.SIZE:
			var p := Vector2i(x, s - x)
			if board.inside(p):
				_draw_cell(p)
	for p in Board.SIZE * Board.SIZE:
		var q := Vector2i(p % Board.SIZE, p / Board.SIZE)
		if board.at(q).building != CellData.Building.NONE and threats.has(board.at(q).front):
			_outline(q, Color(1.0, 0.25, 0.15, 0.55 + 0.45 * sin(clock * 5.0)), 4.0)
	# ป้ายต้องวาดหลังช่องทั้งหมด ไม่งั้นช่องข้าง ๆ ทับ
	for y in Board.SIZE:
		for x in Board.SIZE:
			_draw_mark(Vector2i(x, y))
	if board.inside(fire):
		_draw_fire()
	if board.inside(target):
		var glow := 0.5 + 0.5 * sin(clock * 6.0)
		_outline(target, Color(1.0, 0.85, 0.3, 0.35 + 0.65 * glow), 4.0)
	for p in plan:
		_outline(p, Color("ffe27a"), 4.0)
	if not plan.is_empty() and BUILDINGS.has(holding):   # เงาตึกก่อนวาง
		var big := plan.size() > 1
		_sprite(BUILDINGS[holding], top_of(plan[-1]), 128.0 if big else 60.0, 12 if big else 4, Color(1, 1, 1, 0.9))
	if board.inside(hover) and not board.lost and not board.won:
		_outline(hover, Color.WHITE, 2.0)
		if hint != "":
			_bubble(top_of(hover) + Vector2(0, -16), hint)
	for p in clash:
		var t: float = 1.0 - clash[p] / CLASH
		var rush := minf(1.0, t / 0.35)
		var fly := maxf(0.0, (t - 0.35) / 0.65)
		_sprite(DWELLERS[clash_kind], top_of(p) + Vector2(12 + 70 * fly, -80 * sin(fly * PI * 0.8)), 50, 0, Color(1, 1, 1, 1.0 - fly))
		_sprite(clash_hero, top_of(p) + Vector2(-90 + 74 * rush * rush, 0), 54, 0, Color(1, 1, 1, minf(1.0, (1.0 - t) * 4)))
		if fly > 0.0 and fly < 0.3:
			draw_arc(top_of(p) + Vector2(4, 4), 26, -1.2, 1.6, 16, Color(1, 1, 1, 1.0 - fly * 3), 6.0)
	for f in floats:
		var gone: float = 1.0 - f.left / FLOAT
		var at_pos: Vector2 = f.at + Vector2(0, 4 - 34 * gone)
		_caption(at_pos, f.text, 20, Color(f.color, minf(1.0, f.left / 0.5)))

## พื้นที่ที่มังกรเล็ง กับมังกรที่บินวนอยู่ข้างบน
func _draw_fire() -> void:
	var glow := 0.5 + 0.5 * sin(clock * 4.0)
	var top := top_of(fire)
	var w := HALF_W * 3
	var h := HALF_H * 3
	var zone := PackedVector2Array([top - Vector2(0, HALF_H * 2), top + Vector2(w, HALF_H), top + Vector2(0, HALF_H * 4), top + Vector2(-w, HALF_H)])
	draw_colored_polygon(zone, Color(1.0, 0.25, 0.1, 0.12 + 0.14 * glow))
	zone.append(zone[0])
	draw_polyline(zone, Color("ff6a3d"), 3.0, true)
	_sprite("dragon", top + Vector2(20 * sin(clock), -h - 6 + 5 * sin(clock * 2.6)), 84, 0, Color(1, 1, 1, 0.92))
	_caption(top + Vector2(0, -h + 34), fire_text, 13, Color("ffd0a8"))

func _draw_mark(p: Vector2i) -> void:
	var c := board.at(p)
	if c.opened and c.number > 0 and reveal.get(p, 0.0) <= FADE:
		var color: Color = NUMBER_COLORS[mini(c.number, 4) - 1]
		var near := board.kinds_near(p)
		var heads := HEADS.keys().filter(func(k: int): return near.has(k))
		var step := minf(16.0, 36.0 / maxi(1, heads.size()))   # หลายหัวซ้อนกันจะได้ไม่ล้นช่อง
		var spot := top_of(p) - Vector2(heads.size() * step / 2, 0)
		var middle := HALF_H
		if c.building != CellData.Building.NONE:
			middle = HALF_H * 2 - 5
			_badge(spot + Vector2(0, middle), str(c.number), 10.5, 18, color)
		elif highlight.has(p):
			_badge(spot + Vector2(0, middle), str(c.number), 13, 23, color)
		else:
			_text(str(c.number), spot, 21, color)
		for i in heads.size():
			_head(spot + Vector2(18 + i * step, middle), heads[i])
	if c.damaged and not c.part():
		# ไฟดวงเล็กมุมตึก รูปตึกพังจะได้ไม่ถูกบัง
		_sprite("fire", top_of(p) + Vector2(15 + sin(clock * 9.0), 0), 22, -6)
		_tag(top_of(p) + Vector2(0, -26), "-%d{logs}{bolt}" % Game.REPAIR_COST.y, Color("5a3a18"))
	if c.opened or not c.scouted or board.lost:
		return
	if c.nest:
		if c.kind == CellData.Nest.BOSS:
			_caption(top_of(p) + Vector2(0, 40), boss_text, 14, Color("ffd36a"))
		if warn.has(p):
			_caption(top_of(p) + Vector2(0, 34), "ออกตีคืนนี้!", 12, Color("ffb09a"))
	else:
		_outline(p, Color("9be36a"), 1.5)

func _head(center: Vector2, kind: int) -> void:
	draw_circle(center, 9.5, Color("e0b050"))
	draw_circle(center, 8.5, Color("6b5a45"))
	draw_texture_rect_region(tex[DWELLERS[kind]], Rect2(center - Vector2(8, 8), Vector2(16, 16)), HEADS[kind])

## ตัวเลขบนวงกลมเข้ม อ่านออกแม้มีตึกหรือกรอบอยู่ข้างหลัง
func _badge(center: Vector2, s: String, radius: float, size: int, color: Color) -> void:
	draw_circle(center, radius + 1.5, Color("e0b050"))
	draw_circle(center, radius, Color("2a1b10"))
	_rich(center + Vector2(0, size * 0.36), s, size, color, 0)

func _outline(p: Vector2i, color: Color, width: float) -> void:
	var top := top_of(p)
	draw_polyline([top, top + Vector2(HALF_W, HALF_H), top + Vector2(0, HALF_H * 2),
		top + Vector2(-HALF_W, HALF_H), top], color, width, true)

func _caption(center: Vector2, s: String, size: int, color: Color) -> void:
	_rich(center, s, size, color, 7)

func _bubble(center: Vector2, s: String) -> void:
	var w := _rich_width(s, 14) + 16
	draw_rect(Rect2(center.x - w / 2, center.y - 15, w, 27), Color(0.12, 0.07, 0.03, 0.88))
	_rich(center + Vector2(0, 4), s, 14, Color("ffeccb"), 0)

## ป้ายสีบนตึก
func _tag(center: Vector2, s: String, color: Color) -> void:
	var w := _rich_width(s, 13) + 12
	draw_rect(Rect2(center.x - w / 2 - 1, center.y - 15, w + 2, 23), Color("ffe1b0"))
	draw_rect(Rect2(center.x - w / 2, center.y - 14, w, 21), color)
	_rich(center + Vector2(0, 2), s, 13, Color.WHITE, 0)

func _rich_width(s: String, size: int) -> float:
	var w := 0.0
	for part in UiKit.parts(s, size):
		w += size * 1.6 if part is Array else font.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return w

func _rich(center: Vector2, s: String, size: int, color: Color, outline: int) -> void:
	var x := center.x - _rich_width(s, size) / 2
	for part in UiKit.parts(s, size):
		if part is Array:
			var box := size * 1.6
			draw_texture_rect(UiKit.icon(part[0]), Rect2(x, center.y - size * 1.2, box, box), false, Color(1, 1, 1, color.a))
			x += box
		else:
			if outline > 0:
				draw_string_outline(font, Vector2(x, center.y), part, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(0.12, 0.07, 0.03, color.a))
			draw_string(font, Vector2(x, center.y), part, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
			x += font.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

func _draw_cell(p: Vector2i) -> void:
	var c := board.at(p)
	var top := top_of(p)
	var show_nest := c.nest and (c.opened or board.lost)
	if reveal.get(p, 0.0) > FADE:
		_fog(c, top)   # ยังไม่ถึงคิวจาง
		return
	if c.opened or show_nest:
		if show_nest:
			_tile("nest", top)
			_text("!", top, 26, Color("ffe1b0"))
		else:
			var v := (p.y * 7 + p.x * 3) % 11
			var ground := "flower" if v == 2 or v == 7 else "grass"
			if p == Board.CAMP:
				ground = "path"
			elif c.terrain == CellData.Terrain.HILL and c.building == CellData.Building.NONE:
				ground = "hill"
			elif c.terrain == CellData.Terrain.FOREST and c.building == CellData.Building.NONE:
				ground = "forest"
			_tile(ground, top)
			if p == Board.CAMP:
				_sprite("tent", top, 68, 4)
				_sprite("guard", top + Vector2(28, 0), 42, 3)
			elif c.building != CellData.Building.NONE and not c.part():
				var big := c.building == CellData.Building.BARRACKS
				var size := 128.0 if big else 60.0
				if pop.has(p):
					var t: float = 1.0 - pop[p] / POP
					size *= t * (1.0 + 0.9 * sin(t * PI))
				_sprite(BUILDINGS[c.building] + ("_broken" if c.damaged else ""), top, size, 12 if big else 4,
					Color(0.82, 0.74, 0.72) if c.damaged else Color.WHITE)
				if WORKERS.has(c.building) and not c.damaged and not pop.has(p):   # คนงานขยับตัวทำงาน
					_sprite(WORKERS[c.building], top + Vector2(-22, 0), 40, 4 - absf(sin(clock * 2.5 + p.x)) * 2)
		if reveal.has(p):
			var k: float = reveal[p] / FADE
			_fog(c, top, (1.0 - k) * 30.0, k)
	else:
		_fog(c, top)
		if c.scouted and c.nest:
			if c.kind == CellData.Nest.BOSS:
				_sprite("lair", top, 82, 8)
			else:
				if HOMES.has(c.kind):
					_sprite(HOMES[c.kind], top + Vector2(-4, 0), 62, 5)
				_sprite(DWELLERS[c.kind], top + Vector2(16 if HOMES.has(c.kind) else 0, 0), 32 if HOMES.has(c.kind) else 46, 2)
		elif c.flagged:
			_sprite("flag", top, 42, -2)
	if highlight.has(p):
		_outline(p, Color("ffe27a"), 2.0)

func _text(s: String, top: Vector2, size: int, color: Color) -> void:
	var pos := Vector2(top.x - HALF_W, top.y + HALF_H + size * 0.36)
	draw_string_outline(font, pos, s, HORIZONTAL_ALIGNMENT_CENTER, HALF_W * 2, size, 5, Color("2a1b10"))
	draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_CENTER, HALF_W * 2, size, color)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index] = event.position
			dragged = dragged or touches.size() > 1
		else:
			touches.erase(event.index)
	elif event is InputEventScreenDrag and touches.has(event.index):
		if touches.size() == 2:
			var other: Vector2 = touches[touches.keys().filter(func(i: int): return i != event.index)[0]]
			var was: float = maxf(1.0, other.distance_to(touches[event.index]))
			zoomed.emit(other.distance_to(event.position) / was, (other + event.position) / 2)
		touches[event.index] = event.position
	elif event is InputEventMouseMotion:
		var over := _cell_under(event)
		if over != hover:
			hover = over
			hovered.emit(over)
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT == 0:
			held = false
		if held and touches.size() < 2:
			if dragged or event.position.distance_to(press_at) > DRAG_START:
				dragged = true
				panned.emit(event.relative)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				held = true
				dragged = touches.size() > 1
				press_at = event.position
			else:
				# แตะ = กดแล้วปล่อยที่เดิม ถ้าลากคือเลื่อนแมป
				if held and not dragged and board.inside(_cell_under(event)):
					by_touch = event.device == InputEvent.DEVICE_ID_EMULATION
					tapped.emit(_cell_under(event))
				held = false
		elif not event.pressed:
			return
		elif event.button_index == MOUSE_BUTTON_RIGHT and board.inside(_cell_under(event)):
			flag_requested.emit(_cell_under(event))
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoomed.emit(1.15, event.position)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoomed.emit(1 / 1.15, event.position)

func _cell_under(event: InputEventMouse) -> Vector2i:
	return cell_at(to_local(get_canvas_transform().affine_inverse() * event.position))
