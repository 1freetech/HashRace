extends RefCounted

# Open lots on the region maps: the pads businesses stand on, building sites
# (a steel frame rising with the build, a tower crane) and the lot signs.
# The businesses themselves are drawn by the map's own scenery pieces
# (lot_catalog.gd composes them).

const SiteCampus = preload("res://scripts/site_campus.gd")

const KINDS: Array = ["lot_frame", "lot_crane", "miner_box"]
const SHADOW := Color(0.04, 0.07, 0.08, 0.26)
const STEEL := Color("b5532c")
const STEEL_DARK := Color("7e3a20")
const SIGN_POST := 16.0
const SIGN_BOARD := 34.0

static func footprint(d: Dictionary) -> Dictionary:
	var p: Vector2 = (d["pos"] as Vector2).round()
	var vis := Rect2(p - Vector2(40.0, 80.0), Vector2(80.0, 84.0))
	var solids: Array = []
	var shadow := Rect2()
	match String(d["kind"]):
		"lot_frame":
			var w := float(d.get("w", 200.0))
			var h := float(d.get("h", 120.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 10.0, p.y - h - 16.0), Vector2(w + 20.0, h + 20.0))
			solids.append(Rect2(Vector2(p.x - w * 0.5, p.y - 30.0), Vector2(w, 28.0)))
		"lot_crane":
			var h := float(d.get("h", 200.0))
			var jib := float(d.get("jib", 180.0))
			vis = Rect2(Vector2(p.x - jib - 12.0, p.y - h - 40.0), Vector2(jib + 70.0, h + 44.0))
			solids.append(Rect2(p + Vector2(-10.0, -10.0), Vector2(20.0, 10.0)))
		"miner_box":
			vis = Rect2(Vector2(p.x - 52.0, p.y - 73.0), Vector2(104.0, 73.0))
			solids.append(Rect2(Vector2(p.x - 50.0, p.y - 30.0), Vector2(100.0, 28.0)))
			shadow = vis
	return {"vis": vis, "solids": solids, "shadow": shadow, "avoid": Rect2(), "sort": p.y}

static func draw(canvas: CanvasItem, d: Dictionary, t: float, font: Font) -> void:
	var p: Vector2 = (d["pos"] as Vector2).round()
	match String(d["kind"]):
		"lot_frame":
			draw_frame(canvas, p, float(d.get("w", 200.0)), float(d.get("h", 120.0)), float(d.get("progress", 0.5)), t)
		"lot_crane":
			var h := float(d.get("h", 200.0))
			SiteCampus._tower_crane(canvas, p, h, float(d.get("jib", 180.0)), 1.0, t)
		"miner_box":
			SiteCampus.draw_item(canvas, {"kind": "container", "rect": Rect2(Vector2(p.x - 52.0, p.y - 73.0), Vector2(104.0, 73.0)), "foot": p.y, "s": 1.0, "progress": 1.0}, font, t)

# ---------------------------------------------------------------------------
# Ground
# ---------------------------------------------------------------------------

## A business's pad: asphalt (parking bays along the yard), concrete, gravel
## or the bare dirt of a building site, with a kerb.
static func draw_ground(canvas: CanvasItem, g: Dictionary) -> void:
	var r: Rect2 = g["rect"]
	var kind := String(g.get("kind", "gravel"))
	var col := Color("8d8e86")
	match kind:
		"asphalt":
			col = Color("4c5154")
		"concrete":
			col = Color("a9aba3")
		"dirt":
			col = Color("8a6d4a")
	canvas.draw_rect(r.grow(3.0), col.darkened(0.35), true)
	canvas.draw_rect(r, col, true)
	var sd := int(r.position.x * 7.0 + r.position.y * 3.0)
	# Speckle so a pad is not a flat block.
	var speck := col.lightened(0.12) if kind != "dirt" else Color("9c7c55")
	for k in range(int(r.size.x * r.size.y / 900.0)):
		var h := absi((sd + k * 7919) * 2654435761 % 1000003)
		var q := Vector2(r.position.x + float(h % int(maxf(1.0, r.size.x))), r.position.y + float((h >> 4) % int(maxf(1.0, r.size.y))))
		canvas.draw_rect(Rect2(q.round(), Vector2(2.0, 2.0)), speck if k % 3 != 0 else col.darkened(0.12), true)
	if kind == "dirt":
		# Tyre tracks across the site.
		var y := r.end.y - 26.0
		canvas.draw_rect(Rect2(Vector2(r.position.x + 8.0, y), Vector2(r.size.x - 16.0, 3.0)), Color("6f5639"), true)
		canvas.draw_rect(Rect2(Vector2(r.position.x + 8.0, y + 10.0), Vector2(r.size.x - 16.0, 3.0)), Color("6f5639"), true)
		return
	if kind == "asphalt" and g.has("yard"):
		var yard: Rect2 = g["yard"]
		var x := yard.position.x + 250.0
		while x < yard.end.x - 8.0:
			canvas.draw_rect(Rect2(Vector2(roundf(x), yard.position.y + 10.0), Vector2(2.0, yard.size.y - 18.0)), Color("e8e6dc"), true)
			x += 106.0

# ---------------------------------------------------------------------------
# Building sites
# ---------------------------------------------------------------------------

