extends SceneTree

# v0.232 Every purchase raises a company or employee rating; the R&D building
# and the research lead speed research, breakthroughs and chip design; people
# talk about what is really happening; HASHWIRE follows the campaign; and
# everyone in the game has a scouting report.

const Impact = preload("res://systems/purchase_impact.gd")
const Research = preload("res://systems/research_program.gd")
const Wire = preload("res://systems/story_wire.gd")
const Dialogue = preload("res://systems/dialogue_bank.gd")
const Book = preload("res://systems/scouting_book.gd")
const FStaff = preload("res://systems/franchise_staff.gd")
const Lots = preload("res://scripts/lot_catalog.gd")
const Vehicles = preload("res://systems/vehicles.gd")
const OM = preload("res://systems/ops_manager.gd")
const Founders = preload("res://systems/rival_founders.gd")
const Palettes = preload("res://scripts/character_palettes.gd")
const Lore = preload("res://systems/character_lore.gd")
const Custom = preload("res://scripts/character_customization.gd")

var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	if failed:
		return
	failed = true
	push_error("V232 FAIL: " + message)
	quit(1)

func _check(ok: bool, message: String) -> void:
	if not ok:
		_fail(message)

func _leftover(text: String) -> bool:
	return text.contains("{") or text.contains("}")

