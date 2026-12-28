class_name Board
extends RefCounted
## กติกากระดาน (ไม่มีภาพในไฟล์นี้)

const SIZE := 8
const NEST_COUNT := 9
const CAMP := Vector2i(3, 3)   # x = หลัก, y = แถว

var seed_value := 0
var cells: Array[CellData] = []
var lost := false
var won := false

func setup(new_seed: int) -> void:
	seed_value = new_seed
	lost = false
	won = false
	cells.clear()
	for i in SIZE * SIZE:
		cells.append(CellData.new())
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var spots: Array[Vector2i] = []
	for y in SIZE:
		for x in SIZE:
			# รอบกองไฟ 3x3 ปลอดภัยเสมอ
			if absi(x - CAMP.x) > 1 or absi(y - CAMP.y) > 1:
				spots.append(Vector2i(x, y))
	for i in NEST_COUNT:
		var k := rng.randi_range(0, spots.size() - 1)
		at(spots[k]).nest = true
		spots.remove_at(k)
	for y in SIZE:
		for x in SIZE:
			var p := Vector2i(x, y)
			for n in neighbors(p):
				if at(n).nest:
					at(p).number += 1
	_place_terrain(rng)
	open(CAMP)

## สุ่มภูมิประเทศโดยไม่ดูตำแหน่งรัง เงาในหมอกจึงไม่ใบ้ว่ามีรัง
func _place_terrain(rng: RandomNumberGenerator) -> void:
	for y in SIZE:
		for x in SIZE:
			if absi(x - CAMP.x) > 1 or absi(y - CAMP.y) > 1:
				var roll := rng.randf()
				if roll < 0.25:
					at(Vector2i(x, y)).terrain = CellData.Terrain.FOREST
				elif roll < 0.37:
					at(Vector2i(x, y)).terrain = CellData.Terrain.HILL
	# มีป่าข้างกองไฟ 1 ช่องเสมอ จะได้สร้างโรงเลื่อยได้ทุกกระดาน
	var ring := neighbors(CAMP)
	at(ring[rng.randi_range(0, ring.size() - 1)]).terrain = CellData.Terrain.FOREST

func at(p: Vector2i) -> CellData:
	return cells[p.y * SIZE + p.x]

func inside(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < SIZE and p.y < SIZE

func neighbors(p: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var n := p + Vector2i(dx, dy)
			if n != p and inside(n):
				out.append(n)
	return out

## เปิดช่อง คืนรายการช่องที่เพิ่งเปิด
func open(p: Vector2i) -> Array[Vector2i]:
	var newly: Array[Vector2i] = []
	if lost or won or not inside(p) or at(p).opened or at(p).flagged:
		return newly
	var queue: Array[Vector2i] = [p]
	while not queue.is_empty():
		var q: Vector2i = queue.pop_back()
		var c := at(q)
		if c.opened or c.flagged:
			continue
		c.opened = true
		newly.append(q)
		if c.nest:
			lost = true
		elif c.number == 0:
			queue.append_array(neighbors(q))
	if not lost:
		won = safe_left() == 0
	return newly

func toggle_flag(p: Vector2i) -> void:
	if not lost and not won and inside(p) and not at(p).opened:
		at(p).flagged = not at(p).flagged

func safe_left() -> int:
	var n := 0
	for c in cells:
		if not c.nest and not c.opened:
			n += 1
	return n

func flag_count() -> int:
	var n := 0
	for c in cells:
		if c.flagged:
			n += 1
	return n
