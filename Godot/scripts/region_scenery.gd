extends RefCounted

# v0.194 set dressing for the outer region maps, with the same art and finish
# as HQ City: the authored facility sprite sheet (facility_buildings_sheet.svg),
# CampusScenery trees, shrubs, rocks and street lamps, and HQ-style grass,
# sidewalks, asphalt, lane paint and crosswalks.
#
# Flat ground (grass, roads, pavements, lots, water) is baked once per region
# into one texture at half resolution (every ground detail sits on a 2 px grid,
# like CampusScenery's PIXEL), so a region costs one texture draw per frame.
# Everything that stands up is drawn per frame, depth-sorted with the player.

const FacilitySheet = preload("res://scripts/facility_building_sheet.gd")
const BuildingParts = preload("res://scripts/building_parts.gd")
const Scenery = preload("res://scripts/campus_scenery.gd")
const OilPumpjack = preload("res://scripts/oil_pumpjack.gd")
const Ground = preload("res://scripts/region_ground.gd")
const FACILITY_TEX: Texture2D = preload("res://art/buildings/facility_buildings_sheet.svg")

const BAKE_SCALE := 2.0
const TILE := 48.0
const ROAD_W := 64.0
const WALK_W := 14.0

const ASPHALT := Color("43484b")
const ASPHALT_LIGHT := Color("4f5458")
const ASPHALT_DARK := Color("3a3e41")
const SIDEWALK := Color("aaaca4")
const SIDEWALK_JOINT := Color("95978f")
const SIDEWALK_LIGHT := Color("bcbeb6")
const CURB := Color("767972")
const LANE := Color("e2b43c")
const PAINT := Color("e4e7e2")
const PAVER := Color("bdb7a8")
const PAVER_JOINT := Color("a39d8f")
const PAVER_LIGHT := Color("cbc6b8")
const WATER := Color("2f6f8f")
const WATER_DEEP := Color("285f7c")
const WATER_EDGE := Color("6b7a5c")
## Height of the quay wall seen above the water.
const QUAY_FACE := 12.0

const CAR_COLORS: Array = [Color("c8ccd0"), Color("2b2f33"), Color("8c1f28"), Color("2a4e7a"), Color("e6e6e2"), Color("5d6a72"), Color("b9893a"), Color("3d5d45")]

static var _scenery_cache: Dictionary = {}
static var _lamp_texture: Texture2D

# ---------------------------------------------------------------------------
# Baking the flat ground
# ---------------------------------------------------------------------------

## Bake grass, water, pavements and roads for one region. Returns
## {"texture": Texture2D, "rect": Rect2 (world rect the texture covers)}.
static func bake_ground(layout: Dictionary, map_size: Vector2, top_pad: float) -> Dictionary:
	var world_rect := Rect2(Vector2(0.0, -top_pad), Vector2(map_size.x, map_size.y + top_pad))
	var size := Vector2i(int(ceilf(world_rect.size.x / BAKE_SCALE)), int(ceilf(world_rect.size.y / BAKE_SCALE)))
	var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var ctx := {"img": img, "origin": world_rect.position}
	_bake_grass(ctx, layout, world_rect)
	# A city (Neon Bay): paving slabs over everything, then its parks' lawns.
	for cg in layout.get("city_ground", []):
		_bake_city_paving(ctx, cg)
	for pk in layout.get("parks", []):
		_bake_park(ctx, layout, pk)
	for fd in layout.get("fields", []):
		_bake_field(ctx, fd["rect"], String(fd.get("kind", "wheat")))
	_bake_ice(ctx, layout.get("ice", []))
	_bake_water(ctx, layout.get("water", []), layout.get("water_deep", null))
	for tr in layout.get("trails", []):
		_bake_trail(ctx, tr["rect"], String(tr.get("kind", "dirt")))
	for p in layout.get("plazas", []):
		_bake_plaza(ctx, p)
	for pv in layout.get("pavement", []):
		_bake_pavement(ctx, pv["rect"], String(pv.get("kind", "concrete")))
	for q in layout.get("quay", []):
		_bake_quay(ctx, q, layout)
	for rl in layout.get("rails", []):
		_bake_rails(ctx, rl)
	var roads: Array = layout.get("roads", [])
	var rural := bool(layout.get("rural", false))
	for r in roads:
		if rural:
			_bake_shoulders(ctx, r)
		else:
			_bake_sidewalks(ctx, r)
	for lot in layout.get("lots", []):
		_bake_lot(ctx, lot, roads)
	for r in roads:
		_fill(ctx, r["rect"], ASPHALT)
		_bake_asphalt_grain(ctx, r["rect"])
	var crossings := intersections(roads)
	for r in roads:
		_bake_lane_paint(ctx, r, crossings)
		if rural:
			_bake_edge_lines(ctx, r, crossings)
	if not rural:
		for c in crossings:
			_bake_crosswalks(ctx, c, roads)
	for g in layout.get("gravel", []):
		_bake_gravel(ctx, g)
	for pt in layout.get("paint", []):
		_fill(ctx, pt["rect"], pt["color"])
	return {"texture": ImageTexture.create_from_image(img), "rect": world_rect}

## Downtown paving: square slabs a little darker than the sidewalks, some
## newer (lighter) and some stained, with dark joints.
static func _bake_city_paving(ctx: Dictionary, rect: Rect2) -> void:
	var base := Color("878982")
	_fill(ctx, rect, base)
	var y := rect.position.y
	var row := 0
	while y < rect.end.y:
		var x := rect.position.x
		var col := 0
		while x < rect.end.x:
			var h := _hash(col, row, 41)
			if h % 7 == 0:
				_fill(ctx, Rect2(Vector2(x + 2.0, y + 2.0), Vector2(22.0, 22.0)), base.lightened(0.06))
			elif h % 11 == 0:
				_fill(ctx, Rect2(Vector2(x + 2.0, y + 2.0), Vector2(22.0, 22.0)), base.darkened(0.05))
			elif h % 53 == 0:
				_fill(ctx, Rect2(Vector2(x + 6.0, y + 8.0), Vector2(10.0, 6.0)), base.darkened(0.14))
			x += 24.0
			col += 1
		_fill(ctx, Rect2(Vector2(rect.position.x, y), Vector2(rect.size.x, 2.0)), base.darkened(0.12))
		y += 24.0
		row += 1
	var jx := rect.position.x
	while jx < rect.end.x:
		_fill(ctx, Rect2(Vector2(jx, rect.position.y), Vector2(2.0, rect.size.y)), base.darkened(0.12))
		jx += 24.0

## A city park: lawn inside a stone kerb.
static func _bake_park(ctx: Dictionary, layout: Dictionary, rect: Rect2) -> void:
	_fill(ctx, rect.grow(6.0), Color("b9b6aa"))
	_fill(ctx, rect.grow(2.0), CURB)
	_bake_grass(ctx, layout, rect)

