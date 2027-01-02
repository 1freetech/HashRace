extends RefCounted

# v0.194 Grid & Government set pieces on HQ City's scale (a person is 80x120,
# a storefront 243 wide). Each piece stands on its base point, its ground
# line, so region_map.gd depth-sorts it with the player. footprint() gives a
# piece's collision, the area kept free of trees, its shadow and the screen
# rect used for culling; draw() paints it. Conductors between pylons hang
# above everything, so region_map.gd draws them last with draw_wires().

const BuildingParts = preload("res://scripts/building_parts.gd")
const Night = preload("res://scripts/region_night.gd")
const VehicleParts = preload("res://scripts/vehicle_parts.gd")
const VehicleScale = preload("res://scripts/vehicle_scale.gd")
const CarModels = preload("res://scripts/car_models.gd")
const SiteCampus = preload("res://scripts/site_campus.gd")

const KINDS: Array = ["pylon", "gantry", "breaker", "switch", "bus", "control_house", "lightning_mast", "battery",
	"pv_row", "turbine_hall", "hrsg", "chimney", "cooling_tower", "radio_mast", "board", "statue", "notice_board",
	"danger_sign", "plate"]

const STEEL := Color("737d82")
const STEEL_DARK := Color("4f575b")
const PORCELAIN := Color("8a5a3c")
const GLASS := Color("3c4e5e")
const WIRE := Color(0.13, 0.14, 0.15, 0.85)
const SHADOW := Color(0.04, 0.07, 0.08, 0.26)
const YELLOW := Color("e0b12a")
## Lattice pylon: height, and its cross-arms as [height above the base, reach].
const PYLON_H := 250.0
const PYLON_ARMS: Array = [[205.0, 58.0], [160.0, 78.0], [115.0, 64.0]]
const PYLON_STRING := 22.0
## Road vehicles seen side on.
const VEHICLE_LEN := {"car": 84.0, "van": 104.0, "bus": 204.0, "truck": 176.0,
	"hatch": 76.0, "pickup": 96.0, "suv": 92.0, "ev": 90.0, "sports": 90.0}

## v0.213 Which car a "car" slot in traffic becomes: mostly sedans, then
## hatchbacks, pickups, SUVs, electric sedans and the odd sports coupe.
static func traffic_model(h: int) -> String:
	var r := h % 20
	if r < 7:
		return "car"
	if r < 11:
		return "hatch"
	if r < 14:
		return "pickup"
	if r < 17:
		return "suv"
	if r < 19:
		return "ev"
	return "sports"
const CAR_COLORS: Array = [Color("c8402e"), Color("2a5d8f"), Color("e6e6e0"), Color("3d7a4a"), Color("2b2f33"), Color("c9a23a"), Color("8a8f94"), Color("6b3f8a")]

static func _hash(x: int, y: int, salt: int = 0) -> int:
	var h := x * 374761393 + y * 668265263 + salt * 2246822519
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))

# ---------------------------------------------------------------------------
# Footprints
# ---------------------------------------------------------------------------

## {"vis": screen rect, "solids": [Rect2], "shadow": Rect2 (empty = none),
## "avoid": Rect2 kept free of trees, "sort": y it depth-sorts at}.
static func footprint(d: Dictionary) -> Dictionary:
	var p: Vector2 = (d["pos"] as Vector2).round()
	var kind := String(d["kind"])
	var vis := Rect2(p - Vector2(40.0, 80.0), Vector2(80.0, 84.0))
	var solids: Array = []
	var shadow := Rect2()
	var avoid := Rect2()
	var base_avoid := Rect2(p - Vector2(50.0, 60.0), Vector2(100.0, 70.0))
	match kind:
		"pylon":
			vis = Rect2(p + Vector2(-96.0, -PYLON_H - 24.0), Vector2(192.0, PYLON_H + 30.0))
			solids.append(Rect2(p + Vector2(-34.0, -12.0), Vector2(68.0, 12.0)))
			avoid = Rect2(p + Vector2(-70.0, -50.0), Vector2(140.0, 60.0))
		"gantry":
			var span := float(d.get("span", 400.0))
			var h := float(d.get("h", 160.0))
			vis = Rect2(Vector2(p.x - span * 0.5 - 20.0, p.y - h - 34.0), Vector2(span + 40.0, h + 40.0))
			if d.has("drop"):
				vis = vis.expand(Vector2(p.x, float(d["drop"]) + 4.0))
			for side: float in [-1.0, 1.0]:
				solids.append(Rect2(Vector2(p.x + side * span * 0.5 - 12.0, p.y - 12.0), Vector2(24.0, 12.0)))
			avoid = vis
		"breaker":
			vis = Rect2(p + Vector2(-44.0, -112.0), Vector2(88.0, 116.0))
			solids.append(Rect2(p + Vector2(-32.0, -14.0), Vector2(64.0, 12.0)))
			shadow = Rect2(p + Vector2(-30.0, -66.0), Vector2(60.0, 66.0))
			avoid = vis.grow(10.0)
		"switch":
			vis = Rect2(p + Vector2(-44.0, -86.0), Vector2(88.0, 90.0))
			solids.append(Rect2(p + Vector2(-38.0, -12.0), Vector2(76.0, 10.0)))
			avoid = vis.grow(10.0)
		"bus":
			var length := float(d.get("len", 400.0))
			var h := float(d.get("h", 54.0))
			vis = Rect2(p + Vector2(-10.0, -h - 8.0), Vector2(length + 20.0, h + 12.0))
			solids.append(Rect2(p + Vector2(-8.0, -10.0), Vector2(length + 16.0, 8.0)))
			avoid = vis.grow(10.0)
		"control_house":
			var w := float(d.get("w", 200.0))
			var h := float(d.get("h", 90.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 6.0, p.y - h - 52.0), Vector2(w + 12.0, h + 56.0))
			solids.append(Rect2(Vector2(p.x - w * 0.5, p.y - h * 0.55), Vector2(w, h * 0.55 - 2.0)))
			shadow = Rect2(Vector2(p.x - w * 0.5, p.y - h - 18.0), Vector2(w, h + 18.0))
			avoid = vis.grow(18.0)
		"lightning_mast":
			var h := float(d.get("h", 170.0))
			vis = Rect2(p + Vector2(-12.0, -h - 22.0), Vector2(24.0, h + 26.0))
			solids.append(Rect2(p + Vector2(-8.0, -8.0), Vector2(16.0, 8.0)))
			avoid = base_avoid
		"battery":
			vis = Rect2(p + Vector2(-78.0, -66.0), Vector2(156.0, 70.0))
			solids.append(Rect2(p + Vector2(-75.0, -30.0), Vector2(150.0, 28.0)))
			shadow = Rect2(p + Vector2(-75.0, -64.0), Vector2(150.0, 64.0))
			avoid = vis.grow(18.0)
		"pv_row":
			var length := float(d.get("len", 400.0))
			vis = Rect2(p + Vector2(-4.0, -50.0), Vector2(length + 16.0, 56.0))
			solids.append(Rect2(p + Vector2(0.0, -18.0), Vector2(length, 16.0)))
			avoid = vis.grow(12.0)
		"turbine_hall":
			var w := float(d.get("w", 440.0))
			var h := float(d.get("wall", 150.0)) + float(d.get("roof", 70.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 8.0, p.y - h - 8.0), Vector2(w + 16.0, h + 10.0))
			solids.append(Rect2(Vector2(p.x - w * 0.5, p.y - h * 0.6), Vector2(w, h * 0.6 - 4.0)))
			shadow = Rect2(Vector2(p.x - w * 0.5, p.y - h), Vector2(w, h))
			avoid = vis.grow(18.0)
		"hrsg":
			var h := float(d.get("h", 170.0))
			vis = Rect2(p + Vector2(-62.0, -h - 24.0), Vector2(140.0, h + 28.0))
			solids.append(Rect2(p + Vector2(-52.0, -h * 0.4), Vector2(104.0, h * 0.4 - 2.0)))
			shadow = Rect2(p + Vector2(-50.0, -h), Vector2(100.0, h))
			avoid = vis.grow(18.0)
		"chimney":
			var h := float(d.get("h", 240.0))
			vis = Rect2(p + Vector2(-40.0, -h - 110.0), Vector2(120.0, h + 114.0))
			solids.append(Rect2(p + Vector2(-24.0, -12.0), Vector2(48.0, 12.0)))
			avoid = base_avoid
		"cooling_tower":
			var w := float(d.get("w", 280.0))
			var h := float(d.get("h", 300.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 10.0, p.y - h - 310.0), Vector2(w + 200.0, h + 314.0))
			solids.append(Rect2(Vector2(p.x - w * 0.5 + 8.0, p.y - 44.0), Vector2(w - 16.0, 42.0)))
			shadow = Rect2(Vector2(p.x - w * 0.45, p.y - h), Vector2(w * 0.9, h))
			avoid = Rect2(Vector2(p.x - w * 0.5 - 20.0, p.y - h - 20.0), Vector2(w + 40.0, h + 30.0))
		"radio_mast":
			vis = Rect2(p + Vector2(-34.0, -316.0), Vector2(68.0, 320.0))
			solids.append(Rect2(p + Vector2(-18.0, -10.0), Vector2(36.0, 10.0)))
			avoid = base_avoid
		"board":
			var w := float(d.get("w", 300.0))
			var h := float(d.get("h", 76.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 6.0, p.y - 56.0 - h - 6.0), Vector2(w + 24.0, h + 66.0))
			for lx: float in [p.x - w * 0.5 + 18.0, p.x + w * 0.5 - 34.0]:
				solids.append(Rect2(Vector2(lx, p.y - 8.0), Vector2(16.0, 8.0)))
			avoid = vis.grow(14.0)
		"statue":
			vis = Rect2(p + Vector2(-40.0, -176.0), Vector2(80.0, 180.0))
			solids.append(Rect2(p + Vector2(-34.0, -30.0), Vector2(68.0, 28.0)))
			shadow = Rect2(p + Vector2(-26.0, -100.0), Vector2(52.0, 100.0))
			avoid = vis.grow(14.0)
		"notice_board":
			vis = Rect2(p + Vector2(-44.0, -96.0), Vector2(88.0, 100.0))
			for sx: float in [-34.0, 30.0]:
				solids.append(Rect2(p + Vector2(sx - 2.0, -8.0), Vector2(8.0, 8.0)))
			avoid = vis.grow(12.0)
		"danger_sign":
			vis = Rect2(p + Vector2(-28.0, -62.0), Vector2(56.0, 66.0))
		"plate":
			var w := float(d.get("w", 300.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 2.0, p.y - 62.0), Vector2(w + 8.0, 66.0))
	return {"vis": vis, "solids": solids, "shadow": shadow, "avoid": avoid, "sort": p.y}

