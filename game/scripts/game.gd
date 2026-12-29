class_name Game
extends RefCounted
## กติกาเกม: วัน แต้มลงมือ ของ สิ่งก่อสร้าง ทหาร และการบุก (ไม่มีภาพในไฟล์นี้)

const POINTS_PER_DAY := 3
const START_FOOD := 6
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
const START_SOLDIERS := 3
const START_LANTERNS := 3
const HIRE_COST := Vector2i(3, 0)
const RAID_COST := Vector2i(4, 0)     # เสบียงบุกรังหนึ่งครั้ง
const LOOT := Vector2i(0, 3)          # รางวัลยึดรัง
const RAID_EVERY := 5
const GROW_EVERY := 3
const NEST_FULL := 3
const MONSTERS_PER_FORCE := 8.0       # มอนสเตอร์กี่ตัวนับเป็นแรงบุก 1

const EVENT_CHANCE := 0.2             # โอกาสเจอเหตุการณ์เมื่อเปิดช่องปลอดภัย
# ทางเลือก: cost จ่าย, gain ได้, soldiers/lanterns บวกลบ, scout บอกที่ซ่อนรัง, {} = ไม่เอา
const EVENTS := [
	{"picture": "refugee", "text": "ผู้ลี้ภัยขอเข้าค่าย", "choices": [{"cost": Vector2i(2, 0), "soldiers": 1}, {}]},
	{"picture": "dwarf", "text": "พ่อค้าเร่ขอแลกของ", "choices": [
		{"cost": Vector2i(0, 3), "gain": Vector2i(5, 0)}, {"cost": Vector2i(3, 0), "gain": Vector2i(0, 4)}, {}]},
	{"picture": "bandit", "text": "โจรดักปล้น! จ่าย หรือสู้?", "choices": [
		{"cost": Vector2i(3, 0)}, {"soldiers": -1, "gain": Vector2i(0, 5)}]},
	{"picture": "house", "text": "เจอบ้านร้างกลางหมอก", "choices": [{"gain": Vector2i(3, 2)}]},
	{"picture": "lantern", "text": "เจอน้ำมันตะเกียง", "choices": [{"lanterns": 1}]},
	{"picture": "cursed", "text": "วิญญาณรู้ที่ซ่อนของรัง", "choices": [{"cost": Vector2i(2, 0), "scout": true}, {}]},
]

var board := Board.new()
var event := {}        # เหตุการณ์ที่รอผู้เล่นเลือก
var event_chance := EVENT_CHANCE
var luck := RandomNumberGenerator.new()
var stock := Vector2i.ZERO
var day := 1
var points := POINTS_PER_DAY
var soldiers := START_SOLDIERS
var lanterns := START_LANTERNS
var message := ""
var hurt := false      # การกดล่าสุดทำให้เสียทหาร
var report := {}       # ผลของวันที่เพิ่งจบ ให้หน้าสรุปใช้

func start(new_seed: int) -> void:
	board.setup(new_seed)
	luck.seed = new_seed   # กระดานเดิมเจอเหตุการณ์ลำดับเดิม
	event = {}
	event_chance = EVENT_CHANCE
	stock = Vector2i(START_FOOD, START_WOOD)
	day = 1
	points = POINTS_PER_DAY
	soldiers = START_SOLDIERS
	lanterns = START_LANTERNS
	hurt = false
	report = {}
	message = ""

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
		if c.building != CellData.Building.NONE and not c.damaged:
			total += OUTPUT[c.building] * multiplier(c.number)
	return total

## ทหารทุก 3 คนกินอาหาร 1 ต่อวัน
func upkeep() -> int:
	return soldiers / 3

## เหลืออีกกี่คืนมอนสเตอร์จะบุก (0 = คืนนี้)
func days_to_raid() -> int:
	return posmod(-day, RAID_EVERY)

## แรงบุกถ้ามอนสเตอร์มาตอนนี้ ต้องมีทหารอย่างน้อยเท่านี้จึงไม่เสียใคร
func raid_force() -> int:
	var monsters := 0
	for c in board.cells:
		monsters += c.monsters
	return ceili(monsters / MONSTERS_PER_FORCE)

