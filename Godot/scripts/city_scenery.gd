extends RefCounted

# Neon Bay street scenery: the pieces that make the three city districts read
# as a real downtown instead of offices standing on a lawn. Same contract as
# ridge_scenery.gd: footprint() gives a piece's collision, the area kept free
# of trees, its shadow and the rect used for culling; draw() paints it
# standing on its base point so region_map.gd depth-sorts it with the player.
#
# What the pieces are for (the 3/4 top-down city look of town RPGs and
# top-down city games):
#   midrise        the "street wall": 2-7 storey buildings shoulder to
#                  shoulder along every street, a shop or cafe on the ground
#                  floor, offices or flats above, the roof seen from above.
#   street_tree    a tree in a pavement grate, the rhythm of a city sidewalk.
#   bus_stop       a glass shelter where the buses in the traffic stop.
#   traffic_light  signals on the corners of every crossing, cycling.
#   hydrant, kiosk small street furniture.
#   metro          a subway entrance: the megalopolis has a metro.
#   cafe_tables    tables and parasols outside the cafes and delis.
#   street_sign    the green name blades on the corners.
# Mid-rises can also carry a glowing neon blade sign on their corner (it
# is Neon Bay), a lit billboard on the roof, and balconies on flats.

const BuildingParts = preload("res://scripts/building_parts.gd")
const Night = preload("res://scripts/region_night.gd")

const KINDS: Array = ["midrise", "street_tree", "bus_stop", "traffic_light", "hydrant", "kiosk", "metro", "cafe_tables", "street_sign"]
const SHADOW := Color(0.04, 0.07, 0.08, 0.26)

const GROUND_H := 46.0
const FLOOR_H := 30.0
const CORNICE := 6.0
const ROOF_D := 16.0

## Facade colours by style: [walls], trim.
const STYLES := {
	"brick": [[Color("a65a3e"), Color("94503a"), Color("b0694a"), Color("86513f")], Color("d2bf9e")],
	"stone": [[Color("cbbf9f"), Color("bdb193"), Color("d6ccb4"), Color("c4b28c")], Color("ebe4d1")],
	"stucco": [[Color("d8c09c"), Color("c3cfbf"), Color("dcc2b8"), Color("b9c6cf")], Color("f1ece1")],
	"glass": [[Color("2f4659"), Color("2b4f55"), Color("39465e")], Color("a8bccb")],
	"concrete": [[Color("a2a6a4"), Color("90969a"), Color("aaa497")], Color("c7cbc8")],
	"garage": [[Color("a8aaa5"), Color("9a9d99")], Color("c9ccc7")],
}
const GLASS_DARK := Color("263544")
const GLASS_SKY := Color("7c9db5")
const LIT := Color(1.0, 0.86, 0.56, 0.85)
const ROOF := Color("6d7172")
const IRON := Color("2b2f33")

static func _hash(x: int, y: int, salt: int = 0) -> int:
	var h := x * 374761393 + y * 668265263 + salt * 2246822519
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))

static func _ellipse(canvas: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, n: int = 18) -> void:
	var pts := PackedVector2Array()
	for i in range(n):
		var a := float(i) / float(n) * TAU
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	canvas.draw_colored_polygon(pts, col)

## Total height of a mid-rise from its base to the back of its roof.
static func midrise_height(floors: int) -> float:
	return GROUND_H + float(floors) * FLOOR_H + CORNICE + ROOF_D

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
		"midrise":
			var w := float(d.get("w", 160.0))
			var h := midrise_height(int(d.get("floors", 3)))
			var x0 := roundf(p.x - w * 0.5)
			vis = Rect2(Vector2(x0 - 24.0, p.y - h - (110.0 if String(d.get("roof_sign", "")) != "" else 40.0)), Vector2(w + 48.0, h + 118.0))
			solids.append(Rect2(Vector2(x0, p.y - 34.0), Vector2(w, 32.0)))
			shadow = Rect2(Vector2(x0, p.y - h), Vector2(w, h))
			avoid = Rect2(Vector2(x0 - 16.0, p.y - h), Vector2(w + 32.0, h + 18.0))
		"street_tree":
			vis = Rect2(p + Vector2(-34.0, -92.0), Vector2(68.0, 98.0))
			solids.append(Rect2(p + Vector2(-6.0, -6.0), Vector2(12.0, 6.0)))
			avoid = Rect2(p + Vector2(-40.0, -60.0), Vector2(80.0, 70.0))
		"bus_stop":
			vis = Rect2(p + Vector2(-70.0, -96.0), Vector2(140.0, 100.0))
			solids.append(Rect2(p + Vector2(-56.0, -16.0), Vector2(112.0, 14.0)))
			shadow = Rect2(p + Vector2(-56.0, -78.0), Vector2(112.0, 78.0))
			avoid = vis.grow(12.0)
		"traffic_light":
			vis = Rect2(p + Vector2(-40.0, -104.0), Vector2(80.0, 108.0))
			solids.append(Rect2(p + Vector2(-4.0, -5.0), Vector2(8.0, 5.0)))
			avoid = Rect2(p + Vector2(-24.0, -40.0), Vector2(48.0, 48.0))
		"hydrant":
			vis = Rect2(p + Vector2(-10.0, -26.0), Vector2(20.0, 30.0))
			solids.append(Rect2(p + Vector2(-6.0, -6.0), Vector2(12.0, 6.0)))
		"kiosk":
			vis = Rect2(p + Vector2(-44.0, -92.0), Vector2(88.0, 96.0))
			solids.append(Rect2(p + Vector2(-36.0, -24.0), Vector2(72.0, 22.0)))
			shadow = Rect2(p + Vector2(-36.0, -70.0), Vector2(72.0, 70.0))
			avoid = vis.grow(10.0)
		"cafe_tables":
			var n := int(d.get("n", 2))
			vis = Rect2(p + Vector2(-30.0, -60.0), Vector2(float(n) * 52.0 + 20.0, 64.0))
			for k in range(n):
				solids.append(Rect2(p + Vector2(float(k) * 52.0 - 14.0, -8.0), Vector2(28.0, 8.0)))
		"street_sign":
			vis = Rect2(p + Vector2(-60.0, -100.0), Vector2(120.0, 104.0))
			solids.append(Rect2(p + Vector2(-3.0, -4.0), Vector2(6.0, 4.0)))
		"metro":
			vis = Rect2(p + Vector2(-80.0, -120.0), Vector2(160.0, 128.0))
			# The stairwell and its railings; the sign post stands on the left.
			solids.append(Rect2(p + Vector2(-56.0, -66.0), Vector2(112.0, 64.0)))
			avoid = vis.grow(12.0)
	return {"vis": vis, "solids": solids, "shadow": shadow, "avoid": avoid, "sort": p.y}

# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

static func draw(canvas: CanvasItem, d: Dictionary, t: float, font: Font) -> void:
	var p: Vector2 = (d["pos"] as Vector2).round()
	var sd := int(d.get("sd", int(p.x) * 7 + int(p.y)))
	match String(d["kind"]):
		"midrise":
			draw_midrise(canvas, p, float(d.get("w", 160.0)), int(d.get("floors", 3)), String(d.get("style", "brick")),
				String(d.get("shop", "")), Color(d.get("accent", Color("4fb3d9"))), bool(d.get("awning", true)), sd, t, font)
			var top := p.y - midrise_height(int(d.get("floors", 3))) + ROOF_D
			if String(d.get("roof_sign", "")) != "":
				draw_roof_sign(canvas, Vector2(p.x, top - ROOF_D + 4.0), minf(float(d.get("w", 160.0)) - 16.0, 150.0), String(d["roof_sign"]), Color(d.get("accent", Color("4fb3d9"))), t, font)
			if String(d.get("neon", "")) != "":
				draw_neon_blade(canvas, Vector2(p.x + float(d.get("w", 160.0)) * 0.5 - 4.0, top + 8.0), minf(p.y - GROUND_H - top - 12.0, 120.0), String(d["neon"]), Color(d.get("neon_color", Color("ff4fd8"))), sd, t, font)
		"cafe_tables":
			draw_cafe_tables(canvas, p, int(d.get("n", 2)), Color(d.get("accent", Color("e8563a"))), sd)
		"street_sign":
			draw_street_sign(canvas, p, String(d.get("a", "")), String(d.get("b", "")), font)
		"street_tree":
			draw_street_tree(canvas, p, sd, t)
		"bus_stop":
			draw_bus_stop(canvas, p, String(d.get("name", "")), Color(d.get("accent", Color("2f8fd8"))), font)
		"traffic_light":
			draw_traffic_light(canvas, p, bool(d.get("flip", false)), bool(d.get("cross", false)), t)
		"hydrant":
			draw_hydrant(canvas, p)
		"kiosk":
			draw_kiosk(canvas, p, String(d.get("name", "NEWS")), Color(d.get("accent", Color("d8433a"))), sd, font)
		"metro":
			draw_metro(canvas, p, String(d.get("name", "METRO")), Color(d.get("accent", Color("2f8fd8"))), t, font)

