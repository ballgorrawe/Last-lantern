class_name Medals
extends RefCounted
## เหรียญตรา: เก็บข้ามรอบ หกเหรียญแรกได้จากล้มบอสด่าน 1–6 ที่เหลือเป็นโจทย์ท้าทาย ทุกเหรียญต้องชนะ

const FAST := 15      # ชนะภายในวันนี้
const FEW_LOST := 10  # เสียทหารรวมทั้งรอบได้ไม่เกินเท่านี้
const CATCHES := 6    # จับโจรในรอบเดียว
const FEW_CAMPS := 16 # ล้มบอสโดยตีฐานแตกไม่เกินเท่านี้
# รหัส (ชื่อรูปต่อท้าย medal_), ชื่อ, วิธีได้
const LIST := [
	["king", "ปราบราชาก็อบลิน", "ชนะด่าน 1"],
	["general", "ปราบแม่ทัพกระดูก", "ชนะด่าน 2"],
	["chief", "ปราบหัวหน้าโจร", "ชนะด่าน 3"],
	["black", "ปราบอัศวินดำ", "ชนะด่าน 4"],
	["dragon", "ปราบมังกร", "ชนะด่าน 5"],
	["frost", "ปราบราชาน้ำแข็ง", "ชนะด่าน 6"],
	["swift", "เท้าติดปีก", "ชนะภายใน\nวันที่ %d" % FAST],
	["eagle", "ตาเหยี่ยว", "ชนะโดยไม่เสียทหาร\nตอนเปิดหมอก"],
	["dark", "ฝ่าความมืด", "ชนะโดย\nไม่ใช้ตะเกียง"],
	["shield", "ไม่ทิ้งใคร", "ชนะ เสียทหารรวม\nไม่เกิน %d คน" % FEW_LOST],
	["trap", "นักล่าโจร", "ชนะด่าน 3\nจับโจรได้ %d ครั้ง" % CATCHES],
	["siege", "ท้าบอสเต็มแรง", "ชนะ ตีฐานแตก\nไม่เกิน %d แห่ง" % FEW_CAMPS],
]

## ผู้เล่นที่ชนะก่อนมีเหรียญได้เหรียญบอสย้อนหลัง ดูจากทางเลือกหลังล้มบอสที่เคยบันทึกไว้
static func found() -> Array:
	var got: Array = Menu.setting("medals", "got", [])
	return range(LIST.size()).map(func(i: int): return LIST[i][0]).filter(
		func(id: String): return id in got or Story.verdict(_place(id) + 1) >= 0)

static func _place(id: String) -> int:
	return range(LIST.size()).filter(func(i: int): return LIST[i][0] == id)[0]

## เหรียญที่รอบนี้ทำได้ ดูจากสิ่งที่จดไว้ใน diary (ว่าง = เก็บไปแล้ว ตัดสินไม่ได้)
static func earned(game: Game) -> Array:
	if not game.board.won or game.diary.is_empty():
		return []
	var lost := 0
	var ambushed := 0
	var lanterns := 0
	var caught := 0
	for step in game.diary:
		var fell: int = int(step.get("lost", 0)) + maxi(0, -int(step.get("soldiers", 0)))
		lost += fell
		ambushed += fell if step.do == "open" else 0
		lanterns += int(step.do == "lantern")
		caught += int(step.get("caught", false))
	var out := [LIST[game.stage - 1][0]]
	var tests := {"swift": game.day <= FAST, "eagle": ambushed == 0, "dark": lanterns == 0,
		"shield": lost <= FEW_LOST, "trap": caught >= CATCHES, "siege": game.cleared() <= FEW_CAMPS}
	return out + tests.keys().filter(func(id: String): return tests[id])

## เก็บเหรียญของรอบนี้ คืนเฉพาะเหรียญใหม่ ต้องเรียกก่อน PlayLog.save เพราะตัวนั้นล้าง diary
static func collect(game: Game) -> Array:
	var had := found()
	var fresh := earned(game).filter(func(id: String): return not id in had)
	if fresh:
		Menu.save_setting("medals", "got", had + fresh)
	return fresh
