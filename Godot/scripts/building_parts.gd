extends RefCounted

# v0.206 Detail pieces for the lot buildings: the warehouse (port_scenery),
# the glass tower (ridge_scenery), and the data centre, greenhouse, diner
# and gas station (hub_scenery). Each building keeps its own shape and size,
# so footprints and lot layouts are unchanged; these add the light and the
# small fittings that make a wall read as a real one: a sky-lit wash down
# the facade, the contact shadow at its foot, the drip line under the eaves,
# downpipes, wall-pack lamps that glow at night, bollards, vents, condenser
# units, cameras, framed windows with sills and reflections, and signs.

const Night = preload("res://scripts/region_night.gd")

const WARM := Color(1.0, 0.9, 0.62)
const STEEL_DARK := Color("4f565c")
## Glass with no sky in it.
const NIGHT_GLASS := Color("3a4d5e")
const BOLLARD := Color("e0b12a")

## How lit the night lamps are: t is the board clock in seconds; lamps glow
## a little all the time and pulse gently so the art never looks dead.
static func lamp_glow(t: float, seed: float = 0.0) -> float:
	return 0.75 + 0.25 * sin(t * 1.3 + seed)

## A vertical wash over a wall: light from the sky at the top, a touch of
## shade toward the ground. Drawn over the wall colour.
static func wall_wash(canvas: CanvasItem, r: Rect2, top_a: float = 0.10, bottom_a: float = 0.16) -> void:
	if Night.level >= 1.0:
		return  # no light from the sky
	var poly := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var cols := PackedColorArray([Color(1.0, 1.0, 1.0, top_a), Color(1.0, 1.0, 1.0, top_a * 0.6), Color(0.0, 0.0, 0.0, bottom_a), Color(0.0, 0.0, 0.0, bottom_a * 0.8)])
	canvas.draw_polygon(poly, cols)

## The soft dark line where a building meets the ground, and the narrow
## shadow it throws to the lower right.
static func contact_shadow(canvas: CanvasItem, x0: float, x1: float, y: float, depth: float = 8.0) -> void:
	var poly := PackedVector2Array([Vector2(x0, y), Vector2(x1, y), Vector2(x1 + depth, y + depth * 0.5), Vector2(x0 + depth, y + depth * 0.5)])
	var cols := PackedColorArray([Color(0.0, 0.0, 0.0, 0.28), Color(0.0, 0.0, 0.0, 0.28), Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0)])
	canvas.draw_polygon(poly, cols)

## The shadow an eave or a roof edge drops on the wall just under it.
static func eave_shadow(canvas: CanvasItem, x0: float, x1: float, y: float, depth: float = 8.0) -> void:
	var poly := PackedVector2Array([Vector2(x0, y), Vector2(x1, y), Vector2(x1, y + depth), Vector2(x0, y + depth)])
	var cols := PackedColorArray([Color(0.0, 0.0, 0.0, 0.26), Color(0.0, 0.0, 0.0, 0.26), Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0)])
	canvas.draw_polygon(poly, cols)

## Faint rain streaks running down from a roof edge.
static func grime(canvas: CanvasItem, x0: float, x1: float, y: float, h: float, sd: int) -> void:
	if Night.level >= 1.0:
		return  # too faint to see in the dark
	var x := x0 + 6.0
	var k := 0
	while x < x1 - 4.0:
		var hh := h * (0.35 + 0.65 * float(abs((k * 7919 + sd * 104729) % 97)) / 97.0)
		var poly := PackedVector2Array([Vector2(x, y), Vector2(x + 3.0, y), Vector2(x + 2.0, y + hh), Vector2(x + 1.0, y + hh)])
		var cols := PackedColorArray([Color(0.1, 0.08, 0.05, 0.16), Color(0.1, 0.08, 0.05, 0.16), Color(0.1, 0.08, 0.05, 0.0), Color(0.1, 0.08, 0.05, 0.0)])
		canvas.draw_polygon(poly, cols)
		x += 11.0 + float((k * 31 + sd) % 13)
		k += 1

## A downpipe from the gutter to the ground with its brackets and shoe.
static func downpipe(canvas: CanvasItem, x: float, y0: float, y1: float, col: Color = Color("7d858a")) -> void:
	canvas.draw_rect(Rect2(Vector2(x - 4.0, y0), Vector2(8.0, 3.0)), col.darkened(0.15), true)
	canvas.draw_rect(Rect2(Vector2(x - 2.0, y0 + 2.0), Vector2(4.0, y1 - y0 - 2.0)), col, true)
	canvas.draw_rect(Rect2(Vector2(x - 2.0, y0 + 2.0), Vector2(1.0, y1 - y0 - 2.0)), col.lightened(0.3), true)
	canvas.draw_rect(Rect2(Vector2(x + 1.0, y0 + 2.0), Vector2(1.0, y1 - y0 - 2.0)), col.darkened(0.3), true)
	var by := y0 + 14.0
	while by < y1 - 8.0:
		canvas.draw_rect(Rect2(Vector2(x - 3.0, by), Vector2(6.0, 2.0)), col.darkened(0.25), true)
		by += 22.0
	canvas.draw_rect(Rect2(Vector2(x - 2.0, y1 - 4.0), Vector2(7.0, 4.0)), col.darkened(0.1), true)

