class_name Battle
extends Control
## ฉากวันบุกเต็มจอ: ศัตรูวิ่งออกจากความมืด ทหารวิ่งเข้าปะทะ แลกดาบกันเป็นคู่ทั่วสนาม
## ทุกอย่างคิดจากเวลา clock ล้วน ๆ กดข้ามจึงแค่เลื่อนเวลา กล้องคือ position กับ scale ของโหนดนี้

signal finished

# สนามรบของแต่ละด่าน: ภาพฉาก, เส้นหลังสุดที่ยืนได้ (ส่วนของความสูงภาพ), สีที่ฉากย้อมตัวละคร
const FIELDS := {
	1: ["camp", 0.785, Color(0.86, 0.86, 1.0)], 2: ["city", 0.785, Color(1.0, 0.88, 0.86)],
	3: ["village", 0.77, Color(1.0, 0.92, 0.84)], 4: ["castle", 0.75, Color(0.84, 0.82, 1.0)],
	5: ["lair", 0.78, Color(1.0, 0.88, 0.82)], 6: ["ice", 0.78, Color(0.86, 0.94, 1.0)],
}
const SIZES := {"dwarf": 0.88, "goblin": 0.9, "wolf": 1.05, "troll": 1.3}   # สูงเทียบกับทหาร
const FIGHTER := 98.0      # ความสูงทหารแถวกลาง
const DEEP := 52.0         # แถวหน้าสุดต่ำกว่าแถวหลังสุดเท่านี้
const MOST := 18           # วาดฝ่ายละไม่เกินเท่านี้
const CHARGE := 1.0        # ทหารเริ่มวิ่งสวนออกไป
const MEET := 1.9          # คู่แรกถึงตัวกัน
const SWING := 0.9         # ฟันหนึ่งครั้งตั้งแต่เงื้อจนคืนท่า
const FLY := 0.75          # กระเด็นนานเท่านี้
const AFTER := 1.3         # ค้างให้ดูผลหลังจบ

var stage := 1
var soldiers := 0
var monsters := 0
var dwarves := 0
var lost := 0
var foes: Array[String] = []
var clock := 0.0
var over := false
var sky: Texture2D   # ต้องเก็บไว้ ไม่งั้นรูปถูกทิ้งก่อนวาด
var struck := 0   # ฟันไปแล้วกี่ครั้ง ใช้เล่นเสียงดาบ

func _init(report: Dictionary, on_stage := 1) -> void:
	stage = on_stage
	soldiers = mini(report.soldiers, MOST)
	monsters = mini(report.raid, MOST)
	dwarves = mini(report.dwarves, soldiers)
	lost = mini(report.lost, soldiers)
	sky = load("res://assets/backgrounds/story_%s.jpg" % FIELDS[stage][0])
	for kind in Game.STAGES[stage].nests:
		if kind != CellData.Nest.BOSS and Menu.NAMES.has(kind):
			foes.append(Menu.NAMES[kind][0])
	if Game.STAGES[stage].nests.values().reduce(func(a: int, b: int): return a + b) < Board.NEST_COUNT:   # ที่เหลือเป็นก็อบลิน
		foes.push_front("goblin")
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(Motes.new(Story.AIR[FIELDS[stage][0]][0]))

func skip() -> void:
	clock = _length()

func _length() -> float:
	return _end(monsters - 1) + AFTER

func _process(delta: float) -> void:
	# จังหวะตัดสินเดินช้าลง
	clock += delta * (0.35 if absf(clock - _climax()) < 0.12 else 1.0)
	if _strikes() > struck:
		struck = _strikes()
		Sound.play("sword")
	if not over and clock >= _length():
		over = true
		finished.emit()
	_camera()
	queue_redraw()

func _climax() -> float:
	return _end(monsters - 1)

func _strikes() -> int:
	return maxi(0, floori((minf(clock, _climax()) - MEET) / 0.27))

## ค่าสุ่มคงที่ของตัวที่ i จะได้ยืนกระจายไม่เป็นแถว
static func _roll(i: int, salt: float) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

