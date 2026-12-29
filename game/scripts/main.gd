extends Node2D
## หน้าเล่น: ต่อกติกา (Game) เข้ากับภาพ (BoardView) และปุ่ม

enum Mode { EXPLORE, FLAG, FARM, SAWMILL, RAID, LANTERN, MINE, BARRACKS, TOWER, MAGE, STOREHOUSE, BONFIRE, TRAP }
const BUILD_KIND := {
	Mode.FARM: CellData.Building.FARM,
	Mode.SAWMILL: CellData.Building.SAWMILL,
	Mode.MINE: CellData.Building.MINE,
	Mode.BARRACKS: CellData.Building.BARRACKS,
	Mode.TOWER: CellData.Building.TOWER,
	Mode.MAGE: CellData.Building.MAGE,
	Mode.STOREHOUSE: CellData.Building.STOREHOUSE,
	Mode.BONFIRE: CellData.Building.BONFIRE,
	Mode.TRAP: CellData.Building.TRAP,
}

const MODE_NAMES := {
	Mode.EXPLORE: "สำรวจ", Mode.FLAG: "ปักธง",
	Mode.RAID: "ตีฐาน", Mode.LANTERN: "ส่องตะเกียง",
}
const MAX_ZOOM := 2.0
const BASE := Vector2(844, 390)   # ขนาดที่ใช้ออกแบบ จอจริงยืดออกจากนี้
const GOOD := Color("b8f28a")
const BAD := Color("ff9c8a")

var game := Game.new()
var guide := Guide.new()
var view := BoardView.new()
var menu := Menu.new()
var ui := Control.new()
var mode := Mode.EXPLORE
var title: Label
var food_label: Label
var wood_label: Label
var iron_label: Label
var dwarf_label: Label
var full_label: Label
var shop := Shop.new()
var asked := Guide.NOWHERE   # ช่องที่นิ้วแตะไว้ รอแตะซ้ำเพื่อวางตึก
var shop_button: Button
var holding_panel: Control   # ของที่ซื้อมา รอวาง แทนปุ่มอื่นด้านขวา
var holding_card: Button
var holding_price: Button
var dragon_button: Button
var trap_button: Button
var day_label: Label
var soldier_label: Label
var points: Array[TextureRect] = []
var progress: ProgressBar
var speech: Label
var advice: Array[Control] = []   # กล่องคำแนะนำของอัศวิน ซ่อนระหว่างบทสอน
var spotlight := Spotlight.new()
var goal_panel: Control
var flash: ColorRect
var busy := false   # กำลังเล่นแอนิเมชันก่อนขึ้นหน้าสรุป
var run := 0        # เปลี่ยนทุกครั้งที่เริ่มรอบ ใช้ยกเลิกหน้าที่รอขึ้นของรอบก่อน
var mode_buttons := {}
var scavenge_button: Button
var end_button: Button
var zoom := 1.0
var focus := Vector2.ZERO   # จุดบนกระดานที่อยู่กลางจอ
var gear: TextureButton
const OFFER_AFTER := 2.0   # ให้กองทัพเดินและสู้จบก่อน
var danger := PanelContainer.new()   # การโจมตีครั้งถัดไป
var danger_rows := VBoxContainer.new()
var info := PanelContainer.new()   # ตัวเลขที่ชี้หรือแตะอยู่ แปลว่าอะไร
var info_rows := VBoxContainer.new()
var bg: TextureRect   # ฉากหลังกระดาน

func _ready() -> void:
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	bg = UiKit.image(back, "res://assets/backgrounds/board.jpg", Vector2.ZERO)
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE

	view.board = game.board
	view.font = UiKit.font()
	view.tapped.connect(_on_tapped)
	view.flag_requested.connect(_on_flag)
	view.hovered.connect(func(_p: Vector2i): _update_hint())
	view.panned.connect(_pan)
	view.zoomed.connect(_zoom_at)
	add_child(view)

	var layer := CanvasLayer.new()
	add_child(layer)
	ui.theme = UiKit.theme()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	_build_ui()

	add_child(Sound.new())
	game.logging = true
	menu.game = game
	guide.game = game
	menu.seed_chosen.connect(_start)
	menu.tutorial.connect(func():
		Menu.save_setting("tutorial", "done", false)
		_start(Guide.SEED, 1)
		menu.intro())
	menu.day_started.connect(_refresh)
	menu.new_game.connect(func(stage: int):
		var taught: bool = stage > 1 or Menu.setting("tutorial", "done", false)
		_start(randi() % 100000 if taught else Guide.SEED, stage)
		menu.intro())
	menu.replay.connect(func(): _start(game.board.seed_value))
	add_child(menu)

	get_viewport().size_changed.connect(_fit_board)
	_fit_board()
	if game.recall():
		_show_run()
		menu.in_run = true
	menu.home()

var idle := 0.0   # การ์ดขึ้นหลังเห็นผลการตีฐานแล้ว และหลังหน้าสรุปวันปิด

func _process(delta: float) -> void:
	idle = idle + delta if game.offer and menu.in_run and not busy and not guide.teaching() and not menu.visible and not shop.visible else 0.0
	if idle > OFFER_AFTER:
		idle = 0.0
		Sound.play("chime")
		menu.pick_card(func(id: String):
			game.pick_card(id)
			view.say(game.board.camp, "ได้การ์ด " + Game.CARDS[id].name, GOOD)
			_refresh())

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if menu.visible:
			menu.back()
		elif guide.teaching():
			menu.pause()
		elif shop.visible:
			shop.hide()
		elif BUILD_KIND.has(mode):
			_cancel_buy()
		else:
			menu.pause()

