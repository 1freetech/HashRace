extends RefCounted

# v0.194 Frontier set pieces on HQ City's scale (a person is 80x120, a
# partner office 228 wide): the farmstead on the Wind Plains, the hydro
# powerhouse and cabins in the River Valley, the drilling rig and tank
# battery in the Oil Fields, the frozen lake camp in Snow Country, and the
# highway's poles, signal and signs. Same contract as port_scenery.gd:
# footprint() gives collision, tree clearance, shadow and the cull rect;
# draw() paints the piece standing on its base point. Pieces inside a land
# claim are cleared by region_map.gd once a compound is built over them.

const VehicleParts = preload("res://scripts/vehicle_parts.gd")
const BuildingParts = preload("res://scripts/building_parts.gd")
const WaterArt = preload("res://scripts/water_art.gd")
const VehicleScale = preload("res://scripts/vehicle_scale.gd")
const KINDS: Array = ["barn", "silo", "farmhouse", "windpump", "cow", "hay", "tractor", "combine", "rail_fence",
	"powerhouse", "bridge", "dam", "cabin", "deer", "derrick", "oil_tanks", "tanker", "ice_hut", "snowmobile", "radar",
	"power_pole", "signal_pole", "fingerpost", "road_sign"]
const FLAT := -100000.0
const SHADOW := Color(0.04, 0.07, 0.08, 0.26)
const WOOD := Color("8a6a48")
const WOOD_DARK := Color("5e4630")
const STEEL := Color("8a9096")
const SNOW := Color("f2f6f8")
## Half the width of a powerhouse's steel pipes, and from one to the next.
const PIPE_R := 6.0
const PIPE_GAP := 16.0
const TANKER_ART_LEN := 190.0
## On the map (scaled with every vehicle, vehicle_scale.gd).
const TANKER_LEN := TANKER_ART_LEN * VehicleScale.SCALE
## Wire attachment points on a wooden pole, relative to its base. A line
## running across the screen ("ew") carries its three wires at three
## heights on side brackets; one running up the screen ("ns") spreads them
## along a crossarm.
const POLE_PINS_EW: Array = [Vector2(-14.0, -172.0), Vector2(14.0, -160.0), Vector2(-14.0, -148.0)]
const POLE_PINS_NS: Array = [Vector2(-30.0, -160.0), Vector2(0.0, -172.0), Vector2(30.0, -160.0)]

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

static func _smoke(canvas: CanvasItem, top: Vector2, t: float, k: int, scale: float = 1.0) -> void:
	for j in range(5):
		var f := fmod(t * 0.3 + float(j) / 5.0 + float(k) * 0.17, 1.0)
		var c := top + Vector2(f * 26.0 * scale + sin(t * 1.3 + float(j)) * 3.0, -f * 70.0 * scale)
		canvas.draw_circle(c, (4.0 + f * 12.0) * scale, Color(0.9, 0.9, 0.9, 0.42 * (1.0 - f)))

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
	var sort := p.y
	match kind:
		"barn":
			var w := float(d.get("w", 260.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 10.0, p.y - 290.0), Vector2(w + 20.0, 294.0))
			solids.append(Rect2(Vector2(p.x - w * 0.5, p.y - 100.0), Vector2(w, 98.0)))
			shadow = Rect2(Vector2(p.x - w * 0.5, p.y - 240.0), Vector2(w, 240.0))
			avoid = vis.grow(20.0)
		"silo":
			var w := float(d.get("w", 64.0))
			var h := float(d.get("h", 230.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 6.0, p.y - h - w * 0.4 - 10.0), Vector2(w + 12.0, h + w * 0.4 + 14.0))
			solids.append(Rect2(Vector2(p.x - w * 0.5, p.y - 30.0), Vector2(w, 28.0)))
			shadow = Rect2(Vector2(p.x - w * 0.5, p.y - h), Vector2(w, h))
			avoid = vis.grow(14.0)
		"farmhouse":
			var w := float(d.get("w", 210.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 12.0, p.y - 260.0), Vector2(w + 24.0, 264.0))
			solids.append(Rect2(Vector2(p.x - w * 0.5, p.y - 96.0), Vector2(w, 94.0)))
			shadow = Rect2(Vector2(p.x - w * 0.5, p.y - 180.0), Vector2(w, 180.0))
			avoid = vis.grow(18.0)
		"windpump":
			var h := float(d.get("h", 220.0))
			vis = Rect2(p + Vector2(-70.0, -h - 50.0), Vector2(170.0, h + 60.0))
			solids.append(Rect2(p + Vector2(-30.0, -10.0), Vector2(60.0, 8.0)))
			solids.append(Rect2(p + Vector2(34.0, -18.0), Vector2(60.0, 16.0)))
			avoid = vis.grow(12.0)
		"cow", "deer":
			vis = Rect2(p + Vector2(-48.0, -70.0), Vector2(96.0, 74.0))
			solids.append(Rect2(p + Vector2(-26.0, -10.0), Vector2(52.0, 8.0)))
			avoid = vis.grow(8.0)
		"hay":
			var n := int(d.get("n", 3))
			vis = Rect2(p + Vector2(-30.0, -100.0), Vector2(float(n) * 58.0 + 10.0, 104.0))
			solids.append(Rect2(p + Vector2(-28.0, -18.0), Vector2(float(n) * 58.0 + 2.0, 16.0)))
			avoid = vis.grow(10.0)
		"tractor":
			vis = Rect2(p + Vector2(-64.0, -96.0), Vector2(128.0, 100.0))
			solids.append(Rect2(p + Vector2(-54.0, -16.0), Vector2(108.0, 14.0)))
			avoid = vis.grow(10.0)
		"combine":
			var span := float(d.get("span", 600.0))
			vis = Rect2(p + Vector2(-110.0, -150.0), Vector2(span + 220.0, 160.0))
		"rail_fence":
			if d.has("v_len"):
				var vl := float(d["v_len"])
				vis = Rect2(p + Vector2(-6.0, -44.0 - vl), Vector2(12.0, vl + 48.0))
				solids.append(Rect2(p + Vector2(-4.0, -vl), Vector2(8.0, vl)))
				sort = p.y
			else:
				var l := float(d.get("len", 200.0))
				vis = Rect2(p + Vector2(-4.0, -44.0), Vector2(l + 8.0, 48.0))
				solids.append(Rect2(p + Vector2(0.0, -6.0), Vector2(l, 6.0)))
			avoid = vis.grow(10.0)
		"powerhouse":
			var w := float(d.get("w", 320.0))
			var intake: Vector2 = d.get("intake", p + Vector2(0.0, -260.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 10.0, p.y - 200.0), Vector2(w + 20.0, 204.0)).merge(Rect2(intake - Vector2(40.0, 10.0), Vector2(80.0, 20.0)))
			solids.append(Rect2(Vector2(p.x - w * 0.5, p.y - 100.0), Vector2(w, 98.0)))
			shadow = Rect2(Vector2(p.x - w * 0.5, p.y - 180.0), Vector2(w, 180.0))
			avoid = vis.grow(24.0)
			vis = vis.merge((penstocks(p, w, intake)["house"] as Rect2).grow(8.0))
		"bridge":
			var r: Rect2 = d["rect"]
			vis = r.grow(16.0)
			sort = FLAT
		"dam":
			var r: Rect2 = d["rect"]
			vis = r.grow_individual(80.0, 10.0, 80.0, 10.0)
			sort = r.end.y
		"cabin":
			var w := float(d.get("w", 190.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 70.0, p.y - 230.0), Vector2(w + 150.0, 234.0))
			solids.append(Rect2(Vector2(p.x - w * 0.5, p.y - 80.0), Vector2(w, 78.0)))
			if bool(d.get("woodpile", true)):
				solids.append(Rect2(Vector2(p.x + w * 0.5 + 10.0, p.y - 20.0), Vector2(60.0, 18.0)))
			shadow = Rect2(Vector2(p.x - w * 0.5, p.y - 150.0), Vector2(w, 150.0))
			avoid = vis.grow(16.0)
		"derrick":
			var h := float(d.get("h", 380.0))
			vis = Rect2(p + Vector2(-230.0, -h - 90.0), Vector2(460.0, h + 94.0))
			solids.append(Rect2(p + Vector2(-80.0, -56.0), Vector2(160.0, 54.0)))
			solids.append(Rect2(p + Vector2(-220.0, -26.0), Vector2(120.0, 24.0)))
			solids.append(Rect2(p + Vector2(96.0, -40.0), Vector2(126.0, 38.0)))
			shadow = Rect2(p + Vector2(-78.0, -60.0), Vector2(156.0, 60.0))
			avoid = vis.grow(20.0)
		"oil_tanks":
			var n := int(d.get("n", 4))
			var w := float(n) * 100.0 + 40.0
			vis = Rect2(Vector2(p.x - w * 0.5 - 6.0, p.y - 150.0), Vector2(w + 12.0, 154.0))
			solids.append(Rect2(Vector2(p.x - w * 0.5, p.y - 60.0), Vector2(w, 58.0)))
			shadow = Rect2(Vector2(p.x - w * 0.5 + 20.0, p.y - 130.0), Vector2(w - 40.0, 110.0))
			avoid = vis.grow(18.0)
		"tanker":
			var ts := VehicleScale.SCALE
			vis = Rect2(p + Vector2(-TANKER_LEN * 0.5 - 8.0 * ts, -86.0 * ts), Vector2(TANKER_LEN + 16.0 * ts, 90.0 * ts))
			solids.append(Rect2(p + Vector2(-TANKER_LEN * 0.5, -26.0 * ts), Vector2(TANKER_LEN, 24.0 * ts)))
			avoid = vis.grow(12.0)
		"ice_hut":
			vis = Rect2(p + Vector2(-40.0, -150.0), Vector2(110.0, 154.0))
			solids.append(Rect2(p + Vector2(-30.0, -24.0), Vector2(60.0, 22.0)))
			avoid = vis.grow(10.0)
		"snowmobile":
			var ss := VehicleScale.SCALE
			vis = Rect2(p + Vector2(-50.0, -50.0) * ss, Vector2(100.0, 54.0) * ss)
			solids.append(Rect2(p + Vector2(-40.0, -12.0) * ss, Vector2(80.0, 10.0) * ss))
		"radar":
			vis = Rect2(p + Vector2(-90.0, -250.0), Vector2(200.0, 254.0))
			solids.append(Rect2(p + Vector2(-34.0, -14.0), Vector2(68.0, 12.0)))
			solids.append(Rect2(p + Vector2(46.0, -36.0), Vector2(60.0, 34.0)))
			avoid = vis.grow(14.0)
		"power_pole":
			vis = Rect2(p + Vector2(-40.0, -190.0), Vector2(80.0, 194.0))
			solids.append(Rect2(p + Vector2(-5.0, -8.0), Vector2(10.0, 8.0)))
			avoid = Rect2(p + Vector2(-30.0, -40.0), Vector2(60.0, 50.0))
		"signal_pole":
			vis = Rect2(p + Vector2(-20.0, -262.0), Vector2(40.0, 266.0))
			solids.append(Rect2(p + Vector2(-6.0, -8.0), Vector2(12.0, 8.0)))
			avoid = Rect2(p + Vector2(-30.0, -40.0), Vector2(60.0, 50.0))
		"fingerpost":
			vis = Rect2(p + Vector2(-120.0, -190.0), Vector2(240.0, 194.0))
			solids.append(Rect2(p + Vector2(-6.0, -8.0), Vector2(12.0, 8.0)))
			avoid = Rect2(p + Vector2(-60.0, -60.0), Vector2(120.0, 70.0))
		"road_sign":
			var w := float(d.get("w", 60.0))
			vis = Rect2(p + Vector2(-w * 0.5 - 6.0, -140.0), Vector2(w + 12.0, 144.0))
			solids.append(Rect2(p + Vector2(-w * 0.5 + 4.0, -8.0), Vector2(w - 8.0, 8.0)))
			avoid = Rect2(p + Vector2(-w * 0.5 - 20.0, -50.0), Vector2(w + 40.0, 60.0))
	return {"vis": vis, "solids": solids, "shadow": shadow, "avoid": avoid, "sort": sort}

static func draw(canvas: CanvasItem, d: Dictionary, t: float, font: Font) -> void:
	var p: Vector2 = (d["pos"] as Vector2).round()
	var sd := int(d.get("sd", 1))
	match String(d["kind"]):
		"barn":
			draw_barn(canvas, p, float(d.get("w", 260.0)), String(d.get("name", "")), font)
		"silo":
			draw_silo(canvas, p, float(d.get("w", 64.0)), float(d.get("h", 230.0)), Color(d.get("color", Color("c9c2b2"))), Color(d.get("dome", Color("9aa3a8"))))
		"farmhouse":
			draw_farmhouse(canvas, p, float(d.get("w", 210.0)), t)
		"windpump":
			draw_windpump(canvas, p, float(d.get("h", 220.0)), t)
		"cow":
			draw_cow(canvas, p, t, sd, bool(d.get("flip", false)))
		"deer":
			draw_deer(canvas, p, t, sd, bool(d.get("flip", false)))
		"hay":
			draw_hay(canvas, p, int(d.get("n", 3)))
		"tractor":
			draw_tractor(canvas, p, Color(d.get("color", Color("c8402e"))), bool(d.get("flip", false)))
		"combine":
			draw_combine(canvas, p, float(d.get("span", 600.0)), t)
		"rail_fence":
			if d.has("v_len"):
				draw_rail_fence_v(canvas, p, float(d["v_len"]))
			else:
				draw_rail_fence(canvas, p, float(d.get("len", 200.0)))
		"powerhouse":
			draw_powerhouse(canvas, p, float(d.get("w", 320.0)), d.get("intake", p + Vector2(0.0, -260.0)), String(d.get("name", "")), t, font)
		"bridge":
			draw_bridge(canvas, d["rect"])
		"dam":
			draw_dam(canvas, d["rect"], t, d.get("spill", Rect2()))
		"cabin":
			draw_cabin(canvas, p, float(d.get("w", 190.0)), bool(d.get("snowy", false)), bool(d.get("woodpile", true)), t, sd)
		"derrick":
			draw_derrick(canvas, p, float(d.get("h", 380.0)), String(d.get("name", "")), t, font)
		"oil_tanks":
			draw_oil_tanks(canvas, p, int(d.get("n", 4)), font)
		"tanker":
			draw_tanker(canvas, p, bool(d.get("right", true)), Color(d.get("cab", Color("e6e6e0"))), t, false)
		"ice_hut":
			draw_ice_hut(canvas, p, Color(d.get("color", Color("c8402e"))), t, sd)
		"snowmobile":
			draw_snowmobile(canvas, p, Color(d.get("color", Color("e0b12a"))), bool(d.get("flip", false)))
		"radar":
			draw_radar(canvas, p, t, font)
		"power_pole":
			draw_power_pole(canvas, p, String(d.get("dir", "ew")), bool(d.get("transformer", false)))
		"signal_pole":
			draw_signal_pole(canvas, p)
		"fingerpost":
			draw_fingerpost(canvas, p, d.get("arms", []), font)
		"road_sign":
			draw_road_sign(canvas, p, String(d.get("style", "speed")), String(d.get("name", "")), String(d.get("line", "")), float(d.get("w", 60.0)), font)