## ลึกแค่ไหนในสนาม 0 = หลังสุด 1 = หน้าสุด
func _lane(i: int) -> float:
	return fposmod(0.35 + i * 0.6180339, 1.0)

## คู่ที่ i รู้ผลเมื่อไร ทยอยจบไม่เกิน 4 วินาที
func _end(i: int) -> float:
	return MEET + 0.75 + maxi(0, i) * minf(0.42, 3.6 / maxi(1, monsters))

func _arrive(i: int) -> float:
	return MEET - 0.3 + 0.3 * _roll(i, 3.0)

func _meeting(i: int) -> float:
	return size.x * (0.30 + 0.42 * _roll(i, 1.0))

## เส้นหลังสุดของพื้นบนจอ
func _ground() -> float:
	return size.y - 112.0

func _camera() -> void:
	var fight := smoothstep(MEET - 0.4, MEET + 0.6, clock)
	var last := smoothstep(_climax() - 0.5, _climax(), clock) * (1.0 - smoothstep(_climax() + 0.5, _climax() + 1.1, clock))
	var look := size.x * (lerpf(0.60, 0.5, smoothstep(0.0, CHARGE, clock)))
	look = lerpf(look, _meeting(maxi(0, monsters - 1)), last)
	_aim(Vector2(look, _ground() - 20), 1.04 + 0.08 * fight + 0.16 * last, _jolt())

## มองที่จุดนี้ ไม่ให้เห็นขอบนอกฉาก
func _aim(at: Vector2, zoom: float, jolt: float) -> void:
	scale = Vector2.ONE * zoom
	var edge := size * (1.0 - zoom)
	# แถวหน้าสุดยืนเหนือแถบดำล่างเสมอ ไม่ว่ากล้องใกล้แค่ไหน
	position = Vector2(size.x * 0.5 - at.x * zoom, size.y - 54 - (_ground() + DEEP) * zoom).clamp(edge, Vector2.ZERO)
	position = (position + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * jolt).clamp(edge, Vector2.ZERO)

func _jolt() -> float:
	var most := 0.0
	for i in monsters:
		var since := clock - _end(i)
		if since > 0.0:
			most = maxf(most, 7.0 * (1.0 - since / 0.25))
	return most

func _draw() -> void:
	_backdrop()
	var cast := []   # [ความลึก, วาดอย่างไร] วาดหลังก่อนหน้า
	for i in soldiers:
		_add_soldier(cast, i)
	for i in monsters:
		_add_monster(cast, i)
	if monsters > soldiers and clock > _end(soldiers):   # ทะลวงเข้าค่ายได้ ไฟไหม้
		cast.append([-0.1, _blaze.bind(Vector2(size.x * 0.08, _ground() + 4), smoothstep(_end(soldiers), _climax() + 0.6, clock))])
	_play_cast(cast)
	for i in mini(monsters, soldiers):
		_clash(i)
	_flash(clock - _climax())

func _play_cast(cast: Array) -> void:
	cast.sort_custom(func(a: Array, b: Array): return a[0] < b[0])
	for c in cast:
		c[1].call()

## ภาพฉากเต็มจอ พื้นในภาพตรงกับเท้าตัวละครทุกสัดส่วนจอ แล้วมืดลงที่ขอบล่าง
func _backdrop() -> void:
	var field: Array = FIELDS[stage]
	var tall := maxf(size.x * 1.06 * 9 / 16, _ground() / field[1])
	tall = maxf(tall, (size.y - _ground()) / (1.0 - field[1]))
	var wide := tall * 16 / 9
	draw_texture_rect(sky, Rect2((size.x - wide) / 2, _ground() - tall * field[1], wide, tall), false)

