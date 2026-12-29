extends SceneTree
## ทดสอบกติกาและจำลองการเล่น: godot --headless -s tests/test_game.gd

const FARM := CellData.Building.FARM
const SAWMILL := CellData.Building.SAWMILL
const MINE := CellData.Building.MINE
const BARRACKS := CellData.Building.BARRACKS
const TOWER := CellData.Building.TOWER
const MAGE := CellData.Building.MAGE
const STOREHOUSE := CellData.Building.STOREHOUSE
const BONFIRE := CellData.Building.BONFIRE
const TRAP := CellData.Building.TRAP
const GAMES := 40
var fails := 0
var rush := false   # สร้างฟาร์ม 5 หลังก่อนแล้วไล่บุก
var sweeps := 0
var full := OS.get_cmdline_user_args().has("all")   # เติม all = จำลองมือใหม่กับคนทำฟาร์มรัวด้วย
var stage := int(OS.get_cmdline_user_args()[0].trim_prefix("stage")) if OS.get_cmdline_user_args() else 1   # แยกด่านจะได้รันพร้อมกันได้

func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL ", what)

func cells_where(g: Game, f: Callable) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for p in g.board.land:
		if f.call(g, p):
			out.append(p)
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
	var from := {g.board.camp: g.board.camp}
	var next: Array[Vector2i] = [g.board.camp]
	while not next.is_empty():
		var at: Vector2i = next.pop_front()
		if at in g.board.neighbors(p):
			while at != g.board.camp:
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
		_finds()
		_lesson()
		_events()
		_cards()
		_big_cards()
		_old_save()
		_journal()
		_medals()
	elif stage == 2:
		_barracks()
		_skeletons()
	elif stage == 3:
		_bandits()
	elif stage == 4:
		_cursed()
		_thieves()
		_creeping()
	elif stage == 6:
		_ice()
	else:
		_dragon()
		_save()
		_log()
	var careful := _simulate(true)
	if full and stage == 1:
		rush = true
		var rushed := _simulate(true)
		print("RUSH ", rushed, " days with three raids ", sweeps)
		check(rushed.days >= 12 and sweeps <= GAMES * rushed.days * 0.05, "many farms cannot sweep the map")
	print("CAREFUL ", careful, " fastest day ", sums.get("first"))
	for k in sums:
		if k != "first":
			printraw(k, " ", snappedf(sums[k] / careful.won, 0.1), "  ")
	print("AVG")
	check(careful.stuck == 0, "every game ends")
	check(careful.won > GAMES * 0.6, "careful play usually wins")
	if full:
		var novice := _simulate(false)
		print("NOVICE ", novice)
		check(novice.stuck == 0 and novice.won < careful.won, "careful play beats novice play")
	print("FAILS=", fails)
	quit(1 if fails else 0)

func _economy() -> void:
	_tired()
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

## แรงหมดแล้ววันยังไม่จบ จ้างคนได้ แต่งานที่ใช้แรงทำไม่ได้และไม่เสียของ
func _tired() -> void:
	var g := Game.new()
	g.start(1)
	g.stock = Vector3i(12, 9, 0)
	g.points = 1
	g.hurt = true
	g.repelled = true
	check(g.build(plots(g, FARM)[0], FARM) and not g.hurt and not g.repelled, "building forgets the last fight")
	check(g.points == 0 and g.day == 1, "the day waits when energy runs out")
	var stock := g.stock
	check(g.explore(closed_safe(g)[0]).is_empty() and not g.build(plots(g, FARM)[0], FARM) and g.stock == stock and g.points == 0, "no energy, no work, no cost")
	check(g.hire() and g.day == 1, "hiring still works without energy")
	g.end_day()
	check(g.day == 2 and g.points == Game.POINTS_PER_DAY, "ending the day brings the energy back")