## Industrial paving: concrete slabs with joints and oil stains, asphalt, or
## timber boards (a pier).
static func _bake_pavement(ctx: Dictionary, rect: Rect2, kind: String) -> void:
	if kind == "asphalt":
		_fill(ctx, rect.grow(2.0), CURB)
		_fill(ctx, rect, ASPHALT)
		_bake_asphalt_grain(ctx, rect)
		return
	if kind == "boards":
		_fill(ctx, rect.grow(2.0), Color("4a3a2a"))
		_fill(ctx, rect, Color("8a6a48"))
		var by := rect.position.y + 6.0
		var row := 0
		while by < rect.end.y:
			_fill(ctx, Rect2(Vector2(rect.position.x, by), Vector2(rect.size.x, 2.0)), Color("6e5236"))
			var jx := rect.position.x + (14.0 if row % 2 == 0 else 34.0)
			_fill(ctx, Rect2(Vector2(jx, by - 6.0), Vector2(2.0, 6.0)), Color("6e5236"))
			by += 8.0
			row += 1
		return
	var base := Color("a2a49d")
	_fill(ctx, rect, base)
	var count := int(rect.size.x * rect.size.y / 220.0)
	for i in range(count):
		var h := _hash(i, int(rect.position.x) + 5, int(rect.position.y) + 3)
		var p := rect.position + Vector2(float(h % int(maxf(rect.size.x - 2.0, 1.0))), float((h / 104729) % int(maxf(rect.size.y - 2.0, 1.0))))
		_fill(ctx, Rect2(p, Vector2(2.0, 2.0)), base.lightened(0.08) if h % 3 == 0 else base.darkened(0.08))
	var x := rect.position.x + 96.0
	while x < rect.end.x - 4.0:
		_fill(ctx, Rect2(Vector2(x, rect.position.y), Vector2(2.0, rect.size.y)), base.darkened(0.13))
		x += 96.0
	var y := rect.position.y + 72.0
	while y < rect.end.y - 4.0:
		_fill(ctx, Rect2(Vector2(rect.position.x, y), Vector2(rect.size.x, 2.0)), base.darkened(0.13))
		y += 72.0
	var stains := int(rect.size.x * rect.size.y / 30000.0)
	for i in range(stains):
		var h := _hash(i, int(rect.position.y) + 7, 61)
		var c := rect.position + Vector2(float(h % int(maxf(rect.size.x - 30.0, 1.0))) + 10.0, float((h / 7919) % int(maxf(rect.size.y - 20.0, 1.0))) + 6.0)
		_fill(ctx, Rect2(c, Vector2(18.0, 8.0)), base.darkened(0.2))
		_fill(ctx, Rect2(c + Vector2(4.0, -3.0), Vector2(10.0, 14.0)), base.darkened(0.16))
	_fill(ctx, Rect2(rect.position, Vector2(rect.size.x, 2.0)), CURB)

## Quay wall at the water's edge: pale concrete capping, a yellow safety line
## and bollards. Seen from the water side the wall itself shows too, with its
## joints, the weed of the tide line, a ladder here and there and tyre fenders;
## from behind only the fenders' tops look over the edge.
static func _bake_quay(ctx: Dictionary, rect: Rect2, layout: Dictionary) -> void:
	var face := Rect2(Vector2(rect.position.x, rect.end.y), Vector2(rect.size.x, QUAY_FACE))
	var seen := false
	for w in layout.get("water", []):
		seen = seen or (w as Rect2).intersects(face)
	_fill(ctx, rect, Color("bdbeb6"))
	_fill(ctx, Rect2(rect.position, Vector2(rect.size.x, 2.0)), Color("d4d5cd"))
	_fill(ctx, Rect2(Vector2(rect.position.x, rect.position.y + (4.0 if seen else 8.0)), Vector2(rect.size.x, 2.0)), LANE)
	_fill(ctx, Rect2(Vector2(rect.position.x, rect.end.y - 4.0), Vector2(rect.size.x, 4.0)), Color("7a7b74"))
	if seen:
		_fill(ctx, face, Color("6d6f69"))
		_fill(ctx, Rect2(face.position, Vector2(face.size.x, 2.0)), Color("565852"))
		_fill(ctx, Rect2(Vector2(face.position.x, face.end.y - 4.0), Vector2(face.size.x, 4.0)), Color("414a3c"))
		var jx := face.position.x + 20.0
		while jx < face.end.x:
			_fill(ctx, Rect2(Vector2(jx, face.position.y + 2.0), Vector2(2.0, face.size.y - 4.0)), Color("5c5e58"))
			# Weed hangs a little higher here and there.
			var h := _hash(int(jx), 3, 97)
			_fill(ctx, Rect2(Vector2(jx + float(h % 30), face.end.y - 6.0), Vector2(6.0 + float(h % 14), 2.0)), Color("414a3c"))
			jx += 40.0
	var x := rect.position.x + 40.0
	var i := 0
	while x < rect.end.x - 20.0:
		if i % 2 == 0:
			_fill(ctx, Rect2(Vector2(x - 5.0, rect.position.y + (6.0 if seen else 2.0)), Vector2(10.0, 6.0)), Color("2b2f33"))
		if seen:
			_fill(ctx, Rect2(Vector2(x - 6.0, face.position.y + 1.0), Vector2(12.0, 10.0)), Color("1b1d1f"))
			_fill(ctx, Rect2(Vector2(x - 2.0, face.position.y + 4.0), Vector2(4.0, 4.0)), Color("4d4f4b"))
			if i % 5 == 3:
				for step in range(3):
					_fill(ctx, Rect2(Vector2(x + 32.0, face.position.y + 2.0 + float(step) * 4.0), Vector2(10.0, 2.0)), Color("a9aba3"))
		else:
			_fill(ctx, Rect2(Vector2(x - 6.0, rect.position.y - 2.0), Vector2(12.0, 4.0)), Color("1b1d1f"))
		x += 80.0
		i += 1
	# A pier starts at the capping: its boards run over the wall.
	for pv in layout.get("pavement", []):
		if seen and String(pv.get("kind", "concrete")) == "boards" and (pv["rect"] as Rect2).intersects(face):
			_bake_pavement(ctx, (pv["rect"] as Rect2).intersection(Rect2(rect.position, Vector2(rect.size.x, rect.size.y + QUAY_FACE + 4.0))), "boards")

## Railway track running across the map: ballast, sleepers, two rails.
static func _bake_rails(ctx: Dictionary, rect: Rect2) -> void:
	_bake_gravel(ctx, rect)
	var x := rect.position.x + 4.0
	while x < rect.end.x - 4.0:
		_fill(ctx, Rect2(Vector2(x, rect.position.y + 3.0), Vector2(6.0, rect.size.y - 6.0)), Color("5e4b3a"))
		x += 16.0
	for ry: float in [rect.position.y + roundf(rect.size.y * 0.28), rect.position.y + roundf(rect.size.y * 0.72) - 2.0]:
		_fill(ctx, Rect2(Vector2(rect.position.x, ry), Vector2(rect.size.x, 2.0)), Color("c3c8cb"))
		_fill(ctx, Rect2(Vector2(rect.position.x, ry + 2.0), Vector2(rect.size.x, 2.0)), Color("5a5f63"))

static func _fill(ctx: Dictionary, rect: Rect2, color: Color) -> void:
	var img: Image = ctx["img"]
	var o: Vector2 = ctx["origin"]
	var x0 := int(floorf((rect.position.x - o.x) / BAKE_SCALE))
	var y0 := int(floorf((rect.position.y - o.y) / BAKE_SCALE))
	var x1 := int(ceilf((rect.end.x - o.x) / BAKE_SCALE))
	var y1 := int(ceilf((rect.end.y - o.y) / BAKE_SCALE))
	x0 = clampi(x0, 0, img.get_width())
	y0 = clampi(y0, 0, img.get_height())
	x1 = clampi(x1, 0, img.get_width())
	y1 = clampi(y1, 0, img.get_height())
	if x1 > x0 and y1 > y0:
		img.fill_rect(Rect2i(x0, y0, x1 - x0, y1 - y0), color)

static func _hash(x: int, y: int, salt: int = 0) -> int:
	var h := x * 374761393 + y * 668265263 + salt * 2246822519
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))

## Open land in its own flat colour, marked with its kind so region_ground.gd
## can grow it: the region's base grass, then its zones (the first zone listed
## wins, so they are laid down last to first). A zone or layout can name its
## "kind"; otherwise its colour decides.
static func _bake_grass(ctx: Dictionary, layout: Dictionary, world_rect: Rect2) -> void:
	var grass: Color = layout.get("grass", Color("5a9a46"))
	_fill(ctx, world_rect, Ground.marked(grass, int(layout.get("kind", Ground.kind_for(grass)))))
	var zones: Array = layout.get("grass_zones", [])
	for i in range(zones.size() - 1, -1, -1):
		var zone: Dictionary = zones[i]
		var color: Color = zone["color"]
		_fill(ctx, zone["rect"], Ground.marked(color, int(zone.get("kind", Ground.kind_for(color)))))

