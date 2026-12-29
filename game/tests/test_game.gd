extends SceneTree
## ทดสอบกติกาและจำลองการเล่น: godot --headless -s tests/test_game.gd

const FARM := CellData.Building.FARM
const SAWMILL := CellData.Building.SAWMILL
const MINE := CellData.Building.MINE
const BARRACKS := CellData.Building.BARRACKS
const GAMES := 40
var fails := 0
var stage := 2 if "stage2" in OS.get_cmdline_user_args() else 1   # แยกด่านจะได้รันพร้อมกันได้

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

func nests(g: Game) -> Array[Vector2i]:
	return cells_where(g, func(h: Game, p: Vector2i): return h.board.at(p).nest)

func closed_safe(g: Game) -> Array[Vector2i]:
	return cells_where(g, func(h: Game, p: Vector2i): return not h.board.at(p).opened and not h.board.at(p).nest)

func _init() -> void:
	if stage == 1:
		_economy()
		_soldiers()
		_raids()
		_lesson()
		_events()
	else:
		_barracks()
		_skeletons()
	var careful := _simulate(true)
	var novice := _simulate(false)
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
	check(g.raid(nest).is_empty() and g.points == 3, "raid needs a flag")
	g.stock.x = 11
	g.explore(nest)
	check(g.soldiers == 2 and g.hurt and g.points == 2 and not g.over(), "hitting a nest costs one soldier")
	check(g.can_raid(nest), "a nest that was hit can be raided")
	var stock := g.stock
	check(not g.raid(nest).is_empty() and g.stock == stock + Game.LOOT - Game.RAID_COST, "raid gives land and loot")
	check(g.board.nests_left() == Board.NEST_COUNT - 1 and g.soldiers == 2 and g.board.at(nest).opened, "nest is gone for good")
	var wrong := closed_safe(g)[0]
	g.board.toggle_flag(wrong)
	g.stock = Vector3i(2, 9, 0)
	check(g.raid(wrong).is_empty() and g.soldiers == 2, "raid needs supplies")
	g.stock.x = 9
	g.raid(wrong)
	check(g.soldiers == 1 and g.board.at(wrong).opened, "raiding a safe cell costs one soldier")
	g.stock = Vector3i(3, 0, 0)
	check(g.hire() and g.soldiers == 2 and not g.hire() and g.soldiers == 2, "hiring costs food")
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
	for p in nests(g):
		if not g.board.at(p).flagged:
			g.board.toggle_flag(p)
		g.stock.x = 9
		g.raid(p)
	check(g.board.won and g.over() and not g.board.lost, "clearing every nest wins")

func _raids() -> void:
	var g := Game.new()
	g.start(4)
	check(g.days_to_raid() == Game.RAID_EVERY - 1, "first raid countdown")
	g.day = Game.RAID_EVERY
	check(g.days_to_raid() == 0, "raid tonight")
	g.soldiers = 20
	g.end_day()
	check(g.report.raid > 0 and g.report.lost == 0 and g.soldiers == 20, "enough soldiers hold the raid")
	check(g.days_to_raid() == Game.RAID_EVERY - 1, "countdown restarts after a raid")
	g.day = Game.RAID_EVERY
	for c in g.board.cells:
		c.monsters = 3 if c.nest else 0
	var force := g.raid_force()
	g.soldiers = force - 1
	g.end_day()
	check(g.report.lost == 1 and g.soldiers == force - 2, "a gap of one costs one soldier")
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
		check(nests(g).any(g.will_sally), "the player is warned before a nest attacks")
		g.end_day()
		check(g.income() == Vector3i.ZERO and g.report.damaged == 1, "full nest damages the farm beside it")
		g.end_day()
		check(g.income() == normal, "farm recovers after a day")
		return
	check(false, "no farm plot beside a nest")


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
	check(g.soldiers >= g.raid_force(), "lesson ends ready for the raid")