## A mid-rise on the street wall. Base p is the middle of its front wall at
## the pavement. Ground floor: a shop under a sign band and awning. Upper
## floors: rows of windows (a ribbon of glass for "glass"), a cornice, and
## the roof seen from above with plant on it.
static func draw_midrise(canvas: CanvasItem, p: Vector2, w: float, floors: int, style: String, shop: String, accent: Color, awning: bool, sd: int, t: float, font: Font) -> void:
	var spec: Array = STYLES.get(style, STYLES["brick"])
	var walls: Array = spec[0]
	var wall: Color = walls[sd % walls.size()]
	var trim: Color = spec[1]
	var x0 := roundf(p.x - w * 0.5)
	var x1 := x0 + roundf(w)
	var ground_top := p.y - GROUND_H
	var top := ground_top - float(floors) * FLOOR_H - CORNICE
	# The roof, seen from above: tar and gravel inside a parapet.
	var roof := Rect2(Vector2(x0, top - ROOF_D), Vector2(x1 - x0, ROOF_D))
	canvas.draw_rect(roof, ROOF if style != "glass" else Color("5b6266"), true)
	canvas.draw_rect(Rect2(roof.position, Vector2(roof.size.x, 2.0)), trim.darkened(0.2), true)
	canvas.draw_rect(Rect2(roof.position, Vector2(2.0, roof.size.y)), trim.darkened(0.2), true)
	canvas.draw_rect(Rect2(Vector2(x1 - 2.0, roof.position.y), Vector2(2.0, roof.size.y)), trim.darkened(0.35), true)
	for k in range(3):
		var hx := _hash(sd, k, 11)
		if hx % 3 == 0 and k > 0:
			continue
		var ux := x0 + 8.0 + float(hx % int(maxf(1.0, w - 40.0)))
		# A rooftop unit: a box with a fan, or (brick) a timber water tank.
		if style == "brick" and k == 0 and w >= 110.0:
			var tx := x0 + w * 0.7
			canvas.draw_rect(Rect2(Vector2(tx - 1.0, top - 30.0), Vector2(2.0, 14.0)), IRON, true)
			canvas.draw_rect(Rect2(Vector2(tx + 17.0, top - 30.0), Vector2(2.0, 14.0)), IRON, true)
			canvas.draw_rect(Rect2(Vector2(tx - 3.0, top - 54.0), Vector2(24.0, 26.0)), Color("8a6a48"), true)
			canvas.draw_rect(Rect2(Vector2(tx - 3.0, top - 54.0), Vector2(4.0, 26.0)), Color("a3825c"), true)
			for b in range(3):
				canvas.draw_rect(Rect2(Vector2(tx - 3.0, top - 50.0 + float(b) * 8.0), Vector2(24.0, 1.0)), IRON, true)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(tx - 5.0, top - 54.0), Vector2(tx + 9.0, top - 64.0), Vector2(tx + 23.0, top - 54.0)]), Color("5e4630"))
			continue
		canvas.draw_rect(Rect2(Vector2(ux, top - 12.0), Vector2(22.0, 10.0)), Color("b9bdbb"), true)
		canvas.draw_rect(Rect2(Vector2(ux, top - 12.0), Vector2(22.0, 2.0)), Color("d8dcda"), true)
		_ellipse(canvas, Vector2(ux + 11.0, top - 7.0), 4.0, 2.0, Color("5c6264"), 10)
	# The wall, lit on the left, in shade on the right.
	canvas.draw_rect(Rect2(Vector2(x0, top), Vector2(x1 - x0, p.y - top)), wall, true)
	# Brick: a faint course pattern.
	if style == "brick":
		var cy := top + 4.0
		while cy < ground_top:
			canvas.draw_rect(Rect2(Vector2(x0, cy), Vector2(x1 - x0, 1.0)), wall.darkened(0.08), true)
			cy += 6.0
	# Cornice.
	canvas.draw_rect(Rect2(Vector2(x0 - 2.0, top), Vector2(x1 - x0 + 4.0, CORNICE)), trim, true)
	canvas.draw_rect(Rect2(Vector2(x0 - 2.0, top + CORNICE - 2.0), Vector2(x1 - x0 + 4.0, 2.0)), trim.darkened(0.3), true)
	# Upper floors.
	var bays := maxi(2, int(w / 30.0))
	var bay_w := w / float(bays)
	var escape := -1
	if style == "brick" and bays >= 3 and floors >= 2:
		escape = 1 + sd % (bays - 2)
	for f in range(floors):
		var fy := top + CORNICE + float(f) * FLOOR_H
		if style == "glass":
			var band := Rect2(Vector2(x0 + 4.0, fy + 5.0), Vector2(w - 8.0, FLOOR_H - 10.0))
			canvas.draw_polygon(PackedVector2Array([band.position, Vector2(band.end.x, band.position.y), band.end, Vector2(band.position.x, band.end.y)]),
				PackedColorArray([GLASS_SKY, GLASS_DARK, GLASS_DARK.darkened(0.2), GLASS_SKY.darkened(0.25)]))
			for b in range(bays + 1):
				canvas.draw_rect(Rect2(Vector2(roundf(x0 + 4.0 + float(b) * (w - 8.0) / float(bays)), band.position.y), Vector2(1.0, band.size.y)), trim.darkened(0.15), true)
			for b in range(bays if Night.on() else 0):
				Night.room(canvas, Rect2(Vector2(roundf(x0 + 5.0 + float(b) * (w - 8.0) / float(bays)), band.position.y + 1.0), Vector2(roundf((w - 8.0) / float(bays)) - 2.0, band.size.y - 2.0)), sd + f * 131 + b * 7, -1.0, 1 + _hash(sd, f, 21) % 2, false)
			for b in range(0 if Night.on() else bays):
				if _hash(sd, f * 13 + b, 3) % 7 == 0:
					canvas.draw_rect(Rect2(Vector2(roundf(x0 + 6.0 + float(b) * (w - 8.0) / float(bays)), band.position.y + 2.0), Vector2(roundf((w - 8.0) / float(bays)) - 4.0, band.size.y - 4.0)), LIT, true)
			var sx := x0 + fmod(t * 6.0 + float(f) * 17.0 + float(sd % 97), w * 1.6) - w * 0.3
			var streak := Rect2(Vector2(roundf(sx), band.position.y), Vector2(12.0, band.size.y)).intersection(band)
			if streak.size.x > 0.0:
				canvas.draw_rect(streak, Color(1.0, 1.0, 1.0, 0.14), true)
			continue
		for b in range(bays):
			var cx := x0 + (float(b) + 0.5) * bay_w
			var ww := roundf(minf(16.0, bay_w * 0.56))
			var win := Rect2(Vector2(roundf(cx - ww * 0.5), fy + 6.0), Vector2(ww, 17.0))
			canvas.draw_rect(win.grow(1.0), trim.darkened(0.1), true)
			var hb := _hash(sd, f * 31 + b, 5)
			if hb % 9 == 0 and not Night.on():
				canvas.draw_rect(win, LIT, true)
			elif Night.on():
				Night.room(canvas, win, sd + f * 131 + b * 7, -1.0, -1, false, GLASS_DARK)
			else:
				canvas.draw_rect(win, GLASS_DARK, true)
				canvas.draw_rect(Rect2(win.position, Vector2(win.size.x, 5.0)), GLASS_SKY.darkened(0.15), true)
				if hb % 5 == 1:
					# Blinds half down.
					canvas.draw_rect(Rect2(win.position, Vector2(win.size.x, 7.0)), Color("d9d4c4"), true)
			canvas.draw_rect(Rect2(Vector2(win.position.x - 2.0, win.end.y + 1.0), Vector2(win.size.x + 4.0, 2.0)), trim, true)
			# Flats (stucco, concrete): a balcony rail under some windows.
			if (style == "stucco" or style == "concrete") and f > 0 and hb % 4 == 2:
				canvas.draw_rect(Rect2(Vector2(win.position.x - 4.0, win.end.y + 3.0), Vector2(win.size.x + 8.0, 3.0)), trim.darkened(0.3), true)
				for bx in range(4):
					canvas.draw_rect(Rect2(Vector2(win.position.x - 3.0 + float(bx) * (win.size.x + 6.0) / 3.0, win.end.y - 4.0), Vector2(1.0, 7.0)), IRON, true)
				canvas.draw_rect(Rect2(Vector2(win.position.x - 4.0, win.end.y - 5.0), Vector2(win.size.x + 8.0, 1.0)), IRON, true)
				if hb % 3 == 0:
					_ellipse(canvas, Vector2(win.position.x + 2.0, win.end.y - 3.0), 4.0, 3.0, Color("4f8a45"), 8)
			# A window air conditioner here and there.
			if hb % 11 == 3:
				canvas.draw_rect(Rect2(Vector2(win.position.x + 1.0, win.end.y - 6.0), Vector2(win.size.x - 2.0, 6.0)), Color("c9ccc8"), true)
		if escape >= 0:
			var ex := x0 + float(escape) * bay_w
			canvas.draw_rect(Rect2(Vector2(ex - 4.0, fy + FLOOR_H - 4.0), Vector2(bay_w + 8.0, 2.0)), IRON, true)
			canvas.draw_rect(Rect2(Vector2(ex - 4.0, fy + FLOOR_H - 10.0), Vector2(bay_w + 8.0, 1.0)), IRON, true)
			if f < floors - 1:
				canvas.draw_line(Vector2(ex + 2.0, fy + FLOOR_H - 4.0), Vector2(ex + bay_w - 2.0, fy + FLOOR_H * 2.0 - 4.0), IRON, 1.0)
	# Ground floor: sign band, shop windows, door.
	var band_h := 12.0
	canvas.draw_rect(Rect2(Vector2(x0, ground_top), Vector2(x1 - x0, band_h)), accent.darkened(0.45), true)
	canvas.draw_rect(Rect2(Vector2(x0, ground_top), Vector2(x1 - x0, 2.0)), trim.darkened(0.15), true)
	if shop != "":
		canvas.draw_string(font, Vector2(x0, ground_top + 10.0), shop, HORIZONTAL_ALIGNMENT_CENTER, x1 - x0, 10, Night.lit(accent.lightened(0.6)))
	var shop_top := ground_top + band_h
	var door_w := 16.0
	var door_x := roundf(x0 + 10.0 + float(sd % int(maxf(1.0, w - 36.0))))
	var glass := Rect2(Vector2(x0 + 4.0, shop_top + 4.0), Vector2(w - 8.0, p.y - shop_top - 10.0))
	canvas.draw_rect(Rect2(Vector2(x0, shop_top), Vector2(x1 - x0, p.y - shop_top)), trim.darkened(0.25), true)
	canvas.draw_rect(glass, Color("3e5868"), true)
	# Goods in the window.
	var gx := glass.position.x + 3.0
	var gi := 0
	while gx < glass.end.x - 6.0:
		var hg := _hash(sd, gi, 9)
		var gh := float(4 + hg % 7)
		var gc := [accent, Color("e9e3d0"), Color("f2b84b"), Color("9bd06a"), Color("e56b6b")][hg % 5] as Color
		canvas.draw_rect(Rect2(Vector2(gx, glass.end.y - gh - 1.0), Vector2(5.0, gh)), gc.darkened(0.15), true)
		gx += 7.0 + float(hg % 4)
		gi += 1
	var open_late := Night.on() and Night.pick(sd, 17) % 100 < (86 if Night.hour >= 17 and Night.hour < 22 else 34)
	if open_late:
		canvas.draw_rect(glass, Night.over(Color("ffd48a"), 0.50), true)
		canvas.draw_rect(Rect2(glass.position, Vector2(glass.size.x, 3.0)), Night.over(Color("fff6d8")), true)
	elif Night.on():
		canvas.draw_rect(glass, Color(Night.DARK_PANE, 0.45 * Night.level), true)
	# Reflection.
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(glass.position.x + 10.0, glass.position.y), Vector2(glass.position.x + 22.0, glass.position.y),
		Vector2(glass.position.x + 12.0, glass.end.y), Vector2(glass.position.x, glass.end.y)]).duplicate(), Color(1.0, 1.0, 1.0, 0.10))
	# Mullions.
	var mx := glass.position.x + 40.0
	while mx < glass.end.x - 4.0:
		canvas.draw_rect(Rect2(Vector2(roundf(mx), glass.position.y), Vector2(2.0, glass.size.y)), trim.darkened(0.25), true)
		mx += 40.0
	# The door, a step and a warm light inside.
	var door := Rect2(Vector2(door_x, p.y - 30.0), Vector2(door_w, 28.0))
	canvas.draw_rect(door.grow(2.0), trim.darkened(0.4), true)
	canvas.draw_rect(door, Color("2a2420"), true)
	canvas.draw_rect(Rect2(door.position + Vector2(2.0, 3.0), Vector2(door_w - 4.0, 10.0)), Color(1.0, 0.85, 0.55, 0.55 * BuildingParts.lamp_glow(t, door_x)), true)
	canvas.draw_rect(Rect2(Vector2(door_x - 3.0, p.y - 3.0), Vector2(door_w + 6.0, 3.0)), Color("b4b6ae"), true)
	# Bulkhead under the windows.
	canvas.draw_rect(Rect2(Vector2(x0, p.y - 6.0), Vector2(x1 - x0, 6.0)), trim.darkened(0.35), true)
	# Awning: striped, sloping out over the pavement.
	if awning:
		var ay := shop_top
		var ah := 10.0
		var stripes := PackedVector2Array([Vector2(x0 + 2.0, ay), Vector2(x1 - 2.0, ay), Vector2(x1 + 2.0, ay + ah), Vector2(x0 - 2.0, ay + ah)])
		canvas.draw_colored_polygon(stripes, accent)
		var sxp := x0 + 2.0
		var si := 0
		while sxp < x1 - 4.0:
			if si % 2 == 1:
				canvas.draw_colored_polygon(PackedVector2Array([Vector2(sxp, ay), Vector2(minf(sxp + 8.0, x1 - 2.0), ay), Vector2(minf(sxp + 8.0, x1 - 2.0) + 2.0, ay + ah), Vector2(sxp + 2.0, ay + ah)]), Color("f1ece1"))
			sxp += 8.0
			si += 1
		canvas.draw_rect(Rect2(Vector2(x0 - 2.0, ay + ah), Vector2(x1 - x0 + 4.0, 2.0)), accent.darkened(0.4), true)
	# Light on the left edge, shade on the right: one light source for the city.
	canvas.draw_rect(Rect2(Vector2(x0, top), Vector2(2.0, p.y - top)), Color(1.0, 1.0, 1.0, 0.14), true)
	canvas.draw_rect(Rect2(Vector2(x1 - 6.0, top), Vector2(6.0, p.y - top)), Color(0.0, 0.0, 0.0, 0.16), true)
	BuildingParts.contact_shadow(canvas, x0, x1, p.y - 1.0, 6.0)
	if Night.on():
		# The shop's light on the pavement and its sign in its own colour.
		if open_late:
			Night.pool(Vector2(p.x, p.y + 6.0), Vector2(w * 1.15, 76.0), Night.WARM, 0.66)
			Night.halo(Vector2(p.x, ground_top + 6.0), Vector2(w * 1.05, 40.0), accent.lightened(0.2), 0.34)

