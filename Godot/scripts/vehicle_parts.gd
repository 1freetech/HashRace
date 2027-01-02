extends RefCounted

# v0.206 Detailed vehicle art, shared by the traffic (grid_scenery.gd), the
# port trucks (port_scenery.gd), the oil tankers (frontier_scenery.gd) and
# the player's own car (vehicle_art.gd). Everything here is drawn at art
# size (1x) round a ground point and scaled by vehicle_scale.gd, so half-
# pixel details land as single screen pixels. Lengths and heights match the
# old art, so footprints and layouts are unchanged.
#
# Bodies are shaded top to bottom (vertex colours), glass carries a sky
# reflection, wheels have tyres, rims, hubs and arches, and each vehicle has
# its lamps, bumpers, mirrors, seams and handles.

const Night = preload("res://scripts/region_night.gd")

const TYRE := Color("17191c")
const SIDEWALL := Color("2b2f34")
const RIM := Color("b9c0c6")
const RIM_DARK := Color("7b838a")
const ARCH := Color("0e1012")
const GLASS := Color("22303d")
const GLASS_SKY := Color("6f8fa8")
const TRIM := Color("2a2e33")
const CHROME := Color("d5dadd")
const HEAD := Color("fff4c8")
const AMBER := Color("ffb347")
const TAIL := Color("d8322a")
const SHADOW := Color(0.04, 0.07, 0.08, 0.28)

# ---------------------------------------------------------------------------
# Shared parts
# ---------------------------------------------------------------------------

## A point on a vehicle facing right (s = 1) or left (s = -1).
static func pt(p: Vector2, s: float, x: float, y: float) -> Vector2:
	return p + Vector2(x * s, y)

