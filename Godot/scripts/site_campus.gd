extends RefCounted

# v0.194 Frontier mining campuses: what a site looks like at every size.
#
# Sizes are in world px on the same scale as HQ City, which draws a partner
# office 228 px wide and a person 80 x 120:
#   1 MW air container ......... one 40 ft box, 104 px, louvered sides
#   2.5 MW hydro container ..... the same box with its blue dry-cooler bank
#   5 MW steel shed ............ 190 px shed with roof exhaust fans
#   10 MW container pod ........ four hydro boxes stacked two high + transformer
#   25 MW mining hall .......... 230 px, an HQ partner office
#   50 MW pod row .............. twelve stacked boxes, two deep, two transformers
#   100 MW hall ................ 300 px, an HQ main building
#   500 MW mega-hall ........... 480 px, twice an HQ office
# Modular capacity arrives one unit at a time and mines as soon as it lands;
# a hall is bought whole and builds on site: foundation, steel frame under a
# tower crane, then cladding, and mines nothing until it is finished.
# The substation grows with the grid limit (pad transformer -> 765 kV yard)
# and the office with the site (trailer -> ops building -> ops centre).
# The fenced, gravelled compound spreads out from the corner nearest the
# crossroads: a 1 MW site is one box beside a trailer, a 10 GW site fills the
# whole claim. Only if a site outgrows its land does everything on it shrink
# together (never below 42%), so nothing is ever hidden.

const Sites = preload("res://scripts/site_modules.gd")
const FacilitySheet = preload("res://scripts/facility_building_sheet.gd")
const Night = preload("res://scripts/region_night.gd")
const FACILITY_TEX: Texture2D = preload("res://art/buildings/facility_buildings_sheet.svg")
const HALL_TEX: Texture2D = preload("res://art/buildings/modular_mining_hall_atlas.png")
const BOX_TEX: Texture2D = preload("res://art/energy/dry_cooler_atlas.png")
const EHOUSE_TEX: Texture2D = preload("res://art/energy/electrical_substation_atlas.png")
const KVA_TEX: Texture2D = preload("res://art/electrical/kva_transformer_atlas.png")

# Content bounds of each sprite in its atlas.
const SRC_AIR_BOX := Rect2(229.0, 293.0, 213.0, 150.0)
const SRC_HYDRO_BOX := Rect2(5.0, 293.0, 213.0, 150.0)
const SRC_HALL_25 := Rect2(4.0, 273.0, 286.0, 225.0)
const SRC_HALL_100 := Rect2(301.0, 278.0, 282.0, 221.0)
const SRC_HALL_500 := Rect2(301.0, 29.0, 282.0, 220.0)
const SRC_TRAILER := Rect2(11.0, 270.0, 154.0, 76.0)
const SRC_EHOUSE := Rect2(9.0, 97.0, 158.0, 73.0)
const SRC_KVA: Array = [Rect2(6.0, 14.0, 83.0, 79.0), Rect2(102.0, 14.0, 83.0, 79.0)]

const BOX := Vector2(104.0, 73.0)
const STACK := 56.0        # a stacked box sits this far above the one below
const KVA_W := 66.0
const POD_ROW_STEP := 44.0 # back row of a pod row sits this far up
const SIZES := {
	"container": Vector2(104.0, 73.0),
	"hydro": Vector2(134.0, 73.0),
	"shed": Vector2(190.0, 128.0),
	"pod": Vector2(282.0, 129.0),
	"hall25": Vector2(230.0, 181.0),
	"podrow": Vector2(392.0, 173.0),
	"hall100": Vector2(300.0, 235.0),
	"mega": Vector2(480.0, 374.0),
}
const OFFICE_SIZES := {"trailer": Vector2(150.0, 74.0), "ops": Vector2(228.0, 182.0), "center": Vector2(280.0, 224.0)}
## Substation yard per grid step: 10 MW, 69 kV, 138 kV, 345 kV, double bank, 765 kV.
const SUB_SIZES: Array = [Vector2(160.0, 110.0), Vector2(260.0, 150.0), Vector2(350.0, 176.0), Vector2(440.0, 200.0), Vector2(560.0, 218.0), Vector2(680.0, 240.0)]
const SUB_TRANSFORMERS: Array = [1, 2, 3, 4, 6, 8]
const SUB_NAMES: Array = ["12 kV service", "69 kV", "138 kV", "345 kV", "345 kV double bank", "765 kV yard"]

const GAP := 22.0
const LANE := 52.0
const TOP_GAP := 14.0
const SPINE := 56.0
const FENCE_PAD := 26.0
const MIN_SCALE := 0.42

## Laydown-yard clutter that fills spare gravel at the end of rows.
const LAYDOWN_KINDS: Array = ["drums", "pipes", "truck", "porta", "pallets"]
const LAYDOWN_SIZES := {
	"drums": Vector2(96.0, 44.0),
	"pipes": Vector2(132.0, 36.0),
	"truck": Vector2(150.0, 58.0),
	"porta": Vector2(74.0, 60.0),
	"pallets": Vector2(100.0, 46.0),
}

## Height of a site sign's posts below its board.
const SIGN_POST := 42.0

const GRAVEL := Color("8d8e86")
const LANE_DIRT := Color("7b7a70")
const CONCRETE := Color("a9aba3")
const HASH_ORANGE := Color("ff7a1a")

static var _gravel_tex: Texture2D

# ---------------------------------------------------------------------------
# What each purchase looks like
# ---------------------------------------------------------------------------

static func kind_for(module: Dictionary) -> String:
	var mw := float(module.get("mw", 1.0))
	if String(module.get("style", "modular")) == "hall":
		if mw <= 5.5:
			return "shed"
		if mw <= 30.0:
			return "hall25"
		if mw <= 120.0:
			return "hall100"
		return "mega"
	if mw <= 1.5:
		return "container"
	if mw <= 3.0:
		return "hydro"
	if mw <= 12.0:
		return "pod"
	return "podrow"

static func office_kind(total_mw: float) -> String:
	if total_mw >= 1000.0:
		return "center"
	if total_mw >= 100.0:
		return "ops"
	return "trailer"

static func substation_level(limit_mw: float) -> int:
	var level := 0
	for i in range(Sites.GRID_STEPS.size()):
		if limit_mw >= float(Sites.GRID_STEPS[i]["limit_mw"]) - 0.01:
			level = i + 1
	return clampi(level, 0, SUB_SIZES.size() - 1)

## 0..1 build progress; 1 when the module is finished.
static func progress(module: Dictionary, arctic: bool) -> float:
	var left := float(module.get("days_left", 0.0))
	if left <= 0.0:
		return 1.0
	var o: Dictionary = Sites.option(int(module.get("tier", 0)), String(module.get("style", "modular")))
	var total := float(o.get("days", 30.0)) * (1.2 if arctic else 1.0)
	return clampf(1.0 - left / maxf(total, 1.0), 0.0, 0.99)

# ---------------------------------------------------------------------------
# Laying out a site
# ---------------------------------------------------------------------------

## Lay out a claimed site inside its plot. su/sv point away from the
## crossroads (+1 east/south, -1 west/north); the compound starts at the plot
## corner nearest the crossroads. Rows run along the main road and are
## filled one class at a time, so containers sit with containers and halls
## with halls. Returns placed items, ground rects, fence and collision.
static func plan(site: Dictionary, plot: Rect2, su: float, sv: float, arctic: bool) -> Dictionary:
	if not bool(site.get("claimed", false)):
		return {"claimed": false}
	var modules: Array = site.get("modules", [])
	var total := 0.0
	for m in modules:
		total += float((m as Dictionary).get("mw", 0.0))
	var s := 1.0
	var out: Dictionary = {}
	for _attempt in range(16):
		out = _pack(modules, plot, su, sv, s, total, float(site.get("grid_limit_mw", Sites.STARTING_GRID_LIMIT_MW)), arctic)
		if bool(out["fits"]) or s <= MIN_SCALE:
			break
		s = maxf(MIN_SCALE, s * clampf(sqrt(plot.size.y / float(out["v_end"])), 0.82, 0.97))
	out["claimed"] = true
	out["total_mw"] = total
	return out

