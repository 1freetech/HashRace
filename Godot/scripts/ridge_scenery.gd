extends RefCounted

# v0.194 Partner Ridge set pieces on HQ City's scale (a person is 80x120, a
# partner office 228 wide). Same contract as port_scenery.gd and
# grid_scenery.gd: footprint() gives a piece's collision, the area kept free
# of trees, its shadow and the rect used for culling; draw() paints it
# standing on its base point so region_map.gd depth-sorts it with the
# player. Flat pieces (lily pads, the court) sort under everything.

const VehicleScale = preload("res://scripts/vehicle_scale.gd")
const GridScenery = preload("res://scripts/grid_scenery.gd")
const BuildingParts = preload("res://scripts/building_parts.gd")

const KINDS: Array = ["glass_tower", "fab_hall", "water_tower", "mech_tower", "bull", "loop", "gazebo", "boat", "ducks",
	"reeds", "lily", "bus_stop", "bike_rack", "food_truck", "logo_sign", "atm", "court", "hoop", "picnic", "parked",
	"trail_sign", "telescope"]
const FLAT := -100000.0
const SHADOW := Color(0.04, 0.07, 0.08, 0.26)
## Curtain-wall glass: [deep colour at street level, sky reflected up top].
const GLASS := {
	"blue": [Color("24496e"), Color("8fc4ea")],
	"teal": [Color("1a5660"), Color("86d0cf")],
	"green": [Color("24583f"), Color("9ad6b4")],
}
const STEEL := Color("c9d0d4")
const BRONZE := Color("7a5a32")
const SKIN: Array = [Color("f1c7a0"), Color("c98d5f"), Color("8a5a3a"), Color("e8b48a")]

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

static func _ellipse_ring(canvas: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, width: float, n: int = 20) -> void:
	var pts := PackedVector2Array()
	for i in range(n + 1):
		var a := float(i) / float(n) * TAU
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	canvas.draw_polyline(pts, col, width)

# ---------------------------------------------------------------------------
# Footprints
# ---------------------------------------------------------------------------

## {"vis", "solids", "shadow", "avoid", "sort"} like the port's pieces.
static func footprint(d: Dictionary) -> Dictionary:
	var p: Vector2 = (d["pos"] as Vector2).round()
	var kind := String(d["kind"])
	var vis := Rect2(p - Vector2(40.0, 80.0), Vector2(80.0, 84.0))
	var solids: Array = []
	var shadow := Rect2()
	var avoid := Rect2()
	var sort := p.y
	match kind:
		"glass_tower":
			var w := float(d.get("w", 200.0))
			var h := float(d.get("h", 400.0))
			var x0 := p.x - w * 0.5
			vis = Rect2(Vector2(x0 - 30.0, p.y - h - 80.0), Vector2(w + 76.0, h + 84.0))
			solids.append(Rect2(Vector2(x0 - 18.0, p.y - 34.0), Vector2(w + 36.0, 32.0)))
			shadow = Rect2(Vector2(x0, p.y - h), Vector2(w, h))
			avoid = Rect2(Vector2(x0 - 40.0, p.y - 140.0), Vector2(w + 80.0, 160.0))
		"fab_hall":
			var w := float(d.get("w", 540.0))
			var h := float(d.get("wall", 110.0)) + float(d.get("roof", 100.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 10.0, p.y - h - 60.0), Vector2(w + 20.0, h + 64.0))
			solids.append(Rect2(Vector2(p.x - w * 0.5, p.y - h * 0.56), Vector2(w, h * 0.56 - 4.0)))
			shadow = Rect2(Vector2(p.x - w * 0.5, p.y - h), Vector2(w, h))
			avoid = vis.grow(18.0)
		"water_tower":
			var h := float(d.get("h", 220.0))
			vis = Rect2(p + Vector2(-60.0, -h - 40.0), Vector2(130.0, h + 44.0))
			solids.append(Rect2(p + Vector2(-48.0, -12.0), Vector2(96.0, 10.0)))
			avoid = Rect2(p + Vector2(-70.0, -90.0), Vector2(140.0, 110.0))
		"mech_tower":
			var w := 110.0 * float(int(d.get("cells", 2)))
			vis = Rect2(Vector2(p.x - w * 0.5 - 8.0, p.y - 260.0), Vector2(w + 90.0, 264.0))
			solids.append(Rect2(Vector2(p.x - w * 0.5, p.y - 44.0), Vector2(w, 42.0)))
			shadow = Rect2(Vector2(p.x - w * 0.5, p.y - 112.0), Vector2(w, 112.0))
			avoid = Rect2(Vector2(p.x - w * 0.5 - 20.0, p.y - 130.0), Vector2(w + 40.0, 150.0))
		"bull":
			vis = Rect2(p + Vector2(-84.0, -118.0), Vector2(168.0, 122.0))
			solids.append(Rect2(p + Vector2(-72.0, -30.0), Vector2(144.0, 28.0)))
			shadow = Rect2(p + Vector2(-64.0, -100.0), Vector2(128.0, 100.0))
			avoid = vis.grow(14.0)
		"loop":
			vis = Rect2(p + Vector2(-72.0, -150.0), Vector2(144.0, 154.0))
			solids.append(Rect2(p + Vector2(-38.0, -16.0), Vector2(76.0, 14.0)))
			shadow = Rect2(p + Vector2(-40.0, -130.0), Vector2(80.0, 130.0))
			avoid = vis.grow(14.0)
		"gazebo":
			vis = Rect2(p + Vector2(-96.0, -176.0), Vector2(192.0, 180.0))
			solids.append(Rect2(p + Vector2(-80.0, -58.0), Vector2(160.0, 56.0)))
			shadow = Rect2(p + Vector2(-82.0, -170.0), Vector2(164.0, 170.0))
			avoid = vis.grow(16.0)
		"boat":
			vis = Rect2(p + Vector2(-190.0, -110.0), Vector2(380.0, 136.0))
		"ducks":
			vis = Rect2(p + Vector2(-160.0, -70.0), Vector2(320.0, 130.0))
		"reeds":
			vis = Rect2(p + Vector2(-34.0, -66.0), Vector2(68.0, 70.0))
		"lily":
			vis = Rect2(p + Vector2(-44.0, -22.0), Vector2(88.0, 34.0))
			sort = FLAT
		"bus_stop":
			vis = Rect2(p + Vector2(-80.0, -128.0), Vector2(160.0, 132.0))
			solids.append(Rect2(p + Vector2(-66.0, -44.0), Vector2(132.0, 16.0)))
			shadow = Rect2(p + Vector2(-64.0, -100.0), Vector2(128.0, 100.0))
			avoid = vis.grow(14.0)
		"bike_rack":
			var n := int(d.get("n", 4))
			vis = Rect2(p + Vector2(-14.0, -44.0), Vector2(float(n) * 28.0 + 30.0, 48.0))
			solids.append(Rect2(p + Vector2(-10.0, -14.0), Vector2(float(n) * 28.0 + 20.0, 12.0)))
			avoid = vis.grow(10.0)
		"food_truck":
			vis = Rect2(p + Vector2(-100.0, -126.0), Vector2(200.0, 130.0))
			solids.append(Rect2(p + Vector2(-88.0, -32.0), Vector2(176.0, 30.0)))
			shadow = Rect2(p + Vector2(-88.0, -88.0), Vector2(176.0, 88.0))
			avoid = vis.grow(16.0)
		"logo_sign":
			vis = Rect2(p + Vector2(-76.0, -40.0), Vector2(142.0, 44.0))
			solids.append(Rect2(p + Vector2(-62.0, -10.0), Vector2(124.0, 8.0)))
			avoid = vis.grow(12.0)
		"atm":
			vis = Rect2(p + Vector2(-24.0, -90.0), Vector2(48.0, 94.0))
			solids.append(Rect2(p + Vector2(-18.0, -12.0), Vector2(36.0, 10.0)))
			avoid = vis.grow(10.0)
		"court":
			var size: Vector2 = d.get("size", Vector2(260.0, 170.0))
			vis = Rect2(p, size)
			sort = FLAT
		"hoop":
			vis = Rect2(p + Vector2(-40.0, -156.0), Vector2(80.0, 160.0))
			solids.append(Rect2(p + Vector2(-6.0, -8.0), Vector2(12.0, 8.0)))
		"picnic":
			vis = Rect2(p + Vector2(-60.0, -96.0), Vector2(120.0, 100.0))
			solids.append(Rect2(p + Vector2(-46.0, -36.0), Vector2(92.0, 32.0)))
			avoid = vis.grow(12.0)
		"parked":
			var l := GridScenery.vehicle_len(String(d.get("vehicle", "car")))
			var ts := VehicleScale.SCALE
			vis = Rect2(p + Vector2(-l * 0.5 - 8.0 * ts, -84.0 * ts), Vector2(l + 16.0 * ts, 88.0 * ts))
			solids.append(Rect2(p + Vector2(-l * 0.5, -26.0 * ts), Vector2(l, 24.0 * ts)))
			avoid = vis.grow(12.0)
		"trail_sign":
			vis = Rect2(p + Vector2(-56.0, -96.0), Vector2(112.0, 100.0))
			for sx: float in [-40.0, 34.0]:
				solids.append(Rect2(p + Vector2(sx - 2.0, -8.0), Vector2(10.0, 8.0)))
			avoid = vis.grow(12.0)
		"telescope":
			vis = Rect2(p + Vector2(-22.0, -74.0), Vector2(44.0, 78.0))
			solids.append(Rect2(p + Vector2(-8.0, -8.0), Vector2(16.0, 8.0)))
	return {"vis": vis, "solids": solids, "shadow": shadow, "avoid": avoid, "sort": sort}

