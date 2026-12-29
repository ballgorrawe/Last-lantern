class_name Menu
extends CanvasLayer
## หน้าแรก วิธีเล่น ตั้งค่า พักเกม และจบรอบ

signal new_game(stage: int)
signal replay
signal seed_chosen(seed: int)
signal tutorial
signal play_alone
signal show_danger
signal day_started

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const FULLSCREEN := Vector2i.ZERO
const SETTINGS := "user://settings.cfg"
const RED := Color("a3301e")
const WIDE := Vector2(300, 44)
const HELP := [
	[["boot", 34], ">", ["grass", 44]], "สำรวจหมอก อาจเจอของ",
	["2", "=", ["goblin", 38], ["goblin", 38]], "เลข = ฐานศัตรูรอบช่อง",
	[["fog", 38], ">", ["pennant", 36]], "ธงไว้มาร์กกันลืม",
	[["swords", 34], ["goblin", 38], ">", ["logs", 34]], "เลือกคนไปตี ยึดฐาน",
	[["farm", 44], ">", ["bread", 34]], "ฟาร์มให้อาหาร",
	[["sawmill", 44], ">", ["logs", 34]], "โรงเลื่อยให้ไม้",
	[["lantern", 36], ">", ["goblin", 38]], "ตะเกียงส่องหาฐานศัตรู",
	[["helmet", 36], ">", ["goblin", 38]], "ทหารกันวันบุก",
]

# แนะนำเกมให้คนที่เพิ่งเล่นครั้งแรก: หัวเรื่อง, ภาพ, คำอธิบาย
const PRIMER := [
	["เกมนี้เล่นอะไร", [["tent", 84], "   ", ["fog", 72], ["fog", 72], ["goblin", 60]],
		"เราคุมค่ายเล็ก ๆ กลางหมอกคำสาป ในหมอกมีฐานศัตรูซ่อนอยู่\nหน้าที่ของเราคือ เปิดหมอกทีละช่อง หาว่าฐานศัตรูอยู่ตรงไหน แล้วยกทหารไปตี\nระหว่างนั้นต้องสร้างเมืองให้มีอาหารและไม้พอเลี้ยงทหาร"],
	["ตัวเลขบอกที่ตั้งฐานศัตรู", [],
		"เลขบนพื้น คือจำนวนฐานศัตรู\nใน 8 ช่องรอบตัวมัน\n\nเลข 2 = มีฐานซ่อนอยู่ 2 แห่ง\nดูเลขหลายช่องช่วยกันคิด\n\nเปิดเจอฐาน เสียทหาร 1 คน"],
	["หนึ่งวันทำได้ 3 อย่าง", [["candle", 40], ["candle", 40], ["candle", 40], "  ", ["boot", 52], ["farm", 72], ["swords", 52]],
		"เทียนคือแรงของวันนี้ มี 3 เล่ม เปิดหมอก สร้างตึก ตีฐาน ใช้ครั้งละ 1\nใช้หมดแล้วกดจบวัน ฟาร์มส่งอาหาร โรงเลื่อยส่งไม้ แล้วเริ่มวันใหม่\nจ้างทหาร ปักธง และส่องตะเกียง ไม่เสียเทียน"],
	["ชนะและแพ้ยังไง", [["soldier", 60], ["swords", 44], ["goblin_king", 88], "     ", ["goblin", 56], ["goblin", 56], ">", ["tent", 76]],
		"ชนะ เมื่อล้มราชาก็อบลิน ต้องตีฐานให้แตก %d แห่งก่อน ประตูถ้ำของมันจึงเปิด\n" % Game.LAIR_LOCK
			+ "ศัตรูจะมาตีค่ายทุก %d วัน และมากขึ้นทุกครั้ง มีกล่องเตือนล่วงหน้าเสมอ\nแพ้ เมื่อทหารหมด" % Game.RAID_EVERY],
]

# เปิดด่าน 2 ขึ้นไป: เนื้อเรื่องหนึ่งบรรทัด กับของใหม่สี่อย่าง
const STORY := ["", "", "ช่างตีเหล็กคนแคระขอเข้าร่วมกับเรา", "หมู่บ้านข้างหน้าถูกโจรยึดไว้",
	"พระราชาเคยทำสัญญากับมังกร เพื่อชุบชีวิตเจ้าหญิง", "ยกทัพบุกรังมังกร จบเรื่องนี้ด้วยมือเรา",
	"หลังรังมังกรคือแดนน้ำแข็ง หมอกไหลออกมาจากประตูนั้น"]
const NEW_THINGS := [[], [], [
	[["mine", 44], ">", ["iron", 34]], "เหมืองบนภูเขาให้เหล็ก",
	[["barracks", 48], "2×2 >", ["helmet", 34], "+4"], "ค่ายทหารกินที่ 4 ช่อง",
	["2", ["skeleton", 44], ">", ["dwarf", 44]], "โครงกระดูกแพ้ค้อนคนแคระ",
	[["dwarf", 44], ["swords", 28], ["skeleton_general", 52]], "ล้มแม่ทัพคือชนะ ใช้คนแคระ",
], [
	[["footprint", 44], ">", ["thief", 46], ["bread", 28]], "ทุก %d คืน\nโจรมาขโมยของ" % Game.THIEF_EVERY,
	[["trap", 46], ">", ["tied", 46]], "วางกับดักบนรอยเท้า\nจับได้ วันบุกน้อยลง 1",
	[["soldier", 44], ["swords", 28], ["bandit", 44]], "โจรแพ้ทหาร คนแคระช้าไป",
	[["lair", 48], ["swords", 28], ["bandit_chief", 52]], "ล้มหัวหน้าโจรคือชนะ",
], [
	[["curse", 50], ">", ["fog", 40]], "ทุก %d คืน\nหมอกกลืนที่ดินและตึก" % Game.CREEP_EVERY,
	[["mage", 46], ">", ["grass", 44]], "หอจอมเวทกันหมอก\nรอบ ๆ %d ช่อง" % Game.MAGE_RANGE,
	[["mage", 46], ["swords", 28], ["cursed", 44]], "สร้างหอใกล้ฐาน\nล้างคำสาปก่อนตี",
	[["mage", 40], ["lair", 44], ["swords", 26], ["black_knight", 50]], "สร้างหอใกล้ถ้ำ\nล้มอัศวินดำคือชนะ",
], [
	[["seal", 40], ["seal", 40], ["seal", 40]], "หาผนึก 3 ชิ้นในหมอก",
	[["dragon", 50], ">", ["fire", 40]], "มังกรพ่นไฟทุก %d วัน" % Game.FIRE_EVERY,
	[["seal", 36], "3/3", ">", ["dragon", 50]], "ผนึกครบ จึงสู้มังกรได้",
	[["helmet", 34], ["tower", 44], ["swords", 28], ["dragon", 50]], "ทหารและหอ ลดพลังมังกร",
], [
	[["bonfire", 48], ">", "1  2  3"], "กองไฟละลายน้ำแข็ง\nจึงอ่านเลขได้",
	[["bonfire", 40], ["bonfire", 40], ["bonfire", 40], ">", ["witch", 44]], "กองไฟ %d กอง\nแม่มดน้ำแข็งหมดฤทธิ์" % Game.WITCH_FIRES,
	[["dwarf", 44], ["swords", 28], ["troll", 48]], "โทรลล์แพ้ค้อนคนแคระ",
	[["dwarf", 44], ["swords", 28], ["frost_king", 52]], "ล้มราชาน้ำแข็งคือชนะ",
]]

