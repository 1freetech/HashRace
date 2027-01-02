extends RefCounted

# v0.195 set pieces for the corner regions, on HQ City's scale (a person is
# 80x120, a partner office 228 wide). Sage Flats: red-rock buttes and mesas,
# saguaro, sagebrush, rocks, tumbleweeds, survey stakes, a billboard, the
# diner, the gas station, the land auction tent and a coyote. The tech hubs:
# Lumen's data centre, MeshPool's dishes, Vector's firmware test container,
# Halcyon's small reactor, Thermal Loop's greenhouses, gas gensets and the
# partner signs. Same contract as frontier_scenery.gd: footprint() gives
# collision, tree clearance, shadow and the cull rect; draw() paints the
# piece standing on its base point. Pieces on a parcel are cleared by
# region_map.gd once a compound is built over them.

const Corner = preload("res://scripts/corner_catalog.gd")
const RidgeScenery = preload("res://scripts/ridge_scenery.gd")
const BuildingParts = preload("res://scripts/building_parts.gd")
const Night = preload("res://scripts/region_night.gd")

const KINDS: Array = ["butte", "cactus", "sage", "rock", "tumbleweed", "stake", "billboard", "gas_station", "diner",
	"auction_tent", "coyote", "data_center", "dish", "test_rig", "smr", "greenhouse", "genset", "tech_sign"]
const SHADOW := Color(0.04, 0.07, 0.08, 0.26)
const STEEL := Color("8a9096")
const STEEL_DARK := Color("5d6469")
const CONCRETE := Color("c9c6bb")
const ROCK: Array = [Color("b4573a"), Color("c96c44"), Color("a24a32"), Color("d3845a"), Color("bb6040"), Color("9c4630")]

static func _hash(x: int, y: int, salt: int = 0) -> int:
	var h := x * 374761393 + y * 668265263 + salt * 2246822519
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))

static func _ellipse(canvas: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, n: int = 20) -> void:
	var pts := PackedVector2Array()
	for i in range(n):
		var a := float(i) / float(n) * TAU
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	canvas.draw_colored_polygon(pts, col)

static func _quad(canvas: CanvasItem, a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([a, b, c, d]), col)

# ---------------------------------------------------------------------------
# Footprints
# ---------------------------------------------------------------------------

static func footprint(d: Dictionary) -> Dictionary:
	var p: Vector2 = (d["pos"] as Vector2).round()
	var kind := String(d["kind"])
	var vis := Rect2(p - Vector2(40.0, 80.0), Vector2(80.0, 84.0))
	var solids: Array = []
	var shadow := Rect2()
	var avoid := Rect2()
	match kind:
		"butte":
			var w := float(d.get("w", 500.0))
			var h := float(d.get("h", 260.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 50.0, p.y - h - 30.0), Vector2(w + 100.0, h + 36.0))
			solids.append(Rect2(Vector2(p.x - w * 0.5 + 6.0, p.y - 56.0), Vector2(w - 12.0, 54.0)))
			avoid = vis.grow(16.0)
		"cactus":
			var h := float(d.get("h", 90.0))
			vis = Rect2(p + Vector2(-34.0, -h - 8.0), Vector2(68.0, h + 12.0))
			solids.append(Rect2(p + Vector2(-8.0, -8.0), Vector2(16.0, 8.0)))
			avoid = vis.grow(6.0)
		"sage":
			vis = Rect2(p + Vector2(-28.0, -32.0), Vector2(56.0, 36.0))
			avoid = vis.grow(4.0)
		"rock":
			vis = Rect2(p + Vector2(-28.0, -30.0), Vector2(56.0, 34.0))
			solids.append(Rect2(p + Vector2(-20.0, -10.0), Vector2(40.0, 10.0)))
			avoid = vis.grow(4.0)
		"tumbleweed":
			var span := float(d.get("span", 1000.0))
			vis = Rect2(Vector2(p.x - 30.0, p.y - 64.0), Vector2(span + 60.0, 68.0))
		"stake":
			vis = Rect2(p + Vector2(-8.0, -44.0), Vector2(26.0, 48.0))
		"billboard":
			var w := float(d.get("w", 260.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 8.0, p.y - 226.0), Vector2(w + 16.0, 230.0))
			for lx: float in [p.x - w * 0.3, p.x + w * 0.3]:
				solids.append(Rect2(Vector2(lx - 6.0, p.y - 8.0), Vector2(12.0, 8.0)))
			avoid = Rect2(Vector2(p.x - w * 0.5 - 20.0, p.y - 130.0), Vector2(w + 40.0, 140.0))
		"gas_station":
			var w := float(d.get("w", 340.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 12.0, p.y - 214.0), Vector2(w + 24.0, 218.0))
			for ix in _pump_islands(p, w):
				solids.append(Rect2(Vector2(float(ix) - 38.0, p.y - 50.0), Vector2(76.0, 14.0)))
			var kiosk := _kiosk_rect(p, w)
			solids.append(Rect2(Vector2(kiosk.position.x, kiosk.end.y - 16.0), Vector2(kiosk.size.x, 14.0)))
			solids.append(Rect2(Vector2(p.x - w * 0.5 - 2.0, p.y - 12.0), Vector2(12.0, 10.0)))
			avoid = vis.grow(10.0)
		"diner":
			var w := float(d.get("w", 196.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 12.0, p.y - 168.0), Vector2(w + 24.0, 172.0))
			solids.append(Rect2(Vector2(p.x - w * 0.5, p.y - 44.0), Vector2(w, 42.0)))
			shadow = Rect2(Vector2(p.x - w * 0.5, p.y - 118.0), Vector2(w, 118.0))
			avoid = vis.grow(14.0)
		"auction_tent":
			var w := float(d.get("w", 290.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 12.0, p.y - 168.0), Vector2(w + 24.0, 172.0))
			solids.append(Rect2(Vector2(p.x - w * 0.5, p.y - 84.0), Vector2(w, 16.0)))
			for px2: float in [p.x - w * 0.5 + 4.0, p.x + w * 0.5 - 8.0]:
				solids.append(Rect2(Vector2(px2 - 2.0, p.y - 72.0), Vector2(8.0, 70.0)))
			shadow = Rect2(Vector2(p.x - w * 0.5, p.y - 130.0), Vector2(w, 130.0))
			avoid = vis.grow(14.0)
		"coyote":
			vis = Rect2(p + Vector2(-34.0, -56.0), Vector2(68.0, 60.0))
			solids.append(Rect2(p + Vector2(-20.0, -10.0), Vector2(40.0, 8.0)))
			avoid = vis.grow(8.0)
		"data_center":
			var w := float(d.get("w", 600.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 12.0, p.y - 196.0), Vector2(w + 24.0, 200.0))
			solids.append(Rect2(Vector2(p.x - w * 0.5, p.y - 64.0), Vector2(w, 62.0)))
			shadow = Rect2(Vector2(p.x - w * 0.5, p.y - 154.0), Vector2(w, 154.0))
			avoid = vis.grow(16.0)
		"dish":
			var r := 50.0 if bool(d.get("big", false)) else 36.0
			vis = Rect2(p + Vector2(-r - 16.0, -r * 2.0 - 64.0), Vector2(r * 2.0 + 32.0, r * 2.0 + 68.0))
			solids.append(Rect2(p + Vector2(-18.0, -12.0), Vector2(36.0, 12.0)))
			avoid = vis.grow(10.0)
		"test_rig":
			var w := float(d.get("w", 220.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 8.0, p.y - 136.0), Vector2(w + 16.0, 140.0))
			solids.append(Rect2(Vector2(p.x - w * 0.5, p.y - 34.0), Vector2(w, 32.0)))
			shadow = Rect2(Vector2(p.x - w * 0.5, p.y - 88.0), Vector2(w, 88.0))
			avoid = vis.grow(12.0)
		"smr":
			var w := float(d.get("w", 400.0))
			var top := 160.0 + w * 0.22 + 46.0
			vis = Rect2(Vector2(p.x - w * 0.5 - 12.0, p.y - top), Vector2(w + 24.0, top + 4.0))
			solids.append(Rect2(Vector2(p.x - w * 0.5, p.y - 66.0), Vector2(w, 64.0)))
			shadow = Rect2(Vector2(p.x - w * 0.5, p.y - 200.0), Vector2(w, 200.0))
			avoid = vis.grow(16.0)
		"greenhouse":
			var w := float(d.get("w", 300.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 8.0, p.y - 132.0), Vector2(w + 16.0, 136.0))
			solids.append(Rect2(Vector2(p.x - w * 0.5, p.y - 46.0), Vector2(w, 44.0)))
			shadow = Rect2(Vector2(p.x - w * 0.5, p.y - 110.0), Vector2(w, 110.0))
			avoid = vis.grow(12.0)
		"genset":
			var w := float(d.get("w", 120.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 6.0, p.y - 150.0), Vector2(w + 40.0, 154.0))
			solids.append(Rect2(Vector2(p.x - w * 0.5, p.y - 26.0), Vector2(w, 24.0)))
			shadow = Rect2(Vector2(p.x - w * 0.5, p.y - 64.0), Vector2(w, 64.0))
			avoid = Rect2(Vector2(p.x - w * 0.5 - 14.0, p.y - 80.0), Vector2(w + 28.0, 90.0))
		"tech_sign":
			vis = Rect2(p + Vector2(-76.0, -40.0), Vector2(142.0, 44.0))
			solids.append(Rect2(p + Vector2(-62.0, -10.0), Vector2(124.0, 8.0)))
			avoid = vis.grow(12.0)
	return {"vis": vis, "solids": solids, "shadow": shadow, "avoid": avoid, "sort": p.y}

static func draw(canvas: CanvasItem, d: Dictionary, t: float, font: Font) -> void:
	var p: Vector2 = (d["pos"] as Vector2).round()
	var sd := int(d.get("sd", 1))
	match String(d["kind"]):
		"butte":
			draw_butte(canvas, p, float(d.get("w", 500.0)), float(d.get("h", 260.0)), sd, bool(d.get("spire", false)), String(d.get("name", "")), font)
		"cactus":
			draw_cactus(canvas, p, float(d.get("h", 90.0)), sd, bool(d.get("flip", false)))
		"sage":
			draw_sage(canvas, p, sd, t)
		"rock":
			draw_rock(canvas, p, sd)
		"tumbleweed":
			draw_tumbleweed(canvas, p, float(d.get("span", 1000.0)), t, sd)
		"stake":
			draw_stake(canvas, p, t)
		"billboard":
			draw_billboard(canvas, p, float(d.get("w", 260.0)), String(d.get("name", "")), String(d.get("line", "")), Color(d.get("accent", Color("ff8f5a"))), font)
		"gas_station":
			draw_gas_station(canvas, p, float(d.get("w", 340.0)), String(d.get("name", "")), t, font)
		"diner":
			draw_diner(canvas, p, float(d.get("w", 196.0)), String(d.get("name", "")), t, font)
		"auction_tent":
			draw_auction_tent(canvas, p, float(d.get("w", 290.0)), String(d.get("name", "")), t, font)
		"coyote":
			draw_coyote(canvas, p, t, sd)
		"data_center":
			draw_data_center(canvas, p, float(d.get("w", 600.0)), String(d.get("name", "")), Color(d.get("accent", Color("b48cff"))), t, font)
		"dish":
			draw_dish(canvas, p, 50.0 if bool(d.get("big", false)) else 36.0, sd, t)
		"test_rig":
			draw_test_rig(canvas, p, float(d.get("w", 220.0)), String(d.get("name", "")), t, font)
		"smr":
			draw_smr(canvas, p, float(d.get("w", 400.0)), String(d.get("name", "")), t, font)
		"greenhouse":
			draw_greenhouse(canvas, p, float(d.get("w", 300.0)), String(d.get("name", "")), sd, t, font)
		"genset":
			draw_genset(canvas, p, float(d.get("w", 120.0)), String(d.get("name", "")), t, sd, font)
		"tech_sign":
			var i := clampi(int(d.get("tech_idx", 0)), 0, Corner.TECH_PARTNERS.size() - 1)
			var tp: Dictionary = Corner.TECH_PARTNERS[i]
			RidgeScenery.draw_logo_sign(canvas, p, String(tp["name"]), String(tp["sector"]), Color(tp["accent"]), bool(d.get("signed", false)), font)

# ---------------------------------------------------------------------------
# Sage Flats: rock, plants and animals
# ---------------------------------------------------------------------------