## คืนนี้รังนี้จะออกมาตีตึกข้าง ๆ (คืนวันบุกไม่ออก เพราะไปบุกค่ายแทน)
func will_sally(p: Vector2i) -> bool:
	var grown := board.at(p).monsters + int(day % GROW_EVERY == 0)
	return days_to_raid() != 0 and grown >= NEST_FULL and _nests_beside_buildings().has(p)

## สำรวจช่อง คืนรายการช่องที่เพิ่งเปิด
func explore(p: Vector2i) -> Array[Vector2i]:
	hurt = false
	var none: Array[Vector2i] = []
	if over() or not board.inside(p):
		return none
	var c := board.at(p)
	if c.opened:
		message = "ช่องนี้ผลิตได้ %d เท่า" % multiplier(c.number)
		return none
	if c.flagged:
		message = "มอนในรัง %d ตัว ครบ %d จะออกตีตึก" % [c.monsters, NEST_FULL] if c.scouted else "ช่องนี้ปักธงอยู่ เอาธงออกก่อน"
		return none
	if not _pay(OPEN_COST[c.terrain]):
		return none
	var newly := board.open(p)
	if c.nest:
		_lose_soldiers(1)
	elif c.terrain == CellData.Terrain.HILL:
		stock += CHEST
	_use_point()
	if c.opened and c.terrain != CellData.Terrain.HILL and not over() and luck.randf() < event_chance:
		_start_event()
	return newly

func _start_event() -> void:
	var fair := EVENTS.filter(func(e: Dictionary): return e.choices.any(can_choose))
	event = fair[luck.randi_range(0, fair.size() - 1)]

## ไม่ให้เลือกทางที่ของไม่พอ หรือเสียทหารคนสุดท้าย
func can_choose(choice: Dictionary) -> bool:
	var cost: Vector2i = choice.get("cost", Vector2i.ZERO)
	return stock.x >= cost.x and stock.y >= cost.y and soldiers + choice.get("soldiers", 0) > 0

## ทำตามทางเลือก คืนช่องรังที่เพิ่งรู้ หรือ (-1, -1)
func choose(choice: Dictionary) -> Vector2i:
	event = {}
	if not can_choose(choice):
		return Vector2i(-1, -1)
	stock += choice.get("gain", Vector2i.ZERO) - choice.get("cost", Vector2i.ZERO)
	soldiers += choice.get("soldiers", 0)
	lanterns += choice.get("lanterns", 0)
	return _tell_nest() if choice.has("scout") else Vector2i(-1, -1)

## เผยรังที่ใกล้แคมป์ที่สุดซึ่งผู้เล่นยังไม่รู้
func _tell_nest() -> Vector2i:
	var best := Vector2i(-1, -1)
	for i in board.cells.size():
		var p := Vector2i(i % Board.SIZE, i / Board.SIZE)
		if board.cells[i].nest and not board.cells[i].scouted and (best.x < 0
				or Vector2(p - Board.CAMP).length() < Vector2(best - Board.CAMP).length()):
			best = p
	if best.x >= 0:
		board.reveal_nest(best)
	return best

func can_raid(p: Vector2i) -> bool:
	return not over() and board.inside(p) and board.at(p).flagged

## บุกช่องที่ปักธง: มีรังจริงได้พื้นที่กับของ ไม่มีรังเสียทหาร 1
func raid(p: Vector2i) -> Array[Vector2i]:
	hurt = false
	var newly: Array[Vector2i] = []
	if not can_raid(p):
		message = "ปักธงช่องที่คิดว่ามีรังก่อน แล้วค่อยบุก"
		return newly
	if not _pay(RAID_COST):
		return newly
	if board.at(p).nest:
		stock += LOOT
		newly = board.clear_nest(p)
	else:
		board.at(p).flagged = false
		newly = board.open(p)
		_lose_soldiers(1)
	_use_point()
	return newly

## จ้างทหารไม่ใช้แต้ม
func hire() -> bool:
	if over() or not _pay(HIRE_COST):
		return false
	soldiers += 1
	return true

## ส่องตะเกียงไม่ใช้แต้ม
func use_lantern(p: Vector2i) -> bool:
	if over() or not board.inside(p):
		return false
	if lanterns == 0:
		message = "ตะเกียงหมดแล้ว"
		return false
	lanterns -= 1
	board.scout(p)
	return true