var game: Game
var in_run := false   # มีรอบที่เล่นค้างอยู่
var new_pages := -1    # บันทึกที่ได้จากรอบที่เพิ่งจบ -1 = ยังไม่ได้เก็บ
var new_medals := []   # เหรียญที่เพิ่งได้จากรอบที่เพิ่งจบ
var page: Control
var back_action := Callable()
var root := Control.new()
var backdrop: TextureRect
var curtain := CanvasLayer.new()   # อยู่เหนือทุกอย่าง และยังเห็นหลังเมนูปิด
var is_desktop := not (OS.has_feature("web") or OS.has_feature("mobile"))

func _ready() -> void:
	layer = 10
	root.theme = UiKit.theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	curtain.layer = layer + 1
	add_child(curtain)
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
	Sound.hush()
	Sound.around("")
	Sound.song(game.stage)

func _set_out() -> void:
	close()
	mist(Color.WHITE)

## ปุ่ม Esc
func back() -> void:
	if back_action.is_valid():
		back_action.call()

func _open(full_backdrop: bool, on_back: Callable) -> VBoxContainer:
	if page:
		page.queue_free()
	Sound.hush()
	Sound.around("")
	visible = true
	backdrop.visible = full_backdrop
	back_action = on_back
	page = CenterContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(page)
	page.modulate.a = 0.0
	page.create_tween().tween_property(page, "modulate:a", 1.0, 0.2)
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
	Sound.song(1)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 70)
	_open(true, Callable()).add_child(row)
	var left := _column(row, 0)
	UiKit.image(left, "res://assets/ui/logo.png", Vector2(390, 214))
	_heading(left, "สำรวจหมอก สร้างเมือง และเอาชีวิตรอด", 14, Color("d9c9a4"))
	var right := _column(row, 8)
	if in_run:
		UiKit.set_gold(UiKit.button(right, "เล่นต่อ · ด่าน %d วันที่ %d" % [game.stage, game.day], close, WIDE), true)
	var start := UiKit.button(right, "เริ่มเกมใหม่", _new_run.bind(new_game.emit.bind(1)), WIDE)
	UiKit.set_gold(start, not in_run)
	UiKit.button(right, "เลือกด่าน", stages, WIDE)
	var tales := HBoxContainer.new()
	right.add_child(tales)
	UiKit.button(tales, "บันทึก %d/%d" % [Journal.found(), Journal.PAGES.size()], journal.bind(0, home), Vector2(148, 44))
	UiKit.button(tales, "เหรียญ %d/%d" % [Medals.found().size(), Medals.LIST.size()], medals.bind(home), Vector2(148, 44))
	_help_and_sound(right, home)
	if is_desktop:
		UiKit.button(right, "ตั้งค่า", settings.bind(home), WIDE)
		UiKit.button(right, "ออกจากเกม", func(): get_tree().quit(), WIDE)

func _help_and_sound(parent: Node, from: Callable) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	UiKit.button(row, "วิธีเล่น", help.bind(from), Vector2(92, 44))
	UiKit.button(row, "ปรับเสียง", sound.bind(from), Vector2(92, 44))
	_copy_log(row, Vector2(108, 44))

func _copy_log(parent: Node, size: Vector2) -> void:
	var b := UiKit.button(parent, "คัดลอก log", PlayLog.copy.bind(game), size)
	b.tooltip_text = "คัดลอกบันทึกการเล่น ไปวางในแชตเพื่อใช้ปรับความยาก"
	b.pressed.connect(func(): b.text = "คัดลอกแล้ว")