static func draw(canvas: CanvasItem, d: Dictionary, t: float, font: Font, lines: Array = []) -> void:
	var p: Vector2 = (d["pos"] as Vector2).round()
	var sd := int(d.get("sd", 1))
	match String(d["kind"]):
		"pylon":
			draw_pylon(canvas, p)
		"gantry":
			draw_gantry(canvas, p, float(d.get("span", 400.0)), float(d.get("h", 160.0)), float(d.get("drop", 0.0)))
		"breaker":
			draw_breaker(canvas, p, float(d.get("up", 0.0)))
		"switch":
			draw_switch(canvas, p, bool(d.get("closed", true)))
		"bus":
			draw_bus(canvas, p, float(d.get("len", 400.0)), float(d.get("h", 54.0)))
		"control_house":
			draw_control_house(canvas, p, float(d.get("w", 200.0)), float(d.get("h", 90.0)), String(d.get("name", "CONTROL")), font)
		"lightning_mast":
			draw_lightning_mast(canvas, p, float(d.get("h", 170.0)))
		"battery":
			draw_battery(canvas, p, sd, t)
		"pv_row":
			draw_pv_row(canvas, p, float(d.get("len", 400.0)), t)
		"turbine_hall":
			draw_turbine_hall(canvas, p, float(d.get("w", 440.0)), float(d.get("wall", 150.0)), float(d.get("roof", 70.0)), String(d.get("name", "")), font)
		"hrsg":
			draw_hrsg(canvas, p, float(d.get("h", 170.0)))
		"chimney":
			draw_chimney(canvas, p, float(d.get("h", 240.0)), t + float(d.get("phase", 0.0)))
		"cooling_tower":
			draw_cooling_tower(canvas, p, float(d.get("w", 280.0)), float(d.get("h", 300.0)), t + float(d.get("phase", 0.0)))
		"radio_mast":
			draw_radio_mast(canvas, p, t)
		"board":
			draw_board(canvas, p, float(d.get("w", 300.0)), float(d.get("h", 76.0)), String(d.get("name", "")), lines, Color(d.get("accent", Color("ff9f6b"))), t, font)
		"statue":
			draw_statue(canvas, p, bool(d.get("flip", false)))
		"notice_board":
			draw_notice_board(canvas, p, sd)
		"danger_sign":
			draw_danger_sign(canvas, p, font)
		"plate":
			draw_plate(canvas, p, String(d.get("name", "")), String(d.get("line", "")), Color(d.get("accent", Color("ff9f6b"))), font, float(d.get("w", 300.0)))

# ---------------------------------------------------------------------------
# Shared parts
# ---------------------------------------------------------------------------

## Lattice steelwork between two rails, bl->tl and br->tr, with rungs and
## X-bracing every step px along the rails.
static func _lattice(canvas: CanvasItem, bl: Vector2, br: Vector2, tl: Vector2, tr: Vector2, col: Color, step: float) -> void:
	canvas.draw_line(bl, tl, col, 2.0)
	canvas.draw_line(br, tr, col, 2.0)
	var n := maxi(1, int(bl.distance_to(tl) / step))
	var brace := col.darkened(0.18)
	for i in range(n + 1):
		var f := float(i) / float(n)
		var a := bl.lerp(tl, f)
		var b := br.lerp(tr, f)
		canvas.draw_line(a, b, col, 1.0)
		if i < n:
			var f2 := float(i + 1) / float(n)
			canvas.draw_line(a, br.lerp(tr, f2), brace, 1.0)
			canvas.draw_line(b, bl.lerp(tl, f2), brace, 1.0)

## Porcelain post insulator standing on foot: stacked sheds and a cap.
static func _insulator(canvas: CanvasItem, foot: Vector2, h: float, col: Color = PORCELAIN) -> void:
	var y := foot.y
	var k := 0
	while y > foot.y - h:
		var w := 9.0 if k % 2 == 0 else 5.0
		canvas.draw_rect(Rect2(Vector2(roundf(foot.x - w * 0.5), y - 3.0), Vector2(w, 3.0)), col if k % 2 == 0 else col.lightened(0.15), true)
		y -= 3.0
		k += 1
	canvas.draw_rect(Rect2(Vector2(foot.x - 3.0, y - 4.0), Vector2(6.0, 4.0)), Color("b9bec1"), true)

## Suspension insulator string hanging from top: glass discs on a rod.
static func _string(canvas: CanvasItem, top: Vector2, h: float) -> void:
	canvas.draw_line(top, top + Vector2(0.0, h), STEEL_DARK, 1.0)
	var y := top.y + 3.0
	while y < top.y + h - 2.0:
		canvas.draw_rect(Rect2(Vector2(top.x - 3.0, y), Vector2(6.0, 2.0)), Color("9fb3b8"), true)
		y += 4.0

