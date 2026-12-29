class_name Menu
extends CanvasLayer
## หน้าแรก วิธีเล่น ตั้งค่า พักเกม และจบรอบ

signal new_game(stage: int)
signal replay
signal seed_chosen(seed: int)
signal tutorial
signal day_started

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const FULLSCREEN := Vector2i.ZERO
const SETTINGS := "user://settings.cfg"
const RED := Color("a3301e")
const WIDE := Vector2(300, 44)
const HELP := [
	[["spyglass", 34], ">", ["grass", 44]], "แตะหมอก สำรวจ",
	["2", "=", ["goblin", 38], ["goblin", 38]], "เลข = รังรอบช่อง",
	[["goblin", 38], ">", ["pennant", 36]], "ปักธงที่รัง",
	[["pennant", 34], ["swords", 34], ">", ["logs", 34]], "บุกธง ยึดรัง",
	[["farm", 44], ">", ["bread", 34]], "ฟาร์มให้อาหาร",
	[["sawmill", 44], ">", ["logs", 34]], "โรงเลื่อยให้ไม้",
	[["lantern", 36], ">", ["goblin", 38]], "ตะเกียงส่องหารัง",
	[["helmet", 36], ">", ["goblin", 38]], "ทหารกันวันบุก",
]

# เปิดด่าน 2 ขึ้นไป: เนื้อเรื่องหนึ่งบรรทัด กับของใหม่สี่อย่าง
const STORY := ["", "", "ช่างตีเหล็กคนแคระขอเข้าร่วมกับเรา", "หมู่บ้านข้างหน้าถูกโจรยึดไว้",
	"พระราชาเคยทำสัญญากับมังกร เพื่อชุบชีวิตเจ้าหญิง", "ยกทัพบุกรังมังกร จบเรื่องนี้ด้วยมือเรา"]
# บทพูดก่อนเริ่มด่าน 2 ขึ้นไป: รูป ชื่อ คำพูด (ขึ้นบรรทัดเอง เว็บตัดคำไทยไม่ได้)
const TALES := [[], [], [
	["girl", "เด็กหญิง", "ข้าเห็นแสงไฟ เลยเดินตามมา\nขออยู่ด้วยได้ไหม"],
	["knight", "อัศวินเฝ้าตะเกียง", "เด็กคนเดียวกลางหมอก?\nแล้วตราที่เจ้าถือ... นั่นตราราชวงศ์"],
	["dwarf", "ช่างตีเหล็กคนแคระ", "มีไฟ มีคน ก็ต้องมีค้อน!\nหาเหล็กมา ข้าจะช่วยรบเอง"],
], [
	["refugee", "ชาวบ้าน", "โจรยึดหมู่บ้านของเราไว้\nช่วยพวกเราด้วย!"],
	["girl", "เด็กหญิง", "ท่านอัศวิน ทำไมหมอก\nถึงไม่เคยทำร้ายข้าเลย"],
	["knight", "อัศวินเฝ้าตะเกียง", "ข้าก็สงสัยเหมือนกัน...\nอยู่ใกล้แสงตะเกียงไว้นะ"],
], [
	["cursed", "อัศวินต้องสาป", "ข้าเคยเป็นองครักษ์ของพระราชา\nก่อนที่หมอกจะมา"],
	["cursed", "อัศวินต้องสาป", "เมื่อเจ้าหญิงสิ้นใจ พระราชาทำสัญญา\nกับมังกร แลกชีวิตนางคืนมา"],
	["girl", "เด็กหญิง", "เจ้าหญิงองค์นั้น...\nถือตราแบบเดียวกับข้าหรือเปล่า"],
], [
	["girl", "เจ้าหญิง", "ข้าจำได้แล้ว\nหมอกนี้คือลมหายใจของข้าเอง"],
	["knight", "อัศวินเฝ้าตะเกียง", "ถ้ามังกรล้ม ชะตาของหมอก\nจะอยู่ในมือพวกเรา"],
	["girl", "เจ้าหญิง", "ไปกันเถอะ\nมีท่านอยู่ ข้าไม่กลัวแล้ว"],
]]
const NEW_THINGS := [[], [], [
	[["mine", 44], ">", ["iron", 34]], "เหมืองบนภูเขาให้เหล็ก",
	[["barracks", 52], "=", "2×2"], "ค่ายทหารกินที่ 4 ช่อง",
	[["barracks", 48], ">", ["helmet", 34], "+4"], "ยิ่งมีค่าย ยิ่งรับทหารได้",
	[["dwarf", 44], ["swords", 28], ["skeleton", 44]], "โครงกระดูกแพ้คนแคระ",
], [
	[["tower", 46], ["swords", 28], ["goblin", 40]], "หอหนึ่งหลังกันมอน 1 ตัว",
	[["bandit", 44], ">", ["bread", 30], ["logs", 30]], "เผลอโดนโจร ของหาย",
	[["swords", 30], ["bandit", 44], ">", ["bread", 30], ["iron", 30]], "ปราบโจร ได้ของเยอะ",
	[["dwarf", 44], ["swords", 28], ["skeleton", 44]], "โครงกระดูกยังตามมา",
], [
	[["mage", 46], ["swords", 28], ["cursed", 44]], "หอจอมเวทล้างคำสาป",
	[["cursed", 44], ">", ["soldier", 44], "+1"], "พ้นคำสาปแล้วมาช่วยเรา",
	[["mage", 46], ">", ["lantern", 36], "+1"], "สร้างหอ ได้ตะเกียงเพิ่ม",
	[["goblin", 38], ["bandit", 40], ["skeleton", 40]], "มอนบุกหนักขึ้น เตรียมทหาร",
], [
	[["seal", 40], ["seal", 40], ["seal", 40]], "หาผนึก 3 ชิ้นในหมอก",
	[["dragon", 50], ">", ["fire", 40]], "มังกรพ่นไฟทุก %d วัน" % Game.FIRE_EVERY,
	[["seal", 36], "3/3", ">", ["dragon", 50]], "ผนึกครบ จึงสู้มังกรได้",
	[["helmet", 34], ["tower", 44], ["swords", 28], ["dragon", 50]], "ทหารและหอ ลดแรงมังกร",
]]