## A rect given for a right-facing vehicle, mirrored for a left-facing one.
static func rc(p: Vector2, s: float, x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2(Vector2(p.x + (x if s > 0.0 else -x - w), p.y + y), Vector2(w, h))

static func pts(p: Vector2, s: float, xy: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in xy:
		out.append(pt(p, s, float(v[0]), float(v[1])))
	return out

## A polygon lit from above: `top` at y0 fading to `bottom` at y1.
static func shaded(canvas: CanvasItem, poly: PackedVector2Array, top: Color, bottom: Color, y0: float, y1: float) -> void:
	var cols := PackedColorArray()
	for v in poly:
		cols.append(top.lerp(bottom, clampf((v.y - y0) / maxf(y1 - y0, 1.0), 0.0, 1.0)))
	canvas.draw_polygon(poly, cols)

static func ground_shadow(canvas: CanvasItem, c: Vector2, rx: float, ry: float) -> void:
	var poly := PackedVector2Array()
	for i in range(20):
		var a := TAU * float(i) / 20.0
		poly.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	canvas.draw_colored_polygon(poly, SHADOW)

## A window (four corners, top edge first) with a sky reflection: a light
## top edge and a diagonal streak.
static func glass(canvas: CanvasItem, a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> void:
	shaded(canvas, PackedVector2Array([a, b, c, d]), GLASS_SKY.darkened(0.35), GLASS, minf(a.y, b.y), maxf(c.y, d.y))
	canvas.draw_line(a, b, GLASS_SKY.lightened(0.2), 0.8)
	var streak := PackedVector2Array([a.lerp(b, 0.52), a.lerp(b, 0.66), d.lerp(c, 0.46), d.lerp(c, 0.32)])
	canvas.draw_colored_polygon(streak, Color(1.0, 1.0, 1.0, 0.16))
	var thin := PackedVector2Array([a.lerp(b, 0.72), a.lerp(b, 0.76), d.lerp(c, 0.56), d.lerp(c, 0.52)])
	canvas.draw_colored_polygon(thin, Color(1.0, 1.0, 1.0, 0.10))

## The dark wheel well over a wheel (upper half).
static func arch(canvas: CanvasItem, c: Vector2, r: float) -> void:
	var poly := PackedVector2Array()
	for i in range(13):
		var a := PI + PI * float(i) / 12.0
		poly.append(c + Vector2(cos(a), sin(a)) * r)
	poly.append(c + Vector2(r, 2.0))
	poly.append(c + Vector2(-r, 2.0))
	canvas.draw_colored_polygon(poly, ARCH)

## Tyre, sidewall, rim with spokes (turning while it drives), hub and nuts.
static func wheel(canvas: CanvasItem, c: Vector2, r: float, t: float, moving: bool, spokes: int = 5, rim_col: Color = RIM) -> void:
	canvas.draw_circle(c, r, TYRE)
	canvas.draw_circle(c, r * 0.84, SIDEWALL)
	canvas.draw_arc(c, r * 0.93, PI * 1.12, PI * 1.88, 12, Color("3b4046"), maxf(0.5, r * 0.09))
	var rr := r * 0.62
	# v0.215 A lit rim lip, the barrel and a brake disc behind the spokes.
	canvas.draw_circle(c, rr, rim_col.lightened(0.15))
	canvas.draw_arc(c, rr - 0.3, PI * 1.1, PI * 1.9, 10, rim_col.lightened(0.45), 0.5)
	canvas.draw_circle(c, rr * 0.88, Color("1b1f23"))
	canvas.draw_circle(c, rr * 0.7, Color("7f858b"))
	canvas.draw_circle(c, rr * 0.36, Color("4a5056"))
	var spin := t * 9.0 if moving else 0.0
	for k in range(spokes):
		var a := spin + TAU * float(k) / float(spokes) + c.x * 0.05
		var dir := Vector2(cos(a), sin(a))
		canvas.draw_line(c + dir * rr * 0.32, c + dir * rr * 0.86, rim_col.darkened(0.35), maxf(0.9, r * 0.14))
		canvas.draw_line(c + dir * rr * 0.32, c + dir * rr * 0.86, rim_col, maxf(0.5, r * 0.08))
	if moving:
		canvas.draw_arc(c, rr * 0.58, 0.0, TAU, 24, Color(rim_col, 0.35), rr * 0.5)
	canvas.draw_circle(c, rr * 0.34, RIM_DARK)
	canvas.draw_circle(c, rr * 0.16, CHROME)
	# Tread blocks on the tyre's rim.
	for k in range(10):
		var a2 := spin + TAU * float(k) / 10.0
		var o := Vector2(cos(a2), sin(a2))
		canvas.draw_line(c + o * r * 0.88, c + o * r, Color("0a0b0d"), 0.8)

## A lamp with a lit core and a soft glow.
static func lamp(canvas: CanvasItem, r: Rect2, col: Color) -> void:
	canvas.draw_rect(r.grow(0.6), TRIM, true)
	canvas.draw_rect(r, col, true)
	canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, maxf(0.6, r.size.y * 0.35))), col.lightened(0.45), true)

## v0.215 Someone behind tinted glass: a head and shoulders in shadow, the
## drivers of vans, buses and trucks (and bus passengers).
static func silhouette(canvas: CanvasItem, c: Vector2, bottom: float, r: float = 3.8) -> void:
	var col := Color(0.03, 0.05, 0.07, 0.55)
	canvas.draw_circle(c, r, col)
	var top := c.y + r * 0.75
	if bottom > top:
		canvas.draw_rect(Rect2(Vector2(c.x - r * 1.45, top), Vector2(r * 2.9, bottom - top)), col, true)

# ---------------------------------------------------------------------------
# Car (84 long, roof 45 up)
# ---------------------------------------------------------------------------

