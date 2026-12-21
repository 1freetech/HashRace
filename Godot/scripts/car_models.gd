extends RefCounted

# v0.215 The player's cars and the cars in traffic, drawn in detail: the
# company sedan ("car"), a city hatchback, a pickup, an SUV, an electric
# sedan and a sports coupe. (v0.209 added the range; v0.215 redrew it.)
#
# Each car has a side view (facing left/right) and an end view (front for
# down, back for up), drawn at art size round the ground point (vehicle_scale.gd
# scales them 2x, so half-pixel details land as single screen pixels).
#
# What makes them read as real cars:
#   - bodies are smooth curves (corner-cut outlines), not boxes;
#   - glossy paint: a sky reflection on the roof, a bright shoulder line, a
#     dark horizon reflection across the doors and a dark rocker, painted
#     as true multi-stop gradients (the outline is cut into bands);
#   - see-through glass: a dark cabin with seats, headrests, the steering
#     wheel and the dashboard, then the driver, then the reflection on top;
#   - wheels with tyres, rim lips, brake discs, calipers, spokes in each
#     model's own style, centre caps and lug nuts (spokes blur when moving);
#   - lamp clusters with lenses, projectors and light strips; mirrors with
#     repeaters; door seams, handles, fuel doors, side markers, badges,
#     plates, wipers, aerials, exhausts and each model's own kit.
#
# The driver: an occupant Dictionary puts someone at the wheel.
#   {"atlas": Texture2D}  the player's own character sprite (the display
#                         atlas, CharacterVariants.display_region cells),
#                         seen through the glass, clipped to the window;
#   {"look": {...}}       a drawn head in the player's colours (skin, hair,
#                         suit, lens) when there is no atlas;
#   {"ghost": true}       a dim silhouette (traffic);
#   {}                    an empty car (the dealer's showroom).

const VehicleParts = preload("res://scripts/vehicle_parts.gd")
const Variants = preload("res://scripts/character_variants.gd")

const P := VehicleParts

const INTERIOR := Color("0f1317")
const INTERIOR_TOP := Color("26313b")
const SEAT := Color("1c2127")
const SEAT_HI := Color("2f363e")
const RUBBER := Color("0b0d0f")
const GLOSS_BLACK := Color("16191d")
const SKY := Color("a9cbe3")
const DISC := Color("7f858b")
const DISC_HAT := Color("4a5056")
const CALIPER_RED := Color("c8352b")
const PLATE := Color("eceee6")
const PLATE_INK := Color("2a2e33")
const CARBON_HI := Color("2c3036")

## The driver sprite is drawn at this many art pixels per display-cell pixel
## (0.3 art = 0.6 screen px at the 2x vehicle scale): head and shoulders fit
## the side glass. The atlas is pre-shrunk to 0.6 so it lands 1:1 on screen.
const SPRITE_ART := 0.3
const SMALL := 0.6

## Side profiles for a car facing right (x forward, y up from the ground).
##   body: the outline as [x, y] or [x, y, 1] (1 = keep the corner sharp);
##     it is corner-cut into a smooth curve.
##   belt: the beltline (bottom of the side glass); roof: the roof's top.
##   windows: side glass, top edge first [rear-top, front-top, front-bottom,
##     rear-bottom]; drv: which one the driver sits behind; head_x: the
##     driver's head; wheel_x: the steering wheel rim; sit: how low they sit.
##   pillars: [x, y, w, h] gloss-black pillars; seams: door shut lines;
##   handles: door handle xs; wheels: centre xs; r: wheel radius;
##   spokes: the wheel style; head/tail: lamp rects; marker: side markers.
const SIDE := {
	"car": {
		"body": [[-42, -11, 1], [-43.5, -16], [-43.8, -23], [-42.5, -28], [-36, -30], [-26, -31.5], [-19.5, -41.5], [-13, -45.2], [4, -45.4],
			[10.5, -43.5], [21.5, -32.5], [34, -30], [40.5, -27.8], [43.4, -22.5], [43.6, -15], [42, -11, 1]],
		"belt": -31.6, "roof": -45.4,
		"windows": [[[-18.5, -41.7], [-7.2, -43.0], [-7.2, -32.4], [-24.5, -32.4]], [[-5.0, -43.0], [7.8, -43.0], [18.6, -32.4], [-5.0, -32.4]]],
		"drv": 1, "head_x": 2.0, "wheel_x": 11.0, "sit": 0.0,
		"pillars": [[-7.2, -43.3, 2.2, 11.0]],
		"seams": [-24.5, -6.1, 18.0], "handles": [-12.5, 9.0],
		"wheels": [-26.0, 26.0], "r": 8.0, "spokes": "split5", "rim": Color("c3c9ce"),
		"head": [36.0, -28.2, 6.0, 3.4], "tail": [-43.7, -28.2, 2.6, 5.4],
		"marker": [39.0, -41.0], "fuel": -34.0, "fin": -11.0,
		"shadow": 45.0,
	},
	"hatch": {
		"body": [[-36, -11, 1], [-37.2, -18], [-37.2, -30], [-36.6, -39], [-34.4, -44.6], [-30, -46], [-14, -46.4], [1.5, -45.2], [13, -32.5],
			[28, -30], [34, -27], [36.8, -21], [36.6, -14], [35.5, -11, 1]],
		"belt": -32.4, "roof": -46.4,
		"windows": [[[-33.6, -43.0], [-24.0, -43.6], [-24.0, -33.0], [-34.6, -33.0]], [[-22.0, -43.6], [-9.2, -43.8], [-9.2, -33.0], [-22.0, -33.0]],
			[[-7.0, -43.8], [0.6, -43.6], [11.2, -33.0], [-7.0, -33.0]]],
		"drv": 2, "head_x": -2.0, "wheel_x": 7.0, "sit": 0.0,
		"pillars": [[-24.0, -44.0, 2.0, 11.0], [-9.2, -44.0, 2.2, 11.0]],
		"seams": [-22.6, -8.0, 12.6], "handles": [-14.0, 6.0],
		"wheels": [-23.0, 23.0], "r": 7.5, "spokes": "five", "rim": Color("b9c0c6"),
		"head": [29.5, -27.6, 5.6, 3.4], "tail": [-37.2, -41.0, 2.6, 9.0],
		"marker": [32.0, -38.5], "fuel": -30.0, "fin": -18.0,
		"shadow": 39.0,
	},
	"pickup": {
		"body": [[-46, -13, 1], [-47.2, -20], [-47.2, -31.5, 1], [-11.5, -31.5, 1], [-11.2, -47], [-9.5, -49.4], [8.5, -49.6], [12, -47.5], [19.5, -35.2],
			[37.5, -33], [43.5, -29.5], [46.2, -22], [46.0, -15], [45, -13, 1]],
		"belt": -34.8, "roof": -49.6,
		"windows": [[[-7.8, -46.8], [7.8, -46.8], [16.8, -35.2], [-7.8, -35.2]]],
		"drv": 0, "head_x": 0.0, "wheel_x": 10.0, "sit": 0.0,
		"pillars": [],
		"seams": [-11.2, 17.6], "handles": [9.0],
		"wheels": [-29.0, 29.0], "r": 9.0, "spokes": "six", "rim": Color("9aa2a8"),
		"head": [39.0, -30.8, 6.6, 4.0], "tail": [-47.4, -30.6, 2.6, 8.0],
		"marker": [42.0, -26.5], "fuel": -30.0, "fin": 1000.0,
		"shadow": 49.0,
	},
	"suv": {
		"body": [[-44, -13, 1], [-45.2, -20], [-45.2, -42], [-44.4, -51], [-41.6, -55.2], [-36, -55.8], [7, -55.6], [12.5, -53.4], [24, -37],
			[37, -34.2], [43, -30], [45.2, -22], [45, -15], [44, -13, 1]],
		"belt": -38.4, "roof": -55.8,
		"windows": [[[-41.4, -52.0], [-29.2, -52.2], [-29.2, -38.8], [-42.4, -38.8]], [[-27.0, -52.2], [-9.2, -52.2], [-9.2, -38.8], [-27.0, -38.8]],
			[[-7.0, -52.2], [9.6, -52.2], [20.6, -38.8], [-7.0, -38.8]]],
		"drv": 2, "head_x": 1.0, "wheel_x": 13.0, "sit": 0.0,
		"pillars": [[-29.2, -52.6, 2.2, 14.0], [-9.2, -52.6, 2.2, 14.0]],
		"seams": [-28.0, -8.0, 21.0], "handles": [-14.0, 11.0],
		"wheels": [-28.0, 28.0], "r": 9.0, "spokes": "six", "rim": Color("aab2b8"),
		"head": [38.5, -31.8, 6.0, 3.4], "tail": [-45.3, -46.0, 2.6, 11.0],
		"marker": [41.0, -26.0], "fuel": -38.0, "fin": -20.0,
		"shadow": 47.0,
	},
	"ev": {
		"body": [[-43, -12, 1], [-44.2, -17], [-44, -24], [-42.2, -28.6], [-35, -32.2], [-24, -43], [-12, -46.2], [4, -46.2], [12.5, -43.4], [24.5, -31.8],
			[37.5, -29], [42.6, -25], [44.2, -18], [43.4, -12.5], [42.5, -12, 1]],
		"belt": -32.8, "roof": -46.2,
		"windows": [[[-21.4, -43.2], [-7.2, -44.2], [-7.2, -33.4], [-31.4, -33.4]], [[-5.0, -44.2], [5.6, -44.2], [20.2, -33.4], [-5.0, -33.4]]],
		"drv": 1, "head_x": 0.0, "wheel_x": 11.0, "sit": 0.5,
		"pillars": [[-7.2, -44.6, 2.2, 11.4]],
		"seams": [-6.1, 17.4], "handles": [-12.0, 9.0],
		"wheels": [-26.0, 26.0], "r": 8.0, "spokes": "aero", "rim": Color("6a7177"),
		"head": [37.0, -27.6, 6.2, 1.6], "tail": [-44.0, -29.0, 2.2, 2.4],
		"marker": [40.0, -21.0], "fuel": -37.0, "fin": -12.0,
		"shadow": 45.0,
	},
	"sports": {
		"body": [[-43, -11, 1], [-44.4, -16], [-44.2, -22], [-42.6, -26.4], [-31, -29.4], [-18, -38.6], [-8, -40.6], [2.5, -40.4], [10.5, -37.4], [22.5, -28.4],
			[37.5, -25], [43, -21], [44.8, -15.5], [43.5, -11, 1]],
		"belt": -29.8, "roof": -40.6,
		"windows": [[[-14.6, -37.6], [1.2, -38.6], [16.2, -30.0], [-23.0, -30.0]]],
		"drv": 0, "head_x": -5.0, "wheel_x": 7.0, "sit": 2.6,
		"pillars": [],
		"seams": [-13.0, 15.0], "handles": [],
		"wheels": [-27.0, 27.0], "r": 8.5, "spokes": "multi", "rim": Color("d6dadd"),
		"head": [36.0, -24.6, 6.8, 2.2], "tail": [-44.2, -24.6, 2.6, 3.2],
		"marker": [40.0, -18.0], "fuel": -36.0, "fin": 1000.0,
		"shadow": 45.0,
	},
	# v0.225 The luxury grand tourer: a long bonnet, the cabin set well back,
	# a fastback roof and chrome along the glass.
	"grand": {
		"body": [[-49, -11, 1], [-50.5, -17], [-50.4, -24], [-48.5, -29], [-40, -31.5], [-28, -33], [-20, -42], [-12, -45.4], [2, -45.4],
			[9, -42.5], [19, -34], [34, -32], [44, -29.6], [49, -25], [50.4, -18], [49.8, -13], [48, -11, 1]],
		"belt": -33.4, "roof": -45.4,
		"windows": [[[-19.0, -42.2], [-9.0, -43.6], [-9.0, -34.0], [-24.0, -34.0]], [[-7.0, -43.6], [1.5, -43.6], [16.0, -34.0], [-7.0, -34.0]]],
		"drv": 1, "head_x": -2.0, "wheel_x": 9.0, "sit": 0.4,
		"pillars": [[-9.0, -43.9, 2.2, 10.0]],
		"seams": [-21.0, -7.8, 18.4], "handles": [-14.0, 6.0],
		"wheels": [-31.0, 31.0], "r": 8.6, "spokes": "multi", "rim": Color("dfe3e6"),
		"head": [43.0, -28.8, 6.0, 2.6], "tail": [-50.6, -28.6, 2.6, 4.0],
		"marker": [46.0, -21.0], "fuel": -40.0, "fin": -14.0,
		"shadow": 52.0,
	},
	# The hypercar: mid-engined, very low, a teardrop canopy and active aero.
	"hyper": {
		"body": [[-46, -10, 1], [-47.5, -15], [-47, -22], [-44, -26], [-30, -29], [-18, -36], [-8, -37.8], [2, -37.6], [10, -34.2], [24, -25.8],
			[38, -22.6], [45, -19], [47, -14], [46, -10, 1]],
		"belt": -27.8, "roof": -37.8,
		"windows": [[[-12.0, -35.8], [1.5, -36.0], [15.0, -28.4], [-19.0, -28.4]]],
		"drv": 0, "head_x": -5.0, "wheel_x": 6.0, "sit": 2.0,
		"pillars": [],
		"seams": [-16.0, 14.0], "handles": [],
		"wheels": [-28.0, 28.0], "r": 9.0, "spokes": "multi", "rim": Color("3a3f44"),
		"head": [37.0, -21.5, 7.0, 1.8], "tail": [-47.3, -21.8, 2.4, 2.4],
		"marker": [41.0, -16.0], "fuel": -36.0, "fin": 1000.0,
		"shadow": 48.0,
	},
	# The cargo van: a high roof, one door glass, a sliding side door and no
	# windows in the load bay.
	"van": {
		"body": [[-46, -12, 1], [-47, -18], [-47, -60], [-45.5, -63.5], [-42, -64.5], [20, -64.5], [24, -62.5], [34, -42], [44, -37], [47.5, -30],
			[48, -18], [47, -12, 1]],
		"belt": -40.0, "roof": -64.5,
		"windows": [[[16.0, -58.0], [23.4, -58.0], [32.4, -41.0], [16.0, -41.0]]],
		"drv": 0, "head_x": 20.5, "wheel_x": 28.0, "sit": 0.0,
		"pillars": [[13.8, -60.0, 2.4, 19.0]],
		"seams": [14.6, -2.0, -34.0], "handles": [8.0, -6.0],
		"wheels": [-30.0, 30.0], "r": 8.5, "spokes": "six", "rim": Color("c8cdd1"),
		"head": [39.0, -35.6, 6.5, 4.0], "tail": [-47.2, -44.0, 2.6, 12.0],
		"marker": [43.0, -30.0], "fuel": -38.0, "fin": 1000.0,
		"shadow": 50.0,
	},
	# The heavy-duty crew truck: four doors, a long bed, dual rear wheels.
	"heavy": {
		"body": [[-56, -14, 1], [-57.2, -22], [-57.2, -35, 1], [-20, -35, 1], [-19.6, -52], [-18, -55], [12, -55.2], [15.5, -53], [23, -39],
			[42, -36.6], [50, -33], [53, -25], [53, -16], [52, -14, 1]],
		"belt": -38.4, "roof": -55.2,
		"windows": [[[-16.6, -52.2], [-3.4, -52.2], [-3.4, -39.0], [-16.6, -39.0]], [[-1.2, -52.2], [11.6, -52.2], [20.4, -39.0], [-1.2, -39.0]]],
		"drv": 1, "head_x": 4.0, "wheel_x": 15.0, "sit": 0.0,
		"pillars": [[-3.4, -52.6, 2.2, 13.6]],
		"seams": [-19.2, -2.3, 21.0], "handles": [-11.0, 7.0],
		"wheels": [-36.0, 32.0], "r": 10.0, "spokes": "six", "rim": Color("9aa2a8"),
		"head": [45.0, -34.0, 7.0, 4.4], "tail": [-57.4, -34.0, 2.6, 9.0],
		"marker": [49.0, -29.0], "fuel": -46.0, "fin": 1000.0,
		"shadow": 58.0,
	},
	# The box truck: a cab-over-axle cab ahead of a 26-foot box.
	"boxtruck": {
		"body": [[-70, -14, 1], [-70.4, -82, 1], [-69, -84, 1], [8, -84, 1], [8.4, -62, 1], [10, -60.5], [26, -60.5], [30, -58], [38, -42], [47, -39.5],
			[51, -33], [52, -20], [51, -14, 1]],
		"belt": -42.0, "roof": -84.0,
		"windows": [[[13.0, -57.5], [25.5, -57.5], [35.0, -43.0], [13.0, -43.0]]],
		"drv": 0, "head_x": 21.0, "wheel_x": 30.0, "sit": 0.0,
		"pillars": [],
		"seams": [11.5, 34.0], "handles": [15.0],
		"wheels": [-48.0, 32.0], "r": 11.0, "spokes": "six", "rim": Color("b9c0c6"),
		"head": [45.0, -35.0, 6.5, 4.4], "tail": [-70.6, -30.0, 2.6, 10.0],
		"marker": [48.0, -28.0], "fuel": 38.0, "fin": 1000.0,
		"shadow": 72.0,
	},
}

