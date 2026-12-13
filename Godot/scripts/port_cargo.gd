extends RefCounted

# v0.196 Supply Port cargo: what is in each bay of the moored ship, on each
# crane's quay pile and in the customs hold at any moment of a visit, so the
# cranes really move boxes and nothing pops in or out of existence.
#
# Each ship-to-shore crane works one ship bay (REACH to the left of its
# centre) and keeps one quay pile between its legs (up to PILE_MAX high).
#   YOURS    the bay holds some of your aboard containers on top: the crane
#            takes them off one by one and stacks them on its pile, then
#            parks. Each one that touches down is reported to the world
#            (landings()) and stays landed.
#   GENERAL  otherwise it discharges a few boxes onto its pile, pauses, then
#            loads the same boxes back, last off first on, and repeats.
# A box that moves is the same box (colour, number) from pick-up to set-down.
# plan() lays the cargo out once per visit; frame() gives the state at any
# time since then. Positions are world px; the ship bobs with draw_ship().

const PortScenery = preload("res://scripts/port_scenery.gd")

## Ship bays: the first starts this far from the stern, one every BAY_PITCH.
const BAY_X0 := 250.0
const BAY_PITCH := 126.0
## A bay stands on its hatch cover this far above the deck; at most this
## many boxes high.
const HATCH := 10.0
const BAY_MAX := 5
## Crane centre to the centre of the bay it works.
const REACH := 156.0
## The quay pile stands in the backreach, this far up (north) from the
## crane's base line: behind the land-side legs, clear of the ship's stacks.
const PILE_DROP := 90.0
const PILE_MAX := 3
## Seconds per crane move, and the wait before the first one.
const MOVE_T := 13.0
const START_DELAY := 1.2
## Stages of a move (share of MOVE_T): trolley out, lower, latch, hoist,
## carry across, lower, release, hoist.
const U_TRAVEL := 0.16
const U_DOWN := 0.30
const U_LATCH := 0.36
const U_UP := 0.50
const U_CARRY := 0.70
const U_SET := 0.84
const U_RELEASE := 0.88
## The customs hold (PortScenery.HOLD_COLS wide, HOLD_TIERS high): how many
## third-party boxes each block shows when none of yours are there.
const HOLD_TIERS := 2
const HOLD_DEFAULT: Array = [4, 2]
## Most of your aboard boxes shown on the ship's other bays.
const EXTRA_PER_BAY := 2

static func bay_count(ship: Rect2) -> int:
	var n := 0
	while ship.position.x + BAY_X0 + float(n) * BAY_PITCH + PortScenery.BOX_W <= ship.end.x - 160.0:
		n += 1
	return n

static func bay_left(ship: Rect2, i: int) -> float:
	return ship.position.x + BAY_X0 + float(i) * BAY_PITCH

static func bay_center(ship: Rect2, i: int) -> float:
	return bay_left(ship, i) + PortScenery.BOX_W * 0.5

static func bay_tiers(i: int) -> int:
	return 3 + PortScenery._hash(i, 7, 41) % 3

static func ship_bob(t: float) -> float:
	return roundf(sin(t * 0.7) * 1.5)

static func deck_y(ship: Rect2, t: float) -> float:
	return ship.end.y + ship_bob(t) - 104.0

## Rect top of the box at tier k (0 = bottom) in a ship bay.
static func bay_box_top(ship: Rect2, t: float, k: int) -> float:
	return deck_y(ship, t) - HATCH - PortScenery.BOX_H * float(k + 1)

static func pile_ground(base: Vector2) -> float:
	return base.y - PILE_DROP

## Box top while the trolley travels: just under the trolley cab, clear of
## a full pile.
static func high_top(base: Vector2) -> float:
	return base.y - 290.0

static func _generic(bay: int, k: int) -> Dictionary:
	return {"c": PortScenery.box_color(bay, k, 41), "yours": false}