func sound(from: Callable) -> void:
	var v := _open(backdrop.visible, from)
	_heading(v, "ปรับเสียง")
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.box("window", 28, 28))
	v.add_child(frame)
	var rows := _column(frame, 10)
	for what in ["music", "voice", "effects"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		rows.add_child(row)
		UiKit.label(row, 17, {"music": "เพลง", "voice": "เสียงพูด", "effects": "เสียงในเกม"}[what]).custom_minimum_size.x = 100
		var bar := UiKit.slider(row, Sound.it.volume[what])
		var shown := UiKit.label(row, 17, "%d" % roundi(bar.value))
		shown.custom_minimum_size.x = 40
		bar.value_changed.connect(func(value: float):
			shown.text = "%d" % roundi(value)
			Sound.it.set_volume(what, value / 100.0))
		bar.drag_ended.connect(func(_changed: bool):
			save_setting("sound", what, bar.value / 100.0)
			if what == "effects":   # ลองฟังความดังใหม่
				Sound.play("sword")
			elif what == "voice":
				Sound.speak("won"))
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
	_story("t%d" % game.stage, _travel)

## แผนที่การเดินทางไปด่านนี้
func _travel() -> void:
	_show_scene(Journey.new(game.stage, _stage_name(game.stage)), _briefing)
	mist(Color.WHITE)

## เรื่องคั่นกลางบทสอน จบแล้วกลับไปเรียนต่อ
func interlude(scene: String) -> void:
	_story(scene, _set_out)

func _story(scene: String, next: Callable) -> void:
	var s := Story.new(scene)
	_show_scene(s, next)
	s.alone.connect(_play_alone)
	s.chosen.connect(func(pick: int):
		save_setting("story", scene, pick)
		_story(scene + "ab"[pick], next))
	mist(Color.WHITE)

## ฉากเต็มจอที่เล่นเอง (Story หรือ Cutscene) จบแล้วไป next
func _show_scene(s: Control, next: Callable) -> void:
	_open(true, Callable())
	page.queue_free()
	page = s
	root.add_child(s)
	back_action = s.advance
	s.connect("finished", next)
	Sound.song(game.stage)

func _film(film: String, next: Callable) -> void:
	_show_scene(Cutscene.new(film), next)
	if film != "fall":
		Sound.song(Sound.ENDING)

## หมอกปิดจอแล้วแหวกออก ใช้คั่นตอนเปลี่ยนฉาก
func mist(color: Color) -> void:
	for side in [-1, 1]:
		var fog := UiKit.image(curtain, "res://assets/backgrounds/fog.png", Vector2.ZERO)
		fog.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		fog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fog.pivot_offset = root.size / 2
		fog.scale = Vector2.ONE * 1.6
		fog.modulate = color
		var t := fog.create_tween().set_parallel().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_property(fog, "position:x", side * root.size.x * 1.3, 1.1)
		t.tween_property(fog, "modulate:a", 0.0, 1.1)
		t.chain().tween_callback(fog.queue_free)

## บอกเป้าหมายและของใหม่ก่อนเริ่มรอบ
func _briefing() -> void:
	var v := _open(true, _set_out)
	if game.stage > 1:
		_heading(v, _stage_name(game.stage), 26, UiKit.GOLD)
		_heading(v, STORY[game.stage], 14)
		_heading(v, "ทหารชุดเดิมอยู่เฝ้าเมืองเก่า มากับเรา %d คน" % Game.START_SOLDIERS, 14)
		_cards(v, NEW_THINGS[game.stage], 4, Vector2(200, 128))
		UiKit.set_gold(UiKit.button(v, "ออกเดินทาง", _set_out, WIDE), true)
		return
	if not setting("tutorial", "done", false):
		v.queue_free()
		primer(0, Callable())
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
	for goal in [["characters/goblin_king", "ชนะเมื่อ ล้มราชาก็อบลิน ตีฐานแตก %d แห่ง ประตูถ้ำจึงเปิด" % Game.LAIR_LOCK],
			["icons/helmet", "แพ้เมื่อ ทหารหมดค่าย"],
			["icons/pennant", "ศัตรูบุกทุก %d วัน และมากขึ้นทุกครั้ง" % Game.RAID_EVERY]]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		text.add_child(line)
		UiKit.image(line, "res://assets/%s.png" % goal[0], Vector2(28, 28))
		UiKit.label(line, 14, goal[1])
	UiKit.set_gold(UiKit.button(v, "จุดตะเกียง แล้วออกเดินทาง", _set_out, WIDE), true)

## แนะนำเกมทีละหน้า เปิดจากวิธีเล่นแล้วกลับไปที่เดิม (from) เปิดครั้งแรกจบที่ให้เลือกว่าจะเรียนหรือเล่นเอง
func primer(n: int, from: Callable) -> void:
	var last := n == PRIMER.size() - 1
	var before := primer.bind(n - 1, from) if n > 0 else from
	var v := _open(true, before)
	_heading(v, PRIMER[n][0], 26, UiKit.GOLD)
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(600, 226)
	frame.add_theme_stylebox_override("panel", UiKit.box("window", 26, 28))
	v.add_child(frame)
	var box: BoxContainer
	if PRIMER[n][1]:
		box = _column(frame, 10)
		UiKit.picture_row(box, PRIMER[n][1], 22)
	else:   # ภาพใหญ่อยู่ซ้าย คำอธิบายอยู่ขวา
		box = HBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 14)
		frame.add_child(box)
		_number_example(box)
	var words := UiKit.label(box, 15, PRIMER[n][2])
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading(v, "%d / %d" % [n + 1, PRIMER.size()], 13, Color("d9c9a4"))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	if before.is_valid():
		UiKit.button(row, "ย้อนกลับ", before, Vector2(130, 44))
	if not last:
		UiKit.set_gold(UiKit.button(row, "ถัดไป", primer.bind(n + 1, from), Vector2(200, 44)), true)
	elif from.is_valid():
		UiKit.set_gold(UiKit.button(row, "เข้าใจแล้ว", from, Vector2(200, 44)), true)
	else:
		UiKit.button(row, "เล่นเองเลย", _play_alone, Vector2(150, 44))
		UiKit.set_gold(UiKit.button(row, "สอนเล่นทีละขั้น", _set_out, Vector2(200, 44)), true)

