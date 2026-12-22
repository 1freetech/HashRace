extends SceneTree

# v0.226 Your own mining pool (members, luck, payout schemes, reserve,
# events) and your own mining chip (design choices, tape-out, the fab,
# bring-up and respins, production, installing and selling).

const Pool = preload("res://systems/mining_pool.gd")
const Chips = preload("res://systems/asic_design.gd")

var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	if failed:
		return
	failed = true
	push_error("V226 FAIL: " + message)
	quit(1)

func _run() -> void:
	# --- pool rules ---
	var net := 850000000.0
	if Pool.appeal("pplns", 1.0, "basic", 50.0, 1e5) <= Pool.appeal("pplns", 2.5, "basic", 50.0, 1e5):
		_fail("a lower fee should appeal more")
		return
	if Pool.appeal("fpps", 2.5, "global", 50.0, 1e5) <= Pool.appeal("pplns", 2.5, "basic", 50.0, 1e5):
		_fail("FPPS and better servers should appeal more at the same fee")
		return
	if Pool.appeal("pps", 2.2, "redundant", 90.0, 1e5) <= Pool.appeal("pps", 2.2, "redundant", 20.0, 1e5):
		_fail("reputation should pull members")
		return
	var t1 := Pool.target_th(1.0, net)
	if t1 <= 0.0 or Pool.target_th(2.0, net) <= t1 or Pool.target_th(50.0, net) >= net * Pool.ADDRESSABLE:
		_fail("member targets: %f" % t1)
		return
	if not is_equal_approx(Pool.expected_blocks(net * 0.01, net), 43.2):
		_fail("1% of the network should expect 43.2 blocks a month")
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var sum := 0.0
	for i in range(4000):
		sum += float(Pool.poisson(6.0, rng))
	if absf(sum / 4000.0 - 6.0) > 0.25:
		_fail("Poisson mean %f" % (sum / 4000.0))
		return
	var reward := 3.275 * 118000.0
	var fs := 0.15 / 3.275
	# PPLNS: the pool earns the fee on what is found, never a loss beyond servers.
	var p_lucky: Dictionary = Pool.month_books("pplns", 1.0, "basic", 9e6, 1e6, net, 60.0, reward, fs)
	var p_none: Dictionary = Pool.month_books("pplns", 1.0, "basic", 9e6, 1e6, net, 0.0, reward, fs)
	if not is_equal_approx(float(p_lucky["revenue"]), 0.01 * 60.0 * 0.9 * reward) or float(p_none["revenue"]) != 0.0:
		_fail("PPLNS books: %s" % str(p_lucky))
		return
	# FPPS at exactly expected luck earns the fee; with no blocks it pays members anyway.
	var lam := Pool.expected_blocks(1e7, net)
	var f_avg: Dictionary = Pool.month_books("fpps", 2.5, "basic", 9e6, 1e6, net, lam, reward, fs)
	var f_none: Dictionary = Pool.month_books("fpps", 2.5, "basic", 9e6, 1e6, net, 0.0, reward, fs)
	if absf(float(f_avg["revenue"]) - float(f_avg["fee_income"])) > 1.0 or float(f_none["revenue"]) >= 0.0:
		_fail("FPPS books: %s / %s" % [str(f_avg), str(f_none)])
		return
	if Pool.reserve_needed("pplns", 9e6, 1e6, net, reward, fs) != 0.0 or Pool.reserve_needed("fpps", 9e6, 1e6, net, reward, fs) <= 0.0:
		_fail("only luck-carrying schemes need a reserve")
		return
	# --- chip rules ---
	var best := {"th": 270.0, "jth": 13.5}
	if float(Chips.spec("3nm", "balanced", best)["jth"]) >= 13.5 or float(Chips.spec("7nm", "balanced", best)["jth"]) <= 13.5:
		_fail("3 nm should beat the market, 7 nm trail it")
		return
	if float(Chips.spec("5nm", "efficiency", best)["jth"]) >= float(Chips.spec("5nm", "hashrate", best)["jth"]) or float(Chips.spec("5nm", "hashrate", best)["th"]) <= float(Chips.spec("5nm", "efficiency", best)["th"]):
		_fail("design focus trades J/TH for hashrate")
		return
	if Chips.success_chance("3nm", "large", "thorough", 0) <= Chips.success_chance("3nm", "lean", "standard", 0):
		_fail("a large team and thorough verification should be safer")
		return
	var b: Dictionary = Chips.budget("5nm", "standard", "thorough")
	if not is_equal_approx(float(b["total"]), float(b["payroll"]) + float(b["nre"])) or float(b["design_months"]) != 7.0:
		_fail("budget: %s" % str(b))
		return
	if String(Chips.phase_at(0.0)["id"]) != "architecture" or String(Chips.phase_at(0.5)["id"]) != "rtl" or String(Chips.phase_at(1.0)["id"]) != "tapeout":
		_fail("phases")
		return
	if Chips.bring_up(0.6, 0.5, 0.0) != "pass" or Chips.bring_up(0.6, 0.7, 0.1) != "minor" or Chips.bring_up(0.6, 0.7, 0.9) != "major":
		_fail("bring-up outcomes")
		return
	if Chips.build_cost(1000.0, "5nm") >= 1000.0 or Chips.build_cost(1000.0, "2nm") <= Chips.build_cost(1000.0, "7nm"):
		_fail("build cost and yield")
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
	var player: Dictionary = world.get("player")
	world.set("pool_events_off", true)

	# The pool needs hashrate of your own and cash.
	world.set("pool_own_override", 500.0)
	player["cash"] = 100000.0
	var msg := String(world.call("pool_found", "starter"))
	if not msg.begins_with("Not yet") or bool(world.call("pool_open")):
		_fail("founded without the hashrate or cash: " + msg)
		return
	world.set("pool_own_override", 40000.0)
	player["cash"] = 3000000.0
	msg = String(world.call("pool_found", "premium"))
	var st: Dictionary = world.call("pool_state")
	if not bool(world.call("pool_open")) or not is_equal_approx(float(player["cash"]), 3000000.0 - Pool.FOUND_COST):
		_fail("found: " + msg)
		return
	# Premium (FPPS) needs a reserve this company doesn't have: it starts on Starter.
	if String(st["scheme"]) != "pplns":
		_fail("without the reserve the pool should start on PPLNS: %s / %s" % [msg, str(st)])
		return
	# Members arrive month by month; average luck pays the fee.
	world.set("pool_luck_override", 1.0)
	for m in range(6):
		world.call("_pool_month")
	if float(st["member_th"]) <= 0.0 or int(st["months"]) != 6 or (st["history"] as Array).size() != 6:
		_fail("members should grow: %s" % str(st))
		return
	var last: Dictionary = st["last"]
	if float(last["revenue"]) <= 0.0 or absf(float(last["luck"]) - (1.0 - Pool.tier("basic")["stale"])) > 0.01:
		_fail("an average month: %s" % str(last))
		return
	# A lower fee grows the pool faster; a higher one shrinks the target.
	var low: Dictionary = world.call("pool_preview", "pplns", 0.5, "basic")
	var high: Dictionary = world.call("pool_preview", "pplns", 3.5, "basic")
	if float(low["target_th"]) <= float(high["target_th"]):
		_fail("fees should move members")
		return
	# Switching to FPPS without the reserve is refused; with it, allowed.
	msg = String(world.call("pool_set", "fpps", 2.5, "basic"))
	if not msg.begins_with("Can't switch"):
		_fail("FPPS should need a reserve: " + msg)
		return
	player["cash"] = 1.0e9
	msg = String(world.call("pool_set", "fpps", 2.5, "redundant"))
	if String(st["scheme"]) != "fpps" or String(st["tier"]) != "redundant" or not is_equal_approx(float(player["cash"]), 1.0e9 - Pool.tier("redundant")["cost"]):
		_fail("settings: " + msg)
		return
	# Bad luck under FPPS costs money; PPLNS can't lose more than servers.
	world.set("pool_luck_override", 0.0)
	var cash0 := float(player["cash"])
	world.call("_pool_month")
	if float(player["cash"]) >= cash0 - Pool.tier("redundant")["cost"]:
		_fail("FPPS should lose on a month with no blocks")
		return
	world.call("pool_apply_preset", "starter")
	cash0 = float(player["cash"])
	world.call("_pool_month")
	if not is_equal_approx(float(player["cash"]), cash0 - float(Pool.tier("basic")["cost"])):
		_fail("PPLNS with no blocks should only cost the servers")
		return
	if float(world.call("pool_value")) < 0.0 or (world.call("pool_members") as Array).is_empty() or String(world.call("pool_advice")) == "":
		_fail("value, members or advice")
		return
	# The month runs from settled time.
	world.set("pool_luck_override", 1.0)
	var months0 := int(st["months"])
	world.call("_v226_after_settle", 61.0)
	if int(st["months"]) != months0 + 2:
		_fail("two months of settled time should run two pool months")
		return

	# --- the chip lab ---
	player["cash"] = 1000000.0
	msg = String(world.call("chip_found"))
	if not msg.begins_with("Not yet"):
		_fail("the lab should need value and cash: " + msg)
		return
	player["cash"] = 2.0e8
	msg = String(world.call("chip_found"))
	if not bool(world.call("chip_lab_open")):
		_fail("lab: " + msg)
		return
	var pv: Dictionary = world.call("chip_preview", "2nm", "balanced", "standard", "thorough", "air")
	if not bool(pv["locked"]) or not String(world.call("chip_start", "2nm", "balanced", "standard", "thorough", "air")).begins_with("LOCKED"):
		_fail("2 nm should wait for a shipped chip")
		return
	pv = world.call("chip_preview", "3nm", "efficiency", "standard", "thorough", "air")
	if float(pv["vs_best"]) <= 0.0 or float(pv["build_unit"]) >= float(pv["market_unit"]):
		_fail("a 3 nm efficiency chip should beat the market and cost less to build: %s" % str(pv))
		return
	msg = String(world.call("chip_start", "3nm", "efficiency", "standard", "thorough", "air"))
	var p: Dictionary = world.call("chip_project")
	if p.is_empty() or String(p["stage"]) != "design":
		_fail("start: " + msg)
		return
	cash0 = float(player["cash"])
	world.call("_chip_advance", 30.0)
	if not is_equal_approx(cash0 - float(player["cash"]), Chips.TEAMS["standard"]["month_cost"]) or float(p["progress"]) <= 0.0:
		_fail("a month of design should pay the team and make progress")
		return
	world.call("_chip_advance", float(p["design_days"]))
	if String(p["stage"]) != "tapeout":
		_fail("design should finish ready to tape out: %s" % str(p))
		return
	msg = String(world.call("chip_tapeout"))
	if String(p["stage"]) != "fab":
		_fail("tape-out: " + msg)
		return
	# First silicon has a minor bug: metal respin, then it works.
	world.set("chip_roll_override", 0.99)
	world.set("chip_roll2_override", 0.1)
	world.call("_chip_advance", 91.0)
	if String(p["stage"]) != "bringup" or String(p["result"]) != "minor":
		_fail("bring-up should report a minor bug: %s" % str(p))
		return
	var chance0 := float(p["chance"])
	msg = String(world.call("chip_choose", "metal"))
	if String(p["stage"]) != "fab" or float(p["chance"]) <= chance0:
		_fail("metal respin: " + msg)
		return
	world.set("chip_roll_override", 0.0)
	world.call("_chip_advance", 61.0)
	var chips: Array = world.call("chip_models")
	if chips.size() != 1 or not (world.call("chip_project") as Dictionary).is_empty() or int(world.call("chip_state")["shipped"]) != 1:
		_fail("the chip should ship after the respin")
		return
	var chip: Dictionary = chips[0]
	var id := String(chip["id"])
	if not String(chip["name"]).ends_with("Air") or float(chip["jth"]) >= float((world.call("chip_best_on_sale", "air") as Dictionary)["jth"]):
		_fail("chip: %s" % str(chip))
		return
	# Production: a batch arrives in 60 days; install what fits, sell the rest.
	world.call("chip_state")["auto_install"] = false
	msg = String(world.call("chip_order", id, 500))
	world.call("_chip_advance", 61.0)
	if int(world.call("chip_warehouse", id)) != 500:
		_fail("the batch should reach the warehouse: " + msg)
		return
	var machines0 := int(player["machines"])
	var room := int(world.call("rgn_miner_room"))
	msg = String(world.call("chip_install", id, 100))
	if int(player["machines"]) != machines0 + mini(100, room):
		_fail("install: %s (room %d)" % [msg, room])
		return
	if room > 0:
		var lots: Array = player["asic_lots"]
		var found := false
		for lot in lots:
			if String((lot as Dictionary)["id"]) == id:
				found = true
		if not found:
			_fail("installed chips should be their own fleet lot")
			return
	cash0 = float(player["cash"])
	var left := int(world.call("chip_warehouse", id))
	msg = String(world.call("chip_sell", id, 100))
	if int(world.call("chip_warehouse", id)) != left - 100 or float(player["cash"]) <= cash0:
		_fail("sell: " + msg)
		return
	# The next chip can use the leading edge.
	if bool((world.call("chip_preview", "2nm", "balanced", "standard", "thorough", "air") as Dictionary)["locked"]):
		_fail("2 nm should open after a shipped chip")
		return
	# A major bug can be shelved.
	world.call("chip_start", "7nm", "balanced", "lean", "standard", "air")
	p = world.call("chip_project")
	world.call("_chip_advance", float(p["design_days"]) + 1.0)
	world.call("chip_tapeout")
	world.set("chip_roll_override", 0.99)
	world.set("chip_roll2_override", 0.9)
	world.call("_chip_advance", 91.0)
	if String(p["result"]) != "major" or not String(world.call("chip_choose", "ship")).contains("can't ship"):
		_fail("a major bug can't ship")
		return
	world.call("chip_choose", "shelve")
	if not (world.call("chip_project") as Dictionary).is_empty():
		_fail("shelving should free the team")
		return
	# Company value counts the pool and unsold chips.
	var v: Dictionary = world.call("val_company", -1)
	if float(v["assets"]) <= 0.0:
		_fail("company value")
		return
	# The pool market: eight rival pools and solo miners share the network.
	world.set("pm_events_off", true)
	world.set("pm_luck_override", 1.0)
	var rows: Array = world.call("pm_rows")
	var total_th := 0.0
	var ext := 0
	for r in rows:
		total_th += float(r["th"])
		if not String(r["id"]) in ["solo", "yours"]:
			ext += 1
	if ext != 8 or absf(total_th / float(world.get("network_hashrate_th")) - 1.0) > 0.01:
		_fail("pool market should hold 8 pools and the whole network (%d pools, %.3f)" % [ext, total_th / float(world.get("network_hashrate_th"))])
		return
	if world.call("pool_open"):
		if not String(world.call("pm_join", "openhash")).contains("own pool"):
			_fail("with your own pool open, your fleet stays in it")
			return
		world.call("pool_shut_down")
	if absf(float(world.call("pm_revenue_mult")) - 1.0) > 0.0001:
		_fail("the default pool (2%% fee) must leave revenue unchanged: %.4f" % float(world.call("pm_revenue_mult")))
		return
	var btc_before := float(world.call("_btc_per_day"))
	world.call("shop_buy", "pool:openhash", "pool_join", 0)
	if String(world.call("pm_state")["joined"]) != "openhash" or float(world.call("_btc_per_day")) <= btc_before:
		_fail("a no-fee pool should earn more")
		return
	world.call("pm_join", "ironvault")
	if float(world.call("_btc_per_day")) >= btc_before:
		_fail("a 2.5%% pool should earn less than a 2%% one")
		return
	# A pool that cuts its fee wins hashrate, and company fleets follow pay.
	var pools: Dictionary = world.call("pm_state")["pools"]
	var share_of := func(id: String) -> float:
		for r in world.call("pm_rows"):
			if String(r["id"]) == id:
				return float(r["share"])
		return 0.0
	var before_share: float = share_of.call("copperhash")
	(pools["copperhash"] as Dictionary)["fee"] = 0.2
	var rivals_arr: Array = world.get("rivals")
	(rivals_arr[0] as Dictionary)["pool"] = "granite"
	for i in range(4):
		world.call("_pm_month")
	if float(share_of.call("copperhash")) <= before_share:
		_fail("a fee cut should win hashrate")
		return
	if String((rivals_arr[0] as Dictionary)["pool"]) == "granite":
		_fail("a rival fleet should leave a 3%% pool for one that pays more")
		return
	var pool_cards := 0
	for e in world.call("shop_entries"):
		if String(e["cat"]) == "POOLS":
			pool_cards += 1
	if pool_cards != 8:
		_fail("the shop should list 8 pools, got %d" % pool_cards)
		return
	print("pool market ok: copperhash %.2f%% -> %.2f%%" % [before_share * 100.0, float(share_of.call("copperhash")) * 100.0])
	# Both desks open and draw every tab.
	for d in [["open_pool_desk", "pool_desk", ["pool", "settings", "market", "how"]], ["open_chip_lab", "chip_lab", ["design", "production", "how"]]]:
		for t in d[2]:
			world.call(String(d[0]), String(t))
			await process_frame
		var desk: CanvasLayer = world.get(String(d[1]))
		if desk == null or not desk.visible:
			_fail("%s should open" % String(d[1]))
			return
		desk.call("close")
	print("V226 PASS")
	quit(0)