## Water rects baked layer by layer (bank, wet edge, water, deep), so
## touching or overlapping rects make one lake with no seams inside it.
## deep: the deep-water rects, when a lake gives its own (a lake built of
## thin bands); otherwise each rect's middle, 14 px in from its edge.
static func _bake_water(ctx: Dictionary, rects: Array, deep: Variant = null) -> void:
	for layer in range(3):
		for raw in rects:
			var rect: Rect2 = raw
			match layer:
				0:
					_fill(ctx, rect.grow(6.0), Ground.marked(WATER_EDGE, Ground.SOFT))
				1:
					_fill(ctx, rect.grow(2.0), WATER_EDGE.darkened(0.25))
				2:
					_fill(ctx, rect, WATER)
	if deep is Array:
		for raw in deep:
			_fill(ctx, raw, WATER_DEEP)
		return
	for raw in rects:
		_fill(ctx, (raw as Rect2).grow(-14.0), WATER_DEEP)

## Farm fields: ripe wheat in rows, plowed furrows, or a mown hay meadow in
## light and dark mowing stripes, each inside a worn headland.
static func _bake_field(ctx: Dictionary, rect: Rect2, kind: String) -> void:
	var base := Color("c9a64a")
	var row := Color("a8863a")
	var hi := Color("dcbc62")
	match kind:
		"plowed":
			base = Color("6e5038")
			row = Color("533b28")
			hi = Color("86654a")
		"mown":
			base = Color("9aae5e")
			row = Color("86994e")
			hi = Color("b0c272")
	_fill(ctx, rect.grow(6.0), Ground.marked(base.darkened(0.22).lerp(Color("7d6e45"), 0.4), Ground.SOFT))
	_fill(ctx, rect, base)
	if kind == "mown":
		var x := rect.position.x
		var band := 0
		while x < rect.end.x:
			if band % 2 == 1:
				_fill(ctx, Rect2(Vector2(x, rect.position.y), Vector2(minf(36.0, rect.end.x - x), rect.size.y)), row)
			x += 36.0
			band += 1
	else:
		var y := rect.position.y + 4.0
		var i := 0
		while y < rect.end.y - 2.0:
			_fill(ctx, Rect2(Vector2(rect.position.x, y), Vector2(rect.size.x, 2.0 if kind == "wheat" else 4.0)), row)
			if kind == "wheat":
				_fill(ctx, Rect2(Vector2(rect.position.x, y - 4.0), Vector2(rect.size.x, 2.0)), hi)
			y += 10.0 if kind == "wheat" else 12.0
			i += 1
	var count := int(rect.size.x * rect.size.y / 300.0)
	for k in range(count):
		var h := _hash(k, int(rect.position.x) + 11, int(rect.position.y) + 29)
		var p := rect.position + Vector2(float(h % int(maxf(rect.size.x - 2.0, 1.0))), float((h / 7907) % int(maxf(rect.size.y - 2.0, 1.0))))
		_fill(ctx, Rect2(p, Vector2(2.0, 2.0)), hi if h % 3 == 0 else row.darkened(0.12))

## A frozen lake (bands like water, but walkable): a snow bank, blue-white
## ice with darker clear patches and white cracks.
static func _bake_ice(ctx: Dictionary, rects: Array) -> void:
	if rects.is_empty():
		return
	for layer in range(3):
		for raw in rects:
			var rect: Rect2 = raw
			match layer:
				0:
					_fill(ctx, rect.grow(8.0), Ground.marked(Color("f4f8fa"), Ground.SOFT))
				1:
					_fill(ctx, rect.grow(2.0), Color("9fbccb"))
				2:
					_fill(ctx, rect, Color("bcd6e2"))
	var bounds: Rect2 = rects[0]
	for raw in rects:
		bounds = bounds.merge(raw)
	var inside := func(p: Vector2) -> bool:
		for raw in rects:
			if (raw as Rect2).grow(-6.0).has_point(p):
				return true
		return false
	# Clear black-ice patches.
	for k in range(int(bounds.size.x * bounds.size.y / 9000.0)):
		var h := _hash(k, 7, 313)
		var c := bounds.position + Vector2(float(h % int(bounds.size.x)), float((h / 4099) % int(bounds.size.y)))
		if not inside.call(c):
			continue
		var w := 20.0 + float(h % 50)
		_fill(ctx, Rect2(c - Vector2(w * 0.5, 4.0), Vector2(w, 8.0)), Color("a6c6d6"))
		_fill(ctx, Rect2(c - Vector2(w * 0.3, 8.0), Vector2(w * 0.6, 4.0)), Color("a6c6d6"))
	# Cracks: short jagged runs of 2 px steps.
	for k in range(int(bounds.size.x * bounds.size.y / 14000.0)):
		var h := _hash(k, 11, 317)
		var p := bounds.position + Vector2(float(h % int(bounds.size.x)), float((h / 4099) % int(bounds.size.y)))
		var dir := 1.0 if h % 2 == 0 else -1.0
		for s in range(10 + h % 14):
			if not inside.call(p):
				break
			_fill(ctx, Rect2(p, Vector2(2.0, 2.0)), Color("eaf4f8"))
			p += Vector2(2.0, dir * (2.0 if _hash(s, k, 5) % 3 == 0 else 0.0))
	# Wind-blown snow lying on the ice.
	for k in range(int(bounds.size.x * bounds.size.y / 7000.0)):
		var h := _hash(k, 13, 331)
		var c := bounds.position + Vector2(float(h % int(bounds.size.x)), float((h / 4099) % int(bounds.size.y)))
		if inside.call(c):
			_fill(ctx, Rect2(c, Vector2(6.0 + float(h % 18), 2.0)), Color("e2edf2"))

## Unpaved farm lanes and oil lease roads ("dirt"), or a ploughed snow
## track ("snow"): a worn surface with two wheel ruts along it.
static func _bake_trail(ctx: Dictionary, rect: Rect2, kind: String) -> void:
	if kind == "wash":
		_bake_wash(ctx, rect)
		return
	var base := Color("8c7352") if kind == "dirt" else Color("dde6eb")
	var edge := base.darkened(0.14) if kind == "dirt" else Color("f6fafb")
	var rut := base.darkened(0.2) if kind == "dirt" else Color("b9c8d0")
	_fill(ctx, rect.grow(4.0), Ground.marked(edge, Ground.SOFT))
	_fill(ctx, rect, base)
	var count := int(rect.size.x * rect.size.y / 90.0)
	for k in range(count):
		var h := _hash(k, int(rect.position.x) + 3, int(rect.position.y) + 17)
		var p := rect.position + Vector2(float(h % int(maxf(rect.size.x - 2.0, 1.0))), float((h / 7907) % int(maxf(rect.size.y - 2.0, 1.0))))
		_fill(ctx, Rect2(p, Vector2(2.0, 2.0)), base.lightened(0.1) if h % 3 == 0 else base.darkened(0.1))
	if rect.size.x >= rect.size.y:
		for f: float in [0.28, 0.68]:
			_fill(ctx, Rect2(Vector2(rect.position.x, roundf(rect.position.y + rect.size.y * f)), Vector2(rect.size.x, 4.0)), rut)
	else:
		for f: float in [0.28, 0.68]:
			_fill(ctx, Rect2(Vector2(roundf(rect.position.x + rect.size.x * f), rect.position.y), Vector2(4.0, rect.size.y)), rut)