static func _catenary(canvas: CanvasItem, a: Vector2, b: Vector2, sag: float, col: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i in range(13):
		var s := float(i) / 12.0
		pts.append(a.lerp(b, s) + Vector2(0.0, sag * 4.0 * s * (1.0 - s)))
	canvas.draw_polyline(pts, col, width)

# ---------------------------------------------------------------------------
# Transmission
# ---------------------------------------------------------------------------

## Where a pylon holds its conductors: the earth-wire peak, then each
## cross-arm's left and right insulator strings.
static func pylon_points(base: Vector2) -> Array:
	var p := base.round()
	var out: Array = [p + Vector2(0.0, -PYLON_H - 10.0)]
	for arm: Array in PYLON_ARMS:
		var y := p.y - float(arm[0]) + PYLON_STRING
		out.append(Vector2(p.x - float(arm[1]), y))
		out.append(Vector2(p.x + float(arm[1]), y))
	return out

## Steel lattice pylon: tapering body, a straight neck, three cross-arms each
## side with insulator strings, an earth-wire peak and a danger plate.
static func draw_pylon(canvas: CanvasItem, base: Vector2) -> void:
	var p := base.round()
	var h := PYLON_H
	var neck := h - 70.0
	canvas.draw_rect(Rect2(p + Vector2(-24.0, -3.0), Vector2(76.0, 7.0)), SHADOW, true)
	for sx: float in [-30.0, 30.0]:
		canvas.draw_rect(Rect2(p + Vector2(sx - 7.0, -4.0), Vector2(14.0, 6.0)), Color("9a9a90"), true)
	_lattice(canvas, p + Vector2(-30.0, 0.0), p + Vector2(30.0, 0.0), Vector2(p.x - 9.0, p.y - neck), Vector2(p.x + 9.0, p.y - neck), STEEL, 22.0)
	_lattice(canvas, Vector2(p.x - 9.0, p.y - neck), Vector2(p.x + 9.0, p.y - neck), Vector2(p.x - 6.0, p.y - h), Vector2(p.x + 6.0, p.y - h), STEEL, 16.0)
	for arm: Array in PYLON_ARMS:
		var above := float(arm[0])
		var reach := float(arm[1])
		var ay := p.y - above
		var bw := lerpf(30.0, 9.0, above / neck) if above <= neck else lerpf(9.0, 6.0, (above - neck) / (h - neck))
		for s: float in [-1.0, 1.0]:
			var low := Vector2(p.x + s * bw, ay)
			var high := Vector2(p.x + s * bw, ay - 16.0)
			var tip := Vector2(p.x + s * reach, ay)
			canvas.draw_line(low, tip, STEEL, 2.0)
			canvas.draw_line(high, tip, STEEL, 2.0)
			for i in range(4):
				canvas.draw_line(low.lerp(tip, float(i) / 4.0), high.lerp(tip, float(i + 1) / 4.0), STEEL_DARK, 1.0)
			_string(canvas, tip, PYLON_STRING)
	canvas.draw_line(Vector2(p.x - 6.0, p.y - h), Vector2(p.x, p.y - h - 10.0), STEEL, 2.0)
	canvas.draw_line(Vector2(p.x + 6.0, p.y - h), Vector2(p.x, p.y - h - 10.0), STEEL, 2.0)
	var plate := Rect2(p + Vector2(-6.0, -42.0), Vector2(12.0, 10.0))
	canvas.draw_rect(plate, Color("f4d35e"), true)
	canvas.draw_rect(plate, Color("2b2f33"), false, 1.0)

## Conductors sagging between consecutive pylons, running on off both map
## ends. Culled to view.
static func draw_wires(canvas: CanvasItem, bases: Array, view: Rect2) -> void:
	if bases.size() < 1:
		return
	var towers: Array = bases.duplicate()
	var first: Vector2 = towers[0]
	var last: Vector2 = towers[towers.size() - 1]
	var pitch := 380.0
	if towers.size() > 1:
		pitch = absf(last.x - first.x) / float(towers.size() - 1)
	towers.insert(0, first - Vector2(pitch, 0.0))
	towers.append(last + Vector2(pitch, 0.0))
	for i in range(towers.size() - 1):
		var a: Vector2 = towers[i]
		var b: Vector2 = towers[i + 1]
		if maxf(a.x, b.x) < view.position.x or minf(a.x, b.x) > view.end.x:
			continue
		var pa: Array = pylon_points(a)
		var pb: Array = pylon_points(b)
		for j in range(pa.size()):
			_catenary(canvas, pa[j], pb[j], 14.0 if j == 0 else 26.0, Color(0.13, 0.14, 0.15, 0.55) if j == 0 else WIRE, 1.0)

# ---------------------------------------------------------------------------
# Substation
# ---------------------------------------------------------------------------

## Line-entry gantry: two lattice columns and a lattice beam, insulator
## strings for three phases, and drops down to the equipment at drop_y.
static func draw_gantry(canvas: CanvasItem, base: Vector2, span: float, h: float, drop_y: float) -> void:
	var p := base.round()
	var lx := p.x - span * 0.5
	var rx := p.x + span * 0.5
	var by := p.y - h
	for x: float in [lx, rx]:
		canvas.draw_rect(Rect2(Vector2(x - 12.0, p.y - 4.0), Vector2(24.0, 6.0)), Color("9a9a90"), true)
		_lattice(canvas, Vector2(x - 9.0, p.y - 2.0), Vector2(x + 9.0, p.y - 2.0), Vector2(x - 6.0, by), Vector2(x + 6.0, by), STEEL, 18.0)
		canvas.draw_line(Vector2(x - 6.0, by), Vector2(x, by - 24.0), STEEL, 2.0)
		canvas.draw_line(Vector2(x + 6.0, by), Vector2(x, by - 24.0), STEEL, 2.0)
	_lattice(canvas, Vector2(lx - 8.0, by + 16.0), Vector2(lx - 8.0, by), Vector2(rx + 8.0, by + 16.0), Vector2(rx + 8.0, by), STEEL, 16.0)
	canvas.draw_line(Vector2(lx, by - 24.0), Vector2(rx, by - 24.0), Color(0.13, 0.14, 0.15, 0.55), 1.0)
	var end_y := drop_y if drop_y > 0.0 else p.y - 30.0
	for k in range(3):
		var x := roundf(p.x + float(k - 1) * span * 0.25)
		_string(canvas, Vector2(x, by + 16.0), PYLON_STRING)
		canvas.draw_line(Vector2(x, by + 16.0 + PYLON_STRING), Vector2(x, end_y), WIRE, 1.0)

## Dead-tank circuit breaker: a grey tank on a steel stand, its mechanism
## cabinet, and two bushings, jumpered up to the bus at up_y when given.
static func draw_breaker(canvas: CanvasItem, base: Vector2, up_y: float = 0.0) -> void:
	var p := base.round()
	for sx: float in [-24.0, 20.0]:
		canvas.draw_rect(Rect2(p + Vector2(sx, -36.0), Vector2(4.0, 36.0)), STEEL_DARK, true)
	canvas.draw_rect(Rect2(p + Vector2(-28.0, -40.0), Vector2(56.0, 4.0)), STEEL, true)
	var tank := Rect2(p + Vector2(-30.0, -64.0), Vector2(60.0, 24.0))
	canvas.draw_circle(Vector2(tank.position.x, tank.get_center().y), 12.0, Color("98a1a5"))
	canvas.draw_circle(Vector2(tank.end.x, tank.get_center().y), 12.0, Color("858e92"))
	canvas.draw_rect(tank, Color("a9b1b5"), true)
	canvas.draw_rect(Rect2(tank.position, Vector2(tank.size.x, 4.0)), Color("c9d0d3"), true)
	canvas.draw_rect(Rect2(Vector2(tank.position.x, tank.end.y - 4.0), Vector2(tank.size.x, 4.0)), Color("7d868b"), true)
	canvas.draw_rect(Rect2(p + Vector2(-8.0, -38.0), Vector2(16.0, 22.0)), Color("6f7f74"), true)
	canvas.draw_rect(Rect2(p + Vector2(-6.0, -34.0), Vector2(6.0, 3.0)), Color("e8e8e0"), true)
	for bx: float in [-16.0, 16.0]:
		_insulator(canvas, Vector2(p.x + bx, tank.position.y + 2.0), 36.0)
		if up_y > 0.0:
			var cap := Vector2(p.x + bx, tank.position.y - 38.0)
			_catenary(canvas, cap, Vector2(p.x + bx * 1.6, up_y), -6.0 if bx < 0.0 else 6.0, WIRE, 1.0)

## Three-pole disconnect switch on a steel stand, closed or open.
static func draw_switch(canvas: CanvasItem, base: Vector2, closed: bool) -> void:
	var p := base.round()
	for sx: float in [-32.0, 28.0]:
		canvas.draw_rect(Rect2(p + Vector2(sx, -22.0), Vector2(4.0, 22.0)), STEEL_DARK, true)
	canvas.draw_rect(Rect2(p + Vector2(-36.0, -26.0), Vector2(72.0, 5.0)), STEEL, true)
	var tops: Array = []
	for sx: float in [-26.0, 0.0, 26.0]:
		_insulator(canvas, Vector2(p.x + sx, p.y - 26.0), 26.0, Color("c7c9c4"))
		tops.append(Vector2(p.x + sx, p.y - 58.0))
	if closed:
		canvas.draw_line(tops[0], tops[2], Color("c9cdd0"), 3.0)
	else:
		canvas.draw_line(tops[0], Vector2(tops[0]) + Vector2(16.0, -22.0), Color("c9cdd0"), 3.0)
		canvas.draw_line(tops[1], tops[2], Color("c9cdd0"), 3.0)

## Rigid aluminium bus on post insulators. base = left end on the ground.
static func draw_bus(canvas: CanvasItem, base: Vector2, length: float, h: float) -> void:
	var p := base.round()
	var x := p.x
	while x <= p.x + length:
		canvas.draw_rect(Rect2(Vector2(x - 7.0, p.y - 3.0), Vector2(14.0, 4.0)), Color("9a9a90"), true)
		canvas.draw_rect(Rect2(Vector2(x - 3.0, p.y - h + 20.0), Vector2(6.0, h - 20.0)), STEEL_DARK, true)
		_insulator(canvas, Vector2(x, p.y - h + 20.0), 18.0, Color("c7c9c4"))
		x += 100.0
	canvas.draw_rect(Rect2(Vector2(p.x - 6.0, p.y - h - 5.0), Vector2(length + 12.0, 6.0)), Color("aeb5b9"), true)
	canvas.draw_rect(Rect2(Vector2(p.x - 6.0, p.y - h - 5.0), Vector2(length + 12.0, 2.0)), Color("e4e8ea"), true)
	canvas.draw_rect(Rect2(Vector2(p.x - 6.0, p.y - h + 1.0), Vector2(length + 12.0, 1.0)), Color("4f575b"), true)

## Block-built control house: flat roof, rooftop AC and antenna, door,
## windows and a name sign.
static func draw_control_house(canvas: CanvasItem, base: Vector2, w: float, h: float, title: String, font: Font) -> void:
	var p := base.round()
	var x0 := roundf(p.x - w * 0.5)
	var wall := Rect2(Vector2(x0, p.y - h), Vector2(w, h))
	var roof := Rect2(Vector2(x0 - 4.0, wall.position.y - 18.0), Vector2(w + 8.0, 18.0))
	canvas.draw_rect(Rect2(Vector2(x0 + 20.0, roof.position.y - 30.0), Vector2(2.0, 30.0)), Color("3a3f44"), true)
	canvas.draw_rect(roof, Color("7f8a8f"), true)
	canvas.draw_rect(Rect2(roof.position, Vector2(roof.size.x, 3.0)), Color("a3adb2"), true)
	BuildingParts.condenser(canvas, Rect2(Vector2(x0 + w - 48.0, roof.position.y - 14.0), Vector2(32.0, 16.0)), 0.0, x0)
	canvas.draw_rect(wall, Color("c8bfa8"), true)
	var y := wall.position.y + 8.0
	var row := 0
	while y < wall.end.y - 2.0:
		canvas.draw_rect(Rect2(Vector2(wall.position.x, y), Vector2(w, 1.0)), Color("b3aa93"), true)
		var jx := wall.position.x + (12.0 if row % 2 == 0 else 24.0)
		while jx < wall.end.x:
			canvas.draw_rect(Rect2(Vector2(jx, y - 8.0), Vector2(1.0, 8.0)), Color("b3aa93"), true)
			jx += 24.0
		y += 8.0
		row += 1
	canvas.draw_rect(Rect2(Vector2(wall.end.x - 8.0, wall.position.y), Vector2(8.0, h)), Color("aea58e"), true)
	var door := Rect2(Vector2(x0 + 24.0, p.y - 52.0), Vector2(26.0, 52.0))
	# v0.208 Light down the brick, the eave's shadow, framed windows, a
	# steel door with its glass, lamp, vent and the shadow at the foot.
	BuildingParts.wall_wash(canvas, wall, 0.10, 0.16)
	BuildingParts.eave_shadow(canvas, x0, wall.end.x, wall.position.y, 7.0)
	canvas.draw_rect(door.grow(2.0), Color("2a3540"), true)
	canvas.draw_rect(door, Color("3d5d75"), true)
	canvas.draw_rect(Rect2(door.position, Vector2(2.0, door.size.y)), Color("4f7590"), true)
	BuildingParts.pane(canvas, Rect2(door.position + Vector2(5.0, 6.0), Vector2(16.0, 14.0)), 0.3)
	canvas.draw_rect(Rect2(door.position + Vector2(18.0, 24.0), Vector2(4.0, 3.0)), Color("d0d6d9"), true)
	BuildingParts.wall_lamp(canvas, Vector2(door.get_center().x, door.position.y - 8.0), 0.0, 28.0)
	for k in range(maxi(1, int((w - 90.0) / 34.0))):
		var wr := Rect2(Vector2(x0 + 70.0 + float(k) * 34.0, p.y - h + 16.0), Vector2(22.0, 14.0))
		BuildingParts.window(canvas, wr, Color("5d666b"), 0.25 if k % 2 == 0 else 0.0, 2)
	BuildingParts.vent(canvas, Rect2(Vector2(wall.end.x - 26.0, wall.position.y + 12.0), Vector2(14.0, 10.0)))
	BuildingParts.downpipe(canvas, wall.end.x - 4.0, wall.position.y, p.y - 2.0)
	BuildingParts.contact_shadow(canvas, x0, wall.end.x, p.y, 7.0)
	var sign := Rect2(Vector2(x0 + 62.0, p.y - 46.0), Vector2(w - 84.0, 18.0))
	canvas.draw_rect(sign, Color("1b2328"), true)
	canvas.draw_string(font, Vector2(sign.position.x, sign.position.y + 13.0), title, HORIZONTAL_ALIGNMENT_CENTER, sign.size.x, 12, Night.lit(Color("f7d154"), 0.7))
	canvas.draw_rect(Rect2(Vector2(x0 - 2.0, p.y - 3.0), Vector2(w + 4.0, 4.0)), Color("8f918a"), true)

static func draw_lightning_mast(canvas: CanvasItem, base: Vector2, h: float) -> void:
	var p := base.round()
	canvas.draw_rect(Rect2(p + Vector2(-8.0, -4.0), Vector2(16.0, 5.0)), Color("9a9a90"), true)
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(-4.0, -4.0), p + Vector2(4.0, -4.0), p + Vector2(1.0, -h), p + Vector2(-1.0, -h)]), STEEL)
	canvas.draw_rect(Rect2(p + Vector2(0.0, -h), Vector2(1.0, h - 4.0)), STEEL_DARK, true)
	canvas.draw_line(p + Vector2(0.0, -h), p + Vector2(0.0, -h - 18.0), Color("c9cdd0"), 1.0)

# ---------------------------------------------------------------------------
# Storage and generation
# ---------------------------------------------------------------------------

