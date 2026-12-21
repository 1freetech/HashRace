extends SceneTree

# v0.217 Difficulty presets and sliders, the hashprice desk (swaps, floors,
# fire sales) and service runs (faults, parts, pickups, cargo knocks, crews).

const Difficulty = preload("res://systems/difficulty.gd")
const HashMarket = preload("res://systems/hash_market.gd")
const ServiceRuns = preload("res://systems/service_runs.gd")
const Vehicles = preload("res://systems/vehicles.gd")

var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	if failed:
		return
	failed = true
	push_error("V217 FAIL: " + message)
	quit(1)

func _near(a: float, b: float, tol: float) -> bool:
	return absf(a - b) <= tol * maxf(1.0, absf(b))

func _run() -> void:
	_pure_difficulty()
	if failed:
		return
	_pure_market()
	if failed:
		return
	_pure_runs()
	if failed:
		return
	await _setup_screen()
	if failed:
		return
	await _live()
	if not failed:
		print("V217 PASS")
		quit(0)

func _pure_difficulty() -> void:
	for name in Difficulty.ORDER:
		if Difficulty.match_preset(Difficulty.preset(String(name))) != String(name):
			_fail("preset %s does not match itself" % name)
			return
	var last := -1.0
	for name in Difficulty.ORDER:
		var sc := Difficulty.score(Difficulty.preset(String(name)))
		if sc <= last:
			_fail("challenge score should rise easy to expert: %s %.3f" % [name, sc])
			return
		last = sc
	var custom := Difficulty.preset("hard")
	custom["power"] = 1.5
	if Difficulty.match_preset(custom) != "custom" or Difficulty.label(custom) != "CUSTOM":
		_fail("a moved slider should read CUSTOM")
		return
	var wild := Difficulty.normalize({"cash": 99.0, "events": -3.0, "rush": "fast"})
	if float(wild["cash"]) != 3.0 or float(wild["events"]) != 0.0 or float(wild["rush"]) != 1.0 or wild.size() != Difficulty.SLIDERS.size():
		_fail("normalize should clamp and fill: %s" % str(wild))
		return
	if Difficulty.value_text("events", 0.0) != "OFF":
		_fail("events at zero should read OFF")

func _pure_market() -> void:
	var spot := 50.0
	var cut := HashMarket.halving_cut(3.125, 0.1)
	if cut <= 0.5 or cut >= 0.6:
		_fail("halving keeps the fee share: cut %.3f" % cut)
		return
	var plain := HashMarket.swap_strike(spot, 180.0, -1.0, cut)
	var halving := HashMarket.swap_strike(spot, 180.0, 60.0, cut)
	if plain >= spot or halving >= plain * 0.8:
		_fail("forward strikes: spot %.2f plain %.2f with halving %.2f" % [spot, plain, halving])
		return
	var p7 := HashMarket.floor_premium(spot, 0.7, 180.0, -1.0, cut)
	var p8 := HashMarket.floor_premium(spot, 0.8, 180.0, -1.0, cut)
	var p9 := HashMarket.floor_premium(spot, 0.9, 180.0, -1.0, cut)
	if not (p7 > 0.0 and p8 > p7 and p9 > p8 and p9 < spot * 0.9):
		_fail("floor premiums should rise with the strike: %.3f %.3f %.3f" % [p7, p8, p9])
		return
	if HashMarket.floor_premium(spot, 0.8, 365.0, -1.0, cut) <= p8:
		_fail("a longer floor should cost more")
		return
	var swap := {"kind": "swap", "ph": 2.0, "strike": 40.0}
	var flo := {"kind": "floor", "ph": 2.0, "strike": 40.0}
	if HashMarket.daily_payout(swap, 30.0) != 20.0 or HashMarket.daily_payout(swap, 50.0) != -20.0:
		_fail("swap payouts")
		return
	if HashMarket.daily_payout(flo, 30.0) != 20.0 or HashMarket.daily_payout(flo, 50.0) != 0.0:
		_fail("floor payouts")
		return
	if HashMarket.fire_sale_price(1000.0, -0.3) >= 600.0 or HashMarket.fire_sale_price(1000.0, -1.0) != 400.0:
		_fail("fire-sale pricing")

