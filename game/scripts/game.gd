class_name Game
extends RefCounted
## กติกาเกม: วัน แต้มลงมือ ของ สิ่งก่อสร้าง ทหาร และการบุก (ไม่มีภาพในไฟล์นี้)

const POINTS_PER_DAY := 3
# x = อาหาร, y = ไม้, z = เหล็ก
const OPEN_COST := {
	CellData.Terrain.GRASS: Vector3i(1, 0, 0),
	CellData.Terrain.FOREST: Vector3i(2, 0, 0),
	CellData.Terrain.HILL: Vector3i(2, 3, 0),
}
const BUILD_COST := {
	CellData.Building.FARM: Vector3i(0, 2, 0),
	CellData.Building.SAWMILL: Vector3i(3, 0, 0),
	CellData.Building.MINE: Vector3i(0, 3, 0),
	CellData.Building.BARRACKS: Vector3i(0, 4, 2),
	CellData.Building.TOWER: Vector3i(0, 3, 1),
	CellData.Building.MAGE: Vector3i(0, 4, 3),
	CellData.Building.STOREHOUSE: Vector3i(0, 4, 0),
	CellData.Building.BONFIRE: Vector3i(0, 2, 0),   # ไม่ใช้เทียน
	CellData.Building.TRAP: Vector3i(0, 2, 0),
}
const FARM_TOP := 5                   # ฟาร์มแพงขึ้นหลังละ 1 ไม้ แต่ไม่เกินเท่านี้
const BUILD_ON := {
	CellData.Building.FARM: CellData.Terrain.GRASS,
	CellData.Building.SAWMILL: CellData.Terrain.FOREST,
	CellData.Building.MINE: CellData.Terrain.HILL,
}
const OUTPUT := {
	CellData.Building.FARM: Vector3i(1, 0, 0),
	CellData.Building.SAWMILL: Vector3i(0, 1, 0),
	CellData.Building.MINE: Vector3i(0, 0, 1),
}
const FARM_BASE := Vector3i(1, 0, 0)   # ฟาร์มได้เพิ่มเท่านี้เสมอ คนที่วางบนเลขต่ำจึงยังพออยู่ได้
const WHERE := {
	CellData.Building.FARM: "ฟาร์มสร้างบนทุ่งหญ้าว่าง",
	CellData.Building.SAWMILL: "โรงเลื่อยสร้างบนป่าที่เปิดแล้ว",
	CellData.Building.MINE: "เหมืองสร้างบนภูเขาที่เปิดแล้ว",
	CellData.Building.BARRACKS: "ค่ายทหารใช้พื้นที่ว่าง 2×2 ช่อง",
	CellData.Building.TOWER: "หอสร้างบนที่ว่าง ไม่ใช่ภูเขา",
	CellData.Building.MAGE: "หอจอมเวทสร้างบนที่ว่าง ไม่ใช่ภูเขา",
	CellData.Building.STOREHOUSE: "คลังสร้างบนที่ว่าง ไม่ใช่ภูเขา",
	CellData.Building.BONFIRE: "กองไฟก่อบนที่ว่าง ไม่ใช่ภูเขา",
	CellData.Building.TRAP: "กับดักวางบนที่ว่าง ไม่ใช่ภูเขา",
}
const FROZEN := "ตัวเลขอยู่ใต้น้ำแข็ง ก่อกองไฟใกล้ ๆ ให้ละลาย"
const CHEST := Vector3i(4, 4, 0)
const CAMP_STORE := Vector3i(12, 12, 6)   # แคมป์เก็บของได้เท่านี้ ที่เกินหายไป
const HOUSE_STORE := Vector3i(8, 6, 3)    # คลังหนึ่งหลังเก็บเพิ่มเท่านี้
# nests = รังพิเศษเรียงจากไกลแคมป์สุด ที่เหลือเป็นก็อบลิน
# raid = มอนที่บุกค่ายครั้งแรก และจำนวนที่เพิ่มทุกครั้งถัดไป
const STAGES := [
	{},
	{"name": "แสงสุดท้ายในหมอก", "stock": Vector3i(6, 2, 0), "raid": Vector2i(2, 1), "nests": {CellData.Nest.BOSS: 1}},
	{"name": "ค่ายทหาร", "stock": Vector3i(8, 6, 0), "raid": Vector2i(2, 2), "nests": {CellData.Nest.BOSS: 1, CellData.Nest.SKELETON: 8}},
	{"name": "ดงโจร", "thieves": true, "stock": Vector3i(6, 4, 0), "raid": Vector2i(2, 1),
		"nests": {CellData.Nest.BOSS: 1, CellData.Nest.SKELETON: 6, CellData.Nest.BANDIT: 8}},
	{"name": "อัศวินต้องสาป", "creep": true, "stock": Vector3i(10, 8, 0), "raid": Vector2i(2, 1),
		"nests": {CellData.Nest.BOSS: 1, CellData.Nest.CURSED: 6, CellData.Nest.SKELETON: 5, CellData.Nest.BANDIT: 5}},
	{"name": "รังมังกร", "stock": Vector3i(8, 8, 0), "raid": Vector2i(2, 2),
		"nests": {CellData.Nest.SEAL: 3, CellData.Nest.CURSED: 4, CellData.Nest.SKELETON: 4, CellData.Nest.BANDIT: 4}},
	{"name": "ประตูน้ำแข็ง", "stock": Vector3i(12, 12, 2), "raid": Vector2i(2, 2), "cold": true,
		"nests": {CellData.Nest.BOSS: 1, CellData.Nest.WITCH: 6, CellData.Nest.TROLL: 7, CellData.Nest.WOLF: 10}},
]
const DRAGON_STAGE := 5
const LAST_STAGE := 6
# บอสประจำด่าน ล้มได้คือชนะ power = พลังตอนเริ่ม ลดลง MIGHT ต่อรังที่ปราบ (มังกรลดด้วยการสู้แทน)
# kind = แพ้ทางเหมือนศัตรูชนิดไหน
const LAIR_LOCK := 12                 # ต้องปราบรังเท่านี้ ประตูถ้ำบอสจึงเปิด กันรีบล้มบอสโดยข้ามทั้งแมป
const BOSSES := {
	1: {"name": "ราชาก็อบลิน", "picture": "goblin_king", "power": 300, "kind": CellData.Nest.GOBLIN},
	2: {"name": "แม่ทัพโครงกระดูก", "picture": "skeleton_general", "power": 300, "kind": CellData.Nest.SKELETON},
	3: {"name": "หัวหน้าโจร", "picture": "bandit_chief", "power": 300, "kind": CellData.Nest.BANDIT},
	4: {"name": "อัศวินดำ", "picture": "black_knight", "power": 300, "kind": CellData.Nest.CURSED},
	5: {"name": "มังกร", "picture": "dragon", "power": 250, "kind": CellData.Nest.GOBLIN},
	6: {"name": "ราชาน้ำแข็ง", "picture": "frost_king", "power": 325, "kind": CellData.Nest.TROLL},
}
const MIGHT := 10                     # พลังของคนหนึ่งคนตามปกติ ของหอหนึ่งหลัง และที่บอสเสียต่อรังที่ปราบ
# แพ้ทาง: พลังของทหาร, คนแคระ ต่อคน เมื่อเจอศัตรูชนิดนี้ (ไม่อยู่ในตาราง = ก็อบลิน)
const WORTH := {
	CellData.Nest.GOBLIN: Vector2i(10, 10),
	CellData.Nest.SKELETON: Vector2i(5, 20),
	CellData.Nest.BANDIT: Vector2i(10, 5),
	CellData.Nest.CURSED: Vector2i(5, 5),   # ฐานอยู่ในเขตหอจอมเวทแล้วเท่ากับก็อบลิน
	CellData.Nest.WOLF: Vector2i(10, 5),
	CellData.Nest.TROLL: Vector2i(5, 15),
	CellData.Nest.WITCH: Vector2i(5, 5),    # มีกองไฟครบ WITCH_FIRES แล้วเท่ากับก็อบลิน
}
const WITCH_FIRES := 3
const CAMP_FORCE := Vector2i(20, 60)  # พลังรังใกล้แคมป์สุดและไกลสุด ห่างช่องละ MIGHT
const TOWN_CHEST := Vector3i(4, 4, 2)
const LOOTS := {
	CellData.Nest.GOBLIN: Vector3i(0, 3, 0), CellData.Nest.SKELETON: Vector3i(0, 3, 1),
	CellData.Nest.BANDIT: Vector3i(4, 3, 1), CellData.Nest.CURSED: Vector3i(0, 3, 1),
	CellData.Nest.SEAL: Vector3i(4, 4, 2), CellData.Nest.BOSS: Vector3i.ZERO,
	CellData.Nest.WOLF: Vector3i(4, 3, 0), CellData.Nest.TROLL: Vector3i(0, 4, 2), CellData.Nest.WITCH: Vector3i(0, 4, 1),
}
const STOLEN := Vector3i(3, 3, 0)     # เผลอเปิดโดนโจร โดนขโมยไม่เกินเท่านี้
const DRAGON_HP: int = BOSSES[5].power
const FIRE_EVERY := 2                 # มังกรพ่นไฟทุกกี่วัน
const SEALS := 3
const THIEF_EVERY := 3                # ด่าน 3 โจรย่องมาขโมยของทุกกี่คืน
const THIEF_SHARE := 4                # ขโมยหนึ่งในกี่ส่วนของที่มี
const CAUGHT := Vector3i(2, 0, 0)     # ของที่ยึดได้เมื่อโจรติดกับดัก
const CREEP_EVERY := 3                # ด่าน 4 หมอกคำสาปไหลกลับทุกกี่คืน
const CREEP_LEAST := 2                # หมอกกลืนอย่างน้อยกี่ช่อง บวก 1 ต่อฐานต้องสาป
const CREEP_SHARE := 3                # แต่ไม่เกินหนึ่งในกี่ส่วนของที่เปิดแล้ว ค่ายริมมีทางออกทางเดียว ไม่จำกัดแล้วโดนกลืนหมด
const MAGE_RANGE := 3                 # หอจอมเวทล้างคำสาปและกันหมอกได้ไกลกี่ช่อง
const DWARF_COST := Vector3i(3, 0, 2)
const CAMP_BEDS := 4                  # แคมป์รับคนได้เท่านี้
const BARRACKS_BEDS := 4              # ค่ายทหารหนึ่งหลังรับเพิ่มเท่านี้
const START_SOLDIERS := 3
const START_LANTERNS := 3
const HIRE_COST := Vector3i(3, 0, 0)
const HIRE_STEP := 5                  # มีทหารครบทุกเท่านี้ คนต่อไปแพงขึ้น 1 อาหาร
const HIRE_MORE := 3                  # แพงขึ้นได้ไม่เกินเท่านี้
const MARCH_COST := 1                 # อาหารต่อคนที่ออกไปตี บุกซ้ำในวันเดียวกันแพงขึ้นคนละเท่านี้ กันไล่กวาดรังรวดเดียว
const RAID_EVERY := 5
const GROW_EVERY := 3
const GROW_FROM := 6                  # รังเริ่มโตวันนี้ ต้นเกมจึงไม่มีใครมาพังตึก
const KILLS_PER := 3                  # มอนที่บุกค่ายทุกกี่ตัวล้มทหารได้ 1 คน
const ROUT := 3                       # มอนมากกว่าทหารกี่เท่าจึงแพ้ทั้งค่าย
const STRIKE_RISK := 0.4              # โอกาสเสียทหาร 1 คนเมื่อตีฐานแตก
const STRONG_RISK := 0.15             # โอกาสเดียวกันเมื่อพลังเรามากกว่า 2 เท่า
const REPAIR_COST := Vector3i(0, 4, 0)   # ซ่อมตึกหนึ่งหลัง ใช้แรง 1 ด้วย
const LOOKAHEAD := 10                 # มองการโจมตีล่วงหน้ากี่คืน
const NEST_FULL := 3
const NOWHERE := Vector2i(-1, -1)