## A street tree in an iron grate.
static func draw_street_tree(canvas: CanvasItem, p: Vector2, sd: int, t: float) -> void:
	canvas.draw_rect(Rect2(p + Vector2(-12.0, -6.0), Vector2(24.0, 10.0)), Color("3f3a33"), true)
	canvas.draw_rect(Rect2(p + Vector2(-12.0, -6.0), Vector2(24.0, 2.0)), Color("6a645a"), true)
	for k in range(4):
		canvas.draw_rect(Rect2(p + Vector2(-10.0 + float(k) * 6.0, -3.0), Vector2(2.0, 6.0)), Color("575148"), true)
	_ellipse(canvas, p + Vector2(10.0, 0.0), 26.0, 7.0, Color(0.04, 0.07, 0.08, 0.22))
	canvas.draw_rect(Rect2(p + Vector2(-3.0, -40.0), Vector2(6.0, 38.0)), Color("6b4b33"), true)
	canvas.draw_rect(Rect2(p + Vector2(-3.0, -40.0), Vector2(2.0, 38.0)), Color("8a6446"), true)
	var sway := sin(t * 0.9 + float(sd % 31)) * 1.0
	var greens: Array = [[Color("2f6b3a"), Color("3f8a45"), Color("67ad57")], [Color("355f34"), Color("4a7f3e"), Color("79a858")], [Color("2e6448"), Color("3d8460"), Color("6cb489")]]
	var g: Array = greens[sd % greens.size()]
	var c := p + Vector2(sway, -62.0)
	_ellipse(canvas, c + Vector2(0.0, 6.0), 26.0, 22.0, g[0])
	_ellipse(canvas, c + Vector2(-9.0, -2.0), 17.0, 15.0, g[1])
	_ellipse(canvas, c + Vector2(9.0, 0.0), 16.0, 14.0, g[1])
	_ellipse(canvas, c + Vector2(-6.0, -10.0), 10.0, 8.0, g[2])
	_ellipse(canvas, c + Vector2(8.0, -6.0), 6.0, 5.0, g[2])

