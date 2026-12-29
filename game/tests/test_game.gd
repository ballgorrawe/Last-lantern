extends SceneTree
## ทดสอบกติกาและจำลองการเล่น: godot --headless -s tests/test_game.gd

const FARM := CellData.Building.FARM
const SAWMILL := CellData.Building.SAWMILL
const MINE := CellData.Building.MINE
const BARRACKS := CellData.Building.BARRACKS
const TOWER := CellData.Building.TOWER
const MAGE := CellData.Building.MAGE
const STOREHOUSE := CellData.Building.STOREHOUSE
const GAMES := 40
var fails := 0
var rush := false   # สร้างฟาร์ม 5 หลังก่อนแล้วไล่บุก
var sweeps := 0
var stage := int(OS.get_cmdline_user_args()[0].trim_prefix("stage")) if OS.get_cmdline_user_args() else 1   # แยกด่านจะได้รันพร้อมกันได้

func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL ", what)

func cells_where(g: Game, f: Callable) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in Board.SIZE:
		for x in Board.SIZE:
			if f.call(g, Vector2i(x, y)):
				out.append(Vector2i(x, y))
	return out

func plots(g: Game, kind: int) -> Array[Vector2i]:
	return cells_where(g, func(h: Game, p: Vector2i): return h.can_build(p, kind))

## รังทั้งหมดยกเว้นบอส ซึ่งบุกแบบรังธรรมดาไม่ได้
func nests(g: Game) -> Array[Vector2i]:
	return cells_where(g, func(h: Game, p: Vector2i): return h.board.at(p).nest and p != h.board.lair())

func closed_safe(g: Game) -> Array[Vector2i]:
	return cells_where(g, func(h: Game, p: Vector2i): return not h.board.at(p).opened and not h.board.at(p).nest)

## ทำทางจากแคมป์ไปถึงข้างช่องนี้
func walk(g: Game, p: Vector2i) -> void:
	var from := {Board.CAMP: Board.CAMP}
	var next: Array[Vector2i] = [Board.CAMP]
	while not next.is_empty():
		var at: Vector2i = next.pop_front()
		if at in g.board.neighbors(p):
			while at != Board.CAMP:
				g.board.at(at).opened = true
				at = from[at]
			return
		for n in g.board.neighbors(at):
			if n != p and not g.board.at(n).nest and not from.has(n):
				from[n] = at
				next.append(n)

func _init() -> void:
	if stage == 1:
		_economy()
		_soldiers()
		_boss()
		_pressure()
		_store()
		_raids()
		_lesson()
		_events()
	elif stage == 2:
		_barracks()
		_skeletons()
	elif stage == 3:
		_bandits()
	elif stage == 4:
		_cursed()
	else:
		_dragon()
		_save()
		_log()
	var careful := _simulate(true)
	var novice := _simulate(false)
	if stage == 1:
		rush = true
		var rushed := _simulate(true)
		print("RUSH ", rushed, " days with three raids ", sweeps)
		check(rushed.days >= 12 and sweeps <= GAMES * rushed.days * 0.05, "many farms cannot sweep the map")
	print("CAREFUL ", careful, "\nNOVICE ", novice)
	check(careful.stuck == 0 and novice.stuck == 0, "every game ends")
	check(careful.won > GAMES * 0.6, "careful play usually wins")
	check(novice.won < careful.won, "careful play beats novice play")
	print("FAILS=", fails)
	quit(1 if fails else 0)

func _economy() -> void:
	var g := Game.new()
	g.start(1)
	check(not g.can_scavenge(), "scavenge needs an empty stock")
	var before := g.stock
	check(g.build(plots(g, FARM)[0], FARM) and g.stock == before, "first farm is free")
	check(g.points == 2, "build uses a point")
	check(range(1, 5).map(func(n: int): return Game.output(FARM, n).x) == [2, 3, 4, 4], "better land feeds more")
	var farm: CellData = g.board.cells.filter(func(c: CellData): return c.building == FARM)[0]
	var fed := g.income()
	farm.number = 0
	check(g.income() == fed, "clearing a nest nearby keeps the harvest")
	g.soldiers = 3
	var cheap := g.hire_cost().x
	g.soldiers = 12
	check(cheap == 3 and g.hire_cost().x == 5 and g.upkeep() == 6, "a big army costs more")
	g.soldiers = Game.START_SOLDIERS
	check(g.build_cost(FARM) == Vector3i(0, 2, 0), "second farm costs wood")
	g.stock = Vector3i.ZERO
	check(not g.build(plots(g, SAWMILL)[0], SAWMILL) and g.points == 2, "refused build is free")
	var got := g.income()
	g.scavenge()
	check(g.stock == Vector3i(1, 1, 0) + got - Vector3i(1, 0, 0) and g.day == 2 and g.points == 3, "scavenge ends the day")
	check([0, 1, 2, 3, 5].map(Game.multiplier) == [1, 1, 2, 3, 3], "multiplier")
	for s in 50:
		g.start(s)
		var hills := closed_safe(g).filter(func(p: Vector2i): return g.board.at(p).terrain == CellData.Terrain.HILL)
		if hills.is_empty():
			continue
		g.stock = Vector3i(2, 3, 0)
		g.explore(hills[0])
		check(g.stock == Game.CHEST, "hill costs 2 food 3 wood and gives a chest")
		return
	check(false, "no hill found")