var game: Game
var in_run := false   # มีรอบที่เล่นค้างอยู่
var page: Control
var back_action := Callable()
var root := Control.new()
var backdrop: TextureRect
var is_desktop := not (OS.has_feature("web") or OS.has_feature("mobile"))

func _ready() -> void:
	layer = 10
	root.theme = UiKit.theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.06, 0.04, 0.1, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	backdrop = UiKit.image(root, "res://assets/backgrounds/menu.jpg", Vector2.ZERO)
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if is_desktop:
		var saved: Vector2i = setting("window", "size", Vector2i(-1, -1))
		if saved in _sizes():
			_apply_size(saved)

func close() -> void:
	visible = false

## ปุ่ม Esc
func back() -> void:
	if back_action.is_valid():
		back_action.call()

func _open(full_backdrop: bool, on_back: Callable) -> VBoxContainer:
	if page:
		page.queue_free()
	visible = true
	backdrop.visible = full_backdrop
	back_action = on_back
	page = CenterContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(page)
	page.modulate.a = 0.0
	create_tween().tween_property(page, "modulate:a", 1.0, 0.2)
	return _column(page, 3)

func _column(parent: Node, gap: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", gap)
	parent.add_child(v)
	return v

func _heading(parent: Node, text: String, size := 28, color := UiKit.CREAM) -> void:
	var l := UiKit.label(parent, size, text, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", Color("2a1b10"))
	l.add_theme_constant_override("outline_size", 6)

func home() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 70)
	_open(true, Callable()).add_child(row)
	var left := _column(row, 0)
	UiKit.image(left, "res://assets/ui/emblem.png", Vector2(300, 180))
	_heading(left, "Last Lantern", 40)
	_heading(left, "สำรวจหมอก สร้างเมือง และเอาชีวิตรอด", 14, Color("d9c9a4"))
	var right := _column(row, 8)
	if in_run:
		UiKit.set_gold(UiKit.button(right, "เล่นต่อ · ด่าน %d วันที่ %d" % [game.stage, game.day], close, WIDE), true)
	var start := UiKit.button(right, "เริ่มเกมใหม่", _new_run.bind(new_game.emit.bind(1)), WIDE)
	UiKit.set_gold(start, not in_run)
	UiKit.button(right, "เลือกด่าน", stages, WIDE)
	_help_and_sound(right, home)
	if is_desktop:
		UiKit.button(right, "ตั้งค่า", settings.bind(home), WIDE)
		UiKit.button(right, "ออกจากเกม", func(): get_tree().quit(), WIDE)

func _help_and_sound(parent: Node, from: Callable) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	UiKit.button(row, "วิธีเล่น", help.bind(from), Vector2(148, 44))
	UiKit.button(row, "ปรับเสียง", sound.bind(from), Vector2(148, 44))

func sound(from: Callable) -> void:
	var v := _open(backdrop.visible, from)
	_heading(v, "ปรับเสียง")
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.box("window", 28, 28))
	v.add_child(frame)
	var rows := _column(frame, 10)
	for what in ["music", "effects"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		rows.add_child(row)
		UiKit.label(row, 17, "เพลง" if what == "music" else "เสียงในเกม").custom_minimum_size.x = 100
		var bar := UiKit.slider(row, Sound.it.volume[what])
		var shown := UiKit.label(row, 17, "%d" % roundi(bar.value))
		shown.custom_minimum_size.x = 40
		bar.value_changed.connect(func(value: float):
			shown.text = "%d" % roundi(value)
			Sound.it.set_volume(what, value / 100.0))
		bar.drag_ended.connect(func(_changed: bool):
			save_setting("sound", what, bar.value / 100.0)
			if what == "effects":   # ลองฟังความดังใหม่
				Sound.play("sword"))
	UiKit.button(v, "กลับ", from, Vector2(160, 44)).size_flags_horizontal = Control.SIZE_SHRINK_CENTER

## เริ่มรอบใหม่ทับรอบที่ค้างอยู่ ต้องถามก่อน
func _new_run(start: Callable) -> void:
	if not in_run:
		start.call()
		return
	var v := _open(true, home)
	_heading(v, "ทิ้งเกมที่เล่นค้างไว้?", 26, UiKit.GOLD)
	_heading(v, "ด่าน %d วันที่ %d จะหายไป" % [game.stage, game.day], 15)
	UiKit.set_gold(UiKit.button(v, "เล่นเกมเดิมต่อ", close, WIDE), true)
	UiKit.button(v, "ทิ้ง แล้วเริ่มใหม่", start, WIDE)
	UiKit.button(v, "กลับ", home, WIDE)

## บทพูดก่อนเริ่มด่าน ทีละคน จบแล้วบอกของใหม่
func intro() -> void:
	_tale(0)

func _tale(at: int) -> void:
	var lines: Array = TALES[game.stage]
	if at >= lines.size():
		_briefing()
		return
	var go := _tale.bind(at + 1)
	var v := _open(true, go)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	UiKit.image(row, "", Vector2(170, 210)).texture = UiKit.trimmed(lines[at][0])
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(400, 150)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.add_theme_stylebox_override("panel", UiKit.box("window", 28, 28))
	row.add_child(frame)
	var words := _column(frame, 4)
	UiKit.label(words, 20, lines[at][1], RED)
	UiKit.label(words, 18, lines[at][2])
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(buttons)
	UiKit.button(buttons, "ข้ามเรื่อง", _briefing, Vector2(140, 44))
	UiKit.set_gold(UiKit.button(buttons, "ต่อไป", go, Vector2(240, 44)), true)

## บอกเป้าหมายและของใหม่ก่อนเริ่มรอบ
func _briefing() -> void:
	var v := _open(true, close)
	if game.stage > 1:
		_heading(v, _stage_name(game.stage), 26, UiKit.GOLD)
		_heading(v, STORY[game.stage], 14)
		_cards(v, NEW_THINGS[game.stage], 2, Vector2(230, 100))
		UiKit.set_gold(UiKit.button(v, "ออกเดินทาง", close, WIDE), true)
		return
	_heading(v, "แสงสุดท้ายในหมอก", 26, UiKit.GOLD)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	v.add_child(row)
	UiKit.image(row, "res://assets/characters/knight.png", Vector2(150, 190))
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.box("window", 28, 28))
	row.add_child(frame)
	var text := _column(frame, 4)
	UiKit.label(text, 14, "มังกรเผาเมืองหลวง หมอกคำสาปกลืนทั้งแผ่นดิน\nท่านคืออัศวินฝึกหัดคนสุดท้าย กับกองไฟกองเดียว")
	for goal in [["icons/swords", "ชนะเมื่อ หาและปราบรังมอนสเตอร์ครบ %d รัง" % Board.NEST_COUNT],
			["icons/helmet", "แพ้เมื่อ ทหารหมดค่าย"],
			["icons/pennant", "มอนสเตอร์บุกทุก %d วัน เตรียมทหารให้พอ" % Game.RAID_EVERY]]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		text.add_child(line)
		UiKit.image(line, "res://assets/%s.png" % goal[0], Vector2(28, 28))
		UiKit.label(line, 14, goal[1])
	UiKit.set_gold(UiKit.button(v, "จุดตะเกียง แล้วออกเดินทาง", close, WIDE), true)