func _soldiers() -> void:
	var g := Game.new()
	g.start(3)
	g.stock = Vector3i(9, 9, 0)
	var nest := nests(g)[0]
	walk(g, nest)
	check(g.can_raid(nest) and not g.board.at(nest).flagged, "a flag is not needed to raid")
	check(not g.can_raid(g.board.camp), "open land cannot be raided")
	g.stock.x = 11
	g.explore(nest)
	check(g.soldiers == 2 and g.hurt and g.points == 2 and not g.over(), "hitting a nest costs one soldier")
	check(g.can_raid(nest), "a nest that was hit can be raided")
	var stock := g.stock
	_luck(g, true)
	g.soldiers = 9
	var fit := g.crew(CellData.Nest.GOBLIN, g.camp_force(nest))
	var paid := g.raid_cost(fit)
	check(paid.x == fit.x and fit.x * 10 == g.camp_force(nest), "food for each soldier who goes")
	check(not g.raid(nest).is_empty() and g.stock == stock + Game.LOOTS[CellData.Nest.GOBLIN] - paid, "raid gives land and loot")
	g.soldiers = 2
	check(g.board.nests_left() == Board.NEST_COUNT - 1 and g.soldiers == 2 and g.board.at(nest).opened, "nest is gone for good")
	var wrong := closed_safe(g)[0]
	walk(g, wrong)
	g.board.toggle_flag(wrong)
	g.stock = Vector3i(1, 9, 0)
	check(g.raid(wrong, Vector2i(1, 0)).is_empty() and g.soldiers == 2, "raid needs supplies")
	check(g.raid(wrong, Vector2i(3, 0)).is_empty(), "nobody can send more than they have")
	g.stock.x = 4
	check(g.raid_cost(Vector2i(2, 0)).x == 4, "the second raid of the day costs more")
	g.raid(wrong, Vector2i(2, 0))
	check(g.soldiers == 2 and not g.hurt and g.stock.x == 0 and g.board.at(wrong).opened, "raiding a safe cell wastes food, not soldiers")
	for army in [9, 1]:
		g.start(3)
		g.soldiers = army
		g.stock = Vector3i(9, 9, 0)
		walk(g, nest)
		g.board.toggle_flag(nest)
		if army == 9:
			_luck(g, false)
			g.raid(nest)
			check(g.soldiers == 8 and g.fell == 1 and not g.board.at(nest).nest, "a won attack may cost a soldier")
		else:
			g.raid(nest)
			check(g.soldiers == 1 and g.repelled and g.board.at(nest).nest and g.board.at(nest).scouted and g.stock.x == 8, "a weak attack is pushed back but the last soldier comes home")
	g.soldiers = 9
	var goblin: int = CellData.Nest.GOBLIN
	check(g.raid_toll(Vector2i(3, 0), goblin, 30) == 0 and g.raid_toll(Vector2i(2, 0), goblin, 50) == 2, "a short party loses more")
	check(g.raid_risk(Vector2i(6, 0), goblin, 30) < g.raid_risk(Vector2i(5, 0), goblin, 30), "a strong party is safer")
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
		g.points = 3
		g.raids_today = 0
		g.raid(p)
	check(not g.over() and g.foe() == Game.BOSSES[1].power - Board.NEST_COUNT * 10 + 10, "clearing every other nest leaves a weak boss")

## บอสด่าน 1: เห็นตั้งแต่แรก ต้องเดินไปถึง ปราบรังแล้วอ่อนลง และแรงไม่พอเสียทหาร
func _boss() -> void:
	var g := Game.new()
	for s in 20:
		g.start(s)
		var lair := g.board.lair()
		check(g.board.at(lair).flagged and maxi(absi(lair.x - g.board.camp.x), absi(lair.y - g.board.camp.y)) >= 4, "the lair is known and far")
		check(not g.can_slay() and not g.slay(), "the boss is out of reach at first")
	var power: int = Game.BOSSES[1].power / 10
	check(g.foe() == power * 10 and g.cleared() == 0, "full strength at first")
	g.board.clear_nest(nests(g)[0])
	check(g.foe() == power * 10 - 10, "each nest cleared weakens the boss")
	walk(g, g.board.lair())
	g.stock = Vector3i(40, 0, 0)
	g.soldiers = 99
	check(g.lair_locks() == Game.LAIR_LOCK - 1 and not g.can_slay() and not g.slay(), "a big army cannot skip the map")
	_unlock(g)
	power = g.foe() / 10
	check(g.lair_locks() == 0 and power * 10 == Game.BOSSES[1].power - Game.LAIR_LOCK * 10, "enough nests open the gate")
	check(g.can_slay() and not g.can_raid(g.board.lair()) and g.raid(g.board.lair()).is_empty(), "the boss is fought, not raided")
	g.soldiers = power - 4
	var loss := g.slay_loss(g.boss_crew())
	var food := g.stock.x
	check(loss == 2 and g.slay() and g.soldiers == power - 6 and not g.over() and g.foe() == power * 10 and g.stock.x == food - power + 4, "a short army loses soldiers and the boss recovers")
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
		var weak := g.power(Vector2i(10, 0))
		if n == 2:
			check(weak == 50 and g.power(Vector2i(0, 10)) == 200, "hammers break the skeleton general")
			g.dwarves = 8
		elif n == 4:
			var by: Vector2i = g.board.neighbors(g.board.lair()).filter(func(q: Vector2i): return g.board.at(q).opened)[0]
			g.board.at(by).building = MAGE
			g.board.at(by).cell = by
			g.board.at(by).front = by
			check(weak == 50 and g.power(Vector2i(10, 0)) == 100, "a mage tower lifts the curse")
		check(g.slay() and g.board.won, "the boss of stage %d falls" % n)

## ตั้งดวงให้การตีฐานครั้งถัดไปเสียหรือไม่เสียทหาร
func _luck(g: Game, good: bool) -> void:
	for s in 100:
		g.luck.seed = s
		if (g.luck.randf() >= Game.STRIKE_RISK) == good:
			g.luck.seed = s
			return

## ก่อกองไฟตรงที่ละลายตัวเลขที่ยังมีหมอกข้าง ๆ ได้มากสุด
func _light_fire(g: Game) -> bool:
	var need := g.board.unread()
	var best := Vector2i(-1, -1)
	var most := 1 if g.board.deduce().safe else 0   # ยังมีช่องปลอดภัยให้ไปต่อ รอให้คุ้มก่อน
	for p in plots(g, BONFIRE):
		var n := need.filter(func(q: Vector2i): return maxi(absi(p.x - q.x), absi(p.y - q.y)) <= Board.FIRE_WARMS).size()
		if n > most:
			most = n
			best = p
	return best.x >= 0 and g.build(best, BONFIRE)