func _soldiers() -> void:
	var g := Game.new()
	g.start(3)
	g.stock = Vector3i(9, 9, 0)
	var nest := nests(g)[0]
	walk(g, nest)
	check(g.raid(nest).is_empty() and g.points == 3, "raid needs a flag")
	g.stock.x = 11
	g.explore(nest)
	check(g.soldiers == 2 and g.hurt and g.points == 2 and not g.over(), "hitting a nest costs one soldier")
	check(g.can_raid(nest), "a nest that was hit can be raided")
	var stock := g.stock
	_luck(g, true)
	check(not g.raid(nest).is_empty() and g.stock == stock + Game.LOOTS[CellData.Nest.GOBLIN] - Game.RAID_COST, "raid gives land and loot")
	check(g.board.nests_left() == Board.NEST_COUNT - 1 and g.soldiers == 2 and g.board.at(nest).opened, "nest is gone for good")
	var wrong := closed_safe(g)[0]
	walk(g, wrong)
	g.board.toggle_flag(wrong)
	g.stock = Vector3i(2, 9, 0)
	check(g.raid(wrong).is_empty() and g.soldiers == 2, "raid needs supplies")
	g.stock.x = 9
	check(g.raid_cost() == Game.RAID_COST + Game.RAID_MORE, "the second raid of the day costs more")
	g.raid(wrong)
	check(g.soldiers == 2 and not g.hurt and g.stock.x == 0 and g.board.at(wrong).opened, "raiding a safe cell wastes food, not soldiers")
	for army in [5, 1]:
		g.start(3)
		g.soldiers = army
		g.stock = Vector3i(9, 9, 0)
		walk(g, nest)
		g.board.toggle_flag(nest)
		_luck(g, false)
		g.raid(nest)
		check(g.soldiers == maxi(1, army - 1) and g.struck == (army > 1) and not g.board.at(nest).nest, "an attack may cost a soldier but never the last one")
	g.soldiers = 2
	g.stock = Vector3i(3, 0, 0)
	check(g.hire() and g.soldiers == 3 and not g.hire() and g.soldiers == 3, "hiring costs food")
	g.points = 3
	var spot := nests(g)[0]
	check(g.use_lantern(spot) and g.points == 3 and g.lanterns == 2 and g.board.at(spot).flagged, "lantern is free and finds nests")
	g.lanterns = 0
	check(not g.use_lantern(spot), "no lantern left")
	g.soldiers = 1
	g.stock = Vector3i(9, 9, 0)
	for p in nests(g):
		if not g.board.at(p).flagged:
			g.explore(p)
			break
	check(g.over() and g.board.lost, "no soldiers left is a loss")
	g.start(3)
	for p in closed_safe(g):
		g.board.at(p).opened = true
	while not nests(g).is_empty():
		var p: Vector2i = nests(g).filter(g.reached)[0]
		if not g.board.at(p).flagged:
			g.board.toggle_flag(p)
		g.stock.x = 99
		g.soldiers = 99
		g.raid(p)
	check(not g.over() and g.foe() == Game.BOSSES[1].power - Board.NEST_COUNT + 1, "clearing every other nest leaves a weak boss")