## A glass bus shelter with a bench, an advert panel and the stop's flag.
static func draw_bus_stop(canvas: CanvasItem, p: Vector2, title: String, accent: Color, font: Font) -> void:
	var x0 := p.x - 56.0
	# Roof.
	canvas.draw_rect(Rect2(Vector2(x0 - 4.0, p.y - 80.0), Vector2(120.0, 8.0)), Color("3a4148"), true)
	canvas.draw_rect(Rect2(Vector2(x0 - 4.0, p.y - 80.0), Vector2(120.0, 2.0)), Color("6d7780"), true)
	# Back glass.
	canvas.draw_rect(Rect2(Vector2(x0, p.y - 72.0), Vector2(112.0, 58.0)), Color(0.62, 0.78, 0.86, 0.35), true)
	canvas.draw_rect(Rect2(Vector2(x0 + 6.0, p.y - 70.0), Vector2(10.0, 54.0)), Color(1.0, 1.0, 1.0, 0.18), true)
	# Posts.
	for px: float in [x0, x0 + 110.0]:
		canvas.draw_rect(Rect2(Vector2(px, p.y - 72.0), Vector2(3.0, 70.0)), Color("3a4148"), true)
	# Advert panel at the right end, lit.
	canvas.draw_rect(Rect2(Vector2(x0 + 78.0, p.y - 68.0), Vector2(30.0, 50.0)), Color("e8eef0"), true)
	canvas.draw_rect(Rect2(Vector2(x0 + 81.0, p.y - 65.0), Vector2(24.0, 30.0)), accent, true)
	canvas.draw_rect(Rect2(Vector2(x0 + 81.0, p.y - 32.0), Vector2(24.0, 4.0)), accent.darkened(0.3), true)
	# Bench.
	canvas.draw_rect(Rect2(Vector2(x0 + 10.0, p.y - 26.0), Vector2(62.0, 6.0)), Color("8a6a48"), true)
	canvas.draw_rect(Rect2(Vector2(x0 + 14.0, p.y - 20.0), Vector2(3.0, 14.0)), IRON, true)
	canvas.draw_rect(Rect2(Vector2(x0 + 65.0, p.y - 20.0), Vector2(3.0, 14.0)), IRON, true)
	# The stop flag on its pole.
	var fx := x0 + 126.0
	canvas.draw_rect(Rect2(Vector2(fx, p.y - 92.0), Vector2(3.0, 90.0)), Color("6d7780"), true)
	canvas.draw_rect(Rect2(Vector2(fx - 9.0, p.y - 94.0), Vector2(22.0, 22.0)), accent, true)
	canvas.draw_string(font, Vector2(fx - 9.0, p.y - 79.0), "BUS", HORIZONTAL_ALIGNMENT_CENTER, 22.0, 9, Color.WHITE)
	if title != "":
		canvas.draw_rect(Rect2(Vector2(x0 + 4.0, p.y - 79.0), Vector2(70.0, 6.0)), accent.darkened(0.2), true)
		canvas.draw_string(font, Vector2(x0 + 4.0, p.y - 74.0), title, HORIZONTAL_ALIGNMENT_CENTER, 70.0, 7, Color.WHITE)

