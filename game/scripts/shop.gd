class_name Shop
extends Control
## ร้านค้า: การ์ดของที่ซื้อได้ ตึกจ่ายเงินตอนวางบนแมป คนจ่ายแล้วได้ทันที

signal bought(id: String)

const SOLDIER := "soldier"
const DWARF := "dwarf"
# ชื่อรูปเป็นรหัสสินค้าด้วย stage = ด่านแรกที่มีขาย, last = ด่านสุดท้ายที่มีขาย, no_room = เหตุผลเมื่อยังไม่มีที่วาง
const GOODS := {
	"farm": {"kind": CellData.Building.FARM, "stage": 1, "name": "ฟาร์ม",
		"gives": ["ได้", ["bread", 20], "ทุกวัน"], "no_room": "ต้องเปิดเจอทุ่งหญ้า"},
	"sawmill": {"kind": CellData.Building.SAWMILL, "stage": 1, "name": "โรงเลื่อย",
		"gives": ["ได้", ["logs", 20], "ทุกวัน"], "no_room": "ต้องเปิดเจอป่า"},
	"mine": {"kind": CellData.Building.MINE, "stage": 2, "name": "เหมือง",
		"gives": ["ได้", ["iron", 20], "ทุกวัน"], "no_room": "ต้องเปิดเจอภูเขา"},
	"barracks": {"kind": CellData.Building.BARRACKS, "stage": 2, "name": "ค่ายทหาร 2×2",
		"gives": ["รับทหารเพิ่ม 4", ["helmet", 20]], "no_room": "ต้องมีที่ว่าง 2×2"},
	"trap": {"kind": CellData.Building.TRAP, "stage": 3, "last": 3, "name": "กับดัก",
		"gives": ["วางบนรอยเท้า จับ", ["bandit", 20]], "no_room": "ต้องมีที่ว่าง"},
	"tower": {"kind": CellData.Building.TOWER, "stage": 5, "name": "หอสังเกตการณ์",
		"gives": ["กันศัตรูได้ 1", ["goblin", 20]], "no_room": "ต้องมีที่ว่าง"},
	"mage": {"kind": CellData.Building.MAGE, "stage": 4, "last": 5, "name": "หอจอมเวท",
		"gives": ["ล้างคำสาปรอบ ๆ %d ช่อง" % Game.MAGE_RANGE], "no_room": "ต้องมีที่ว่าง"},
	"storehouse": {"kind": CellData.Building.STOREHOUSE, "stage": 1, "name": "คลังเก็บของ",
		"gives": ["เก็บ +%d" % Game.HOUSE_STORE.x, ["bread", 18], "+%d" % Game.HOUSE_STORE.y, ["logs", 18]], "no_room": "ต้องมีที่ว่าง"},
	"bonfire": {"kind": CellData.Building.BONFIRE, "stage": 6, "name": "กองไฟ",
		"gives": ["ละลายน้ำแข็ง"], "no_room": "ต้องมีที่ว่าง"},
	SOLDIER: {"stage": 1, "name": "ทหาร", "gives": []},
	DWARF: {"stage": 2, "name": "คนแคระ", "gives": ["ชนะทาง", ["skeleton", 20]]},
}
const CARD := Vector2(154, 138)
const GAP := 6.0
const COLUMNS := 5
const HEAD := 56.0   # ความสูงกันสาดกับป้ายชื่อร้าน
const SHORT := Color("b02a1a")

var game: Game
var cards := {}
var rows := 1
var ribbon: TextureRect
var exit: TextureButton

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	offset_top = 46   # แถบทรัพยากรยังสว่าง จะได้เห็นเงินในกระเป๋า
	visible = false
	for id in GOODS:
		var b := UiKit.button(self, "", bought.emit.bind(id))
		b.tooltip_text = GOODS[id].name
		for state in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(state, UiKit.box("panel", 8, 24,
				Color("ffe2a8") if state == "hover" else Color("b9a98f") if state == "disabled" else Color.WHITE))
		cards[id] = b
	ribbon = UiKit.image(self, "res://assets/ui/ribbon.png", Vector2.ZERO)
	ribbon.mouse_filter = MOUSE_FILTER_IGNORE
	var words := UiKit.label(ribbon, 22, "ร้านค้า", UiKit.CREAM)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	words.offset_bottom = -10
	exit = TextureButton.new()
	exit.texture_normal = load("res://assets/ui/close.png")
	exit.ignore_texture_size = true
	exit.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	exit.focus_mode = FOCUS_NONE
	exit.tooltip_text = "ปิดร้าน"
	exit.pressed.connect(hide)
	add_child(exit)
	resized.connect(_layout)

func open() -> void:
	visible = true
	refresh()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)

func cost(id: String) -> Vector3i:
	if id == SOLDIER:
		return game.hire_cost()
	if id == DWARF:
		return Game.DWARF_COST
	return game.build_cost(GOODS[id].kind)

## เหตุผลที่ยังซื้อไม่ได้ ว่าง = ซื้อได้
func problem(id: String) -> String:
	if GOODS[id].has("kind"):
		if game.points == 0 and not game.build_free(GOODS[id].kind):
			return "แรงหมดแล้ว"
		var kind: int = GOODS[id].kind
		if not range(game.board.cells.size()).any(func(i: int): return game.can_build(Vector2i(i % Board.SIZE, i / Board.SIZE), kind)):
			return GOODS[id].no_room
	elif id == DWARF and game.working(CellData.Building.BARRACKS) == 0:
		return "ต้องมีค่ายทหาร"
	elif game.room() == 0:
		return "เต็ม %d คน สร้างค่ายเพิ่ม" % game.beds()
	return "" if game.can_pay(cost(id)) else "ของไม่พอ"

