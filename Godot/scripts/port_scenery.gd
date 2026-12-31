extends RefCounted

# v0.194 Supply Port set pieces, drawn on HQ City's scale (a person is 80x120,
# a storefront 243 wide, a parked car 30x46). Each piece stands on its base
# point, its ground line, so region_map.gd depth-sorts it with the player.
# footprint() gives a piece's collision, the area kept free of trees, its
# shadow and the screen rect used for culling; draw() paints it.

const VehicleParts = preload("res://scripts/vehicle_parts.gd")
const BuildingParts = preload("res://scripts/building_parts.gd")
const WaterArt = preload("res://scripts/water_art.gd")
const VehicleScale = preload("res://scripts/vehicle_scale.gd")
const SiteCampus = preload("res://scripts/site_campus.gd")
const TANK_TEX: Texture2D = preload("res://art/energy/fuel_tank_atlas.png")
const COOLER_TEX: Texture2D = preload("res://art/energy/dry_cooler_atlas.png")
const KVA_TEX: Texture2D = preload("res://art/electrical/kva_transformer_atlas.png")
const SRC_TANK: Array = [Rect2(16.0, 14.0, 175.0, 192.0), Rect2(223.0, 14.0, 177.0, 192.0), Rect2(9.0, 222.0, 190.0, 192.0), Rect2(220.0, 222.0, 183.0, 192.0)]
## Dry coolers: 0-1 tall units, 2-3 box units.
const SRC_COOLER: Array = [Rect2(61.0, 68.0, 101.0, 151.0), Rect2(286.0, 68.0, 100.0, 151.0), Rect2(5.0, 293.0, 213.0, 150.0), Rect2(229.0, 293.0, 213.0, 150.0)]
const SRC_KVA: Array = [Rect2(6.0, 14.0, 83.0, 79.0), Rect2(102.0, 14.0, 83.0, 79.0)]

const KINDS: Array = ["stack", "crane", "ship", "warehouse", "semi", "truck", "scrap", "grapple", "baler", "bales", "bin",
	"transformer", "kva", "yard_crane", "cooler", "immersion", "tank", "mast", "lighthouse", "wagons", "buoy", "tug",
	"gulls", "booth", "laydown", "hold"]

## A 40 ft box seen side on: 120 x 44 face plus a 12 px roof strip.
const BOX_W := 120.0
const BOX_H := 44.0
const BOX_ROOF := 12.0
## Third-party boxes. Company orange is kept for the player's own cargo.
const BOX_COLORS: Array = [Color("b23a2e"), Color("2a5d8f"), Color("3d7a4a"), Color("9a6a3c"), Color("8a8f94"),
	Color("e0ddd2"), Color("6b3f8a"), Color("c9a23a"), Color("1f6f75"), Color("5d6b2e")]
## Crane geometry: waterside legs at +-CRANE_SPAN/2 (the right one inset by
## its width), the boom overhanging the water side further than the land.
const CRANE_SPAN := 190.0
const CRANE_H := 330.0
const CRANE_BOOM := 92.0
const CRANE_BACK := 80.0
## Customs hold blocks: columns wide.
const HOLD_COLS := 2
const CAB_COLORS: Array = [Color("e6e6e0"), Color("c8402e"), Color("2a5d8f"), Color("ff7a1a"), Color("3d7a4a"), Color("2b2f33")]
const TRUCK_ART_LEN := 176.0
## On the map (scaled with every vehicle, vehicle_scale.gd).
const TRUCK_LEN := TRUCK_ART_LEN * VehicleScale.SCALE
const SHADOW := Color(0.04, 0.07, 0.08, 0.26)
const YELLOW := Color("e0b12a")

static func _hash(x: int, y: int, salt: int = 0) -> int:
	var h := x * 374761393 + y * 668265263 + salt * 2246822519
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))

static func box_color(a: int, b: int, sd: int) -> Color:
	return BOX_COLORS[_hash(a, b, sd) % BOX_COLORS.size()]

# ---------------------------------------------------------------------------
# Footprints
# ---------------------------------------------------------------------------

## {"vis": screen rect, "solids": [Rect2], "shadow": Rect2 (empty = none),
## "avoid": Rect2 kept free of trees, "sort": y it depth-sorts at}.
static func footprint(d: Dictionary) -> Dictionary:
	var p: Vector2 = (d["pos"] as Vector2).round()
	var vis := Rect2(p - Vector2(40.0, 80.0), Vector2(80.0, 84.0))
	var solids: Array = []
	var shadow := Rect2()
	var sort_y := p.y
	var lower := 0.45
	var use_lower := false
	match String(d["kind"]):
		"stack":
			var sz := stack_size(int(d.get("cols", 3)), int(d.get("tiers", 3)))
			vis = Rect2(Vector2(roundf(p.x - sz.x * 0.5), p.y - sz.y), sz)
			solids.append(Rect2(Vector2(vis.position.x, p.y - 34.0), Vector2(sz.x, 32.0)))
			shadow = vis
		"crane":
			# Wide enough for a box hanging over the ship off the boom end.
			vis = Rect2(p + Vector2(-230.0, -470.0), Vector2(420.0, 474.0))
			solids.append(Rect2(p + Vector2(-107.0, -18.0), Vector2(38.0, 16.0)))
			solids.append(Rect2(p + Vector2(69.0, -18.0), Vector2(38.0, 16.0)))
			# Its quay pile in the backreach (port_cargo.PILE_DROP up).
			solids.append(Rect2(p + Vector2(-62.0, -118.0), Vector2(124.0, 28.0)))
		"hold":
			var sz := stack_size(HOLD_COLS, 2)
			vis = Rect2(Vector2(roundf(p.x - sz.x * 0.5), p.y - sz.y), sz)
			solids.append(Rect2(Vector2(vis.position.x, p.y - 34.0), Vector2(sz.x, 32.0)))
			shadow = vis
		"ship":
			var r: Rect2 = d["rect"]
			vis = Rect2(Vector2(r.position.x - 60.0, r.end.y - 420.0), Vector2(r.size.x + 140.0, 460.0))
			sort_y = r.end.y
		"warehouse":
			var w := float(d["w"])
			var h := float(d.get("wall", 104.0)) + float(d.get("roof", 96.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 8.0, p.y - h - 8.0), Vector2(w + 16.0, h + 10.0))
			solids.append(Rect2(Vector2(p.x - w * 0.5, p.y - h * 0.62), Vector2(w, h * 0.62 - 4.0)))
			shadow = Rect2(Vector2(p.x - w * 0.5, p.y - h), Vector2(w, h))
		"semi":
			var l := float(d.get("len", 128.0))
			vis = Rect2(p + Vector2(-26.0, -46.0 - l), Vector2(52.0, 50.0 + l))
			solids.append(Rect2(p + Vector2(-21.0, -30.0 - l), Vector2(42.0, l + 28.0)))
		"truck":
			var ts := VehicleScale.SCALE
			vis = Rect2(p + Vector2(-TRUCK_LEN * 0.5 - 4.0 * ts, -84.0 * ts), Vector2(TRUCK_LEN + 20.0 * ts, 90.0 * ts))
			solids.append(Rect2(p + Vector2(-TRUCK_LEN * 0.5 + 2.0 * ts, -24.0 * ts), Vector2(TRUCK_LEN - 4.0 * ts, 22.0 * ts)))
		"scrap":
			var w := float(d.get("w", 200.0))
			var h := float(d.get("h", 100.0))
			vis = Rect2(Vector2(p.x - w * 0.5 - 4.0, p.y - h - 12.0), Vector2(w + 18.0, h + 18.0))
			solids.append(Rect2(Vector2(p.x - w * 0.42, p.y - h * 0.5), Vector2(w * 0.84, h * 0.5 - 2.0)))
		"grapple":
			vis = Rect2(p + Vector2(-56.0, -200.0), Vector2(220.0, 206.0))
			solids.append(Rect2(p + Vector2(-48.0, -24.0), Vector2(96.0, 22.0)))
		"baler":
			vis = Rect2(p + Vector2(-90.0, -96.0), Vector2(220.0, 100.0))
			solids.append(Rect2(p + Vector2(-85.0, -30.0), Vector2(204.0, 28.0)))
		"bales":
			vis = Rect2(p + Vector2(-58.0, -62.0), Vector2(122.0, 66.0))
			solids.append(Rect2(p + Vector2(-54.0, -26.0), Vector2(108.0, 24.0)))
		"bin":
			vis = Rect2(p + Vector2(-60.0, -58.0), Vector2(126.0, 62.0))
			solids.append(Rect2(p + Vector2(-56.0, -24.0), Vector2(112.0, 22.0)))
		"transformer":
			var sz := transformer_size(int(d.get("level", 1)))
			vis = Rect2(Vector2(p.x - sz.x * 0.5 - 6.0, p.y - sz.y - 30.0), Vector2(sz.x + 12.0, sz.y + 34.0))
			solids.append(Rect2(Vector2(p.x - sz.x * 0.45, p.y - sz.y * 0.4), Vector2(sz.x * 0.9, sz.y * 0.4 - 2.0)))
			shadow = Rect2(Vector2(p.x - sz.x * 0.5, p.y - sz.y), sz)
		"kva":
			var w := float(d.get("w", 72.0))
			vis = Rect2(Vector2(p.x - w * 0.5, p.y - w * 79.0 / 83.0), Vector2(w, w * 79.0 / 83.0))
			use_lower = true
		"yard_crane":
			var span := float(d.get("span", 400.0))
			var h := float(d.get("h", 240.0))
			vis = Rect2(Vector2(p.x - span * 0.5 - 40.0, p.y - h - 40.0), Vector2(span + 80.0, h + 46.0))
			for side: float in [-1.0, 1.0]:
				solids.append(Rect2(Vector2(p.x + side * span * 0.5 - 22.0, p.y - 14.0), Vector2(44.0, 12.0)))
		"cooler":
			var src: Rect2 = SRC_COOLER[clampi(int(d.get("idx", 0)), 0, 3)]
			var w := float(d.get("w", 64.0))
			var h := roundf(w * src.size.y / src.size.x)
			vis = Rect2(Vector2(roundf(p.x - w * 0.5), p.y - h), Vector2(w, h))
			use_lower = true
		"immersion":
			vis = Rect2(p + Vector2(-50.0, -96.0), Vector2(132.0, 100.0))
			solids.append(Rect2(p + Vector2(-46.0, -30.0), Vector2(124.0, 28.0)))
			shadow = Rect2(p + Vector2(-46.0, -64.0), Vector2(92.0, 64.0))
		"tank":
			var src: Rect2 = SRC_TANK[clampi(int(d.get("idx", 0)), 0, 3)]
			var w := float(d.get("w", 150.0))
			var h := roundf(w * src.size.y / src.size.x)
			vis = Rect2(Vector2(roundf(p.x - w * 0.5), p.y - h), Vector2(w, h))
			use_lower = true
		"mast":
			vis = Rect2(p + Vector2(-32.0, -300.0), Vector2(64.0, 304.0))
			solids.append(Rect2(p + Vector2(-12.0, -10.0), Vector2(24.0, 10.0)))
		"lighthouse":
			vis = Rect2(p + Vector2(-320.0, -290.0), Vector2(640.0, 300.0))
			solids.append(Rect2(p + Vector2(-26.0, -14.0), Vector2(52.0, 14.0)))
		"wagons":
			var n := int(d.get("count", 4))
			vis = Rect2(p + Vector2(-70.0, -80.0), Vector2(float(n) * 136.0 + 10.0, 86.0))
			solids.append(Rect2(p + Vector2(-66.0, -22.0), Vector2(float(n) * 136.0 - 4.0, 20.0)))
		"buoy":
			vis = Rect2(p + Vector2(-16.0, -44.0), Vector2(32.0, 50.0))
		"tug":
			vis = Rect2(p + Vector2(-90.0, -110.0), Vector2(180.0, 124.0))
		"gulls":
			vis = Rect2(p + Vector2(-320.0, -140.0), Vector2(640.0, 280.0))
			sort_y = 100000.0
		"booth":
			var arm := float(d.get("arm", -110.0))
			vis = Rect2(Vector2(p.x - 40.0 + minf(arm, 0.0), p.y - 80.0), Vector2(100.0 + absf(arm), 86.0))
			solids.append(Rect2(p + Vector2(-26.0, -26.0), Vector2(52.0, 24.0)))
			solids.append(Rect2(Vector2(p.x - 26.0 + minf(arm, 0.0), p.y - 24.0), Vector2(absf(arm), 22.0)))
			shadow = Rect2(p + Vector2(-24.0, -62.0), Vector2(48.0, 62.0))
		"laydown":
			var sz: Vector2 = SiteCampus.LAYDOWN_SIZES.get(String(d.get("variant", "pallets")), Vector2(100.0, 46.0))
			vis = Rect2(Vector2(roundf(p.x - sz.x * 0.5), p.y - sz.y), sz)
			use_lower = true
	if use_lower:
		solids.append(Rect2(Vector2(vis.position.x + 3.0, p.y - vis.size.y * lower), Vector2(vis.size.x - 6.0, vis.size.y * lower - 2.0)))
		shadow = vis
	var avoid := vis.grow(18.0)
	if String(d["kind"]) in ["ship", "buoy", "tug", "gulls"]:
		avoid = Rect2()
	return {"vis": vis, "solids": solids, "shadow": shadow, "avoid": avoid, "sort": sort_y}