## แตะกล่องเตือนภัย: จะเกิดอะไร เลขมาจากไหน และเปลี่ยนเพราะอะไร
func why_danger() -> void:
	var next := game.next_attack()
	var camp: bool = next.cells.is_empty()
	var when: String = "คืนนี้" if next.nights == 0 else "อีก %d คืน" % next.nights
	var lines := []
	if camp:
		var need := next.monsters as int
		var lost := game.raid_loss()
		var end := "ต้านไหว แต่จะเสียทหาร %d คน" % lost if lost else "ต้านไหว ไม่เสียใครเลย"
		if game.army() < need:
			end = "ถ้าไม่จ้างเพิ่ม จะเสียทหาร %d คน%s" % [lost, " หมดค่ายแล้วแพ้" if lost >= game.army() else ""]
		lines = [
			[game.raider(), "%s ศัตรู %d ตัวจะมาตีค่าย เรามีทหาร %d คน\n%s" % [when, next.monsters, game.army(), end]],
			["soldier", "ถูกบุกแล้วมีคนล้มเสมอ ศัตรูทุก %d ตัวล้มเรา 1 คน ถ้าทหารน้อยกว่าศัตรูจะเสียเพิ่ม\nเสียมากสุดครึ่งกองทัพ แต่ถ้าศัตรูมากกว่าเรา %d เท่า ค่ายแตก" % [Game.KILLS_PER, Game.ROUT]],
			["swords", "ศัตรูมาตีค่ายทุก 5 วัน และมากขึ้นทุกครั้ง\nยิ่งตีฐานแตกเร็ว มันยิ่งโกรธและมากันมากขึ้น%s" % (
				"\nหอสังเกตการณ์ลดได้อีกหลังละ 1 ตัว แต่ไม่เกินครึ่ง" if game.stage >= 5 else "\nจับโจรด้วยกับดัก วันบุกลดลงคนละ 1 ตัว แต่ไม่เกินครึ่ง" if game.stage == 3 else "")],
		]
	else:
		lines = [
			[game.raider(), "%s ศัตรู %d ตัวจะออกมาพังตึกที่มีกรอบแดงบนแมป\nตึกที่พังจะหยุดทำงาน จนกว่าจะซ่อม ใช้ไม้ %d กับเทียน 1" % [when, next.monsters, Game.REPAIR_COST.y]],
			["tent", "เพราะมีฐานศัตรูอยู่ติดกับตึก พอศัตรูในฐานครบ %d ตัวก็จะออกมา คืนละฐาน\nทหารในค่ายกันให้ไม่ได้" % Game.NEST_FULL],
			["swords", "ป้องกันได้ โดยตีฐานศัตรูที่อยู่ติดตึกก่อนถึงคืนนั้น"],
		]
	lines.append(["moon", "กล่องนี้บอกเฉพาะการโจมตีที่มาถึงก่อน จึงสลับไปมาระหว่างค่ายกับตึกได้\nเลขศัตรูก็เปลี่ยนตามว่าเป็นการโจมตีครั้งไหน"])
	var v := _open(false, close)
	_heading(v, "ศัตรูจะตีค่าย" if camp else "ศัตรูจะพังตึก", 24, UiKit.GOLD)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.box("window", 26, 28))
	v.add_child(frame)
	var box := _column(frame, 6)
	for line in lines:
		var row := UiKit.picture_row(box, [[line[0], 40], "  ", line[1]], 14)
		row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(buttons)
	if not camp:
		UiKit.button(buttons, "ดูตึกที่จะโดน", func():
			close()
			show_danger.emit(), Vector2(160, 44))
	UiKit.set_gold(UiKit.button(buttons, "เข้าใจแล้ว", close, Vector2(180, 44)), true)

func _play_alone() -> void:
	play_alone.emit()
	_set_out()

## ตัวอย่าง 3×3 จากพื้นแมปจริง: เลข 2 ตรงกลาง มีฐานศัตรูซ่อนในหมอกสองช่อง
func _number_example(parent: Node) -> void:
	const HALF := Vector2(46, 23)
	var tiles := {}
	for n in ["grass", "fog1", "nest"]:
		tiles[n] = load("res://assets/tiles/%s.png" % n)
	var view := Control.new()
	view.custom_minimum_size = Vector2(290, 166)
	view.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(view)
	var font := UiKit.title_font()
	view.draw.connect(func():
		for i in 9:
			var at := Vector2(i % 3, floori(i / 3.0))
			var mid := Vector2(145 + (at.x - at.y) * HALF.x, 32 + (at.x + at.y) * HALF.y)
			var camp := i in [0, 5]
			var t: Texture2D = tiles["grass" if i == 4 else "nest" if camp else "fog1"]
			var tall := HALF.x * 2 * t.get_height() / t.get_width()
			view.draw_texture_rect(t, Rect2(mid.x - HALF.x, mid.y + HALF.y + 17 - tall, HALF.x * 2, tall), false)
			var edge := PackedVector2Array([mid - Vector2(0, HALF.y), mid + Vector2(HALF.x, 0), mid + Vector2(0, HALF.y), mid - Vector2(HALF.x, 0), mid - Vector2(0, HALF.y)])
			if camp:
				view.draw_polyline(edge, Color("ff6b4a"), 2.5, true)
				var g := UiKit.trimmed("goblin")
				var wide := 46.0 * g.get_width() / g.get_height()
				view.draw_texture_rect(g, Rect2(mid.x - wide / 2, mid.y + 8 - 46, wide, 46), false)
			elif i == 4:
				view.draw_polyline(edge, UiKit.GOLD, 2.5, true)
				var from := mid + Vector2(-46, 13)
				view.draw_string_outline(font, from, "2", HORIZONTAL_ALIGNMENT_CENTER, 92, 36, 9, Color("2a1b10"))
				view.draw_string(font, from, "2", HORIZONTAL_ALIGNMENT_CENTER, 92, 36, UiKit.GOLD))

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
	if game.cards:
		_heading(v, "การ์ด: " + " · ".join(game.cards.map(func(id: String): return Game.CARDS[id].name)), 14)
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
	UiKit.button(buttons, "เกมนี้เล่นอะไร", primer.bind(0, help.bind(from)), Vector2(160, 40))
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
	var through: bool = report.raid > report.soldiers
	_battle_page("ศัตรูบุก!  %d ต่อ %d" % [report.raid, report.soldiers], Battle.new(report, game.stage), "ศัตรูทุก %d ตัวล้มทหาร 1 คน ถ้าทหารน้อยกว่าจะเสียเพิ่ม" % Game.KILLS_PER,
		"ต้านไว้ได้! ไม่เสียใครเลย" if report.lost == 0 else "ศัตรูทะลวงเข้าเมือง! เสียทหาร %d คน" % report.lost if through else "ต้านไว้ได้ แต่เสียทหาร %d คน" % report.lost,
		not through, finished if game.over() else day_end.bind(line))
	Sound.speak("raid", 0.7)

func boss_fight(next: Callable) -> void:
	var duel := game.duel
	var slain: bool = duel.lost == 0
	var boss: String = duel.boss.name
	_battle_page("สู้%s!  เรา %d ต่อ %d" % [boss, duel.power, duel.before], Duel.new(duel, game.stage), "หอช่วยยิง +%d" % game.towers() if game.towers() else "บุก!",
		"%sล้มแล้ว!" % boss if slain else "%sเหลือพลัง %d เอาคืน! เสียทหาร %d คน" % [boss, duel.before - duel.power, duel.lost], slain, next)

