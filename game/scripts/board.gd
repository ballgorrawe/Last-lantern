class_name Board
extends RefCounted
## กติกากระดาน (ไม่มีภาพในไฟล์นี้)

const NEST_COUNT := 24
const CAMP_WARMS := 3          # ค่ายอุ่นรอบตัวกี่ช่อง
const FIRE_WARMS := 2          # กองไฟอุ่นรอบตัวกี่ช่อง

var size := 12               # ด้านของตาราง
var camp := Vector2i(5, 5)   # x = หลัก, y = แถว
var map: Array = []          # แถวตัวอักษรจาก Lands ว่าง = สี่เหลี่ยมเต็ม
var land: Array[Vector2i] = []   # ช่องที่เป็นพื้นดิน เรียงทีละแถว
var steps := {}              # ช่อง -> เดินจากค่ายกี่ก้าว (ไม่นับหมอกและฐาน)
var reach := 0               # ก้าวที่ไกลที่สุดของแผ่นดิน
var seed_value := 0
var cells: Array[CellData] = []
var _solid := {}             # ช่องที่เป็นพื้นดิน ไว้ถามเร็ว ๆ
var lost := false
var won := false
var boss := false      # ด่านมังกร ปราบรังครบยังไม่ชนะ
var cold := false      # แดนน้ำแข็ง ตัวเลขไกลไฟจับเป็นน้ำแข็ง อ่านไม่ได้

func setup(new_seed: int, kinds := {}, new_map := []) -> void:
	seed_value = new_seed
	map = new_map
	_survey()
	lost = false
	won = false
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	# สุ่มใหม่จนได้กระดานที่เริ่มแค่แคมป์ 3x3 และมีช่องให้คิดออกโดยไม่ต้องเดา
	while true:
		var nests := _pick_nests(rng)
		if not neighbors(camp).filter(_borders_fog).all(func(p: Vector2i): return neighbors(p).any(func(n: Vector2i): return nests.has(n))):
			continue
		_place_nests(nests)
		open(camp)
		if not deduce().safe.is_empty():
			break
	_place_terrain(rng)
	for c in cells:
		if c.nest:
			c.monsters = rng.randi_range(0, 2)
	if not kinds.is_empty():
		_place_kinds(kinds)
		# มีภูเขาข้างกองไฟเสมอ จะได้สร้างเหมืองได้ทุกกระดาน (ด่านที่มีแค่บอสไม่มีเหมือง)
		if kinds.keys() != [CellData.Nest.BOSS]:
			at(neighbors(camp).filter(func(p: Vector2i): return at(p).terrain == CellData.Terrain.GRASS)[0]).terrain = CellData.Terrain.HILL
		if lair() != Vector2i(-1, -1):
			reveal_nest(lair())

## หาพื้นดินกับระยะเดินจากค่าย
func _survey() -> void:
	size = 12 if map.is_empty() else map.size()
	camp = Vector2i(5, 5)
	land.clear()
	for y in size:
		for x in size:
			if map.is_empty() or map[y][x] != ".":
				land.append(Vector2i(x, y))
			if map and map[y][x] == "C":
				camp = Vector2i(x, y)
	_solid = {}
	for p in land:
		_solid[p] = true
	steps = {camp: 0}
	var next: Array[Vector2i] = [camp]
	while not next.is_empty():
		var p: Vector2i = next.pop_front()
		reach = steps[p]
		for n in neighbors(p):
			if not steps.has(n):
				steps[n] = steps[p] + 1
				next.append(n)

## ช่องข้างค่ายที่ติดหมอก (ค่ายริมแผ่นดินมีด้านที่ติดเหว)
func _borders_fog(p: Vector2i) -> bool:
	return neighbors(p).any(func(n: Vector2i): return steps[n] > 1)

## รังพิเศษอยู่ไกลแคมป์ที่สุด ผู้เล่นจึงมีเวลาเตรียมตัวก่อนเจอ (kinds: ชนิดรัง -> จำนวน เรียงจากไกลสุด)
func _place_kinds(kinds: Dictionary) -> void:
	var far: Array[Vector2i] = []
	for p in land:
		if at(p).nest:
			far.append(p)
	far.sort_custom(func(a: Vector2i, b: Vector2i): return steps[a] > steps[b] or steps[a] == steps[b] and (a - camp).length_squared() > (b - camp).length_squared())
	for kind in kinds:
		for i in kinds[kind]:
			var spot := 0
			if kind == CellData.Nest.SEAL:   # ผนึกกระจายกัน ไม่อยู่มุมเดียว
				spot = maxi(0, far.find_custom(func(p: Vector2i): return seals().all(
					func(q: Vector2i): return maxi(absi(p.x - q.x), absi(p.y - q.y)) >= 6)))
			at(far.pop_at(spot)).kind = kind