## Lay out a visit's cargo. cranes: crane base points; manifest:
## world.rgn_port_manifest(); company: world.rgn_port_company(); holds:
## base points of the customs hold blocks.
static func plan(ship: Rect2, cranes: Array, manifest: Array, company: Dictionary, holds: Array) -> Dictionary:
	var n := bay_count(ship)
	var aboard: Array = []
	var landed: Array = []
	for m in manifest:
		var e: Dictionary = m
		if not bool(e.get("berthed", false)):
			continue
		for k in range(int(e["boxes"])):
			# The same number world.rgn_box_code() gives the hover card.
			var serial := int(e["id"]) * 1000 + k + 1
			var box := {"c": Color(company.get("color", Color("ff7a1a"))), "yours": true, "order": int(e["id"]), "n": k + 1,
				"code": "%s %06d-%d" % [String(company.get("prefix", "HRXU")), serial, (serial * 7 + int(e["id"])) % 10],
				"name": String(company.get("name", ""))}
			if k < int(e["landed"]):
				landed.append(box)
			else:
				aboard.append(box)
	var bays: Array = []
	for i in range(n):
		var bay: Array = []
		for k in range(bay_tiers(i)):
			bay.append(_generic(i, k))
		bays.append(bay)
	# Each crane's bay: the one REACH to its left. Your boxes go on top of
	# worked bays first, at most a pile's worth each.
	var crane_list: Array = []
	var worked: Array = []
	for k in range(cranes.size()):
		var b: Vector2 = cranes[k]
		var best := 0
		for i in range(n):
			if absf(bay_center(ship, i) - (b.x - REACH)) < absf(bay_center(ship, best) - (b.x - REACH)):
				best = i
		worked.append(best)
		var mine: Array = []
		while mine.size() < PILE_MAX and not aboard.is_empty():
			mine.append(aboard.pop_front())
		var bay: Array = bays[best]
		if not mine.is_empty():
			bay = bay.slice(0, mini(bay.size(), BAY_MAX - mine.size()))
			bay.append_array(mine)
			bays[best] = bay
		crane_list.append({"base": b, "bay": best, "yours": mine.size(), "g": mini(PILE_MAX, bay.size() - 1)})
	# Any more of your boxes ride on top of the other bays.
	for i in range(n):
		if worked.has(i) or aboard.is_empty():
			continue
		var bay: Array = bays[i]
		var take := mini(EXTRA_PER_BAY, mini(aboard.size(), bay.size() - 1))
		for j in range(take):
			bay[bay.size() - take + j] = aboard.pop_front()
	# Landed boxes wait in the customs hold, the latest first.
	var hold: Array = []
	for h in range(holds.size()):
		hold.append([])
	var rest := landed.duplicate()
	rest.reverse()
	for h in range(holds.size()):
		var block: Array = hold[h]
		while block.size() < PortScenery.HOLD_COLS * HOLD_TIERS and not rest.is_empty():
			block.append(rest.pop_front())
		var fill := int(HOLD_DEFAULT[h]) if h < HOLD_DEFAULT.size() else 0
		var k := 0
		while block.size() < fill:
			block.append({"c": PortScenery.box_color(h, k, 31 + h), "yours": false})
			k += 1
	return {"ship": ship, "bays": bays, "cranes": crane_list, "holds": holds, "hold": hold,
		"aboard_hidden": aboard.size(), "landed_hidden": rest.size()}

static func _ease(x: float) -> float:
	var v := clampf(x, 0.0, 1.0)
	return v * v * (3.0 - 2.0 * v)