static func car_side(canvas: CanvasItem, p: Vector2, right: bool, col: Color, t: float, moving: bool) -> void:
	var s := 1.0 if right else -1.0
	ground_shadow(canvas, p + Vector2(0.0, -1.0), 44.0, 4.0)
	var body := pts(p, s, [[-42, -11], [-43, -20], [-42, -27], [-31, -30], [-23, -43], [-18, -45], [6, -45], [11, -43], [21, -31],
		[36, -29], [41, -26], [43, -20], [42, -11]])
	shaded(canvas, body, col.lightened(0.2), col.darkened(0.3), -45.0, -11.0)
	# Roof highlight, shoulder line and the crease along the doors.
	canvas.draw_line(pt(p, s, -18, -44.5), pt(p, s, 6, -44.5), col.lightened(0.45), 1.0)
	canvas.draw_line(pt(p, s, -41, -27.5), pt(p, s, 36, -28.5), col.lightened(0.38), 0.8)
	canvas.draw_line(pt(p, s, -40, -20.0), pt(p, s, 41, -20.0), col.darkened(0.35), 0.6)
	# Greenhouse: rear and front side glass split by the B-pillar.
	glass(canvas, pt(p, s, -21.5, -42), pt(p, s, -7.5, -42), pt(p, s, -7.5, -31.5), pt(p, s, -28.5, -31.5))
	glass(canvas, pt(p, s, -5, -42), pt(p, s, 8.5, -42), pt(p, s, 18, -31.5), pt(p, s, -5, -31.5))
	canvas.draw_rect(rc(p, s, -7.5, -42.5, 2.5, 12.0), TRIM, true)
	canvas.draw_line(pt(p, s, -22, -42.5), pt(p, s, 9, -42.5), TRIM, 0.8)
	# Doors: seams, handles, the mirror.
	for x: float in [-26.0, -6.2, 16.0]:
		canvas.draw_line(pt(p, s, x, -30.0), pt(p, s, x - (1.0 if x > 0.0 else 0.0), -14.0), col.darkened(0.45), 0.6)
	canvas.draw_rect(rc(p, s, -12.0, -26.0, 3.5, 1.0), CHROME, true)
	canvas.draw_rect(rc(p, s, 9.0, -26.0, 3.5, 1.0), CHROME, true)
	shaded(canvas, pts(p, s, [[17, -33], [21, -34], [22, -31], [18, -30]]), col.lightened(0.1), col.darkened(0.3), -34.0, -30.0)
	# Bumpers, sill, lamps.
	canvas.draw_rect(rc(p, s, -43.5, -17.0, 7.0, 4.5), TRIM, true)
	canvas.draw_rect(rc(p, s, 37.0, -17.0, 6.5, 4.5), TRIM, true)
	canvas.draw_rect(rc(p, s, -30.0, -13.5, 46.0, 2.5), col.darkened(0.5), true)
	lamp(canvas, rc(p, s, 38.5, -26.0, 4.0, 3.0), HEAD)
	lamp(canvas, rc(p, s, 36.5, -21.5, 3.0, 1.5), AMBER)
	lamp(canvas, rc(p, s, -43.0, -26.5, 2.5, 4.5), TAIL)
	canvas.draw_rect(rc(p, s, 40.0, -15.5, 2.0, 1.5), Color("e6e6e0"), true)
	for x2: float in [-26.0, 26.0]:
		arch(canvas, pt(p, s, x2, -8.0), 10.0)
		wheel(canvas, pt(p, s, x2, -8.0), 8.0, t, moving)

# ---------------------------------------------------------------------------
# Van (104 long, roof 60 up)
# ---------------------------------------------------------------------------