## Grid battery container: white ribbed box, doors, status LEDs and an HVAC
## unit whose fan turns.
static func draw_battery(canvas: CanvasItem, base: Vector2, sd: int, t: float) -> void:
	var p := base.round()
	var w := 150.0
	var x0 := p.x - w * 0.5
	var face := Rect2(Vector2(x0, p.y - 52.0), Vector2(w, 48.0))
	var roof := Rect2(Vector2(x0, face.position.y - 12.0), Vector2(w, 12.0))
	canvas.draw_rect(Rect2(Vector2(x0 - 3.0, p.y - 4.0), Vector2(w + 6.0, 4.0)), Color("8f918a"), true)
	canvas.draw_rect(roof, Color("f1f3f4"), true)
	canvas.draw_rect(Rect2(roof.position + Vector2(w - 46.0, 2.0), Vector2(36.0, 8.0)), Color("c9cdd0"), true)
	canvas.draw_rect(face, Color("e2e6e8"), true)
	var rx := face.position.x + 5.0
	while rx < face.end.x - 44.0:
		canvas.draw_rect(Rect2(Vector2(rx, face.position.y + 3.0), Vector2(2.0, face.size.y - 6.0)), Color("cfd4d7"), true)
		rx += 7.0
	canvas.draw_rect(Rect2(face.position, Vector2(w, 2.0)), Color("ffffff"), true)
	canvas.draw_rect(Rect2(Vector2(face.position.x, face.end.y - 3.0), Vector2(w, 3.0)), Color("a9b0b4"), true)
	canvas.draw_rect(Rect2(face.position, Vector2(3.0, face.size.y)), Color("bfc5c8"), true)
	for k in range(2):
		var d := Rect2(Vector2(face.position.x + 10.0 + float(k) * 30.0, face.position.y + 6.0), Vector2(26.0, 38.0))
		canvas.draw_rect(d, Color("b9c0c4"), false, 1.0)
		canvas.draw_rect(Rect2(d.position + Vector2(20.0, 18.0), Vector2(3.0, 5.0)), Color("6f777c"), true)
	canvas.draw_rect(Rect2(Vector2(face.position.x + 72.0, face.position.y + 8.0), Vector2(30.0, 6.0)), Color("2f9fd6"), true)
	for k in range(3):
		var on := fmod(t * 0.7 + float(_hash(sd, k, 3) % 100) / 100.0, 1.0) < 0.75
		canvas.draw_rect(Rect2(Vector2(face.position.x + 74.0 + float(k) * 9.0, face.position.y + 20.0), Vector2(5.0, 4.0)), Color("64ff8c") if on else Color("1d5a33"), true)
	var hv := Rect2(Vector2(face.end.x - 40.0, face.position.y + 4.0), Vector2(36.0, 40.0))
	canvas.draw_rect(hv, Color("c4cacf"), true)
	canvas.draw_rect(Rect2(hv.position, Vector2(hv.size.x, 3.0)), Color("dde2e5"), true)
	var fc := (hv.get_center() + Vector2(0.0, -2.0)).round()
	canvas.draw_circle(fc, 13.0, Color("5a6066"))
	var a := t * 9.0 + float(sd)
	for k in range(3):
		var aa := a + float(k) * TAU / 3.0
		canvas.draw_line(fc, fc + Vector2(cos(aa), sin(aa)) * 11.0, Color("9aa2a6"), 3.0)
	canvas.draw_arc(fc, 13.0, 0.0, TAU, 16, Color("3a3f44"), 1.0)
	# v0.208 Shade down the ribbed face, hazard and rating plates, the
	# cable gland box, fire-suppression beacon and the plinth's shadow.
	BuildingParts.wall_wash(canvas, Rect2(face.position, Vector2(w - 44.0, face.size.y)), 0.10, 0.18)
	canvas.draw_rect(Rect2(Vector2(face.position.x + 72.0, face.position.y + 30.0), Vector2(12.0, 10.0)), Color("f2c230"), true)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(face.position.x + 78.0, face.position.y + 31.5), Vector2(face.position.x + 82.5, face.position.y + 38.5), Vector2(face.position.x + 73.5, face.position.y + 38.5)]), Color("1a1d20"))
	canvas.draw_rect(Rect2(Vector2(face.position.x + 88.0, face.position.y + 30.0), Vector2(16.0, 10.0)), Color("f4f6f7"), true)
	for ln in range(3):
		canvas.draw_rect(Rect2(Vector2(face.position.x + 90.0, face.position.y + 32.0 + float(ln) * 2.5), Vector2(11.0 - float(ln) * 2.0, 1.0)), Color("6f777c"), true)
	canvas.draw_rect(Rect2(Vector2(face.position.x + 4.0, p.y - 12.0), Vector2(16.0, 8.0)), Color("6f777c"), true)
	canvas.draw_rect(Rect2(Vector2(face.position.x + 6.0, p.y - 4.0), Vector2(3.0, 4.0)), Color("1a1d20"), true)
	canvas.draw_rect(Rect2(Vector2(face.position.x + 14.0, p.y - 4.0), Vector2(3.0, 4.0)), Color("1a1d20"), true)
	var beacon_on := fmod(t, 3.0) < 0.2
	canvas.draw_rect(Rect2(Vector2(roof.position.x + 10.0, roof.position.y - 5.0), Vector2(6.0, 5.0)), Color("ff5c3a") if beacon_on else Color("8a2a1e"), true)
	BuildingParts.contact_shadow(canvas, x0, x0 + w, p.y, 6.0)

## A row of solar modules tilted toward the viewer on steel posts, with a
## glint of sun sliding along it. base = left end on the ground.
static func draw_pv_row(canvas: CanvasItem, base: Vector2, length: float, t: float) -> void:
	var p := base.round()
	var top := p.y - 46.0
	var bottom := p.y - 14.0
	canvas.draw_rect(Rect2(Vector2(p.x + 8.0, p.y - 3.0), Vector2(length, 6.0)), SHADOW, true)
	var x := p.x + 10.0
	while x < p.x + length - 4.0:
		canvas.draw_rect(Rect2(Vector2(x, bottom), Vector2(3.0, 13.0)), Color("3a3f44"), true)
		x += 48.0
	var mx := p.x
	while mx < p.x + length - 6.0:
		var mw := minf(46.0, p.x + length - mx)
		var m := Rect2(Vector2(mx, top), Vector2(mw, bottom - top))
		canvas.draw_rect(m, Color("1d3a64"), true)
		var cy := m.position.y + 8.0
		while cy < m.end.y - 2.0:
			canvas.draw_rect(Rect2(Vector2(m.position.x, cy), Vector2(mw, 1.0)), Color("2d5488"), true)
			cy += 8.0
		var cx := m.position.x + 11.0
		while cx < m.end.x - 2.0:
			canvas.draw_rect(Rect2(Vector2(cx, m.position.y), Vector2(1.0, m.size.y)), Color("2d5488"), true)
			cx += 11.0
		canvas.draw_rect(Rect2(m.position, Vector2(mw, 3.0)), Color("6f9ccf"), true)
		canvas.draw_rect(m, Color("b9c3c9"), false, 1.0)
		mx += 48.0
	canvas.draw_rect(Rect2(Vector2(p.x, bottom), Vector2(length, 3.0)), Color("4a5560"), true)
	var gx := p.x + fmod(t * 60.0 + p.y * 3.0, length + 200.0) - 100.0
	if gx > p.x and gx < p.x + length - 10.0:
		canvas.draw_rect(Rect2(Vector2(roundf(gx), top + 3.0), Vector2(8.0, bottom - top - 6.0)), Color(0.85, 0.93, 1.0, 0.25), true)

## Power station turbine hall: steel roof with a ridge vent, clerestory
## glazing, a name band, a crane door and a pipe rack. base = front centre.
static func draw_turbine_hall(canvas: CanvasItem, base: Vector2, w: float, wall_h: float, roof_d: float, title: String, font: Font) -> void:
	var x0 := roundf(base.x - w * 0.5)
	var y := roundf(base.y)
	var wall := Rect2(Vector2(x0, y - wall_h), Vector2(w, wall_h))
	var roof := Rect2(Vector2(x0 - 6.0, wall.position.y - roof_d), Vector2(w + 12.0, roof_d))
	canvas.draw_rect(roof, Color("8d979c"), true)
	var sx := roof.position.x + 4.0
	while sx < roof.end.x - 2.0:
		canvas.draw_rect(Rect2(Vector2(sx, roof.position.y + 2.0), Vector2(1.0, roof_d - 4.0)), Color("7e888d"), true)
		sx += 8.0
	var vent := Rect2(Vector2(roof.position.x + 30.0, roof.position.y + roundf(roof_d * 0.35)), Vector2(roof.size.x - 60.0, 14.0))
	canvas.draw_rect(vent, Color("5d666b"), true)
	var vx := vent.position.x + 4.0
	while vx < vent.end.x - 4.0:
		canvas.draw_rect(Rect2(Vector2(vx, vent.position.y + 2.0), Vector2(6.0, 10.0)), Color("737c81"), true)
		vx += 10.0
	canvas.draw_rect(Rect2(roof.position, Vector2(roof.size.x, 3.0)), Color("a9b2b6"), true)
	canvas.draw_rect(Rect2(Vector2(roof.position.x, wall.position.y - 4.0), Vector2(roof.size.x, 6.0)), Color("4f585c"), true)
	var clad := Color("6f8796")
	canvas.draw_rect(wall, clad, true)
	var rx := wall.position.x + 3.0
	while rx < wall.end.x:
		canvas.draw_rect(Rect2(Vector2(rx, wall.position.y + 2.0), Vector2(2.0, wall_h - 14.0)), clad.darkened(0.12), true)
		rx += 8.0
	canvas.draw_rect(Rect2(Vector2(wall.end.x - 10.0, wall.position.y), Vector2(10.0, wall_h)), clad.darkened(0.2), true)
	var cl := Rect2(Vector2(x0 + 12.0, wall.position.y + 12.0), Vector2(w - 24.0, 22.0))
	BuildingParts.pane(canvas, cl, 0.35)
	var mx := cl.position.x
	while mx < cl.end.x:
		canvas.draw_rect(Rect2(Vector2(mx, cl.position.y), Vector2(2.0, cl.size.y)), Color("4f585c"), true)
		mx += 28.0
	var band := Rect2(Vector2(x0 + 30.0, wall.position.y + 44.0), Vector2(w - 60.0, 24.0))
	canvas.draw_rect(band, Color("f2f0e6"), true)
	canvas.draw_rect(Rect2(band.position, Vector2(8.0, band.size.y)), Color("ff9f6b"), true)
	canvas.draw_string(font, Vector2(band.position.x + 10.0, band.position.y + 17.0), title, HORIZONTAL_ALIGNMENT_CENTER, band.size.x - 10.0, 15, Color("27313a"))
	var door := Rect2(Vector2(x0 + 40.0, y - 82.0), Vector2(64.0, 70.0))
	canvas.draw_rect(door.grow(3.0), Color("4f585c"), true)
	canvas.draw_rect(door, Color("9aa2a6"), true)
	var ly := door.position.y + 4.0
	while ly < door.end.y:
		canvas.draw_rect(Rect2(Vector2(door.position.x, ly), Vector2(door.size.x, 1.0)), Color("7d868b"), true)
		ly += 5.0
	canvas.draw_rect(Rect2(Vector2(x0 + w - 60.0, y - 52.0), Vector2(22.0, 40.0)), Color("3d5d75"), true)
	canvas.draw_rect(Rect2(Vector2(x0 + 130.0, y - 44.0), Vector2(w - 210.0, 5.0)), YELLOW, true)
	canvas.draw_rect(Rect2(Vector2(x0 + 130.0, y - 36.0), Vector2(w - 210.0, 4.0)), Color("c07a3a"), true)
	canvas.draw_rect(Rect2(Vector2(x0, y - 12.0), Vector2(w, 12.0)), Color("8f918a"), true)
	canvas.draw_rect(Rect2(Vector2(x0, y - 12.0), Vector2(w, 2.0)), Color("a9aba3"), true)
	# v0.208 Light down the cladding, rain streaks and the eave shadow, the
	# crane door's wash and lamp, downpipes, bollards and the shadow.
	BuildingParts.wall_wash(canvas, Rect2(wall.position, Vector2(w, wall_h - 12.0)), 0.10, 0.18)
	BuildingParts.grime(canvas, x0, wall.end.x - 10.0, wall.position.y + 2.0, 28.0, int(x0))
	BuildingParts.eave_shadow(canvas, x0, wall.end.x, wall.position.y + 2.0, 7.0)
	BuildingParts.wall_wash(canvas, door, 0.06, 0.2)
	BuildingParts.wall_lamp(canvas, Vector2(door.end.x + 16.0, door.position.y + 8.0), 0.0, 30.0)
	BuildingParts.wall_lamp(canvas, Vector2(x0 + w - 49.0, y - 60.0), 0.0, 24.0, 1.0)
	for dpx: float in [x0 + 8.0, x0 + w - 16.0]:
		BuildingParts.downpipe(canvas, dpx, wall.position.y, y - 12.0)
	BuildingParts.bollard(canvas, door.position.x - 8.0, y, 18.0)
	BuildingParts.bollard(canvas, door.end.x + 8.0, y, 18.0)
	BuildingParts.camera(canvas, Vector2(x0 + 14.0, wall.position.y + 40.0), 1.0, 0.0)
	BuildingParts.contact_shadow(canvas, x0, wall.end.x, y, 9.0)