static func draw(canvas: CanvasItem, d: Dictionary, t: float, font: Font) -> void:
	var p: Vector2 = (d["pos"] as Vector2).round()
	var sd := int(d.get("sd", 1))
	match String(d["kind"]):
		"glass_tower":
			draw_glass_tower(canvas, p, float(d.get("w", 200.0)), float(d.get("h", 400.0)), String(d.get("style", "flat")),
				String(d.get("glass", "blue")), String(d.get("name", "")), t, font)
		"fab_hall":
			draw_fab_hall(canvas, p, float(d.get("w", 540.0)), float(d.get("wall", 110.0)), float(d.get("roof", 100.0)), String(d.get("name", "")), t, font)
		"water_tower":
			draw_water_tower(canvas, p, float(d.get("h", 220.0)), String(d.get("name", "")), Color(d.get("accent", Color("8fd3ff"))), t, font)
		"mech_tower":
			draw_mech_tower(canvas, p, int(d.get("cells", 2)), t)
		"bull":
			draw_bull(canvas, p, bool(d.get("flip", false)), font)
		"loop":
			draw_loop(canvas, p, t)
		"gazebo":
			draw_gazebo(canvas, p)
		"boat":
			draw_boat(canvas, p, t, Color(d.get("color", Color("e8563a"))), sd)
		"ducks":
			draw_ducks(canvas, p, t, int(d.get("n", 5)), sd)
		"reeds":
			draw_reeds(canvas, p, t, sd)
		"lily":
			draw_lily(canvas, p, sd)
		"bus_stop":
			draw_bus_stop(canvas, p, String(d.get("name", "R2")), t, font)
		"bike_rack":
			draw_bike_rack(canvas, p, int(d.get("n", 4)), sd)
		"food_truck":
			draw_food_truck(canvas, p, String(d.get("name", "")), t, font)
		"logo_sign":
			draw_logo_sign(canvas, p, String(d.get("name", "")), String(d.get("sector", "")), Color(d.get("accent", Color("8fd3ff"))), bool(d.get("signed", false)), font)
		"atm":
			draw_atm(canvas, p, t, font)
		"court":
			draw_court(canvas, Rect2(p, d.get("size", Vector2(260.0, 170.0))), Color(d.get("color", Color("3f7f6a"))))
		"hoop":
			draw_hoop(canvas, p)
		"picnic":
			draw_picnic(canvas, p, Color(d.get("umbrella", Color(0.0, 0.0, 0.0, 0.0))))
		"parked":
			var vk := String(d.get("vehicle", "car"))
			GridScenery.draw_road_vehicle(canvas, p, bool(d.get("right", true)), vk, Color(d.get("color", GridScenery.vehicle_color(vk, sd))), 0.0, false)
		"trail_sign":
			draw_trail_sign(canvas, p, String(d.get("name", "")), String(d.get("line", "")), font)
		"telescope":
			draw_telescope(canvas, p)

# ---------------------------------------------------------------------------
# Ridge Center: glass towers
# ---------------------------------------------------------------------------

## A glass office tower: a stone podium with a lobby, then a curtain wall of
## floors that darkens toward the street and reflects sky near the top, with
## a few lit offices and sliding reflections. style shapes the crown:
## "flat", "stepped" (setbacks), "slant" (a sloped top) or "spire".
static func draw_glass_tower(canvas: CanvasItem, base: Vector2, w: float, h: float, style: String, glass: String, title: String, t: float, font: Font) -> void:
	var p := base.round()
	var x0 := roundf(p.x - w * 0.5)
	var pal: Array = GLASS.get(glass, GLASS["blue"])
	var deep: Color = pal[0]
	var sky: Color = pal[1]
	var pod_h := 46.0
	var bottom := p.y - pod_h
	var top := p.y - h
	var floor_h := 14.0
	var ncols := maxi(4, int(roundf(w / 16.0)))
	var cw := w / float(ncols)
	# The crown: how far each column's top sits below the tower's top.
	var tops: Array = []
	for c in range(ncols):
		var xf := (float(c) + 0.5) / float(ncols)
		var off := 0.0
		match style:
			"slant":
				off = floorf(xf * 7.0) * floor_h
			"stepped":
				if xf < 0.15 or xf > 0.85:
					off = floor_h * 6.0
				elif xf < 0.3 or xf > 0.7:
					off = floor_h * 3.0
			"spire":
				if xf < 0.22 or xf > 0.78:
					off = floor_h * 4.0
		tops.append(top + off)
	# Floors, row by row, in runs of columns that reach that high.
	var y := top
	var row := 0
	while y < bottom - 1.0:
		var f := clampf((y - top) / maxf(1.0, bottom - top), 0.0, 1.0)
		var glass_col := sky.lerp(deep, clampf(f * 1.15, 0.0, 1.0))
		var hh := minf(floor_h, bottom - y)
		var c := 0
		while c < ncols:
			if float(tops[c]) > y + 0.5:
				c += 1
				continue
			var c1 := c
			while c1 < ncols and float(tops[c1]) <= y + 0.5:
				c1 += 1
			var run := Rect2(Vector2(roundf(x0 + float(c) * cw), y), Vector2(roundf(float(c1 - c) * cw), hh))
			# Each run of glass catches more sky at the lit (left) end.
			var rp := PackedVector2Array([run.position, Vector2(run.end.x, run.position.y), run.end, Vector2(run.position.x, run.end.y)])
			canvas.draw_polygon(rp, PackedColorArray([glass_col.lightened(0.10), glass_col.darkened(0.10), glass_col.darkened(0.16), glass_col.lightened(0.04)]))
			# Blinds drawn part way down in some offices.
			for b in range(c, c1):
				var hb := _hash(b, row, int(p.x) + 7)
				if hb % 7 == 0 and hh > 8.0:
					canvas.draw_rect(Rect2(Vector2(roundf(x0 + float(b) * cw) + 1.0, y + 1.0), Vector2(roundf(cw) - 2.0, float(3 + hb % 5))), Color(0.86, 0.88, 0.86, 0.35), true)
			# Two reflections sliding across the glass, one floor at a time.
			for k in range(2):
				var sx := x0 - w * 0.4 + fmod(float(row) * 6.0 + float(k) * w * 0.9 + t * 4.0 + p.x, w * 1.8)
				# A sliver of a last floor gets no streak (no negative height).
				var streak := Rect2(Vector2(roundf(sx), y), Vector2(14.0 + float(k) * 8.0, maxf(0.0, hh - 3.0))).intersection(run)
				if streak.size.x > 0.0:
					canvas.draw_rect(streak, Color(1.0, 1.0, 1.0, 0.13), true)
			canvas.draw_rect(Rect2(Vector2(run.position.x, y + hh - 3.0), Vector2(run.size.x, 3.0)), deep.darkened(0.45), true)
			c = c1
		# A few offices with the lights on.
		for k in range(ncols):
			if float(tops[k]) <= y + 0.5 and _hash(k, row, int(p.x)) % 19 == 0:
				canvas.draw_rect(Rect2(Vector2(roundf(x0 + float(k) * cw) + 2.0, y + 2.0), Vector2(roundf(cw) - 4.0, maxf(0.0, hh - 6.0))), Color(1.0, 0.9, 0.62, 0.45), true)
		y += floor_h
		row += 1
	# Mullions, the shaded far edge, and the roof caps.
	for c in range(ncols + 1):
		var mx := roundf(x0 + float(c) * cw)
		var mt: float = tops[mini(c, ncols - 1)]
		if c > 0:
			mt = minf(mt, float(tops[c - 1])) if c < ncols else float(tops[c - 1])
		canvas.draw_rect(Rect2(Vector2(mx, mt), Vector2(1.0, bottom - mt)), Color(sky.r, sky.g, sky.b, 0.35), true)
	canvas.draw_rect(Rect2(Vector2(x0 + w - 8.0, top), Vector2(8.0, bottom - top)), Color(0.0, 0.0, 0.0, 0.16), true)
	canvas.draw_rect(Rect2(Vector2(x0, top), Vector2(2.0, bottom - top)), Color(1.0, 1.0, 1.0, 0.18), true)
	for c in range(ncols):
		var ct: float = tops[c]
		canvas.draw_rect(Rect2(Vector2(roundf(x0 + float(c) * cw), ct - 4.0), Vector2(ceilf(cw), 4.0)), Color("d7dbdc"), true)
	# v0.206 A window-cleaning cradle that creeps down the facade on its
	# cables, from the roof davit.
	var gcol := mini(1, ncols - 1)
	var gx := roundf(x0 + cw * float(gcol))
	var gtop: float = tops[gcol]
	var gy := roundf(gtop + 20.0 + fmod(t * 3.0 + p.x, maxf(1.0, (bottom - gtop) * 0.6)))
	canvas.draw_line(Vector2(gx + 2.0, gtop - 6.0), Vector2(gx + 2.0, gy), Color(0.2, 0.22, 0.24, 0.7), 1.0)
	canvas.draw_line(Vector2(gx + 26.0, gtop - 6.0), Vector2(gx + 26.0, gy), Color(0.2, 0.22, 0.24, 0.7), 1.0)
	canvas.draw_rect(Rect2(Vector2(gx - 2.0, gtop - 10.0), Vector2(32.0, 4.0)), Color("6a7378"), true)
	canvas.draw_rect(Rect2(Vector2(gx, gy), Vector2(28.0, 7.0)), Color("e0b12a"), true)
	canvas.draw_rect(Rect2(Vector2(gx, gy), Vector2(28.0, 2.0)), Color("f2d064"), true)
	canvas.draw_rect(Rect2(Vector2(gx + 6.0, gy - 6.0), Vector2(4.0, 6.0)), Color("ff7a1a"), true)
	canvas.draw_circle(Vector2(gx + 8.0, gy - 8.0), 2.0, Color("f2f2ec"))
	# Crown details.
	var peak: float = tops[ncols / 2]
	match style:
		"spire":
			var sp := PackedVector2Array([Vector2(p.x - 10.0, peak - 4.0), Vector2(p.x + 10.0, peak - 4.0), Vector2(p.x + 2.0, peak - 70.0), Vector2(p.x - 2.0, peak - 70.0)])
			canvas.draw_colored_polygon(sp, Color("b9c0c4"))
			canvas.draw_rect(Rect2(Vector2(p.x + 1.0, peak - 70.0), Vector2(1.0, 66.0)), Color("7d868b"), true)
			canvas.draw_circle(Vector2(p.x, peak - 72.0), 3.0, Color("ff3b2a") if fmod(t, 1.4) < 0.5 else Color("6a1a14"))
		"stepped":
			canvas.draw_rect(Rect2(Vector2(p.x - 22.0, peak - 18.0), Vector2(44.0, 14.0)), Color("8d969b"), true)
			canvas.draw_rect(Rect2(Vector2(p.x - 1.0, peak - 58.0), Vector2(2.0, 40.0)), Color("5a6066"), true)
			canvas.draw_circle(Vector2(p.x, peak - 60.0), 2.0, Color("ff3b2a") if fmod(t + 0.7, 1.4) < 0.5 else Color("6a1a14"))
		"slant":
			var hi: float = tops[0]
			var lo: float = tops[ncols - 1]
			canvas.draw_line(Vector2(x0, hi - 4.0), Vector2(x0 + w, lo - 4.0), Color(1.0, 1.0, 1.0, 0.55), 2.0)
		_:
			canvas.draw_rect(Rect2(Vector2(x0 + 16.0, peak - 16.0), Vector2(40.0, 12.0)), Color("8d969b"), true)
			canvas.draw_rect(Rect2(Vector2(x0 + w - 60.0, peak - 14.0), Vector2(30.0, 10.0)), Color("8d969b"), true)
	# Name band high on the facade.
	if title != "":
		var band_w := minf(w - 24.0, font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 20.0)
		var band := Rect2(Vector2(roundf(p.x - band_w * 0.5), peak + floor_h * 2.0 + 2.0), Vector2(roundf(band_w), 18.0))
		canvas.draw_rect(band, Color(0.04, 0.08, 0.12, 0.85), true)
		canvas.draw_string(font, Vector2(band.position.x, band.position.y + 13.0), title, HORIZONTAL_ALIGNMENT_CENTER, band.size.x, 12, sky.lightened(0.25))
	# Podium: stone, a lit lobby behind glass doors, a canopy, planters.
	var pod := Rect2(Vector2(x0 - 18.0, bottom), Vector2(w + 36.0, pod_h))
	canvas.draw_rect(pod, Color("cfc9bb"), true)
	canvas.draw_rect(Rect2(pod.position, Vector2(pod.size.x, 4.0)), Color("e4dfd3"), true)
	canvas.draw_rect(Rect2(Vector2(pod.end.x - 8.0, pod.position.y), Vector2(8.0, pod_h)), Color("b3ad9f"), true)
	var lobby := Rect2(Vector2(x0 + 8.0, bottom + 10.0), Vector2(w - 16.0, pod_h - 14.0))
	canvas.draw_rect(lobby, Color("2b3a46"), true)
	canvas.draw_rect(Rect2(lobby.position, Vector2(lobby.size.x, 8.0)), Color(1.0, 0.88, 0.6, 0.35), true)
	var mx2 := lobby.position.x + 18.0
	while mx2 < lobby.end.x - 4.0:
		canvas.draw_rect(Rect2(Vector2(mx2, lobby.position.y), Vector2(2.0, lobby.size.y)), Color("8e979b"), true)
		mx2 += 20.0
	var doors := Rect2(Vector2(p.x - 22.0, p.y - 34.0), Vector2(44.0, 34.0))
	canvas.draw_rect(doors, Color("405868"), true)
	canvas.draw_rect(Rect2(Vector2(p.x - 1.0, doors.position.y), Vector2(2.0, doors.size.y)), Color("c9d0d4"), true)
	canvas.draw_rect(Rect2(Vector2(p.x - 40.0, p.y - 42.0), Vector2(80.0, 6.0)), Color("33393f"), true)
	canvas.draw_rect(Rect2(Vector2(p.x - 40.0, p.y - 42.0), Vector2(80.0, 2.0)), Color("6a7378"), true)
	for side: float in [-1.0, 1.0]:
		var pl := Rect2(Vector2(roundf(p.x + side * 56.0 - 12.0), p.y - 14.0), Vector2(24.0, 12.0))
		canvas.draw_rect(pl, Color("8f8a7c"), true)
		canvas.draw_circle(pl.get_center() + Vector2(0.0, -8.0), 10.0, Color("4f8a3a"))
		canvas.draw_circle(pl.get_center() + Vector2(-3.0, -11.0), 5.0, Color("6aa84f"))
	canvas.draw_rect(Rect2(Vector2(x0 - 22.0, p.y - 3.0), Vector2(w + 44.0, 4.0)), Color("9c978a"), true)
	# v0.206 Stone joints, the podium's wash and shadow, the lit lobby
	# glass, a revolving door and lamps either side.
	var jx := pod.position.x + 12.0
	while jx < pod.end.x - 10.0:
		if jx < lobby.position.x - 2.0 or jx > lobby.end.x + 2.0:
			canvas.draw_rect(Rect2(Vector2(jx, pod.position.y + 4.0), Vector2(1.0, pod_h - 8.0)), Color("b9b3a4"), true)
		jx += 24.0
	canvas.draw_rect(Rect2(Vector2(pod.position.x, pod.position.y + 20.0), Vector2(lobby.position.x - pod.position.x, 1.0)), Color("b9b3a4"), true)
	canvas.draw_rect(Rect2(Vector2(lobby.end.x, pod.position.y + 20.0), Vector2(pod.end.x - lobby.end.x, 1.0)), Color("b9b3a4"), true)
	BuildingParts.wall_wash(canvas, pod, 0.08, 0.14)
	BuildingParts.eave_shadow(canvas, pod.position.x, pod.end.x, pod.position.y, 6.0)
	var rv := Rect2(Vector2(p.x - 16.0, p.y - 30.0), Vector2(32.0, 30.0))
	canvas.draw_rect(rv, Color("2b3a46"), true)
	canvas.draw_rect(Rect2(rv.position, Vector2(rv.size.x, 3.0)), Color("c9d0d4"), true)
	var turn := fmod(t * 0.6, 1.0)
	for k in range(3):
		var fx := fmod(turn + float(k) / 3.0, 1.0)
		var vx := roundf(rv.position.x + 2.0 + (rv.size.x - 4.0) * (0.5 - 0.5 * cos(fx * PI)))
		canvas.draw_rect(Rect2(Vector2(vx, rv.position.y + 3.0), Vector2(1.0, rv.size.y - 3.0)), Color(0.86, 0.9, 0.92, 0.7), true)
	canvas.draw_rect(Rect2(Vector2(rv.position.x + 4.0, rv.position.y + 6.0), Vector2(rv.size.x - 8.0, 8.0)), Color(1.0, 0.88, 0.6, 0.18), true)
	BuildingParts.wall_lamp(canvas, Vector2(p.x - 30.0, p.y - 30.0), t, 26.0, 0.0)
	BuildingParts.wall_lamp(canvas, Vector2(p.x + 30.0, p.y - 30.0), t, 26.0, 1.0)
	BuildingParts.contact_shadow(canvas, pod.position.x, pod.end.x, p.y, 8.0)