## Shadow to the lower right of anything standing (the light HQ City uses).
static func draw_shadow(canvas: CanvasItem, r: Rect2, foot: float) -> void:
	var roof := r.position.y + r.size.y * 0.32
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(r.end.x - 2.0, roof), Vector2(r.end.x + 14.0, roof + 10.0),
		Vector2(r.end.x + 14.0, foot + 5.0), Vector2(r.position.x + 12.0, foot + 5.0),
		Vector2(r.position.x + 4.0, foot - 2.0), Vector2(r.end.x - 2.0, foot - 2.0),
	]), SHADOW)

static func draw(canvas: CanvasItem, d: Dictionary, t: float, font: Font) -> void:
	var p: Vector2 = (d["pos"] as Vector2).round()
	var sd := int(d.get("sd", 1))
	match String(d["kind"]):
		"stack":
			draw_container_stack(canvas, p, int(d.get("cols", 3)), int(d.get("tiers", 3)), sd)
		"crane":
			draw_gantry_crane(canvas, p, t, float(d.get("phase", 0.0)), d.get("cargo", {}), font)
		"ship":
			draw_ship(canvas, d["rect"], t, font, String(d.get("name", "")), float(d.get("quay", 0.0)), d.get("cargo", {}))
		"hold":
			draw_hold(canvas, p, d.get("boxes", []), int(d.get("slot", 0)), font)
		"warehouse":
			draw_warehouse(canvas, p, float(d["w"]), float(d.get("wall", 104.0)), float(d.get("roof", 96.0)), String(d.get("name", "")), Color(d.get("accent", Color("ff7a1a"))), font, sd)
		"semi":
			draw_semi_docked(canvas, p, Color(d.get("color", Color("c8402e"))), float(d.get("len", 128.0)))
		"truck":
			draw_road_truck(canvas, p, bool(d.get("right", true)), Color(d.get("cab", Color("e6e6e0"))), Color(d.get("box", Color("2a5d8f"))), t, false)
		"scrap":
			draw_scrap_pile(canvas, p, float(d.get("w", 200.0)), float(d.get("h", 100.0)), sd)
		"grapple":
			draw_material_handler(canvas, p, t, float(d.get("phase", 0.0)))
		"baler":
			draw_baler(canvas, p, t)
		"bales":
			draw_bales(canvas, p, sd)
		"bin":
			draw_bin(canvas, p, Color(d.get("color", Color("3d7a4a"))), sd)
		"transformer":
			draw_transformer(canvas, p, int(d.get("level", 1)))
		"kva":
			var w := float(d.get("w", 72.0))
			var h := roundf(w * 79.0 / 83.0)
			canvas.draw_texture_rect_region(KVA_TEX, Rect2(Vector2(roundf(p.x - w * 0.5), p.y - h), Vector2(w, h)), SRC_KVA[int(d.get("idx", 0)) % 2])
		"yard_crane":
			draw_yard_crane(canvas, p, float(d.get("span", 400.0)), float(d.get("h", 240.0)), t)
		"cooler":
			var src: Rect2 = SRC_COOLER[clampi(int(d.get("idx", 0)), 0, 3)]
			var w := float(d.get("w", 64.0))
			var h := roundf(w * src.size.y / src.size.x)
			canvas.draw_texture_rect_region(COOLER_TEX, Rect2(Vector2(roundf(p.x - w * 0.5), p.y - h), Vector2(w, h)), src)
		"immersion":
			draw_immersion(canvas, p, t, sd)
		"tank":
			var src: Rect2 = SRC_TANK[clampi(int(d.get("idx", 0)), 0, 3)]
			var w := float(d.get("w", 150.0))
			var h := roundf(w * src.size.y / src.size.x)
			canvas.draw_texture_rect_region(TANK_TEX, Rect2(Vector2(roundf(p.x - w * 0.5), p.y - h), Vector2(w, h)), src)
		"mast":
			draw_mast(canvas, p, t)
		"lighthouse":
			draw_lighthouse(canvas, p, t)
		"wagons":
			draw_wagons(canvas, p, int(d.get("count", 4)), sd)
		"buoy":
			draw_buoy(canvas, p, bool(d.get("red", true)), t)
		"tug":
			draw_tug(canvas, p, t)
		"gulls":
			draw_gulls(canvas, p, t, sd)
		"booth":
			draw_booth(canvas, p, float(d.get("arm", -110.0)), t)
		"laydown":
			var variant := String(d.get("variant", "pallets"))
			var sz: Vector2 = SiteCampus.LAYDOWN_SIZES.get(variant, Vector2(100.0, 46.0))
			SiteCampus._draw_laydown(canvas, Rect2(Vector2(roundf(p.x - sz.x * 0.5), p.y - sz.y), sz), p.y, 1.0, variant)

# ---------------------------------------------------------------------------
# Shipping containers
# ---------------------------------------------------------------------------

static func box_face(canvas: CanvasItem, r: Rect2, col: Color) -> void:
	canvas.draw_rect(r, col, true)
	var rib := col.darkened(0.16)
	var x := r.position.x + 6.0
	while x < r.end.x - 5.0:
		canvas.draw_rect(Rect2(Vector2(x, r.position.y + 3.0), Vector2(2.0, r.size.y - 6.0)), rib, true)
		x += 7.0
	canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, 2.0)), col.lightened(0.28), true)
	canvas.draw_rect(Rect2(Vector2(r.position.x, r.end.y - 3.0), Vector2(r.size.x, 3.0)), col.darkened(0.42), true)
	canvas.draw_rect(Rect2(r.position, Vector2(3.0, r.size.y)), col.darkened(0.32), true)
	canvas.draw_rect(Rect2(Vector2(r.end.x - 3.0, r.position.y), Vector2(3.0, r.size.y)), col.darkened(0.32), true)
	# Line owner's mark.
	canvas.draw_rect(Rect2(r.position + Vector2(10.0, 8.0), Vector2(22.0, 5.0)), col.lightened(0.45), true)

static func box_roof(canvas: CanvasItem, r: Rect2, col: Color) -> void:
	var top := col.lightened(0.12)
	canvas.draw_rect(r, top, true)
	var x := r.position.x + 4.0
	while x < r.end.x - 3.0:
		canvas.draw_rect(Rect2(Vector2(x, r.position.y + 1.0), Vector2(1.0, r.size.y - 2.0)), top.darkened(0.12), true)
		x += 6.0
	canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, 1.0)), top.lightened(0.2), true)