## Heat-recovery steam generator: an insulated casing with a steam drum,
## platforms with yellow railings, a stair and pipes.
static func draw_hrsg(canvas: CanvasItem, base: Vector2, h: float) -> void:
	var p := base.round()
	var body := Rect2(p + Vector2(-50.0, -h), Vector2(100.0, h))
	canvas.draw_rect(body, Color("a7aaa3"), true)
	var sx := body.position.x + 20.0
	while sx < body.end.x - 4.0:
		canvas.draw_rect(Rect2(Vector2(sx, body.position.y), Vector2(1.0, h)), Color("959891"), true)
		sx += 20.0
	canvas.draw_rect(Rect2(Vector2(body.end.x - 12.0, body.position.y), Vector2(12.0, h)), Color("8c8f88"), true)
	var drum := Rect2(Vector2(p.x - 40.0, body.position.y - 14.0), Vector2(80.0, 14.0))
	canvas.draw_circle(Vector2(drum.position.x, drum.get_center().y), 7.0, Color("c9cdd0"))
	canvas.draw_circle(Vector2(drum.end.x, drum.get_center().y), 7.0, Color("b0b5b8"))
	canvas.draw_rect(drum, Color("c9cdd0"), true)
	canvas.draw_rect(Rect2(drum.position, Vector2(drum.size.x, 3.0)), Color("e2e5e7"), true)
	var py := body.position.y + 40.0
	while py < p.y - 10.0:
		canvas.draw_rect(Rect2(Vector2(body.position.x - 8.0, py), Vector2(body.size.x + 16.0, 3.0)), Color("6f777c"), true)
		canvas.draw_rect(Rect2(Vector2(body.position.x - 8.0, py - 9.0), Vector2(body.size.x + 16.0, 1.0)), YELLOW, true)
		var rx := body.position.x - 8.0
		while rx <= body.end.x + 8.0:
			canvas.draw_rect(Rect2(Vector2(rx, py - 9.0), Vector2(1.0, 9.0)), YELLOW, true)
			rx += 12.0
		py += 46.0
	var zy := p.y
	var left := true
	while zy > body.position.y + 46.0:
		var x_a := body.position.x - 10.0 if left else body.position.x - 2.0
		var x_b := body.position.x - 2.0 if left else body.position.x - 10.0
		canvas.draw_line(Vector2(x_a, zy), Vector2(x_b, zy - 23.0), YELLOW, 2.0)
		zy -= 23.0
		left = not left
	canvas.draw_rect(Rect2(Vector2(body.end.x + 2.0, body.position.y + 20.0), Vector2(5.0, h - 20.0)), Color("c07a3a"), true)
	canvas.draw_rect(Rect2(Vector2(body.end.x + 9.0, body.position.y + 50.0), Vector2(4.0, h - 50.0)), Color("d8dcdc"), true)

## Exhaust stack: tapering concrete with red bands, a ladder, a platform,
## an aviation light and a heat haze drifting off the top.
static func draw_chimney(canvas: CanvasItem, base: Vector2, h: float, t: float) -> void:
	var p := base.round()
	var wb := 22.0
	var wt := 15.0
	var top := p.y - h
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(p.x - wb, p.y), Vector2(p.x + wb, p.y), Vector2(p.x + wt, top), Vector2(p.x - wt, top)]), Color("cfcac0"))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(p.x + wb * 0.3, p.y), Vector2(p.x + wb, p.y), Vector2(p.x + wt, top), Vector2(p.x + wt * 0.3, top)]), Color("a9a59a"))
	for band: Array in [[10.0, 16.0], [42.0, 16.0]]:
		var y0 := top + float(band[0])
		var y1 := y0 + float(band[1])
		var hw0 := lerpf(wt, wb, (y0 - top) / h)
		var hw1 := lerpf(wt, wb, (y1 - top) / h)
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(p.x - hw0, y0), Vector2(p.x + hw0, y0), Vector2(p.x + hw1, y1), Vector2(p.x - hw1, y1)]), Color("c8402e"))
	canvas.draw_line(Vector2(p.x - 4.0, p.y - 10.0), Vector2(p.x - 4.0, top + 6.0), Color("6f777c"), 1.0)
	canvas.draw_line(Vector2(p.x + 1.0, p.y - 10.0), Vector2(p.x + 1.0, top + 6.0), Color("6f777c"), 1.0)
	var ly := p.y - 14.0
	while ly > top + 8.0:
		canvas.draw_line(Vector2(p.x - 4.0, ly), Vector2(p.x + 1.0, ly), Color("6f777c"), 1.0)
		ly -= 6.0
	canvas.draw_rect(Rect2(Vector2(p.x - wt - 6.0, top + 30.0), Vector2(wt * 2.0 + 12.0, 2.0)), YELLOW, true)
	canvas.draw_rect(Rect2(Vector2(p.x - wt - 2.0, top - 4.0), Vector2(wt * 2.0 + 4.0, 6.0)), Color("3a3c3e"), true)
	for k in range(5):
		var f := fmod(t * 0.3 + float(k) * 0.2, 1.0)
		canvas.draw_circle(Vector2(p.x + f * 46.0, top - 8.0 - f * 80.0), 5.0 + f * 16.0, Color(0.85, 0.86, 0.88, 0.26 * (1.0 - f)))
	if fmod(t, 1.6) < 0.5:
		canvas.draw_circle(Vector2(p.x, top - 6.0), 3.0, Color("ff3b2a"))

## Half-width of a hyperbolic cooling tower at height fraction f (0 base,
## 1 rim): it pinches to a waist about three quarters of the way up.
static func _ct_half(w: float, f: float) -> float:
	var r_base := w * 0.5
	var r_waist := w * 0.29
	var r_top := w * 0.335
	if f <= 0.72:
		var u := f / 0.72
		return lerpf(r_base, r_waist, 1.0 - pow(1.0 - u, 2.2))
	var v := (f - 0.72) / 0.28
	return lerpf(r_waist, r_top, v * v)

