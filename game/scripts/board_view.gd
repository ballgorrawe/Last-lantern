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
var ice := {}       # ช่องที่ตัวเลขอยู่ใต้น้ำแข็ง
var land := ""      # พื้นของด่านนี้: "" ทุ่งหญ้า, 2 หิมะ, 3 ใบไม้ร่วง, 4 ต้องสาป, 5 ภูเขาไฟ, 6 น้ำแข็ง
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
var troop: Array[String] = []   # คนที่เดินไปตี
var fallen := 0                 # กี่คนในภาพที่ล้ม
var beaten := true              # รังแตกไหม ไม่แตกคือถอยกลับ
var fire := Vector2i(-1, -1)         # กลางพื้นที่ที่มังกรจะพ่นไฟ
var boss_text := ""
var fire_text := ""
var trail := []            # รอยเท้าทางที่โจรจะย่องมา
var trail_text := ""
var creep := []            # ช่องที่หมอกคำสาปจะกลืน
var creep_text := ""
var held := false       # กดเมาส์ซ้ายค้างอยู่บนกระดาน
var dragged := false
var press_at := Vector2.ZERO
var touches := {}       # นิ้วที่แตะจออยู่ -> ตำแหน่ง

var tex := {}

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for n in ["grass", "flower", "path", "fog1", "fog_forest", "fog_hill", "forest", "hill", "nest"]:
		tex[n] = load("res://assets/tiles/%s.png" % n)
	for n in ["grass", "forest", "hill"]:
		for stage in range(2, 7):
			tex[n + str(stage)] = load("res://assets/tiles/%s%d.png" % [n, stage])
	tex["flag"] = load("res://assets/buildings/flag.png")
	tex["fire"] = load("res://assets/buildings/fire.png")
	for n in ["nest_goblin", "nest_skeleton", "nest_bandit", "nest_cursed", "nest_wolf", "nest_troll", "nest_witch", "lair", "lair6", "bonfire", "trap"]:
		tex[n] = load("res://assets/buildings/%s.png" % n)
	for n in ["curse", "curse2", "thief"]:
		tex[n] = load("res://assets/icons/%s.png" % n)
	tex["seal"] = load("res://assets/icons/seal.png")
	tex["ice"] = load("res://assets/tiles/ice.png")
	tex["frozen"] = load("res://assets/icons/frozen.png")
	var soft := GradientTexture2D.new()   # แสงขอบนุ่ม
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color.WHITE)
	soft.gradient.set_color(1, Color(1, 1, 1, 0))
	tex["glow"] = soft
	for n in ["guard", "goblin", "soldier", "skeleton", "dwarf", "bandit", "cursed", "wolf", "troll", "witch"]:
		tex[n] = load("res://assets/characters/%s.png" % n)
	for n in ["tent", "farm", "mill", "mine", "barracks", "tower", "mage", "storehouse"]:
		tex[n] = load("res://assets/buildings/%s.png" % n)
		if n != "tent":
			tex[n + "_broken"] = load("res://assets/buildings/%s_broken.png" % n)

const BUILDINGS := {CellData.Building.FARM: "farm", CellData.Building.SAWMILL: "mill",
	CellData.Building.MINE: "mine", CellData.Building.BARRACKS: "barracks",
	CellData.Building.TOWER: "tower", CellData.Building.MAGE: "mage",
	CellData.Building.STOREHOUSE: "storehouse", CellData.Building.BONFIRE: "bonfire",
	CellData.Building.TRAP: "trap"}
const DWELLERS := {CellData.Nest.GOBLIN: "goblin", CellData.Nest.SKELETON: "skeleton",
	CellData.Nest.BANDIT: "bandit", CellData.Nest.CURSED: "cursed", CellData.Nest.SEAL: "seal", CellData.Nest.BOSS: "lair",
	CellData.Nest.WOLF: "wolf", CellData.Nest.TROLL: "troll", CellData.Nest.WITCH: "witch"}