## End views: hw = half width of the body; body_y = the shoulder (where the
## glass starts); cab_y = the roof; roof_hw = half width of the roof;
## ride = tyre height.
const ENDS := {
	"car": {"hw": 30.0, "body_y": -34.0, "cab_y": -50.0, "roof_hw": 20.0, "ride": 11.0},
	"hatch": {"hw": 28.0, "body_y": -31.0, "cab_y": -50.0, "roof_hw": 19.0, "ride": 11.0},
	"pickup": {"hw": 33.0, "body_y": -35.0, "cab_y": -54.0, "roof_hw": 22.0, "ride": 13.0},
	"suv": {"hw": 33.0, "body_y": -36.0, "cab_y": -58.0, "roof_hw": 25.0, "ride": 13.0},
	"ev": {"hw": 31.0, "body_y": -31.0, "cab_y": -48.0, "roof_hw": 18.0, "ride": 11.0},
	"sports": {"hw": 34.0, "body_y": -25.0, "cab_y": -40.0, "roof_hw": 16.0, "ride": 10.0},
	"grand": {"hw": 32.0, "body_y": -32.0, "cab_y": -48.0, "roof_hw": 19.0, "ride": 11.0},
	"hyper": {"hw": 36.0, "body_y": -24.0, "cab_y": -38.0, "roof_hw": 15.0, "ride": 10.0},
	"van": {"hw": 33.0, "body_y": -40.0, "cab_y": -68.0, "roof_hw": 30.0, "ride": 12.0},
	"heavy": {"hw": 37.0, "body_y": -38.0, "cab_y": -60.0, "roof_hw": 25.0, "ride": 14.0},
	"boxtruck": {"hw": 34.0, "body_y": -43.0, "cab_y": -64.0, "roof_hw": 26.0, "ride": 14.0},
}

static func has_model(model: String) -> bool:
	return SIDE.has(model)

static func shadow_rx(model: String) -> float:
	return float((SIDE.get(model, {}) as Dictionary).get("shadow", 44.0))

# ---------------------------------------------------------------------------
# Geometry and paint helpers
# ---------------------------------------------------------------------------

## Corner-cutting (Chaikin): each pass rounds every corner not marked sharp
## ([x, y, 1]). Returns [x, y, sharp] triples.
static func smooth(src: Array, passes: int = 3) -> Array:
	var cur: Array = []
	for v in src:
		cur.append([float(v[0]), float(v[1]), (v as Array).size() > 2 and int(v[2]) == 1])
	for _k in range(passes):
		var out: Array = []
		var n := cur.size()
		for i in range(n):
			var a: Array = cur[(i - 1 + n) % n]
			var b: Array = cur[i]
			var c: Array = cur[(i + 1) % n]
			if bool(b[2]):
				out.append(b)
				continue
			out.append([b[0] * 0.75 + a[0] * 0.25, b[1] * 0.75 + a[1] * 0.25, false])
			out.append([b[0] * 0.75 + c[0] * 0.25, b[1] * 0.75 + c[1] * 0.25, false])
		cur = out
	return cur

## Keeps the part of a polygon between y0 and y1 (Sutherland-Hodgman).
static func clip_y(poly: PackedVector2Array, y0: float, y1: float) -> PackedVector2Array:
	return _clip(_clip(poly, 1, y0, true), 1, y1, false)

## Keeps the part of a polygon inside a rect.
static func clip_rect(poly: PackedVector2Array, r: Rect2) -> PackedVector2Array:
	var out := _clip(poly, 0, r.position.x, true)
	out = _clip(out, 0, r.end.x, false)
	out = _clip(out, 1, r.position.y, true)
	return _clip(out, 1, r.end.y, false)

static func _clip(poly: PackedVector2Array, axis: int, v: float, keep_above: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := poly.size()
	if n < 3:
		return out
	for i in range(n):
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var ain := (a[axis] >= v) if keep_above else (a[axis] <= v)
		var bin := (b[axis] >= v) if keep_above else (b[axis] <= v)
		if ain:
			out.append(a)
		if ain != bin:
			var f := (v - a[axis]) / (b[axis] - a[axis])
			out.append(a.lerp(b, f))
	# Drop repeated points (they upset the triangulation).
	var clean := PackedVector2Array()
	for q in out:
		if clean.is_empty() or clean[clean.size() - 1].distance_squared_to(q) > 0.0004:
			clean.append(q)
	if clean.size() > 2 and clean[0].distance_squared_to(clean[clean.size() - 1]) <= 0.0004:
		clean.remove_at(clean.size() - 1)
	return clean

## Fills a polygon with vertex colours, without draw_polygon's own
## triangulation (which complains about slivers): a polygon that cannot be
## triangulated is skipped.
static var _TRI := PackedInt32Array([0, 1, 2])
static var _QUAD := PackedInt32Array([0, 1, 2, 0, 2, 3])

static func fill(canvas: CanvasItem, poly: PackedVector2Array, cols: PackedColorArray) -> void:
	if poly.size() < 3:
		return
	# Triangles and quads (always convex here) skip the triangulation.
	var idx: PackedInt32Array
	if poly.size() == 3:
		idx = _TRI
	elif poly.size() == 4:
		idx = _QUAD
	else:
		idx = Geometry2D.triangulate_polygon(poly)
	if idx.is_empty():
		return
	if cols.size() == 1:
		var c := cols[0]
		cols = PackedColorArray()
		cols.resize(poly.size())
		cols.fill(c)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), idx, poly, cols)

## Paints a polygon with a gradient of several stops down the y axis:
## stops = [[y, Color], ...] with y ascending (relative to oy). The polygon
## is cut into one band per pair of stops, each a linear blend.
## `key` caches the bands (their shape doesn't change with the colour): pass
## one only for a fixed polygon at a fixed place.
static func paint(canvas: CanvasItem, poly: PackedVector2Array, stops: Array, oy: float = 0.0, key: String = "") -> void:
	var bands: Array
	if key != "" and _band_cache.has(key):
		bands = _band_cache[key]
	else:
		bands = []
		var n := stops.size()
		for i in range(-1, n):
			var y0 := -100000.0 if i < 0 else float(stops[i][0]) + oy
			var y1 := 100000.0 if i == n - 1 else float(stops[i + 1][0]) + oy
			if y1 <= y0:
				continue
			var piece := clip_y(poly, y0, y1)
			if piece.size() < 3:
				continue
			var idx := Geometry2D.triangulate_polygon(piece)
			if idx.is_empty():
				continue
			var fs := PackedFloat32Array()
			for q in piece:
				fs.append(0.0 if (i < 0 or i == n - 1) else clampf((q.y - y0) / (y1 - y0), 0.0, 1.0))
			bands.append([piece, idx, fs, maxi(i, 0), mini(i + 1, n - 1)])
		if key != "":
			_band_cache[key] = bands
	var ci := canvas.get_canvas_item()
	for b in bands:
		var c0: Color = stops[int(b[3])][1]
		var c1: Color = stops[int(b[4])][1]
		var cols := PackedColorArray()
		for f in (b[2] as PackedFloat32Array):
			cols.append(c0.lerp(c1, f))
		RenderingServer.canvas_item_add_triangle_array(ci, b[1], b[0], cols)

static var _band_cache := {}
static var _shape_cache := {}

## A smoothed outline, made once per key (p = the origin, s = facing).
static func _shape(key: String, p: Vector2, s: float, src: Array, passes: int) -> PackedVector2Array:
	if p != Vector2.ZERO:
		return _vpts(p, s, smooth(src, passes))
	if not _shape_cache.has(key):
		_shape_cache[key] = _vpts(Vector2.ZERO, s, smooth(src, passes))
	return _shape_cache[key]

static func _key(p: Vector2, key: String) -> String:
	return key if p == Vector2.ZERO else ""

## Glossy car paint from the roof down: a sky reflection on top, the bright
## shoulder over the beltline, the dark horizon reflection across the doors,
## then the rocker going dark with a little light bounced off the road.
static func paint_stops(col: Color, top: float, belt: float, bottom: float) -> Array:
	var mid := belt + (bottom - belt) * 0.46
	var dark := col.get_luminance() < 0.25
	var sky_amt := 0.30 if dark else 0.40
	return [
		[top, col.lightened(sky_amt)],
		[belt - 2.2, col.lightened(0.10)],
		[belt - 0.8, col.lightened(sky_amt + 0.06)],
		[belt + 0.7, col.lightened(0.16)],
		[mid - 0.6, col.darkened(0.05)],
		[mid + 0.5, col.lightened(0.07)],
		[bottom - 3.6, col.darkened(0.30)],
		[bottom - 1.4, col.darkened(0.16)],
		[bottom, col.darkened(0.52)],
	]