## แดนน้ำแข็ง: ตัวเลขไกลไฟอ่านไม่ได้ กองไฟละลายให้ ไฟดับแล้วกลับเป็นน้ำแข็ง
func _ice() -> void:
	var g := Game.new()
	g.start(3, 6)
	# ช่องนอกเขตอุ่นของค่ายพอดี กับช่องถัดออกไปอีก
	var away := func(p: Vector2i): return maxi(absi(p.x - g.board.camp.x), absi(p.y - g.board.camp.y))
	var spot: Vector2i = g.board.land.filter(func(p: Vector2i): return away.call(p) == 4 and g.board.neighbors(p).any(func(n: Vector2i): return away.call(n) == 5) and g.board.neighbors(p).any(func(n: Vector2i): return away.call(n) == 3))[0]
	var far: Vector2i = g.board.neighbors(spot).filter(func(n: Vector2i): return away.call(n) == 5)[0]
	var near: Vector2i = g.board.neighbors(spot).filter(func(n: Vector2i): return away.call(n) == 3)[0]
	for p in [far, spot]:
		if g.board.at(p).nest:
			g.board.clear_nest(p)
		g.board.at(p).opened = true
		g.board.at(p).terrain = CellData.Terrain.GRASS
	g.board.at(far).number = 1
	check(g.board.warm(near) and not g.board.warm(spot), "the camp warms three cells around")
	check(g.board.frost().has(far) and not g.can_build(spot, FARM) and g.can_build(spot, BONFIRE), "only a bonfire fits on ice")
	g.stock = Vector3i(9, 9, 9)
	g.points = 0
	check(g.build(spot, BONFIRE) and g.points == 0 and g.stock.y == 7, "a bonfire costs wood and no bolt")
	check(g.board.warm(far) and not g.board.frost().has(far) and g.can_build(far, FARM), "a bonfire thaws the ground around it")
	check(g.worth(CellData.Nest.WITCH) == Vector2i(5, 5), "witches resist one fire")
	g.report = {"broken": []}
	g._damage(spot)
	check(not g.board.warm(far) and g.board.at(spot).building == CellData.Building.NONE and g.report.broken == [BONFIRE], "a dead fire lets the ice back")
	for p in g.board.neighbors(g.board.camp).slice(0, 3):
		g.board.at(p).building = BONFIRE
		g.board.at(p).cell = p
		g.board.at(p).front = p
	check(g.worth(CellData.Nest.WITCH) == Vector2i(10, 10), "three fires break the witches")
	g.start(3, 6)
	g.keep()
	var back := Game.new()
	check(back.recall() and back.board.cold, "ice survives a save")
	g.forget()
	g.start(3, 6)
	_unlock(g)
	walk(g, g.board.lair())
	g.dwarves = 30
	g.stock.x = 30
	check(g.can_slay() and g.slay() and g.board.won and not g.board.boss, "the frost king falls like other bosses")

func _unlock(g: Game) -> void:
	while g.lair_locks() > 0:
		g.board.clear_nest(nests(g)[0])

## หมอกมีของ และตีฐานแตกแล้ววันบุกแรงขึ้น
func _finds() -> void:
	var g := Game.new()
	var seen := {}
	for s in 60:
		g.start(s)
		g.points = 1
		var spots := closed_safe(g).filter(func(p: Vector2i): return g.board.at(p).terrain == CellData.Terrain.GRASS)
		if spots.is_empty():
			continue
		var stock := g.stock - g.open_cost(CellData.Terrain.GRASS)
		var men := g.soldiers
		g.explore(spots[0])
		var gain: Vector3i = g.found.get("gain", Vector3i.ZERO)
		check(g.stock == (stock + gain).min(g.capacity()) and g.soldiers == men + g.found.get("soldiers", 0), "what is found is kept")
		check(g.event.is_empty() or g.found.is_empty(), "one surprise at a time")
		seen[str(g.found)] = true
	check(seen.size() == Game.FINDS.size() + 1, "every find turns up, and sometimes nothing")
	g.start(4)
	var before := g.raid_force()
	for i in Game.RAID_PER:
		check(g.raid_force() == before, "raids wait for enough broken nests")
		g.board.clear_nest(nests(g)[0])
	check(g.raid_force() == before + 1, "broken nests bring one more raider")
	g.day = Game.RAID_EVERY * 4
	check(g.raid_force() == Game.STAGES[1].raid.x + Game.STAGES[1].raid.y * 3, "a slow player is not hit twice")

## มอนที่ตีค่ายเริ่มน้อยแล้วเพิ่ม และไม่มีใครพังตึกช่วงต้น
func _pressure() -> void:
	var g := Game.new()
	for n in range(1, Game.LAST_STAGE + 1):
		g.start(4, n)
		var waves := []
		for d in [1, 6, 11, 16]:
			g.day = d
			waves.append(g.raid_force())
		check(waves == [[], [2, 3, 4, 5], [2, 4, 6, 8], [2, 3, 4, 5], [2, 3, 4, 5], [2, 4, 6, 8], [2, 4, 6, 8]][n], "raids grow with the days in stage %d" % n)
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
	g.stock = Vector3i(11, 0, 0)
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
	g.soldiers = 9
	var one := Vector2i(1, 0)
	g.raid(far)
	check(not g.board.at(far).nest and g.raid_cost(one).x == 2, "a path makes it possible")
	g.end_day()
	check(g.raid_cost(one).x == 1, "a new day resets the raid price")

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
			if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not prop.name in ["board", "luck", "cells", "report", "message", "hurt", "fell", "spilled", "repelled", "stolen", "event", "duel", "found"]:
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
			gone += step.get("lost", 0) - step.get("joined", 0)
			if step.do in ["hire", "dwarf"]:
				gone -= 1
			elif step.do in ["event", "card"]:
				gone -= step.soldiers
			elif step.do == "open":
				gone -= step.found[3]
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
				ok = ok and not g.raid(p).is_empty()
			"end":
				ok = g.points == 0
				g.end_day()
			"dark":
				ok = p != Guide.NOWHERE and g.use_lantern(p)
			"hire":
				ok = g.hire()
		check(ok, "lesson step " + what)
		if not ok:
			return
		guide.next()
	check(g.raid_loss() < g.army() and g.days_to_raid() > 0, "lesson ends with an army that survives the raid")