func _stage_name(n: int) -> String:
	return "ด่าน %d · %s" % [n, Game.STAGES[n].name]

func stages() -> void:
	var v := _open(true, home)
	_heading(v, "เลือกด่าน", 24)
	for n in range(1, Game.LAST_STAGE + 1):
		UiKit.button(v, _stage_name(n), _new_run.bind(new_game.emit.bind(n)), WIDE)
	UiKit.button(v, "กลับ", home, Vector2(160, 40)).size_flags_horizontal = Control.SIZE_SHRINK_CENTER

func pause() -> void:
	var v := _open(false, close)
	_heading(v, "พักเกม")
	UiKit.set_gold(UiKit.button(v, "เล่นต่อ", close, WIDE), true)
	_help_and_sound(v, pause)
	if is_desktop:
		UiKit.button(v, "ตั้งค่า", settings.bind(pause), WIDE)
	UiKit.button(v, "เริ่มกระดานนี้ใหม่", replay.emit, WIDE)
	var row := HBoxContainer.new()
	v.add_child(row)
	var seed_box := LineEdit.new()
	seed_box.text = str(game.board.seed_value)
	seed_box.tooltip_text = "เลขกระดาน (Seed)"
	seed_box.alignment = HORIZONTAL_ALIGNMENT_CENTER
	seed_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(seed_box)
	UiKit.button(row, "เล่นเลขกระดานนี้", func(): seed_chosen.emit(seed_box.text.to_int()), Vector2(150, 40))
	UiKit.button(v, "กลับหน้าแรก", home, WIDE)