func _pure_runs() -> void:
	if ServiceRuns.pick_kind(0.0, false) != "hashboards" or ServiceRuns.pick_kind(0.9999, false) != "network":
		_fail("fault picking at the ends")
		return
	var job := ServiceRuns.make_fault("pump", 2, 10.0, 1.0, [0.0, 0.0])
	if int(job["crates"]) != 1 or not _near(float(job["loss"]), 0.12, 0.001) or String(job["pickup"]) != "cooling_dealer":
		_fail("pump job: %s" % str(job))
		return
	var big := ServiceRuns.make_fault("hashboards", 2, 10.0, 1000.0, [1.0, 0.0])
	if int(big["crates"]) <= 8:
		_fail("a 1 GW site needs more parts: %d" % int(big["crates"]))
		return
	if ServiceRuns.escalate(job, 12.0) != "" or ServiceRuns.escalate(job, 15.0) != "worse" or ServiceRuns.escalate(job, 20.0) != "dead":
		_fail("escalation steps")
		return
	if ServiceRuns.bump_damage(2.6, Vehicles.handling("motorcycle")) <= ServiceRuns.bump_damage(3.4, Vehicles.handling("pickup")):
		_fail("a knock should hurt a motorcycle load more than a pickup's")
		return
	if Vehicles.cargo("pickup") <= Vehicles.cargo("suv") or Vehicles.cargo("suv") <= Vehicles.cargo("motorcycle"):
		_fail("cargo should rise motorcycle < suv < pickup")
		return
	if ServiceRuns.hops({"east": Vector2i(2, 1), "west": Vector2i(0, 1)}, "east", "west") != 2:
		_fail("east to west is two maps")
		return
	if ServiceRuns.rush_seconds(2, 0.5) >= ServiceRuns.rush_seconds(2, 1.0):
		_fail("less rush time on a harder setting")

func _setup_screen() -> void:
	var setup := (load("res://scenes/campaign_setup.tscn") as PackedScene).instantiate()
	root.add_child(setup)
	for i in range(3):
		await process_frame
	var b: Button = setup.get("difficulty_button")
	if not is_instance_valid(b) or not b.text.begins_with("DIFFICULTY: "):
		_fail("setup screen has no difficulty button")
		return
	setup.call("_open_difficulty")
	var panel: CanvasLayer = setup.get("difficulty_panel")
	panel.call("_pick_preset", "expert")
	if not b.text.contains("EXPERT"):
		_fail("picking EXPERT should update the button: %s" % b.text)
		return
	var sliders: Dictionary = panel.get("sliders")
	(sliders["power"] as HSlider).value = 1.55
	if not b.text.contains("CUSTOM") or not _near(float((setup.get("run_difficulty") as Dictionary)["power"]), 1.55, 0.001):
		_fail("moving a slider should make it CUSTOM: %s" % b.text)
		return
	setup.queue_free()
	await process_frame