## เซฟเก่าเป็นสี่เหลี่ยมเต็มทุกด่าน ต้องเล่นต่อได้ และแผ่นดินใหม่ต้องกลับมารูปเดิม
func _old_save() -> void:
	var g := Game.new()
	for map in [[], Lands.shape(4, 9)]:
		g.start(9, 4)
		g.board.setup(9, Game.STAGES[4].nests, map)
		g.keep()
		if map.is_empty():   # เซฟเก่าไม่มีรูปแผ่นดิน
			var f := FileAccess.open(Game.SAVE, FileAccess.READ)
			var data: Dictionary = f.get_var()
			f.close()
			data.board.resize(2)
			f = FileAccess.open(Game.SAVE, FileAccess.WRITE)
			f.store_var(data)
			f.close()
		var h := Game.new()
		check(h.recall() and h.board.map == map and h.board.camp == g.board.camp and h.board.lair() == g.board.lair(), "a save keeps its land")
	g.forget()

## ผู้เล่นจำลอง ใช้เฉพาะข้อมูลที่คนเห็น careful = จ้างทหาร ใช้ตะเกียง และไม่พลาด
func _simulate(careful: bool) -> Dictionary:
	var out := {"won": 0, "lost": 0, "stuck": 0, "days": 0}
	for s in GAMES:
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var g := Game.new()
		g.logging = true
		g.start(s, stage)
		var last_nests := g.board.nests_left()
		while not g.over() and g.day < 120:
			var raids_before := g.raids_today
			_turn(g, rng, careful)
			sweeps += int(raids_before == 2 and g.raids_today == 3 and g.board.nests_left() < last_nests)
			last_nests = g.board.nests_left()
			check(g.stock.x >= 0 and g.stock.y >= 0 and g.stock.z >= 0, "stock never negative")
		if g.board.won:
			out.won += 1
			_measure(g)
			out.days += g.day
		elif g.board.lost:
			out.lost += 1
		else:
			out.stuck += 1
			print("STUCK ", s, " food ", g.stock.x, "/", g.capacity().x, " income ", g.income(), " army ", g.army(), "/", g.beds(), " raid ", g.raid_force(), " foe ", g.foe(), " seals ", g.board.seals().map(func(p: Vector2i): return [g.reached(p), g.camp_force(p)]), " known ", g.board.deduce().nests.size(), " safe ", g.board.deduce().safe.size())
	if out.won > 0:
		out.days /= out.won
	return out

## ค่าเฉลี่ยของเกมที่ชนะ ไว้ดูสมดุล (18 วินาทีต่อเทียน มาจาก log ของเจ้าของ)
var sums := {}
func _measure(g: Game) -> void:
	for id in Medals.earned(g):
		sums["medal_" + id] = sums.get("medal_" + id, 0.0) + 1.0
	var r := {"minutes": 0.0, "raids": 0, "sent": 0, "back": 0, "lost_attack": 0, "lost_night": 0, "lost_open": 0, "lost_boss": 0, "hired": 0, "spilled": 0, "boss_party": 0, "army": g.army()}
	for step in g.diary:
		if step.do in ["open", "build", "raid", "boss", "repair"]:
			r.minutes += 0.3
		match step.do:
			"raid":
				r.raids += 1
				r.sent += step.sent[0] + step.sent[1]
				r.back += int(step.got == "back")
				r.lost_attack += step.lost
			"night":
				r.lost_night += step.lost
				r.spilled += step.spilled[0]
			"open":
				r.lost_open += step.lost
			"boss":
				r.lost_boss += step.lost
				r.boss_party = step.sent[0] + step.sent[1]
			"hire", "dwarf":
				r.hired += 1
	r.first = g.day if not sums.has("first") else mini(g.day, sums.first)
	for k in r:
		sums[k] = r[k] if k == "first" else sums.get(k, 0.0) + r[k]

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
	if careful and g.board.boss and g.board.seals().size() <= 1 and g.capacity().x < 20 and not plots(g, STOREHOUSE).is_empty() and g.build(plots(g, STOREHOUSE)[0], STOREHOUSE):
		return true
	if g.board.boss and g.can_slay():
		_recruit(g, CellData.Nest.GOBLIN, g.foe() - g.towers())
		var party := _paid(g, g.boss_crew())
		var ready := g.slay_loss(party) * 2 <= g.army() or g.room() == 0 if careful else g.power(party) >= 60
		if ready and party != Vector2i.ZERO and g.slay(party):
			return true
	if g.dwarves == 0:
		g.train_dwarf()
	var want := {MINE: 1, BARRACKS: 2 + int(g.lair_locks() <= 4 and g.room() == 0), TOWER: 0 if g.stage < 5 else 2, MAGE: int(g.stage in [4, 5])}
	for kind in want:
		if g.count(kind) < want[kind] and not plots(g, kind).is_empty() and g.build(plots(g, kind)[0], kind):
			return true
	return false