# ---------------------------------------------------------------------------
# Wind Plains: the farmstead
# ---------------------------------------------------------------------------

## A red gambrel barn, gable end to the road: the four roof slopes running
## back, white trim, the big sliding doors with their X braces, the hayloft
## door, and a cupola with a weather vane on the ridge.
static func draw_barn(canvas: CanvasItem, base: Vector2, w: float, title: String, font: Font) -> void:
	var p := base.round()
	var wall := 104.0
	var depth := 70.0
	var hw := w * 0.5
	var front: Array = [Vector2(-hw, -wall), Vector2(-hw + w * 0.13, -wall - 54.0), Vector2(0.0, -wall - 84.0), Vector2(hw - w * 0.13, -wall - 54.0), Vector2(hw, -wall)]
	var shades: Array = [Color("4a4642"), Color("6b6560"), Color("5e5853"), Color("3e3a37")]
	for i in range(4):
		var a: Vector2 = front[i]
		var b: Vector2 = front[i + 1]
		var quad := PackedVector2Array([p + a, p + b, p + b + Vector2(0.0, -depth), p + a + Vector2(0.0, -depth)])
		canvas.draw_colored_polygon(quad, shades[i])
		for k in range(1, 6):
			var f := float(k) / 6.0
			canvas.draw_line(p + a + Vector2(0.0, -depth * f), p + b + Vector2(0.0, -depth * f), Color(0.0, 0.0, 0.0, 0.12), 1.0)
	var ridge: Vector2 = p + (front[2] as Vector2)
	canvas.draw_line(ridge, ridge + Vector2(0.0, -depth), Color("7d7771"), 2.0)
	# Cupola on the ridge, half way back.
	var cu := ridge + Vector2(0.0, -depth * 0.5)
	canvas.draw_rect(Rect2(cu + Vector2(-16.0, -26.0), Vector2(32.0, 26.0)), Color("f2efe6"), true)
	for lx in range(3):
		canvas.draw_rect(Rect2(cu + Vector2(-12.0 + float(lx) * 9.0, -22.0), Vector2(5.0, 16.0)), Color("6b6560"), true)
	canvas.draw_colored_polygon(PackedVector2Array([cu + Vector2(-20.0, -26.0), cu + Vector2(20.0, -26.0), cu + Vector2(0.0, -44.0)]), Color("4a4642"))
	canvas.draw_line(cu + Vector2(0.0, -44.0), cu + Vector2(0.0, -64.0), Color("2b2f33"), 2.0)
	canvas.draw_colored_polygon(PackedVector2Array([cu + Vector2(-12.0, -60.0), cu + Vector2(10.0, -60.0), cu + Vector2(14.0, -57.0), cu + Vector2(-12.0, -56.0)]), Color("2b2f33"))
	# Gable face.
	var face := PackedVector2Array([p + Vector2(-hw, 0.0)])
	for v: Vector2 in front:
		face.append(p + v)
	face.append(p + Vector2(hw, 0.0))
	var red := Color("a8352a")
	canvas.draw_colored_polygon(face, red)
	var bx := -hw + 12.0
	while bx < hw:
		canvas.draw_line(p + Vector2(bx, -2.0), p + Vector2(bx, -wall - 40.0), Color(0.0, 0.0, 0.0, 0.1), 1.0)
		canvas.draw_line(p + Vector2(bx + 1.0, -2.0), p + Vector2(bx + 1.0, -wall - 40.0), Color(1.0, 1.0, 1.0, 0.05), 1.0)
		bx += 12.0
	# Sun on the boards, shade toward the ground, weathering under the eaves.
	BuildingParts.wall_wash(canvas, Rect2(p + Vector2(-hw, -wall), Vector2(w, wall)), 0.08, 0.2)
	BuildingParts.grime(canvas, p.x - hw + 4.0, p.x + hw - 4.0, p.y - wall + 2.0, 30.0, int(p.x))
	BuildingParts.eave_shadow(canvas, p.x - hw, p.x + hw, p.y - wall, 6.0)
	var trim := PackedVector2Array()
	for v: Vector2 in front:
		trim.append(p + v)
	canvas.draw_polyline(trim, Color("f2efe6"), 4.0)
	canvas.draw_rect(Rect2(p + Vector2(-hw, -wall), Vector2(4.0, wall)), Color("f2efe6"), true)
	canvas.draw_rect(Rect2(p + Vector2(hw - 4.0, -wall), Vector2(4.0, wall)), Color("f2efe6"), true)
	# Re-cover the clapboard lines that ran above the roof line.
	for i in range(4):
		var a2: Vector2 = front[i]
		var b2: Vector2 = front[i + 1]
		canvas.draw_colored_polygon(PackedVector2Array([p + a2 + Vector2(0.0, -2.0), p + b2 + Vector2(0.0, -2.0), p + b2 + Vector2(0.0, -44.0), p + a2 + Vector2(0.0, -44.0)]), shades[i])
	canvas.draw_polyline(trim, Color("f2efe6"), 4.0)
	# Sliding doors with X braces.
	var door := Rect2(p + Vector2(-46.0, -86.0), Vector2(92.0, 86.0))
	canvas.draw_rect(door, Color("8f2a22"), true)
	canvas.draw_rect(door, Color("f2efe6"), false, 3.0)
	canvas.draw_line(door.position + Vector2(46.0, 0.0), door.position + Vector2(46.0, 86.0), Color("f2efe6"), 3.0)
	for half in range(2):
		var hx := door.position.x + float(half) * 46.0
		canvas.draw_line(Vector2(hx + 3.0, door.position.y + 3.0), Vector2(hx + 43.0, door.end.y - 3.0), Color("f2efe6"), 2.0)
		canvas.draw_line(Vector2(hx + 43.0, door.position.y + 3.0), Vector2(hx + 3.0, door.end.y - 3.0), Color("f2efe6"), 2.0)
	canvas.draw_rect(Rect2(door.position + Vector2(-6.0, -6.0), Vector2(104.0, 4.0)), Color("3a3f44"), true)
	canvas.draw_rect(Rect2(door.position + Vector2(-6.0, -6.0), Vector2(104.0, 1.0)), Color("5d656c"), true)
	for rl: float in [-2.0, 98.0]:
		canvas.draw_circle(door.position + Vector2(rl, -4.0), 3.0, Color("2b2f33"))
	BuildingParts.eave_shadow(canvas, door.position.x, door.end.x, door.position.y, 10.0)
	# Gooseneck barn lamp over the doors.
	BuildingParts.wall_lamp(canvas, Vector2(p.x, door.position.y - 18.0), 0.0, 40.0, p.x)
	# Hayloft door and its pulley beam.
	var loft := Rect2(p + Vector2(-22.0, -wall - 46.0), Vector2(44.0, 38.0))
	canvas.draw_rect(loft, Color("6e2a22"), true)
	canvas.draw_rect(loft, Color("f2efe6"), false, 2.0)
	canvas.draw_line(loft.position, loft.end, Color("f2efe6"), 2.0)
	canvas.draw_rect(Rect2(p + Vector2(-4.0, -wall - 62.0), Vector2(8.0, 10.0)), Color("5e4630"), true)
	for sx: float in [-hw + 30.0, hw - 50.0]:
		var win := Rect2(p + Vector2(sx, -70.0), Vector2(20.0, 22.0))
		BuildingParts.window(canvas, win, Color("f2efe6"), 0.0, 2)
		canvas.draw_rect(Rect2(Vector2(win.position.x, win.get_center().y - 1.0), Vector2(win.size.x, 2.0)), Color("f2efe6"), true)
	if title != "":
		var plate := Rect2(p + Vector2(-82.0, -wall + 4.0), Vector2(164.0, 16.0))
		canvas.draw_rect(plate, Color("f2efe6"), true)
		canvas.draw_string(font, plate.position + Vector2(0.0, 12.0), title, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, 10, Color("8f2a22"))
	canvas.draw_rect(Rect2(p + Vector2(-hw - 2.0, -6.0), Vector2(w + 4.0, 6.0)), Color("8a8478"), true)
	canvas.draw_rect(Rect2(p + Vector2(-hw - 2.0, -6.0), Vector2(w + 4.0, 1.0)), Color("a39d90"), true)
	BuildingParts.contact_shadow(canvas, p.x - hw - 2.0, p.x + hw + 2.0, p.y, 10.0)

## A tower silo: a shaded cylinder with hoops, a domed cap and a caged
## ladder up the side.
static func draw_silo(canvas: CanvasItem, base: Vector2, w: float, h: float, body: Color, dome: Color) -> void:
	var p := base.round()
	var x0 := roundf(p.x - w * 0.5)
	var top := p.y - h
	var bands: Array = [[0.0, 0.18, 0.12], [0.18, 0.45, 0.28], [0.45, 0.75, 0.0], [0.75, 1.0, -0.22]]
	for b: Array in bands:
		var col := body.lightened(float(b[2])) if float(b[2]) >= 0.0 else body.darkened(-float(b[2]))
		canvas.draw_rect(Rect2(Vector2(x0 + roundf(w * float(b[0])), top), Vector2(roundf(w * (float(b[1]) - float(b[0]))), h)), col, true)
	var y := top + 16.0
	while y < p.y - 4.0:
		canvas.draw_rect(Rect2(Vector2(x0, y), Vector2(w, 2.0)), body.darkened(0.25), true)
		y += 18.0
	# The dome, row by row.
	var r := w * 0.5
	var dy := 0.0
	while dy < r * 0.8:
		var hwid := sqrt(maxf(0.0, 1.0 - (dy / (r * 0.8)) * (dy / (r * 0.8)))) * r
		canvas.draw_rect(Rect2(Vector2(roundf(p.x - hwid), top - dy - 2.0), Vector2(roundf(hwid * 2.0), 2.0)), dome, true)
		canvas.draw_rect(Rect2(Vector2(roundf(p.x - hwid * 0.6), top - dy - 2.0), Vector2(roundf(hwid * 0.5), 2.0)), dome.lightened(0.22), true)
		dy += 2.0
	canvas.draw_rect(Rect2(Vector2(p.x - 4.0, top - r * 0.8 - 6.0), Vector2(8.0, 6.0)), dome.darkened(0.3), true)
	# Ladder cage on the right.
	var lx := x0 + w - 12.0
	canvas.draw_line(Vector2(lx, top + 4.0), Vector2(lx, p.y - 30.0), Color("5a6066"), 1.0)
	canvas.draw_line(Vector2(lx + 8.0, top + 4.0), Vector2(lx + 8.0, p.y - 30.0), Color("5a6066"), 1.0)
	var ry := top + 8.0
	while ry < p.y - 30.0:
		canvas.draw_line(Vector2(lx, ry), Vector2(lx + 8.0, ry), Color("5a6066"), 1.0)
		canvas.draw_arc(Vector2(lx + 4.0, ry), 7.0, PI * 0.1, PI * 0.9, 6, Color("737a80"), 1.0)
		ry += 10.0
	canvas.draw_rect(Rect2(Vector2(x0 - 4.0, p.y - 8.0), Vector2(w + 8.0, 8.0)), Color("9a948a"), true)