func _lose_soldiers(n: int) -> void:
	hurt = true
	soldiers = maxi(0, soldiers - n)
	if soldiers == 0:
		board.lost = true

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
	_use_point()
	return true

func can_scavenge() -> bool:
	return not over() and (stock.x == 0 or stock.y == 0)

## ทางออกเมื่อของหมด: ได้ของที่เหลือศูนย์อย่างละ 1 แล้วจบวันทันที
func scavenge() -> Vector2i:
	if not can_scavenge():
		return Vector2i.ZERO
	var found := Vector2i(int(stock.x == 0), int(stock.y == 0))
	stock += found
	_finish_day(found)
	return found

func end_day() -> void:
	if over():
		return
	_finish_day()

func _finish_day(found := Vector2i.ZERO) -> void:
	var got := income()
	stock += got
	var eaten := mini(upkeep(), stock.x)
	stock.x -= eaten
	report = {"found": found, "got": got, "eaten": eaten, "raid": -1, "lost": 0, "soldiers": soldiers}
	for c in board.cells:
		c.damaged = false
	if day % GROW_EVERY == 0:
		for c in board.cells:
			if c.nest:
				c.monsters = mini(c.monsters + 1, NEST_FULL)
	if days_to_raid() == 0:
		_night_raid()
	else:
		_sally()
	report.damaged = board.cells.filter(func(c: CellData): return c.damaged).size()
	day += 1
	points = POINTS_PER_DAY

## รังที่โตเต็มออกมาตีตึกที่ติดกัน และเผยตำแหน่งตัวเอง
func _sally() -> void:
	for p in _nests_beside_buildings():
		if board.at(p).monsters >= NEST_FULL:
			_damage_beside(p)
			board.at(p).monsters = 1
			board.reveal_nest(p)

## วันบุก: ทหารน้อยกว่าแรงบุกเท่าไร เสียทหารเท่านั้น และตึกที่ติดรังเสียหาย
func _night_raid() -> void:
	var force := raid_force()
	report.raid = force
	report.lost = mini(soldiers, maxi(0, force - soldiers))
	if report.lost > 0:
		for p in _nests_beside_buildings():
			_damage_beside(p)
		_lose_soldiers(report.lost)
	for c in board.cells:
		c.monsters = mini(c.monsters, 1)

func _nests_beside_buildings() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in Board.SIZE:
		for x in Board.SIZE:
			var p := Vector2i(x, y)
			if board.at(p).nest and board.neighbors(p).any(
					func(n: Vector2i): return board.at(n).building != CellData.Building.NONE):
				out.append(p)
	return out

func _damage_beside(p: Vector2i) -> void:
	for n in board.neighbors(p):
		if board.at(n).building != CellData.Building.NONE:
			board.at(n).damaged = true

func _use_point() -> void:
	points -= 1
	if points == 0 and not over():
		_finish_day()

func _pay(cost: Vector2i) -> bool:
	if stock.x < cost.x or stock.y < cost.y:
		message = "ต้องใช้ " + icons(cost)
		return false
	stock -= cost
	return true

## ข้อความที่มีรูปแทนชื่อของ เช่น -2{bread} ใช้กับ BoardView
static func icons(v: Vector2i, sign := "") -> String:
	var parts: PackedStringArray = []
	if v.x > 0:
		parts.append("%s%d{bread}" % [sign, v.x])
	if v.y > 0:
		parts.append("%s%d{logs}" % [sign, v.y])
	return " ".join(parts)

static func choice_text(choice: Dictionary) -> String:
	var parts: PackedStringArray = []
	if choice.has("cost"):
		parts.append(icons(choice.cost, "-"))
	if choice.has("gain"):
		parts.append(icons(choice.gain, "+"))
	if choice.has("soldiers"):
		parts.append("%+d{helmet}" % choice.soldiers)
	if choice.has("lanterns"):
		parts.append("%+d{lantern}" % choice.lanterns)
	if choice.has("scout"):
		parts.append("{spyglass}{goblin}")
	return "  ".join(parts)

static func gain_text(v: Vector2i) -> String:
	var parts: PackedStringArray = []
	if v.x > 0:
		parts.append("อาหาร +%d" % v.x)
	if v.y > 0:
		parts.append("ไม้ +%d" % v.y)
	return " ".join(parts)