## สร้างหอจอมเวทให้ช่องนี้อยู่ในเขต
func _bless(g: Game, p: Vector2i) -> bool:
	if g.blessed(p):
		return false
	var near := plots(g, MAGE).filter(func(q: Vector2i): return maxi(absi(p.x - q.x), absi(p.y - q.y)) <= Game.MAGE_RANGE)
	return not near.is_empty() and g.build(near[0], MAGE)

## ของเฉพาะด่าน: กับดักบนรอยเท้า และหอกันหมอกเมื่อจะเสียหลายช่อง
func _guard(g: Game) -> bool:
	if g.trail and g.days_to_thief() <= 1 and not g.trail.any(func(p: Vector2i): return g.board.at(p).building == TRAP):
		var spots := g.trail.filter(func(p: Vector2i): return g.can_build(p, TRAP))
		if not spots.is_empty() and g.build(spots[-1], TRAP):
			return true
	return g.creep.size() > 4 and g.count(MAGE) < 3 and _bless(g, g.creep[0])

## รับคนที่ชนะทางจนพลังทั้งค่ายถึงเป้า เหลืออาหารไว้ให้กองที่จะออกไป
func _recruit(g: Game, kind: int, force: int, at := Game.NOWHERE) -> void:
	var each := g.worth(kind, at)
	while g.might(Vector2i(g.soldiers, g.dwarves), kind, at) < force:
		var party := g.crew(kind, force, at)
		var left := g.stock.x - party.x - party.y - 1
		if not (each.y > each.x and left >= Game.DWARF_COST.x and g.train_dwarf()) and not (left >= g.hire_cost().x and (each.x >= 10 or g.dwarves > 0) and g.hire()):
			return

## กองที่อาหารตอนนี้พอเลี้ยง
func _paid(g: Game, party: Vector2i) -> Vector2i:
	while party.x + party.y > g.stock.x:
		party -= Vector2i(1, 0) if party.x > 0 else Vector2i(0, 1)
	return party

## การ์ดแจกสายละใบเมื่อตีรังแตกครบ และทุกใบให้ผลตามที่เขียน
func _cards() -> void:
	var g := Game.new()
	g.start(3)
	for i in 2:
		g.board.clear_nest(nests(g)[0])
	g._deal()
	check(g.offer.is_empty(), "no card before three nests")
	g.board.clear_nest(nests(g)[0])
	g._deal()
	check(g.offer.size() == 3 and g.offer.map(func(id: String): return Game.CARDS[id].path) == ["นักรบ", "ช่างเมือง", "ผู้ถือตะเกียง"], "one card from each path")
	check(not g.pick_card("nothing") and g.offer.size() == 3, "only an offered card can be taken")
	var first: String = g.offer[0]
	check(g.pick_card(first) and g.cards == [first] and g.offer.is_empty(), "one pick for three nests")
	while g.cleared() < 9:
		g.board.clear_nest(nests(g)[0])
	g._deal()
	check(not first in g.offer and g.pick_card(g.offer[1]) and g.offer.size() == 3 and g.pick_card(g.offer[2]), "late picks are not lost and never repeat")
	g._deal()
	check(g.cards.size() == 3 and g.offer.is_empty(), "three cards at most")
	g.start(3)
	g.cards = ["wall", first]
	g.keep()
	var old := Game.new()
	check(old.recall() and old.cards == [first], "cards that no longer exist leave old saves")
	g.forget()

## การ์ดที่เปลี่ยนวิธีเล่น ให้ผลตามที่เขียนบนการ์ด
func _big_cards() -> void:
	var g := Game.new()
	var take := func(id: String):
		g.start(3)
		g.stock = Vector3i(12, 9, 0)
		g.offer = [id]
		g.pick_card(id)
	take.call("fourth")
	check(g.points == 4 and g.daily() == 4, "fourth bolt now")
	g.end_day()
	check(g.points == 4, "fourth bolt every day")
	take.call("eternal")
	g.end_day()
	check(g.lanterns == Game.START_LANTERNS + 1, "a lantern every morning")
	take.call("veteran")
	g.soldiers = 6
	check(g.worth(CellData.Nest.GOBLIN) == Vector2i(15, 15) and g.upkeep() == 6, "veterans hit harder and eat double")
	take.call("vault")
	g._gain(Vector3i(500, 0, 0))
	check(g.stock.x == 512 and g.spilled == Vector3i.ZERO, "nothing spills")
	take.call("crew")
	g.points = 0
	check(g.build(plots(g, FARM)[0], FARM) and g.points == 0 and g.explore(closed_safe(g)[0]).is_empty(), "building is free, exploring is not")
	take.call("bounty")
	g.stock = Vector3i.ZERO
	g.build(plots(g, FARM)[0], FARM)
	check(g.stock.x == g.income().x * 3, "three harvests at once")
	take.call("rampart")
	g.points = 9
	var before := g.raid_force()
	for i in 3:
		g.stock.y = 9
		g.build(plots(g, FARM)[0], FARM)
	check(g.raid_force() == before - 1, "three buildings hold one enemy")
	take.call("ghost")
	var nest := nests(g)[0]
	g.explore(nest)
	check(g.soldiers == Game.START_SOLDIERS and not g.hurt and g.board.at(nest).scouted, "sneaking loses nobody")
	take.call("guide")
	var spot := closed_safe(g)[0]
	g.explore(spot)
	check(g.board.neighbors(spot).all(func(p: Vector2i): return g.board.at(p).opened or g.board.at(p).nest) and g.board.nests_left() == Board.NEST_COUNT, "light opens the safe land around")
	take.call("rush")
	nest = nests(g)[0]
	walk(g, nest)
	g.soldiers = 9
	g.points = 0
	g.raid(nest)
	check(not g.board.at(nest).nest and g.points == 0 and not g.raid_free(), "the first raid is free")
	take.call("captive")
	_luck(g, true)
	nest = nests(g)[0]
	walk(g, nest)
	g.soldiers = 9
	g.raid(nest)
	check(g.soldiers == 10 - g.fell, "a captive joins")
	for s in 20:
		g.start(s)
		var pair := nests(g).filter(func(p: Vector2i): return p != g.board.lair() and g.board.neighbors(p).any(func(n: Vector2i): return g.board.at(n).nest and n != g.board.lair()))
		if pair.is_empty():
			continue
		g.cards = ["fire"]
		g.soldiers = 20
		g.stock.x = 50
		walk(g, pair[0])
		var had := g.board.nests_left()
		g.raid(pair[0])
		check(g.board.nests_left() <= had - 2 and g.board.lair() != Game.NOWHERE, "fire spreads but spares the boss")

