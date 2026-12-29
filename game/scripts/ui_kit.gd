class_name UiKit
## หน้าตาปุ่ม กรอบ และตัวหนังสือที่ใช้ร่วมกันทุกหน้า

const INK := Color("1f1208")
const CREAM := Color("ffeccb")
const GOLD := Color("ffbe4a")

const TITLE_SIZE := 20   # ตั้งแต่ขนาดนี้ใช้ฟอนต์หัวเรื่อง

static func font() -> Font:
	return _with_fallback(preload("res://fonts/Pridi-SemiBold.ttf"))

static func title_font() -> Font:
	return _with_fallback(preload("res://fonts/Chonburi-Regular.ttf"))

## ตัวอักษรที่ฟอนต์ธีมไม่มี ใช้ Noto แทน
static func _with_fallback(base: Font) -> Font:
	var f := FontVariation.new()
	f.base_font = base
	f.fallbacks = [preload("res://fonts/NotoSansThai.ttf")]
	return f

static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 15
	for state in ["normal", "hover", "pressed", "disabled"]:
		t.set_stylebox(state, "Button", box("bar", 4, 16))
	t.set_stylebox("hover", "Button", box("bar", 4, 16, Color("ffe2a8")))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		t.set_color(c, "Button", INK)
	return t

static func box(name: String, margin: int, slice: int, tint := Color.WHITE) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://assets/ui/%s.png" % name)
	s.set_texture_margin_all(slice)
	s.set_content_margin_all(margin)
	s.modulate_color = tint
	return s

## ปุ่มสีทอง ใช้กับปุ่มหลักหรือปุ่มที่กำลังเลือก
static func set_gold(b: Button, on: bool) -> void:
	for state in ["normal", "hover", "pressed"]:
		if on:
			b.add_theme_stylebox_override(state, box("bar", 4, 16, GOLD))
		else:
			b.remove_theme_stylebox_override(state)

static func label(parent: Node, size: int, text := "", color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	if size >= TITLE_SIZE:
		l.add_theme_font_override("font", title_font())
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l

static func button(parent: Node, text: String, action: Callable, min_size := Vector2.ZERO) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(Sound.play.bind("tap"))
	b.pressed.connect(action)
	parent.add_child(b)
	return b

## แถบเลื่อน 0 ถึง 100 หัวเลื่อนเป็นตะเกียง ใหญ่พอให้นิ้วลาก
static func slider(parent: Node, value: float) -> HSlider:
	var s := HSlider.new()
	s.custom_minimum_size = Vector2(260, 46)
	s.step = 5
	s.value = value * 100
	s.focus_mode = Control.FOCUS_NONE
	for part in [["slider", Color("5a4230")], ["grabber_area", GOLD], ["grabber_area_highlight", GOLD]]:
		var track := StyleBoxFlat.new()
		track.bg_color = part[1]
		track.set_corner_radius_all(6)
		track.content_margin_top = 6
		track.content_margin_bottom = 6
		s.add_theme_stylebox_override(part[0], track)
	var knob := icon("lantern").get_image()
	knob.decompress()
	knob.resize(40, 40, Image.INTERPOLATE_LANCZOS)
	var grip := ImageTexture.create_from_image(knob)
	for n in ["grabber", "grabber_highlight", "grabber_disabled"]:
		s.add_theme_icon_override(n, grip)
	parent.add_child(s)
	return s

static func image(parent: Node, path: String, size: Vector2) -> TextureRect:
	var t := TextureRect.new()
	if path != "":
		t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = size
	parent.add_child(t)
	return t

const ICONS := {
	"farmer": "characters/farmer", "lumberjack": "characters/lumberjack", "guard": "characters/guard",
	"girl": "characters/girl", "refugee": "characters/refugee", "dwarf": "characters/dwarf", "bandit": "characters/bandit", "cursed": "characters/cursed",
	"farm": "buildings/farm", "sawmill": "buildings/mill", "mine": "buildings/mine", "barracks": "buildings/barracks", "tower": "buildings/tower", "mage": "buildings/mage", "storehouse": "buildings/storehouse", "dragon": "characters/dragon", "trees": "buildings/trees", "tent": "buildings/tent",
	"skeleton": "characters/skeleton", "goblin": "characters/goblin", "goblin_king": "characters/goblin_king", "goblin_king_attack": "characters/goblin_king_attack", "skeleton_general": "characters/skeleton_general", "skeleton_general_attack": "characters/skeleton_general_attack", "bandit_chief": "characters/bandit_chief", "bandit_chief_attack": "characters/bandit_chief_attack", "black_knight": "characters/black_knight", "black_knight_attack": "characters/black_knight_attack", "lair": "buildings/lair", "fire": "buildings/fire", "knight": "characters/knight",
	"soldier": "characters/soldier", "soldier_attack": "characters/soldier_attack", "goblin_attack": "characters/goblin_attack",
	"dwarf_attack": "characters/dwarf_attack", "dwarf_hit": "characters/dwarf_hit", "soldier_hit": "characters/soldier_hit", "goblin_hit": "characters/goblin_hit",
	"goblin_walk0": "characters/goblin_walk0", "goblin_walk1": "characters/goblin_walk1", "dragon_body": "characters/dragon_body", "dragon_wing": "characters/dragon_wing", "dragon_flame": "characters/dragon_flame",
	"girl_sad": "characters/girl_sad", "girl_shock": "characters/girl_shock", "girl_smile": "characters/girl_smile", "girl_firm": "characters/girl_firm",
	"knight_raise": "characters/knight_raise", "knight_bow": "characters/knight_bow", "refugee_fear": "characters/refugee_fear", "refugee_glad": "characters/refugee_glad",
	 "grass": "tiles/grass", "fog": "tiles/fog1",
}

# เก็บรูปไว้ ถ้าไม่เก็บ รูปที่ใช้แค่ใน _draw จะถูกทิ้งก่อนแสดงผลและขึ้นเป็นกล่องขาว
static var pictures := {}

static func icon(name: String) -> Texture2D:
	if not pictures.has(name):
		pictures[name] = load("res://assets/%s.png" % ICONS.get(name, "icons/" + name))
	return pictures[name]

## เรียงรูปกับข้อความในแถวเดียว: ["farm", 38] คือรูป, "2" คือข้อความ
static func picture_row(parent: Node, parts: Array, size := 16, color := INK) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	for part in parts:
		if part is Array:
			var t := TextureRect.new()
			t.texture = trimmed(part[0])
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			t.custom_minimum_size = Vector2(part[1], part[1])
			t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			t.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(t)
		else:
			label(row, size, part, color)
	return row

## รูปที่ตัดขอบว่างออก จะได้เต็มช่องและอยู่กลางปุ่ม
static func trimmed(name: String) -> Texture2D:
	var key := name + "#"
	if not pictures.has(key):
		var whole := icon(name)
		var cut := AtlasTexture.new()
		cut.atlas = whole
		cut.region = Rect2(whole.get_image().get_used_rect())
		pictures[key] = cut
	return pictures[key]

## แปลง "-2{bread}" เป็นรายการสำหรับ picture_row
static func parts(s: String, size: int) -> Array:
	var out := []
	for piece in s.split("{"):
		var pair := piece.split("}")
		if pair.size() == 2:
			out.append([pair[0], size])
			piece = pair[1]
		if piece != "":
			out.append(piece)
	return out

## เปลี่ยนหน้าปุ่มเป็นรูป
static func fill(b: Button, parts: Array, color := INK) -> void:
	for old in b.get_children():
		b.remove_child(old)
		old.queue_free()
	picture_row(b, parts, 16, color).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