func _owned(id: String) -> int:
	if id == SOLDIER:
		return game.soldiers
	return game.dwarves if id == DWARF else game.count(GOODS[id].kind)

func refresh() -> void:
	if not visible:
		return
	for id in cards:
		cards[id].visible = game.stage >= GOODS[id].stage and game.stage <= GOODS[id].get("last", Game.LAST_STAGE)
		if cards[id].visible:
			_fill(id)
	_layout()

func _fill(id: String) -> void:
	var b: Button = cards[id]
	for old in b.get_children():
		b.remove_child(old)
		old.queue_free()
	var why := problem(id)
	b.disabled = why != ""
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -3)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	UiKit.picture_row(v, [[id, 50]]).modulate.a = 0.55 if why else 1.0
	UiKit.label(v, 15, GOODS[id].name).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if why:
		UiKit.label(v, 13, why, SHORT).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		UiKit.picture_row(v, ["ชนะทาง", ["troll", 20]] if id == DWARF and game.board.cold else GOODS[id].gives if id != SOLDIER else ["ทุกคนกินวันละ %d" % game.upkeep(), ["bread", 18]], 13)
	var tag := PanelContainer.new()
	tag.size_flags_horizontal = SIZE_SHRINK_CENTER
	tag.custom_minimum_size = Vector2(118, 30)
	tag.mouse_filter = MOUSE_FILTER_IGNORE
	tag.add_theme_stylebox_override("panel", UiKit.box("bar", 2, 14, Color("c9b999") if why else UiKit.GOLD))
	v.add_child(tag)
	UiKit.picture_row(tag, price(cost(id)), 15, UiKit.INK if game.can_pay(cost(id)) else SHORT)
	if GOODS[id].has("kind") and not game.build_free(GOODS[id].kind):   # เทียน = ใช้แรง 1
		UiKit.picture_row(b, [["candle", 22]]).position = Vector2(CARD.x - 36, 12)
	if _owned(id) > 0:
		var have := UiKit.label(b, 13, "มี %d" % _owned(id), Color("5a3a18"))
		have.position = Vector2(16, 10)
		if not GOODS[id].has("kind"):
			have.text += "\nไม่จำกัด" if game.stage == 1 else "\nรับอีก %d" % game.room()
			have.add_theme_font_size_override("font_size", 12)

static func name_of(kind: int) -> String:
	return GOODS[id_of(kind)].name

static func id_of(kind: int) -> String:
	for id in GOODS:
		if GOODS[id].get("kind") == kind:
			return id
	return ""

static func price(c: Vector3i) -> Array:
	var parts := []
	for pair in [[c.x, "bread"], [c.y, "logs"], [c.z, "iron"]]:
		if pair[0] > 0:
			parts.append_array([" %d" % pair[0], [pair[1], 20]])
	return parts if parts else ["ฟรี"]

## วางการ์ดเองไม่ใช้ container บทสอนจึงรู้ตำแหน่งการ์ดทันทีที่เปิดร้าน
func _layout() -> void:
	var shown := cards.values().filter(func(b: Button): return b.visible)
	rows = ceili(shown.size() / float(COLUMNS))
	for i in shown.size():
		var in_row := mini(COLUMNS, shown.size() - i / COLUMNS * COLUMNS)
		var left := (size.x - in_row * (CARD.x + GAP) + GAP) / 2
		shown[i].position = Vector2(left + (i % COLUMNS) * (CARD.x + GAP), HEAD + (i / COLUMNS) * (CARD.y + GAP))
		shown[i].size = CARD
	ribbon.position = Vector2(size.x / 2 - 110, 0)
	ribbon.size = Vector2(220, 58)
	exit.position = Vector2(_stall().end.x - 48, 6)
	exit.size = Vector2(44, 44)
	queue_redraw()

func _stall() -> Rect2:
	var w := COLUMNS * (CARD.x + GAP) + 26
	return Rect2((size.x - w) / 2, 4, w, HEAD - 2 + rows * (CARD.y + GAP))

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.04, 0.1, 0.72))
	var s := _stall()
	draw_rect(s, Color("3a2415"))
	for y in range(int(s.position.y) + 60, int(s.end.y), 48):   # แผ่นไม้หลังร้าน
		draw_line(Vector2(s.position.x, y), Vector2(s.end.x, y), Color("2a190d"), 2.0)
	draw_rect(s, Color("8a5426"), false, 5.0)
	var stripes := 16
	var w := (s.size.x + 16) / stripes
	for i in stripes:
		var color := Color("b8352a") if i % 2 == 0 else Color("f0dcb0")
		var x := s.position.x - 8 + i * w
		draw_circle(Vector2(x + w / 2, 34), w / 2 - 0.5, color.darkened(0.12))
		draw_rect(Rect2(x, 2, w, 32), color)
	draw_rect(Rect2(s.position.x - 10, 0, s.size.x + 20, 6), Color("8a5426"))

## แตะนอกร้านเพื่อปิด
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not _stall().has_point(event.position):
		hide()