func _build_ui() -> void:
	_build_top_bar()

	var talk := _panel(Rect2(8, 292, 186, 90))
	speech = UiKit.label(talk, 15)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.add_theme_constant_override("line_spacing", -4)
	var knight := UiKit.image(ui, "res://assets/characters/knight.png", Vector2(60, 60))
	_place(knight, Rect2(8, 236, 60, 60))
	advice = [knight, talk.get_parent()]

	danger.add_theme_stylebox_override("panel", UiKit.box("panel", 18, 24))
	danger.gui_input.connect(_ask_danger)
	danger_rows.add_theme_constant_override("separation", -2)
	danger_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	danger.add_child(danger_rows)
	ui.add_child(danger)

	info.add_theme_stylebox_override("panel", UiKit.box("panel", 16, 24))
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_rows.add_theme_constant_override("separation", 0)
	info.add_child(info_rows)
	info.hide()
	ui.add_child(info)

	flash = ColorRect.new()
	flash.color = Color(0.8, 0.1, 0.05)
	flash.modulate.a = 0.0
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(flash)

	shop_button = _button("", Rect2(694, 52, 142, 46), func():
		if not busy and not game.over():
			shop.open()
			_taught()
			_refresh())
	shop_button.tooltip_text = "ร้านค้า"
	UiKit.fill(shop_button, [["shop", 38], "ร้านค้า"])
	UiKit.set_gold(shop_button, true)
	dragon_button = _button("", Rect2(694, 104, 142, 42), menu.ask_boss.bind(_fight_boss))
	dragon_button.tooltip_text = "สู้บอส"
	UiKit.set_gold(dragon_button, true)
	trap_button = _button("", Rect2(694, 150, 142, 46), _on_bought.bind("trap"))
	trap_button.tooltip_text = "วางกับดักบนรอยเท้า จับโจร"
	_mode_button(Mode.EXPLORE, Rect2(694, 250, 69, 42))
	_mode_button(Mode.FLAG, Rect2(767, 250, 69, 42))
	_mode_button(Mode.RAID, Rect2(694, 296, 69, 42))
	_mode_button(Mode.LANTERN, Rect2(767, 296, 69, 42))
	scavenge_button = _button("", Rect2(694, 204, 142, 42), func():
		if not busy:
			game.scavenge()
			_day_over())
	scavenge_button.tooltip_text = "เก็บของป่า แล้วจบวัน"
	UiKit.fill(scavenge_button, [["trees", 32], ">", ["bread", 22], ["logs", 22]])
	end_button = _button("", Rect2(694, 342, 142, 42), func():
		if not busy and not game.over():
			game.end_day()
			_taught()
			_day_over())
	end_button.tooltip_text = "จบวัน"
	UiKit.fill(end_button, [["tent", 34], "จบวัน"])

	_button("+", Rect2(198, 298, 40, 40), func(): _zoom_at(1.3, _screen_middle())).tooltip_text = "ซูมเข้า"
	_button("−", Rect2(198, 342, 40, 40), func(): _zoom_at(1 / 1.3, _screen_middle())).tooltip_text = "ซูมออก"

	_build_holding()
	shop.game = game
	shop.bought.connect(_on_bought)
	ui.add_child(shop)

	spotlight.visible = false
	ui.add_child(spotlight)
	spotlight.allow = gear
	spotlight.tapped_anywhere.connect(func():
		_taught()
		_refresh())
	spotlight.skipped.connect(_skip_lesson)
	menu.play_alone.connect(_skip_lesson)
	menu.show_danger.connect(_look_at_danger)

## ถือของที่ซื้อมา: การ์ดของชิ้นนั้น ราคา และปุ่มเปลี่ยนใจ
func _build_holding() -> void:
	holding_panel = Control.new()
	holding_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holding_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(holding_panel)
	holding_card = _button("", Rect2(654, 226, 182, 64), func(): pass)
	holding_price = _button("", Rect2(654, 294, 182, 40), func(): pass)
	var cancel := _button("ยกเลิก", Rect2(654, 340, 182, 44), _cancel_buy)
	for b in [holding_card, holding_price, cancel]:
		b.reparent(holding_panel, false)
	for b in [holding_card, holding_price]:
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		b.disabled = true

func _fit_board() -> void:
	_place_board()
	_show_lesson.call_deferred()

## วางกระดานให้จุด focus อยู่กลางจอ ไม่ให้เลื่อนหลุดขอบแมป
func _place_board() -> void:
	var s := get_viewport_rect().size
	var k := _board_scale()
	var middle := BoardView.ORIGIN + Vector2(0, BoardView.HALF_H * game.board.size)
	var room := Vector2(BoardView.HALF_W, BoardView.HALF_H) * game.board.size - (s * 0.5 - Vector2(230, 70)) / k   # เผื่อที่ให้ปุ่มขวา ช่องริมแมปต้องเลื่อนพ้นได้
	room = room.max(Vector2.ZERO)
	focus = focus.clamp(middle - room, middle + room)
	view.scale = Vector2(k, k)
	view.position = _screen_middle() - focus * k
	info.hide()

func _screen_middle() -> Vector2:
	return get_viewport_rect().size / 2 + Vector2(0, 22)

func _board_scale() -> float:
	var s := get_viewport_rect().size
	return minf(s.x / 700.0, (s.y - 48.0) / (BASE.y - 48.0)) * zoom

func _pan(by: Vector2) -> void:
	if not guide.teaching():
		focus -= by / _board_scale()
		_place_board()

## ซูมโดยให้จุดใต้เมาส์หรือนิ้วอยู่ที่เดิม
func _zoom_at(factor: float, at: Vector2) -> void:
	if guide.teaching():
		return
	var under := focus + (at - _screen_middle()) / _board_scale()
	zoom = clampf(zoom * factor, 8.0 / game.board.size, MAX_ZOOM)
	focus = under - (at - _screen_middle()) / _board_scale()
	_place_board()

func _center_of(p: Vector2i) -> Vector2:
	return view.top_of(p) + Vector2(0, BoardView.HALF_H)

## ยึดกับมุมจอที่ใกล้ที่สุด ปุ่มจึงอยู่ขอบจอทุกสัดส่วน
func _place(c: Control, rect: Rect2) -> void:
	var corner := Vector2(float(rect.position.x > BASE.x / 2), float(rect.position.y > BASE.y / 2))
	c.anchor_left = corner.x
	c.anchor_right = corner.x
	c.anchor_top = corner.y
	c.anchor_bottom = corner.y
	c.offset_left = rect.position.x - corner.x * BASE.x
	c.offset_right = rect.end.x - corner.x * BASE.x
	c.offset_top = rect.position.y - corner.y * BASE.y
	c.offset_bottom = rect.end.y - corner.y * BASE.y