static func van_side(canvas: CanvasItem, p: Vector2, right: bool, col: Color, t: float, moving: bool) -> void:
	var s := 1.0 if right else -1.0
	ground_shadow(canvas, p + Vector2(0.0, -1.0), 54.0, 4.5)
	var body := pts(p, s, [[-52, -11], [-52, -57], [-50, -59], [26, -59], [31, -56], [44, -36], [50, -33], [52, -27], [52, -11]])
	shaded(canvas, body, col.lightened(0.15), col.darkened(0.28), -59.0, -11.0)
	canvas.draw_line(pt(p, s, -50, -58.5), pt(p, s, 26, -58.5), col.lightened(0.4), 1.0)
	# Livery stripe and the sliding door.
	canvas.draw_rect(rc(p, s, -52.0, -32.0, 96.0, 4.0), Color("ff9f6b"), true)
	canvas.draw_rect(rc(p, s, -52.0, -28.0, 96.0, 1.0), Color("d9733d"), true)
	canvas.draw_rect(rc(p, s, -2.0, -54.0, 0.7, 41.0), col.darkened(0.4), true)
	canvas.draw_rect(rc(p, s, 21.0, -54.0, 0.7, 41.0), col.darkened(0.4), true)
	canvas.draw_rect(rc(p, s, -2.0, -55.0, 23.0, 0.7), col.darkened(0.3), true)
	canvas.draw_rect(rc(p, s, 3.0, -38.0, 4.0, 1.0), CHROME, true)
	canvas.draw_rect(rc(p, s, 25.0, -38.0, 3.5, 1.0), CHROME, true)
	# Cab glass, a rear side window, mirror.
	glass(canvas, pt(p, s, 23.5, -53), pt(p, s, 29, -53), pt(p, s, 40, -38), pt(p, s, 23.5, -38))
	glass(canvas, pt(p, s, -44, -53), pt(p, s, -18, -53), pt(p, s, -18, -42), pt(p, s, -44, -42))
	if moving:
		silhouette(canvas, pt(p, s, 28.5, -46.0), p.y - 38.0)
	shaded(canvas, pts(p, s, [[39, -41], [43, -42], [44, -37], [40, -36]]), col.lightened(0.1), TRIM, -42.0, -36.0)
	# Roof rack.
	canvas.draw_rect(rc(p, s, -38.0, -63.0, 60.0, 1.5), Color("8a8f94"), true)
	for k in range(5):
		canvas.draw_rect(rc(p, s, -36.0 + float(k) * 14.0, -63.0, 1.2, 4.5), Color("8a8f94"), true)
	# Bumpers, lamps, rear doors' seam.
	canvas.draw_rect(rc(p, s, -53.0, -17.0, 6.0, 5.0), TRIM, true)
	canvas.draw_rect(rc(p, s, 47.0, -17.0, 6.0, 5.0), TRIM, true)
	canvas.draw_rect(rc(p, s, -36.0, -13.5, 60.0, 2.5), col.darkened(0.5), true)
	lamp(canvas, rc(p, s, 48.0, -30.0, 4.0, 3.5), HEAD)
	lamp(canvas, rc(p, s, 47.5, -25.0, 3.0, 1.5), AMBER)
	lamp(canvas, rc(p, s, -52.5, -30.0, 2.5, 6.0), TAIL)
	for x2: float in [-34.0, 34.0]:
		arch(canvas, pt(p, s, x2, -8.0), 10.5)
		wheel(canvas, pt(p, s, x2, -8.0), 8.5, t, moving)

# ---------------------------------------------------------------------------
# City bus (204 long, roof 62 up)
# ---------------------------------------------------------------------------