## One box of cargo: {"c": colour, "yours": bool, ...}. The player's own
## boxes are company orange with a white band and the company's name and
## owner code stencilled on.
static func cargo_face(canvas: CanvasItem, r: Rect2, box: Dictionary, font: Font) -> void:
	var col: Color = box.get("c", BOX_COLORS[0])
	box_face(canvas, r, col)
	if not bool(box.get("yours", false)):
		return
	canvas.draw_rect(Rect2(r.position + Vector2(3.0, 15.0), Vector2(r.size.x - 6.0, 14.0)), Color("f4f1ea"), true)
	canvas.draw_rect(Rect2(r.position + Vector2(3.0, 28.0), Vector2(r.size.x - 6.0, 1.0)), col.darkened(0.3), true)
	if font != null:
		var name_text := String(box.get("name", "")).substr(0, 14)
		canvas.draw_string(font, Vector2(r.position.x, r.position.y + 26.0), name_text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 10, col.darkened(0.45))
		canvas.draw_string(font, Vector2(r.position.x + 36.0, r.position.y + 12.0), String(box.get("code", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("fff4e6"))
	# Corner castings.
	for c: Vector2 in [r.position, Vector2(r.end.x - 5.0, r.position.y), Vector2(r.position.x, r.end.y - 5.0), r.end - Vector2(5.0, 5.0)]:
		canvas.draw_rect(Rect2(c, Vector2(5.0, 5.0)), col.darkened(0.5), true)

## A box with its roof strip, as the top of a pile or hanging from a crane.
static func cargo_box(canvas: CanvasItem, r: Rect2, box: Dictionary, font: Font) -> void:
	box_roof(canvas, Rect2(r.position - Vector2(0.0, BOX_ROOF), Vector2(r.size.x, BOX_ROOF)), Color(box.get("c", BOX_COLORS[0])))
	cargo_face(canvas, r, box, font)

## Customs hold block j-th box: bottom row first, left to right.
@warning_ignore("integer_division")
static func hold_box_rect(base: Vector2, j: int) -> Rect2:
	var w := float(HOLD_COLS) * (BOX_W + 4.0) - 4.0
	var col := j % HOLD_COLS
	var tier := j / HOLD_COLS
	return Rect2(Vector2(roundf(base.x - w * 0.5) + float(col) * (BOX_W + 4.0), base.y - BOX_H * float(tier + 1)), Vector2(BOX_W, BOX_H))

## A block in the customs hold: landed boxes waiting to be cleared, filled
## bottom row first. With no cargo list, the default third-party boxes.
static func draw_hold(canvas: CanvasItem, base: Vector2, boxes: Array, slot: int, font: Font) -> void:
	var list := boxes.duplicate()
	if list.is_empty():
		for k in range(4 if slot == 0 else 2):
			list.append({"c": box_color(slot, k, 31 + slot), "yours": false})
	var tops: Dictionary = {}
	for j in range(list.size()):
		var r := hold_box_rect(base, j)
		cargo_face(canvas, r, list[j], font)
		tops[j % HOLD_COLS] = j
	for col in tops.keys():
		var r := hold_box_rect(base, int(tops[col]))
		box_roof(canvas, Rect2(r.position - Vector2(0.0, BOX_ROOF), Vector2(r.size.x, BOX_ROOF)), Color((list[int(tops[col])] as Dictionary).get("c", BOX_COLORS[0])))

static func stack_size(cols: int, tiers: int) -> Vector2:
	return Vector2(float(cols) * (BOX_W + 4.0) - 4.0, BOX_H * float(tiers) + BOX_ROOF * 2.0)

## Terminal block: columns of boxes up to tiers high, two rows deep (the back
## row shows above the front one as a second roof). base = ground centre.
static func draw_container_stack(canvas: CanvasItem, base: Vector2, cols: int, tiers: int, sd: int) -> void:
	var w := float(cols) * (BOX_W + 4.0) - 4.0
	var x0 := roundf(base.x - w * 0.5)
	var y := base.y
	for c in range(cols):
		var x := x0 + float(c) * (BOX_W + 4.0)
		var front := tiers if _hash(c, sd, 3) % 4 != 0 else maxi(1, tiers - 1 - _hash(c, sd, 5) % 2)
		var back := clampi(front + _hash(c, sd, 9) % 3 - 1, 1, tiers)
		for k in range(maxi(0, front - 1), back):
			box_face(canvas, Rect2(Vector2(x, y - BOX_ROOF - BOX_H * float(k + 1)), Vector2(BOX_W, BOX_H)), box_color(c, k + 17, sd).darkened(0.1))
		box_roof(canvas, Rect2(Vector2(x, y - BOX_ROOF * 2.0 - BOX_H * float(back)), Vector2(BOX_W, BOX_ROOF)), box_color(c, back + 16, sd).darkened(0.1))
		for k in range(front):
			box_face(canvas, Rect2(Vector2(x, y - BOX_H * float(k + 1)), Vector2(BOX_W, BOX_H)), box_color(c, k, sd))
		box_roof(canvas, Rect2(Vector2(x, y - BOX_ROOF - BOX_H * float(front)), Vector2(BOX_W, BOX_ROOF)), box_color(c, front - 1, sd))

# ---------------------------------------------------------------------------
# Quay: ship-to-shore cranes and the ship
# ---------------------------------------------------------------------------

## Ship-to-shore crane seen from the land side: a portal on rail bogies, the
## boom girder across the top with its A-frame, and a trolley whose spreader
## lifts boxes off the ship (under the boom end, to the left) and stacks
## them on the quay pile between the legs. cargo (from port_cargo.gd):
## {"tx", "sy", "pile", "pile_x", "ground", "carry", "handoff"}; without
## it the trolley is parked over the pile.
## base = ground centre between the waterside legs.
static func draw_gantry_crane(canvas: CanvasItem, base: Vector2, t: float, phase: float, cargo: Dictionary = {}, font: Font = null) -> void:
	var b := base.round()
	var span := CRANE_SPAN
	var h := CRANE_H
	var white := Color("e9edef")
	var shade := Color("b4bcc1")
	var dark := Color("6f7a80")
	var red := Color("c8402e")
	var lx := b.x - span * 0.5
	var rx := b.x + span * 0.5 - 14.0
	var back_y := b.y - 34.0
	for x: float in [lx, rx]:
		canvas.draw_rect(Rect2(Vector2(x + 4.0, b.y - 3.0), Vector2(36.0, 6.0)), SHADOW, true)
	# Trolley position and what hangs from it (port_cargo.gd). Over its pile
	# the box is inside the portal, behind the legs and beams like the pile;
	# anywhere else it hangs in front of them.
	var tx := roundf(float(cargo.get("tx", b.x)))
	var sy := roundf(float(cargo.get("sy", b.y - 296.0)))
	var carry: Dictionary = cargo.get("carry", {})
	var handoff := bool(cargo.get("handoff", false))
	var px := float(cargo.get("pile_x", b.x))
	var in_portal := absf(tx - px) < 1.0
	# The quay pile in the backreach: boxes this crane has set down.
	var pile: Array = cargo.get("pile", [])
	if not pile.is_empty():
		var ground := float(cargo.get("ground", b.y - 90.0))
		canvas.draw_rect(Rect2(Vector2(px - BOX_W * 0.5 + 6.0, ground - 2.0), Vector2(BOX_W + 8.0, 6.0)), SHADOW, true)
		for k in range(pile.size()):
			cargo_face(canvas, Rect2(Vector2(roundf(px - BOX_W * 0.5), ground - BOX_H * float(k + 1)), Vector2(BOX_W, BOX_H)), pile[k], font)
		var top := Rect2(Vector2(roundf(px - BOX_W * 0.5), ground - BOX_H * float(pile.size()) - BOX_ROOF), Vector2(BOX_W, BOX_ROOF))
		box_roof(canvas, top, Color((pile[pile.size() - 1] as Dictionary).get("c", BOX_COLORS[0])))
	if in_portal and not handoff:
		if not carry.is_empty():
			cargo_box(canvas, Rect2(Vector2(tx - BOX_W * 0.5, sy + 6.0), Vector2(BOX_W, BOX_H)), carry, font)
		draw_spreader(canvas, tx, sy)
	# Land-side legs, one rail further back: thinner and darker.
	for x: float in [lx + 18.0, rx - 10.0]:
		canvas.draw_rect(Rect2(Vector2(x, back_y - h + 40.0), Vector2(8.0, h - 52.0)), shade.darkened(0.15), true)
		canvas.draw_rect(Rect2(Vector2(x - 8.0, back_y - 12.0), Vector2(24.0, 10.0)), Color("3b4044"), true)
	canvas.draw_rect(Rect2(Vector2(lx + 18.0, back_y - h * 0.5), Vector2(rx - lx - 20.0, 6.0)), shade.darkened(0.1), true)
	# Waterside legs on their bogies.
	for x: float in [lx, rx]:
		canvas.draw_rect(Rect2(Vector2(x, b.y - h), Vector2(14.0, h - 14.0)), white, true)
		canvas.draw_rect(Rect2(Vector2(x + 10.0, b.y - h), Vector2(4.0, h - 14.0)), shade, true)
		canvas.draw_rect(Rect2(Vector2(x - 12.0, b.y - 18.0), Vector2(38.0, 12.0)), Color("3b4044"), true)
		canvas.draw_rect(Rect2(Vector2(x - 12.0, b.y - 18.0), Vector2(38.0, 3.0)), YELLOW, true)
		for wx: float in [x - 5.0, x + 7.0, x + 19.0]:
			canvas.draw_circle(Vector2(wx, b.y - 5.0), 5.0, Color("1d2124"))
	# Portal beam and bracing.
	var py := b.y - h * 0.5
	canvas.draw_rect(Rect2(Vector2(lx, py), Vector2(rx + 14.0 - lx, 12.0)), white, true)
	canvas.draw_rect(Rect2(Vector2(lx, py + 9.0), Vector2(rx + 14.0 - lx, 3.0)), shade, true)
	canvas.draw_line(Vector2(lx + 14.0, py), Vector2(rx, b.y - h + 22.0), shade, 3.0)
	canvas.draw_line(Vector2(rx, py), Vector2(lx + 14.0, b.y - h + 22.0), shade, 3.0)
	# Boom girder: the waterside boom and the backreach overhang the portal.
	var gy := b.y - h - 18.0
	var girder := Rect2(Vector2(lx - CRANE_BOOM, gy), Vector2(rx + 14.0 - lx + CRANE_BOOM + CRANE_BACK, 18.0))
	canvas.draw_rect(girder, white, true)
	canvas.draw_rect(Rect2(Vector2(girder.position.x, girder.end.y - 4.0), Vector2(girder.size.x, 4.0)), shade, true)
	var zx := girder.position.x + 18.0
	while zx < girder.end.x - 32.0:
		canvas.draw_line(Vector2(zx, girder.end.y - 4.0), Vector2(zx + 7.0, girder.position.y + 2.0), shade, 1.0)
		canvas.draw_line(Vector2(zx + 7.0, girder.position.y + 2.0), Vector2(zx + 14.0, girder.end.y - 4.0), shade, 1.0)
		zx += 14.0
	for ex: float in [girder.position.x, girder.end.x - 18.0]:
		canvas.draw_rect(Rect2(Vector2(ex, gy), Vector2(18.0, 18.0)), red, true)
		canvas.draw_rect(Rect2(Vector2(ex + 6.0, gy), Vector2(6.0, 18.0)), white, true)
	# A-frame and boom stays.
	var apex := Vector2(b.x, gy - 92.0)
	canvas.draw_line(apex, girder.position + Vector2(12.0, 0.0), dark, 2.0)
	canvas.draw_line(apex, Vector2(girder.end.x - 12.0, gy), dark, 2.0)
	canvas.draw_line(Vector2(lx + 7.0, gy), apex, white, 6.0)
	canvas.draw_line(Vector2(rx + 7.0, gy), apex, shade, 6.0)
	# Machinery house.
	var house := Rect2(Vector2(b.x - 48.0, gy - 32.0), Vector2(96.0, 32.0))
	canvas.draw_rect(house, red, true)
	canvas.draw_rect(Rect2(house.position, Vector2(house.size.x, 4.0)), red.lightened(0.3), true)
	canvas.draw_rect(Rect2(Vector2(house.end.x - 6.0, house.position.y), Vector2(6.0, house.size.y)), red.darkened(0.25), true)
	for k in range(4):
		canvas.draw_rect(Rect2(house.position + Vector2(10.0 + float(k) * 20.0, 12.0), Vector2(12.0, 8.0)), red.darkened(0.4), true)
	if fmod(t + phase, 1.6) < 0.45:
		canvas.draw_circle(apex + Vector2(0.0, -4.0), 4.0, Color("ff3b2a"))
	# Trolley and cab on the girder, the hoist ropes down to the spreader. A
	# box hangs under the spreader; low over the ship, the ship draws it.
	var trolley := Rect2(Vector2(tx - 22.0, gy + 18.0), Vector2(44.0, 10.0))
	for side: float in [-1.0, 1.0]:
		var top_end := Vector2(tx + side * 18.0, gy + 26.0)
		var low_end := Vector2(tx + side * 34.0, sy)
		canvas.draw_line(top_end, low_end, Color("23272b"), 3.0)
		canvas.draw_line(top_end, low_end, Color("aab3b8"), 1.0)
	canvas.draw_rect(trolley, Color("4a5157"), true)
	canvas.draw_rect(Rect2(trolley.position, Vector2(trolley.size.x, 2.0)), Color("6d767c"), true)
	var cab := Rect2(Vector2(tx - 14.0, gy + 28.0), Vector2(28.0, 20.0))
	canvas.draw_rect(cab, white, true)
	canvas.draw_rect(Rect2(cab.position + Vector2(3.0, 4.0), Vector2(22.0, 9.0)), Color("27384a"), true)
	if not in_portal and not handoff:
		if not carry.is_empty():
			cargo_box(canvas, Rect2(Vector2(tx - BOX_W * 0.5, sy + 6.0), Vector2(BOX_W, BOX_H)), carry, font)
		draw_spreader(canvas, tx, sy)

static func draw_spreader(canvas: CanvasItem, tx: float, sy: float) -> void:
	canvas.draw_rect(Rect2(Vector2(tx - 62.0, sy), Vector2(124.0, 6.0)), YELLOW, true)
	canvas.draw_rect(Rect2(Vector2(tx - 62.0, sy + 4.0), Vector2(124.0, 2.0)), YELLOW.darkened(0.3), true)
	for ex: float in [tx - 62.0, tx + 56.0]:
		canvas.draw_rect(Rect2(Vector2(ex, sy - 2.0), Vector2(6.0, 10.0)), YELLOW.darkened(0.15), true)

## Moored container ship, port side to the viewer. r.end.y = waterline;
## square stern and bridge at the left, raked bow at the right. quay_y draws
## the mooring lines up to the bollards.
static func draw_ship(canvas: CanvasItem, r: Rect2, t: float, font: Font, ship_name: String, quay_y: float, cargo: Dictionary = {}) -> void:
	var bob := roundf(sin(t * 0.7) * 1.5)
	var wl := r.end.y + bob
	var x0 := r.position.x
	var x1 := r.end.x
	var deck := wl - 104.0
	# The hull mirrored in the harbour: boot-top, white line, dark plating.
	WaterArt.reflect(canvas, x0 + 22.0, x1 - 64.0, wl, [[Color("9a2a22"), 18.0], [Color("d8dde0"), 4.0], [Color("1f2c3d"), 56.0]], t, 0.62)
	# Mooring lines (behind the hull).
	if quay_y > 0.0:
		for line: Array in [[Vector2(x0 + 14.0, deck + 4.0), Vector2(x0 - 40.0, quay_y + 6.0)], [Vector2(x0 + 40.0, deck + 2.0), Vector2(x0 + 120.0, quay_y + 6.0)],
				[Vector2(x1 - 40.0, deck - 6.0), Vector2(x1 + 30.0, quay_y + 6.0)], [Vector2(x1 - 80.0, deck - 5.0), Vector2(x1 - 160.0, quay_y + 6.0)]]:
			canvas.draw_line(line[0], line[1], Color("d8c9a0"), 2.0)
	# Hull and boot-top.
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(x0, deck), Vector2(x1, deck - 8.0), Vector2(x1 - 64.0, wl), Vector2(x0 + 22.0, wl)]), Color("1f2c3d"))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(x0 + 16.0, wl - 18.0), Vector2(x1 - 54.0, wl - 18.0), Vector2(x1 - 64.0, wl), Vector2(x0 + 22.0, wl)]), Color("9a2a22"))
	canvas.draw_line(Vector2(x0 + 16.0, wl - 19.0), Vector2(x1 - 53.0, wl - 19.0), Color("d8dde0"), 2.0)
	WaterArt.slap(canvas, x0 + 22.0, x1 - 66.0, wl - 2.0, t, 3)
	var sx := x0 + 60.0
	while sx < x1 - 100.0:
		canvas.draw_line(Vector2(sx, deck + 6.0), Vector2(sx, wl - 21.0), Color("2a3a4e"), 1.0)
		sx += 64.0
	canvas.draw_line(Vector2(x0, deck), Vector2(x1, deck - 8.0), Color("4a5d75"), 3.0)
	for k in range(4):
		canvas.draw_rect(Rect2(Vector2(x1 - 98.0, wl - 26.0 - float(k) * 12.0), Vector2(8.0, 2.0)), Color("e8ecef"), true)
		canvas.draw_rect(Rect2(Vector2(x0 + 34.0, wl - 26.0 - float(k) * 12.0), Vector2(8.0, 2.0)), Color("e8ecef"), true)
	canvas.draw_string(font, Vector2(x1 - 330.0, deck + 42.0), ship_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("eef1f3"))
	canvas.draw_circle(Vector2(x1 - 70.0, deck + 22.0), 7.0, Color("101820"))
	canvas.draw_line(Vector2(x1 - 70.0, deck + 27.0), Vector2(x1 - 70.0, deck + 46.0), Color("3a3f44"), 3.0)
	# Funnel in the line's colours, with smoke drifting off.
	var fun := Rect2(Vector2(x0 + 24.0, deck - 220.0), Vector2(40.0, 120.0))
	for k in range(4):
		var f := fmod(t * 0.25 + float(k) * 0.25, 1.0)
		canvas.draw_circle(fun.position + Vector2(20.0 - f * 50.0, -6.0 - f * 60.0), 6.0 + f * 14.0, Color(0.55, 0.56, 0.58, 0.32 * (1.0 - f)))
	canvas.draw_rect(fun, Color("2b2f33"), true)
	canvas.draw_rect(Rect2(fun.position + Vector2(0.0, 24.0), Vector2(fun.size.x, 22.0)), Color("ff7a1a"), true)
	canvas.draw_rect(Rect2(fun.position, Vector2(fun.size.x, 6.0)), Color("15181a"), true)
	# Accommodation block and bridge with its wings.
	var acc := Rect2(Vector2(x0 + 70.0, deck - 250.0), Vector2(140.0, 250.0))
	canvas.draw_rect(acc, Color("eef0ee"), true)
	canvas.draw_rect(Rect2(Vector2(acc.end.x - 10.0, acc.position.y), Vector2(10.0, acc.size.y)), Color("c9cdcc"), true)
	var wy := acc.position.y + 50.0
	while wy < deck - 20.0:
		var wx := acc.position.x + 12.0
		while wx < acc.end.x - 22.0:
			canvas.draw_rect(Rect2(Vector2(wx, wy), Vector2(10.0, 8.0)), Color("2c4a63"), true)
			wx += 18.0
		canvas.draw_rect(Rect2(Vector2(acc.position.x, wy + 16.0), Vector2(acc.size.x, 2.0)), Color("c9cdcc"), true)
		wy += 30.0
	var bridge := Rect2(Vector2(acc.position.x - 30.0, acc.position.y), Vector2(acc.size.x + 60.0, 34.0))
	canvas.draw_rect(bridge, Color("f4f6f4"), true)
	canvas.draw_rect(Rect2(bridge.position + Vector2(6.0, 10.0), Vector2(bridge.size.x - 12.0, 12.0)), Color("1c3a52"), true)
	canvas.draw_rect(Rect2(bridge.position + Vector2(6.0, 10.0), Vector2(bridge.size.x - 12.0, 3.0)), Color("4c7a9a"), true)
	canvas.draw_rect(Rect2(Vector2(bridge.position.x, bridge.end.y - 3.0), Vector2(bridge.size.x, 3.0)), Color("b9bebd"), true)
	var mast := Vector2(acc.get_center().x, bridge.position.y)
	canvas.draw_rect(Rect2(mast + Vector2(-2.0, -46.0), Vector2(4.0, 46.0)), Color("d8dcdc"), true)
	var scan := roundf(absf(cos(t * 2.2)) * 18.0 + 2.0)
	canvas.draw_rect(Rect2(mast + Vector2(-scan, -40.0), Vector2(scan * 2.0, 3.0)), Color("2b2f33"), true)
	canvas.draw_circle(mast + Vector2(0.0, -48.0), 3.0, Color("ff3b2a") if fmod(t, 1.4) < 0.4 else Color("6a1a14"))
	canvas.draw_rect(Rect2(Vector2(acc.end.x - 4.0, deck - 120.0), Vector2(44.0, 16.0)), Color("ff6a1a"), true)
	canvas.draw_rect(Rect2(Vector2(acc.end.x - 4.0, deck - 120.0), Vector2(44.0, 4.0)), Color("ffa060"), true)
	# Containers, bay by bay, on their hatch covers (what port_cargo.gd says
	# is in each bay right now, else the line's usual load).
	var loads: Array = cargo.get("bays", [])
	var bx := x0 + 250.0
	var bay := 0
	while bx + BOX_W <= x1 - 160.0:
		var boxes: Array = []
		if bay < loads.size():
			boxes = loads[bay]
		else:
			for k in range(3 + _hash(bay, 7, 41) % 3):
				boxes.append({"c": box_color(bay, k, 41), "yours": false})
		canvas.draw_rect(Rect2(Vector2(bx - 2.0, deck - 10.0), Vector2(BOX_W + 4.0, 10.0)), Color("5c6b78"), true)
		canvas.draw_rect(Rect2(Vector2(bx - 2.0, deck - 10.0), Vector2(BOX_W + 4.0, 2.0)), Color("7d8c99"), true)
		for k in range(boxes.size()):
			cargo_face(canvas, Rect2(Vector2(bx, deck - 10.0 - BOX_H * float(k + 1)), Vector2(BOX_W, BOX_H)), boxes[k], font)
		if not boxes.is_empty():
			box_roof(canvas, Rect2(Vector2(bx, deck - 10.0 - BOX_H * float(boxes.size()) - BOX_ROOF), Vector2(BOX_W, BOX_ROOF)), Color((boxes[boxes.size() - 1] as Dictionary).get("c", BOX_COLORS[0])))
		canvas.draw_rect(Rect2(Vector2(bx + BOX_W, deck - 10.0 - BOX_H * 2.0), Vector2(6.0, BOX_H * 2.0)), YELLOW, true)
		bx += BOX_W + 6.0
		bay += 1
	# A box a crane is lifting off or setting down on a bay, and its spreader.
	for c in cargo.get("ship_carry", []):
		var cr: Rect2 = c["rect"]
		cargo_box(canvas, cr, c["box"], font)
		draw_spreader(canvas, cr.get_center().x, cr.position.y - 6.0)
	# Foremast with its light.
	canvas.draw_rect(Rect2(Vector2(x1 - 112.0, deck - 96.0), Vector2(4.0, 90.0)), Color("d8dcdc"), true)
	canvas.draw_circle(Vector2(x1 - 110.0, deck - 98.0), 3.0, Color("fff1b8"))

