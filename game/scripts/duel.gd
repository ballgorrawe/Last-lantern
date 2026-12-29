class_name Duel
extends Battle
## ฉากสู้บอส: บอสก้าวออกมาคำราม ทหารวิ่งเข้าล้อม บอสกวาดทีคนกระเด็นทั้งแนว
## พลังบอสลดเท่าพลังเรา ถ้ายังเหลือมันฟาดครั้งใหญ่ ใครไม่รอดก็กระเด็นไปตอนนั้น

const ROAR := 0.9          # บอสถึงที่แล้วคำราม
const RUSH := 1.5          # ทหารเริ่มวิ่ง
const START := 2.3         # ถึงตัวบอส
const SWEEP := 1.7         # บอสกวาดทุกกี่วินาที
const TALL := 215.0
const BOSS_LANE := 0.45
const DRAGON := 0.40       # มังกรใหญ่เทียบรูปต้นฉบับ
const LAST := 0.75         # ฟาดครั้งใหญ่โดนหลังเงื้อนานเท่านี้

var before := 1
var left := 0              # พลังบอสที่เหลือ
var boss := {}
var roared := false
var swept := 0

func _init(report: Dictionary, on_stage := 1) -> void:
	super(report, on_stage)
	before = report.before
	left = 0 if report.lost == 0 else maxi(1, report.before - report.power)
	boss = report.boss
	soldiers = mini(report.soldiers, 14)
	dwarves = mini(report.dwarves, soldiers)
	lost = mini(report.lost, soldiers)

func _fighting() -> float:
	return clampf((before - left) / 55.0, 3.4, 5.6)

## ดาบสุดท้าย หรือเวลาที่บอสเริ่มเงื้อเอาคืน
func _climax() -> float:
	return START + _fighting()

func _length() -> float:
	return _climax() + 2.4

## พลังบอสที่เหลือตอนนี้ 0 ถึง 1
func health() -> float:
	return lerpf(1.0, left / float(before), clampf((clock - START) / _fighting(), 0.0, 1.0))

func _strikes() -> int:
	return maxi(0, floori((minf(clock, _climax()) - START) / 0.24))

func _process(delta: float) -> void:
	super(delta)
	if not roared and clock > ROAR:
		roared = true
		Sound.play("roar")
	var sweeps := floori((clock - START) / SWEEP) if clock < _climax() else 99 if left and clock > _climax() + LAST else swept
	if sweeps > swept:
		swept = sweeps
		Sound.play("hit")

func _flies() -> bool:
	return boss.picture == "dragon"

func _boss_x() -> float:
	return lerpf(size.x * 1.25, size.x * 0.66, smoothstep(0.0, ROAR, clock))

## การกวาดของบอส: ถึงไหนแล้ว 0 ถึง 1 โดนที่ 0.55 เหมือนการฟันทั่วไป
func _sweep() -> float:
	if clock > _climax():
		return clampf(0.55 * (clock - _climax()) / LAST, 0.0, 0.55) + clampf((clock - _climax() - LAST) / 1.2, 0.0, 0.45) if left else 0.0
	if clock < START + SWEEP * 0.4:
		return 0.0
	return clampf(fposmod((clock - START) / SWEEP, 1.0) * 1.7 - 0.7 + 0.55, 0.0, 1.0) if fposmod((clock - START) / SWEEP, 1.0) > 0.1 else clampf(0.55 + fposmod((clock - START) / SWEEP, 1.0) * 1.7, 0.0, 1.0)

## เวลาตั้งแต่โดนกวาดครั้งล่าสุด (ลบ = ยังไม่โดน)
func _since_sweep() -> float:
	if clock > _climax() + LAST and left:
		return clock - _climax() - LAST
	var n := floorf((minf(clock, _climax()) - START) / SWEEP)
	return clock - START - n * SWEEP if n >= 1.0 else -1.0

