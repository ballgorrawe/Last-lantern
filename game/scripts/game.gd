class_name Game
extends RefCounted
## กติกาเศรษฐกิจ: วัน แต้มลงมือ อาหาร ไม้ และสิ่งก่อสร้าง (ไม่มีภาพในไฟล์นี้)

const POINTS_PER_DAY := 3
const START_FOOD := 5
const START_WOOD := 2
# x = อาหาร, y = ไม้
const OPEN_COST := {
	CellData.Terrain.GRASS: Vector2i(1, 0),
	CellData.Terrain.FOREST: Vector2i(2, 0),
	CellData.Terrain.HILL: Vector2i(2, 3),
}
const BUILD_COST := {
	CellData.Building.FARM: Vector2i(0, 2),
	CellData.Building.SAWMILL: Vector2i(3, 0),
}
const BUILD_ON := {
	CellData.Building.FARM: CellData.Terrain.GRASS,
	CellData.Building.SAWMILL: CellData.Terrain.FOREST,
}
const OUTPUT := {
	CellData.Building.FARM: Vector2i(2, 0),
	CellData.Building.SAWMILL: Vector2i(0, 1),
}
const CHEST := Vector2i(4, 4)

var board := Board.new()
var stock := Vector2i.ZERO
var day := 1
var points := POINTS_PER_DAY
var message := ""

func start(new_seed: int) -> void:
	board.setup(new_seed)
	stock = Vector2i(START_FOOD, START_WOOD)
	day = 1
	points = POINTS_PER_DAY
	message = "แตะช่องหมอกเพื่อสำรวจ"

func over() -> bool:
	return board.lost or board.won

func count(kind: int) -> int:
	var n := 0
	for c in board.cells:
		if c.building == kind:
			n += 1
	return n

func build_cost(kind: int) -> Vector2i:
	if kind == CellData.Building.FARM and count(kind) == 0:
		return Vector2i.ZERO
	return BUILD_COST[kind]

static func multiplier(number: int) -> int:
	return clampi(number, 1, 3)

func income() -> Vector2i:
	var total := Vector2i.ZERO
	for c in board.cells:
		if c.building != CellData.Building.NONE:
			total += OUTPUT[c.building] * multiplier(c.number)
	return total

## สำรวจช่อง คืนรายการช่องที่เพิ่งเปิด
func explore(p: Vector2i) -> Array[Vector2i]:
	var none: Array[Vector2i] = []
	if over() or not board.inside(p):
		return none
	var c := board.at(p)
	if c.opened:
		message = "ช่องนี้ผลิตได้ %d เท่า" % multiplier(c.number)
		return none
	if c.flagged:
		message = "ช่องนี้ปักธงอยู่ ปลดธงก่อน"
		return none
	if not _pay(OPEN_COST[c.terrain]):
		return none
	var newly := board.open(p)
	message = "หมอกจางลงแล้ว"
	if c.terrain == CellData.Terrain.HILL and not c.nest:
		stock += CHEST
		message = "เจอหีบ! " + cost_text(CHEST)
	_use_point()
	return newly

func can_build(p: Vector2i, kind: int) -> bool:
	if over() or not board.inside(p) or p == Board.CAMP:
		return false
	var c := board.at(p)
	return c.opened and c.building == CellData.Building.NONE and c.terrain == BUILD_ON[kind]

func build(p: Vector2i, kind: int) -> bool:
	if over():
		return false
	if not can_build(p, kind):
		message = "ฟาร์มสร้างบนทุ่งหญ้าว่าง" if kind == CellData.Building.FARM else "โรงเลื่อยสร้างบนป่าที่เปิดแล้ว"
		return false
	if not _pay(build_cost(kind)):
		return false
	board.at(p).building = kind
	message = "สร้างเสร็จแล้ว"
	_use_point()
	return true

func can_scavenge() -> bool:
	return not over() and (stock.x == 0 or stock.y == 0)

## ทางออกเมื่อของหมด: ได้ของที่เหลือศูนย์อย่างละ 1 แล้วจบวันทันที
func scavenge() -> void:
	if not can_scavenge():
		return
	var found := Vector2i(int(stock.x == 0), int(stock.y == 0))
	stock += found
	message = "เก็บของป่าได้ " + cost_text(found)
	_finish_day()

func end_day() -> void:
	if over():
		return
	message = ""
	_finish_day()

func _finish_day() -> void:
	var got := income()
	stock += got
	day += 1
	points = POINTS_PER_DAY
	var report := "เช้าวันที่ %d" % day
	if got != Vector2i.ZERO:
		report += " ผลิตได้ " + cost_text(got)
	message = report if message == "" else message + "\n" + report

func _use_point() -> void:
	points -= 1
	if points == 0 and not over():
		_finish_day()

func _pay(cost: Vector2i) -> bool:
	if stock.x < cost.x or stock.y < cost.y:
		message = "ของไม่พอ ต้องใช้ " + cost_text(cost)
		return false
	stock -= cost
	return true

static func cost_text(v: Vector2i) -> String:
	if v == Vector2i.ZERO:
		return "ฟรี"
	var parts: PackedStringArray = []
	if v.x > 0:
		parts.append("อาหาร %d" % v.x)
	if v.y > 0:
		parts.append("ไม้ %d" % v.y)
	return " ".join(parts)