## White clapboard farmhouse: side-gable roof, brick chimney with smoke,
## shuttered windows, a front porch on posts.
static func draw_farmhouse(canvas: CanvasItem, base: Vector2, w: float, t: float) -> void:
	var p := base.round()
	var x0 := roundf(p.x - w * 0.5)
	var wall_h := 112.0
	var top := p.y - wall_h
	# Roof: the front slope seen from above, ridge, gable ends.
	var roof_h := 62.0
	var roof := PackedVector2Array([Vector2(x0 - 10.0, top + 2.0), Vector2(x0 + w + 10.0, top + 2.0), Vector2(x0 + w - 6.0, top - roof_h), Vector2(x0 + 6.0, top - roof_h)])
	canvas.draw_colored_polygon(roof, Color("5a5550"))
	for k in range(1, 6):
		var yy := top - roof_h * float(k) / 6.0
		canvas.draw_line(Vector2(x0 - 8.0 + float(k) * 2.6, yy), Vector2(x0 + w + 8.0 - float(k) * 2.6, yy), Color(0.0, 0.0, 0.0, 0.14), 1.0)
	canvas.draw_rect(Rect2(Vector2(x0 + 6.0, top - roof_h - 3.0), Vector2(w - 12.0, 3.0)), Color("7d7771"), true)
	var ch := Rect2(Vector2(x0 + w - 56.0, top - roof_h - 30.0), Vector2(20.0, 48.0))
	canvas.draw_rect(ch, Color("9a4a3a"), true)
	canvas.draw_rect(Rect2(ch.position + Vector2(-2.0, 0.0), Vector2(24.0, 5.0)), Color("6e3428"), true)
	_smoke(canvas, ch.position + Vector2(10.0, -4.0), t, int(p.x))
	# Walls.
	canvas.draw_rect(Rect2(Vector2(x0, top), Vector2(w, wall_h)), Color("efece2"), true)
	var cy := top + 6.0
	while cy < p.y:
		canvas.draw_rect(Rect2(Vector2(x0, cy), Vector2(w, 1.0)), Color("d4d0c4"), true)
		cy += 7.0
	canvas.draw_rect(Rect2(Vector2(x0 + w - 6.0, top), Vector2(6.0, wall_h)), Color("d4d0c4"), true)
	BuildingParts.wall_wash(canvas, Rect2(Vector2(x0, top), Vector2(w, wall_h)), 0.06, 0.14)
	BuildingParts.eave_shadow(canvas, x0, x0 + w, top + 2.0, 9.0)
	for row in range(2):
		for col in range(4):
			if row == 1 and col == 1:
				continue
			var wx := x0 + 18.0 + float(col) * (w - 36.0) / 3.0 - 12.0
			var wy := top + 12.0 + float(row) * 50.0
			var win := Rect2(Vector2(wx, wy), Vector2(24.0, 28.0))
			BuildingParts.pane(canvas, win, 0.25 if (row + col) % 3 == 0 else 0.0)
			canvas.draw_rect(Rect2(Vector2(win.position.x, win.get_center().y - 1.0), Vector2(win.size.x, 2.0)), Color("f8f6ee"), true)
			canvas.draw_rect(win, Color("f8f6ee"), false, 2.0)
			canvas.draw_rect(Rect2(Vector2(win.position.x - 3.0, win.end.y), Vector2(win.size.x + 6.0, 3.0)), Color("ffffff"), true)
			canvas.draw_rect(Rect2(Vector2(win.position.x - 3.0, win.end.y + 3.0), Vector2(win.size.x + 6.0, 1.0)), Color(0.0, 0.0, 0.0, 0.18), true)
			canvas.draw_line(Vector2(win.get_center().x, win.position.y), Vector2(win.get_center().x, win.end.y), Color("f8f6ee"), 1.0)
			canvas.draw_rect(Rect2(win.position + Vector2(-8.0, 0.0), Vector2(6.0, 28.0)), Color("2f5a4a"), true)
			canvas.draw_rect(Rect2(win.position + Vector2(26.0, 0.0), Vector2(6.0, 28.0)), Color("2f5a4a"), true)
	# Porch.
	var door_x := x0 + 18.0 + (w - 36.0) / 3.0 - 12.0
	canvas.draw_rect(Rect2(Vector2(door_x - 2.0, p.y - 46.0), Vector2(28.0, 44.0)), Color("f8f6ee"), true)
	canvas.draw_rect(Rect2(Vector2(door_x, p.y - 44.0), Vector2(24.0, 42.0)), Color("6e4a30"), true)
	for dp in range(2):
		canvas.draw_rect(Rect2(Vector2(door_x + 3.0, p.y - 40.0 + float(dp) * 20.0), Vector2(18.0, 16.0)), Color("5e3e26"), false, 1.0)
	BuildingParts.pane(canvas, Rect2(Vector2(door_x + 4.0, p.y - 39.0), Vector2(16.0, 10.0)), 0.3)
	canvas.draw_circle(Vector2(door_x + 19.0, p.y - 22.0), 2.0, Color("e0c060"))
	canvas.draw_rect(Rect2(Vector2(x0 + 6.0, p.y - 60.0), Vector2(w - 12.0, 8.0)), Color("6b6560"), true)
	canvas.draw_rect(Rect2(Vector2(x0 + 6.0, p.y - 60.0), Vector2(w - 12.0, 2.0)), Color("8d8780"), true)
	BuildingParts.eave_shadow(canvas, x0 + 6.0, x0 + w - 6.0, p.y - 52.0, 12.0)
	BuildingParts.wall_lamp(canvas, Vector2(door_x + 34.0, p.y - 46.0), t, 26.0, p.x)
	var px := x0 + 10.0
	while px < x0 + w - 8.0:
		canvas.draw_rect(Rect2(Vector2(px, p.y - 52.0), Vector2(4.0, 48.0)), Color("f8f6ee"), true)
		px += (w - 22.0) / 4.0
	canvas.draw_rect(Rect2(Vector2(x0 + 6.0, p.y - 22.0), Vector2(w - 12.0, 2.0)), Color("f8f6ee"), true)
	canvas.draw_rect(Rect2(Vector2(x0 + 2.0, p.y - 6.0), Vector2(w - 4.0, 6.0)), Color("a9a49a"), true)
	canvas.draw_rect(Rect2(Vector2(door_x - 6.0, p.y - 2.0), Vector2(36.0, 4.0)), Color("8a8478"), true)
	BuildingParts.downpipe(canvas, x0 + w - 3.0, top + 2.0, p.y - 6.0, Color("e8e4d8"))
	BuildingParts.contact_shadow(canvas, x0 + 2.0, x0 + w - 2.0, p.y, 9.0)

## An old farm windpump: tapering lattice tower, a many-bladed wheel
## turning in the wind, the tail vane, and a round stock tank at its foot.
static func draw_windpump(canvas: CanvasItem, base: Vector2, h: float, t: float) -> void:
	var p := base.round()
	var top := p + Vector2(0.0, -h)
	var col := Color("7a8288")
	for side: float in [-1.0, 1.0]:
		canvas.draw_line(p + Vector2(side * 26.0, 0.0), top + Vector2(side * 6.0, 0.0), col, 3.0)
	var steps := 7
	for i in range(steps):
		var f0 := float(i) / float(steps)
		var f1 := float(i + 1) / float(steps)
		var y0 := lerpf(p.y, top.y, f0)
		var y1 := lerpf(p.y, top.y, f1)
		var w0 := lerpf(26.0, 6.0, f0)
		var w1 := lerpf(26.0, 6.0, f1)
		canvas.draw_line(Vector2(p.x - w0, y0), Vector2(p.x + w1, y1), Color("6a7278"), 1.0)
		canvas.draw_line(Vector2(p.x + w0, y0), Vector2(p.x - w1, y1), Color("6a7278"), 1.0)
		canvas.draw_line(Vector2(p.x - w1, y1), Vector2(p.x + w1, y1), col, 2.0)
	canvas.draw_line(p + Vector2(0.0, -10.0), top, Color("4a4f54"), 1.0)
	canvas.draw_rect(Rect2(top + Vector2(-10.0, -4.0), Vector2(20.0, 6.0)), Color("5a6066"), true)
	# Tail vane, then the wheel.
	canvas.draw_line(top + Vector2(0.0, -14.0), top + Vector2(48.0, -18.0), Color("5a6066"), 2.0)
	canvas.draw_colored_polygon(PackedVector2Array([top + Vector2(40.0, -30.0), top + Vector2(70.0, -34.0), top + Vector2(70.0, -6.0), top + Vector2(40.0, -10.0)]), Color("c8402e"))
	var hub := top + Vector2(-4.0, -14.0)
	var spin := t * 2.4
	for i in range(18):
		var a := spin + float(i) / 18.0 * TAU
		var tip := hub + Vector2(cos(a) * 34.0, sin(a) * 34.0)
		var inner := hub + Vector2(cos(a) * 12.0, sin(a) * 12.0)
		canvas.draw_line(inner, tip, Color("d9dcde"), 4.0)
	canvas.draw_arc(hub, 34.0, 0.0, TAU, 24, Color("8a9096"), 1.0)
	canvas.draw_arc(hub, 12.0, 0.0, TAU, 16, Color("8a9096"), 1.0)
	canvas.draw_circle(hub, 5.0, Color("4a4f54"))
	# Stock tank.
	var tank := p + Vector2(64.0, -6.0)
	_ellipse(canvas, tank + Vector2(0.0, 2.0), 32.0, 10.0, Color("5a6066"))
	canvas.draw_rect(Rect2(tank + Vector2(-32.0, -12.0), Vector2(64.0, 14.0)), Color("8a9096"), true)
	_ellipse(canvas, tank + Vector2(0.0, -12.0), 32.0, 10.0, Color("a3aaae"))
	_ellipse(canvas, tank + Vector2(0.0, -12.0), 27.0, 7.0, Color("4f8aa8"))
	canvas.draw_rect(Rect2(tank + Vector2(-12.0, -14.0), Vector2(10.0, 2.0)), Color(0.85, 0.93, 0.97, 0.6), true)
	canvas.draw_line(p + Vector2(4.0, -40.0), tank + Vector2(-20.0, -16.0), Color("4a4f54"), 2.0)

## A cow grazing: Holstein or Hereford by seed, head dipping to the grass
## now and then, tail swishing.
static func draw_cow(canvas: CanvasItem, base: Vector2, t: float, sd: int, flip: bool) -> void:
	var p := base.round()
	var s := -1.0 if flip else 1.0
	var holstein := sd % 2 == 0
	var body := Color("f2f0e8") if holstein else Color("8a4a2a")
	var patch := Color("2b2b2b") if holstein else Color("f2f0e8")
	var graze := sin(t * 0.6 + float(sd) * 1.7) > 0.2
	for lx: float in [-22.0, -14.0, 14.0, 22.0]:
		canvas.draw_rect(Rect2(p + Vector2(s * lx - 3.0, -22.0), Vector2(6.0, 20.0)), body.darkened(0.15), true)
		canvas.draw_rect(Rect2(p + Vector2(s * lx - 3.0, -4.0), Vector2(6.0, 4.0)), Color("3a2a1e"), true)
	var torso := Rect2(p + Vector2(-30.0, -48.0), Vector2(60.0, 28.0))
	canvas.draw_rect(torso, body, true)
	canvas.draw_circle(p + Vector2(-28.0, -34.0), 14.0, body)
	canvas.draw_circle(p + Vector2(28.0, -34.0), 14.0, body)
	if holstein:
		canvas.draw_rect(Rect2(p + Vector2(s * -12.0 - 8.0, -48.0), Vector2(16.0, 14.0)), patch, true)
		canvas.draw_rect(Rect2(p + Vector2(s * 10.0 - 6.0, -40.0), Vector2(14.0, 12.0)), patch, true)
	else:
		canvas.draw_rect(Rect2(p + Vector2(-20.0, -24.0), Vector2(40.0, 4.0)), patch, true)
	canvas.draw_rect(Rect2(p + Vector2(-30.0, -48.0), Vector2(60.0, 3.0)), body.lightened(0.12), true)
	canvas.draw_rect(Rect2(p + Vector2(-8.0, -22.0), Vector2(12.0, 6.0)), Color("e8a0a0"), true)
	var tail_a := sin(t * 3.0 + float(sd)) * 0.5
	var tail0 := p + Vector2(-s * 40.0, -42.0)
	canvas.draw_line(tail0, tail0 + Vector2(-s * (6.0 + tail_a * 6.0), 26.0), body.darkened(0.2), 2.0)
	canvas.draw_circle(tail0 + Vector2(-s * (6.0 + tail_a * 6.0), 27.0), 3.0, Color("2b2b2b"))
	var head := p + Vector2(s * 46.0, -10.0 if graze else -46.0)
	canvas.draw_line(p + Vector2(s * 34.0, -40.0), head + Vector2(-s * 4.0, -4.0), body, 12.0)
	canvas.draw_rect(Rect2(head + Vector2(-9.0, -10.0), Vector2(18.0, 18.0)), body if not holstein else Color("f2f0e8"), true)
	canvas.draw_rect(Rect2(head + Vector2(s * 4.0 - 5.0, 2.0), Vector2(10.0, 8.0)), Color("e8a0a0"), true)
	canvas.draw_rect(Rect2(head + Vector2(-s * 10.0 - 4.0, -12.0), Vector2(8.0, 5.0)), body.darkened(0.2), true)
	canvas.draw_rect(Rect2(head + Vector2(s * 1.0 - 1.0, -5.0), Vector2(3.0, 3.0)), Color("1b1d1f"), true)
	if not holstein:
		canvas.draw_rect(Rect2(head + Vector2(-9.0, -10.0), Vector2(18.0, 8.0)), Color("f2f0e8"), true)

## A white-tailed deer, grazing and looking up in turn; a buck by seed.
static func draw_deer(canvas: CanvasItem, base: Vector2, t: float, sd: int, flip: bool) -> void:
	var p := base.round()
	var s := -1.0 if flip else 1.0
	var coat := Color("9a6a40")
	var graze := sin(t * 0.5 + float(sd) * 2.3) > 0.0
	for lx: float in [-18.0, -12.0, 14.0, 20.0]:
		canvas.draw_line(p + Vector2(s * lx, -30.0), p + Vector2(s * lx, -2.0), coat.darkened(0.2), 3.0)
	var torso := Rect2(p + Vector2(-24.0, -48.0), Vector2(48.0, 20.0))
	canvas.draw_rect(torso, coat, true)
	canvas.draw_circle(p + Vector2(-22.0, -38.0), 10.0, coat)
	canvas.draw_circle(p + Vector2(22.0, -38.0), 10.0, coat)
	canvas.draw_rect(Rect2(p + Vector2(-20.0, -32.0), Vector2(40.0, 4.0)), Color("e8d8b8"), true)
	canvas.draw_rect(Rect2(p + Vector2(-s * 34.0 - 3.0, -50.0), Vector2(6.0, 8.0)), Color("f2f0e8"), true)
	var head := p + Vector2(s * 40.0, -8.0 if graze else -70.0)
	canvas.draw_line(p + Vector2(s * 28.0, -44.0), head, coat, 7.0)
	canvas.draw_rect(Rect2(head + Vector2(-6.0, -8.0), Vector2(14.0, 12.0)), coat, true)
	canvas.draw_rect(Rect2(head + Vector2(s * 8.0 - 3.0, -2.0), Vector2(6.0, 5.0)), coat.darkened(0.3), true)
	canvas.draw_rect(Rect2(head + Vector2(-s * 6.0 - 3.0, -14.0), Vector2(6.0, 6.0)), coat.darkened(0.15), true)
	canvas.draw_rect(Rect2(head + Vector2(s * 2.0 - 1.0, -5.0), Vector2(2.0, 2.0)), Color("1b1d1f"), true)
	if sd % 3 == 0:
		var a := head + Vector2(0.0, -8.0)
		canvas.draw_line(a, a + Vector2(-8.0, -16.0), Color("d9c9a0"), 2.0)
		canvas.draw_line(a, a + Vector2(8.0, -16.0), Color("d9c9a0"), 2.0)
		canvas.draw_line(a + Vector2(-5.0, -10.0), a + Vector2(-12.0, -12.0), Color("d9c9a0"), 1.0)
		canvas.draw_line(a + Vector2(5.0, -10.0), a + Vector2(12.0, -12.0), Color("d9c9a0"), 1.0)