static func _pack(modules: Array, plot: Rect2, su: float, sv: float, s: float, total_mw: float, grid_limit: float, arctic: bool) -> Dictionary:
	var origin := Vector2(plot.position.x if su > 0.0 else plot.end.x, plot.position.y if sv > 0.0 else plot.end.y)
	var length := plot.size.x
	var gap := roundf(GAP * s)
	var lane := roundf(LANE * maxf(s, 0.75))
	var top := roundf(TOP_GAP * s)
	var spine := roundf(SPINE * maxf(s, 0.8))
	var u0 := spine + roundf(18.0 * s)
	var okind := office_kind(total_mw)
	var osize: Vector2 = (OFFICE_SIZES[okind] * s).round()
	var level := substation_level(grid_limit)
	var ssize: Vector2 = (SUB_SIZES[level] * s).round()
	var between := roundf(34.0 * s)
	var zone_w := osize.x + between + ssize.x
	var zone_h := maxf(osize.y, ssize.y) + lane + top
	var items: Array = []
	items.append(_place(origin, su, sv, u0, 0.0, zone_h, lane, osize, {"kind": okind, "progress": 1.0, "s": s}))
	items.append(_place(origin, su, sv, u0 + osize.x + between, 0.0, zone_h, lane, ssize, {"kind": "substation", "level": level, "progress": 1.0, "s": s}))
	var rows: Array = []
	var v_end := 0.0
	var max_u := u0 + zone_w
	for j in range(modules.size()):
		var m: Dictionary = modules[j]
		var kind := kind_for(m)
		var size: Vector2 = (SIZES[kind] * s).round()
		var row: Dictionary = {}
		for r in rows:
			if String(r["kind"]) == kind and float(r["used"]) + size.x <= length - 10.0:
				row = r
				break
		if row.is_empty():
			var v0 := v_end
			var start := u0
			if v0 < zone_h:
				start = u0 + zone_w + gap * 2.0
				if start + size.x > length - 10.0:
					v0 = zone_h
					start = u0
			row = {"kind": kind, "v0": v0, "h": size.y + lane + top, "used": start}
			rows.append(row)
			v_end = maxf(v_end, v0 + float(row["h"]))
		var u := float(row["used"])
		items.append(_place(origin, su, sv, u, float(row["v0"]), float(row["h"]), lane, size,
			{"kind": kind, "module": j, "mw": float(m.get("mw", 0.0)), "progress": progress(m, arctic), "s": s}))
		row["used"] = u + size.x + gap
		max_u = maxf(max_u, u + size.x)
	v_end = maxf(v_end, zone_h)
	# Ground: service lanes in front of every row, the spine road along the
	# crossroads side, the drive out to the main road and a pad per module.
	var lanes: Array = []
	var zone_bottom := _row_bottom(origin, sv, 0.0, zone_h)
	lanes.append(_span(origin, su, spine, u0 + zone_w + gap, zone_bottom - lane, lane))
	for r in rows:
		var yb := _row_bottom(origin, sv, float(r["v0"]), float(r["h"]))
		lanes.append(_span(origin, su, spine, float(r["used"]) - gap, yb - lane, lane))
	var spine_rect := _span(origin, su, 0.0, spine, origin.y if sv > 0.0 else origin.y - v_end, v_end)
	var road_gap := 112.0
	var drive := _span(origin, su, 0.0, spine, origin.y - road_gap if sv > 0.0 else origin.y, road_gap)
	var pads: Array = []
	for it in items:
		var r: Rect2 = it["rect"]
		var depth := roundf(r.size.y * (0.5 if String(it["kind"]) in ["container", "hydro", "pod", "podrow"] else 0.42))
		pads.append(Rect2(Vector2(r.position.x - roundf(6.0 * s), float(it["foot"]) - depth), Vector2(r.size.x + roundf(12.0 * s), depth + roundf(8.0 * s))))
	# Laydown yard: cable drums, pipe, trucks and site toilets on the spare
	# gravel at the end of short rows, so a big campus never looks empty.
	for ri in range(rows.size()):
		var row: Dictionary = rows[ri]
		var room := float(row["h"]) - lane - top
		var u := float(row["used"]) + gap * 2.0
		for n in range(3):
			var variant := String(LAYDOWN_KINDS[_hash(ri, n, 17) % LAYDOWN_KINDS.size()])
			var ls: Vector2 = (LAYDOWN_SIZES[variant] * s).round()
			ls.y = minf(ls.y, room)
			if u + ls.x > max_u - 4.0:
				break
			items.append(_place(origin, su, sv, u, float(row["v0"]), float(row["h"]), lane, ls, {"kind": "laydown", "variant": variant, "progress": 1.0, "s": s}))
			u += ls.x + gap * 3.0 + float(_hash(ri, n, 5) % 3) * roundf(36.0 * s)
	# Fence around everything, with a gate where the drive comes in.
	var pad := roundf(FENCE_PAD * maxf(s, 0.8))
	var near_x := origin.x
	var far_x := origin.x + su * (max_u + pad)
	var near_y := origin.y
	var far_y := origin.y + sv * (v_end + pad)
	var dev := Rect2(Vector2(minf(near_x - su * pad, far_x), minf(near_y - sv * pad, far_y)), Vector2(absf(far_x - near_x) + pad, absf(far_y - near_y) + pad))
	dev = dev.intersection(plot.grow(pad + 4.0))
	var gate := Rect2(Vector2(spine_rect.position.x - 14.0, (dev.end.y if sv < 0.0 else dev.position.y) - 10.0), Vector2(spine_rect.size.x + 28.0, 20.0))
	var fence := _fence_segments(dev, gate, sv)
	var solids: Array = []
	for it in items:
		solids.append(_solid(it))
	for seg in fence:
		var a: Vector2 = seg["a"]
		var b: Vector2 = seg["b"]
		if is_equal_approx(a.y, b.y):
			solids.append(Rect2(Vector2(minf(a.x, b.x), a.y - 6.0), Vector2(absf(b.x - a.x), 8.0)))
		else:
			solids.append(Rect2(Vector2(a.x - 4.0, minf(a.y, b.y)), Vector2(8.0, absf(b.y - a.y))))
	return {"fits": v_end <= plot.size.y, "v_end": v_end, "scale": s, "items": items, "lanes": lanes, "pads": pads,
		"spine": spine_rect, "drive": drive, "dev": dev, "gate": gate, "fence": fence, "solids": solids,
		"origin": origin, "big": total_mw >= 1000.0, "level": level, "office": okind}

static func _row_bottom(origin: Vector2, sv: float, v0: float, row_h: float) -> float:
	return origin.y + v0 + row_h if sv > 0.0 else origin.y - v0

static func _place(origin: Vector2, su: float, sv: float, u: float, v0: float, row_h: float, lane: float, size: Vector2, info: Dictionary) -> Dictionary:
	var foot := roundf(_row_bottom(origin, sv, v0, row_h) - lane)
	var x := origin.x + u if su > 0.0 else origin.x - u - size.x
	info["rect"] = Rect2(Vector2(roundf(x), foot - size.y), size)
	info["foot"] = foot
	return info