## A red-rock butte (or a flat-topped mesa when wide): stacked strata in
## alternating reds, each a little narrower than the one below, the sun side
## lit and the far side in shade, a pale cap rock with a few shrubs on top,
## vertical cracks, and a talus apron of fallen rock at the foot. spire = a
## narrow hoodoo with a balanced cap.
static func draw_butte(canvas: CanvasItem, base: Vector2, w: float, h: float, sd: int, spire: bool, title: String, font: Font) -> void:
	var p := base.round()
	# Talus apron.
	var tw := w * 0.5 + 44.0
	var apron := PackedVector2Array([p + Vector2(-tw, 2.0), p + Vector2(-w * 0.5 + 6.0, -h * 0.16), p + Vector2(w * 0.5 - 6.0, -h * 0.16), p + Vector2(tw, 2.0)])
	canvas.draw_colored_polygon(apron, Color("a87a58"))
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(tw * 0.2, 2.0), p + Vector2(w * 0.5 - 6.0, -h * 0.16), p + Vector2(tw, 2.0)]), Color("94684a"))
	for k in range(int(w / 26.0)):
		var hh := _hash(sd, k, 31)
		var rx := -tw + 12.0 + float(hh % int(tw * 2.0 - 24.0))
		var ry := -float(hh / 7 % int(maxf(h * 0.13, 2.0)))
		var rr := 3.0 + float(hh % 5)
		canvas.draw_rect(Rect2(p + Vector2(rx, ry - rr), Vector2(rr * 1.6, rr)), Color("7e5a40") if hh % 2 == 0 else Color("c08e66"), true)
	# Strata, bottom up. Half widths shrink toward the top.
	var layers := 6 if not spire else 5
	var bottom_hw := w * 0.5 - 8.0
	var top_hw := (w * 0.5 - 8.0) * (0.86 if not spire else 0.42)
	var body_bottom := -h * 0.14
	var body_top := -h + 14.0
	var prev_l := -bottom_hw
	var prev_r := bottom_hw
	for i in range(layers):
		var f0 := float(i) / float(layers)
		var f1 := float(i + 1) / float(layers)
		var y0 := body_bottom + (body_top - body_bottom) * f0
		var y1 := body_bottom + (body_top - body_bottom) * f1
		var hw := lerpf(bottom_hw, top_hw, f1)
		var hj := _hash(sd, i, 7)
		var l := -hw + float(hj % 9) - 4.0
		var r := hw - float((hj / 9) % 9) + 4.0
		if spire and i == layers - 2:
			# The neck under a hoodoo's cap.
			l = -hw * 0.6
			r = hw * 0.6
		var col: Color = ROCK[(i + sd) % ROCK.size()]
		var band := PackedVector2Array([p + Vector2(prev_l, y0), p + Vector2(prev_r, y0), p + Vector2(r, y1), p + Vector2(l, y1)])
		canvas.draw_colored_polygon(band, col)
		# Shade the far (east) third, light a sliver on the west face.
		var sx0 := lerpf(prev_l, prev_r, 0.66)
		var sx1 := lerpf(l, r, 0.66)
		canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(sx0, y0), p + Vector2(prev_r, y0), p + Vector2(r, y1), p + Vector2(sx1, y1)]), col.darkened(0.2))
		canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(prev_l, y0), p + Vector2(prev_l + 8.0, y0), p + Vector2(l + 8.0, y1), p + Vector2(l, y1)]), col.lightened(0.14))
		# Ledge line where the layers meet.
		canvas.draw_line(p + Vector2(l, y1), p + Vector2(r, y1), col.darkened(0.32), 2.0)
		prev_l = l
		prev_r = r
	# Cap rock.
	var cap_h := 16.0
	var cl := prev_l - (10.0 if spire else 4.0)
	var cr := prev_r + (10.0 if spire else 4.0)
	var cap := Rect2(p + Vector2(cl, body_top - cap_h), Vector2(cr - cl, cap_h))
	canvas.draw_rect(cap, Color("d9a873"), true)
	canvas.draw_rect(Rect2(cap.position, Vector2(cap.size.x, 4.0)), Color("e8c08c"), true)
	canvas.draw_rect(Rect2(Vector2(cap.position.x, cap.end.y - 3.0), Vector2(cap.size.x, 3.0)), Color("8e5c3c"), true)
	canvas.draw_rect(Rect2(Vector2(cap.end.x - cap.size.x * 0.3, cap.position.y + 4.0), Vector2(cap.size.x * 0.3, cap_h - 7.0)), Color("c08e5e"), true)
	# Shrubs on the flat top.
	if not spire:
		for k in range(int(cap.size.x / 70.0)):
			var hs := _hash(sd, k, 53)
			var sx := cap.position.x + 14.0 + float(hs % int(maxf(cap.size.x - 28.0, 1.0)))
			canvas.draw_circle(Vector2(sx, cap.position.y + 1.0), 5.0, Color("6b7a3e"))
			canvas.draw_circle(Vector2(sx + 4.0, cap.position.y - 1.0), 3.0, Color("84934c"))
	# Desert varnish: dark streaks running down the cliff from the rim.
	for k in range(int(w / 34.0)):
		var hv := _hash(sd, k, 89)
		var vx := lerpf(-top_hw * 0.95, top_hw * 0.95, float(hv % 1000) / 1000.0)
		var vlen := (body_bottom - body_top) * (0.25 + float((hv / 1000) % 50) / 100.0)
		var vw := 3.0 + float(hv % 4)
		canvas.draw_rect(Rect2(p + Vector2(vx, body_top + 2.0), Vector2(vw, vlen)), Color(0.22, 0.08, 0.05, 0.16), true)
		canvas.draw_rect(Rect2(p + Vector2(vx + 1.0, body_top + 2.0), Vector2(1.0, vlen * 0.7)), Color(0.22, 0.08, 0.05, 0.14), true)
	# Vertical cracks and a few dark caves.
	for k in range(int(w / 90.0) + 1):
		var hc := _hash(sd, k, 71)
		var cx := lerpf(-bottom_hw * 0.8, bottom_hw * 0.6, float(hc % 100) / 100.0)
		var cy0 := body_bottom - float(hc % 30)
		var cy1 := cy0 - h * (0.25 + float((hc / 100) % 30) / 100.0)
		canvas.draw_line(p + Vector2(cx, cy0), p + Vector2(cx + float(hc % 7) - 3.0, cy1), Color(0.3, 0.12, 0.08, 0.5), 2.0)
		if hc % 4 == 0:
			_ellipse(canvas, p + Vector2(cx + 10.0, cy1 + 16.0), 7.0, 4.0, Color("5a2a1c"), 10)
	if title != "":
		# A small brown landmark plaque on posts at the foot.
		var tw2 := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 18.0
		var plaque := Rect2(Vector2(roundf(p.x - tw2 * 0.5), p.y - 36.0), Vector2(tw2, 20.0))
		for px: float in [plaque.position.x + 6.0, plaque.end.x - 9.0]:
			canvas.draw_rect(Rect2(Vector2(px, plaque.end.y), Vector2(3.0, 16.0)), Color("5e4630"), true)
		canvas.draw_rect(plaque, Color("6b3f26"), true)
		canvas.draw_rect(plaque.grow(-2.0), Color("e8d8b8"), false, 1.0)
		canvas.draw_string(font, plaque.position + Vector2(9.0, 15.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("f2e6c8"))

## A saguaro: ribbed green trunk with one or two arms curving up, a darker
## shaded side, spines as pale specks, and a white flower crown in season.
static func draw_cactus(canvas: CanvasItem, base: Vector2, h: float, sd: int, flip: bool) -> void:
	var p := base.round()
	var green := Color("4f7a3a")
	var dark := Color("3a5e2c")
	var light := Color("6d9a4c")
	_ellipse(canvas, p + Vector2(0.0, -1.0), 14.0, 4.0, SHADOW, 12)
	var tw := 12.0 if h > 80.0 else 10.0
	var trunk := Rect2(Vector2(p.x - tw * 0.5, p.y - h), Vector2(tw, h))
	canvas.draw_rect(trunk, green, true)
	canvas.draw_rect(Rect2(Vector2(trunk.end.x - 4.0, trunk.position.y), Vector2(4.0, trunk.size.y)), dark, true)
	canvas.draw_rect(Rect2(Vector2(trunk.position.x + 2.0, trunk.position.y + 4.0), Vector2(2.0, trunk.size.y - 6.0)), light, true)
	canvas.draw_circle(Vector2(p.x, p.y - h), tw * 0.5, green)
	canvas.draw_circle(Vector2(p.x + tw * 0.25, p.y - h), tw * 0.25, dark)
	var arms := 1 + sd % 2 if h > 70.0 else 0
	var side := -1.0 if flip else 1.0
	for a in range(arms):
		var s := side if a == 0 else -side
		var ay := p.y - h * (0.42 + 0.14 * float(a))
		var reach := 16.0 + float(sd % 4) * 2.0
		var up := h * (0.28 + 0.08 * float((sd + a) % 3))
		var elbow := Vector2(p.x + s * reach, ay)
		var arm_w := tw - 3.0
		canvas.draw_rect(Rect2(Vector2(minf(p.x, elbow.x) - (0.0 if s > 0.0 else arm_w * 0.5), ay - arm_w * 0.5), Vector2(absf(elbow.x - p.x) + arm_w * 0.5, arm_w)), green, true)
		canvas.draw_rect(Rect2(Vector2(elbow.x - arm_w * 0.5, ay - up), Vector2(arm_w, up)), green, true)
		canvas.draw_rect(Rect2(Vector2(elbow.x + arm_w * 0.5 - 3.0, ay - up), Vector2(3.0, up)), dark, true)
		canvas.draw_circle(Vector2(elbow.x, ay - up), arm_w * 0.5, green)
	for k in range(int(h / 12.0)):
		var hh := _hash(sd, k, 13)
		canvas.draw_rect(Rect2(Vector2(trunk.position.x + float(hh % int(tw)), trunk.position.y + 6.0 + float(k) * 11.0), Vector2(1.0, 1.0)), Color("e8f0c8"), true)
	if sd % 5 == 0:
		for k in range(3):
			canvas.draw_circle(Vector2(p.x - 3.0 + float(k) * 3.0, p.y - h - tw * 0.4), 2.0, Color("f4f0e0"))

## A sagebrush clump: grey-green rounded tufts, swaying very slightly.
static func draw_sage(canvas: CanvasItem, base: Vector2, sd: int, t: float) -> void:
	var p := base.round()
	_ellipse(canvas, p + Vector2(0.0, -1.0), 22.0, 5.0, SHADOW, 12)
	var sway := sin(t * 1.1 + float(sd)) * 1.0
	var cols: Array = [Color("8f9a78"), Color("a3ad8a"), Color("7b8766"), Color("b3bc98")]
	var n := 4 + sd % 3
	for k in range(n):
		var hk := _hash(sd, k, 19)
		var c := p + Vector2(-16.0 + float(hk % 32) + sway * float(k % 2), -6.0 - float((hk / 32) % 14))
		canvas.draw_circle(c, 6.0 + float(hk % 4), cols[k % cols.size()])
	canvas.draw_circle(p + Vector2(-4.0 + sway, -18.0), 4.0, cols[3])
	canvas.draw_line(p + Vector2(-6.0, 0.0), p + Vector2(-8.0, -6.0), Color("6a5a42"), 1.0)
	canvas.draw_line(p + Vector2(4.0, 0.0), p + Vector2(6.0, -6.0), Color("6a5a42"), 1.0)

## A weathered sandstone boulder with a lit top and a shaded side.
static func draw_rock(canvas: CanvasItem, base: Vector2, sd: int) -> void:
	var p := base.round()
	var col: Color = ROCK[sd % ROCK.size()].lerp(Color("b49a7a"), 0.35)
	_ellipse(canvas, p + Vector2(0.0, -1.0), 22.0, 5.0, SHADOW, 12)
	var w := 30.0 + float(sd % 12)
	var h := 16.0 + float(sd % 9)
	var pts := PackedVector2Array([p + Vector2(-w * 0.5, 0.0), p + Vector2(-w * 0.45, -h * 0.7), p + Vector2(-w * 0.15, -h), p + Vector2(w * 0.25, -h * 0.9),
		p + Vector2(w * 0.5, -h * 0.4), p + Vector2(w * 0.5, 0.0)])
	canvas.draw_colored_polygon(pts, col)
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(w * 0.1, -h * 0.95), p + Vector2(w * 0.25, -h * 0.9), p + Vector2(w * 0.5, -h * 0.4), p + Vector2(w * 0.5, 0.0), p + Vector2(w * 0.12, 0.0)]), col.darkened(0.22))
	canvas.draw_line(p + Vector2(-w * 0.42, -h * 0.72), p + Vector2(-w * 0.14, -h + 1.0), col.lightened(0.25), 2.0)

