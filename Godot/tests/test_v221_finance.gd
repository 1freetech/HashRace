extends SceneTree

# v0.221 Land listings in the shop, company valuation, the financial
# leaderboard, and buying rivals out or merging with them.

const Val = preload("res://systems/company_valuation.gd")

var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	if failed:
		return
	failed = true
	push_error("V221 FAIL: " + message)
	quit(1)

func _pure() -> void:
	var v := Val.value(10000000.0, 2000000.0, 1000000.0, 10000.0, "STRONG", 1000000.0)
	if not is_equal_approx(float(v["mcap"]), 8000000.0 * 0.85 + 3650000.0 * 9.0):
		_fail("mcap formula %s" % v["mcap"])
		return
	if not is_equal_approx(float(v["ev"]), float(v["mcap"]) + 1000000.0):
		_fail("ev")
		return
	var loss := Val.value(10000000.0, 0.0, 0.0, -50000.0, "DISTRESSED", 1.0)
	if float(loss["mcap"]) < 10000000.0 * Val.BOOK_FLOOR - 1.0 or float(loss["pe"]) != -1.0:
		_fail("floor %s" % loss)
		return
	if Val.tender_price(1000000.0, 1.0, 1.0, 0) <= Val.merger_price(1000000.0, 1.0, 1.0, 0):
		_fail("tender should cost more than a merger")
		return
	if not is_equal_approx(Val.tender_price(1000000.0, 1.0, 1.0, 2), 1300000.0 * 1.4):
		_fail("antitrust step")
		return
	if Val.shares("Neon Halo", false) != Val.shares("Neon Halo", false) or Val.shares("x", true) != 1000000.0:
		_fail("shares")