## World rect for u in [u_from, u_to] at a given y and height.
static func _span(origin: Vector2, su: float, u_from: float, u_to: float, y: float, h: float) -> Rect2:
	var xa := origin.x + su * u_from
	var xb := origin.x + su * u_to
	return Rect2(Vector2(roundf(minf(xa, xb)), roundf(y)), Vector2(roundf(absf(xb - xa)), roundf(h)))

static func _fence_segments(dev: Rect2, gate: Rect2, sv: float) -> Array:
	var segs: Array = []
	var road_y := dev.end.y if sv < 0.0 else dev.position.y
	var back_y := dev.position.y if sv < 0.0 else dev.end.y
	segs.append({"a": Vector2(dev.position.x, back_y), "b": Vector2(dev.end.x, back_y)})
	if gate.position.x > dev.position.x + 4.0:
		segs.append({"a": Vector2(dev.position.x, road_y), "b": Vector2(gate.position.x, road_y)})
	if gate.end.x < dev.end.x - 4.0:
		segs.append({"a": Vector2(gate.end.x, road_y), "b": Vector2(dev.end.x, road_y)})
	segs.append({"a": Vector2(dev.position.x, dev.position.y), "b": Vector2(dev.position.x, dev.end.y)})
	segs.append({"a": Vector2(dev.end.x, dev.position.y), "b": Vector2(dev.end.x, dev.end.y)})
	return segs

## Collision: the lower part of each sprite, so the player walks behind roofs.
static func _solid(it: Dictionary) -> Rect2:
	var r: Rect2 = it["rect"]
	var foot := float(it["foot"])
	var kind := String(it["kind"])
	var frac := 0.5
	if kind == "substation":
		frac = 0.68
	elif kind in ["ops", "center"]:
		frac = 0.5
	var inset := 4.0 if kind != "ops" and kind != "center" else r.size.x * 0.1
	return Rect2(Vector2(r.position.x + inset, foot - r.size.y * frac), Vector2(r.size.x - inset * 2.0, r.size.y * frac - 4.0))

## Short paths workers pace along: each service lane.
static func worker_paths(p: Dictionary) -> Array:
	var out: Array = []
	for l in p.get("lanes", []):
		var r: Rect2 = l
		if r.size.x < 120.0:
			continue
		var y := r.get_center().y + 6.0
		out.append([Vector2(r.position.x + 30.0, y), Vector2(r.end.x - 30.0, y)])
	return out

# ---------------------------------------------------------------------------
# Drawing: ground
# ---------------------------------------------------------------------------

static func gravel_texture() -> Texture2D:
	if _gravel_tex == null:
		var img := Image.create_empty(96, 96, false, Image.FORMAT_RGBA8)
		img.fill(GRAVEL)
		for i in range(420):
			var h := _hash(i, 31, 7)
			var p := Vector2i((h % 48) * 2, ((h / 48) % 48) * 2)
			var c := Color("777870") if h % 5 < 3 else Color("a9aaa1")
			if h % 41 == 0:
				c = Color("6a6b64")
			img.fill_rect(Rect2i(p, Vector2i(2, 2)), c)
		_gravel_tex = ImageTexture.create_from_image(img)
	return _gravel_tex

static func _hash(x: int, y: int, salt: int = 0) -> int:
	var h := x * 374761393 + y * 668265263 + salt * 2246822519
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))

## Gravel compound, roads, lanes and concrete pads (drawn before shadows).
static func draw_ground(canvas: CanvasItem, p: Dictionary) -> void:
	var dev: Rect2 = p["dev"]
	canvas.draw_rect(dev.grow(4.0), Color(0.0, 0.0, 0.0, 0.10), true)
	canvas.draw_texture_rect(gravel_texture(), dev, true)
	var road_col := Color("43484b") if bool(p.get("big", false)) else LANE_DIRT
	for r in [p["drive"], p["spine"]]:
		var rr: Rect2 = r
		canvas.draw_rect(rr, road_col, true)
		canvas.draw_rect(Rect2(rr.position, Vector2(2.0, rr.size.y)), road_col.lightened(0.15), true)
		canvas.draw_rect(Rect2(Vector2(rr.end.x - 2.0, rr.position.y), Vector2(2.0, rr.size.y)), road_col.darkened(0.25), true)
		# Tyre tracks.
		for k in [0.3, 0.7]:
			canvas.draw_rect(Rect2(Vector2(roundf(rr.position.x + rr.size.x * k) - 3.0, rr.position.y), Vector2(6.0, rr.size.y)), road_col.darkened(0.12), true)
	for l in p["lanes"]:
		var lr: Rect2 = l
		canvas.draw_rect(lr, LANE_DIRT, true)
		canvas.draw_rect(Rect2(lr.position, Vector2(lr.size.x, 2.0)), LANE_DIRT.darkened(0.2), true)
		for k in [0.32, 0.68]:
			canvas.draw_rect(Rect2(Vector2(lr.position.x, roundf(lr.position.y + lr.size.y * k) - 2.0), Vector2(lr.size.x, 4.0)), LANE_DIRT.darkened(0.1), true)
	for pd in p["pads"]:
		var pr: Rect2 = pd
		canvas.draw_rect(pr, CONCRETE, true)
		canvas.draw_rect(Rect2(pr.position, Vector2(pr.size.x, 2.0)), CONCRETE.lightened(0.15), true)
		canvas.draw_rect(Rect2(Vector2(pr.position.x, pr.end.y - 2.0), Vector2(pr.size.x, 2.0)), CONCRETE.darkened(0.25), true)
	# Substation yards are crushed stone, a shade lighter than the compound.
	for it in p["items"]:
		if String(it["kind"]) == "substation":
			var r: Rect2 = it["rect"]
			var yard := Rect2(Vector2(r.position.x, float(it["foot"]) - r.size.y * 0.66), Vector2(r.size.x, r.size.y * 0.66))
			canvas.draw_rect(yard, Color("a3a49c"), true)
			canvas.draw_rect(Rect2(yard.position, Vector2(yard.size.x, 2.0)), Color("8a8b84"), true)

static func draw_shadow(canvas: CanvasItem, it: Dictionary) -> void:
	var r: Rect2 = it["rect"]
	var foot := float(it["foot"])
	var s := float(it.get("s", 1.0))
	var prog := float(it.get("progress", 1.0))
	if prog < 0.25 and String(it["kind"]) in ["shed", "hall25", "hall100", "mega"]:
		return
	var roof := r.position.y + r.size.y * 0.32
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(r.end.x - 2.0, roof),
		Vector2(r.end.x + 14.0 * s, roof + 10.0 * s),
		Vector2(r.end.x + 14.0 * s, foot + 5.0 * s),
		Vector2(r.position.x + 12.0 * s, foot + 5.0 * s),
		Vector2(r.position.x + 4.0, foot - 2.0),
		Vector2(r.end.x - 2.0, foot - 2.0),
	]), Color(0.05, 0.09, 0.06, 0.26))

# ---------------------------------------------------------------------------
# Drawing: standing objects
# ---------------------------------------------------------------------------