const HOMES := {CellData.Nest.GOBLIN: "nest_goblin", CellData.Nest.SKELETON: "nest_skeleton",
	CellData.Nest.BANDIT: "nest_bandit", CellData.Nest.CURSED: "nest_cursed",
	CellData.Nest.WOLF: "nest_wolf", CellData.Nest.TROLL: "nest_troll", CellData.Nest.WITCH: "nest_witch"}
# กรอบหัวในรูปตัวละคร ไว้วางข้างตัวเลข ก็อบลินไม่มีรูปเพราะเป็นศัตรูทั่วไป
const HEADS := {CellData.Nest.SKELETON: Rect2(62, 2, 104, 104), CellData.Nest.BANDIT: Rect2(74, 2, 100, 100),
	CellData.Nest.CURSED: Rect2(94, 2, 100, 100), CellData.Nest.WOLF: Rect2(80, 2, 98, 98),
	CellData.Nest.TROLL: Rect2(74, 2, 98, 98), CellData.Nest.WITCH: Rect2(84, 4, 98, 98)}
const BEHIND := {CellData.Nest.TROLL: Color("2f6b3a"), CellData.Nest.WITCH: Color("7a2f7f")}   # หัวสีฟ้าเหมือนกัน พื้นคนละสีจึงแยกออก
const WORKERS := {CellData.Building.FARM: "farmer", CellData.Building.SAWMILL: "lumberjack"}
# ปล่องไฟอยู่ตรงไหนของตึก วัดจากมุมบนของช่อง
const SMOKES := {CellData.Building.FARM: Vector2(8, -14), CellData.Building.BARRACKS: Vector2(20, -44)}
const FADE := 0.35
const POP := 0.4
const FLOAT := 1.5
const CLASH := 1.0
const MARCH := 0.8   # เวลาเดินจากค่ายไปถึงรัง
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

## กองทัพเดินจากค่ายไปถึงรัง แล้วฟันมอนสเตอร์กระเด็น หรือถอยกลับถ้าสู้ไม่ไหว หมอกจางหลังไปถึง
func march(p: Vector2i, kind: int, party: Vector2i, won: bool, lost: int) -> void:
	clash[p] = MARCH + CLASH
	clash_kind = kind
	beaten = won
	fallen = lost
	troop.clear()
	for i in mini(6, party.x + party.y):
		troop.append("dwarf" if i < party.y else "soldier")
	for q in reveal:
		reveal[q] += MARCH

func say(p: Vector2i, text: String, color: Color) -> void:
	floats.clear()   # ทีละข้อความ จะได้ไม่ทับกัน
	var top := top_of(p)
	top.y = maxf(top.y, ORIGIN.y + 30)
	floats.append({"at": top, "text": text, "color": color, "left": FLOAT, "wait": maxf(0.0, clash.values().max() - CLASH) if clash else 0.0})

func _process(delta: float) -> void:
	clock += delta
	for timers in [reveal, pop, clash]:
		for p in timers.keys():
			timers[p] -= delta
			if timers[p] <= 0.0:
				timers.erase(p)
	for f in floats:
		f.wait -= delta
		f.left -= delta if f.wait <= 0.0 else 0.0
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
	# แสงไหลผ่านหมอกเป็นคลื่น หมอกจึงดูลอยอยู่ตลอด
	var wave := 0.93 + 0.09 * sin(clock * 0.9 + top.x * 0.018 - top.y * 0.03)
	_tile(FOGS[c.terrain], top, lift + 1.2 * sin(clock * 0.7 + top.x * 0.02), Color(wave, wave, wave + 0.03, alpha))

func _sprite(name: String, top: Vector2, size: float, dy := 0.0, color := Color.WHITE) -> void:
	draw_texture_rect(tex[name], Rect2(top.x - size / 2, top.y + 27 - size + dy, size, size), false, color)