## Round hay bales in a row, twine wrapped, one end showing its spiral.
static func draw_hay(canvas: CanvasItem, base: Vector2, n: int) -> void:
	var p := base.round()
	var hay := Color("d9b55a")
	for i in range(n):
		var c := p + Vector2(float(i) * 58.0, 0.0)
		var r := Rect2(c + Vector2(-26.0, -48.0), Vector2(54.0, 46.0))
		canvas.draw_rect(Rect2(r.position + Vector2(5.0, 6.0), r.size), Color(0.0, 0.0, 0.0, 0.18), true)
		canvas.draw_rect(r, hay, true)
		canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, 6.0)), hay.lightened(0.18), true)
		canvas.draw_rect(Rect2(Vector2(r.position.x, r.end.y - 8.0), Vector2(r.size.x, 8.0)), hay.darkened(0.18), true)
		for k in range(1, 4):
			canvas.draw_line(Vector2(r.position.x + float(k) * 13.5, r.position.y), Vector2(r.position.x + float(k) * 13.5, r.end.y), hay.darkened(0.28), 1.0)
		var face := Vector2(r.position.x + 4.0, r.get_center().y)
		_ellipse(canvas, face, 8.0, 23.0, hay.darkened(0.08), 16)
		canvas.draw_arc(face, 5.0, 0.0, TAU * 0.8, 10, hay.darkened(0.3), 1.0)
	if n >= 3:
		var c2 := p + Vector2(29.0, -42.0)
		var r2 := Rect2(c2 + Vector2(-26.0, -48.0), Vector2(54.0, 46.0))
		canvas.draw_rect(r2, hay.lightened(0.05), true)
		canvas.draw_rect(Rect2(r2.position, Vector2(r2.size.x, 6.0)), hay.lightened(0.22), true)
		for k in range(1, 4):
			canvas.draw_line(Vector2(r2.position.x + float(k) * 13.5, r2.position.y), Vector2(r2.position.x + float(k) * 13.5, r2.end.y), hay.darkened(0.25), 1.0)

## A farm tractor side on: big rear wheel, small front wheel, cab, hood
## and exhaust stack.
static func draw_tractor(canvas: CanvasItem, base: Vector2, col: Color, flip: bool) -> void:
	var p := base.round()
	var s := -1.0 if flip else 1.0
	canvas.draw_rect(Rect2(p + Vector2(-56.0, -3.0), Vector2(112.0, 6.0)), SHADOW, true)
	var hood := PackedVector2Array([p + Vector2(s * -4.0, -50.0), p + Vector2(s * 50.0, -44.0), p + Vector2(s * 52.0, -20.0), p + Vector2(s * -4.0, -20.0)])
	canvas.draw_colored_polygon(hood, col)
	canvas.draw_rect(Rect2(p + Vector2(minf(s * 4.0, s * 46.0), -46.0), Vector2(42.0, 3.0)), col.lightened(0.25), true)
	var grill_x := p.x + s * 48.0 - (0.0 if s > 0.0 else 4.0)
	canvas.draw_rect(Rect2(Vector2(grill_x, p.y - 42.0), Vector2(4.0, 20.0)), Color("3a3f44"), true)
	canvas.draw_rect(Rect2(p + Vector2(s * 22.0 - 2.0, -72.0), Vector2(4.0, 24.0)), Color("3a3f44"), true)
	var cab := Rect2(p + Vector2(-46.0 if s > 0.0 else 2.0, -92.0), Vector2(44.0, 50.0))
	canvas.draw_rect(cab, col.darkened(0.2), true)
	canvas.draw_rect(Rect2(cab.position + Vector2(4.0, 4.0), Vector2(36.0, 28.0)), Color("9fc7d9"), true)
	canvas.draw_rect(Rect2(cab.position + Vector2(4.0, 4.0), Vector2(12.0, 28.0)), Color(1.0, 1.0, 1.0, 0.25), true)
	canvas.draw_rect(Rect2(cab.position + Vector2(-2.0, -4.0), Vector2(48.0, 6.0)), Color("2b2f33"), true)
	var rear := p + Vector2(-s * 24.0, -24.0)
	canvas.draw_circle(rear, 24.0, Color("1b1d1f"))
	canvas.draw_circle(rear, 13.0, Color("e0b12a"))
	canvas.draw_circle(rear, 4.0, Color("5a5040"))
	for k in range(8):
		var a := float(k) / 8.0 * TAU
		canvas.draw_line(rear + Vector2(cos(a), sin(a)) * 18.0, rear + Vector2(cos(a), sin(a)) * 24.0, Color("33373b"), 2.0)
	var front := p + Vector2(s * 38.0, -13.0)
	canvas.draw_circle(front, 13.0, Color("1b1d1f"))
	canvas.draw_circle(front, 7.0, Color("e0b12a"))

## A combine harvester working a field row back and forth, reel turning,
## chaff blowing out behind it. span = how far it drives along the row.
static func draw_combine(canvas: CanvasItem, base: Vector2, span: float, t: float) -> void:
	var cyc := fmod(t * 18.0, span * 2.0)
	var right := cyc < span
	var x := cyc if right else span * 2.0 - cyc
	var p := (base + Vector2(x, 0.0)).round()
	var s := 1.0 if right else -1.0
	var green := Color("3d7a3a")
	canvas.draw_rect(Rect2(p + Vector2(-80.0, -4.0), Vector2(160.0, 8.0)), SHADOW, true)
	# Chaff behind.
	for k in range(6):
		var f := fmod(t * 0.8 + float(k) / 6.0, 1.0)
		canvas.draw_circle(p + Vector2(-s * (70.0 + f * 60.0), -30.0 - f * 20.0), 6.0 + f * 12.0, Color(0.86, 0.78, 0.5, 0.4 * (1.0 - f)))
	var body := Rect2(p + Vector2(-60.0, -84.0), Vector2(110.0, 62.0))
	if not right:
		body.position.x = p.x - 50.0
	canvas.draw_rect(body, green, true)
	canvas.draw_rect(Rect2(body.position, Vector2(body.size.x, 5.0)), green.lightened(0.25), true)
	var tank := Rect2(Vector2(body.get_center().x - s * 22.0 - 24.0, body.position.y - 26.0), Vector2(48.0, 26.0))
	canvas.draw_rect(tank, green.darkened(0.15), true)
	canvas.draw_rect(Rect2(tank.position, Vector2(tank.size.x, 3.0)), green.lightened(0.15), true)
	canvas.draw_line(tank.get_center() + Vector2(0.0, -10.0), tank.get_center() + Vector2(-s * 60.0, -26.0), Color("2f5a2a"), 5.0)
	var cab := Rect2(Vector2(body.get_center().x + s * 30.0 - 18.0, body.position.y - 34.0), Vector2(36.0, 36.0))
	canvas.draw_rect(cab, Color("9fc7d9"), true)
	canvas.draw_rect(cab, green.darkened(0.3), false, 2.0)
	canvas.draw_rect(Rect2(cab.position + Vector2(-2.0, -4.0), Vector2(40.0, 5.0)), Color("e8e4d8"), true)
	canvas.draw_rect(Rect2(Vector2(body.position.x + 8.0, body.position.y + 18.0), Vector2(body.size.x - 16.0, 4.0)), Color("e0b12a"), true)
	# Header and reel out front.
	var hx := body.end.x if right else body.position.x - 24.0
	var header := Rect2(Vector2(hx, p.y - 34.0), Vector2(24.0, 28.0))
	canvas.draw_rect(header, Color("c9a23a"), true)
	var reel := Vector2(hx + 12.0 + s * 8.0, p.y - 40.0)
	canvas.draw_arc(reel, 16.0, 0.0, TAU, 16, Color("c8402e"), 2.0)
	for k in range(5):
		var a := t * 3.0 * s + float(k) / 5.0 * TAU
		canvas.draw_line(reel, reel + Vector2(cos(a), sin(a)) * 16.0, Color("c8402e"), 2.0)
	canvas.draw_circle(Vector2(body.get_center().x - s * 26.0, p.y - 18.0), 18.0, Color("1b1d1f"))
	canvas.draw_circle(Vector2(body.get_center().x - s * 26.0, p.y - 18.0), 8.0, Color("e0b12a"))
	canvas.draw_circle(Vector2(body.get_center().x + s * 34.0, p.y - 12.0), 12.0, Color("1b1d1f"))
	canvas.draw_circle(Vector2(body.get_center().x + s * 34.0, p.y - 12.0), 5.0, Color("e0b12a"))

## Post-and-rail ranch fence running east from base for len px.
static func draw_rail_fence(canvas: CanvasItem, base: Vector2, l: float) -> void:
	var p := base.round()
	for ry: float in [-30.0, -16.0]:
		canvas.draw_rect(Rect2(Vector2(p.x, p.y + ry), Vector2(l, 4.0)), WOOD, true)
		canvas.draw_rect(Rect2(Vector2(p.x, p.y + ry), Vector2(l, 1.0)), WOOD.lightened(0.2), true)
	var x := p.x
	while x <= p.x + l + 0.5:
		canvas.draw_rect(Rect2(Vector2(x - 3.0, p.y - 38.0), Vector2(6.0, 38.0)), WOOD_DARK, true)
		canvas.draw_rect(Rect2(Vector2(x - 3.0, p.y - 38.0), Vector2(2.0, 38.0)), WOOD, true)
		x += 40.0

## The same fence running up the screen from base for v_len px.
static func draw_rail_fence_v(canvas: CanvasItem, base: Vector2, vl: float) -> void:
	var p := base.round()
	for rx: float in [-1.0, 1.0]:
		canvas.draw_rect(Rect2(Vector2(p.x + rx - 1.0, p.y - vl - 30.0), Vector2(3.0, vl + 14.0)), WOOD, true)
	var y := p.y
	while y >= p.y - vl - 0.5:
		canvas.draw_rect(Rect2(Vector2(p.x - 3.0, y - 38.0), Vector2(6.0, 38.0)), WOOD_DARK, true)
		canvas.draw_rect(Rect2(Vector2(p.x - 3.0, y - 38.0), Vector2(2.0, 38.0)), WOOD, true)
		y -= 40.0

# ---------------------------------------------------------------------------
# River Valley
# ---------------------------------------------------------------------------

## Where the three penstocks of a powerhouse run: {"house": the valve house at
## the foot of the dam, "lines": one path a pipe, "flat": whether they leave the
## house sideways}. They keep to straight runs and square bends and are nested,
## the longest outside, so that they never cross or touch.
static func penstocks(p: Vector2, w: float, intake: Vector2) -> Dictionary:
	var top := p.y - 150.0
	var into: Array = []
	for k in range(3):
		into.append(roundf(p.x - w * 0.5 + w * 0.3 + float(k) * w * 0.2))
	var lines: Array = []
	var from := intake.round()
	# Not enough height above the hall's roof crane to come down first.
	var flat := top - 24.0 - from.y < 90.0
	var house := Rect2(from + Vector2(-12.0, -16.0), Vector2(36.0, 56.0)) if flat else Rect2(from + Vector2(-32.0, -4.0), Vector2(64.0, 28.0))
	var foot := top - 4.0
	if flat:
		for k in range(3):
			var y := from.y + 24.0 - float(k) * PIPE_GAP
			lines.append(PackedVector2Array([Vector2(house.end.x - 2.0, y), Vector2(into[k], y), Vector2(into[k], foot)]))
	else:
		# One straight down, one with a jog, one out of the side of the house.
		lines.append(PackedVector2Array([Vector2(into[0], house.end.y - 2.0), Vector2(into[0], foot)]))
		var sx := house.end.x - PIPE_R
		var jog := house.end.y + 26.0
		lines.append(PackedVector2Array([Vector2(sx, house.end.y - 2.0), Vector2(sx, jog), Vector2(into[1], jog), Vector2(into[1], foot)]))
		var side := house.position.y + 17.0
		lines.append(PackedVector2Array([Vector2(house.end.x - 2.0, side), Vector2(into[2], side), Vector2(into[2], foot)]))
	return {"house": house, "lines": lines, "flat": flat}

static func _penstock_shadow(canvas: CanvasItem, line: PackedVector2Array) -> void:
	for i in range(line.size() - 1):
		var run := Rect2(line[i].min(line[i + 1]), (line[i + 1] - line[i]).abs()).grow(PIPE_R)
		canvas.draw_rect(Rect2(run.position + Vector2(4.0, 6.0), run.size), Color(0.0, 0.0, 0.0, 0.16), true)