func _add_soldier(cast: Array, i: int) -> void:
	var who := "dwarf" if i >= soldiers - dwarves else "soldier"
	var mine := i < monsters
	var pair := i if mine else i % maxi(1, monsters)   # คนที่ไม่มีคู่เข้าไปช่วยรุม
	var lane := _lane(pair) if mine else clampf(_lane(pair) + 0.16 * (1 if i % 2 else -1), 0.0, 1.0)
	var home := size.x * (0.05 + 0.20 * _roll(i, 2.0))
	var spot := _meeting(pair) - (34.0 if mine else 70.0 + 26 * _roll(i, 5.0))
	var set_off := CHARGE + 0.25 * _roll(i, 4.0)
	var go := smoothstep(set_off, _arrive(pair), clock)
	var how := {"walk": _pace(go), "pace": 1.7, "strike": _blow(pair, 0.0 if mine else 0.35)}
	if clock < set_off:   # ยกดาบร้องรับศึก
		how.talk = smoothstep(0.1, 0.5, clock)
	elif clock > _climax() + 0.35:
		how.talk = smoothstep(_climax() + 0.35, _climax() + 0.8, clock)
	how.hurt = _reel(pair, 0.5) if mine else 0.0
	var at := Vector2(lerpf(home, spot, go) - 10 * how.hurt, lane)
	var gone := clock - _end(pair) - 0.12
	if i < lost and gone > 0.0:
		_tumble(cast, who, at, gone, -1.0, i)
		return
	_unit(cast, who, at, how, i)

func _add_monster(cast: Array, i: int) -> void:
	var who := foes[i % foes.size()]
	var from := size.x * (1.08 + 0.4 * _roll(i, 6.0))
	var how := {"left": true, "pace": 1.8}
	if i < soldiers:
		var go := smoothstep(0.1 * _roll(i, 7.0), _arrive(i), clock)
		how.walk = _pace(go)
		how.strike = _blow(i, 0.5) if clock < _end(i) else 0.0
		how.hurt = _reel(i, 0.0)
		var at := Vector2(lerpf(from, _meeting(i) + 34, go) + 10 * how.hurt, _lane(i))
		if clock > _end(i):
			_tumble(cast, who, at, clock - _end(i), 1.0, i)
		else:
			_unit(cast, who, at, how, i)
		return
	# ไม่มีใครรับ วิ่งผ่านแนวรบไปถึงค่าย
	var go := smoothstep(0.6, _end(i), clock)
	how.walk = _pace(go)
	how.talk = smoothstep(0.96, 1.0, go)
	_unit(cast, who, Vector2(lerpf(from, size.x * (0.10 + 0.16 * _roll(i, 8.0)), go), _lane(i)), how, i)

## เดินเต็มก้าวระหว่างทาง ค่อย ๆ หยุดตอนถึง
func _pace(go: float) -> float:
	return smoothstep(0.0, 0.05, go) * smoothstep(1.0, 0.93, go)

## คู่ที่ i แลกดาบกัน ดาบสุดท้ายของทหารโดนตรงเวลา _end พอดี late = ฟันช้ากว่ากี่จังหวะ
func _blow(i: int, late: float) -> float:
	if i >= monsters or clock < _arrive(i) or clock > _end(i) + SWING * 0.45:
		return 0.0
	return fposmod((clock - _end(i)) / SWING + 0.55 - late, 1.0)

## เซเมื่ออีกฝ่ายฟันโดน
func _reel(i: int, late: float) -> float:
	var s := _blow(i, late)
	return 0.7 * sin(clampf((s - 0.55) / 0.3, 0.0, 1.0) * PI)

func _feet(at: Vector2) -> Vector2:
	return Vector2(at.x, _ground() + at.y * DEEP)

## ตัวละครหนึ่งตัว at = (ซ้ายขวา, ความลึก) อยู่หน้าตัวใหญ่กว่าอยู่หลัง วิ่งแล้วฝุ่นฟุ้ง
func _unit(cast: Array, who: String, at: Vector2, how: Dictionary, beat: int, color := Color.WHITE, lift := 0.0) -> void:
	cast.append([at.y, func():
		var feet := _feet(at)
		if how.get("walk", 0.0) > 0.3:
			_dust(feet, 1.0 if how.get("left", false) else -1.0, beat)
		Puppet.paint(self, who, feet - Vector2(0, lift), FIGHTER * SIZES.get(who, 1.0) * (0.84 + 0.32 * at.y), clock + beat * 0.37, how, color * FIELDS[stage][2])])