const NAMES := {
	CellData.Nest.GOBLIN: ["goblin", "ก็อบลิน", "ทหารกับคนแคระสู้ได้เท่ากัน"],
	CellData.Nest.SKELETON: ["skeleton", "โครงกระดูก", "ดาบฟันกระดูกไม่เข้า ค้อนคนแคระทุบแตก"],
	CellData.Nest.BANDIT: ["bandit", "โจร", "โจรว่องไว คนแคระตามไม่ทัน"],
	CellData.Nest.CURSED: ["cursed", "อัศวินต้องสาป", "มีคำสาปคุ้มกัน ต้องมีหอจอมเวทห่างไม่เกิน %d ช่อง" % Game.MAGE_RANGE],
	CellData.Nest.WOLF: ["wolf", "มนุษย์หมาป่า", "หมาป่าว่องไว คนแคระตามไม่ทัน"],
	CellData.Nest.TROLL: ["troll", "โทรลล์", "หนังหนาจนดาบไม่เข้า ค้อนคนแคระทุบแตก"],
	CellData.Nest.WITCH: ["witch", "แม่มดน้ำแข็ง", "มีน้ำแข็งคุ้มกัน ก่อกองไฟครบ 3 กองจึงละลาย"],
}

## จัดทัพก่อนตีฐาน: เลือกคน เห็นพลังสองฝั่ง อาหาร และผลที่จะเกิด ไม่มีเซอร์ไพรส์
func ask_raid(p: Vector2i, fight: Callable, party := Vector2i.ZERO) -> void:
	var maybe := game.suspects(p)
	var kind := game.worst(p)
	var force := game.camp_force(p)
	if party == Vector2i.ZERO:
		party = game.crew(kind, force, p)
	var who := []
	for k in maybe:
		who.append([NAMES[k][0], 40])
	var sure := game.board.at(p).scouted
	who.append("  " + (("" if sure else "ถ้ามีฐาน น่าจะเป็น") + "หรือ".join(maybe.map(func(k: int): return NAMES[k][1])) if maybe else "ยังไม่รู้ว่าใครอยู่ข้างใน"))
	var ours := game.might(party, kind, p)
	var toll := game.raid_toll(party, kind, force, p)
	var risk := roundi(game.raid_risk(party, kind, force, p) * 100)
	var outcome := "ตีแตก แต่มีโอกาส %d%% เสียทหาร 1 คน" % risk
	if ours < force:
		outcome = "ตีไม่แตก ต้องถอย" + (" และเสียทหาร %d คน" % toll if toll else "")
	elif game.army() == 1:
		outcome = "ตีแตกแน่ ไม่เสียใคร"
	var notes := [NAMES[kind][2] if maybe.size() < 2 else "คิดพลังเผื่อเจอ%s" % NAMES[kind][1]]
	if kind == CellData.Nest.CURSED and game.blessed(p):
		notes = ["หอจอมเวทล้างคำสาปตรงนี้แล้ว"]
	if kind == CellData.Nest.GOBLIN and maybe.size() < 2:   # ไม่มีใครได้เปรียบ ไม่ต้องพูดถึง
		notes.clear()
	if ours >= force and ours < force * 2:
		notes.append("ถ้าพลังเราถึง 2 เท่า โอกาสเสียคนจะเหลือ %d%%" % roundi(Game.STRONG_RISK * 100))
	if not sure:
		notes.append(("เดาจากตัวเลขรอบช่องนี้ " if maybe else "") + "ถ้าไม่มีฐานจริง เสียแค่อาหารกับเทียน")
	_muster("จัดทัพตีฐาน", who, kind, party, ours, force, outcome, ours >= force, notes, game.raid_cost(party), true, fight, func(chosen: Vector2i): ask_raid(p, fight, chosen), game.raid_free(), p)

## จัดทัพสู้บอส หน้าตาเดียวกับตีฐาน
func ask_boss(fight: Callable, party := Vector2i.ZERO) -> void:
	var boss: Dictionary = Game.BOSSES[game.stage]
	if party == Vector2i.ZERO:
		party = game.boss_crew()
	var loss := game.slay_loss(party)
	var outcome := "พลังเราพอแล้ว สู้แล้วชนะแน่!" if loss == 0 else "พลังเรายังไม่พอ ถ้าสู้จะเสียทหาร %d คน%s" % [loss, " หมดค่ายแล้วแพ้" if loss >= game.army() else ""]
	var locks := 0 if game.board.boss else game.lair_locks()
	var notes := [NAMES[boss.kind][2]] if boss.kind != CellData.Nest.GOBLIN else []
	if boss.kind == CellData.Nest.CURSED and game.blessed(game.board.lair()):
		notes = ["หอจอมเวทล้างคำสาปรอบถ้ำแล้ว"]
	if game.towers():
		notes.append("พลังเรารวมหอช่วยยิง %d แล้ว" % game.towers())
	if locks > 0:
		outcome = "ประตูถ้ำยังปิด ตีฐานให้แตกอีก %d แห่งจึงเปิด" % locks
	elif game.board.boss:
		notes.append("แผลของมังกรไม่หาย สู้หลายรอบได้")
	elif not game.reached(game.board.lair()):
		outcome = "ต้องเปิดหมอกทำทางไปให้ถึงถ้ำก่อน จึงสู้ได้"
	if game.can_slay() and game.points == 0:
		outcome = "แรงหมดแล้ว กดจบวัน แล้วพรุ่งนี้ค่อยสู้"
	if not game.board.boss:
		notes.append("ตีฐานแตก 1 แห่ง พลังบอสลด %d ถ้าสู้ไม่ชนะ บอสจะหายดี" % Game.MIGHT)
	_muster(boss.name, [[boss.picture, 74]], boss.kind, party, game.power(party), game.foe(), outcome, loss == 0 and game.can_slay() and game.points > 0, notes,
		game.slay_cost(party), game.can_slay() and game.points > 0, fight, func(chosen: Vector2i): ask_boss(fight, chosen), false, game.board.lair())

