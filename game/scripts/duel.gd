class_name Duel
extends Battle
## ฉากสู้บอส: ทุกแรงของเราคือการฟันหนึ่งครั้ง ถ้าบอสยังเหลือแรง มันเอาคืน มังกรพ่นไฟ ตัวอื่นพุ่งมาฟาด

const START := 0.6
const BLOW := 0.28
const AFTER := 1.6
const LAIR := Vector2(590, 100)
const DRAGON := 230.0

var before := 0
var power := 0
var boss := {}

func _init(report: Dictionary) -> void:
	super(report)
	before = ceili(report.before / float(Game.MIGHT))
	power = before if report.lost == 0 else mini(before - 1, report.power / Game.MIGHT)
	boss = report.boss

func _length() -> float:
	return _blows_end() + AFTER

func _strikes() -> int:
	return clampi(floori((clock - START) / BLOW + 0.5), 0, power)

func _blows_end() -> float:
	return START + power * BLOW

func _draw() -> void:
	var t := (clock - START) / BLOW
	var hp := maxi(0, before - _strikes())
	var after := maxf(0.0, clock - _blows_end())
	var striking := t > 0.0 and t < power and hp > 0
	var shake := Vector2(randf_range(-3, 3), randf_range(-3, 3)) if striking and fmod(t, 1.0) > 0.5 else Vector2.ZERO
	draw_set_transform(shake)
	draw_texture_rect(UiKit.icon("tent"), Rect2(0, 56, 120, 120), false)
	var down := clampf(after / AFTER, 0.0, 1.0) if hp == 0 else 0.0
	var at := LAIR + Vector2(0, 5 * sin(clock * 3.0) * (1.0 - down) + 50 * down)
	var flies: bool = boss.picture == "dragon"
	var angry := hp > 0 and after > 0.0 and after < 1.1
	if angry and not flies:
		at = at.lerp(Vector2(330, 100), sin(minf(1.0, after / 0.8) * PI))
	draw_set_transform(at + shake, 0.35 * down)
	var body := Rect2(-DRAGON / 2, -DRAGON / 2, DRAGON, DRAGON)
	if angry and flies:   # รูปพ่นไฟตัวเล็กกว่าและเยื้องขวา ขยายให้ตัวทับรูปเดิม
		body = Rect2(-DRAGON * 0.77, -DRAGON * 0.82, DRAGON * 1.32, DRAGON * 1.32)
	draw_texture_rect(UiKit.icon(boss.picture + (("_fire" if flies else "_attack") if angry else "")), body, false, Color(1, 1 - down * 0.6, 1 - down * 0.6, 1 - down * 0.8))
	var shown := mini(soldiers, 12)
	for i in shown:
		var home := _soldier_home(i)
		var spot := home
		var pose := "dwarf" if i >= soldiers - dwarves else "soldier"
		var k := clampf((after - 0.5) / FALL, 0.0, 1.0) if i < lost else 0.0
		if striking and int(t) % shown == i:
			spot = home.lerp(LAIR - Vector2(80, 0), sin(fmod(t, 1.0) * PI))
			pose += "_attack"
		elif k > 0.0:
			pose += "_hit"
		_fighter(pose, spot + Vector2(-26, 8) * k, -0.7 * k, Color(1, 1 - k * 0.6, 1 - k * 0.6, 1 - k * 0.75), shake)
	draw_set_transform(shake)
	if striking and fmod(t, 1.0) > 0.4:
		_slash(LAIR - Vector2(60, 0), fmod(t, 1.0))
	if angry and not flies and after > 0.3 and after < 0.7:
		_slash(Vector2(250, 110), (after - 0.3) / 0.4)
	if angry and flies:
		for i in 6:
			var size := 40.0 + i * 11
			var spot := (LAIR + Vector2(-90, -20)).lerp(Vector2(250, 110), minf(1.0, after * 2.5) * (i + 1) / 6.0)
			draw_texture_rect(UiKit.icon("fire"), Rect2(spot - Vector2(size, size) / 2, Vector2(size, size)), false, Color(1, 1, 1, 1.1 - after))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(468, -6, 244, 14), Color("2a1b10"))
	draw_rect(Rect2(470, -4, 240.0 * hp * Game.MIGHT / boss.power, 10), Color("d8452e"))