func _camera() -> void:
	var meet := smoothstep(0.1, ROAR, clock) * (1.0 - smoothstep(RUSH, START, clock))
	var fight := smoothstep(RUSH, START, clock)
	var last := smoothstep(_climax() - 0.4, _climax(), clock) * (1.0 - smoothstep(_climax() + 1.0, _climax() + 1.8, clock))
	var look := lerpf(size.x * 0.5, size.x * 0.64, maxf(meet, fight * 0.7))
	_aim(Vector2(look, _ground() - 60), 1.04 + 0.16 * meet + 0.08 * fight + 0.12 * last, _jolt())

func _jolt() -> float:
	var roar := 6.0 * smoothstep(ROAR - 0.05, ROAR, clock) * (1.0 - smoothstep(ROAR, ROAR + 0.6, clock))
	var hit := _since_sweep()
	var most := roar
	if hit >= 0.0:
		most = maxf(most, (13.0 if clock > _climax() else 7.0) * (1.0 - hit / 0.35))
	if not left and clock > _climax() + 0.9:   # ล้มกระแทกพื้น
		most = maxf(most, 12.0 * (1.0 - (clock - _climax() - 0.9) / 0.5))
	return maxf(0.0, most)

func _draw() -> void:
	_backdrop()
	var cast := []
	for i in soldiers:
		_add_soldier(cast, i)
	cast.append([BOSS_LANE, _draw_boss])
	_play_cast(cast)
	# ประกายจากดาบที่โดนบอส
	if clock > START and clock < _climax():
		for n in 3:
			var t := (clock - START) * 3.6 + n / 3.0
			_sparks(_feet(Vector2(_boss_x() - 40 + 70 * _roll(int(t), n + 9.0), BOSS_LANE)) - Vector2(0, 40 + 90 * _roll(int(t), n + 3.0)), fposmod(t, 1.0), 0.9, int(t))
	var hit := _since_sweep()
	if hit >= 0.0 and hit < 0.4:
		_wave(hit / 0.4)
	if _flies():
		_flames()
	if not left:
		_flash(clock - _climax())

func _draw_boss() -> void:
	var feet := _feet(Vector2(_boss_x(), BOSS_LANE))
	var tint: Color = FIELDS[stage][2]
	var down := clampf((clock - _climax()) / 1.1, 0.0, 1.0) if not left else 0.0
	var pain := 0.22 * absf(sin(clock * 9.0)) if clock > START and clock < _climax() and _sweep() == 0.0 else 0.0
	var dim := Color(1, 1 - down * 0.5, 1 - down * 0.5, 1.0 - 0.75 * smoothstep(1.5, 2.3, clock - _climax()) if not left else 1.0)
	var bellow := smoothstep(ROAR - 0.3, ROAR, clock) * (1.0 - smoothstep(ROAR + 0.4, RUSH + 0.1, clock))
	if _flies():
		var rage := maxf(sin(clampf(_sweep(), 0.0, 1.0) * PI) if _sweep() > 0.0 else 0.0, bellow * 0.7)
		Dragon.paint(self, feet + Vector2(30, 10 + 26 * down), DRAGON, clock, tint * dim, rage, down)
		return
	var how := {"left": true, "walk": 1.0 - smoothstep(ROAR - 0.25, ROAR, clock), "strike": _sweep(), "talk": bellow,
		"hurt": maxf(pain, minf(1.0, down * 2.5)), "turn": -1.45 * down * down}
	Puppet.paint(self, boss.picture, feet, TALL, clock, how, tint * dim)
	if down > 0.75:   # ฝุ่นตลบตอนล้ม
		for n in 6:
			_dust(feet + Vector2(n * 30 - 10, 0), 1.0 if n % 2 else -1.0, n)