## Trolley x and the line the box (or empty spreader) hangs at, u = 0..1
## through a move from src to dst. "carry": the box hangs from the crane;
## "done": it already rests at dst.
static func _move(u: float, rest_x: float, src_x: float, src_top: float, dst_x: float, dst_top: float, high: float) -> Dictionary:
	if u < U_TRAVEL:
		return {"tx": lerpf(rest_x, src_x, _ease(u / U_TRAVEL)), "top": high, "carry": false, "done": false}
	if u < U_DOWN:
		return {"tx": src_x, "top": lerpf(high, src_top, _ease((u - U_TRAVEL) / (U_DOWN - U_TRAVEL))), "carry": false, "done": false}
	if u < U_LATCH:
		return {"tx": src_x, "top": src_top, "carry": true, "done": false}
	if u < U_UP:
		return {"tx": src_x, "top": lerpf(src_top, high, _ease((u - U_LATCH) / (U_UP - U_LATCH))), "carry": true, "done": false}
	if u < U_CARRY:
		return {"tx": lerpf(src_x, dst_x, _ease((u - U_UP) / (U_CARRY - U_UP))), "top": high, "carry": true, "done": false}
	if u < U_SET:
		return {"tx": dst_x, "top": lerpf(high, dst_top, _ease((u - U_CARRY) / (U_SET - U_CARRY))), "carry": true, "done": false}
	if u < U_RELEASE:
		return {"tx": dst_x, "top": dst_top, "carry": false, "done": true}
	return {"tx": dst_x, "top": lerpf(dst_top, high, _ease((u - U_RELEASE) / (1.0 - U_RELEASE))), "carry": false, "done": true}

## Seconds into a visit at which crane k's move m sets its box down.
static func touchdown(m: int) -> float:
	return START_DELAY + (float(m) + U_SET) * MOVE_T

## How many of crane k's own (your) boxes are down on its pile by tv.
static func landed_by(crane: Dictionary, tv: float) -> int:
	var n := 0
	for m in range(int(crane["yours"])):
		if tv >= touchdown(m):
			n += 1
	return n