const RAID_PER := 3                   # ตีฐานแตกทุกเท่านี้ วันบุกมีศัตรูเพิ่ม 1 ตัว ถ้ามากกว่าที่เพิ่มตามวัน
const EVENT_CHANCE := 0.2             # โอกาสเจอเหตุการณ์เมื่อเปิดช่องปลอดภัย
const FIND_TIMES := 2.0               # โอกาสเจอของ เป็นกี่เท่าของโอกาสเจอเหตุการณ์
const FINDS := [{"gain": Vector3i(4, 0, 0)}, {"gain": Vector3i(0, 4, 0)}, {"gain": Vector3i(3, 3, 0)}, {"soldiers": 1}]
# ทางเลือก: cost จ่าย, gain ได้, soldiers/lanterns บวกลบ, scout บอกที่ซ่อนรัง, {} = ไม่เอา
const EVENTS := [
	{"picture": "refugee", "text": "ผู้ลี้ภัยขอเข้าค่าย", "choices": [{"cost": Vector3i(2, 0, 0), "soldiers": 1}, {}]},
	{"picture": "dwarf", "text": "พ่อค้าเร่ขอแลกของ", "choices": [
		{"cost": Vector3i(0, 3, 0), "gain": Vector3i(5, 0, 0)}, {"cost": Vector3i(3, 0, 0), "gain": Vector3i(0, 4, 0)}, {}]},
	{"picture": "bandit", "text": "โจรดักปล้น! จ่าย หรือสู้?", "choices": [
		{"cost": Vector3i(3, 0, 0)}, {"soldiers": -1, "gain": Vector3i(0, 5, 0)}]},
	{"picture": "house", "text": "เจอบ้านร้างกลางหมอก", "choices": [{"gain": Vector3i(3, 2, 0)}]},
	{"picture": "lantern", "text": "เจอน้ำมันตะเกียง", "choices": [{"lanterns": 1}]},
	{"picture": "cursed", "text": "วิญญาณรู้ที่ตั้งฐานศัตรู", "choices": [{"cost": Vector3i(2, 0, 0), "scout": true}, {}]},
]

# การ์ด: ตีรังแตกครบตาม CARD_AT เลือก 1 จาก 3 ใบ สายละใบ ใช้ได้จนจบด่าน แต่ละใบเปลี่ยนวิธีเล่น
const CARD_AT := [3, 6, 9]
const CARDS := {
	"fire": {"path": "นักรบ", "picture": "card_fire", "name": "เพลิงลาม", "text": "ตีฐานแตก ฐานที่ติดกัน\nแตกตามทั้งหมด"},
	"veteran": {"path": "นักรบ", "picture": "card_veteran", "name": "ทหารผ่านศึก", "text": "ทุกคนพลัง +5\nแต่กินอาหาร 2 เท่า"},
	"captive": {"path": "นักรบ", "picture": "card_captive", "name": "เชลยกลับใจ", "text": "ตีฐานแตกทุกครั้ง\nได้ทหาร 1 คน ถ้ามีที่พัก"},
	"rush": {"path": "นักรบ", "picture": "card_rush", "name": "บุกฉับพลัน", "text": "ตีฐานครั้งแรกของวัน\nไม่ใช้เทียน"},
	"crew": {"path": "ช่างเมือง", "picture": "card_crew", "name": "แรงงานอาสา", "text": "สร้างและซ่อมตึก\nไม่ใช้เทียน"},
	"bounty": {"path": "ช่างเมือง", "picture": "card_bounty", "name": "ฤดูเก็บเกี่ยว", "text": "สร้างตึกเสร็จ ได้ผลผลิต\n3 วันทันที"},
	"vault": {"path": "ช่างเมือง", "picture": "card_vault", "name": "คลังใต้ดิน", "text": "เก็บของได้ไม่จำกัด\nไม่มีอะไรล้นอีก"},
	"rampart": {"path": "ช่างเมือง", "picture": "card_rampart", "name": "เมืองป้อมปราการ", "text": "ตึกทุก 3 หลัง\nกันศัตรูบุกค่ายได้ 1 ตัว"},
	"eternal": {"path": "ผู้ถือตะเกียง", "picture": "card_eternal", "name": "ไฟไม่มีวันดับ", "text": "ทุกเช้า\nได้ส่องตะเกียงเพิ่ม 1 ครั้ง"},
	"fourth": {"path": "ผู้ถือตะเกียง", "picture": "card_fourth", "name": "เทียนเล่มที่สี่", "text": "ทุกวันมีเทียน\n4 เล่ม"},
	"guide": {"path": "ผู้ถือตะเกียง", "picture": "card_guide", "name": "แสงนำทาง", "text": "เปิดหมอก ช่องปลอดภัย\nรอบช่องนั้นเปิดด้วย"},
	"ghost": {"path": "ผู้ถือตะเกียง", "picture": "card_ghost", "name": "ย่องเงียบ", "text": "เปิดเจอศัตรู\nไม่เสียทหารและของ"},
}
const NO_LIMIT := 9999