static func _ellipse(canvas: CanvasItem, c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(24):
		var a := float(i) / 24.0 * TAU
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	canvas.draw_colored_polygon(pts, col)

## Natural-draught cooling tower: raking legs, a shaded hyperbolic shell,
## weathering streaks, and a steam plume rolling off the top.
static func draw_cooling_tower(canvas: CanvasItem, base: Vector2, w: float, h: float, t: float) -> void:
	var p := base.round()
	var lit := Color("d8d4c8")
	var mid := Color("c6c2b5")
	var shade := Color("a19d90")
	var legs := 20.0
	var bw := roundf(_ct_half(w, 0.0))
	canvas.draw_rect(Rect2(Vector2(p.x - bw, p.y - legs), Vector2(bw * 2.0, legs)), Color("2a2d2f"), true)
	var lx := p.x - bw + 4.0
	while lx < p.x + bw - 12.0:
		canvas.draw_line(Vector2(lx, p.y), Vector2(lx + 8.0, p.y - legs), Color("9d998c"), 2.0)
		canvas.draw_line(Vector2(lx + 16.0, p.y), Vector2(lx + 8.0, p.y - legs), Color("9d998c"), 2.0)
		lx += 16.0
	var y := legs
	while y < h:
		var hw := roundf(_ct_half(w, y / h))
		var ry := p.y - y - 3.0
		canvas.draw_rect(Rect2(Vector2(p.x - hw, ry), Vector2(hw * 2.0, 3.0)), mid, true)
		canvas.draw_rect(Rect2(Vector2(p.x - hw + roundf(hw * 0.2), ry), Vector2(roundf(hw * 0.6), 3.0)), lit, true)
		canvas.draw_rect(Rect2(Vector2(p.x + roundf(hw * 0.35), ry), Vector2(roundf(hw * 0.65), 3.0)), shade, true)
		y += 3.0
	var fy := legs + 18.0
	while fy < h - 4.0:
		var hw2 := _ct_half(w, fy / h)
		canvas.draw_line(Vector2(p.x - hw2, p.y - fy), Vector2(p.x + hw2, p.y - fy), Color(0.0, 0.0, 0.0, 0.07), 1.0)
		fy += 18.0
	var th := roundf(_ct_half(w, 1.0))
	for i in range(7):
		var hx := p.x - th + 10.0 + float(_hash(i, int(p.x), 5) % int(maxf(1.0, th * 2.0 - 20.0)))
		canvas.draw_rect(Rect2(Vector2(roundf(hx), p.y - h + 2.0), Vector2(2.0, 16.0 + float(_hash(i, 3, 9) % 30))), Color(0.0, 0.0, 0.0, 0.08), true)
	# The open top seen from above: the lip, and the dark inside of the shell.
	var ry := roundf(th * 0.2)
	_ellipse(canvas, Vector2(p.x, p.y - h), th + 1.0, ry + 1.0, lit)
	_ellipse(canvas, Vector2(p.x, p.y - h + 1.0), th - 5.0, ry - 3.0, Color("57544c"))
	_ellipse(canvas, Vector2(p.x, p.y - h + 3.0), th - 12.0, ry - 6.0, Color("3f3d37"))
	# Steam: a soft column rising off the rim and drifting downwind, thin
	# enough that the shell's lip stays visible.
	var rim := Vector2(p.x, p.y - h)
	for i in range(10):
		var fr := fmod(t * 0.06 + float(i) / 10.0, 1.0)
		var c := rim + Vector2(fr * 90.0 + sin(t * 0.4 + float(i)) * 6.0, -th * 0.3 - fr * 170.0)
		canvas.draw_circle(c, th * (0.3 + fr * 0.65), Color(0.95, 0.96, 0.97, 0.28 * pow(1.0 - fr, 1.4)))
	for i in range(3):
		canvas.draw_circle(rim + Vector2(-th * 0.45 + float(i) * th * 0.45, -th * 0.3), th * 0.3, Color(0.96, 0.97, 0.98, 0.34))

## Red-and-white lattice comms tower with dishes and a blinking top light.
static func draw_radio_mast(canvas: CanvasItem, base: Vector2, t: float) -> void:
	var p := base.round()
	var h := 290.0
	canvas.draw_rect(Rect2(p + Vector2(-20.0, -4.0), Vector2(40.0, 6.0)), Color("9a9a90"), true)
	var y := 0.0
	var k := 0
	while y < h:
		var y1 := minf(y + 36.0, h)
		var w0 := lerpf(16.0, 4.0, y / h)
		var w1 := lerpf(16.0, 4.0, y1 / h)
		var col := Color("d6463a") if k % 2 == 0 else Color("eeeeee")
		_lattice(canvas, Vector2(p.x - w0, p.y - y), Vector2(p.x + w0, p.y - y), Vector2(p.x - w1, p.y - y1), Vector2(p.x + w1, p.y - y1), col, 12.0)
		y = y1
		k += 1
	for spec: Array in [[150.0, -1.0], [205.0, 1.0]]:
		var s := float(spec[1])
		var c := Vector2(p.x + s * 14.0, p.y - float(spec[0]))
		canvas.draw_circle(c, 13.0, Color("e8eaeb"))
		canvas.draw_circle(c + Vector2(s * 3.0, 0.0), 9.0, Color("c9cdd0"))
		canvas.draw_line(c, c + Vector2(s * 10.0, 0.0), Color("6f777c"), 2.0)
	for sx: float in [-9.0, 6.0]:
		canvas.draw_rect(Rect2(Vector2(p.x + sx, p.y - h + 20.0), Vector2(4.0, 22.0)), Color("e8eaeb"), true)
	canvas.draw_line(Vector2(p.x, p.y - h), Vector2(p.x, p.y - h - 14.0), Color("3a3f44"), 2.0)
	canvas.draw_circle(Vector2(p.x, p.y - h - 16.0), 3.0, Color("ff3b2a") if fmod(t, 1.5) < 0.5 else Color("6a1a14"))

# ---------------------------------------------------------------------------
# Civic pieces
# ---------------------------------------------------------------------------

## LED information board on two legs. lines = [{"text", "color", "size"}],
## supplied live by region_map.gd from the world.
static func draw_board(canvas: CanvasItem, base: Vector2, w: float, h: float, title: String, lines: Array, accent: Color, t: float, font: Font) -> void:
	var p := base.round()
	var leg := 56.0
	var r := Rect2(Vector2(roundf(p.x - w * 0.5), p.y - leg - h), Vector2(w, h))
	canvas.draw_rect(Rect2(Vector2(r.position.x + 14.0, p.y - 3.0), Vector2(w, 7.0)), SHADOW, true)
	for lx: float in [r.position.x + 22.0, r.end.x - 30.0]:
		canvas.draw_rect(Rect2(Vector2(lx, r.end.y), Vector2(8.0, leg)), Color("4a5157"), true)
		canvas.draw_rect(Rect2(Vector2(lx, r.end.y), Vector2(2.0, leg)), Color("7a8288"), true)
		canvas.draw_rect(Rect2(Vector2(lx - 4.0, p.y - 4.0), Vector2(16.0, 4.0)), Color("8f918a"), true)
	canvas.draw_rect(Rect2(r.position + Vector2(5.0, 6.0), r.size), Color(0.0, 0.0, 0.0, 0.3), true)
	canvas.draw_rect(r.grow(4.0), Color("2b2f33"), true)
	canvas.draw_rect(r, Color("0b1014"), true)
	canvas.draw_rect(Rect2(r.position, Vector2(w, 16.0)), Night.lit(accent, 0.8), true)
	canvas.draw_string(font, Vector2(r.position.x + 8.0, r.position.y + 12.0), title, HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, 11, Color("0b1014"))
	var y := r.position.y + 18.0
	for raw in lines:
		var ln: Dictionary = raw
		var size := int(ln.get("size", 12))
		y += float(size) + 4.0
		canvas.draw_string(font, Vector2(r.position.x + 8.0, y), String(ln.get("text", "")), HORIZONTAL_ALIGNMENT_LEFT, w - 16.0, size, Night.lit(Color(ln.get("color", Color("ffb347")))))
	var sy := r.position.y + 17.0
	while sy < r.end.y:
		canvas.draw_rect(Rect2(Vector2(r.position.x, sy), Vector2(w, 1.0)), Color(0.0, 0.0, 0.0, 0.28), true)
		sy += 3.0
	if fmod(t, 1.0) < 0.5:
		canvas.draw_circle(Vector2(r.end.x - 9.0, r.position.y + 8.0), 3.0, Color("ff3b2a"))

## Bronze of the county's electrical pioneer on a stone plinth, holding up
## a light bulb. flip mirrors the pose.
static func draw_statue(canvas: CanvasItem, base: Vector2, flip: bool) -> void:
	var p := base.round()
	var s := -1.0 if flip else 1.0
	var stone := Color("cfc8b4")
	var bronze := Color("6b5d3f")
	var lit := Color("9a8a5e")
	var patina := Color("5f8a72")
	canvas.draw_rect(Rect2(p + Vector2(-34.0, -12.0), Vector2(68.0, 12.0)), stone.darkened(0.15), true)
	canvas.draw_rect(Rect2(p + Vector2(-34.0, -12.0), Vector2(68.0, 2.0)), stone, true)
	var block := Rect2(p + Vector2(-26.0, -62.0), Vector2(52.0, 50.0))
	canvas.draw_rect(block, stone, true)
	canvas.draw_rect(Rect2(Vector2(block.end.x - 8.0, block.position.y), Vector2(8.0, block.size.y)), stone.darkened(0.12), true)
	canvas.draw_rect(Rect2(p + Vector2(-30.0, -68.0), Vector2(60.0, 6.0)), stone.lightened(0.1), true)
	canvas.draw_rect(Rect2(p + Vector2(-14.0, -46.0), Vector2(28.0, 14.0)), bronze, true)
	canvas.draw_rect(Rect2(p + Vector2(-12.0, -44.0), Vector2(24.0, 2.0)), lit, true)
	var g := p + Vector2(0.0, -68.0)
	canvas.draw_rect(Rect2(g + Vector2(-8.0, -30.0), Vector2(6.0, 30.0)), bronze, true)
	canvas.draw_rect(Rect2(g + Vector2(2.0, -30.0), Vector2(6.0, 30.0)), bronze.darkened(0.15), true)
	canvas.draw_colored_polygon(PackedVector2Array([g + Vector2(-14.0, -24.0), g + Vector2(14.0, -24.0), g + Vector2(10.0, -66.0), g + Vector2(-10.0, -66.0)]), bronze)
	canvas.draw_colored_polygon(PackedVector2Array([g + Vector2(3.0, -24.0), g + Vector2(14.0, -24.0), g + Vector2(10.0, -66.0), g + Vector2(4.0, -66.0)]), bronze.darkened(0.18))
	canvas.draw_line(g + Vector2(-9.0, -62.0), g + Vector2(-11.0, -30.0), lit, 2.0)
	canvas.draw_line(g + Vector2(s * 9.0, -62.0), g + Vector2(s * 24.0, -90.0), bronze, 5.0)
	canvas.draw_circle(g + Vector2(s * 25.0, -99.0), 6.0, lit)
	canvas.draw_rect(Rect2(g + Vector2(s * 25.0 - 3.0, -94.0), Vector2(6.0, 4.0)), bronze.darkened(0.2), true)
	canvas.draw_line(g + Vector2(-s * 9.0, -60.0), g + Vector2(-s * 14.0, -38.0), bronze.darkened(0.1), 5.0)
	canvas.draw_rect(Rect2(g + Vector2(-s * 14.0 - 6.0, -40.0), Vector2(12.0, 5.0)), lit, true)
	canvas.draw_circle(g + Vector2(0.0, -74.0), 8.0, bronze)
	canvas.draw_circle(g + Vector2(-2.0 * s, -76.0), 3.0, lit)
	canvas.draw_rect(Rect2(g + Vector2(-6.0, -54.0), Vector2(2.0, 14.0)), patina, true)
	canvas.draw_rect(Rect2(g + Vector2(5.0, -44.0), Vector2(2.0, 10.0)), patina, true)

## Public notice board: a little gabled roof over a cork board of notices.
static func draw_notice_board(canvas: CanvasItem, base: Vector2, sd: int) -> void:
	var p := base.round()
	var wood := Color("6e4a30")
	for sx: float in [-34.0, 30.0]:
		canvas.draw_rect(Rect2(p + Vector2(sx, -82.0), Vector2(5.0, 82.0)), wood, true)
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(-42.0, -82.0), p + Vector2(42.0, -82.0), p + Vector2(0.0, -96.0)]), Color("7a3a2a"))
	var cork := Rect2(p + Vector2(-34.0, -78.0), Vector2(68.0, 44.0))
	canvas.draw_rect(cork.grow(2.0), wood, true)
	canvas.draw_rect(cork, Color("b08550"), true)
	var paper: Array = [Color("f4f1e6"), Color("f7e27a"), Color("f2b8c6"), Color("cfe8f5")]
	for k in range(6):
		var hk := _hash(k, sd, 17)
		var pr := Rect2(cork.position + Vector2(3.0 + float(hk % 46), 3.0 + float((hk / 46) % 22)), Vector2(14.0, 16.0))
		canvas.draw_rect(pr, paper[hk % paper.size()], true)
		canvas.draw_rect(Rect2(pr.position + Vector2(3.0, 6.0), Vector2(8.0, 1.0)), Color("8a8f94"), true)
		canvas.draw_rect(Rect2(pr.position + Vector2(3.0, 9.0), Vector2(6.0, 1.0)), Color("8a8f94"), true)
		canvas.draw_rect(Rect2(pr.position + Vector2(6.0, 1.0), Vector2(2.0, 2.0)), Color("c8402e"), true)

