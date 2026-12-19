extends RefCounted

# v0.209 The player's car models (systems/vehicles.gd): a city hatchback, a
# pickup, an SUV, an electric sedan and a sports coupe, next to the company
# sedan (drawn by vehicle_parts.gd car_side and vehicle_art.gd _car_end).
# Each has a side view (facing left/right) and an end view (front for down,
# back for up), drawn at art size round the ground point like every vehicle
# (vehicle_scale.gd scales them), with the same shading, glass, wheels and
# lamps as the traffic.

const VehicleParts = preload("res://scripts/vehicle_parts.gd")

const P := VehicleParts

## Side profiles for a car facing right (x forward, y up from the ground).
## body: the outline; windows: side glass (top edge first); pillars: dark
## pillar strips [x, y, w, h]; wheels: centre xs; r: wheel radius; wy: the
## wheel centre height; seams: door seam xs; head/tail: lamp rects.
const SIDE := {
	"hatch": {
		"body": [[-36, -11], [-37, -20], [-36.5, -38], [-34, -45], [-14, -46], [1, -45], [13, -32], [29, -29.5], [34.5, -26], [37, -19], [36, -11]],
		"windows": [[[-33, -43], [-21, -43.5], [-21, -32], [-34, -32]], [[-19, -43.5], [-4, -43.5], [-4, -32], [-19, -32]], [[-2, -43.5], [0.5, -43.5], [11, -32], [-2, -32]]],
		"pillars": [[-21, -44, 2.0, 12.0], [-4, -44, 2.0, 12.0]],
		"wheels": [-23.0, 23.0], "r": 7.5, "wy": -7.5, "seams": [-20.0, -3.0, 13.0],
		"head": [31.5, -27.0, 4.0, 3.0], "tail": [-37.0, -40.0, 2.5, 8.0],
		"shadow": 39.0,
	},
	"pickup": {
		"body": [[-46, -13], [-47, -31], [-11, -31], [-10, -49], [9, -49.5], [19, -34], [38, -32], [44, -28], [46, -20], [45.5, -13]],
		"windows": [[[-7.5, -46.5], [7.5, -46.5], [16.5, -34.5], [-7.5, -34.5]]],
		"pillars": [],
		"wheels": [-29.0, 29.0], "r": 9.0, "wy": -9.0, "seams": [-11.0, 17.0],
		"head": [40.5, -29.0, 4.5, 3.5], "tail": [-47.0, -30.0, 2.5, 7.0],
		"shadow": 49.0,
	},
	"suv": {
		"body": [[-44, -13], [-45, -22], [-44.5, -50], [-41, -55], [7, -55], [13, -53], [24, -36], [38, -33.5], [43.5, -28.5], [45, -20], [44, -13]],
		"windows": [[[-41, -51.5], [-29, -51.5], [-29, -38], [-42, -38]], [[-27, -51.5], [-9, -51.5], [-9, -38], [-27, -38]], [[-7, -51.5], [9.5, -51.5], [20.5, -38], [-7, -38]]],
		"pillars": [[-29, -52, 2.0, 14.5], [-9, -52, 2.0, 14.5]],
		"wheels": [-28.0, 28.0], "r": 9.0, "wy": -9.0, "seams": [-28.0, -8.0, 21.0],
		"head": [39.5, -31.0, 4.5, 3.0], "tail": [-45.0, -44.0, 2.5, 10.0],
		"shadow": 47.0,
	},
	"ev": {
		"body": [[-43, -12], [-44, -21], [-42.5, -28], [-35, -32], [-23, -43.5], [-12, -46], [4, -46], [12, -43.5], [24, -31.5], [38, -28.5], [43, -24], [44, -17], [43, -12]],
		"windows": [[[-21, -43], [-7, -44], [-7, -32.5], [-31, -32.5]], [[-5, -44], [5.5, -44], [20, -32.5], [-5, -32.5]]],
		"pillars": [[-7, -44.5, 2.0, 12.0]],
		"wheels": [-26.0, 26.0], "r": 8.0, "wy": -8.0, "seams": [-6.0, 17.0],
		"head": [38.0, -27.0, 5.0, 1.2], "tail": [-43.5, -29.0, 2.0, 2.0],
		"shadow": 45.0,
	},
	"sports": {
		"body": [[-43, -11], [-44, -19], [-42.5, -26], [-31, -29], [-17, -39], [-8, -40.5], [2, -40.5], [10, -37.5], [22, -28], [38, -24.5], [43, -20.5], [44.5, -15], [43, -11]],
		"windows": [[[-14.5, -37.5], [1, -38.5], [16, -29.5], [-23, -29.5]]],
		"pillars": [],
		"wheels": [-27.0, 27.0], "r": 8.5, "wy": -8.5, "seams": [-13.0, 15.0],
		"head": [37.0, -23.5, 5.5, 2.0], "tail": [-44.0, -24.0, 2.5, 3.0],
		"shadow": 45.0,
	},
}