# ---------------------------------------------------------------------------
# Warehouses and trucks
# ---------------------------------------------------------------------------

## Distribution warehouse: steel roof with skylights and rooftop units, a
## ribbed front with numbered roll-up dock doors, bumpers and a sign band.
## base = ground centre of the front wall.
static func draw_warehouse(canvas: CanvasItem, base: Vector2, w: float, wall_h: float, roof_d: float, title: String, accent: Color, font: Font, sd: int) -> void:
	var x0 := roundf(base.x - w * 0.5)
	var y := roundf(base.y)
	var wall := Rect2(Vector2(x0, y - wall_h), Vector2(w, wall_h))
	var roof := Rect2(Vector2(x0 - 6.0, wall.position.y - roof_d), Vector2(w + 12.0, roof_d))
	canvas.draw_rect(roof, Color("9aa3a8"), true)
	var sx := roof.position.x + 4.0
	while sx < roof.end.x - 2.0:
		canvas.draw_rect(Rect2(Vector2(sx, roof.position.y + 2.0), Vector2(1.0, roof.size.y - 4.0)), Color("8a9398"), true)
		sx += 8.0
	canvas.draw_rect(Rect2(Vector2(roof.position.x, roof.position.y + roundf(roof_d * 0.45)), Vector2(roof.size.x, 3.0)), Color("b7bfc3"), true)
	canvas.draw_rect(Rect2(roof.position, Vector2(roof.size.x, 3.0)), Color("7a8388"), true)
	var kx := roof.position.x + 40.0
	var k := 0
	while kx < roof.end.x - 70.0:
		for ky: float in [roof.position.y + 12.0, roof.position.y + roundf(roof_d * 0.62)]:
			canvas.draw_rect(Rect2(Vector2(kx, ky), Vector2(34.0, 16.0)), Color("d8eef4"), true)
			canvas.draw_rect(Rect2(Vector2(kx, ky), Vector2(34.0, 3.0)), Color("f2fbfd"), true)
		if _hash(k, sd, 2) % 3 == 0:
			var u := Rect2(Vector2(kx + 46.0, roof.position.y + roundf(roof_d * 0.5) - 10.0), Vector2(30.0, 20.0))
			canvas.draw_rect(u, Color("c9cdd0"), true)
			canvas.draw_rect(Rect2(u.position, Vector2(u.size.x, 3.0)), Color("e2e5e7"), true)
			canvas.draw_circle(u.get_center() + Vector2(0.0, 1.0), 6.0, Color("6f777c"))
		kx += 96.0
		k += 1
	canvas.draw_rect(Rect2(Vector2(roof.position.x, wall.position.y - 4.0), Vector2(roof.size.x, 6.0)), Color("5d666b"), true)
	# Ribbed cladding on a concrete plinth.
	canvas.draw_rect(wall, Color("cfc8b6"), true)
	var rx := wall.position.x + 3.0
	while rx < wall.end.x:
		canvas.draw_rect(Rect2(Vector2(rx, wall.position.y + 2.0), Vector2(2.0, wall.size.y - 14.0)), Color("bab39f"), true)
		rx += 8.0
	canvas.draw_rect(Rect2(Vector2(wall.end.x - 8.0, wall.position.y), Vector2(8.0, wall.size.y)), Color("aaa38f"), true)
	canvas.draw_rect(Rect2(Vector2(wall.position.x, y - 12.0), Vector2(w, 12.0)), Color("8f918a"), true)
	canvas.draw_rect(Rect2(Vector2(wall.position.x, y - 12.0), Vector2(w, 2.0)), Color("a9aba3"), true)
	# v0.206 Sky light down the cladding, the drip line and rain streaks
	# under the eave, and the plinth's shadow on the yard.
	BuildingParts.wall_wash(canvas, Rect2(wall.position, Vector2(w, wall.size.y - 12.0)), 0.12, 0.14)
	BuildingParts.grime(canvas, x0, wall.end.x - 8.0, wall.position.y + 2.0, 26.0, sd)
	BuildingParts.eave_shadow(canvas, x0, wall.end.x, wall.position.y + 2.0, 7.0)
	BuildingParts.contact_shadow(canvas, x0, wall.end.x, y, 8.0)
	var band := Rect2(Vector2(x0 + 24.0, wall.position.y + 8.0), Vector2(w - 48.0, 22.0))
	canvas.draw_rect(band, Color("1b2328"), true)
	canvas.draw_rect(Rect2(band.position, Vector2(6.0, band.size.y)), accent, true)
	canvas.draw_rect(Rect2(Vector2(band.end.x - 6.0, band.position.y), Vector2(6.0, band.size.y)), accent, true)
	canvas.draw_string(font, Vector2(band.position.x, band.position.y + 16.0), title, HORIZONTAL_ALIGNMENT_CENTER, band.size.x, 15, Color("f2f0e6"))
	# Dock doors.
	var door_w := 46.0
	var door_h := 54.0
	var dx := x0 + 34.0
	var n := 0
	while dx + door_w < wall.end.x - 60.0:
		var door := Rect2(Vector2(dx, y - 12.0 - door_h), Vector2(door_w, door_h))
		var open := _hash(n, sd, 11) % 3 == 0
		# Steel frame, black dock seal down both sides and across the head.
		canvas.draw_rect(door.grow(5.0), Color("5a5d62"), true)
		canvas.draw_rect(door.grow(3.0), Color("1c1e20"), true)
		canvas.draw_rect(Rect2(door.position - Vector2(3.0, 3.0), Vector2(door_w + 6.0, 1.0)), Color("3a3d40"), true)
		if open:
			canvas.draw_rect(door, Color("1b1f23"), true)
			canvas.draw_rect(Rect2(door.position, Vector2(door_w, 10.0)), Color("8a9095"), true)
			canvas.draw_rect(Rect2(Vector2(door.position.x + 6.0, door.end.y - 18.0), Vector2(16.0, 18.0)), Color("b08550"), true)
			canvas.draw_rect(Rect2(Vector2(door.position.x + 24.0, door.end.y - 12.0), Vector2(14.0, 12.0)), Color("c9a23a"), true)
			# Racking deep inside, the lit bay and the dock leveller lip.
			canvas.draw_rect(Rect2(Vector2(door.position.x + 4.0, door.position.y + 16.0), Vector2(door_w - 8.0, 2.0)), Color("c8642e"), true)
			canvas.draw_rect(Rect2(Vector2(door.position.x + 4.0, door.position.y + 26.0), Vector2(door_w - 8.0, 2.0)), Color("c8642e"), true)
			canvas.draw_rect(Rect2(Vector2(door.position.x + 2.0, door.position.y + 10.0), Vector2(door_w - 4.0, 4.0)), Color(1.0, 0.92, 0.7, 0.25), true)
			canvas.draw_rect(Rect2(Vector2(door.position.x, door.end.y - 2.0), Vector2(door_w, 2.0)), Color("9aa0a4"), true)
		else:
			canvas.draw_rect(door, Color("8a9095"), true)
			var ly := door.position.y + 4.0
			while ly < door.end.y:
				canvas.draw_rect(Rect2(Vector2(door.position.x, ly), Vector2(door_w, 1.0)), Color("737a80"), true)
				canvas.draw_rect(Rect2(Vector2(door.position.x, ly + 1.0), Vector2(door_w, 1.0)), Color("a2a8ad"), true)
				ly += 5.0
			BuildingParts.wall_wash(canvas, door, 0.08, 0.2)
			canvas.draw_rect(Rect2(Vector2(door.position.x + door_w * 0.5 - 4.0, door.end.y - 6.0), Vector2(8.0, 2.0)), Color("3a3f44"), true)
		canvas.draw_rect(Rect2(Vector2(door.position.x - 4.0, y - 22.0), Vector2(5.0, 10.0)), Color("15181a"), true)
		canvas.draw_rect(Rect2(Vector2(door.end.x - 1.0, y - 22.0), Vector2(5.0, 10.0)), Color("15181a"), true)
		canvas.draw_rect(Rect2(Vector2(door.position.x - 2.0, door.position.y - 9.0), Vector2(6.0, 4.0)), Color("ffe08a") if open else Color("6b6650"), true)
		canvas.draw_string(font, Vector2(door.position.x, door.position.y - 4.0), str(n + 1), HORIZONTAL_ALIGNMENT_CENTER, door_w, 10, Color("3a3f44"))
		dx += 74.0
		n += 1
	# Staff door under a small canopy, the office window, and its lamp.
	var od := Rect2(Vector2(wall.end.x - 46.0, y - 52.0), Vector2(22.0, 40.0))
	canvas.draw_rect(od.grow(2.0), Color("2a3540"), true)
	canvas.draw_rect(od, Color("3d5d75"), true)
	canvas.draw_rect(Rect2(od.position, Vector2(2.0, od.size.y)), Color("4f7590"), true)
	BuildingParts.window(canvas, Rect2(od.position + Vector2(5.0, 5.0), Vector2(12.0, 12.0)), Color("2a3540"), 0.3)
	canvas.draw_rect(Rect2(Vector2(od.end.x - 6.0, od.position.y + 22.0), Vector2(3.0, 5.0)), Color("d5dadd"), true)
	canvas.draw_rect(Rect2(Vector2(od.position.x - 6.0, od.position.y - 8.0), Vector2(od.size.x + 12.0, 4.0)), Color("5d666b"), true)
	BuildingParts.eave_shadow(canvas, od.position.x - 4.0, od.end.x + 4.0, od.position.y - 4.0, 5.0)
	BuildingParts.window(canvas, Rect2(Vector2(wall.end.x - 50.0, wall.position.y + 40.0), Vector2(36.0, 14.0)), Color("6d7076"), 0.5, 3)
	# Downpipes at the corners and between every couple of doors.
	BuildingParts.downpipe(canvas, x0 + 8.0, wall.position.y, y - 12.0)
	BuildingParts.downpipe(canvas, wall.end.x - 14.0, wall.position.y, y - 12.0)
	var px := x0 + 34.0 + 74.0 * 2.0 - 14.0
	while px < wall.end.x - 90.0:
		BuildingParts.downpipe(canvas, px, wall.position.y, y - 12.0)
		px += 74.0 * 2.0
	# Bollards guarding the staff door, an extinguisher box and a camera.
	BuildingParts.bollard(canvas, od.position.x - 8.0, y, 16.0)
	BuildingParts.bollard(canvas, od.end.x + 6.0, y, 16.0)
	canvas.draw_rect(Rect2(Vector2(wall.end.x - 22.0, y - 40.0), Vector2(8.0, 12.0)), Color("c8402e"), true)
	canvas.draw_rect(Rect2(Vector2(wall.end.x - 21.0, y - 39.0), Vector2(6.0, 2.0)), Color("f2ead8"), true)
	BuildingParts.camera(canvas, Vector2(x0 + 14.0, wall.position.y + 38.0), 1.0, float(sd))