func _draw() -> void:
	if board == null or board.cells.is_empty():
		return
	ice = board.frost()
	# วาดจากหลังมาหน้า
	for s in board.size * 2 - 1:
		for x in board.size:
			var p := Vector2i(x, s - x)
			if board.inside(p):
				_draw_cell(p)
	_firelight(top_of(board.camp))
	for q in board.land:
		if board.at(q).building == CellData.Building.BONFIRE:
			_firelight(top_of(q) + Vector2(20, -6))
		if board.at(q).building != CellData.Building.NONE and threats.has(board.at(q).front):
			_outline(q, Color(1.0, 0.25, 0.15, 0.55 + 0.45 * sin(clock * 5.0)), 4.0)
	for c in board.cells:
		if c.building == CellData.Building.MAGE and not c.damaged:
			_range(c.cell, Color("8fe8ff", 0.45))
	if holding == CellData.Building.MAGE and not plan.is_empty():
		_range(plan[-1], Color("8fe8ff"))
	# ป้ายต้องวาดหลังช่องทั้งหมด ไม่งั้นช่องข้าง ๆ ทับ
	for p in board.land:
		_draw_mark(p)
	if board.inside(fire):
		_draw_fire()
	if board.inside(target):
		var glow := 0.5 + 0.5 * sin(clock * 6.0)
		_outline(target, Color(1.0, 0.85, 0.3, 0.35 + 0.65 * glow), 4.0)
	if trail:
		_caption(top_of(trail[0]) + Vector2(0, -20), trail_text, 13, Color("ffb09a"))
	if creep:
		_caption(top_of(creep[0]) + Vector2(0, -8), creep_text, 13, Color("b6f5c8"))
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
		_draw_march(p)
	for f in floats:
		if f.wait > 0.0:
			continue
		var gone: float = 1.0 - f.left / FLOAT
		var at_pos: Vector2 = f.at + Vector2(0, 4 - 34 * gone)
		_caption(at_pos, f.text, 20, Color(f.color, minf(1.0, f.left / 0.5)))

func _draw_march(p: Vector2i) -> void:
	var to := top_of(p)
	var from := top_of(board.camp)
	var left: float = clash[p]
	var foe := DWELLERS[clash_kind] as String
	if left > CLASH:   # กำลังเดิน
		var t := 1.0 - (left - CLASH) / MARCH
		_sprite(HOMES.get(clash_kind, foe), to, 56, 4)
		for i in troop.size():
			var k := clampf(t * 1.25 - i * 0.05, 0.0, 1.0)
			_walker(troop[i], from.lerp(to + Vector2(-34 if from.x <= to.x else 34, 0), k) + Vector2(i % 3 * 9 - 9, i / 3 * 9), k, i, from.x > to.x)
		return
	var t := 1.0 - left / CLASH
	var side := -1.0 if from.x <= to.x else 1.0
	if beaten:
		var fly := clampf((t - 0.15) / 0.75, 0.0, 1.0)
		_actor(foe, to + Vector2(-side * (12 + 70 * fly), -80 * sin(fly * PI * 0.8)), 46, side < 0, {"hurt": minf(1.0, fly * 5.0), "turn": -1.6 * fly, "shadow": fly == 0.0}, 0, Color(1, 1, 1, 1.0 - fly))
	else:   # ฟันสวน แล้วเดินไล่ตาม
		var chase := clampf((t - 0.45) / 0.55, 0.0, 1.0)
		_actor(foe, to + Vector2(side * (14 * sin(minf(1.0, t * 3) * PI) + 26 * chase), 0), 46, side < 0, {"strike": minf(1.0, t * 2.4), "walk": smoothstep(0.0, 0.15, chase)})
	for i in troop.size():
		var fade := minf(1.0, left * 4)
		var lunge := sin(clampf(t * 3.0 - i * 0.15, 0.0, 1.0) * PI) * 16
		var back := 0.0 if beaten else clampf((t - 0.4) / 0.6, 0.0, 1.0) * 60
		var spot := to + Vector2(side * (34 - lunge + back) + i % 3 * 9 - 9, i / 3 * 9)
		var how := {"strike": clampf(t * 3.0 - i * 0.15, 0.0, 1.0)}
		if i < fallen and t > 0.35:   # คนที่ล้มไม่ได้ถอยกลับไปด้วย
			var k := (t - 0.35) / 0.65
			how = {"hurt": minf(1.0, k * 4.0), "turn": -1.35 * k * k}
			spot = to + Vector2(side * 40 + i % 3 * 9 - 9, i / 3 * 9 + 4)
			fade = 1.0 - (t - 0.35) / 0.65
		elif back > 0.0:
			how.walk = smoothstep(0.0, 8.0, back)
		_actor(troop[i], spot, 40, side > 0 != (back > 0.0), how, i, Color(1, 1, 1, fade))
	if t > 0.1 and t < 0.4:
		draw_arc(to + Vector2(4, 4), 26, -1.2, 1.6, 16, Color(1, 1, 1, 1.0 - (t - 0.1) * 3.3), 6.0)