## A dry creek bed ("wash"): pale sand between low cut banks that wander a
## little, with pebble bars and the dark line of the last flood's damp sand
## along its lowest channel.
static func _bake_wash(ctx: Dictionary, rect: Rect2) -> void:
	var sand := Color("d9c89c")
	var bank := Color("a88a5c")
	var y := rect.position.y
	while y < rect.end.y:
		var wob := roundf(sin(y * 0.006) * 14.0 + sin(y * 0.017 + 1.7) * 6.0)
		var row := Rect2(Vector2(rect.position.x + 18.0 + wob, y), Vector2(rect.size.x - 36.0, 8.0))
		_fill(ctx, row.grow_individual(12.0, 0.0, 12.0, 0.0), bank)
		_fill(ctx, row.grow_individual(4.0, 0.0, 4.0, 0.0), bank.lightened(0.18))
		_fill(ctx, row, sand)
		var mid := rect.position.x + rect.size.x * 0.5 + roundf(sin(y * 0.011 + 0.4) * 34.0) + wob
		_fill(ctx, Rect2(Vector2(mid - 10.0, y), Vector2(20.0, 8.0)), sand.darkened(0.1))
		_fill(ctx, Rect2(Vector2(mid - 3.0, y), Vector2(6.0, 8.0)), sand.darkened(0.2))
		y += 8.0
	var count := int(rect.size.x * rect.size.y / 140.0)
	for k in range(count):
		var h := _hash(k, int(rect.position.x) + 9, int(rect.position.y) + 31)
		var p := rect.position + Vector2(40.0 + float(h % int(maxf(rect.size.x - 80.0, 1.0))), float((h / 7907) % int(maxf(rect.size.y - 2.0, 1.0))))
		var c := Color("b9a98a") if h % 3 == 0 else (Color("8f8170") if h % 3 == 1 else Color("efe3c2"))
		_fill(ctx, Rect2(p, Vector2(4.0 if h % 5 == 0 else 2.0, 2.0)), c)

static func _bake_plaza(ctx: Dictionary, rect: Rect2) -> void:
	_fill(ctx, rect, PAVER)
	var x := rect.position.x
	var row := 0
	while x < rect.end.x:
		_fill(ctx, Rect2(Vector2(x, rect.position.y), Vector2(2.0, rect.size.y)), PAVER_JOINT)
		x += 24.0
	var y := rect.position.y
	while y < rect.end.y:
		_fill(ctx, Rect2(Vector2(rect.position.x, y), Vector2(rect.size.x, 2.0)), PAVER_JOINT)
		var tx := rect.position.x + (12.0 if row % 2 == 1 else 0.0)
		while tx < rect.end.x - 24.0:
			if _hash(int(tx), int(y), 5) % 5 == 0:
				# Clipped, so a narrow path's pavers stay on the path.
				_fill(ctx, Rect2(Vector2(tx + 2.0, y + 2.0), Vector2(22.0, 22.0)).intersection(rect), PAVER_LIGHT)
			tx += 24.0
		y += 24.0
		row += 1
	_fill(ctx, Rect2(rect.position, Vector2(rect.size.x, 2.0)), CURB)
	_fill(ctx, Rect2(Vector2(rect.position.x, rect.end.y - 2.0), Vector2(rect.size.x, 2.0)), CURB)
	_fill(ctx, Rect2(rect.position, Vector2(2.0, rect.size.y)), CURB)
	_fill(ctx, Rect2(Vector2(rect.end.x - 2.0, rect.position.y), Vector2(2.0, rect.size.y)), CURB)

static func _bake_gravel(ctx: Dictionary, rect: Rect2) -> void:
	_fill(ctx, rect, Color("8d8e86"))
	var count := int(rect.size.x * rect.size.y / 60.0)
	for i in range(count):
		var h := _hash(i, int(rect.position.x), int(rect.position.y))
		var p := rect.position + Vector2(float(h % int(maxf(rect.size.x - 2.0, 1.0))), float((h / 7919) % int(maxf(rect.size.y - 2.0, 1.0))))
		_fill(ctx, Rect2(p, Vector2(2.0, 2.0)), Color("777870") if h % 5 < 3 else Color("a9aaa1"))
	_fill(ctx, Rect2(rect.position, Vector2(rect.size.x, 2.0)), Color("6f7069"))

## Sidewalks along both long sides of a road, with joints and a curb.
static func _bake_sidewalks(ctx: Dictionary, road: Dictionary) -> void:
	var r: Rect2 = road["rect"]
	var horizontal := String(road["dir"]) == "h"
	var sides: Array[Rect2] = []
	if horizontal:
		sides = [Rect2(Vector2(r.position.x, r.position.y - WALK_W), Vector2(r.size.x, WALK_W)), Rect2(Vector2(r.position.x, r.end.y), Vector2(r.size.x, WALK_W))]
	else:
		sides = [Rect2(Vector2(r.position.x - WALK_W, r.position.y), Vector2(WALK_W, r.size.y)), Rect2(Vector2(r.end.x, r.position.y), Vector2(WALK_W, r.size.y))]
	for s in sides:
		_fill(ctx, s, SIDEWALK)
		if horizontal:
			var x := s.position.x
			while x < s.end.x:
				_fill(ctx, Rect2(Vector2(x, s.position.y), Vector2(2.0, s.size.y)), SIDEWALK_JOINT)
				x += 24.0
			_fill(ctx, Rect2(s.position, Vector2(s.size.x, 2.0)), SIDEWALK_LIGHT)
		else:
			var y := s.position.y
			while y < s.end.y:
				_fill(ctx, Rect2(Vector2(s.position.x, y), Vector2(s.size.x, 2.0)), SIDEWALK_JOINT)
				y += 24.0
			_fill(ctx, Rect2(s.position, Vector2(2.0, s.size.y)), SIDEWALK_LIGHT)
	# Curb where pavement meets asphalt.
	if horizontal:
		_fill(ctx, Rect2(Vector2(r.position.x, r.position.y - 2.0), Vector2(r.size.x, 2.0)), CURB)
		_fill(ctx, Rect2(Vector2(r.position.x, r.end.y), Vector2(r.size.x, 2.0)), CURB)
	else:
		_fill(ctx, Rect2(Vector2(r.position.x - 2.0, r.position.y), Vector2(2.0, r.size.y)), CURB)
		_fill(ctx, Rect2(Vector2(r.end.x, r.position.y), Vector2(2.0, r.size.y)), CURB)

## Country highway: crushed-stone shoulders with a worn grass edge.
static func _bake_shoulders(ctx: Dictionary, road: Dictionary) -> void:
	var r: Rect2 = road["rect"]
	var horizontal := String(road["dir"]) == "h"
	var sw := 12.0
	var sides: Array[Rect2] = []
	if horizontal:
		sides = [Rect2(Vector2(r.position.x, r.position.y - sw), Vector2(r.size.x, sw)), Rect2(Vector2(r.position.x, r.end.y), Vector2(r.size.x, sw))]
	else:
		sides = [Rect2(Vector2(r.position.x - sw, r.position.y), Vector2(sw, r.size.y)), Rect2(Vector2(r.end.x, r.position.y), Vector2(sw, r.size.y))]
	for s in sides:
		_bake_gravel(ctx, s)

## Solid white edge lines, broken at junctions.
static func _bake_edge_lines(ctx: Dictionary, road: Dictionary, crossings: Array) -> void:
	var r: Rect2 = road["rect"]
	if String(road["dir"]) == "h":
		for y in [r.position.y + 4.0, r.end.y - 6.0]:
			var x := r.position.x
			while x < r.end.x:
				if not _near_crossing(Vector2(x + 12.0, y), crossings, 6.0):
					_fill(ctx, Rect2(Vector2(x, y), Vector2(24.0, 2.0)), PAINT)
				x += 24.0
	else:
		for x in [r.position.x + 4.0, r.end.x - 6.0]:
			var y := r.position.y
			while y < r.end.y:
				if not _near_crossing(Vector2(x, y + 12.0), crossings, 6.0):
					_fill(ctx, Rect2(Vector2(x, y), Vector2(2.0, 24.0)), PAINT)
				y += 24.0

