extends Node2D
## หน้าเล่น: ต่อกติกา (Game) เข้ากับภาพ (BoardView) และปุ่ม

enum Mode { EXPLORE, FLAG, FARM, SAWMILL }
const BUILD_KIND := {
	Mode.FARM: CellData.Building.FARM,
	Mode.SAWMILL: CellData.Building.SAWMILL,
}

var game := Game.new()
var view := BoardView.new()
var font: Font = preload("res://fonts/NotoSansThai.ttf")
var mode := Mode.EXPLORE
var title: Label
var info: Label
var food_label: Label
var wood_label: Label
var day_label: Label
var points_label: Label
var seed_box: LineEdit
var mode_buttons := {}
var scavenge_button: Button
var end_button: Button

func _ready() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/backgrounds/board.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.size = Vector2(844, 390)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	view.board = game.board
	view.font = font
	view.tapped.connect(_on_tapped)
	view.flag_requested.connect(_on_flag)
	add_child(view)

	var ui := CanvasLayer.new()
	add_child(ui)
	var theme := Theme.new()
	theme.default_font = font
	theme.default_font_size = 13

	_build_top_bar(ui, theme)

	var left := _panel(ui, theme, Rect2(8, 52, 170, 100))
	title = _label(left, 15)
	info = _label(left, 11)

	var seed_panel := _panel(ui, theme, Rect2(8, 254, 150, 84))
	_label(seed_panel, 11).text = "เลขกระดาน (Seed)"
	seed_box = LineEdit.new()
	seed_box.alignment = HORIZONTAL_ALIGNMENT_CENTER
	seed_box.text_submitted.connect(func(t: String): _start(t.to_int()))
	seed_panel.add_child(seed_box)
	_button(ui, theme, "เล่นซ้ำ", Rect2(8, 342, 73, 40)).pressed.connect(
		func(): _start(seed_box.text.to_int()))
	_button(ui, theme, "สุ่มใหม่", Rect2(85, 342, 73, 40)).pressed.connect(
		func(): _start(randi() % 100000))

	_mode_button(ui, theme, Mode.FARM, Rect2(694, 52, 142, 42))
	_mode_button(ui, theme, Mode.SAWMILL, Rect2(694, 98, 142, 42))
	_mode_button(ui, theme, Mode.EXPLORE, Rect2(694, 250, 69, 42))
	_mode_button(ui, theme, Mode.FLAG, Rect2(767, 250, 69, 42))
	scavenge_button = _button(ui, theme, "เก็บของป่า", Rect2(694, 296, 142, 42))
	scavenge_button.pressed.connect(func():
		game.scavenge()
		_refresh())
	end_button = _button(ui, theme, "จบวัน", Rect2(694, 342, 142, 42))
	end_button.pressed.connect(func():
		game.end_day()
		_refresh())

	randomize()
	_start(randi() % 100000)

func _build_top_bar(ui: CanvasLayer, theme: Theme) -> void:
	var p := PanelContainer.new()
	p.theme = theme
	p.position = Vector2(8, 4)
	p.size = Vector2(828, 40)
	p.add_theme_stylebox_override("panel", _box("bar", 8, 16))
	ui.add_child(p)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 36)
	p.add_child(row)
	food_label = _resource(row, "bread")
	wood_label = _resource(row, "logs")
	points_label = _resource(row, "")
	day_label = _resource(row, "")

func _resource(row: HBoxContainer, icon: String) -> Label:
	var box := HBoxContainer.new()
	row.add_child(box)
	if icon != "":
		var t := TextureRect.new()
		t.texture = load("res://assets/icons/%s.png" % icon)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(24, 24)
		box.add_child(t)
	var l := _label(box, 13)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l

func _panel(ui: CanvasLayer, theme: Theme, rect: Rect2) -> VBoxContainer:
	var p := PanelContainer.new()
	p.theme = theme
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", _box("panel", 12, 24))
	ui.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	return v

func _label(parent: Control, size: int) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("2e1e10"))
	parent.add_child(l)
	return l

func _box(name: String, margin: int, slice: int) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://assets/ui/%s.png" % name)
	s.set_texture_margin_all(slice)
	s.set_content_margin_all(margin)
	return s

func _button(ui: CanvasLayer, theme: Theme, text: String, rect: Rect2) -> Button:
	var b := Button.new()
	b.theme = theme
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, _box("gold", 4, 16))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(c, Color("2e1e10"))
	ui.add_child(b)
	b.set_deferred("size", rect.size)
	return b

func _mode_button(ui: CanvasLayer, theme: Theme, m: Mode, rect: Rect2) -> void:
	var b := _button(ui, theme, "", rect)
	b.add_theme_font_size_override("font_size", 12)
	b.pressed.connect(func():
		mode = m
		_refresh())
	mode_buttons[m] = b

func _start(new_seed: int) -> void:
	game.start(new_seed)
	mode = Mode.EXPLORE
	view.reveal.clear()
	seed_box.text = str(new_seed)
	_refresh()

func _on_tapped(p: Vector2i) -> void:
	match mode:
		Mode.FLAG:
			game.board.toggle_flag(p)
		Mode.EXPLORE:
			view.animate(game.explore(p))
		_:
			if game.build(p, BUILD_KIND[mode]):
				mode = Mode.EXPLORE
	_refresh()

func _on_flag(p: Vector2i) -> void:
	game.board.toggle_flag(p)
	_refresh()

func _refresh() -> void:
	var board := game.board
	var got := game.income()
	food_label.text = "อาหาร %d (+%d)" % [game.stock.x, got.x]
	wood_label.text = "ไม้ %d (+%d)" % [game.stock.y, got.y]
	points_label.text = "แต้มลงมือ %d/%d" % [game.points, Game.POINTS_PER_DAY]
	day_label.text = "วันที่ %d" % game.day
	if board.lost:
		title.text = "โดนรังมอนสเตอร์!"
		info.text = "กดเล่นซ้ำหรือสุ่มใหม่เพื่อลองอีกครั้ง"
	elif board.won:
		title.text = "ชนะแล้ว!"
		info.text = "เปิดพื้นที่ปลอดภัยครบใน %d วัน" % game.day
	else:
		title.text = "เหลือ %d ช่อง · ธง %d/%d" % [board.safe_left(), board.flag_count(), Board.NEST_COUNT]
		info.text = game.message
	mode_buttons[Mode.EXPLORE].text = "สำรวจ"
	mode_buttons[Mode.FLAG].text = "ปักธง"
	mode_buttons[Mode.FARM].text = "ฟาร์ม · " + Game.cost_text(game.build_cost(CellData.Building.FARM))
	mode_buttons[Mode.SAWMILL].text = "โรงเลื่อย · " + Game.cost_text(game.build_cost(CellData.Building.SAWMILL))
	for m in mode_buttons:
		for state in ["normal", "hover", "pressed"]:
			mode_buttons[m].add_theme_stylebox_override(state, _box("gold" if m == mode else "bar", 4, 16))
	scavenge_button.disabled = not game.can_scavenge()
	scavenge_button.modulate.a = 0.45 if scavenge_button.disabled else 1.0
	end_button.disabled = game.over()
	view.highlight.clear()
	if BUILD_KIND.has(mode):
		for y in Board.SIZE:
			for x in Board.SIZE:
				if game.can_build(Vector2i(x, y), BUILD_KIND[mode]):
					view.highlight.append(Vector2i(x, y))
	view.queue_redraw()