static func draw_item(canvas: CanvasItem, it: Dictionary, font: Font, t: float) -> void:
	var r: Rect2 = it["rect"]
	var foot := float(it["foot"])
	var s := float(it.get("s", 1.0))
	var prog := float(it.get("progress", 1.0))
	match String(it["kind"]):
		"container":
			_draw_unit_box(canvas, r, foot, s, prog, false, t)
		"hydro":
			_draw_hydro(canvas, r, foot, s, prog, t)
		"pod":
			_draw_pod(canvas, r, foot, s, prog, t, 1)
		"podrow":
			_draw_pod(canvas, r, foot, s, prog, t, 2)
		"shed":
			_draw_hall(canvas, r, foot, s, prog, t, Rect2(), font)
		"hall25":
			_draw_hall(canvas, r, foot, s, prog, t, SRC_HALL_25, font)
		"hall100":
			_draw_hall(canvas, r, foot, s, prog, t, SRC_HALL_100, font)
		"mega":
			_draw_hall(canvas, r, foot, s, prog, t, SRC_HALL_500, font)
		"trailer":
			_draw_trailer(canvas, r, foot, s)
		"ops":
			canvas.draw_texture_rect_region(FACILITY_TEX, r, FacilitySheet.frame_rect(FacilitySheet.FRAME_PARTNER_OFFICE))
		"center":
			canvas.draw_texture_rect_region(FACILITY_TEX, r, FacilitySheet.frame_rect(FacilitySheet.FRAME_COMMAND_CENTER))
		"substation":
			_draw_substation(canvas, r, foot, s, int(it.get("level", 0)), t)
		"laydown":
			_draw_laydown(canvas, r, foot, s, String(it.get("variant", "drums")))
	if Night.on():
		Night.site_item(canvas, it, t, {"hall25": SRC_HALL_25, "hall100": SRC_HALL_100}.get(String(it["kind"]), SRC_HALL_500))

static func _draw_laydown(canvas: CanvasItem, r: Rect2, foot: float, s: float, variant: String) -> void:
	match variant:
		"drums":
			# Cable drums standing on edge; the middle one wound in orange.
			var rad := roundf(r.size.y * 0.5)
			for k in range(3):
				var c := Vector2(roundf(r.position.x + rad + float(k) * (r.size.x - rad * 2.0) * 0.5), foot - rad)
				canvas.draw_circle(c, rad, Color("5e3f24"))
				canvas.draw_circle(c, rad - maxf(2.0, 3.0 * s), Color("8f6438"))
				canvas.draw_circle(c, rad * 0.62, Color("c2541c") if k == 1 else Color("23272a"))
				canvas.draw_circle(c, rad * 0.24, Color("b48a5a"))
				canvas.draw_rect(Rect2(c - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color("3a2a1a"), true)
		"pipes":
			# Steel pipe stacked on timber sleepers, red-banded ends.
			var sh := maxf(4.0, roundf(6.0 * s))
			for sx in [r.position.x + roundf(12.0 * s), r.end.x - roundf(20.0 * s)]:
				canvas.draw_rect(Rect2(Vector2(sx, foot - sh), Vector2(maxf(5.0, roundf(8.0 * s)), sh)), Color("5a4028"), true)
			var pd := maxf(6.0, roundf(r.size.y * 0.27))
			for layer in range(3):
				var inset := float(layer) * pd * 0.5
				var y := foot - sh - pd * float(layer + 1)
				var bar := Rect2(Vector2(r.position.x + inset, y), Vector2(r.size.x - inset * 2.0, pd - 1.0))
				canvas.draw_rect(bar, Color("8e979a"), true)
				canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x, 2.0)), Color("c9d0d2"), true)
				canvas.draw_rect(Rect2(Vector2(bar.position.x, bar.end.y - 2.0), Vector2(bar.size.x, 2.0)), Color("5d6568"), true)
				canvas.draw_rect(Rect2(Vector2(bar.end.x - roundf(10.0 * s), y), Vector2(maxf(3.0, roundf(4.0 * s)), pd - 1.0)), Color("b8402a"), true)
				canvas.draw_circle(Vector2(bar.end.x, y + pd * 0.5), pd * 0.5, Color("6f787b"))
				canvas.draw_circle(Vector2(bar.end.x, y + pd * 0.5), pd * 0.28, Color("2b3033"))
		"truck":
			# Flatbed with a tarped load, cab facing the lane.
			var cab_w := roundf(r.size.x * 0.26)
			var wheel := maxf(4.0, roundf(7.0 * s))
			var bed_y := foot - wheel - roundf(8.0 * s)
			var bed := Rect2(Vector2(r.position.x, bed_y), Vector2(r.size.x - cab_w, roundf(8.0 * s)))
			var load := Rect2(Vector2(r.position.x + roundf(4.0 * s), r.position.y + roundf(14.0 * s)), Vector2(bed.size.x - roundf(10.0 * s), bed_y - r.position.y - roundf(14.0 * s)))
			canvas.draw_rect(load, Color("2f5f8a"), true)
			canvas.draw_rect(Rect2(load.position, Vector2(load.size.x, 3.0)), Color("4a7fae"), true)
			var rx := load.position.x + roundf(18.0 * s)
			while rx < load.end.x - 6.0:
				canvas.draw_rect(Rect2(Vector2(rx, load.position.y), Vector2(2.0, load.size.y)), Color("d9c27a"), true)
				rx += roundf(28.0 * s)
			canvas.draw_rect(bed, Color("3b3f42"), true)
			var cab := Rect2(Vector2(r.end.x - cab_w, r.position.y + roundf(6.0 * s)), Vector2(cab_w, bed_y + bed.size.y - r.position.y - roundf(6.0 * s)))
			canvas.draw_rect(cab, HASH_ORANGE.darkened(0.08), true)
			canvas.draw_rect(Rect2(cab.position, Vector2(cab.size.x, 3.0)), HASH_ORANGE.lightened(0.25), true)
			canvas.draw_rect(Rect2(cab.position + Vector2(roundf(5.0 * s), roundf(7.0 * s)), Vector2(cab.size.x - roundf(10.0 * s), roundf(12.0 * s))), Color("9fd8ff"), true)
			canvas.draw_rect(Rect2(Vector2(cab.end.x - 3.0, cab.end.y - roundf(12.0 * s)), Vector2(3.0, roundf(6.0 * s))), Color("ffe08a"), true)
			for wx in [r.position.x + wheel + 4.0, r.position.x + wheel * 3.0 + 6.0, r.end.x - cab_w * 0.5]:
				canvas.draw_circle(Vector2(roundf(wx), foot - wheel), wheel, Color("1b1d1f"))
				canvas.draw_circle(Vector2(roundf(wx), foot - wheel), wheel * 0.42, Color("8a8f92"))
		"porta":
			# Site toilets: two blue, one green.
			var w := floorf(r.size.x / 3.0)
			for k in range(3):
				var col := Color("3a8f4a") if k == 1 else Color("2f6fb3")
				var x := r.position.x + float(k) * w
				var body := Rect2(Vector2(x + 1.0, r.position.y + roundf(6.0 * s)), Vector2(w - 2.0, r.size.y - roundf(6.0 * s)))
				canvas.draw_rect(body, col, true)
				canvas.draw_rect(Rect2(Vector2(x, r.position.y), Vector2(w, roundf(7.0 * s))), col.lightened(0.4), true)
				canvas.draw_rect(Rect2(body.position + Vector2(3.0, roundf(8.0 * s)), Vector2(body.size.x - 6.0, body.size.y - roundf(10.0 * s))), col.darkened(0.18), false, 1.0)
				canvas.draw_rect(Rect2(Vector2(body.end.x - 6.0, body.get_center().y), Vector2(2.0, 4.0)), Color("e8e8e0"), true)
		"pallets":
			# Crates on pallets, one stack two high under a tarp corner.
			var cw := floorf(r.size.x * 0.5) - 3.0
			var ch := floorf((r.size.y - 6.0) * 0.5)
			for k in range(2):
				var x := r.position.x + float(k) * (cw + 6.0)
				canvas.draw_rect(Rect2(Vector2(x, foot - 5.0), Vector2(cw, 5.0)), Color("6b5032"), true)
				var levels := 2 if k == 0 else 1
				for lv in range(levels):
					var cr := Rect2(Vector2(x + 2.0, foot - 5.0 - ch * float(lv + 1)), Vector2(cw - 4.0, ch - 1.0))
					canvas.draw_rect(cr, Color("b08550"), true)
					canvas.draw_rect(Rect2(cr.position, Vector2(cr.size.x, 2.0)), Color("d0a46a"), true)
					canvas.draw_rect(cr, Color("7a5630"), false, 1.0)
					canvas.draw_line(cr.position + Vector2(2.0, 2.0), cr.end - Vector2(2.0, 2.0), Color("8a6238"), 1.0)
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(r.position.x, r.position.y), Vector2(r.position.x + cw * 0.7, r.position.y),
				Vector2(r.position.x + cw * 0.3, r.position.y + ch * 1.1), Vector2(r.position.x, r.position.y + ch * 0.8),
			]), Color("2f5f8a"))