## The cargo at tv seconds into the visit (t: the clock draw_ship bobs with).
## {"bays": [[box]], "cranes": [{"tx", "sy", "carry", "carry_rect", "pile",
## "handoff"}], "ship_carry": [{"rect", "box"}], "hits": [{"rect", "box",
## "where"}]} - hits are your boxes, for the hover card.
static func frame(p: Dictionary, tv: float, t: float) -> Dictionary:
	var ship: Rect2 = p["ship"]
	var bays: Array = []
	for b in p["bays"]:
		bays.append((b as Array).duplicate())
	var cranes: Array = []
	var ship_carry: Array = []
	var hits: Array = []
	for k in range((p["cranes"] as Array).size()):
		var c: Dictionary = p["cranes"][k]
		var base: Vector2 = c["base"]
		var w := int(c["bay"])
		var full: Array = bays[w]
		var total := full.size()
		var bay_x := bay_center(ship, w)
		var pile_x := base.x
		var ground := pile_ground(base)
		var high := high_top(base)
		var yours := int(c["yours"])
		# Boxes in the order they come off the bay (top first).
		var off: Array = []
		var count := yours if yours > 0 else int(c["g"])
		for j in range(count):
			off.append(full[total - 1 - j])
		var bay_now := total
		var pile_now := 0
		var mv: Dictionary = {}
		var moving: Dictionary = {}
		var rest_x := pile_x
		var discharging := true
		if yours > 0:
			var tk := tv - START_DELAY
			var m := int(floor(tk / MOVE_T)) if tk >= 0.0 else -1
			if m < 0:
				pass
			elif m >= yours:
				bay_now = total - yours
				pile_now = yours
			else:
				bay_now = total - m
				pile_now = m
				var u := fmod(tk, MOVE_T) / MOVE_T
				moving = off[m]
				mv = _move(u, pile_x, bay_x, bay_box_top(ship, t, bay_now - 1), pile_x, ground - PortScenery.BOX_H * float(pile_now + 1), high)
		else:
			var g := count
			var period := 2 * g + 2
			var tk := tv + float(k) * 2.3 * MOVE_T
			var slot := int(floor(tk / MOVE_T)) % period
			var u := fmod(tk, MOVE_T) / MOVE_T
			if slot < g:
				bay_now = total - slot
				pile_now = slot
				moving = off[slot]
				rest_x = bay_x if slot == 0 else pile_x
				mv = _move(u, rest_x, bay_x, bay_box_top(ship, t, bay_now - 1), pile_x, ground - PortScenery.BOX_H * float(pile_now + 1), high)
			elif slot == g:
				bay_now = total - g
				pile_now = g
				rest_x = pile_x
			elif slot < 2 * g + 1:
				var j := slot - g - 1
				discharging = false
				pile_now = g - j
				bay_now = total - g + j
				moving = off[pile_now - 1]
				rest_x = pile_x if j == 0 else bay_x
				mv = _move(u, rest_x, pile_x, ground - PortScenery.BOX_H * float(pile_now), bay_x, bay_box_top(ship, t, bay_now), high)
			else:
				rest_x = bay_x
		# Apply the move: the box leaves its source once picked and joins
		# its destination once set down.
		var pile: Array = off.slice(0, pile_now)
		var bay: Array = full.slice(0, bay_now)
		var carry: Dictionary = {}
		var tx := rest_x
		var top := high
		if not mv.is_empty():
			tx = float(mv["tx"])
			top = float(mv["top"])
			if bool(mv["carry"]) or bool(mv["done"]):
				if discharging:
					bay.pop_back()
				else:
					pile.pop_back()
			if bool(mv["done"]):
				if discharging:
					pile.append(moving)
				else:
					bay.append(moving)
			elif bool(mv["carry"]):
				carry = moving
		elif yours > 0 and pile_now >= yours:
			tx = pile_x
		bays[w] = bay
		var entry := {"base": base, "tx": roundf(tx), "sy": roundf(top) - 6.0, "pile": pile, "pile_x": pile_x, "ground": ground,
			"carry": carry, "handoff": false}
		if not carry.is_empty():
			var r := Rect2(Vector2(roundf(tx - PortScenery.BOX_W * 0.5), roundf(top)), Vector2(PortScenery.BOX_W, PortScenery.BOX_H))
			entry["carry_rect"] = r
			# Low over the ship, the ship draws the box so its own boxes
			# never paint over the one being lifted or set down.
			if absf(tx - bay_x) < 0.5 and r.end.y > bay_box_top(ship, t, BAY_MAX - 1) - 4.0:
				entry["handoff"] = true
				ship_carry.append({"rect": r, "box": carry})
			if bool(carry.get("yours", false)):
				hits.append({"rect": r, "box": carry, "where": "crane"})
		for j in range(pile.size()):
			var pb: Dictionary = pile[j]
			if bool(pb.get("yours", false)):
				hits.append({"rect": Rect2(Vector2(pile_x - PortScenery.BOX_W * 0.5, ground - PortScenery.BOX_H * float(j + 1)), Vector2(PortScenery.BOX_W, PortScenery.BOX_H)), "box": pb, "where": "landed"})
		cranes.append(entry)
	for i in range(bays.size()):
		var bay: Array = bays[i]
		for k in range(bay.size()):
			var bb: Dictionary = bay[k]
			if bool(bb.get("yours", false)):
				hits.append({"rect": Rect2(Vector2(bay_left(ship, i), bay_box_top(ship, t, k)), Vector2(PortScenery.BOX_W, PortScenery.BOX_H)), "box": bb, "where": "aboard"})
	var holds: Array = p["holds"]
	for h in range(holds.size()):
		var block: Array = p["hold"][h]
		for j in range(block.size()):
			var hb: Dictionary = block[j]
			if bool(hb.get("yours", false)):
				hits.append({"rect": PortScenery.hold_box_rect(holds[h], j), "box": hb, "where": "hold"})
	return {"bays": bays, "cranes": cranes, "ship_carry": ship_carry, "hits": hits, "hold": p["hold"]}