static func bus_side(canvas: CanvasItem, p: Vector2, right: bool, col: Color, t: float, moving: bool) -> void:
	var s := 1.0 if right else -1.0
	ground_shadow(canvas, p + Vector2(0.0, -1.0), 104.0, 5.0)
	var body := pts(p, s, [[-102, -10], [-102, -58], [-99, -62], [98, -62], [102, -58], [102, -10]])
	shaded(canvas, body, col.lightened(0.18), col.darkened(0.22), -62.0, -10.0)
	# Lower skirt in white, the roof line, air-con pods.
	canvas.draw_rect(rc(p, s, -102.0, -24.0, 204.0, 13.0), Color("e6e6e0"), true)
	canvas.draw_rect(rc(p, s, -102.0, -24.0, 204.0, 1.2), Color("bfc2bd"), true)
	canvas.draw_line(pt(p, s, -99, -61.5), pt(p, s, 98, -61.5), col.lightened(0.45), 1.0)
	for x: float in [-62.0, 4.0]:
		shaded(canvas, pts(p, s, [[x, -62], [x + 2, -68], [x + 46, -68], [x + 48, -62]]), Color("dde1e3"), Color("9aa2a6"), -68.0, -62.0)
		for k in range(5):
			canvas.draw_rect(rc(p, s, x + 8.0 + float(k) * 7.0, -66.5, 3.0, 0.8), Color("7b838a"), true)
	# Window band with pillars.
	var band := rc(p, s, -94.0, -54.0, 170.0, 20.0)
	canvas.draw_rect(band.grow(1.0), TRIM, true)
	var wx := -94.0
	while wx < 76.0:
		var w := minf(22.0, 76.0 - wx)
		glass(canvas, pt(p, s, wx, -54), pt(p, s, wx + w, -54), pt(p, s, wx + w, -34), pt(p, s, wx, -34))
		if Night.on():
			# The lights are on inside.
			canvas.draw_rect(rc(p, s, wx, -54.0, w, 20.0), Night.over(Color("ffe6b0"), 0.52), true)
			canvas.draw_rect(rc(p, s, wx, -54.0, w, 2.0), Night.over(Color("fffbe8")), true)
		canvas.draw_rect(rc(p, s, wx + w - 0.5, -54.0, 2.0, 20.0), TRIM, true)
		# Passengers in some of the seats.
		if moving and int(absf(wx) + absf(col.r * 31.0)) % 3 != 0:
			silhouette(canvas, pt(p, s, wx + w * 0.5, -42.0), p.y - 34.0, 3.4)
		wx += 24.0
	# Doors (front by the driver, middle), each two glass leaves.
	for dx: float in [80.0, 10.0]:
		var dr := rc(p, s, dx - 8.0 if dx < 50.0 else dx, -56.0, 18.0, 44.0)
		canvas.draw_rect(dr.grow(1.0), TRIM, true)
		for half: float in [0.0, 9.0]:
			var hx := dr.position.x + half
			glass(canvas, Vector2(hx + 0.6, dr.position.y + 1.0), Vector2(hx + 8.4, dr.position.y + 1.0), Vector2(hx + 8.4, dr.end.y - 1.0), Vector2(hx + 0.6, dr.end.y - 1.0))
		canvas.draw_rect(Rect2(Vector2(dr.position.x + 8.6, dr.position.y), Vector2(0.8, dr.size.y)), CHROME, true)
	# Windscreen and destination board at the front, engine grille at the back.
	glass(canvas, pt(p, s, 98, -57), pt(p, s, 101, -57), pt(p, s, 101, -30), pt(p, s, 98, -30))
	if moving:
		silhouette(canvas, pt(p, s, 93.5, -44.0), p.y - 33.0)
	canvas.draw_rect(rc(p, s, 52.0, -60.5, 44.0, 5.0), Color("101418"), true)
	canvas.draw_rect(rc(p, s, 54.0, -59.5, 40.0, 3.0), Night.lit(Color("ffb347")), true)
	for k in range(6):
		canvas.draw_rect(rc(p, s, -98.0 + float(k) * 3.0, -30.0, 1.5, 8.0), col.darkened(0.45), true)
	# Livery stripe, mirror, lamps, bumpers.
	canvas.draw_rect(rc(p, s, -102.0, -31.0, 204.0, 2.0), col.darkened(0.35), true)
	shaded(canvas, pts(p, s, [[102, -52], [107, -54], [108, -45], [104, -44]]), TRIM, Color("101418"), -54.0, -44.0)
	canvas.draw_line(pt(p, s, 102, -56), pt(p, s, 106, -54), TRIM, 1.0)
	lamp(canvas, rc(p, s, 98.0, -22.0, 4.0, 4.0), HEAD)
	lamp(canvas, rc(p, s, 98.0, -17.0, 3.0, 2.0), AMBER)
	lamp(canvas, rc(p, s, -102.5, -26.0, 2.5, 7.0), TAIL)
	canvas.draw_rect(rc(p, s, -103.0, -14.0, 6.0, 4.0), TRIM, true)
	canvas.draw_rect(rc(p, s, 97.0, -14.0, 6.0, 4.0), TRIM, true)
	for x2: float in [-68.0, 62.0]:
		arch(canvas, pt(p, s, x2, -9.0), 12.0)
		wheel(canvas, pt(p, s, x2, -9.0), 9.5, t, moving, 8)