func _live() -> void:
	set_meta("hashrace_campaign_years", 12)
	set_meta("hashrace_company_idx", 0)
	set_meta("hashrace_run_goal", "survive")
	set_meta("hashrace_run_market", "bull")
	set_meta("hashrace_run_power", "market")
	set_meta("hashrace_run_region", "center")
	set_meta("hashrace_tutorial", false)
	set_meta("hashrace_campaign_regression", true)
	set_meta("hashrace_run_difficulty", Difficulty.preset("expert"))
	var world := (load("res://scenes/world.tscn") as PackedScene).instantiate()
	root.add_child(world)
	current_scene = world
	for i in range(10):
		await process_frame
	var player: Dictionary = world.get("player")
	if String(world.call("diff_label")) != "EXPERT" or not _near(float(world.call("_diff_mult", "power")), 1.25, 0.001):
		_fail("expert difficulty not applied: %s" % str(player.get("difficulty")))
		return
	# Starting cash scales with the slider.
	var cash := float(player["cash"])
	var hard := Difficulty.preset("hard")
	hard["cash"] = 2.0
	world.call("_diff_start", hard)
	if not _near(float(player["cash"]), cash * 2.0, 0.0001):
		_fail("starting cash x2: %.0f -> %.0f" % [cash, float(player["cash"])])
		return
	# Power, hardware and interest sliders, mid-run.
	var p0: float = world.call("_effective_power_cost")
	var model: Dictionary = world.call("_asic_buy_model")
	var a0: float = world.call("_asic_list_price", model)
	var r0: float = world.call("_loan_rate", {"spread": 0.03})
	var v := Difficulty.preset("medium")
	v["power"] = 1.5
	v["hardware"] = 1.5
	v["interest"] = 2.0
	v["cash"] = 0.25
	world.call("diff_set", v)
	if float((player["difficulty"] as Dictionary)["cash"]) != 2.0:
		_fail("starting cash should stay locked mid-run")
		return
	var p1: float = world.call("_effective_power_cost")
	var a1: float = world.call("_asic_list_price", model)
	var r1: float = world.call("_loan_rate", {"spread": 0.03})
	if not _near(p1 / p0, 1.5 / 1.1, 0.01) or not _near(a1 / a0, 1.5 / 1.1, 0.001) or r1 <= r0:
		_fail("sliders: power %.4f->%.4f hardware %.0f->%.0f rate %.4f->%.4f" % [p0, p1, a0, a1, r0, r1])
		return
	world.call("diff_set", Difficulty.preset("medium"))
	if String(world.call("diff_label")) != "CUSTOM":
		# Cash stays 2.0, so even Medium's sliders read as a custom mix.
		_fail("locked cash should make the label CUSTOM")
		return

	# A test fleet: a 1 MW hall at Oil Fields plus HQ City's power.
	player["cash"] = 80000000.0
	player["machines"] = 0
	player["asic_lots"] = []
	var sites: Array = world.get("rgn_sites")
	var oil: Dictionary = sites[2]
	oil["claimed"] = true
	oil["modules"] = [{"mw": 1.0, "style": "hall", "use": "self", "days_left": 0.0, "label": "Test hall"}]
	player["mw"] = 2.0
	player["machine_capacity"] = int(player.get("machine_capacity", 0)) + 2000
	world.call("rgn_buy_miners", 300)
	var ph: float = world.call("hp_player_ph")
	if ph <= 0.0:
		_fail("no hashrate to hedge")
		return

	# A swap: collateral up front; it pays when hashprice falls.
	var spot: float = world.call("hp_spot")
	var q: Dictionary = world.call("hp_quote_swap", 0.5, 90.0)
	var cash0 := float(player["cash"])
	var msg := String(world.call("hp_sign_swap", 0.5, 90.0))
	if not msg.begins_with("SWAP SIGNED") or not _near(cash0 - float(player["cash"]), float(q["collateral"]), 0.001):
		_fail("swap signing: %s" % msg)
		return
	if float(q["strike"]) >= spot:
		_fail("swap strike above spot")
		return
	var fq: Dictionary = world.call("hp_quote_floor", 0.8, 0.5, 90.0)
	world.call("hp_sign_floor", 0.8, 0.5, 90.0)
	if (world.call("hp_hedges") as Array).size() != 2:
		_fail("two hedges expected")
		return
	if (world.call("hp_quote_swap", 0.5, 90.0) as Dictionary)["ph"] > 0.0001:
		_fail("a 90% cap should leave no room after two 50% hedges")
		return
	# Hashprice halves: the swap and the floor both pay.
	world.set("btc_price", float(world.get("btc_price")) * 0.5)
	player["hp_last"] = float(world.call("hp_spot"))
	world.call("_hp_after_settle", 1.0)
	var hs: Array = world.call("hp_hedges")
	var swap: Dictionary = hs[0]
	var flo: Dictionary = hs[1]
	var hp_now: float = world.call("hp_spot")
	if not _near(float(swap["settled"]), (float(swap["strike"]) - hp_now) * float(swap["ph"]), 0.001) or float(swap["settled"]) <= 0.0:
		_fail("swap settlement %.2f" % float(swap["settled"]))
		return
	if float(flo["settled"]) <= 0.0:
		_fail("floor should pay below its strike")
		return
	if (world.call("hp_history") as Array).is_empty():
		_fail("hashprice history should record")
		return
	# Close the swap early: collateral back plus the mark-to-market.
	var cv: float = world.call("hp_close_value", String(swap["id"]))
	var cash1 := float(player["cash"])
	world.call("hp_close", String(swap["id"]))
	if not _near(float(player["cash"]) - cash1, cv + float(swap["collateral"]), 0.001) or cv <= 0.0:
		_fail("closing the swap: value %.0f" % cv)
		return
	world.set("btc_price", float(world.get("btc_price")) * 2.0)

	# Fire sale: an offer from rival 0, bought in full, ships as a tagged lot.
	var rivals: Array = world.get("rivals")
	var r0m := int(rivals[0]["machines"])
	var fmodel := {"id": "s19j_pro", "name": "Antminer S19j Pro", "th": 104.0, "kw": 3.068, "jth": 29.5, "cooling": "air"}
	player["fire_sales"] = [{"id": "F99", "rival": 0, "name": String(rivals[0]["name"]), "model": fmodel, "count": 20,
		"unit": 500.0, "used": 1000.0, "until": float(world.get("elapsed_campaign_days")) + 20.0}]
	var orders_before := (world.get("rgn_orders") as Array).size()
	msg = String(world.call("hp_buy_fire_sale", "F99", 1.0))
	var orders: Array = world.get("rgn_orders")
	if orders.size() != orders_before + 1 or String(orders[-1]["asic_model"]["id"]) != "s19j_pro" or int(rivals[0]["machines"]) != r0m - 20:
		_fail("fire sale purchase: %s" % msg)
		return
	if not (world.call("hp_fire_sales") as Array).is_empty():
		_fail("a sold-out fire sale should close")
		return

	# Service runs. Dice at 0 roll a hashboard fault at Oil Fields and a pickup deal.
	world.set("runs_roll_override", 0.0)
	var up0: float = world.call("_uptime")
	world.call("_runs_after_settle", 1.0)
	var jobs: Array = world.call("runs_jobs")
	if jobs.size() != 2 or String(jobs[0]["kind"]) != "hashboards" or String(jobs[1]["type"]) != "pickup":
		_fail("expected a fault and a pickup deal: %s" % str(jobs))
		return
	var fault: Dictionary = jobs[0]
	var up1: float = world.call("_uptime")
	if up1 >= up0:
		_fail("a fault should cut uptime: %.4f -> %.4f" % [up0, up1])
		return
	var acts: Array = world.call("runs_actions", "asic_market", -1)
	if acts.size() != 2:
		_fail("ASIC Market should offer both loads: %s" % str(acts))
		return
	# On foot you carry one crate; the pickup truck carries sixteen.
	if int(world.call("runs_capacity")) != 1:
		_fail("on foot capacity")
		return
	world.call("vehicle_buy", "pickup")
	if int(world.call("runs_capacity")) != 16:
		_fail("pickup capacity")
		return
	msg = String(world.call("runs_load", String(fault["id"])))
	var cargo: Dictionary = world.call("runs_cargo")
	if int(cargo.get("crates", 0)) != int(fault["crates"]) or float(cargo["rush_left"]) <= 0.0:
		_fail("loading parts: %s" % msg)
		return
	if String(world.call("runs_status_line")).find("CARGO") != 0:
		_fail("HUD line while carrying")
		return
	# A hard stop at speed knocks the load; a second within the cooldown doesn't.
	var top := 144.0 * Vehicles.speed("pickup")
	if not bool(world.call("runs_motion", top, top * 0.1)) or bool(world.call("runs_motion", top, top * 0.1)):
		_fail("bump detection and cooldown")
		return
	world.set("runs_bump_cooldown", 0.0)
	if bool(world.call("runs_motion", top * 0.3, 0.0)):
		_fail("a slow stop is not a knock")
		return
	var cond := float(cargo["condition"])
	if not _near(cond, 1.0 - ServiceRuns.bump_damage(Vehicles.speed("pickup"), Vehicles.handling("pickup")), 0.001):
		_fail("knock damage %.3f" % cond)
		return
	# Wrong site, then the right one.
	if not String(world.call("runs_deliver", 0)).begins_with("These parts are for"):
		_fail("delivering to the wrong site")
		return
	var cash2 := float(player["cash"])
	msg = String(world.call("runs_deliver", 2))
	if not msg.contains("FIXED") or not msg.contains("RUSH BEATEN") or float(player["cash"]) <= cash2:
		_fail("delivery: %s" % msg)
		return
	if not _near(float(world.call("_uptime")), up0, 0.0001):
		_fail("uptime should come back after the fix")
		return
	# The pickup deal: haul up to 48 miners and install them.
	var deal: Dictionary = (world.call("runs_jobs") as Array)[0]
	var machines0 := int(player["machines"])
	world.call("runs_load", String(deal["id"]))
	var units := int((world.call("runs_cargo") as Dictionary)["units"])
	if units != mini(48, int(deal["units"]) + units):
		_fail("pickup load size %d" % units)
		return
	msg = String(world.call("runs_deliver", 2))
	if int(player["machines"]) != machines0 + units:
		_fail("pickup install: %s" % msg)
		return
	# Escalation, a crew, and the on-site uplink reset.
	world.set("runs_roll_override", 0.99)
	var job2: Dictionary = world.call("_runs_add", ServiceRuns.make_fault("fans", 2, float(world.get("elapsed_campaign_days")), 1.0, [0.5, 0.5]))
	var loss0 := float(job2["loss"])
	job2["next_step"] = float(world.get("elapsed_campaign_days")) - 0.1
	world.call("_runs_after_settle", 0.01)
	if not _near(float(job2["loss"]), loss0 * 1.5, 0.001):
		_fail("an overdue fault should get worse")
		return
	var cash3 := float(player["cash"])
	var cq: Dictionary = world.call("runs_crew_quote", String(job2["id"]))
	msg = String(world.call("runs_dispatch_crew", String(job2["id"])))
	if not msg.begins_with("Crew dispatched") or not _near(cash3 - float(player["cash"]), float(cq["cost"]), 0.001):
		_fail("crew: %s" % msg)
		return
	job2["crew_until"] = float(world.get("elapsed_campaign_days"))
	world.call("_runs_after_settle", 0.01)
	if not (world.call("runs_job", String(job2["id"])) as Dictionary).is_empty():
		_fail("the crew should have fixed it")
		return
	var net: Dictionary = world.call("_runs_add", ServiceRuns.make_fault("network", 2, float(world.get("elapsed_campaign_days")), 1.0, [0.5, 0.5]))
	var site_acts: Array = world.call("runs_actions", "site", 2)
	if site_acts.is_empty() or String(site_acts[0]["method"]) != "runs_fix_on_site":
		_fail("an uplink fault needs a visit: %s" % str(site_acts))
		return
	world.call("runs_fix_on_site", String(net["id"]))
	# Breakdowns at zero: no faults however the dice fall.
	var off := Difficulty.preset("medium")
	off["breakdowns"] = 0.0
	world.call("diff_set", off)
	world.set("runs_roll_override", 0.0)
	world.call("_runs_after_settle", 30.0)
	for raw in world.call("runs_jobs"):
		if String((raw as Dictionary)["type"]) == "fault":
			_fail("breakdowns OFF still rolled a fault")
			return
	# The desk opens on both tabs, and the difficulty panel from the menu.
	world.call("open_ops_desk", "market")
	var desk: CanvasLayer = world.get("ops_desk")
	if (desk.get("body") as VBoxContainer).get_child_count() < 3:
		_fail("market tab is empty")
		return
	world.call("open_ops_desk", "service")
	world.call("open_difficulty")
	await process_frame
	world.set("runs_roll_override", -1.0)