var board := Board.new()
var cards := []        # การ์ดที่เลือกแล้วในรอบนี้
var offer := []        # การ์ดที่รอให้เลือก
var event := {}        # เหตุการณ์ที่รอผู้เล่นเลือก
var event_chance := EVENT_CHANCE
var luck := RandomNumberGenerator.new()
var stage := 1
var dwarves := 0       # ทหารพิเศษ นับเป็นทหารคนหนึ่งตอนกันค่าย
var repelled := false  # ตีฐานล่าสุดแล้วไม่แตก
var stolen := Vector3i.ZERO   # ของที่โจรเพิ่งขโมยไป
var dragon := 0        # แรงมังกรที่เหลือ
var fire_at := Vector2i(-1, -1)   # กลางพื้นที่ 3x3 ที่มังกรจะพ่นไฟ
var trail: Array[Vector2i] = []   # ช่องที่โจรจะย่องผ่าน จากหมอกมาถึงข้างแคมป์
var jailed := 0         # โจรที่จับได้ตั้งแต่วันบุกครั้งก่อน วันบุกครั้งหน้าน้อยลงเท่านี้
var creep: Array[Vector2i] = []   # ช่องที่หมอกคำสาปจะกลืน
var duel := {}         # ผลการสู้มังกรครั้งล่าสุด
var stock := Vector3i.ZERO
var spilled := Vector3i.ZERO   # ของที่เพิ่งได้แต่คลังเต็ม เก็บไม่ลง
var day := 1
var points := POINTS_PER_DAY
var _free := false      # งานล่าสุดไม่ใช้เทียน
var soldiers := START_SOLDIERS
var lanterns := START_LANTERNS
var raids_today := 0
var found := {}         # ของที่เจอในหมอกช่องล่าสุด หนึ่งใน FINDS
var message := ""
var fell := 0          # ตีฐานล่าสุดแล้วเสียกี่คน
var hurt := false      # การกดล่าสุดทำให้เสียทหาร
var report := {}       # ผลของวันที่เพิ่งจบ ให้หน้าสรุปใช้
var logging := false   # จดทุกการกระทำลง diary (เปิดเฉพาะตอนคนเล่น)
var diary := []        # สิ่งที่ทำในรอบนี้ตามลำดับ ให้ PlayLog
var seconds := 0.0     # เวลาที่เล่นจริงในรอบนี้
var _last_note := 0

func start(new_seed: int, new_stage := 1) -> void:
	stage = new_stage
	dwarves = 0
	repelled = false
	stolen = Vector3i.ZERO
	board.cold = STAGES[stage].get("cold", false)
	board.setup(new_seed, STAGES[stage].nests, Lands.shape(stage, new_seed))
	board.boss = stage == DRAGON_STAGE
	luck.seed = new_seed   # กระดานเดิมเจอเหตุการณ์ลำดับเดิม
	duel = {}
	dragon = DRAGON_HP if board.boss else 0
	fire_at = _next_fire() if board.boss else Vector2i(-1, -1)
	event = {}
	jailed = 0
	trail = _next_trail()
	creep = _next_creep()
	cards = []
	offer = []
	event_chance = EVENT_CHANCE
	stock = STAGES[stage].stock
	day = 1
	points = POINTS_PER_DAY
	soldiers = START_SOLDIERS
	lanterns = START_LANTERNS
	raids_today = 0
	hurt = false
	spilled = Vector3i.ZERO
	report = {"broken": []}
	message = ""
	diary = []
	seconds = 0.0
	_last_note = Time.get_ticks_msec() if logging else 0

func _take(id: String) -> void:
	cards.append(id)
	if id == "fourth":
		points += 1

## เลือกการ์ดในด่านนี้ไปแล้วกี่ใบ
func picked() -> int:
	return cards.size()

func _note(what: String, more := {}) -> void:
	if not logging:
		return
	var now := Time.get_ticks_msec()
	seconds += minf((now - _last_note) / 1000.0, 120.0)   # วางเครื่องทิ้งไว้ไม่นับเป็นเวลาเล่น
	_last_note = now
	var step := {"do": what, "day": day, "sec": roundi(seconds), "bolts": points, "stock": _list(stock), "army": army()}
	step.merge(more)
	diary.append(step)

func _list(v: Vector3i) -> Array:
	return [v.x, v.y, v.z]

## ก่อนลงมือ ตัวเลขบอกอะไรเรื่องช่องนี้: safe, nest, guess = ต้องเดาจริง, blind = เดาทั้งที่มีช่องปลอดภัยให้เปิด
func _knew(p: Vector2i) -> String:
	if not logging:
		return ""
	var known := board.deduce()
	return "nest" if p in known.nests else "safe" if p in known.safe else "guess" if known.safe.is_empty() else "blind"

## บันทึกรอบที่เล่นค้าง ใช้ค่าสุ่มต่อจากเดิม ปิดแล้วเปิดใหม่จึงเปลี่ยนโชคไม่ได้
const SAVE := "user://run.save"
const SAVE_VERSION := 2   # เพิ่มเมื่อเปลี่ยนกติกาจนเซฟเก่าใช้ไม่ได้
const KEPT := ["stage", "dwarves", "dragon", "fire_at", "stock", "day", "points", "soldiers", "lanterns", "event_chance", "raids_today", "diary", "seconds", "cards", "offer", "trail", "creep", "jailed"]
const KEPT_BOARD := ["seed_value", "boss", "map"]
const KEPT_CELL := ["terrain", "building", "cell", "front", "kind", "looted", "nest", "opened", "flagged",
	"scouted", "monsters", "damaged", "number", "rich"]

func keep() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_var({"version": SAVE_VERSION, "luck": [luck.seed, luck.state], "game": _pack(self, KEPT),
			"board": _pack(board, KEPT_BOARD), "cells": board.cells.map(_pack.bind(KEPT_CELL))})

func _pack(from: Object, names: Array) -> Array:
	return names.map(func(n: String): return from.get(n))

## เล่นต่อจากที่บันทึก คืน false ถ้าไม่มีหรือไฟล์ใช้ไม่ได้
func recall() -> bool:
	var f := FileAccess.open(SAVE, FileAccess.READ)
	if f == null or f.get_length() == 0:
		return false
	var data: Variant = f.get_var()
	if not data is Dictionary or not data.get("version") in [1, SAVE_VERSION]:
		return false
	var map: Array = data.board[2] if data.board.size() > 2 else []   # เซฟเก่าเป็นสี่เหลี่ยมเต็มทุกด่าน
	if data.cells.size() != (144 if map.is_empty() else map.size() * map.size()):
		return false
	start(data.board[0], data.game[0])
	board.setup(data.board[0], STAGES[stage].nests, map)
	_unpack(self, KEPT, data.game)
	_unpack(board, KEPT_BOARD, data.board)
	cards = cards.filter(func(id: String): return CARDS.has(id))   # เซฟเก่าอาจมีการ์ดที่เลิกใช้แล้ว
	offer = offer.filter(func(id: String): return CARDS.has(id))
	for i in board.cells.size():
		_unpack(board.cells[i], KEPT_CELL, data.cells[i])
		if data.cells[i].size() < KEPT_CELL.size():   # เซฟเก่ายังไม่จำเลขตอนวางตึก
			board.cells[i].rich = board.cells[i].number
	if data.version == 1:   # เดิมนับแรงมังกรทีละ 1
		dragon *= MIGHT
	luck.seed = data.luck[0]
	luck.state = data.luck[1]
	return true