func _cards(v: Node, list: Array, columns: int, size: Vector2) -> void:
	var grid := GridContainer.new()
	grid.columns = columns
	v.add_child(grid)
	for i in range(0, list.size(), 2):
		var card := PanelContainer.new()
		card.custom_minimum_size = size
		card.add_theme_stylebox_override("panel", UiKit.box("panel", 14, 24))
		grid.add_child(card)
		var box := _column(card, 2)
		UiKit.picture_row(box, list[i], 22)
		UiKit.label(box, 14, list[i + 1]).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func help(from: Callable) -> void:
	var v := _open(backdrop.visible, from)
	_heading(v, "วิธีเล่น", 22)
	_cards(v, HELP, 4, Vector2(190, 108))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(buttons)
	UiKit.button(buttons, "กลับ", from, Vector2(160, 40))
	UiKit.set_gold(UiKit.button(buttons, "เล่นบทสอน", _new_run.bind(tutorial.emit), Vector2(160, 40)), true)

func settings(from: Callable) -> void:
	var v := _open(backdrop.visible, from)
	_heading(v, "ขนาดหน้าจอ")
	var full := get_window().mode == Window.MODE_FULLSCREEN
	for size in _sizes():
		var text := "เต็มจอ" if size == FULLSCREEN else "%d × %d" % [size.x, size.y]
		var b := UiKit.button(v, text, func():
			_apply_size(size)
			save_setting("window", "size", size)
			settings(from), Vector2(300, 40))
		UiKit.set_gold(b, full if size == FULLSCREEN else (not full and get_window().size == size))
	UiKit.button(v, "กลับ", from, Vector2(160, 40)).size_flags_horizontal = Control.SIZE_SHRINK_CENTER

## คืนที่มอนสเตอร์บุก: เทียบกำลังสองฝ่ายแล้วบอกผล
func raid_night(line: String) -> void:
	var report := game.report
	var held: bool = report.lost == 0
	var through: bool = report.raid > report.soldiers
	_battle_page("มอนสเตอร์บุก!  %d ต่อ %d" % [report.raid, report.soldiers], Battle.new(report), "มอนทุก %d ตัวล้มทหาร 1 คน ทหารที่เกินมอนช่วยเพื่อนได้" % Game.KILLS_PER,
		"ต้านไว้ได้! ไม่เสียใครเลย" if held else "มอนทะลวงค่าย! เสียทหาร %d คน" % report.lost if through else "ต้านไว้ได้ แต่เสียทหาร %d คน" % report.lost,
		held, finished if game.over() else day_end.bind(line))

