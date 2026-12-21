extends SceneTree

# v0.225 Legacy milestones and unlocks (kept in a profile file), the new
# vehicles and work fleets, the logistics and field repair companies, the
# scorecard, activist funds, the counter-bid and a takeover that ends the
# campaign.

const Legacy = preload("res://systems/legacy.gd")
const FleetBiz = preload("res://systems/fleet_business.gd")
const Vehicles = preload("res://systems/vehicles.gd")
const CarModels = preload("res://scripts/car_models.gd")
const Logo = preload("res://systems/logo_art.gd")
const Halving = preload("res://systems/halving_economy.gd")
const PROFILE := "user://test_v225_legacy.json"

var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	if failed:
		return
	failed = true
	push_error("V225 FAIL: " + message)
	quit(1)

func _run() -> void:
	# A clean profile of our own: never the player's.
	Legacy.path_override = PROFILE
	if FileAccess.file_exists(PROFILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PROFILE))

	# --- rules without a world ---
	for k in ["grand", "hyper", "van", "heavy", "boxtruck"]:
		if not CarModels.has_model(k) or not CarModels.ENDS.has(k) or Vehicles.info(k).is_empty():
			_fail("%s has no art or data" % k)
			return
	for k in Vehicles.WORK:
		if not Vehicles.is_work(k) or Vehicles.ORDER.has(k):
			_fail("%s should be a work vehicle" % k)
			return
	if Vehicles.ALL.size() != Vehicles.ORDER.size() + Vehicles.WORK.size() or Vehicles.cargo("boxtruck") <= Vehicles.cargo("pickup"):
		_fail("vehicle lists or cargo")
		return
	if Vehicles.unlock_cash("hyper") != float(Vehicles.info("hyper")["price"]) or Vehicles.unlock_cash("grand") <= Vehicles.unlock_cash("van"):
		_fail("vehicles unlock at their price")
		return
	for m in Legacy.MILESTONES:
		for u in m["unlocks"]:
			if String(u).begins_with("veh_"):
				_fail("vehicles unlock with money now, not milestones")
				return
	for m in Legacy.MILESTONES:
		for u in m["unlocks"]:
			if not Legacy.UNLOCKS.has(String(u)):
				_fail("unknown unlock %s" % u)
				return
	for ch in Legacy.CHARTER_ORDER:
		var need := String(Legacy.CHARTERS[ch]["unlock"])
		if need != "" and Legacy.source_of(need).is_empty():
			_fail("charter %s can never unlock" % ch)
			return
	if Halving.scenario_drift("supercycle") <= Halving.scenario_drift("bull") or Halving.scenario_drift("winter") >= Halving.scenario_drift("bear"):
		_fail("scenario drifts")
		return
	if Logo.COUNT != Logo.NAMES.size() or Logo.BASE >= Logo.COUNT or Logo.logo_unlock(Logo.BASE) == "" or Logo.palette_unlock(Logo.BASE_PALETTES) == "":
		_fail("legacy logos and palettes")
		return
	# Score and grade climb with a better run; a takeover costs points.
	var small := {"value": 5.0e6, "peak_th": 5000.0}
	var big := {"value": 2.0e9, "peak_th": 2.0e6, "best_year": 4.0e7, "awards": 12, "buyouts": 3, "defended": 1, "halvings": 3, "ipo": true, "objective": true, "runs_done": 40, "fleet_cos": 2}
	if Legacy.score(big) <= Legacy.score(small) or Legacy.grade(Legacy.score(big)) != "S" or Legacy.grade(Legacy.score(small)) != "D":
		_fail("score/grade: %d %d" % [Legacy.score(big), Legacy.score(small)])
		return
	var taken := big.duplicate()
	taken["taken_over"] = true
	if Legacy.score(taken) >= Legacy.score(big):
		_fail("a takeover should cost points")
		return
	# Fleet companies: a box truck pays, more level, more use.
	var lm := FleetBiz.logistics_month({"boxtruck": 3}, 1)
	if float(lm["profit"]) <= 0.0 or float(FleetBiz.logistics_month({"boxtruck": 3}, 5)["profit"]) <= float(lm["profit"]):
		_fail("logistics books: %s" % str(lm))
		return
	if float(FleetBiz.repair_month(2, 1, 80.0)["profit"]) <= float(FleetBiz.repair_month(2, 1, 40.0)["profit"]):
		_fail("better diagnostics should earn more")
		return

	# --- in the game ---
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
	for i in range(10):
		await process_frame
	world.call("legacy_reload")
	var player: Dictionary = world.get("player")
	var rivals: Array = world.get("rivals")
	# Vehicles unlock the first time cash reaches their price, with an alert.
	player["cash"] = 100000.0
	world.call("vehicle_unlock_check", false)
	if bool(world.call("vehicle_unlocked", "grand")) or not bool(world.call("vehicle_unlocked", "van")):
		_fail("at $100K the van is open and the grand tourer is not")
		return
	var msg := String(world.call("vehicle_buy", "grand"))
	if not msg.begins_with("LOCKED") or not msg.contains("cash") or (world.call("vehicle_owned") as Array).has("grand"):
		_fail("bought a locked car: " + msg)
		return
	player["cash"] = 300000.0
	var fresh: Array = world.call("vehicle_unlock_check")
	if not fresh.has("grand") or fresh.has("hyper") or not (world.call("vehicles_new") as Array).has("grand"):
		_fail("$300K should unlock the grand tourer, not the hypercar: %s" % str(fresh))
		return
	var announced := false
	for line in world.get("rgn_news"):
		if String(line).contains("NEW VEHICLE") and String(line).contains("Luxury Grand Tourer"):
			announced = true
	if not announced:
		_fail("no NEW VEHICLES AVAILABLE headline")
		return
	player["cash"] = 50000.0
	world.call("vehicle_unlock_check")
	if not bool(world.call("vehicle_unlocked", "grand")):
		_fail("an unlock should stay when cash dips")
		return
	world.call("vehicles_seen")
	if not (world.call("vehicles_new") as Array).is_empty():
		_fail("the dealer visit should clear the NEW tags")
		return
	player["cash"] = 5000000.0
	var up0 := float(world.call("vehicle_upkeep_per_year"))
	world.call("vehicle_buy", "van")
	msg = String(world.call("vehicle_buy", "van"))
	if int(world.call("vehicle_count", "van")) != 2 or not msg.contains("2 in the fleet"):
		_fail("second van: " + msg)
		return
	if not is_equal_approx(float(world.call("vehicle_upkeep_per_year")) - up0, Vehicles.upkeep("van") * 2.0):
		_fail("fleet upkeep should count every van")
		return
	world.call("vehicle_sell", "van")
	if int(world.call("vehicle_count", "van")) != 1:
		_fail("selling one van of two")
		return

	# Logistics: not yet (one truck, no runs), then yes.
	var req: Dictionary = world.call("fleet_requirements", "logistics")
	if bool(req["ok"]):
		_fail("logistics open with no trucks")
		return
	for i in range(3):
		world.call("vehicle_buy", "boxtruck")
	player["runs_done"] = 12
	msg = String(world.call("fleet_found", "logistics"))
	if not msg.begins_with("FOUNDED") or (world.call("fleet_co", "logistics") as Dictionary).is_empty():
		_fail("found logistics: " + msg)
		return
	var cash := float(player["cash"])
	var books: Dictionary = world.call("fleet_books", world.call("fleet_co", "logistics"))
	world.call("_fleet_month")
	if absf(float(player["cash"]) - cash - float(books["profit"])) > 1.0 or float(books["profit"]) <= 0.0:
		_fail("logistics month: %s" % str(books))
		return
	if float(world.call("fleet_cos_value")) <= 0.0:
		_fail("the company should be worth something")
		return

	# Field repair: needs a facility with trainers.
	if bool((world.call("fleet_requirements", "repair") as Dictionary)["ok"]):
		_fail("repair open with no training facility")
		return
	var fr: Dictionary = world.get("franchise")
	var me: Dictionary = fr["companies"]["player"]
	me["facility"] = 2
	msg = String(world.call("fleet_found", "repair"))
	if not msg.begins_with("FOUNDED"):
		_fail("found repair: " + msg)
		return
	# Board faults get a half-price, next-day crew.
	var job := {"type": "fault", "kind": "hashboards", "crates": 4, "delivered": 0}
	var base: Dictionary = load("res://systems/service_runs.gd").crew_quote(job, 1.0)
	var adj: Dictionary = world.call("fleet_crew_adjust", job, base.duplicate())
	if not is_equal_approx(float(adj["cost"]), float(base["cost"]) * FleetBiz.REPAIR_CREW_MULT) or float(adj["days"]) > 1.0:
		_fail("repair crew: %s vs %s" % [str(adj), str(base)])
		return

	# Milestones: founding both and 25 runs earned three, saved to the file.
	player["runs_done"] = 25
	world.call("_legacy_check")
	var prof := Legacy.load_profile()
	for id in ["logistics", "repair_co", "road_warrior"]:
		if not Legacy.earned(prof, id):
			_fail("milestone %s not saved" % id)
			return
	world.call("vehicle_unlock_check")
	msg = String(world.call("vehicle_buy", "heavy"))
	if not (world.call("vehicle_owned") as Array).has("heavy"):
		_fail("heavy with the cash for it: " + msg)
		return
	# A legacy logo is locked until its milestone.
	msg = String(world.call("brand_set_logo", Logo.BASE, 0))
	if not msg.begins_with("LOCKED"):
		_fail("legacy logo should be locked: " + msg)
		return

	# Charters: a locked one falls back to standard; an open one applies.
	world.call("legacy_apply_charter", "raider")
	if String(world.call("legacy_charter")) != "standard":
		_fail("locked charter applied")
		return
	var trucks := int(world.call("vehicle_count", "boxtruck"))
	world.call("legacy_apply_charter", "freight")
	if String(world.call("legacy_charter")) != "freight" or int(world.call("vehicle_count", "boxtruck")) < 1:
		_fail("freight charter: %d trucks" % trucks)
		return
	player["charter"] = "standard"

	# --- the stock market: go public, activists, a counter-bid, a takeover ---
	player["cash"] = 80000000.0
	msg = String(world.call("stock_ipo", 3))
	if not bool(world.call("stock_public")):
		_fail("ipo: " + msg)
		return
	var st: Dictionary = world.call("stock_state")
	world.set("activist_roll_override", 0.0)
	world.call("_activist_month")
	world.set("activist_roll_override", 0.99)
	var acts: Dictionary = st.get("activists", {})
	if acts.is_empty():
		_fail("no activist bought in")
		return
	var fund := String(acts.keys()[0])
	if float(world.call("stock_float")) + float(world.call("activist_shares")) + float(st["insider"]) > float(world.call("stock_shares")) + 1.0:
		_fail("activist shares double-counted in the float")
		return
	(acts[fund] as Dictionary)["demand"] = "buyback"
	world.set("elapsed_campaign_days", float(world.get("elapsed_campaign_days")) + 91.0)
	msg = String(world.call("stock_buyback", 1))
	world.call("_activist_month")
	if not bool((acts[fund] as Dictionary).get("friendly", false)):
		_fail("a buyback should satisfy the fund: " + msg)
		return

	# A raider bids; you counter-bid and it dies.
	var raider := -1
	for i in range(rivals.size()):
		if not bool(rivals[i].get("merged", false)):
			raider = i
			break
	st["holders"]["r%d" % raider] = float(world.call("stock_shares")) * 0.21
	st["bid"] = {"idx": raider, "start": 0.0, "deadline": float(world.get("elapsed_campaign_days")) + 30.0, "tender": float(world.call("stock_price")) * 1.3}
	var cq: Dictionary = world.call("takeover_counter_quote")
	if not bool(cq["ok"]):
		_fail("counter-bid quote: %s" % cq["why"])
		return
	msg = String(world.call("takeover_counter_bid"))
	if not (st["bid"] as Dictionary).is_empty() or float(world.call("stock_stake_share", raider)) < 0.249:
		_fail("counter-bid: " + msg)
		return
	world.call("legacy_reload")
	if not Legacy.earned(Legacy.load_profile(), "fend_off"):
		_fail("beating a bid should earn Poison Pill")
		return

	# Founders sold down, a hostile fund and a juicy offer: they take it.
	(st["holders"] as Dictionary).erase("r%d" % raider)
	st["insider"] = float(world.call("stock_shares")) * 0.30
	(acts[fund] as Dictionary)["friendly"] = false
	(acts[fund] as Dictionary)["hostile"] = true
	var other := -1
	for i in range(rivals.size()):
		if i != raider and not bool(rivals[i].get("merged", false)):
			other = i
			break
	st["holders"]["r%d" % other] = float(world.call("stock_shares")) * 0.30
	st["bid"] = {"idx": other, "start": 0.0, "deadline": float(world.get("elapsed_campaign_days")) - 1.0, "tender": float(world.call("stock_price")) * 1.6}
	var t: Dictionary = world.call("takeover_tender_outcome", other, st["bid"])
	if float(t["after"]) < 0.5:
		_fail("this offer should close: %s" % str(t))
		return
	world.call("_stock_resolve_bid")
	if String(player.get("taken_over", "")) != String(rivals[other]["name"]) or not bool(world.get("campaign_complete")):
		_fail("the takeover should end the campaign")
		return
	var card: Dictionary = world.call("legacy_scorecard")
	if not String(card["outcome"]).begins_with("Taken over") or not (String(card["grade"]) in ["S", "A", "B", "C", "D"]):
		_fail("scorecard: %s" % str(card))
		return
	var runs: Array = Legacy.load_profile()["runs"]
	if runs.is_empty() or not String((runs[0] as Dictionary)["outcome"]).begins_with("Taken over"):
		_fail("the finished run was not kept")
		return
	var desk: Variant = world.get("career_desk")
	if desk == null or not (desk as CanvasLayer).visible:
		_fail("the scorecard should open when the run ends")
		return

	Legacy.path_override = ""
	print("V225 PASS")
	quit(0)