func _build_top_bar() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.box("bar", 5, 16))
	ui.add_child(p)
	p.anchor_right = 1.0
	p.offset_left = 8
	p.offset_right = -8
	p.offset_top = 4
	p.offset_bottom = 44
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	p.add_child(row)
	food_label = _resource(row, "bread")
	wood_label = _resource(row, "logs")
	iron_label = _resource(row, "iron")
	var today := _plaque(row, "เทียนคือแรงของวันนี้ สำรวจ สร้าง บุก ใช้อย่างละ 1 หมดแล้วกดจบวัน")
	day_label = UiKit.label(today, 16, "", UiKit.CREAM)
	for i in Game.POINTS_PER_DAY + 1:   # เล่มที่สี่มาจากการ์ด
		var wick := UiKit.picture_row(today, [["candle", 27]]).get_child(0)
		points.append(wick)
	var war := UiKit.picture_row(_plaque(row, "ทหารของเรา หมดเมื่อไรแพ้"), [["helmet", 25], "", ["dwarf", 25], "", ""], 17, UiKit.CREAM)
	full_label = war.get_child(4)
	full_label.add_theme_font_size_override("font_size", 14)
	soldier_label = war.get_child(1)
	dwarf_label = war.get_child(3)
	var goal := _plaque(row, "ตีฐานศัตรูให้หมดคือชนะ")
	goal_panel = goal.get_parent()
	title = UiKit.picture_row(goal, [["swords", 25], ""], 17, UiKit.CREAM).get_child(1)
	progress = ProgressBar.new()
	progress.show_percentage = false
	progress.custom_minimum_size = Vector2(56, 10)
	progress.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress.max_value = Board.NEST_COUNT
	progress.add_theme_stylebox_override("background", _flat(Color("5a4230"), 5))
	progress.add_theme_stylebox_override("fill", _flat(Color("e0a030"), 5))
	goal.add_child(progress)
	gear = TextureButton.new()
	gear.texture_normal = load("res://assets/ui/gear.png")
	gear.ignore_texture_size = true
	gear.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	gear.focus_mode = Control.FOCUS_NONE
	gear.tooltip_text = "พักเกม"
	gear.pressed.connect(menu.pause)
	ui.add_child(gear)
	_place(gear, Rect2(794, 7, 34, 34))
	var book := UiKit.button(ui, "", func(): menu.handbook())
	book.tooltip_text = "คู่มือ: ของแต่ละอย่างทำอะไร"
	UiKit.picture_row(book, [["journal", 24], "คู่มือ"], 15).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_place(book, Rect2(72, 264, 104, 38))

func _resource(row: HBoxContainer, icon: String) -> Label:
	# จำนวน/เต็ม แล้วพระจันทร์บอกว่าอีกกี่คืนจะเต็ม
	return UiKit.picture_row(_plaque(row), [[icon, 25], "", ["moon", 13], ""], 16, UiKit.CREAM).get_child(1)

## ป้ายไม้เข้มบนแถบบน
func _plaque(row: HBoxContainer, tip := "") -> HBoxContainer:
	var p := PanelContainer.new()
	var s := _flat(Color("2e1c10"), 7)
	s.border_color = Color("a8783a")
	s.set_border_width_all(1)
	s.content_margin_left = 6
	s.content_margin_right = 8
	p.add_theme_stylebox_override("panel", s)
	p.tooltip_text = tip
	# โทรศัพท์ไม่มีเมาส์ให้ชี้ แตะป้ายแล้วอัศวินอธิบายแทน
	p.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			speech.text = p.tooltip_text)
	row.add_child(p)
	var inside := HBoxContainer.new()
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(inside)
	return inside

func _box_of(l: Label) -> Control:
	return l.get_parent().get_parent().get_parent()

func _flat(color: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	return s

func _panel(rect: Rect2) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.box("panel", 14, 24))
	ui.add_child(p)
	_place(p, rect)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	return v

func _button(text: String, rect: Rect2, action: Callable) -> Button:
	var b := UiKit.button(ui, text, action)
	_place(b, rect)
	return b

func _mode_button(m: Mode, rect: Rect2) -> void:
	mode_buttons[m] = _button("", rect, func():
		mode = m
		_taught()
		_refresh())
	mode_buttons[m].tooltip_text = MODE_NAMES[m]

func _start(new_seed: int, stage := game.stage) -> void:
	PlayLog.save(game)   # รอบเก่าที่เลิกกลางคัน
	game.start(new_seed, stage)
	_show_run()
	guide.stop()
	if stage == 1 and new_seed == Guide.SEED and not Menu.setting("tutorial", "done", false):
		guide.begin()
	menu.in_run = true
	menu.new_pages = -1
	menu.new_medals = []
	menu.close()
	_refresh()

## ล้างหน้าจอให้พร้อมสำหรับรอบใน game
func _show_run() -> void:
	run += 1
	busy = false
	mode = Mode.EXPLORE
	asked = Guide.NOWHERE
	shop.hide()
	zoom = 1.0
	focus = _center_of(game.board.camp)
	_place_board()
	view.clear_effects()
	view.land = str(game.stage) if game.stage > 1 else ""
	bg.texture = load("res://assets/backgrounds/board%s.jpg" % ("6" if game.board.cold else ""))
	_refresh()

## บันทึกเองทุกครั้งที่กระดานเปลี่ยน จบรอบแล้วลบทิ้ง (บทสอนไม่บันทึก เริ่มใหม่ได้เลย)
func _keep() -> void:
	if game.over():
		if game.diary:   # เรียกซ้ำหลังจบรอบได้ เก็บเหรียญครั้งแรกครั้งเดียว
			menu.new_medals = Medals.collect(game)
		PlayLog.save(game)
	if game.over() or guide.teaching():
		game.forget()
	elif menu.in_run and not busy:
		game.keep()