func _medals() -> void:
	var had: Array = Menu.setting("medals", "got", [])
	Menu.save_setting("medals", "got", [])
	var g := Game.new()
	g.logging = true
	g.start(3)
	g.day = Medals.FAST + 1
	g._note("open", {"lost": 1})
	g._note("lantern")
	check(Medals.collect(g).is_empty(), "no medal without a win")
	g.board.won = true
	var got := Medals.earned(g)
	check("king" in got and "shield" in got and "siege" in got, "a win earns what it did")
	check(not "swift" in got and not "eagle" in got and not "dark" in got and not "trap" in got, "and nothing it did not")
	Medals.collect(g)
	check(Medals.collect(g).is_empty() and "king" in Medals.found(), "a medal is new only once")
	g.diary = []
	check(Medals.earned(g).is_empty(), "a cleared diary proves nothing")
	Menu.save_setting("medals", "got", had)
	for stage in range(1, Game.LAST_STAGE + 1):
		g.start(3, stage)
		for tab in 3:
			var pages := Handbook.pages(g, tab)
			check(pages.size() in range(3, 9), "the handbook fits one screen")
			for page in pages:
				check(page.size() == 4 and UiKit.icon(page[0]) != null, "every entry has a picture and two lines")

func _journal() -> void:
	var had: int = Journal.found()
	Menu.save_setting("journal", "pages", 0)
	var g := Game.new()
	g.start(3)
	g.board.lost = true
	check(Journal.collect(g) == 0, "an early loss finds nothing")
	for i in Journal.NEED:
		g.board.clear_nest(nests(g)[0])
	check(Journal.collect(g) == 1 and Journal.found() == 1, "a brave loss finds a page")
	g.board.won = true
	check(Journal.collect(g) == 2 and not Journal.full(), "a win finds two")
	Menu.save_setting("journal", "pages", Journal.PAGES.size() - 1)
	check(Journal.collect(g) == 1 and Journal.full(), "the journal can be finished")
	Menu.save_setting("journal", "pages", had)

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
	check(used.all(func(p: Vector2i): return not g.can_build(p, FARM) and p != g.board.camp), "covered cells are taken")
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
	check(Vector2i(g.worth(CellData.Nest.SKELETON)) == Vector2i(5, 20) and g.suspects(p) == [] or CellData.Nest.SKELETON in g.suspects(p), "the numbers never rule out the truth")
	g.raid(p)
	check(g.repelled and g.fell > 0 and g.soldiers == 3 - g.fell and g.board.at(p).nest and g.suspects(p) == [CellData.Nest.SKELETON] and g.points == 2, "swords fail against bones but learn the nest")
	g.dwarves = 4
	g.soldiers = 4
	g.stock = Vector3i(50, 0, 0)
	var party := g.crew(g.worst(p), g.camp_force(p))
	check(party.x == 0 and party.y == ceili(g.camp_force(p) / 20.0), "dwarves go first against bones")
	_luck(g, true)
	g.raid(p)
	check(not g.board.at(p).nest and g.stock.z == Game.LOOTS[CellData.Nest.SKELETON].z and g.dwarves == 4, "dwarves clear the skeletons")
	g.start(1, 3)
	g.dwarves = 4
	check(g.crew(CellData.Nest.BANDIT, 30) == Vector2i(3, 0), "soldiers go first against bandits")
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
	g.stock = Vector3i(9, 9, 9)
	for i in 2:
		g.build(plots(g, TOWER)[0], TOWER)
	check(g.count(TOWER) == 3 and g.raid_force() == force - force / 2, "towers never hold more than half")
	for c in g.board.cells:
		c.damaged = c.building == TOWER
	check(g.raid_force() == force, "a damaged tower does not help")

