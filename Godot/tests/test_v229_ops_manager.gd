extends SceneTree

# v0.229 The operations manager: appointed from the roster or a robot bought
# or leased on the ROBOTS market page; acts by the rules (crews within the
# budget, run schedule, idle machines, power contracts); walks up with a
# report but never interrupts anyone; leaves when released.

const OM = preload("res://systems/ops_manager.gd")
const Data = preload("res://systems/shop_catalog_data.gd")
const Art = preload("res://scripts/catalog_art.gd")
const RobotArt = preload("res://scripts/robot_art.gd")

var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	if failed:
		return
	failed = true
	push_error("V229 FAIL: " + message)
	quit(1)

func _key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)

func _wait(world: Node, wanted: String, seconds: float) -> bool:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame
		if String(world.get_meta("hashrace_om_state", "")) == wanted:
			return true
	return false

func _fault(world: Node, kind: String) -> Dictionary:
	(world.get("player") as Dictionary)["service_jobs"] = []
	var rules := preload("res://systems/service_runs.gd")
	return world.call("_runs_add", rules.make_fault(kind, 0, float(world.get("elapsed_campaign_days")) - 10.0, 1.0, [0.2, 0.2]))

func _run() -> void:
	# --- rules ---
	var last_price := 0.0
	for m in OM.ROBOTS:
		if (m["attrs"] as Dictionary).size() != 10 or float(m["price"]) <= last_price:
			_fail("robots need ten ratings and rising prices: %s" % String(m["id"]))
			return
		last_price = float(m["price"])
		for row in OM.SPEC_ROWS:
			if not (m as Dictionary).has(row[0]):
				_fail("%s has no %s" % [String(m["id"]), String(row[0])])
				return
		if String(m["id"]) != "patch" and RobotArt.frames(String(m["id"])).size() != 8:
			_fail("%s needs its walking sprite" % String(m["id"]))
			return
	if OM.robot_ovr(OM.robot("paragon")) <= OM.robot_ovr(OM.robot("steward")):
		_fail("the flagship should outrate the entry model")
		return
	var weak := OM.perks(50, false)
	var strong := OM.perks(90, false)
	if float(strong["respond_days"]) >= float(weak["respond_days"]) or float(strong["crew_mult"]) >= float(weak["crew_mult"]) or float(OM.perks(90, true)["respond_days"]) >= float(strong["respond_days"]):
		_fail("better managers and robots should react faster and get cheaper crews")
		return

	# --- the world ---
	set_meta("hashrace_campaign_years", 12)
	set_meta("hashrace_company_idx", 0)
	set_meta("hashrace_run_goal", "survive")
	set_meta("hashrace_run_market", "bull")
	set_meta("hashrace_run_power", "market")
	set_meta("hashrace_run_region", "center")
	set_meta("hashrace_tutorial", false)
	set_meta("hashrace_campaign_regression", true)
	var world := (load("res://scenes/world.tscn") as PackedScene).instantiate()
	root.add_child(world)
	current_scene = world
	for i in range(12):
		await process_frame
	world.call("clock_set_speed", 0)
	var p: Dictionary = world.get("player")
	p["cash"] = 5.0e6
	if not (world.call("om_info") as Dictionary).is_empty() or absf(float(world.call("robots_fault_mult")) - 1.0) > 0.001:
		_fail("a new company has no manager and no robots")
		return

	# --- a person from the roster ---
	var rows: Array = world.call("om_candidates")
	if rows.is_empty():
		_fail("the roster should offer candidates")
		return
	var pick: Dictionary = rows[0]
	world.call("om_appoint", "person", int(pick["id"]))
	var info: Dictionary = world.call("om_info")
	if String(info["name"]) != String(pick["name"]) or String(info["type"]) != "person":
		_fail("the best candidate should be the manager: %s" % str(info))
		return

	# Faults: off leaves them, a budget sends a crew once the manager reacts.
	world.call("om_set_rule", "repairs", "off")
	var job := _fault(world, "breaker")
	var perks: Dictionary = info["perks"]
	world.call("_om_faults", world.call("om_rules"), perks)
	if float(job["crew_until"]) >= 0.0 or (world.call("om_needs") as Array).is_empty():
		_fail("with repairs off the fault should wait and be raised with you")
		return
	world.call("om_set_rule", "repairs", "any")
	var cash0 := float(p["cash"])
	var quote := float((world.call("runs_crew_quote", String(job["id"])) as Dictionary)["cost"])
	world.call("_om_faults", world.call("om_rules"), perks)
	if float(job["crew_until"]) < 0.0 or absf(cash0 - float(p["cash"]) - quote) > 1.0 or absf(float(world.call("om_state")["spent"]) - quote) > 1.0:
		_fail("the manager should send a crew and count the cost")
		return
	job = _fault(world, "breaker")
	world.call("om_set_rule", "repairs", "10k")
	world.call("om_state")["spent"] = 9999.0
	world.call("_om_faults", world.call("om_rules"), perks)
	if float(job["crew_until"]) >= 0.0 or not String((world.call("om_needs") as Array)[0][1]).contains("budget"):
		_fail("over budget should wait for you")
		return
	job = _fault(world, "breaker")
	job["delivered"] = 1
	if not (world.call("_om_unattended") as Array).is_empty():
		_fail("a fault you're already hauling parts for is yours")
		return
	p["service_jobs"] = []

	# Run schedule: whichever policy earns most, checked by hand.
	world.call("rgn_buy_miners", 40)
	world.call("om_set_rule", "hours", "auto")
	world.call("_om_hours", world.call("om_rules"))
	var chosen := String(world.call("clock_policy"))
	var best := -1.0e18
	for policy in ["always", "skip_peak", "smart"]:
		p["run_policy"] = policy
		best = maxf(best, float((world.call("_scaled_financial_preview", 1.0) as Dictionary)["profit"]))
	p["run_policy"] = chosen
	var got := float((world.call("_scaled_financial_preview", 1.0) as Dictionary)["profit"])
	if got < best - maxf(5.0, absf(best) * 0.02):
		_fail("the schedule should be (nearly) the best one: %.0f vs %.0f" % [got, best])
		return

	# Power: a month of prices, then a contract; never without the rule.
	var om: Dictionary = world.call("om_state")
	om["price_days"] = 60.0
	om["price_avg"] = float(world.call("_om_market_price"))
	world.call("_om_power", world.call("om_rules"), perks)
	if float(world.get("rgn_fixed_price")) > 0.0:
		_fail("no contract may be signed while the rule says you buy the power")
		return
	world.call("om_set_rule", "power", "1")
	om["price_avg"] = float(om["price_avg"]) * 0.8
	world.call("_om_power", world.call("om_rules"), perks)
	if float(world.get("rgn_fixed_price")) > 0.0:
		_fail("power 25% dearer than usual should not be fixed")
		return
	om["price_avg"] = float(world.call("_om_market_price")) * 1.05
	world.call("_om_power", world.call("om_rules"), perks)
	if float(world.get("rgn_fixed_price")) <= 0.0:
		_fail("cheap power should be fixed under the 1-year rule")
		return

	# Machines switched off for 30 days are sold only under the rule.
	var lot: Dictionary = (p["asic_lots"] as Array)[0]
	om["idle"] = {String(lot["id"]): 31.0}
	var n0 := int(p["machines"])
	world.call("_om_machines", world.call("om_rules"))
	if int(p["machines"]) != n0:
		_fail("KEEP should keep idle machines")
		return
	world.call("om_set_rule", "machines", "sell")
	world.call("_om_machines", world.call("om_rules"))
	if int(p["machines"]) >= n0:
		_fail("SELL should sell machines that were off for 30 days")
		return

	# --- the walk-up report ---
	for i in range(80):
		await process_frame
	var npc: Node2D = world.get("om_npc")
	if npc == null or String(world.get_meta("hashrace_om_state", "")) != "parked":
		_fail("the manager should wait by the HQ")
		return
	world.set("rep_pos", world.call("tutorial_park_spot") + Vector2(160.0, 60.0))
	var spot: Vector2 = (world.get("grid_nav") as Object).call("cell_to_world", (world.get("grid_nav") as Object).call("nearest_open", (world.get("grid_nav") as Object).call("world_to_cell", world.get("rep_pos"))))
	world.set("rep_pos", spot)
	world.set("om_gap", 0.0)
	om["last_report"] = float(world.get("elapsed_campaign_days")) - 45.0
	if String(world.call("om_report_due")) == "due":
		_fail("reports should keep four real minutes apart")
		return
	world.set("om_gap", 1000.0)
	if String(world.call("om_report_due")) != "due":
		_fail("a monthly report should be due after 45 days")
		return
	# BOLT is talking: the manager waits.
	var bot: Node2D = world.get("tutorial_bot")
	bot.call("start_script", "advice", ["One moment, boss."])
	world.set("om_tick", 0.0)
	for i in range(10):
		await process_frame
	if String(world.get_meta("hashrace_om_state", "")) != "parked":
		_fail("the manager must not interrupt BOLT")
		return
	bot.call("finish")
	world.set("om_tick", 0.0)
	if not await _wait(world, "approach", 5.0):
		_fail("the manager should walk up once BOLT is done")
		return
	if bool(world.call("someone_talking")):
		_fail("you keep control while they walk over")
		return
	if not await _wait(world, "talk", 25.0):
		_fail("the manager should reach you and talk")
		return
	if not bool(world.call("someone_talking")) or bool(world.call("_clock_can_run")):
		_fail("nothing may interrupt the manager, and the clock should hold")
		return
	var pages: Array = npc.get("pages")
	if pages.size() < 3 or not String(pages[0]).contains("report"):
		_fail("the report should cover money, work done and what's next: %s" % str(pages))
		return
	for i in range(pages.size() * 2 + 2):
		if not bool(world.call("om_talking")):
			break
		_key(KEY_SPACE)
		await process_frame
		await process_frame
	if (world.call("om_reports") as Array).size() != 1 or not (world.call("om_pending_log") as Array).is_empty():
		_fail("the report should be filed and the log cleared")
		return
	if not await _wait(world, "parked", 30.0):
		_fail("the manager should walk back to the HQ")
		return
	# E beside them opens their menu; 2 opens the rules.
	world.set("rep_pos", npc.position + Vector2(-40.0, 0.0))
	bot.position = npc.position + Vector2(2000.0, 0.0)
	_key(KEY_E)
	await process_frame
	await process_frame
	if String(world.get_meta("hashrace_om_state", "")) != "menu":
		_fail("E should open the manager's menu")
		return
	_key(KEY_2)
	await process_frame
	await process_frame
	var desk: CanvasLayer = world.get("om_desk")
	if desk == null or not desk.visible or String(desk.get("tab")) != "rules":
		_fail("2 should open the rules")
		return
	for t in ["manager", "rules", "reports", "robots"]:
		desk.call("open", t)
		if (desk.get("body") as Control).get_child_count() == 0:
			_fail("the %s tab is empty" % t)
			return
	desk.call("close")

	# --- robots on their own market page ---
	var cats: Array = Data.CATEGORIES.map(func(c: Array) -> String: return String(c[0]))
	var entries: Array = (world.call("shop_entries") as Array).filter(func(e: Dictionary) -> bool: return String(e["cat"]) == "ROBOTS")
	if not cats.has("ROBOTS") or entries.size() != OM.ROBOTS.size():
		_fail("every robot should be on the ROBOTS page")
		return
	for e in entries:
		if (e["specs"] as Array).size() < 13 or not Art.has_art(String(e["art"])) or (e["actions"] as Array).size() < 2:
			_fail("%s needs ratings, specs, a picture and buy and lease buttons" % String(e["name"]))
			return
	p["cash"] = 3.0e6
	var before := float((world.call("_scaled_financial_preview", 30.0) as Dictionary)["profit"])
	world.call("shop_buy", "robot:patch", "robot_buy")
	if absf(3.0e6 - float(p["cash"]) - 74000.0) > 1.0 or float(world.call("robots_fault_mult")) >= 1.0:
		_fail("buying the inspector should cost its price and cut faults")
		return
	if float((world.call("_scaled_financial_preview", 30.0) as Dictionary)["profit"]) >= before:
		_fail("a robot has upkeep")
		return
	if not String(world.call("om_appoint", "robot", 1)).contains("can't"):
		_fail("the inspector can't manage")
		return
	world.call("shop_buy", "robot:overseer", "robot_lease")
	var uid := int(((world.call("robots_owned") as Array)[1] as Dictionary)["uid"])
	if String(world.call("om_info")["type"]) != "person":
		_fail("a new robot shouldn't push out your manager")
		return
	world.call("om_appoint", "robot", uid)
	info = world.call("om_info")
	if String(info["type"]) != "robot" or int(info["rating"]) != OM.rating(OM.robot("overseer")["attrs"]):
		_fail("the robot should take over: %s" % str(info))
		return
	await process_frame
	if int(npc.get("person")) != -1 or (npc.get("frames") as Array).size() != 8:
		_fail("the manager on campus should look like the robot")
		return
	if not String(world.call("robot_update", uid)).contains("next firmware"):
		_fail("firmware comes out once a year")
		return
	world.call("robot_sell", uid)
	if not (world.call("om_info") as Dictionary).is_empty():
		_fail("returning the robot should leave the job open")
		return

	# --- losing the person ---
	world.call("om_appoint", "person", int(pick["id"]))
	(world.call("_fr_company", "player")["staff"] as Array).erase(world.call("_fr_find", int(pick["id"])))
	world.call("_om_after_settle", 1.0)
	if not (world.call("om_state") as Dictionary).is_empty():
		_fail("a manager who left the company can't stay in the job")
		return
	# It all survives a save.
	world.call("om_appoint", "person", int((world.call("om_candidates") as Array)[0]["id"]))
	var copy: Dictionary = JSON.parse_string(JSON.stringify({"om": p["om"], "robots": p["robots"], "om_rules": p["om_rules"]}))
	p.merge(copy, true)
	world.call("settle_days", 1.0)
	if (world.call("om_info") as Dictionary).is_empty() or (world.call("robot_rows") as Array).size() != 1:
		_fail("the manager and robots should survive a save")
		return
	print("V229 PASS: roster or robot manager, crews within budget, best hours, contracts and sales only by rule, walk-up report that never interrupts, robots market with ratings, specs, buy and lease")
	quit(0)
