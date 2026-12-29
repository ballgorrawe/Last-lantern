class_name Duel
extends Battle
## ฉากสู้บอส: ทุกแรงของเราคือการฟันหนึ่งครั้ง ถ้าบอสยังเหลือแรง มันเอาคืน มังกรพ่นไฟ ตัวอื่นพุ่งมาฟาด

const START := 0.6
const BLOW := 0.28
const AFTER := 1.6
const LAIR := Vector2(590, 100)
const LAIR_PICTURE := preload("res://assets/backgrounds/story_lair.jpg")
const BOSS := 178.0      # ความสูงตัว
const FEET := Vector2(580, 200)      # มังกรยืนตรงนี้
const BIG := 0.31

var before := 0
var power := 0
var boss := {}

func _init(report: Dictionary) -> void:
	super(report)
	before = ceili(report.before / float(Game.MIGHT))
	power = before if report.lost == 0 else mini(before - 1, report.power / Game.MIGHT)
	boss = report.boss
	if boss.picture == "dragon":
		custom_minimum_size.y = 222
		clip_contents = true

func _length() -> float:
	return _blows_end() + AFTER

func _strikes() -> int:
	return clampi(floori((clock - START) / BLOW + 0.5), 0, power)

func _blows_end() -> float:
	return START + power * BLOW

## ในรังมังกร พื้นหินอยู่ต่ำกว่าฉากอื่น
func _soldier_home(i: int) -> Vector2:
	var home := super(i)
	return Vector2(home.x, 98 + (i % 4) * 30) if boss.picture == "dragon" else home

func _draw() -> void:
	var t := (clock - START) / BLOW
	var hp := maxi(0, before - _strikes())
	var after := maxf(0.0, clock - _blows_end())
	var striking := t > 0.0 and t < power and hp > 0
	var shake := Vector2(randf_range(-3, 3), randf_range(-3, 3)) if striking and fmod(t, 1.0) > 0.5 else Vector2.ZERO
	var flies: bool = boss.picture == "dragon"
	var down := clampf(after / AFTER, 0.0, 1.0) if hp == 0 else 0.0
	var at := LAIR
	var angry := hp > 0 and after > 0.0 and after < 1.1
	if angry and not flies:
		at = at.lerp(Vector2(330, 100), sin(minf(1.0, after / 0.8) * PI))
	draw_set_transform(shake)
	var rage := sin(clampf(after / 1.3, 0.0, 1.0) * PI) if flies and hp > 0 else 0.0
	if flies:
		draw_texture_rect_region(LAIR_PICTURE, Rect2(0, 0, 760, 222), Rect2(0, 363, 1344, 393))
		draw_rect(Rect2(0, 0, 760, 222), Color("c08a3e"), false, 2.0)
		var flinch := Vector2(7 * sin(fmod(t, 1.0) * PI), 0) if striking else Vector2.ZERO
		Dragon.paint(self, FEET + flinch + Vector2(0, 16 * down), BIG, clock, Color(1, 1 - down * 0.6, 1 - down * 0.6, 1 - down * 0.7), rage, down)
	else:
		draw_texture_rect(UiKit.icon("tent"), Rect2(0, 56, 120, 120), false)
		# โดนฟันทีไรเซหงาย เอาคืนด้วยการวิ่งเข้ามาฟาดหนึ่งครั้ง หมดแรงแล้วล้มหงาย
		var how := {"left": true, "hurt": maxf(0.45 * sin(fmod(t, 1.0) * PI) if striking else 0.0, minf(1.0, down * 3.0)), "turn": -1.3 * down * down}
		if angry:
			how.strike = clampf(0.55 + (after - 0.45) / 0.9, 0.0, 1.0)
			how.walk = absf(cos(minf(1.0, after / 0.8) * PI)) * (1.0 - smoothstep(0.7, 0.85, after))
		Puppet.paint(self, boss.picture, at + Vector2(0, 100), BOSS, clock, how, Color(1, 1 - down * 0.6, 1 - down * 0.6, 1 - down * down * 0.8))
	var shown := mini(soldiers, 12)
	for i in shown:
		var home := _soldier_home(i)
		var spot := home
		var k := clampf((after - 0.5) / FALL, 0.0, 1.0) if i < lost else 0.0
		var how := {"hurt": minf(1.0, k * 3.0), "turn": -1.35 * k * k}
		if striking and int(t) % shown == i:
			spot = home.lerp(LAIR - Vector2(80, 0), sin(fmod(t, 1.0) * PI))
			how.strike = fmod(t, 1.0)
			how.walk = absf(cos(fmod(t, 1.0) * PI))
		_fighter("dwarf" if i >= soldiers - dwarves else "soldier", spot + Vector2(-26, 8) * k, how, i, Color(1, 1 - k * 0.6, 1 - k * 0.6, 1 - k * 0.75), shake)
	draw_set_transform(shake)
	if striking and fmod(t, 1.0) > 0.4:
		_slash(LAIR - Vector2(60, 0), fmod(t, 1.0))
	if angry and not flies and after > 0.3 and after < 0.7:
		_slash(Vector2(250, 110), (after - 0.3) / 0.4)
	if flies and rage > 0.0 and after > 0.3:
		Dragon.breathe(self, Dragon.mouth(FEET, BIG, clock, rage), Vector2(120, 170), clock, clampf((after - 0.3) * 5.0, 0.0, 1.0) * clampf((1.3 - after) * 4.0, 0.0, 1.0))
	draw_set_transform(Vector2.ZERO)
	var bar := 206.0 if flies else -6.0
	draw_rect(Rect2(468, bar, 244, 14), Color("2a1b10"))
	draw_rect(Rect2(470, bar + 2, 240.0 * hp * Game.MIGHT / boss.power, 10), Color("d8452e"))