## Semi backed onto a dock door: trailer roof running up to the wall, the
## tractor facing the viewer. base = front bumper centre on the ground.
static func draw_semi_docked(canvas: CanvasItem, base: Vector2, cab_col: Color, trailer_len: float) -> void:
	var p := base.round()
	var w := 40.0
	var tr := Rect2(Vector2(p.x - w * 0.5, p.y - 42.0 - trailer_len), Vector2(w, trailer_len + 4.0))
	canvas.draw_rect(Rect2(tr.position + Vector2(5.0, 6.0), Vector2(w, trailer_len + 40.0)), SHADOW, true)
	canvas.draw_rect(tr, Color("d6d8d2"), true)
	canvas.draw_rect(Rect2(tr.position, Vector2(3.0, tr.size.y)), Color("eef0ea"), true)
	canvas.draw_rect(Rect2(Vector2(tr.end.x - 3.0, tr.position.y), Vector2(3.0, tr.size.y)), Color("a6a9a2"), true)
	var ry := tr.position.y + 8.0
	while ry < tr.end.y - 4.0:
		canvas.draw_rect(Rect2(Vector2(tr.position.x + 3.0, ry), Vector2(w - 6.0, 1.0)), Color("c3c6bf"), true)
		canvas.draw_rect(Rect2(Vector2(tr.position.x + 3.0, ry + 1.0), Vector2(w - 6.0, 1.0)), Color("e4e6e0"), true)
		ry += 10.0
	BuildingParts.wall_wash(canvas, tr, 0.08, 0.1)
	# Amber clearance lamps down both sides and the rear door seam at the dock.
	var my := tr.position.y + 14.0
	while my < tr.end.y - 6.0:
		canvas.draw_rect(Rect2(Vector2(tr.position.x - 1.0, my), Vector2(2.0, 3.0)), Color("f0a030"), true)
		canvas.draw_rect(Rect2(Vector2(tr.end.x - 1.0, my), Vector2(2.0, 3.0)), Color("f0a030"), true)
		my += 28.0
	canvas.draw_rect(Rect2(Vector2(tr.position.x + 2.0, tr.position.y), Vector2(w - 4.0, 3.0)), Color("8d918a"), true)
	canvas.draw_rect(Rect2(Vector2(p.x - 0.5, tr.position.y), Vector2(1.0, 3.0)), Color("5a5e58"), true)
	for ty: float in [tr.position.y + 10.0, tr.position.y + 26.0]:
		canvas.draw_rect(Rect2(Vector2(tr.position.x - 3.0, ty), Vector2(3.0, 11.0)), Color("15181a"), true)
		canvas.draw_rect(Rect2(Vector2(tr.end.x, ty), Vector2(3.0, 11.0)), Color("15181a"), true)
	var cab := Rect2(Vector2(p.x - 22.0, p.y - 44.0), Vector2(44.0, 44.0))
	for ty: float in [cab.position.y + 6.0, cab.end.y - 14.0]:
		canvas.draw_rect(Rect2(Vector2(cab.position.x - 3.0, ty), Vector2(3.0, 10.0)), Color("15181a"), true)
		canvas.draw_rect(Rect2(Vector2(cab.end.x, ty), Vector2(3.0, 10.0)), Color("15181a"), true)
	# Fifth-wheel deck and the air lines between cab and trailer.
	canvas.draw_rect(Rect2(Vector2(p.x - 14.0, cab.position.y - 6.0), Vector2(28.0, 8.0)), Color("2b2f33"), true)
	canvas.draw_line(Vector2(p.x - 6.0, cab.position.y - 6.0), Vector2(p.x - 4.0, cab.position.y + 2.0), Color("c8402e"), 1.0)
	canvas.draw_line(Vector2(p.x + 6.0, cab.position.y - 6.0), Vector2(p.x + 4.0, cab.position.y + 2.0), Color("2a5d8f"), 1.0)
	canvas.draw_rect(cab, cab_col.darkened(0.25), true)
	# Roof with its wind fairing: lit at the back, shading toward the screen.
	var roof_r := Rect2(cab.position + Vector2(2.0, 0.0), Vector2(40.0, 16.0))
	canvas.draw_polygon(PackedVector2Array([roof_r.position, Vector2(roof_r.end.x, roof_r.position.y), roof_r.end, Vector2(roof_r.position.x, roof_r.end.y)]),
		PackedColorArray([cab_col.lightened(0.25), cab_col.lightened(0.2), cab_col.lightened(0.02), cab_col.lightened(0.05)]))
	canvas.draw_rect(Rect2(roof_r.position + Vector2(6.0, 4.0), Vector2(28.0, 2.0)), Color(1.0, 1.0, 1.0, 0.22), true)
	for mk in range(5):
		canvas.draw_rect(Rect2(Vector2(cab.position.x + 10.0 + float(mk) * 6.0, cab.position.y + 15.0), Vector2(3.0, 2.0)), Color("f0a030"), true)
	# Exhaust stacks behind the cab corners.
	for sx2: float in [cab.position.x + 1.0, cab.end.x - 5.0]:
		canvas.draw_rect(Rect2(Vector2(sx2, cab.position.y - 4.0), Vector2(4.0, 6.0)), Color("c9ced1"), true)
		canvas.draw_rect(Rect2(Vector2(sx2 + 1.0, cab.position.y - 4.0), Vector2(2.0, 2.0)), Color("2b2f33"), true)
	var screen := Rect2(cab.position + Vector2(4.0, 18.0), Vector2(36.0, 11.0))
	BuildingParts.pane(canvas, screen, 0.0, Color("8fb3c6"), Color("1f2d3a"))
	canvas.draw_rect(Rect2(Vector2(p.x - 0.5, screen.position.y), Vector2(1.0, screen.size.y)), cab_col.darkened(0.4), true)
	# Mirrors on their arms.
	for side: float in [-1.0, 1.0]:
		var mx := p.x + side * 25.0
		canvas.draw_line(Vector2(p.x + side * 21.0, screen.position.y + 3.0), Vector2(mx, screen.position.y + 1.0), Color("2b2f33"), 1.0)
		canvas.draw_rect(Rect2(Vector2(mx - 2.0, screen.position.y - 3.0), Vector2(4.0, 8.0)), Color("2b2f33"), true)
		canvas.draw_rect(Rect2(Vector2(mx - 1.0, screen.position.y - 2.0), Vector2(2.0, 3.0)), Color("8fb3c6"), true)
	canvas.draw_rect(Rect2(cab.position + Vector2(2.0, 30.0), Vector2(40.0, 10.0)), cab_col, true)
	canvas.draw_rect(Rect2(cab.position + Vector2(2.0, 30.0), Vector2(40.0, 1.0)), cab_col.lightened(0.3), true)
	canvas.draw_rect(Rect2(cab.position + Vector2(12.0, 31.0), Vector2(20.0, 8.0)), Color("c9ced1"), true)
	for gb in range(4):
		canvas.draw_rect(Rect2(cab.position + Vector2(13.0, 32.0 + float(gb) * 2.0), Vector2(18.0, 1.0)), Color("2b2f33"), true)
	canvas.draw_rect(Rect2(Vector2(cab.position.x + 1.0, cab.end.y - 2.0), Vector2(42.0, 2.0)), Color("3a3f44"), true)
	canvas.draw_rect(Rect2(Vector2(cab.position.x + 3.0, cab.end.y - 4.0), Vector2(6.0, 3.0)), Color("fff1b8"), true)
	canvas.draw_rect(Rect2(Vector2(cab.end.x - 9.0, cab.end.y - 4.0), Vector2(6.0, 3.0)), Color("fff1b8"), true)

## Container truck seen side on, for the roads. base = ground centre.
static func draw_road_truck(canvas: CanvasItem, base: Vector2, right: bool, cab_col: Color, box_col: Color, t: float, moving: bool) -> void:
	VehicleScale.draw(canvas, base, func(o: Vector2) -> void: _draw_road_truck_1x(canvas, o, right, cab_col, box_col, t, moving))

## Unscaled art (see vehicle_scale.gd).
static func _draw_road_truck_1x(canvas: CanvasItem, base: Vector2, right: bool, cab_col: Color, box_col: Color, t: float, moving: bool) -> void:
	var p := base.round()
	var x0 := p.x - TRUCK_ART_LEN * 0.5
	var x1 := p.x + TRUCK_ART_LEN * 0.5
	VehicleParts.ground_shadow(canvas, p + Vector2(0.0, -1.0), TRUCK_ART_LEN * 0.5 + 4.0, 5.0)
	var box_x := x0 + 2.0 if right else x1 - 2.0 - BOX_W
	var box := Rect2(Vector2(box_x, p.y - 20.0 - BOX_H), Vector2(BOX_W, BOX_H))
	box_face(canvas, box, box_col)
	box_roof(canvas, Rect2(Vector2(box_x, box.position.y - 8.0), Vector2(BOX_W, 8.0)), box_col)
	# Tractor, chassis and wheels in detail (vehicle_parts.gd).
	VehicleParts.truck_side(canvas, p, right, cab_col, box, t, moving)


# ---------------------------------------------------------------------------
# Scrap yard
# ---------------------------------------------------------------------------

static func _scrap_top(f: float, h: float) -> float:
	return h * pow(maxf(sin(f * PI), 0.0), 0.7)