# ---------------------------------------------------------------------------
# Silicon Campus and the Cooling Lab
# ---------------------------------------------------------------------------

## A semiconductor fab: a long cleanroom block seen from above and in
## front, its roof crowded with air handlers whose fans turn and exhaust
## stacks breathing vapour; a white panel front with a blue band, high
## windows, the fab's name, doors and a gas pipe rack.
static func draw_fab_hall(canvas: CanvasItem, base: Vector2, w: float, wall_h: float, roof_d: float, title: String, t: float, font: Font) -> void:
	var p := base.round()
	var x0 := roundf(p.x - w * 0.5)
	var wall := Rect2(Vector2(x0, p.y - wall_h), Vector2(w, wall_h))
	var roof := Rect2(Vector2(x0 - 4.0, wall.position.y - roof_d), Vector2(w + 8.0, roof_d))
	canvas.draw_rect(roof, Color("d6dadb"), true)
	var sx := roof.position.x + 24.0
	while sx < roof.end.x - 4.0:
		canvas.draw_rect(Rect2(Vector2(sx, roof.position.y + 3.0), Vector2(1.0, roof_d - 6.0)), Color("c3c8ca"), true)
		sx += 24.0
	canvas.draw_rect(Rect2(roof.position, Vector2(roof.size.x, 3.0)), Color("eceeee"), true)
	# Exhaust stacks along the back with a breath of vapour.
	var k := 0
	var ex := roof.position.x + 40.0
	while ex < roof.end.x - 30.0:
		var st := Rect2(Vector2(ex, roof.position.y - 22.0), Vector2(10.0, 30.0))
		canvas.draw_rect(st, Color("aab2b6"), true)
		canvas.draw_rect(Rect2(st.position, Vector2(st.size.x, 3.0)), Color("6f777c"), true)
		var f := fmod(t * 0.35 + float(k) * 0.37, 1.0)
		canvas.draw_circle(Vector2(ex + 5.0 + f * 16.0, st.position.y - 6.0 - f * 34.0), 4.0 + f * 9.0, Color(0.95, 0.96, 0.97, 0.3 * (1.0 - f)))
		ex += 120.0
		k += 1
	# Rows of air handlers with turning fans.
	for r in range(2):
		var ry := roof.position.y + 14.0 + float(r) * 42.0
		if ry + 28.0 > roof.end.y - 6.0:
			break
		var bx := roof.position.x + 18.0 + float(r) * 30.0
		var n := 0
		while bx < roof.end.x - 70.0:
			var unit := Rect2(Vector2(bx, ry), Vector2(58.0, 28.0))
			canvas.draw_rect(Rect2(unit.position + Vector2(3.0, 4.0), unit.size), Color(0.0, 0.0, 0.0, 0.12), true)
			canvas.draw_rect(unit, Color("b4bcc0"), true)
			canvas.draw_rect(Rect2(unit.position, Vector2(unit.size.x, 3.0)), Color("d0d6d8"), true)
			for fx: float in [15.0, 42.0]:
				var fc := Vector2(bx + fx, ry + 14.0)
				canvas.draw_circle(fc, 9.0, Color("4f575b"))
				var a := t * 8.0 + float(n) * 1.3 + fx
				for bl in range(3):
					var aa := a + float(bl) * TAU / 3.0
					canvas.draw_line(fc, fc + Vector2(cos(aa), sin(aa)) * 8.0, Color("9aa2a6"), 2.0)
			bx += 74.0
			n += 1
	canvas.draw_rect(Rect2(Vector2(roof.position.x, wall.position.y - 4.0), Vector2(roof.size.x, 5.0)), Color("8d969b"), true)
	# Front wall.
	canvas.draw_rect(wall, Color("eef0f0"), true)
	var px := wall.position.x + 22.0
	while px < wall.end.x:
		canvas.draw_rect(Rect2(Vector2(px, wall.position.y + 2.0), Vector2(1.0, wall_h - 14.0)), Color("d6dadb"), true)
		px += 22.0
	var hi := Rect2(Vector2(x0 + 10.0, wall.position.y + 8.0), Vector2(w - 20.0, 10.0))
	canvas.draw_rect(hi, Color("3c5266"), true)
	var wx := hi.position.x + 30.0
	while wx < hi.end.x:
		canvas.draw_rect(Rect2(Vector2(wx, hi.position.y), Vector2(3.0, hi.size.y)), Color("eef0f0"), true)
		wx += 34.0
	canvas.draw_rect(Rect2(Vector2(x0, wall.position.y + roundf(wall_h * 0.42)), Vector2(w, 9.0)), Color("2f7fd0"), true)
	var sign := Rect2(Vector2(x0 + 24.0, wall.position.y + 26.0), Vector2(minf(260.0, w * 0.5), 22.0))
	canvas.draw_rect(sign, Color("ffffff"), true)
	canvas.draw_rect(Rect2(sign.position, Vector2(6.0, sign.size.y)), Color("2f7fd0"), true)
	canvas.draw_string(font, Vector2(sign.position.x + 12.0, sign.position.y + 16.0), title, HORIZONTAL_ALIGNMENT_LEFT, sign.size.x - 14.0, 14, Color("1d4f86"))
	# Loading dock (roll-up door) at the right end, a personnel door beside it.
	var door := Rect2(Vector2(x0 + w - 100.0, p.y - 66.0), Vector2(62.0, 54.0))
	canvas.draw_rect(door.grow(3.0), Color("8d969b"), true)
	canvas.draw_rect(door, Color("b9c0c4"), true)
	var ly := door.position.y + 4.0
	while ly < door.end.y:
		canvas.draw_rect(Rect2(Vector2(door.position.x, ly), Vector2(door.size.x, 1.0)), Color("9aa2a6"), true)
		ly += 5.0
	var pd := Rect2(Vector2(x0 + w - 148.0, p.y - 50.0), Vector2(24.0, 38.0))
	canvas.draw_rect(pd, Color("3d5d75"), true)
	canvas.draw_rect(Rect2(pd.position, Vector2(pd.size.x, 6.0)), Color("6d8aa3"), true)
	# Process gas lines along the base: nitrogen yellow, argon blue.
	var run := minf(250.0, w - 200.0)
	canvas.draw_rect(Rect2(Vector2(x0 + 30.0, p.y - 30.0), Vector2(run, 4.0)), Color("e0b12a"), true)
	canvas.draw_rect(Rect2(Vector2(x0 + 30.0, p.y - 23.0), Vector2(run, 4.0)), Color("5a8fd0"), true)
	var bx2 := 40.0
	while bx2 < run + 30.0:
		canvas.draw_rect(Rect2(Vector2(x0 + bx2, p.y - 32.0), Vector2(3.0, 20.0)), Color("6f777c"), true)
		bx2 += 76.0
	canvas.draw_rect(Rect2(Vector2(wall.end.x - 10.0, wall.position.y), Vector2(10.0, wall_h)), Color(0.0, 0.0, 0.0, 0.1), true)
	canvas.draw_rect(Rect2(Vector2(x0 - 2.0, p.y - 12.0), Vector2(w + 4.0, 12.0)), Color("a9aba3"), true)
	canvas.draw_rect(Rect2(Vector2(x0 - 2.0, p.y - 12.0), Vector2(w + 4.0, 2.0)), Color("c4c6be"), true)