func _run() -> void:
	# --- rules: research ---
	_check(Research.points_mult(0, 1.0) == 1.0 and Research.design_speed(0, 1.0) == 1.0 and Research.success_bonus(0, 1.0) == 0.0, "no building should change nothing")
	for lab in range(1, 5):
		_check(Research.points_mult(lab, 0.5) > Research.points_mult(lab - 1, 0.5), "a bigger R&D building should be faster")
		_check(Research.points_mult(lab, 0.9) > Research.points_mult(lab, 0.2), "a better lead should be faster")
	var st := Research.new_state()
	_check(Research.advance(st, 500.0, 0).is_empty() and float(st["points"]) == 0.0, "no breakthroughs without a building")
	_check(Research.advance(st, 5000.0, 1).size() == 2 and float(st["points"]) == 0.0, "Lv1 reaches two breakthroughs and banks nothing")
	Research.advance(st, 5000.0, 4)
	_check(Research.next(st).is_empty(), "Lv4 finishes the road")
	var better := Research.apply({"th": 300.0, "jth": 12.0}, st)
	_check(float(better["jth"]) < 12.0 * 0.92 and float(better["th"]) > 300.0, "breakthroughs should make a better chip: %s" % str(better))
	# --- rules: every dialogue line and story can be written ---
	for who in ["rival", "partner", "crew", "local"]:
		_check(Dialogue.LINES.any(func(l: Dictionary) -> bool: return String(l["who"]) == who), "no lines for " + who)
	var ids := {}
	for s in Wire.STORIES:
		_check(not ids.has(s["id"]), "story id twice: %s" % s["id"])
		ids[s["id"]] = true
		if s.has("then"):
			_check(Wire.FOLLOW.has(s["then"]), "missing follow-up %s" % s["then"])
	if failed:
		return
	# --- a real campaign ---
	set_meta("hashrace_tutorial", false)
	set_meta("hashrace_campaign_years", 12)
	var world: Node = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	for i in range(12):
		await process_frame
	world.call("clock_set_speed", 0)
	var player: Dictionary = world.get("player")
	player["cash"] = 60000000.0
	# Everything for sale is worth points.
	var inventory: RefCounted = world.get("infrastructure_inventory")
	for i in range(int(inventory.call("catalog_size"))):
		var id := String((inventory.call("catalog_item_at", i) as Dictionary)["id"])
		_check(Impact.ITEMS.has(String(id)), "item without an impact: %s" % id)
	for v in Vehicles.ALL:
		_check(Impact.VEHICLES.has(String(v)), "vehicle without an impact: %s" % str(v))
	for r in OM.ROBOTS:
		_check(Impact.ROBOTS.has(String(r["id"])), "robot without an impact: %s" % r["id"])
	for b in Lots.BUSINESSES:
		_check(Impact.BUSINESSES.has(String(b["id"])), "business without an impact: %s" % b["id"])
	for p in world.get("PARTNERS"):
		_check(Impact.PARTNERS.has(String(p["id"])), "partner without an impact: %s" % p["id"])
	for g in ["site", "lot", "module", "cooling", "company", "stake", "pool", "chip_lab", "maker", "fleet_co", "tech"]:
		_check(not Impact.points(g + ":x").is_empty(), "no impact: " + g)
	if failed:
		return
	var entries: Array = world.call("shop_entries")
	var kinds := {}
	for e in entries:
		if String(e["kind"]) not in ["asic", "used", "item", "vehicle", "robot", "land", "lot", "company"] or int(e.get("owned_count", 0)) > 0:
			continue
		var labels: Array = (e["specs"] as Array).map(func(r: Array) -> String: return String(r[0]))
		if not labels.has("Company rating"):
			_fail("the shop doesn't say what %s does for you: %s" % [e["key"], str(e["specs"])])
			return
		kinds[e["kind"]] = true
	_check(kinds.size() >= 7, "shop kinds seen: %s" % str(kinds.keys()))
	# Buying raises the department and teaches the operator, once.
	var item := ""
	var op := ""
	for e in entries:
		if String(e["kind"]) == "item" and not (inventory.get("owned") as Dictionary).has(String(e["id"])) and String(e.get("lock", "")) == "":
			item = String(e["id"])
			op = String(e["actions"][0]["op"])
			break
	var dept := Impact.home("item:" + item)
	var before := float(world.call("franchise_effects", "player")["ratings"][dept])
	var staff: Array = world.call("_fr_company", "player")["staff"]
	var sum0 := 0
	for e in staff:
		for a in e["attrs"]:
			sum0 += int(e["attrs"][a])
	var msg := String(world.call("shop_buy", "item:" + item, op, 1))
	_check(msg.contains("RATINGS"), "buying %s said: %s" % [item, msg])
	if msg.contains("on arrival"):
		inventory.call("add", item, 1)
		_check(String(world.call("impact_sync")).contains("takes on"), "delivery should teach the operator")
	_check(float(world.call("franchise_effects", "player")["ratings"][dept]) > before, "%s should lift %s" % [item, dept])
	var sum1 := 0
	for e in staff:
		for a in e["attrs"]:
			sum1 += int(e["attrs"][a])
	_check(sum1 == sum0 + 1, "one new kind of thing should teach one point, got %d" % (sum1 - sum0))
	_check(String(world.call("impact_sync")) == "", "syncing twice should do nothing")
	if failed:
		return
	# Selling and buying back teaches nothing: the count seen never drops.
	(inventory.get("owned") as Dictionary).erase(item)
	world.call("impact_sync")
	var seen: Dictionary = (world.get("franchise") as Dictionary)["impact_seen"]
	_check(int(seen["item:" + item]) >= 1, "seen count dropped")
	if failed:
		return
	# --- the R&D building ---
	var lots: Dictionary = world.get("rgn_lots")
	var small := "E1"
	_check(String(world.call("rgn_buy_lot", small)) != "" and lots.has(small), "could not buy a lot")
	var pts0 := float(world.call("research_points_mult"))
	var pv0: Dictionary = world.call("chip_preview", "5nm", "balanced", "standard", "standard", "air") if world.has_method("chip_preview") else {}
	world.call("rgn_build_business", small, "rnd")
	_check(String((lots[small] as Dictionary).get("biz", "")) == "rnd", "the R&D building didn't start")
	_check(int(world.call("rnd_lab_level")) == 0, "a building site is not a lab yet")
	(lots[small] as Dictionary)["days_left"] = 0.0
	_check(int(world.call("rnd_lab_level")) == 1 and float(world.call("research_points_mult")) > pts0, "an open lab should speed research")
	_check(String(world.call("rgn_buy_lot", "E2")) != "" and String(world.call("rgn_build_business", "E2", "rnd")).contains("Your R&D building"), "one R&D building per company")
	_check(String((lots["E2"] as Dictionary).get("biz", "")) == "", "second lab was built")
	world.call("_research_advance", 45.0)
	_check(int(world.call("research_state")["done"]) == 1, "45 points should finish the first breakthrough")
	if not pv0.is_empty():
		var pv1: Dictionary = world.call("chip_preview", "5nm", "balanced", "standard", "standard", "air")
		_check(float(pv1["spec"]["jth"]) < float(pv0["spec"]["jth"]), "a breakthrough should improve the next chip")
		_check(float(pv1["budget"]["design_months"]) < float(pv0["budget"]["design_months"]) and float(pv1["chance"]) > float(pv0["chance"]), "the lab should shorten design and raise the odds")
	var slowest: Dictionary = staff[0]
	world.call("research_set_lead", int(slowest["id"]))
	_check(int(world.call("research_lead")["id"]) == int(slowest["id"]), "you should be able to pick the lead")
	if failed:
		return
	# --- everyone has a scouting report ---
	for n in Founders.FOUNDERS:
		_check(Book.FOUNDERS.has(String(n["name"]) if n is Dictionary else String(n)), "no file on founder %s" % str(n))
	for c in Palettes.NPC_CAST:
		_check(Book.CAST.has(String(c["name"])), "no file on %s" % c["name"])
	for c in world.get("COMPANY_REPS"):
		_check(Book.REPS.has(String(c["name"])), "no file on %s" % c["name"])
	for c in world.get("PARTNER_REPS"):
		_check(Book.PARTNER_REPS.has(String(c["name"])), "no file on %s" % c["name"])
	for c in world.get("COMPUTER_DEAL_COMPANIES"):
		_check(Book.SUPPLIERS.has(String(c["rep"])), "no file on %s" % c["rep"])
	# ... and a life behind it, with ties that hold from both ends.
	for book in [Book.FOUNDERS, Book.REPS, Book.PARTNER_REPS, Book.SUPPLIERS, Book.CAST]:
		for n in book:
			var life := Lore.dossier(String(n))
			if life.is_empty():
				_fail("no background on %s" % n)
				return
			for key in ["from", "story", "wants"]:
				_check(String(life.get(key, "")) != "", "%s has no %s" % [n, key])
			for other in life["ties"]:
				_check((Lore.dossier(String(other)).get("ties", {}) as Dictionary).has(n), "%s knows %s, but not the other way round" % [n, other])
			# Your own founder and representative are not in your campaign.
			for absent in Book.FOUNDERS.keys() + Book.REPS.keys():
				_check(String(absent) == String(n) or not String(life["story"]).contains(String(absent)), "the story of %s names %s" % [n, absent])
	for n in Book.FOUNDERS.keys() + Book.SUPPLIERS.keys():
		_check(not Lore.look(String(n)).is_empty(), "no portrait for %s" % n)
	_check(Lore.ORIGINS.size() == Custom.CHARACTER_PRESETS.size(), "every ready-made look needs a past")
	set_meta("hashrace_character_origin", 3)
	_check(String(world.call("scouting_report", "you").get("story", "")) == String(Lore.ORIGINS[3]["story"]), "your report should tell the past you picked")
	remove_meta("hashrace_character_origin")
	_check(not (world.call("scouting_report", "you") as Dictionary).has("story"), "an older save has no past to tell")
	if failed:
		return
	var folk: Array = world.call("scouting_people")
	var known := {}
	for row in folk:
		known[String(row["id"])] = String(row["name"])
	var groups := {}
	for row in folk:
		groups[row["group"]] = int(groups.get(row["group"], 0)) + 1
		var rep: Dictionary = world.call("scouting_report", String(row["id"]))
		if rep.is_empty() or String(rep["name"]) == "" or (rep["ratings"] as Array).is_empty() or (rep["lines"] as Array).size() < 2:
			_fail("no scouting report on %s: %s" % [str(row), str(rep)])
			return
		for l in rep["lines"]:
			_check(not _leftover(String(l)), "unfilled report line: " + String(l))
		for tie in rep.get("ties", []):
			_check(String(known.get(tie[0], "")) == String(tie[1]), "%s's tie to %s opens the wrong report" % [rep["name"], tie[1]])
		if not String(row["id"]).begins_with("hof:") and String(row["id"]) != "robot:patch":
			_check(world.call("scouting_portrait", String(row["id"]), int(rep["cast"])) != null, "no portrait of %s" % rep["name"])
	_check(groups.size() >= 7, "groups: %s" % str(groups))
	var card: Dictionary = world.call("rgn_codex", {"type": "person", "cast": 14})
	_check(not card.is_empty() and str(card).contains("SCOUTING REPORT"), "people on the maps need a hover card")
	# --- dialogue and stories use live facts ---
	world.set("run_ready", true)
	world.set("dialogue_cache_key", "")
	var ctx: Dictionary = world.call("dialogue_context")
	_check(bool(ctx["flags"].get("lab", false)) and bool(ctx["flags"].get("bought", false)) and bool(ctx["flags"].get("breakthrough", false)), "context flags: %s" % str(ctx["flags"]))
	for who in ["rival", "partner", "crew", "local"]:
		var said: Array = Dialogue.lines(who, ctx)
		_check(said.size() >= 3, "%s has little to say" % who)
		for l in said:
			_check(not _leftover(String(l)), "unfilled line: " + String(l))
			_check(not String(l).contains("the a ") and not String(l).contains("the an "), "clumsy line: " + String(l))
	var everything := {}
	for f in ctx["flags"]:
		everything[f] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var wire := Wire.new_state(0.0)
	var told: Array = []
	for d in range(1, 731):
		for s in Wire.update(wire, float(d), ctx, rng):
			told.append(String(s["text"]))
			_check(not _leftover(String(s["text"])), "unfilled story: " + String(s["text"]))
	_check(told.size() >= 20 and told.size() <= 180, "two years of stories: %d" % told.size())
	# The day runs, posts and saves.
	var log0 := (world.call("franchise_effects", "player") as Dictionary).size()
	for i in range(40):
		world.set("elapsed_campaign_days", float(world.get("elapsed_campaign_days")) + 1.0)
		world.call("_impact_day", 1.0)
	_check(log0 > 0 and not (player["story_wire"] as Dictionary)["seen"].is_empty(), "forty days without a story")
	# --- the desk ---
	for tab in ["ratings", "research", "people"]:
		world.call("open_impact_desk", tab)
		await process_frame
		await process_frame
	world.call("open_impact_desk", "people", "founder:0")
	await process_frame
	_check(world.get("impact_desk").visible and String(world.get("impact_desk").group) == "FOUNDERS", "the desk should open on a person")
	world.get("impact_desk").call("jump_to", "cast:25")
	await process_frame
	_check(String(world.get("impact_desk").person) == "cast:25" and String(world.get("impact_desk").group) == "LOCALS", "a tie should open that person's report")
	world.get("impact_desk").call("close")
	# Journal offers.
	var n0 := float(player["cash"])
	(world.get("campaign_story").state as Dictionary)["pending"] = {"id": "class_all", "kind": "choice", "title": "Masterclass", "body": "", "day": 0.0, "choices": []}
	world.call("_story_choice", "class_all")
	_check(is_equal_approx(float(player["cash"]), n0 - 90000.0), "the masterclass should cost $90,000")
	# Scouting costs what the button says.
	var pros: Array = (world.get("franchise") as Dictionary)["prospects"]
	for p in pros:
		if not bool(p.get("scouted", false)):
			var quote := float(world.call("franchise_scout_person_cost"))
			var c0 := float(player["cash"])
			world.call("franchise_scout_person", int(p["id"]))
			if float(player["cash"]) < c0:
				_check(is_equal_approx(c0 - float(player["cash"]), quote), "scouting charged %f, quoted %f" % [c0 - float(player["cash"]), quote])
			break
	if failed:
		return
	print("V232 PASS: impact, research, %d scouting reports, %d stories in two years" % [folk.size(), told.size()])
	quit(0)
