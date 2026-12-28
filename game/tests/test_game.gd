extends SceneTree
## ทดสอบเศรษฐกิจ: godot --headless -s tests/test_game.gd

const FARM := CellData.Building.FARM
const SAWMILL := CellData.Building.SAWMILL
var fails := 0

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

func _init() -> void:
	_rules()
	var worst := 0
	for s in 500:
		worst = maxi(worst, _no_deadlock(s))
	print("FAILS=", fails, " WORST_DAY=", worst)
	quit(1 if fails else 0)

func _rules() -> void:
	var g := Game.new()
	g.start(1)
	check(not g.can_scavenge(), "scavenge needs an empty stock")
	var before := g.stock
	check(g.build(plots(g, FARM)[0], FARM) and g.stock == before, "first farm is free")
	check(g.points == 2, "build uses a point")
	check(g.build_cost(FARM) == Vector2i(0, 2), "second farm costs wood")
	g.stock = Vector2i.ZERO
	check(not g.build(plots(g, SAWMILL)[0], SAWMILL) and g.points == 2, "refused build is free")
	var got := g.income()
	g.scavenge()
	check(g.stock == Vector2i(1, 1) + got and g.day == 2 and g.points == 3, "scavenge ends the day")
	check([0, 1, 2, 3, 5].map(Game.multiplier) == [1, 1, 2, 3, 3], "multiplier")
	for i in 3:
		g.stock = Vector2i(9, 9)
		g.build(plots(g, FARM)[0], FARM)
	check(g.day == 3 and g.points == 3, "third action ends the day")
	# เปิดเนินเขาได้หีบ
	for s in 50:
		g.start(s)
		var hills := cells_where(g, func(h: Game, p: Vector2i):
			var c := h.board.at(p)
			return c.terrain == CellData.Terrain.HILL and not c.nest and not c.opened)
		if hills.is_empty():
			continue
		g.stock = Vector2i(2, 3)
		g.explore(hills[0])
		check(g.stock == Game.CHEST, "hill costs 2 food 3 wood and gives a chest")
		return
	check(false, "no hill found")

## เล่นมั่ว 60 ครั้ง แล้วดูว่ายังเล่นจนเปิดครบได้เสมอ
func _no_deadlock(s: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var g := Game.new()
	g.start(s)
	var closed := func(h: Game, p: Vector2i): return not h.board.at(p).opened and not h.board.at(p).nest
	for i in 60:
		var kind: int = [0, FARM, SAWMILL][rng.randi_range(0, 2)]
		var options := cells_where(g, closed) if kind == 0 else plots(g, kind)
		if g.over():
			break
		if options.is_empty() or rng.randf() < 0.1:
			g.end_day()
		elif kind == 0:
			g.explore(options[rng.randi_range(0, options.size() - 1)])
		else:
			g.build(options[rng.randi_range(0, options.size() - 1)], kind)
		check(g.stock.x >= 0 and g.stock.y >= 0, "stock never negative")
	while not g.over() and g.day < 200:
		var day := g.day
		var points := g.points
		for kind in [FARM, SAWMILL]:
			if g.count(kind) == 0 and not plots(g, kind).is_empty():
				g.build(plots(g, kind)[0], kind)
		for p in cells_where(g, closed):
			g.explore(p)
		if g.day == day and g.points == points and not g.over():
			if g.can_scavenge():
				g.scavenge()
			else:
				g.end_day()
	check(g.board.won, "seed %d can be finished" % s)
	return g.day