## party = กองที่เลือกแล้วจากหน้าจัดทัพ
func _on_tapped(p: Vector2i, party := Vector2i.ZERO) -> void:
	if busy or game.over() or (guide.teaching() and p != guide.cell):
		return
	if view.by_touch and not BUILD_KIND.has(mode):   # นิ้วชี้ค้างไม่ได้ แตะเลขแทนการชี้ แตะซ้ำคือปิด
		view.hover = p if game.board.at(p).opened and p != view.hover else Guide.NOWHERE
	if mode == Mode.FLAG:
		_on_flag(p)
		return
	if mode == Mode.LANTERN:
		_light(p)
		return
	if p == game.board.lair() and (mode == Mode.EXPLORE or mode == Mode.RAID):
		menu.ask_boss(_fight_boss)
		return
	if game.board.at(p).damaged and (mode == Mode.EXPLORE or mode == Mode.RAID):
		if game.repair(p):
			Sound.play("build")
			view.pop_building(game.board.at(p).front)
			view.say(p, "ซ่อมแล้ว " + Game.icons(Game.REPAIR_COST, "-") + " -1{candle}", GOOD)
		else:
			view.say(p, game.message, BAD)
		_refresh()
		return
	if _explains(p):
		_update_hint()
		return
	if mode == Mode.RAID and party == Vector2i.ZERO and game.can_raid(p) and (game.points > 0 or game.raid_free()) and not guide.teaching():
		Sound.play("tap")
		menu.ask_raid(p, func(chosen: Vector2i):
			menu.close()
			_on_tapped(p, chosen))
		return
	var was_raid := mode == Mode.RAID
	var was_explore := mode == Mode.EXPLORE
	var points_left := game.points
	var raids := game.raids_today
	var nests := game.board.nests_left()
	var kind := game.board.at(p).kind
	var loot := game.loot(p)
	var done := false
	if mode == Mode.EXPLORE or mode == Mode.RAID:
		view.animate(game.explore(p) if mode == Mode.EXPLORE else game.raid(p, party), p)
		done = game.points != points_left or game.raids_today != raids
	else:
		var kind_held: int = BUILD_KIND[mode]
		if game.can_build(asked, kind_held) and game.footprint(asked, kind_held).has(p):
			p = asked
		elif view.by_touch and not guide.teaching() and game.can_build(p, kind_held):
			asked = p
			view.hover = p
			Sound.play("tap")
			_refresh()
			return
		done = game.build(p, kind_held)
		if done:
			Sound.play("build")
			asked = Guide.NOWHERE
			view.hover = Guide.NOWHERE if view.by_touch else view.hover
			view.pop_building(game.board.at(p).front)
			mode = Mode.EXPLORE
	if not done:
		view.say(p, game.message, BAD)
		_refresh()
		return
	_taught()
	var marched := was_raid and (game.repelled or game.board.nests_left() < nests)
	if marched:
		view.march(p, kind, party if party != Vector2i.ZERO else Vector2i(2, 0), not game.repelled, game.fell)
		get_tree().create_timer(BoardView.MARCH).timeout.connect(func():
			Sound.play("sword")
			if game.fell:
				_shake())
	elif game.hurt:
		_shake()
		Sound.play("hit")
	elif was_explore:
		Sound.play("coin" if game.board.at(p).terrain == CellData.Terrain.HILL or game.found else "open")
	if game.board.won:
		view.say(p, "ตีฐานศัตรูแตกครบแล้ว!", GOOD)
	elif game.board.nests_left() < nests and game.cleared() == Game.LAIR_LOCK and game.board.lair() != Game.NOWHERE:
		view.say(p, "ประตูถ้ำบอสเปิดแล้ว!" + (" -%d{helmet}" % game.fell if game.fell else ""), GOOD)
	elif game.board.nests_left() < nests:
		view.say(p, ("ผนึกแตกแล้ว! " if kind == CellData.Nest.SEAL else "ตีฐานแตกแล้ว! ") + _got(loot)
			+ (" +1{helmet}" if kind == CellData.Nest.CURSED else "") + (" -%d{helmet}" % game.fell if game.fell else ""), GOOD)
	elif game.repelled:
		view.say(p, "ตีไม่แตก! ถอยกลับ" + (" -%d{helmet}" % game.fell if game.fell else ""), BAD)
	elif was_raid:
		view.say(p, "ไม่มีฐานศัตรูที่นี่ เสียเสบียงเปล่า", BAD)
	elif was_explore and game.board.at(p).nest and not game.hurt:
		view.say(p, "เจอศัตรู! แต่ย่องหนีทัน", GOOD)
	elif was_explore and game.board.at(p).nest:
		view.say(p, ("โดนโจรขโมย! -1{helmet} " if game.stolen else "เจอศัตรู! -1{helmet} ") + Game.icons(game.stolen, "-"), BAD)
	elif was_explore and game.board.at(p).terrain == CellData.Terrain.HILL:
		view.say(p, "เจอหีบ! " + _got(game.chest()), GOOD)
	elif was_explore and game.found:
		view.say(p, "เจอคนหลงทาง! +%d{helmet}" % game.found.soldiers if game.found.has("soldiers") else "เจอของ! " + _got(game.found.gain), GOOD)
	elif was_explore:
		view.say(p, Game.icons(game.open_cost(game.board.at(p).terrain), "-"), GOOD)
	else:
		view.say(p, _yield_text(game.board.at(p).building, game.board.at(p).rich), GOOD)
	if game.event:
		_meet(BoardView.MARCH + 0.5 if marched else 0.0)
		return
	if game.over():
		_finish()
	_refresh()

## เจอเหตุการณ์หลังเปิดช่อง
func _meet(delay := 0.0) -> void:
	busy = true
	_refresh()
	Sound.play("chime")
	var now := run
	await get_tree().create_timer(0.7 + delay).timeout
	if now != run:
		return
	menu.meet(game.event, func(choice: Dictionary):
		busy = false
		var nest := game.choose(choice)
		if nest.x >= 0:
			focus = _center_of(nest)
			_place_board()
		if choice:
			view.say(nest if nest.x >= 0 else game.board.camp, Game.choice_text(choice) + (" คลังเต็ม!" if game.spilled else ""), GOOD)
		_refresh())

## ของที่เข้าคลังจริง และบอกถ้าล้น
func _got(all: Vector3i) -> String:
	return Game.icons(all - game.spilled, "+") + (" คลังเต็ม!" if game.spilled else "")

func _fight_boss(party: Vector2i) -> void:
	if busy:
		return
	if not game.slay(party):
		menu.close()
		view.say(game.board.camp, game.message, BAD)
		return
	mode = Mode.EXPLORE
	busy = true
	_refresh()
	Sound.play("roar")
	menu.boss_fight(func():
		busy = false
		if game.board.won:
			menu.victory()
		elif game.over():
			menu.finished()
		else:
			menu.close()
		_refresh())

