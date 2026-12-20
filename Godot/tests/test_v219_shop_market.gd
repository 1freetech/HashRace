extends SceneTree

# v0.219 Shop market: compare, per-site quotes, delivery times and stock,
# rival buying, the used market and sell-back, equipment finance, next-step
# advice, price history and the site plan.

const Data = preload("res://systems/shop_catalog_data.gd")

var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	if failed:
		return
	failed = true
	push_error("V219 FAIL: " + message)
	quit(1)

func _entry(world: Node, key: String) -> Dictionary:
	return world.call("shop_entry", key)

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
	player["cash"] = 80000000.0
	var inv = world.get("infrastructure_inventory")

	# Delivery: cheap parts are instant, big plant is built to order.
	var ts := _entry(world, "item:transformer_5mw")
	if int(ts["lead"]) != 5:
		_fail("5 MW transformer lead %d" % int(ts["lead"]))
		return
	var before: int = inv.deployed_quantity("transformer_5mw")
	var cash := float(player["cash"])
	var msg := String(world.call("shop_buy", "item:transformer_5mw", "item_deploy_buy", 1))
	if not msg.begins_with("Ordered") or inv.deployed_quantity("transformer_5mw") != before or float(player["cash"]) >= cash:
		_fail("order: %s" % msg)
		return
	world.call("_shop_after_settle", 6.0)
	if inv.deployed_quantity("transformer_5mw") != before + 1 or not (world.call("shop_orders") as Array).is_empty():
		_fail("delivery did not install the transformer")
		return
	if not is_equal_approx(cash - float(player["cash"]), 390000.0):
		_fail("delivery should cost the list price once: %.0f" % (cash - float(player["cash"])))
		return
	# Expedite: half the lead, 35% more.
	cash = float(player["cash"])
	msg = String(world.call("shop_buy", "item:switchgear", "item_expedite", 1))
	var orders: Array = world.call("shop_orders")
	if orders.size() != 1 or float(orders[0]["days_left"]) != 3.0:
		_fail("expedite lead: %s" % msg)
		return
	world.call("_shop_after_settle", 3.0)
	if not is_equal_approx(cash - float(player["cash"]), 125000.0 * 1.35):
		_fail("expedite cost %.0f" % (cash - float(player["cash"])))
		return
	# Stock: an SMR has one on the shelf; buying it sells out the next.
	world.call("shop_buy", "item:nuclear_smr", "item_store_buy", 1)
	if int(world.call("shop_stock", "nuclear_smr")) != 0 or int(world.call("shop_lead_days", "nuclear_smr")) <= 30:
		_fail("sold-out lead should be longer than 30 days")
		return
	var rivals: Array = world.get("rivals")
	world.set("rivals", [])
	world.call("_shop_after_settle", 45.0)
	world.set("rivals", rivals)
	if int(world.call("shop_stock", "nuclear_smr")) != 1:
		_fail("restock after lead + extra days")
		return
	# Rivals buy built-to-order stock over time.
	var stock_before := 0
	for id in ["gas_turbine", "hydro_turbine", "wind_farm", "coal_plant", "oil_field", "warehouse", "modular_dc", "geothermal_generator"]:
		stock_before += int(world.call("shop_stock", id))
	seed(7)
	for d in range(30):
		world.call("_shop_after_settle", 1.0)
	var stock_after := 0
	for id in ["gas_turbine", "hydro_turbine", "wind_farm", "coal_plant", "oil_field", "warehouse", "modular_dc", "geothermal_generator"]:
		stock_after += int(world.call("shop_stock", id))
	if stock_after >= stock_before + 4:
		_fail("rivals never bought stock: %d -> %d" % [stock_before, stock_after])
		return

	# Finance: 20% down now, the rest in monthly payments.
	cash = float(player["cash"])
	msg = String(world.call("shop_buy", "item:solar_array", "item_finance", 1))
	var notes: Array = world.call("shop_notes")
	if notes.size() != 1 or not is_equal_approx(cash - float(player["cash"]), 480000.0 * 0.2):
		_fail("finance down payment: %s (%.0f)" % [msg, cash - float(player["cash"])])
		return
	var monthly := float(notes[0]["monthly"])
	var expect := Data.monthly_payment(480000.0 * 0.8, float(notes[0]["rate"]), 36)
	if not is_equal_approx(monthly, expect) or monthly <= 480000.0 * 0.8 / 36.0:
		_fail("monthly payment %.2f vs %.2f" % [monthly, expect])
		return
	world.call("_shop_after_settle", 14.0)
	for i in range(38):
		world.call("_shop_after_settle", 30.0)
	if not (world.call("shop_notes") as Array).is_empty():
		_fail("the note should be paid off after its term")
		return

	# Per-site quotes change the profit figure, not the price.
	var air := ""
	for e in world.call("shop_entries"):
		if String(e["kind"]) == "asic" and String(e["lock"]) == "":
			air = String(e["key"])
	var pools: Array = world.call("shop_quote_pools")
	if pools.is_empty():
		_fail("no quote pools")
		return
	world.set("shop_quote_pool", "")
	var a0 := _entry(world, air)
	world.call("shop_quote_cycle")
	var a1 := _entry(world, air)
	if not is_equal_approx(float(a0["price"]), float(a1["price"])):
		_fail("site quote changed the price")
		return
	world.set("shop_quote_pool", "")

	# Used market: cheaper by condition, costs uptime; sell-back frees room.
	var used: Array = []
	for e in world.call("shop_entries"):
		if String(e["kind"]) == "used" and String(e["lock"]) == "":
			used.append(e)
	if used.is_empty():
		_fail("no used offers")
		return
	var u: Dictionary = used[0]
	var cond := float(u["condition"])
	var uptime0: float = world.call("_uptime")
	var machines := int(player["machines"])
	cash = float(player["cash"])
	msg = String(world.call("shop_buy", String(u["key"]), "used_buy", 10))
	var got := int(player["machines"]) - machines
	if got <= 0:
		_fail("used buy: %s" % msg)
		return
	if not is_equal_approx(cash - float(player["cash"]), float(u["price"]) * got):
		_fail("used price: paid %.2f for %d at %.2f" % [cash - float(player["cash"]), got, float(u["price"])])
		return
	if float(world.call("shop_used_uptime_loss")) <= 0.0 or float(world.call("_uptime")) >= uptime0:
		_fail("refurbished miners should cost uptime")
		return
	var share := Data.used_price_share(cond)
	if share <= 0.4 or share >= 0.7:
		_fail("used price share %.2f" % share)
		return
	machines = int(player["machines"])
	world.call("shop_buy", "used:sellback", "sell_back", 5)
	if int(player["machines"]) != machines - 5:
		_fail("sell back")
		return

	# Cooling retrofit unlocks hydro miners; advice and history.
	var level := int(player.get("cooling_level", 0))
	if level < 2:
		var adv: Dictionary = world.call("shop_advice")
		if String(adv["text"]) == "" or (adv["keys"] as Array).is_empty():
			_fail("advice should name a next step")
			return
		world.call("shop_buy", "upgrade:cooling", "cooling_upgrade", 0)
		if int(player["cooling_level"]) != level + 1:
			_fail("cooling retrofit")
			return
	player["shop_price_hist_day"] = -100.0
	world.call("shop_entries")
	var hist: Array = world.call("shop_price_history", air.get_slice(":", 1))
	if hist.size() < 2:
		_fail("price history should sample weekly: %d" % hist.size())
		return

	# The panel: pin and compare, site plan.
	world.call("open_shop_catalog", "POWER")
	await process_frame
	var shop: CanvasLayer = world.get("shop_catalog")
	shop.call("toggle_pin", "item:transformer_1mw")
	shop.call("toggle_pin", "item:transformer_5mw")
	shop.call("open_compare")
	await process_frame
	if not (shop.get("compare_view") as Control).visible:
		_fail("compare did not open")
		return
	if not shop.call("_is_best", "Price", "$85,000", [{"key": "a"}, {"key": "b"}], {"a": {"Price": "$85,000"}, "b": {"Price": "$390,000"}}):
		_fail("lower price should win")
		return
	shop.call("close_overlays")
	var plan: Dictionary = world.call("shop_plan", "dry_cooler")
	if plan.is_empty() or not plan.has("rect"):
		_fail("site plan for a pad item")
		return
	shop.call("set_category", "COOLING")
	shop.call("open_plan", "item:dry_cooler")
	await process_frame
	if not (shop.get("plan_view") as Control).visible:
		_fail("site plan did not open")
		return
	shop.call("close_catalog")
	print("V219 PASS")
	quit(0)

func _pure() -> void:
	if Data.lead_days(30000.0) != 0 or Data.lead_days(100000.0) != 5 or Data.lead_days(1500000.0) != 14 or Data.lead_days(12000000.0) != 30:
		_fail("lead tiers")
		return
	if not is_equal_approx(Data.monthly_payment(1200.0, 0.0, 12), 100.0):
		_fail("zero-rate payment")
		return
	if not is_equal_approx(Data.spec_number("$1,250 / day each"), 1250.0) or not is_equal_approx(Data.spec_number("17.5 J/TH"), 17.5) \
			or not is_equal_approx(Data.spec_number("$1.40M"), 1400000.0) or not is_nan(Data.spec_number("never at today's prices")):
		_fail("spec_number")
		return
