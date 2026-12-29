class_name Story
extends Control
## ฉากเล่าเรื่อง: ตัวละครเดินเข้าฉาก พูดพร้อมเสียงพากย์ ตัวหนังสือค่อย ๆ ขึ้น แตะที่ไหนก็ไปต่อ

signal finished
signal chosen(pick: int)   # เลือกทางแล้ว 0 = ใจดี 1 = เอาประโยชน์
signal alone   # ขอเล่นเอง ไม่เรียนต่อ

# รูป ชื่อ คำพูด (ขึ้นบรรทัดเอง เว็บตัดคำไทยไม่ได้) เสียงของบรรทัดที่ n คือ voice/<ชื่อฉาก>_<n>.wav
const TALES := {
	"t1": [
		["knight", "อัศวินเฝ้าตะเกียง", "แผ่นดินนี้เคยสว่างไสว\nมีเมืองหลวง มีผู้คน มีพระราชา"],
		["knight", "อัศวินเฝ้าตะเกียง", "แล้วคืนหนึ่ง มังกรเผาเมืองหลวง\nหมอกคำสาปไหลมากลืนทุกอย่าง"],
		["knight", "อัศวินเฝ้าตะเกียง", "เหล่าปีศาจตั้งฐานอยู่ในหมอกนั้น\nคนที่เดินเข้าไป ไม่เคยได้กลับมา"],
		["refugee", "ชาวบ้าน", "พวกเราหนีมาจนถึงกองไฟกองนี้\nมันคือแสงสุดท้ายที่เหลืออยู่"],
		["knight", "อัศวินเฝ้าตะเกียง", "และเจ้าคืออัศวินฝึกหัดคนสุดท้าย\nช่วยข้าเปิดหมอก แล้วล้มราชาก็อบลิน"],
		["refugee", "ชาวบ้าน", "พวกเราจะปลูกข้าว ตัดไม้ให้\nขอแค่อย่าให้ไฟกองนี้ดับ"],
	],
	"l1": [
		["refugee", "ชาวบ้าน", "เมื่อคืนมีเสียงคำรามใกล้ค่ายมาก\nในหมอกต้องมีฐานศัตรูซ่อนอยู่แน่"],
		["knight", "อัศวินเฝ้าตะเกียง", "หมอกหลอกตาเราได้ แต่ตัวเลขไม่หลอก\nมันคือรอยเท้าศัตรู ข้าจะสอนเจ้าอ่าน"],
	],
	"l2": [
		["refugee", "ชาวบ้าน", "ฐานมันแตกแล้ว! แสงไฟไปถึงตรงนั้น\nข้าเพิ่งเคยเห็นหมอกถอยเป็นครั้งแรก"],
		["knight", "อัศวินเฝ้าตะเกียง", "พวกที่เหลือจะกลับมาแก้แค้นแน่\nเราต้องมีไม้ ไว้สร้างและซ่อมค่าย"],
	],
	"l3": [
		["refugee", "ชาวบ้าน", "ถ้าพวกมันมาถึงกองไฟ...\nใครจะปกป้องพวกเราล่ะ"],
		["knight", "อัศวินเฝ้าตะเกียง", "เจ้ากับข้านี่แหละ มารวบรวมทหารกัน\nแต่ก่อนอื่น ส่องหาก่อนว่ามันอยู่ไหน"],
	],
	"t2": [
		["knight", "อัศวินเฝ้าตะเกียง", "เมืองแรกปลอดภัยแล้ว ทหารส่วนใหญ่\nอยู่เฝ้าที่นั่น มีสามคนมากับเรา"],
		["girl", "เด็กหญิง", "ข้าเห็นแสงไฟ เลยเดินตามมา\nขออยู่ด้วยได้ไหม"],
		["knight", "อัศวินเฝ้าตะเกียง", "เด็กคนเดียวกลางหมอก?\nแล้วตราที่เจ้าถือ... นั่นตราราชวงศ์"],
		["dwarf", "ช่างตีเหล็กคนแคระ", "มีไฟ มีคน ก็ต้องมีค้อน!\nหาเหล็กมา ข้าจะช่วยรบเอง"],
	],
	"t3": [
		["refugee", "ชาวบ้าน", "โจรยึดหมู่บ้านของเราไว้\nช่วยพวกเราด้วย!"],
		["girl", "เด็กหญิง", "ท่านอัศวิน ทำไมหมอก\nถึงไม่เคยทำร้ายข้าเลย"],
		["knight", "อัศวินเฝ้าตะเกียง", "ข้าก็สงสัยเหมือนกัน...\nอยู่ใกล้แสงตะเกียงไว้นะ"],
	],
	"t4": [
		["cursed", "อัศวินต้องสาป", "ข้าเคยเป็นองครักษ์ของพระราชา\nก่อนที่หมอกจะมา"],
		["cursed", "อัศวินต้องสาป", "เมื่อเจ้าหญิงสิ้นใจ พระราชาทำสัญญา\nกับมังกร แลกชีวิตนางคืนมา"],
		["girl", "เด็กหญิง", "เจ้าหญิงองค์นั้น...\nถือตราแบบเดียวกับข้าหรือเปล่า"],
	],
	"t5": [
		["girl", "เจ้าหญิง", "ข้าจำได้แล้ว\nหมอกนี้คือลมหายใจของข้าเอง"],
		["knight", "อัศวินเฝ้าตะเกียง", "ถ้ามังกรล้ม ชะตาของหมอก\nจะอยู่ในมือพวกเรา"],
		["girl", "เจ้าหญิง", "ไปกันเถอะ\nมีท่านอยู่ ข้าไม่กลัวแล้ว"],
	],
	# หลังล้มบอสแต่ละด่าน
	"w1": [
		["goblin_king", "ราชาก็อบลิน", "พอแล้ว! ข้ายอมแพ้\nข้าบุกพวกเจ้า เพราะข้าก็กลัวหมอก"],
		["refugee", "ชาวบ้าน", "มันเผานาเราไปทั้งทุ่ง\nท่านจะเอายังไงกับมันดี"],
	],
	"w1a": [
		["goblin_king", "ราชาก็อบลิน", "ข้าจะไม่ลืมบุญคุณนี้\nข้าจะสั่งพวกข้าให้บุกเจ้าน้อยลง"],
		["knight", "อัศวินเฝ้าตะเกียง", "หมอกถอยไปแล้ว แต่ข้างหน้ายังมืด\nพักให้พอ แล้วเราจะไปต่อ"],
	],
	"w1b": [
		["refugee", "ชาวบ้าน", "นี่มันข้าวของพวกเราทั้งนั้น!\nขนกลับไปให้หมดเลย"],
		["knight", "อัศวินเฝ้าตะเกียง", "ได้ของคืนมาแล้ว\nแต่ข้างหน้ายังมืด ไปต่อกันเถอะ"],
	],
	"w2": [
		["skeleton_general", "แม่ทัพโครงกระดูก", "ในที่สุด ก็มีคนล้มข้าได้\nทหารของข้าเหนื่อยมานานเหลือเกิน"],
		["girl", "เด็กหญิง", "เขาก้มหัวให้ข้า ทำไมกันนะ\nท่านอัศวิน เราช่วยเขาได้ไหม"],
	],
	"w2a": [
		["skeleton_general", "แม่ทัพโครงกระดูก", "ขอบคุณ... ฝ่าบาทน้อย\nวันใดต้องการข้า จงเรียกหา"],
		["girl", "เด็กหญิง", "ฝ่าบาทน้อย?\nเขาจำคนผิดหรือเปล่า"],
	],
	"w2b": [
		["dwarf", "ช่างตีเหล็กคนแคระ", "เหล็กโบราณชั้นดี!\nหลอมแล้วใช้ได้อีกนาน"],
		["girl", "เด็กหญิง", "แต่ก่อนล้มลง เขาเรียกข้าว่าฝ่าบาท\nข้าได้ยินจริง ๆ นะ"],
	],
	"w3": [
		["bandit_chief", "หัวหน้าโจร", "จะทำอะไรก็ทำ ข้าปล้นมานาน\nจนลืมไปแล้วว่าเคยเป็นชาวนา"],
		["refugee", "ชาวบ้าน", "เขาเคยเป็นเพื่อนบ้านข้า\nก่อนที่หมอกจะมา"],
	],
	"w3a": [
		["bandit_chief", "หัวหน้าโจร", "ข้าจะบอกทางลัดในป่าให้\nเดี๋ยว... ตรานั่น นางตายไปแล้วนี่"],
		["girl", "เด็กหญิง", "เขาหมายความว่ายังไง\nข้า... ตายไปแล้วหรือ"],
	],
	"w3b": [
		["bandit_chief", "หัวหน้าโจร", "เอาไปให้หมด แต่ระวังเด็กนั่น\nเจ้าของตรานั้น ตายไปหลายปีแล้ว"],
		["girl", "เด็กหญิง", "เขาโกหกใช่ไหม\nข้าก็ยังยืนอยู่ตรงนี้นี่นา"],
	],
	"w4": [
		["black_knight", "อัศวินดำ", "ข้าเฝ้าประตูนี้มาทุกคืน\nรอให้เจ้าหญิงตื่นขึ้นมา"],
		["girl", "เด็กหญิง", "ข้าอยู่นี่แล้ว...\nท่านจำข้าได้ไหม"],
	],
	"w4a": [
		["black_knight", "อัศวินดำ", "งั้นข้าก็วางดาบได้เสียที\nเอาน้ำมันตะเกียงของข้าไปเถิด"],
		["cursed", "อัศวินต้องสาป", "สัญญากับมังกรยังไม่จบ\nรังของมันอยู่หลังหมอกผืนสุดท้าย"],
	],
	"w4b": [
		["black_knight", "อัศวินดำ", "ดาบของข้ายังเป็นของท่าน\nข้าจะส่งคนที่เหลือไปกับท่าน"],
		["cursed", "อัศวินต้องสาป", "สัญญากับมังกรยังไม่จบ\nรังของมันอยู่หลังหมอกผืนสุดท้าย"],
	],
	"w5": [
		["dragon", "มังกร", "เจ้าหนูถือตะเกียง...\nเจ้าคิดว่าข้าเป็นคนสร้างหมอกหรือ"],
		["dragon", "มังกร", "ข้านอนขวางประตูน้ำแข็งมาพันปี\nไฟของข้าคือสิ่งเดียวที่มันกลัว"],
		["girl", "เจ้าหญิง", "ลมหนาวพัดออกมาจากหลังถ้ำ\nหมอก... ไหลมาจากตรงนั้นเอง"],
	],
	"w5a": [
		["dragon", "มังกร", "เอาไฟดวงสุดท้ายของข้าไป\nมันไล่ความหนาวได้ไกลกว่าไฟใด ๆ"],
		["knight", "อัศวินเฝ้าตะเกียง", "ข้านึกว่ามันเป็นศัตรูมาตลอด\nที่จริงมันก็เฝ้าไฟ เหมือนกับเรา"],
	],
	"w5b": [
		["dwarf", "ช่างตีเหล็กคนแคระ", "เกล็ดมังกร! โล่ดีกว่านี้ไม่มีอีกแล้ว\nแต่ถ้ำนี่หนาวขึ้นทุกทีเลยนะ"],
		["knight", "อัศวินเฝ้าตะเกียง", "ไม่มีมังกรขวางแล้ว ประตูกำลังเปิด\nเราต้องไปปิดมันด้วยมือเราเอง"],
	],
	"t6": [
		["knight", "อัศวินเฝ้าตะเกียง", "หลังรังมังกรยังมีอีกแผ่นดินหนึ่ง\nหนาวจนรอยเท้าศัตรูเป็นน้ำแข็ง"],
		["witch", "แม่มดน้ำแข็ง", "กลับไปซะ เจ้าพวกตัวอุ่น\nราชาของเรากำลังจะตื่น"],
		["dwarf", "ช่างตีเหล็กคนแคระ", "ก่อกองไฟสิ! น้ำแข็งละลายเมื่อไร\nเราก็อ่านรอยเท้าได้เหมือนเดิม"],
		["girl", "เจ้าหญิง", "เสียงหลังประตูนั้นเรียกชื่อข้า\nมันรู้จักข้ามานานแล้ว"],
	],
	"w6": [
		["frost_king", "ราชาน้ำแข็ง", "หมอกคือลมหายใจของข้า\nมังกรขโมยมันไปให้เด็กคนนั้น"],
		["knight", "อัศวินเฝ้าตะเกียง", "นางมีชีวิตอยู่ได้เพราะหมอกนี้\nแต่แผ่นดินก็มืดเพราะมันเหมือนกัน"],
	],
	"end": [
		["girl", "เจ้าหญิง", "ประตูปิดแล้ว...\nแต่ถ้าหมอกหายไป ข้าก็จะหายไปด้วย"],
		["girl", "เจ้าหญิง", "ท่านเลือกเถอะ\nข้าเชื่อใจท่าน"],
	],
	"free": [["girl", "เจ้าหญิง", "ขอบคุณนะ ท่านอัศวิน\nแสงเช้าอุ่นจัง"]],
	"keep": [["girl", "เจ้าหญิง", "งั้นตะเกียงดวงนี้\nข้าจะช่วยท่านเฝ้าเอง"]],
	"share": [
		["knight", "อัศวินเฝ้าตะเกียง", "หมอกหนักเกินไปสำหรับคนเดียว\nแต่ถ้าแบ่งกัน ทุกคนก็แบกไหว"],
		["girl", "เจ้าหญิง", "พวกเขามากันจริง ๆ ด้วย\nงั้นข้าจะอยู่... อยู่กับทุกคน"],
	],
	"dawn": [
		["knight", "อัศวินเฝ้าตะเกียง", "ตะเกียงดวงนี้จุดจากไฟมังกร\nมันเก็บหมอกไว้ข้างในได้"],
		["girl", "เจ้าหญิง", "ลมหายใจของข้า... อยู่ในตะเกียง\nข้ายังอยู่ และฟ้าก็สว่างแล้ว"],
		["knight", "อัศวินเฝ้าตะเกียง", "งั้นเรากลับบ้านกันเถอะ\nครั้งนี้ไม่ต้องมีใครเฝ้าไฟอีก"],
	],
}
# ทางเลือกท้ายฉากหลังล้มบอส ทางแรก = ไว้ชีวิต นับไปเปิดตอนจบ "แบ่งหมอก" การ์ดที่ได้อยู่ใน Game.SPOILS
const CHOICES := {
	"w1": ["ไว้ชีวิตมัน", "เอาคันไถคืนมา"],
	"w2": ["ให้เขาได้พัก", "เอาเกราะไปหลอม"],
	"w3": ["ให้เริ่มต้นใหม่", "ยึดของที่ปล้นมา"],
	"w4": ["บอกว่าหน้าที่จบแล้ว", "ขอให้สู้อีกครั้ง"],
	"w5": ["รับไฟดวงสุดท้ายไว้", "แล่เกล็ดมาทำโล่"],
}
const SPARE_NEED := 3   # ไว้ชีวิตบอสเท่านี้ ตอนจบ "แบ่งหมอก" จึงเปิด
# สีหน้าและท่าของบางบรรทัด (ฉาก_บรรทัด) บรรทัดที่ไม่มีในนี้ใช้รูปปกติของคนพูด
const FACES := {"t1_1": "knight_bow", "t1_3": "refugee_fear", "t1_4": "knight_raise", "l1_0": "refugee_fear", "l2_0": "refugee_glad", "l3_0": "refugee_fear",
	"t3_0": "refugee_fear", "t4_2": "girl_shock", "t5_0": "girl_sad", "t5_1": "knight_raise", "t5_2": "girl_firm", "t6_0": "knight_raise", "t6_3": "girl_shock", "w5_2": "girl_shock", "w5a_1": "knight_bow", "w6_1": "knight_bow",
	"w1a_1": "knight_raise", "w1b_0": "refugee_glad", "w2_1": "girl_sad", "w2b_1": "girl_firm", "w3a_1": "girl_shock", "w3b_1": "girl_sad", "w4_1": "girl_sad",
	"end_0": "girl_sad", "end_1": "girl_firm", "free_0": "girl_smile", "keep_0": "girl_smile", "share_0": "knight_raise", "share_1": "girl_smile",
	"dawn_0": "knight_raise", "dawn_1": "girl_smile"}