## A tumbleweed bouncing and rolling along span px, then starting over.
static func draw_tumbleweed(canvas: CanvasItem, base: Vector2, span: float, t: float, sd: int) -> void:
	var period := span / 70.0
	var f := fmod(t + float(sd) * 3.7, period) / period
	var x := base.x + span * f
	var hop := absf(sin(f * span / 60.0)) * 14.0
	var c := Vector2(roundf(x), roundf(base.y - 14.0 - hop))
	_ellipse(canvas, Vector2(c.x, base.y - 1.0), 12.0, 3.0, Color(0.04, 0.07, 0.08, 0.18 * (1.0 - hop / 20.0)), 10)
	var spin := f * span / 14.0
	canvas.draw_arc(c, 13.0, 0.0, TAU, 16, Color("a08a5a"), 2.0)
	for k in range(5):
		var a := spin + float(k) * 0.63
		canvas.draw_line(c + Vector2(cos(a), sin(a)) * 13.0, c - Vector2(cos(a), sin(a)) * 13.0, Color("8c7448"), 1.0)
	canvas.draw_arc(c, 8.0, spin, spin + 4.0, 10, Color("b8a06a"), 1.0)

## A survey stake: a wooden lath with fluttering orange flagging tape.
static func draw_stake(canvas: CanvasItem, base: Vector2, t: float) -> void:
	var p := base.round()
	canvas.draw_rect(Rect2(p + Vector2(-2.0, -38.0), Vector2(4.0, 38.0)), Color("c8a878"), true)
	canvas.draw_rect(Rect2(p + Vector2(1.0, -38.0), Vector2(1.0, 38.0)), Color("9a7c54"), true)
	canvas.draw_rect(Rect2(p + Vector2(-2.0, -40.0), Vector2(4.0, 4.0)), Color("e8562a"), true)
	var flap := sin(t * 6.0 + p.x * 0.01) * 3.0
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(2.0, -36.0), p + Vector2(16.0, -34.0 + flap), p + Vector2(14.0, -29.0 + flap), p + Vector2(2.0, -30.0)]), Color("ff7a2a"))
	canvas.draw_rect(Rect2(p + Vector2(-3.0, -2.0), Vector2(6.0, 2.0)), Color(0.0, 0.0, 0.0, 0.2), true)

## A coyote sitting on its haunches, now and then lifting its head to howl.
static func draw_coyote(canvas: CanvasItem, base: Vector2, t: float, sd: int) -> void:
	var p := base.round()
	var fur := Color("b08a5a")
	var dark := Color("80603a")
	var belly := Color("d8c4a0")
	_ellipse(canvas, p + Vector2(0.0, -1.0), 22.0, 5.0, SHADOW, 12)
	var howl := fmod(t + float(sd) * 2.3, 9.0) < 2.4
	# Tail curled round the feet, haunch, chest, forelegs.
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(10.0, -4.0), p + Vector2(26.0, -6.0), p + Vector2(28.0, -12.0), p + Vector2(14.0, -10.0)]), dark)
	_ellipse(canvas, p + Vector2(8.0, -14.0), 13.0, 12.0, fur, 14)
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(-8.0, -6.0), p + Vector2(4.0, -6.0), p + Vector2(4.0, -30.0), p + Vector2(-6.0, -34.0)]), fur)
	canvas.draw_rect(Rect2(p + Vector2(-6.0, -12.0), Vector2(3.0, 12.0)), dark, true)
	canvas.draw_rect(Rect2(p + Vector2(0.0, -12.0), Vector2(3.0, 12.0)), fur.darkened(0.1), true)
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(-6.0, -12.0), p + Vector2(2.0, -12.0), p + Vector2(2.0, -28.0), p + Vector2(-4.0, -30.0)]), belly)
	# Head: level, or raised to the sky when howling.
	var neck := p + Vector2(-2.0, -32.0)
	var dir := Vector2(-0.45, -0.9).normalized() if howl else Vector2(-1.0, -0.15).normalized()
	var snout := neck + dir * 16.0
	canvas.draw_colored_polygon(PackedVector2Array([neck + Vector2(-5.0, 4.0), neck + Vector2(6.0, 2.0), snout + Vector2(2.0, -2.0), snout + Vector2(-1.0, 2.0)]), fur)
	canvas.draw_circle(snout, 2.0, Color("2a2420"))
	var ear := neck + Vector2(2.0, -4.0)
	canvas.draw_colored_polygon(PackedVector2Array([ear, ear + Vector2(4.0, -9.0), ear + Vector2(6.0, 0.0)]), dark)
	if howl:
		for k in range(3):
			var f := fmod(t * 1.5 + float(k) * 0.33, 1.0)
			canvas.draw_arc(snout + dir * (6.0 + f * 18.0), 4.0 + f * 6.0, dir.angle() - 0.6, dir.angle() + 0.6, 8, Color(1.0, 1.0, 1.0, 0.5 * (1.0 - f)), 1.0)
	else:
		canvas.draw_circle(neck + dir * 9.0 + Vector2(0.0, -3.0), 1.0, Color("1a1410"))

# ---------------------------------------------------------------------------
# Sage Flats: the town
# ---------------------------------------------------------------------------

## A roadside billboard on two steel legs with a catwalk: the board's
## headline, its line, an accent band and a cartoon land parcel with a pin.
static func draw_billboard(canvas: CanvasItem, base: Vector2, w: float, title: String, line: String, accent: Color, font: Font) -> void:
	var p := base.round()
	var leg_h := 118.0
	var board := Rect2(Vector2(roundf(p.x - w * 0.5), p.y - leg_h - 96.0), Vector2(w, 96.0))
	for lx: float in [p.x - w * 0.3, p.x + w * 0.3]:
		canvas.draw_rect(Rect2(Vector2(lx - 4.0, board.end.y), Vector2(8.0, leg_h)), STEEL_DARK, true)
		canvas.draw_rect(Rect2(Vector2(lx - 4.0, board.end.y), Vector2(2.0, leg_h)), STEEL, true)
		canvas.draw_rect(Rect2(Vector2(lx + 6.0, p.y - 3.0), Vector2(14.0, 3.0)), Color(0.0, 0.0, 0.0, 0.2), true)
	# Diagonal brace and the catwalk under the board.
	canvas.draw_line(Vector2(p.x - w * 0.3, p.y - 20.0), Vector2(p.x + w * 0.3, board.end.y + 10.0), STEEL_DARK, 2.0)
	canvas.draw_rect(Rect2(Vector2(board.position.x + 10.0, board.end.y + 4.0), Vector2(w - 20.0, 4.0)), STEEL, true)
	for k in range(int((w - 20.0) / 16.0)):
		canvas.draw_rect(Rect2(Vector2(board.position.x + 12.0 + float(k) * 16.0, board.end.y + 8.0), Vector2(1.0, 10.0)), STEEL_DARK, true)
	canvas.draw_rect(Rect2(board.position + Vector2(5.0, 6.0), board.size), Color(0.0, 0.0, 0.0, 0.25), true)
	canvas.draw_rect(board.grow(3.0), Color("3a3f44"), true)
	canvas.draw_rect(board, Color("f4ecd8"), true)
	canvas.draw_rect(Rect2(board.position, Vector2(w, 22.0)), accent, true)
	canvas.draw_string(font, board.position + Vector2(10.0, 16.0), title, HORIZONTAL_ALIGNMENT_LEFT, w - 20.0, 14, Color("fffaf0"))
	# A parcel with a map pin, and the line beside it.
	var lot := Rect2(board.position + Vector2(12.0, 32.0), Vector2(70.0, 50.0))
	canvas.draw_rect(lot, Color("d9b878"), true)
	canvas.draw_rect(lot, Color("8a5a2a"), false, 2.0)
	canvas.draw_line(lot.position + Vector2(0.0, 26.0), lot.position + Vector2(70.0, 18.0), Color("6a8a4a"), 2.0)
	var pin := lot.position + Vector2(44.0, 22.0)
	canvas.draw_circle(pin + Vector2(0.0, -8.0), 7.0, Color("d8402a"))
	canvas.draw_colored_polygon(PackedVector2Array([pin + Vector2(-5.0, -5.0), pin + Vector2(5.0, -5.0), pin]), Color("d8402a"))
	canvas.draw_circle(pin + Vector2(0.0, -8.0), 3.0, Color("fffaf0"))
	canvas.draw_multiline_string(font, board.position + Vector2(92.0, 44.0), line, HORIZONTAL_ALIGNMENT_LEFT, w - 104.0, 12, -1, Color("3a2a1a"))
	# Lamps over the top edge.
	for k in range(3):
		var lx2 := board.position.x + w * (0.2 + 0.3 * float(k))
		canvas.draw_line(Vector2(lx2, board.position.y - 3.0), Vector2(lx2, board.position.y - 12.0), STEEL_DARK, 2.0)
		canvas.draw_rect(Rect2(Vector2(lx2 - 6.0, board.position.y - 16.0), Vector2(12.0, 5.0)), Color("4a5056"), true)

## x of each pump island under the canopy.
static func _pump_islands(p: Vector2, w: float) -> Array:
	return [p.x - w * 0.36, p.x - w * 0.08]

## The shop behind the pumps.
static func _kiosk_rect(p: Vector2, w: float) -> Rect2:
	return Rect2(Vector2(p.x + w * 0.12, p.y - 136.0), Vector2(w * 0.36, 76.0))