## รังบอส ผู้เล่นรู้ตำแหน่งตั้งแต่เริ่ม (-1,-1 = ไม่มี)
func lair() -> Vector2i:
	for i in cells.size():
		if cells[i].nest and cells[i].kind == CellData.Nest.BOSS:
			return Vector2i(i % size, i / size)
	return Vector2i(-1, -1)

func _fires() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for i in cells.size():
		if cells[i].building == CellData.Building.BONFIRE:
			out.append(Vector2i(i % size, i / size))
	return out

## ช่องนี้อุ่นพอให้อ่านตัวเลขและสร้างตึกได้ไหม
func warm(p: Vector2i, fires := _fires()) -> bool:
	return not cold or maxi(absi(p.x - camp.x), absi(p.y - camp.y)) <= CAMP_WARMS or fires.any(
		func(f: Vector2i): return maxi(absi(p.x - f.x), absi(p.y - f.y)) <= FIRE_WARMS)

## ช่องที่เปิดแล้วแต่ยังเป็นน้ำแข็ง
func frost() -> Dictionary:
	var out := {}
	if not cold:
		return out
	var fires := _fires()
	for p in land:
		if at(p).opened and not warm(p, fires):
			out[p] = true
	return out

## ตัวเลขใต้น้ำแข็งที่ยังมีหมอกอยู่ข้าง ๆ ละลายแล้วได้รู้เพิ่ม
func unread() -> Array:
	return frost().keys().filter(func(p: Vector2i): return at(p).number > 0 and neighbors(p).any(
		func(n: Vector2i): return not at(n).opened and not at(n).scouted))

## ชนิดศัตรูที่ตัวเลขช่องนี้นับอยู่ หนึ่งค่าต่อหนึ่งฐาน เรียงตามชนิด
func kinds_near(p: Vector2i) -> Array:
	var out := neighbors(p).filter(func(n: Vector2i): return at(n).nest).map(func(n: Vector2i): return at(n).kind)
	out.sort()
	return out

func seals() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for i in cells.size():
		if cells[i].nest and cells[i].kind == CellData.Nest.SEAL:
			out.append(Vector2i(i % size, i / size))
	return out

func _pick_nests(rng: RandomNumberGenerator) -> Dictionary:
	var nests := {}
	while nests.size() < NEST_COUNT:
		var p := Vector2i(rng.randi_range(0, size - 1), rng.randi_range(0, size - 1))
		# รอบกองไฟ 3x3 ปลอดภัยเสมอ
		if inside(p) and steps[p] > 1:
			nests[p] = true
	return nests

func _place_nests(nests: Dictionary) -> void:
	cells.clear()
	for i in size * size:
		cells.append(CellData.new())
	for p in nests:
		at(p).nest = true
		for n in neighbors(p):
			at(n).number += 1

## สุ่มภูมิประเทศโดยไม่ดูตำแหน่งรัง เงาในหมอกจึงไม่ใบ้ว่ามีรัง
func _place_terrain(rng: RandomNumberGenerator) -> void:
	for p in land:
		if steps[p] > 1:
			var roll := rng.randf()
			if roll < 0.25:
				at(p).terrain = CellData.Terrain.FOREST
			elif roll < 0.37:
				at(p).terrain = CellData.Terrain.HILL
	# มีป่าข้างกองไฟ 1 ช่องเสมอ จะได้สร้างโรงเลื่อยได้ทุกกระดาน
	var ring := neighbors(camp)
	at(ring[rng.randi_range(0, ring.size() - 1)]).terrain = CellData.Terrain.FOREST

func at(p: Vector2i) -> CellData:
	return cells[p.y * size + p.x]

func inside(p: Vector2i) -> bool:
	return _solid.has(p)