## A wall-pack lamp with the pool of light it throws down the wall.
static func wall_lamp(canvas: CanvasItem, c: Vector2, t: float, reach: float = 34.0, seed: float = 0.0) -> void:
	var g := lamp_glow(t, seed)
	var pool := PackedVector2Array([c + Vector2(-4.0, 3.0), c + Vector2(4.0, 3.0), c + Vector2(reach * 0.5, reach), c + Vector2(-reach * 0.5, reach)])
	var cols := PackedColorArray([Color(WARM.r, WARM.g, WARM.b, 0.32 * g), Color(WARM.r, WARM.g, WARM.b, 0.32 * g), Color(WARM.r, WARM.g, WARM.b, 0.0), Color(WARM.r, WARM.g, WARM.b, 0.0)])
	canvas.draw_polygon(pool, cols)
	canvas.draw_rect(Rect2(c + Vector2(-5.0, -4.0), Vector2(10.0, 6.0)), Color("3a3f44"), true)
	canvas.draw_rect(Rect2(c + Vector2(-5.0, -4.0), Vector2(10.0, 1.0)), Color("6d7478"), true)
	canvas.draw_rect(Rect2(c + Vector2(-4.0, 1.0), Vector2(8.0, 2.0)), Night.lit(Color(1.0, 0.95, 0.75, g)), true)
	if Night.on():
		Night.glow(c + Vector2(0.0, 2.0), 15.0, WARM, 0.85)
		Night.glow(c + Vector2(0.0, reach * 0.6), reach * 1.1, WARM, 0.42)

## A yellow steel bollard with a reflective band, standing at x on ground y.
static func bollard(canvas: CanvasItem, x: float, y: float, h: float = 18.0) -> void:
	canvas.draw_rect(Rect2(Vector2(x - 3.0, y - h), Vector2(6.0, h)), BOLLARD, true)
	canvas.draw_rect(Rect2(Vector2(x - 3.0, y - h), Vector2(2.0, h)), BOLLARD.lightened(0.35), true)
	canvas.draw_rect(Rect2(Vector2(x + 1.0, y - h), Vector2(2.0, h)), BOLLARD.darkened(0.3), true)
	canvas.draw_rect(Rect2(Vector2(x - 3.0, y - h * 0.7), Vector2(6.0, 2.0)), Color("f2f2ec"), true)
	canvas.draw_rect(Rect2(Vector2(x - 3.0, y - h - 1.0), Vector2(6.0, 2.0)), BOLLARD.darkened(0.15), true)

## A louvred wall vent.
static func vent(canvas: CanvasItem, r: Rect2, col: Color = Color("9aa0a6")) -> void:
	canvas.draw_rect(r.grow(1.0), col.darkened(0.35), true)
	canvas.draw_rect(r, col, true)
	var y := r.position.y + 2.0
	while y < r.end.y - 1.0:
		canvas.draw_rect(Rect2(Vector2(r.position.x + 1.0, y), Vector2(r.size.x - 2.0, 1.0)), col.darkened(0.4), true)
		canvas.draw_rect(Rect2(Vector2(r.position.x + 1.0, y + 1.0), Vector2(r.size.x - 2.0, 1.0)), col.lightened(0.2), true)
		y += 4.0

## A rooftop condenser unit: a shaded box, a grille side and a fan on top
## that turns with t.
static func condenser(canvas: CanvasItem, r: Rect2, t: float, seed: float = 0.0) -> void:
	canvas.draw_rect(Rect2(r.position + Vector2(3.0, 3.0), r.size), Color(0.0, 0.0, 0.0, 0.22), true)
	var poly := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	canvas.draw_polygon(poly, PackedColorArray([Color("e4e7e9"), Color("d4d8db"), Color("a8afb4"), Color("b8bec2")]))
	canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, 2.0)), Color("f4f6f7"), true)
	var gy := r.position.y + r.size.y * 0.45
	while gy < r.end.y - 2.0:
		canvas.draw_rect(Rect2(Vector2(r.position.x + 3.0, gy), Vector2(r.size.x - 6.0, 1.0)), Color("80888e"), true)
		gy += 3.0
	var fc := Vector2(r.get_center().x, r.position.y + r.size.y * 0.24)
	var rx := minf(r.size.x * 0.32, 10.0)
	var ring := PackedVector2Array()
	for i in range(16):
		var a := TAU * float(i) / 16.0
		ring.append(fc + Vector2(cos(a) * rx, sin(a) * rx * 0.4))
	canvas.draw_colored_polygon(ring, Color("2f3438"))
	var a0 := t * 8.0 + seed
	for k in range(3):
		var a := a0 + TAU * float(k) / 3.0
		canvas.draw_line(fc, fc + Vector2(cos(a) * rx * 0.9, sin(a) * rx * 0.36), Color("9aa2a8"), 1.5)

