class_name Guide
extends RefCounted
## อัศวินเฝ้าตะเกียง: บทสอนทีละขั้น แล้วเปลี่ยนเป็นคำแนะนำตามสถานการณ์

const SEED := 280        # กระดานสอนตายตัว ทุกขั้นต้องมีช่องให้ชี้ (มีทดสอบใน test_game.gd)
const SUPPLIES := Vector3i(14, 4, 0)   # เสบียงแถมในบทสอน
# press = กดปุ่ม, tap = แตะช่อง, look = ดูเฉย ๆ
const LESSON := [
	["press", "shop", "เปิดร้านค้ากัน!"],
	["press", "farm", "ฟาร์มหลังแรกฟรี ซื้อเลย"],
	["tap", "farm_plot", "วางตรงนี้ เลขสูงได้เยอะ"],
	["tap", "safe", "แตะหมอก เพื่อสำรวจ ใช้สายฟ้า 1"],
	["look", "clue", "เลข 1 แต่เหลือหมอกช่องเดียว รังอยู่ตรงนั้นแน่!"],
	["press", "flag", "หยิบธง"],
	["tap", "nest", "ปักไว้ที่รัง"],
	["press", "raid", "ได้เวลาบุก!"],
	["tap", "nest", "แตะธง ยึดรังเลย"],
	["press", "shop", "กลับไปที่ร้าน"],
	["press", "sawmill", "ซื้อโรงเลื่อย"],
	["tap", "mill_plot", "วางบนป่า ได้ไม้ทุกวัน"],
	["press", "lantern", "ไม่แน่ใจ? ใช้ตะเกียง"],
	["tap", "dark", "ส่องตรงนี้"],
	["look", "raid_day", "พระจันทร์ %d ดวง = อีก %d คืน มอน %d ตัวจะตีเมือง"],
	["press", "shop", "ทหารก็จ้างที่ร้าน"],
	["press", "hire", "จ้างทหารไว้สู้ ถ้าหมดคือแพ้"],
	["look", "goal", "ปราบรังให้หมด คือชนะ!"],
]
const NOWHERE := Vector2i(-1, -1)
const FARM := CellData.Building.FARM
const SAWMILL := CellData.Building.SAWMILL
const MINE := CellData.Building.MINE
const BARRACKS := CellData.Building.BARRACKS
const MAGE := CellData.Building.MAGE
const NIGHT_LINES := [
	"คืนนี้หมอกเงียบผิดปกติ รีบขยายแสงไฟกันเถอะ",
	"ได้กลิ่นขนมปังจากในค่าย ชาวบ้านเริ่มมีหวังแล้ว",
	"ข้าได้ยินเสียงคำรามจากในหมอก ดูตัวเลขให้ดีก่อนก้าว",
	"ตะเกียงยังไม่ดับ ตราบใดที่เรายังเดินหน้า",
	"ที่ดินใกล้รังให้ผลดี แต่อย่าเผลอเปิดโดนรังเข้าล่ะ",
]

var game: Game
var at := LESSON.size()   # ขั้นปัจจุบันของบทสอน
var cell := NOWHERE       # ช่องที่บทสอนให้แตะ
var clue := NOWHERE       # ช่องตัวเลขที่ใช้สอนคิดหารัง
var clue_nest := NOWHERE

func begin() -> void:
	at = 0
	game.event_chance = 0.0   # ไม่ให้เหตุการณ์แทรกบทสอน
	game.stock = SUPPLIES
	_aim()

func stop() -> void:
	at = LESSON.size()
	cell = NOWHERE
	game.event_chance = Game.EVENT_CHANCE

func teaching() -> bool:
	return at < LESSON.size()

func next() -> void:
	at += 1
	if not teaching():
		game.event_chance = Game.EVENT_CHANCE
	_aim()