## Heap of scrap: dead miners, power supplies, boards, cable and sheet metal.
static func draw_scrap_pile(canvas: CanvasItem, base: Vector2, w: float, h: float, sd: int) -> void:
	var p := base.round()
	var x0 := p.x - w * 0.5
	canvas.draw_rect(Rect2(Vector2(x0 + 10.0, p.y - 4.0), Vector2(w, 9.0)), SHADOW, true)
	var pts := PackedVector2Array()
	pts.append(Vector2(x0, p.y))
	var n := 14
	for i in range(n + 1):
		var f := float(i) / float(n)
		var jitter := float(_hash(i, sd, 1) % 11) - 5.0 if i > 0 and i < n else 0.0
		pts.append(Vector2(x0 + w * f, p.y - _scrap_top(f, h) + jitter))
	pts.append(Vector2(x0 + w, p.y))
	canvas.draw_colored_polygon(pts, Color("4b4441"))
	# The shaded flank away from the light.
	var shade := PackedVector2Array([Vector2(p.x + w * 0.05, p.y - _scrap_top(0.55, h)), Vector2(x0 + w, p.y), Vector2(p.x, p.y)])
	canvas.draw_colored_polygon(shade, Color(0.1, 0.08, 0.08, 0.35))
	var count := int(w * h / 230.0)
	for k in range(count):
		var hk := _hash(k, sd, 7)
		var f := 0.06 + float(hk % 880) / 1000.0
		var top := p.y - _scrap_top(f, h)
		var depth := float((hk / 880) % 100) / 100.0
		var cy := roundf(top + 6.0 + depth * maxf(0.0, p.y - top - 12.0))
		var cx := roundf(x0 + w * f)
		match (hk / 88000) % 7:
			0, 1:
				var r := Rect2(Vector2(cx - 11.0, cy - 6.0), Vector2(22.0, 12.0))
				canvas.draw_rect(r, Color("a9b0b4"), true)
				canvas.draw_rect(Rect2(r.position, Vector2(22.0, 2.0)), Color("d0d6d9"), true)
				canvas.draw_circle(r.position + Vector2(6.0, 7.0), 3.0, Color("3a3f44"))
				canvas.draw_circle(r.position + Vector2(16.0, 7.0), 3.0, Color("3a3f44"))
			2:
				canvas.draw_rect(Rect2(Vector2(cx - 7.0, cy - 5.0), Vector2(14.0, 10.0)), Color("2d3033"), true)
				canvas.draw_rect(Rect2(Vector2(cx - 7.0, cy - 5.0), Vector2(14.0, 2.0)), Color("5a6066"), true)
			3:
				canvas.draw_colored_polygon(PackedVector2Array([Vector2(cx - 14.0, cy + 4.0), Vector2(cx + 2.0, cy - 7.0), Vector2(cx + 14.0, cy - 2.0), Vector2(cx - 2.0, cy + 7.0)]), Color("8a4a2a"))
			4:
				canvas.draw_rect(Rect2(Vector2(cx - 9.0, cy - 3.0), Vector2(18.0, 6.0)), Color("3f7a4a"), true)
				canvas.draw_rect(Rect2(Vector2(cx - 6.0, cy - 2.0), Vector2(3.0, 2.0)), Color("c9a23a"), true)
			5:
				canvas.draw_arc(Vector2(cx, cy), 7.0, PI, TAU, 8, Color("c07a3a"), 2.0)
			_:
				canvas.draw_rect(Rect2(Vector2(cx - 8.0, cy - 8.0), Vector2(16.0, 16.0)), Color("6e7377"), false, 2.0)

## Material handler: crawler, raised cab, and a boom swinging an orange-peel grab.
static func draw_material_handler(canvas: CanvasItem, base: Vector2, t: float, phase: float) -> void:
	var p := base.round()
	canvas.draw_rect(Rect2(p + Vector2(-44.0, -4.0), Vector2(100.0, 9.0)), SHADOW, true)
	canvas.draw_rect(Rect2(p + Vector2(-48.0, -20.0), Vector2(96.0, 20.0)), Color("2b2d2f"), true)
	canvas.draw_rect(Rect2(p + Vector2(-48.0, -20.0), Vector2(96.0, 3.0)), Color("4a4d50"), true)
	for k in range(8):
		canvas.draw_rect(Rect2(p + Vector2(-44.0 + float(k) * 12.0, -14.0), Vector2(6.0, 10.0)), Color("3d4043"), true)
	var body := Rect2(p + Vector2(-42.0, -52.0), Vector2(70.0, 32.0))
	canvas.draw_rect(body, YELLOW, true)
	canvas.draw_rect(Rect2(body.position, Vector2(body.size.x, 4.0)), YELLOW.lightened(0.3), true)
	canvas.draw_rect(Rect2(body.position + Vector2(0.0, 10.0), Vector2(18.0, 22.0)), Color("3a3c3e"), true)
	for k in range(4):
		canvas.draw_rect(Rect2(body.position + Vector2(24.0 + float(k) * 7.0, 10.0), Vector2(4.0, 12.0)), YELLOW.darkened(0.35), true)
	canvas.draw_rect(Rect2(p + Vector2(10.0, -64.0), Vector2(8.0, 14.0)), Color("3a3c3e"), true)
	var cab := Rect2(p + Vector2(2.0, -98.0), Vector2(30.0, 36.0))
	canvas.draw_rect(cab, YELLOW, true)
	canvas.draw_rect(Rect2(cab.position + Vector2(4.0, 5.0), Vector2(22.0, 18.0)), Color("27384a"), true)
	canvas.draw_rect(Rect2(cab.position + Vector2(4.0, 5.0), Vector2(22.0, 4.0)), Color("6d8aa3"), true)
	canvas.draw_rect(Rect2(cab.position + Vector2(-2.0, -3.0), Vector2(34.0, 4.0)), YELLOW.darkened(0.2), true)
	var sw := sin(t * 0.55 + phase)
	var pivot := p + Vector2(28.0, -44.0)
	var elbow := (pivot + Vector2(74.0 + sw * 8.0, -116.0 + sw * 6.0)).round()
	var tip := (elbow + Vector2(34.0 + sw * 16.0, 72.0 + 18.0 * sin(t * 0.9 + phase))).round()
	canvas.draw_line(pivot, elbow, YELLOW.darkened(0.25), 12.0)
	canvas.draw_line(pivot, elbow, YELLOW, 8.0)
	canvas.draw_line(pivot + Vector2(-6.0, -8.0), pivot.lerp(elbow, 0.6) + Vector2(-6.0, 0.0), Color("8a8f92"), 3.0)
	canvas.draw_line(elbow, tip, YELLOW.darkened(0.25), 9.0)
	canvas.draw_line(elbow, tip, YELLOW, 5.0)
	canvas.draw_circle(elbow, 5.0, Color("3a3c3e"))
	var close := 0.5 + 0.5 * sin(t * 0.9 + phase)
	canvas.draw_circle(tip, 6.0, Color("3a3c3e"))
	if close > 0.55:
		canvas.draw_rect(Rect2(tip + Vector2(-10.0, 8.0), Vector2(20.0, 10.0)), Color("a9b0b4"), true)
	for dx: float in [-14.0, -5.0, 5.0, 14.0]:
		canvas.draw_line(tip + Vector2(dx * 0.4, 4.0), tip + Vector2(dx * (1.0 - close * 0.45), 24.0), Color("4a4d50"), 4.0)

## Hydraulic baler pressing scrap into bales, a fresh bale at the outlet.
static func draw_baler(canvas: CanvasItem, base: Vector2, t: float) -> void:
	var p := base.round()
	var x0 := p.x - 85.0
	canvas.draw_rect(Rect2(Vector2(x0 + 8.0, p.y - 4.0), Vector2(200.0, 9.0)), SHADOW, true)
	var hopper := PackedVector2Array([Vector2(x0 + 40.0, p.y - 46.0), Vector2(x0 + 110.0, p.y - 46.0), Vector2(x0 + 126.0, p.y - 82.0), Vector2(x0 + 24.0, p.y - 82.0)])
	canvas.draw_colored_polygon(hopper, Color("5c7a68"))
	for k in range(6):
		var hk := _hash(k, 3, 19)
		canvas.draw_rect(Rect2(Vector2(x0 + 34.0 + float(hk % 76), p.y - 88.0 + float((hk / 76) % 6)), Vector2(12.0, 7.0)), [Color("a9b0b4"), Color("8a4a2a"), Color("3f7a4a")][hk % 3], true)
	canvas.draw_rect(Rect2(Vector2(x0 + 24.0, p.y - 84.0), Vector2(102.0, 3.0)), Color("7d9a88"), true)
	var body := Rect2(Vector2(x0, p.y - 46.0), Vector2(150.0, 46.0))
	canvas.draw_rect(body, Color("4f6a5a"), true)
	canvas.draw_rect(Rect2(body.position, Vector2(body.size.x, 4.0)), Color("6f8a7a"), true)
	canvas.draw_rect(Rect2(Vector2(body.position.x, body.end.y - 6.0), Vector2(body.size.x, 6.0)), Color("2f3f36"), true)
	var rx := body.position.x + 16.0
	while rx < body.end.x - 6.0:
		canvas.draw_rect(Rect2(Vector2(rx, body.position.y + 6.0), Vector2(3.0, body.size.y - 12.0)), Color("3f5a4a"), true)
		rx += 18.0
	var ram := 6.0 + 6.0 * sin(t * 0.8)
	canvas.draw_rect(Rect2(Vector2(x0 - 16.0 - ram, p.y - 34.0), Vector2(18.0 + ram, 12.0)), Color("c9cdd0"), true)
	canvas.draw_rect(Rect2(Vector2(x0 - 22.0 - ram, p.y - 38.0), Vector2(8.0, 20.0)), Color("5a6066"), true)
	for k in range(4):
		canvas.draw_rect(Rect2(Vector2(body.end.x - 18.0 + float(k) * 4.0, body.position.y + 6.0), Vector2(2.0, 10.0)), YELLOW if k % 2 == 0 else Color("15181a"), true)
	canvas.draw_circle(Vector2(body.position.x + 12.0, body.position.y + 14.0), 3.0, Color("64ff8c") if fmod(t, 1.2) < 0.6 else Color("1d5a33"))
	_bale(canvas, Rect2(Vector2(body.end.x + 2.0, p.y - 34.0), Vector2(34.0, 34.0)), 77)

static func _bale(canvas: CanvasItem, r: Rect2, sd: int) -> void:
	canvas.draw_rect(r, Color("7d8285"), true)
	for k in range(12):
		var hk := _hash(k, sd, 13)
		var c: Color = [Color("a9b0b4"), Color("8a4a2a"), Color("3f7a4a"), Color("5a6066"), Color("c07a3a")][hk % 5]
		canvas.draw_rect(Rect2(r.position + Vector2(float(hk % int(r.size.x - 6.0)), float((hk / 97) % int(r.size.y - 4.0))), Vector2(6.0, 3.0)), c, true)
	canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, 3.0)), Color("a3a8ab"), true)
	canvas.draw_rect(Rect2(Vector2(r.position.x + roundf(r.size.x * 0.3), r.position.y), Vector2(2.0, r.size.y)), Color("2b2f33"), true)
	canvas.draw_rect(Rect2(Vector2(r.position.x + roundf(r.size.x * 0.7), r.position.y), Vector2(2.0, r.size.y)), Color("2b2f33"), true)
	canvas.draw_rect(r, Color("4a4f52"), false, 1.0)

static func draw_bales(canvas: CanvasItem, base: Vector2, sd: int) -> void:
	var p := base.round()
	canvas.draw_rect(Rect2(p + Vector2(-50.0, -3.0), Vector2(114.0, 8.0)), SHADOW, true)
	for k in range(3):
		_bale(canvas, Rect2(p + Vector2(-54.0 + float(k) * 36.0, -30.0), Vector2(34.0, 30.0)), sd + k)
	for k in range(2):
		_bale(canvas, Rect2(p + Vector2(-36.0 + float(k) * 36.0, -58.0), Vector2(34.0, 28.0)), sd + 10 + k)

## Roll-off bin heaped with scrap.
static func draw_bin(canvas: CanvasItem, base: Vector2, col: Color, sd: int) -> void:
	var p := base.round()
	canvas.draw_rect(Rect2(p + Vector2(-50.0, -3.0), Vector2(118.0, 8.0)), SHADOW, true)
	for k in range(10):
		var hk := _hash(k, sd, 21)
		var c: Color = [Color("a9b0b4"), Color("8a4a2a"), Color("5a6066"), Color("3f7a4a")][hk % 4]
		canvas.draw_rect(Rect2(p + Vector2(-50.0 + float(hk % 88), -52.0 + float((hk / 88) % 8)), Vector2(10.0 + float(hk % 6), 8.0)), c, true)
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(-58.0, -44.0), p + Vector2(58.0, -44.0), p + Vector2(50.0, -6.0), p + Vector2(-50.0, -6.0)]), col)
	canvas.draw_rect(Rect2(p + Vector2(-58.0, -44.0), Vector2(116.0, 4.0)), col.lightened(0.25), true)
	for rx: float in [-36.0, -12.0, 12.0, 36.0]:
		canvas.draw_rect(Rect2(p + Vector2(rx - 1.0, -40.0), Vector2(3.0, 34.0)), col.darkened(0.25), true)
	canvas.draw_rect(Rect2(p + Vector2(-50.0, -6.0), Vector2(100.0, 6.0)), Color("2b2f33"), true)
	canvas.draw_rect(Rect2(p + Vector2(-56.0, -30.0), Vector2(5.0, 10.0)), Color("2b2f33"), true)