## Signals on a corner: a pole with the head facing the street it guards,
## and a walk signal. They cycle; cross=true runs opposite to its pair.
static func draw_traffic_light(canvas: CanvasItem, p: Vector2, flip: bool, cross: bool, t: float) -> void:
	var phase := fmod(t + (6.0 if cross else 0.0), 12.0)
	var state := 0 if phase < 5.0 else (1 if phase < 6.0 else 2)  # green, amber, red
	canvas.draw_rect(Rect2(p + Vector2(-2.0, -96.0), Vector2(4.0, 96.0)), Color("3a3f44"), true)
	canvas.draw_rect(Rect2(p + Vector2(-2.0, -96.0), Vector2(1.0, 96.0)), Color("6a7177"), true)
	var arm := -1.0 if flip else 1.0
	var hx := p.x + arm * 18.0
	canvas.draw_rect(Rect2(Vector2(minf(p.x, hx), p.y - 94.0), Vector2(18.0, 3.0)), Color("3a3f44"), true)
	var head := Rect2(Vector2(hx - 7.0, p.y - 100.0), Vector2(14.0, 34.0))
	canvas.draw_rect(head, Color("22262a"), true)
	canvas.draw_rect(Rect2(head.position, Vector2(14.0, 2.0)), Color("4a5056"), true)
	var lamps := [Color("ff4a3d"), Color("ffb02e"), Color("4fe07a")]
	for k in range(3):
		var on := (k == 0 and state == 2) or (k == 1 and state == 1) or (k == 2 and state == 0)
		var c: Color = lamps[k] if on else (lamps[k] as Color).darkened(0.75)
		_ellipse(canvas, Vector2(hx, head.position.y + 6.0 + float(k) * 10.0), 4.0, 4.0, c, 10)
		if on:
			_ellipse(canvas, Vector2(hx, head.position.y + 6.0 + float(k) * 10.0), 8.0, 8.0, Color(c.r, c.g, c.b, 0.18), 12)
	# The walk signal on the pole.
	var ped := Rect2(p + Vector2(-6.0 if not flip else -6.0, -56.0), Vector2(12.0, 12.0))
	canvas.draw_rect(ped, Color("22262a"), true)
	var walk := state == 2
	canvas.draw_rect(Rect2(ped.position + Vector2(4.0, 2.0), Vector2(4.0, 8.0)), Color("e8f4ff") if walk else Color("ff7a3d"), true)

static func draw_hydrant(canvas: CanvasItem, p: Vector2) -> void:
	_ellipse(canvas, p + Vector2(3.0, 0.0), 9.0, 3.0, Color(0.04, 0.07, 0.08, 0.22))
	canvas.draw_rect(Rect2(p + Vector2(-5.0, -18.0), Vector2(10.0, 18.0)), Color("c8332b"), true)
	canvas.draw_rect(Rect2(p + Vector2(-5.0, -18.0), Vector2(3.0, 18.0)), Color("e45a4e"), true)
	canvas.draw_rect(Rect2(p + Vector2(-8.0, -13.0), Vector2(16.0, 4.0)), Color("a32821"), true)
	canvas.draw_rect(Rect2(p + Vector2(-4.0, -22.0), Vector2(8.0, 4.0)), Color("a32821"), true)
	canvas.draw_rect(Rect2(p + Vector2(-6.0, -2.0), Vector2(12.0, 2.0)), Color("7d1f1a"), true)

## A news and coffee kiosk with a striped roof.
static func draw_kiosk(canvas: CanvasItem, p: Vector2, title: String, accent: Color, sd: int, font: Font) -> void:
	var x0 := p.x - 36.0
	canvas.draw_rect(Rect2(Vector2(x0, p.y - 56.0), Vector2(72.0, 54.0)), Color("2f5a46"), true)
	canvas.draw_rect(Rect2(Vector2(x0, p.y - 56.0), Vector2(3.0, 54.0)), Color("4a7a62"), true)
	# Hatch with papers and cups on the counter.
	canvas.draw_rect(Rect2(Vector2(x0 + 8.0, p.y - 50.0), Vector2(56.0, 26.0)), Color("1e2a26"), true)
	canvas.draw_rect(Rect2(Vector2(x0 + 6.0, p.y - 24.0), Vector2(60.0, 4.0)), Color("c9b48a"), true)
	for k in range(6):
		var hk := _hash(sd, k, 2)
		canvas.draw_rect(Rect2(Vector2(x0 + 10.0 + float(k) * 9.0, p.y - 46.0 + float(hk % 4)), Vector2(7.0, 10.0)), [Color("e9e3d0"), Color("f2b84b"), Color("7fc4e8"), Color("e56b6b")][hk % 4], true)
	# Roof.
	var roof := PackedVector2Array([Vector2(x0 - 6.0, p.y - 58.0), Vector2(x0 + 78.0, p.y - 58.0), Vector2(x0 + 70.0, p.y - 76.0), Vector2(x0 + 2.0, p.y - 76.0)])
	canvas.draw_colored_polygon(roof, accent)
	for k in range(5):
		var sx := x0 + 2.0 + float(k) * 16.0
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(sx, p.y - 76.0), Vector2(sx + 8.0, p.y - 76.0), Vector2(sx + 6.0, p.y - 58.0), Vector2(sx - 2.0, p.y - 58.0)]), Color("f1ece1"))
	canvas.draw_rect(Rect2(Vector2(x0 + 8.0, p.y - 90.0), Vector2(56.0, 14.0)), Color("1e2a26"), true)
	canvas.draw_string(font, Vector2(x0 + 8.0, p.y - 79.0), title, HORIZONTAL_ALIGNMENT_CENTER, 56.0, 9, Night.lit(Color("f2d064"), 0.8))
	BuildingParts.contact_shadow(canvas, x0, x0 + 72.0, p.y - 1.0, 5.0)