static func _vpts(p: Vector2, s: float, src: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in src:
		out.append(p + Vector2(float(v[0]) * s, float(v[1])))
	return out

static func _quad(p: Vector2, s: float, w: Array) -> PackedVector2Array:
	return PackedVector2Array([P.pt(p, s, w[0][0], w[0][1]), P.pt(p, s, w[1][0], w[1][1]), P.pt(p, s, w[2][0], w[2][1]), P.pt(p, s, w[3][0], w[3][1])])

static func _rounded(canvas: CanvasItem, r: Rect2, rad: float, col: Color) -> void:
	rad = minf(rad, minf(r.size.x, r.size.y) * 0.5)
	canvas.draw_rect(Rect2(r.position + Vector2(rad, 0.0), Vector2(r.size.x - rad * 2.0, r.size.y)), col, true)
	canvas.draw_rect(Rect2(r.position + Vector2(0.0, rad), Vector2(r.size.x, r.size.y - rad * 2.0)), col, true)
	for c in [r.position + Vector2(rad, rad), Vector2(r.end.x - rad, r.position.y + rad), Vector2(r.position.x + rad, r.end.y - rad), r.end - Vector2(rad, rad)]:
		canvas.draw_circle(c, rad, col)

# ---------------------------------------------------------------------------
# Glass, interiors and the driver
# ---------------------------------------------------------------------------

## The cabin seen through a window: dark, a little lighter at the top where
## light comes in through the far side.
static func _interior(canvas: CanvasItem, quad: PackedVector2Array) -> void:
	var y0 := minf(quad[0].y, quad[1].y)
	var y1 := maxf(quad[2].y, quad[3].y)
	P.shaded(canvas, quad, INTERIOR_TOP, INTERIOR, y0, y1)

## The reflection on top of the glass (it lets the cabin show through), the
## rubber seal round it.
static func _glass_over(canvas: CanvasItem, quad: PackedVector2Array, strong: float = 1.0) -> void:
	var a := quad[0]
	var b := quad[1]
	var c := quad[2]
	var d := quad[3]
	var cols := PackedColorArray([Color(SKY, 0.30 * strong), Color(SKY, 0.30 * strong), Color(SKY, 0.05 * strong), Color(SKY, 0.05 * strong)])
	fill(canvas, quad, cols)
	fill(canvas, PackedVector2Array([a.lerp(b, 0.50), a.lerp(b, 0.66), d.lerp(c, 0.44), d.lerp(c, 0.28)]), PackedColorArray([Color(1, 1, 1, 0.17 * strong)]))
	fill(canvas, PackedVector2Array([a.lerp(b, 0.72), a.lerp(b, 0.77), d.lerp(c, 0.55), d.lerp(c, 0.50)]), PackedColorArray([Color(1, 1, 1, 0.11 * strong)]))
	canvas.draw_line(a, b, Color(SKY.lightened(0.3), 0.55), 0.6)
	canvas.draw_polyline(PackedVector2Array([a, b, c, d, a]), RUBBER, 0.7)

static var _small_cache := {}

## The display atlas shrunk to SMALL (0.6), kept per texture, so the driver
## lands on screen pixel for pixel. Null where images can't be read back
## (the headless test runs), and then the drawn look stands in.
static func small_atlas(atlas: Texture2D) -> Texture2D:
	if atlas == null or DisplayServer.get_name() == "headless":
		return null
	var key := atlas.get_instance_id()
	if _small_cache.has(key):
		return _small_cache[key]
	var out: Texture2D = null
	var img := atlas.get_image()
	if img != null and not img.is_empty():
		img = img.duplicate()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		img.resize(int(round(float(img.get_width()) * SMALL)), int(round(float(img.get_height()) * SMALL)), Image.INTERPOLATE_LANCZOS)
		# Hard edges again, like the walking sprite.
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				var c := img.get_pixel(x, y)
				img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0 if c.a >= 0.45 else 0.0))
		out = ImageTexture.create_from_image(img)
	if _small_cache.size() > 8:
		_small_cache.clear()
	_small_cache[key] = out
	return out

## The driver behind `window` (art points): their head centred on hx with
## their eyes at eye_y; facing = which sprite row ("right", "left", "down",
## "up"). The sprite is clipped to the glass.
static func occupant(canvas: CanvasItem, window: PackedVector2Array, hx: float, eye_y: float, facing: String, who: Dictionary) -> void:
	if who.is_empty():
		return
	var tex := small_atlas(who.get("atlas", null) as Texture2D) if who.has("atlas") else null
	if tex != null:
		var cell := Variants.display_region(facing, 5)
		var small_cell := Rect2(cell.position * SMALL, cell.size * SMALL)
		# Cell (30, 36) is between the eyes in the riding pose.
		var origin := Vector2(hx - 30.0 * SPRITE_ART, eye_y - 36.0 * SPRITE_ART)
		origin = (origin * 2.0).round() / 2.0
		var art_per := SPRITE_ART / SMALL
		var poly := clip_rect(window, Rect2(origin, small_cell.size * art_per))
		if poly.size() < 3:
			return
		var uvs := PackedVector2Array()
		var ts := tex.get_size()
		for q in poly:
			uvs.append((small_cell.position + (q - origin) / art_per) / ts)
		if Geometry2D.triangulate_polygon(poly).is_empty():
			return
		canvas.draw_polygon(poly, PackedColorArray([Color.WHITE]), uvs, tex)
		return
	# Drawn stand-in: head, hair, headset and shoulders.
	var ghost := bool(who.get("ghost", false))
	var look: Dictionary = who.get("look", {})
	var skin := Color(look.get("skin", Color("b87750")))
	var hair := Color(look.get("hair", Color("2e2c31")))
	var suit := Color(look.get("suit", Color("39ff14")))
	var lens := Color(look.get("lens", Color("39d0ff")))
	if ghost:
		skin = Color("2a2f35")
		hair = Color("1a1d21")
		suit = Color("1f2328")
	var shoulder_y := eye_y + 5.5
	var hc := Vector2(hx, eye_y + 0.5)
	var bounds := Rect2(Vector2(hx - 8.0, shoulder_y - 14.0), Vector2(16.0, 16.0))
	var pts_body := clip_rect(window, bounds)
	if pts_body.size() < 3:
		return
	# Shoulders, then the head (clipped by hand to the glass's height).
	var top := 100000.0
	var bot := -100000.0
	for q in window:
		top = minf(top, q.y)
		bot = maxf(bot, q.y)
	var sh := Rect2(Vector2(hx - 6.0, shoulder_y - 2.0), Vector2(12.0, maxf(0.0, bot - shoulder_y + 2.0)))
	if sh.size.y > 0.0:
		canvas.draw_rect(sh, suit.darkened(0.2), true)
	canvas.draw_circle(hc, 4.2, skin)
	canvas.draw_rect(Rect2(Vector2(hx - 4.4, maxf(top, hc.y - 5.0)), Vector2(8.8, maxf(0.0, hc.y - 1.8 - maxf(top, hc.y - 5.0)))), hair, true)
	if not ghost:
		canvas.draw_rect(Rect2(Vector2(hx - 0.6, hc.y - 0.6), Vector2(3.6, 1.2)), lens, true)
		canvas.draw_rect(Rect2(Vector2(hx - 4.6, hc.y - 1.6), Vector2(1.6, 3.4)), Color("c9cdd1"), true)

# ---------------------------------------------------------------------------
# Wheels and lamps
# ---------------------------------------------------------------------------

## A road wheel side on: tyre and sidewall, rim lip and barrel, the brake
## disc and caliper behind the spokes, spokes in the model's style, centre
## cap and lug nuts. s = facing (the caliper sits towards the back).
static func wheel(canvas: CanvasItem, c: Vector2, r: float, t: float, moving: bool, style: String, rim: Color, s: float = 1.0, caliper: Color = CALIPER_RED) -> void:
	var spin := fmod(t * 9.0, TAU) * s if moving else 0.0
	canvas.draw_circle(c, r, P.TYRE)
	canvas.draw_circle(c, r * 0.87, Color("23272c"))
	canvas.draw_arc(c, r * 0.93, PI * 1.12, PI * 1.88, 8, Color("3b4046"), maxf(0.5, r * 0.09))
	# Tread blocks round the edge, in one batch.
	var tread := PackedVector2Array()
	for k in range(12):
		var a := spin + TAU * float(k) / 12.0
		var o := Vector2(cos(a), sin(a))
		tread.append(c + o * r * 0.89)
		tread.append(c + o * r)
	canvas.draw_multiline(tread, Color("07080a"), 0.6)
	var rr := r * 0.66
	canvas.draw_circle(c, rr, rim.lightened(0.22))
	canvas.draw_arc(c, rr - 0.3, PI * 1.1, PI * 1.9, 8, rim.lightened(0.5), 0.5)
	canvas.draw_circle(c, rr * 0.88, Color("1b1f23"))
	if style != "aero":
		canvas.draw_circle(c, rr * 0.74, DISC)
		canvas.draw_arc(c, rr * 0.62, 0.0, TAU, 12, DISC.darkened(0.2), 0.4)
		canvas.draw_circle(c, rr * 0.34, DISC_HAT)
		# The caliper: a block over the back of the disc, which doesn't turn.
		var ca := -PI * 0.5 - 0.75 * s
		var cd := Vector2(cos(ca), sin(ca))
		var cn := Vector2(-cd.y, cd.x)
		var c0 := c + cd * rr * 0.48
		var c1 := c + cd * rr * 0.8
		fill(canvas, PackedVector2Array([c0 - cn * 1.3, c1 - cn * 1.7, c1 + cn * 1.7, c0 + cn * 1.3]), PackedColorArray([caliper]))
	var face := rim
	var n := 5
	var w := r * 0.26
	var pair := 0.0
	match style:
		"split5":
			pair = 0.13
			w = r * 0.13
		"multi":
			n = 10
			w = r * 0.11
		"six":
			n = 6
			w = r * 0.32
		"aero":
			# A closed aero face with five slots.
			canvas.draw_circle(c, rr * 0.86, face)
			canvas.draw_arc(c, rr * 0.7, 0.0, TAU, 14, face.darkened(0.18), rr * 0.12)
			var slots := PackedVector2Array()
			for k in range(5):
				var a2 := spin + TAU * float(k) / 5.0
				var o2 := Vector2(cos(a2), sin(a2))
				slots.append(c + o2 * rr * 0.48)
				slots.append(c + o2 * rr * 0.74)
			canvas.draw_multiline(slots, Color("16191c"), maxf(0.7, r * 0.12))
			n = 0
	if n > 0:
		# Spokes in two batches: the shaded side, then the lit face.
		var shade := PackedVector2Array()
		var lit := PackedVector2Array()
		for k in range(n):
			for side_k in ([-1.0, 1.0] if pair > 0.0 else [0.0]):
				var a3: float = spin + TAU * float(k) / float(n) + float(side_k) * pair
				var dir := Vector2(cos(a3), sin(a3))
				var off := Vector2(-dir.y, dir.x) * w * 0.25
				shade.append(c + dir * rr * 0.3 - off)
				shade.append(c + dir * rr * 0.86 - off)
				lit.append(c + dir * rr * 0.3 + off * 0.6)
				lit.append(c + dir * rr * 0.86 + off * 0.6)
		canvas.draw_multiline(shade, rim.darkened(0.38), w)
		canvas.draw_multiline(lit, face, w * 0.6)
	if moving:
		# Spokes blur at speed.
		canvas.draw_arc(c, rr * 0.58, 0.0, TAU, 16, Color(face, 0.35), rr * 0.5)
	canvas.draw_circle(c, rr * 0.3, face.darkened(0.15))
	var lugs := PackedVector2Array()
	for k in range(5):
		var a4 := spin + TAU * float(k) / 5.0 + 0.6
		var lc := c + Vector2(cos(a4), sin(a4)) * rr * 0.2
		lugs.append(lc - Vector2(0.3, 0.0))
		lugs.append(lc + Vector2(0.3, 0.0))
	canvas.draw_multiline(lugs, Color("3a3f44"), 0.6)
	canvas.draw_circle(c, rr * 0.11, P.CHROME)