## หน้าจัดทัพ again(party) = วาดใหม่เมื่อเปลี่ยนจำนวนคน
func _muster(heading: String, who: Array, kind: int, party: Vector2i, ours: int, force: int, outcome: String, good: bool,
		notes: Array, cost: Vector3i, open: bool, fight: Callable, again: Callable, free := false, at := Game.NOWHERE) -> void:
	var fresh := not (page and is_instance_valid(page) and visible and page.has_meta("muster"))
	var v := _open(false, close)
	page.set_meta("muster", true)
	if not fresh:   # กด + − แล้วหน้าไม่กะพริบ
		for old in root.get_children():
			if old is CenterContainer and old != page:
				old.hide()
		page.modulate.a = 1.0
	_heading(v, heading, 24, UiKit.GOLD)
	var frame := PanelContainer.new()
	frame.custom_minimum_size.x = 520
	frame.add_theme_stylebox_override("panel", UiKit.box("window", 22, 28))
	v.add_child(frame)
	var box := _column(frame, 4)
	UiKit.picture_row(box, who, 17)
	var each := game.worth(kind, at)
	var men := HBoxContainer.new()
	men.alignment = BoxContainer.ALIGNMENT_CENTER
	men.add_theme_constant_override("separation", 26)
	box.add_child(men)
	_picker(men, "soldier", party.x, game.soldiers, each.x, func(n: int): _again(again, Vector2i(n, party.y)), party.y > 0)
	if game.dwarves > 0:
		_picker(men, "dwarf", party.y, game.dwarves, each.y, func(n: int): _again(again, Vector2i(party.x, n)), party.x > 0)
	UiKit.picture_row(box, ["พลังเรา %d  " % ours, ["swords", 28], "  พลังศัตรู %d" % force], 20)
	UiKit.label(box, 16, outcome, Color("2f6b1f") if good else RED).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.label(box, 13, "\n".join(notes)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(buttons)
	UiKit.set_gold(UiKit.button(buttons, "กลับ", close, Vector2(160, 44)), not good)
	if open:
		var go := UiKit.button(buttons, "", fight.bind(party), Vector2(220, 44))
		go.tooltip_text = "ตีเลย"
		var paid := game.can_pay(cost)
		UiKit.fill(go, ["ตีเลย  %d" % cost.x if paid else "อาหารไม่พอ  %d/%d" % [game.stock.x, cost.x], ["bread", 24]] + ([] if free else [["candle", 22]]))
		go.disabled = not paid
		UiKit.set_gold(go, good and paid)

func _again(again: Callable, party: Vector2i) -> void:
	Sound.play("tap")
	again.call(party)

## ปุ่ม − จำนวน + ของคนหนึ่งแบบ empty = ลดจนเหลือ 0 ได้เพราะมีคนอื่นไปด้วย
func _picker(parent: Node, picture: String, now: int, most: int, each: int, chosen: Callable, empty: bool) -> void:
	var col := _column(parent, 0)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	var less := UiKit.button(row, "−", func(): chosen.call(now - 1), Vector2(48, 44))
	less.disabled = now <= (0 if empty else 1)
	UiKit.picture_row(row, [[picture, 48], " %d/%d " % [now, most]], 20)
	var more := UiKit.button(row, "+", func(): chosen.call(now + 1), Vector2(48, 44))
	more.disabled = now >= most
	for b in [less, more]:
		b.add_theme_font_size_override("font_size", 28)
	UiKit.label(col, 13, "พลังคนละ %d" % each, Color("2f6b1f") if each > Game.MIGHT else RED if each < Game.MIGHT else UiKit.INK).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

## หน้าฉากสู้เต็มจอ: กดข้ามได้ จบฉากแล้วบอกผล
func _battle_page(heading: String, battle: Battle, before: String, after: String, good: bool, next: Callable) -> void:
	var go := func():
		if battle.over:
			next.call()
		else:
			battle.skip()
	_open(false, go)
	page.queue_free()
	page = Control.new()
	page.clip_contents = true
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(page)
	page.add_child(battle)
	# แถบดำบนล่างแบบภาพยนตร์ ตัวหนังสืออยู่บนแถบ ไม่ทับคนสู้
	var bars := []
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color(0.04, 0.03, 0.05, 0.88)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(bar)
		bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		if top:
			bar.offset_bottom = 46
		else:
			bar.offset_top = -46
		bars.append(bar)
	var title := UiKit.label(bars[0], 22, heading, Color("ff9c8a"))
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if battle is Duel:
		_boss_bar(battle)
	var words := UiKit.label(bars[1], 17, before, UiKit.CREAM)
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.offset_right = -130
	words.offset_left = 20
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var button := UiKit.button(page, "ข้าม", go, Vector2(116, 40))
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	button.offset_left = -124
	button.offset_right = -8
	button.offset_top = -43
	button.offset_bottom = -3
	battle.finished.connect(func():
		words.text = after
		words.add_theme_color_override("font_color", Color("b8f28a") if good else Color("ff9c8a"))
		button.text = "ต่อไป"
		UiKit.set_gold(button, true))

## แถบพลังบอสใต้ชื่อ ลดตามจังหวะที่โดนฟัน
func _boss_bar(duel: Duel) -> void:
	var back := ColorRect.new()
	back.color = Color("2a1b10")
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	back.offset_left = -170
	back.offset_right = 170
	back.offset_top = 52
	back.offset_bottom = 66
	var fill := ColorRect.new()
	fill.color = Color("d8452e")
	fill.position = Vector2(2, 2)
	back.add_child(fill)
	duel.draw.connect(func(): fill.size = Vector2(336 * duel.health(), 10))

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

const PATHS := {"นักรบ": Color("a3301e"), "ช่างเมือง": Color("2f6b1f"), "ผู้ถือตะเกียง": Color("8a5a00")}

## เลือกการ์ด 1 จาก 3 ปิดหน้านี้เฉย ๆ ไม่ได้
func pick_card(chosen: Callable) -> void:
	var v := _open(false, Callable())
	_heading(v, "เลือกการ์ด 1 ใบ", 26, UiKit.GOLD)
	_heading(v, "ตีฐานแตกครบ %d แห่ง ใช้ได้จนจบด่าน" % Game.CARD_AT[game.picked()], 14)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	for id in game.offer:
		var card: Dictionary = Game.CARDS[id]
		var b := UiKit.button(row, "", func():
			close()
			chosen.call(id), Vector2(210, 226))
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, UiKit.box("panel", 10, 24, Color("ffe2a8") if state == "hover" else Color.WHITE))
		var box := _column(b, 4)
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiKit.picture_row(box, [card.path], 13, PATHS[card.path])
		UiKit.picture_row(box, [[card.picture, 72]])
		UiKit.picture_row(box, [card.name], 18)
		UiKit.label(box, 14, card.text).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