# ตะเกียงอยู่ตรงไหนของรูปอัศวิน
const LAMPS := {"knight": Vector2(0.24, 0.64), "knight_raise": Vector2(0.25, 0.57), "knight_bow": Vector2(0.28, 0.85)}
# ภาพฉากหลัง (w1a ใช้ของ w1) ทุกฉากต้องมี
const PLACES := {"t1": "city", "l1": "camp", "l2": "camp", "l3": "camp", "t2": "camp", "t3": "village", "t4": "castle", "t5": "lair", "w1": "camp", "w2": "camp", "w3": "village", "w4": "castle", "w5": "lair", "t6": "ice", "w6": "ice", "end": "ice", "free": "dawn", "keep": "camp", "share": "dawn", "dawn": "dawn"}
# ของลอยและเสียงบรรยากาศตามภาพฉากหลัง
const AIR := {"city": ["ember", "fire"], "camp": ["firefly", "wind"], "village": ["leaf", "wind"], "castle": ["wisp", "wind"], "lair": ["ember", "fire"], "ice": ["snow", "wind"], "dawn": ["light", "wind"]}
const FLOOR := 0.84            # เส้นที่ตัวละครยืน วัดจากบนลงล่างของภาพฉาก
const DRAGON := ["t1", "t5"]   # ฉากที่มีเงามังกรบินอยู่ข้างหลัง
const IN_LESSON := ["l1", "l2", "l3"]   # ฉากคั่นในบทสอน มีปุ่มให้เลิกเรียนได้
const LETTERS := 26.0          # ตัวหนังสือต่อวินาที
const TALL := 215.0