## Spherical water tower on four braced legs, with the campus name on a
## band round its middle and a blinking light on top.
static func draw_water_tower(canvas: CanvasItem, base: Vector2, h: float, title: String, accent: Color, t: float, font: Font) -> void:
	var p := base.round()
	var r := 46.0
	var c := Vector2(p.x, p.y - h + r)
	var leg_top := c.y + r * 0.55
	var legs: Array = [[-34.0, -46.0], [-12.0, -18.0], [12.0, 18.0], [34.0, 46.0]]
	var steel := Color("8a9096")
	for lg: Array in legs:
		canvas.draw_line(Vector2(p.x + float(lg[0]), leg_top), Vector2(p.x + float(lg[1]), p.y), steel, 3.0)
	for frac: float in [0.35, 0.7]:
		var yy := lerpf(leg_top, p.y, frac)
		for i in range(3):
			var a: Array = legs[i]
			var b: Array = legs[i + 1]
			var ax := p.x + lerpf(float(a[0]), float(a[1]), frac)
			var bx := p.x + lerpf(float(b[0]), float(b[1]), frac)
			canvas.draw_line(Vector2(ax, yy), Vector2(bx, yy + 30.0), Color("737a80"), 1.0)
			canvas.draw_line(Vector2(bx, yy), Vector2(ax, yy + 30.0), Color("737a80"), 1.0)
		var lx := p.x + lerpf(-34.0, -46.0, frac)
		var rx2 := p.x + lerpf(34.0, 46.0, frac)
		canvas.draw_line(Vector2(lx, yy), Vector2(rx2, yy), steel, 2.0)
	canvas.draw_rect(Rect2(Vector2(p.x - 4.0, leg_top), Vector2(8.0, p.y - leg_top)), Color("9aa1a6"), true)
	for lg: Array in legs:
		canvas.draw_rect(Rect2(Vector2(p.x + float(lg[1]) - 6.0, p.y - 4.0), Vector2(12.0, 5.0)), Color("9a9a90"), true)
	# The sphere, shaded row by row.
	var dy := -r
	while dy < r:
		var hw := sqrt(maxf(0.0, r * r - (dy + 1.0) * (dy + 1.0)))
		var row := Rect2(Vector2(roundf(c.x - hw), roundf(c.y + dy)), Vector2(roundf(hw * 2.0), 2.0))
		canvas.draw_rect(row, Color("eef1f3"), true)
		canvas.draw_rect(Rect2(Vector2(row.position.x + roundf(hw * 1.3), row.position.y), Vector2(roundf(hw * 0.7), 2.0)), Color("c9d0d4"), true)
		canvas.draw_rect(Rect2(Vector2(row.position.x + roundf(hw * 0.3), row.position.y), Vector2(roundf(hw * 0.25), 2.0)), Color("ffffff"), true)
		if absf(dy) < 10.0:
			canvas.draw_rect(row, accent, true)
			canvas.draw_rect(Rect2(Vector2(row.position.x + roundf(hw * 1.3), row.position.y), Vector2(roundf(hw * 0.7), 2.0)), accent.darkened(0.2), true)
		dy += 2.0
	canvas.draw_string(font, Vector2(c.x - r, c.y + 5.0), title, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 12, Color("ffffff"))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(c.x - 14.0, c.y - r + 2.0), Vector2(c.x + 14.0, c.y - r + 2.0), Vector2(c.x, c.y - r - 12.0)]), Color("c9d0d4"))
	canvas.draw_circle(Vector2(c.x, c.y - r - 14.0), 2.5, Color("ff3b2a") if fmod(t, 1.6) < 0.5 else Color("6a1a14"))
	canvas.draw_line(Vector2(p.x + 40.0, p.y), Vector2(c.x + r * 0.6, c.y + r * 0.6), Color("5a6066"), 1.0)
	canvas.draw_line(Vector2(p.x + 44.0, p.y), Vector2(c.x + r * 0.6 + 4.0, c.y + r * 0.6), Color("5a6066"), 1.0)

## Induced-draught cooling cells: louvred casings, a fan stack on each
## with its fan turning, and vapour lifting off.
static func draw_mech_tower(canvas: CanvasItem, base: Vector2, cells: int, t: float) -> void:
	var p := base.round()
	var cw := 110.0
	var x0 := roundf(p.x - cw * float(cells) * 0.5)
	for i in range(cells):
		var x := x0 + float(i) * cw
		var body := Rect2(Vector2(x, p.y - 92.0), Vector2(cw - 4.0, 92.0))
		canvas.draw_rect(body, Color("9fb0ba"), true)
		var ly := p.y - 48.0
		while ly < p.y - 4.0:
			canvas.draw_rect(Rect2(Vector2(x + 4.0, ly), Vector2(cw - 12.0, 3.0)), Color("53636c"), true)
			canvas.draw_rect(Rect2(Vector2(x + 4.0, ly + 3.0), Vector2(cw - 12.0, 2.0)), Color("889aa4"), true)
			ly += 6.0
		var sx := x + 18.0
		while sx < x + cw - 8.0:
			canvas.draw_rect(Rect2(Vector2(sx, body.position.y + 4.0), Vector2(1.0, 38.0)), Color("8c9ea8"), true)
			sx += 18.0
		canvas.draw_rect(Rect2(Vector2(body.end.x - 6.0, body.position.y), Vector2(6.0, body.size.y)), Color(0.0, 0.0, 0.0, 0.12), true)
		var deck := Rect2(Vector2(x - 2.0, p.y - 100.0), Vector2(cw, 10.0))
		canvas.draw_rect(deck, Color("b8c6cd"), true)
		canvas.draw_rect(Rect2(deck.position, Vector2(deck.size.x, 2.0)), Color("d6e0e4"), true)
		var sc := Vector2(x + cw * 0.5 - 2.0, p.y - 110.0)
		canvas.draw_rect(Rect2(Vector2(sc.x - 32.0, sc.y), Vector2(64.0, 12.0)), Color("8fa0a8"), true)
		_ellipse(canvas, sc, 32.0, 8.0, Color("aebdc4"))
		_ellipse(canvas, sc, 27.0, 6.0, Color("2f3a40"))
		var a := t * 7.0 + float(i) * 1.7
		for bl in range(4):
			var aa := a + float(bl) * TAU / 4.0
			canvas.draw_line(sc, sc + Vector2(cos(aa) * 24.0, sin(aa) * 5.0), Color("7d8a90"), 3.0)
		for j in range(6):
			var f := fmod(t * 0.18 + float(j) / 6.0 + float(i) * 0.3, 1.0)
			canvas.draw_circle(sc + Vector2(f * 50.0 + sin(t + float(j)) * 4.0, -10.0 - f * 120.0), 14.0 + f * 26.0, Color(0.95, 0.96, 0.97, 0.3 * (1.0 - f)))
	canvas.draw_rect(Rect2(Vector2(x0 - 4.0, p.y - 3.0), Vector2(cw * float(cells) + 4.0, 4.0)), Color("8f918a"), true)

# ---------------------------------------------------------------------------
# Lenders' Row and the plaza
# ---------------------------------------------------------------------------