static func _bake_asphalt_grain(ctx: Dictionary, rect: Rect2) -> void:
	var count := int(rect.size.x * rect.size.y / 140.0)
	for i in range(count):
		var h := _hash(i, int(rect.position.x) + 3, int(rect.position.y) + 11)
		var p := rect.position + Vector2(float(h % int(maxf(rect.size.x - 2.0, 1.0))), float((h / 104729) % int(maxf(rect.size.y - 2.0, 1.0))))
		_fill(ctx, Rect2(p, Vector2(2.0, 2.0)), ASPHALT_LIGHT if h % 3 == 0 else ASPHALT_DARK)

## Asphalt rectangles where a horizontal and a vertical road cross.
static func intersections(roads: Array) -> Array:
	var out: Array = []
	for a in roads:
		if String(a["dir"]) != "h":
			continue
		for b in roads:
			if String(b["dir"]) != "v":
				continue
			var hit := (a["rect"] as Rect2).intersection(b["rect"])
			if hit.size.x > 0.0 and hit.size.y > 0.0:
				out.append(hit)
	return out

static func _near_crossing(p: Vector2, crossings: Array, pad: float) -> bool:
	for c in crossings:
		if (c as Rect2).grow(pad).has_point(p):
			return true
	return false

static func _bake_lane_paint(ctx: Dictionary, road: Dictionary, crossings: Array) -> void:
	var r: Rect2 = road["rect"]
	if String(road["dir"]) == "h":
		var cy := r.get_center().y - 2.0
		var x := r.position.x + 8.0
		while x < r.end.x - 8.0:
			if not _near_crossing(Vector2(x + 10.0, cy), crossings, 34.0):
				_fill(ctx, Rect2(Vector2(x, cy), Vector2(20.0, 4.0)), LANE)
			x += 36.0
	else:
		var cx := r.get_center().x - 2.0
		var y := r.position.y + 8.0
		while y < r.end.y - 8.0:
			if not _near_crossing(Vector2(cx, y + 10.0), crossings, 34.0):
				_fill(ctx, Rect2(Vector2(cx, y), Vector2(4.0, 20.0)), LANE)
			y += 36.0

## Zebra crossings on every road arm that leaves an intersection.
static func _bake_crosswalks(ctx: Dictionary, c: Rect2, roads: Array) -> void:
	for road in roads:
		var r: Rect2 = road["rect"]
		if String(road["dir"]) == "h" and absf(r.get_center().y - c.get_center().y) < 1.0:
			for x0 in [c.position.x - 26.0, c.end.x + 6.0]:
				if x0 < r.position.x or x0 + 20.0 > r.end.x:
					continue
				var y := c.position.y + 6.0
				while y < c.end.y - 6.0:
					_fill(ctx, Rect2(Vector2(x0, y), Vector2(20.0, 6.0)), PAINT)
					y += 12.0
		elif String(road["dir"]) == "v" and absf(r.get_center().x - c.get_center().x) < 1.0:
			for y0 in [c.position.y - 26.0, c.end.y + 6.0]:
				if y0 < r.position.y or y0 + 20.0 > r.end.y:
					continue
				var x := c.position.x + 6.0
				while x < c.end.x - 6.0:
					_fill(ctx, Rect2(Vector2(x, y0), Vector2(6.0, 20.0)), PAINT)
					x += 12.0

## Parking lot: asphalt, painted stalls along the top and bottom rows, and a
## driveway across the sidewalk to the nearest road.
static func _bake_lot(ctx: Dictionary, lot: Rect2, roads: Array) -> void:
	_fill(ctx, lot.grow(2.0), CURB)
	_fill(ctx, lot, ASPHALT)
	_bake_asphalt_grain(ctx, lot)
	var stall := 36.0
	var depth := 50.0
	var x := lot.position.x + 8.0
	while x <= lot.end.x - 8.0:
		_fill(ctx, Rect2(Vector2(x, lot.position.y + 4.0), Vector2(2.0, depth)), PAINT)
		_fill(ctx, Rect2(Vector2(x, lot.end.y - 4.0 - depth), Vector2(2.0, depth)), PAINT)
		x += stall
	# Driveway down to the road below the lot.
	for road in roads:
		var r: Rect2 = road["rect"]
		if String(road["dir"]) != "h":
			continue
		if r.position.y >= lot.end.y and r.position.y - lot.end.y <= 64.0 and r.position.x <= lot.get_center().x and r.end.x >= lot.get_center().x:
			_fill(ctx, Rect2(Vector2(lot.get_center().x - 28.0, lot.end.y), Vector2(56.0, r.position.y - lot.end.y)), ASPHALT)
			break

# ---------------------------------------------------------------------------
# Scenery textures (CampusScenery, cached)
# ---------------------------------------------------------------------------

static func scenery_texture(kind: int, variant: int) -> Texture2D:
	var key := kind * 100 + variant
	if not _scenery_cache.has(key):
		_scenery_cache[key] = Scenery.make_texture(kind, 7919 * (kind + 1) + variant * 104729)
	return _scenery_cache[key]

static func lamp_texture() -> Texture2D:
	if _lamp_texture == null:
		_lamp_texture = Scenery.make_texture(Scenery.KIND_LAMP, 1)
	return _lamp_texture

# ---------------------------------------------------------------------------
# Standing objects
# ---------------------------------------------------------------------------

## Sprite rect, frame rect and texture for a facility building dictionary
## ({"foot": ground centre, "w": width, "frame": sheet frame, "variant"}).
static func facility_parts(b: Dictionary) -> Dictionary:
	var w := float(b.get("w", 230.0))
	var h := roundf(w * float(FacilitySheet.FRAME_SIZE.y) / float(FacilitySheet.FRAME_SIZE.x))
	var foot: Vector2 = b["foot"]
	# A custom-drawn building (County Hall) sets its own height and is drawn
	# by its region; it keeps the facility metrics for shadow and collision.
	if b.has("custom_h"):
		var ch := float(b["custom_h"])
		var cd := Rect2(Vector2(roundf(foot.x - w * 0.5), roundf(foot.y - ch)), Vector2(roundf(w), ch))
		return {"dest": cd, "source": Rect2(), "texture": null, "unit": cd.size / Vector2(FacilitySheet.FRAME_SIZE),
			"x0": cd.position.x + 20.0, "x1": cd.end.x - 20.0, "door": foot}
	var dest := Rect2(Vector2(roundf(foot.x - w * 0.5), roundf(foot.y - h)), Vector2(roundf(w), h))
	var frame := int(b.get("frame", FacilitySheet.FRAME_PARTNER_OFFICE))
	var variant := int(b.get("variant", 0))
	var tex: Texture2D = FACILITY_TEX
	var source := FacilitySheet.frame_rect(frame)
	var span := FacilitySheet.content_span(frame)
	var door_x := float(FacilitySheet.DOOR_X[clampi(frame, 0, FacilitySheet.DOOR_X.size() - 1)])
	if variant > 0:
		var vt := FacilitySheet.rival_variant_texture()
		if vt != null:
			tex = vt
			source = FacilitySheet.rival_variant_rect(variant)
			span = FacilitySheet.RIVAL_VARIANT_SPAN[variant - 1]
			door_x = float(FacilitySheet.RIVAL_VARIANT_DOOR_X[variant - 1])
	var unit := dest.size / Vector2(FacilitySheet.FRAME_SIZE)
	return {"dest": dest, "source": source, "texture": tex, "unit": unit,
		"x0": dest.position.x + span.x * unit.x, "x1": dest.position.x + span.y * unit.x,
		"door": Vector2(dest.position.x + door_x * unit.x, foot.y)}