var scene := ""
var at := -1
var clock := 0.0
var shaking := 0.0   # จอสั่นอีกกี่วินาที
var look := 0.0      # กล้องหันไปทางไหน -1 ขวา ถึง 1 ซ้าย
var zoomed := 0.0    # กล้องเดินเข้าใกล้แล้วแค่ไหน
var typed := 0.0
var actor := Puppet.new()
var other := Puppet.new()   # คนที่พูดก่อนหน้า ยืนฟัง
var sky: TextureRect
var mists: Array[TextureRect] = []
var dragon: Dragon
var who: Label
var words: Label
var next_button: Button
var choices: VBoxContainer
var place := ""
var glow: TextureRect      # แสงตะเกียงของอัศวิน
var bolt := ColorRect.new()   # ฟ้าแลบในปราสาท
var next_bolt := 3.0

func _init(name_of_scene: String) -> void:
	scene = name_of_scene
	place = PLACES.get(scene, PLACES.get(scene.left(2)))

## ทางที่ผู้เล่นเคยเลือกหลังล้มบอสด่านนี้ -1 = ยังไม่เคย
static func verdict(stage: int) -> int:
	return Menu.setting("story", "w%d" % stage, -1)

## รูปของบอสที่เคยไว้ชีวิต
static func spared() -> Array:
	return range(1, Game.DRAGON_STAGE).filter(func(n: int): return verdict(n) == 0).map(func(n: int): return Game.BOSSES[n].picture)

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	clip_contents = true
	var dark := ColorRect.new()
	dark.color = Color("0b0a10")
	dark.mouse_filter = MOUSE_FILTER_IGNORE
	dark.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dark)
	sky = UiKit.image(self, "res://assets/backgrounds/story_%s.jpg" % place, Vector2.ZERO)
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	sky.mouse_filter = MOUSE_FILTER_IGNORE
	if scene in DRAGON:
		dragon = Dragon.new()
		dragon.size = Vector2(300, 300)
		dragon.modulate = Color(0.12, 0.05, 0.1, 0.8)
		add_child(dragon)
	for i in 2:
		mists.append(_layer("res://assets/backgrounds/fog.png", Color(1, 1, 1, 0.22)))
	glow = UiKit.image(self, "", Vector2.ZERO)
	glow.texture = Motes.soft()
	glow.modulate = Color("ffb04a")
	glow.mouse_filter = MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = add
	for a: Puppet in [other, actor]:
		a.size = Vector2(TALL, TALL)
		add_child(a)
	add_child(Motes.new(AIR[place][0]))
	Sound.around(AIR[place][1])
	bolt.color = Color(0.8, 0.75, 1.0, 0.0)
	bolt.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bolt)
	bolt.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.box("window", 26, 28))
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(frame)
	frame.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	frame.offset_left = 70
	frame.offset_right = -70
	frame.offset_top = -148
	frame.offset_bottom = -6
	frame.grow_vertical = GROW_DIRECTION_BEGIN
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	frame.add_child(row)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	text.mouse_filter = MOUSE_FILTER_IGNORE
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	who = UiKit.label(text, 18, "", Color("b02a1a"))
	words = UiKit.label(text, 19)
	choices = VBoxContainer.new()
	choices.alignment = BoxContainer.ALIGNMENT_CENTER
	choices.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(choices)
	next_button = UiKit.button(choices, "ต่อไป", advance, Vector2(130, 46))
	UiKit.set_gold(next_button, true)
	if scene in IN_LESSON:
		UiKit.button(choices, "ขอเล่นเอง", alone.emit, Vector2(130, 40))
	var leave := UiKit.button(self, "ข้ามเรื่อง", _leave, Vector2(130, 42))
	leave.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	leave.offset_left = -142
	leave.offset_right = -12
	leave.offset_top = 10
	leave.offset_bottom = 52
	if scene.begins_with("t"):   # t1 ถึง t6
		_title(int(scene.substr(1)))
	_say(0)