static func _box(canvas: CanvasItem, top_left: Vector2, s: float, hydro: bool) -> void:
	canvas.draw_texture_rect_region(BOX_TEX, Rect2(top_left.round(), (BOX * s).round()), SRC_HYDRO_BOX if hydro else SRC_AIR_BOX)

static func _led(canvas: CanvasItem, p: Vector2, t: float, salt: float) -> void:
	var on := fmod(t * 1.3 + salt * 0.013, 1.0) < 0.62
	canvas.draw_rect(Rect2(p.round(), Vector2(4.0, 4.0)), Night.lit(Color("39ff75")) if on else Color("0b6e43"), true)
	if on:
		Night.glow(p + Vector2(2.0, 2.0), 9.0, Night.GREEN, 0.8)

## A single box: a flatbed crane sets it on its pad during the build.
static func _draw_unit_box(canvas: CanvasItem, r: Rect2, foot: float, s: float, prog: float, hydro: bool, t: float) -> void:
	var bs := (BOX * s).round()
	var top_left := Vector2(r.position.x, foot - bs.y)
	if prog < 0.45:
		_cones(canvas, Vector2(r.position.x, foot), bs.x, s)
		_mobile_crane(canvas, Vector2(r.position.x + bs.x * 0.5, foot), s, t, 0.0)
		return
	if prog < 1.0:
		var lift := roundf((1.0 - clampf((prog - 0.45) / 0.4, 0.0, 1.0)) * 40.0 * s)
		_box(canvas, top_left - Vector2(0.0, lift), s, hydro)
		_mobile_crane(canvas, Vector2(r.position.x + bs.x * 0.5, foot), s, t, lift)
		_cones(canvas, Vector2(r.position.x, foot), bs.x, s)
		return
	_box(canvas, top_left, s, hydro)
	_led(canvas, top_left + Vector2(bs.x - 10.0 * s, bs.y * 0.62), t, top_left.x)

static func _draw_hydro(canvas: CanvasItem, r: Rect2, foot: float, s: float, prog: float, t: float) -> void:
	var bs := (BOX * s).round()
	# Dry-cooler skid on the right: a frame with two fans, piped to the box.
	if prog >= 0.45:
		var skid := Rect2(Vector2(r.position.x + bs.x + roundf(4.0 * s), foot - roundf(44.0 * s)), Vector2(r.size.x - bs.x - roundf(4.0 * s), roundf(44.0 * s)))
		canvas.draw_rect(skid, Color("5b666c"), true)
		canvas.draw_rect(Rect2(skid.position, Vector2(skid.size.x, roundf(16.0 * s))), Color("9aa6ac"), true)
		canvas.draw_rect(skid, Color("2a3236"), false, 1.0)
		for k in range(2):
			var c := skid.position + Vector2(skid.size.x * (0.3 + 0.4 * k), roundf(8.0 * s))
			canvas.draw_circle(c, 6.0 * s, Color("2a3236"))
			var a := t * 9.0 + float(k)
			canvas.draw_line(c - Vector2(cos(a), sin(a) * 0.45) * 5.0 * s, c + Vector2(cos(a), sin(a) * 0.45) * 5.0 * s, Color("c9d4d8"), 1.0)
		canvas.draw_rect(Rect2(Vector2(r.position.x + bs.x - 2.0, foot - roundf(22.0 * s)), Vector2(roundf(8.0 * s), roundf(4.0 * s))), Color("3d8fd6"), true)
		canvas.draw_rect(Rect2(Vector2(r.position.x + bs.x - 2.0, foot - roundf(14.0 * s)), Vector2(roundf(8.0 * s), roundf(4.0 * s))), Color("2d6aa3"), true)
	_draw_unit_box(canvas, Rect2(r.position, Vector2(bs.x, r.size.y)), foot, s, prog, true, t)

## Pods: boxes stacked two high around a transformer. depth 2 = pod row
## (two lines of three columns). Boxes appear one by one as it builds.
static func _draw_pod(canvas: CanvasItem, r: Rect2, foot: float, s: float, prog: float, t: float, depth: int) -> void:
	var bs := (BOX * s).round()
	var stack := roundf(STACK * s)
	var kw := roundf(KVA_W * s)
	var kh := roundf(kw * 79.0 / 83.0)
	var cols := 2 if depth == 1 else 3
	var per_line := cols * 2
	var total := per_line * depth
	var shown := total if prog >= 1.0 else int(floorf(float(total) * clampf(prog / 0.9, 0.0, 1.0)))
	var index := 0
	for line in range(depth):
		var line_foot := foot - (float(depth - 1 - line) * roundf(POD_ROW_STEP * s))
		# Transformer at the end of the line.
		var kx := r.position.x + float(cols) * (bs.x + roundf(3.0 * s)) + roundf(6.0 * s)
		canvas.draw_texture_rect_region(KVA_TEX, Rect2(Vector2(kx, line_foot - kh), Vector2(kw, kh)), SRC_KVA[line % 2])
		for level in range(2):
			for c in range(cols):
				if index < shown:
					_box(canvas, Vector2(r.position.x + float(c) * (bs.x + roundf(3.0 * s)), line_foot - bs.y - float(level) * stack), s, true)
					Night.box(canvas, Vector2(r.position.x + float(c) * (bs.x + roundf(3.0 * s)), line_foot - bs.y - float(level) * stack), s, true)
				index += 1
		if prog >= 1.0:
			_led(canvas, Vector2(kx + kw * 0.5, line_foot - kh * 0.55), t, kx + float(line) * 17.0)
	if prog < 1.0:
		_cones(canvas, Vector2(r.position.x, foot), r.size.x, s)
		_mobile_crane(canvas, Vector2(r.position.x + r.size.x * 0.5, foot), s, t, 0.0)