## ผู้เล่นจำลอง ใช้เฉพาะข้อมูลที่คนเห็น careful = จ้างทหาร ใช้ตะเกียง และไม่พลาด
func _simulate(careful: bool) -> Dictionary:
	var out := {"won": 0, "lost": 0, "stuck": 0, "days": 0}
	for s in GAMES:
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var g := Game.new()
		g.start(s, stage)
		while not g.over() and g.day < 80:
			_turn(g, rng, careful)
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
			g.stock = Vector3i(9, 9, 0)
			var hidden := g.board.cells.filter(func(c: CellData): return c.nest and not c.scouted).size()
			var nest := g.choose(choice)
			check(g.stock == Vector3i(9, 9, 0) + choice.get("gain", Vector3i.ZERO) - choice.get("cost", Vector3i.ZERO), "event stock " + e.text)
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

## ด่าน 2: เหมือง ค่ายทหาร แล้วคนแคระ คืน true ถ้าใช้แต้มไปแล้ว
func _town(g: Game) -> bool:
	if g.dwarves == 0:
		g.train_dwarf()
	for kind in [MINE, BARRACKS]:
		if g.count(kind) < (1 if kind == MINE else 2) and not plots(g, kind).is_empty() and g.build(plots(g, kind)[0], kind):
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
	check(g.hire() and not g.hire() and g.army() == Game.CAMP_BEDS, "camp has limited beds")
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
	var bones := nests(g).filter(func(p: Vector2i): return g.board.at(p).bones)
	check(bones.size() == Game.SKELETONS, "skeleton nests placed")
	var p: Vector2i = bones[0]
	g.board.toggle_flag(p)
	g.stock = Vector3i(50, 0, 0)
	g.raid(p)
	check(g.repelled and g.board.at(p).nest and g.board.at(p).scouted and g.soldiers == 3 and g.points == 2, "soldiers alone are pushed back but learn the nest")
	g.raid(p)
	check(g.points == 2 and not g.repelled, "a known skeleton nest costs nothing to try")
	g.dwarves = 1
	g.stock = Vector3i(50, 0, 0)
	g.raid(p)
	check(not g.board.at(p).nest and g.stock.z == Game.BONE_LOOT.z and g.dwarves == 1, "a dwarf clears the skeletons")
	g.start(1)
	check(nests(g).all(func(q: Vector2i): return not g.board.at(q).bones), "stage one has no skeletons")

func _turn(g: Game, rng: RandomNumberGenerator, careful: bool) -> void:
	if g.event:
		var open: Array = g.event.choices.filter(g.can_choose)
		g.choose(open[0 if careful else rng.randi_range(0, open.size() - 1)])
	if g.count(FARM) == 0 and g.build(plots(g, FARM)[0], FARM):
		return
	if careful and g.days_to_raid() <= 2:
		while g.army() < g.raid_force() + 1 and g.hire():
			pass
	# มือใหม่จ้างทหารเฉพาะคืนที่มอนสเตอร์จะบุก
	if not careful and g.days_to_raid() == 0 and g.soldiers < g.raid_force():
		g.hire()
	if careful and g.soldiers < 2:
		g.hire()
	if g.stage == 2 and _town(g):
		return
	if g.over():
		return
	# มือใหม่: บางทีจบวันทั้งที่แต้มเหลือ บางทีแตะมั่ว
	if not careful and rng.randf() < 0.3:
		g.end_day()
		return
	var known := g.board.deduce()
	if not careful and rng.randf() < 0.15:
		var any := cells_where(g, func(h: Game, p: Vector2i): return not h.board.at(p).opened and not h.board.at(p).flagged)
		if not any.is_empty():
			g.explore(any[rng.randi_range(0, any.size() - 1)])
		else:
			g.end_day()
		return
	var goals: Array = known.nests.filter(func(q: Vector2i): return g.dwarves > 0 or not (g.board.at(q).scouted and g.board.at(q).bones))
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
	if known.safe.is_empty():
		var options := cells_where(g, func(h: Game, p: Vector2i): return not h.board.at(p).opened)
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