## ชื่อด่านลอยขึ้นกลางฟ้าแล้วจางไป ไม่ขวางการแตะ
func _title(stage: int) -> void:
	var sign := VBoxContainer.new()
	sign.mouse_filter = MOUSE_FILTER_IGNORE
	sign.add_theme_constant_override("separation", -4)
	add_child(sign)
	sign.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	sign.offset_top = 14
	for line: Array in [["ด่าน %d" % stage, 18, Color("ffeccb")], [Game.STAGES[stage].name, 38, UiKit.GOLD]]:
		var l := UiKit.label(sign, line[1], line[0], line[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", UiKit.title_font())
		l.add_theme_constant_override("outline_size", 10)
		l.add_theme_color_override("font_outline_color", Color("1c0f08"))
	sign.modulate.a = 0.0
	var t := sign.create_tween()
	t.tween_property(sign, "modulate:a", 1.0, 0.7)
	t.tween_interval(2.2)
	t.tween_property(sign, "modulate:a", 0.0, 0.9)
	t.tween_callback(sign.queue_free)

func _layer(path: String, color: Color) -> TextureRect:
	var t := UiKit.image(self, path, Vector2.ZERO)
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	t.mouse_filter = MOUSE_FILTER_IGNORE
	t.modulate = color
	return t

## ข้ามเรื่อง แต่ทางเลือกข้ามไม่ได้
func _leave() -> void:
	if not CHOICES.has(scene):
		finished.emit()
		return
	_say(TALES[scene].size() - 1)
	advance()

## บรรทัดสุดท้ายขึ้นครบแล้ว เปลี่ยนปุ่มต่อไปเป็นสองทางเลือก
func _ask() -> void:
	if choices.get_child_count() > 1:
		return
	next_button.hide()
	for i in 2:
		var card: Dictionary = Game.CARDS[Game.SPOILS[int(scene.substr(1)) + 1][i]]
		var b := UiKit.button(choices, "", chosen.emit.bind(i), Vector2(290, 78))
		b.tooltip_text = card.name
		UiKit.picture_row(b, [[card.picture, 48], CHOICES[scene][i] + "\n" + card.text.replace("\n", " ")], 13).set_anchors_and_offsets_preset(PRESET_FULL_RECT)

## แตะครั้งแรกให้ตัวหนังสือขึ้นครบ แตะอีกครั้งไปบรรทัดถัดไป
func advance() -> void:
	if words.visible_characters >= 0:   # ยังขึ้นไม่ครบ
		typed = INF
		words.visible_characters = -1
		return
	if CHOICES.has(scene) and at == TALES[scene].size() - 1:
		_ask()
		return
	_say(at + 1)

func _say(n: int) -> void:
	var lines: Array = TALES[scene]
	if n >= lines.size():
		finished.emit()
		return
	var changed: bool = n == 0 or lines[n][0] != lines[n - 1][0]
	if changed and n > 0:
		other.puppet = actor.puppet
		other.clock = actor.clock
	at = n
	actor.puppet = FACES.get("%s_%d" % [scene, n], lines[n][0])
	if changed:
		clock = 0.0
	who.text = lines[n][1]
	words.text = lines[n][2]
	words.visible_characters = 0
	typed = 0.0
	Sound.speak("%s_%d" % [scene, n])
	if scene in DRAGON and "มังกร" in lines[n][2]:
		Sound.play("roar")
		shaking = 0.8

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()

func _process(delta: float) -> void:
	clock += delta
	typed += delta * LETTERS
	words.visible_characters = -1 if typed >= words.text.length() else int(typed)
	if words.visible_characters < 0 and CHOICES.has(scene) and at == TALES[scene].size() - 1:
		_ask()
	if place == "castle":
		next_bolt -= delta
		bolt.color.a = maxf(0.0, bolt.color.a - delta * 0.7)
		if next_bolt < 0.0:
			next_bolt = randf_range(7.0, 12.0)
			bolt.color.a = 0.3
			Sound.play("thunder")
	var t := Time.get_ticks_msec() / 1000.0
	shaking = maxf(0.0, shaking - delta)
	var jolt := Vector2(randf_range(-9, 9), randf_range(-6, 6)) * shaking
	# ฟ้าค่อย ๆ ซูม หมอกลอยสวนกัน
	_camera(delta)
	sky.position += jolt
	for i in mists.size():
		mists[i].pivot_offset = size / 2
		mists[i].scale = Vector2.ONE * 1.35
		mists[i].position.x = (0.14 if i == 0 else -0.14) * size.x * sin(t * 0.3 + i)
	if dragon:
		dragon.position = Vector2(size.x * (0.5 + 0.22 * sin(t * 0.35)) - 150, -40 + 14 * sin(t * 1.7))
	# คนพูดสลับยืนซ้ายขวา คนฟังยืนมืดอีกฝั่ง
	var left := _side(at)
	var enter := 1.0 - pow(1.0 - clampf(clock / 0.45, 0.0, 1.0), 3)
	var ground := size.y - 144 - TALL
	actor.position = Vector2(_spot(left) + (-260 if left else 260) * (1.0 - enter), ground)
	actor.modulate.a = enter
	# เดินเข้ามา พูดก็ขยับมือ เงียบแล้วค่อย ๆ หยุด
	actor.walk = 1.0 - enter
	actor.talk = move_toward(actor.talk, 1.0 if words.visible_characters >= 0 else 0.0, delta * 3.0)
	other.walk = 0.0
	other.talk = move_toward(other.talk, 0.0, delta * 3.0)
	actor.left = not left
	other.left = left
	other.position = Vector2(_spot(not left), ground + 6)
	other.modulate = Color(0.42, 0.4, 0.55)
	for a: Puppet in [actor, other]:
		a.position += jolt
	# แสงตะเกียงวูบวาบตามเปลวไฟ อยู่ที่มือซ้ายของอัศวิน
	var knight: Puppet = null
	var lamp := Vector2.ZERO
	for a: Puppet in [other, actor]:
		if LAMPS.has(a.puppet):
			knight = a
			lamp = LAMPS[a.puppet] * TALL
	glow.visible = knight != null
	if knight:
		var wide := 230.0 + 14 * sin(t * 9.0) + 8 * sin(t * 23.0)
		glow.size = Vector2(wide, wide)
		glow.position = knight.position + lamp - glow.size / 2
		glow.modulate.a = (0.5 if knight == actor else 0.25) * knight.modulate.a

## กล้องค่อย ๆ หันไปหาคนพูด พื้นในภาพตรงกับเท้าตัวละครเสมอ ไม่ว่าจออัตราส่วนไหน
func _camera(delta: float) -> void:
	look = lerpf(look, 1.0 if _side(at) else -1.0, 1.0 - exp(-delta * 1.6))
	zoomed = minf(1.0, zoomed + delta / 14.0)
	var ground := size.y - 150
	var tall := maxf((size.x + 80) * 9 / 16, ground / FLOOR) * (1.02 + 0.08 * zoomed)
	sky.size = Vector2(tall * 16 / 9, tall)
	sky.position = Vector2((size.x - sky.size.x) / 2 + look * 22, ground - tall * FLOOR)

func _spot(left: bool) -> float:
	return size.x * (0.27 if left else 0.73) - TALL / 2

func _side(n: int) -> bool:
	var left := true
	for i in range(1, n + 1):
		if TALES[scene][i][0] != TALES[scene][i - 1][0]:
			left = not left
	return left
