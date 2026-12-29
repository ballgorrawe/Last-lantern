class_name Guide
extends RefCounted
## อัศวินเฝ้าตะเกียง: บทสอนทีละขั้น แล้วเปลี่ยนเป็นคำแนะนำตามสถานการณ์

const SEED := 280        # กระดานสอนตายตัว ทุกขั้นต้องมีช่องให้ชี้ (มีทดสอบใน test_game.gd)
const SUPPLIES := Vector3i(12, 4, 0)   # เสบียงแถมในบทสอน
# press = กดปุ่ม, tap = แตะช่อง, look = ดูเฉย ๆ
# ทุกขั้นบอกก่อนว่าคืออะไรหรือทำไปทำไม แล้วค่อยบอกให้กด (เว็บตัดบรรทัดไทยเองไม่ได้ ต้องใส่ \n)
const LESSON := [
	["look", "camp", "นี่คือค่ายของเรา รอบ ๆ คือหมอกคำสาป\nในหมอกมีฐานศัตรู %d แห่ง กับถ้ำราชาก็อบลิน\nล้มราชาก็อบลินได้เมื่อไร คือชนะ" % Board.NEST_COUNT],
	["look", "power", "เทียนคือแรงของวันนี้ มี 3 เล่ม\nเปิดหมอก สร้างตึก หรือตีฐาน ใช้ครั้งละ 1\nหมดแล้วกดจบวัน เช้ามาได้คืนครบ"],
	["press", "shop", "ทหารต้องกินอาหาร และตีฐานก็ใช้อาหาร\nเราจึงต้องมีฟาร์มก่อน\nกดเปิดร้านค้า"],
	["press", "farm", "ฟาร์มให้อาหารทุกวัน\nหลังแรกฟรี กดซื้อเลย"],
	["tap", "farm_plot", "เลขบนช่องยิ่งสูง ฟาร์มยิ่งได้อาหารมาก\nแต่ก็มีฐานศัตรูอยู่ใกล้มากขึ้นด้วย\nแตะช่องนี้เพื่อวางฟาร์ม"],
	["press", "explore", "กล้องส่องทางไกลคือปุ่มสำรวจ\nกดปุ่มนี้ก่อน แล้วแตะหมอกที่อยากเปิด\nที่ของเราจะกว้างขึ้น ลองกดกล้องเลย"],
	["tap", "safe", "เลือกกล้องแล้ว ทีนี้แตะหมอกช่องนี้\nช่องนี้ปลอดภัยแน่ เปิดแล้วเป็นที่ของเรา\nใช้เทียน 1 กับอาหารนิดเดียว"],
	["look", "clue", "เลขคือจำนวนฐานศัตรูใน 8 ช่องรอบมัน\nช่องนี้เลข 1 และเหลือหมอกติดกันช่องเดียว\nฐานจึงอยู่ใต้หมอกช่องนั้นแน่นอน"],
	["press", "raid", "ถ้าเผลอเปิดเจอฐานศัตรู จะเสียทหาร 1 คน\nรู้แล้วว่าอยู่ไหน ส่งคนไปตีก่อนดีกว่า\nกดปุ่มดาบ"],
	["tap", "nest", "ตีได้เฉพาะฐานที่เราเปิดทางไปถึงแล้ว\nได้ไม้กับที่ดินเพิ่ม แต่บางครั้งเสียทหาร 1 คน\nแตะช่องนี้เพื่อส่งคนไปตี"],
	["press", "end", "เทียนหมดแล้ว แต่ยังจ้างทหารได้\nหรือกดธง มาร์กช่องที่สงสัยไว้กันลืม\nพร้อมแล้วกดจบวัน"],
	["press", "shop", "ไม้ใช้สร้างตึกและซ่อมตึกที่พัง\nมาหาทางได้ไม้ทุกวันกัน\nกดเปิดร้านค้า"],
	["press", "sawmill", "โรงเลื่อยให้ไม้ทุกวัน ต้องวางบนป่า\nกดซื้อ"],
	["tap", "mill_plot", "ช่องนี้เป็นป่า\nแตะเพื่อวางโรงเลื่อย"],
	["look", "store", "เลขหน้าคือของที่มี เลขหลังคือเก็บได้มากสุด\nของที่เกินจะหายไป\nอยากเก็บเพิ่ม ให้ซื้อคลังที่ร้านค้า"],
	["press", "lantern", "บางทีตัวเลขก็ยังบอกไม่ได้ว่าฐานอยู่ไหน\nตะเกียงช่วยได้ เลขบนปุ่มคือใช้ได้อีกกี่ครั้ง\nกดปุ่มตะเกียง"],
	["tap", "dark", "ตะเกียงส่องทีละ 9 ช่อง\nแล้วบอกว่าช่องไหนมีฐานศัตรู ช่องไหนปลอดภัย\nแตะเพื่อส่องตรงนี้"],
	["look", "raid_day", "ศัตรูจะออกมาตีเรา กล่องนี้เตือนล่วงหน้า\nว่าจะโดนอะไร อีกกี่คืน และต้องทำอะไร\nแตะกล่องเมื่อไรก็ได้ เพื่อดูว่าเลขมาจากไหน"],
	["press", "shop", "ศัตรูที่มาตีค่ายจะมากขึ้นทุก %d วัน\nทหาร 1 คน สู้ศัตรูได้ 1 ตัว จึงต้องจ้างเพิ่มไว้\nกดเปิดร้านค้า" % Game.RAID_EVERY],
	["press", "hire", "จ้างทหารด้วยอาหาร\nระวัง ถ้าทหารหมดเมื่อไรคือแพ้\nกดจ้าง 1 คน"],
	["look", "goal", "ฐานศัตรูปิดประตูถ้ำของราชาก็อบลินไว้\nตีฐานให้แตก %d แห่ง ประตูจึงเปิด แล้วไปล้มมัน\nไม่รู้จะทำอะไรต่อ ดูคำแนะนำที่มุมซ้ายล่าง" % Game.LAIR_LOCK],
]
# เล่าเรื่องคั่นก่อนขั้นนี้ {ขั้น: ฉากใน story.gd}
const SCENES := {5: "l1", 11: "l2", 15: "l3"}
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
	"ที่ดินใกล้ฐานให้ผลดี แต่อย่าเผลอเปิดเจอศัตรูเข้าล่ะ",
]