## เดินเต็มก้าวระหว่างทาง ค่อย ๆ หยุดตอนถึง
func _walker(name: String, at: Vector2, k: float, i: int, left: bool) -> void:
	_actor(name, at, 40, left, {"walk": smoothstep(0.0, 0.08, k) * smoothstep(1.0, 0.92, k), "pace": 1.5}, i)

## ตัวละครที่ขยับตามข้อต่อ ยืนบนช่องนี้ ของที่ไม่ใช่ตัวละคร (ผนึก ถ้ำ) วาดเป็นรูปนิ่ง
func _actor(name: String, top: Vector2, tall: float, left: bool, how := {}, beat := 0, color := Color.WHITE) -> void:
	if not Puppet.RECTS.has(name):
		_sprite(name, top, tall * 1.1, 0, color)
		return
	how.left = left
	Puppet.paint(self, name, top + Vector2(0, 25), tall, clock + beat * 0.37, how, color)

## ยืนหายใจ: ยืดหดนิดเดียวโดยเท้าอยู่ที่เดิม
func _alive(name: String, top: Vector2, size: float, dy: float, beat: float) -> void:
	var foot := top.y + 27 + dy
	if Puppet.RECTS.has(name):
		Puppet.paint(self, name, Vector2(top.x, foot - 2), size * 0.92, clock + beat, {"left": true})
		return
	if name == "guard":
		Puppet.sway(self, tex[name], Rect2(top.x - size / 2, foot - size, size, size), clock)
		return
	draw_set_transform(Vector2(top.x, foot), 0.0, Vector2(1.0 - 0.012 * sin(clock * 2.4 + beat), 1.0 + 0.028 * sin(clock * 2.4 + beat)))
	draw_texture_rect(tex[name], Rect2(-size / 2, -size, size, size), false)
	draw_set_transform(Vector2.ZERO)

## ควันลอยจากจุดนี้ ตึกพังควันดำและหนากว่า
func _smoke(at: Vector2, beat: float, dark: bool) -> void:
	for i in 4:
		var t := fposmod(clock * 0.28 + i / 4.0 + beat, 1.0)
		var tint := Color(0.16, 0.14, 0.15) if dark else Color(0.92, 0.9, 0.88)
		draw_circle(at + Vector2(sin(t * 5.0 + beat * 9) * 4 + t * 9, -t * 30), 2.0 + t * 5.0, Color(tint, (0.5 if dark else 0.3) * sin(t * PI)))

## แสงส้มนุ่ม ๆ รอบกองไฟ ค่อย ๆ วูบ วาดหลังพื้นทุกช่องจึงสว่างเท่ากันทุกด้าน
func _firelight(top: Vector2) -> void:
	var wide := 170.0 + 6.0 * sin(clock * 1.6)
	var at := top + Vector2(-20, 24)
	draw_texture_rect(tex["glow"], Rect2(at - Vector2(wide, wide * 0.55) / 2, Vector2(wide, wide * 0.55)), false,
		Color(1.0, 0.58, 0.2, 0.34 + 0.05 * sin(clock * 1.6) + 0.02 * sin(clock * 3.7)))