func _unpack(to: Object, names: Array, values: Array) -> void:
	for i in mini(names.size(), values.size()):   # เซฟเก่าอาจยังไม่มีตัวแปรท้าย ๆ
		to.set(names[i], values[i])

func forget() -> void:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)

func over() -> bool:
	return board.lost or board.won

func count(kind: int) -> int:
	var n := 0
	for c in board.cells:
		if c.building == kind and not c.part():
			n += 1
	return n

## ตึกชนิดนี้ที่ไม่เสียหาย
func working(kind: int) -> int:
	return board.cells.filter(func(c: CellData): return c.building == kind and not c.part() and not c.damaged).size()

## ทุกคนที่ถืออาวุธได้
func army() -> int:
	return soldiers + dwarves

## รับทหารได้กี่คน (ด่านแรกไม่จำกัด)
func beds() -> int:
	return 999 if stage == 1 else CAMP_BEDS + BARRACKS_BEDS * count(CellData.Building.BARRACKS)

## รับทหารหรือคนแคระได้อีกกี่คน
func room() -> int:
	return maxi(0, beds() - army())

func chest() -> Vector3i:
	return CHEST if stage == 1 else TOWN_CHEST

func build_cost(kind: int) -> Vector3i:
	if kind == CellData.Building.FARM and count(kind) == 0:
		return Vector3i.ZERO
	if kind == CellData.Building.FARM:
		return Vector3i(0, mini(count(kind) + 1, FARM_TOP), 0)
	return BUILD_COST[kind]

## ผลผลิตต่อวันของตึกที่วางบนเลขนี้
static func output(kind: int, number: int) -> Vector3i:
	return OUTPUT[kind] * multiplier(number) + (FARM_BASE if kind == CellData.Building.FARM else Vector3i.ZERO)

func open_cost(terrain: int) -> Vector3i:
	return OPEN_COST[terrain]

## แจกการ์ดสายละใบ ไม่ซ้ำกับที่มีแล้ว
func _deal() -> void:
	if over() or offer or picked() >= CARD_AT.size() or cleared() < CARD_AT[picked()]:
		return
	for path in ["นักรบ", "ช่างเมือง", "ผู้ถือตะเกียง"]:
		var left := CARDS.keys().filter(func(id: String): return CARDS[id].path == path and not id in cards)
		offer.append(left[luck.randi_range(0, left.size() - 1)])

func pick_card(id: String) -> bool:
	if not id in offer:
		return false
	offer = []
	_take(id)
	_note("card", {"id": id, "soldiers": 0})
	_deal()
	return true

static func multiplier(number: int) -> int:
	return clampi(number, 1, 3)

func income() -> Vector3i:
	var total := Vector3i.ZERO
	for c in board.cells:
		if OUTPUT.has(c.building) and not c.damaged:
			total += output(c.building, c.rich)
	return total

## เก็บของได้สูงสุด คลังที่พังไม่นับจนกว่าจะซ่อม
func capacity() -> Vector3i:
	if "vault" in cards:
		return Vector3i.ONE * NO_LIMIT
	return CAMP_STORE + HOUSE_STORE * working(CellData.Building.STOREHOUSE)

## รับของเข้าคลัง ส่วนที่ล้นหายไป ของที่มีเกินอยู่แล้วไม่ถูกทิ้ง
func _gain(got: Vector3i) -> void:
	var kept := got.min((capacity() - stock).max(Vector3i.ZERO))
	spilled = got - kept
	stock += kept

## อีกกี่วันของชนิดนี้เต็มคลัง (0 = เต็มแล้ว, -1 = ไม่เพิ่มขึ้น)
func days_to_full(axis: int) -> int:
	var left := capacity()[axis] - stock[axis]
	var more := income()[axis] - (upkeep() if axis == 0 else 0)
	if left <= 0:
		return 0
	return ceili(left / float(more)) if more > 0 else -1

## ทหารทุก 2 คนกินอาหาร 1 ต่อวัน
func upkeep() -> int:
	return army() if "veteran" in cards else army() / 2

## เหลืออีกกี่คืนมอนสเตอร์จะบุก (0 = คืนนี้)
func days_to_raid() -> int:
	return posmod(-day, RAID_EVERY)

## มอนที่จะมาบุกค่ายครั้งหน้า ยิ่งหลายวันหรือยิ่งตีฐานแตกมาก ยิ่งมากัน (นับทางที่มากกว่า คนเล่นช้าจึงไม่โดนซ้อน)
func raid_force() -> int:
	var wave := (day + days_to_raid()) / RAID_EVERY - 1
	var raid: Vector2i = STAGES[stage].raid
	var force := raid.x + maxi(raid.y * wave, cleared() / RAID_PER)
	return maxi(0, force - mini(working(CellData.Building.TOWER) + jailed, force / 2) - guarded())   # หอและโจรที่จับได้ ลดได้ไม่เกินครึ่ง วันบุกจึงต้องมีทหาร

## รูปแทนศัตรูที่บุก แดนน้ำแข็งไม่มีก็อบลิน
func raider() -> String:
	return "wolf" if board.cold else "goblin"

## ศัตรูที่ตึกช่วยกันไว้
func guarded() -> int:
	if not "rampart" in cards:
		return 0
	return board.cells.filter(func(c: CellData): return c.building != CellData.Building.NONE and not c.part() and not c.damaged).size() / 3

## ทหารที่จะเสียถ้าถูกบุกตอนนี้: ถูกบุกแล้วมีคนล้มเสมอ ขาดคนยิ่งเสียเพิ่ม แต่ไม่เกินครึ่งกองทัพ จะได้ตั้งตัวใหม่ได้
## เว้นแต่มอนมากกว่าเรา ROUT เท่า ค่ายแตก
func raid_loss() -> int:
	var force := raid_force()
	if force == 0:
		return 0
	if force >= army() * ROUT:
		return army()
	return mini(ceili(force / float(KILLS_PER)) + maxi(0, force - army()), ceili(army() / 2.0))

## คืนนี้รังนี้จะออกมาตีตึกข้าง ๆ
func will_sally(p: Vector2i) -> bool:
	return _one_night(_inside_beside(), day) == p

## การโจมตีเมืองครั้งถัดไป: อีกกี่คืน มอนกี่ตัว และตึกที่จะโดน (ว่าง = บุกใหญ่ ทหารต้องรับ) nights 0 = คืนนี้
func next_attack() -> Dictionary:
	var out := {"nights": days_to_raid(), "monsters": raid_force(), "cells": []}
	var list := threats()
	if list.is_empty() or list[0].nights >= out.nights:
		return out
	var nests := {}   # รังเดียวตีหลายตึกได้ นับมอนครั้งเดียว
	out.nights = list[0].nights
	for t in list:
		if t.nights == out.nights:
			out.cells.append(t.cell)
			nests.merge(t.nests)
	out.monsters = nests.size() * NEST_FULL
	return out

## ตึกที่จะโดนตี เรียงจากใกล้สุด: [{cell, nights, nests}] เดินวันไปข้างหน้าด้วยกติกาเดียวกับ _finish_day
func threats() -> Array:
	var inside := _inside_beside()
	var hit := {}
	for night in LOOKAHEAD:
		var nest := _one_night(inside, day + night)
		if nest == NOWHERE:
			continue
		for q in board.neighbors(nest):
			var c := board.at(q)
			if c.building != CellData.Building.NONE and not c.damaged and not hit.has(c.front):
				hit[c.front] = {"cell": c.front, "nights": night, "nests": {nest: true}}
	return hit.values()