## One steel pipe along line: lit from the upper left, flanged where its
## lengths are bolted together, held by a concrete block at every bend.
static func _penstock(canvas: CanvasItem, line: PackedVector2Array, t: float) -> void:
	# Bands across the pipe from its lit side: [offset, width, colour].
	var bands: Array = [[-6.0, 12.0, Color("2b343a")], [-4.0, 2.0, Color("93a1ac")], [-2.0, 2.0, Color("738390")], [0.0, 2.0, Color("5a6873")], [2.0, 2.0, Color("48545e")]]
	for i in range(line.size() - 1):
		var a := line[i].min(line[i + 1])
		var b := line[i].max(line[i + 1])
		var across := b.x > a.x
		var length := (b.x - a.x) if across else (b.y - a.y)
		for band: Array in bands:
			canvas.draw_rect(Rect2(a + Vector2(0.0, band[0]), Vector2(length, band[1])) if across else Rect2(a + Vector2(band[0], 0.0), Vector2(band[1], length)), band[2], true)
		var at := 24.0
		while at < length - 14.0:
			if across:
				canvas.draw_rect(Rect2(a + Vector2(at - 2.0, -7.0), Vector2(5.0, 14.0)), Color("2b343a"), true)
				canvas.draw_rect(Rect2(a + Vector2(at - 1.0, -6.0), Vector2(3.0, 5.0)), Color("a9b6bf"), true)
				canvas.draw_rect(Rect2(a + Vector2(at - 1.0, -1.0), Vector2(3.0, 7.0)), Color("66747f"), true)
			else:
				canvas.draw_rect(Rect2(a + Vector2(-7.0, at - 2.0), Vector2(14.0, 5.0)), Color("2b343a"), true)
				canvas.draw_rect(Rect2(a + Vector2(-6.0, at - 1.0), Vector2(5.0, 3.0)), Color("a9b6bf"), true)
				canvas.draw_rect(Rect2(a + Vector2(-1.0, at - 1.0), Vector2(7.0, 3.0)), Color("66747f"), true)
			at += 34.0
		# A glint runs along with the water inside.
		var g := fmod(t * 46.0, length + 120.0) - 10.0
		if g > 0.0 and g < length - 8.0:
			var head := line[i].move_toward(line[i + 1], g)
			canvas.draw_rect(Rect2(head + (Vector2(0.0, -4.0) if across else Vector2(-4.0, 0.0)), Vector2(8.0, 2.0) if across else Vector2(2.0, 8.0)), Color(0.90, 0.96, 0.98, 0.8), true)
	for i in range(1, line.size() - 1):
		var block := Rect2(line[i] - Vector2(9.0, 9.0), Vector2(18.0, 20.0))
		canvas.draw_rect(block.grow(1.0), Color("6b675d"), true)
		canvas.draw_rect(block, Color("b9b4a6"), true)
		canvas.draw_rect(Rect2(block.position, Vector2(block.size.x, 8.0)), Color("d2cdbf"), true)
		canvas.draw_rect(Rect2(Vector2(block.position.x, block.end.y - 3.0), Vector2(block.size.x, 3.0)), Color("98938a"), true)

## The concrete valve house at the foot of the dam, where the pipes start.
static func _valve_house(canvas: CanvasItem, r: Rect2, flat: bool) -> void:
	var roof := 18.0 if flat else 10.0
	canvas.draw_rect(Rect2(r.position + Vector2(4.0, 6.0), r.size), Color(0.0, 0.0, 0.0, 0.18), true)
	canvas.draw_rect(r.grow(1.0), Color("6b675d"), true)
	canvas.draw_rect(r, Color("b9b4a6"), true)
	canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, roof)), Color("d8d3c6"), true)
	canvas.draw_rect(Rect2(r.position + Vector2(0.0, roof), Vector2(r.size.x, 2.0)), Color("8d887c"), true)
	canvas.draw_rect(Rect2(Vector2(r.position.x, r.end.y - 3.0), Vector2(r.size.x, 3.0)), Color("98938a"), true)
	# A hatch on the roof with its hand wheel.
	var hatch := r.position + Vector2(roundf(r.size.x * 0.5), roundf(roof * 0.5))
	canvas.draw_rect(Rect2(hatch + Vector2(-7.0, -3.0), Vector2(14.0, 6.0)), Color("a9a49a"), true)
	canvas.draw_rect(Rect2(hatch + Vector2(-3.0, -2.0), Vector2(6.0, 4.0)), Color("c8402e"), true)
	if flat:
		var door := Rect2(Vector2(r.position.x + 7.0, r.end.y - 25.0), Vector2(13.0, 22.0))
		canvas.draw_rect(door.grow(1.0), Color("7a766b"), true)
		canvas.draw_rect(door, Color("1d4f86"), true)
		canvas.draw_rect(Rect2(door.position + Vector2(9.0, 11.0), Vector2(2.0, 2.0)), Color("e0b12a"), true)

## A hydro powerhouse below the dam: three penstocks come down from the
## valve house at the dam to the ribbed concrete hall with tall windows, its name
## band and the roof crane rail.
static func draw_powerhouse(canvas: CanvasItem, base: Vector2, w: float, intake: Vector2, title: String, t: float, font: Font) -> void:
	var p := base.round()
	var x0 := roundf(p.x - w * 0.5)
	var x1 := x0 + w
	var wall_h := 150.0
	var top := p.y - wall_h
	# Penstocks first, so the hall stands in front of where they go in.
	var pipes := penstocks(p, w, intake)
	for line: PackedVector2Array in pipes["lines"]:
		_penstock_shadow(canvas, line)
	for k in range((pipes["lines"] as Array).size()):
		_penstock(canvas, pipes["lines"][k], t + float(k) * 1.7)
	_valve_house(canvas, pipes["house"], bool(pipes["flat"]))
	# Hall.
	canvas.draw_rect(Rect2(Vector2(x0, top), Vector2(w, wall_h)), Color("c9c4b6"), true)
	var rx := x0 + 20.0
	while rx < x1 - 10.0:
		canvas.draw_rect(Rect2(Vector2(rx, top + 4.0), Vector2(4.0, wall_h - 10.0)), Color("b3ad9f"), true)
		canvas.draw_rect(Rect2(Vector2(rx, top + 4.0), Vector2(1.0, wall_h - 10.0)), Color("d8d3c6"), true)
		rx += 40.0
	BuildingParts.wall_wash(canvas, Rect2(Vector2(x0, top), Vector2(w, wall_h)), 0.08, 0.18)
	BuildingParts.grime(canvas, x0, x1, top + 2.0, 46.0, int(p.x))
	BuildingParts.eave_shadow(canvas, x0, x1, top + 2.0, 8.0)
	canvas.draw_rect(Rect2(Vector2(x0 - 6.0, top - 12.0), Vector2(w + 12.0, 14.0)), Color("8d887c"), true)
	canvas.draw_rect(Rect2(Vector2(x0 - 6.0, top - 12.0), Vector2(w + 12.0, 3.0)), Color("a9a49a"), true)
	canvas.draw_rect(Rect2(Vector2(x0 + 30.0, top - 24.0), Vector2(w - 60.0, 6.0)), Color("e0b12a"), true)
	for cx: float in [x0 + 30.0, x1 - 36.0]:
		canvas.draw_rect(Rect2(Vector2(cx, top - 24.0), Vector2(6.0, 12.0)), Color("b08a1a"), true)
	for k in range(4):
		var wx := x0 + 34.0 + float(k) * (w - 68.0) / 3.0 - 18.0
		var win := Rect2(Vector2(wx, top + 34.0), Vector2(36.0, 66.0))
		canvas.draw_rect(win.grow(3.0), Color("8d887c"), true)
		BuildingParts.pane(canvas, win, 0.15 * float(k % 2), Color("9cc0cf"), Color("23404e"))
		for g in range(1, 4):
			canvas.draw_rect(Rect2(Vector2(win.position.x, win.position.y + float(g) * 16.5), Vector2(win.size.x, 2.0)), Color("8d887c"), true)
		canvas.draw_rect(Rect2(Vector2(win.get_center().x - 1.0, win.position.y), Vector2(2.0, win.size.y)), Color("8d887c"), true)
		canvas.draw_rect(Rect2(Vector2(win.position.x - 5.0, win.end.y + 3.0), Vector2(win.size.x + 10.0, 3.0)), Color("e2ddd0"), true)
		canvas.draw_rect(Rect2(Vector2(win.position.x - 5.0, win.end.y + 6.0), Vector2(win.size.x + 10.0, 1.0)), Color(0.0, 0.0, 0.0, 0.2), true)
	var band := Rect2(Vector2(x0 + 20.0, top + 8.0), Vector2(w - 40.0, 18.0))
	canvas.draw_rect(band, Color("1d4f86"), true)
	canvas.draw_string(font, band.position + Vector2(0.0, 14.0), title, HORIZONTAL_ALIGNMENT_CENTER, band.size.x, 12, Color("ffffff"))
	var door := Rect2(Vector2(x1 - 84.0, p.y - 58.0), Vector2(64.0, 56.0))
	canvas.draw_rect(door, Color("8a9096"), true)
	var ly := door.position.y + 4.0
	while ly < door.end.y:
		canvas.draw_rect(Rect2(Vector2(door.position.x, ly), Vector2(door.size.x, 1.0)), Color("6a7278"), true)
		ly += 5.0
	canvas.draw_rect(Rect2(Vector2(x0 + 26.0, p.y - 46.0), Vector2(24.0, 44.0)), Color("5a6066"), true)
	canvas.draw_rect(Rect2(Vector2(x0 + 22.0, p.y - 52.0), Vector2(32.0, 4.0)), Color("8d887c"), true)
	BuildingParts.eave_shadow(canvas, x0 + 22.0, x0 + 54.0, p.y - 48.0, 6.0)
	BuildingParts.eave_shadow(canvas, door.position.x, door.end.x, door.position.y, 8.0)
	canvas.draw_rect(Rect2(Vector2(x0 + 62.0, p.y - 40.0), Vector2(18.0, 24.0)), Color("e0b12a"), true)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(x0 + 71.0, p.y - 37.0), Vector2(x0 + 78.0, p.y - 25.0), Vector2(x0 + 64.0, p.y - 25.0)]), Color("2b2f33"))
	canvas.draw_rect(Rect2(Vector2(x0 + 63.0, p.y - 22.0), Vector2(16.0, 3.0)), Color("2b2f33"), true)
	for dpx: float in [x0 + 6.0, x1 - 5.0]:
		BuildingParts.downpipe(canvas, dpx, top + 2.0, p.y - 6.0)
	canvas.draw_rect(Rect2(Vector2(x1 - 10.0, top), Vector2(10.0, wall_h)), Color(0.0, 0.0, 0.0, 0.1), true)
	canvas.draw_rect(Rect2(Vector2(x0 - 4.0, p.y - 6.0), Vector2(w + 8.0, 6.0)), Color("8d887c"), true)
	canvas.draw_rect(Rect2(Vector2(x0 - 4.0, p.y - 6.0), Vector2(w + 8.0, 1.0)), Color("aaa598"), true)
	for bx2: float in [door.position.x - 8.0, door.end.x + 6.0]:
		BuildingParts.bollard(canvas, bx2, p.y, 16.0)
	BuildingParts.contact_shadow(canvas, x0 - 4.0, x1 + 4.0, p.y, 10.0)

## The highway bridge over the river: the road and its shoulders carry on
## across (baked), with the deck's shadow on the water and a concrete
## parapet and lamp-free guardrail along each side.
static func draw_bridge(canvas: CanvasItem, r: Rect2) -> void:
	for side in range(2):
		var x := r.position.x if side == 0 else r.end.x
		var s := -1.0 if side == 0 else 1.0
		canvas.draw_rect(Rect2(Vector2(x + (s * 2.0 if s > 0.0 else -16.0), r.position.y + 6.0), Vector2(14.0, r.size.y - 12.0)), Color(0.02, 0.06, 0.1, 0.28), true)
		var wall := Rect2(Vector2(x - (8.0 if s < 0.0 else 0.0), r.position.y), Vector2(8.0, r.size.y))
		canvas.draw_rect(wall, Color("b8b4a8"), true)
		canvas.draw_rect(Rect2(wall.position, Vector2(3.0, wall.size.y)), Color("d4d0c4"), true)
		canvas.draw_rect(Rect2(Vector2(wall.end.x - 2.0, wall.position.y), Vector2(2.0, wall.size.y)), Color("8d887c"), true)
		var y := r.position.y + 10.0
		while y < r.end.y - 4.0:
			canvas.draw_rect(Rect2(Vector2(wall.position.x, y), Vector2(8.0, 2.0)), Color("9d998e"), true)
			y += 26.0
	# Abutments where the deck meets each bank.
	for ey: float in [r.position.y, r.end.y - 6.0]:
		canvas.draw_rect(Rect2(Vector2(r.position.x - 12.0, ey), Vector2(r.size.x + 24.0, 6.0)), Color("a9a49a"), true)

## A concrete dam across the river: the crest walkway with its railings and
## the spillway gates letting white water down the face, with the spray above
## the churning water below (region_water.gdshader). r is the crest (narrow,
## spanning the river). The water falls to the left along the whole crest, or,
## when spill names a river that starts on the right, only into that river.
static func draw_dam(canvas: CanvasItem, r: Rect2, t: float, spill: Rect2 = Rect2()) -> void:
	var to_right := spill.size.y > 0.0
	var s := 1.0 if to_right else -1.0
	var y0 := maxf(r.position.y, spill.position.y - 8.0) if to_right else r.position.y
	var y1 := minf(r.end.y, spill.end.y + 8.0) if to_right else r.end.y
	var face := Rect2(Vector2(r.end.x if to_right else r.position.x - 26.0, y0), Vector2(26.0, y1 - y0))
	canvas.draw_rect(face, Color("8f8b80"), true)
	canvas.draw_rect(Rect2(Vector2(face.position.x if to_right else face.end.x - 4.0, y0), Vector2(4.0, face.size.y)), Color("6f6b62"), true)
	var gates := 4
	var step := floorf(t * WaterArt.FPS) / WaterArt.FPS
	for k in range(gates):
		var gy := roundf(y0 + 10.0 + float(k) * (face.size.y - 20.0) / float(gates))
		var gh := roundf((face.size.y - 20.0) / float(gates)) - 6.0
		var sheet := Rect2(Vector2(face.position.x, gy), Vector2(face.size.x, gh))
		canvas.draw_rect(sheet, Color("a9d3e2"), true)
		# Threads of water racing down the sheet, whitest where they land.
		for row in range(int(gh / 2.0)):
			var h := _hash(row, k, 73)
			var x := fmod(step * (58.0 + float(h % 30)) + float(h % 52), 52.0) - 26.0
			var from := clampf(x, 0.0, 26.0)
			var to := clampf(x + 16.0 + float(h % 12), 0.0, 26.0)
			if to > from:
				var at := sheet.position.x + (from if to_right else 26.0 - to)
				canvas.draw_rect(Rect2(Vector2(roundf(at), gy + float(row) * 2.0), Vector2(roundf(to - from), 2.0)), Color("f4fbfd") if h % 3 > 0 else Color("d8eef6"), true)
		canvas.draw_rect(Rect2(Vector2(sheet.position.x if to_right else sheet.end.x - 3.0, gy), Vector2(3.0, gh)), Color("6fa9bf"), true)
		# Spray drifting off the foot of the fall.
		for j in range(3):
			var f := fmod(t * 0.45 + float(j) / 3.0 + float(k) * 0.21, 1.0)
			var foot := face.end.x if to_right else face.position.x
			var c := Vector2(foot + s * (2.0 + f * 26.0), sheet.get_center().y + sin(float(j) * 2.1 + float(k)) * gh * 0.4 - f * 8.0)
			_ellipse(canvas, c, 6.0 + f * 9.0, 4.0 + f * 5.0, Color(0.96, 0.99, 1.0, 0.34 * (1.0 - f)))
	canvas.draw_rect(r, Color("c9c4b6"), true)
	canvas.draw_rect(Rect2(r.position, Vector2(4.0, r.size.y)), Color("8d887c"), true)
	canvas.draw_rect(Rect2(Vector2(r.end.x - 4.0, r.position.y), Vector2(4.0, r.size.y)), Color("a9a49a"), true)
	var jy := r.position.y + 12.0
	while jy < r.end.y:
		canvas.draw_rect(Rect2(Vector2(r.position.x, jy), Vector2(r.size.x, 1.0)), Color("b3ad9f"), true)
		jy += 18.0
	for rx: float in [r.position.x + 6.0, r.end.x - 8.0]:
		canvas.draw_rect(Rect2(Vector2(rx, r.position.y - 10.0), Vector2(2.0, r.size.y + 10.0)), Color("e0b12a"), true)
		var py := r.position.y - 10.0
		while py < r.end.y:
			canvas.draw_rect(Rect2(Vector2(rx, py), Vector2(2.0, 10.0)), Color("b08a1a"), true)
			py += 24.0
	var hoist := Rect2(Vector2(r.position.x + 8.0, r.position.y + r.size.y * 0.42 - 26.0), Vector2(r.size.x - 16.0, 30.0))
	canvas.draw_rect(hoist, Color("e8e4d8"), true)
	canvas.draw_rect(Rect2(hoist.position + Vector2(-2.0, -4.0), Vector2(hoist.size.x + 4.0, 5.0)), Color("1d4f86"), true)
	canvas.draw_rect(Rect2(hoist.position + Vector2(6.0, 10.0), Vector2(10.0, 10.0)), Color("33505e"), true)

