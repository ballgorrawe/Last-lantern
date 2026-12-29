extends SceneTree
## ลบวงพื้นใต้เท้าออกจากรูปตัวละคร แล้ววาดเงานุ่มแทน ไล่ลบจากขอบนอกเข้ามาจนชนเส้นขอบดำของตัวละคร
## รันครั้งเดียวกับรูปที่ยังมีวงพื้น: godot --headless -s art_source/feet.gd -- ชื่อรูปใหม่ (ไม่ใส่ชื่อ = ทุกรูป)
# ชื่อรูป: [แถวแรกที่มีวงพื้น, ความสว่างที่ถือว่าเป็นเส้นขอบ]
const PICTURES := {
	"knight": [205, 0.24], "girl": [205, 0.24], "dwarf": [205, 0.24], "refugee": [205, 0.24], "goblin": [198, 0.24],
	"bandit": [198, 0.24], "skeleton": [206, 0.24], "cursed": [208, 0.16], "goblin_king": [200, 0.24], "skeleton_general": [200, 0.24],
	"bandit_chief": [208, 0.24], "black_knight": [208, 0.16], "farmer": [200, 0.24], "lumberjack": [208, 0.24], "guard": [205, 0.24],
	"goblin_king_attack": [205, 0.24], "skeleton_general_attack": [200, 0.24], "bandit_chief_attack": [208, 0.24], "black_knight_attack": [208, 0.16],
}

# รูปที่ไม่มีวงพื้นอยู่แล้ว ใส่แค่เงา
const BARE := ["soldier", "soldier_attack", "soldier_walk0", "soldier_walk1", "goblin_attack", "goblin_walk0", "goblin_walk1", "dwarf_attack",
	"dwarf_walk0", "dwarf_walk1", "skeleton_attack", "skeleton_walk0", "skeleton_walk1", "bandit_attack", "cursed_attack",
	"soldier_walk2", "soldier_walk3", "dwarf_walk2", "dwarf_walk3", "girl_sad", "girl_shock", "girl_smile", "girl_firm",
	"knight_raise", "knight_bow", "refugee_fear", "refugee_glad"]

func _init() -> void:
	var only := OS.get_cmdline_user_args()
	for id: String in PICTURES:
		if only and not id in only:
			continue
		var path := "res://assets/characters/%s.png" % id
		var pic := Image.load_from_file(path)
		pic.convert(Image.FORMAT_RGBA8)
		_clean(pic, PICTURES[id][0], PICTURES[id][1])
		_shade(pic, PICTURES[id][0]).save_png(path)
	for id: String in BARE:
		if only and not id in only:
			continue
		var path := "res://assets/characters/%s.png" % id
		var pic := Image.load_from_file(path)
		pic.convert(Image.FORMAT_RGBA8)
		_shade(pic, 225).save_png(path)
	quit()

func _clean(pic: Image, from: int, dark: float) -> void:
	var side := pic.get_width()
	# เส้นขอบขาดเป็นช่วง ๆ จึงขยายเส้นออก 1 จุดเพื่ออุดช่อง
	var line := {}
	for y in range(from - 1, side):
		for x in side:
			var c := pic.get_pixel(x, y)
			if c.a > 0.5 and c.get_luminance() < dark:
				line[Vector2i(x, y)] = true
	var wall := line.duplicate()
	for p: Vector2i in line:
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			wall[p + way] = true
	var gone := {}
	var next: Array[Vector2i] = []
	for y in range(from, side):
		for x in side:
			if pic.get_pixel(x, y).a < 0.1:
				next.append(Vector2i(x, y))
				gone[Vector2i(x, y)] = true
	while next:
		var p: Vector2i = next.pop_back()
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var q := p + way
			if q.x < 0 or q.x >= side or q.y < from or q.y >= side or gone.has(q):
				continue
			if wall.has(q):
				continue
			gone[q] = true
			next.append(q)
	var rim := {}   # พื้นที่ติดเส้นขอบด้านนอก
	for p: Vector2i in gone:
		for x in [-1, 0, 1]:
			for y in [-1, 0, 1]:
				var q := p + Vector2i(x, y)
				if not line.has(q) and q.y >= from and q.x >= 0 and q.x < side and q.y < side:
					rim[q] = true
	gone.merge(rim)
	for p: Vector2i in gone:
		pic.set_pixelv(p, Color.TRANSPARENT)
	_keep_biggest(pic)

## เศษเงาและหินที่หลุดจากตัว ลบทิ้ง
func _keep_biggest(pic: Image) -> void:
	var side := pic.get_width()
	var seen := {}
	var best: Array[Vector2i] = []
	var all: Array = []
	for i in side * side:
		var start := Vector2i(i % side, i / side)
		if seen.has(start) or pic.get_pixelv(start).a < 0.1:
			continue
		var part: Array[Vector2i] = [start]
		seen[start] = true
		var at := 0
		while at < part.size():
			var p := part[at]
			at += 1
			for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var q := p + way
				if q.x >= 0 and q.y >= 0 and q.x < side and q.y < side and not seen.has(q) and pic.get_pixelv(q).a >= 0.1:
					seen[q] = true
					part.append(q)
		all.append(part)
		if part.size() > best.size():
			best = part
	for part: Array in all:
		if part != best and part[0].y > side * 0.7:
			for p: Vector2i in part:
				pic.set_pixelv(p, Color.TRANSPARENT)

func _shade(pic: Image, from: int) -> Image:
	var side := pic.get_width()
	var feet := pic.get_region(Rect2i(0, from, side, side - from)).get_used_rect()
	var center := Vector2(feet.get_center().x, from + feet.end.y - 7)
	var reach := Vector2(clampf(feet.size.x * 0.62, 50, 74), 13)
	var out := Image.create(side, side, false, Image.FORMAT_RGBA8)
	for y in side:
		for x in side:
			var d := ((Vector2(x, y) - center) / reach).length()
			if d < 1.0:
				out.set_pixel(x, y, Color(0.03, 0.02, 0.06, 0.5 * (1.0 - d * d)))
	out.blend_rect(pic, Rect2i(0, 0, side, side), Vector2i.ZERO)
	return out
