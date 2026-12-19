extends SceneTree

# Pay and poaching (v0.210): real-world salaries, release buyouts with dead
# money, rival payroll budgets, the contract term set at the negotiation
# table, and rivals trying to poach your people (match, counter or lose them
# for a transfer fee).

const FStaff = preload("res://systems/franchise_staff.gd")
const FContracts = preload("res://systems/franchise_contracts.gd")

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	push_error("POACHING FAIL: " + message)
	quit(1)

func _hire(world: Node, ovr_target: int, year: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7000 + ovr_target
	var best: Dictionary = {}
	for i in range(60):
		var e := FStaff.generate(rng, 90000 + ovr_target * 100 + i, year - 2, "", 27, 0.8)
		if best.is_empty() or absi(FStaff.overall(e) - ovr_target) < absi(FStaff.overall(best) - ovr_target):
			best = e
	FContracts.ensure_profile(best, rng)
	best["contract"] = FContracts.make_contract(FStaff.salary_for_rating(FStaff.overall(best)), 4, year - 1, "signed")
	best["hired_year"] = year - 1
	(world.get("franchise")["companies"]["player"]["staff"] as Array).append(best)
	return best

func _run() -> void:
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
	for i in range(8):
		await process_frame
	var fr: Dictionary = world.get("franchise")
	var player: Dictionary = world.get("player")
	player["cash"] = 20000000.0
	player["machines"] = 600
	var year: int = world.call("franchise_year")

	# Real-world pay: an average engineer earns tens of thousands, a star six figures.
	var s55 := FStaff.salary_for_rating(55)
	var s80 := FStaff.salary_for_rating(80)
	var s99 := FStaff.salary_for_rating(99)
	if s55 < 45000.0 or s55 > 70000.0 or s80 < 130000.0 or s80 > 200000.0 or s99 < 250000.0 or s99 < s80:
		_fail("salary curve off: 55 -> %.0f, 80 -> %.0f, 99 -> %.0f" % [s55, s80, s99])
		return

	# Rivals carry what their margins pay for.
	for i in range((world.get("rivals") as Array).size()):
		var key := "r%d" % i
		var c: Dictionary = fr["companies"].get(key, {})
		if c.is_empty():
			continue
		if float(world.call("_fr_payroll_budget", key)) < world.FRANCHISE_PAYROLL_FLOOR:
			_fail("payroll budget below the floor for " + key)
			return

	# Releasing someone mid-contract pays half of what is still owed.
	var cut := _hire(world, 60, year)
	var owed := FContracts.remaining_value(cut, year)
	var expect := FContracts.buyout(cut, year)
	var cash0 := float(player["cash"])
	var rmsg: String = world.call("franchise_release", int(cut["id"]))
	var paid := cash0 - float(player["cash"])
	var me: Dictionary = fr["companies"]["player"]
	if absf(paid - expect) > 1.0 or paid < owed * 0.45 or absf(float(me.get("dead_money", 0.0)) - paid) > 1.0:
		_fail("release should pay half the remaining value as dead money (paid %.0f of %.0f owed): %s" % [paid, owed, rmsg])
		return
	var on_market: Dictionary = world.call("franchise_person", int(cut["id"]))
	if on_market.is_empty() or String(on_market["where"]) != "market":
		_fail("a released employee should go to the open market")
		return

	# A rival bids for your best engineer: the ask rises, MATCH keeps them.
	var star := _hire(world, 74, year)
	var sid := int(star["id"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var offer := FContracts.poach_offer(star, world.call("_fr_ctx", star, "r1"), "r1", rng, float(world.get("elapsed_campaign_days")))
	if not bool(offer.get("poach", false)) or float(offer["salary"]) <= FStaff.salary(star):
		_fail("a poach offer should beat the current salary (%s)" % str(offer))
		return
	var now := float(world.get("elapsed_campaign_days"))
	fr["poach"] = [{"emp_id": sid, "offer": offer, "day": now, "decide": now + 10.0}]
	var yrs := 4
	var ask_before_offer := float(world.call("franchise_ask", sid, yrs)["salary"])
	if ask_before_offer < float(offer["salary"]) * 0.9:
		_fail("with a rival bid on the table the ask should follow it (%.0f vs %.0f)" % [ask_before_offer, float(offer["salary"])])
		return
	# Talks open even outside the last two contract years.
	var nmsg: String = world.call("franchise_negotiate", sid, yrs)
	await process_frame
	var nm: Node = world.get("negotiation_manager")
	var ctx: Dictionary = nm.call("debug_snapshot")["context"]
	if String(ctx.get("deal_type", "")) != "franchise_contract" or not String(ctx.get("deal_label", "")).contains("BIDDING") or not (ctx.get("contract_ask") is Callable):
		_fail("a poach should open retention talks with a term picker: %s %s" % [nmsg, str(ctx.get("deal_label", ""))])
		return
	# The term can change at the table; the ask follows it.
	var scene: Node = nm.get("active_scene")
	if scene == null or not scene.has_method("change_term"):
		_fail("the negotiation screen should offer a term picker")
		return
	if true:
		var y0 := int(scene.get("contract_years"))
		scene.call("change_term", 1)
		if int(scene.get("contract_years")) != y0 + 1:
			_fail("TERM + should add a year (%d -> %d)" % [y0, int(scene.get("contract_years"))])
			return
		scene.call("change_term", -1)
	nm.call("close_active")
	for i in range(4):
		await process_frame
	world.call("close_top_screen")
	var mmsg: String = world.call("franchise_match", sid, yrs)
	if not (world.call("franchise_poach_for", sid) as Dictionary).is_empty() or String(star["contract"]["kind"]) != "retention" or int(star["contract"]["years"]) != yrs:
		_fail("MATCH should keep them on a retention deal: %s %s" % [mmsg, str(star["contract"])])
		return

	# A rich bid nobody answers: on decision day they leave, and you get a fee.
	var gem := _hire(world, 76, year)
	var gid := int(gem["id"])
	var rich := FContracts.poach_offer(gem, world.call("_fr_ctx", gem, "r2"), "r2", rng, now)
	rich["salary"] = FStaff.salary(gem) * 3.0
	fr["poach"] = [{"emp_id": gid, "offer": rich, "day": now, "decide": now}]
	var fee := roundf(FContracts.remaining_value(gem, year) * world.POACH_FEE_SHARE / 500.0) * 500.0
	var cash1 := float(player["cash"])
	world.call("_fr_poach_tick", 0.0)
	var landed := false
	for e in fr["companies"]["r2"]["staff"]:
		landed = landed or int(e["id"]) == gid
	if not landed or not (world.call("_fr_find", gid) as Dictionary).is_empty():
		_fail("an unanswered rich bid should take them to the rival")
		return
	if absf(float(player["cash"]) - cash1 - fee) > 1.0 or fee <= 0.0:
		_fail("losing someone under contract should pay a transfer fee (%.0f, got %.0f)" % [fee, float(player["cash"]) - cash1])
		return

	# A weak bid on decision day: they stay.
	var loyal := _hire(world, 70, year)
	var lid := int(loyal["id"])
	var weak := FContracts.poach_offer(loyal, world.call("_fr_ctx", loyal, "r3"), "r3", rng, now)
	weak["salary"] = FStaff.salary(loyal) * 0.7
	fr["poach"] = [{"emp_id": lid, "offer": weak, "day": now, "decide": now}]
	world.call("_fr_poach_tick", 0.0)
	if (world.call("_fr_find", lid) as Dictionary).is_empty() or not (world.call("franchise_poach_for", lid) as Dictionary).is_empty():
		_fail("a weak bid should be turned down")
		return

	# v0.211 You can lure rival staff too: find a non-founder signed before this season.
	var target: Dictionary = {}
	var tkey := ""
	for i in range((world.get("rivals") as Array).size()):
		var k := "r%d" % i
		for e in fr["companies"].get(k, {}).get("staff", []):
			if not bool(e.get("founder", false)) and (target.is_empty() or FStaff.overall(e) > FStaff.overall(target)):
				target = e
				tkey = k
	if target.is_empty():
		_fail("no rival staff to bid for")
		return
	target["contract"] = FContracts.make_contract(FStaff.salary_for_rating(FStaff.overall(target)), 4, year - 1, "signed")
	var tid := int(target["id"])
	var who: Dictionary = world.call("franchise_person", tid)
	if String(who.get("where", "")) != "rival" or String(who.get("key", "")) != tkey:
		_fail("rival staff should be found as where=rival (%s)" % str(who.get("where", "")))
		return
	var bask: Dictionary = world.call("franchise_ask", tid, 3)
	if float(bask["salary"]) < FStaff.salary(target) * world.POACH_MIN_RAISE - 100.0:
		_fail("leaving a rival should cost at least a %.0f%% raise (%.0f vs %.0f)" % [(world.POACH_MIN_RAISE - 1.0) * 100.0, float(bask["salary"]), FStaff.salary(target)])
		return
	# Face to face first: the table opens in poach mode, and a deal lodges a bid.
	var bmsg: String = world.call("franchise_negotiate", tid, 3)
	await process_frame
	var bctx: Dictionary = nm.call("debug_snapshot")["context"]
	if String(bctx.get("fr_mode", "")) != "poach" or not String(bctx.get("deal_label", "")).begins_with("POACH"):
		_fail("bidding face to face should open poach talks: " + bmsg)
		return
	world.call("_on_negotiation_resolved", {"success": true, "outcome": "counter_accepted", "final_cost_usd": float(bask["salary"]), "deal_type": "franchise_contract", "contract_years": 3})
	nm.call("close_active")
	for i in range(4):
		await process_frame
	world.call("close_top_screen")
	var bid: Dictionary = world.call("franchise_bid_for", tid)
	if bid.is_empty() or int(bid["years"]) != 3:
		_fail("an agreed poach should put a bid on the table (%s)" % str(bid))
		return
	if String(world.call("franchise_bid", tid, 3)).find("already") < 0:
		_fail("a second bid for the same person should be refused")
		return
	# The rival lets them go: they join you and you pay the transfer fee.
	var tfee: float = world.call("franchise_transfer_fee", target)
	var bonus_b := FContracts.signing_bonus(float(bid["salary"]), 3)
	var cash2 := float(player["cash"])
	var rcash0 := float(world.get("rivals")[int(tkey.substr(1))]["cash"])
	fr["bids"] = []
	world.call("_fr_bid_decide", target, bid, 0)
	if (world.call("_fr_find", tid) as Dictionary).is_empty() or String(target["contract"]["kind"]) != "poached" or String(target.get("from_key", "")) != tkey:
		_fail("an unmatched bid should bring them to your roster on a poached deal")
		return
	if absf(cash2 - float(player["cash"]) - tfee - bonus_b) > 1.0 or float(world.get("rivals")[int(tkey.substr(1))]["cash"]) - rcash0 < tfee - 1.0:
		_fail("you pay the bonus and the transfer fee, the rival receives the fee")
		return
	# Another bid that the rival matches: they stay, on your terms.
	var t2: Dictionary = {}
	var t2key := ""
	for i in range((world.get("rivals") as Array).size()):
		var k := "r%d" % i
		for e in fr["companies"].get(k, {}).get("staff", []):
			if not bool(e.get("founder", false)) and t2.is_empty():
				t2 = e
				t2key = k
	if not t2.is_empty():
		t2["contract"] = FContracts.make_contract(FStaff.salary_for_rating(FStaff.overall(t2)), 4, year - 1, "signed")
		var pmsg: String = world.call("franchise_bid", int(t2["id"]), 2)
		var bid2: Dictionary = world.call("franchise_bid_for", int(t2["id"]))
		if bid2.is_empty():
			_fail("BID AT ASK should lodge a bid: " + pmsg)
			return
		fr["bids"] = []
		world.call("_fr_bid_decide", t2, bid2, 1)
		var still: Dictionary = world.call("franchise_person", int(t2["id"]))
		if String(still.get("where", "")) != "rival" or String(t2["contract"]["kind"]) != "retention" or absf(float(t2["contract"]["salary"]) - float(bid2["salary"])) > 1.0:
			_fail("a matched bid keeps them at the rival on the bid's money")
			return
		if String(world.call("franchise_bid", int(t2["id"]), 2)).find("calls") < 0:
			_fail("after a match they shouldn't take your calls for a while")
			return

	# v0.212 Morale: moods move ratings, XP and loyalty.
	var mo: Dictionary = (fr["companies"]["player"]["staff"] as Array)[-1]
	FStaff.set_morale(mo, 20.0)
	var low := FStaff.morale_rating_shift(mo)
	FStaff.set_morale(mo, 90.0)
	if low >= 0.0 or FStaff.morale_rating_shift(mo) <= 0.0 or FStaff.morale_xp_mult(mo) <= 1.0:
		_fail("morale should move the working rating and XP")
		return
	# Badly underpaid people drift down month by month.
	mo["contract"]["salary"] = FContracts.market_salary(mo, 3) * 0.5
	var tgt: Dictionary = world.call("franchise_morale_target", mo)
	var m0 := FStaff.morale(mo)
	world.call("_fr_morale_tick")
	if float(tgt["target"]) >= 70.0 or FStaff.morale(mo) >= m0 or String(tgt["why"]) != "underpaid":
		_fail("an underpaid employee should drift unhappy (%s, %d -> %d)" % [str(tgt), m0, FStaff.morale(mo)])
		return
	# Unhappy people ask more to extend.
	FStaff.set_morale(mo, 70.0)
	var happy_ask := float(world.call("franchise_ask", int(mo["id"]), 3)["salary"])
	FStaff.set_morale(mo, 20.0)
	if float(world.call("franchise_ask", int(mo["id"]), 3)["salary"]) <= happy_ask:
		_fail("a miserable employee should ask more to stay")
		return
	if FStaff.morale(loyal) >= 70:
		_fail("someone who stayed without a counter should feel it (%d)" % FStaff.morale(loyal))
		return
	# Losing a teammate to a rival hurts everyone left.
	var mates: Array = fr["companies"]["player"]["staff"]
	var leaver: Dictionary = _hire(world, 66, year)
	for e in mates:
		FStaff.set_morale(e, 70.0)
	var lo := FContracts.poach_offer(leaver, world.call("_fr_ctx", leaver, "r4"), "r4", rng, now)
	world.call("_fr_poach_leave", leaver, {"emp_id": int(leaver["id"]), "offer": lo, "day": now, "decide": now})
	if FStaff.morale(mates[0]) != 62:
		_fail("teammates should take a morale hit when someone is poached (%d)" % FStaff.morale(mates[0]))
		return

	# v0.212 The soft cap and luxury tax.
	var cap: float = world.call("franchise_salary_cap")
	if (world.call("franchise_luxury_tax") as float) > 0.0 and FStaff.payroll_per_day(mates) * 365.0 <= cap:
		_fail("no tax under the cap")
		return
	var big := _hire(world, 70, year)
	big["contract"]["salary"] = cap + 200000.0
	var over := FStaff.payroll_per_day(mates) * 365.0 - cap
	if absf(float(world.call("franchise_luxury_tax")) - over * world.LUXURY_TAX_RATE) > 1.0:
		_fail("luxury tax should be half the payroll over the cap")
		return
	var commits: Array = world.call("franchise_commitments", 6)
	if commits.size() != 6 or float(commits[0]["salary"]) < cap + 200000.0 or int(commits[0]["year"]) != year:
		_fail("commitments should list six seasons from this one (%s)" % str(commits[0] if not commits.is_empty() else {}))
		return
	world.call("open_franchise", "payroll")
	await process_frame

	world.call("open_franchise", "rivals")
	await process_frame
	world.call("open_franchise", "roster")
	await process_frame
	world.call("close_top_screen")
	print("POACHING PASS: pay 55/80/99 = %.0f/%.0f/%.0f, buyout %.0f, poach fee %.0f, your transfer fee %.0f" % [s55, s80, s99, paid, fee, tfee])
	quit(0)