## Halls are bought whole: slab, steel frame under a tower crane, cladding.
static func _draw_hall(canvas: CanvasItem, r: Rect2, foot: float, s: float, prog: float, t: float, src: Rect2, font: Font) -> void:
	var shed := src.size == Vector2.ZERO
	if prog >= 1.0:
		if shed:
			_draw_shed(canvas, r, foot, s, t)
		else:
			canvas.draw_texture_rect_region(HALL_TEX, r, src)
			_steam(canvas, Vector2(r.position.x + r.size.x * 0.18, r.position.y + r.size.y * 0.06), s, t)
			_steam(canvas, Vector2(r.position.x + r.size.x * 0.86, r.position.y + r.size.y * 0.04), s, t + 0.7)
		return
	var body_top := r.position.y + r.size.y * 0.30
	var slab := Rect2(Vector2(r.position.x, foot - r.size.y * 0.42), Vector2(r.size.x, r.size.y * 0.42))
	# Foundation: formwork and rebar.
	canvas.draw_rect(slab, Color("b9b8b0"), true)
	canvas.draw_rect(slab, Color("7d7a70"), false, 2.0)
	if prog < 0.25:
		var x := slab.position.x + 8.0
		while x < slab.end.x - 4.0:
			canvas.draw_line(Vector2(x, slab.position.y + 4.0), Vector2(x, slab.end.y - 4.0), Color("8a6b4a"), 1.0)
			x += 10.0 * s + 4.0
		var y := slab.position.y + 6.0
		while y < slab.end.y - 4.0:
			canvas.draw_line(Vector2(slab.position.x + 4.0, y), Vector2(slab.end.x - 4.0, y), Color("8a6b4a"), 1.0)
			y += 10.0 * s + 4.0
	else:
		var reveal := clampf((prog - 0.6) / 0.4, 0.0, 1.0)
		# Cladding rises from the ground as the frame completes.
		if reveal > 0.0:
			var frac := 0.25 + 0.75 * reveal
			if shed:
				_draw_shed(canvas, r, foot, s, t, frac)
			else:
				var sh := src.size.y * frac
				var dh := r.size.y * frac
				canvas.draw_texture_rect_region(HALL_TEX, Rect2(Vector2(r.position.x, foot - dh), Vector2(r.size.x, dh)), Rect2(Vector2(src.position.x, src.end.y - sh), Vector2(src.size.x, sh)))
		# Steel frame: primer-red columns and trusses up to the roofline.
		var frame_top := lerpf(foot, body_top, clampf((prog - 0.25) / 0.35, 0.0, 1.0))
		var cx := r.position.x + 6.0
		var step := maxf(18.0, 34.0 * s)
		while cx <= r.end.x - 4.0:
			canvas.draw_rect(Rect2(Vector2(roundf(cx), frame_top), Vector2(maxf(2.0, roundf(3.0 * s)), foot - frame_top)), Color("a8462a"), true)
			cx += step
		canvas.draw_rect(Rect2(Vector2(r.position.x + 4.0, frame_top), Vector2(r.size.x - 8.0, maxf(2.0, roundf(4.0 * s)))), Color("8f3a22"), true)
		var bx := r.position.x + 6.0
		while bx < r.end.x - step:
			canvas.draw_line(Vector2(bx, frame_top + 4.0), Vector2(bx + step, minf(foot, frame_top + step * 0.8)), Color("8f3a22"), 1.0)
			bx += step
	_tower_crane(canvas, Vector2(r.end.x + 8.0 * s, foot), r.size.y + 70.0 * s, r.size.x * 0.75, s, t)
	_cones(canvas, Vector2(r.position.x, foot + 6.0 * s), r.size.x, s)
	# Progress board.
	var board := Rect2(Vector2(roundf(r.position.x + 10.0 * s), roundf(foot - 34.0)), Vector2(78.0, 22.0))
	canvas.draw_rect(Rect2(Vector2(board.position.x + 8.0, board.end.y), Vector2(3.0, 12.0)), Color("3a3f44"), true)
	canvas.draw_rect(Rect2(Vector2(board.end.x - 11.0, board.end.y), Vector2(3.0, 12.0)), Color("3a3f44"), true)
	canvas.draw_rect(board, Color("f2b630"), true)
	canvas.draw_rect(board, Color("2a2a2a"), false, 1.0)
	canvas.draw_string(font, Vector2(board.position.x, board.end.y - 6.0), "BUILD %d%%" % int(prog * 100.0), HORIZONTAL_ALIGNMENT_CENTER, board.size.x, 13, Color("1d1d1d"))

## 5 MW steel shed: corrugated roof with exhaust fans, ribbed walls, roll-up
## doors and a Hash Race orange band. frac < 1 draws only the lower walls.
static func _draw_shed(canvas: CanvasItem, r: Rect2, foot: float, s: float, t: float, frac: float = 1.0) -> void:
	var roof_h := roundf(r.size.y * 0.42)
	var wall := Rect2(Vector2(r.position.x, r.position.y + roof_h), Vector2(r.size.x, r.size.y - roof_h))
	var visible_top := foot - r.size.y * frac
	var w := Rect2(Vector2(wall.position.x, maxf(wall.position.y, visible_top)), Vector2(wall.size.x, foot - maxf(wall.position.y, visible_top)))
	canvas.draw_rect(w, Color("7f898e"), true)
	var x := w.position.x + 3.0
	while x < w.end.x - 2.0:
		canvas.draw_rect(Rect2(Vector2(roundf(x), w.position.y), Vector2(2.0, w.size.y)), Color("6c7579"), true)
		x += 6.0
	if w.size.y > 30.0 * s:
		canvas.draw_rect(Rect2(Vector2(w.position.x, w.position.y + 4.0), Vector2(w.size.x, roundf(5.0 * s))), HASH_ORANGE, true)
	for k in range(2):
		var dw := roundf(38.0 * s)
		var dh := minf(roundf(46.0 * s), w.size.y - 4.0)
		var door := Rect2(Vector2(roundf(r.position.x + r.size.x * (0.2 + 0.42 * k)), foot - dh), Vector2(dw, dh))
		canvas.draw_rect(door, Color("3b4246"), true)
		var dy := door.position.y + 3.0
		while dy < door.end.y:
			canvas.draw_rect(Rect2(Vector2(door.position.x, dy), Vector2(door.size.x, 1.0)), Color("4d565b"), true)
			dy += 4.0
	canvas.draw_rect(w, Color("2a3236"), false, 1.0)
	if frac < 1.0:
		return
	var roof := Rect2(r.position, Vector2(r.size.x, roof_h))
	canvas.draw_rect(roof, Color("b3bbbe"), true)
	var y := roof.position.y + 3.0
	while y < roof.end.y - 1.0:
		canvas.draw_rect(Rect2(Vector2(roof.position.x, roundf(y)), Vector2(roof.size.x, 1.0)), Color("9ea6a9"), true)
		y += 4.0
	canvas.draw_rect(Rect2(Vector2(roof.position.x, roof.end.y - 3.0), Vector2(roof.size.x, 3.0)), Color("6c7579"), true)
	canvas.draw_rect(roof, Color("2a3236"), false, 1.0)
	for k in range(3):
		var c := Vector2(roof.position.x + roof.size.x * (0.22 + 0.28 * k), roof.position.y + roof.size.y * 0.48)
		canvas.draw_rect(Rect2(c - Vector2(11.0, 7.0) * s, Vector2(22.0, 14.0) * s), Color("566166"), true)
		canvas.draw_circle(c, 6.0 * s, Color("2a3236"))
		var a := t * 10.0 + float(k) * 1.7
		canvas.draw_line(c - Vector2(cos(a), sin(a) * 0.6) * 5.0 * s, c + Vector2(cos(a), sin(a) * 0.6) * 5.0 * s, Color("c9d4d8"), 1.0)

static func _draw_trailer(canvas: CanvasItem, r: Rect2, foot: float, s: float) -> void:
	canvas.draw_texture_rect_region(EHOUSE_TEX, r, SRC_TRAILER)
	# Steps up to the door.
	var sx := r.position.x + r.size.x * 0.62
	canvas.draw_rect(Rect2(Vector2(sx, foot - 6.0 * s), Vector2(20.0 * s, 6.0 * s)), Color("6d7478"), true)
	canvas.draw_rect(Rect2(Vector2(sx, foot - 6.0 * s), Vector2(20.0 * s, 2.0)), Color("a3abaf"), true)