## A steel frame going up: columns and floor beams to the height the build
## has reached, scaffold and safety netting on the front, a finished slab.
static func draw_frame(canvas: CanvasItem, base: Vector2, w: float, h: float, progress: float, t: float) -> void:
	var p := base.round()
	var x0 := roundf(p.x - w * 0.5)
	var x1 := x0 + roundf(w)
	var top := p.y - roundf(h * clampf(progress * 1.2, 0.12, 1.0))
	# Slab.
	canvas.draw_rect(Rect2(Vector2(x0 - 6.0, p.y - 8.0), Vector2(w + 12.0, 10.0)), Color("b9bab3"), true)
	canvas.draw_rect(Rect2(Vector2(x0 - 6.0, p.y - 8.0), Vector2(w + 12.0, 2.0)), Color("d6d7d0"), true)
	# Back row of columns, lighter (further away).
	var bay := 40.0
	var x := x0
	while x <= x1 + 0.5:
		canvas.draw_rect(Rect2(Vector2(roundf(x) + 6.0, top - 8.0), Vector2(3.0, p.y - 8.0 - top + 8.0)), STEEL.lightened(0.25), true)
		x += bay
	# Floor beams.
	var y := p.y - 8.0
	while y > top + 4.0:
		y -= 36.0
		if y < top:
			y = top
		canvas.draw_rect(Rect2(Vector2(x0, y), Vector2(w, 4.0)), STEEL, true)
		canvas.draw_rect(Rect2(Vector2(x0, y + 3.0), Vector2(w, 1.0)), STEEL_DARK, true)
	# Front columns and cross-bracing in the end bays.
	x = x0
	var k := 0
	while x <= x1 + 0.5:
		canvas.draw_rect(Rect2(Vector2(roundf(x) - 2.0, top), Vector2(5.0, p.y - 8.0 - top)), STEEL, true)
		canvas.draw_rect(Rect2(Vector2(roundf(x) + 2.0, top), Vector2(1.0, p.y - 8.0 - top)), STEEL_DARK, true)
		if (k == 0 or x + bay > x1 + 0.5) and x + bay <= x1 + 0.5 + bay:
			var bx := roundf(x) if k == 0 else roundf(x) - bay
			canvas.draw_line(Vector2(bx, p.y - 8.0), Vector2(bx + bay, top), STEEL_DARK, 1.0)
			canvas.draw_line(Vector2(bx + bay, p.y - 8.0), Vector2(bx, top), STEEL_DARK, 1.0)
		x += bay
		k += 1
	# Scaffold with green netting up the left half of the front.
	var sx1 := roundf(x0 + w * 0.45)
	canvas.draw_rect(Rect2(Vector2(x0 - 8.0, top + 6.0), Vector2(sx1 - x0 + 8.0, p.y - 14.0 - top)), Color(0.18, 0.55, 0.32, 0.38), true)
	var sy := p.y - 8.0
	while sy > top + 10.0:
		canvas.draw_rect(Rect2(Vector2(x0 - 10.0, sy - 2.0), Vector2(sx1 - x0 + 12.0, 2.0)), Color("c9c2a0"), true)
		sy -= 24.0
	for px: float in [x0 - 10.0, sx1]:
		canvas.draw_rect(Rect2(Vector2(px, top + 4.0), Vector2(2.0, p.y - 10.0 - top)), Color("9aa0a3"), true)
	# A welder's spark at the top now and then.
	if fmod(t * 1.7 + w, 2.4) < 0.35:
		var spark := Vector2(roundf(x0 + w * 0.7), top + 2.0)
		canvas.draw_circle(spark, 3.0, Color("fff2a8"))
		canvas.draw_circle(spark, 6.0, Color(1.0, 0.85, 0.4, 0.35))

# ---------------------------------------------------------------------------
# Signs
# ---------------------------------------------------------------------------

## Lot sign on two short posts: title and a line. base = ground between the
## posts. Returns the board rect.
static func sign_rect(font: Font, base: Vector2, title: String, line: String) -> Rect2:
	var w := maxf(font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x) + 20.0
	return Rect2(Vector2(roundf(base.x - w * 0.5), roundf(base.y - SIGN_POST - SIGN_BOARD)), Vector2(roundf(w), SIGN_BOARD))

static func draw_sign(canvas: CanvasItem, font: Font, base: Vector2, title: String, line: String, accent: Color, highlighted: bool) -> void:
	var board := sign_rect(font, base, title, line)
	for px in [board.position.x + 12.0, board.end.x - 16.0]:
		canvas.draw_rect(Rect2(Vector2(px + 4.0, base.y - 3.0), Vector2(9.0, 3.0)), Color(0.0, 0.0, 0.0, 0.22), true)
		canvas.draw_rect(Rect2(Vector2(px, board.end.y), Vector2(4.0, base.y - board.end.y)), Color("6b4f36"), true)
	canvas.draw_rect(Rect2(board.position + Vector2(4.0, 4.0), board.size), Color(0.0, 0.0, 0.0, 0.3), true)
	canvas.draw_rect(board, Color("1b2328"), true)
	canvas.draw_rect(Rect2(board.position, Vector2(board.size.x, 3.0)), accent, true)
	canvas.draw_rect(board, accent if highlighted else accent.darkened(0.4), false, 2.0)
	canvas.draw_string(font, Vector2(board.position.x, board.position.y + 16.0), title, HORIZONTAL_ALIGNMENT_CENTER, board.size.x, 13, accent.lightened(0.2) if highlighted else Color("f2f0e6"))
	canvas.draw_string(font, Vector2(board.position.x, board.position.y + 29.0), line, HORIZONTAL_ALIGNMENT_CENTER, board.size.x, 10, Color("c9d2d6"))