## บอสด่าน 1: เห็นตั้งแต่แรก ต้องเดินไปถึง ปราบรังแล้วอ่อนลง และแรงไม่พอเสียทหาร
func _boss() -> void:
	var g := Game.new()
	for s in 20:
		g.start(s)
		var lair := g.board.lair()
		check(g.board.at(lair).flagged and maxi(absi(lair.x - Board.CAMP.x), absi(lair.y - Board.CAMP.y)) >= 4, "the lair is known and far")
		check(not g.can_slay() and not g.slay(), "the boss is out of reach at first")
	var power: int = Game.BOSSES[1].power
	check(g.foe() == power and g.cleared() == 0, "full strength at first")
	g.board.clear_nest(nests(g)[0])
	check(g.foe() == power - 1, "each nest cleared weakens the boss")
	walk(g, g.board.lair())
	g.stock = Vector3i(40, 0, 0)
	g.soldiers = 99
	check(g.lair_locks() == Game.LAIR_LOCK - 1 and not g.can_slay() and not g.slay(), "a big army cannot skip the map")
	_unlock(g)
	power = g.foe()
	check(g.lair_locks() == 0 and power == Game.BOSSES[1].power - Game.LAIR_LOCK, "enough nests open the gate")
	check(g.can_slay() and not g.can_raid(g.board.lair()) and g.raid(g.board.lair()).is_empty(), "the boss is fought, not raided")
	g.soldiers = power - 4
	var loss := g.slay_loss()
	check(loss == 2 and g.slay() and g.soldiers == power - 6 and not g.over() and g.foe() == power, "a short army loses soldiers and the boss recovers")
	g.soldiers = power
	check(g.slay() and g.board.won and g.soldiers == power, "beating the boss wins the stage")
	g.start(1)
	walk(g, g.board.lair())
	_unlock(g)
	g.stock = Vector3i(40, 0, 0)
	check(g.slay() and g.board.lost, "rushing the boss is a loss")
	for n in [2, 3, 4]:
		g.start(1, n)
		check(g.board.lair() != Game.NOWHERE and g.foe() == Game.BOSSES[n].power, "stage %d has its own boss" % n)
		walk(g, g.board.lair())
		_unlock(g)
		g.stock = Vector3i(40, 0, 0)
		g.soldiers = 40
		var needs: String = Game.BOSSES[n].get("needs", "")
		check(g.boss_lacks() == needs and g.can_slay() == needs.is_empty(), "the boss of stage %d needs the right help" % n)
		if needs == "dwarf":
			g.dwarves = 1
		elif needs == "mage":
			g.board.at(Vector2i(Board.CAMP.x + 1, Board.CAMP.y)).building = MAGE
		check(g.slay() and g.board.won, "the boss of stage %d falls" % n)

## ตั้งดวงให้การตีฐานครั้งถัดไปเสียหรือไม่เสียทหาร
func _luck(g: Game, good: bool) -> void:
	for s in 100:
		g.luck.seed = s
		if (g.luck.randf() >= Game.STRIKE_RISK) == good:
			g.luck.seed = s
			return

func _unlock(g: Game) -> void:
	while g.lair_locks() > 0:
		g.board.clear_nest(nests(g)[0])

## มอนที่ตีค่ายเริ่มน้อยแล้วเพิ่ม และไม่มีใครพังตึกช่วงต้น
func _pressure() -> void:
	var g := Game.new()
	for n in range(1, Game.LAST_STAGE + 1):
		g.start(4, n)
		var waves := []
		for d in [1, 6, 11, 16]:
			g.day = d
			waves.append(g.raid_force())
		check(waves == [[], [2, 3, 4, 5], [2, 4, 6, 8], [3, 5, 7, 9], [3, 6, 9, 12], [2, 3, 4, 5]][n], "raids grow with the days in stage %d" % n)
	for s in 20:
		g.start(s)
		for p in plots(g, FARM).slice(0, 5):
			g.stock = Vector3i(50, 50, 0)
			g.points = 9
			g.build(p, FARM)
		while g.day < 20:
			g.soldiers = 99
			g.end_day()
			check(g.report.broken.is_empty() or g.day > Game.GROW_FROM, "no building breaks early")

func _store() -> void:
	var g := Game.new()
	g.start(3)
	g.stock = Vector3i(15, 0, 0)
	g._gain(Vector3i(4, 3, 0))
	check(g.stock == Vector3i(Game.CAMP_STORE.x, 3, 0) and g.spilled == Vector3i(3, 0, 0), "a full store loses the rest")
	g.stock = Vector3i(30, 4, 0)
	g._gain(Vector3i(1, 0, 0))
	check(g.stock.x == 30, "nothing already owned is thrown away")
	var spot := plots(g, STOREHOUSE)[0]
	check(g.build(spot, STOREHOUSE) and g.stock.y == 0 and g.capacity() == Game.CAMP_STORE + Game.HOUSE_STORE, "a storehouse holds more")
	g._damage(spot)
	check(g.capacity() == Game.CAMP_STORE, "a broken storehouse holds nothing")
	g.start(3)
	g.build(plots(g, FARM)[0], FARM)
	g.day = 6
	g.soldiers = 99
	g.stock = Vector3i(4, 0, 0)
	g.soldiers = 1
	var days := g.days_to_full(0)
	for i in days:
		check(g.days_to_full(0) == days - i, "the full warning counts down")
		g.points = 3
		var left := g.capacity().x - g.stock.x
		g.stock.x += mini(left, g.income().x - g.upkeep())
	check(days > 0 and g.days_to_full(0) == 0, "full on the day it said")
	# ธงไกล ๆ ที่ส่องเจอ บุกไม่ได้จนกว่าจะทำทางไปถึง
	g.start(3)
	g.stock = Vector3i(16, 0, 0)
	var far: Vector2i = nests(g).filter(func(p: Vector2i): return not g.reached(p))[0]
	g.board.reveal_nest(far)
	check(g.raid(far).is_empty() and g.points == 3 and g.stock.x == 16 and g.board.at(far).nest, "a nest out of reach cannot be raided and costs nothing")
	walk(g, far)
	g.raid(far)
	check(not g.board.at(far).nest and g.raid_cost() == Game.RAID_COST + Game.RAID_MORE, "a path makes it possible")
	g.end_day()
	check(g.raid_cost() == Game.RAID_COST, "a new day resets the raid price")