# ---------------------------------------------------------------------------
# Tractor unit (the cab of trucks and tankers)
# ---------------------------------------------------------------------------

## A conventional cab at x0..x0+w (right-facing), nose to the right: sleeper,
## windscreen, door, grille, bumper, steps, fuel tank, exhaust stack, mirror.
static func tractor_cab(canvas: CanvasItem, p: Vector2, s: float, x0: float, w: float, col: Color, t: float, moving: bool) -> void:
	var x1 := x0 + w
	var cab := pts(p, s, [[x0, -16], [x0, -60], [x0 + 3, -64], [x1 - 15, -64], [x1 - 8, -44], [x1 - 1, -42], [x1, -16]])
	shaded(canvas, cab, col.lightened(0.18), col.darkened(0.3), -64.0, -16.0)
	canvas.draw_line(pt(p, s, x0 + 3, -63.5), pt(p, s, x1 - 15, -63.5), col.lightened(0.45), 1.0)
	# Roof fairing.
	shaded(canvas, pts(p, s, [[x0 + 2, -64], [x0 + 2, -70], [x1 - 22, -66], [x1 - 17, -64]]), col.lightened(0.1), col.darkened(0.2), -70.0, -64.0)
	# Windscreen and door glass, door seam, handle, steps.
	glass(canvas, pt(p, s, x1 - 22, -60), pt(p, s, x1 - 15.5, -60), pt(p, s, x1 - 9.5, -46), pt(p, s, x1 - 22, -46))
	glass(canvas, pt(p, s, x0 + 12, -59), pt(p, s, x1 - 24, -59), pt(p, s, x1 - 24, -47), pt(p, s, x0 + 12, -47))
	if moving:
		silhouette(canvas, pt(p, s, x1 - 29.0, -53.0), p.y - 47.0)
	canvas.draw_line(pt(p, s, x0 + 10.5, -60), pt(p, s, x0 + 10.5, -22), col.darkened(0.45), 0.7)
	canvas.draw_line(pt(p, s, x1 - 23, -60), pt(p, s, x1 - 23, -22), col.darkened(0.45), 0.7)
	canvas.draw_rect(rc(p, s, x1 - 30.0, -41.0, 4.0, 1.0), CHROME, true)
	for k in range(2):
		canvas.draw_rect(rc(p, s, x0 + 13.0, -26.0 + float(k) * 6.0, 9.0, 1.5), Color("8a9096"), true)
	# Grille and hood edge.
	canvas.draw_rect(rc(p, s, x1 - 3.0, -40.0, 3.0, 18.0), CHROME, true)
	for k in range(5):
		canvas.draw_rect(rc(p, s, x1 - 3.0, -38.0 + float(k) * 3.5, 3.0, 0.8), Color("7b838a"), true)
	canvas.draw_line(pt(p, s, x1 - 8, -44), pt(p, s, x1 - 1, -42), col.lightened(0.35), 0.8)
	lamp(canvas, rc(p, s, x1 - 4.0, -30.0, 4.0, 4.0), HEAD)
	lamp(canvas, rc(p, s, x1 - 2.5, -45.5, 2.5, 1.5), AMBER)
	canvas.draw_rect(rc(p, s, x1 - 6.0, -20.0, 8.0, 5.0), CHROME.darkened(0.2), true)
	# Fuel tank under the sleeper.
	shaded(canvas, pts(p, s, [[x0 + 2, -22], [x0 + 12, -22], [x0 + 12, -15], [x0 + 2, -15]]), CHROME, RIM_DARK, -22.0, -15.0)
	canvas.draw_line(pt(p, s, x0 + 5, -22), pt(p, s, x0 + 5, -15), RIM_DARK, 0.6)
	canvas.draw_line(pt(p, s, x0 + 9, -22), pt(p, s, x0 + 9, -15), RIM_DARK, 0.6)
	# Exhaust stack behind the cab, puffing while it drives.
	var ex := pt(p, s, x0 - 3.0, 0.0).x
	canvas.draw_rect(Rect2(Vector2(ex - 1.5, p.y - 78.0), Vector2(3.0, 58.0)), CHROME, true)
	canvas.draw_rect(Rect2(Vector2(ex - 1.5, p.y - 78.0), Vector2(1.0, 58.0)), Color.WHITE, true)
	canvas.draw_rect(Rect2(Vector2(ex - 2.0, p.y - 80.0), Vector2(4.0, 2.0)), RIM_DARK, true)
	if moving:
		var f := fmod(t * 1.8, 1.0)
		canvas.draw_circle(Vector2(ex - s * f * 18.0, p.y - 84.0 - f * 14.0), 3.0 + f * 5.0, Color(0.5, 0.52, 0.54, 0.4 * (1.0 - f)))
	# Mirror on its arm.
	canvas.draw_line(pt(p, s, x1 - 16, -58), pt(p, s, x1 - 11, -60), TRIM, 0.8)
	canvas.draw_rect(rc(p, s, x1 - 12.0, -62.0, 2.5, 8.0), TRIM, true)