## A bronze bull, head down and charging, on a granite plinth with a
## brass plaque. flip turns it to face right.
static func draw_bull(canvas: CanvasItem, base: Vector2, flip: bool, font: Font) -> void:
	var p := base.round()
	var s := 1.0 if flip else -1.0
	var granite := Color("6f7275")
	var plinth := Rect2(p + Vector2(-70.0, -28.0), Vector2(140.0, 28.0))
	canvas.draw_rect(plinth, granite, true)
	canvas.draw_rect(Rect2(plinth.position, Vector2(plinth.size.x, 4.0)), Color("8e9195"), true)
	canvas.draw_rect(Rect2(Vector2(plinth.end.x - 10.0, plinth.position.y), Vector2(10.0, plinth.size.y)), Color("5c5f62"), true)
	var plaque := Rect2(p + Vector2(-26.0, -20.0), Vector2(52.0, 12.0))
	canvas.draw_rect(plaque, Color("c9a24a"), true)
	canvas.draw_string(font, Vector2(plaque.position.x, plaque.position.y + 10.0), "RIDGE BULL", HORIZONTAL_ALIGNMENT_CENTER, plaque.size.x, 8, Color("4a3418"))
	var g := p + Vector2(0.0, -28.0)
	var dark := BRONZE.darkened(0.3)
	var lit := BRONZE.lightened(0.28)
	# Legs: hind legs braced back, front legs driving.
	var legs: Array = [[-40.0, -14.0, -50.0], [-30.0, -14.0, -36.0], [20.0, -14.0, 30.0], [30.0, -14.0, 42.0]]
	for i in range(legs.size()):
		var lg: Array = legs[i]
		var col := dark if i % 2 == 0 else BRONZE
		canvas.draw_line(g + Vector2(s * float(lg[0]), float(lg[1]) - 12.0), g + Vector2(s * float(lg[2]), 0.0), col, 7.0)
		canvas.draw_rect(Rect2(g + Vector2(s * float(lg[2]) - 4.0, -3.0), Vector2(8.0, 3.0)), Color("3a2a14"), true)
	var body: Array = [Vector2(-52, -36), Vector2(-54, -50), Vector2(-46, -60), Vector2(-22, -62), Vector2(4, -64), Vector2(18, -72),
		Vector2(30, -70), Vector2(40, -58), Vector2(52, -48), Vector2(62, -36), Vector2(60, -26), Vector2(50, -24), Vector2(42, -30),
		Vector2(34, -28), Vector2(24, -22), Vector2(-30, -22), Vector2(-46, -26)]
	var pts := PackedVector2Array()
	for v: Vector2 in body:
		pts.append(g + Vector2(s * v.x, v.y))
	canvas.draw_colored_polygon(pts, BRONZE)
	var belly := PackedVector2Array([g + Vector2(s * -46.0, -30.0), g + Vector2(s * 30.0, -30.0), g + Vector2(s * 24.0, -22.0), g + Vector2(s * -30.0, -22.0)])
	canvas.draw_colored_polygon(belly, dark)
	var spine := PackedVector2Array()
	for v: Vector2 in [Vector2(-52, -50), Vector2(-46, -60), Vector2(-22, -62), Vector2(4, -64), Vector2(18, -72), Vector2(30, -70)]:
		spine.append(g + Vector2(s * v.x, v.y + 1.0))
	canvas.draw_polyline(spine, lit, 2.0)
	canvas.draw_line(g + Vector2(s * 50.0, -48.0), g + Vector2(s * 64.0, -60.0), Color("d9c9a0"), 3.0)
	canvas.draw_line(g + Vector2(s * 64.0, -60.0), g + Vector2(s * 70.0, -70.0), Color("d9c9a0"), 2.0)
	canvas.draw_line(g + Vector2(s * 44.0, -52.0), g + Vector2(s * 50.0, -64.0), Color("c9b98c"), 2.0)
	canvas.draw_rect(Rect2(g + Vector2(s * 48.0 - 1.0, -44.0), Vector2(3.0, 3.0)), Color("1e140a"), true)
	canvas.draw_rect(Rect2(g + Vector2(s * 58.0 - 1.0, -30.0), Vector2(2.0, 2.0)), Color("1e140a"), true)
	var tail := PackedVector2Array([g + Vector2(s * -52.0, -50.0), g + Vector2(s * -62.0, -58.0), g + Vector2(s * -64.0, -70.0), g + Vector2(s * -58.0, -76.0)])
	canvas.draw_polyline(tail, BRONZE, 3.0)
	canvas.draw_circle(g + Vector2(s * -58.0, -77.0), 3.0, dark)
	canvas.draw_rect(Rect2(g + Vector2(s * 8.0 - 4.0, -58.0), Vector2(8.0, 2.0)), lit, true)

## "The Loop": a polished steel ring standing on its edge, light sliding
## round it.
static func draw_loop(canvas: CanvasItem, base: Vector2, t: float) -> void:
	var p := base.round()
	_ellipse(canvas, p + Vector2(0.0, -8.0), 38.0, 9.0, Color("7d8084"))
	_ellipse(canvas, p + Vector2(0.0, -10.0), 34.0, 7.0, Color("a3a6a9"))
	var c := p + Vector2(0.0, -72.0)
	canvas.draw_arc(c, 58.0, 0.0, TAU, 64, Color("8d969b"), 11.0)
	canvas.draw_arc(c, 58.0, PI * 0.9, PI * 1.9, 32, STEEL, 7.0)
	canvas.draw_arc(c, 62.0, PI * 1.05, PI * 1.6, 20, Color("eef3f5"), 2.0)
	canvas.draw_arc(c, 53.0, -PI * 0.1, PI * 0.6, 20, Color("5f686d"), 2.0)
	var a := fmod(t * 0.7, TAU)
	canvas.draw_arc(c, 58.0, a, a + 0.45, 8, Color(1.0, 1.0, 1.0, 0.85), 4.0)
	canvas.draw_rect(Rect2(p + Vector2(-8.0, -16.0), Vector2(16.0, 6.0)), Color("6f777c"), true)

## Cash machine kiosk with a glowing screen.
static func draw_atm(canvas: CanvasItem, base: Vector2, t: float, font: Font) -> void:
	var p := base.round()
	var body := Rect2(p + Vector2(-17.0, -78.0), Vector2(34.0, 78.0))
	canvas.draw_rect(Rect2(body.position + Vector2(4.0, 4.0), body.size), Color(0.0, 0.0, 0.0, 0.2), true)
	canvas.draw_rect(body, Color("3a4148"), true)
	canvas.draw_rect(Rect2(body.position, Vector2(4.0, body.size.y)), Color("5a646c"), true)
	var head := Rect2(body.position + Vector2(-2.0, -10.0), Vector2(38.0, 12.0))
	canvas.draw_rect(head, Color("ffcf72"), true)
	canvas.draw_string(font, Vector2(head.position.x, head.position.y + 10.0), "ATM", HORIZONTAL_ALIGNMENT_CENTER, head.size.x, 9, Color("2b2f33"))
	var scr := Rect2(p + Vector2(-11.0, -62.0), Vector2(22.0, 16.0))
	canvas.draw_rect(scr, Color("6fd3ff") if fmod(t, 2.0) < 1.6 else Color("9fe3ff"), true)
	canvas.draw_rect(Rect2(scr.position + Vector2(3.0, 4.0), Vector2(12.0, 2.0)), Color("1d4f86"), true)
	canvas.draw_rect(Rect2(scr.position + Vector2(3.0, 9.0), Vector2(8.0, 2.0)), Color("1d4f86"), true)
	for i in range(3):
		for j in range(3):
			canvas.draw_rect(Rect2(p + Vector2(-8.0 + float(i) * 6.0, -40.0 + float(j) * 5.0), Vector2(4.0, 3.0)), Color("c9d0d4"), true)
	canvas.draw_rect(Rect2(p + Vector2(-9.0, -22.0), Vector2(18.0, 2.0)), Color("1b1d1f"), true)

# ---------------------------------------------------------------------------
# Partner signs, bus stop, bikes, food truck
# ---------------------------------------------------------------------------

## Low stone monument sign outside a partner office: the partner's colour,
## name and sector, and a lamp that turns green once the deal is signed.
static func draw_logo_sign(canvas: CanvasItem, base: Vector2, title: String, sector: String, accent: Color, signed: bool, font: Font) -> void:
	var p := base.round()
	canvas.draw_rect(Rect2(p + Vector2(-64.0, -6.0), Vector2(128.0, 6.0)), Color("8a8c86"), true)
	canvas.draw_rect(Rect2(p + Vector2(-64.0, -6.0), Vector2(128.0, 2.0)), Color("a9aba3"), true)
	var slab := Rect2(p + Vector2(-62.0, -36.0), Vector2(124.0, 30.0))
	canvas.draw_rect(Rect2(slab.position + Vector2(4.0, 3.0), slab.size), Color(0.0, 0.0, 0.0, 0.18), true)
	canvas.draw_rect(slab, Color("e2ddd0"), true)
	canvas.draw_rect(Rect2(slab.position, Vector2(slab.size.x, 2.0)), Color("f2eee4"), true)
	canvas.draw_rect(Rect2(Vector2(slab.end.x - 4.0, slab.position.y), Vector2(4.0, slab.size.y)), Color("c4bfb2"), true)
	canvas.draw_rect(Rect2(slab.position, Vector2(6.0, slab.size.y)), accent, true)
	canvas.draw_string(font, slab.position + Vector2(11.0, 13.0), title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, slab.size.x - 24.0, 9, Color("27313a"))
	canvas.draw_string(font, slab.position + Vector2(11.0, 25.0), "DEAL SIGNED" if signed else sector, HORIZONTAL_ALIGNMENT_LEFT, slab.size.x - 24.0, 8, Color("2f9a52") if signed else Color("6a6f72"))
	var lamp := slab.position + Vector2(slab.size.x - 10.0, 9.0)
	canvas.draw_circle(lamp, 4.0, Color("3a3f44"))
	canvas.draw_circle(lamp, 2.5, Color("64ff8c") if signed else Color("ffb347"))
	canvas.draw_circle(p + Vector2(-66.0, -6.0), 8.0, Color("4f8a3a"))
	canvas.draw_circle(p + Vector2(-68.0, -10.0), 4.0, Color("6aa84f"))