static func draw_facility_shadow(canvas: CanvasItem, b: Dictionary) -> void:
	var p := facility_parts(b)
	var dest: Rect2 = p["dest"]
	var unit: Vector2 = p["unit"]
	var x0: float = p["x0"]
	var x1: float = p["x1"]
	var ground_y := dest.end.y
	var roof_y := dest.position.y + dest.size.y * 0.36
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(x1 - unit.x * 2.0, roof_y),
		Vector2(x1 + unit.x * 12.0, roof_y + unit.y * 10.0),
		Vector2(x1 + unit.x * 12.0, ground_y + unit.y * 4.0),
		Vector2(x0 + unit.x * 10.0, ground_y + unit.y * 4.0),
		Vector2(x0 + unit.x * 4.0, ground_y - 2.0),
		Vector2(x1 - unit.x * 2.0, ground_y - 2.0),
	]), Color(0.05, 0.10, 0.06, 0.24))

## HQ City's facility look: concrete apron, a walkway from the entrance to the
## street, the authored sprite, and a company pennant.
static func draw_facility(canvas: CanvasItem, b: Dictionary, accent: Color) -> void:
	var p := facility_parts(b)
	var dest: Rect2 = p["dest"]
	var unit: Vector2 = p["unit"]
	var x0: float = p["x0"]
	var x1: float = p["x1"]
	var ground_y := dest.end.y
	var apron := Rect2(Vector2(roundf(x0 - unit.x * 3.0), roundf(ground_y - unit.y * 4.0)), Vector2(roundf(x1 - x0 + unit.x * 6.0), roundf(unit.y * 7.0 + 4.0)))
	canvas.draw_rect(apron, Color("8d918a"), true)
	canvas.draw_rect(Rect2(apron.position, Vector2(apron.size.x, 2.0)), Color("b4b8ae"), true)
	canvas.draw_rect(Rect2(Vector2(apron.position.x, apron.end.y - 2.0), Vector2(apron.size.x, 2.0)), Color("62675f"), true)
	var walk_len := float(b.get("walk", 0.0))
	if walk_len > 0.0:
		var door: Vector2 = p["door"]
		var walk_w := roundf(unit.x * 24.0)
		var walk := Rect2(Vector2(roundf(door.x - walk_w * 0.5), apron.end.y), Vector2(walk_w, walk_len))
		canvas.draw_rect(walk, Color("9a9d94"), true)
		canvas.draw_rect(Rect2(walk.position, Vector2(2.0, walk.size.y)), Color("b4b8ae"), true)
		canvas.draw_rect(Rect2(Vector2(walk.end.x - 2.0, walk.position.y), Vector2(2.0, walk.size.y)), Color("6d7169"), true)
	canvas.draw_texture_rect_region(p["texture"], dest, p["source"])
	var variant := int(b.get("variant", 0))
	if variant > 0:
		for accent_rect in FacilitySheet.RIVAL_VARIANT_ACCENT[variant - 1]:
			_paint_frame_rect(canvas, dest, unit, accent_rect, accent.darkened(0.05))
	elif int(b.get("frame", 4)) == FacilitySheet.FRAME_RIVAL_HQ:
		_paint_frame_rect(canvas, dest, unit, Rect2(17.0, 76.0, 126.0, 3.0), accent.darkened(0.05))
	# v0.208 Ground the sprite: a soft line where the walls meet the apron,
	# the entrance lit by a pair of lamps, and bollards either side of it.
	BuildingParts.contact_shadow(canvas, x0, x1, ground_y - 2.0, 6.0)
	var entry: Vector2 = p["door"]
	var tt := float(Time.get_ticks_msec()) / 1000.0
	var glow := BuildingParts.lamp_glow(tt, entry.x)
	var pool := PackedVector2Array()
	for i in range(16):
		var a := TAU * float(i) / 16.0
		pool.append(Vector2(entry.x + cos(a) * unit.x * 16.0, ground_y + 1.0 + sin(a) * unit.y * 4.0))
	canvas.draw_colored_polygon(pool, Color(1.0, 0.86, 0.55, 0.10 * glow))
	for side: float in [-1.0, 1.0]:
		var bx := roundf(entry.x + side * unit.x * 15.0)
		BuildingParts.bollard(canvas, bx, roundf(apron.end.y - 2.0), roundf(unit.y * 6.0))
	if bool(b.get("pennant", true)):
		var pole := Vector2(roundf(x1 + unit.x * 4.0), roundf(ground_y - 2.0))
		canvas.draw_rect(Rect2(pole + Vector2(0.0, -30.0), Vector2(2.0, 30.0)), Color("2a3036"), true)
		var wave := sin(float(Time.get_ticks_msec()) / 260.0 + pole.x * 0.05) * 2.0
		canvas.draw_colored_polygon(PackedVector2Array([pole + Vector2(2.0, -30.0), pole + Vector2(16.0, -29.0 + wave), pole + Vector2(16.0, -21.0 + wave), pole + Vector2(2.0, -22.0)]), accent)
		canvas.draw_rect(Rect2(pole + Vector2(2.0, -30.0), Vector2(12.0, 2.0)), accent.lightened(0.3), true)

static func _paint_frame_rect(canvas: CanvasItem, dest: Rect2, unit: Vector2, frame_rect: Rect2, color: Color) -> void:
	canvas.draw_rect(Rect2((dest.position + frame_rect.position * unit).round(), (frame_rect.size * unit).round()), color, true)

## Collision footprint of a facility: the lower part of the sprite, so the
## player can walk behind the roofline and is hidden by the building.
static func facility_collision(b: Dictionary) -> Rect2:
	var p := facility_parts(b)
	var dest: Rect2 = p["dest"]
	var x0: float = p["x0"]
	var x1: float = p["x1"]
	var h := dest.size.y * 0.56
	return Rect2(Vector2(x0 + 4.0, dest.end.y - h), Vector2(x1 - x0 - 8.0, h - 6.0))

## Name plate above the roof, the HQ City style. Bright when highlighted.
static func draw_name_plate(canvas: CanvasItem, font: Font, text: String, top_center: Vector2, accent: Color, highlighted: bool) -> void:
	var size_px := 21 if highlighted else 17
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x + 26.0
	var h := 34.0 if highlighted else 28.0
	var r := Rect2(Vector2(roundf(top_center.x - w * 0.5), roundf(top_center.y - h - 6.0)), Vector2(roundf(w), h))
	canvas.draw_rect(Rect2(r.position + Vector2(3.0, 3.0), r.size), Color(0.0, 0.0, 0.0, 0.35), true)
	canvas.draw_rect(r, Color(0.03, 0.06, 0.08, 0.86 if highlighted else 0.62), true)
	canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, 3.0)), accent if highlighted else accent.darkened(0.35), true)
	canvas.draw_string(font, Vector2(r.position.x, r.end.y - (10.0 if highlighted else 8.0)), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, size_px, accent.lightened(0.25) if highlighted else Color(1.0, 1.0, 1.0, 0.9))

## Stone entrance monument with the region's name. base = front edge.
static func draw_monument(canvas: CanvasItem, font: Font, base: Vector2, text: String, accent: Color) -> void:
	var p := base.round()
	var w := maxf(150.0, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 40.0)
	var body := Rect2(Vector2(p.x - w * 0.5, p.y - 52.0), Vector2(w, 46.0))
	canvas.draw_rect(Rect2(body.position + Vector2(6.0, 8.0), body.size), Color(0.05, 0.08, 0.06, 0.25), true)
	canvas.draw_rect(Rect2(Vector2(body.position.x - 8.0, p.y - 8.0), Vector2(w + 16.0, 8.0)), Color("8f8b80"), true)
	canvas.draw_rect(Rect2(Vector2(body.position.x - 8.0, p.y - 8.0), Vector2(w + 16.0, 2.0)), Color("b3ae9f"), true)
	canvas.draw_rect(body, Color("6f6b62"), true)
	canvas.draw_rect(body.grow(-3.0), Color("8a8579"), true)
	canvas.draw_rect(Rect2(body.position + Vector2(3.0, 3.0), Vector2(body.size.x - 6.0, 3.0)), Color("a7a294"), true)
	canvas.draw_rect(Rect2(Vector2(body.position.x + 10.0, body.end.y - 9.0), Vector2(body.size.x - 20.0, 3.0)), accent, true)
	canvas.draw_string(font, Vector2(body.position.x, body.position.y + 29.0), text, HORIZONTAL_ALIGNMENT_CENTER, body.size.x, 18, Color("f4f1e6"))
	for side: float in [-1.0, 1.0]:
		var bx: float = p.x + side * (w * 0.5 + 22.0)
		Scenery.draw_tree(canvas, scenery_texture(Scenery.KIND_SHRUB, 2), Vector2(bx, p.y))