func _inside_beside() -> Dictionary:
	var inside := {}
	for p in _nests_beside_buildings():
		inside[p] = board.at(p).monsters
	return inside

## หนึ่งคืนของรังข้างตึก (แก้ inside) คืนรังที่ออกมาตี คืนละรังเดียว คืนวันบุกไม่ออกเพราะไปบุกค่าย
func _one_night(inside: Dictionary, date: int) -> Vector2i:
	for p in inside:
		if date % RAID_EVERY == 0:
			inside[p] = mini(inside[p], 1)
		elif date % GROW_EVERY == 0 and date >= GROW_FROM:
			inside[p] = mini(inside[p] + 1, NEST_FULL)
	if date % RAID_EVERY == 0 or date < GROW_FROM:
		return NOWHERE
	for p in inside:
		if inside[p] >= NEST_FULL:
			inside[p] = 1
			return p
	return NOWHERE

func repair(p: Vector2i) -> bool:
	if over() or not board.at(p).damaged or not _pay_work(REPAIR_COST, "crew" in cards):
		return false
	var front := board.at(p).front
	for c in board.cells:
		if c.building != CellData.Building.NONE and c.front == front:
			c.damaged = false
	_note("repair", {"kind": board.at(p).building})
	points -= int(not _free)
	return true

## สำรวจช่อง คืนรายการช่องที่เพิ่งเปิด
func explore(p: Vector2i) -> Array[Vector2i]:
	hurt = false
	repelled = false
	found = {}
	stolen = Vector3i.ZERO
	spilled = Vector3i.ZERO
	var none: Array[Vector2i] = []
	if over() or not board.inside(p):
		return none
	var c := board.at(p)
	if c.opened:
		message = "ช่องนี้ผลิตได้ %d เท่า" % multiplier(c.number) if board.warm(p) else FROZEN
		return none
	if c.flagged:
		message = "ศัตรูในฐาน %d ตัว ครบ %d จะออกตีตึก" % [c.monsters, NEST_FULL] if c.scouted else "ช่องนี้ปักธงอยู่ เอาธงออกก่อน"
		return none
	var knew := _knew(p)
	if not _pay_work(open_cost(c.terrain)):
		return none
	var newly := board.open(p)
	var safe := c.nest and "ghost" in cards
	if not c.nest and "guide" in cards:
		for n in board.neighbors(p):
			if not board.at(n).nest:
				newly.append_array(board.open(n))
	if c.nest and not safe:
		if c.kind == CellData.Nest.BANDIT:
			stolen = Vector3i(mini(STOLEN.x, stock.x), mini(STOLEN.y, stock.y), 0)
			stock -= stolen
		_lose_soldiers(1)
	elif not c.nest and c.terrain == CellData.Terrain.HILL and not c.looted:
		c.looted = true
		_gain(chest())
	if c.opened and not c.nest and c.terrain != CellData.Terrain.HILL and not over():
		_look_around()
	_note("open", {"at": [p.x, p.y], "knew": knew, "lost": int(c.nest and not safe), "kind": c.kind if c.nest else -1, "stolen": _list(stolen), "found": _list(found.get("gain", Vector3i.ZERO)) + [found.get("soldiers", 0)]})
	points -= int(not _free)
	return newly

## เปิดหมอกช่องปลอดภัย: เจอเหตุการณ์ เจอของ หรือไม่เจออะไร
func _look_around() -> void:
	var roll := luck.randf()
	if roll < event_chance:
		_start_event()
	elif roll < event_chance * (1.0 + FIND_TIMES):
		found = FINDS[luck.randi_range(0, FINDS.size() - 1)]
		_gain(found.get("gain", Vector3i.ZERO))
		soldiers += found.get("soldiers", 0)

func _start_event() -> void:
	var fair := EVENTS.filter(func(e: Dictionary): return e.choices.any(can_choose))
	event = fair[luck.randi_range(0, fair.size() - 1)]

## ไม่ให้เลือกทางที่ของไม่พอ หรือเสียทหารคนสุดท้าย
func can_choose(choice: Dictionary) -> bool:
	var change: int = choice.get("soldiers", 0)
	return can_pay(choice.get("cost", Vector3i.ZERO)) and soldiers + change >= 0 and army() + change > 0

## ทำตามทางเลือก คืนช่องรังที่เพิ่งรู้ หรือ (-1, -1)
func choose(choice: Dictionary) -> Vector2i:
	var met: String = event.get("picture", "")
	event = {}
	if not can_choose(choice):
		return Vector2i(-1, -1)
	stock -= choice.get("cost", Vector3i.ZERO)
	_gain(choice.get("gain", Vector3i.ZERO))
	soldiers += choice.get("soldiers", 0)
	lanterns += choice.get("lanterns", 0)
	_note("event", {"met": met, "took": not choice.is_empty(), "soldiers": choice.get("soldiers", 0)})
	return _tell_nest() if choice.has("scout") else Vector2i(-1, -1)

## เผยรังที่ใกล้แคมป์ที่สุดซึ่งผู้เล่นยังไม่รู้
func _tell_nest() -> Vector2i:
	var best := Vector2i(-1, -1)
	for p in board.land:
		if board.at(p).nest and not board.at(p).scouted and (best.x < 0
				or Vector2(p - board.camp).length() < Vector2(best - board.camp).length()):
			best = p
	if best.x >= 0:
		board.reveal_nest(best)
	return best

## บุกหมอกช่องไหนก็ได้ที่เดินถึง ธงเป็นแค่เครื่องหมายกันลืม
func can_raid(p: Vector2i) -> bool:
	return not over() and board.inside(p) and not board.at(p).opened and p != board.lair() and not _known_safe(p) and reached(p)

func _known_safe(p: Vector2i) -> bool:
	return board.at(p).scouted and not board.at(p).nest

## เสบียงของกองนี้ ถ้าไปตีรังตอนนี้
func raid_cost(party: Vector2i) -> Vector3i:
	return Vector3i((party.x + party.y) * MARCH_COST * (1 + raids_today), 0, 0)

## ช่องนี้อยู่ในเขตหอจอมเวทไหม
func blessed(p: Vector2i) -> bool:
	return p != NOWHERE and board.cells.any(func(c: CellData): return c.building == CellData.Building.MAGE and not c.damaged and maxi(absi(p.x - c.cell.x), absi(p.y - c.cell.y)) <= MAGE_RANGE)

## พลังต่อคน (ทหาร, คนแคระ) เมื่อเจอศัตรูชนิดนี้ที่ช่องนี้
func worth(kind: int, at := NOWHERE) -> Vector2i:
	if kind == CellData.Nest.CURSED and blessed(at):
		kind = CellData.Nest.GOBLIN
	if kind == CellData.Nest.WITCH and working(CellData.Building.BONFIRE) >= WITCH_FIRES:
		kind = CellData.Nest.GOBLIN
	return WORTH.get(kind, WORTH[CellData.Nest.GOBLIN]) + Vector2i.ONE * (5 if "veteran" in cards else 0)

func might(party: Vector2i, kind: int, at := NOWHERE) -> int:
	var each := worth(kind, at)
	return party.x * each.x + party.y * each.y

## พลังของรังที่ช่องนี้ ดูจากระยะเดินเทียบกับทางที่ไกลสุดอย่างเดียว ธงผิดช่องจึงไม่บอกใบ้
func camp_force(p: Vector2i) -> int:
	return clampi(roundi(board.steps[p] * 6.0 / board.reach) * MIGHT, CAMP_FORCE.x, CAMP_FORCE.y)