## Substation yard: transformers in a row under steel gantries, a control
## e-house at the front, lattice towers once the yard reaches 345 kV.
static func _draw_substation(canvas: CanvasItem, r: Rect2, foot: float, s: float, level: int, t: float) -> void:
	var yard_top := foot - r.size.y * 0.66
	var steel := Color("8d979b")
	var dark := Color("4b5458")
	# Lattice towers (345 kV and up) carry the line in at the back corners.
	if level >= 3:
		var th := (110.0 + float(level) * 22.0) * s
		for tx in [r.position.x + 14.0 * s, r.end.x - 14.0 * s]:
			_lattice_tower(canvas, Vector2(tx, yard_top + 8.0 * s), th, s)
	# Gantries: portal frames across the yard with insulator strings.
	if level >= 1:
		var gh := (40.0 + float(level) * 16.0) * s
		var gy := yard_top + 10.0 * s
		var bays := maxi(1, int(r.size.x / (110.0 * s)))
		var bay_w := (r.size.x - 16.0 * s) / float(bays)
		for b in range(bays + 1):
			var gx := r.position.x + 8.0 * s + bay_w * float(b)
			canvas.draw_rect(Rect2(Vector2(roundf(gx), gy - gh), Vector2(maxf(2.0, roundf(4.0 * s)), gh)), steel, true)
		canvas.draw_rect(Rect2(Vector2(r.position.x + 8.0 * s, gy - gh), Vector2(r.size.x - 16.0 * s, maxf(2.0, roundf(4.0 * s)))), steel, true)
		canvas.draw_rect(Rect2(Vector2(r.position.x + 8.0 * s, gy - gh + 4.0 * s), Vector2(r.size.x - 16.0 * s, 1.0)), dark, true)
		for b in range(bays):
			for k in range(3):
				var ix := r.position.x + 8.0 * s + bay_w * (float(b) + 0.25 + 0.25 * float(k))
				canvas.draw_rect(Rect2(Vector2(roundf(ix) - 1.0, gy - gh + 4.0 * s), Vector2(3.0, 10.0 * s)), Color("e6e9e4"), true)
				canvas.draw_line(Vector2(ix, gy - gh + 14.0 * s), Vector2(ix, yard_top + r.size.y * 0.28), Color("5b6468"), 1.0)
	# Transformers.
	var n := int(SUB_TRANSFORMERS[level])
	var tw := minf(KVA_W * s * (1.0 + 0.1 * float(level)), (r.size.x - 20.0 * s) / float(n) - 6.0 * s)
	var th2 := tw * 79.0 / 83.0
	var row_foot := yard_top + r.size.y * 0.42
	for k in range(n):
		var tx := r.position.x + 10.0 * s + float(k) * (tw + 6.0 * s)
		canvas.draw_texture_rect_region(KVA_TEX, Rect2(Vector2(roundf(tx), roundf(row_foot - th2)), Vector2(roundf(tw), roundf(th2))), SRC_KVA[k % 2])
	# Control e-house at the front.
	var ew := minf(r.size.x * 0.46, 132.0 * s)
	var eh := ew * 73.0 / 158.0
	canvas.draw_texture_rect_region(EHOUSE_TEX, Rect2(Vector2(roundf(r.position.x + 6.0 * s), roundf(foot - eh - 4.0 * s)), Vector2(roundf(ew), roundf(eh))), SRC_EHOUSE)
	if level == 0:
		# Service pole with a cross-arm feeding the pad transformer.
		var px := r.end.x - 18.0 * s
		canvas.draw_rect(Rect2(Vector2(px, foot - 96.0 * s), Vector2(maxf(3.0, 5.0 * s), 96.0 * s)), Color("6b4f36"), true)
		canvas.draw_rect(Rect2(Vector2(px - 16.0 * s, foot - 88.0 * s), Vector2(36.0 * s, maxf(2.0, 4.0 * s))), Color("5a4230"), true)
		for k in range(3):
			canvas.draw_rect(Rect2(Vector2(px - 14.0 * s + float(k) * 14.0 * s, foot - 94.0 * s), Vector2(3.0, 6.0 * s)), Color("e6e9e4"), true)
	# Chain-link along the front of the yard.
	draw_fence_h(canvas, r.position.x, r.end.x, foot, s * 0.8)
	_led(canvas, Vector2(r.position.x + 6.0 * s + ew * 0.8, foot - eh * 0.6), t, r.position.x)

static func _lattice_tower(canvas: CanvasItem, base: Vector2, h: float, s: float) -> void:
	var c := Color("4f585c")
	canvas.draw_line(base + Vector2(-14.0 * s + 1.0, 0.0), base + Vector2(-2.0 * s + 1.0, -h), Color("6f797d"), 2.0)
	var half := 14.0 * s
	var top := base + Vector2(0.0, -h)
	canvas.draw_line(base + Vector2(-half, 0.0), top + Vector2(-3.0 * s, 0.0), c, 2.0)
	canvas.draw_line(base + Vector2(half, 0.0), top + Vector2(3.0 * s, 0.0), c, 2.0)
	var steps := 6
	for i in range(steps):
		var a := float(i) / float(steps)
		var b := float(i + 1) / float(steps)
		var wa := lerpf(half, 3.0 * s, a)
		var wb := lerpf(half, 3.0 * s, b)
		var ya := base.y - h * a
		var yb := base.y - h * b
		canvas.draw_line(Vector2(base.x - wa, ya), Vector2(base.x + wb, yb), c, 1.0)
		canvas.draw_line(Vector2(base.x + wa, ya), Vector2(base.x - wb, yb), c, 1.0)
	for arm: float in [0.78, 0.92]:
		var y: float = base.y - h * arm
		canvas.draw_line(Vector2(base.x - 26.0 * s, y), Vector2(base.x + 26.0 * s, y), c, 2.0)
		for side: float in [-1.0, 1.0]:
			canvas.draw_rect(Rect2(Vector2(base.x + side * 24.0 * s - 1.0, y), Vector2(3.0, 9.0 * s)), Color("e6e9e4"), true)

## Chain-link fence seen face on: posts, top rail, mesh. y = ground line.
static func draw_fence_h(canvas: CanvasItem, x0: float, x1: float, y: float, s: float = 1.0) -> void:
	var h := roundf(22.0 * s)
	canvas.draw_rect(Rect2(Vector2(x0, y - h), Vector2(x1 - x0, h - 2.0)), Color(0.78, 0.82, 0.83, 0.22), true)
	var x := x0
	while x < x1 - 2.0:
		var xx := roundf(x)
		canvas.draw_line(Vector2(xx, y - h + 2.0), Vector2(minf(xx + h * 0.7, x1), y - 2.0), Color(0.82, 0.86, 0.87, 0.28), 1.0)
		x += 8.0
	canvas.draw_rect(Rect2(Vector2(x0, y - h), Vector2(x1 - x0, 2.0)), Color("b9c0c2"), true)
	canvas.draw_rect(Rect2(Vector2(x0, y - 3.0), Vector2(x1 - x0, 1.0)), Color("8d9496"), true)
	x = x0
	while x <= x1:
		canvas.draw_rect(Rect2(Vector2(roundf(x) - 1.0, y - h - 2.0), Vector2(3.0, h + 2.0)), Color("5f686c"), true)
		x += 40.0

## Fence running down the screen: a line of posts with a narrow mesh strip.
static func draw_fence_v(canvas: CanvasItem, x: float, y0: float, y1: float) -> void:
	canvas.draw_rect(Rect2(Vector2(x - 2.0, y0 - 22.0), Vector2(4.0, y1 - y0)), Color(0.78, 0.82, 0.83, 0.26), true)
	canvas.draw_rect(Rect2(Vector2(x - 1.0, y0 - 22.0), Vector2(1.0, y1 - y0)), Color("b9c0c2"), true)
	var y := y0
	while y <= y1:
		canvas.draw_rect(Rect2(Vector2(x - 1.0, y - 24.0), Vector2(3.0, 24.0)), Color("5f686c"), true)
		y += 40.0