## A CCTV camera on a short bracket, pointing left (dir = -1) or right.
static func camera(canvas: CanvasItem, c: Vector2, dir: float, t: float) -> void:
	canvas.draw_rect(Rect2(c + Vector2(-1.0, -2.0), Vector2(2.0, 8.0)), Color("3a3f44"), true)
	var body := PackedVector2Array([c + Vector2(-1.0 * dir, -5.0), c + Vector2(10.0 * dir, -3.0), c + Vector2(10.0 * dir, 2.0), c + Vector2(-1.0 * dir, 1.0)])
	canvas.draw_colored_polygon(body, Color("e8eaec"))
	canvas.draw_rect(Rect2(c + Vector2((9.0 if dir > 0.0 else -11.0), -3.0), Vector2(2.0, 5.0)), Color("1a1d20"), true)
	if fmod(t, 2.0) < 1.0:
		canvas.draw_rect(Rect2(c + Vector2(2.0 * dir - 1.0, -4.0), Vector2(2.0, 1.0)), Color("ff3b2a"), true)

## A framed window: frame, sky-to-room glass, a reflection streak, a sill
## below. lit (0..1) adds warm interior light.
static func window(canvas: CanvasItem, r: Rect2, frame: Color, lit: float = 0.0, panes: int = 1) -> void:
	canvas.draw_rect(r.grow(2.0), frame, true)
	var g := r
	var poly := PackedVector2Array([g.position, Vector2(g.end.x, g.position.y), g.end, Vector2(g.position.x, g.end.y)])
	var top := Color("8fb3c6").lerp(WARM, lit * 0.7)
	var bot := Color("2c3e4a").lerp(Color("c89a52"), lit * 0.6)
	if Night.level < 1.0:
		canvas.draw_polygon(poly, PackedColorArray([top, top.darkened(0.1), bot, bot]))
	if Night.on():
		Night.room(canvas, g, int(g.position.x) * 31 + int(g.position.y), -1.0, -1, true, NIGHT_GLASS if Night.level >= 1.0 else Color(0, 0, 0, 0))
	for k in range(1, panes):
		var px := roundf(g.position.x + g.size.x * float(k) / float(panes))
		canvas.draw_rect(Rect2(Vector2(px - 1.0, g.position.y), Vector2(2.0, g.size.y)), frame, true)
	# After dark there is nothing bright outside to mirror.
	if Night.level < 1.0:
		var s0 := g.position.x + g.size.x * 0.18
		var streak := PackedVector2Array([Vector2(s0, g.position.y), Vector2(s0 + 6.0, g.position.y), Vector2(s0 - 4.0, g.end.y), Vector2(s0 - 10.0, g.end.y)])
		var clip := Geometry2D.intersect_polygons(streak, poly)
		for c in clip:
			canvas.draw_colored_polygon(c, Color(1.0, 1.0, 1.0, 0.18))
	canvas.draw_rect(Rect2(Vector2(g.position.x - 4.0, g.end.y + 2.0), Vector2(g.size.x + 8.0, 3.0)), frame.lightened(0.25), true)
	canvas.draw_rect(Rect2(Vector2(g.position.x - 4.0, g.end.y + 5.0), Vector2(g.size.x + 8.0, 1.0)), Color(0.0, 0.0, 0.0, 0.2), true)

## A dark oil stain on concrete.
static func stain(canvas: CanvasItem, c: Vector2, rx: float, ry: float) -> void:
	var poly := PackedVector2Array()
	for i in range(14):
		var a := TAU * float(i) / 14.0
		var wob := 1.0 + 0.18 * sin(a * 3.0 + c.x)
		poly.append(c + Vector2(cos(a) * rx * wob, sin(a) * ry * wob))
	canvas.draw_colored_polygon(poly, Color(0.08, 0.07, 0.06, 0.08))

## A short stack pipe with a rain cap.
static func stack(canvas: CanvasItem, x: float, y: float, h: float, col: Color = Color("9aa0a6")) -> void:
	canvas.draw_rect(Rect2(Vector2(x - 2.0, y - h), Vector2(4.0, h)), col, true)
	canvas.draw_rect(Rect2(Vector2(x - 2.0, y - h), Vector2(1.0, h)), col.lightened(0.3), true)
	canvas.draw_rect(Rect2(Vector2(x - 4.0, y - h - 3.0), Vector2(8.0, 2.0)), col.darkened(0.25), true)