func dragon_fight(next: Callable) -> void:
	var duel := game.duel
	var slain := game.dragon == 0
	_battle_page("สู้มังกร!  เรา %d ต่อ %d" % [duel.power, duel.before], Duel.new(duel), "ทหารและหอ ลดแรงมังกรอย่างละ 1",
		"มังกรล้มแล้ว!" if slain else "มังกรเหลือแรง %d พ่นไฟใส่ เสียทหาร %d คน" % [game.dragon, duel.lost], slain, next)

## หน้าฉากสู้: กดข้ามได้ จบฉากแล้วบอกผล
func _battle_page(heading: String, battle: Battle, before: String, after: String, good: bool, next: Callable) -> void:
	var go := func():
		if battle.over:
			next.call()
		else:
			battle.skip()
	var v := _open(false, go)
	_heading(v, heading, 26, Color("ff9c8a"))
	v.add_child(battle)
	var words := UiKit.label(v, 17, before, UiKit.CREAM)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var button := UiKit.button(v, "ข้าม", go, WIDE)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	battle.finished.connect(func():
		words.text = after
		words.add_theme_color_override("font_color", Color("b8f28a") if good else Color("ff9c8a"))
		button.text = "ต่อไป"
		UiKit.set_gold(button, true))

## เหตุการณ์ที่เจอตอนเปิดช่อง ต้องเลือกก่อน จึงไม่มีทางย้อนกลับ
func meet(event: Dictionary, chosen: Callable) -> void:
	var v := _open(false, Callable())
	_heading(v, event.text, 26, UiKit.GOLD)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	UiKit.picture_row(row, [[event.picture, 140]])
	for choice in event.choices:
		var pick := func():
			close()
			chosen.call(choice)
		var b := UiKit.button(v, "", pick, WIDE)
		UiKit.fill(b, UiKit.parts(Game.choice_text(choice), 30) if choice else ["ไม่เอา"])
		b.disabled = not game.can_choose(choice)
		b.modulate.a = 0.5 if b.disabled else 1.0

## สรุปผลเมื่อจบวัน
func day_end(line: String) -> void:
	var start_day := func():
		close()
		day_started.emit()
	var v := _open(false, start_day)
	_heading(v, "จบวันที่ %d" % (game.day - 1), 28, UiKit.GOLD)
	var frame := PanelContainer.new()
	frame.custom_minimum_size.x = 440
	frame.add_theme_stylebox_override("panel", UiKit.box("window", 24, 28))
	v.add_child(frame)
	var rows := _column(frame, -4)
	var report := game.report
	var got: Vector3i = report.got
	var found: Vector3i = report.found
	var farms := game.count(CellData.Building.FARM)
	var mills := game.count(CellData.Building.SAWMILL)
	if farms > 0:
		_result(rows, "icons/bread", "ฟาร์ม %d แห่งส่งผลผลิต" % farms, "อาหาร +%d" % got.x)
	if mills > 0:
		_result(rows, "icons/logs", "โรงเลื่อย %d แห่งส่งผลผลิต" % mills, "ไม้ +%d" % got.y)
	var mines := game.count(CellData.Building.MINE)
	if mines > 0:
		_result(rows, "icons/iron", "เหมือง %d แห่งส่งผลผลิต" % mines, "เหล็ก +%d" % got.z)
	if found != Vector3i.ZERO:
		_result(rows, "tiles/forest", "เก็บของป่า", Game.gain_text(found))
	if report.eaten > 0:
		_result(rows, "icons/helmet", "ทหารกินเสบียง", "อาหาร -%d" % report.eaten, RED)
	if report.broken:
		var names := {}
		for kind in report.broken:
			names[Shop.name_of(kind)] = true
		_result(rows, "buildings/fire", " ".join(names.keys()) + " พัง!", "แตะตึกเพื่อซ่อม", RED)
	if report.burned:
		_result(rows, "characters/dragon", "มังกรพ่นไฟ หมอกกลับมา", "", RED)
	if farms + mills + mines == 0:
		_result(rows, "icons/house", "ยังไม่มีสิ่งก่อสร้าง จึงไม่ได้ผลผลิต", "")
	_result(rows, "icons/lantern", "ของที่มีตอนนี้", "อาหาร %d · ไม้ %d" % [game.stock.x, game.stock.y] + (" · เหล็ก %d" % game.stock.z if game.stage >= 2 else ""), UiKit.INK)
	_talk(v, line)
	UiKit.set_gold(UiKit.button(v, "เริ่มวันที่ %d" % game.day, start_day, WIDE), true)