# ---------------------------------------------------------------------------
# Transformer yard and cooling dealer
# ---------------------------------------------------------------------------

static func transformer_size(level: int) -> Vector2:
	var sizes: Array = [Vector2(80.0, 76.0), Vector2(112.0, 104.0), Vector2(156.0, 140.0)]
	return sizes[clampi(level, 0, 2)]

static func _bushing(canvas: CanvasItem, foot: Vector2, h: float) -> void:
	var y := foot.y
	var k := 0
	while y > foot.y - h:
		var w := 10.0 if k % 2 == 0 else 6.0
		canvas.draw_rect(Rect2(Vector2(roundf(foot.x - w * 0.5), y - 4.0), Vector2(w, 4.0)), Color("8a4a2e") if k % 2 == 0 else Color("a8603c"), true)
		y -= 4.0
		k += 1
	canvas.draw_rect(Rect2(Vector2(foot.x - 3.0, y - 6.0), Vector2(6.0, 6.0)), Color("b9bec1"), true)

## Power transformer for sale on its skid: tank, radiator banks, conservator,
## HV and LV bushings, nameplate. level 0 small .. 2 large.
static func draw_transformer(canvas: CanvasItem, base: Vector2, level: int) -> void:
	var p := base.round()
	var sz := transformer_size(level)
	var body := Color("6f7f74")
	var dark := Color("4f5c53")
	canvas.draw_rect(Rect2(Vector2(p.x - sz.x * 0.5, p.y - 8.0), Vector2(sz.x, 8.0)), Color("3a3c3e"), true)
	var tank := Rect2(Vector2(roundf(p.x - sz.x * 0.3), roundf(p.y - 8.0 - sz.y * 0.62)), Vector2(roundf(sz.x * 0.6), roundf(sz.y * 0.62)))
	# Conservator behind the bushings.
	var cons := Rect2(Vector2(tank.position.x + 6.0, roundf(tank.position.y - sz.y * 0.2)), Vector2(roundf(tank.size.x * 0.7), roundf(sz.y * 0.1)))
	canvas.draw_rect(Rect2(Vector2(cons.position.x + 8.0, cons.end.y), Vector2(3.0, tank.position.y - cons.end.y)), dark, true)
	canvas.draw_rect(Rect2(Vector2(cons.end.x - 10.0, cons.end.y), Vector2(3.0, tank.position.y - cons.end.y)), dark, true)
	canvas.draw_rect(cons, body.lightened(0.08), true)
	canvas.draw_circle(Vector2(cons.position.x, cons.get_center().y), cons.size.y * 0.5, body.lightened(0.08))
	canvas.draw_circle(Vector2(cons.end.x, cons.get_center().y), cons.size.y * 0.5, body)
	canvas.draw_rect(Rect2(cons.position, Vector2(cons.size.x, 2.0)), body.lightened(0.3), true)
	# Radiator banks either side of the tank.
	var rad_h := roundf(sz.y * 0.46)
	var rad_w := roundf(sz.x * 0.2)
	for side: float in [-1.0, 1.0]:
		var rx := p.x - sz.x * 0.5 + 2.0 if side < 0.0 else p.x + sz.x * 0.5 - rad_w - 2.0
		var rr := Rect2(Vector2(roundf(rx), p.y - 8.0 - rad_h - 6.0), Vector2(rad_w, rad_h))
		canvas.draw_rect(rr, dark, true)
		var fx := rr.position.x + 1.0
		while fx < rr.end.x - 1.0:
			canvas.draw_rect(Rect2(Vector2(fx, rr.position.y + 1.0), Vector2(1.0, rr.size.y - 2.0)), body.lightened(0.15), true)
			fx += 3.0
		canvas.draw_rect(Rect2(Vector2(rr.position.x, rr.position.y - 3.0), Vector2(rr.size.x, 3.0)), Color("8a958c"), true)
	canvas.draw_rect(tank, body, true)
	canvas.draw_rect(Rect2(tank.position, Vector2(tank.size.x, 4.0)), body.lightened(0.25), true)
	canvas.draw_rect(Rect2(Vector2(tank.end.x - 6.0, tank.position.y), Vector2(6.0, tank.size.y)), dark, true)
	for f: float in [0.33, 0.66]:
		canvas.draw_rect(Rect2(Vector2(roundf(tank.position.x + tank.size.x * f), tank.position.y + 4.0), Vector2(2.0, tank.size.y - 4.0)), body.darkened(0.12), true)
	canvas.draw_rect(Rect2(tank.position + Vector2(8.0, roundf(tank.size.y * 0.35)), Vector2(18.0, 12.0)), Color("e8e8e0"), true)
	canvas.draw_rect(Rect2(tank.position + Vector2(10.0, roundf(tank.size.y * 0.35) + 3.0), Vector2(12.0, 1.0)), Color("3a3f44"), true)
	canvas.draw_rect(Rect2(tank.position + Vector2(10.0, roundf(tank.size.y * 0.35) + 7.0), Vector2(9.0, 1.0)), Color("3a3f44"), true)
	var wy := tank.position.y + roundf(tank.size.y * 0.5)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(tank.end.x - 24.0, wy + 12.0), Vector2(tank.end.x - 16.0, wy - 2.0), Vector2(tank.end.x - 8.0, wy + 12.0)]), Color("f4d35e"))
	for k in range(3):
		_bushing(canvas, Vector2(roundf(tank.position.x + tank.size.x * (0.2 + 0.3 * float(k))), tank.position.y), roundf(sz.y * 0.28))
	for k in range(3):
		_bushing(canvas, Vector2(roundf(tank.position.x + tank.size.x * (0.32 + 0.16 * float(k))), tank.position.y + 2.0), roundf(sz.y * 0.12))

## Yard gantry crane over the transformer rows: A-frame legs on rails, a
## girder, and a hoist trolley that works up and down the span.
static func draw_yard_crane(canvas: CanvasItem, base: Vector2, span: float, h: float, t: float) -> void:
	var p := base.round()
	var lx := p.x - span * 0.5
	var rx := p.x + span * 0.5
	for x: float in [lx, rx]:
		canvas.draw_rect(Rect2(Vector2(x - 18.0, p.y - 3.0), Vector2(46.0, 7.0)), SHADOW, true)
		canvas.draw_line(Vector2(x - 16.0, p.y - 10.0), Vector2(x, p.y - h), YELLOW, 6.0)
		canvas.draw_line(Vector2(x + 16.0, p.y - 10.0), Vector2(x, p.y - h), YELLOW.darkened(0.15), 6.0)
		canvas.draw_line(Vector2(x - 10.0, p.y - h * 0.4), Vector2(x + 10.0, p.y - h * 0.4), YELLOW.darkened(0.2), 3.0)
		canvas.draw_rect(Rect2(Vector2(x - 22.0, p.y - 12.0), Vector2(44.0, 10.0)), Color("3a3c3e"), true)
		canvas.draw_circle(Vector2(x - 12.0, p.y - 3.0), 4.0, Color("15181a"))
		canvas.draw_circle(Vector2(x + 12.0, p.y - 3.0), 4.0, Color("15181a"))
	var g := Rect2(Vector2(lx - 14.0, p.y - h - 16.0), Vector2(span + 28.0, 18.0))
	canvas.draw_rect(g, YELLOW, true)
	canvas.draw_rect(Rect2(g.position, Vector2(g.size.x, 3.0)), YELLOW.lightened(0.3), true)
	canvas.draw_rect(Rect2(Vector2(g.position.x, g.end.y - 4.0), Vector2(g.size.x, 4.0)), YELLOW.darkened(0.3), true)
	for ex: float in [g.position.x, g.end.x - 24.0]:
		for k in range(3):
			canvas.draw_rect(Rect2(Vector2(ex + float(k) * 8.0, g.position.y + 4.0), Vector2(4.0, 10.0)), Color("15181a"), true)
	var hx := roundf(lerpf(lx + 40.0, rx - 40.0, 0.5 + 0.5 * sin(t * 0.18)))
	var hook_y := roundf(g.end.y + 30.0 + (0.5 + 0.5 * sin(t * 0.33)) * (h * 0.45))
	canvas.draw_rect(Rect2(Vector2(hx - 16.0, g.end.y), Vector2(32.0, 12.0)), Color("4a5157"), true)
	canvas.draw_line(Vector2(hx - 4.0, g.end.y + 12.0), Vector2(hx - 4.0, hook_y), Color("2b2f33"), 1.0)
	canvas.draw_line(Vector2(hx + 4.0, g.end.y + 12.0), Vector2(hx + 4.0, hook_y), Color("2b2f33"), 1.0)
	canvas.draw_rect(Rect2(Vector2(hx - 8.0, hook_y), Vector2(16.0, 12.0)), YELLOW, true)
	canvas.draw_arc(Vector2(hx, hook_y + 18.0), 5.0, -PI * 0.2, PI * 1.1, 8, Color("3a3c3e"), 2.0)

## Immersion tank on the dealer's lot: lid up, hash boards standing in the
## blue dielectric fluid, a pump skid beside it.
static func draw_immersion(canvas: CanvasItem, base: Vector2, t: float, sd: int) -> void:
	var p := base.round()
	canvas.draw_rect(Rect2(p + Vector2(-42.0, -92.0), Vector2(84.0, 32.0)), Color("b9c2c8"), true)
	canvas.draw_rect(Rect2(p + Vector2(-42.0, -92.0), Vector2(84.0, 3.0)), Color("d8dfe3"), true)
	canvas.draw_rect(Rect2(p + Vector2(-38.0, -88.0), Vector2(76.0, 24.0)), Color("9aa5ab"), false, 1.0)
	var top := Rect2(p + Vector2(-46.0, -64.0), Vector2(92.0, 12.0))
	canvas.draw_rect(top, Color("c4cacf"), true)
	var fluid := top.grow(-2.0)
	canvas.draw_rect(fluid, Color("2b8fc4"), true)
	for k in range(9):
		canvas.draw_rect(Rect2(Vector2(roundf(fluid.position.x + 4.0 + float(k) * 9.5), fluid.position.y + 1.0), Vector2(3.0, fluid.size.y - 2.0)), Color("1a4f6e"), true)
	var sh := roundf(fmod(t * 20.0 + float(sd) * 13.0, fluid.size.x - 10.0))
	canvas.draw_rect(Rect2(Vector2(fluid.position.x + sh, fluid.position.y + 2.0), Vector2(8.0, 2.0)), Color(0.8, 0.95, 1.0, 0.7), true)
	var body := Rect2(p + Vector2(-46.0, -52.0), Vector2(92.0, 52.0))
	canvas.draw_rect(body, Color("e6eaed"), true)
	canvas.draw_rect(Rect2(Vector2(body.end.x - 8.0, body.position.y), Vector2(8.0, body.size.y)), Color("c4cacf"), true)
	canvas.draw_rect(Rect2(Vector2(body.position.x, body.position.y + 22.0), Vector2(body.size.x, 6.0)), Color("2f9fd6"), true)
	canvas.draw_rect(Rect2(Vector2(body.position.x, body.end.y - 4.0), Vector2(body.size.x, 4.0)), Color("8f969b"), true)
	canvas.draw_rect(Rect2(p + Vector2(52.0, -30.0), Vector2(26.0, 30.0)), Color("5a6066"), true)
	canvas.draw_rect(Rect2(p + Vector2(52.0, -30.0), Vector2(26.0, 3.0)), Color("7a8186"), true)
	canvas.draw_circle(p + Vector2(65.0, -17.0), 7.0, Color("2f9fd6"))
	canvas.draw_line(p + Vector2(52.0, -24.0), p + Vector2(46.0, -24.0), Color("8a8f92"), 3.0)

# ---------------------------------------------------------------------------
# Landmarks, rail and harbour
# ---------------------------------------------------------------------------