## End views: hw = half width of the body; body_y/cab_y = the shoulder and
## the roof; roof_hw = half width of the roof; ride = tyre height.
const ENDS := {
	"hatch": {"hw": 28.0, "body_y": -31.0, "cab_y": -50.0, "roof_hw": 19.0, "ride": 11.0},
	"pickup": {"hw": 33.0, "body_y": -35.0, "cab_y": -54.0, "roof_hw": 22.0, "ride": 13.0},
	"suv": {"hw": 33.0, "body_y": -36.0, "cab_y": -58.0, "roof_hw": 25.0, "ride": 13.0},
	"ev": {"hw": 31.0, "body_y": -31.0, "cab_y": -48.0, "roof_hw": 18.0, "ride": 11.0},
	"sports": {"hw": 34.0, "body_y": -25.0, "cab_y": -40.0, "roof_hw": 16.0, "ride": 10.0},
}

static func has_model(model: String) -> bool:
	return SIDE.has(model)

static func shadow_rx(model: String) -> float:
	return float((SIDE.get(model, {}) as Dictionary).get("shadow", 44.0))

# ---------------------------------------------------------------------------
# Side view
# ---------------------------------------------------------------------------

static func side(canvas: CanvasItem, p: Vector2, right: bool, model: String, col: Color, t: float, moving: bool) -> void:
	var m: Dictionary = SIDE[model]
	var s := 1.0 if right else -1.0
	P.ground_shadow(canvas, p + Vector2(0.0, -1.0), float(m["shadow"]), 4.0)
	var body := P.pts(p, s, m["body"])
	var top := 0.0
	for v in (m["body"] as Array):
		top = minf(top, float(v[1]))
	P.shaded(canvas, body, col.lightened(0.2), col.darkened(0.3), top, -11.0)
	match model:
		"pickup":
			_pickup_bed(canvas, p, s, col)
		"suv":
			_roof_rails(canvas, p, s, -41.0, 6.0, -55.0)
	# Glass and pillars.
	for w in (m["windows"] as Array):
		P.glass(canvas, P.pt(p, s, w[0][0], w[0][1]), P.pt(p, s, w[1][0], w[1][1]), P.pt(p, s, w[2][0], w[2][1]), P.pt(p, s, w[3][0], w[3][1]))
	for pl in (m["pillars"] as Array):
		canvas.draw_rect(P.rc(p, s, pl[0], pl[1], pl[2], pl[3]), P.TRIM, true)
	# The shoulder line and the crease along the doors.
	var shoulder := -27.0 if model != "sports" else -23.5
	if model == "suv":
		shoulder = -33.0
	elif model == "pickup":
		shoulder = -30.0
	var x_back := float((m["body"] as Array)[0][0]) + 2.0
	var x_front := float((m["body"] as Array)[(m["body"] as Array).size() - 1][0]) - 4.0
	canvas.draw_line(P.pt(p, s, x_back, shoulder - 0.5), P.pt(p, s, x_front, shoulder - 1.5), col.lightened(0.38), 0.8)
	canvas.draw_line(P.pt(p, s, x_back, -20.0), P.pt(p, s, x_front + 1.0, -20.0), col.darkened(0.35), 0.6)
	# Door seams and handles, the mirror.
	var seams: Array = m["seams"]
	for x in seams:
		canvas.draw_line(P.pt(p, s, float(x), shoulder - 2.0), P.pt(p, s, float(x), -14.0), col.darkened(0.45), 0.6)
	for k in range(seams.size() - 1):
		var hx := float(seams[k + 1]) - 6.0
		if model == "ev":
			canvas.draw_rect(P.rc(p, s, hx, shoulder + 1.5, 4.0, 0.8), col.darkened(0.3), true)
		else:
			canvas.draw_rect(P.rc(p, s, hx, shoulder + 1.5, 3.5, 1.0), P.CHROME, true)
	var wins: Array = m["windows"]
	var front_win: Array = wins[wins.size() - 1]
	var mx := float(front_win[2][0])
	var my := float(front_win[2][1])
	P.shaded(canvas, P.pts(p, s, [[mx - 1.0, my - 1.5], [mx + 3.0, my - 2.5], [mx + 4.0, my + 0.5], [mx, my + 1.5]]), col.lightened(0.1), col.darkened(0.3), my - 2.5, my + 1.5)
	# Bumpers, sill and lamps.
	var xb := float((m["body"] as Array)[0][0])
	var xf := float((m["body"] as Array)[(m["body"] as Array).size() - 1][0])
	canvas.draw_rect(P.rc(p, s, xb - 1.5, -17.0, 7.0, 4.5), P.TRIM, true)
	canvas.draw_rect(P.rc(p, s, xf - 5.5, -17.0, 7.0, 4.5), P.TRIM, true)
	var w0 := float((m["wheels"] as Array)[0])
	var w1 := float((m["wheels"] as Array)[1])
	var r := float(m["r"])
	canvas.draw_rect(P.rc(p, s, w0 + r + 1.0, -13.5, (w1 - r - 1.0) - (w0 + r + 1.0), 2.5), col.darkened(0.5), true)
	var hd: Array = m["head"]
	var tl: Array = m["tail"]
	if model == "ev":
		# Light bars front and back.
		canvas.draw_rect(P.rc(p, s, hd[0], hd[1], hd[2], hd[3]), P.HEAD, true)
		canvas.draw_rect(P.rc(p, s, hd[0] - 1.0, hd[1] - 0.4, hd[2] + 1.0, 0.4), P.HEAD.lightened(0.5), true)
		canvas.draw_rect(P.rc(p, s, tl[0], tl[1], tl[2], tl[3]), P.TAIL, true)
		# Charge port door and the aero underbody line.
		canvas.draw_rect(P.rc(p, s, -38.0, -25.5, 3.0, 2.0), col.darkened(0.2), false, 0.5)
		canvas.draw_line(P.pt(p, s, w0 + r, -12.0), P.pt(p, s, w1 - r, -12.0), P.TRIM, 1.0)
	else:
		P.lamp(canvas, P.rc(p, s, hd[0], hd[1], hd[2], hd[3]), P.HEAD)
		P.lamp(canvas, P.rc(p, s, hd[0] - 2.0, -21.5, 3.0, 1.5), P.AMBER)
		P.lamp(canvas, P.rc(p, s, tl[0], tl[1], tl[2], tl[3]), P.TAIL)
	canvas.draw_rect(P.rc(p, s, xf - 3.0, -15.5, 2.0, 1.5), Color("e6e6e0"), true)
	match model:
		"sports":
			_sports_details(canvas, p, s, col)
		"hatch":
			# A small roof spoiler over the hatch.
			P.shaded(canvas, P.pts(p, s, [[-35, -46.5], [-27, -47], [-27, -45], [-34.5, -44.5]]), col.lightened(0.1), col.darkened(0.3), -47.0, -44.5)
		"suv":
			# Black wheel-arch and sill cladding.
			canvas.draw_rect(P.rc(p, s, -44.0, -16.5, 88.0, 3.5), Color("2b2f34"), true)
		"pickup":
			# Tow hitch and step.
			canvas.draw_rect(P.rc(p, s, -50.0, -15.0, 4.0, 2.0), Color("3a3f44"), true)
			canvas.draw_circle(P.pt(p, s, -50.0, -15.5), 1.5, P.CHROME)
	# Wheels last, in their arches.
	var spokes := 5
	var rim := P.RIM
	match model:
		"sports":
			spokes = 10
			rim = Color("d6dadd")
		"ev":
			spokes = 3
			rim = Color("5d6469")
		"pickup", "suv":
			spokes = 6
			rim = Color("9aa2a8")
	for x2 in (m["wheels"] as Array):
		var c := P.pt(p, s, float(x2), float(m["wy"]))
		P.arch(canvas, c, r + 2.0)
		P.wheel(canvas, c, r, t, moving, spokes, rim)
		if model == "sports":
			canvas.draw_rect(Rect2(c + Vector2(-1.0 * s - 1.0, -r * 0.55), Vector2(2.0, 3.0)), VehicleParts.TAIL, true)
		elif model == "ev":
			canvas.draw_circle(c, r * 0.5, Color("3a4046"))
			canvas.draw_circle(c, r * 0.16, P.CHROME)