## DANGER - HIGH VOLTAGE sign on a short post, for fences.
static func draw_danger_sign(canvas: CanvasItem, base: Vector2, font: Font) -> void:
	var p := base.round()
	canvas.draw_rect(Rect2(p + Vector2(-2.0, -28.0), Vector2(4.0, 28.0)), Color("5a6066"), true)
	var r := Rect2(p + Vector2(-24.0, -60.0), Vector2(48.0, 32.0))
	canvas.draw_rect(r, Color("f4f1e6"), true)
	canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, 10.0)), Color("c8402e"), true)
	canvas.draw_string(font, Vector2(r.position.x, r.position.y + 8.0), "DANGER", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 8, Color("f4f1e6"))
	canvas.draw_colored_polygon(PackedVector2Array([r.position + Vector2(26.0, 12.0), r.position + Vector2(18.0, 22.0), r.position + Vector2(24.0, 22.0), r.position + Vector2(20.0, 30.0), r.position + Vector2(30.0, 19.0), r.position + Vector2(24.0, 19.0)]), Color("1b1d1f"))
	canvas.draw_rect(r, Color("2b2f33"), false, 1.0)

## Name plate mounted on a fence: two posts and a dark panel with an accent
## edge, a title and a line.
static func draw_plate(canvas: CanvasItem, base: Vector2, title: String, line: String, accent: Color, font: Font, w: float) -> void:
	var p := base.round()
	var r := Rect2(Vector2(roundf(p.x - w * 0.5), p.y - 60.0), Vector2(w, 40.0))
	for px: float in [r.position.x + 14.0, r.end.x - 18.0]:
		canvas.draw_rect(Rect2(Vector2(px, r.end.y), Vector2(4.0, p.y - r.end.y)), Color("5a6066"), true)
	canvas.draw_rect(Rect2(r.position + Vector2(3.0, 4.0), r.size), Color(0.0, 0.0, 0.0, 0.3), true)
	canvas.draw_rect(r, Color("1b2328"), true)
	canvas.draw_rect(Rect2(r.position, Vector2(6.0, r.size.y)), accent, true)
	canvas.draw_string(font, r.position + Vector2(14.0, 17.0), title, HORIZONTAL_ALIGNMENT_LEFT, w - 20.0, 14, Night.lit(Color("f2f0e6"), 0.75))
	canvas.draw_string(font, r.position + Vector2(14.0, 33.0), line, HORIZONTAL_ALIGNMENT_LEFT, w - 20.0, 11, Night.lit(accent.lightened(0.2), 0.75))

# ---------------------------------------------------------------------------
# County Hall (a custom building, drawn into its facility rect)
# ---------------------------------------------------------------------------

## The county's domed civic hall: a copper dome on a windowed drum, a stone
## main block with a balustrade, end pavilions, a six-column portico with a
## clock in its pediment, and broad steps with lanterns. dest = its sprite
## rect (foot at dest.end.y).
static func draw_county_hall(canvas: CanvasItem, dest: Rect2, t: float, font: Font) -> void:
	var cx := roundf(dest.get_center().x)
	var f := dest.end.y
	var l := dest.position.x
	var r := dest.end.x
	var stone := Color("e6dfcc")
	var stone_lit := Color("f3eee0")
	var stone_dark := Color("c9c0a8")
	var joint := Color("d2c9b2")
	var copper := Color("6fa58e")
	# Drum and dome, behind the main block.
	var drum := Rect2(Vector2(cx - 74.0, f - 280.0), Vector2(148.0, 70.0))
	canvas.draw_rect(drum, stone, true)
	var px := drum.position.x + 6.0
	while px < drum.end.x - 10.0:
		canvas.draw_rect(Rect2(Vector2(px, drum.position.y + 8.0), Vector2(5.0, drum.size.y - 8.0)), stone_lit, true)
		BuildingParts.pane(canvas, Rect2(Vector2(px + 8.0, drum.position.y + 18.0), Vector2(8.0, 26.0)))
		px += 22.0
	canvas.draw_rect(Rect2(Vector2(drum.end.x - 14.0, drum.position.y), Vector2(14.0, drum.size.y)), Color(0.0, 0.0, 0.0, 0.12), true)
	canvas.draw_rect(Rect2(Vector2(drum.position.x - 6.0, drum.position.y - 6.0), Vector2(drum.size.x + 12.0, 8.0)), stone_lit, true)
	var base_y := drum.position.y - 4.0
	var rx := 68.0
	var ry := 56.0
	var yy := 0.0
	while yy < ry:
		var hw := rx * sqrt(maxf(0.0, 1.0 - (yy / ry) * (yy / ry)))
		var row := Rect2(Vector2(roundf(cx - hw), roundf(base_y - yy - 2.0)), Vector2(roundf(hw * 2.0), 2.0))
		canvas.draw_rect(row, copper, true)
		canvas.draw_rect(Rect2(Vector2(row.position.x + roundf(hw * 1.25), row.position.y), Vector2(roundf(hw * 0.75), 2.0)), copper.darkened(0.22), true)
		canvas.draw_rect(Rect2(Vector2(row.position.x + roundf(hw * 0.25), row.position.y), Vector2(roundf(hw * 0.2), 2.0)), copper.lightened(0.2), true)
		yy += 2.0
	for k in range(-3, 4):
		var fx := float(k) / 3.6
		var pts := PackedVector2Array()
		for i in range(9):
			var a := float(i) / 8.0 * PI * 0.5
			pts.append(Vector2(cx + fx * rx * cos(a), base_y - ry * sin(a)))
		canvas.draw_polyline(pts, copper.darkened(0.3), 1.0)
	var lan := Rect2(Vector2(cx - 10.0, base_y - ry - 20.0), Vector2(20.0, 22.0))
	canvas.draw_rect(lan, stone, true)
	canvas.draw_rect(Rect2(lan.position + Vector2(4.0, 6.0), Vector2(4.0, 10.0)), GLASS, true)
	canvas.draw_rect(Rect2(lan.position + Vector2(12.0, 6.0), Vector2(4.0, 10.0)), GLASS, true)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(cx - 13.0, lan.position.y), Vector2(cx + 13.0, lan.position.y), Vector2(cx, lan.position.y - 10.0)]), copper)
	var pole := Vector2(cx, lan.position.y - 10.0)
	canvas.draw_rect(Rect2(pole + Vector2(-1.0, -24.0), Vector2(2.0, 24.0)), Color("3a3f44"), true)
	var wave := sin(t * 3.0) * 2.0
	canvas.draw_colored_polygon(PackedVector2Array([pole + Vector2(1.0, -24.0), pole + Vector2(22.0, -22.0 + wave), pole + Vector2(22.0, -13.0 + wave), pole + Vector2(1.0, -15.0)]), Color("ff9f6b"))
	# Main block: rusticated ground floor, tall upper windows, cornice and
	# balustrade.
	var body := Rect2(Vector2(l + 44.0, f - 214.0), Vector2(r - l - 88.0, 184.0))
	canvas.draw_rect(Rect2(Vector2(body.position.x - 4.0, f - 236.0), Vector2(body.size.x + 8.0, 3.0)), stone_lit, true)
	var bx := body.position.x - 2.0
	while bx < body.end.x + 2.0:
		canvas.draw_rect(Rect2(Vector2(bx, f - 233.0), Vector2(3.0, 9.0)), stone, true)
		bx += 7.0
	canvas.draw_rect(body, stone, true)
	var jy := f - 100.0
	while jy < f - 30.0:
		canvas.draw_rect(Rect2(Vector2(body.position.x, jy), Vector2(body.size.x, 1.0)), joint, true)
		jy += 10.0
	canvas.draw_rect(Rect2(Vector2(body.position.x, f - 104.0), Vector2(body.size.x, 4.0)), stone_lit, true)
	var wx := body.position.x + 16.0
	while wx < body.end.x - 24.0:
		if absf(wx + 7.0 - cx) > 130.0:
			BuildingParts.pane(canvas, Rect2(Vector2(wx, f - 184.0), Vector2(14.0, 50.0)), 0.3 if int(wx) % 3 == 0 else 0.0)
			canvas.draw_rect(Rect2(Vector2(wx + 6.0, f - 184.0), Vector2(2.0, 50.0)), stone, true)
			canvas.draw_rect(Rect2(Vector2(wx - 3.0, f - 190.0), Vector2(20.0, 4.0)), stone_lit, true)
			canvas.draw_rect(Rect2(Vector2(wx - 2.0, f - 134.0), Vector2(18.0, 3.0)), stone_dark, true)
			BuildingParts.arched_pane(canvas, Vector2(wx + 7.0, f - 82.0), 7.0, 30.0)
		wx += 30.0
	canvas.draw_rect(Rect2(Vector2(body.end.x - 10.0, body.position.y), Vector2(10.0, body.size.y)), Color(0.0, 0.0, 0.0, 0.08), true)
	BuildingParts.wall_wash(canvas, body, 0.08, 0.12)
	BuildingParts.eave_shadow(canvas, body.position.x, body.end.x, f - 214.0, 8.0)
	canvas.draw_rect(Rect2(Vector2(body.position.x - 6.0, f - 224.0), Vector2(body.size.x + 12.0, 10.0)), stone_lit, true)
	var dx := body.position.x - 4.0
	while dx < body.end.x + 4.0:
		canvas.draw_rect(Rect2(Vector2(dx, f - 214.0), Vector2(3.0, 3.0)), stone_dark, true)
		dx += 6.0
	# End pavilions with their own pediments.
	for side: float in [-1.0, 1.0]:
		var pav := Rect2(Vector2(l if side < 0.0 else r - 64.0, f - 226.0), Vector2(64.0, 196.0))
		canvas.draw_rect(pav, stone_lit, true)
		var py := f - 100.0
		while py < f - 30.0:
			canvas.draw_rect(Rect2(Vector2(pav.position.x, py), Vector2(pav.size.x, 1.0)), joint, true)
			py += 10.0
		canvas.draw_rect(Rect2(Vector2(pav.end.x - 6.0, pav.position.y), Vector2(6.0, pav.size.y)), stone_dark, true)
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(pav.position.x - 4.0, pav.position.y), Vector2(pav.end.x + 4.0, pav.position.y), Vector2(pav.get_center().x, pav.position.y - 22.0)]), stone_lit)
		canvas.draw_line(Vector2(pav.position.x - 4.0, pav.position.y), Vector2(pav.get_center().x, pav.position.y - 22.0), stone_dark, 1.0)
		canvas.draw_line(Vector2(pav.end.x + 4.0, pav.position.y), Vector2(pav.get_center().x, pav.position.y - 22.0), stone_dark, 1.0)
		canvas.draw_rect(Rect2(Vector2(pav.position.x - 4.0, pav.position.y), Vector2(pav.size.x + 8.0, 4.0)), stone_dark, true)
		var nc := Vector2(pav.get_center().x, f - 186.0)
		BuildingParts.arched_pane(canvas, nc, 10.0, 60.0, 0.2)
		canvas.draw_rect(Rect2(Vector2(nc.x - 1.0, nc.y - 6.0), Vector2(2.0, 66.0)), stone, true)
		canvas.draw_rect(Rect2(Vector2(nc.x - 13.0, f - 124.0), Vector2(26.0, 3.0)), stone_dark, true)
		BuildingParts.pane(canvas, Rect2(Vector2(nc.x - 9.0, f - 84.0), Vector2(18.0, 34.0)))
		BuildingParts.wall_wash(canvas, Rect2(pav.position, Vector2(pav.size.x, pav.size.y - 4.0)), 0.06, 0.12)
	# Portico: recessed front, doors, six columns, entablature and pediment.
	var pw := 236.0
	canvas.draw_rect(Rect2(Vector2(cx - pw * 0.5, f - 196.0), Vector2(pw, 166.0)), Color("bdb59f"), true)
	canvas.draw_circle(Vector2(cx, f - 98.0), 22.0, stone_lit)
	canvas.draw_circle(Vector2(cx, f - 98.0), 18.0, Color("3d5266"))
	for fan in range(5):
		var fa := PI + PI * float(fan) / 4.0
		canvas.draw_line(Vector2(cx, f - 98.0), Vector2(cx, f - 98.0) + Vector2(cos(fa), sin(fa)) * 18.0, Color("e6dfcc"), 1.0)
	canvas.draw_arc(Vector2(cx, f - 98.0), 10.0, PI, TAU, 10, Color("e6dfcc"), 1.0)
	var door := Rect2(Vector2(cx - 20.0, f - 98.0), Vector2(40.0, 68.0))
	canvas.draw_rect(door.grow(4.0), stone_lit, true)
	canvas.draw_rect(door, Color("5a3a24"), true)
	canvas.draw_rect(Rect2(Vector2(cx - 1.0, door.position.y), Vector2(2.0, door.size.y)), Color("3a2414"), true)
	for dxo: float in [-16.0, 4.0]:
		canvas.draw_rect(Rect2(Vector2(cx + dxo, door.position.y + 6.0), Vector2(12.0, 24.0)), Color("6e4a30"), false, 1.0)
		canvas.draw_rect(Rect2(Vector2(cx + dxo, door.position.y + 36.0), Vector2(12.0, 26.0)), Color("6e4a30"), false, 1.0)
	for sdx: float in [-80.0, 56.0]:
		canvas.draw_rect(Rect2(Vector2(cx + sdx, f - 84.0), Vector2(24.0, 54.0)), Color("4a3020"), true)
		BuildingParts.pane(canvas, Rect2(Vector2(cx + sdx, f - 160.0), Vector2(24.0, 44.0)), 0.4)
	for k in range(6):
		var colx := cx - 100.0 + float(k) * 40.0
		var shaft := Rect2(Vector2(colx - 7.0, f - 178.0), Vector2(14.0, 140.0))
		canvas.draw_rect(shaft, stone_lit, true)
		canvas.draw_rect(Rect2(Vector2(shaft.end.x - 5.0, shaft.position.y), Vector2(5.0, shaft.size.y)), stone_dark, true)
		canvas.draw_rect(Rect2(Vector2(shaft.position.x + 3.0, shaft.position.y), Vector2(1.0, shaft.size.y)), Color("fffaf0"), true)
		canvas.draw_rect(Rect2(Vector2(colx - 11.0, f - 186.0), Vector2(22.0, 8.0)), stone_lit, true)
		canvas.draw_rect(Rect2(Vector2(colx - 11.0, f - 180.0), Vector2(22.0, 2.0)), stone_dark, true)
		canvas.draw_rect(Rect2(Vector2(colx - 10.0, f - 38.0), Vector2(20.0, 8.0)), stone, true)
	var ent := Rect2(Vector2(cx - 124.0, f - 208.0), Vector2(248.0, 22.0))
	canvas.draw_rect(ent, stone_lit, true)
	canvas.draw_rect(Rect2(Vector2(ent.position.x, ent.end.y - 3.0), Vector2(ent.size.x, 3.0)), stone_dark, true)
	canvas.draw_string(font, Vector2(ent.position.x, ent.position.y + 16.0), "COUNTY HALL", HORIZONTAL_ALIGNMENT_CENTER, ent.size.x, 14, Color("5a5040"))
	var pb := ent.position.y
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(cx - 132.0, pb), Vector2(cx + 132.0, pb), Vector2(cx, pb - 54.0)]), stone_lit)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(cx - 112.0, pb - 4.0), Vector2(cx + 112.0, pb - 4.0), Vector2(cx, pb - 44.0)]), stone)
	canvas.draw_line(Vector2(cx - 132.0, pb), Vector2(cx, pb - 54.0), stone_dark, 2.0)
	canvas.draw_line(Vector2(cx + 132.0, pb), Vector2(cx, pb - 54.0), stone_dark, 2.0)
	var clock := Vector2(cx, pb - 18.0)
	canvas.draw_circle(clock, 12.0, Color("2b2f33"))
	canvas.draw_circle(clock, 10.0, Color("f4f0e0"))
	var mins := fmod(t / 60.0, 1.0) * TAU
	var hours := fmod(t / 720.0 + 0.3, 1.0) * TAU
	canvas.draw_line(clock, clock + Vector2(sin(mins), -cos(mins)) * 8.0, Color("2b2f33"), 1.0)
	canvas.draw_line(clock, clock + Vector2(sin(hours), -cos(hours)) * 5.0, Color("2b2f33"), 2.0)
	# Plinth either side, then the broad steps over it.
	canvas.draw_rect(Rect2(Vector2(l, f - 30.0), Vector2(cx - 110.0 - l, 30.0)), stone_dark, true)
	canvas.draw_rect(Rect2(Vector2(cx + 110.0, f - 30.0), Vector2(r - cx - 110.0, 30.0)), stone_dark, true)
	canvas.draw_rect(Rect2(Vector2(l, f - 30.0), Vector2(r - l, 2.0)), stone_lit, true)
	for k in range(5):
		var sw := 220.0 + float(k) * 14.0
		var step := Rect2(Vector2(cx - sw * 0.5, f - 30.0 + float(k) * 6.0), Vector2(sw, 6.0))
		canvas.draw_rect(step, stone_lit if k % 2 == 0 else stone, true)
		canvas.draw_rect(Rect2(Vector2(step.position.x, step.end.y - 1.0), Vector2(step.size.x, 1.0)), stone_dark, true)
	for side: float in [-1.0, 1.0]:
		var lp := Vector2(cx + side * 154.0, f)
		canvas.draw_rect(Rect2(lp + Vector2(-2.0, -54.0), Vector2(4.0, 54.0)), Color("2b2f33"), true)
		canvas.draw_rect(Rect2(lp + Vector2(-7.0, -66.0), Vector2(14.0, 14.0)), Color("2b2f33"), true)
		canvas.draw_rect(Rect2(lp + Vector2(-5.0, -64.0), Vector2(10.0, 10.0)), Night.lit(Color("ffe9a0")), true)
		canvas.draw_circle(lp + Vector2(0.0, -59.0), 16.0, Color(1.0, 0.9, 0.6, 0.12 * BuildingParts.lamp_glow(t, side)))
	# v0.208 Portico shade between the columns and the building's shadow.
	BuildingParts.eave_shadow(canvas, cx - 124.0, cx + 124.0, f - 186.0, 12.0)
	BuildingParts.contact_shadow(canvas, l, r, f, 10.0)
	if Night.on():
		_county_hall_night(canvas, cx, f, l, r, base_y, lan, clock)