## สะเก็ดไฟลอยจากกองไฟ
func _campfire(top: Vector2) -> void:
	var at := top + Vector2(-20, 24)
	for i in 5:
		var t := fposmod(clock * 0.5 + i * 0.21, 1.0)
		draw_circle(at + Vector2(sin(clock * 2.0 + i * 2) * 6, -6 - t * 34), 1.6 * (1.0 - t), Color(1.0, 0.7, 0.25, 1.0 - t))

## รอยเท้าสี่ก้าวพิมพ์ลงพื้นช่องนี้ เอียงตามมุมของแมป หันไปทางช่องถัดไป
func _draw_steps(p: Vector2i) -> void:
	var i := trail.find(p)
	var to: Vector2i = trail[i + 1] if i + 1 < trail.size() else board.camp
	var ahead := Vector2(to - p).normalized()
	var ground := func(v: Vector2) -> Vector2: return Vector2((v.x - v.y) * HALF_W, (v.x + v.y) * HALF_H)
	var side := Vector2(-ahead.y, ahead.x)
	var lit := 0.75 + 0.25 * sin(clock * 3.0 - i * 0.9)
	var top := top_of(p)
	draw_colored_polygon(PackedVector2Array([top, top + Vector2(HALF_W, HALF_H), top + Vector2(0, HALF_H * 2), top + Vector2(-HALF_W, HALF_H)]), Color(0.12, 0.05, 0.08, 0.3))   # พื้นถูกเหยียบจนคล้ำ
	for n in 3:
		var at: Vector2 = top_of(p) + Vector2(0, HALF_H) + ground.call(ahead * (n * 0.32 - 0.32) + side * (0.2 if n % 2 else -0.2))
		for part: Vector3 in [Vector3(0.05, 0.12, 0.1), Vector3(-0.13, 0.065, 0.08)]:   # ปลายเท้า แล้วส้น: ห่างกลางรอย ยาว กว้าง
			draw_set_transform_matrix(Transform2D(ground.call(ahead) * part.y, ground.call(side) * part.z, at + ground.call(ahead * part.x)))
			draw_circle(Vector2.ZERO, 1.0, Color(0.13, 0.05, 0.04, 0.85 * lit))
	draw_set_transform(Vector2.ZERO)

## โจรยืนบนพื้นต้นทาง มีเงาใต้เท้า
func _draw_thief(top: Vector2) -> void:
	draw_set_transform(top + Vector2(-20, 22), 0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 13, Color(0, 0, 0, 0.4))
	draw_set_transform(Vector2.ZERO)
	_alive("thief", top + Vector2(-20, -4), 42, 2, 0.0)

## หมอกคำสาปคืบคลานเรี่ยพื้นช่องที่จะโดนกลืน
func _draw_creep(p: Vector2i) -> void:
	var beat := clock * 1.4 + p.x * 1.7 + p.y
	_sprite("curse" if (p.x + p.y) % 2 else "curse2", top_of(p) + Vector2(4 * sin(beat), 0), 84, 16, Color(1.2, 1.2, 1.2, 0.85 + 0.1 * sin(beat)))

## เขตของหอจอมเวท
func _range(p: Vector2i, color: Color) -> void:
	var n := Game.MAGE_RANGE
	var top := top_of(p)
	var side := Vector2(HALF_W, HALF_H) * (2 * n + 1)
	var zone := PackedVector2Array([top - Vector2(0, HALF_H * 2 * n), top + Vector2(side.x, HALF_H), top + Vector2(0, HALF_H * (2 * n + 2)), top + Vector2(-side.x, HALF_H)])
	zone.append(zone[0])
	draw_polyline(zone, color, 2.5, true)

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
	Dragon.paint(self, top + Vector2(20 * sin(clock), -h + 20 + 5 * sin(clock * 2.6)), 0.125, clock * 2.0)
	_caption(top + Vector2(0, -h + 34), fire_text, 13, Color("ffd0a8"))