## Flood-light mast over the container yard.
static func draw_mast(canvas: CanvasItem, base: Vector2, t: float) -> void:
	var p := base.round()
	canvas.draw_rect(Rect2(p + Vector2(-8.0, -3.0), Vector2(30.0, 6.0)), SHADOW, true)
	canvas.draw_rect(Rect2(p + Vector2(-12.0, -8.0), Vector2(24.0, 8.0)), Color("8f918a"), true)
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(-5.0, -8.0), p + Vector2(5.0, -8.0), p + Vector2(2.0, -270.0), p + Vector2(-2.0, -270.0)]), Color("a7aeb2"))
	canvas.draw_rect(Rect2(p + Vector2(1.0, -270.0), Vector2(1.0, 262.0)), Color("7d868b"), true)
	var head := Rect2(p + Vector2(-26.0, -286.0), Vector2(52.0, 16.0))
	canvas.draw_rect(head, Color("3a3f44"), true)
	for k in range(4):
		canvas.draw_rect(Rect2(head.position + Vector2(3.0 + float(k) * 12.5, 3.0), Vector2(9.0, 9.0)), Color("fff3c4"), true)
	if fmod(t, 2.0) < 0.3:
		canvas.draw_circle(p + Vector2(0.0, -292.0), 3.0, Color("ff3b2a"))

## Harbour light on the breakwater: striped tower, gallery, lantern and a
## beam sweeping across the water.
static func draw_lighthouse(canvas: CanvasItem, base: Vector2, t: float) -> void:
	var p := base.round()
	var h := 170.0
	var a := t * 1.1
	var lamp := p + Vector2(0.0, -h - 18.0)
	var dir := Vector2(cos(a), sin(a) * 0.35)
	var spread := Vector2(-dir.y, dir.x) * 34.0
	var beam := PackedVector2Array([lamp, lamp + dir * 300.0 + spread, lamp + dir * 300.0 - spread])
	var beam_col := Color(1.0, 0.95, 0.7, 0.10 + 0.08 * absf(cos(a)))
	if sin(a) < 0.0:
		canvas.draw_colored_polygon(beam, beam_col)
	# The tower mirrored in the harbour on this side of the breakwater.
	WaterArt.reflect(canvas, p.x - 19.0, p.x + 19.0, p.y + 14.0,
		[[Color("6d6f6a"), 10.0], [Color("c8402e"), 28.0], [Color("f2f0ea"), 28.0], [Color("c8402e"), 28.0], [Color("f2f0ea"), 28.0], [Color("c8402e"), 28.0]], t, 0.50)
	# Rocks of the breakwater at its foot.
	for k in range(7):
		var hk := _hash(k, 5, 47)
		canvas.draw_circle(p + Vector2(float(hk % 90) - 45.0, float((hk / 90) % 10) - 2.0), 9.0 + float(hk % 6), Color("6d6f6a") if k % 2 == 0 else Color("8a8c86"))
	for k in range(6):
		var y0 := p.y - h * float(k) / 6.0
		var y1 := p.y - h * float(k + 1) / 6.0
		var w0 := lerpf(46.0, 30.0, float(k) / 6.0)
		var w1 := lerpf(46.0, 30.0, float(k + 1) / 6.0)
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(p.x - w0 * 0.5, y0), Vector2(p.x + w0 * 0.5, y0), Vector2(p.x + w1 * 0.5, y1), Vector2(p.x - w1 * 0.5, y1)]), Color("c8402e") if k % 2 == 0 else Color("f2f0ea"))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(p.x + 10.0, p.y), Vector2(p.x + 23.0, p.y), Vector2(p.x + 15.0, p.y - h), Vector2(p.x + 7.0, p.y - h)]), Color(0.0, 0.0, 0.0, 0.16))
	canvas.draw_rect(Rect2(Vector2(p.x - 6.0, p.y - 26.0), Vector2(12.0, 26.0)), Color("3a3f44"), true)
	canvas.draw_rect(Rect2(Vector2(p.x - 3.0, p.y - 98.0), Vector2(6.0, 9.0)), Color("27384a"), true)
	canvas.draw_rect(Rect2(Vector2(p.x - 24.0, p.y - h - 6.0), Vector2(48.0, 6.0)), Color("2b2f33"), true)
	canvas.draw_rect(Rect2(Vector2(p.x - 24.0, p.y - h - 16.0), Vector2(48.0, 2.0)), Color("2b2f33"), true)
	var lantern := Rect2(Vector2(p.x - 13.0, p.y - h - 32.0), Vector2(26.0, 26.0))
	canvas.draw_circle(lantern.get_center(), 22.0, Color(1.0, 0.9, 0.55, 0.18))
	canvas.draw_rect(lantern, Color("ffe9a0"), true)
	for mx: float in [lantern.position.x + 8.0, lantern.position.x + 17.0]:
		canvas.draw_rect(Rect2(Vector2(mx, lantern.position.y), Vector2(2.0, lantern.size.y)), Color("2b2f33"), true)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(p.x - 16.0, lantern.position.y), Vector2(p.x + 16.0, lantern.position.y), Vector2(p.x, lantern.position.y - 16.0)]), Color("c8402e"))
	canvas.draw_rect(Rect2(Vector2(p.x - 1.0, lantern.position.y - 24.0), Vector2(2.0, 9.0)), Color("2b2f33"), true)
	if sin(a) >= 0.0:
		canvas.draw_colored_polygon(beam, beam_col)

## Flat wagons with boxes on the quay rail. base = ground centre of the first.
static func draw_wagons(canvas: CanvasItem, base: Vector2, count: int, sd: int) -> void:
	var p := base.round()
	for k in range(count):
		var cx := p.x + float(k) * 136.0
		canvas.draw_rect(Rect2(Vector2(cx - 60.0, p.y - 2.0), Vector2(128.0, 6.0)), SHADOW, true)
		canvas.draw_rect(Rect2(Vector2(cx - 64.0, p.y - 20.0), Vector2(128.0, 6.0)), Color("4a3f36"), true)
		canvas.draw_rect(Rect2(Vector2(cx + 64.0, p.y - 18.0), Vector2(8.0, 3.0)), Color("2b2f33"), true)
		for bx: float in [cx - 44.0, cx + 44.0]:
			canvas.draw_rect(Rect2(Vector2(bx - 16.0, p.y - 14.0), Vector2(32.0, 6.0)), Color("2b2f33"), true)
			canvas.draw_circle(Vector2(bx - 9.0, p.y - 6.0), 6.0, Color("15181a"))
			canvas.draw_circle(Vector2(bx + 9.0, p.y - 6.0), 6.0, Color("15181a"))
		if _hash(k, sd, 4) % 5 != 0:
			var col := box_color(k, 3, sd)
			box_face(canvas, Rect2(Vector2(cx - BOX_W * 0.5, p.y - 20.0 - BOX_H), Vector2(BOX_W, BOX_H)), col)
			box_roof(canvas, Rect2(Vector2(cx - BOX_W * 0.5, p.y - 20.0 - BOX_H - 8.0), Vector2(BOX_W, 8.0)), col)

static func draw_buoy(canvas: CanvasItem, base: Vector2, red: bool, t: float) -> void:
	var p := (base + Vector2(0.0, sin(t * 1.6 + base.x * 0.01) * 2.0)).round()
	var col := Color("c8402e") if red else Color("2f8a4a")
	WaterArt.reflect(canvas, p.x - 9.0, p.x + 9.0, p.y, [[col, 12.0], [Color("f2f0ea"), 4.0], [col, 16.0]], t + base.x, 0.55)
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(-11.0, 0.0), p + Vector2(11.0, 0.0), p + Vector2(5.0, -26.0), p + Vector2(-5.0, -26.0)]), col)
	canvas.draw_rect(Rect2(p + Vector2(-9.0, -12.0), Vector2(18.0, 4.0)), Color("f2f0ea"), true)
	canvas.draw_rect(Rect2(p + Vector2(-2.0, -34.0), Vector2(4.0, 8.0)), Color("3a3f44"), true)
	if fmod(t + base.x * 0.003, 2.4) < 0.4:
		canvas.draw_circle(p + Vector2(0.0, -36.0), 3.0, Color("ff6a5a") if red else Color("6aff8a"))

## Harbour tug: red hull, tyre fenders, white wheelhouse.
static func draw_tug(canvas: CanvasItem, base: Vector2, t: float) -> void:
	var p := base.round() + Vector2(0.0, roundf(sin(t * 1.2) * 1.5))
	WaterArt.reflect(canvas, p.x - 62.0, p.x + 56.0, p.y, [[Color("c8402e"), 28.0], [Color("2b2f33"), 8.0], [Color("1f3a4e"), 16.0]], t, 0.58)
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(-70.0, -30.0), p + Vector2(72.0, -36.0), p + Vector2(56.0, 0.0), p + Vector2(-62.0, 0.0)]), Color("c8402e"))
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(-70.0, -30.0), p + Vector2(72.0, -36.0), p + Vector2(70.0, -28.0), p + Vector2(-69.0, -22.0)]), Color("2b2f33"))
	for k in range(4):
		canvas.draw_circle(p + Vector2(38.0 + float(k) * 8.0, -16.0 + float(k) * 2.0), 5.0, Color("15181a"))
	var wh := Rect2(p + Vector2(-26.0, -72.0), Vector2(46.0, 40.0))
	canvas.draw_rect(wh, Color("eef0ee"), true)
	canvas.draw_rect(Rect2(wh.position + Vector2(4.0, 8.0), Vector2(38.0, 10.0)), Color("1c3a52"), true)
	canvas.draw_rect(Rect2(wh.position + Vector2(-3.0, -4.0), Vector2(52.0, 5.0)), Color("2b2f33"), true)
	canvas.draw_rect(Rect2(p + Vector2(-44.0, -60.0), Vector2(12.0, 28.0)), Color("ff7a1a"), true)
	canvas.draw_rect(Rect2(p + Vector2(-44.0, -60.0), Vector2(12.0, 5.0)), Color("15181a"), true)
	canvas.draw_rect(Rect2(p + Vector2(-2.0, -92.0), Vector2(3.0, 20.0)), Color("d8dcdc"), true)
	WaterArt.slap(canvas, p.x - 62.0, p.x + 56.0, p.y - 1.0, t, 5)

## A few gulls wheeling over the harbour.
static func draw_gulls(canvas: CanvasItem, center: Vector2, t: float, sd: int) -> void:
	for k in range(4):
		var hk := _hash(k, sd, 31)
		var a := t * (0.2 + float(hk % 10) * 0.02) + float(k) * 1.7
		var c := (center + Vector2(cos(a) * (180.0 + float(hk % 90)), sin(a) * (60.0 + float(hk % 40)))).round()
		var flap := sin(t * 6.0 + float(k)) * 5.0
		canvas.draw_line(c, c + Vector2(-10.0, -4.0 - flap), Color("f4f6f6"), 2.0)
		canvas.draw_line(c, c + Vector2(10.0, -4.0 - flap), Color("f4f6f6"), 2.0)
		canvas.draw_rect(Rect2(c + Vector2(-1.0, -1.0), Vector2(3.0, 3.0)), Color("d8dcdc"), true)

## Terminal gatehouse with a striped barrier arm that lifts now and then.
## arm < 0 reaches left across the gate lane.
static func draw_booth(canvas: CanvasItem, base: Vector2, arm: float, t: float) -> void:
	var p := base.round()
	var dir := -1.0 if arm < 0.0 else 1.0
	var pivot := p + Vector2(dir * 32.0, -26.0)
	var lift := clampf(sin(t * 0.5) * 3.0, 0.0, 1.0)
	var ang := -lift * 1.25
	var tip := pivot + Vector2(cos(ang) * dir, sin(ang)) * absf(arm)
	var segs := int(absf(arm) / 16.0)
	for k in range(segs):
		canvas.draw_line(pivot.lerp(tip, float(k) / float(segs)), pivot.lerp(tip, float(k + 1) / float(segs)), Color("d6463a") if k % 2 == 0 else Color("f2f0ea"), 4.0)
	canvas.draw_rect(Rect2(pivot + Vector2(-5.0, 0.0), Vector2(10.0, 26.0)), Color("3a3f44"), true)
	canvas.draw_rect(Rect2(pivot + Vector2(-5.0, 0.0), Vector2(10.0, 4.0)), YELLOW, true)
	var b := Rect2(p + Vector2(-24.0, -62.0), Vector2(48.0, 62.0))
	canvas.draw_rect(b, Color("e6e6e0"), true)
	canvas.draw_rect(Rect2(b.position + Vector2(4.0, 12.0), Vector2(40.0, 18.0)), Color("27384a"), true)
	canvas.draw_rect(Rect2(b.position + Vector2(4.0, 12.0), Vector2(40.0, 4.0)), Color("6d8aa3"), true)
	canvas.draw_rect(Rect2(b.position + Vector2(-4.0, -6.0), Vector2(56.0, 8.0)), Color("2a5d8f"), true)
	canvas.draw_rect(Rect2(Vector2(b.end.x - 6.0, b.position.y), Vector2(6.0, b.size.y)), Color("c4c6c0"), true)
	canvas.draw_rect(Rect2(b.position + Vector2(14.0, 36.0), Vector2(16.0, 26.0)), Color("3d5d75"), true)