func _light(p: Vector2i) -> void:
	if game.use_lantern(p):
		view.say(p, "{lantern}", GOOD)
		Sound.play("chime")
		_taught()
		mode = Mode.EXPLORE
	else:
		view.say(p, game.message, BAD)
	_refresh()

func _shake() -> void:
	flash.modulate.a = 0.55
	create_tween().tween_property(flash, "modulate:a", 0.0, 0.7)
	_fit_board()
	var home := view.position
	var shake := create_tween()
	for i in 7:
		shake.tween_property(view, "position", home + Vector2(randf_range(-8, 8), randf_range(-6, 6)), 0.05)
	shake.tween_callback(_fit_board)

## ขึ้นหน้าสรุปวัน
func _day_over() -> void:
	mode = Mode.EXPLORE
	_refresh()
	spotlight.hide()   # ไม่ให้ซ้อนหน้าสรุปวัน เริ่มวันใหม่แล้วกลับมาเอง
	_keep()
	if game.over():
		menu.in_run = false
	if game.report.raid > 0:
		Sound.play("horn")
		menu.raid_night(guide.night_line())
	elif game.over():
		menu.finished()
	else:
		if game.report.burned:
			Sound.play("roar")
		menu.day_end(guide.night_line())

## เว้นจังหวะให้เห็นกระดานก่อนขึ้นหน้าจบรอบ
func _finish() -> void:
	menu.in_run = false
	var now := run
	await get_tree().create_timer(1.6).timeout
	if now == run and not menu.visible:
		menu.finished()

func _on_flag(p: Vector2i) -> void:
	if busy or game.over() or game.board.at(p).opened:
		return
	if guide.teaching():
		return
	game.board.toggle_flag(p)
	if game.board.at(p).scouted:
		view.say(p, "รู้อยู่แล้วว่า" + ("มีฐานศัตรู" if game.board.at(p).nest else "ปลอดภัย"), UiKit.CREAM)
	else:
		view.say(p, "{pennant}" if game.board.at(p).flagged else "เอาธงออก", UiKit.CREAM)
	_refresh()

## บอกล่วงหน้าว่าแตะช่องนี้แล้วจะเกิดอะไร
func _update_hint() -> void:
	view.hint = ""
	view.plan.clear()
	info.hide()
	if game.board.cells.is_empty() or not game.board.inside(view.hover) or view.hover == game.board.camp:
		return
	var c := game.board.at(view.hover)
	if _explains(view.hover) and not c.damaged and mode != Mode.LANTERN:
		_explain(view.hover)
	elif view.hover == game.board.lair():
		view.hint = "แตะดูบอส"
	elif mode == Mode.EXPLORE and not c.opened:
		view.hint = ("{goblin} กด {swords}" if game.can_raid(view.hover) else "{goblin} ยังเดินไปไม่ถึง") if c.scouted and c.nest else "มีธงอยู่" if c.flagged else Game.icons(game.open_cost(c.terrain), "-")
	elif mode == Mode.FLAG and not c.opened:
		view.hint = "เอาธงออก" if c.flagged else "{pennant}"
	elif mode == Mode.RAID and game.can_raid(view.hover):
		view.hint = "{swords} จัดทัพ"
	elif mode == Mode.RAID and not c.opened:
		view.hint = "ปลอดภัย" if c.scouted and not c.nest else "ยังเดินไปไม่ถึง"
	elif mode == Mode.LANTERN:
		view.hint = "{lantern}"
	elif BUILD_KIND.has(mode) and view.hover == asked:
		view.plan = game.footprint(asked, BUILD_KIND[mode])
		view.hint = "แตะซ้ำ " + _yield_text(BUILD_KIND[mode], c.number)
	elif c.damaged:
		view.hint = "แตะเพื่อซ่อม " + Game.icons(Game.REPAIR_COST, "-") + " -1{candle}"
	elif BUILD_KIND.has(mode) and game.can_build(view.hover, BUILD_KIND[mode]):
		view.plan = game.footprint(view.hover, BUILD_KIND[mode])
		view.hint = _yield_text(BUILD_KIND[mode], c.number)
	elif c.building != CellData.Building.NONE:
		view.hint = _yield_text(c.building, c.rich)
	elif c.opened and not game.board.warm(view.hover):
		view.hint = "{bonfire} ก่อไฟให้ละลาย"
	elif c.opened and c.number > 0:   # ระหว่างบทสอน
		view.hint = "%d{goblin} รอบช่องนี้" % c.number

## ช่องที่ชี้แล้วมีคำอธิบายตัวเลข
func _explains(p: Vector2i) -> bool:
	var c := game.board.at(p)
	return c.opened and c.number > 0 and game.board.warm(p) and not BUILD_KIND.has(mode) and not guide.teaching() and not busy and not game.over()