## v0.208 A pane of glass with no frame: sky at the top shading to the dark
## room behind, a bright top edge and a diagonal reflection. lit (0..1) warms
## it as an office with the lights on. indoors: there is a room behind it that
## can be lit after dark (not a windscreen).
static func pane(canvas: CanvasItem, r: Rect2, lit: float = 0.0, sky: Color = Color("8fb3c6"), room: Color = Color("27384a"), indoors: bool = true) -> void:
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	var poly := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	if indoors and Night.level >= 1.0:
		_night_pane(canvas, r)
		return
	var top := sky.lerp(WARM, lit * 0.7)
	var bot := room.lerp(Color("c89a52"), lit * 0.6)
	canvas.draw_polygon(poly, PackedColorArray([top, top.darkened(0.08), bot, bot.lightened(0.04)]))
	canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, 1.0)), sky.lightened(0.35), true)
	var s0 := r.position.x + r.size.x * 0.3
	var sl := minf(r.size.y * 0.5, 10.0)
	var streak := PackedVector2Array([Vector2(s0, r.position.y), Vector2(s0 + r.size.x * 0.22 + 2.0, r.position.y), Vector2(s0 + r.size.x * 0.22 + 2.0 - sl, r.end.y), Vector2(s0 - sl, r.end.y)])
	for c in Geometry2D.intersect_polygons(streak, poly):
		canvas.draw_colored_polygon(c, Color(1.0, 1.0, 1.0, 0.16))
	if indoors and Night.on():
		_night_pane(canvas, r)

static func _night_pane(canvas: CanvasItem, r: Rect2) -> void:
	var glass := NIGHT_GLASS if Night.level >= 1.0 else Color(0, 0, 0, 0)
	if r.size.x > 60.0:
		# A long band of glass: one big hall behind it.
		if glass.a > 0.0:
			canvas.draw_rect(r, glass, true)
		Night.shop(canvas, r, Color("ffdf9c"), 0.66)
	else:
		Night.room(canvas, r, int(r.position.x) * 31 + int(r.position.y), -1.0, -1, true, glass)

## A round-headed (arched) pane: the half circle and the rect below it.
static func arched_pane(canvas: CanvasItem, c: Vector2, radius: float, h: float, lit: float = 0.0) -> void:
	var poly := PackedVector2Array()
	for i in range(13):
		var a := PI + PI * float(i) / 12.0
		poly.append(c + Vector2(cos(a), sin(a)) * radius)
	poly.append(c + Vector2(radius, h))
	poly.append(c + Vector2(-radius, h))
	var cols := PackedColorArray()
	for v in poly:
		var f := clampf((v.y - (c.y - radius)) / maxf(1.0, h + radius), 0.0, 1.0)
		cols.append(Color("8fb3c6").lerp(WARM, lit * 0.7).lerp(Color("27384a").lerp(Color("c89a52"), lit * 0.6), f))
	canvas.draw_polygon(poly, cols)
	if Night.on():
		# The arch first, then the room under it.
		var h_key := int(c.x) * 31 + int(c.y)
		if Night.room(canvas, Rect2(c + Vector2(-radius, 0.0), Vector2(radius * 2.0, h)), h_key, -1.0, 0):
			var arch := PackedVector2Array()
			for i in range(13):
				var a := PI + PI * float(i) / 12.0
				arch.append(c + Vector2(cos(a), sin(a)) * radius)
			canvas.draw_colored_polygon(arch, Night.over(Night.ROOMS[0][0]))
	canvas.draw_line(c + Vector2(-radius * 0.2, -radius * 0.7), c + Vector2(-radius * 0.6, h * 0.6), Color(1.0, 1.0, 1.0, 0.18), maxf(1.0, radius * 0.3))

## A pitched roof's shingle or slate courses: rows of tabs across a
## triangle-free band (r), staggered, in col with light and dark edges.
static func courses(canvas: CanvasItem, r: Rect2, col: Color, row_h: float = 6.0, tab_w: float = 10.0) -> void:
	var y := r.position.y
	var row := 0
	while y < r.end.y:
		canvas.draw_rect(Rect2(Vector2(r.position.x, y), Vector2(r.size.x, 1.0)), col.darkened(0.25), true)
		var x := r.position.x + (0.0 if row % 2 == 0 else tab_w * 0.5)
		while x < r.end.x:
			canvas.draw_rect(Rect2(Vector2(x, y + 1.0), Vector2(1.0, minf(row_h - 1.0, r.end.y - y - 1.0))), col.darkened(0.15), true)
			x += tab_w
		y += row_h
		row += 1