## A wheel arch: the dark well, the lip catching the light.
static func arch(canvas: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var poly := PackedVector2Array()
	for i in range(17):
		var a := PI + PI * float(i) / 16.0
		poly.append(c + Vector2(cos(a), sin(a)) * r)
	poly.append(c + Vector2(r, 3.0))
	poly.append(c + Vector2(-r, 3.0))
	canvas.draw_colored_polygon(poly, P.ARCH)
	canvas.draw_arc(c, r + 0.3, PI * 1.04, PI * 1.96, 16, col.lightened(0.28), 0.6)
	canvas.draw_arc(c, r - 0.6, PI * 1.08, PI * 1.92, 16, Color(0, 0, 0, 0.5), 0.8)

## A headlamp cluster side on: housing, lens, projector and the light strip.
static func head_side(canvas: CanvasItem, r: Rect2, front_right: bool) -> void:
	_rounded(canvas, r.grow(0.6), 1.0, GLOSS_BLACK)
	P.shaded(canvas, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), Color("fffbe8"), Color("c9c3a4"), r.position.y, r.end.y)
	var px := r.end.x - r.size.y * 0.55 if front_right else r.position.x + r.size.y * 0.55
	canvas.draw_circle(Vector2(px, r.get_center().y), r.size.y * 0.32, Color.WHITE)
	canvas.draw_circle(Vector2(px, r.get_center().y), r.size.y * 0.16, Color("dff3ff"))
	canvas.draw_rect(Rect2(Vector2(r.position.x, r.end.y - 0.6), Vector2(r.size.x, 0.6)), Color("ffffff"), true)

## A tail lamp: housing, red lens with its segments and a highlight.
static func tail_lamp(canvas: CanvasItem, r: Rect2) -> void:
	_rounded(canvas, r.grow(0.5), 0.8, GLOSS_BLACK)
	P.shaded(canvas, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), Color("ff5a4e"), Color("a8201b"), r.position.y, r.end.y)
	if r.size.y > 3.0:
		canvas.draw_line(Vector2(r.position.x, r.get_center().y), Vector2(r.end.x, r.get_center().y), Color("6e1512"), 0.5)
	canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, minf(0.6, r.size.y * 0.3))), Color("ffb0a8"), true)

static func _plate(canvas: CanvasItem, c: Vector2, w: float = 16.0, h: float = 5.0) -> void:
	var r := Rect2(c - Vector2(w, h) * 0.5, Vector2(w, h))
	canvas.draw_rect(r.grow(0.6), GLOSS_BLACK, true)
	P.shaded(canvas, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PLATE, PLATE.darkened(0.12), r.position.y, r.end.y)
	canvas.draw_rect(Rect2(r.position + Vector2(0.0, 0.0), Vector2(w, 0.8)), Color("2a5d8f"), true)
	for k in range(5):
		canvas.draw_rect(Rect2(r.position + Vector2(1.6 + float(k) * (w - 3.2) / 5.0, 1.6), Vector2((w - 3.2) / 5.0 - 0.8, h - 2.6)), PLATE_INK, true)

# ---------------------------------------------------------------------------
# Side view
# ---------------------------------------------------------------------------

static func side(canvas: CanvasItem, p: Vector2, right: bool, model: String, col: Color, t: float, moving: bool, who: Dictionary = {}) -> void:
	var m: Dictionary = SIDE[model]
	var s := 1.0 if right else -1.0
	var belt := float(m["belt"])
	var roof := float(m["roof"])
	var bottom := -1000.0
	var x_back := 1000.0
	var x_front := -1000.0
	for v in (m["body"] as Array):
		bottom = maxf(bottom, float(v[1]))
		x_back = minf(x_back, float(v[0]))
		x_front = maxf(x_front, float(v[0]))
	var w0 := float((m["wheels"] as Array)[0])
	var w1 := float((m["wheels"] as Array)[1])
	var r := float(m["r"])
	# Shadow: a soft spread and a dark contact patch under each tyre.
	P.ground_shadow(canvas, p + Vector2(0.0, -0.5), float(m["shadow"]), 4.6)
	P.ground_shadow(canvas, p + Vector2(0.0, -0.5), float(m["shadow"]) - 8.0, 2.4)
	for wx in [w0, w1]:
		P.ground_shadow(canvas, P.pt(p, s, float(wx), -0.3), r * 0.9, 1.3)
	# Paint.
	var body := _shape("side|%s|%d" % [model, int(s)], p, s, m["body"], 3)
	paint(canvas, body, paint_stops(col, roof, belt, bottom), p.y, _key(p, "side|%s|%d" % [model, int(s)]))
	match model:
		"pickup":
			_pickup_bed(canvas, p, s, col)
		"heavy":
			_heavy_bed(canvas, p, s, col)
		"boxtruck":
			_box_body(canvas, p, s, col)
		"van":
			_van_body(canvas, p, s, col)
		"suv":
			_roof_rails(canvas, p, s, -41.0, 6.0, -55.8)
		"ev":
			# A panoramic glass roof.
			fill(canvas, _shape("evroof|%d" % int(s), p, s, [[-20, -45.4], [-10, -46.4], [5, -46.4], [11, -44.0], [9, -43.4], [-9, -45.0], [-19, -44.6]], 2), PackedColorArray([Color("1b232b")]))
	# Character lines: the shoulder crease and the lower door scallop.
	canvas.draw_line(P.pt(p, s, x_back + 3.0, belt + 3.6), P.pt(p, s, x_front - 5.0, belt + 2.8), col.lightened(0.34), 0.5)
	canvas.draw_line(P.pt(p, s, x_back + 3.0, belt + 4.1), P.pt(p, s, x_front - 5.0, belt + 3.3), col.darkened(0.25), 0.4)
	canvas.draw_line(P.pt(p, s, w0 + r + 3.0, bottom - 5.5), P.pt(p, s, w1 - r - 3.0, bottom - 6.0), col.darkened(0.28), 0.5)
	# Glass: the cabin, the driver, the reflection.
	var wins: Array = m["windows"]
	var drv := int(m["drv"])
	for i in range(wins.size()):
		var q := _quad(p, s, wins[i])
		_interior(canvas, q)
		var wb := float(wins[i][2][1])
		if i == drv:
			# Seat back behind the driver, the steering wheel ahead of them.
			var hx := float(m["head_x"])
			fill(canvas, clip_rect(q, Rect2(Vector2(minf(P.pt(p, s, hx - 9.0, 0).x, P.pt(p, s, hx - 4.0, 0).x), p.y + wb - 11.0), Vector2(5.0, 11.0))), PackedColorArray([SEAT]))
			occupant(canvas, q, p.x + hx * s, p.y + belt - 4.4 + float(m["sit"]), "right" if right else "left", who)
			var wx2 := float(m["wheel_x"])
			canvas.draw_line(P.pt(p, s, wx2, wb + 0.5), P.pt(p, s, wx2 - 1.6, wb - 5.0), Color("0a0c0e"), 1.3)
			canvas.draw_line(P.pt(p, s, wx2 - 0.5, wb + 0.2), P.pt(p, s, wx2 - 1.9, wb - 4.6), Color("3a4148"), 0.4)
		else:
			# A rear headrest.
			var hr := (float(wins[i][0][0]) + float(wins[i][1][0])) * 0.5
			_rounded(canvas, Rect2(Vector2(p.x + hr * s - 2.5, p.y + wb - 7.5), Vector2(5.0, 4.0)), 1.2, SEAT_HI)
			canvas.draw_rect(Rect2(Vector2(p.x + hr * s - 3.0, p.y + wb - 3.5), Vector2(6.0, 3.5)), SEAT, true)
		_glass_over(canvas, q)
	for pl in (m["pillars"] as Array):
		var pr := P.rc(p, s, pl[0], pl[1], pl[2], pl[3])
		canvas.draw_rect(pr, GLOSS_BLACK, true)
		canvas.draw_rect(Rect2(pr.position, Vector2(0.5, pr.size.y)), Color("3a4148"), true)
	# The window line: black seal with a chrome strip.
	var wl0 := float(wins[0][3][0])
	var wl1 := float(wins[wins.size() - 1][2][0])
	canvas.draw_line(P.pt(p, s, wl0, belt - 0.2), P.pt(p, s, wl1, belt - 0.2), GLOSS_BLACK, 0.9)
	if model in ["car", "suv", "grand"]:
		canvas.draw_line(P.pt(p, s, wl0, belt + 0.4), P.pt(p, s, wl1, belt + 0.4), P.CHROME, 0.4)
	if model == "grand":
		# Chrome round the whole side glass.
		canvas.draw_line(P.pt(p, s, -19.0, -42.6), P.pt(p, s, -9.0, -44.0), P.CHROME, 0.5)
		canvas.draw_line(P.pt(p, s, -7.0, -44.0), P.pt(p, s, 1.8, -44.0), P.CHROME, 0.5)
		canvas.draw_line(P.pt(p, s, 1.8, -44.0), P.pt(p, s, 16.4, -34.2), P.CHROME, 0.5)
	# Door shut lines (a dark gap with a lit edge), handles with recesses.
	for x in (m["seams"] as Array):
		var xa := float(x)
		canvas.draw_line(P.pt(p, s, xa, belt + 0.6), P.pt(p, s, xa - 0.6, bottom - 2.6), col.darkened(0.55), 0.5)
		canvas.draw_line(P.pt(p, s, xa + 0.5, belt + 0.6), P.pt(p, s, xa - 0.1, bottom - 2.6), col.lightened(0.25), 0.3)
	for hx2 in (m["handles"] as Array):
		var hr2 := P.rc(p, s, float(hx2), belt + 3.0, 4.0, 1.0)
		if model == "ev":
			canvas.draw_rect(hr2, col.darkened(0.18), true)
			canvas.draw_line(hr2.position + Vector2(0, hr2.size.y), hr2.end, col.darkened(0.45), 0.3)
		else:
			canvas.draw_rect(Rect2(hr2.position + Vector2(0.0, 0.8), hr2.size), Color(0, 0, 0, 0.35), true)
			canvas.draw_rect(hr2, P.CHROME, true)
			canvas.draw_rect(Rect2(hr2.position, Vector2(hr2.size.x, 0.35)), Color.WHITE, true)
	# Fuel door (a charge port on the EV), side markers.
	var fx := float(m["fuel"])
	_rounded(canvas, P.rc(p, s, fx, belt + 2.0, 3.4, 3.0), 0.8, col.darkened(0.08))
	canvas.draw_arc(P.pt(p, s, fx + 1.7, belt + 3.5), 1.7, 0.0, TAU, 10, col.darkened(0.42), 0.3)
	var mk: Array = m["marker"]
	canvas.draw_rect(P.rc(p, s, float(mk[0]), bottom - 13.5, 2.2, 1.0), P.AMBER, true)
	canvas.draw_rect(P.rc(p, s, x_back + 1.2, bottom - 13.5, 2.0, 1.0), P.TAIL, true)
	# The door mirror at the foot of the front glass, with its repeater.
	var fw: Array = wins[wins.size() - 1]
	var mx := float(fw[2][0]) - 1.5
	var my := float(fw[2][1])
	fill(canvas, P.pts(p, s, [[mx - 0.5, my - 0.2], [mx + 1.5, my - 0.4], [mx + 1.5, my + 1.2], [mx - 0.5, my + 1.2]]), PackedColorArray([GLOSS_BLACK]))
	P.shaded(canvas, P.pts(p, s, [[mx + 0.5, my - 2.6], [mx + 4.6, my - 3.0], [mx + 5.4, my - 0.4], [mx + 4.2, my + 0.6], [mx + 0.6, my + 0.4]]), col.lightened(0.3), col.darkened(0.35), my - 3.0, my + 0.6)
	canvas.draw_line(P.pt(p, s, mx + 1.2, my + 0.2), P.pt(p, s, mx + 4.4, my + 0.2), P.AMBER, 0.4)
	# Aerial fin.
	var fin := float(m["fin"])
	if fin < 999.0:
		P.shaded(canvas, P.pts(p, s, [[fin - 2.5, roof + 0.4], [fin + 0.5, roof - 1.6], [fin + 1.2, roof + 0.4]]), GLOSS_BLACK.lightened(0.2), GLOSS_BLACK, roof - 1.6, roof + 0.4)
	# Bumpers: the black lower valances front and back, a lower grille.
	fill(canvas, P.pts(p, s, [[x_back - 0.2, bottom - 5.0], [x_back + 6.0, bottom - 5.0], [x_back + 6.0, bottom - 1.4], [x_back + 1.0, bottom - 1.0]]), PackedColorArray([GLOSS_BLACK]))
	fill(canvas, P.pts(p, s, [[x_front - 7.0, bottom - 5.0], [x_front + 0.2, bottom - 5.2], [x_front - 0.6, bottom - 1.0], [x_front - 7.0, bottom - 1.4]]), PackedColorArray([GLOSS_BLACK]))
	for k in range(3):
		canvas.draw_rect(P.rc(p, s, x_front - 6.0 + float(k) * 1.8, bottom - 4.2, 1.0, 2.2), Color("2c3137"), true)
	# The sill between the wheels.
	canvas.draw_rect(P.rc(p, s, w0 + r + 1.5, bottom - 2.6, (w1 - r - 1.5) - (w0 + r + 1.5), 2.0), col.darkened(0.55), true)
	canvas.draw_rect(P.rc(p, s, w0 + r + 1.5, bottom - 2.6, (w1 - r - 1.5) - (w0 + r + 1.5), 0.4), col.lightened(0.1), true)
	# Lamps.
	var hd: Array = m["head"]
	var tl: Array = m["tail"]
	var hrect := P.rc(p, s, hd[0], hd[1], hd[2], hd[3])
	var trect := P.rc(p, s, tl[0], tl[1], tl[2], tl[3])
	if model == "ev":
		# Light bars front and back.
		_rounded(canvas, hrect.grow(0.4), 0.6, GLOSS_BLACK)
		canvas.draw_rect(hrect, Color("fffbe8"), true)
		canvas.draw_rect(Rect2(hrect.position, Vector2(hrect.size.x, 0.5)), Color.WHITE, true)
		tail_lamp(canvas, trect)
	else:
		head_side(canvas, hrect, right)
		tail_lamp(canvas, trect)
		canvas.draw_rect(P.rc(p, s, hd[0] - 1.0, bottom - 8.6, 3.0, 1.2), P.AMBER, true)
	# Exhaust tip.
	if model != "ev":
		canvas.draw_rect(P.rc(p, s, x_back - 1.4, bottom - 2.6, 3.0, 1.6), Color("8a9096"), true)
		canvas.draw_rect(P.rc(p, s, x_back - 1.4, bottom - 2.2, 0.8, 0.8), Color("15181a"), true)
	match model:
		"sports":
			_sports_details(canvas, p, s, col)
		"hyper":
			_hyper_details(canvas, p, s, col)
		"grand":
			# Side vents behind the front wheel, a chrome sill, quad tips.
			for k in range(3):
				canvas.draw_line(P.pt(p, s, 20.0 + float(k) * 2.0, -27.0), P.pt(p, s, 22.0 + float(k) * 2.0, -21.0), P.CHROME, 0.6)
			canvas.draw_rect(P.rc(p, s, -21.0, -14.6, 39.0, 0.8), P.CHROME, true)
			canvas.draw_rect(P.rc(p, s, -52.0, -14.0, 3.0, 1.6), P.CHROME, true)
		"heavy":
			# Gooseneck tow hitch, the running board, mud flaps, tow mirrors.
			canvas.draw_rect(P.rc(p, s, -61.0, -16.2, 5.0, 2.2), Color("3a3f44"), true)
			canvas.draw_circle(P.pt(p, s, -61.0, -16.6), 1.8, P.CHROME)
			canvas.draw_rect(P.rc(p, s, w0 + r + 5.0, bottom - 0.6, (w1 - r - 4.0) - (w0 + r + 5.0), 2.0), Color("2b2f34"), true)
			canvas.draw_rect(P.rc(p, s, w0 + r + 5.0, bottom - 0.6, (w1 - r - 4.0) - (w0 + r + 5.0), 0.4), Color("8a9096"), true)
			for wx3 in [w0, w1]:
				canvas.draw_rect(P.rc(p, s, float(wx3) - r - 3.0, bottom - 4.4, 1.6, 5.0), Color("15181a"), true)
			canvas.draw_rect(P.rc(p, s, 20.0, -46.0, 1.0, 6.0), GLOSS_BLACK, true)
			canvas.draw_rect(P.rc(p, s, 20.6, -48.6, 3.4, 5.6), Color("23272b"), true)
		"van":
			# The step under the sliding door and a roof rack with a ladder.
			canvas.draw_rect(P.rc(p, s, -33.0, -13.6, 30.0, 1.6), Color("2b2f34"), true)
			canvas.draw_rect(P.rc(p, s, -44.0, -67.0, 60.0, 1.2), Color("3a3f44"), true)
			for x in [-42.0, -22.0, -2.0, 14.0]:
				canvas.draw_rect(P.rc(p, s, float(x), -66.2, 1.2, 2.0), Color("3a3f44"), true)
			canvas.draw_rect(P.rc(p, s, -38.0, -68.6, 40.0, 1.0), Color("a3abb1"), true)
			for k5 in range(9):
				canvas.draw_rect(P.rc(p, s, -37.0 + float(k5) * 4.6, -68.6, 0.6, 1.6), Color("a3abb1"), true)
		"boxtruck":
			# Chassis rails under the box, the fuel tank, a side guard.
			canvas.draw_rect(P.rc(p, s, -66.0, -16.4, 72.0, 2.6), Color("1d2024"), true)
			P.shaded(canvas, P.pts(p, s, [[-18.0, -22.0], [2.0, -22.0], [2.0, -15.0], [-18.0, -15.0]]), Color("c3c9ce"), Color("6a7177"), -22.0, -15.0)
			for k6 in range(4):
				canvas.draw_line(P.pt(p, s, -16.0 + float(k6) * 5.0, -21.6), P.pt(p, s, -16.0 + float(k6) * 5.0, -15.4), Color("8a9096"), 0.4)
			canvas.draw_rect(P.rc(p, s, -36.0, -15.0, 15.0, 1.2), Color("c8402e"), true)
			canvas.draw_rect(P.rc(p, s, -73.0, -13.4, 5.0, 2.0), Color("3a3f44"), true)
		"hatch":
			# A roof spoiler over the hatch glass.
			P.shaded(canvas, P.pts(p, s, [[-36.0, -47.0], [-27, -47.6], [-26.5, -45.8], [-34.8, -44.8]]), col.lightened(0.25), col.darkened(0.3), -47.6, -44.8)
			canvas.draw_rect(P.rc(p, s, -36.0, -45.4, 9.0, 0.6), P.TAIL, true)
		"suv":
			# Wheel-arch and sill cladding in textured black, a side step.
			canvas.draw_rect(P.rc(p, s, x_back + 1.0, bottom - 5.0, (x_front - 1.0) - (x_back + 1.0), 3.6), Color("24282d"), true)
			canvas.draw_rect(P.rc(p, s, x_back + 1.0, bottom - 5.0, (x_front - 1.0) - (x_back + 1.0), 0.4), Color("3b4148"), true)
			canvas.draw_rect(P.rc(p, s, w0 + r + 3.0, bottom - 0.8, (w1 - r - 3.0) - (w0 + r + 3.0), 1.4), Color("8a9096"), true)
		"pickup":
			# Tow hitch, side step, mud flaps.
			canvas.draw_rect(P.rc(p, s, -51.0, -15.2, 4.6, 2.0), Color("3a3f44"), true)
			canvas.draw_circle(P.pt(p, s, -51.0, -15.6), 1.6, P.CHROME)
			canvas.draw_rect(P.rc(p, s, w0 + r + 4.0, bottom - 0.4, (w1 - r - 4.0) - (w0 + r + 4.0), 1.6), Color("2b2f34"), true)
			for wx3 in [w0, w1]:
				canvas.draw_rect(P.rc(p, s, float(wx3) - r - 2.8, bottom - 4.0, 1.4, 4.6), Color("15181a"), true)
	# Wheels last, in their arches.
	var rim: Color = m["rim"]
	for wx4 in [w0, w1]:
		var c := P.pt(p, s, float(wx4), -r)
		arch(canvas, c, r + 2.2, col)
		wheel(canvas, c, r, t, moving, String(m["spokes"]), rim, s, Color("d8402e") if model == "sports" else (Color("2a2e33") if model in ["hatch", "pickup"] else CALIPER_RED))

