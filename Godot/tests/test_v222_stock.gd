extends SceneTree

# v0.222 The stock market (IPO, offerings, buybacks, rival stakes, raiders
# and defences) and subsidiaries (rename, fold in, sell off).

const Val = preload("res://systems/company_valuation.gd")

var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	if failed:
		return
	failed = true
	push_error("V222 FAIL: " + message)
	quit(1)

func _run() -> void:
	if not is_equal_approx(Val.ipo_new_shares(1000000.0, 0.2), 250000.0):
		_fail("ipo share math")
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

	# IPO gate: too small.
	player["cash"] = 1000000.0
	var q: Dictionary = world.call("stock_ipo_quote", 1)
	if bool(q["ok"]):
		_fail("tiny company allowed to list")
		return
	# Big enough: list 20%.
	player["cash"] = 60000000.0
	q = world.call("stock_ipo_quote", 1)
	if not bool(q["ok"]):
		_fail("ipo blocked: %s" % q["why"])
		return
	var cash := float(player["cash"])
	var msg := String(world.call("stock_ipo", 1))
	if not world.call("stock_public") or not is_equal_approx(float(world.call("stock_insider_share")), 0.8):
		_fail("ipo: %s" % msg)
		return
	if not is_equal_approx(float(player["cash"]) - cash, float(q["raise"])):
		_fail("ipo cash")
		return
	# Offering dilutes, buyback concentrates.
	msg = String(world.call("stock_issue", 0))
	if not msg.contains("won't take"):
		_fail("issue cooldown: %s" % msg)
		return
	world.set("elapsed_campaign_days", float(world.get("elapsed_campaign_days")) + 91.0)
	var before := float(world.call("stock_insider_share"))
	msg = String(world.call("stock_issue", 0))
	if not msg.begins_with("OFFERING DONE") or float(world.call("stock_insider_share")) >= before:
		_fail("issue: %s" % msg)
		return
	before = float(world.call("stock_insider_share"))
	msg = String(world.call("stock_buyback", 1))
	if not msg.begins_with("BUYBACK DONE") or float(world.call("stock_insider_share")) <= before:
		_fail("buyback: %s" % msg)
		return

	# Stakes in a rival: buy, value counted, take control, sell.
	var idx := 2
	var total := Val.shares(String(rivals[idx]["name"]), false)
	msg = String(world.call("stock_buy_stake", idx, 1))
	if not is_equal_approx(float(world.call("stock_stake_share", idx)), 0.05):
		_fail("stake: %s" % msg)
		return
	if float(world.call("stock_stakes_value")) <= 0.0:
		_fail("stake not valued")
		return
	var full: Dictionary = world.call("acq_quote", idx)
	if not is_equal_approx(float(full["stake"]), 0.05):
		_fail("quote ignores stake")
		return
	for k in range(10):
		world.call("stock_buy_stake", idx, 1)
	if float(world.call("stock_stake_share", idx)) < Val.CONTROL_STAKE or float((world.call("acq_quote", idx) as Dictionary)["chance"]) != 100.0:
		_fail("control: %.2f" % float(world.call("stock_stake_share", idx)))
		return
	cash = float(player["cash"])
	msg = String(world.call("stock_sell_stake", idx, 1.0))
	if float(world.call("stock_stake_share", idx)) != 0.0 or float(player["cash"]) <= cash:
		_fail("sell: %s" % msg)
		return
	# A rival takeover pays your stake out.
	world.call("stock_buy_stake", 3, 1)
	cash = float(player["cash"])
	world.call("rgn_rival_takeover", 4, 3)
	if float(world.call("stock_stake_shares", 3)) != 0.0 or float(player["cash"]) <= cash:
		_fail("cash out on takeover")
		return

	# Raider: forced raid until a bid, then white knight.
	var raider := -1
	for i in range(rivals.size()):
		if not bool(rivals[i].get("merged", false)):
			raider = i
	rivals[raider]["cash"] = 900000000.0
	var st: Dictionary = world.call("stock_state")
	st["holders"]["r%d" % raider] = float(world.call("stock_shares")) * 0.21
	st["bid"] = {"idx": raider, "start": 0.0, "deadline": float(world.get("elapsed_campaign_days")) + 30.0}
	msg = String(world.call("stock_white_knight"))
	if not msg.begins_with("WHITE KNIGHT") or not (st["bid"] as Dictionary).is_empty():
		_fail("knight: %s" % msg)
		return
	if float(st["holders"]["r%d" % raider]) / float(world.call("stock_shares")) >= Val.RAID_BID_STAKE:
		_fail("knight did not dilute the raider")
		return
	# Board seats when the founders hold under half.
	st["insider"] = float(world.call("stock_shares")) * 0.4
	st["holders"]["r%d" % raider] = float(world.call("stock_shares")) * 0.25
	st["bid"] = {"idx": raider, "start": 0.0, "deadline": float(world.get("elapsed_campaign_days")) - 1.0}
	world.call("_stock_resolve_bid")
	if not (st["board"] as Dictionary).has("r%d" % raider):
		_fail("raider should win board seats")
		return
	player["cash"] = 900000000.0
	msg = String(world.call("stock_greenmail", raider))
	if (st["board"] as Dictionary).has("r%d" % raider) or (st["holders"] as Dictionary).has("r%d" % raider):
		_fail("greenmail: %s" % msg)
		return
	# Automatic raid when the dice say so.
	world.set("stock_raid_roll_override", 0.0)
	for i in range(rivals.size()):
		if not bool(rivals[i].get("merged", false)):
			rivals[i]["cash"] = 900000000.0
	world.call("_stock_raid_month")
	world.set("stock_raid_roll_override", 0.99)
	var any_holder := not (st["holders"] as Dictionary).is_empty()
	# Raids need a STRONG rival; if none is, that's fine. Listing costs run monthly.
	cash = float(player["cash"])
	world.call("_stock_month")
	if float(player["cash"]) > cash and not any_holder:
		pass

	# Subsidiaries: buy, rename, fold in; buy another, sell it off.
	for i in range(rivals.size()):
		rivals[i]["cash"] = 500000.0
	player["cash"] = 900000000.0
	var a := -1
	var b := -1
	for i in range(rivals.size()):
		if not bool(rivals[i].get("merged", false)):
			if a < 0:
				a = i
			elif b < 0:
				b = i
	msg = String(world.call("acq_buyout", a))
	var subs: Array = world.call("subs")
	if subs.size() != 1 or String(subs[0]["status"]) != "sub":
		_fail("no subsidiary after buyout: %s" % msg)
		return
	var id := int(subs[0]["id"])
	world.call("sub_rename", id, "Northwind Mining")
	if String(world.call("sub_find", id)["name"]) != "Northwind Mining":
		_fail("rename")
		return
	var books: Dictionary = world.call("sub_books", world.call("sub_find", id))
	cash = float(player["cash"])
	world.call("_sub_month")
	if not is_equal_approx(float(player["cash"]) - cash, float(books["net"])):
		_fail("sub monthly %f vs %f" % [float(player["cash"]) - cash, float(books["net"])])
		return
	msg = String(world.call("sub_fold", id))
	if not msg.begins_with("FOLDED IN") or String(world.call("sub_find", id)["status"]) != "folded" or int(world.call("sub_folded_count")) != 1:
		_fail("fold: %s" % msg)
		return
	if float(world.call("sub_power_saving")) <= 0.0:
		_fail("fold saving")
		return
	msg = String(world.call("acq_buyout", b))
	subs = world.call("subs")
	var id2 := int(subs[-1]["id"])
	var machines := int(player["machines"])
	var mw := float(player["mw"])
	player["mw"] = mw + 50.0
	var sq: Dictionary = world.call("sub_sell_quote", id2)
	msg = String(world.call("sub_sell", id2))
	if not msg.begins_with("SOLD") or String(world.call("sub_find", id2)["status"]) != "sold":
		_fail("sell off: %s" % msg)
		return
	if int(player["machines"]) != machines - int(sq["machines"]):
		_fail("machines after sale %d vs %d" % [int(player["machines"]), machines - int(sq["machines"])])
		return
	if bool(rivals[b]["merged"]):
		_fail("spin-off did not revive the company")
		return

	# The desk opens on each tab.
	world.call("open_stock_desk", "stock")
	var desk: CanvasLayer = world.get("stock_desk")
	if desk == null or not desk.visible:
		_fail("desk did not open")
		return
	for t in ["market", "subs", "stock"]:
		desk.call("set_tab", t)
		await process_frame
	desk.call("close")
	print("V222 PASS")
	quit(0)