## A metro entrance: stairs going down between railings under a glass
## canopy, and the lit "M" totem beside it.
static func draw_metro(canvas: CanvasItem, p: Vector2, title: String, accent: Color, t: float, font: Font) -> void:
	var well := Rect2(p + Vector2(-50.0, -64.0), Vector2(100.0, 60.0))
	canvas.draw_rect(well.grow(4.0), Color("8d918a"), true)
	canvas.draw_rect(well, Color("2a2f33"), true)
	# Steps, lighter near the top.
	for k in range(8):
		var sy := well.position.y + 4.0 + float(k) * 7.0
		canvas.draw_rect(Rect2(Vector2(well.position.x + 6.0, sy), Vector2(well.size.x - 12.0, 3.0)), Color("9a9e97").darkened(float(k) * 0.08), true)
	# Railings on three sides.
	canvas.draw_rect(Rect2(Vector2(well.position.x - 4.0, well.position.y - 18.0), Vector2(well.size.x + 8.0, 3.0)), Color("3a4148"), true)
	for side: float in [well.position.x - 4.0, well.end.x + 1.0]:
		canvas.draw_rect(Rect2(Vector2(side, well.position.y - 18.0), Vector2(3.0, well.size.y + 14.0)), Color("3a4148"), true)
	var x := well.position.x
	while x <= well.end.x:
		canvas.draw_rect(Rect2(Vector2(x, well.position.y - 16.0), Vector2(2.0, 14.0)), Color("4f575d"), true)
		x += 10.0
	# Glass canopy over the top of the stairs.
	canvas.draw_rect(Rect2(Vector2(well.position.x - 8.0, well.position.y - 34.0), Vector2(well.size.x + 16.0, 10.0)), Color(0.62, 0.8, 0.9, 0.45), true)
	canvas.draw_rect(Rect2(Vector2(well.position.x - 8.0, well.position.y - 36.0), Vector2(well.size.x + 16.0, 3.0)), Color("3a4148"), true)
	canvas.draw_rect(Rect2(Vector2(well.position.x - 6.0, well.position.y - 34.0), Vector2(3.0, 18.0)), Color("3a4148"), true)
	canvas.draw_rect(Rect2(Vector2(well.end.x + 3.0, well.position.y - 34.0), Vector2(3.0, 18.0)), Color("3a4148"), true)
	canvas.draw_string(font, Vector2(well.position.x, well.position.y - 26.0), title, HORIZONTAL_ALIGNMENT_CENTER, well.size.x, 8, Color("1d2a36"))
	# The M totem, glowing.
	var tx := well.position.x - 22.0
	canvas.draw_rect(Rect2(Vector2(tx - 2.0, p.y - 104.0), Vector2(4.0, 100.0)), Color("3a4148"), true)
	var glow := BuildingParts.lamp_glow(t, p.x)
	canvas.draw_rect(Rect2(Vector2(tx - 14.0, p.y - 120.0), Vector2(28.0, 28.0)), Night.lit(accent.lightened(0.1 * glow)), true)
	canvas.draw_rect(Rect2(Vector2(tx - 14.0, p.y - 120.0), Vector2(28.0, 3.0)), accent.lightened(0.45), true)
	canvas.draw_string(font, Vector2(tx - 14.0, p.y - 99.0), "M", HORIZONTAL_ALIGNMENT_CENTER, 28.0, 20, Night.lit(Color.WHITE))

## A lit billboard on a steel frame, standing on the roof.
static func draw_roof_sign(canvas: CanvasItem, roof: Vector2, w: float, text: String, accent: Color, t: float, font: Font) -> void:
	var x0 := roundf(roof.x - w * 0.5)
	var board := Rect2(Vector2(x0, roof.y - 58.0), Vector2(roundf(w), 36.0))
	for k in range(3):
		var lx := x0 + 8.0 + float(k) * (w - 16.0) * 0.5
		canvas.draw_rect(Rect2(Vector2(lx, board.end.y), Vector2(2.0, 22.0)), IRON, true)
	canvas.draw_line(Vector2(x0 + 8.0, board.end.y + 2.0), Vector2(x0 + w * 0.5, roof.y), IRON, 1.0)
	canvas.draw_line(Vector2(x0 + w - 8.0, board.end.y + 2.0), Vector2(x0 + w * 0.5, roof.y), IRON, 1.0)
	canvas.draw_rect(board.grow(2.0), Color("1c2126"), true)
	var glow := BuildingParts.lamp_glow(t, roof.x)
	canvas.draw_rect(board, Night.lit(accent.darkened(0.55)), true)
	canvas.draw_rect(Rect2(board.position, Vector2(board.size.x, 3.0)), Night.lit(accent.lightened(0.2 * glow)), true)
	canvas.draw_string(font, Vector2(board.position.x, board.position.y + 24.0), text, HORIZONTAL_ALIGNMENT_CENTER, board.size.x, 14, Night.lit(accent.lightened(0.35 + 0.15 * glow)))
	# The lamps on the catwalk shining up.
	for k in range(3):
		var lx := board.position.x + 10.0 + float(k) * (board.size.x - 20.0) * 0.5
		canvas.draw_rect(Rect2(Vector2(lx - 3.0, board.end.y + 2.0), Vector2(6.0, 3.0)), Night.lit(Color("d8dcda")), true)
		Night.glow(Vector2(lx, board.end.y), 16.0, Night.LAMP, 0.7)
	Night.sign_glow(board, accent.lightened(0.2), 0.50)