## ยืนล้อมบอส ส่วนใหญ่อยู่ด้านซ้าย บางคนอ้อมไปข้างหลัง
func _add_soldier(cast: Array, i: int) -> void:
	var who := "dwarf" if i >= soldiers - dwarves else "soldier"
	var behind := i % 4 == 3
	var lane := _lane(i)
	var near := 74.0 + 125.0 * _roll(i, 1.0) + (30.0 if _flies() else 0.0)
	var spot := size.x * 0.66 + (near * 0.9 if behind else -near)
	var home := size.x * (0.04 + 0.24 * _roll(i, 2.0))
	var go := smoothstep(RUSH + 0.3 * _roll(i, 4.0), START + 0.2 * _roll(i, 5.0), clock)
	var how := {"walk": _pace(go), "pace": 1.8, "left": behind and go > 0.95}
	var x := lerpf(home, spot, go)
	var lift := 0.0
	var back := 1.0 if behind else -1.0
	if clock < RUSH:
		how.talk = 0.7 * smoothstep(ROAR + 0.2, RUSH, clock)
	elif clock < _climax():
		if go >= 1.0:
			how.strike = fposmod((clock - START) / SWING + _roll(i, 6.0), 1.0)
		var hit := _since_sweep()
		if hit >= 0.0 and hit < 1.0 and _roll(i, 7.0 + floorf((clock - START) / SWEEP)) < 0.6:   # โดนกวาดถอยไปแล้ววิ่งกลับเข้ามา
			var k := clampf(hit / 0.35, 0.0, 1.0)
			var home_again := smoothstep(0.5, 1.0, hit)
			x += back * 74 * (1.0 - (1.0 - k) * (1.0 - k)) * (1.0 - home_again)
			lift = 30 * sin(k * PI)
			how.strike = 0.0
			how.hurt = 1.0 - smoothstep(0.35, 0.6, hit)
			how.walk = sin(home_again * PI)
	elif left and clock > _climax() + LAST:
		var since := clock - _climax() - LAST
		if i < lost:
			_tumble(cast, who, Vector2(x, lane), since, back, i)
			return
		var k := clampf(since / 0.45, 0.0, 1.0)
		x += back * 96 * (1.0 - (1.0 - k) * (1.0 - k))
		lift = 34 * sin(k * PI)
		how.hurt = 1.0 - smoothstep(0.4, 1.1, since)
	elif not left:   # ชนะ ชูดาบ
		how.talk = smoothstep(_climax() + 1.0, _climax() + 1.5, clock)
	_unit(cast, who, Vector2(x, lane), how, i, Color.WHITE, lift)

## ฝุ่นกระจายออกเป็นวงตอนบอสกวาด
func _wave(t: float) -> void:
	var at := _feet(Vector2(_boss_x() - 70, BOSS_LANE))
	var wide := (90.0 + 210.0 * t) * (1.3 if clock > _climax() else 1.0)
	for n in 18:
		var big := (16.0 + 26.0 * t) * (0.7 + 0.6 * _roll(n, 2.0))
		var spot := at + Vector2(cos(n * TAU / 18) * wide, sin(n * TAU / 18) * wide * 0.2 - 14 * t)
		draw_texture_rect(Motes.soft(), Rect2(spot - Vector2(big, big * 0.7), Vector2(big, big * 0.7) * 2), false, Color(0.80, 0.72, 0.62, 0.55 * (1.0 - t)))

## มังกรพ่นไฟใส่แนวหน้าทุกครั้งที่กวาด
func _flames() -> void:
	var since := _since_sweep()
	var power := 0.0
	if since >= 0.0:
		power = 1.0 - smoothstep(0.25, 0.7, since)
	if _sweep() > 0.35 and _sweep() < 0.55:
		power = maxf(power, smoothstep(0.35, 0.55, _sweep()))
	if power > 0.02 and clock > START and (left or clock < _climax()):
		var feet := _feet(Vector2(_boss_x(), BOSS_LANE)) + Vector2(30, 10)
		var rage := sin(clampf(_sweep(), 0.0, 1.0) * PI)
		Dragon.breathe(self, Dragon.mouth(feet, DRAGON, clock, rage), Vector2(size.x * (0.12 if clock > _climax() else 0.26), _ground() + 26), clock, power)
