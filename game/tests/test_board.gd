extends SceneTree
## ทดสอบกติกา: godot --headless -s tests/test_board.gd

func _init() -> void:
	var fails := 0
	for s in 60:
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
		# เริ่มแค่แคมป์ 3x3 และคิดออกได้อย่างน้อย 1 ช่อง
		if b.safe_left() != Board.SIZE * Board.SIZE - 9 - Board.NEST_COUNT or b.deduce().safe.is_empty():
			fails += 1
		# คำใบ้ต้องไม่ผิด ทั้งตอนเริ่มและระหว่างเปิด
		while true:
			var known := b.deduce()
			for p in known.nests:
				if not b.at(p).nest:
					fails += 1
			for p in known.safe:
				if b.at(p).nest:
					fails += 1
			if known.safe.is_empty():
				break
			b.open(known.safe[0])
		for y in Board.SIZE:
			for x in Board.SIZE:
				var p := Vector2i(x, y)
				if not b.at(p).nest:
					b.open(p)
		if b.safe_left() != 0:
			fails += 1
		if b.kinds_near(Vector2i(5, 5)).size() != b.at(Vector2i(5, 5)).number:
			fails += 1
		# ยึดรังทีละรัง ตัวเลขต้องตรงกับรังที่เหลือเสมอ
		b.setup(s)
		for i in b.cells.size():
			if b.cells[i].nest:
				b.clear_nest(Vector2i(i % Board.SIZE, i / Board.SIZE))
				if s < 10 and not _numbers_match(b):
					fails += 1
		if not b.won or b.nests_left() != 0:
			fails += 1
		b.setup(s)
		for i in b.cells.size():
			if b.cells[i].nest:
				var nest := Vector2i(i % Board.SIZE, i / Board.SIZE)
				if not b.open(nest).is_empty() or b.cells[i].opened or not b.cells[i].scouted:
					fails += 1
				b.toggle_flag(nest)
				if not b.cells[i].flagged:
					fails += 1
				break
	var v := BoardView.new()
	for y in Board.SIZE:
		for x in Board.SIZE:
			var p := Vector2i(x, y)
			if v.cell_at(v.top_of(p) + Vector2(0, BoardView.HALF_H)) != p:
				fails += 1
	v.free()
	for scene: String in Story.TALES:
		if not Story.AIR.has(Story.PLACES.get(scene, Story.PLACES.get(scene.left(2)))):
			print("no place for ", scene)
			fails += 1
		for i in Story.TALES[scene].size():
			if not ResourceLoader.exists("res://assets/audio/voice/%s_%d.wav" % [scene, i]):
				print("no voice for ", scene, " line ", i)
				fails += 1
	for scene in Story.CHOICES:
		for pick in 2:
			if not Story.TALES.has(scene + "ab"[pick]) or not Game.CARDS.has(Game.SPOILS[int(scene.substr(1)) + 1][pick]):
				print("choice without an answer or a gift ", scene, pick)
				fails += 1
	for line: String in Story.FACES:
		var bits := line.split("_")
		var who: String = Story.FACES[line]
		if Story.TALES[bits[0]][int(bits[1])][0] != who.get_slice("_", 0) or not UiKit.ICONS.has(who):
			print("wrong face for ", line)
			fails += 1
	for film in Cutscene.FILMS:
		for shot in Cutscene.FILMS[film]:
			if not ResourceLoader.exists("res://assets/backgrounds/story_%s.jpg" % shot.place) or not Motes.KINDS.has(shot.motes):
				print("broken shot in ", film)
				fails += 1
			for c: Array in shot.cast:
				if c[0] != "spared" and not ResourceLoader.exists("res://assets/%s.png" % UiKit.ICONS.get(c[0], "icons/" + c[0])):
					print("no picture for ", c[0], " in ", film)
					fails += 1
	print("FAILS=", fails)
	quit(1 if fails else 0)

func _numbers_match(b: Board) -> bool:
	for y in Board.SIZE:
		for x in Board.SIZE:
			var p := Vector2i(x, y)
			var near := b.neighbors(p).filter(func(n: Vector2i): return b.at(n).nest).size()
			if near != b.at(p).number or (b.at(p).opened and b.at(p).nest):
				return false
	return true