## Bus shelter: roof, glass back panel, bench, a lit advert, and the stop
## sign on its pole.
static func draw_bus_stop(canvas: CanvasItem, base: Vector2, route: String, t: float, font: Font) -> void:
	var p := base.round()
	var x0 := p.x - 64.0
	for px: float in [x0, x0 + 124.0]:
		canvas.draw_rect(Rect2(Vector2(px, p.y - 96.0), Vector2(4.0, 96.0)), Color("3a4148"), true)
	var back := Rect2(Vector2(x0 + 4.0, p.y - 88.0), Vector2(98.0, 60.0))
	canvas.draw_rect(back, Color(0.62, 0.78, 0.86, 0.5), true)
	canvas.draw_rect(back, Color("6f777c"), false, 1.0)
	canvas.draw_line(back.position + Vector2(10.0, 6.0), back.position + Vector2(30.0, 30.0), Color(1.0, 1.0, 1.0, 0.4), 2.0)
	var ad := Rect2(Vector2(x0 + 102.0, p.y - 88.0), Vector2(22.0, 60.0))
	canvas.draw_rect(ad, Color("fff3c4") if fmod(t, 6.0) < 3.0 else Color("c4ecff"), true)
	canvas.draw_rect(Rect2(ad.position + Vector2(4.0, 8.0), Vector2(14.0, 14.0)), Color("e8563a") if fmod(t, 6.0) < 3.0 else Color("2f7fd0"), true)
	canvas.draw_rect(Rect2(ad.position + Vector2(4.0, 28.0), Vector2(14.0, 2.0)), Color("3a4148"), true)
	canvas.draw_rect(Rect2(ad.position + Vector2(4.0, 33.0), Vector2(10.0, 2.0)), Color("3a4148"), true)
	canvas.draw_rect(Rect2(Vector2(x0 + 12.0, p.y - 36.0), Vector2(80.0, 6.0)), Color("9a6a40"), true)
	canvas.draw_rect(Rect2(Vector2(x0 + 12.0, p.y - 36.0), Vector2(80.0, 2.0)), Color("b98a5a"), true)
	for lx: float in [x0 + 18.0, x0 + 82.0]:
		canvas.draw_rect(Rect2(Vector2(lx, p.y - 30.0), Vector2(3.0, 18.0)), Color("3a4148"), true)
	var roof := Rect2(Vector2(x0 - 8.0, p.y - 104.0), Vector2(144.0, 10.0))
	canvas.draw_rect(roof, Color("2f363c"), true)
	canvas.draw_rect(Rect2(roof.position, Vector2(roof.size.x, 3.0)), Color("6a7378"), true)
	var pole := Vector2(x0 - 22.0, p.y)
	canvas.draw_rect(Rect2(pole + Vector2(-2.0, -120.0), Vector2(4.0, 120.0)), Color("5a6066"), true)
	canvas.draw_circle(pole + Vector2(0.0, -120.0), 13.0, Color("2f7fd0"))
	canvas.draw_circle(pole + Vector2(0.0, -120.0), 10.0, Color("ffffff"))
	canvas.draw_string(font, pole + Vector2(-12.0, -116.0), route, HORIZONTAL_ALIGNMENT_CENTER, 24.0, 10, Color("2f7fd0"))
	canvas.draw_rect(Rect2(pole + Vector2(-12.0, -104.0), Vector2(24.0, 10.0)), Color("2f7fd0"), true)
	canvas.draw_string(font, pole + Vector2(-12.0, -96.0), "BUS", HORIZONTAL_ALIGNMENT_CENTER, 24.0, 8, Color("ffffff"))

## Bike hoops with bicycles parked side on.
static func draw_bike_rack(canvas: CanvasItem, base: Vector2, n: int, sd: int) -> void:
	var p := base.round()
	var frames: Array = [Color("c8402e"), Color("2a5d8f"), Color("e0b12a"), Color("3d7a4a"), Color("2b2f33")]
	for i in range(n):
		var x := p.x + float(i) * 28.0
		canvas.draw_line(Vector2(x, p.y), Vector2(x, p.y - 22.0), Color("8a9096"), 2.0)
		canvas.draw_line(Vector2(x + 14.0, p.y), Vector2(x + 14.0, p.y - 22.0), Color("8a9096"), 2.0)
		canvas.draw_arc(Vector2(x + 7.0, p.y - 22.0), 7.0, PI, TAU, 8, Color("8a9096"), 2.0)
		if _hash(i, sd, 7) % 4 == 0:
			continue
		var fc: Color = frames[_hash(i, sd, 11) % frames.size()]
		var w0 := Vector2(x - 8.0, p.y - 10.0)
		var w1 := Vector2(x + 22.0, p.y - 10.0)
		canvas.draw_arc(w0, 9.0, 0.0, TAU, 14, Color("1b1d1f"), 2.0)
		canvas.draw_arc(w1, 9.0, 0.0, TAU, 14, Color("1b1d1f"), 2.0)
		var seat := Vector2(x + 2.0, p.y - 26.0)
		var bar := Vector2(x + 18.0, p.y - 28.0)
		var crank := Vector2(x + 6.0, p.y - 10.0)
		canvas.draw_line(w0, crank, fc, 2.0)
		canvas.draw_line(crank, seat, fc, 2.0)
		canvas.draw_line(seat, bar, fc, 2.0)
		canvas.draw_line(crank, bar, fc, 2.0)
		canvas.draw_line(bar, w1, fc, 2.0)
		canvas.draw_line(w0, seat, fc, 1.0)
		canvas.draw_rect(Rect2(seat + Vector2(-4.0, -3.0), Vector2(8.0, 3.0)), Color("1b1d1f"), true)
		canvas.draw_line(bar, bar + Vector2(-2.0, -5.0), Color("1b1d1f"), 2.0)

## A food truck parked side on, its serving hatch open under a striped
## awning, the cook inside, the menu on the side and steam from the grill.
static func draw_food_truck(canvas: CanvasItem, base: Vector2, title: String, t: float, font: Font) -> void:
	var p := base.round()
	var x0 := p.x - 88.0
	var body := Rect2(Vector2(x0, p.y - 92.0), Vector2(128.0, 78.0))
	var col := Color("e8563a")
	canvas.draw_rect(Rect2(Vector2(x0 + 6.0, p.y - 3.0), Vector2(176.0, 6.0)), SHADOW, true)
	canvas.draw_rect(body, col, true)
	canvas.draw_rect(Rect2(body.position, Vector2(body.size.x, 4.0)), col.lightened(0.25), true)
	canvas.draw_rect(Rect2(Vector2(x0, p.y - 22.0), Vector2(128.0, 8.0)), Color("2b2f33"), true)
	var logo := Rect2(Vector2(x0 + 8.0, p.y - 88.0), Vector2(112.0, 14.0))
	canvas.draw_rect(logo, Color("fff3c4"), true)
	canvas.draw_string(font, Vector2(logo.position.x, logo.position.y + 12.0), title, HORIZONTAL_ALIGNMENT_CENTER, logo.size.x, 11, Color("c8402e"))
	var hatch := Rect2(Vector2(x0 + 14.0, p.y - 66.0), Vector2(78.0, 30.0))
	canvas.draw_rect(hatch, Color("3a2a1e"), true)
	canvas.draw_rect(Rect2(hatch.position + Vector2(4.0, 4.0), Vector2(70.0, 8.0)), Color("6e4a30"), true)
	var cook := hatch.position + Vector2(40.0, 30.0)
	canvas.draw_rect(Rect2(cook + Vector2(-8.0, -16.0), Vector2(16.0, 16.0)), Color("f2f0e6"), true)
	canvas.draw_circle(cook + Vector2(0.0, -21.0), 6.0, Color("c98d5f"))
	canvas.draw_rect(Rect2(cook + Vector2(-6.0, -30.0), Vector2(12.0, 4.0)), Color("ffffff"), true)
	canvas.draw_rect(Rect2(Vector2(hatch.position.x - 4.0, hatch.end.y), Vector2(hatch.size.x + 8.0, 4.0)), Color("c9cdd0"), true)
	var aw_top := hatch.position.y - 2.0
	for k in range(8):
		var ax := hatch.position.x - 6.0 + float(k) * 11.25
		var stripe := PackedVector2Array([Vector2(ax, aw_top), Vector2(ax + 11.25, aw_top), Vector2(ax + 13.0, aw_top + 12.0), Vector2(ax + 1.75, aw_top + 12.0)])
		canvas.draw_colored_polygon(stripe, Color("ffffff") if k % 2 == 0 else Color("f4b400"))
	var menu := Rect2(Vector2(x0 + 98.0, p.y - 66.0), Vector2(24.0, 34.0))
	canvas.draw_rect(menu, Color("1b2328"), true)
	for k in range(4):
		canvas.draw_rect(Rect2(menu.position + Vector2(3.0, 5.0 + float(k) * 7.0), Vector2(16.0 - float(k % 2) * 5.0, 2.0)), Color("f7d154"), true)
	var cab := Rect2(Vector2(x0 + 128.0, p.y - 68.0), Vector2(48.0, 54.0))
	canvas.draw_rect(cab, Color("f2f0e6"), true)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(cab.position.x + 4.0, cab.position.y + 4.0), Vector2(cab.end.x - 14.0, cab.position.y + 4.0),
		Vector2(cab.end.x - 2.0, cab.position.y + 24.0), Vector2(cab.position.x + 4.0, cab.position.y + 24.0)]), Color("27384a"))
	canvas.draw_rect(Rect2(Vector2(cab.position.x + 6.0, cab.position.y + 30.0), Vector2(18.0, 2.0)), Color("9aa2a6"), true)
	canvas.draw_rect(Rect2(Vector2(cab.end.x - 4.0, p.y - 30.0), Vector2(4.0, 6.0)), Color("fff1b8"), true)
	canvas.draw_rect(Rect2(Vector2(cab.position.x, p.y - 22.0), Vector2(48.0, 8.0)), Color("2b2f33"), true)
	var vent := Rect2(Vector2(x0 + 30.0, p.y - 100.0), Vector2(18.0, 8.0))
	canvas.draw_rect(vent, Color("9aa2a6"), true)
	for k in range(4):
		var f := fmod(t * 0.5 + float(k) * 0.25, 1.0)
		canvas.draw_circle(Vector2(vent.get_center().x + f * 18.0, vent.position.y - 4.0 - f * 30.0), 3.0 + f * 7.0, Color(0.95, 0.95, 0.95, 0.35 * (1.0 - f)))
	var open_on := fmod(t, 1.2) < 0.9
	var os := Rect2(Vector2(x0 + 94.0, p.y - 86.0), Vector2(28.0, 10.0))
	canvas.draw_rect(os, Color("1b2328"), true)
	canvas.draw_string(font, Vector2(os.position.x, os.position.y + 9.0), "OPEN", HORIZONTAL_ALIGNMENT_CENTER, os.size.x, 8, Color("64ff8c") if open_on else Color("2f6a3f"))
	for wx: float in [x0 + 28.0, x0 + 150.0]:
		var c := Vector2(wx, p.y - 9.0)
		canvas.draw_circle(c, 9.0, Color("15181a"))
		canvas.draw_circle(c, 4.0, Color("8a8f92"))

# ---------------------------------------------------------------------------
# Ridge Park
# ---------------------------------------------------------------------------