func _aim() -> void:
	cell = NOWHERE
	if not teaching():
		return
	match LESSON[at][1]:
		"farm_plot":
			var plots := _cells(func(p: Vector2i): return game.can_build(p, FARM))
			plots.sort_custom(func(a: Vector2i, b: Vector2i): return game.board.at(a).number > game.board.at(b).number)
			cell = _first(plots)
		"mill_plot":
			cell = _first(_cells(func(p: Vector2i): return game.can_build(p, SAWMILL)))
		"safe":
			var safe: Array = game.board.deduce().safe
			cell = _first(safe.filter(func(p: Vector2i): return game.board.at(p).terrain == CellData.Terrain.GRASS))
		"clue":
			clue = _first(_cells(_is_clue))
			clue_nest = _first(_closed_beside(clue)) if clue != NOWHERE else NOWHERE
			cell = clue
		"nest":
			cell = clue_nest
		"dark":
			var spots := _cells(func(p: Vector2i): return not game.board.at(p).opened)
			spots.sort_custom(func(a: Vector2i, b: Vector2i): return _hidden_nests(a) > _hidden_nests(b))
			cell = _first(spots)

func _cells(f: Callable) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in Board.SIZE:
		for x in Board.SIZE:
			if f.call(Vector2i(x, y)):
				out.append(Vector2i(x, y))
	return out

## ช่องเลข 1 ที่เหลือหมอกข้าง ๆ ช่องเดียว รังจึงอยู่ตรงนั้นแน่
func _is_clue(p: Vector2i) -> bool:
	var c := game.board.at(p)
	return c.opened and c.number == 1 and c.building == CellData.Building.NONE and _closed_beside(p).size() == 1

func _first(list: Array) -> Vector2i:
	return NOWHERE if list.is_empty() else list[0]

func _closed_beside(p: Vector2i) -> Array:
	return game.board.neighbors(p).filter(func(n: Vector2i): return not game.board.at(n).opened)

func _hidden_nests(p: Vector2i) -> int:
	return (game.board.neighbors(p) + [p]).filter(
		func(n: Vector2i): return game.board.at(n).nest and not game.board.at(n).scouted).size()

## รังที่รู้แน่ แยกตามว่าปักธงแล้วหรือยัง
func _sure_nests(flagged: bool) -> Array:
	return game.board.deduce().nests.filter(func(p: Vector2i): return game.board.at(p).flagged == flagged)

const AGAIN := "แตะซ้ำที่เดิมเพื่อวาง\nหรือแตะช่องอื่นเพื่อย้าย"

