class_name Handbook
extends RefCounted
## คู่มือที่เปิดดูได้ระหว่างเล่น: ของแต่ละอย่างทำอะไร และทำไมต้องใช้ แสดงเฉพาะที่มีในด่านนี้
## แต่ละรายการ: รูป, ชื่อ, ทำอะไร, ทำไมต้องใช้

const TABS := ["ของและคน", "ตึก", "ศัตรู", "การ์ด"]
const BUILDINGS := {
	"farm": ["ได้อาหารทุกวัน เลขบนช่องยิ่งมากยิ่งได้มาก", "ทหารกินทุกวัน ไม่มีฟาร์มจะจ้างหรือบุกไม่ได้"],
	"sawmill": ["ได้ไม้ทุกวัน เลขบนช่องยิ่งมากยิ่งได้มาก", "ตึกทุกหลังและการซ่อมใช้ไม้"],
	"mine": ["ได้เหล็กทุกวัน เลขบนช่องยิ่งมากยิ่งได้มาก", "ค่ายทหารและคนแคระต้องใช้เหล็ก"],
	"barracks": ["รับทหารเพิ่ม %d คน ใช้ที่ 2×2 ช่อง" % Game.BARRACKS_BEDS, "ที่พักเต็มแล้วจ้างเพิ่มไม่ได้ ทัพเล็กล้มบอสไม่ไหว"],
	"trap": ["วางบนรอยเท้า จับโจรก่อนถึงค่าย", "จับได้แล้วของไม่หาย วันบุกศัตรูก็น้อยลง"],
	"tower": ["วันบุกศัตรูน้อยลง 1 สู้บอสช่วยยิง +%d" % Game.MIGHT, "ช่วยกันค่ายตอนทหารน้อย แต่ลดได้ไม่เกินครึ่ง"],
	"mage": ["ล้างคำสาปรอบ ๆ %d ช่อง" % Game.MAGE_RANGE, "ไม่มีหอ ทหารสู้อัศวินต้องสาปได้แค่ครึ่งแรง"],
	"storehouse": ["เก็บของได้มากขึ้น", "ของที่เกินคลังหายไป ต้องสะสมไว้จ้างทัพใหญ่"],
	"bonfire": ["ละลายน้ำแข็งรอบ ๆ %d ช่อง ไม่ใช้เทียน" % Board.FIRE_WARMS, "ตัวเลขไกลไฟอ่านไม่ได้ ครบ %d กองสู้แม่มดได้เต็มแรง" % Game.WITCH_FIRES],
}

static func pages(game: Game, tab: int) -> Array:
	match tab:
		0: return _things(game)
		1: return _buildings(game)
		2: return _foes(game)
	return game.cards.map(func(id: String):
		var card: Dictionary = Game.CARDS[id]
		return [card.picture, card.name, card.text.replace("\n", " "), "ใช้ได้เองจนจบด่าน"])

static func _things(game: Game) -> Array:
	var out := [
		["candle", "เทียน", "แรงของวันนี้ สำรวจ สร้าง ซ่อม ตีฐาน อย่างละ 1", "หมดแล้วกดจบวัน เช้ามาได้เทียนใหม่"],
		["bread", "อาหาร", "ใช้เปิดหมอก จ้างทหาร และส่งคนไปตีฐาน", "ทหารทุก 2 คนกินวันละ 1 ทัพยิ่งใหญ่ยิ่งต้องมีมาก"],
		["logs", "ไม้", "ใช้สร้างและซ่อมตึก", "ได้จากโรงเลื่อย และจากฐานที่ตีแตก"],
		["lantern", "ตะเกียง", "ส่องช่องในหมอกว่ามีศัตรูไหม ไม่ใช้เทียน", "ใช้ตอนตัวเลขบอกไม่ได้ เดาผิดจะเสียทหาร"],
		["pennant", "ธง", "มาร์กช่องที่คิดว่ามีศัตรู ไม่เสียอะไร", "กันลืมและกันแตะพลาด"],
		["soldier", "ทหาร", "ไปตีฐาน และเฝ้าค่ายในวันบุก", "หมดเมื่อไรแพ้ อย่าส่งไปจนค่ายว่าง"],
	]
	if game.stage >= 2:
		out.insert(3, ["iron", "เหล็ก", "ใช้สร้างค่ายทหาร และจ้างคนแคระ", "ได้จากเหมืองบนภูเขา และจากบางฐาน"])
		out.append(["dwarf", "คนแคระ", "ค้อนทุบโทรลล์แตก" if game.board.cold else "ค้อนทุบโครงกระดูกแตก แรงกว่าทหาร 4 เท่า",
			"แต่ช้า สู้%sได้แค่ครึ่งแรง" % ("หมาป่า" if game.board.cold else "โจร")])
	return out