static func _cones(canvas: CanvasItem, base: Vector2, w: float, s: float) -> void:
	for k in range(2):
		var p := Vector2(roundf(base.x + w * (0.1 + 0.8 * k)), roundf(base.y + 8.0 * s))
		canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(-4.0, 0.0), p + Vector2(4.0, 0.0), p + Vector2(1.0, -11.0), p + Vector2(-1.0, -11.0)]), Color("ff7a1a"))
		canvas.draw_rect(Rect2(p + Vector2(-3.0, -6.0), Vector2(6.0, 2.0)), Color("f4f1e6"), true)

## Truck-mounted crane lowering a box onto its pad. lift = box height above it.
static func _mobile_crane(canvas: CanvasItem, base: Vector2, s: float, t: float, lift: float) -> void:
	var truck := Rect2(Vector2(base.x + 46.0 * s, base.y - 22.0 * s), Vector2(56.0 * s, 22.0 * s))
	canvas.draw_rect(truck, Color("f2b630"), true)
	canvas.draw_rect(Rect2(truck.position, Vector2(truck.size.x, 4.0 * s)), Color("ffd36a"), true)
	canvas.draw_rect(Rect2(Vector2(truck.end.x - 16.0 * s, truck.position.y - 10.0 * s), Vector2(16.0 * s, 12.0 * s)), Color("2a3236"), true)
	for k in range(2):
		canvas.draw_circle(Vector2(truck.position.x + (12.0 + 30.0 * k) * s, truck.end.y), 5.0 * s, Color("1a1d20"))
	var pivot := Vector2(truck.position.x + 12.0 * s, truck.position.y)
	var tip := Vector2(base.x, base.y - 110.0 * s)
	canvas.draw_line(pivot, tip, Color("e0a020"), maxf(2.0, 4.0 * s))
	var hook_y := base.y - 73.0 * s - lift - 6.0 + sin(t * 2.0) * 2.0
	canvas.draw_line(tip, Vector2(tip.x, hook_y), Color("2a2a2a"), 1.0)
	canvas.draw_rect(Rect2(Vector2(tip.x - 3.0, hook_y), Vector2(6.0, 5.0)), Color("2a2a2a"), true)

static func _tower_crane(canvas: CanvasItem, base: Vector2, h: float, jib: float, s: float, t: float) -> void:
	var yellow := Color("f2b630")
	var mast_w := maxf(6.0, 10.0 * s)
	var top := base.y - h
	canvas.draw_rect(Rect2(Vector2(base.x - mast_w * 0.5 - 4.0, base.y - 8.0), Vector2(mast_w + 8.0, 8.0)), Color("6f6b62"), true)
	canvas.draw_rect(Rect2(Vector2(base.x - mast_w * 0.5, top), Vector2(2.0, h)), yellow, true)
	canvas.draw_rect(Rect2(Vector2(base.x + mast_w * 0.5 - 2.0, top), Vector2(2.0, h)), yellow, true)
	var y := base.y
	var flip := false
	while y > top + 6.0:
		var ny := y - mast_w
		canvas.draw_line(Vector2(base.x - mast_w * 0.5 if flip else base.x + mast_w * 0.5, y), Vector2(base.x + mast_w * 0.5 if flip else base.x - mast_w * 0.5, ny), yellow.darkened(0.15), 1.0)
		y = ny
		flip = not flip
	# Jib reaches back over the building, counter-jib with its weights.
	canvas.draw_rect(Rect2(Vector2(base.x - jib, top), Vector2(jib + 40.0 * s, maxf(3.0, 5.0 * s))), yellow, true)
	canvas.draw_rect(Rect2(Vector2(base.x + 22.0 * s, top + 4.0 * s), Vector2(16.0 * s, 10.0 * s)), Color("8f8b80"), true)
	canvas.draw_rect(Rect2(Vector2(base.x - 8.0 * s, top - 12.0 * s), Vector2(14.0 * s, 12.0 * s)), Color("2a3236"), true)
	canvas.draw_line(Vector2(base.x, top - 12.0 * s), Vector2(base.x - jib * 0.7, top), yellow.darkened(0.2), 1.0)
	var trolley := base.x - jib * (0.35 + 0.3 * (0.5 + 0.5 * sin(t * 0.4)))
	var hook := top + 30.0 * s + (0.5 + 0.5 * sin(t * 0.7)) * 60.0 * s
	canvas.draw_line(Vector2(trolley, top + 4.0), Vector2(trolley, hook), Color("2a2a2a"), 1.0)
	canvas.draw_rect(Rect2(Vector2(trolley - 3.0, hook), Vector2(6.0, 6.0)), Color("2a2a2a"), true)

## Warm exhaust drifting up from a hall's stacks.
static func _steam(canvas: CanvasItem, p: Vector2, s: float, t: float) -> void:
	for k in range(3):
		var ph := fmod(t * 0.35 + float(k) / 3.0, 1.0)
		var c := p + Vector2(sin(ph * 4.0 + float(k)) * 4.0 * s + ph * 10.0 * s, -ph * 46.0 * s)
		canvas.draw_circle(c, (4.0 + ph * 9.0) * s, Color(0.92, 0.94, 0.95, 0.30 * (1.0 - ph)))

# ---------------------------------------------------------------------------
# Signs
# ---------------------------------------------------------------------------

## Sign on two posts at the site drive. base = ground between the posts.
static func draw_site_sign(canvas: CanvasItem, font: Font, base: Vector2, title: String, line: String, accent: Color, highlighted: bool) -> void:
	var w := maxf(font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x) + 26.0
	var board := Rect2(Vector2(roundf(base.x - w * 0.5), roundf(base.y - SIGN_POST - 48.0)), Vector2(roundf(w), 48.0))
	for px in [board.position.x + 14.0, board.end.x - 18.0]:
		canvas.draw_rect(Rect2(Vector2(px + 5.0, base.y - 3.0), Vector2(10.0, 3.0)), Color(0.0, 0.0, 0.0, 0.22), true)
		canvas.draw_rect(Rect2(Vector2(px, board.end.y), Vector2(4.0, base.y - board.end.y)), Color("6b4f36"), true)
	canvas.draw_rect(Rect2(board.position + Vector2(4.0, 5.0), board.size), Color(0.0, 0.0, 0.0, 0.3), true)
	canvas.draw_rect(board, Color("1b2328"), true)
	canvas.draw_rect(Rect2(board.position, Vector2(board.size.x, 4.0)), Night.lit(accent, 0.9), true)
	Night.sign_glow(board, Night.LAMP, 0.18)
	canvas.draw_rect(board, accent if highlighted else accent.darkened(0.4), false, 2.0)
	canvas.draw_string(font, Vector2(board.position.x, board.position.y + 23.0), title, HORIZONTAL_ALIGNMENT_CENTER, board.size.x, 18, Night.lit(accent.lightened(0.2) if highlighted else Color("f2f0e6"), 0.9))
	canvas.draw_string(font, Vector2(board.position.x, board.position.y + 40.0), line, HORIZONTAL_ALIGNMENT_CENTER, board.size.x, 13, Night.lit(Color("c9d2d6"), 0.9))

## Survey stake with an orange ribbon (unclaimed land corners).
static func draw_stake(canvas: CanvasItem, base: Vector2, t: float) -> void:
	var p := base.round()
	canvas.draw_rect(Rect2(p + Vector2(-1.0, -30.0), Vector2(3.0, 30.0)), Color("c8a46a"), true)
	var wave := sin(t * 3.0 + p.x * 0.01) * 2.0
	canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(2.0, -30.0), p + Vector2(14.0, -27.0 + wave), p + Vector2(2.0, -23.0)]), Color("ff6a2a"))