func neighbors(p: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var n := p + Vector2i(dx, dy)
			if n != p and inside(n):
				out.append(n)
	return out

## เปิดช่อง คืนรายการช่องที่เพิ่งเปิด ถ้าโดนรัง รังนั้นถูกเปิดเผยแทน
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
		if c.nest:
			reveal_nest(q)
			continue
		c.opened = true
		newly.append(q)
		if c.number == 0:
			queue.append_array(neighbors(q))
	return newly

func reveal_nest(p: Vector2i) -> void:
	at(p).scouted = true
	at(p).flagged = true

## ยึดรัง: ตัวเลขรอบ ๆ ลดลง และเปิดช่องที่กลายเป็นปลอดภัยแน่ให้ฟรี
func clear_nest(p: Vector2i) -> Array[Vector2i]:
	var c := at(p)
	c.nest = false
	c.kind = CellData.Nest.GOBLIN
	c.flagged = false
	c.monsters = 0
	for n in neighbors(p):
		at(n).number -= 1
	var newly := open(p)
	for n in neighbors(p):
		if at(n).opened and at(n).number == 0:
			for m in neighbors(n):
				newly.append_array(open(m))
	won = not boss and nests_left() == 0
	return newly

func nests_left() -> int:
	var n := 0
	for c in cells:
		if c.nest:
			n += 1
	return n

## ตะเกียงส่อง 3x3: รู้แน่ว่าช่องไหนมีรัง
func scout(p: Vector2i) -> void:
	for q in neighbors(p) + [p]:
		if at(q).nest:
			reveal_nest(q)
		elif not at(q).opened:
			at(q).scouted = true
			at(q).flagged = false

func toggle_flag(p: Vector2i) -> void:
	if not lost and not won and inside(p) and not at(p).opened and not at(p).scouted:
		at(p).flagged = not at(p).flagged

## คิดจากสิ่งที่ผู้เล่นเห็นเท่านั้น: ช่องไหนมีรังแน่ และช่องไหนปลอดภัยแน่
func deduce() -> Dictionary:
	var nests: Array[Vector2i] = []
	var safe: Array[Vector2i] = []
	var known := {}   # ช่อง -> true ถ้ามีรัง
	var numbers: Array[Vector2i] = []
	var ice := frost()
	for p in land:
		if at(p).opened:
			if not ice.has(p) and neighbors(p).any(func(n: Vector2i): return not at(n).opened):
				numbers.append(p)
		elif at(p).scouted:
			known[p] = at(p).nest
	var before := -1
	while before != known.size():
		before = known.size()
		# หมอกที่ยังไม่รู้รอบตัวเลข เก็บเป็นบิตในตาราง 7x7 ที่มีตัวเลขอยู่กลาง
		var clues := {}
		for p in numbers:
			var fog := 0
			var left := at(p).number
			for n in neighbors(p):
				if known.has(n):
					left -= int(known[n])
				elif not at(n).opened:
					fog |= 1 << ((n.y - p.y + 3) * 7 + n.x - p.x + 3)
			if fog != 0:
				clues[p] = [fog, left]
		for p in clues:
			var fog: int = clues[p][0]
			var left: int = clues[p][1]
			if left == 0:
				_learn(known, p, fog, false)
			elif left == _bits(fog):
				_learn(known, p, fog, true)
			# เทียบกับตัวเลขใกล้กัน: ถ้าต่างกันเท่าจำนวนช่องที่มีแต่ฝั่งนี้ ช่องพวกนั้นเป็นรังหมด อีกฝั่งปลอดภัยหมด
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					var other: Array = clues.get(p + Vector2i(dx, dy), [])
					if other.is_empty() or (dx == 0 and dy == 0):
						continue
					var shift: int = dy * 7 + dx
					var theirs: int = other[0] << shift if shift > 0 else other[0] >> -shift
					if fog & theirs != 0 and left - other[1] == _bits(fog & ~theirs):
						_learn(known, p, fog & ~theirs, true)
						_learn(known, p, theirs & ~fog, false)
	for p in known:
		(nests if known[p] else safe).append(p)
	return {"nests": nests, "safe": safe}

func _learn(known: Dictionary, middle: Vector2i, mask: int, nest: bool) -> void:
	for i in 49:
		if mask & (1 << i) != 0:
			known[middle + Vector2i(i % 7 - 3, i / 7 - 3)] = nest

func _bits(mask: int) -> int:
	var n := 0
	while mask != 0:
		mask &= mask - 1
		n += 1
	return n

func safe_left() -> int:
	var n := 0
	for p in land:
		if not at(p).nest and not at(p).opened:
			n += 1
	return n

func flag_count() -> int:
	var n := 0
	for c in cells:
		if c.flagged:
			n += 1
	return n
