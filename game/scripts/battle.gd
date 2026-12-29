class_name Battle
extends Control
## ฉากวันบุก: ทหาร 1 คนรับมอนสเตอร์ 1 ตัว ตัวที่ไม่มีใครรับจะฟันทหารล้ม

signal finished

const RUN := 1.3      # เวลาที่มอนสเตอร์วิ่งเข้ามา
const GAP := 0.4      # ห่างกันกี่วินาทีต่อคู่
const HIT := 0.3      # พุ่งเข้าหากันนานเท่านี้ก่อนฟัน
const FALL := 0.6
const FIGHTER := 78.0      # ความสูงตัว
const FOOT := 33.0         # เท้าต่ำกว่าจุดยืนเท่านี้
const SWING := 0.9         # ฟันหนึ่งครั้งตั้งแต่เงื้อจนคืนท่า

var soldiers := 0
var monsters := 0
var dwarves := 0
var lost := 0
var clock := 0.0
var over := false
var struck := 0   # ฟันไปแล้วกี่ครั้ง ใช้เล่นเสียงดาบ

func _init(report: Dictionary) -> void:
	soldiers = report.soldiers
	monsters = report.raid
	dwarves = report.dwarves
	lost = report.lost
	custom_minimum_size = Vector2(760, 206)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func skip() -> void:
	clock = _length()

func _length() -> float:
	return RUN + monsters * GAP + HIT + FALL

func _process(delta: float) -> void:
	clock += delta
	if _strikes() > struck:
		struck = _strikes()
		Sound.play("sword")
	if not over and clock >= _length():
		over = true
		finished.emit()
	queue_redraw()

func _strikes() -> int:
	return clampi(floori((clock - RUN - HIT) / GAP) + 1, 0, monsters)

func _strike(i: int) -> float:
	return RUN + i * GAP + HIT

func _soldier_home(i: int) -> Vector2:
	return Vector2(290 - (i / 4) * 58 - (i % 4) * 10, 66 + (i % 4) * 40)

func _monster_home(i: int) -> Vector2:
	return Vector2(480 + (i / 4) * 58 + (i % 4) * 10, 66 + (i % 4) * 40)

func _draw() -> void:
	var shake := Vector2.ZERO
	for i in monsters:
		var since := clock - _strike(i)
		if since > 0.0 and since < 0.18:
			shake = Vector2(randf_range(-5, 5), randf_range(-4, 4))
	draw_set_transform(shake)
	draw_texture_rect(UiKit.icon("tent"), Rect2(0, 56, 120, 120), false)
	if monsters > soldiers and clock > _strike(monsters - 1):
		draw_texture_rect(UiKit.icon("fire"), Rect2(46, 76 - 5 * sin(clock * 14.0), 92, 92 + 5 * sin(clock * 14.0)), false)
	# แถวหลังวาดก่อน
	for row in 4:
		for i in range(row, mini(soldiers, 20), 4):
			_draw_soldier(i, shake)
		for i in range(row, monsters, 4):
			_draw_monster(i, shake)
	draw_set_transform(shake)
	for i in monsters:
		var since := clock - _strike(i)
		if since >= 0.0 and since < 0.22:
			_slash(_meeting(i), since / 0.22)

## จุดที่คู่ที่ i ปะทะกัน
func _meeting(i: int) -> Vector2:
	if i < soldiers:
		return (_soldier_home(i) + _monster_home(i)) / 2
	return _soldier_home(i - soldiers) + Vector2(26, 0)

func _draw_soldier(i: int, shake: Vector2) -> void:
	var at := _soldier_home(i)
	if i < monsters:
		at = at.lerp(_meeting(i) - Vector2(24, 0), _lunge(i))
	var felled_by := soldiers + i if i < monsters - soldiers else mini(i, monsters - 1)
	var fallen := clock - _strike(felled_by) if i < lost else -1.0
	var k := clampf(fallen / FALL, 0.0, 1.0)
	var how := {"strike": _swing(i), "walk": _stepping(i), "hurt": minf(1.0, k * 3.0), "turn": -1.35 * k * k}
	_fighter("dwarf" if i >= soldiers - dwarves else "soldier", at + Vector2(-26, 8) * k, how, i, Color(1, 1 - k * 0.6, 1 - k * 0.6, 1 - k * 0.75), shake)

func _draw_monster(i: int, shake: Vector2) -> void:
	var run := clampf((clock - (i % 4) * 0.08) / RUN, 0.0, 1.0)
	var at := _monster_home(i) + Vector2(420 * (1.0 - run), 0)
	var how := {"left": true, "pace": 1.7, "walk": minf(1.0, (1.0 - run) * 7.0)}
	if i < soldiers:
		at = at.lerp(_meeting(i) + Vector2(24, 0), _lunge(i))
		var k := clampf((clock - _strike(i)) / FALL, 0.0, 1.0)
		if k < 1.0:
			how.walk = maxf(how.walk, _stepping(i))
			how.merge({"hurt": minf(1.0, k * 5.0), "turn": -1.6 * k, "shadow": k == 0.0})
			_fighter("goblin", at + Vector2(150 * k, -110 * sin(k * PI * 0.8)), how, i, Color(1, 1, 1, 1 - k), shake)
	else:
		var go := clampf((clock - (_strike(i) - HIT)) / HIT, 0.0, 1.0)
		at = at.lerp(_meeting(i) + Vector2(16, 0), go * go)
		how.walk = maxf(how.walk, sin(go * PI))
		how.strike = _swing(i)
		how.talk = smoothstep(_strike(i) + 0.4, _strike(i) + 0.8, clock)   # ชนะแล้วชูมือโห่
		_fighter("goblin", at, how, i, Color.WHITE, shake)

## คู่ที่ i ฟันไปถึงไหนแล้ว อาวุธโดนตรงเวลา _strike พอดี
func _swing(i: int) -> float:
	return clampf(0.55 + (clock - _strike(i)) / SWING, 0.0, 1.0) if i < monsters else 0.0

## กำลังพุ่งเข้าไปหรือถอยกลับ ขาจึงก้าว
func _stepping(i: int) -> float:
	return sin(_lunge(i) * PI) if i < monsters else 0.0

## 0 = อยู่ที่เดิม, 1 = ถึงจุดปะทะ แล้วถอยกลับ
func _lunge(i: int) -> float:
	var t := clock - (_strike(i) - HIT)
	if t <= 0.0:
		return 0.0
	return pow(t / HIT, 2) if t < HIT else maxf(0.0, 1.0 - (t - HIT) / 0.35)

func _fighter(who: String, at: Vector2, how: Dictionary, beat: int, color: Color, shake: Vector2) -> void:
	draw_set_transform(shake)
	Puppet.paint(self, who, at + Vector2(0, FOOT), FIGHTER, clock + beat * 0.37, how, color)

func _slash(at: Vector2, t: float) -> void:
	for turn in 8:
		var way := Vector2.from_angle(turn * PI / 4 + 0.3)
		draw_line(at + way * (8 + 20 * t), at + way * (18 + 34 * t), Color(1.0, 0.85, 0.35, 1.0 - t), 4.0)
	draw_arc(at, 30, -1.2 + t, 1.6 + t, 16, Color(1, 1, 1, 1.0 - t), 6.0)