## Trailer running gear: a pair of wheels, mudflap, underride bar.
static func trailer_bogie(canvas: CanvasItem, p: Vector2, s: float, xa: float, xb: float, t: float, moving: bool, r: float = 8.0) -> void:
	for x: float in [xa, xb]:
		arch(canvas, pt(p, s, x, -r), r + 1.5)
	for x2: float in [xa, xb]:
		wheel(canvas, pt(p, s, x2, -r), r, t, moving, 6)
	var flap_x := minf(xa, xb) - r - 3.0
	canvas.draw_rect(rc(p, s, flap_x, -r - 6.0, 2.0, r + 4.0), Color("101214"), true)

# ---------------------------------------------------------------------------
# Container truck (176 long): tractor and a 120-long box on a skeletal chassis
# ---------------------------------------------------------------------------

static func truck_side(canvas: CanvasItem, p: Vector2, right: bool, cab_col: Color, box: Rect2, t: float, moving: bool) -> void:
	var s := 1.0 if right else -1.0
	# Chassis rail under the box, landing legs, underride bar.
	canvas.draw_rect(rc(p, s, -86.0, -21.0, 128.0, 4.0), Color("2b2f33"), true)
	canvas.draw_rect(rc(p, s, -86.0, -17.5, 128.0, 1.0), Color("15181a"), true)
	canvas.draw_rect(rc(p, s, 18.0, -17.0, 2.0, 10.0), Color("3a3f44"), true)
	canvas.draw_rect(rc(p, s, 16.5, -8.0, 5.0, 1.5), Color("3a3f44"), true)
	canvas.draw_rect(rc(p, s, -86.0, -14.0, 1.5, 6.0), Color("3a3f44"), true)
	canvas.draw_rect(rc(p, s, -87.0, -9.0, 10.0, 1.5), Color("c8402e"), true)
	# Reflective tape along the box foot.
	var k := 0
	var x := box.position.x + 2.0
	while x < box.end.x - 4.0:
		canvas.draw_rect(Rect2(Vector2(x, box.end.y - 2.5), Vector2(5.0, 1.5)), Color("ff4d3a") if k % 2 == 0 else Color("f4f6f8"), true)
		x += 10.0
		k += 1
	trailer_bogie(canvas, p, s, -74.0, -56.0, t, moving)
	tractor_cab(canvas, p, s, 46.0, 42.0, cab_col, t, moving)
	for x2: float in [57.0, 79.0]:
		arch(canvas, pt(p, s, x2, -8.0), 10.0)
		wheel(canvas, pt(p, s, x2, -8.0), 8.0, t, moving, 6)

# ---------------------------------------------------------------------------
# Oil tanker (190 long)
# ---------------------------------------------------------------------------

