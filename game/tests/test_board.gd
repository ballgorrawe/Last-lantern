extends SceneTree
## ทดสอบกติกา: godot --headless -s tests/test_board.gd

func _init() -> void:
	var fails := 0
	for s in 2000:
		var b := Board.new()
		b.setup(s)
		var nests := 0
		for c in b.cells:
			if c.nest:
				nests += 1
			if c.nest and c.opened:
				fails += 1
		if nests != Board.NEST_COUNT or not b.at(Board.CAMP).opened or b.lost:
			fails += 1
		for y in Board.SIZE:
			for x in Board.SIZE:
				var p := Vector2i(x, y)
				if not b.at(p).nest:
					b.open(p)
		if not b.won or b.lost:
			fails += 1
		b.setup(s)
		for i in b.cells.size():
			if b.cells[i].nest:
				b.open(Vector2i(i % Board.SIZE, i / Board.SIZE))
				break
		if not b.lost:
			fails += 1
	var v := BoardView.new()
	for y in Board.SIZE:
		for x in Board.SIZE:
			var p := Vector2i(x, y)
			if v.cell_at(v.top_of(p) + Vector2(0, BoardView.HALF_H)) != p:
				fails += 1
	v.free()
	print("FAILS=", fails)
	quit(1 if fails else 0)