## A log cabin: stacked logs with round ends at the corners, a gabled roof
## (snow-covered in the north), a stone chimney with smoke, warm windows, a
## porch bench and a woodpile.
static func draw_cabin(canvas: CanvasItem, base: Vector2, w: float, snowy: bool, woodpile: bool, t: float, sd: int) -> void:
	var p := base.round()
	var x0 := roundf(p.x - w * 0.5)
	var wall_h := 82.0
	var top := p.y - wall_h
	var log_col := Color("8a5a34")
	# Roof (front slope seen from above), chimney.
	var roof_col := Color("f2f6f8") if snowy else Color("3f5a3a")
	var roof := PackedVector2Array([Vector2(x0 - 14.0, top + 4.0), Vector2(x0 + w + 14.0, top + 4.0), Vector2(x0 + w - 4.0, top - 58.0), Vector2(x0 + 4.0, top - 58.0)])
	canvas.draw_colored_polygon(roof, roof_col)
	for k in range(1, 5):
		var yy := top + 4.0 - 62.0 * float(k) / 5.0
		canvas.draw_line(Vector2(x0 - 12.0, yy), Vector2(x0 + w + 12.0, yy), roof_col.darkened(0.12), 1.0)
	if snowy:
		canvas.draw_rect(Rect2(Vector2(x0 - 14.0, top + 2.0), Vector2(w + 28.0, 6.0)), Color("ffffff"), true)
		for k in range(6):
			canvas.draw_rect(Rect2(Vector2(x0 + 6.0 + float(k) * (w - 12.0) / 5.0, top + 8.0), Vector2(3.0, 4.0 + float(k % 3) * 3.0)), Color("d8eef6"), true)
	var ch := Rect2(Vector2(x0 + w - 48.0, top - 82.0), Vector2(26.0, 70.0))
	canvas.draw_rect(ch, Color("8a8478"), true)
	for k in range(5):
		canvas.draw_rect(Rect2(Vector2(ch.position.x + float(k % 2) * 8.0, ch.position.y + 6.0 + float(k) * 12.0), Vector2(14.0, 2.0)), Color("6b665c"), true)
	if snowy:
		canvas.draw_rect(Rect2(ch.position + Vector2(-2.0, -4.0), Vector2(30.0, 6.0)), Color("ffffff"), true)
	_smoke(canvas, ch.position + Vector2(13.0, -6.0), t, sd, 1.2)
	# Log walls.
	var y := top
	while y < p.y - 2.0:
		canvas.draw_rect(Rect2(Vector2(x0, y), Vector2(w, 10.0)), log_col, true)
		canvas.draw_rect(Rect2(Vector2(x0, y), Vector2(w, 2.0)), log_col.lightened(0.2), true)
		canvas.draw_rect(Rect2(Vector2(x0, y + 8.0), Vector2(w, 2.0)), log_col.darkened(0.3), true)
		for ex: float in [x0 - 6.0, x0 + w - 4.0]:
			canvas.draw_circle(Vector2(ex + 5.0, y + 5.0), 6.0, Color("c9a06a"))
			canvas.draw_arc(Vector2(ex + 5.0, y + 5.0), 3.0, 0.0, TAU, 8, Color("8a6a40"), 1.0)
		y += 10.0
	BuildingParts.wall_wash(canvas, Rect2(Vector2(x0, top), Vector2(w, wall_h)), 0.05, 0.18)
	BuildingParts.eave_shadow(canvas, x0, x0 + w, top, 10.0)
	var door := Rect2(Vector2(p.x - 16.0, p.y - 56.0), Vector2(32.0, 54.0))
	canvas.draw_rect(door, Color("5e3a20"), true)
	var plank := door.position.x + 8.0
	while plank < door.end.x - 2.0:
		canvas.draw_rect(Rect2(Vector2(plank, door.position.y + 2.0), Vector2(1.0, door.size.y - 4.0)), Color("4a2c16"), true)
		plank += 8.0
	canvas.draw_line(door.position + Vector2(3.0, 10.0), door.position + Vector2(29.0, 44.0), Color("4a2c16"), 3.0)
	canvas.draw_rect(Rect2(door.position + Vector2(0.0, 8.0), Vector2(32.0, 4.0)), Color("4a2c16"), true)
	canvas.draw_rect(Rect2(door.position + Vector2(0.0, 42.0), Vector2(32.0, 4.0)), Color("4a2c16"), true)
	canvas.draw_rect(door, Color("3e2614"), false, 2.0)
	# A lantern on a hook beside the door, glowing a little.
	var lan := Vector2(door.end.x + 8.0, door.position.y + 12.0)
	var glow := BuildingParts.lamp_glow(t, float(sd))
	canvas.draw_circle(lan + Vector2(0.0, 6.0), 16.0, Color(1.0, 0.8, 0.45, 0.10 * glow))
	canvas.draw_line(lan + Vector2(-4.0, -4.0), lan + Vector2(0.0, -4.0), Color("2b2f33"), 2.0)
	canvas.draw_rect(Rect2(lan + Vector2(-3.0, -2.0), Vector2(6.0, 2.0)), Color("2b2f33"), true)
	canvas.draw_rect(Rect2(lan + Vector2(-3.0, 0.0), Vector2(6.0, 9.0)), Color(1.0, 0.82, 0.48, 0.65 + 0.3 * glow), true)
	canvas.draw_rect(Rect2(lan + Vector2(-3.0, 9.0), Vector2(6.0, 2.0)), Color("2b2f33"), true)
	canvas.draw_circle(Vector2(door.end.x - 7.0, door.get_center().y), 2.0, Color("e0c060"))
	for wx: float in [x0 + 22.0, x0 + w - 58.0]:
		var win := Rect2(Vector2(wx, top + 18.0), Vector2(34.0, 28.0))
		canvas.draw_rect(win.grow(3.0), Color("5e3a20"), true)
		canvas.draw_rect(win, Color("ffd27a"), true)
		canvas.draw_rect(Rect2(win.position, Vector2(win.size.x, 8.0)), Color("ffe6a8"), true)
		canvas.draw_line(Vector2(win.get_center().x, win.position.y), Vector2(win.get_center().x, win.end.y), Color("5e3a20"), 2.0)
		canvas.draw_line(Vector2(win.position.x, win.get_center().y), Vector2(win.end.x, win.get_center().y), Color("5e3a20"), 2.0)
		canvas.draw_rect(Rect2(Vector2(win.position.x - 5.0, win.end.y + 3.0), Vector2(win.size.x + 10.0, 4.0)), Color("6e4a30"), true)
		canvas.draw_rect(Rect2(Vector2(win.position.x - 5.0, win.end.y + 7.0), Vector2(win.size.x + 10.0, 2.0)), Color(0.0, 0.0, 0.0, 0.25), true)
		canvas.draw_circle(win.get_center() + Vector2(0.0, 22.0), 24.0, Color(1.0, 0.82, 0.48, 0.05))
	canvas.draw_rect(Rect2(Vector2(x0 + 22.0, p.y - 22.0), Vector2(36.0, 5.0)), Color("6e4a30"), true)
	for lx: float in [x0 + 24.0, x0 + 52.0]:
		canvas.draw_rect(Rect2(Vector2(lx, p.y - 17.0), Vector2(3.0, 14.0)), Color("4e3420"), true)
	canvas.draw_rect(Rect2(Vector2(x0 - 8.0, p.y - 4.0), Vector2(w + 16.0, 4.0)), Color("6b665c"), true)
	BuildingParts.contact_shadow(canvas, x0 - 8.0, x0 + w + 8.0, p.y, 9.0)
	if woodpile:
		var wp := Vector2(x0 + w + 12.0, p.y)
		for row in range(3):
			for k in range(5 - row):
				var c := wp + Vector2(6.0 + float(k) * 12.0 + float(row) * 6.0, -6.0 - float(row) * 11.0)
				canvas.draw_circle(c, 6.0, Color("c9a06a"))
				canvas.draw_arc(c, 3.0, 0.0, TAU, 8, Color("8a6a40"), 1.0)
		if snowy:
			canvas.draw_rect(Rect2(wp + Vector2(10.0, -38.0), Vector2(40.0, 5.0)), Color("ffffff"), true)
		canvas.draw_line(wp + Vector2(64.0, -2.0), wp + Vector2(72.0, -26.0), Color("6e4a30"), 2.0)
		canvas.draw_colored_polygon(PackedVector2Array([wp + Vector2(68.0, -26.0), wp + Vector2(80.0, -28.0), wp + Vector2(78.0, -20.0)]), Color("8a9096"))

# ---------------------------------------------------------------------------
# Oil Fields
# ---------------------------------------------------------------------------

## A drilling rig: the substructure and drill floor, a lattice mast with the
## crown block and the travelling block riding up and down, the driller's
## doghouse, mud tanks and a rack of drill pipe.
static func draw_derrick(canvas: CanvasItem, base: Vector2, h: float, title: String, t: float, font: Font) -> void:
	var p := base.round()
	var steel := Color("c8402e")
	var floor_y := p.y - 56.0
	# Pipe rack on the left: drill pipe stacked three high on sleepers.
	for row in range(3):
		var y := p.y - 15.0 - float(row) * 8.0
		var x0 := p.x - 214.0 + float(row) * 4.0
		var l := 108.0 - float(row) * 8.0
		canvas.draw_rect(Rect2(Vector2(x0, y), Vector2(l, 7.0)), Color("7a8288") if row % 2 == 0 else Color("6a7278"), true)
		canvas.draw_rect(Rect2(Vector2(x0, y), Vector2(l, 2.0)), Color("a3aaae"), true)
		canvas.draw_circle(Vector2(x0 + l, y + 3.5), 3.5, Color("4a4f54"))
	for k in range(3):
		canvas.draw_rect(Rect2(p + Vector2(-210.0 + float(k) * 46.0, -8.0), Vector2(8.0, 8.0)), Color("5e4630"), true)
	# Mud tanks on the right.
	for k in range(2):
		var tank := Rect2(p + Vector2(98.0 + float(k) * 62.0, -38.0), Vector2(58.0, 36.0))
		canvas.draw_rect(tank, Color("6a7884"), true)
		canvas.draw_rect(Rect2(tank.position, Vector2(tank.size.x, 4.0)), Color("8a98a4"), true)
		canvas.draw_rect(Rect2(tank.position + Vector2(4.0, 12.0), Vector2(tank.size.x - 8.0, 2.0)), Color("4a5560"), true)
	canvas.draw_line(p + Vector2(98.0, -42.0), p + Vector2(216.0, -42.0), Color("e0b12a"), 1.0)
	# Substructure.
	var sub := Rect2(Vector2(p.x - 78.0, floor_y), Vector2(156.0, 56.0))
	canvas.draw_rect(sub, Color("3a3f44"), true)
	var bx := sub.position.x
	while bx < sub.end.x - 1.0:
		canvas.draw_line(Vector2(bx, sub.end.y), Vector2(bx + 26.0, sub.position.y + 6.0), Color("5a6066"), 2.0)
		canvas.draw_line(Vector2(bx + 26.0, sub.end.y), Vector2(bx, sub.position.y + 6.0), Color("5a6066"), 2.0)
		bx += 26.0
	canvas.draw_rect(Rect2(Vector2(sub.position.x - 6.0, floor_y - 6.0), Vector2(sub.size.x + 12.0, 8.0)), Color("6a7278"), true)
	canvas.draw_rect(Rect2(Vector2(sub.position.x - 6.0, floor_y - 6.0), Vector2(sub.size.x + 12.0, 2.0)), Color("e0b12a"), true)
	# Stairs up to the floor.
	for k in range(6):
		canvas.draw_rect(Rect2(Vector2(sub.end.x + 2.0 + float(k) * 6.0, floor_y + float(k) * 9.0), Vector2(8.0, 2.0)), Color("8a9096"), true)
	canvas.draw_line(Vector2(sub.end.x + 2.0, floor_y - 12.0), Vector2(sub.end.x + 38.0, p.y - 12.0), Color("e0b12a"), 1.0)
	# Mast.
	var top := Vector2(p.x, floor_y - h)
	var bl := Vector2(p.x - 50.0, floor_y)
	var br := Vector2(p.x + 50.0, floor_y)
	var tl := top + Vector2(-14.0, 0.0)
	var tr := top + Vector2(14.0, 0.0)
	canvas.draw_line(bl, tl, steel, 4.0)
	canvas.draw_line(br, tr, steel, 4.0)
	var n := 12
	for i in range(n):
		var f0 := float(i) / float(n)
		var f1 := float(i + 1) / float(n)
		var l0 := bl.lerp(tl, f0)
		var r0 := br.lerp(tr, f0)
		var l1 := bl.lerp(tl, f1)
		var r1 := br.lerp(tr, f1)
		canvas.draw_line(l1, r1, steel, 2.0)
		canvas.draw_line(l0, r1, steel.darkened(0.2), 1.0)
		canvas.draw_line(r0, l1, steel.darkened(0.2), 1.0)
	# Monkey board two thirds up.
	var mb := bl.lerp(tl, 0.68)
	canvas.draw_rect(Rect2(mb + Vector2(-8.0, -3.0), Vector2(32.0, 5.0)), Color("e0b12a"), true)
	# Crown block and drilling line to the travelling block.
	canvas.draw_rect(Rect2(top + Vector2(-22.0, -16.0), Vector2(44.0, 16.0)), Color("4a4f54"), true)
	canvas.draw_circle(top + Vector2(0.0, -24.0), 3.0, Color("ff3b2a") if fmod(t, 1.4) < 0.5 else Color("6a1a14"))
	var travel := 0.5 + 0.5 * sin(t * 0.35)
	var block_y := lerpf(top.y + 40.0, floor_y - 60.0, travel)
	for dx: float in [-6.0, -2.0, 2.0, 6.0]:
		canvas.draw_line(top + Vector2(dx, 0.0), Vector2(p.x + dx, block_y), Color("2b2f33"), 1.0)
	canvas.draw_rect(Rect2(Vector2(p.x - 10.0, block_y), Vector2(20.0, 26.0)), Color("e0b12a"), true)
	canvas.draw_rect(Rect2(Vector2(p.x - 3.0, block_y + 26.0), Vector2(6.0, floor_y - block_y - 26.0)), Color("6a7278"), true)
	# Doghouse on the floor.
	var dog := Rect2(Vector2(sub.position.x - 4.0, floor_y - 46.0), Vector2(54.0, 40.0))
	canvas.draw_rect(dog, Color("e8e4d8"), true)
	canvas.draw_rect(Rect2(dog.position, Vector2(dog.size.x, 5.0)), Color("c8402e"), true)
	canvas.draw_rect(Rect2(dog.position + Vector2(8.0, 12.0), Vector2(20.0, 14.0)), Color("33505e"), true)
	if title != "":
		var plate := Rect2(Vector2(sub.position.x + 54.0, floor_y + 12.0), Vector2(96.0, 18.0))
		canvas.draw_rect(plate, Color("f2efe6"), true)
		canvas.draw_string(font, plate.position + Vector2(0.0, 14.0), title, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, 13, Color("c8402e"))