func _draw_mark(p: Vector2i) -> void:
	var c := board.at(p)
	if c.opened and c.number > 0 and not ice.has(p) and reveal.get(p, 0.0) <= FADE:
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
	elif ice.has(p) and c.number > 0:   # ตัวเลขยังแช่แข็งอยู่
		_sprite("frozen", top_of(p), 34, -4)
	if c.damaged and not c.part():
		# ไฟดวงเล็กมุมตึก รูปตึกพังจะได้ไม่ถูกบัง
		_sprite("fire", top_of(p) + Vector2(15 + sin(clock * 9.0), 0), 22, -6)
		_tag(top_of(p) + Vector2(0, -26), "-%d{logs}{candle}" % Game.REPAIR_COST.y, Color("5a3a18"))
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
	draw_circle(center, 8.5, BEHIND.get(kind, Color("6b5a45")))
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
			if p == board.camp:
				ground = "path"
			elif c.terrain == CellData.Terrain.HILL and c.building == CellData.Building.NONE:
				ground = "hill"
			elif c.terrain == CellData.Terrain.FOREST and c.building == CellData.Building.NONE:
				ground = "forest"
			var sways := ground == "forest"
			if land:
				ground = (ground if ground in ["forest", "hill"] else "grass") + land
			if ice.has(p) and ground == "grass" + land:
				ground = "ice"
			if sways:   # ยอดไม้เอนตามลม โคนอยู่กับที่
				var base := top.y + HALF_H * 2 + DEPTH
				draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(0.022 * sin(clock * 1.3 + p.x * 0.8 + p.y * 0.5), 1), Vector2(-base * 0.022 * sin(clock * 1.3 + p.x * 0.8 + p.y * 0.5), 0)))
				_tile(ground, top)
				draw_set_transform(Vector2.ZERO)
			else:
				_tile(ground, top)
			if trail.has(p):
				_draw_steps(p)
			if c.building == CellData.Building.BONFIRE:
				_campfire(top + Vector2(20, -6))
			if p == board.camp:
				_campfire(top)
				_sprite("tent", top, 68, 4)
				_alive("guard", top + Vector2(28, 0), 42, 3, 0.0)
			elif c.building != CellData.Building.NONE and not c.part():
				var big := c.building == CellData.Building.BARRACKS
				var size := 128.0 if big else 60.0
				if pop.has(p):
					var t: float = 1.0 - pop[p] / POP
					size *= t * (1.0 + 0.9 * sin(t * PI))
				_sprite(BUILDINGS[c.building] + ("_broken" if c.damaged else ""), top, size, 12 if big else 4,
					Color(0.82, 0.74, 0.72) if c.damaged else Color.WHITE)
				if not pop.has(p) and (c.damaged or c.building in SMOKES):
					_smoke(top + SMOKES.get(c.building, Vector2(0, -8)), p.x * 0.37 + p.y * 0.11, c.damaged)
				if WORKERS.has(c.building) and not c.damaged and not pop.has(p):   # คนงานขยับตัวทำงาน
					# สับหนึ่งที พักแล้วสับใหม่
					var beat := fposmod(clock * 0.55 + p.x * 0.31 + p.y * 0.17, 1.0)
					Puppet.paint(self, WORKERS[c.building], top + Vector2(-22, 27), 36, clock + p.x, {"strike": minf(1.0, beat * 1.5)})
		if creep.has(p):
			_draw_creep(p)
		if trail and p == trail[0]:
			_draw_thief(top)
		if reveal.has(p):
			var k: float = reveal[p] / FADE
			_fog(c, top, (1.0 - k) * 30.0, k)
	else:
		_fog(c, top)
		if c.scouted and c.nest:
			if c.kind == CellData.Nest.BOSS:
				_sprite("lair6" if board.cold else "lair", top, 82, 8)
			else:
				if HOMES.has(c.kind):
					_sprite(HOMES[c.kind], top + Vector2(-4, 0), 62, 5)
				_alive(DWELLERS[c.kind], top + Vector2(16 if HOMES.has(c.kind) else 0, 0), 32 if HOMES.has(c.kind) else 46, 2, p.x + p.y * 2.0)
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