static func tanker_side(canvas: CanvasItem, p: Vector2, right: bool, cab_col: Color, t: float, moving: bool) -> void:
	var s := 1.0 if right else -1.0
	ground_shadow(canvas, p + Vector2(0.0, -1.0), 96.0, 5.0)
	# Chassis.
	canvas.draw_rect(rc(p, s, -94.0, -24.0, 140.0, 5.0), Color("2b2f33"), true)
	# The tank: a long barrel with domed ends, banded and lit from above.
	var tx0 := -92.0
	var tx1 := 34.0
	var cy := -42.0
	var poly := PackedVector2Array()
	for i in range(13):
		var a := -PI * 0.5 + PI * float(i) / 12.0
		poly.append(pt(p, s, tx1 + cos(a) * 12.0, cy + sin(a) * 20.0))
	for i2 in range(13):
		var a2 := PI * 0.5 + PI * float(i2) / 12.0
		poly.append(pt(p, s, tx0 + cos(a2) * 12.0, cy + sin(a2) * 20.0))
	shaded(canvas, poly, Color("f2f6f8"), Color("8e979c"), cy - 20.0, cy + 20.0)
	canvas.draw_line(pt(p, s, tx0, cy - 13.0), pt(p, s, tx1, cy - 13.0), Color(1, 1, 1, 0.7), 1.5)
	var bx := tx0 + 14.0
	while bx < tx1 - 4.0:
		canvas.draw_line(pt(p, s, bx, cy - 19.6), pt(p, s, bx, cy + 19.6), Color("9aa2a6"), 1.2)
		bx += 28.0
	# Walkway and hand rail on top, hatches, hose cabinet.
	canvas.draw_rect(rc(p, s, -66.0, -65.0, 76.0, 2.5), Color("7b838a"), true)
	for k in range(5):
		canvas.draw_rect(rc(p, s, -64.0 + float(k) * 18.0, -71.0, 1.2, 6.0), Color("9aa2a6"), true)
	canvas.draw_line(pt(p, s, -64, -71), pt(p, s, 8, -71), Color("9aa2a6"), 1.0)
	for hx: float in [-48.0, -14.0]:
		canvas.draw_rect(rc(p, s, hx, -64.0, 10.0, 2.5), Color("5d6469"), true)
	canvas.draw_rect(rc(p, s, -44.0, -24.0, 22.0, 8.0), Color("5d6469"), true)
	canvas.draw_rect(rc(p, s, -43.0, -23.0, 20.0, 1.0), Color("8a9096"), true)
	# Hazard placard and the cargo name.
	var dia := pt(p, s, -6.0, cy)
	canvas.draw_colored_polygon(PackedVector2Array([dia + Vector2(0, -7), dia + Vector2(7, 0), dia + Vector2(0, 7), dia + Vector2(-7, 0)]), Color("c8402e"))
	canvas.draw_string(ThemeDB.fallback_font, dia + Vector2(-5.0, 3.0), "1267", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 5, Color.WHITE)
	var label := rc(p, s, -80.0, cy - 6.0, 50.0, 12.0)
	canvas.draw_string(ThemeDB.fallback_font, Vector2(label.position.x, label.end.y - 2.0), "CRUDE", HORIZONTAL_ALIGNMENT_CENTER, label.size.x, 11, Color("c8402e"))
	# Rear bumper and lamps.
	canvas.draw_rect(rc(p, s, -96.0, -14.0, 8.0, 3.0), Color("c8402e"), true)
	lamp(canvas, rc(p, s, -97.0, -30.0, 2.5, 5.0), TAIL)
	trailer_bogie(canvas, p, s, -80.0, -52.0, t, moving, 10.0)
	tractor_cab(canvas, p, s, 46.0, 48.0, cab_col, t, moving)
	for x2: float in [58.0, 82.0]:
		arch(canvas, pt(p, s, x2, -10.0), 12.0)
		wheel(canvas, pt(p, s, x2, -10.0), 10.0, t, moving, 6)