## กล่องแปลตัวเลข: มีใครกี่ฐาน ต้องใช้อะไร และได้ผลผลิตเท่าไร วางข้างช่องไม่ให้บังหมอกรอบ ๆ
func _explain(p: Vector2i) -> void:
	for old in info_rows.get_children():
		info_rows.remove_child(old)
		old.queue_free()
	var c := game.board.at(p)
	var good := Color("2f6b1f")
	var red := Color("b02a1a")
	UiKit.picture_row(info_rows, ["รอบช่องนี้มีศัตรู %d แห่ง" % c.number], 15)
	var kinds := game.board.kinds_near(p)
	if game.board.boss:   # ผนึกต้องหาเอง จึงนับรวมกับก็อบลิน
		kinds = kinds.map(func(k: int): return CellData.Nest.GOBLIN if k == CellData.Nest.SEAL else k)
	for kind in [CellData.Nest.GOBLIN, CellData.Nest.SKELETON, CellData.Nest.BANDIT, CellData.Nest.CURSED,
			CellData.Nest.WOLF, CellData.Nest.TROLL, CellData.Nest.WITCH, CellData.Nest.BOSS]:
		if not kinds.has(kind):
			continue
		var row := []
		var color := good
		match kind:
			CellData.Nest.GOBLIN:
				row = [["goblin", 28], "%s %d  ตีได้เลย" % ["ก็อบลินหรือผนึก" if game.board.boss else "ก็อบลิน", kinds.count(kind)]]
			CellData.Nest.SKELETON:
				row = [["skeleton", 28], "โครงกระดูก %d  %s" % [kinds.count(kind), "แพ้คนแคระ"], ["dwarf", 26]]
				color = good if game.dwarves else red
			CellData.Nest.BANDIT:
				row = [["bandit", 28], "โจร %d  ใช้ทหาร คนแคระตามไม่ทัน" % kinds.count(kind), ["soldier", 26]]
			CellData.Nest.CURSED:
				var ready := game.blessed(p)
				row = [["cursed", 28], "อัศวินต้องสาป %d  %s" % [kinds.count(kind), "อยู่ในเขตหอจอมเวทแล้ว" if ready else "ต้องมีหอจอมเวทใกล้ ๆ"], ["mage", 26]]
				color = good if ready else red
			CellData.Nest.WOLF:
				row = [["wolf", 28], "มนุษย์หมาป่า %d  ใช้ทหาร คนแคระตามไม่ทัน" % kinds.count(kind), ["soldier", 26]]
			CellData.Nest.TROLL:
				row = [["troll", 28], "โทรลล์ %d  แพ้คนแคระ" % kinds.count(kind), ["dwarf", 26]]
				color = good if game.dwarves else red
			CellData.Nest.WITCH:
				var fires := game.working(CellData.Building.BONFIRE)
				row = [["witch", 28], "แม่มดน้ำแข็ง %d  %s" % [kinds.count(kind), "กองไฟครบแล้ว" if fires >= Game.WITCH_FIRES else "แพ้กองไฟ %d/%d" % [fires, Game.WITCH_FIRES]], ["bonfire", 26]]
				color = good if fires >= Game.WITCH_FIRES else red
			CellData.Nest.BOSS:
				row = [["lair", 28], "ถ้ำบอส"]
				color = UiKit.INK
		UiKit.picture_row(info_rows, row, 14, color).alignment = BoxContainer.ALIGNMENT_BEGIN
	var gives := _yield_text(c.building, c.rich) if c.building != CellData.Building.NONE else "สร้าง%s %s" % [Shop.name_of(Game.BUILD_ON.find_key(c.terrain)), _yield_text(Game.BUILD_ON.find_key(c.terrain), c.number)]
	UiKit.picture_row(info_rows, UiKit.parts(gives, 20), 13, Color("7a5a34"))
	view.plan.assign(game.board.neighbors(p).filter(func(n: Vector2i): return not game.board.at(n).opened))
	info.show()
	info.reset_size()
	var middle := view.position + _center_of(p) * view.scale
	var away := BoardView.HALF_W * 2 * view.scale.x + 6
	var left := middle.x - away - info.size.x if middle.x > ui.size.x / 2 else middle.x + away
	info.position = Vector2(left, middle.y - info.size.y / 2).clamp(Vector2(4, 46), ui.size - info.size - Vector2(4, 4))

## เทียนเล็กมุมปุ่ม = กดใช้แล้วเสียแรง 1
func _bolt(b: Button) -> void:
	if b.get_child_count() > 0:
		(b.get_child(0) as Control).offset_right = -9   # เว้นมุมให้เทียน ไม่ทับรูปในปุ่ม
	var t := UiKit.picture_row(b, [["candle", 18]])
	t.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	t.position += Vector2(1, -2)

func _yield_text(kind: int, number: int) -> String:
	if kind == CellData.Building.BARRACKS:
		return "รับทหารเพิ่ม %d{helmet}" % Game.BARRACKS_BEDS
	if kind == CellData.Building.TOWER:
		return "กันศัตรูได้ 1{goblin}"
	if kind == CellData.Building.STOREHOUSE:
		return "เก็บเพิ่ม " + Game.icons(Game.HOUSE_STORE if game.stage >= 2 else Game.HOUSE_STORE * Vector3i(1, 1, 0), "+")
	if kind == CellData.Building.MAGE:
		return "ล้างคำสาปและกันหมอกรอบ ๆ %d ช่อง +1{lantern}" % Game.MAGE_RANGE
	if kind == CellData.Building.TRAP:
		return "จับโจรที่เดินผ่านได้ 1 ครั้ง"
	if kind == CellData.Building.BONFIRE:
		return "ละลายน้ำแข็งรอบ ๆ %d ช่อง" % Board.FIRE_WARMS
	return "%s ทุกวัน" % Game.icons(Game.output(kind, number), "+")

## ซื้อจากร้าน: ตึกต้องไปวางบนแมปก่อนถึงจ่าย คนมาทันที
func _on_bought(id: String) -> void:
	if Shop.GOODS[id].has("kind"):
		mode = BUILD_KIND.find_key(Shop.GOODS[id].kind)
		asked = Guide.NOWHERE
		UiKit.fill(holding_card, [[id, 48], Shop.GOODS[id].name])
		UiKit.fill(holding_price, ["ราคา "] + Shop.price(shop.cost(id)))
		shop.hide()
	elif game.hire() if id == Shop.SOLDIER else game.train_dwarf():
		Sound.play("coin")
		if guide.teaching():
			shop.hide()
	_taught()
	_refresh()

func _cancel_buy() -> void:
	mode = Mode.EXPLORE
	shop.open()
	_refresh()

## ผู้เล่นทำขั้นของบทสอนสำเร็จ
func _taught() -> void:
	if guide.teaching():
		guide.next()
		if not guide.teaching():
			Menu.save_setting("tutorial", "done", true)

func _skip_lesson() -> void:
	guide.stop()
	Menu.save_setting("tutorial", "done", true)
	_refresh()

func _show_lesson() -> void:
	spotlight.visible = guide.teaching() and not busy and not game.over()
	if not spotlight.visible:
		return
	if not menu.visible:   # หน้าสรุปวันเปิดอยู่ ปิดแล้วค่อยเล่า
		var scene := guide.scene_now()
		if scene:
			menu.interlude(scene)
	var lesson: Array = Guide.LESSON[guide.at]
	if guide.cell != Guide.NOWHERE:
		var s := get_viewport_rect().size
		if not Rect2(200, 100, s.x - 400, s.y - 200).encloses(_cell_rect(guide.cell)):
			focus = _center_of(guide.cell)
			_place_board()
	spotlight.point_at(_lesson_rect.bind(lesson[1]), lesson[2],
		"%d/%d" % [guide.at + 1, Guide.LESSON.size()], lesson[0] == "look")