## สรุปผลเมื่อจบวัน
func day_end(line: String) -> void:
	var start_day := func():
		close()
		mist(Color("ffdca0"))   # แสงเช้า
		day_started.emit()
	var v := _open(false, start_day)
	mist(Color("4a4a90"))   # หมอกกลางคืน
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
	if report.spilled:
		_result(rows, "buildings/storehouse", "คลังเต็ม เก็บไม่ลง", Game.gain_text(report.spilled).replace("+", "-"), RED)
	if report.broken:
		var names := {}
		for kind in report.broken:
			names[Shop.name_of(kind)] = true
		_result(rows, "buildings/fire", " ".join(names.keys()) + " พัง!", "แตะตึกเพื่อซ่อม", RED)
	if report.caught:
		_result(rows, "icons/tied", "โจรติดกับดัก! วันบุกหน้าน้อยลง 1 ตัว", Game.gain_text(Game.CAUGHT))
	elif report.taken:
		_result(rows, "icons/thief", "โจรย่องมาขโมยของ", Game.gain_text(report.taken).replace("+", "-"), RED)
	if report.crept:
		_result(rows, "icons/curse", "หมอกคำสาปกลืนพื้นที่", "%d ช่อง" % report.crept, RED)
	if report.burned:
		_result(rows, "characters/dragon", "มังกรพ่นไฟ หมอกกลับมา", "", RED)
	if farms + mills + mines == 0:
		_result(rows, "icons/house", "ยังไม่มีสิ่งก่อสร้าง จึงไม่ได้ผลผลิต", "")
	_result(rows, "icons/lantern", "ของที่มีตอนนี้", "อาหาร %d · ไม้ %d" % [game.stock.x, game.stock.y] + (" · เหล็ก %d" % game.stock.z if game.stage >= 2 else ""), UiKit.INK)
	_talk(v, line)
	Sound.speak("night_%d" % randi_range(0, 2), 0.5)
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
## เก็บบันทึกครั้งเดียวต่อรอบ
func _collect() -> void:
	if new_pages < 0:
		new_pages = Journal.collect(game)

## อ่านสมุดบันทึกทีละแผ่น
func journal(n: int, from: Callable) -> void:
	var v := _open(true, from)
	_heading(v, "สมุดบันทึก", 26, UiKit.GOLD)
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(560, 180)
	frame.add_theme_stylebox_override("panel", UiKit.box("window", 28, 28))
	v.add_child(frame)
	var box := _column(frame, 10)
	var known := n < Journal.found()
	UiKit.picture_row(box, [["journal" if known else "lock", 44], "  แผ่นที่ %d จาก %d" % [n + 1, Journal.PAGES.size()]], 16)
	var text: String = Journal.PAGES[n][1] if known else "ยังไม่พบแผ่นนี้\nตีฐานแตกอย่างน้อย %d แห่งในหนึ่งรอบได้ 1 แผ่น แม้แพ้ ชนะได้อีก 1" % Journal.NEED
	UiKit.label(box, 17, text).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if known:
		UiKit.label(box, 14, "— " + Journal.PAGES[n][0], RED).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heading(v, "ครบแล้ว! ล้มมังกรจะมีทางเลือกใหม่" if Journal.full() else "เก็บครบ จะพบทางเลือกลับหลังล้มมังกร", 14)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(buttons)
	var last := UiKit.button(buttons, "ก่อนหน้า", journal.bind(n - 1, from), Vector2(140, 44))
	last.disabled = n == 0
	UiKit.button(buttons, "กลับ", from, Vector2(140, 44))
	var next := UiKit.button(buttons, "ถัดไป", journal.bind(n + 1, from), Vector2(140, 44))
	next.disabled = n == Journal.PAGES.size() - 1

## ตู้เหรียญตรา เหรียญที่ยังไม่ได้เห็นเป็นเงา พร้อมบอกวิธีได้
func medals(from: Callable) -> void:
	var v := _open(true, from)
	var got := Medals.found()
	_heading(v, "เหรียญตรา %d/%d" % [got.size(), Medals.LIST.size()], 22, UiKit.GOLD)
	var grid := GridContainer.new()
	grid.columns = 6
	v.add_child(grid)
	for medal in Medals.LIST:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(130, 146)
		card.add_theme_stylebox_override("panel", UiKit.box("panel", 8, 24))
		grid.add_child(card)
		var box := _column(card, 0)
		var picture := UiKit.picture_row(box, [["medal_" + medal[0], 62]]).get_child(0) as Control
		if not medal[0] in got:
			picture.modulate = Color(0.25, 0.2, 0.16, 0.55)
		UiKit.label(box, 13, medal[1], RED).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UiKit.label(box, 12, medal[2]).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.button(v, "กลับ", from, Vector2(160, 38)).size_flags_horizontal = Control.SIZE_SHRINK_CENTER

## คู่มือระหว่างเล่น: ของ ตึก ศัตรู ในด่านนี้ทำอะไร และทำไมต้องใช้
func handbook(tab := 0) -> void:
	var v := _open(false, close)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(tabs)
	for i in Handbook.TABS.size():
		if Handbook.pages(game, i):
			UiKit.set_gold(UiKit.button(tabs, Handbook.TABS[i], handbook.bind(i), Vector2(130, 40)), i == tab)
	UiKit.button(tabs, "ปิด", close, Vector2(90, 40))
	var grid := GridContainer.new()
	grid.columns = 2
	v.add_child(grid)
	for entry in Handbook.pages(game, tab):
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(408, 78)
		card.add_theme_stylebox_override("panel", UiKit.box("panel", 8, 24))
		grid.add_child(card)
		var row := UiKit.picture_row(card, [[entry[0], 52]])
		row.alignment = BoxContainer.ALIGNMENT_BEGIN
		row.add_theme_constant_override("separation", 8)
		var words := _column(row, -3)
		UiKit.label(words, 15, entry[1], RED)
		UiKit.label(words, 13, entry[2])
		UiKit.label(words, 13, entry[3], Color("2f6b1f"))