## ชนิดศัตรูที่เป็นไปได้ในช่องนี้ เท่าที่ตัวเลขรอบ ๆ บอก (ผนึกนับเป็นก็อบลิน) ว่าง = ไม่มีเบาะแส
func suspects(p: Vector2i) -> Array:
	var plain := func(k: int): return CellData.Nest.GOBLIN if k == CellData.Nest.SEAL else k
	if board.at(p).scouted and board.at(p).nest:
		return [plain.call(board.at(p).kind)]
	var out := []
	var first := true
	for n in board.neighbors(p):
		if not board.at(n).opened or n == board.camp or board.at(n).number == 0 or not board.warm(n):
			continue
		var kinds := board.kinds_near(n).map(plain)
		if first:
			for k in kinds:
				if not k in out and k != CellData.Nest.BOSS:
					out.append(k)
		else:
			out = out.filter(func(k: int): return k in kinds)
		first = false
	return out

## ชนิดที่ต้องใช้คนมากที่สุดในบรรดาที่เป็นไปได้ จัดทัพเผื่อไว้แบบนี้จึงไม่มีเซอร์ไพรส์
func worst(p: Vector2i) -> int:
	var out: int = CellData.Nest.GOBLIN
	var most := -1
	for k in suspects(p):
		var party := crew(k, camp_force(p), p)
		var need := party.x + party.y + (100 if might(party, k, p) < camp_force(p) else 0)
		if need > most:
			most = need
			out = k
	return out

## กองที่เล็กที่สุดที่ชนะศัตรูนี้ได้ ใช้คนที่ได้เปรียบก่อน ถ้าไม่มีทางพอคือไปทุกคน
func crew(kind: int, force: int, at := NOWHERE) -> Vector2i:
	var each := worth(kind, at)
	var party := Vector2i.ZERO
	while (party == Vector2i.ZERO or might(party, kind, at) < force) and party.x + party.y < army():   # อย่างน้อย 1 คนเสมอ
		if party.y < dwarves and (each.y > each.x or party.x == soldiers):
			party.y += 1
		else:
			party.x += 1
	return party

## ตีรังที่มีพลังเท่านี้แล้วจะเสียกี่คนแน่ ๆ (0 = ตีแตก) คนสุดท้ายหนีกลับมาได้เสมอ
func raid_toll(party: Vector2i, kind: int, force: int, at := NOWHERE) -> int:
	var short := force - might(party, kind, at)
	return 0 if short <= 0 else clampi(ceili(short / (2.0 * MIGHT)), 1, mini(party.x + party.y, army() - 1)) if army() > 1 else 0

## โอกาสเสีย 1 คนทั้งที่ตีแตก
func raid_risk(party: Vector2i, kind: int, force: int, at := NOWHERE) -> float:
	return STRONG_RISK if might(party, kind, at) >= force * 2 else STRIKE_RISK

func _fits(party: Vector2i) -> bool:
	return party.x >= 0 and party.y >= 0 and party.x + party.y > 0 and party.x <= soldiers and party.y <= dwarves

## เดินจากแคมป์ผ่านช่องที่เปิดแล้วไปถึงข้างช่องนี้ได้ไหม
func reached(p: Vector2i) -> bool:
	var seen := {board.camp: true}
	var next: Array[Vector2i] = [board.camp]
	while not next.is_empty():
		for n in board.neighbors(next.pop_back()):
			if n == p:
				return true
			if board.at(n).opened and not seen.has(n):
				seen[n] = true
				next.append(n)
	return false

## บุกช่องหมอกด้วยกองนี้ (ไม่ระบุ = กองที่พอดี): มีรังจริงได้พื้นที่กับของ ไม่มีรังเสียแค่เสบียง
func raid(p: Vector2i, party := Vector2i.ZERO) -> Array[Vector2i]:
	hurt = false
	fell = 0
	repelled = false
	spilled = Vector3i.ZERO
	var newly: Array[Vector2i] = []
	if not can_raid(p):
		message = "ยังเดินไปไม่ถึง เปิดทางไปก่อน"
		if board.inside(p) and board.at(p).opened:
			message = "ไม่มีศัตรูตรงนี้ แตะหมอกที่คิดว่ามีฐาน"
		elif board.inside(p) and _known_safe(p):
			message = "ช่องนี้ปลอดภัย กดรองเท้าแล้วเปิดได้เลย"
		return newly
	if party == Vector2i.ZERO:
		party = crew(worst(p), camp_force(p), p)
	if not _fits(party):
		return newly
	var knew := _knew(p)
	var kind := board.at(p).kind if board.at(p).nest else -1
	var force := camp_force(p)
	var ours := might(party, kind, p)
	var risk := raid_risk(party, kind, force, p)   # คิดก่อนฐานหาย
	var joined := 0
	if not _pay_work(raid_cost(party), raid_free()):
		return newly
	raids_today += 1
	if kind >= 0 and ours < force:
		repelled = true
		board.reveal_nest(p)
		_fall(raid_toll(party, kind, force, p), party)
	elif board.at(p).nest:
		_gain(loot(p))
		if board.at(p).kind == CellData.Nest.CURSED:
			soldiers += 1   # พ้นคำสาปแล้วมาอยู่กับเรา ไม่ต้องใช้ที่พัก
		newly = board.clear_nest(p)
		if "fire" in cards:
			for n in board.neighbors(p):
				if board.at(n).nest and not board.at(n).kind in [CellData.Nest.BOSS, CellData.Nest.SEAL]:
					newly.append_array(board.clear_nest(n))
		if "captive" in cards and room() > 0:
			soldiers += 1
			joined = 1
		if army() > 1 and luck.randf() < risk:   # คนสุดท้ายไม่ล้มเพราะโชค
			_fall(1, party)
	else:
		board.at(p).flagged = false
		newly = board.open(p)   # ไม่มีใครให้สู้ เสียแค่เสบียงกับแรง
	_note("raid", {"at": [p.x, p.y], "knew": knew, "kind": kind, "sent": [party.x, party.y], "might": ours, "force": force,
		"got": "back" if repelled else "clear" if kind >= 0 else "empty", "lost": fell, "joined": joined})
	points -= int(not _free)
	_deal()
	return newly

func loot(p: Vector2i) -> Vector3i:
	return LOOTS[board.at(p).kind]

## ยิ่งมีทหารมาก คนสมัครใจยิ่งเหลือน้อย
func hire_cost() -> Vector3i:
	return HIRE_COST + Vector3i(mini(army() / HIRE_STEP, HIRE_MORE), 0, 0)

## จ้างทหารไม่ใช้แต้ม
func hire() -> bool:
	if over() or _full() or not _pay(hire_cost()):
		return false
	soldiers += 1
	_note("hire")
	return true

## ฝึกคนแคระไม่ใช้แต้ม แต่ต้องมีค่ายทหารที่ไม่เสียหาย
func train_dwarf() -> bool:
	if over():
		return false
	if working(CellData.Building.BARRACKS) == 0:
		message = "ต้องมีค่ายทหารที่ใช้งานได้"
		return false
	if _full() or not _pay(DWARF_COST):
		return false
	dwarves += 1
	_note("dwarf")
	return true

func _full() -> bool:
	if room() == 0:
		message = "ที่พักเต็ม %d คน สร้างค่ายทหารเพิ่ม" % beds()
		return true
	return false

## ส่องตะเกียงไม่ใช้แต้ม
func use_lantern(p: Vector2i) -> bool:
	if over() or not board.inside(p):
		return false
	if lanterns == 0:
		message = "ตะเกียงหมดแล้ว"
		return false
	lanterns -= 1
	board.scout(p)
	_note("lantern", {"at": [p.x, p.y]})
	return true

## คนในกองที่ออกไปล้ม ทหารธรรมดาก่อน
func _fall(n: int, party: Vector2i) -> void:
	fell = n
	var men := mini(n, party.x)
	soldiers -= men
	dwarves -= n - men
	hurt = n > 0
	if army() == 0:
		board.lost = true

func _lose_soldiers(n: int) -> void:
	hurt = true
	var gone := mini(n, soldiers)   # ทหารธรรมดายืนแถวหน้า ล้มก่อนคนแคระ
	soldiers -= gone
	dwarves = maxi(0, dwarves - (n - gone))
	if army() == 0:
		board.lost = true