func _lesson_rect(what: String) -> Rect2:
	match what:
		"camp":
			return _cell_rect(game.board.camp - Vector2i(1, 1)).merge(_cell_rect(game.board.camp + Vector2i(1, 1))).merge(
				_cell_rect(game.board.camp + Vector2i(1, -1))).merge(_cell_rect(game.board.camp + Vector2i(-1, 1)))
		"power":
			return day_label.get_parent().get_parent().get_global_rect()
		"store":
			return _box_of(food_label).get_global_rect().merge(_box_of(wood_label).get_global_rect())
		"shop":
			return shop_button.get_global_rect()
		"farm", "sawmill":
			return shop.cards[what].get_global_rect()
		"explore":
			return mode_buttons[Mode.EXPLORE].get_global_rect()
		"end":
			return end_button.get_global_rect()
		"raid":
			return mode_buttons[Mode.RAID].get_global_rect()
		"lantern":
			return mode_buttons[Mode.LANTERN].get_global_rect()
		"hire":
			return shop.cards[Shop.SOLDIER].get_global_rect()
		"raid_day":
			return danger.get_global_rect()
		"goal":
			return goal_panel.get_global_rect()
		"clue":
			return _cell_rect(guide.clue).merge(_cell_rect(guide.clue_nest))
	return _cell_rect(guide.cell)

func _cell_rect(p: Vector2i) -> Rect2:
	var top := view.top_of(p)
	var from := view.to_global(top - Vector2(BoardView.HALF_W, 24))   # เผื่อธงที่สูงกว่าช่อง
	return Rect2(from, view.to_global(top + Vector2(BoardView.HALF_W, BoardView.HALF_H * 2)) - from)

## กล่องเตือนภัย บอกการโจมตีครั้งถัดไป 3 บรรทัด: จะโดนอะไรเมื่อไร, มอนกี่ตัว, ต้องทำอะไร
func _show_danger() -> void:
	for old in danger_rows.get_children():
		danger_rows.remove_child(old)
		old.queue_free()
	var next := game.next_attack()
	view.threats = next.cells
	var red := Color("b02a1a")
	var camp: bool = next.cells.is_empty()
	var what := "ศัตรูจะตีค่าย" if camp else "ศัตรูจะพังตึก"
	UiKit.picture_row(danger_rows, [("คืนนี้ %s!" % what) if next.nights == 0 else "อีก %d คืน %s" % [next.nights, what]], 15,
		red if next.nights == 0 else UiKit.INK)
	var story := []
	if camp:
		story = [[game.raider(), 28], "ศัตรู %d  " % next.monsters, ["soldier", 28], "ทหาร %d" % game.army()]
	else:
		for p in next.cells:
			var picture := [Shop.id_of(game.board.at(p).building), 32]
			if story.size() < 2 and not story.has(picture):
				story.append(picture)
		story.append_array([[game.raider(), 28], "ศัตรู %d" % next.monsters])
	UiKit.picture_row(danger_rows, story, 15)
	var short := game.raid_force() - game.army()
	var lost := game.raid_loss()
	if not camp:
		UiKit.picture_row(danger_rows, ["ตีฐานข้างตึกกรอบแดง"], 14, red)
	elif short <= 0:
		UiKit.picture_row(danger_rows, ["ต้านไหว แต่จะเสีย %d คน" % lost if lost else "ต้านไหว ไม่เสียใคร"], 14, Color("2f6b1f"))
	else:
		UiKit.picture_row(danger_rows, [("จ้างทหารเพิ่มอีก %d คน" if game.room() > 0 else "ขาด %d คน สร้างค่ายทหาร") % short], 14, red)
	UiKit.picture_row(danger_rows, ["แตะเพื่อดูเหตุผล"], 11, Color("7a5a34"))
	_place(danger, Rect2(8, 48, 212, 112))
	danger.visible = not game.over()