static func draw_tree(canvas: CanvasItem, texture: Texture2D, base: Vector2) -> void:
	Scenery.draw_tree(canvas, texture, base)

static func draw_tree_shadow(canvas: CanvasItem, texture: Texture2D, base: Vector2) -> void:
	Scenery.draw_tree_shadow(canvas, texture, base)

static func ellipse(canvas: CanvasItem, center: Vector2, rx: float, ry: float, color: Color, points: int = 20) -> void:
	var pts := PackedVector2Array()
	for i in range(points):
		var a := TAU * float(i) / float(points)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	canvas.draw_colored_polygon(pts, color)

## Round stone fountain with an animated jet. base = front lip of the basin.
static func draw_fountain(canvas: CanvasItem, base: Vector2, radius: float) -> void:
	var c := base - Vector2(0.0, radius * 0.42)
	var t := float(Time.get_ticks_msec()) / 1000.0
	ellipse(canvas, c + Vector2(6.0, 6.0), radius + 6.0, radius * 0.42 + 4.0, Color(0.05, 0.08, 0.06, 0.25), 28)
	ellipse(canvas, c, radius + 6.0, radius * 0.42 + 5.0, Color("8f8b80"), 28)
	ellipse(canvas, c, radius + 2.0, radius * 0.42 + 2.0, Color("b3ae9f"), 28)
	ellipse(canvas, c, radius - 4.0, radius * 0.42 - 3.0, Color("3f86a8"), 28)
	ellipse(canvas, c + Vector2(0.0, 2.0), radius - 12.0, radius * 0.42 - 8.0, Color("336f8e"), 24)
	for k in range(3):
		var ring := fmod(t * 0.6 + float(k) / 3.0, 1.0)
		var rr := lerpf(8.0, radius - 8.0, ring)
		var col := Color(0.85, 0.95, 1.0, 0.45 * (1.0 - ring))
		var pts := PackedVector2Array()
		for i in range(25):
			var a := TAU * float(i) / 24.0
			pts.append(c + Vector2(cos(a) * rr, sin(a) * rr * 0.42))
		canvas.draw_polyline(pts, col, 2.0)
	canvas.draw_rect(Rect2(c + Vector2(-6.0, -34.0), Vector2(12.0, 34.0)), Color("a7a294"), true)
	canvas.draw_rect(Rect2(c + Vector2(-6.0, -34.0), Vector2(4.0, 34.0)), Color("c2bdaf"), true)
	ellipse(canvas, c + Vector2(0.0, -34.0), 14.0, 5.0, Color("b3ae9f"), 16)
	for j in range(8):
		var a := TAU * float(j) / 8.0 + t * 0.3
		var phase := fmod(t * 1.6 + float(j) * 0.13, 1.0)
		var arc := Vector2(cos(a) * 26.0 * phase, sin(a) * 10.0 * phase - 34.0 - sin(phase * PI) * 22.0)
		canvas.draw_circle(c + arc, 2.0, Color(0.85, 0.95, 1.0, 0.85 - phase * 0.5))
	canvas.draw_circle(c + Vector2(0.0, -40.0 - absf(sin(t * 3.0)) * 4.0), 3.0, Color(0.9, 0.97, 1.0, 0.9))

## Park bench, facing the viewer. base = front feet.
static func draw_bench(canvas: CanvasItem, base: Vector2) -> void:
	var p := base.round()
	canvas.draw_rect(Rect2(p + Vector2(-20.0, -4.0), Vector2(44.0, 6.0)), Color(0.05, 0.08, 0.06, 0.25), true)
	canvas.draw_rect(Rect2(p + Vector2(-20.0, -22.0), Vector2(40.0, 6.0)), Color("7a5232"), true)
	canvas.draw_rect(Rect2(p + Vector2(-20.0, -22.0), Vector2(40.0, 2.0)), Color("9b6c44"), true)
	canvas.draw_rect(Rect2(p + Vector2(-20.0, -12.0), Vector2(40.0, 6.0)), Color("8a5d38"), true)
	canvas.draw_rect(Rect2(p + Vector2(-20.0, -12.0), Vector2(40.0, 2.0)), Color("a8784c"), true)
	for x in [-18.0, 14.0]:
		canvas.draw_rect(Rect2(p + Vector2(x, -16.0), Vector2(4.0, 16.0)), Color("2e3236"), true)

## Flag pole with a waving flag. base = foot of the pole.
static func draw_flag(canvas: CanvasItem, base: Vector2, color: Color, height: float = 96.0) -> void:
	var p := base.round()
	var t := float(Time.get_ticks_msec()) / 1000.0
	ellipse(canvas, p + Vector2(4.0, 0.0), 10.0, 4.0, Color(0.05, 0.08, 0.06, 0.25), 12)
	canvas.draw_rect(Rect2(p + Vector2(-6.0, -6.0), Vector2(12.0, 6.0)), Color("8f8b80"), true)
	canvas.draw_rect(Rect2(p + Vector2(-1.0, -height), Vector2(3.0, height - 4.0)), Color("c9ced0"), true)
	canvas.draw_circle(p + Vector2(0.5, -height), 3.0, Color("e2b43c"))
	var pts := PackedVector2Array()
	var bottom := PackedVector2Array()
	for i in range(7):
		var u := float(i) / 6.0
		var wave := sin(t * 4.0 - u * 5.0 + p.x * 0.03) * 4.0 * u
		pts.append(p + Vector2(2.0 + u * 44.0, -height + 2.0 + wave))
		bottom.append(p + Vector2(2.0 + u * 44.0, -height + 30.0 + wave))
	var poly := PackedVector2Array(pts)
	for i in range(bottom.size() - 1, -1, -1):
		poly.append(bottom[i])
	canvas.draw_colored_polygon(poly, color)
	canvas.draw_polyline(pts, color.lightened(0.3), 2.0)

## Parked car seen from the 3/4 top view. base = front-bottom centre.
static func draw_car(canvas: CanvasItem, base: Vector2, color: Color, facing_up: bool) -> void:
	var p := base.round()
	var w := 30.0
	var l := 46.0
	var body := Rect2(p + Vector2(-w * 0.5, -l), Vector2(w, l))
	canvas.draw_rect(Rect2(body.position + Vector2(4.0, 5.0), body.size), Color(0.03, 0.05, 0.05, 0.32), true)
	for wy in [body.position.y + 6.0, body.end.y - 14.0]:
		canvas.draw_rect(Rect2(Vector2(body.position.x - 2.0, wy), Vector2(4.0, 9.0)), Color("15181a"), true)
		canvas.draw_rect(Rect2(Vector2(body.end.x - 2.0, wy), Vector2(4.0, 9.0)), Color("15181a"), true)
	canvas.draw_rect(body, color.darkened(0.25), true)
	canvas.draw_rect(body.grow(-2.0), color, true)
	var glass := Color("27384a")
	var front_y := body.position.y + 6.0 if facing_up else body.end.y - 18.0
	var back_y := body.end.y - 13.0 if facing_up else body.position.y + 5.0
	canvas.draw_rect(Rect2(Vector2(body.position.x + 4.0, front_y), Vector2(w - 8.0, 12.0)), glass, true)
	canvas.draw_rect(Rect2(Vector2(body.position.x + 4.0, front_y), Vector2(w - 8.0, 3.0)), Color("6d8aa3"), true)
	canvas.draw_rect(Rect2(Vector2(body.position.x + 5.0, back_y), Vector2(w - 10.0, 8.0)), glass.darkened(0.1), true)
	canvas.draw_rect(Rect2(Vector2(body.position.x + 4.0, front_y + 12.0 if facing_up else back_y + 8.0), Vector2(w - 8.0, 14.0)), color.lightened(0.12), true)
	var lamp_y := body.position.y + 1.0 if facing_up else body.end.y - 3.0
	canvas.draw_rect(Rect2(Vector2(body.position.x + 3.0, lamp_y), Vector2(5.0, 2.0)), Color("fff1b8"), true)
	canvas.draw_rect(Rect2(Vector2(body.end.x - 8.0, lamp_y), Vector2(5.0, 2.0)), Color("fff1b8"), true)