## ด่าน 3: รอยเท้าบอกทาง กับดักจับโจร ไม่มีกับดักของหาย
func _thieves() -> void:
	var g := Game.new()
	for s in 30:
		g.start(s, 3)
		check(not g.trail.is_empty() and g.board.neighbors(g.board.camp).has(g.trail[-1]) and g.board.neighbors(g.trail[0]).any(func(n: Vector2i): return not g.board.at(n).opened), "the trail runs from the fog to the camp")
		check(range(g.trail.size() - 1).all(func(i: int): return g.board.neighbors(g.trail[i]).has(g.trail[i + 1])) and g.trail.any(func(p: Vector2i): return g.can_build(p, TRAP)), "the trail is walkable and can be trapped")
	g.day = Game.THIEF_EVERY
	g.stock = Vector3i(9, 8, 2)
	g.keep()
	var back := Game.new()
	check(back.recall() and back.trail == g.trail, "footprints survive a save")
	g.forget()
	g.end_day()
	check(not g.report.caught and g.report.taken == Vector3i(ceili((9 + g.report.got.x - g.report.eaten) / float(Game.THIEF_SHARE)), 2, 1) and g.trail, "thieves take a quarter and a new trail appears")
	g.day = Game.THIEF_EVERY
	g.stock = Vector3i(5, 5, 0)
	var spot: Vector2i = g.trail.filter(func(p: Vector2i): return g.can_build(p, TRAP))[0]
	g.points = 3
	check(g.build(spot, TRAP), "trap set")
	var wood := g.stock.y
	g.end_day()
	check(g.report.caught and g.report.taken == Vector3i.ZERO and g.stock.y >= wood and g.stock.z == Game.CAUGHT.z and g.board.at(spot).building == CellData.Building.NONE, "a trap catches them once")
	check(g.jailed == 1 and g.raid_force() == Game.STAGES[3].raid.x - 1, "a caught thief means one raider less")
	for p in of_kind(g, CellData.Nest.BANDIT):
		g.board.clear_nest(p)
	check(g._next_trail().is_empty(), "no bandits, no thieves")
	g.start(3, 1)
	check(g.trail.is_empty() and g.creep.is_empty(), "only their own stages")

## ด่าน 4: หมอกกลืนเฉพาะช่องที่เตือน เว้นเขตหอจอมเวท
func _creeping() -> void:
	var g := Game.new()
	g.start(4, 4)
	# เพิ่งเริ่ม เปิดได้ไม่กี่ช่อง หมอกต้องไม่กลืนหมด
	var out := func() -> int: return cells_where(g, func(h: Game, p: Vector2i): return h.board.at(p).opened and h.board.steps[p] > 1).size()
	for p in closed_safe(g).filter(func(q: Vector2i): return g.board.steps[q] <= 3):
		g.board.open(p)
	check(g._next_creep().size() * 2 < out.call(), "early fog leaves most of the land")
	for p in closed_safe(g).slice(0, 60):
		g.board.open(p)
	g.creep = g._next_creep()
	check(g.creep.size() == Game.CREEP_LEAST + 6 and g.creep.all(func(p: Vector2i): return g.board.at(p).opened), "fog aims at open land only")
	g.day = Game.CREEP_EVERY
	var aimed := g.creep.duplicate()
	g.end_day()
	check(g.report.crept == aimed.size() and aimed.all(func(p: Vector2i): return not g.board.at(p).opened and g.board.at(p).scouted), "cursed fog swallows what it showed")
	g.day = Game.CREEP_EVERY
	aimed = g.creep.duplicate()
	var c := g.board.at(aimed[0])
	c.opened = true
	c.building = MAGE
	c.cell = aimed[0]
	c.front = aimed[0]
	var safe := aimed.filter(g.blessed)
	g.end_day()
	check(safe.size() > 1 and safe.all(func(p: Vector2i): return g.board.at(p).opened) and g.report.crept == aimed.size() - safe.size(), "a mage tower holds the fog back")
	for p in of_kind(g, CellData.Nest.CURSED):
		g.board.clear_nest(p)
	check(g._next_creep().is_empty(), "no cursed nests, no fog")

func _cursed() -> void:
	var g := Game.new()
	var p := Game.NOWHERE
	for s in 40:   # หากระดานที่มีฐานต้องสาปซึ่งเดินถึงโดยไม่มีฐานอื่นขวางทาง
		g.start(s, 4)
		for q in of_kind(g, CellData.Nest.CURSED):
			if p == Game.NOWHERE:
				walk(g, q)
				if g.reached(q):
					p = q
		if p != Game.NOWHERE:
			break
	g.board.reveal_nest(p)
	for q in g.board.neighbors(p):   # มีที่ว่างข้างฐานให้สร้างหอ
		if g.board.at(q).opened:
			g.board.at(q).terrain = CellData.Terrain.GRASS
	g.stock = Vector3i(30, 30, 30)
	g.soldiers = 6
	check(g.might(Vector2i(6, 0), CellData.Nest.CURSED) == 30, "cursed knights halve an army without a mage tower")
	var far := p + Vector2i(9, 9)
	check(not g.blessed(p), "no tower, no blessing")
	check(_bless(g, p) and g.lanterns == 4 and g.might(Vector2i(6, 0), CellData.Nest.CURSED, p) == 60, "a mage tower gives a lantern and lifts the curse nearby")
	check(not g.blessed(far) and g.might(Vector2i(6, 0), CellData.Nest.CURSED, far) == 30, "but not far away")
	_luck(g, true)
	g.raid(p)
	check(not g.board.at(p).nest and g.soldiers == 7, "a freed knight joins")