static func _pickup_bed(canvas: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	# The bed rail, its liner showing over the side, the tailgate seam and
	# handle, the cab's back pillar and a toolbox across the bed.
	canvas.draw_rect(P.rc(p, s, -47.2, -33.2, 35.8, 1.8), col.lightened(0.3), true)
	canvas.draw_rect(P.rc(p, s, -47.2, -33.6, 35.8, 0.5), Color("1a1d21"), true)
	canvas.draw_rect(P.rc(p, s, -47.2, -31.4, 35.8, 0.6), col.darkened(0.4), true)
	canvas.draw_line(P.pt(p, s, -43.0, -31.0), P.pt(p, s, -43.0, -15.0), col.darkened(0.5), 0.5)
	canvas.draw_rect(P.rc(p, s, -45.2, -27.4, 1.2, 2.4), P.CHROME, true)
	P.shaded(canvas, P.pts(p, s, [[-15.5, -37.0], [-11.6, -37.0], [-11.6, -32.6], [-15.5, -32.6]]), Color("b4bbc0"), Color("5d6469"), -37.0, -32.6)
	canvas.draw_line(P.pt(p, s, -15.3, -35.0), P.pt(p, s, -11.8, -35.0), Color("4a5056"), 0.4)
	canvas.draw_rect(P.rc(p, s, -11.4, -47.8, 2.4, 12.6), GLOSS_BLACK, true)
	# Bed stake pockets.
	for x in [-44.0, -30.0, -16.0]:
		canvas.draw_rect(P.rc(p, s, float(x), -33.0, 1.4, 0.8), Color("1a1d21"), true)

static func _roof_rails(canvas: CanvasItem, p: Vector2, s: float, x0: float, x1: float, y: float) -> void:
	canvas.draw_rect(P.rc(p, s, x0, y - 2.6, x1 - x0, 1.6), Color("23272b"), true)
	canvas.draw_rect(P.rc(p, s, x0, y - 2.6, x1 - x0, 0.5), Color("a3abb1"), true)
	for x in [x0 + 1.5, (x0 + x1) * 0.5, x1 - 3.5]:
		canvas.draw_rect(P.rc(p, s, float(x), y - 1.4, 2.0, 1.6), Color("23272b"), true)

static func _sports_details(canvas: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	# Rear wing on two posts, the side intake, bonnet vents, quad exhausts,
	# the splitter and diffuser.
	for x in [-40.0, -34.0]:
		canvas.draw_rect(P.rc(p, s, float(x), -31.4, 1.2, 4.6), GLOSS_BLACK, true)
	P.shaded(canvas, P.pts(p, s, [[-45.6, -34.0], [-31, -33.4], [-30.6, -31.2], [-45.4, -31.8]]), col.lightened(0.3), col.darkened(0.35), -34.0, -31.2)
	canvas.draw_rect(P.rc(p, s, -45.6, -34.3, 15.0, 0.5), col.lightened(0.6), true)
	canvas.draw_rect(P.rc(p, s, -46.0, -34.4, 1.2, 3.4), GLOSS_BLACK, true)
	fill(canvas, P.pts(p, s, [[-21.0, -25.2], [-12.6, -26.4], [-12.6, -18.6], [-17.6, -18.6]]), PackedColorArray([Color("101214")]))
	for k in range(4):
		canvas.draw_line(P.pt(p, s, -20.2 + float(k) * 2.0, -24.6), P.pt(p, s, -17.0 + float(k) * 1.2, -19.2), Color("3a3f44"), 0.4)
	for k2 in range(3):
		canvas.draw_line(P.pt(p, s, 17.0 + float(k2) * 2.2, -27.2 + float(k2) * 0.4), P.pt(p, s, 19.0 + float(k2) * 2.2, -27.4 + float(k2) * 0.4), Color("15181a"), 0.6)
	for y in [-14.6, -12.4]:
		canvas.draw_rect(P.rc(p, s, -46.6, float(y), 3.2, 1.6), P.CHROME, true)
		canvas.draw_rect(P.rc(p, s, -46.6, float(y) + 0.4, 0.8, 0.8), Color("15181a"), true)
	canvas.draw_rect(P.rc(p, s, 35.0, -11.8, 10.6, 1.2), Color("15181a"), true)
	canvas.draw_rect(P.rc(p, s, -44.0, -12.0, 9.0, 1.4), Color("15181a"), true)

# ---------------------------------------------------------------------------
# End view (front for facing down, back for facing up)
# ---------------------------------------------------------------------------

static func end(canvas: CanvasItem, p: Vector2, model: String, col: Color, front: bool, who: Dictionary = {}) -> void:
	var e: Dictionary = ENDS[model]
	var hw := float(e["hw"])
	var by := float(e["body_y"])
	var cy := float(e["cab_y"])
	var rw := float(e["roof_hw"])
	var ride := float(e["ride"])
	var bottom := -ride + 1.0
	P.ground_shadow(canvas, p + Vector2(0.0, -0.5), hw + 4.0, 4.0)
	# Tyres under the body: tread blocks and a lit sidewall edge.
	var tw := 9.0 if model in ["pickup", "suv", "sports", "hyper", "van"] else (12.0 if model in ["heavy", "boxtruck"] else 8.0)
	for sx: float in [-1.0, 1.0]:
		var x0 := sx * (hw - 4.5) - tw * 0.5
		var tr := Rect2(p + Vector2(x0, -ride - 1.0), Vector2(tw, ride + 1.0))
		_rounded(canvas, tr, 1.6, P.TYRE)
		var xx := tr.position.x + 1.2
		while xx < tr.end.x - 1.0:
			canvas.draw_rect(Rect2(Vector2(xx, tr.position.y + 1.0), Vector2(0.8, tr.size.y - 2.0)), Color("25292e"), true)
			xx += 2.0
		var lit_x := tr.end.x - 0.8 if sx > 0.0 else tr.position.x
		canvas.draw_rect(Rect2(Vector2(lit_x, tr.position.y + 1.5), Vector2(0.8, tr.size.y - 3.0)), Color("3b4046"), true)
	# v0.225 The van and the box truck from behind are all load doors.
	if not front and model in ["van", "boxtruck"]:
		_load_doors(canvas, p, model, col, hw, float(e["cab_y"]), bottom)
		return
	if front and model == "boxtruck":
		_box_behind_cab(canvas, p, col, hw)
	# The lower body: shoulders rounding into the flanks.
	var lower := _shape("lower|" + model, p, 1.0, [[-hw + 1.5, bottom, 1], [-hw - 0.4, bottom - 4.0], [-hw - 0.6, by + 7.0], [-hw + 0.6, by + 1.6], [-hw + 4.0, by],
		[hw - 4.0, by], [hw - 0.6, by + 1.6], [hw + 0.6, by + 7.0], [hw + 0.4, bottom - 4.0], [hw - 1.5, bottom, 1]], 2)
	var mid := by + (bottom - by) * 0.5
	paint(canvas, lower, [[by, col.lightened(0.42)], [by + 2.8, col.lightened(0.14)], [by + 3.4, col.darkened(0.06)], [mid - 0.5, col.darkened(0.02)],
		[mid + 0.5, col.lightened(0.06)], [bottom - 3.0, col.darkened(0.3)], [bottom, col.darkened(0.5)]], p.y, _key(p, "lower|" + model))
	# Flank highlights where the body turns away.
	for sx2: float in [-1.0, 1.0]:
		canvas.draw_rect(Rect2(p + Vector2(sx2 * (hw - 2.6) - 0.5, by + 4.0), Vector2(1.0, bottom - by - 7.0)), Color(1, 1, 1, 0.10), true)
		# The wheel wells over the tyres.
		canvas.draw_rect(Rect2(p + Vector2(sx2 * (hw - 4.5) - tw * 0.5 - 0.5, bottom - 2.0), Vector2(tw + 1.0, 2.0)), Color(0, 0, 0, 0.45), true)
	# The greenhouse: pillars and roof in the body colour round the glass.
	var cab_base := hw - 4.0
	var cabin := _shape("cabin|" + model, p, 1.0, [[-cab_base, by + 0.6, 1], [-rw - 1.2, cy + 2.6], [-rw + 2.0, cy], [rw - 2.0, cy], [rw + 1.2, cy + 2.6], [cab_base, by + 0.6, 1]], 2)
	paint(canvas, cabin, [[cy, col.lightened(0.45)], [cy + 2.0, col.lightened(0.2)], [by, col.darkened(0.12)]], p.y, _key(p, "cabin|" + model))
	canvas.draw_line(p + Vector2(-rw + 1.5, cy + 0.4), p + Vector2(rw - 1.5, cy + 0.4), col.lightened(0.6), 0.6)
	var gl_top := cy + 2.4
	var gl_bot := by - 1.2
	var f := (gl_bot - cy) / maxf(1.0, by - cy)
	var half_bot := rw + (cab_base - rw) * f - 3.2
	var half_top := rw - 2.0
	var glass := PackedVector2Array([p + Vector2(-half_top, gl_top), p + Vector2(half_top, gl_top), p + Vector2(half_bot, gl_bot), p + Vector2(-half_bot, gl_bot)])
	if model in ["pickup", "heavy"] and not front:
		# The cab's small back window over the tailgate.
		glass = PackedVector2Array([p + Vector2(-half_top + 4.0, gl_top + 2.0), p + Vector2(half_top - 4.0, gl_top + 2.0), p + Vector2(half_top - 3.0, gl_top + 9.5), p + Vector2(-half_top + 3.0, gl_top + 9.5)])
		gl_bot = gl_top + 9.5
	_interior(canvas, glass)
	# Driver on the car's left: the viewer's right from the front, left from behind.
	var dside := 1.0 if front else -1.0
	var hx := p.x + dside * rw * 0.46
	var px := p.x - dside * rw * 0.46
	# The passenger seat's headrest, the driver's seat.
	_rounded(canvas, Rect2(Vector2(px - 3.0, gl_bot - 9.0), Vector2(6.0, 4.4)), 1.4, SEAT_HI)
	canvas.draw_rect(Rect2(Vector2(px - 4.0, gl_bot - 4.8), Vector2(8.0, 4.8)), SEAT, true)
	canvas.draw_rect(Rect2(Vector2(hx - 5.0, gl_bot - 6.0), Vector2(10.0, 6.0)), SEAT, true)
	occupant(canvas, glass, hx, minf(gl_bot - 5.4, (gl_top + gl_bot) * 0.5 + 1.0), "down" if front else "up", who)
	if front:
		# The dashboard, the steering wheel and the mirror on the screen.
		canvas.draw_rect(Rect2(Vector2(p.x - half_bot + 1.0, gl_bot - 1.6), Vector2(half_bot * 2.0 - 2.0, 1.6)), Color("15191d"), true)
		canvas.draw_rect(Rect2(Vector2(p.x - half_bot + 1.0, gl_bot - 1.6), Vector2(half_bot * 2.0 - 2.0, 0.4)), Color("2e353c"), true)
		var sw := PackedVector2Array()
		for i in range(17):
			var a := TAU * float(i) / 16.0
			sw.append(Vector2(hx, gl_bot - 2.4) + Vector2(cos(a) * 4.0, sin(a) * 1.8))
		canvas.draw_polyline(sw, Color("0a0c0e"), 1.0)
		canvas.draw_rect(Rect2(Vector2(p.x - 3.0, gl_top + 0.4), Vector2(6.0, 1.6)), Color("15191d"), true)
		canvas.draw_rect(Rect2(Vector2(p.x - 0.4, gl_top - 0.2), Vector2(0.8, 0.8)), Color("15191d"), true)
	_glass_over(canvas, glass, 0.9)
	if front:
		# Wipers parked at the foot of the screen.
		canvas.draw_line(p + Vector2(-half_bot + 2.0, gl_bot - 0.6), p + Vector2(-2.0, gl_bot - 1.6), RUBBER, 0.6)
		canvas.draw_line(p + Vector2(1.0, gl_bot - 0.6), p + Vector2(half_bot - 4.0, gl_bot - 1.8), RUBBER, 0.6)
	elif model in ["hatch", "suv"]:
		canvas.draw_line(p + Vector2(0.0, gl_bot - 0.6), p + Vector2(-half_bot * 0.6, gl_bot - 5.0), RUBBER, 0.7)
	if not front and model not in ["pickup", "heavy"]:
		# The high-level brake lamp over the back glass.
		canvas.draw_rect(Rect2(p + Vector2(-4.0, gl_top - 1.2), Vector2(8.0, 0.9)), Color("d8322a"), true)
	if model == "suv":
		for sx3: float in [-1.0, 1.0]:
			canvas.draw_rect(Rect2(p + Vector2(sx3 * (rw - 3.0) - 1.0, cy - 2.6), Vector2(2.0, 2.6)), Color("23272b"), true)
		canvas.draw_rect(Rect2(p + Vector2(-rw + 2.0, cy - 3.0), Vector2(rw * 2.0 - 4.0, 1.2)), Color("23272b"), true)
		canvas.draw_rect(Rect2(p + Vector2(-rw + 2.0, cy - 3.0), Vector2(rw * 2.0 - 4.0, 0.4)), Color("a3abb1"), true)
	# Mirrors: black base, body-coloured cap, a repeater.
	for sx4: float in [-1.0, 1.0]:
		var mxx := sx4 * cab_base
		fill(canvas, PackedVector2Array([p + Vector2(mxx, by - 3.0), p + Vector2(mxx + sx4 * 2.0, by - 3.0), p + Vector2(mxx + sx4 * 2.0, by), p + Vector2(mxx, by)]), PackedColorArray([GLOSS_BLACK]))
		P.shaded(canvas, PackedVector2Array([p + Vector2(mxx + sx4 * 1.2, by - 5.2), p + Vector2(mxx + sx4 * 7.4, by - 5.6), p + Vector2(mxx + sx4 * 7.6, by - 1.0), p + Vector2(mxx + sx4 * 1.4, by - 0.6)]), col.lightened(0.3), col.darkened(0.35), by - 5.6, by)
		canvas.draw_rect(Rect2(p + Vector2(mxx + sx4 * 5.2 - 1.0, by - 1.8), Vector2(2.0, 0.6)), P.AMBER, true)
	if front:
		_end_front(canvas, p, model, col, hw, by, bottom)
	else:
		_end_back(canvas, p, model, col, hw, by, bottom)
	# The plate and the bumper's black lower lip.
	_plate(canvas, p + Vector2(0.0, bottom - 5.6))
	var lip := Color("1d2024") if model in ["suv", "pickup", "heavy", "van", "boxtruck"] else GLOSS_BLACK
	fill(canvas, _shape("lip|" + model, p, 1.0, [[-hw + 0.5, bottom - 2.4, 1], [hw - 0.5, bottom - 2.4, 1], [hw - 1.0, bottom + 1.4], [-hw + 1.0, bottom + 1.4]], 1), PackedColorArray([lip]))
	canvas.draw_line(p + Vector2(-hw + 1.0, bottom - 2.2), p + Vector2(hw - 1.0, bottom - 2.2), Color("3a4047"), 0.4)

static func _end_front(canvas: CanvasItem, p: Vector2, model: String, col: Color, hw: float, by: float, bottom: float) -> void:
	var ly := by + 4.2
	var low := bottom - 6.0
	match model:
		"ev":
			# No grille: a light bar across the nose, slim lamps, a low intake
			# and the sensor panel.
			_rounded(canvas, Rect2(p + Vector2(-hw + 4.0, ly - 0.6), Vector2(hw * 2.0 - 8.0, 2.2)), 0.8, GLOSS_BLACK)
			canvas.draw_rect(Rect2(p + Vector2(-hw + 4.6, ly - 0.2), Vector2(hw * 2.0 - 9.2, 1.2)), Color("fffbe8"), true)
			canvas.draw_rect(Rect2(p + Vector2(-hw + 4.6, ly - 0.2), Vector2(hw * 2.0 - 9.2, 0.4)), Color.WHITE, true)
			for sx: float in [-1.0, 1.0]:
				_lamp_end(canvas, Rect2(p + Vector2(sx * (hw - 9.0) - 4.5, ly + 2.0), Vector2(9.0, 2.6)), sx)
			_rounded(canvas, Rect2(p + Vector2(-12.0, low - 1.0), Vector2(24.0, 3.4)), 1.2, GLOSS_BLACK)
			canvas.draw_rect(Rect2(p + Vector2(-3.0, low - 0.4), Vector2(6.0, 2.0)), Color("2a3138"), true)
			canvas.draw_circle(p + Vector2(0.0, ly + 4.0), 1.4, P.CHROME)
		"sports", "hyper":
			# Slim swept lamps, the big intakes either side, a splitter.
			for sx2: float in [-1.0, 1.0]:
				_lamp_end(canvas, Rect2(p + Vector2(sx2 * (hw - 9.5) - 5.5, by + 2.2), Vector2(11.0, 2.4)), sx2)
				fill(canvas, PackedVector2Array([p + Vector2(sx2 * 8.0, low - 2.0), p + Vector2(sx2 * (hw - 3.5), low - 4.0), p + Vector2(sx2 * (hw - 3.5), low + 2.0), p + Vector2(sx2 * 8.0, low + 2.0)]), PackedColorArray([Color("101214")]))
				for k in range(3):
					canvas.draw_line(p + Vector2(sx2 * (10.0 + float(k) * 6.0), low - 2.5), p + Vector2(sx2 * (10.0 + float(k) * 6.0), low + 1.8), Color("2b3036"), 0.5)
			_rounded(canvas, Rect2(p + Vector2(-8.0, low - 2.4), Vector2(16.0, 4.2)), 1.0, Color("101214"))
			canvas.draw_circle(p + Vector2(0.0, by + 4.6), 1.6, Color("ffcf3a"))
			canvas.draw_rect(Rect2(p + Vector2(-hw + 2.0, bottom + 0.4), Vector2(hw * 2.0 - 4.0, 1.0)), Color("101214"), true)
		"pickup", "suv", "heavy", "van", "boxtruck":
			# A big grille with bars, square lamp clusters, fog lamps, a
			# skid plate under it.
			var gw := 15.0 if model == "pickup" else (18.0 if model in ["heavy", "boxtruck"] else (12.0 if model == "van" else 13.0))
			var g := Rect2(p + Vector2(-gw, by + 2.6), Vector2(gw * 2.0, low - by - 4.0))
			_rounded(canvas, g.grow(0.8), 1.2, P.CHROME if model in ["pickup", "heavy"] else Color("2c3136"))
			canvas.draw_rect(g, Color("15181b"), true)
			var yy := g.position.y + 1.0
			while yy < g.end.y - 0.5:
				canvas.draw_rect(Rect2(Vector2(g.position.x + 0.6, yy), Vector2(g.size.x - 1.2, 0.9)), Color("8a9096") if model in ["pickup", "heavy"] else Color("4a5056"), true)
				yy += 2.2
			canvas.draw_rect(Rect2(g.get_center() - Vector2(3.0, 1.4), Vector2(6.0, 2.8)), P.CHROME, true)
			canvas.draw_rect(Rect2(g.get_center() - Vector2(2.2, 0.8), Vector2(4.4, 1.6)), Color("2a5d8f") if model == "pickup" else Color("15181b"), true)
			for sx3: float in [-1.0, 1.0]:
				_lamp_end(canvas, Rect2(p + Vector2(sx3 * (gw + 8.4) - 5.0, by + 2.6), Vector2(10.0, 5.4)), sx3)
				canvas.draw_circle(p + Vector2(sx3 * (hw - 7.0), low + 0.6), 1.6, Color("fffbe8"))
				canvas.draw_arc(p + Vector2(sx3 * (hw - 7.0), low + 0.6), 2.0, 0.0, TAU, 12, GLOSS_BLACK, 0.6)
			canvas.draw_rect(Rect2(p + Vector2(-10.0, bottom - 0.6), Vector2(20.0, 1.6)), Color("8a9096"), true)
		"car", "grand":
			# The sedan: a chrome-framed grille with slats and a badge, swept
			# lamp clusters, fog lamps in the bumper.
			var g2 := Rect2(p + Vector2(-12.0, by + 4.0), Vector2(24.0, 7.0))
			_rounded(canvas, g2.grow(0.8), 1.6, P.CHROME)
			_rounded(canvas, g2, 1.2, Color("15181b"))
			for k2 in range(4):
				canvas.draw_rect(Rect2(g2.position + Vector2(1.0, 1.0 + float(k2) * 1.6), Vector2(g2.size.x - 2.0, 0.7)), Color("6a7178"), true)
			canvas.draw_circle(g2.get_center(), 1.6, P.CHROME)
			canvas.draw_circle(g2.get_center(), 1.0, Color("2a5d8f"))
			for sx4: float in [-1.0, 1.0]:
				_lamp_end(canvas, Rect2(p + Vector2(sx4 * 21.5 - 5.0, by + 3.0), Vector2(10.0, 4.4)), sx4)
				canvas.draw_circle(p + Vector2(sx4 * 21.0, low + 0.4), 1.4, Color("fffbe8"))
			_rounded(canvas, Rect2(p + Vector2(-10.0, low - 1.0), Vector2(20.0, 2.6)), 1.0, GLOSS_BLACK)
		_:
			# The hatchback: a small grille and round-cornered lamps.
			var g3 := Rect2(p + Vector2(-9.0, by + 4.0), Vector2(18.0, 5.6))
			_rounded(canvas, g3, 1.4, Color("15181b"))
			for k3 in range(3):
				canvas.draw_rect(Rect2(g3.position + Vector2(1.0, 1.0 + float(k3) * 1.6), Vector2(16.0, 0.7)), Color("5d6469"), true)
			canvas.draw_circle(g3.get_center(), 1.4, P.CHROME)
			for sx5: float in [-1.0, 1.0]:
				_lamp_end(canvas, Rect2(p + Vector2(sx5 * 19.0 - 4.5, by + 2.6), Vector2(9.0, 4.6)), sx5)
			_rounded(canvas, Rect2(p + Vector2(-12.0, low - 1.0), Vector2(24.0, 3.0)), 1.0, GLOSS_BLACK)
			for k4 in range(6):
				canvas.draw_rect(Rect2(p + Vector2(-11.0 + float(k4) * 4.0, low - 0.2), Vector2(2.0, 1.4)), Color("2a3036"), true)

## A headlamp seen from the front: housing, lens, projector on the outer side,
## a light strip under it.
static func _lamp_end(canvas: CanvasItem, r: Rect2, sx: float) -> void:
	_rounded(canvas, r.grow(0.6), 1.0, GLOSS_BLACK)
	P.shaded(canvas, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), Color("fffbe8"), Color("bdb79a"), r.position.y, r.end.y)
	var c := Vector2(r.end.x - r.size.y * 0.6 if sx > 0.0 else r.position.x + r.size.y * 0.6, r.get_center().y)
	canvas.draw_circle(c, r.size.y * 0.32, Color.WHITE)
	canvas.draw_circle(c, r.size.y * 0.15, Color("d8f0ff"))
	canvas.draw_rect(Rect2(Vector2(r.position.x, r.end.y - 0.5), Vector2(r.size.x, 0.5)), Color.WHITE, true)

static func _end_back(canvas: CanvasItem, p: Vector2, model: String, col: Color, hw: float, by: float, bottom: float) -> void:
	var low := bottom - 6.0
	match model:
		"ev":
			# A light bar across the tail, the reflectors, a diffuser.
			_rounded(canvas, Rect2(p + Vector2(-hw + 3.0, by + 2.0), Vector2(hw * 2.0 - 6.0, 2.6)), 0.8, GLOSS_BLACK)
			canvas.draw_rect(Rect2(p + Vector2(-hw + 3.6, by + 2.4), Vector2(hw * 2.0 - 7.2, 1.8)), Color("e0362c"), true)
			canvas.draw_rect(Rect2(p + Vector2(-hw + 3.6, by + 2.4), Vector2(hw * 2.0 - 7.2, 0.5)), Color("ffb0a8"), true)
			_rounded(canvas, Rect2(p + Vector2(-14.0, low + 0.4), Vector2(28.0, 3.0)), 1.0, GLOSS_BLACK)
		"sports", "hyper":
			# The wing across the back, slim lamps, quad exhausts, diffuser.
			canvas.draw_rect(Rect2(p + Vector2(-hw + 1.5, by - 5.4), Vector2(hw * 2.0 - 3.0, 2.6)), col.darkened(0.1), true)
			canvas.draw_rect(Rect2(p + Vector2(-hw + 1.5, by - 5.4), Vector2(hw * 2.0 - 3.0, 0.6)), col.lightened(0.5), true)
			for sx: float in [-1.0, 1.0]:
				canvas.draw_rect(Rect2(p + Vector2(sx * 12.0 - 0.6, by - 3.0), Vector2(1.2, 3.2)), GLOSS_BLACK, true)
				tail_lamp(canvas, Rect2(p + Vector2(sx * (hw - 9.5) - 5.5, by + 2.2), Vector2(11.0, 2.6)))
				for k in range(2):
					var ec := p + Vector2(sx * (8.0 + float(k) * 4.4), low + 4.2)
					canvas.draw_circle(ec, 1.7, P.CHROME)
					canvas.draw_circle(ec, 1.0, Color("101214"))
			fill(canvas, PackedVector2Array([p + Vector2(-hw + 6.0, low + 1.0), p + Vector2(hw - 6.0, low + 1.0), p + Vector2(hw - 9.0, bottom + 1.0), p + Vector2(-hw + 9.0, bottom + 1.0)]), PackedColorArray([Color("101214")]))
			for k2 in range(5):
				canvas.draw_line(p + Vector2(-8.0 + float(k2) * 4.0, low + 1.2), p + Vector2(-8.0 + float(k2) * 4.0, bottom + 0.8), Color("2b3036"), 0.5)
		"pickup", "heavy":
			# Tailgate with its handle and lettering, lamps up the corners.
			canvas.draw_line(p + Vector2(-hw + 3.0, by + 1.2), p + Vector2(hw - 3.0, by + 1.2), col.lightened(0.35), 0.8)
			canvas.draw_line(p + Vector2(-hw + 3.0, low + 1.0), p + Vector2(hw - 3.0, low + 1.0), col.darkened(0.45), 0.5)
			_rounded(canvas, Rect2(p + Vector2(-4.0, by + 3.6), Vector2(8.0, 2.4)), 0.8, GLOSS_BLACK)
			canvas.draw_rect(Rect2(p + Vector2(-3.4, by + 4.0), Vector2(6.8, 0.6)), P.CHROME, true)
			for k3 in range(6):
				canvas.draw_rect(Rect2(p + Vector2(-9.0 + float(k3) * 3.2, by + 8.0), Vector2(2.2, 2.6)), col.darkened(0.3), true)
			for sx2: float in [-1.0, 1.0]:
				tail_lamp(canvas, Rect2(p + Vector2(sx2 * (hw - 3.0) - 2.2, by + 1.0), Vector2(4.4, 10.0)))
			canvas.draw_rect(Rect2(p + Vector2(-hw + 1.0, bottom - 2.0), Vector2(hw * 2.0 - 2.0, 2.0)), P.CHROME, true)
		"suv":
			# Tall lamps, the spare wheel on the tailgate in its cover.
			for sx3: float in [-1.0, 1.0]:
				tail_lamp(canvas, Rect2(p + Vector2(sx3 * (hw - 3.0) - 2.6, by - 8.0), Vector2(5.2, 12.0)))
			var c := p + Vector2(0.0, by + (bottom - by) * 0.45)
			canvas.draw_circle(c, 8.4, P.TYRE)
			canvas.draw_circle(c, 7.0, Color("23272b"))
			canvas.draw_circle(c, 5.6, col.darkened(0.15))
			canvas.draw_arc(c, 5.6, PI * 1.1, PI * 1.9, 12, col.lightened(0.3), 0.6)
			canvas.draw_circle(c, 1.8, P.CHROME)
		"car", "grand":
			# The sedan: wide lamp clusters joined by a chrome strip, the
			# boot lid's shut line, twin exhausts.
			for sx4: float in [-1.0, 1.0]:
				tail_lamp(canvas, Rect2(p + Vector2(sx4 * 23.0 - 5.0, by + 3.0), Vector2(10.0, 5.0)))
				canvas.draw_rect(Rect2(p + Vector2(sx4 * 22.0 - 1.4, by + 9.0), Vector2(2.8, 1.2)), Color("f2f2ee"), true)
			canvas.draw_rect(Rect2(p + Vector2(-17.5, by + 4.6), Vector2(35.0, 1.0)), P.CHROME, true)
			canvas.draw_line(p + Vector2(-20.0, by + 1.0), p + Vector2(20.0, by + 1.0), col.darkened(0.45), 0.5)
			canvas.draw_circle(p + Vector2(0.0, by + 7.6), 1.2, P.CHROME)
			for sx5: float in [-1.0, 1.0]:
				canvas.draw_rect(Rect2(p + Vector2(sx5 * 18.0 - 1.6, bottom - 0.4), Vector2(3.2, 1.6)), Color("8a9096"), true)
		_:
			# The hatchback: tall lamps, the hatch handle, a rear wiper.
			for sx6: float in [-1.0, 1.0]:
				tail_lamp(canvas, Rect2(p + Vector2(sx6 * (hw - 4.0) - 2.6, by - 6.0), Vector2(5.2, 9.0)))
			_rounded(canvas, Rect2(p + Vector2(-3.0, by + 3.0), Vector2(6.0, 1.8)), 0.6, P.CHROME)
	# Reflectors low on the bumper.
	if model not in ["sports", "hyper", "pickup", "heavy"]:
		for sx7: float in [-1.0, 1.0]:
			canvas.draw_rect(Rect2(p + Vector2(sx7 * (hw - 6.0) - 1.5, low + 1.0), Vector2(3.0, 1.0)), Color("a8201b"), true)

# ---------------------------------------------------------------------------
# v0.225 Work trucks and luxury cars
# ---------------------------------------------------------------------------

static func _heavy_bed(canvas: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	# A long bed with a rail cap, its liner, stake pockets and a headache
	# rack behind the cab; the dually's flared rear fenders.
	canvas.draw_rect(P.rc(p, s, -57.2, -36.8, 37.6, 2.0), col.lightened(0.3), true)
	canvas.draw_rect(P.rc(p, s, -57.2, -37.2, 37.6, 0.5), Color("1a1d21"), true)
	canvas.draw_rect(P.rc(p, s, -57.2, -34.8, 37.6, 0.6), col.darkened(0.4), true)
	canvas.draw_line(P.pt(p, s, -53.0, -34.4), P.pt(p, s, -53.0, -16.0), col.darkened(0.5), 0.5)
	canvas.draw_rect(P.rc(p, s, -55.2, -30.4, 1.2, 2.4), P.CHROME, true)
	for x in [-54.0, -40.0, -26.0]:
		canvas.draw_rect(P.rc(p, s, float(x), -36.6, 1.4, 0.8), Color("1a1d21"), true)
	# Headache rack.
	canvas.draw_rect(P.rc(p, s, -22.6, -54.0, 2.4, 19.0), Color("2b2f34"), true)
	for y in [-52.0, -47.0, -42.0]:
		canvas.draw_rect(P.rc(p, s, -24.0, float(y), 4.0, 0.8), Color("8a9096"), true)
	# Dually fender flare over the rear wheels.
	fill(canvas, _shape("dually|%d" % int(s), p, s, [[-50, -14, 1], [-49, -24], [-44, -29.4], [-28, -29.4], [-23, -24], [-22, -14, 1]], 2), PackedColorArray([col.darkened(0.08)]))
	canvas.draw_line(P.pt(p, s, -49.0, -24.4), P.pt(p, s, -23.0, -24.4), col.lightened(0.3), 0.5)
	for k in range(2):
		canvas.draw_rect(P.rc(p, s, -38.0 + float(k) * 3.0, -27.6, 1.4, 1.0), P.AMBER, true)

static func _box_body(canvas: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	# The box: top and bottom rails, ribs, a wide painted band for the
	# company colours, the roll-up door's edge, marker lamps.
	var rail := Color("c3c9ce")
	canvas.draw_rect(P.rc(p, s, -70.4, -84.0, 78.4, 2.2), rail, true)
	canvas.draw_rect(P.rc(p, s, -70.4, -84.0, 78.4, 0.6), Color.WHITE, true)
	canvas.draw_rect(P.rc(p, s, -70.4, -20.0, 78.4, 3.0), rail.darkened(0.2), true)
	for k in range(1, 9):
		var x := -70.0 + float(k) * 8.6
		canvas.draw_line(P.pt(p, s, x, -81.8), P.pt(p, s, x, -20.2), col.darkened(0.12), 0.5)
		canvas.draw_line(P.pt(p, s, x + 0.5, -81.8), P.pt(p, s, x + 0.5, -20.2), col.lightened(0.12), 0.3)
	# The livery band and the badge panel.
	canvas.draw_rect(P.rc(p, s, -66.0, -58.0, 70.0, 10.0), Color("ff7a1a"), true)
	canvas.draw_rect(P.rc(p, s, -66.0, -58.0, 70.0, 1.0), Color("ffb070"), true)
	canvas.draw_rect(P.rc(p, s, -66.0, -46.6, 70.0, 2.0), Color("1f2a36"), true)
	_rounded(canvas, P.rc(p, s, -40.0, -76.0, 22.0, 14.0), 2.0, Color("1f2a36"))
	canvas.draw_rect(P.rc(p, s, -37.0, -73.0, 16.0, 2.4), Color("ff7a1a"), true)
	canvas.draw_rect(P.rc(p, s, -37.0, -69.4, 10.0, 1.6), Color("dfe5ea"), true)
	canvas.draw_rect(P.rc(p, s, -37.0, -66.6, 13.0, 1.6), Color("dfe5ea"), true)
	canvas.draw_rect(P.rc(p, s, -70.2, -80.0, 1.6, 58.0), rail.darkened(0.3), true)
	for x2 in [-66.0, -30.0, 4.0]:
		canvas.draw_rect(P.rc(p, s, float(x2), -83.0, 2.0, 1.2), P.AMBER, true)
	# The cab's back wall and the gap to the box.
	canvas.draw_rect(P.rc(p, s, 8.0, -62.0, 2.0, 46.0), Color("1d2024"), true)

static func _van_body(canvas: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	# The sliding door's rail and a livery stripe along the load bay.
	canvas.draw_rect(P.rc(p, s, -34.0, -43.4, 34.0, 1.0), Color("2b2f34"), true)
	canvas.draw_rect(P.rc(p, s, -45.0, -36.0, 76.0, 5.0), Color("ff7a1a"), true)
	canvas.draw_rect(P.rc(p, s, -45.0, -36.0, 76.0, 0.8), Color("ffb070"), true)
	canvas.draw_rect(P.rc(p, s, -45.0, -30.2, 76.0, 1.4), Color("1f2a36"), true)
	# A small badge on the load bay.
	_rounded(canvas, P.rc(p, s, -28.0, -56.0, 16.0, 9.0), 1.6, Color("1f2a36"))
	canvas.draw_rect(P.rc(p, s, -25.6, -53.6, 11.0, 1.8), Color("ff7a1a"), true)
	canvas.draw_rect(P.rc(p, s, -25.6, -50.6, 7.0, 1.2), Color("dfe5ea"), true)

static func _hyper_details(canvas: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	# Swan-neck rear wing, the roof scoop, a big side intake, the active
	# front flap, a centre-exit exhaust and a deep diffuser.
	canvas.draw_line(P.pt(p, s, -40.0, -33.6), P.pt(p, s, -37.0, -26.0), GLOSS_BLACK, 1.2)
	canvas.draw_line(P.pt(p, s, -33.0, -33.6), P.pt(p, s, -31.0, -27.0), GLOSS_BLACK, 1.2)
	P.shaded(canvas, P.pts(p, s, [[-48.0, -36.4], [-29.0, -35.6], [-28.6, -33.0], [-47.6, -33.6]]), CARBON_HI, GLOSS_BLACK, -36.4, -33.0)
	canvas.draw_rect(P.rc(p, s, -48.4, -36.8, 2.0, 4.4), GLOSS_BLACK, true)
	P.shaded(canvas, P.pts(p, s, [[-14.0, -37.4], [-4.0, -40.4], [0.0, -40.2], [-2.0, -37.6]]), CARBON_HI, GLOSS_BLACK, -40.4, -37.4)
	fill(canvas, P.pts(p, s, [[-24.0, -24.6], [-10.0, -27.2], [-9.0, -16.0], [-19.0, -15.0]]), PackedColorArray([Color("0d0f11")]))
	for k in range(5):
		canvas.draw_line(P.pt(p, s, -22.5 + float(k) * 2.6, -24.2), P.pt(p, s, -18.0 + float(k) * 1.8, -15.6), Color("2c3137"), 0.4)
	canvas.draw_line(P.pt(p, s, -27.0, -28.4), P.pt(p, s, 22.0, -24.2), col.lightened(0.45), 0.5)
	fill(canvas, P.pts(p, s, [[34.0, -11.6], [47.6, -12.4], [47.0, -10.0], [34.0, -10.0]]), PackedColorArray([CARBON_HI]))
	fill(canvas, P.pts(p, s, [[-46.0, -10.0], [-34.0, -12.0], [-34.0, -10.0]]), PackedColorArray([CARBON_HI]))
	canvas.draw_circle(P.pt(p, s, -46.6, -20.0), 1.8, P.CHROME)
	canvas.draw_circle(P.pt(p, s, -46.6, -20.0), 1.0, Color("101214"))

## The van's twin back doors (each with a small window) or the box truck's
## roll-up door, lift gate and marker lamps.
static func _load_doors(canvas: CanvasItem, p: Vector2, model: String, col: Color, hw: float, top: float, bottom: float) -> void:
	var box := model == "boxtruck"
	var hw2 := hw + (4.0 if box else 0.0)
	var top2 := top - (22.0 if box else 0.0)
	var face := _shape("load|" + model, p, 1.0, [[-hw2, bottom, 1], [-hw2 - 0.4, top2 + 4.0], [-hw2 + 3.0, top2, 1], [hw2 - 3.0, top2, 1], [hw2 + 0.4, top2 + 4.0], [hw2, bottom, 1]], 1)
	paint(canvas, face, [[top2, col.lightened(0.3)], [top2 + 3.0, col.lightened(0.08)], [bottom - 8.0, col.darkened(0.1)], [bottom, col.darkened(0.42)]], p.y, _key(p, "load|" + model))
	if box:
		# Corner posts, the roll-up door's slats, its handle and the lift gate.
		var rail := Color("c3c9ce")
		for sx: float in [-1.0, 1.0]:
			canvas.draw_rect(Rect2(p + Vector2(sx * (hw2 - 2.0) - 2.0, top2 + 1.0), Vector2(4.0, bottom - top2 - 3.0)), rail.darkened(0.25), true)
			tail_lamp(canvas, Rect2(p + Vector2(sx * (hw2 - 2.0) - 1.8, bottom - 22.0), Vector2(3.6, 9.0)))
		var dr := Rect2(p + Vector2(-hw2 + 5.0, top2 + 4.0), Vector2(hw2 * 2.0 - 10.0, bottom - top2 - 14.0))
		canvas.draw_rect(dr, col.darkened(0.06), true)
		var yy := dr.position.y + 3.0
		while yy < dr.end.y:
			canvas.draw_line(Vector2(dr.position.x, yy), Vector2(dr.end.x, yy), col.darkened(0.22), 0.5)
			canvas.draw_line(Vector2(dr.position.x, yy + 0.5), Vector2(dr.end.x, yy + 0.5), col.lightened(0.15), 0.3)
			yy += 3.4
		_rounded(canvas, Rect2(Vector2(p.x - 4.0, dr.end.y - 5.0), Vector2(8.0, 2.4)), 0.8, GLOSS_BLACK)
		canvas.draw_rect(Rect2(p + Vector2(-hw2 + 2.0, bottom - 10.0), Vector2(hw2 * 2.0 - 4.0, 4.0)), Color("6a7177"), true)
		canvas.draw_rect(Rect2(p + Vector2(-hw2 + 2.0, bottom - 10.0), Vector2(hw2 * 2.0 - 4.0, 0.6)), Color("c3c9ce"), true)
		for sx2: float in [-1.0, 0.0, 1.0]:
			canvas.draw_rect(Rect2(p + Vector2(sx2 * (hw2 - 6.0) - 1.4, top2 + 1.0), Vector2(2.8, 1.2)), P.AMBER, true)
		canvas.draw_rect(Rect2(p + Vector2(-hw2 + 4.0, bottom - 3.0), Vector2(hw2 * 2.0 - 8.0, 3.6)), Color("1d2024"), true)
	else:
		# Two doors meeting in the middle, a window each, tall lamps.
		canvas.draw_line(p + Vector2(0.0, top2 + 3.0), p + Vector2(0.0, bottom - 3.0), col.darkened(0.55), 0.7)
		for sx3: float in [-1.0, 1.0]:
			var w := PackedVector2Array([p + Vector2(sx3 * 3.0, top2 + 6.0), p + Vector2(sx3 * (hw2 - 6.0), top2 + 6.0), p + Vector2(sx3 * (hw2 - 6.0), top2 + 17.0), p + Vector2(sx3 * 3.0, top2 + 17.0)])
			_interior(canvas, w)
			_glass_over(canvas, w, 0.9)
			tail_lamp(canvas, Rect2(p + Vector2(sx3 * (hw2 - 2.4) - 2.0, top2 + 18.0), Vector2(4.0, 14.0)))
			canvas.draw_rect(Rect2(p + Vector2(sx3 * 5.0 - 1.5, top2 + 26.0), Vector2(3.0, 1.0)), P.CHROME, true)
		canvas.draw_rect(Rect2(p + Vector2(-hw2 + 3.0, top2 + 22.0), Vector2(hw2 * 2.0 - 6.0, 4.0)), Color("ff7a1a"), true)
		canvas.draw_rect(Rect2(p + Vector2(-4.0, top2 - 1.0), Vector2(8.0, 1.0)), Color("d8322a"), true)
		canvas.draw_rect(Rect2(p + Vector2(-hw2 + 2.0, bottom - 3.0), Vector2(hw2 * 2.0 - 4.0, 3.6)), Color("1d2024"), true)
	_plate(canvas, p + Vector2(0.0, bottom - 6.0))

## The box seen over the cab's roof from the front.
static func _box_behind_cab(canvas: CanvasItem, p: Vector2, col: Color, hw: float) -> void:
	var r := Rect2(p + Vector2(-hw - 4.0, -88.0), Vector2(hw * 2.0 + 8.0, 30.0))
	P.shaded(canvas, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), col.lightened(0.2), col.darkened(0.2), r.position.y, r.end.y)
	canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, 1.6)), Color("c3c9ce"), true)
	for sx: float in [-1.0, 0.0, 1.0]:
		canvas.draw_rect(Rect2(p + Vector2(sx * (hw - 2.0) - 1.4, -87.4), Vector2(2.8, 1.2)), P.AMBER, true)
	canvas.draw_rect(Rect2(p + Vector2(-hw + 2.0, -70.0), Vector2(hw * 2.0 - 4.0, 5.0)), Color("ff7a1a"), true)