func _raids() -> void:
	var g := Game.new()
	g.start(4)
	check(g.days_to_raid() == Game.RAID_EVERY - 1, "first raid countdown")
	g.day = Game.RAID_EVERY
	check(g.days_to_raid() == 0, "raid tonight")
	g.soldiers = 20
	g.end_day()
	check(g.report.raid > 0 and g.report.lost == 1 and g.soldiers == 19, "a big army still pays for a raid")
	check(g.days_to_raid() == Game.RAID_EVERY - 1, "countdown restarts after a raid")
	g.day = Game.RAID_EVERY * 5
	for c in g.board.cells:
		c.monsters = 3 if c.nest else 0
	var force := g.raid_force()
	g.soldiers = force - 1
	g.end_day()
	var toll := ceili(force / float(Game.KILLS_PER))
	check(g.report.lost == toll + 1 and g.soldiers == force - 1 - g.report.lost, "a short army loses more")
	for extra in [0, toll]:
		g.board.lost = false
		g.day = Game.RAID_EVERY * 5
		g.soldiers = force + extra
		for c in g.board.cells:
			c.monsters = 3 if c.nest else 0
		g.end_day()
		check(g.report.lost == toll, "every raid has a price")
	g.day = Game.RAID_EVERY * 5
	g.soldiers = force / 2
	check(g.raid_loss() == ceili(g.soldiers / 2.0), "a weak camp keeps half its army")
	g.soldiers = force / Game.ROUT
	check(g.raid_loss() == g.soldiers, "a tiny camp falls")
	# รังโตเต็มตีฟาร์มที่ติดกัน แล้วฟาร์มกลับมาผลิตวันถัดไป
	for s in 50:
		g.start(s)
		var near := plots(g, FARM).filter(func(p: Vector2i): return g.board.at(p).number == 1)
		if near.is_empty():
			continue
		g.build(near[0], FARM)
		var normal := g.income()
		for c in g.board.cells:
			c.monsters = 3 if c.nest else 0
		g.day = Game.GROW_FROM
		check(nests(g).any(g.will_sally), "the player is warned before a nest attacks")
		g.end_day()
		check(g.income() == Vector3i.ZERO and g.report.broken == [FARM], "full nest damages the farm beside it")
		g.end_day()
		check(g.income() == Vector3i.ZERO, "a broken farm stays broken")
		g.stock = Vector3i(5, Game.REPAIR_COST.y - 1, 0)
		check(not g.repair(near[0]) and g.board.at(near[0]).damaged, "repair needs wood")
		g.stock = Vector3i(5, Game.REPAIR_COST.y, 0)
		var points := g.points
		check(g.repair(near[0]) and g.income() == normal and g.stock.y == 0 and g.points == points - 1, "repair brings the farm back")
		_forecast()
		return
	check(false, "no farm plot beside a nest")


## คำเตือนต้องตรงกับที่เกิดจริงทุกคืน
func _forecast() -> void:
	var hits := 0
	for s in 40:
		var g := Game.new()
		g.start(s)
		for p in closed_safe(g):
			g.board.open(p)
		for p in plots(g, FARM).slice(0, 6):
			g.stock = Vector3i(50, 50, 50)
			g.points = 3
			g.build(p, FARM)
		var seen := {}
		var coming := g.raid_force()
		for night in 24:
			g.soldiers = 99
			if g.days_to_raid() == Game.RAID_EVERY - 1:
				coming = g.raid_force()
			var next := g.next_attack()
			var tonight := g.threats().filter(func(t: Dictionary): return t.nights == 0)
			for t in tonight:
				hits += 1
				check(not seen.has(t.cell) or seen[t.cell] == 1, "the count goes down by one a night")
			seen.clear()
			for t in g.threats():
				seen[t.cell] = t.nights
			g.end_day()
			check(next.nights > 0 or (next.monsters == coming and tonight.is_empty() if next.cells.is_empty() else next.cells.size() == tonight.size() and next.monsters % 3 == 0), "one warning covers the night")
			check(g.report.raid in [-1, coming], "the raid is as big as the first warning")
			check(g.report.broken.size() == tonight.size() and tonight.all(func(t: Dictionary): return g.board.at(t.cell).damaged), "forecast matches the night")
			for t in tonight:
				g.stock.y = 9
				g.points = 9
				g.repair(t.cell)
				seen.erase(t.cell)
	check(hits > 20, "forecast was exercised")