func speech(build_mode: int, flag_mode: bool, raid_mode: bool, lantern_mode: bool) -> String:
	if build_mode != CellData.Building.NONE:
		return "ค่ายทหารกินที่ 2×2 ช่อง แตะช่องกรอบเหลือง" if build_mode == BARRACKS else "แตะช่องเหลืองเพื่อวาง แล้วค่อยจ่ายของ"
	if flag_mode:
		return "แตะช่องหมอกที่คิดว่ามีรัง แตะซ้ำเพื่อเอาธงออก"
	if raid_mode:
		return "แตะช่องธงเพื่อบุก ถ้าไม่มีรังจริงจะเสียทหาร 1"
	if lantern_mode:
		return "แตะช่องที่อยากส่อง จะเห็นรังรอบช่องนั้น 3×3"
	# กล่องเตือนบอกจำนวนไปแล้ว ตรงนี้บอกแค่ว่าต้องทำอะไร
	var danger := game.threats()
	if danger and danger[0].nights == 0:
		return "ปราบรังข้างตึกกรอบแดง\nก่อนกดจบวัน"
	if game.days_to_raid() <= 2 and game.raid_loss() > 0:
		if game.army() >= game.beds():
			return "ที่พักทหารเต็มแล้ว สร้างค่ายทหารเพิ่ม!"
		return "จ้างทหารได้ที่ร้านค้า\nรีบเตรียมไว้ก่อนมอนมา"
	if game.board.cells.any(func(c: CellData): return c.damaged):
		return "ตึกพังไม่ทำงาน แตะตึก\nที่ไฟไหม้เพื่อซ่อม ใช้ไม้ %d" % Game.REPAIR_COST.y
	if game.count(FARM) == 0:
		return "เปิดร้านค้าสิ ฟาร์มหลังแรกฟรี ได้อาหารทุกวัน"
	if game.can_scavenge() and game.stock.x == 0:
		return "อาหารหมดแล้ว กดเก็บของป่าหรือจบวันเพื่อหาอาหาร"
	if game.can_slay():
		if game.power() >= game.dragon:
			return "แรงเราพอแล้ว กดปุ่มมังกร จบเรื่องนี้กัน!"
		return "ผนึกแตกครบ! มังกรแรง %d เราแรง %d เพิ่มทหารหรือหอ" % [game.dragon, game.power()]
	if game.board.boss and game.days_to_fire() == 0:
		return "คืนนี้มังกรพ่นไฟในเขตแดง! ที่ว่างจะมีหมอกกลับมา"
	if game.stage >= 2:
		if game.count(MINE) == 0:
			return "สร้างเหมืองบนภูเขาข้างค่าย จะได้เหล็กทุกวัน"
		if game.count(BARRACKS) == 0 and game.can_pay(Game.BUILD_COST[BARRACKS]):
			return "ของพอสร้างค่ายทหารแล้ว ต้องมีที่ว่าง 2×2 ช่อง"
		if game.stage >= 4 and game.count(MAGE) == 0 and game.count(BARRACKS) > 0 and game.can_pay(Game.BUILD_COST[MAGE]):
			return "สร้างหอจอมเวท ไว้ล้างคำสาปอัศวินดำ"
		if game.count(BARRACKS) > 0 and game.dwarves == 0:
			return "ฝึกคนแคระไว้สักคน โครงกระดูกแพ้ค้อนเท่านั้น"
	if game.board.cells.any(func(c: CellData): return c.scouted and not c.nest and not c.opened):
		return "ช่องกรอบเขียวปลอดภัยแน่ เปิดได้เลย"
	if game.count(SAWMILL) == 0 and game.stock.x >= 3:
		return "ยังไม่มีไม้เข้าเลย สร้างโรงเลื่อยบนป่าสักหลังสิ"
	if game.stage < 2 or game.count(MINE) > 0:
		for axis in 3:
			if game.days_to_full(axis) in [0, 1] and game.income()[axis] > 0:
				return "%sจะล้นคลัง รีบใช้\nหรือสร้างคลังเก็บของเพิ่ม" % ["อาหาร", "ไม้", "เหล็ก"][axis]
	var flagged := _sure_nests(true)
	if flagged.any(game.can_raid):
		if game.can_pay(game.raid_cost()):
			return "เจอรังแล้ว กดบุกรังเพื่อยึดพื้นที่ก่อนมันโต"
	elif not flagged.is_empty():
		return "เห็นรังแล้วแต่ยังไปไม่ถึง\nเปิดหมอกทำทางไปก่อน"
	var known := game.board.deduce()
	if not known.safe.is_empty():
		return "ดูตัวเลขดี ๆ มีช่องที่รู้แน่ว่าปลอดภัยอยู่"
	if known.nests.any(func(p: Vector2i): return not game.board.at(p).flagged):
		return "มีช่องที่รู้แน่ว่าเป็นรัง ปักธงแล้วบุกได้เลย"
	if game.lanterns > 0:
		return "ตัวเลขยังบอกไม่ชัด ลองกดส่องใช้ตะเกียงช่วย"
	return "ตัวเลขยังบอกไม่ชัด เลือกช่องที่เสี่ยงน้อยที่สุด"

func night_line() -> String:
	return NIGHT_LINES[game.day % NIGHT_LINES.size()]