## ล้มบอสแล้ว: เล่าเรื่องต่อก่อนขึ้นหน้าสรุป ด่านสุดท้ายไปเลือกตอนจบ
func victory() -> void:
	in_run = false
	_collect()
	var tale := _story.bind("w%d" % game.stage, finished if game.stage < Game.LAST_STAGE else _story.bind("end", _choose_fate))
	if game.board.boss:
		Sound.play("win")
		_film("fall", tale)
	else:
		tale.call()

func _choose_fate() -> void:
	var v := _open(true, Callable())
	_heading(v, "ชะตาของหมอก", 28, UiKit.GOLD)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	UiKit.picture_row(row, [["girl", 110]])
	_heading(v, "เด็กหญิงคือเจ้าหญิงที่พระราชาชุบชีวิตไว้ด้วยหมอก\nถ้าหมอกหายไป นางจะหายไปด้วย", 15)
	var grid := GridContainer.new()
	grid.columns = 2
	v.add_child(grid)
	_fate(grid, "free", "สลายหมอก คืนแสงให้แผ่นดิน", "หมอกจางหาย เจ้าหญิงยิ้มลาในแสงเช้า")
	_fate(grid, "keep", "เก็บหมอกไว้ เพื่อเจ้าหญิง", "หมอกยังอยู่ แต่ตะเกียงดวงนี้จะไม่มีวันดับ")
	var spared := Story.spared().size()
	_fate(grid, "share", "แบ่งหมอกให้ทุกคนช่วยแบก", "ศัตรูเก่ากลายเป็นเพื่อน และไม่มีใครต้องแบกคนเดียว",
		"" if spared >= Story.SPARE_NEED else "ไว้ชีวิตบอส %d/%d" % [spared, Story.SPARE_NEED])
	_fate(grid, "dawn", "ฝากหมอกไว้ในตะเกียง", "ฟ้าสว่าง หมอกอยู่ในตะเกียง และไม่มีใครต้องจากไป",
		"" if Journal.full() else "หาบันทึก %d/%d" % [Journal.found(), Journal.PAGES.size()])

## ปุ่มตอนจบหนึ่งแบบ locked = เงื่อนไขที่ยังขาด
func _fate(grid: Node, film: String, text: String, epilogue: String, locked := "") -> void:
	var b := UiKit.button(grid, text, _story.bind(film, _film.bind(film, finished.bind(epilogue))), Vector2(300, 46))
	if locked:
		b.disabled = true
		b.modulate = Color(1, 1, 1, 0.65)
		b.text = "ยังเลือกไม่ได้ · " + locked
	else:
		UiKit.set_gold(b, film in ["share", "dawn"])

## again = กลับมาจากสมุดบันทึก ไม่ต้องเล่นเสียงและหมอกซ้ำ
func finished(epilogue := "", again := false) -> void:
	in_run = false
	_collect()
	var won := game.board.won
	if not epilogue and not again:   # ฉากจบเล่นเสียงไปแล้ว
		Sound.play("win" if won else "lose")
	var v := _open(false, close)
	if not again:
		mist(Color.WHITE if won else Color("5a3040"))
	if not epilogue and not again:
		Sound.speak("won" if won else "lost", 1.6)
	_heading(v, "จบบริบูรณ์" if epilogue else "ชนะแล้ว!" if won else "ค่ายแตกแล้ว", 32, UiKit.GOLD if won else Color("ff9c8a"))
	_heading(v, epilogue if epilogue else ("%sล้มแล้ว แสงกลับมาแล้ว" % Game.BOSSES[game.stage].name if Game.BOSSES.has(game.stage) else "ตีฐานศัตรูแตกครบ แสงกลับมาแล้ว") if won else "ทหารหมดค่าย ลองจ้างเพิ่มก่อนวันบุก", 15)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.box("panel", 18, 24))
	v.add_child(frame)
	var stats := _column(frame, 2)
	var built := 0
	for kind in Game.BUILD_COST:
		built += game.count(kind)
	for line in ["เล่นถึงวันที่ %d" % game.day, "สร้างเมือง %d หลัง" % built,
			"ตีฐานศัตรู %d / %d" % [game.cleared(), Board.NEST_COUNT]]:
		UiKit.label(stats, 15, line).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if new_pages > 0:
		UiKit.picture_row(stats, [["journal", 24], "ได้บันทึกใหม่ %d แผ่น (%d/%d)" % [new_pages, Journal.found(), Journal.PAGES.size()]], 15, Color("2f6b1f"))
	if new_medals:
		UiKit.picture_row(stats, new_medals.map(func(id: String): return ["medal_" + id, 44]) + ["ได้เหรียญใหม่!"], 15, Color("2f6b1f"))
	if not won and game.cleared() < Journal.NEED:
		UiKit.label(stats, 14, "ตีฐานแตก %d แห่งขึ้นไป จะได้บันทึกแม้แพ้" % Journal.NEED).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var go_on := won and game.stage < Game.LAST_STAGE
	var onward := HBoxContainer.new()
	onward.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(onward)
	if go_on:
		UiKit.set_gold(UiKit.button(onward, "ไป" + _stage_name(game.stage + 1), new_game.emit.bind(game.stage + 1), Vector2(230, 44)), true)
	UiKit.set_gold(UiKit.button(onward, "กระดานใหม่", new_game.emit.bind(game.stage), Vector2(150, 44)), not go_on)
	if not go_on:
		UiKit.button(onward, "เล่นกระดานเดิม", replay.emit, Vector2(150, 44))
	var last := HBoxContainer.new()
	v.add_child(last)
	UiKit.button(last, "หน้าแรก", home, Vector2(96, 44))
	UiKit.button(last, "อ่านบันทึก", journal.bind(maxi(0, Journal.found() - maxi(1, new_pages)), finished.bind(epilogue, true)), Vector2(96, 44))
	UiKit.button(last, "เหรียญตรา", medals.bind(finished.bind(epilogue, true)), Vector2(96, 44))
	_copy_log(last, Vector2(96, 44))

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