func _run() -> void:
	_pure()
	if failed:
		return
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
	var rivals: Array = world.get("rivals")

	# LAND: every region site and every open lot is listed.
	var entries: Array = world.call("shop_entries")
	var sites := 0
	var lots := 0
	var companies := 0
	for e in entries:
		match String(e["kind"]):
			"land": sites += 1
			"lot": lots += 1
			"company": companies += 1
	var RegionCat = load("res://scripts/region_catalog.gd")
	var LotCat = load("res://scripts/lot_catalog.gd")
	if sites != RegionCat.site_count() or lots != LotCat.all_lots().size():
		_fail("land listing %d sites / %d lots" % [sites, lots])
		return
	if companies != rivals.size():
		_fail("companies %d of %d" % [companies, rivals.size()])
		return
	# Buy a lot and claim a site through the catalog.
	player["cash"] = 500000000.0
	var lot_id := String(LotCat.all_lots()[0]["id"])
	var msg := String(world.call("shop_buy", "lot:" + lot_id, "lot_buy", 1))
	if not world.call("rgn_lot_owned", lot_id):
		_fail("lot buy: %s" % msg)
		return
	var free_site := -1
	var sites_arr: Array = world.get("rgn_sites")
	for i in range(sites_arr.size()):
		if not bool((sites_arr[i] as Dictionary).get("claimed", false)) and int((sites_arr[i] as Dictionary).get("rival_owner", -1)) < 0:
			free_site = i
			break
	msg = String(world.call("shop_buy", "site:%d" % free_site, "land_claim", 1))
	if not bool((sites_arr[free_site] as Dictionary).get("claimed", false)):
		_fail("site claim: %s" % msg)
		return
	var lot_entry: Dictionary = world.call("shop_entry", "lot:" + lot_id)
	if int(lot_entry["owned_count"]) != 1 or not (lot_entry["actions"] as Array).is_empty():
		_fail("owned lot still for sale")
		return

	# VALUATION and the table.
	var table: Array = world.call("val_table")
	if table.size() != rivals.size() + 1:
		_fail("table size %d" % table.size())
		return
	for i in range(table.size() - 1):
		if float(table[i]["mcap"]) < float(table[i + 1]["mcap"]):
			_fail("table not sorted")
			return
	var me: Dictionary = world.call("val_company", -1)
	if float(me["mcap"]) <= 0.0 or not me.has("pe") or not me.has("price"):
		_fail("player valuation %s" % me)
		return
	world.call("val_sample", true)
	if (world.call("val_history", -1) as Array).size() != 1 or (world.call("val_history", 0) as Array).size() != 1:
		_fail("history sample")
		return
	var s: Dictionary = world.call("val_summary")
	if int(s["rank"]) < 1 or float(s["share"]) <= 0.0 or float(s["share"]) > 100.0:
		_fail("summary %s" % s)
		return

	# BUYOUT: not enough cash, then enough.
	var idx := 0
	var q: Dictionary = world.call("acq_quote", idx)
	player["cash"] = float(q["tender"]) * 0.5
	msg = String(world.call("acq_buyout", idx))
	if not msg.begins_with("Need") or bool(rivals[idx]["merged"]):
		_fail("buyout without cash: %s" % msg)
		return
	var r: Dictionary = rivals[idx]
	var machines_before := int(player["machines"])
	var mw_before := float(player["mw"])
	var sats_before := float(player["sats"])
	var their_machines := int(r["machines"])
	var their_mw := float(r["mw"])
	var their_sats := float(r["sats"])
	var their_cash := float(r["cash"])
	player["cash"] = float(q["tender"]) + 1000.0
	q = world.call("acq_quote", idx)
	var cash_before := float(player["cash"])
	msg = String(world.call("acq_buyout", idx))
	if not msg.begins_with("BOUGHT OUT") or not bool(rivals[idx]["merged"]) or int(rivals[idx]["acquired_by"]) != -2:
		_fail("buyout: %s" % msg)
		return
	if int(player["machines"]) != machines_before + their_machines or not is_equal_approx(float(player["mw"]), mw_before + their_mw) \
			or not is_equal_approx(float(player["sats"]), sats_before + their_sats):
		_fail("assets not transferred")
		return
	if not is_equal_approx(float(player["cash"]), cash_before - float(q["tender"]) + maxf(0.0, their_cash)):
		_fail("cash %f vs %f" % [float(player["cash"]), cash_before - float(q["tender"]) + their_cash])
		return
	if int(player["machines"]) > world.call("_shop_slots_221"):
		_fail("machines over slots")
		return
	if (world.call("acq_list") as Array).size() != 1 or not world.call("acq_quote", idx).is_empty():
		_fail("deal log / requote")
		return
	var co: Dictionary = world.call("shop_entry", "company:%d" % idx)
	if int(co["owned_count"]) != 1 or not (co["actions"] as Array).is_empty():
		_fail("bought company still for sale")
		return
	# The next buyout costs more (antitrust).
	var q2: Dictionary = world.call("acq_quote", 1)
	if not is_equal_approx(float(q2["antitrust"]), 1.0 + Val.ANTITRUST_STEP):
		_fail("antitrust %s" % q2["antitrust"])
		return

	# MERGER: rejected (cooldown), then accepted after the wait.
	player["cash"] = float(q2["merger"]) * 3.0
	world.set("acq_roll_override", 0.999)
	msg = String(world.call("acq_merger", 1))
	if not msg.begins_with("REJECTED") or bool(rivals[1]["merged"]):
		_fail("merger reject: %s" % msg)
		return
	msg = String(world.call("acq_merger", 1))
	if not msg.contains("won't hear"):
		_fail("cooldown: %s" % msg)
		return
	world.set("elapsed_campaign_days", float(world.get("elapsed_campaign_days")) + 31.0)
	world.set("acq_roll_override", 0.0)
	msg = String(world.call("acq_merger", 1))
	if not msg.begins_with("MERGER ACCEPTED") or not bool(rivals[1]["merged"]):
		_fail("merger accept: %s" % msg)
		return

	# LEADERBOARD screen opens from L and lists everyone.
	var k := InputEventKey.new()
	k.keycode = KEY_L
	k.pressed = true
	world.call("_unhandled_input", k)
	var board: CanvasLayer = world.get("leaderboard")
	if board == null or not board.visible or (board.get("rows") as Array).size() != rivals.size() + 1:
		_fail("leaderboard did not open")
		return
	board.call("set_tab", "deals")
	if not String((board.get("deals_box") as RichTextLabel).text).contains(String(rivals[0]["name"])):
		_fail("deals tab")
		return
	board.call("sort_by", "cash")
	board.call("close")
	print("V221 PASS")
	quit(0)