func _talk(parent: Node, line: String) -> void:
	var talk := HBoxContainer.new()
	talk.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(talk)
	UiKit.image(talk, "res://assets/characters/knight.png", Vector2(46, 46))
	UiKit.label(talk, 14, line, UiKit.CREAM)

func _result(parent: Node, icon: String, text: String, value: String, color := Color("2f6b1f")) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	UiKit.image(row, "res://assets/%s.png" % icon, Vector2(26, 26))
	UiKit.label(row, 14, text).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.label(row, 16, value, color)

## ฉากจบ: ผู้เล่นเลือกชะตาของหมอก
func ending() -> void:
	in_run = false
	var v := _open(true, Callable())
	_heading(v, "มังกรล้มแล้ว", 28, UiKit.GOLD)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	UiKit.picture_row(row, [["girl", 130]])
	_heading(v, "เด็กหญิงคือเจ้าหญิงที่พระราชาชุบชีวิตไว้ด้วยหมอก\nถ้าหมอกหายไป นางจะหายไปด้วย", 15)
	UiKit.button(v, "สลายหมอก คืนแสงให้แผ่นดิน", finished.bind("หมอกจางหาย เจ้าหญิงยิ้มลาในแสงเช้า"), WIDE)
	UiKit.button(v, "เก็บหมอกไว้ เพื่อเจ้าหญิง", finished.bind("หมอกยังอยู่ แต่ตะเกียงดวงนี้จะไม่มีวันดับ"), WIDE)

func finished(epilogue := "") -> void:
	in_run = false
	var won := game.board.won
	if not epilogue:   # ฉากจบเล่นเสียงไปแล้ว
		Sound.play("win" if won else "lose")
	var v := _open(false, close)
	_heading(v, "จบบริบูรณ์" if epilogue else "ชนะแล้ว!" if won else "ค่ายแตกแล้ว", 32, UiKit.GOLD if won else Color("ff9c8a"))
	_heading(v, epilogue if epilogue else "ปราบรังมอนสเตอร์ครบ แสงกลับมาแล้ว" if won else "ทหารหมดค่าย ลองจ้างเพิ่มก่อนวันบุก", 15)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.box("panel", 18, 24))
	v.add_child(frame)
	var stats := _column(frame, 2)
	var built := 0
	for kind in Game.BUILD_COST:
		built += game.count(kind)
	for line in ["เล่นถึงวันที่ %d" % game.day, "สร้างเมือง %d หลัง" % built,
			"ปราบรัง %d / %d" % [Board.NEST_COUNT - game.board.nests_left(), Board.NEST_COUNT]]:
		UiKit.label(stats, 15, line).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var go_on := won and game.stage < Game.LAST_STAGE
	if go_on:
		UiKit.set_gold(UiKit.button(v, "ไป" + _stage_name(game.stage + 1), new_game.emit.bind(game.stage + 1), WIDE), true)
	UiKit.set_gold(UiKit.button(v, "กระดานใหม่", new_game.emit.bind(game.stage), WIDE), not go_on)
	if not go_on:
		UiKit.button(v, "เล่นกระดานเดิม", replay.emit, WIDE)
	UiKit.button(v, "กลับหน้าแรก", home, WIDE)

func _sizes() -> Array[Vector2i]:
	var usable := DisplayServer.screen_get_usable_rect(get_window().current_screen).size
	var out: Array[Vector2i] = RESOLUTIONS.filter(
		func(r: Vector2i): return r.x <= usable.x and r.y <= usable.y)
	out.append(FULLSCREEN)
	return out

static func setting(section: String, key: String, default: Variant) -> Variant:
	var config := ConfigFile.new()
	config.load(SETTINGS)
	return config.get_value(section, key, default)

static func save_setting(section: String, key: String, value: Variant) -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS)
	config.set_value(section, key, value)
	config.save(SETTINGS)

func _apply_size(size: Vector2i) -> void:
	var w := get_window()
	if size == FULLSCREEN:
		w.mode = Window.MODE_FULLSCREEN
		return
	w.mode = Window.MODE_WINDOWED
	w.size = size
	w.move_to_center()