var game: Game
var at := LESSON.size()   # ขั้นปัจจุบันของบทสอน
var told := {}            # ฉากคั่นที่เล่าไปแล้ว
var cell := NOWHERE       # ช่องที่บทสอนให้แตะ
var clue := NOWHERE       # ช่องตัวเลขที่ใช้สอนคิดหารัง
var clue_nest := NOWHERE

func begin() -> void:
	at = 0
	told.clear()
	game.event_chance = 0.0   # ไม่ให้เหตุการณ์แทรกบทสอน
	game.stock = SUPPLIES
	_aim()

func stop() -> void:
	at = LESSON.size()
	cell = NOWHERE
	game.event_chance = Game.EVENT_CHANCE

## ฉากที่ต้องเล่าก่อนขั้นนี้ ("" = ไม่มี) เรียกแล้วถือว่าเล่าแล้ว
func scene_now() -> String:
	if not teaching() or told.has(at) or not SCENES.has(at):
		return ""
	told[at] = true
	return SCENES[at]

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
	if game.points == 0 and not flag_mode and not lantern_mode:
		return "แรงหมด จ้างทหารได้อยู่\nพร้อมแล้วกดจบวัน"
	if flag_mode:
		return "ธงไว้มาร์กกันลืม ไม่ปักก็ตีได้\nแตะซ้ำเพื่อเอาออก"
	if raid_mode:
		return "แตะหมอกที่คิดว่ามีฐาน\nแล้วเลือกคนไปตี"
	if lantern_mode:
		return "แตะช่องที่อยากส่อง จะเห็นฐานศัตรูรอบช่องนั้น 3×3"
	# กล่องเตือนบอกแล้วว่าต้องทำอะไร ตรงนี้บอกว่าทำยังไง
	var danger := game.threats()
	if danger and danger[0].nights == 0:
		return "ดูเลขรอบตึก หรือส่อง\nตะเกียง เพื่อหาฐานศัตรู"
	if game.days_to_raid() <= 2 and game.army() < game.raid_force():
		if game.army() >= game.beds():
			return "ค่ายทหารเพิ่มที่พัก\nต้องมีที่ว่าง 2×2 ช่อง"
		return "จ้างทหารที่ร้านค้า\nใช้อาหารคนละ %d" % game.hire_cost().x
	if game.board.cells.any(func(c: CellData): return c.damaged):
		return "ตึกพังไม่ทำงาน แตะตึก\nที่ไฟไหม้เพื่อซ่อม ไม้ %d แรง 1" % Game.REPAIR_COST.y
	if game.count(FARM) == 0:
		return "เปิดร้านค้าสิ ฟาร์มหลังแรกฟรี ได้อาหารทุกวัน"
	if game.can_scavenge() and game.stock.x == 0:
		return "อาหารหมดแล้ว กดเก็บของป่าหรือจบวันเพื่อหาอาหาร"
	if game.can_slay():
		return "%s กดปุ่มใต้ร้านค้า ดูพลังบอสก่อนสู้" % ("ผนึกแตกครบ!" if game.board.boss else "ประตูถ้ำเปิดแล้ว!")
	if game.board.boss and game.days_to_fire() == 0:
		return "คืนนี้มังกรพ่นไฟในเขตแดง! ที่ว่างจะมีหมอกกลับมา"
	if game.trail and game.days_to_thief() <= 1 and not game.trail.any(func(p: Vector2i): return game.board.at(p).building == CellData.Building.TRAP):
		return "โจรจะย่องมาตามรอยเท้า\nวางกับดักขวางทางไว้"
	if game.creep and game.days_to_creep() <= 1 and not game.creep.all(game.blessed):
		return "หมอกคำสาปจะกลืนเขตเขียว\nสร้างหอจอมเวทใกล้ ๆ กันไว้"
	if game.stage >= 2:
		if game.count(MINE) == 0:
			return "สร้างเหมืองบนภูเขาข้างค่าย จะได้เหล็กทุกวัน"
		if game.count(BARRACKS) == 0 and game.can_pay(Game.BUILD_COST[BARRACKS]):
			return "ของพอสร้างค่ายทหารแล้ว ต้องมีที่ว่าง 2×2 ช่อง"
		if game.stage in [4, 5] and game.count(MAGE) == 0 and game.count(BARRACKS) > 0 and game.can_pay(Game.BUILD_COST[MAGE]):
			return "สร้างหอจอมเวทใกล้ฐานต้องสาป\nจึงล้างคำสาปได้"
		if game.count(BARRACKS) > 0 and game.dwarves == 0:
			return "ฝึกคนแคระไว้สักคน %sแพ้ค้อน" % ("โทรลล์" if game.board.cold else "โครงกระดูก")
	if game.board.cells.any(func(c: CellData): return c.scouted and not c.nest and not c.opened):
		return "ช่องกรอบเขียวปลอดภัยแน่ เปิดได้เลย"
	if game.count(SAWMILL) == 0 and game.stock.x >= 3:
		return "ยังไม่มีไม้เข้าเลย สร้างโรงเลื่อยบนป่าสักหลังสิ"
	if game.stage < 2 or game.count(MINE) > 0:
		for axis in 3:
			if game.days_to_full(axis) in [0, 1] and game.income()[axis] > 0:
				return "%sจะล้นคลัง รีบใช้\nหรือสร้างคลังเก็บของเพิ่ม" % ["อาหาร", "ไม้", "เหล็ก"][axis]
	var flagged := _sure_nests(true).filter(func(p: Vector2i): return p != game.board.lair())
	if flagged.any(game.can_raid):
		if flagged.any(func(p: Vector2i): return game.can_raid(p) and _can_win(p)):
			return "เจอฐานศัตรูแล้ว กดดาบไปตีเลย ก่อนศัตรูในฐานเพิ่ม"
	elif not flagged.is_empty():
		return "เห็นฐานศัตรูแล้วแต่ยังไปไม่ถึง\nเปิดหมอกทำทางไปก่อน"
	var known := game.board.deduce()
	if not known.safe.is_empty():
		return "ดูตัวเลขดี ๆ มีช่องที่รู้แน่ว่าปลอดภัยอยู่"
	if known.nests.any(func(p: Vector2i): return not game.board.at(p).flagged):
		return "มีช่องที่รู้แน่ว่าเป็นฐาน กดดาบแล้วแตะตีได้เลย"
	if not game.board.unread().is_empty():
		return "ตัวเลขอยู่ใต้น้ำแข็ง\nซื้อกองไฟไปวางใกล้ ๆ ให้ละลาย"
	if game.lanterns > 0:
		return "ตัวเลขยังบอกไม่ชัด ลองกดส่องใช้ตะเกียงช่วย"
	return "ตัวเลขยังบอกไม่ชัด เลือกช่องที่เสี่ยงน้อยที่สุด"

## คนกับอาหารพอตีฐานนี้ให้แตกไหม
func _can_win(p: Vector2i) -> bool:
	var kind := game.worst(p)
	var party := game.crew(kind, game.camp_force(p), p)
	return game.might(party, kind, p) >= game.camp_force(p) and game.can_pay(game.raid_cost(party))

func night_line() -> String:
	return NIGHT_LINES[game.day % NIGHT_LINES.size()]