static func _buildings(game: Game) -> Array:
	var out := []
	for id in Shop.GOODS:
		var goods: Dictionary = Shop.GOODS[id]
		if BUILDINGS.has(id) and game.stage >= goods.stage and game.stage <= goods.get("last", game.stage):
			out.append([id, goods.name] + BUILDINGS[id])
	out.append(["fire", "ตึกพัง", "หยุดทำงาน แตะเพื่อซ่อม ใช้ไม้ %d กับเทียน 1" % Game.REPAIR_COST.y, "ฐานที่ติดกับตึก พอศัตรูครบ %d ตัวจะออกมาตี" % Game.NEST_FULL])
	return out

static func _foes(game: Game) -> Array:
	var kinds: Array = Game.STAGES[game.stage].nests.keys().filter(func(k: int): return Menu.NAMES.has(k))
	if not game.board.cold:
		kinds.push_front(CellData.Nest.GOBLIN)
	var out := kinds.map(func(k: int):
		var worth: Vector2i = Game.WORTH[k]
		return [Menu.NAMES[k][0], Menu.NAMES[k][1], Menu.NAMES[k][2], "พลังต่อคน ทหาร %d" % worth.x + (" คนแคระ %d" % worth.y if game.stage >= 2 else "")])
	var boss: Dictionary = Game.BOSSES[game.stage]
	if game.board.boss:
		out.append(["seal", "ผนึก", "ซ่อนอยู่ในหมอก %d แห่ง ตีให้แตก" % Game.SEALS, "แตกครบแล้วจึงสู้มังกรได้"])
		out.append([boss.picture, boss.name, "พ่นไฟเผาตึกและทางทุก %d คืน" % Game.FIRE_EVERY, "ล้มได้คือชนะ แผลไม่หาย สู้หลายรอบได้"])
	else:
		out.append([boss.picture, boss.name, "ล้มได้คือชนะ ถ้ำเปิดเมื่อตีฐานแตก %d แห่ง" % Game.LAIR_LOCK, "ตีฐานแตกยิ่งมาก บอสยิ่งอ่อน"])
	out.append(["moon", "วันบุก", "ศัตรูมาตีค่ายทุก %d วัน" % Game.RAID_EVERY, "มากขึ้นเรื่อย ๆ ทหารน้อยกว่าจะเสียหนัก"])
	var stage: Dictionary = Game.STAGES[game.stage]
	if stage.get("thieves"):
		out.append(["thief", "โจรย่องเบา", "เดินตามรอยเท้ามาขโมยของทุก %d คืน" % Game.THIEF_EVERY, "วางกับดักบนรอยเท้า"])
	if stage.get("creep"):
		out.append(["curse", "หมอกคำสาป", "กลืนช่องที่เปิดแล้วทุก %d คืน" % Game.CREEP_EVERY, "หอจอมเวทกันได้ ตีฐานต้องสาปแล้วหมอกอ่อนลง"])
	if game.board.cold:
		out.append(["frozen", "น้ำแข็ง", "ปิดตัวเลขที่อยู่ไกลไฟ", "ก่อกองไฟให้ละลายก่อน แล้วค่อยเปิดต่อ"])
	return out