## แตะกล่องเตือนภัย เปิดหน้าบอกว่าเลขมาจากไหน
func _ask_danger(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not guide.teaching() and not busy:
		menu.why_danger()

func _look_at_danger() -> void:
	focus = _center_of(view.threats[0])
	_place_board()

func _when_full(axis: int) -> String:
	var days := game.days_to_full(axis)
	return "\nเต็มคลังแล้ว ที่ได้เพิ่มจะหาย" if days == 0 else "\nอีก %d คืนเต็มคลัง" % days if days > 0 else ""

func _show_store(l: Label, axis: int) -> void:
	var days := game.days_to_full(axis)
	var color := Color("ff8a5c") if days == 0 else Color("ffc861") if days == 1 else UiKit.CREAM
	_set_stock(l, str(game.stock[axis]) if "vault" in game.cards else "%d/%d" % [game.stock[axis], game.capacity()[axis]])
	var row := l.get_parent()
	row.get_child(2).visible = days in [1, 2, 3]
	row.get_child(3).visible = days in [0, 1, 2, 3]
	row.get_child(3).text = "เต็ม" if days == 0 else str(days)
	row.get_child(3).add_theme_font_size_override("font_size", 13)
	for i in [1, 3]:
		row.get_child(i).add_theme_color_override("font_color", color)

func _set_stock(l: Label, text: String) -> void:
	if l.text != text:
		l.text = text
		l.modulate = Color(1.0, 0.45, 0.1)
		create_tween().tween_property(l, "modulate", Color.WHITE, 0.6)

func _refresh() -> void:
	var board := game.board
	var got := game.income()
	view.target = guide.cell
	_show_store(food_label, 0)
	_show_store(wood_label, 1)
	_show_store(iron_label, 2)
	_box_of(food_label).tooltip_text = "อาหาร ได้วันละ %d ทหารกิน %d" % [got.x, game.upkeep()] + _when_full(0)
	_box_of(wood_label).tooltip_text = "ไม้ ได้วันละ %d" % got.y + _when_full(1)
	var town := game.stage >= 2
	_box_of(iron_label).tooltip_text = "เหล็ก ได้วันละ %d" % got.z + _when_full(2)
	_set_stock(dwarf_label, str(game.dwarves))
	_box_of(iron_label).visible = town
	for c in [dwarf_label, dwarf_label.get_parent().get_child(2)]:
		c.visible = game.dwarves > 0
	var placing := BUILD_KIND.has(mode)
	holding_panel.visible = placing
	view.holding = BUILD_KIND.get(mode, CellData.Building.NONE)
	for b in mode_buttons.values() + [shop_button, end_button]:
		b.visible = not placing
	shop_button.disabled = game.over()
	shop.refresh()
	dragon_button.visible = game.can_slay() and not placing
	if dragon_button.visible:
		UiKit.fill(dragon_button, [[Game.BOSSES[game.stage].picture, 36], ["swords", 26]])
	_bolt(dragon_button)
	trap_button.visible = not game.trail.is_empty() and not game.over() and not placing and not game.trail.any(
		func(p: Vector2i): return game.board.at(p).building == CellData.Building.TRAP)
	if trap_button.visible:
		UiKit.fill(trap_button, [["trap", 36]] + Shop.price(shop.cost("trap")))
		_bolt(trap_button)
		trap_button.disabled = shop.cost("trap").y > game.stock.y or game.points == 0
		UiKit.set_gold(trap_button, game.days_to_thief() <= 1)
	view.trail = game.trail if not game.over() else []
	view.trail_text = "คืนนี้โจรมาขโมยของ!" if game.days_to_thief() == 0 else "อีก %d วันโจรมาขโมยของ" % game.days_to_thief()
	view.creep = game.creep.filter(func(p: Vector2i): return not game.blessed(p)) if not game.over() else []
	view.creep_text = "คืนนี้หมอกกลืน!" if game.days_to_creep() == 0 else "หมอกกลืนอีก %d วัน" % game.days_to_creep()
	view.fire = game.fire_at if not game.over() else Vector2i(-1, -1)
	view.fire_text = "คืนนี้พ่นไฟ!" if game.days_to_fire() == 0 else "พ่นไฟอีก %d วัน" % game.days_to_fire()
	goal_panel.get_parent().add_theme_constant_override("separation", 3 if town else 10)
	progress.visible = not town   # ที่บนแถบไม่พอสำหรับหลอดกับเหล็ก
	_set_stock(soldier_label, str(game.soldiers))
	full_label.visible = town   # ด่านแรกไม่จำกัดคน
	full_label.text = " เต็ม %d" % game.beds()
	full_label.add_theme_color_override("font_color", Color("ff9a6a") if game.room() == 0 else Color("cdb48c"))
	_show_danger()
	for i in points.size():
		points[i].visible = i < game.daily()
		points[i].modulate = Color.WHITE if i < game.points else Color(0.3, 0.25, 0.22, 0.7)
	view.modulate = Color(1.0, 0.72, 0.68) if game.days_to_raid() == 0 and not game.over() else Color.WHITE   # คืนบุก แมปแดงเตือน
	day_label.text = "วันที่ %d" % game.day
	progress.max_value = Board.NEST_COUNT
	progress.value = game.cleared()
	title.text = "ฐาน %d/%d" % [progress.value, progress.max_value]
	goal_panel.tooltip_text = "ตีฐานศัตรูให้หมดคือชนะ"
	view.boss_text = ""
	if board.lair() != Game.NOWHERE:
		# พลังบอสดูได้ในหน้าบอสเท่านั้น ผู้เล่นจึงต้องไปดูและคิดเอง
		progress.max_value = Game.LAIR_LOCK
		progress.value = game.cleared()
		title.text = "ล้มบอส"
		goal_panel.tooltip_text = "ล้มบอสคือชนะ แตะถ้ำเพื่อดูพลังของมัน"
		view.boss_text = "แตะดูบอส"
		if game.lair_locks() > 0:
			title.text = "ฐาน %d/%d" % [game.cleared(), Game.LAIR_LOCK]
			goal_panel.tooltip_text = "ตีฐานศัตรูให้แตก %d แห่ง ประตูถ้ำบอสจึงเปิด" % Game.LAIR_LOCK
			view.boss_text = "ประตูปิด"
	if board.boss:
		var seals := board.seals().size()
		title.text = "ผนึก %d/%d" % [Game.SEALS - seals, Game.SEALS] if seals else "ล้มมังกร"
		goal_panel.tooltip_text = "ทำลายผนึก 3 ชิ้น แล้วสู้มังกร คนที่ไปตีกับหอ ลดพลังมันได้อย่างละ %d" % Game.MIGHT
	if board.lost:
		speech.text = "ทหารหมดแล้ว ค่ายต้านไม่ไหว"
	elif board.won:
		speech.text = "%sล้มแล้ว เราทำได้!" % Game.BOSSES[game.stage].name if Game.BOSSES.has(game.stage) else "ตีฐานศัตรูแตกครบแล้ว เราทำได้!"
	else:
		speech.text = Guide.AGAIN if placing and asked != Guide.NOWHERE else guide.speech(BUILD_KIND.get(mode, CellData.Building.NONE), mode == Mode.FLAG, mode == Mode.RAID, mode == Mode.LANTERN)
	for c in advice:
		c.visible = not guide.teaching()
	UiKit.fill(mode_buttons[Mode.EXPLORE], [["boot", 32]])
	UiKit.fill(mode_buttons[Mode.FLAG], [["pennant", 32]])
	UiKit.fill(mode_buttons[Mode.RAID], [["bread", 16], str(game.raid_cost(Vector2i(1, 0)).x), ["swords", 22]])
	mode_buttons[Mode.RAID].tooltip_text = "ตีฐาน ใช้อาหารคนละ %d" % game.raid_cost(Vector2i(1, 0)).x
	UiKit.fill(mode_buttons[Mode.LANTERN], [["lantern", 30], str(game.lanterns)])
	for m in [Mode.EXPLORE, Mode.RAID]:
		_bolt(mode_buttons[m])
	for m in mode_buttons:
		UiKit.set_gold(mode_buttons[m], m == mode)
	scavenge_button.visible = game.can_scavenge() and not placing
	end_button.disabled = game.over()
	UiKit.set_gold(end_button, game.points == 0)
	view.highlight.clear()
	view.warn.clear()
	for p in board.land:
		if board.at(p).scouted and game.will_sally(p):
			view.warn.append(p)
		if (BUILD_KIND.has(mode) and game.can_build(p, BUILD_KIND[mode]) and (mode != Mode.TRAP or p in game.trail or game.trail.is_empty())) or (mode == Mode.RAID and board.at(p).flagged and game.can_raid(p)):
			view.highlight.append(p)
	_update_hint()
	_show_lesson()
	_keep()