## A desert gas station: the shop with its glass front and ice chest, two
## pump islands under a striped canopy on columns, the tall price sign, oil
## stains on the concrete, and a lit underside at night.
static func draw_gas_station(canvas: CanvasItem, base: Vector2, w: float, title: String, t: float, font: Font) -> void:
	var p := base.round()
	var red := Color("c8402e")
	var cream := Color("f2ead8")
	# Shop.
	var k := _kiosk_rect(p, w)
	canvas.draw_rect(Rect2(k.position + Vector2(4.0, 6.0), k.size), Color(0.0, 0.0, 0.0, 0.2), true)
	canvas.draw_rect(k, Color("e6dcc4"), true)
	canvas.draw_rect(Rect2(k.position, Vector2(k.size.x, 18.0)), red, true)
	canvas.draw_rect(Rect2(Vector2(k.position.x, k.position.y + 18.0), Vector2(k.size.x, 3.0)), cream, true)
	canvas.draw_string(font, k.position + Vector2(8.0, 14.0), "%s  •  SHOP" % title, HORIZONTAL_ALIGNMENT_LEFT, k.size.x - 12.0, 11, cream)
	var glass := Rect2(k.position + Vector2(8.0, 28.0), Vector2(k.size.x - 44.0, 40.0))
	canvas.draw_rect(glass, Color("5f8ea0"), true)
	for gx in range(1, 4):
		canvas.draw_rect(Rect2(Vector2(glass.position.x + glass.size.x * float(gx) / 4.0, glass.position.y), Vector2(2.0, glass.size.y)), Color("3d4a50"), true)
	canvas.draw_line(glass.position + Vector2(6.0, 4.0), glass.position + Vector2(20.0, 30.0), Color(1.0, 1.0, 1.0, 0.35), 2.0)
	var door := Rect2(Vector2(k.end.x - 32.0, k.position.y + 26.0), Vector2(24.0, 50.0))
	canvas.draw_rect(door, Color("4f7d8e"), true)
	canvas.draw_rect(door, Color("3d4a50"), false, 2.0)
	canvas.draw_rect(Rect2(Vector2(k.position.x + 10.0, k.end.y - 16.0), Vector2(34.0, 16.0)), Color("e8eef2"), true)
	canvas.draw_string(font, Vector2(k.position.x + 13.0, k.end.y - 4.0), "ICE", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("2a6a9a"))
	# v0.206 The shop's wash and shadow, a parapet lip, posters in the glass,
	# the lamp over the door and a propane cage.
	BuildingParts.wall_wash(canvas, Rect2(k.position + Vector2(0.0, 21.0), k.size - Vector2(0.0, 21.0)), 0.08, 0.16)
	BuildingParts.eave_shadow(canvas, k.position.x, k.end.x, k.position.y + 21.0, 6.0)
	canvas.draw_rect(Rect2(k.position - Vector2(2.0, 3.0), Vector2(k.size.x + 4.0, 3.0)), Color("8a2a1e"), true)
	canvas.draw_rect(Rect2(glass.position + Vector2(4.0, 6.0), Vector2(18.0, 12.0)), Color("ffd23a"), true)
	canvas.draw_rect(Rect2(glass.position + Vector2(6.0, 10.0), Vector2(14.0, 2.0)), Color("c8402e"), true)
	canvas.draw_rect(Rect2(glass.position + Vector2(glass.size.x * 0.5, glass.size.y - 18.0), Vector2(16.0, 14.0)), Color("f2f0ea"), true)
	canvas.draw_rect(Rect2(glass.position + Vector2(glass.size.x * 0.5 + 3.0, glass.size.y - 14.0), Vector2(10.0, 6.0)), Color("2a6a9a"), true)
	canvas.draw_rect(Rect2(Vector2(glass.position.x - 2.0, glass.end.y), Vector2(glass.size.x + 4.0, 2.0)), Color("d8d0b8"), true)
	canvas.draw_rect(Rect2(door.position + Vector2(10.0, 28.0), Vector2(4.0, 2.0)), Color("d5dadd"), true)
	BuildingParts.wall_lamp(canvas, Vector2(door.get_center().x, door.position.y - 3.0), t, 26.0, 0.5)
	var cage := Rect2(Vector2(k.position.x + 48.0, k.end.y - 22.0), Vector2(30.0, 22.0))
	canvas.draw_rect(cage, Color(0.85, 0.87, 0.88, 0.5), true)
	for ck in range(3):
		var tx := cage.position.x + 3.0 + float(ck) * 9.0
		canvas.draw_rect(Rect2(Vector2(tx, cage.position.y + 6.0), Vector2(7.0, 16.0)), Color("e8ecee"), true)
		canvas.draw_rect(Rect2(Vector2(tx + 2.0, cage.position.y + 3.0), Vector2(3.0, 3.0)), Color("8a9096"), true)
	var cxm := cage.position.x
	while cxm <= cage.end.x:
		canvas.draw_rect(Rect2(Vector2(cxm, cage.position.y), Vector2(1.0, cage.size.y)), Color("6d7478"), true)
		cxm += 5.0
	canvas.draw_rect(cage, Color("5d6469"), false, 1.0)
	canvas.draw_rect(Rect2(cage.position + Vector2(8.0, -6.0), Vector2(14.0, 5.0)), Color("2a5d8f"), true)
	BuildingParts.contact_shadow(canvas, k.position.x, k.end.x, k.end.y, 6.0)
	# Concrete under the canopy, with stains.
	var cx0 := p.x - w * 0.5 + 6.0
	var cx1 := p.x + w * 0.08
	for ix in _pump_islands(p, w):
		var x := float(ix)
		BuildingParts.stain(canvas, Vector2(x - 27.0, p.y - 26.0), 12.0, 3.0)
		BuildingParts.stain(canvas, Vector2(x + 24.0, p.y - 28.0), 7.0, 2.0)
		# Island curb, two pumps back to back, the column.
		canvas.draw_rect(Rect2(Vector2(x - 38.0, p.y - 50.0), Vector2(76.0, 14.0)), Color("d8d4c8"), true)
		canvas.draw_rect(Rect2(Vector2(x - 38.0, p.y - 38.0), Vector2(76.0, 2.0)), Color("e2b43c"), true)
		canvas.draw_rect(Rect2(Vector2(x - 4.0, p.y - 132.0), Vector2(8.0, 84.0)), Color("e6e2d6"), true)
		canvas.draw_rect(Rect2(Vector2(x + 2.0, p.y - 132.0), Vector2(2.0, 84.0)), Color("b8b4a8"), true)
		for side: float in [-1.0, 1.0]:
			var pump := Rect2(Vector2(x + side * 22.0 - 10.0, p.y - 92.0), Vector2(20.0, 44.0))
			canvas.draw_rect(pump, Color("f2f0ea"), true)
			canvas.draw_rect(Rect2(pump.position, Vector2(pump.size.x, 8.0)), red, true)
			canvas.draw_rect(Rect2(pump.position + Vector2(4.0, 12.0), Vector2(12.0, 8.0)), Color("1a2a24"), true)
			canvas.draw_rect(Rect2(pump.position + Vector2(5.0, 13.0), Vector2(6.0, 2.0)), Color("64ff8c"), true)
			canvas.draw_rect(Rect2(pump.position + Vector2(6.0, 26.0), Vector2(8.0, 4.0)), Color("3a3f44"), true)
			canvas.draw_line(pump.position + Vector2(side * -2.0 + (0.0 if side < 0.0 else 20.0), 24.0), pump.position + Vector2(side * -6.0 + (0.0 if side < 0.0 else 20.0), 40.0), Color("2a2f33"), 2.0)
			# v0.206 Shading, the card reader, three grade buttons, the
			# nozzle in its holster and a kick plate.
			BuildingParts.wall_wash(canvas, Rect2(pump.position + Vector2(0.0, 8.0), pump.size - Vector2(0.0, 8.0)), 0.06, 0.18)
			canvas.draw_rect(Rect2(Vector2(pump.end.x - 2.0, pump.position.y), Vector2(2.0, pump.size.y)), Color(0.0, 0.0, 0.0, 0.15), true)
			canvas.draw_rect(Rect2(pump.position + Vector2(4.0, 21.0), Vector2(5.0, 3.0)), Color("1a1d20"), true)
			for gb in range(3):
				var gcol: Color = [Color("e2b43c"), Color("3d7a4a"), Color("2a5d8f")][gb]
				canvas.draw_rect(Rect2(pump.position + Vector2(3.0 + float(gb) * 5.0, 32.0), Vector2(3.0, 2.0)), gcol, true)
			var hx := pump.position.x + (1.0 if side < 0.0 else pump.size.x - 5.0)
			canvas.draw_rect(Rect2(Vector2(hx, pump.position.y + 22.0), Vector2(4.0, 8.0)), Color("2a2f33"), true)
			canvas.draw_rect(Rect2(Vector2(hx + (-1.0 if side < 0.0 else 3.0), pump.position.y + 20.0), Vector2(2.0, 3.0)), Color("b8bec2"), true)
			canvas.draw_rect(Rect2(Vector2(pump.position.x, pump.end.y - 4.0), Vector2(pump.size.x, 4.0)), Color("9aa0a6"), true)
		# Bin and squeegee bucket at the island's ends.
		canvas.draw_rect(Rect2(Vector2(x + 30.0, p.y - 62.0), Vector2(8.0, 12.0)), Color("3d4a50"), true)
		canvas.draw_rect(Rect2(Vector2(x + 29.0, p.y - 63.0), Vector2(10.0, 2.0)), Color("5d6a70"), true)
		canvas.draw_rect(Rect2(Vector2(x - 38.0, p.y - 58.0), Vector2(8.0, 8.0)), Color("2a5d8f"), true)
		canvas.draw_line(Vector2(x - 34.0, p.y - 58.0), Vector2(x - 30.0, p.y - 70.0), Color("3a3f44"), 1.0)
	# Canopy fascia, striped, with its soffit lights.
	var canopy := Rect2(Vector2(cx0, p.y - 152.0), Vector2(cx1 - cx0, 24.0))
	canvas.draw_rect(Rect2(canopy.position + Vector2(0.0, canopy.size.y), Vector2(canopy.size.x, 6.0)), Color("9a968c"), true)
	for lx in range(int(canopy.size.x / 40.0)):
		canvas.draw_rect(Rect2(Vector2(canopy.position.x + 14.0 + float(lx) * 40.0, canopy.end.y + 1.0), Vector2(14.0, 3.0)), Color("fff6d0"), true)
	canvas.draw_rect(canopy, cream, true)
	canvas.draw_rect(Rect2(canopy.position + Vector2(0.0, 8.0), Vector2(canopy.size.x, 8.0)), red, true)
	canvas.draw_rect(Rect2(canopy.position, Vector2(canopy.size.x, 2.0)), Color("ffffff"), true)
	canvas.draw_string(font, canopy.position + Vector2(10.0, 15.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, cream)
	# v0.206 The light the soffit throws down over the islands, the canopy's
	# shadow line and a soft highlight on its fascia.
	var g := BuildingParts.lamp_glow(t, 0.3)
	var pool := PackedVector2Array([Vector2(canopy.position.x + 4.0, canopy.end.y + 6.0), Vector2(canopy.end.x - 4.0, canopy.end.y + 6.0), Vector2(canopy.end.x + 6.0, p.y - 36.0), Vector2(canopy.position.x - 6.0, p.y - 36.0)])
	canvas.draw_polygon(pool, PackedColorArray([Color(1.0, 0.95, 0.75, 0.16 * g), Color(1.0, 0.95, 0.75, 0.16 * g), Color(1.0, 0.95, 0.75, 0.0), Color(1.0, 0.95, 0.75, 0.0)]))
	BuildingParts.eave_shadow(canvas, canopy.position.x, canopy.end.x, canopy.end.y + 6.0, 6.0)
	canvas.draw_rect(Rect2(canopy.position + Vector2(0.0, canopy.size.y - 2.0), Vector2(canopy.size.x, 2.0)), Color("d8ccb0"), true)
	# Price sign on its pole at the road.
	var sx := p.x - w * 0.5 + 4.0
	canvas.draw_rect(Rect2(Vector2(sx - 3.0, p.y - 150.0), Vector2(6.0, 150.0)), STEEL_DARK, true)
	canvas.draw_rect(Rect2(Vector2(sx - 3.0, p.y - 150.0), Vector2(2.0, 150.0)), STEEL, true)
	canvas.draw_rect(Rect2(Vector2(sx - 7.0, p.y - 8.0), Vector2(14.0, 8.0)), CONCRETE, true)
	canvas.draw_rect(Rect2(Vector2(sx - 7.0, p.y - 8.0), Vector2(14.0, 2.0)), Color("ddd9cf"), true)
	var sign := Rect2(Vector2(sx - 30.0, p.y - 210.0), Vector2(60.0, 66.0))
	canvas.draw_rect(Rect2(sign.position + Vector2(3.0, 4.0), sign.size), Color(0.0, 0.0, 0.0, 0.25), true)
	canvas.draw_rect(sign, red, true)
	canvas.draw_rect(sign.grow(-3.0), cream, false, 1.0)
	canvas.draw_string(font, sign.position + Vector2(6.0, 16.0), title, HORIZONTAL_ALIGNMENT_LEFT, sign.size.x - 10.0, 10, cream)
	for row in range(2):
		var r := Rect2(sign.position + Vector2(5.0, 22.0 + float(row) * 20.0), Vector2(50.0, 16.0))
		canvas.draw_rect(r, Color("161a18"), true)
		var price := "3.49" if row == 0 else "4.19"
		var flicker := 1.0 if fmod(t + float(row), 7.0) > 0.12 else 0.4
		canvas.draw_string(font, r.position + Vector2(6.0, 13.0), price, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Night.lit(Color(1.0, 0.36, 0.2, flicker)))

## A chrome-trimmed roadside diner: stucco walls, a long window band with
## booths inside, a striped awning over the door, a rooftop cooler and the
## neon sign that blinks its name.
static func draw_diner(canvas: CanvasItem, base: Vector2, w: float, title: String, t: float, font: Font) -> void:
	var p := base.round()
	var x0 := roundf(p.x - w * 0.5)
	var wall := Rect2(Vector2(x0, p.y - 86.0), Vector2(w, 86.0))
	canvas.draw_rect(wall, Color("e8dcc0"), true)
	canvas.draw_rect(Rect2(Vector2(wall.end.x - 18.0, wall.position.y), Vector2(18.0, wall.size.y)), Color("d4c6a6"), true)
	# v0.206 Stucco: a light speckle and the sky wash down the wall.
	for k in range(int(w * 0.6)):
		var hs := _hash(k, int(p.x), 9)
		canvas.draw_rect(Rect2(Vector2(x0 + float(hs % int(w)), wall.position.y + 12.0 + float((hs / 7) % 70)), Vector2(1.0, 1.0)), Color(0.55, 0.48, 0.36, 0.22), true)
	BuildingParts.wall_wash(canvas, wall, 0.10, 0.16)
	BuildingParts.eave_shadow(canvas, x0, wall.end.x, wall.position.y, 8.0)
	# Roof slab seen from slightly above, parapet and chrome stripe.
	canvas.draw_rect(Rect2(Vector2(x0 - 6.0, wall.position.y - 16.0), Vector2(w + 12.0, 16.0)), Color("9a8e78"), true)
	canvas.draw_rect(Rect2(Vector2(x0 - 6.0, wall.position.y - 16.0), Vector2(w + 12.0, 3.0)), Color("b8ac94"), true)
	canvas.draw_rect(Rect2(Vector2(x0, wall.position.y + 4.0), Vector2(w, 4.0)), Color("c9d2d6"), true)
	canvas.draw_rect(Rect2(Vector2(x0, wall.position.y + 8.0), Vector2(w, 2.0)), Color("2aa8a0"), true)
	canvas.draw_rect(Rect2(Vector2(x0, wall.position.y + 4.0), Vector2(w, 1.0)), Color("f4f8fa"), true)
	canvas.draw_rect(Rect2(Vector2(x0, wall.position.y + 7.0), Vector2(w, 1.0)), Color("8e989c"), true)
	# Window band with booth backs and heads inside.
	var band := Rect2(Vector2(x0 + 10.0, wall.position.y + 18.0), Vector2(w - 70.0, 34.0))
	canvas.draw_rect(band, Color("f6e6a8"), true)
	for k in range(int(band.size.x / 30.0)):
		var bx := band.position.x + 4.0 + float(k) * 30.0
		canvas.draw_rect(Rect2(Vector2(bx, band.end.y - 12.0), Vector2(22.0, 12.0)), Color("c8402e"), true)
		if _hash(k, int(p.x), 5) % 2 == 0:
			canvas.draw_circle(Vector2(bx + 11.0, band.end.y - 18.0), 5.0, Color("8a5a3a") if k % 2 == 0 else Color("e8b48a"))
		canvas.draw_rect(Rect2(Vector2(bx + 25.0, band.position.y), Vector2(3.0, band.size.y)), Color("c9d2d6"), true)
	canvas.draw_rect(band, Color("c9d2d6"), false, 2.0)
	canvas.draw_line(band.position + Vector2(8.0, 4.0), band.position + Vector2(22.0, 26.0), Color(1.0, 1.0, 1.0, 0.4), 2.0)
	# Pendant lamps over the booths, a neon OPEN sign in the glass and a
	# chrome sill under the band.
	for k in range(int(band.size.x / 60.0)):
		var lx := band.position.x + 18.0 + float(k) * 60.0
		canvas.draw_line(Vector2(lx, band.position.y), Vector2(lx, band.position.y + 6.0), Color("5a5048"), 1.0)
		canvas.draw_rect(Rect2(Vector2(lx - 4.0, band.position.y + 6.0), Vector2(8.0, 3.0)), Color("c8402e"), true)
		canvas.draw_rect(Rect2(Vector2(lx - 3.0, band.position.y + 9.0), Vector2(6.0, 1.0)), Color(1.0, 0.95, 0.7, 0.9), true)
	var open_on := fmod(t + 0.4, 4.0) < 3.5
	var ob := Rect2(Vector2(band.end.x - 34.0, band.position.y + 4.0), Vector2(28.0, 11.0))
	canvas.draw_rect(ob, Color(0.1, 0.1, 0.12, 0.6), true)
	canvas.draw_rect(ob, Color("ff5a8a") if open_on else Color("6a3a4a"), false, 1.0)
	canvas.draw_string(font, ob.position + Vector2(3.0, 9.0), "OPEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("ff8ab0") if open_on else Color("7a4a5a"))
	canvas.draw_rect(Rect2(Vector2(band.position.x - 4.0, band.end.y + 2.0), Vector2(band.size.x + 8.0, 3.0)), Color("e2e8ea"), true)
	canvas.draw_rect(Rect2(Vector2(band.position.x - 4.0, band.end.y + 5.0), Vector2(band.size.x + 8.0, 1.0)), Color(0.0, 0.0, 0.0, 0.2), true)
	# Door and awning.
	var door := Rect2(Vector2(wall.end.x - 52.0, p.y - 62.0), Vector2(30.0, 62.0))
	canvas.draw_rect(door, Color("5f8ea0"), true)
	canvas.draw_rect(door, Color("c9d2d6"), false, 2.0)
	BuildingParts.window(canvas, Rect2(door.position + Vector2(4.0, 6.0), Vector2(22.0, 24.0)), Color("c9d2d6"), 0.6)
	canvas.draw_rect(Rect2(door.position + Vector2(4.0, 36.0), Vector2(22.0, 2.0)), Color("e6e6e0"), true)
	canvas.draw_rect(Rect2(door.position + Vector2(22.0, 30.0), Vector2(3.0, 6.0)), Color("e6e6e0"), true)
	var aw := Rect2(Vector2(door.position.x - 12.0, door.position.y - 14.0), Vector2(54.0, 12.0))
	for s in range(6):
		canvas.draw_rect(Rect2(Vector2(aw.position.x + float(s) * 9.0, aw.position.y), Vector2(9.0, aw.size.y)), Color("c8402e") if s % 2 == 0 else Color("f2ead8"), true)
	canvas.draw_rect(Rect2(Vector2(aw.position.x, aw.end.y), Vector2(aw.size.x, 3.0)), Color("8a2a1e"), true)
	canvas.draw_rect(Rect2(Vector2(x0, p.y - 10.0), Vector2(w, 10.0)), Color("c9d2d6"), true)
	canvas.draw_rect(Rect2(Vector2(x0, p.y - 10.0), Vector2(w, 2.0)), Color("eef2f4"), true)
	canvas.draw_rect(Rect2(Vector2(x0, p.y - 2.0), Vector2(w, 2.0)), Color("8e989c"), true)
	# Wall sconces by the door and a newspaper box.
	BuildingParts.wall_lamp(canvas, Vector2(door.position.x - 8.0, door.position.y + 10.0), t, 24.0, 0.0)
	BuildingParts.wall_lamp(canvas, Vector2(door.end.x + 8.0, door.position.y + 10.0), t, 24.0, 1.3)
	var nb := Rect2(Vector2(x0 + 14.0, p.y - 24.0), Vector2(14.0, 22.0))
	canvas.draw_rect(nb, Color("2a5d8f"), true)
	canvas.draw_rect(Rect2(nb.position + Vector2(2.0, 3.0), Vector2(10.0, 7.0)), Color("d8dcd6"), true)
	canvas.draw_rect(Rect2(nb.position, Vector2(3.0, nb.size.y)), Color("3d7ab0"), true)
	# Kitchen exhaust hood and vent stacks on the roof.
	BuildingParts.stack(canvas, x0 + w - 60.0, wall.position.y - 16.0, 18.0)
	BuildingParts.stack(canvas, x0 + w - 44.0, wall.position.y - 16.0, 12.0)
	var hood := Rect2(Vector2(x0 + w - 36.0, wall.position.y - 30.0), Vector2(26.0, 14.0))
	canvas.draw_rect(hood, Color("b8bec2"), true)
	canvas.draw_rect(Rect2(hood.position, Vector2(hood.size.x, 2.0)), Color("dfe3e6"), true)
	BuildingParts.vent(canvas, Rect2(hood.position + Vector2(4.0, 5.0), Vector2(18.0, 7.0)), Color("9aa0a6"))
	BuildingParts.contact_shadow(canvas, x0, wall.end.x, p.y, 7.0)
	# Rooftop cooler.
	BuildingParts.condenser(canvas, Rect2(Vector2(x0 + 24.0, wall.position.y - 36.0), Vector2(40.0, 22.0)), t, p.x)
	# Neon sign on two posts above the roof.
	var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 24.0
	var sign := Rect2(Vector2(roundf(p.x - tw * 0.5 + 16.0), wall.position.y - 62.0), Vector2(tw, 28.0))
	for px: float in [sign.position.x + 10.0, sign.end.x - 14.0]:
		canvas.draw_rect(Rect2(Vector2(px, sign.end.y), Vector2(4.0, 16.0)), STEEL_DARK, true)
	canvas.draw_rect(sign, Color("1a2a30"), true)
	var lit := fmod(t, 3.0) < 2.6
	var neon := Color("ff5a8a") if lit else Color("7a3a4a")
	canvas.draw_rect(sign.grow(-2.0), Night.lit(neon) if lit else neon, false, 2.0)
	canvas.draw_string(font, sign.position + Vector2(12.0, 20.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Night.lit(Color("7ff0ff")) if lit else Color("3a6a70"))
	if lit:
		canvas.draw_rect(sign.grow(4.0), Color(1.0, 0.35, 0.55, 0.12), true)

## The land auction: a white marquee with a scalloped red valance, folding
## chairs facing the auctioneer's podium, a parcel map on an easel and the
## banner across the front.
static func draw_auction_tent(canvas: CanvasItem, base: Vector2, w: float, title: String, t: float, font: Font) -> void:
	var p := base.round()
	var x0 := roundf(p.x - w * 0.5)
	var eave := p.y - 92.0
	# Back wall (inside, in shade) and the floor.
	canvas.draw_rect(Rect2(Vector2(x0, eave), Vector2(w, 22.0)), Color("d8d6ce"), true)
	canvas.draw_rect(Rect2(Vector2(x0, eave + 22.0), Vector2(w, p.y - eave - 22.0)), Color(0.55, 0.5, 0.42, 0.35), true)
	# Podium and the parcel map on its easel at the back.
	var pod := Rect2(Vector2(p.x - 18.0, eave + 6.0), Vector2(36.0, 30.0))
	canvas.draw_rect(pod, Color("6b3f26"), true)
	canvas.draw_rect(Rect2(pod.position, Vector2(pod.size.x, 4.0)), Color("8a5a3a"), true)
	canvas.draw_circle(pod.position + Vector2(18.0, -6.0), 6.0, Color("e8b48a"))
	canvas.draw_rect(Rect2(pod.position + Vector2(10.0, -2.0), Vector2(16.0, 8.0)), Color("2a3a5a"), true)
	var easel := Rect2(Vector2(x0 + 30.0, eave - 4.0), Vector2(58.0, 42.0))
	canvas.draw_line(Vector2(easel.position.x + 8.0, easel.end.y), Vector2(easel.position.x + 2.0, p.y - 40.0), Color("5e4630"), 2.0)
	canvas.draw_line(Vector2(easel.end.x - 8.0, easel.end.y), Vector2(easel.end.x - 2.0, p.y - 40.0), Color("5e4630"), 2.0)
	canvas.draw_rect(easel, Color("f4ecd8"), true)
	for k in range(4):
		var cell := Rect2(easel.position + Vector2(4.0 + float(k % 2) * 26.0, 4.0 + float(k / 2) * 18.0), Vector2(24.0, 16.0))
		canvas.draw_rect(cell, [Color("d9b878"), Color("c8a868"), Color("b8c878"), Color("e0a070")][k], true)
		canvas.draw_rect(cell, Color("8a5a2a"), false, 1.0)
	canvas.draw_rect(Rect2(easel.position + Vector2(30.0, 4.0), Vector2(24.0, 16.0)), Color("d8402a"), false, 2.0)
	# Rows of folding chairs.
	for row in range(3):
		var cy := eave + 46.0 + float(row) * 16.0
		var n := int((w - 60.0) / 22.0)
		for k in range(n):
			var cxp := x0 + 30.0 + float(k) * 22.0
			if absf(cxp + 6.0 - p.x) < 14.0:
				continue
			canvas.draw_rect(Rect2(Vector2(cxp, cy - 12.0), Vector2(12.0, 3.0)), Color("6d7478"), true)
			canvas.draw_rect(Rect2(Vector2(cxp, cy - 5.0), Vector2(12.0, 3.0)), Color("8a9096"), true)
			canvas.draw_rect(Rect2(Vector2(cxp + 1.0, cy - 2.0), Vector2(1.0, 4.0)), Color("4a5056"), true)
			canvas.draw_rect(Rect2(Vector2(cxp + 10.0, cy - 2.0), Vector2(1.0, 4.0)), Color("4a5056"), true)
	# Poles, roof, valance.
	for px: float in [x0 + 4.0, x0 + w * 0.5 - 2.0, x0 + w - 8.0]:
		canvas.draw_rect(Rect2(Vector2(px, eave), Vector2(4.0, p.y - eave)), Color("e6e2d6"), true)
	var peak := Vector2(p.x, eave - 52.0)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(x0 - 8.0, eave), Vector2(x0 + w * 0.22, eave - 40.0), peak, Vector2(x0 + w * 0.78, eave - 40.0), Vector2(x0 + w + 8.0, eave)]), Color("f4f2ec"))
	canvas.draw_colored_polygon(PackedVector2Array([peak, Vector2(x0 + w * 0.78, eave - 40.0), Vector2(x0 + w + 8.0, eave), Vector2(p.x + 20.0, eave)]), Color("dedad0"))
	canvas.draw_line(Vector2(x0 + w * 0.22, eave - 40.0), Vector2(x0 + w * 0.22, eave), Color("cfcbc0"), 1.0)
	canvas.draw_line(Vector2(x0 + w * 0.78, eave - 40.0), Vector2(x0 + w * 0.78, eave), Color("c4c0b4"), 1.0)
	canvas.draw_rect(Rect2(Vector2(peak.x - 1.0, peak.y - 16.0), Vector2(2.0, 16.0)), STEEL_DARK, true)
	var flap := sin(t * 4.0) * 3.0
	canvas.draw_colored_polygon(PackedVector2Array([peak + Vector2(1.0, -16.0), peak + Vector2(18.0, -12.0 + flap), peak + Vector2(1.0, -8.0)]), Color("ff8f5a"))
	var scallops := int((w + 16.0) / 18.0)
	for s in range(scallops):
		var sxp := x0 - 8.0 + float(s) * 18.0
		canvas.draw_rect(Rect2(Vector2(sxp, eave), Vector2(18.0, 8.0)), Color("c8402e") if s % 2 == 0 else Color("f4f2ec"), true)
		_ellipse(canvas, Vector2(sxp + 9.0, eave + 8.0), 9.0, 4.0, Color("c8402e") if s % 2 == 0 else Color("f4f2ec"), 10)
	# The banner across the front.
	var bw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 22.0
	var banner := Rect2(Vector2(roundf(p.x - bw * 0.5), eave - 30.0), Vector2(bw, 20.0))
	canvas.draw_rect(Rect2(banner.position + Vector2(2.0, 3.0), banner.size), Color(0.0, 0.0, 0.0, 0.2), true)
	canvas.draw_rect(banner, Color("1f4a7a"), true)
	canvas.draw_rect(banner.grow(-2.0), Color("ffcf72"), false, 1.0)
	canvas.draw_string(font, banner.position + Vector2(11.0, 15.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("fff6dc"))

# ---------------------------------------------------------------------------
# The tech hubs
# ---------------------------------------------------------------------------

## A hyperscale data hall: long windowless walls in two greys with a status
## light strip, a row of chillers on the roof with spinning fans, a loading
## dock with roller doors, the badge-reader entrance and the tenant's name.
static func draw_data_center(canvas: CanvasItem, base: Vector2, w: float, title: String, accent: Color, t: float, font: Font) -> void:
	var p := base.round()
	var x0 := roundf(p.x - w * 0.5)
	var wall_h := 118.0
	var wall := Rect2(Vector2(x0, p.y - wall_h), Vector2(w, wall_h))
	canvas.draw_rect(wall, Color("c8ccd0"), true)
	# Vertical panel joints, a darker plinth and a lighter frieze.
	var jx := x0 + 30.0
	while jx < wall.end.x - 6.0:
		canvas.draw_rect(Rect2(Vector2(jx, wall.position.y + 26.0), Vector2(1.0, wall_h - 40.0)), Color("aeb3b8"), true)
		jx += 30.0
	canvas.draw_rect(Rect2(Vector2(x0, p.y - 14.0), Vector2(w, 14.0)), Color("8e9499"), true)
	canvas.draw_rect(Rect2(wall.position, Vector2(w, 26.0)), Color("e2e5e8"), true)
	canvas.draw_rect(Rect2(Vector2(x0, wall.position.y + 26.0), Vector2(w, 4.0)), accent, true)
	canvas.draw_string(font, Vector2(x0 + 14.0, wall.position.y + 19.0), title, HORIZONTAL_ALIGNMENT_LEFT, w - 28.0, 14, Color("3a3f50"))
	# Louvre bands for the air handlers.
	for k in range(int(w / 120.0)):
		var lv := Rect2(Vector2(x0 + 40.0 + float(k) * 120.0, wall.position.y + 44.0), Vector2(70.0, 26.0))
		canvas.draw_rect(lv, Color("9aa0a6"), true)
		for ly in range(5):
			canvas.draw_rect(Rect2(Vector2(lv.position.x + 2.0, lv.position.y + 3.0 + float(ly) * 5.0), Vector2(lv.size.x - 4.0, 2.0)), Color("6d7478"), true)
	# Status strip of tiny lights running along the wall.
	for k in range(int(w / 12.0)):
		var on := (_hash(k, int(t * 2.0), 3) % 7) != 0
		canvas.draw_rect(Rect2(Vector2(x0 + 6.0 + float(k) * 12.0, wall.position.y + 80.0), Vector2(4.0, 2.0)), Color("64ff8c") if on else Color("2a4a34"), true)
	# v0.206 Light down the panels, rain streaks under the frieze.
	BuildingParts.wall_wash(canvas, Rect2(Vector2(x0, wall.position.y + 30.0), Vector2(w, wall_h - 44.0)), 0.10, 0.16)
	BuildingParts.grime(canvas, x0, wall.end.x, wall.position.y + 30.0, 20.0, int(p.x))
	BuildingParts.eave_shadow(canvas, x0, wall.end.x, wall.position.y + 30.0, 6.0)
	# Loading dock and roller doors at the east end, entrance at the west.
	var dock_x := wall.end.x - 150.0
	canvas.draw_rect(Rect2(Vector2(dock_x - 6.0, p.y - 20.0), Vector2(150.0, 20.0)), Color("6d7478"), true)
	for k in range(2):
		var door := Rect2(Vector2(dock_x + float(k) * 70.0, p.y - 74.0), Vector2(56.0, 54.0))
		canvas.draw_rect(door, Color("b0b5ba"), true)
		for ly in range(9):
			canvas.draw_rect(Rect2(Vector2(door.position.x, door.position.y + 3.0 + float(ly) * 6.0), Vector2(door.size.x, 1.0)), Color("8e9499"), true)
		canvas.draw_rect(Rect2(Vector2(door.position.x - 4.0, door.end.y), Vector2(4.0, 20.0)), Color("e2b43c"), true)
		BuildingParts.wall_wash(canvas, door, 0.06, 0.2)
		canvas.draw_rect(door.grow(2.0), Color("6d7478"), false, 2.0)
		BuildingParts.wall_lamp(canvas, Vector2(door.get_center().x, door.position.y - 8.0), t, 30.0, float(k))
	var ent := Rect2(Vector2(x0 + 40.0, p.y - 62.0), Vector2(46.0, 48.0))
	canvas.draw_rect(Rect2(Vector2(ent.position.x - 10.0, ent.position.y - 8.0), Vector2(ent.size.x + 20.0, 8.0)), Color("3a3f50"), true)
	canvas.draw_rect(ent, Color("4f7d8e"), true)
	canvas.draw_rect(Rect2(Vector2(ent.position.x + 22.0, ent.position.y), Vector2(2.0, ent.size.y)), Color("2f3d44"), true)
	canvas.draw_rect(Rect2(Vector2(ent.end.x + 6.0, ent.position.y + 18.0), Vector2(6.0, 10.0)), Color("2a2f33"), true)
	canvas.draw_rect(Rect2(Vector2(ent.end.x + 7.0, ent.position.y + 19.0), Vector2(4.0, 2.0)), Color("64ff8c") if fmod(t, 2.0) < 1.6 else Color("ffb347"), true)
	# Roof: parapet and the chiller row with spinning fans.
	canvas.draw_rect(Rect2(Vector2(x0 - 4.0, wall.position.y - 8.0), Vector2(w + 8.0, 8.0)), Color("9aa0a6"), true)
	var n := int((w - 40.0) / 64.0)
	for k in range(n):
		var cx := x0 + 30.0 + float(k) * 64.0
		var ch := Rect2(Vector2(cx, wall.position.y - 40.0), Vector2(54.0, 32.0))
		canvas.draw_rect(ch, Color("dfe3e6"), true)
		canvas.draw_rect(Rect2(Vector2(ch.end.x - 8.0, ch.position.y), Vector2(8.0, ch.size.y)), Color("b8bec2"), true)
		for fx in range(2):
			var fc := Vector2(ch.position.x + 14.0 + float(fx) * 22.0, ch.position.y + 6.0)
			_ellipse(canvas, fc, 9.0, 4.0, Color("3a3f44"), 12)
			var a := t * 9.0 + float(k + fx)
			canvas.draw_line(fc + Vector2(cos(a) * 8.0, sin(a) * 3.5), fc - Vector2(cos(a) * 8.0, sin(a) * 3.5), Color("8a9096"), 2.0)
		for ly in range(3):
			canvas.draw_rect(Rect2(Vector2(ch.position.x + 4.0, ch.position.y + 14.0 + float(ly) * 5.0), Vector2(ch.size.x - 14.0, 2.0)), Color("9aa0a6"), true)
		# Heat shimmer above the fans.
		var f := fmod(t * 0.8 + float(k) * 0.3, 1.0)
		canvas.draw_line(Vector2(ch.position.x + 18.0, ch.position.y - 4.0 - f * 16.0), Vector2(ch.position.x + 24.0, ch.position.y - 10.0 - f * 16.0), Color(1.0, 1.0, 1.0, 0.25 * (1.0 - f)), 2.0)
	# v0.206 Entrance glass, its lamp, cameras on both corners, downpipes,
	# bollards at the door, the backup generator's stacks and the building's
	# shadow on the slab.
	BuildingParts.window(canvas, Rect2(ent.position + Vector2(3.0, 3.0), Vector2(17.0, 30.0)), Color("2f3d44"), 0.25)
	BuildingParts.window(canvas, Rect2(ent.position + Vector2(26.0, 3.0), Vector2(17.0, 30.0)), Color("2f3d44"), 0.25)
	BuildingParts.wall_lamp(canvas, Vector2(ent.get_center().x, ent.position.y - 12.0), t, 28.0, 2.0)
	BuildingParts.camera(canvas, Vector2(x0 + 8.0, wall.position.y + 38.0), 1.0, t)
	BuildingParts.camera(canvas, Vector2(wall.end.x - 8.0, wall.position.y + 38.0), -1.0, t + 0.5)
	BuildingParts.downpipe(canvas, x0 + 6.0, wall.position.y, p.y - 14.0)
	BuildingParts.downpipe(canvas, wall.end.x - 6.0, wall.position.y, p.y - 14.0)
	BuildingParts.bollard(canvas, ent.position.x - 14.0, p.y, 16.0)
	BuildingParts.bollard(canvas, ent.end.x + 18.0, p.y, 16.0)
	for k in range(2):
		BuildingParts.stack(canvas, wall.end.x - 18.0 - float(k) * 10.0, wall.position.y - 8.0, 22.0 + float(k) * 6.0, Color("7d858a"))
	BuildingParts.contact_shadow(canvas, x0, wall.end.x, p.y, 8.0)

## A satellite dish on a concrete plinth: the tilted reflector, its rim and
## feed horn on three struts, and a slow blinking beacon.
static func draw_dish(canvas: CanvasItem, base: Vector2, r: float, sd: int, t: float) -> void:
	var p := base.round()
	canvas.draw_rect(Rect2(p + Vector2(-20.0, -12.0), Vector2(40.0, 12.0)), CONCRETE, true)
	canvas.draw_rect(Rect2(p + Vector2(-20.0, -12.0), Vector2(40.0, 2.0)), Color("dedbd2"), true)
	var mount := p + Vector2(0.0, -12.0)
	var hub := mount + Vector2(0.0, -r * 0.9 - 14.0)
	canvas.draw_rect(Rect2(Vector2(mount.x - 4.0, hub.y + 8.0), Vector2(8.0, mount.y - hub.y - 8.0)), STEEL_DARK, true)
	canvas.draw_rect(Rect2(Vector2(mount.x - 10.0, hub.y + 4.0), Vector2(20.0, 10.0)), STEEL, true)
	# Reflector facing up and to one side.
	var lean := -0.5 if sd % 2 == 0 else 0.5
	var face := hub + Vector2(lean * r * 0.3, -r * 0.2)
	var pts := PackedVector2Array()
	for i in range(24):
		var a := float(i) / 24.0 * TAU
		var v := Vector2(cos(a) * r, sin(a) * r * 0.62).rotated(lean * 0.5)
		pts.append(face + v)
	canvas.draw_colored_polygon(pts, Color("e8ecee"))
	var inner := PackedVector2Array()
	for i in range(24):
		var a := float(i) / 24.0 * TAU
		inner.append(face + Vector2(cos(a) * r * 0.8, sin(a) * r * 0.48).rotated(lean * 0.5) + Vector2(lean * 3.0, 2.0))
	canvas.draw_colored_polygon(inner, Color("c9cfd2"))
	canvas.draw_polyline(pts + PackedVector2Array([pts[0]]), Color("9aa3a8"), 2.0)
	var horn := face + Vector2(-lean * r * 0.4, -r * 0.55)
	for k in range(3):
		var a := float(k) / 3.0 * TAU + 0.6
		canvas.draw_line(face + Vector2(cos(a) * r * 0.75, sin(a) * r * 0.45).rotated(lean * 0.5), horn, STEEL_DARK, 1.0)
	canvas.draw_rect(Rect2(horn - Vector2(3.0, 4.0), Vector2(6.0, 8.0)), Color("5d6469"), true)
	if fmod(t + float(sd) * 0.7, 2.4) < 0.3:
		canvas.draw_circle(horn + Vector2(0.0, -6.0), 3.0, Color("ff5a5a"))

## Vector's firmware test container: a 20 ft box with its side opened up
## behind glass, racks of miners blinking as firmware is tuned, the bench
## with a laptop and the sign above.
static func draw_test_rig(canvas: CanvasItem, base: Vector2, w: float, title: String, t: float, font: Font) -> void:
	var p := base.round()
	var x0 := roundf(p.x - w * 0.5)
	var box := Rect2(Vector2(x0, p.y - 88.0), Vector2(w, 82.0))
	canvas.draw_rect(Rect2(Vector2(x0 + 6.0, p.y - 6.0), Vector2(14.0, 6.0)), Color("3a3f44"), true)
	canvas.draw_rect(Rect2(Vector2(box.end.x - 20.0, p.y - 6.0), Vector2(14.0, 6.0)), Color("3a3f44"), true)
	canvas.draw_rect(box, Color("2f6f9a"), true)
	canvas.draw_rect(Rect2(box.position, Vector2(w, 4.0)), Color("4a8ab4"), true)
	canvas.draw_rect(Rect2(Vector2(box.position.x, box.end.y - 4.0), Vector2(w, 4.0)), Color("1f4a68"), true)
	# The glass side and the racks behind it.
	var glass := Rect2(box.position + Vector2(12.0, 12.0), Vector2(w - 24.0, 56.0))
	canvas.draw_rect(glass, Color("16212a"), true)
	var cols := int(glass.size.x / 22.0)
	for c in range(cols):
		for r in range(4):
			var unit := Rect2(glass.position + Vector2(4.0 + float(c) * 22.0, 4.0 + float(r) * 13.0), Vector2(18.0, 10.0))
			canvas.draw_rect(unit, Color("3a4148"), true)
			canvas.draw_rect(Rect2(unit.position + Vector2(2.0, 3.0), Vector2(6.0, 4.0)), Color("1a1f24"), true)
			var hh := _hash(c, r, int(t * 3.0))
			canvas.draw_rect(Rect2(unit.position + Vector2(12.0, 3.0), Vector2(2.0, 2.0)), Night.lit(Color("64ff8c") if hh % 4 != 0 else Color("ffb347")), true)
	canvas.draw_rect(glass, Color("9fb3b8"), false, 2.0)
	canvas.draw_line(glass.position + Vector2(10.0, 4.0), glass.position + Vector2(30.0, 40.0), Color(1.0, 1.0, 1.0, 0.18), 3.0)
	# Bench and laptop in front.
	var bench := Rect2(Vector2(box.end.x - 76.0, p.y - 30.0), Vector2(60.0, 6.0))
	canvas.draw_rect(bench, Color("8a6a48"), true)
	canvas.draw_rect(Rect2(Vector2(bench.position.x + 2.0, bench.end.y), Vector2(3.0, 24.0)), STEEL_DARK, true)
	canvas.draw_rect(Rect2(Vector2(bench.end.x - 5.0, bench.end.y), Vector2(3.0, 24.0)), STEEL_DARK, true)
	canvas.draw_rect(Rect2(Vector2(bench.position.x + 16.0, bench.position.y - 14.0), Vector2(22.0, 14.0)), Color("2a2f33"), true)
	canvas.draw_rect(Rect2(Vector2(bench.position.x + 18.0, bench.position.y - 12.0), Vector2(18.0, 9.0)), Color("52e7ff") if fmod(t, 1.2) < 0.9 else Color("3ab0c8"), true)
	# The sign on the roof.
	var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 16.0
	var sign := Rect2(Vector2(roundf(p.x - tw * 0.5), box.position.y - 30.0), Vector2(tw, 18.0))
	for px: float in [sign.position.x + 8.0, sign.end.x - 10.0]:
		canvas.draw_rect(Rect2(Vector2(px, sign.end.y), Vector2(2.0, 12.0)), STEEL_DARK, true)
	canvas.draw_rect(sign, Color("0d1a24"), true)
	canvas.draw_rect(Rect2(sign.position, Vector2(4.0, sign.size.y)), Color("52e7ff"), true)
	canvas.draw_string(font, sign.position + Vector2(9.0, 13.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Night.lit(Color("dffaff")))

## A small modular reactor: the round containment with its white dome and a
## beacon, the turbine hall beside it with stepped roof and louvres, a vent
## stack, and the unit's name on the hall.
static func draw_smr(canvas: CanvasItem, base: Vector2, w: float, title: String, t: float, font: Font) -> void:
	var p := base.round()
	var x0 := roundf(p.x - w * 0.5)
	var cw := w * 0.44
	var ch := 150.0
	var cx := x0 + cw * 0.5 + 6.0
	# Turbine hall (behind and to the right).
	var hall := Rect2(Vector2(x0 + cw - 10.0, p.y - 112.0), Vector2(w - cw + 10.0, 112.0))
	canvas.draw_rect(hall, Color("d8dcd6"), true)
	canvas.draw_rect(Rect2(Vector2(hall.position.x, hall.position.y - 12.0), Vector2(hall.size.x * 0.62, 12.0)), Color("b8bcb4"), true)
	canvas.draw_rect(Rect2(Vector2(hall.position.x + hall.size.x * 0.62, hall.position.y - 4.0), Vector2(hall.size.x * 0.38, 4.0)), Color("b8bcb4"), true)
	canvas.draw_rect(Rect2(Vector2(hall.position.x, hall.position.y), Vector2(hall.size.x, 4.0)), Color("c6f26b").darkened(0.2), true)
	for k in range(int(hall.size.x / 40.0)):
		var lv := Rect2(Vector2(hall.position.x + 20.0 + float(k) * 40.0, hall.position.y + 30.0), Vector2(24.0, 30.0))
		canvas.draw_rect(lv, Color("9aa0a6"), true)
		for ly in range(5):
			canvas.draw_rect(Rect2(Vector2(lv.position.x + 2.0, lv.position.y + 3.0 + float(ly) * 6.0), Vector2(20.0, 2.0)), Color("6d7478"), true)
	canvas.draw_string(font, hall.position + Vector2(14.0, 20.0), title, HORIZONTAL_ALIGNMENT_LEFT, hall.size.x - 20.0, 13, Color("3a4a2a"))
	var door := Rect2(Vector2(hall.end.x - 70.0, p.y - 56.0), Vector2(50.0, 56.0))
	canvas.draw_rect(door, Color("a9aea6"), true)
	for ly in range(9):
		canvas.draw_rect(Rect2(Vector2(door.position.x, door.position.y + 3.0 + float(ly) * 6.0), Vector2(door.size.x, 1.0)), Color("878c84"), true)
	# Vent stack.
	var stack := Rect2(Vector2(hall.end.x - 34.0, hall.position.y - 120.0), Vector2(14.0, 120.0))
	canvas.draw_rect(stack, Color("e6e8e2"), true)
	for b in range(3):
		canvas.draw_rect(Rect2(Vector2(stack.position.x, stack.position.y + 10.0 + float(b) * 36.0), Vector2(14.0, 4.0)), Color("c8402e"), true)
	# Containment: a cylinder with horizontal shading and the dome.
	var cyl := Rect2(Vector2(cx - cw * 0.5, p.y - ch), Vector2(cw, ch))
	canvas.draw_rect(cyl, Color("e9ebe6"), true)
	canvas.draw_rect(Rect2(Vector2(cyl.end.x - cw * 0.3, cyl.position.y), Vector2(cw * 0.3, ch)), Color("cfd2cc"), true)
	canvas.draw_rect(Rect2(Vector2(cyl.position.x, cyl.position.y), Vector2(cw * 0.12, ch)), Color("f6f7f4"), true)
	for b in range(4):
		canvas.draw_rect(Rect2(Vector2(cyl.position.x, cyl.position.y + 24.0 + float(b) * 32.0), Vector2(cw, 2.0)), Color("c4c8c0"), true)
	var dome_r := cw * 0.5
	var dome := PackedVector2Array()
	for i in range(17):
		var a := PI + float(i) / 16.0 * PI
		dome.append(Vector2(cx + cos(a) * dome_r, cyl.position.y + sin(a) * dome_r * 0.7))
	canvas.draw_colored_polygon(dome, Color("f4f5f2"))
	var shade := PackedVector2Array()
	for i in range(9):
		var a := PI * 1.5 + float(i) / 8.0 * PI * 0.5
		shade.append(Vector2(cx + cos(a) * dome_r, cyl.position.y + sin(a) * dome_r * 0.7))
	shade.append(Vector2(cx, cyl.position.y))
	canvas.draw_colored_polygon(shade, Color("dcdfd8"))
	canvas.draw_rect(Rect2(Vector2(cyl.position.x, cyl.position.y - 2.0), Vector2(cw, 4.0)), Color("b8bcb4"), true)
	var top := Vector2(cx, cyl.position.y - dome_r * 0.7)
	canvas.draw_rect(Rect2(top + Vector2(-1.0, -12.0), Vector2(2.0, 12.0)), STEEL_DARK, true)
	if fmod(t, 1.8) < 0.5:
		canvas.draw_circle(top + Vector2(0.0, -13.0), 4.0, Color("ff5a5a"))
		canvas.draw_circle(top + Vector2(0.0, -13.0), 8.0, Color(1.0, 0.35, 0.35, 0.2))
	# The equipment hatch and the trefoil plate at the foot.
	canvas.draw_rect(Rect2(Vector2(cx - 18.0, p.y - 44.0), Vector2(36.0, 44.0)), Color("8e9499"), true)
	canvas.draw_rect(Rect2(Vector2(cx - 18.0, p.y - 44.0), Vector2(36.0, 3.0)), Color("e2b43c"), true)
	var tre := Vector2(cyl.position.x + 26.0, p.y - 70.0)
	canvas.draw_circle(tre, 9.0, Color("f7d154"))
	for k in range(3):
		var a := -PI * 0.5 + float(k) * TAU / 3.0
		canvas.draw_colored_polygon(PackedVector2Array([tre, tre + Vector2(cos(a - 0.45), sin(a - 0.45)) * 8.0, tre + Vector2(cos(a + 0.45), sin(a + 0.45)) * 8.0]), Color("2a2a2a"))
	canvas.draw_circle(tre, 2.0, Color("2a2a2a"))

## A glass greenhouse (Venlo roof): ridged glass spans, mullioned walls,
## rows of tomato plants and a warm grow-light glow inside, a door and the
## heat pipe coming in low on the side.
static func draw_greenhouse(canvas: CanvasItem, base: Vector2, w: float, title: String, sd: int, t: float, font: Font) -> void:
	var p := base.round()
	var x0 := roundf(p.x - w * 0.5)
	var wall_h := 70.0
	var wall := Rect2(Vector2(x0, p.y - wall_h), Vector2(w, wall_h))
	var glow := 0.08 + 0.04 * sin(t * 0.7 + float(sd))
	canvas.draw_rect(wall, Color(0.78, 0.9, 0.86, 1.0), true)
	# Light falls from the glass roof: brighter up top inside.
	BuildingParts.wall_wash(canvas, wall, 0.18, 0.10)
	# Grow lights hanging under the roof truss.
	for k in range(int(w / 40.0)):
		var lx := x0 + 20.0 + float(k) * 40.0
		canvas.draw_line(Vector2(lx, wall.position.y + 2.0), Vector2(lx, wall.position.y + 10.0), Color(0.3, 0.32, 0.3, 0.6), 1.0)
		canvas.draw_rect(Rect2(Vector2(lx - 8.0, wall.position.y + 10.0), Vector2(16.0, 2.0)), Color("8a9094"), true)
		canvas.draw_rect(Rect2(Vector2(lx - 7.0, wall.position.y + 13.0), Vector2(14.0, 1.0)), Color(1.0, 0.55, 0.85, 0.9), true)
	# Plants inside: three staggered rows of tomato vines on stakes and
	# trellis wire, leaves in clumps, with red and ripening fruit.
	for row in range(3):
		var y := wall.position.y + 24.0 + float(row) * 14.0
		var leaf := Color("4f8a3a").darkened(0.12 * float(row))
		canvas.draw_rect(Rect2(Vector2(x0 + 6.0, y + 9.0), Vector2(w - 12.0, 2.0)), Color("6b4a2e").darkened(0.1 * float(row)), true)
		canvas.draw_rect(Rect2(Vector2(x0 + 6.0, y - 1.0), Vector2(w - 12.0, 1.0)), Color(0.85, 0.85, 0.8, 0.35), true)
		for k in range(int((w - 12.0) / 10.0)):
			var hh := _hash(k, row, sd)
			var cx := x0 + 11.0 + float(k) * 10.0 + float(row % 2) * 3.0
			if cx > wall.end.x - 8.0:
				continue
			canvas.draw_rect(Rect2(Vector2(cx, y - 1.0), Vector2(1.0, 11.0)), Color("8a7a5a"), true)
			canvas.draw_circle(Vector2(cx - 1.0, y + 3.0 + float(hh % 3)), 4.0, leaf)
			canvas.draw_circle(Vector2(cx + 2.0, y + 6.0), 3.5, leaf.darkened(0.12))
			canvas.draw_circle(Vector2(cx - 2.0, y + 1.0 + float(hh % 2)), 2.0, leaf.lightened(0.18))
			if hh % 3 == 0:
				canvas.draw_rect(Rect2(Vector2(cx - 3.0 + float(hh % 4), y + 2.0 + float(hh % 5)), Vector2(3.0, 3.0)), Color("e0483a"), true)
				canvas.draw_rect(Rect2(Vector2(cx - 3.0 + float(hh % 4), y + 2.0 + float(hh % 5)), Vector2(1.0, 1.0)), Color("ff9a8a"), true)
			elif hh % 5 == 1:
				canvas.draw_rect(Rect2(Vector2(cx + 1.0, y + 4.0), Vector2(3.0, 3.0)), Color("e0a03a"), true)
	canvas.draw_rect(wall, Color(1.0, 0.6, 0.85, glow), true)
	# Mullions and the base wall.
	var mx := x0
	while mx <= wall.end.x:
		canvas.draw_rect(Rect2(Vector2(mx, wall.position.y), Vector2(2.0, wall_h)), Color("e8ecea"), true)
		mx += 20.0
	for ty: float in [wall.position.y + 22.0, wall.position.y + 44.0]:
		canvas.draw_rect(Rect2(Vector2(x0, ty), Vector2(w, 1.0)), Color(0.92, 0.94, 0.93, 0.8), true)
	# Sky reflections sweeping across the panes.
	var wp := PackedVector2Array([wall.position, Vector2(wall.end.x, wall.position.y), wall.end, Vector2(x0, wall.end.y)])
	var rx0 := x0 + fmod(float(sd) * 53.0, w * 0.5)
	for k in range(3):
		var sx := rx0 + float(k) * w * 0.31
		var streak := PackedVector2Array([Vector2(sx, wall.position.y), Vector2(sx + 14.0 - float(k) * 4.0, wall.position.y), Vector2(sx - 22.0 - float(k) * 4.0, wall.end.y), Vector2(sx - 36.0, wall.end.y)])
		for c in Geometry2D.intersect_polygons(streak, wp):
			canvas.draw_colored_polygon(c, Color(1.0, 1.0, 1.0, 0.16))
	canvas.draw_rect(Rect2(Vector2(x0, p.y - 12.0), Vector2(w, 12.0)), Color("b8b4a8"), true)
	canvas.draw_rect(Rect2(Vector2(x0, p.y - 12.0), Vector2(w, 2.0)), Color("d2cec2"), true)
	var bj := x0 + 16.0
	while bj < wall.end.x:
		canvas.draw_rect(Rect2(Vector2(bj, p.y - 10.0), Vector2(1.0, 10.0)), Color("a29e92"), true)
		bj += 32.0
	canvas.draw_rect(Rect2(Vector2(x0, wall.position.y), Vector2(w, 3.0)), Color("f2f4f2"), true)
	# Ridged roof spans.
	var spans := maxi(2, int(w / 64.0))
	var sw := w / float(spans)
	for s in range(spans):
		var a := Vector2(x0 + float(s) * sw, wall.position.y)
		var b := Vector2(a.x + sw, wall.position.y)
		var peak := Vector2(a.x + sw * 0.5, wall.position.y - 34.0)
		canvas.draw_colored_polygon(PackedVector2Array([a, peak, b]), Color(0.82, 0.93, 0.92, 1.0))
		canvas.draw_colored_polygon(PackedVector2Array([peak, b, Vector2(peak.x, wall.position.y)]), Color(0.72, 0.84, 0.84, 1.0))
		canvas.draw_line(a, peak, Color("f2f4f2"), 2.0)
		canvas.draw_line(peak, b, Color("d0d8d6"), 2.0)
		canvas.draw_line(peak + Vector2(-sw * 0.22, 15.0), peak + Vector2(-sw * 0.1, 6.0), Color(1.0, 1.0, 1.0, 0.6), 2.0)
		# Glazing bars down each slope, the gutter between spans, and a
		# ridge vent propped open on every other span.
		for g in range(1, 4):
			var f := float(g) / 4.0
			canvas.draw_line(a.lerp(peak, f), Vector2(a.lerp(peak, f).x, wall.position.y), Color(0.95, 0.97, 0.96, 0.5), 1.0)
			canvas.draw_line(b.lerp(peak, f), Vector2(b.lerp(peak, f).x, wall.position.y), Color(0.85, 0.9, 0.9, 0.5), 1.0)
		canvas.draw_rect(Rect2(Vector2(a.x - 2.0, wall.position.y - 2.0), Vector2(4.0, 4.0)), Color("a8b0ae"), true)
		if (s + sd) % 2 == 0:
			var v0 := peak.lerp(a, 0.08)
			var v1 := peak.lerp(a, 0.42)
			var lift := Vector2(-3.0, -7.0)
			canvas.draw_colored_polygon(PackedVector2Array([v0, v1, v1 + lift, v0 + lift]), Color(0.9, 0.97, 0.96, 0.9))
			canvas.draw_line(v1, v1 + lift, Color("8a9290"), 1.0)
	# Door and the heat pipe.
	var door := Rect2(Vector2(wall.end.x - 40.0, p.y - 52.0), Vector2(26.0, 40.0))
	canvas.draw_rect(door, Color(0.6, 0.78, 0.74, 1.0), true)
	canvas.draw_rect(door, Color("e8ecea"), false, 2.0)
	canvas.draw_rect(Rect2(Vector2(x0 - 30.0, p.y - 22.0), Vector2(34.0, 8.0)), Color("c8c2b0"), true)
	canvas.draw_rect(Rect2(Vector2(x0 - 30.0, p.y - 22.0), Vector2(34.0, 2.0)), Color("e2ddd0"), true)
	canvas.draw_rect(Rect2(Vector2(x0 - 26.0, p.y - 14.0), Vector2(3.0, 14.0)), STEEL_DARK, true)
	# v0.206 Exhaust fans in the gable wall, the door's push bar and glass,
	# a water butt by the door, and the shadow at the base.
	for k in range(2):
		var fc := Vector2(x0 + 22.0 + float(k) * 34.0, wall.position.y + 12.0)
		canvas.draw_rect(Rect2(fc - Vector2(12.0, 9.0), Vector2(24.0, 18.0)), Color("7d858a"), true)
		canvas.draw_circle(fc, 8.0, Color("2f3438"))
		for b in range(3):
			var ang := t * 7.0 + float(k) + TAU * float(b) / 3.0
			canvas.draw_line(fc, fc + Vector2(cos(ang), sin(ang)) * 7.0, Color("a0a8ae"), 2.0)
		canvas.draw_circle(fc, 2.0, Color("c9cdd0"))
	canvas.draw_rect(Rect2(door.position + Vector2(3.0, 4.0), Vector2(door.size.x - 6.0, 16.0)), Color(1.0, 1.0, 1.0, 0.25), true)
	canvas.draw_rect(Rect2(door.position + Vector2(3.0, 24.0), Vector2(door.size.x - 6.0, 2.0)), Color("c9cdd0"), true)
	var butt := Rect2(Vector2(door.end.x + 3.0, p.y - 20.0), Vector2(12.0, 20.0))
	canvas.draw_rect(butt, Color("3d6a4a"), true)
	canvas.draw_rect(Rect2(butt.position, Vector2(3.0, butt.size.y)), Color("5a8a64"), true)
	canvas.draw_rect(Rect2(butt.position - Vector2(1.0, 2.0), Vector2(14.0, 3.0)), Color("2a4a34"), true)
	BuildingParts.downpipe(canvas, door.end.x + 9.0, wall.position.y, butt.position.y - 2.0, Color("a8b0ae"))
	BuildingParts.contact_shadow(canvas, x0, wall.end.x, p.y, 7.0)
	if title != "":
		var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 14.0
		var sign := Rect2(Vector2(x0 + 10.0, p.y - 40.0), Vector2(tw, 16.0))
		canvas.draw_rect(sign, Color("6b3f26"), true)
		canvas.draw_string(font, sign.position + Vector2(7.0, 12.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("ffe0b0"))

## A containerised gas genset: louvred enclosure, radiator end, the exhaust
## silencer and stack puffing, a fuel line and a small name plate.
static func draw_genset(canvas: CanvasItem, base: Vector2, w: float, title: String, t: float, sd: int, font: Font) -> void:
	var p := base.round()
	var x0 := roundf(p.x - w * 0.5)
	var box := Rect2(Vector2(x0, p.y - 58.0), Vector2(w, 52.0))
	canvas.draw_rect(Rect2(Vector2(x0 + 4.0, p.y - 6.0), Vector2(w - 8.0, 6.0)), Color("3a3f44"), true)
	canvas.draw_rect(box, Color("7a8a6a"), true)
	canvas.draw_rect(Rect2(box.position, Vector2(w, 4.0)), Color("94a482"), true)
	canvas.draw_rect(Rect2(Vector2(box.end.x - 24.0, box.position.y + 4.0), Vector2(24.0, 48.0)), Color("66745a"), true)
	for k in range(int((w - 34.0) / 14.0)):
		var lv := Rect2(Vector2(x0 + 8.0 + float(k) * 14.0, box.position.y + 12.0), Vector2(10.0, 28.0))
		canvas.draw_rect(lv, Color("5d6a50"), true)
	for ly in range(6):
		canvas.draw_rect(Rect2(Vector2(box.end.x - 22.0, box.position.y + 8.0 + float(ly) * 7.0), Vector2(20.0, 3.0)), Color("4a5640"), true)
	# Silencer and stack.
	var sil := Rect2(Vector2(x0 + w * 0.3, box.position.y - 14.0), Vector2(w * 0.34, 12.0))
	canvas.draw_rect(sil, Color("9aa0a6"), true)
	canvas.draw_rect(Rect2(sil.position, Vector2(sil.size.x, 2.0)), Color("c0c6ca"), true)
	var stack := Rect2(Vector2(sil.end.x - 10.0, sil.position.y - 40.0), Vector2(8.0, 40.0))
	canvas.draw_rect(stack, Color("6d7478"), true)
	canvas.draw_rect(Rect2(stack.position, Vector2(8.0, 3.0)), Color("3a3f44"), true)
	for j in range(4):
		var f := fmod(t * 0.45 + float(j) / 4.0 + float(sd) * 0.13, 1.0)
		var c := Vector2(stack.position.x + 4.0 + f * 18.0 + sin(t + float(j)) * 2.0, stack.position.y - f * 50.0)
		canvas.draw_circle(c, 3.0 + f * 9.0, Color(0.55, 0.55, 0.55, 0.35 * (1.0 - f)))
	if title != "":
		canvas.draw_rect(Rect2(box.position + Vector2(8.0, 42.0), Vector2(40.0, 9.0)), Color("e6e2d6"), true)
		canvas.draw_string(font, box.position + Vector2(10.0, 50.0), title, HORIZONTAL_ALIGNMENT_LEFT, 36.0, 8, Color("2a2f33"))