func can_build(p: Vector2i, kind: int) -> bool:
	return not over() and not footprint(p, kind).is_empty()

## ช่องทั้งหมดที่ตึกจะกินเมื่อแตะช่องนี้ ช่องหน้าสุดอยู่ท้าย ว่าง = วางไม่ได้
func footprint(p: Vector2i, kind: int) -> Array[Vector2i]:
	var side := 2 if kind == CellData.Building.BARRACKS else 1
	for shift in side * side:
		var front := p + Vector2i(shift % side, shift / side)
		var spots: Array[Vector2i] = []
		for i in range(side * side - 1, -1, -1):
			spots.append(front - Vector2i(i % side, i / side))
		if spots.all(_is_plot.bind(kind)):
			return spots
	return []

func _is_plot(p: Vector2i, kind: int) -> bool:
	if not board.inside(p) or p == board.camp:
		return false
	var c := board.at(p)
	var ground: bool = c.terrain == BUILD_ON[kind] if BUILD_ON.has(kind) else c.terrain != CellData.Terrain.HILL
	return c.opened and c.building == CellData.Building.NONE and ground and (kind == CellData.Building.BONFIRE or board.warm(p))

func build(p: Vector2i, kind: int) -> bool:
	hurt = false   # ผลของการกดครั้งก่อน ไม่ล้างแล้วจอสั่นตอนวางตึก
	repelled = false
	if over():
		return false
	if not can_build(p, kind):
		message = WHERE[kind] if kind == CellData.Building.BONFIRE or board.warm(p) else "พื้นเป็นน้ำแข็ง ก่อกองไฟใกล้ ๆ ก่อน"
		return false
	if not _pay_work(build_cost(kind), build_free(kind)):
		return false
	var spots := footprint(p, kind)
	for q in spots:
		board.at(q).building = kind
		board.at(q).rich = board.at(q).number
		board.at(q).front = spots[-1]
		board.at(q).cell = q
	if kind == CellData.Building.MAGE:
		lanterns += 1
	if "bounty" in cards and OUTPUT.has(kind):
		_gain(output(kind, board.at(p).rich) * 3)
	_note("build", {"at": [p.x, p.y], "kind": kind, "number": board.at(p).number})
	points -= int(not _free)
	return true

## สร้างแล้วไม่ใช้เทียน
func build_free(kind: int) -> bool:
	return kind == CellData.Building.BONFIRE or "crew" in cards

func can_scavenge() -> bool:
	return not over() and (stock.x == 0 or stock.y == 0)

## ทางออกเมื่อของหมด: ได้ของที่เหลือศูนย์อย่างละ 1 แล้วจบวันทันที
func scavenge() -> Vector3i:
	if not can_scavenge():
		return Vector3i.ZERO
	var found := Vector3i(int(stock.x == 0), int(stock.y == 0), 0)
	stock += found
	_finish_day(found)
	return found

func end_day() -> void:
	if over():
		return
	_finish_day()

func _finish_day(found := Vector3i.ZERO) -> void:
	var got := income()
	var eaten := mini(upkeep(), stock.x + got.x)   # ทหารกินก่อน ที่เหลือจึงเข้าคลัง
	stock.x -= eaten
	_gain(got)
	report = {"found": found, "got": got, "eaten": eaten, "raid": -1, "lost": 0, "soldiers": army(), "dwarves": dwarves, "broken": [], "spilled": spilled, "caught": false, "taken": Vector3i.ZERO, "crept": 0}
	if days_to_raid() == 0:   # คืนบุกรังไม่โต จำนวนมอนจึงตรงกับที่เตือนไว้
		_night_raid()
	else:
		if day % GROW_EVERY == 0 and day >= GROW_FROM:
			for c in board.cells:
				if c.nest:
					c.monsters = mini(c.monsters + 1, NEST_FULL)
		_sally()
	if not over() and trail and days_to_thief() == 0:
		_thieves()
	if not over() and creep and days_to_creep() == 0:
		_creep()
	report.burned = board.boss and not over() and days_to_fire() == 0
	if report.burned:
		_burn()
	_note("night", {"got": _list(got), "eaten": eaten, "spilled": _list(spilled), "raid": report.raid, "had": report.soldiers,
		"lost": report.lost, "broken": report.broken.size(), "burned": report.burned, "caught": report.caught, "taken": _list(report.taken), "crept": report.crept, "nests": board.nests_left(), "scavenged": found != Vector3i.ZERO})
	day += 1
	points = daily()
	lanterns += int("eternal" in cards)
	raids_today = 0
	if trail.is_empty():   # ยังไม่มีทางให้โจรเดิน หรือเพิ่งมาไป
		trail = _next_trail()
	if creep.is_empty():
		creep = _next_creep()

func days_to_fire() -> int:
	return posmod(-day, FIRE_EVERY)

## เล็งที่ที่เปิดแล้ว ห่างแคมป์พอให้แคมป์ไม่โดน
func _next_fire() -> Vector2i:
	var open: Array[Vector2i] = []
	var any: Array[Vector2i] = []
	for p in board.land:
		if maxi(absi(p.x - board.camp.x), absi(p.y - board.camp.y)) > 2:
			any.append(p)
			if board.at(p).opened:
				open.append(p)
	var from := any if open.is_empty() else open
	return from[luck.randi_range(0, from.size() - 1)]

func days_to_thief() -> int:
	return posmod(-day, THIEF_EVERY)

func days_to_creep() -> int:
	return posmod(-day, CREEP_EVERY)

## ทางที่โจรจะย่องมา: จากขอบหมอกผ่านช่องว่างที่เปิดแล้วถึงข้างแคมป์ ฐานโจรหมดแล้วไม่มีใครมา
func _next_trail() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not STAGES[stage].get("thieves", false) or not board.cells.any(func(c: CellData): return c.nest and c.kind == CellData.Nest.BANDIT):
		return out
	var from := {board.camp: board.camp}
	var next: Array[Vector2i] = [board.camp]
	var doors: Array[Vector2i] = []
	while not next.is_empty():
		var p: Vector2i = next.pop_front()
		if p != board.camp and board.neighbors(p).any(func(n: Vector2i): return not board.at(n).opened):
			doors.append(p)
		for n in board.neighbors(p):
			var c := board.at(n)
			if not from.has(n) and c.opened and c.terrain != CellData.Terrain.HILL and c.building in [CellData.Building.NONE, CellData.Building.TRAP]:
				from[n] = p
				next.append(n)
	if doors.is_empty():
		return out
	var at := doors[luck.randi_range(doors.size() / 2, doors.size() - 1)]   # ครึ่งที่ไกลแคมป์ ทางจึงยาวพอให้เลือกที่วาง
	while at != board.camp:
		out.append(at)
		at = from[at]
	return out

## โจรเดินตามรอยเท้า เจอกับดักโดนจับ ไม่เจอขโมยของ
func _thieves() -> void:
	for p in trail:
		if board.at(p).building == CellData.Building.TRAP:
			board.at(p).building = CellData.Building.NONE
			report.caught = true
			jailed += 1
			_gain(CAUGHT)
			break
	if not report.caught:
		report.taken = Vector3i(ceili(stock.x / float(THIEF_SHARE)), ceili(stock.y / float(THIEF_SHARE)), ceili(stock.z / float(THIEF_SHARE)))
		stock -= report.taken
	trail = []

## หมอกคำสาปไหลจากขอบหมอกเป็นหย่อม เลือกจากช่องที่เปิดแล้วเท่านั้น จึงไม่บอกใบ้ที่ตั้งฐาน
func _next_creep() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var cursed := board.cells.filter(func(c: CellData): return c.nest and c.kind == CellData.Nest.CURSED).size()
	if not STAGES[stage].get("creep", false) or cursed == 0:
		return out
	var edge: Array[Vector2i] = []
	for p in board.land:
		if board.at(p).opened and maxi(absi(p.x - board.camp.x), absi(p.y - board.camp.y)) > 1 and not blessed(p):
			out.append(p)
			if board.neighbors(p).any(func(n: Vector2i): return not board.at(n).opened):
				edge.append(p)
	if edge.is_empty():
		out.clear()
		return out
	var from := edge[luck.randi_range(0, edge.size() - 1)]
	out.sort_custom(func(a: Vector2i, b: Vector2i):
		var x := (a - from).length_squared()
		var y := (b - from).length_squared()
		return x < y or x == y and a < b)
	return out.slice(0, mini(CREEP_LEAST + cursed, ceili(out.size() / float(CREEP_SHARE))))

