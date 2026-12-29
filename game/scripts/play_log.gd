class_name PlayLog
extends RefCounted
## บันทึกการเล่นไว้ปรับบาลานซ์ เก็บในเครื่องผู้เล่นเท่านั้น ส่งออกด้วยการคัดลอกเอง

const FILE := "user://plays.txt"   # หนึ่งบรรทัดต่อหนึ่งรอบ
const KEEP := 10                   # เก็บรอบล่าสุดเท่านี้ ข้อความที่คัดลอกจะได้ไม่ยาวเกินวางในแชต
const NEAR_DEATH := 2              # เสียทหารแล้วเหลือไม่เกินเท่านี้ นับเป็นเสี่ยงตาย

## จบรอบหรือเลิกกลางคัน: เก็บลงไฟล์แล้วล้างของรอบนี้ เรียกซ้ำได้
static func save(game: Game) -> void:
	if game.diary.is_empty():
		return
	var all := runs()
	all.append(_run(game))
	game.diary = []
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		for run in all.slice(-KEEP):
			f.store_line(JSON.stringify(run))

static func runs() -> Array:
	var out := []
	if FileAccess.file_exists(FILE):
		for line in FileAccess.get_file_as_string(FILE).split("\n", false):
			var run: Variant = JSON.parse_string(line)
			if run is Dictionary:
				out.append(run)
	return out

static func _run(game: Game) -> Dictionary:
	var end := "won" if game.board.won else "lost" if game.board.lost else "quit"
	var raid: Vector2i = Game.STAGES[game.stage].raid
	return {"when": Time.get_datetime_string_from_system(), "stage": game.stage, "seed": game.board.seed_value,
		"raid": [raid.x, raid.y], "end": end, "day": game.day, "sec": roundi(game.seconds), "army": game.army(),
		"nests": game.board.nests_left(), "touch": DisplayServer.is_touchscreen_available(), "steps": game.diary}

## ตัวเลขรวมของหนึ่งรอบ
static func sum_up(run: Dictionary) -> Dictionary:
	var s := {"fog": 0, "raid": 0, "boss": 0, "strike": 0, "near": 0, "hits": 0, "careless": 0, "empty": 0, "broken": 0, "bolts": 0, "spilled": 0, "short": 0}
	for step in run.steps:
		var lost: int = step.get("lost", 0)
		match step.do:
			"open":
				s.fog += lost
				s.hits += lost
				s.careless += int(step.knew in ["nest", "blind"])
			"raid":
				s.empty += int(step.got == "empty")
				s.strike += lost
			"boss":
				s.boss += lost
			"night":
				s.raid += lost
				s.broken += step.broken
				s.bolts += step.bolts
				s.spilled += step.spilled[0] + step.spilled[1] + step.spilled[2]
			"short":
				s.short += 1
		s.near += int(lost > 0 and step.army <= NEAR_DEATH)
	return s

## ข้อความสำหรับวางในแชต: สรุปที่คนอ่านได้ ตามด้วยข้อมูลเต็มแบบบีบอัด
static func text(game: Game) -> String:
	var all := runs()
	if game.diary:
		var now := _run(game)
		now.end = "playing"
		all.append(now)
	var lines := ["Last Lantern log"]
	for run in all:
		var s := sum_up(run)
		lines.append("ด่าน %d %s วันที่ %d ใช้ %d นาที | เสียทหาร ศัตรูบุก %d เปิดเจอศัตรู %d ตีฐาน %d บอส %d | เสี่ยงตาย %d | พลาด: เปิดทั้งที่มีช่องปลอดภัย %d บุกเปล่า %d ของไม่พอ %d | ตึกพัง %d สายฟ้าเหลือ %d ของล้น %d" % [
			run.stage, {"won": "ชนะ", "lost": "แพ้", "quit": "เลิกกลางคัน", "playing": "กำลังเล่น"}[run.end], run.day, ceili(run.sec / 60.0),
			s.raid, s.fog, s.strike, s.boss, s.near, s.careless, s.empty, s.short, s.broken, s.bolts, s.spilled])
	var raw := JSON.stringify(all).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)
	lines.append("DATA:" + Marshalls.raw_to_base64(raw))
	return "\n".join(lines)

static func copy(game: Game) -> void:
	var out := text(game)
	if OS.has_feature("web"):   # บางเบราว์เซอร์ไม่ให้คัดลอกเอง จึงบันทึกเป็นไฟล์ให้แนบแทน
		JavaScriptBridge.eval("(function(t){var p=function(){var a=document.createElement('a');a.href=URL.createObjectURL(new Blob([t],{type:'text/plain'}));a.download='last-lantern-log.txt';a.click()};navigator.clipboard?navigator.clipboard.writeText(t).catch(p):p()})(%s)" % JSON.stringify(out))
	else:
		DisplayServer.clipboard_set(out)
