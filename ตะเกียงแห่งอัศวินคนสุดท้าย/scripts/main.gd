extends Node2D
## หน้าเล่น: ต่อกติกา (Board) เข้ากับภาพ (BoardView) และปุ่ม

var board := Board.new()
var view := BoardView.new()
var font: Font = preload("res://fonts/NotoSansThai.ttf")
var flag_mode := false
var title: Label
var info: Label
var seed_box: LineEdit
var flag_button: Button

func _ready() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/backgrounds/board.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.size = Vector2(844, 390)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	view.board = board
	view.font = font
	view.tapped.connect(_on_tapped)
	view.flag_requested.connect(_on_flag)
	add_child(view)

	var ui := CanvasLayer.new()
	add_child(ui)
	var theme := Theme.new()
	theme.default_font = font
	theme.default_font_size = 13

	var left := _panel(ui, theme, Rect2(8, 8, 170, 100))
	title = _label(left, 15)
	info = _label(left, 12)

	var seed_panel := _panel(ui, theme, Rect2(8, 298, 170, 84))
	var seed_label := _label(seed_panel, 11)
	seed_label.text = "เลขกระดาน (Seed)"
	seed_box = LineEdit.new()
	seed_box.alignment = HORIZONTAL_ALIGNMENT_CENTER
	seed_box.text_submitted.connect(func(t: String): _start(t.to_int()))
	seed_panel.add_child(seed_box)

	flag_button = _button(ui, theme, "", Rect2(694, 244, 142, 42))
	flag_button.pressed.connect(func():
		flag_mode = not flag_mode
		_refresh())
	_button(ui, theme, "เล่นกระดานเดิม", Rect2(694, 292, 142, 42)).pressed.connect(
		func(): _start(seed_box.text.to_int()))
	_button(ui, theme, "กระดานใหม่", Rect2(694, 340, 142, 42)).pressed.connect(
		func(): _start(randi() % 100000))

	randomize()
	_start(randi() % 100000)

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
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, _box("gold", 4, 16))
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Color("2e1e10"))
	ui.add_child(b)
	b.set_deferred("size", rect.size)
	return b

func _start(new_seed: int) -> void:
	board.setup(new_seed)
	view.reveal.clear()
	seed_box.text = str(new_seed)
	_refresh()

func _on_tapped(p: Vector2i) -> void:
	if flag_mode:
		_on_flag(p)
		return
	view.animate(board.open(p))
	_refresh()

func _on_flag(p: Vector2i) -> void:
	board.toggle_flag(p)
	_refresh()

func _refresh() -> void:
	if board.lost:
		title.text = "โดนรังมอนสเตอร์!"
		info.text = "กดปุ่มด้านขวาเพื่อลองใหม่"
	elif board.won:
		title.text = "ชนะแล้ว!"
		info.text = "เปิดพื้นที่ปลอดภัยครบ"
	else:
		title.text = "แตะช่องหมอก"
		info.text = "เหลือที่ปลอดภัย %d ช่อง\nรัง %d · ปักธง %d" % [board.safe_left(), Board.NEST_COUNT, board.flag_count()]
	flag_button.text = "โหมดปักธง: เปิด" if flag_mode else "โหมดปักธง: ปิด"
	view.queue_redraw()