## A tank battery: a row of oil and water tanks inside an earth berm, a
## catwalk along their tops, stairs, hazard diamonds and the lease sign.
static func draw_oil_tanks(canvas: CanvasItem, base: Vector2, n: int, font: Font) -> void:
	var p := base.round()
	var w := float(n) * 100.0 + 40.0
	var x0 := roundf(p.x - w * 0.5)
	var tank_h := 110.0
	for k in range(n):
		var tx := x0 + 30.0 + float(k) * 100.0
		var body := Rect2(Vector2(tx, p.y - 26.0 - tank_h), Vector2(84.0, tank_h))
		var col := Color("4a4f54") if k < n - 1 else Color("7a6a4a")
		canvas.draw_rect(body, col, true)
		canvas.draw_rect(Rect2(body.position, Vector2(18.0, tank_h)), col.lightened(0.15), true)
		canvas.draw_rect(Rect2(Vector2(body.end.x - 16.0, body.position.y), Vector2(16.0, tank_h)), col.darkened(0.2), true)
		var y := body.position.y + 18.0
		while y < body.end.y:
			canvas.draw_rect(Rect2(Vector2(body.position.x, y), Vector2(84.0, 1.0)), col.darkened(0.3), true)
			y += 18.0
		_ellipse(canvas, Vector2(body.get_center().x, body.position.y), 42.0, 9.0, col.lightened(0.25), 16)
		canvas.draw_rect(Rect2(Vector2(body.get_center().x - 4.0, body.position.y - 10.0), Vector2(8.0, 6.0)), Color("6a7278"), true)
		var label := "OIL" if k < n - 1 else "WATER"
		canvas.draw_string(font, Vector2(body.position.x, body.position.y + 40.0), label, HORIZONTAL_ALIGNMENT_CENTER, 84.0, 12, Color("e8e4d8"))
		var dia := Vector2(body.get_center().x, body.position.y + 66.0)
		canvas.draw_colored_polygon(PackedVector2Array([dia + Vector2(0.0, -10.0), dia + Vector2(10.0, 0.0), dia + Vector2(0.0, 10.0), dia + Vector2(-10.0, 0.0)]), Color("f2efe6"))
		canvas.draw_rect(Rect2(dia + Vector2(-4.0, -6.0), Vector2(4.0, 4.0)), Color("2f7fd0"), true)
		canvas.draw_rect(Rect2(dia + Vector2(0.0, -6.0), Vector2(4.0, 4.0)), Color("c8402e"), true)
		canvas.draw_rect(Rect2(dia + Vector2(-4.0, -2.0), Vector2(4.0, 4.0)), Color("e0b12a"), true)
		canvas.draw_rect(Rect2(Vector2(body.position.x + 10.0, body.end.y - 10.0), Vector2(20.0, 6.0)), Color("5a6066"), true)
	# Catwalk across the tops.
	var cw_y := p.y - 26.0 - tank_h - 12.0
	canvas.draw_rect(Rect2(Vector2(x0 + 30.0, cw_y), Vector2(float(n) * 100.0 - 16.0, 4.0)), Color("8a9096"), true)
	var rx := x0 + 30.0
	while rx < x0 + 30.0 + float(n) * 100.0 - 16.0:
		canvas.draw_rect(Rect2(Vector2(rx, cw_y - 12.0), Vector2(2.0, 12.0)), Color("e0b12a"), true)
		rx += 20.0
	canvas.draw_rect(Rect2(Vector2(x0 + 30.0, cw_y - 12.0), Vector2(float(n) * 100.0 - 16.0, 2.0)), Color("e0b12a"), true)
	for k in range(8):
		canvas.draw_rect(Rect2(Vector2(x0 + 6.0 + float(k) * 3.0, cw_y + float(k) * 15.0), Vector2(12.0, 2.0)), Color("8a9096"), true)
	canvas.draw_line(Vector2(x0 + 4.0, cw_y - 10.0), Vector2(x0 + 28.0, p.y - 34.0), Color("e0b12a"), 1.0)
	# Earth berm in front.
	canvas.draw_rect(Rect2(Vector2(x0, p.y - 24.0), Vector2(w, 22.0)), Color("6b5a40"), true)
	canvas.draw_rect(Rect2(Vector2(x0, p.y - 24.0), Vector2(w, 4.0)), Color("85704f"), true)
	var plate := Rect2(Vector2(p.x - 100.0, p.y - 22.0), Vector2(200.0, 16.0))
	canvas.draw_rect(plate, Color("f2efe6"), true)
	canvas.draw_string(font, plate.position + Vector2(0.0, 12.0), "LEASE 14  â€¢  TANK BATTERY", HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, 9, Color("2b2f33"))

## A crude tanker truck side on: cab, chrome cylinder tank with ribs,
## ladder and hose reel. Also drives the highway (moving).
static func draw_tanker(canvas: CanvasItem, base: Vector2, right: bool, cab_col: Color, t: float, moving: bool) -> void:
	VehicleScale.draw(canvas, base, func(o: Vector2) -> void: _draw_tanker_1x(canvas, o, right, cab_col, t, moving))

## Unscaled art (see vehicle_scale.gd).
static func _draw_tanker_1x(canvas: CanvasItem, base: Vector2, right: bool, cab_col: Color, t: float, moving: bool) -> void:
	# Detailed art in vehicle_parts.gd (same length as TANKER_ART_LEN).
	VehicleParts.tanker_side(canvas, base.round(), right, cab_col, t, moving)


# ---------------------------------------------------------------------------
# Snow Country
# ---------------------------------------------------------------------------

## An ice-fishing shack on skids with snow on the roof, a stovepipe
## smoking and a fishing hole by the door.
static func draw_ice_hut(canvas: CanvasItem, base: Vector2, col: Color, t: float, sd: int) -> void:
	var p := base.round()
	_ellipse(canvas, p + Vector2(46.0, -4.0), 9.0, 4.0, Color("2f5a78"))
	_ellipse(canvas, p + Vector2(46.0, -4.0), 6.0, 2.0, Color("1d3b52"))
	canvas.draw_line(p + Vector2(46.0, -4.0), p + Vector2(54.0, -30.0), Color("5a6066"), 1.0)
	canvas.draw_rect(Rect2(p + Vector2(-32.0, -6.0), Vector2(64.0, 4.0)), Color("6e4a30"), true)
	var body := Rect2(p + Vector2(-28.0, -66.0), Vector2(56.0, 60.0))
	canvas.draw_rect(body, col, true)
	canvas.draw_rect(Rect2(body.position, Vector2(6.0, body.size.y)), col.lightened(0.18), true)
	canvas.draw_rect(Rect2(Vector2(body.end.x - 6.0, body.position.y), Vector2(6.0, body.size.y)), col.darkened(0.2), true)
	canvas.draw_rect(Rect2(p + Vector2(-10.0, -44.0), Vector2(20.0, 38.0)), col.darkened(0.3), true)
	canvas.draw_rect(Rect2(p + Vector2(-20.0, -58.0), Vector2(14.0, 10.0)), Color("ffd27a"), true)
	var roof := PackedVector2Array([p + Vector2(-34.0, -64.0), p + Vector2(34.0, -64.0), p + Vector2(28.0, -84.0), p + Vector2(-28.0, -84.0)])
	canvas.draw_colored_polygon(roof, SNOW)
	canvas.draw_rect(Rect2(p + Vector2(-34.0, -66.0), Vector2(68.0, 4.0)), Color("d8e6ee"), true)
	canvas.draw_rect(Rect2(p + Vector2(14.0, -100.0), Vector2(5.0, 22.0)), Color("4a4f54"), true)
	_smoke(canvas, p + Vector2(16.0, -102.0), t, sd, 0.7)

## A snowmobile parked side on: track, skis, cowl and windshield.
static func draw_snowmobile(canvas: CanvasItem, base: Vector2, col: Color, flip: bool) -> void:
	VehicleScale.draw(canvas, base, func(o: Vector2) -> void: _draw_snowmobile_1x(canvas, o, col, flip))

## Unscaled art (see vehicle_scale.gd).
static func _draw_snowmobile_1x(canvas: CanvasItem, base: Vector2, col: Color, flip: bool) -> void:
	var p := base.round()
	var s := -1.0 if flip else 1.0
	canvas.draw_rect(Rect2(p + Vector2(-40.0, -3.0), Vector2(80.0, 5.0)), SHADOW, true)
	canvas.draw_rect(Rect2(p + Vector2(-s * 30.0 - 20.0, -14.0), Vector2(40.0, 12.0)), Color("2b2f33"), true)
	for k in range(5):
		canvas.draw_rect(Rect2(p + Vector2(-s * 30.0 - 18.0 + float(k) * 8.0, -12.0), Vector2(3.0, 8.0)), Color("4a4f54"), true)
	canvas.draw_line(p + Vector2(s * 14.0, -2.0), p + Vector2(s * 44.0, -2.0), Color("2b2f33"), 3.0)
	canvas.draw_line(p + Vector2(s * 44.0, -2.0), p + Vector2(s * 48.0, -8.0), Color("2b2f33"), 3.0)
	canvas.draw_line(p + Vector2(s * 24.0, -4.0), p + Vector2(s * 24.0, -14.0), Color("4a4f54"), 2.0)
	var body := PackedVector2Array([p + Vector2(-s * 34.0, -22.0), p + Vector2(s * 10.0, -24.0), p + Vector2(s * 40.0, -16.0), p + Vector2(s * 34.0, -10.0), p + Vector2(-s * 34.0, -12.0)])
	canvas.draw_colored_polygon(body, col)
	canvas.draw_rect(Rect2(p + Vector2(minf(-s * 32.0, -s * 4.0), -30.0), Vector2(28.0, 8.0)), Color("1b1d1f"), true)
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(s * 8.0, -24.0), p + Vector2(s * 18.0, -40.0), p + Vector2(s * 22.0, -38.0), p + Vector2(s * 16.0, -22.0)]), Color(0.7, 0.85, 0.95, 0.7))