## A neon blade sign hung off the corner of a building: letters stacked
## top to bottom in a glowing tube frame. It buzzes now and then.
static func draw_neon_blade(canvas: CanvasItem, top: Vector2, h: float, text: String, col: Color, sd: int, t: float, font: Font) -> void:
	var n := text.length()
	var hh := minf(h, 18.0 * float(n) + 12.0)
	var r := Rect2(Vector2(top.x - 2.0, top.y), Vector2(22.0, roundf(hh)))
	canvas.draw_rect(Rect2(Vector2(top.x - 6.0, top.y + 6.0), Vector2(6.0, 2.0)), IRON, true)
	canvas.draw_rect(Rect2(Vector2(top.x - 6.0, r.end.y - 8.0), Vector2(6.0, 2.0)), IRON, true)
	canvas.draw_rect(r, Color("161a1f"), true)
	# Flicker: mostly on, a short stutter every few seconds.
	var ph := fmod(t * 1.7 + float(sd % 13), 9.0)
	var on := not (ph > 8.2 and fmod(t * 20.0, 2.0) < 1.0)
	var c := Night.lit(col) if on else col.darkened(0.6)
	if on and Night.on():
		Night.halo(r.get_center(), r.size + Vector2(70.0, 60.0), col, 0.62)
		Night.pool(Vector2(r.get_center().x, r.end.y + GROUND_H + 18.0), Vector2(150.0, 56.0), col, 0.42)
	canvas.draw_rect(r.grow(3.0), Color(c.r, c.g, c.b, 0.16 if on else 0.04), true)
	canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, 2.0)), c, true)
	canvas.draw_rect(Rect2(Vector2(r.position.x, r.end.y - 2.0), Vector2(r.size.x, 2.0)), c, true)
	canvas.draw_rect(Rect2(r.position, Vector2(2.0, r.size.y)), c, true)
	canvas.draw_rect(Rect2(Vector2(r.end.x - 2.0, r.position.y), Vector2(2.0, r.size.y)), c, true)
	var step := (r.size.y - 8.0) / float(maxi(1, n))
	for i in range(n):
		canvas.draw_string(font, Vector2(r.position.x, r.position.y + 4.0 + step * (float(i) + 0.8)), text.substr(i, 1), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Night.lit(col.lightened(0.45)) if on else c)

## Tables and parasols outside a cafe, a chair either side of each.
static func draw_cafe_tables(canvas: CanvasItem, p: Vector2, n: int, accent: Color, sd: int) -> void:
	for k in range(n):
		var c := p + Vector2(float(k) * 52.0, 0.0)
		_ellipse(canvas, c + Vector2(6.0, 0.0), 22.0, 5.0, Color(0.04, 0.07, 0.08, 0.2))
		for side: float in [-1.0, 1.0]:
			canvas.draw_rect(Rect2(c + Vector2(side * 14.0 - 4.0, -14.0), Vector2(8.0, 3.0)), Color("6b4b33"), true)
			canvas.draw_rect(Rect2(c + Vector2(side * 14.0 - 4.0, -11.0), Vector2(2.0, 10.0)), IRON, true)
			canvas.draw_rect(Rect2(c + Vector2(side * 14.0 + 2.0, -11.0), Vector2(2.0, 10.0)), IRON, true)
			canvas.draw_rect(Rect2(c + Vector2(side * 14.0 + (2.0 if side > 0 else -4.0), -24.0), Vector2(2.0, 12.0)), Color("6b4b33"), true)
		canvas.draw_rect(Rect2(c + Vector2(-1.0, -50.0), Vector2(2.0, 48.0)), Color("d8dcda"), true)
		canvas.draw_rect(Rect2(c + Vector2(-10.0, -20.0), Vector2(20.0, 3.0)), Color("e9e3d0"), true)
		canvas.draw_rect(Rect2(c + Vector2(-2.0, -17.0), Vector2(4.0, 15.0)), IRON, true)
		var cup := [Color("f2b84b"), Color("ffffff"), Color("e56b6b")][(sd + k) % 3] as Color
		canvas.draw_rect(Rect2(c + Vector2(-6.0, -24.0), Vector2(4.0, 4.0)), cup, true)
		var col := accent if (sd + k) % 2 == 0 else Color("f1ece1")
		canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-26.0, -46.0), c + Vector2(0.0, -60.0), c + Vector2(26.0, -46.0)]), col)
		canvas.draw_rect(Rect2(c + Vector2(-26.0, -46.0), Vector2(52.0, 3.0)), col.darkened(0.3), true)

## Green street-name blades crossed on a pole.
static func draw_street_sign(canvas: CanvasItem, p: Vector2, a: String, b: String, font: Font) -> void:
	canvas.draw_rect(Rect2(p + Vector2(-2.0, -86.0), Vector2(4.0, 86.0)), Color("4f575d"), true)
	canvas.draw_rect(Rect2(p + Vector2(-2.0, -86.0), Vector2(1.0, 86.0)), Color("7a838a"), true)
	var green := Color("1f6b3e")
	var ra := Rect2(p + Vector2(-52.0, -96.0), Vector2(104.0, 14.0))
	canvas.draw_rect(ra.grow(1.0), Color("e9ecef"), true)
	canvas.draw_rect(ra, green, true)
	canvas.draw_string(font, Vector2(ra.position.x, ra.position.y + 11.0), a, HORIZONTAL_ALIGNMENT_CENTER, ra.size.x, 10, Night.lit(Color.WHITE, 0.8))
	if b != "":
		var rb := Rect2(p + Vector2(-26.0, -80.0), Vector2(52.0, 12.0))
		canvas.draw_rect(rb.grow(1.0), Color("e9ecef"), true)
		canvas.draw_rect(rb, green.darkened(0.15), true)
		canvas.draw_string(font, Vector2(rb.position.x, rb.position.y + 10.0), b, HORIZONTAL_ALIGNMENT_CENTER, rb.size.x, 8, Night.lit(Color.WHITE, 0.8))