func _dragon() -> void:
	var g := Game.new()
	for s in 20:
		g.start(s, 5)
		var seals := g.board.seals()
		check(seals.size() == Game.SEALS, "three seals")
	check(not g.can_slay() and not g.slay(), "seals protect the dragon")
	for p in closed_safe(g):
		g.board.open(p)
	g.fire_at = g.board.land.filter(func(p: Vector2i): return g.board.steps[p] == 5)[0]
	g.day = Game.FIRE_EVERY
	var burned := g.board.neighbors(g.fire_at).filter(func(p: Vector2i): return g.board.at(p).opened)
	g.end_day()
	check(not burned.is_empty() and burned.all(func(p: Vector2i): return not g.board.at(p).opened and g.board.at(p).scouted), "fire brings the fog back but the land is known safe")
	for i in 200:
		var f := g._next_fire()
		check(maxi(absi(f.x - g.board.camp.x), absi(f.y - g.board.camp.y)) > 2, "fire never reaches the camp")
	for p in nests(g):
		g.board.clear_nest(p)
	check(not g.over() and g.can_slay(), "clearing nests does not end the boss stage")
	g.day = 1
	g.points = 3
	g.stock = Vector3i(20, 0, 0)
	g.soldiers = 8
	check(g.slay() and g.dragon == Game.DRAGON_HP - 80 and g.soldiers == 8 - ceili((Game.DRAGON_HP - 80) / 30.0) and not g.over(), "a weak attack wounds the dragon and costs soldiers")
	g.soldiers = g.dragon / 10
	g.stock.x = g.soldiers
	check(g.slay() and g.dragon == 0 and g.board.won and g.duel.lost == 0, "the dragon falls")
	check(g.crew(CellData.Nest.GOBLIN, -10) == Vector2i(1, 0), "someone always goes, even when towers are enough")
	g.start(1, 5)
	for p in nests(g):
		g.board.clear_nest(p)
	g.stock = Vector3i(20, 0, 0)
	g.soldiers = 2
	g.slay()
	check(g.over() and g.board.lost, "losing everyone to the dragon is a loss")

func _turn(g: Game, rng: RandomNumberGenerator, careful: bool) -> void:
	if g.offer:
		g.pick_card(g.offer[rng.randi_range(0, g.offer.size() - 1)])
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
	if g.points == 0:   # แรงหมด จ้างคนเสร็จแล้วจบวันเอง
		g.end_day()
		return
	# บอส: คนระวังรอจนแรงพอ มือใหม่ใจร้อนขาดอีกนิดก็สู้
	# หน้าบอสบอกแรงสองฝั่ง ใกล้ประตูเปิดทุกคนจึงเริ่มสะสมทหาร
	if not g.board.boss and g.lair_locks() <= 2:
		var kind: int = Game.BOSSES[g.stage].kind
		if kind == CellData.Nest.CURSED and _bless(g, g.board.lair()):
			return
		if g.income().x < g.upkeep() and not plots(g, FARM).is_empty() and g.build(plots(g, FARM)[-1], FARM):   # ทัพใหญ่กินเกินที่ฟาร์มให้
			return
		_recruit(g, kind, g.foe() - g.towers(), g.board.lair())
		if g.can_slay():
			var party := _paid(g, g.boss_crew())
			var lack := g.foe() - g.power(party)
			if (lack <= 0 or (not careful and lack <= 30)) and g.slay(party):
				return
		if g.room() == 0 and not plots(g, BARRACKS).is_empty() and g.build(plots(g, BARRACKS)[0], BARRACKS):
			return
		if g.capacity().x < 18 and not plots(g, STOREHOUSE).is_empty() and g.build(plots(g, STOREHOUSE)[0], STOREHOUSE):
			return
	if careful and _guard(g):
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
	if g.board.cold and _light_fire(g):
		return
	var known := g.board.deduce()
	if not careful and rng.randf() < 0.15:
		var any := cells_where(g, func(h: Game, p: Vector2i): return not h.board.at(p).opened and not h.board.at(p).flagged)
		if not any.is_empty():
			g.explore(any[rng.randi_range(0, any.size() - 1)])
		else:
			g.end_day()
		return
	var goals: Array = known.nests.filter(func(q: Vector2i): return q != g.board.lair() and g.reached(q))
	# ด่านมังกรต้องหาผนึก ฐานที่ตัวเลขบอกว่าไม่ใช่ก็อบลินหรือผนึกจึงไว้ทีหลัง
	var order := func(p: Vector2i): return g.camp_force(p) + (100 if g.board.boss and not CellData.Nest.GOBLIN in g.suspects(p) else 0)
	goals.sort_custom(func(a: Vector2i, b: Vector2i): return order.call(a) < order.call(b))
	for p in goals:
		var kind := g.worst(p)
		var force := g.camp_force(p)
		if careful and kind == CellData.Nest.CURSED and p == goals[0] and _bless(g, p):
			return
		if careful and p == goals[0]:
			_recruit(g, kind, force, p)
		var party := g.crew(kind, force, p)
		if careful and g.might(party, kind, p) < force or not g.can_pay(g.raid_cost(party)):
			continue
		if not g.board.at(p).flagged:
			g.board.toggle_flag(p)
		g.raid(p, party)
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