## A weather station: a radome on a lattice tower, its hut, and an
## anemometer turning on a mast beside it.
static func draw_radar(canvas: CanvasItem, base: Vector2, t: float, font: Font) -> void:
	var p := base.round()
	var top := p + Vector2(0.0, -150.0)
	for side: float in [-1.0, 1.0]:
		canvas.draw_line(p + Vector2(side * 30.0, 0.0), top + Vector2(side * 16.0, 0.0), Color("8a9096"), 3.0)
	for i in range(5):
		var f0 := float(i) / 5.0
		var f1 := float(i + 1) / 5.0
		var w0 := lerpf(30.0, 16.0, f0)
		var w1 := lerpf(30.0, 16.0, f1)
		var y0 := lerpf(p.y, top.y, f0)
		var y1 := lerpf(p.y, top.y, f1)
		canvas.draw_line(Vector2(p.x - w0, y0), Vector2(p.x + w1, y1), Color("737a80"), 1.0)
		canvas.draw_line(Vector2(p.x + w0, y0), Vector2(p.x - w1, y1), Color("737a80"), 1.0)
		canvas.draw_line(Vector2(p.x - w1, y1), Vector2(p.x + w1, y1), Color("8a9096"), 2.0)
	canvas.draw_rect(Rect2(top + Vector2(-26.0, -6.0), Vector2(52.0, 8.0)), Color("6a7278"), true)
	var c := top + Vector2(0.0, -40.0)
	var r := 40.0
	var dy := -r
	while dy < r * 0.8:
		var hw := sqrt(maxf(0.0, r * r - dy * dy))
		canvas.draw_rect(Rect2(Vector2(roundf(c.x - hw), roundf(c.y + dy)), Vector2(roundf(hw * 2.0), 2.0)), Color("f4f6f6"), true)
		canvas.draw_rect(Rect2(Vector2(roundf(c.x + hw * 0.4), roundf(c.y + dy)), Vector2(roundf(hw * 0.6), 2.0)), Color("d4dade"), true)
		dy += 2.0
	for k in range(-2, 3):
		canvas.draw_line(c + Vector2(float(k) * 14.0, -sqrt(maxf(0.0, r * r - float(k * k) * 196.0))), c + Vector2(float(k) * 16.0, r * 0.75), Color("c9d0d4"), 1.0)
	canvas.draw_line(Vector2(c.x - r, c.y), Vector2(c.x + r, c.y), Color("c9d0d4"), 1.0)
	canvas.draw_circle(c + Vector2(0.0, -r - 4.0), 2.5, Color("ff3b2a") if fmod(t, 1.6) < 0.5 else Color("6a1a14"))
	var hut := Rect2(p + Vector2(46.0, -48.0), Vector2(60.0, 46.0))
	canvas.draw_rect(hut, Color("e8e4d8"), true)
	canvas.draw_rect(Rect2(hut.position + Vector2(-4.0, -6.0), Vector2(68.0, 8.0)), SNOW, true)
	canvas.draw_rect(Rect2(hut.position + Vector2(8.0, 16.0), Vector2(16.0, 28.0)), Color("6a7278"), true)
	canvas.draw_string(font, hut.position + Vector2(26.0, 28.0), "WX", HORIZONTAL_ALIGNMENT_LEFT, 32.0, 10, Color("2f7fd0"))
	var mast := p + Vector2(-70.0, 0.0)
	canvas.draw_line(mast, mast + Vector2(0.0, -100.0), Color("8a9096"), 2.0)
	var a := t * 6.0
	for k in range(3):
		var aa := a + float(k) * TAU / 3.0
		var cup := mast + Vector2(cos(aa) * 14.0, -100.0 + sin(aa) * 4.0)
		canvas.draw_line(mast + Vector2(0.0, -100.0), cup, Color("5a6066"), 1.0)
		canvas.draw_circle(cup, 3.0, Color("2b2f33"))

# ---------------------------------------------------------------------------
# The highway
# ---------------------------------------------------------------------------

## A wooden distribution pole with its insulators (see POLE_PINS_*), and a
## transformer can on some.
static func draw_power_pole(canvas: CanvasItem, base: Vector2, dir: String, transformer: bool) -> void:
	var p := base.round()
	canvas.draw_rect(Rect2(p + Vector2(2.0, -3.0), Vector2(22.0, 5.0)), SHADOW, true)
	canvas.draw_rect(Rect2(p + Vector2(-4.0, -182.0), Vector2(8.0, 182.0)), Color("6e5236"), true)
	canvas.draw_rect(Rect2(p + Vector2(-4.0, -182.0), Vector2(3.0, 182.0)), Color("8a6a48"), true)
	canvas.draw_rect(Rect2(p + Vector2(-5.0, -184.0), Vector2(10.0, 3.0)), Color("4e3a26"), true)
	var pins: Array = pole_pins(dir)
	if dir == "ns":
		canvas.draw_rect(Rect2(p + Vector2(-38.0, -164.0), Vector2(76.0, 7.0)), Color("5e4630"), true)
		canvas.draw_line(p + Vector2(-20.0, -157.0), p + Vector2(-2.0, -140.0), Color("5a6066"), 1.0)
		canvas.draw_line(p + Vector2(20.0, -157.0), p + Vector2(2.0, -140.0), Color("5a6066"), 1.0)
	else:
		for pin: Vector2 in pins:
			canvas.draw_rect(Rect2(p + Vector2(minf(pin.x, 0.0), pin.y + 6.0), Vector2(absf(pin.x), 4.0)), Color("5e4630"), true)
	for pin: Vector2 in pins:
		canvas.draw_rect(Rect2(p + pin + Vector2(-3.0, 0.0), Vector2(6.0, 6.0)), Color("6f9aa8"), true)
		canvas.draw_rect(Rect2(p + pin + Vector2(-4.0, 2.0), Vector2(8.0, 2.0)), Color("4f7a88"), true)
	if transformer:
		var can := Rect2(p + Vector2(6.0, -128.0), Vector2(22.0, 32.0))
		canvas.draw_rect(can, Color("8a9096"), true)
		canvas.draw_rect(Rect2(can.position, Vector2(6.0, can.size.y)), Color("a9b0b4"), true)
		canvas.draw_rect(Rect2(can.position + Vector2(-2.0, -3.0), Vector2(26.0, 4.0)), Color("6a7278"), true)
		var top_pin: Vector2 = pins[1]
		canvas.draw_line(can.position + Vector2(11.0, -3.0), p + top_pin + Vector2(0.0, 6.0), Color("2b2f33"), 1.0)

static func pole_pins(dir: String) -> Array:
	return POLE_PINS_NS if dir == "ns" else POLE_PINS_EW

## The three conductors between consecutive poles of a line, sagging when
## the line runs across the screen.
static func draw_pole_wires(canvas: CanvasItem, bases: Array, dir: String, view: Rect2) -> void:
	var pins: Array = pole_pins(dir)
	for i in range(bases.size() - 1):
		var a: Vector2 = bases[i]
		var b: Vector2 = bases[i + 1]
		if not view.grow(220.0).intersects(Rect2(a, Vector2.ZERO).expand(b)):
			continue
		var span := absf(b.x - a.x)
		for pin: Vector2 in pins:
			var pa := a + pin
			var pb := b + pin
			if dir == "ns":
				canvas.draw_line(pa + Vector2(0.0, 1.0), pb + Vector2(0.0, 1.0), Color(0.12, 0.13, 0.14, 0.85), 1.0)
				continue
			var sag := 6.0 + span * 0.05
			var pts := PackedVector2Array()
			for k in range(13):
				var f := float(k) / 12.0
				pts.append(pa.lerp(pb, f) + Vector2(0.0, 1.0 + sag * 4.0 * f * (1.0 - f)))
			canvas.draw_polyline(pts, Color(0.12, 0.13, 0.14, 0.85), 1.0)

## A steel pole for the flashing signal that hangs over the crossroads.
static func draw_signal_pole(canvas: CanvasItem, base: Vector2) -> void:
	var p := base.round()
	canvas.draw_rect(Rect2(p + Vector2(2.0, -3.0), Vector2(20.0, 5.0)), SHADOW, true)
	canvas.draw_rect(Rect2(p + Vector2(-4.0, -250.0), Vector2(8.0, 250.0)), Color("737a80"), true)
	canvas.draw_rect(Rect2(p + Vector2(-4.0, -250.0), Vector2(3.0, 250.0)), Color("9aa1a6"), true)
	canvas.draw_rect(Rect2(p + Vector2(-8.0, -6.0), Vector2(16.0, 6.0)), Color("8a8c86"), true)
	canvas.draw_circle(p + Vector2(0.0, -250.0), 5.0, Color("5a6066"))

## Span wire between the two signal poles with the four-way flasher hanging
## from the middle: amber on the highway, red on the cross road.
static func draw_span_signal(canvas: CanvasItem, a: Vector2, b: Vector2, t: float) -> void:
	var pa := a + Vector2(0.0, -246.0)
	var pb := b + Vector2(0.0, -246.0)
	var mid := pa.lerp(pb, 0.5) + Vector2(0.0, 22.0)
	var pts := PackedVector2Array()
	for k in range(13):
		var f := float(k) / 12.0
		pts.append(pa.lerp(pb, f) + Vector2(0.0, 22.0 * 4.0 * f * (1.0 - f)))
	canvas.draw_polyline(pts, Color(0.12, 0.13, 0.14, 0.9), 1.5)
	var head := Rect2(mid + Vector2(-13.0, 4.0), Vector2(26.0, 52.0))
	canvas.draw_line(mid, mid + Vector2(0.0, 4.0), Color("2b2f33"), 2.0)
	canvas.draw_rect(head, Color("e0b12a"), true)
	canvas.draw_rect(head, Color("8a6a10"), false, 1.0)
	var on := fmod(t, 1.2) < 0.6
	var amber := Color("ffb000") if on else Color("6a4a10")
	var red := Color("ff3b2a") if not on else Color("5a1a14")
	canvas.draw_rect(Rect2(head.position + Vector2(-3.0, 6.0), Vector2(32.0, 3.0)), Color("2b2f33"), true)
	canvas.draw_circle(head.position + Vector2(13.0, 16.0), 8.0, Color("1b1d1f"))
	canvas.draw_circle(head.position + Vector2(13.0, 16.0), 6.0, amber)
	canvas.draw_circle(head.position + Vector2(13.0, 38.0), 8.0, Color("1b1d1f"))
	canvas.draw_circle(head.position + Vector2(13.0, 38.0), 6.0, red)
	if on:
		canvas.draw_circle(head.position + Vector2(13.0, 16.0), 14.0, Color(1.0, 0.7, 0.0, 0.18))
	else:
		canvas.draw_circle(head.position + Vector2(13.0, 38.0), 14.0, Color(1.0, 0.2, 0.1, 0.16))

## Wooden fingerpost at the crossroads. arms = [[text, dir (-1 left, 1
## right), color]], top to bottom.
static func draw_fingerpost(canvas: CanvasItem, base: Vector2, arms: Array, font: Font) -> void:
	var p := base.round()
	canvas.draw_rect(Rect2(p + Vector2(2.0, -3.0), Vector2(22.0, 5.0)), SHADOW, true)
	canvas.draw_rect(Rect2(p + Vector2(-5.0, -176.0), Vector2(10.0, 176.0)), Color("6e5236"), true)
	canvas.draw_rect(Rect2(p + Vector2(-5.0, -176.0), Vector2(3.0, 176.0)), Color("8a6a48"), true)
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(-9.0, -176.0), p + Vector2(9.0, -176.0), p + Vector2(0.0, -188.0)]), Color("4e3420"))
	for i in range(arms.size()):
		var arm: Array = arms[i]
		var dir := float(arm[1])
		var col: Color = arm[2]
		var y := p.y - 166.0 + float(i) * 26.0
		var w := 112.0
		var x0 := p.x + 4.0 if dir > 0.0 else p.x - 4.0 - w
		var board := PackedVector2Array()
		if dir > 0.0:
			board = PackedVector2Array([Vector2(x0, y), Vector2(x0 + w - 12.0, y), Vector2(x0 + w, y + 10.0), Vector2(x0 + w - 12.0, y + 20.0), Vector2(x0, y + 20.0)])
		else:
			board = PackedVector2Array([Vector2(x0 + 12.0, y), Vector2(x0 + w, y), Vector2(x0 + w, y + 20.0), Vector2(x0 + 12.0, y + 20.0), Vector2(x0, y + 10.0)])
		canvas.draw_colored_polygon(board, Color("f2efe6"))
		canvas.draw_polyline(board + PackedVector2Array([board[0]]), col, 2.0)
		canvas.draw_string(font, Vector2(x0 + (6.0 if dir > 0.0 else 14.0), y + 15.0), String(arm[0]), HORIZONTAL_ALIGNMENT_LEFT, w - 20.0, 10, col.darkened(0.3))

## Highway signs on posts. style: "speed" (speed limit), "mile" (mile
## marker), "enter" (green county sign naming the market and its price).
static func draw_road_sign(canvas: CanvasItem, base: Vector2, style: String, title: String, line: String, w: float, font: Font) -> void:
	var p := base.round()
	match style:
		"speed":
			canvas.draw_rect(Rect2(p + Vector2(-2.0, -70.0), Vector2(4.0, 70.0)), Color("8a9096"), true)
			var r := Rect2(p + Vector2(-20.0, -116.0), Vector2(40.0, 50.0))
			canvas.draw_rect(r, Color("f8f8f4"), true)
			canvas.draw_rect(r.grow(-2.0), Color("1b1d1f"), false, 1.0)
			canvas.draw_string(font, r.position + Vector2(0.0, 12.0), "SPEED", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 7, Color("1b1d1f"))
			canvas.draw_string(font, r.position + Vector2(0.0, 20.0), "LIMIT", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 7, Color("1b1d1f"))
			canvas.draw_string(font, r.position + Vector2(0.0, 42.0), title, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color("1b1d1f"))
		"mile":
			canvas.draw_rect(Rect2(p + Vector2(-2.0, -50.0), Vector2(4.0, 50.0)), Color("8a9096"), true)
			var r := Rect2(p + Vector2(-12.0, -86.0), Vector2(24.0, 38.0))
			canvas.draw_rect(r, Color("1d6b3a"), true)
			canvas.draw_rect(r.grow(-2.0), Color("f2f5f0"), false, 1.0)
			canvas.draw_string(font, r.position + Vector2(0.0, 13.0), "MILE", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 6, Color("f2f5f0"))
			canvas.draw_string(font, r.position + Vector2(0.0, 30.0), title, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, Color("f2f5f0"))
		_:
			for px: float in [-w * 0.5 + 14.0, w * 0.5 - 18.0]:
				canvas.draw_rect(Rect2(p + Vector2(px, -64.0), Vector2(4.0, 64.0)), Color("8a9096"), true)
			var r := Rect2(p + Vector2(-w * 0.5, -120.0), Vector2(w, 58.0))
			canvas.draw_rect(Rect2(r.position + Vector2(4.0, 5.0), r.size), Color(0.0, 0.0, 0.0, 0.25), true)
			canvas.draw_rect(r, Color("1d6b3a"), true)
			canvas.draw_rect(r.grow(-3.0), Color("f2f5f0"), false, 2.0)
			canvas.draw_string(font, r.position + Vector2(0.0, 25.0), title, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, Color("f2f5f0"))
			canvas.draw_string(font, r.position + Vector2(0.0, 45.0), line, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 11, Color("cfe8d6"))