static func _pickup_bed(canvas: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	# The bed's top rail and the box behind the cab; the tailgate seam.
	canvas.draw_rect(P.rc(p, s, -47.0, -32.5, 37.0, 2.0), col.lightened(0.25), true)
	canvas.draw_rect(P.rc(p, s, -47.0, -30.5, 37.0, 1.0), col.darkened(0.4), true)
	canvas.draw_line(P.pt(p, s, -43.0, -30.0), P.pt(p, s, -43.0, -15.0), col.darkened(0.45), 0.6)
	canvas.draw_rect(P.rc(p, s, -44.5, -27.0, 1.0, 2.0), P.CHROME, true)
	# A toolbox in the bed and the cab's back window.
	P.shaded(canvas, P.pts(p, s, [[-14, -36], [-11, -36], [-11, -31], [-14, -31]]), Color("9aa2a8"), Color("5d6469"), -36.0, -31.0)
	canvas.draw_rect(P.rc(p, s, -11.0, -47.5, 2.0, 12.0), P.TRIM, true)
	# Fuel door.
	canvas.draw_rect(P.rc(p, s, -30.0, -26.0, 3.0, 3.0), col.darkened(0.2), false, 0.5)

static func _roof_rails(canvas: CanvasItem, p: Vector2, s: float, x0: float, x1: float, y: float) -> void:
	canvas.draw_rect(P.rc(p, s, x0, y - 2.5, x1 - x0, 1.5), Color("2b2f34"), true)
	canvas.draw_rect(P.rc(p, s, x0, y - 2.5, x1 - x0, 0.5), Color("8a9096"), true)
	for x in [x0 + 2.0, (x0 + x1) * 0.5, x1 - 4.0]:
		canvas.draw_rect(P.rc(p, s, float(x), y - 1.5, 2.0, 1.5), Color("2b2f34"), true)

static func _sports_details(canvas: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	# Rear wing on two posts, side intake, bonnet vent, twin exhausts.
	for x in [-40.0, -34.0]:
		canvas.draw_rect(P.rc(p, s, float(x), -31.0, 1.2, 4.0), P.TRIM, true)
	P.shaded(canvas, P.pts(p, s, [[-45, -33.5], [-31, -33], [-31, -31], [-45, -31.5]]), col.lightened(0.15), col.darkened(0.35), -33.5, -31.0)
	canvas.draw_rect(P.rc(p, s, -45.0, -33.8, 14.5, 0.6), col.lightened(0.5), true)
	canvas.draw_colored_polygon(P.pts(p, s, [[-21, -25], [-13, -26], [-13, -19], [-18, -19]]), Color("15181a"))
	for k in range(3):
		canvas.draw_line(P.pt(p, s, -20.0 + float(k) * 2.2, -24.5), P.pt(p, s, -17.0 + float(k) * 1.6, -19.5), Color("3a3f44"), 0.5)
	canvas.draw_line(P.pt(p, s, 18, -27.0), P.pt(p, s, 28, -25.5), col.darkened(0.4), 0.8)
	for y in [-14.0, -12.0]:
		canvas.draw_rect(P.rc(p, s, -46.0, float(y), 3.0, 1.5), P.CHROME, true)
	# Splitter under the nose.
	canvas.draw_rect(P.rc(p, s, 36.0, -12.0, 9.0, 1.2), Color("15181a"), true)

# ---------------------------------------------------------------------------
# End view (front for facing down, back for facing up)
# ---------------------------------------------------------------------------

static func end(canvas: CanvasItem, p: Vector2, model: String, col: Color, front: bool) -> void:
	var e: Dictionary = ENDS[model]
	var hw := float(e["hw"])
	var by := float(e["body_y"])
	var cy := float(e["cab_y"])
	var rw := float(e["roof_hw"])
	var ride := float(e["ride"])
	var bottom := -ride + 1.0
	# Tyres under the body.
	var tw := 9.0 if model in ["pickup", "suv", "sports"] else 8.0
	for sx in [-1.0, 1.0]:
		var x0 := float(sx) * (hw - 4.0) - tw * 0.5
		P.shaded(canvas, PackedVector2Array([p + Vector2(x0, -ride), p + Vector2(x0 + tw, -ride), p + Vector2(x0 + tw, 0), p + Vector2(x0, 0)]), Color("2b2f34"), P.TYRE, -ride, 0.0)
	# Body and cabin.
	var body := PackedVector2Array([p + Vector2(-hw + 1.0, bottom), p + Vector2(-hw, by + 7.0), p + Vector2(-hw + 3.0, by), p + Vector2(hw - 3.0, by), p + Vector2(hw, by + 7.0), p + Vector2(hw - 1.0, bottom)])
	P.shaded(canvas, body, col.lightened(0.2), col.darkened(0.3), by, bottom)
	var cab_base := hw - 4.0
	var cabin := PackedVector2Array([p + Vector2(-cab_base, by), p + Vector2(-rw, cy), p + Vector2(rw, cy), p + Vector2(cab_base, by)])
	P.shaded(canvas, cabin, col.lightened(0.1), col.darkened(0.15), cy, by)
	canvas.draw_line(p + Vector2(-rw + 1.0, cy + 0.5), p + Vector2(rw - 1.0, cy + 0.5), col.lightened(0.45), 1.0)
	var gl_top := cy + 2.0
	var gl_bot := by - 2.0
	var f := (gl_bot - cy) / maxf(1.0, by - cy)
	var half_bot := rw + (cab_base - rw) * f - 3.0
	var half_top := rw - 2.0
	if model == "pickup" and not front:
		# The cab's small back window over the tailgate.
		P.glass(canvas, p + Vector2(-half_top + 4.0, gl_top + 2.0), p + Vector2(half_top - 4.0, gl_top + 2.0), p + Vector2(half_top - 3.0, gl_top + 9.0), p + Vector2(-half_top + 3.0, gl_top + 9.0))
	else:
		P.glass(canvas, p + Vector2(-half_top, gl_top), p + Vector2(half_top, gl_top), p + Vector2(half_bot, gl_bot), p + Vector2(-half_bot, gl_bot))
	if model == "suv":
		for sx2 in [-1.0, 1.0]:
			canvas.draw_rect(Rect2(p + Vector2(float(sx2) * (rw - 3.0) - 1.0, cy - 2.5), Vector2(2.0, 2.5)), Color("2b2f34"), true)
		canvas.draw_rect(Rect2(p + Vector2(-rw + 2.0, cy - 3.0), Vector2(rw * 2.0 - 4.0, 1.2)), Color("2b2f34"), true)
	# Mirrors.
	for sx3 in [-1.0, 1.0]:
		var mxx := float(sx3) * cab_base
		P.shaded(canvas, PackedVector2Array([p + Vector2(mxx, by - 4.0), p + Vector2(mxx + float(sx3) * 7.0, by - 5.0), p + Vector2(mxx + float(sx3) * 7.0, by), p + Vector2(mxx + float(sx3) * 1.0, by)]), col.lightened(0.1), col.darkened(0.35), by - 5.0, by)
	var mid := (by + bottom) * 0.5
	if front:
		_end_front(canvas, p, model, col, hw, by, mid)
	else:
		_end_back(canvas, p, model, col, hw, by, mid, rw, cy)
	# Plate and bumper.
	var py := bottom - 7.0
	canvas.draw_rect(Rect2(p + Vector2(-8.0, py), Vector2(16.0, 5.0)), Color("e6e6e0"), true)
	canvas.draw_rect(Rect2(p + Vector2(-8.0, py), Vector2(16.0, 5.0)), P.TRIM, false, 0.5)
	for k2 in range(4):
		canvas.draw_rect(Rect2(p + Vector2(-6.0 + float(k2) * 3.4, py + 1.5), Vector2(2.0, 2.0)), Color("2a2e33"), true)
	var bump_col := Color("2b2f34") if model in ["suv", "pickup"] else Color("5d6469")
	P.shaded(canvas, PackedVector2Array([p + Vector2(-hw, bottom - 2.0), p + Vector2(hw, bottom - 2.0), p + Vector2(hw - 1.0, bottom + 2.0), p + Vector2(-hw + 1.0, bottom + 2.0)]), bump_col, P.TRIM, bottom - 2.0, bottom + 2.0)

static func _end_front(canvas: CanvasItem, p: Vector2, model: String, col: Color, hw: float, by: float, mid: float) -> void:
	match model:
		"ev":
			# No grille: a light bar across the nose and a low intake.
			canvas.draw_rect(Rect2(p + Vector2(-hw + 4.0, by + 3.0), Vector2(hw * 2.0 - 8.0, 1.5)), P.HEAD, true)
			canvas.draw_rect(Rect2(p + Vector2(-hw + 4.0, by + 3.0), Vector2(hw * 2.0 - 8.0, 0.5)), P.HEAD.lightened(0.5), true)
			canvas.draw_rect(Rect2(p + Vector2(-10.0, mid + 3.0), Vector2(20.0, 3.0)), P.TRIM, true)
			canvas.draw_circle(p + Vector2(0.0, by + 7.0), 1.4, P.CHROME)
		"sports":
			# Wide low intakes, slim lamps, a splitter.
			for sx in [-1.0, 1.0]:
				var lr := Rect2(p + Vector2(float(sx) * (hw - 9.0) - 5.0, by + 2.0), Vector2(10.0, 2.5))
				P.lamp(canvas, lr, P.HEAD)
				canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(float(sx) * 8.0, mid), p + Vector2(float(sx) * (hw - 4.0), mid - 2.0), p + Vector2(float(sx) * (hw - 4.0), mid + 4.0), p + Vector2(float(sx) * 8.0, mid + 4.0)]), Color("15181a"))
			canvas.draw_rect(Rect2(p + Vector2(-7.0, mid - 1.0), Vector2(14.0, 4.0)), Color("15181a"), true)
			canvas.draw_circle(p + Vector2(0.0, by + 4.0), 1.5, Color("ffcf3a"))
		"pickup", "suv":
			# A big grille with bars and square lamps.
			var gw := 15.0 if model == "pickup" else 13.0
			var g := Rect2(p + Vector2(-gw, by + 2.0), Vector2(gw * 2.0, mid - by + 1.0))
			canvas.draw_rect(g, Color("8a9096") if model == "pickup" else P.TRIM, true)
			var yy := g.position.y + 1.5
			while yy < g.end.y - 1.0:
				canvas.draw_rect(Rect2(Vector2(g.position.x + 1.0, yy), Vector2(g.size.x - 2.0, 1.0)), Color("2b2f34") if model == "pickup" else Color("5d6469"), true)
				yy += 2.5
			canvas.draw_circle(g.get_center(), 1.8, P.CHROME)
			for sx2 in [-1.0, 1.0]:
				P.lamp(canvas, Rect2(p + Vector2(float(sx2) * (gw + 8.0) - 4.5, by + 2.0), Vector2(9.0, 5.0)), P.HEAD)
				P.lamp(canvas, Rect2(p + Vector2(float(sx2) * (hw - 6.0) - 1.5, mid + 3.0), Vector2(3.0, 2.0)), P.AMBER)
		_:
			# The hatchback: a small grille and round-cornered lamps.
			canvas.draw_rect(Rect2(p + Vector2(-9.0, by + 4.0), Vector2(18.0, 6.0)), P.TRIM, true)
			for k in range(3):
				canvas.draw_rect(Rect2(p + Vector2(-8.0, by + 5.0 + float(k) * 1.8), Vector2(16.0, 0.8)), Color("5d6469"), true)
			canvas.draw_circle(p + Vector2(0.0, by + 7.0), 1.4, P.CHROME)
			for sx3 in [-1.0, 1.0]:
				P.lamp(canvas, Rect2(p + Vector2(float(sx3) * 19.0 - 4.0, by + 2.0), Vector2(8.0, 4.0)), P.HEAD)