## The hall after dark: flood lights up its stone and its dome, the lantern on
## top, the clock, the glow between the columns and the lamps on the steps.
static func _county_hall_night(canvas: CanvasItem, cx: float, f: float, l: float, r: float, dome_y: float, lan: Rect2, clock: Vector2) -> void:
	for x: float in [4.0, 12.0]:
		canvas.draw_rect(Rect2(lan.position + Vector2(x, 6.0), Vector2(4.0, 10.0)), Night.over(Color("fff0b8")), true)
	Night.lamp(lan.get_center(), 46.0, Night.LAMP, 0.85)
	Night.halo(Vector2(cx, dome_y - 30.0), Vector2(230.0, 170.0), Color(0.55, 1.0, 0.82), 0.34)
	canvas.draw_circle(clock, 10.0, Night.over(Color("fff6d8"), 0.72))
	canvas.draw_line(clock, clock + Vector2(0.0, -7.0), Color("1b1d1f"), 1.0)
	canvas.draw_line(clock, clock + Vector2(4.0, 3.0), Color("1b1d1f"), 2.0)
	Night.glow(clock, 24.0, Night.LAMP, 0.7)
	for side: float in [-1.0, 1.0]:
		Night.lamp(Vector2(cx + side * 154.0, f - 59.0), 46.0, Night.LAMP, 0.95)
		Night.pool(Vector2(cx + side * 154.0, f + 4.0), Vector2(200.0, 80.0), Night.LAMP, 0.55)
		Night.halo(Vector2(l + 32.0 if side < 0.0 else r - 32.0, f - 110.0), Vector2(140.0, 260.0), Night.LAMP, 0.30)
	Night.halo(Vector2(cx, f - 110.0), Vector2(320.0, 230.0), Night.WARM, 0.46)
	Night.pool(Vector2(cx, f + 6.0), Vector2(380.0, 110.0), Night.WARM, 0.55)

# ---------------------------------------------------------------------------
# Road vehicles
# ---------------------------------------------------------------------------

## Length on the map (scaled); the art itself is drawn at VEHICLE_LEN.
static func vehicle_len(kind: String) -> float:
	return VehicleScale.len(float(VEHICLE_LEN.get(kind, 84.0)))

static func vehicle_color(kind: String, h: int) -> Color:
	match kind:
		"van":
			return Color("e9ecef")
		"bus":
			return Color("2f7d9a")
	return CAR_COLORS[h % CAR_COLORS.size()]

## Car, utility van or city bus seen side on. base = ground centre.
static func draw_road_vehicle(canvas: CanvasItem, base: Vector2, right: bool, kind: String, col: Color, t: float, moving: bool) -> void:
	VehicleScale.draw(canvas, base, func(o: Vector2) -> void: _draw_road_vehicle_1x(canvas, o, right, kind, col, t, moving))

## Unscaled art (see vehicle_scale.gd).
static func _draw_road_vehicle_1x(canvas: CanvasItem, base: Vector2, right: bool, kind: String, col: Color, t: float, moving: bool) -> void:
	# Detailed art in vehicle_parts.gd (same lengths as VEHICLE_LEN).
	match kind:
		"bus":
			VehicleParts.bus_side(canvas, base.round(), right, col, t, moving)
		"van":
			VehicleParts.van_side(canvas, base.round(), right, col, t, moving)
		"car", "hatch", "pickup", "suv", "ev", "sports":
			# v0.215 Someone at the wheel of every car that is driving.
			CarModels.side(canvas, base.round(), right, kind, col, t, moving, {"ghost": true} if moving else {})
		_:
			VehicleParts.car_side(canvas, base.round(), right, col, t, moving)