## Octagonal park gazebo: a timber deck, white posts and rails, and a
## shingled roof with a finial.
static func draw_gazebo(canvas: CanvasItem, base: Vector2) -> void:
	var p := base.round()
	var deck_c := p + Vector2(0.0, -30.0)
	var rx := 78.0
	var ry := 26.0
	canvas.draw_rect(Rect2(p + Vector2(-30.0, -8.0), Vector2(60.0, 8.0)), Color("9a8a72"), true)
	canvas.draw_rect(Rect2(p + Vector2(-26.0, -4.0), Vector2(52.0, 4.0)), Color("b3a387"), true)
	var oct := PackedVector2Array()
	for i in range(8):
		var a := (float(i) + 0.5) / 8.0 * TAU
		oct.append(deck_c + Vector2(cos(a) * rx, sin(a) * ry))
	var skirt := PackedVector2Array()
	for v in oct:
		skirt.append(v + Vector2(0.0, 12.0))
	canvas.draw_colored_polygon(skirt, Color("8a6a48"))
	canvas.draw_colored_polygon(oct, Color("c49a6c"))
	var post_h := 86.0
	var posts: Array = []
	for i in range(8):
		var a := float(i) / 8.0 * TAU
		posts.append([deck_c + Vector2(cos(a) * rx * 0.92, sin(a) * ry * 0.92), sin(a)])
	for pass_front in [false, true]:
		for i in range(8):
			var pt: Vector2 = posts[i][0]
			var front: bool = float(posts[i][1]) > 0.05
			if front != pass_front:
				continue
			var nxt: Vector2 = posts[(i + 1) % 8][0]
			canvas.draw_line(pt + Vector2(0.0, -26.0), nxt + Vector2(0.0, -26.0), Color("efece2"), 2.0)
			canvas.draw_line(pt + Vector2(0.0, -12.0), nxt + Vector2(0.0, -12.0), Color("d9d5c8"), 1.0)
		for i in range(8):
			var pt2: Vector2 = posts[i][0]
			var front2: bool = float(posts[i][1]) > 0.05
			if front2 != pass_front:
				continue
			canvas.draw_rect(Rect2(pt2 + Vector2(-3.0, -post_h), Vector2(6.0, post_h)), Color("f4f1e8") if pass_front else Color("d9d5c8"), true)
	var eave_c := deck_c + Vector2(0.0, -post_h)
	var apex := eave_c + Vector2(0.0, -64.0)
	var erx := 92.0
	var ery := 30.0
	var left := PackedVector2Array([apex])
	var right := PackedVector2Array([apex])
	for i in range(9):
		var a := PI - float(i) / 8.0 * PI * 0.5
		left.append(eave_c + Vector2(cos(a) * erx, sin(a) * ery))
	for i in range(9):
		var a := PI * 0.5 - float(i) / 8.0 * PI * 0.5
		right.append(eave_c + Vector2(cos(a) * erx, sin(a) * ery))
	canvas.draw_colored_polygon(left, Color("4f7a5a"))
	canvas.draw_colored_polygon(right, Color("3c6046"))
	for k in range(1, 5):
		var f := float(k) / 5.0
		var pts := PackedVector2Array()
		for i in range(13):
			var a := float(i) / 12.0 * PI
			pts.append(apex.lerp(eave_c + Vector2(cos(a) * erx, sin(a) * ery), f))
		canvas.draw_polyline(pts, Color(0.0, 0.0, 0.0, 0.14), 1.0)
	var trim := PackedVector2Array()
	for i in range(13):
		var a := float(i) / 12.0 * PI
		trim.append(eave_c + Vector2(cos(a) * erx, sin(a) * ery))
	canvas.draw_polyline(trim, Color("efece2"), 3.0)
	canvas.draw_rect(Rect2(apex + Vector2(-2.0, -14.0), Vector2(4.0, 14.0)), Color("c9a24a"), true)
	canvas.draw_circle(apex + Vector2(0.0, -16.0), 4.0, Color("e0c060"))

## A swan pedal boat drifting slowly round the lake and bobbing: white
## hull with a coloured rail, two riders under a striped canopy, the swan's
## neck curving up at the bow, ripples trailing behind.
static func draw_boat(canvas: CanvasItem, base: Vector2, t: float, col: Color, sd: int) -> void:
	var drift := Vector2(sin(t * 0.05 + float(sd)) * 60.0, cos(t * 0.04 + float(sd) * 1.7) * 10.0)
	var p := (base + drift).round()
	var bob := roundf(sin(t * 1.6 + float(sd)) * 1.5)
	var right := cos(t * 0.05 + float(sd)) >= 0.0
	var s := 1.0 if right else -1.0
	for k in range(3):
		var f := fmod(t * 0.5 + float(k) / 3.0, 1.0)
		_ellipse_ring(canvas, p + Vector2(-s * (54.0 + f * 40.0), 2.0), 14.0 + f * 22.0, 3.0 + f * 4.0, Color(0.85, 0.93, 0.97, 0.45 * (1.0 - f)), 1.0, 16)
	_ellipse(canvas, p + Vector2(0.0, 3.0), 60.0, 7.0, Color(0.04, 0.14, 0.24, 0.32))
	var q := p + Vector2(0.0, bob)
	var white := Color("f4f4ef")
	var shade := Color("c9cdc6")
	# Riders sit low in the hull, under the canopy.
	for k in range(2):
		var rx := q.x + (-22.0 + float(k) * 24.0) * s
		var shirt := Color("2a5d8f") if k == 0 else Color("e0b12a")
		canvas.draw_rect(Rect2(Vector2(rx - 8.0, q.y - 40.0), Vector2(16.0, 22.0)), shirt, true)
		canvas.draw_rect(Rect2(Vector2(rx - 8.0, q.y - 40.0), Vector2(4.0, 22.0)), shirt.lightened(0.2), true)
		canvas.draw_circle(Vector2(rx, q.y - 47.0), 8.0, SKIN[(sd + k) % SKIN.size()])
		canvas.draw_rect(Rect2(Vector2(rx - 8.0, q.y - 56.0), Vector2(16.0, 5.0)), Color("3a2a1e") if k == 0 else Color("c98d3a"), true)
	# Canopy on four poles.
	for px: float in [-40.0, 18.0]:
		canvas.draw_rect(Rect2(Vector2(q.x + px * s - 1.0, q.y - 66.0), Vector2(2.0, 48.0)), Color("c9cdd0"), true)
	var can := Rect2(Vector2(q.x - 46.0 if right else q.x - 24.0, q.y - 72.0), Vector2(70.0, 8.0))
	canvas.draw_rect(can, col, true)
	var sx := can.position.x + 10.0
	while sx < can.end.x - 4.0:
		canvas.draw_rect(Rect2(Vector2(sx, can.position.y), Vector2(5.0, can.size.y)), Color("f2f0e6"), true)
		sx += 15.0
	canvas.draw_rect(Rect2(can.position + Vector2(0.0, can.size.y), Vector2(can.size.x, 2.0)), col.darkened(0.3), true)
	# Hull: rounded, white, the rail in the boat's colour.
	var hull := PackedVector2Array([q + Vector2(-58.0, -22.0), q + Vector2(58.0, -22.0), q + Vector2(54.0, -8.0), q + Vector2(44.0, 2.0),
		q + Vector2(-44.0, 2.0), q + Vector2(-54.0, -8.0)])
	canvas.draw_colored_polygon(hull, white)
	canvas.draw_rect(Rect2(q + Vector2(-50.0, -6.0), Vector2(100.0, 8.0)), shade, true)
	canvas.draw_rect(Rect2(q + Vector2(-58.0, -22.0), Vector2(116.0, 5.0)), col, true)
	canvas.draw_rect(Rect2(q + Vector2(-58.0, -22.0), Vector2(116.0, 2.0)), col.lightened(0.3), true)
	# Wing feathers along the side.
	for k in range(4):
		var wx := q.x - s * (6.0 + float(k) * 10.0)
		canvas.draw_line(Vector2(wx, q.y - 14.0), Vector2(wx - s * 10.0, q.y - 8.0), shade.darkened(0.1), 2.0)
	# Tail swept up at the stern.
	canvas.draw_colored_polygon(PackedVector2Array([q + Vector2(-s * 50.0, -22.0), q + Vector2(-s * 66.0, -38.0), q + Vector2(-s * 58.0, -20.0)]), white)
	# The swan's neck and head at the bow.
	var neck := PackedVector2Array([q + Vector2(s * 44.0, -20.0), q + Vector2(s * 54.0, -36.0), q + Vector2(s * 56.0, -54.0), q + Vector2(s * 50.0, -68.0), q + Vector2(s * 54.0, -78.0)])
	canvas.draw_polyline(neck, white, 9.0)
	canvas.draw_polyline(neck, shade, 2.0)
	var head := q + Vector2(s * 58.0, -80.0)
	canvas.draw_circle(head, 8.0, white)
	canvas.draw_colored_polygon(PackedVector2Array([head + Vector2(s * 6.0, -3.0), head + Vector2(s * 18.0, 1.0), head + Vector2(s * 6.0, 4.0)]), Color("e8742a"))
	canvas.draw_rect(Rect2(head + Vector2(s * 2.0 - 1.0, -4.0), Vector2(3.0, 3.0)), Color("1b1d1f"), true)