## หมอกคำสาปกลืนช่องที่เตือนไว้ เว้นช่องที่มีหอจอมเวทคุ้มครอง
func _creep() -> void:
	for p in creep:
		if not blessed(p):
			_swallow(p)
			report.crept += 1
	creep = []

func in_fire(p: Vector2i) -> bool:
	return board.boss and maxi(absi(p.x - fire_at.x), absi(p.y - fire_at.y)) <= 1

## ไฟมังกร: ตึกเสียหาย ที่ว่างหมอกกลับมา แต่ยังจำได้ว่าปลอดภัย
func _burn() -> void:
	for q in board.neighbors(fire_at) + [fire_at]:
		_swallow(q)
	fire_at = _next_fire()

func _swallow(p: Vector2i) -> void:
	var c := board.at(p)
	if c.building != CellData.Building.NONE:
		_damage(p)
	elif c.opened:
		c.opened = false
		c.scouted = true

func can_slay() -> bool:
	if over():
		return false
	return board.seals().is_empty() if board.boss else board.lair() != NOWHERE and lair_locks() == 0 and reached(board.lair())

## ต้องปราบรังอีกกี่แห่ง ประตูถ้ำบอสจึงเปิด
func lair_locks() -> int:
	return maxi(0, LAIR_LOCK - cleared())

## พลังบอสตอนนี้
func foe() -> int:
	return dragon if board.boss else maxi(MIGHT, BOSSES[stage].power - cleared() * MIGHT)

func cleared() -> int:
	return Board.NEST_COUNT - board.nests_left()

## กองที่พอดีสำหรับบอส หอช่วยยิงโดยไม่ต้องเดินไป
func boss_crew() -> Vector2i:
	return crew(BOSSES[stage].kind, foe() - towers(), board.lair())

func towers() -> int:
	return working(CellData.Building.TOWER) * MIGHT

## พลังที่ใช้สู้บอส ถ้าส่งกองนี้
func power(party: Vector2i) -> int:
	return might(party, BOSSES[stage].kind, board.lair()) + towers()

func slay_cost(party: Vector2i) -> Vector3i:
	return Vector3i((party.x + party.y) * MARCH_COST, 0, 0)

## คนที่จะเสียถ้าส่งกองนี้ไปสู้บอสตอนนี้ (0 = ชนะ)
func slay_loss(party: Vector2i) -> int:
	var left := maxi(0, foe() - power(party))
	return mini(party.x + party.y, ceili(left / float(MIGHT) / (3.0 if board.boss else 2.0)))

## สู้บอส: พลังเราถึงพลังบอสคือชนะ ไม่ถึงเสียทหาร มังกรบาดเจ็บค้างไว้ บอสอื่นหายดีทุกครั้ง
func slay(party := Vector2i.ZERO) -> bool:
	if party == Vector2i.ZERO:
		party = boss_crew()
	if not can_slay() or not _fits(party) or not _pay_work(slay_cost(party)):
		return false
	duel = {"boss": BOSSES[stage], "before": foe(), "power": power(party), "soldiers": party.x + party.y, "dwarves": party.y, "raid": 0, "lost": slay_loss(party)}
	if board.boss:
		dragon = maxi(0, dragon - duel.power)
	if duel.lost == 0:
		board.won = true
	else:
		_fall(duel.lost, party)
	_note("boss", {"foe": duel.before, "power": duel.power, "sent": [party.x, party.y], "lost": duel.lost})
	points -= int(not _free)
	return true

## รังที่โตเต็มออกมาตีตึกที่ติดกัน คืนละรัง และเผยตำแหน่งตัวเอง
func _sally() -> void:
	if day < GROW_FROM:
		return
	for p in _nests_beside_buildings():
		if board.at(p).monsters >= NEST_FULL:
			_damage_beside(p)
			board.at(p).monsters = 1
			board.reveal_nest(p)
			return

## วันบุก
func _night_raid() -> void:
	var force := raid_force()
	report.raid = force
	report.lost = raid_loss()
	jailed = 0
	if force > army():   # มอนเกินทหาร ทะลวงเข้าไปพังตึก
		for p in _nests_beside_buildings():
			_damage_beside(p)
	if report.lost > 0:
		_lose_soldiers(report.lost)
	for c in board.cells:
		c.monsters = mini(c.monsters, 1)

func _nests_beside_buildings() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for p in board.land:
		if board.at(p).nest and board.at(p).kind != CellData.Nest.BOSS and board.neighbors(p).any(
				func(n: Vector2i): return board.at(n).building != CellData.Building.NONE):
			out.append(p)
	return out

func _damage_beside(p: Vector2i) -> void:
	for n in board.neighbors(p):
		if board.at(n).building != CellData.Building.NONE:
			_damage(n)

## ตึกเสียหายทั้งหลัง แม้โดนแค่ช่องเดียว
func _damage(p: Vector2i) -> void:
	if not board.at(p).damaged:
		report.broken.append(board.at(p).building)
	if board.at(p).building in [CellData.Building.BONFIRE, CellData.Building.TRAP]:   # หายไปเลย ทำใหม่ถูกกว่าซ่อม
		board.at(p).building = CellData.Building.NONE
		return
	for c in board.cells:
		if c.building != CellData.Building.NONE and c.front == board.at(p).front:
			c.damaged = true

## จ่ายของสำหรับงานที่ใช้แรง แรงหมดแล้ววันยังไม่จบ ผู้เล่นจ้างคนต่อได้จนกดจบวันเอง
func _pay_work(cost: Vector3i, free := false) -> bool:
	if points <= 0 and not free:
		message = "แรงหมดแล้ว กดจบวันเพื่อพัก"
		return false
	if not _pay(cost):
		return false
	_free = free
	return true

## เทียนวันละกี่เล่ม
func daily() -> int:
	return POINTS_PER_DAY + int("fourth" in cards)

## ตีฐานครั้งนี้ไม่ใช้เทียน
func raid_free() -> bool:
	return "rush" in cards and raids_today == 0

func can_pay(cost: Vector3i) -> bool:
	return stock.x >= cost.x and stock.y >= cost.y and stock.z >= cost.z

func _pay(cost: Vector3i) -> bool:
	if not can_pay(cost):
		var lack := PackedStringArray()
		for axis in 3:
			if stock[axis] < cost[axis]:
				lack.append("%s ไม่พอ! ต้องใช้ %d มี %d" % [["{bread}", "{logs}", "{iron}"][axis], cost[axis], stock[axis]])
		message = "  ".join(lack)
		_note("short", {"cost": _list(cost)})
		return false
	stock -= cost
	return true

## ข้อความที่มีรูปแทนชื่อของ เช่น -2{bread} ใช้กับ BoardView
static func icons(v: Vector3i, sign := "") -> String:
	var parts: PackedStringArray = []
	if v.x > 0:
		parts.append("%s%d{bread}" % [sign, v.x])
	if v.y > 0:
		parts.append("%s%d{logs}" % [sign, v.y])
	if v.z > 0:
		parts.append("%s%d{iron}" % [sign, v.z])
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
		parts.append("{boot}{goblin}")
	return "  ".join(parts)

static func gain_text(v: Vector3i) -> String:
	var parts: PackedStringArray = []
	if v.x > 0:
		parts.append("อาหาร +%d" % v.x)
	if v.y > 0:
		parts.append("ไม้ +%d" % v.y)
	if v.z > 0:
		parts.append("เหล็ก +%d" % v.z)
	return " ".join(parts)