static func _end_back(canvas: CanvasItem, p: Vector2, model: String, col: Color, hw: float, by: float, mid: float, rw: float, cy: float) -> void:
	match model:
		"ev":
			canvas.draw_rect(Rect2(p + Vector2(-hw + 3.0, by + 2.0), Vector2(hw * 2.0 - 6.0, 2.0)), P.TAIL, true)
			canvas.draw_rect(Rect2(p + Vector2(-hw + 3.0, by + 2.0), Vector2(hw * 2.0 - 6.0, 0.6)), P.TAIL.lightened(0.4), true)
		"sports":
			# The wing across the back, quad exhausts.
			canvas.draw_rect(Rect2(p + Vector2(-hw + 2.0, by - 5.0), Vector2(hw * 2.0 - 4.0, 2.5)), col.darkened(0.2), true)
			canvas.draw_rect(Rect2(p + Vector2(-hw + 2.0, by - 5.0), Vector2(hw * 2.0 - 4.0, 0.6)), col.lightened(0.4), true)
			for sx in [-1.0, 1.0]:
				canvas.draw_rect(Rect2(p + Vector2(float(sx) * 12.0 - 0.6, by - 3.0), Vector2(1.2, 3.0)), P.TRIM, true)
				P.lamp(canvas, Rect2(p + Vector2(float(sx) * (hw - 9.0) - 5.0, by + 2.0), Vector2(10.0, 2.5)), P.TAIL)
				for k in range(2):
					canvas.draw_circle(p + Vector2(float(sx) * (8.0 + float(k) * 4.0), mid + 5.0), 1.5, P.CHROME)
					canvas.draw_circle(p + Vector2(float(sx) * (8.0 + float(k) * 4.0), mid + 5.0), 0.8, Color("15181a"))
			canvas.draw_rect(Rect2(p + Vector2(-10.0, mid + 2.0), Vector2(20.0, 4.0)), Color("15181a"), true)
		"pickup":
			# Tailgate with its handle and the lamps up the corners.
			canvas.draw_line(p + Vector2(-hw + 3.0, by + 1.0), p + Vector2(hw - 3.0, by + 1.0), col.lightened(0.3), 1.0)
			canvas.draw_rect(Rect2(p + Vector2(-4.0, by + 4.0), Vector2(8.0, 2.0)), P.TRIM, true)
			for sx2 in [-1.0, 1.0]:
				P.lamp(canvas, Rect2(p + Vector2(float(sx2) * (hw - 3.0) - 2.0, by + 1.0), Vector2(4.0, 9.0)), P.TAIL)
		"suv":
			# Spare wheel on the tailgate, tall lamps.
			for sx3 in [-1.0, 1.0]:
				P.lamp(canvas, Rect2(p + Vector2(float(sx3) * (hw - 3.0) - 2.5, by - 8.0), Vector2(5.0, 12.0)), P.TAIL)
			var c := p + Vector2(0.0, mid - 2.0)
			canvas.draw_circle(c, 8.0, P.TYRE)
			canvas.draw_circle(c, 5.0, Color("2b2f34"))
			canvas.draw_circle(c, 2.0, Color("8a9096"))
		_:
			for sx4 in [-1.0, 1.0]:
				P.lamp(canvas, Rect2(p + Vector2(float(sx4) * (hw - 4.0) - 2.5, by - 6.0), Vector2(5.0, 9.0)), P.TAIL)
			canvas.draw_rect(Rect2(p + Vector2(-2.5, by + 3.0), Vector2(5.0, 1.5)), P.CHROME, true)
			# Wiper on the hatch glass.
			canvas.draw_line(p + Vector2(0.0, by - 3.0), p + Vector2(-9.0, by - 9.0), P.TRIM, 0.8)