## โดนฟันกระเด็นหมุนตกพื้นแล้วจาง way = ปลิวไปทางไหน
func _tumble(cast: Array, who: String, at: Vector2, since: float, way: float, beat: int) -> void:
	var k := clampf(since / FLY, 0.0, 1.0)
	var fade := 1.0 - smoothstep(FLY + 0.25, FLY + 0.8, since)
	if fade <= 0.0:
		return
	var how := {"left": way > 0.0, "hurt": 1.0, "turn": -1.5 * smoothstep(0.0, 1.0, k), "shadow": false}
	_unit(cast, who, at + Vector2(way * 92 * (1.0 - (1.0 - k) * (1.0 - k)), 0), how, beat, Color(1, 1 - 0.35 * k, 1 - 0.35 * k, fade), 58.0 * sin(k * PI))

func _dust(feet: Vector2, way: float, beat: int) -> void:
	for n in 3:
		var t := fposmod(clock * 2.4 + n / 3.0 + beat * 0.29, 1.0)
		var big := 9.0 + 20.0 * t
		draw_texture_rect(Motes.soft(), Rect2(feet + Vector2(way * (8 + 34 * t), -8 * t) - Vector2(big, big * 0.7), Vector2(big, big * 0.7) * 2), false, Color(0.72, 0.64, 0.55, 0.30 * (1.0 - t)))

## ประกายตอนอาวุธกระทบกัน และแสงวาบใหญ่ตอนล้ม
func _clash(i: int) -> void:
	if clock < _arrive(i) or clock > _end(i) + 0.3:
		return
	var at := _feet(Vector2(_meeting(i), _lane(i))) - Vector2(0, 52)
	for late: float in [0.0, 0.5]:
		var since := (_blow(i, late) - 0.55) * SWING
		if since >= 0.0 and since < 0.22:
			_sparks(at + Vector2(12 if late == 0.0 else -12, 0), since / 0.22, 1.0, i)
	var end := (clock - _end(i)) / 0.3
	if end >= 0.0 and end < 1.0:
		_sparks(at, end, 2.0, i)

func _sparks(at: Vector2, t: float, big: float, seed_of: int) -> void:
	var glow := 34.0 * big * (1.0 - t * 0.5)
	draw_texture_rect(Motes.soft(), Rect2(at - Vector2(glow, glow), Vector2(glow, glow) * 2), false, Color(1.0, 0.86, 0.5, 0.85 * (1.0 - t)))
	for n in int(6 + 3 * big):
		var way := Vector2.from_angle(TAU * _roll(n, seed_of + 0.5))
		var far := (12 + 38 * _roll(n, seed_of + 1.5)) * big * sqrt(t)
		var drop := Vector2(0, 26 * t * t * big)
		draw_line(at + way * far * 0.6 + drop, at + way * far + drop, Color(1.0, 0.82, 0.38, 1.0 - t), 2.0 + big * (1.0 - t))

func _blaze(at: Vector2, k: float) -> void:
	for n in 3:
		var tall := (70.0 + 30 * n) * k * (1.0 + 0.08 * sin(clock * 13.0 + n * 2))
		draw_texture_rect(UiKit.icon("fire"), Rect2(at + Vector2(n * 34 - 50 - tall / 2, 8 * (n % 2) - tall), Vector2(tall, tall)), false)
	var glow := 200.0 * k * (1.0 + 0.06 * sin(clock * 9.0))
	draw_texture_rect(Motes.soft(), Rect2(at - Vector2(glow, glow), Vector2(glow, glow) * 2), false, Color(1.0, 0.55, 0.2, 0.35 * k))

## จอวาบขาวตอนดาบตัดสิน
func _flash(since: float) -> void:
	if since > 0.0 and since < 0.3:
		draw_rect(Rect2(-size, size * 3), Color(1.0, 0.96, 0.85, 0.55 * (1.0 - since / 0.3)))