## Stone planter with a shrub. base = front edge.
static func draw_planter(canvas: CanvasItem, base: Vector2, shrub: Texture2D) -> void:
	var p := base.round()
	canvas.draw_rect(Rect2(p + Vector2(-20.0, -14.0), Vector2(44.0, 18.0)), Color(0.05, 0.08, 0.06, 0.22), true)
	canvas.draw_rect(Rect2(p + Vector2(-22.0, -16.0), Vector2(44.0, 16.0)), Color("9a958a"), true)
	canvas.draw_rect(Rect2(p + Vector2(-22.0, -16.0), Vector2(44.0, 4.0)), Color("b9b4a7"), true)
	canvas.draw_rect(Rect2(p + Vector2(-18.0, -14.0), Vector2(36.0, 4.0)), Color("4a3b2c"), true)
	if shrub != null:
		Scenery.draw_tree(canvas, shrub, p + Vector2(0.0, -10.0))

## Utility wind turbine: tapered white tower, nacelle and a turning rotor.
## base = foot of the tower. About twice the height of an HQ office.
static func draw_turbine(canvas: CanvasItem, base: Vector2, phase: float, height: float = 240.0) -> void:
	var p := base.round()
	var t := float(Time.get_ticks_msec()) / 1000.0
	ellipse(canvas, p + Vector2(10.0, 0.0), 22.0, 6.0, Color(0.05, 0.08, 0.06, 0.25), 16)
	canvas.draw_rect(Rect2(p + Vector2(-14.0, -6.0), Vector2(28.0, 8.0)), Color("9a9a92"), true)
	canvas.draw_rect(Rect2(p + Vector2(-14.0, -6.0), Vector2(28.0, 2.0)), Color("b8b8b0"), true)
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(-7.0, -4.0), p + Vector2(7.0, -4.0), p + Vector2(3.0, -height), p + Vector2(-3.0, -height)]), Color("e3e7e8"))
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(2.0, -4.0), p + Vector2(7.0, -4.0), p + Vector2(3.0, -height), p + Vector2(1.0, -height)]), Color("c3c9cb"))
	canvas.draw_rect(Rect2(p + Vector2(-6.0, -height * 0.28), Vector2(12.0, 3.0)), Color("d6463a"), true)
	var hub := p + Vector2(0.0, -height - 4.0)
	canvas.draw_rect(Rect2(hub + Vector2(-6.0, -7.0), Vector2(24.0, 13.0)), Color("d9dee0"), true)
	canvas.draw_rect(Rect2(hub + Vector2(-6.0, 3.0), Vector2(24.0, 3.0)), Color("aeb5b8"), true)
	var a0 := t * 1.6 + phase
	for k in range(3):
		var a := a0 + TAU * float(k) / 3.0
		var dir := Vector2(cos(a), sin(a))
		var side := Vector2(-dir.y, dir.x)
		var tip := hub + dir * 82.0
		canvas.draw_colored_polygon(PackedVector2Array([hub + side * 4.0, tip + side * 1.0, tip - side * 1.0, hub - side * 3.0]), Color("f2f4f4"))
		canvas.draw_line(hub + side * 4.0, tip + side * 1.0, Color("c3c9cb"), 1.0)
	canvas.draw_circle(hub, 5.0, Color("c3c9cb"))
	if fmod(t + phase, 2.0) < 0.25:
		canvas.draw_rect(Rect2(hub + Vector2(6.0, -10.0), Vector2(3.0, 3.0)), Color("ff4136"), true)

## Pumpjack from the energy art (side views 2 and 3 of oil_pumpjack.gd).
static func draw_pumpjack(canvas: CanvasItem, base: Vector2, facing: int) -> void:
	var tex: Texture2D = OilPumpjack.texture(facing)
	var p := base.round()
	ellipse(canvas, p + Vector2(6.0, 0.0), 58.0, 9.0, Color(0.05, 0.06, 0.04, 0.28), 18)
	if tex != null:
		canvas.draw_texture_rect(tex, OilPumpjack.destination(p), false)

## Flare stack burning stranded gas.
static func draw_flare(canvas: CanvasItem, base: Vector2, phase: float) -> void:
	var p := base.round()
	var t := float(Time.get_ticks_msec()) / 1000.0
	ellipse(canvas, p + Vector2(4.0, 0.0), 18.0, 5.0, Color(0.05, 0.06, 0.04, 0.28), 12)
	canvas.draw_rect(Rect2(p + Vector2(-12.0, -8.0), Vector2(24.0, 8.0)), Color("4b4038"), true)
	canvas.draw_rect(Rect2(p + Vector2(-3.0, -96.0), Vector2(6.0, 90.0)), Color("6d6a66"), true)
	canvas.draw_rect(Rect2(p + Vector2(-3.0, -96.0), Vector2(2.0, 90.0)), Color("8d8a86"), true)
	canvas.draw_rect(Rect2(p + Vector2(-6.0, -100.0), Vector2(12.0, 5.0)), Color("3a3633"), true)
	var flick := 0.75 + 0.25 * sin(t * 13.0 + phase) + 0.1 * sin(t * 29.0 + phase * 2.0)
	var top := p + Vector2(0.0, -100.0)
	canvas.draw_colored_polygon(PackedVector2Array([top + Vector2(-8.0, 0.0), top + Vector2(8.0, 0.0), top + Vector2(3.0 + sin(t * 5.0 + phase) * 3.0, -34.0 * flick), top + Vector2(-2.0, -22.0 * flick)]), Color(1.0, 0.55, 0.12, 0.9))
	canvas.draw_colored_polygon(PackedVector2Array([top + Vector2(-4.0, 0.0), top + Vector2(4.0, 0.0), top + Vector2(1.0 + sin(t * 7.0 + phase) * 2.0, -20.0 * flick)]), Color(1.0, 0.9, 0.45, 0.95))
	canvas.draw_circle(top + Vector2(0.0, -12.0), 18.0, Color(1.0, 0.6, 0.2, 0.10))

## Snow drift: a soft white mound with a blue shadow side.
static func draw_drift(canvas: CanvasItem, base: Vector2, size: float) -> void:
	var p := base.round()
	ellipse(canvas, p + Vector2(4.0, 2.0), size, size * 0.28, Color(0.55, 0.65, 0.75, 0.35), 18)
	ellipse(canvas, p, size, size * 0.26, Color("eef4f7"), 18)
	ellipse(canvas, p + Vector2(-size * 0.2, -size * 0.06), size * 0.6, size * 0.14, Color("ffffff"), 14)

## A standing or walking cast member from the HQ City atlas.
static func draw_person(canvas: CanvasItem, cast_tex: Texture2D, region_rect: Rect2, world_rect: Rect2, foot: Vector2) -> void:
	ellipse(canvas, foot + Vector2(1.0, -2.0), 20.0, 6.0, Color(0.02, 0.03, 0.035, 0.28), 18)
	canvas.draw_texture_rect_region(cast_tex, world_rect, region_rect)