## A duck and her ducklings paddling round a loop, each with a little wake.
static func draw_ducks(canvas: CanvasItem, base: Vector2, t: float, n: int, sd: int) -> void:
	var rx := 120.0
	var ry := 34.0
	for i in range(n):
		var a := t * 0.11 + float(sd) - float(i) * 0.16
		var pos := (base + Vector2(cos(a) * rx, sin(a) * ry)).round()
		var right := -sin(a) >= 0.0
		var s := 1.0 if right else -1.0
		var big := i == 0
		var bw := 24.0 if big else 14.0
		var bh := 11.0 if big else 8.0
		for dy: float in [1.0, 4.0]:
			canvas.draw_line(pos + Vector2(-s * bw * 0.5, dy), pos + Vector2(-s * (bw * 0.5 + 16.0), dy * 2.0 - 4.0), Color(0.85, 0.93, 0.97, 0.45), 1.0)
		var body := Color("8a6a48") if big else Color("d9b850")
		_ellipse(canvas, pos + Vector2(0.0, -bh * 0.5), bw * 0.5, bh * 0.5, body, 14)
		_ellipse(canvas, pos + Vector2(-s * bw * 0.1, -bh * 0.62), bw * 0.3, bh * 0.25, body.lightened(0.15), 10)
		canvas.draw_colored_polygon(PackedVector2Array([pos + Vector2(-s * bw * 0.5, -bh * 0.6), pos + Vector2(-s * (bw * 0.5 + 5.0), -bh - 2.0), pos + Vector2(-s * bw * 0.3, -bh * 0.8)]), body.darkened(0.15))
		var hr := 5.0 if big else 3.5
		var head_c := pos + Vector2(s * bw * 0.38, -bh - hr + 1.0)
		canvas.draw_circle(head_c, hr, Color("2f6a3f") if big else Color("e6c65a"))
		canvas.draw_colored_polygon(PackedVector2Array([head_c + Vector2(s * (hr - 1.0), -1.0), head_c + Vector2(s * (hr + 5.0), 1.0), head_c + Vector2(s * (hr - 1.0), 2.0)]), Color("e0901a"))
		canvas.draw_rect(Rect2(head_c + Vector2(s * 1.0 - 0.5, -2.0), Vector2(2.0, 2.0)), Color("1b1d1f"), true)
		if big:
			canvas.draw_rect(Rect2(head_c + Vector2(-hr, hr - 1.0), Vector2(hr * 2.0, 2.0)), Color("f2f0e6"), true)

## Cattails at the water's edge, swaying.
static func draw_reeds(canvas: CanvasItem, base: Vector2, t: float, sd: int) -> void:
	var p := base.round()
	for i in range(9):
		var hsh := _hash(i, sd, 41)
		var x := p.x - 26.0 + float(hsh % 52)
		var h := 30.0 + float((hsh / 52) % 28)
		var sway := sin(t * 1.3 + float(i) * 0.9) * 2.0
		var top := Vector2(x + sway, p.y - h)
		canvas.draw_line(Vector2(x, p.y), top, Color("5f7f3a"), 2.0)
		canvas.draw_line(Vector2(x, p.y), Vector2(x - 6.0 + sway * 0.5, p.y - h * 0.6), Color("6f9a44"), 1.0)
		if hsh % 3 != 0:
			canvas.draw_rect(Rect2(top + Vector2(-2.0, 2.0), Vector2(4.0, 10.0)), Color("6e4a30"), true)

## Lily pads on the water, one in flower.
static func draw_lily(canvas: CanvasItem, base: Vector2, sd: int) -> void:
	var p := base.round()
	for i in range(5):
		var hsh := _hash(i, sd, 43)
		var c := p + Vector2(float(hsh % 70) - 35.0, float((hsh / 70) % 16) - 8.0)
		var r := 7.0 + float(hsh % 6)
		_ellipse(canvas, c, r, r * 0.45, Color("4f8a3a"), 14)
		canvas.draw_line(c, c + Vector2(r * 0.8, -r * 0.2), Color("2f5a2a"), 1.0)
		if i == 2:
			canvas.draw_circle(c + Vector2(-2.0, -3.0), 3.0, Color("f2a7c8"))
			canvas.draw_circle(c + Vector2(-2.0, -3.0), 1.5, Color("f7e27a"))

## Half basketball court painted on the ground: border, the key, the
## free-throw circle and the three-point arc. rect = the court.
static func draw_court(canvas: CanvasItem, r: Rect2, surface: Color) -> void:
	canvas.draw_rect(r, Color("b8483a"), true)
	var inner := r.grow(-10.0)
	canvas.draw_rect(inner, surface, true)
	var line := Color("f2f0e6")
	canvas.draw_rect(inner, line, false, 2.0)
	var cx := inner.get_center().x
	var key := Rect2(Vector2(cx - 34.0, inner.position.y), Vector2(68.0, 84.0))
	canvas.draw_rect(key, surface.darkened(0.15), true)
	canvas.draw_rect(key, line, false, 2.0)
	canvas.draw_arc(Vector2(cx, key.end.y), 30.0, 0.0, PI, 16, line, 2.0)
	var hoop := Vector2(cx, inner.position.y + 14.0)
	var three := minf(inner.size.x * 0.5 - 12.0, 112.0)
	canvas.draw_arc(hoop, three, 0.15, PI - 0.15, 32, line, 2.0)
	canvas.draw_line(Vector2(cx - three * cos(0.15), inner.position.y), Vector2(cx - three * cos(0.15), hoop.y + three * sin(0.15)), line, 2.0)
	canvas.draw_line(Vector2(cx + three * cos(0.15), inner.position.y), Vector2(cx + three * cos(0.15), hoop.y + three * sin(0.15)), line, 2.0)
	canvas.draw_arc(Vector2(cx, inner.end.y), 30.0, PI, TAU, 16, line, 2.0)

## Basketball hoop on a pole behind the baseline.
static func draw_hoop(canvas: CanvasItem, base: Vector2) -> void:
	var p := base.round()
	canvas.draw_rect(Rect2(p + Vector2(-3.0, -128.0), Vector2(6.0, 128.0)), Color("2a4e7a"), true)
	canvas.draw_rect(Rect2(p + Vector2(-8.0, -4.0), Vector2(16.0, 4.0)), Color("5a6066"), true)
	var board := Rect2(p + Vector2(-28.0, -150.0), Vector2(56.0, 34.0))
	canvas.draw_rect(board, Color("f4f6f6"), true)
	canvas.draw_rect(board, Color("2a4e7a"), false, 2.0)
	canvas.draw_rect(Rect2(p + Vector2(-10.0, -140.0), Vector2(20.0, 14.0)), Color("c8402e"), false, 2.0)
	var rim := p + Vector2(0.0, -114.0)
	_ellipse_ring(canvas, rim, 10.0, 3.0, Color("e0661a"), 2.0, 14)
	for k in range(5):
		var x := rim.x - 9.0 + float(k) * 4.5
		canvas.draw_line(Vector2(x, rim.y + 1.0), Vector2(rim.x + (x - rim.x) * 0.6, rim.y + 12.0), Color(1.0, 1.0, 1.0, 0.8), 1.0)

## Picnic table with benches; an umbrella when given a colour.
static func draw_picnic(canvas: CanvasItem, base: Vector2, umbrella: Color) -> void:
	var p := base.round()
	var wood := Color("9a6a40")
	canvas.draw_rect(Rect2(p + Vector2(-44.0, -44.0), Vector2(88.0, 6.0)), wood.darkened(0.15), true)
	for lx: float in [-30.0, 26.0]:
		canvas.draw_line(p + Vector2(lx, -30.0), p + Vector2(lx - 6.0, -4.0), wood.darkened(0.3), 3.0)
		canvas.draw_line(p + Vector2(lx + 4.0, -30.0), p + Vector2(lx + 10.0, -4.0), wood.darkened(0.3), 3.0)
	var top := Rect2(p + Vector2(-40.0, -38.0), Vector2(80.0, 14.0))
	canvas.draw_rect(top, wood, true)
	for k in range(1, 4):
		canvas.draw_rect(Rect2(Vector2(top.position.x, top.position.y + float(k) * 3.5), Vector2(top.size.x, 1.0)), wood.darkened(0.2), true)
	canvas.draw_rect(Rect2(top.position, Vector2(top.size.x, 2.0)), wood.lightened(0.2), true)
	canvas.draw_rect(Rect2(p + Vector2(-44.0, -12.0), Vector2(88.0, 6.0)), wood, true)
	canvas.draw_rect(Rect2(p + Vector2(-44.0, -12.0), Vector2(88.0, 2.0)), wood.lightened(0.2), true)
	if umbrella.a > 0.0:
		canvas.draw_rect(Rect2(p + Vector2(-1.0, -90.0), Vector2(2.0, 60.0)), Color("6f777c"), true)
		var c := p + Vector2(0.0, -88.0)
		for k in range(6):
			var a0 := PI + float(k) / 6.0 * PI
			var a1 := PI + float(k + 1) / 6.0 * PI
			var seg := PackedVector2Array([c + Vector2(0.0, -10.0), c + Vector2(cos(a0) * 46.0, 8.0 + sin(a0) * -2.0), c + Vector2(cos(a1) * 46.0, 8.0 + sin(a1) * -2.0)])
			canvas.draw_colored_polygon(seg, umbrella if k % 2 == 0 else Color("f2f0e6"))

## Wooden trailhead sign under a little roof.
static func draw_trail_sign(canvas: CanvasItem, base: Vector2, title: String, line: String, font: Font) -> void:
	var p := base.round()
	var wood := Color("6e4a30")
	for sx: float in [-40.0, 34.0]:
		canvas.draw_rect(Rect2(p + Vector2(sx, -74.0), Vector2(6.0, 74.0)), wood, true)
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(-52.0, -74.0), p + Vector2(52.0, -74.0), p + Vector2(0.0, -94.0)]), Color("5a3a22"))
	var board := Rect2(p + Vector2(-44.0, -70.0), Vector2(88.0, 34.0))
	canvas.draw_rect(board, Color("a87a4a"), true)
	canvas.draw_rect(board, Color("5a3a22"), false, 2.0)
	canvas.draw_string(font, board.position + Vector2(0.0, 14.0), title, HORIZONTAL_ALIGNMENT_CENTER, board.size.x, 11, Color("2e1e10"))
	canvas.draw_string(font, board.position + Vector2(0.0, 28.0), line, HORIZONTAL_ALIGNMENT_CENTER, board.size.x, 9, Color("3e2a18"))

## Coin-operated binocular viewer on a post, looking out over the lake.
static func draw_telescope(canvas: CanvasItem, base: Vector2) -> void:
	var p := base.round()
	canvas.draw_rect(Rect2(p + Vector2(-8.0, -4.0), Vector2(16.0, 4.0)), Color("5a6066"), true)
	canvas.draw_rect(Rect2(p + Vector2(-3.0, -46.0), Vector2(6.0, 44.0)), Color("2f5a4a"), true)
	var head := Rect2(p + Vector2(-12.0, -64.0), Vector2(24.0, 18.0))
	canvas.draw_rect(head, Color("3d7a5a"), true)
	canvas.draw_rect(Rect2(head.position, Vector2(head.size.x, 3.0)), Color("5a9a78"), true)
	for ex: float in [-9.0, 3.0]:
		canvas.draw_rect(Rect2(p + Vector2(ex, -70.0), Vector2(6.0, 7.0)), Color("1b1d1f"), true)
	canvas.draw_rect(Rect2(p + Vector2(-4.0, -56.0), Vector2(8.0, 3.0)), Color("c9a24a"), true)