## บันทึกกลางรอบแล้วเปิดใหม่ ต้องได้เกมเดิมทุกค่า และสุ่มต่อเหมือนเดิม
func _save() -> void:
	var g := Game.new()
	g.start(11, 5)
	var rng := RandomNumberGenerator.new()
	for i in 14:
		g.soldiers = 9
		_turn(g, rng, true)
	check(not g.over(), "still playing when saved")
	g.keep()
	var h := Game.new()
	check(h.recall(), "save loads")
	for pair in [[g, h], [g.board, h.board]] + range(g.board.cells.size()).map(func(i: int): return [g.board.cells[i], h.board.cells[i]]):
		for prop in pair[0].get_property_list():
			if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not prop.name in ["board", "luck", "cells", "report", "message", "hurt", "struck", "spilled", "repelled", "stolen", "event", "duel"]:
				check(pair[0].get(prop.name) == pair[1].get(prop.name), "saved " + prop.name)
	check(g.luck.randi() == h.luck.randi(), "luck goes on")
	var f := FileAccess.open(Game.SAVE, FileAccess.WRITE)
	f.store_string("broken")
	f.close()
	check(not Game.new().recall(), "a broken save is ignored")
	g.forget()
	check(not Game.new().recall(), "forget removes the save")

## ยอดรวมใน log ต้องตรงกับที่เกิดจริง และอ่านกลับจากไฟล์กับข้อความที่คัดลอกได้
func _log() -> void:
	DirAccess.remove_absolute(PlayLog.FILE)
	var rng := RandomNumberGenerator.new()
	for s in 12:
		var g := Game.new()
		g.logging = true
		g.start(s, 1 + s % 5)
		var gone := 0
		var nights := 0
		while not g.over() and g.day < 60:
			var day := g.day
			_turn(g, rng, s % 2 == 0)
			nights += int(g.day != day)
		for step in g.diary:
			gone += step.get("lost", 0)
			if step.do in ["hire", "dwarf"]:
				gone -= 1
			elif step.do == "event":
				gone -= step.soldiers
			elif step.do == "raid" and step.got == "clear" and step.kind == CellData.Nest.CURSED:
				gone -= 1
		check(Game.START_SOLDIERS - gone == g.army(), "every soldier gained or lost is in the log")
		check(g.diary.filter(func(d: Dictionary): return d.do == "night").size() == nights, "one night line per day")
		PlayLog.save(g)
		PlayLog.save(g)
	var runs := PlayLog.runs()
	check(runs.size() == PlayLog.KEEP and runs[-1].seed == 11 and runs[-1].end in ["won", "lost"], "the last runs are kept once each")
	var data := PlayLog.text(Game.new()).get_slice("DATA:", 1)
	var back: Variant = JSON.parse_string(Marshalls.base64_to_raw(data).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
	check(back == runs, "the copied text holds the whole log")
	print("LOG chars ", data.length(), "\n", PlayLog.text(Game.new()).get_slice("DATA:", 0))
	DirAccess.remove_absolute(PlayLog.FILE)

## กระดานสอนต้องมีช่องให้ชี้ครบทุกขั้น ถ้าเปลี่ยนวิธีสุ่มกระดานแล้วพัง ให้หา Guide.SEED ใหม่
func _lesson() -> void:
	var g := Game.new()
	g.start(Guide.SEED)
	var guide := Guide.new()
	guide.game = g
	guide.begin()
	while guide.teaching():
		var what: String = Guide.LESSON[guide.at][1]
		var p := guide.cell
		var ok := true
		match what:
			"farm_plot":
				ok = g.build(p, FARM)
			"mill_plot":
				ok = g.build(p, SAWMILL)
			"safe":
				ok = p != Guide.NOWHERE and not g.board.at(p).nest and not g.explore(p).is_empty()
			"clue":
				ok = p != Guide.NOWHERE
			"nest":
				ok = p != Guide.NOWHERE and g.board.at(p).nest
				if ok and g.board.at(p).flagged:
					ok = not g.raid(p).is_empty()
				elif ok:
					g.board.toggle_flag(p)
			"dark":
				ok = p != Guide.NOWHERE and g.use_lantern(p)
			"hire":
				ok = g.hire()
		check(ok, "lesson step " + what)
		if not ok:
			return
		guide.next()
	check(g.raid_loss() < g.army() and g.days_to_raid() > 0, "lesson ends with an army that survives the raid")

## ผู้เล่นจำลอง ใช้เฉพาะข้อมูลที่คนเห็น careful = จ้างทหาร ใช้ตะเกียง และไม่พลาด
func _simulate(careful: bool) -> Dictionary:
	var out := {"won": 0, "lost": 0, "stuck": 0, "days": 0}
	for s in GAMES:
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var g := Game.new()
		g.start(s, stage)
		var last_nests := g.board.nests_left()
		while not g.over() and g.day < 120:
			var raids_before := g.raids_today
			_turn(g, rng, careful)
			sweeps += int(raids_before == 2 and g.day > 1 and g.points == 3 and g.board.nests_left() < last_nests)
			last_nests = g.board.nests_left()
			check(g.stock.x >= 0 and g.stock.y >= 0 and g.stock.z >= 0, "stock never negative")
		if g.board.won:
			out.won += 1
			out.days += g.day
		elif g.board.lost:
			out.lost += 1
		else:
			out.stuck += 1
	if out.won > 0:
		out.days /= out.won
	return out

## ทุกทางเลือกให้ผลตรงกับที่เขียนบนปุ่ม และไม่มีเหตุการณ์ที่ทำให้แพ้หรือเลือกไม่ได้
func _events() -> void:
	var g := Game.new()
	for e in Game.EVENTS:
		for choice in e.choices:
			g.start(3)
			g.stock = Vector3i(6, 6, 0)
			var hidden := g.board.cells.filter(func(c: CellData): return c.nest and not c.scouted).size()
			var nest := g.choose(choice)
			check(g.stock == Vector3i(6, 6, 0) + choice.get("gain", Vector3i.ZERO) - choice.get("cost", Vector3i.ZERO), "event stock " + e.text)
			check(g.soldiers == Game.START_SOLDIERS + choice.get("soldiers", 0), "event soldiers " + e.text)
			check(g.lanterns == Game.START_LANTERNS + choice.get("lanterns", 0), "event lanterns " + e.text)
			if choice.has("scout"):
				check(g.board.at(nest).nest and g.board.cells.filter(func(c: CellData): return c.nest and not c.scouted).size() == hidden - 1, "spirit tells one nest")
	g.stock = Vector3i.ZERO
	g.soldiers = 1
	for i in 100:
		g._start_event()
		check(g.event.choices.any(g.can_choose), "event always has a way out")
	check(not g.can_choose({"soldiers": -1}), "event never takes the last soldier")

## ด่าน 2 ขึ้นไป: เหมือง ค่ายทหาร หอ แล้วคนแคระ คืน true ถ้าใช้แต้มไปแล้ว
func _town(g: Game, careful: bool) -> bool:
	if g.board.boss and g.can_slay():
		while g.power() < g.dragon and g.stock.x >= Game.SLAY_COST.x + g.hire_cost().x and g.hire():   # เหลืออาหารไว้สู้
			pass
		var ready := g.slay_loss() * 2 <= g.army() or g.army() >= g.beds() if careful else g.power() >= 6
		if ready and g.slay():
			return true
	if g.dwarves == 0:
		g.train_dwarf()
	var want := {MINE: 1, BARRACKS: 2, TOWER: 0 if g.stage < 3 else 2, MAGE: 0 if g.stage < 4 else 1}
	for kind in want:
		if g.count(kind) < want[kind] and not plots(g, kind).is_empty() and g.build(plots(g, kind)[0], kind):
			return true
	return false

func _barracks() -> void:
	var g := Game.new()
	g.start(1, 2)
	check(plots(g, BARRACKS).is_empty(), "no room for barracks at the start")
	check(plots(g, MINE).size() == 1, "one ore hill beside the camp")
	check(g.build(plots(g, MINE)[0], MINE) and g.income().z >= 1, "mine gives iron")
	g.stock = Vector3i(99, 99, 99)
	check(not g.train_dwarf() and g.dwarves == 0, "dwarves need barracks")
	check(g.hire() and not g.hire() and g.army() == Game.CAMP_BEDS and g.room() == 0, "camp has limited beds")
	for p in closed_safe(g):
		g.board.open(p)
	g.points = 3
	var free := cells_where(g, func(h: Game, p: Vector2i): return h.board.at(p).building == BARRACKS).size()
	var spot := plots(g, BARRACKS)[0]
	check(g.build(spot, BARRACKS), "barracks built")
	var used := cells_where(g, func(h: Game, p: Vector2i): return h.board.at(p).building == BARRACKS)
	check(free == 0 and used.size() == 4 and used.has(spot) and g.count(BARRACKS) == 1, "barracks take four cells and count once")
	check(used.all(func(p: Vector2i): return not g.can_build(p, FARM) and p != Board.CAMP), "covered cells are taken")
	check(g.points == 2 and g.beds() == Game.CAMP_BEDS + Game.BARRACKS_BEDS, "barracks add beds")
	check(g.train_dwarf() and g.dwarves == 1, "barracks train dwarves")
	g.board.at(used[0]).damaged = false
	for p in g.board.neighbors(used[0]):
		if not used.has(p):
			g._damage_beside(p)
			break
	check(used.all(func(p: Vector2i): return g.board.at(p).damaged) and not g.train_dwarf(), "damage stops the whole barracks")
	g.soldiers = 1
	g._lose_soldiers(1)
	check(g.dwarves == 1 and not g.over(), "soldiers fall before dwarves")
	g._lose_soldiers(1)
	check(g.over() and g.board.lost, "losing everyone is a loss")

func _skeletons() -> void:
	var g := Game.new()
	g.start(1, 2)
	var bones := nests(g).filter(func(p: Vector2i): return g.board.at(p).kind == CellData.Nest.SKELETON)
	check(bones.size() == 8, "skeleton nests placed")
	var p: Vector2i = bones[0]
	walk(g, p)
	g.board.toggle_flag(p)
	g.stock = Vector3i(50, 0, 0)
	g.raid(p)
	check(g.repelled == "dwarf" and g.board.at(p).nest and g.board.at(p).scouted and g.soldiers == 3 and g.points == 2, "soldiers alone are pushed back but learn the nest")
	g.raid(p)
	check(g.points == 2 and not g.repelled, "a known skeleton nest costs nothing to try")
	g.dwarves = 1
	g.stock = Vector3i(50, 0, 0)
	_luck(g, true)
	g.raid(p)
	check(not g.board.at(p).nest and g.stock.z == Game.LOOTS[CellData.Nest.SKELETON].z and g.dwarves == 1, "a dwarf clears the skeletons")
	g.start(1)
	check(nests(g).all(func(q: Vector2i): return g.board.at(q).kind == CellData.Nest.GOBLIN), "stage one has only goblins")

func of_kind(g: Game, kind: int) -> Array:
	return nests(g).filter(func(p: Vector2i): return g.board.at(p).kind == kind)

func _bandits() -> void:
	var g := Game.new()
	g.start(2, 3)
	var p: Vector2i = of_kind(g, CellData.Nest.BANDIT)[0]
	g.stock = Vector3i(9, 5, 1)
	var cost: Vector3i = Game.OPEN_COST[g.board.at(p).terrain]
	g.explore(p)
	check(g.stolen == Vector3i(3, mini(3, 5 - cost.y), 0) and g.stock == Vector3i(9, 5, 1) - cost - g.stolen and g.soldiers == 2, "bandits steal when hit")
	for c in g.board.cells:
		c.monsters = 3 if c.nest else 0
	var force := g.raid_force()
	g.stock = Vector3i(9, 9, 9)
	g.points = 3
	check(g.build(plots(g, TOWER)[0], TOWER) and g.raid_force() == force - 1, "a tower holds one monster")
	for c in g.board.cells:
		c.damaged = c.building == TOWER
	check(g.raid_force() == force, "a damaged tower does not help")

func _cursed() -> void:
	var g := Game.new()
	g.start(2, 4)
	var p: Vector2i = of_kind(g, CellData.Nest.CURSED)[0]
	walk(g, p)
	g.board.reveal_nest(p)
	g.stock = Vector3i(30, 30, 30)
	g.raid(p)
	check(g.points == 3 and g.board.at(p).nest, "cursed knights need a mage tower")
	check(g.build(plots(g, MAGE)[0], MAGE) and g.lanterns == 4, "mage tower gives a lantern")
	_luck(g, true)
	g.raid(p)
	check(not g.board.at(p).nest and g.soldiers == 4, "a freed knight joins")

func _dragon() -> void:
	var g := Game.new()
	for s in 20:
		g.start(s, 5)
		var seals := g.board.seals()
		check(seals.size() == Game.SEALS, "three seals")
	check(not g.can_slay() and not g.slay(), "seals protect the dragon")
	for p in closed_safe(g):
		g.board.open(p)
	g.fire_at = Vector2i(9, 9)
	g.day = Game.FIRE_EVERY
	var burned := g.board.neighbors(g.fire_at).filter(func(p: Vector2i): return g.board.at(p).opened)
	g.end_day()
	check(not burned.is_empty() and burned.all(func(p: Vector2i): return not g.board.at(p).opened and g.board.at(p).scouted), "fire brings the fog back but the land is known safe")
	for i in 200:
		var f := g._next_fire()
		check(maxi(absi(f.x - Board.CAMP.x), absi(f.y - Board.CAMP.y)) > 2, "fire never reaches the camp")
	for p in nests(g):
		g.board.clear_nest(p)
	check(not g.over() and g.can_slay(), "clearing nests does not end the boss stage")
	g.day = 1
	g.points = 3
	g.stock = Vector3i(20, 0, 0)
	g.soldiers = 8
	check(g.slay() and g.dragon == Game.DRAGON_HP - 8 and g.soldiers == 8 - ceili((Game.DRAGON_HP - 8) / 3.0) and not g.over(), "a weak attack wounds the dragon and costs soldiers")
	g.soldiers = g.dragon
	check(g.slay() and g.dragon == 0 and g.board.won and g.duel.lost == 0, "the dragon falls")
	g.start(1, 5)
	for p in nests(g):
		g.board.clear_nest(p)
	g.stock = Vector3i(20, 0, 0)
	g.soldiers = 2
	g.slay()
	check(g.over() and g.board.lost, "losing everyone to the dragon is a loss")

func _turn(g: Game, rng: RandomNumberGenerator, careful: bool) -> void:
	if g.event:
		var open: Array = g.event.choices.filter(g.can_choose)
		g.choose(open[0 if careful else rng.randi_range(0, open.size() - 1)])
	for c in g.board.cells:
		if c.damaged and not c.part() and (careful or rng.randf() < 0.5) and g.repair(c.front):
			return
	if g.count(FARM) == 0 and not plots(g, FARM).is_empty() and g.build(plots(g, FARM)[0], FARM):
		return
	if careful and g.days_to_raid() <= 2:
		# เหลืออาหารไว้บุกรัง ไม่งั้นจ้างจนหมดแล้วไม่มีวันชนะ
		while g.army() < g.raid_force() and g.hire():
			pass
	# มือใหม่จ้างทหารเฉพาะคืนที่มอนสเตอร์จะบุก ตามที่กล่องเตือนบอก แต่พอแค่เท่ามอน
	if not careful and g.days_to_raid() == 0:
		while g.army() < g.raid_force() and g.hire():
			pass
	if careful and g.soldiers < 2:
		g.hire()
	# บอส: คนระวังรอจนแรงพอ มือใหม่ใจร้อนขาดอีกนิดก็สู้
	# หน้าบอสบอกแรงสองฝั่ง ใกล้ประตูเปิดทุกคนจึงเริ่มสะสมทหาร
	if not g.board.boss and g.lair_locks() <= 2 and g.power() < g.foe():
		while g.stock.x >= 9 and g.hire():
			pass
		if g.room() == 0 and not plots(g, BARRACKS).is_empty() and g.build(plots(g, BARRACKS)[0], BARRACKS):
			return
	if g.can_slay() and not g.board.boss:
		var lack := g.foe() - g.power()
		if lack * Game.HIRE_COST.x + Game.SLAY_COST.x <= g.stock.x:
			while g.power() < g.foe() and g.hire():
				pass
		if (g.power() >= g.foe() or (not careful and lack <= 3)) and g.slay():
			return
	if g.stage >= 2 and _town(g, careful):
		return
	if g.over():
		return
	# มือใหม่: บางทีจบวันทั้งที่แต้มเหลือ บางทีแตะมั่ว
	if not careful and rng.randf() < 0.3:
		g.end_day()
		return
	if rush and g.count(FARM) < 5:
		var good := plots(g, FARM)
		good.sort_custom(func(a: Vector2i, b: Vector2i): return g.board.at(a).number > g.board.at(b).number)
		if not good.is_empty() and g.build(good[0], FARM):
			return
	if rush and g.count(STOREHOUSE) < 2 and not plots(g, STOREHOUSE).is_empty() and g.build(plots(g, STOREHOUSE)[0], STOREHOUSE):
		return
	var known := g.board.deduce()
	if not careful and rng.randf() < 0.15:
		var any := cells_where(g, func(h: Game, p: Vector2i): return not h.board.at(p).opened and not h.board.at(p).flagged)
		if not any.is_empty():
			g.explore(any[rng.randi_range(0, any.size() - 1)])
		else:
			g.end_day()
		return
	var goals: Array = known.nests.filter(func(q: Vector2i): return q != g.board.lair() and g.reached(q) and not (g.board.at(q).scouted and g.missing(q)))
	if not goals.is_empty():
		var p: Vector2i = goals[0]
		if not g.board.at(p).flagged:
			g.board.toggle_flag(p)
		var had := g.stock
		g.raid(p)
		if g.stock != had:
			return
	for kind in [SAWMILL, FARM]:
		if g.count(kind) < (4 if kind == FARM else 1) and not plots(g, kind).is_empty() and g.build(plots(g, kind)[-1], kind):
			return
	var day := g.day
	var points := g.points
	for p in known.safe:
		g.explore(p)
		if g.day != day or g.points != points or g.over():
			return
	var options := cells_where(g, func(h: Game, p: Vector2i): return not h.board.at(p).opened)
	if known.safe.is_empty() and not options.is_empty():
		var p := options[rng.randi_range(0, options.size() - 1)]
		if careful and g.use_lantern(p):
			return
		if not careful or g.soldiers >= 3:
			g.explore(p)
			if g.day != day or g.points != points or g.over():
				return
		elif g.hire():
			return
	if g.can_scavenge():
		g.scavenge()
	else:
		g.end_day()
