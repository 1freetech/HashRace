extends SceneTree

# Front office (v0.202): 1-20 year contracts shaped by talent and persona,
# unique scouting reports, year-round free agency with rival bids and
# decision days, face-to-face contract talks on the negotiation screen,
# extensions, contracts running out, the spring draft and BOLT's scripts.

const FStaff = preload("res://systems/franchise_staff.gd")
const FContracts = preload("res://systems/franchise_contracts.gd")

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	push_error("FRONT OFFICE FAIL: " + message)
	quit(1)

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
	# A bigger fleet carries a bigger roster.
	player["machines"] = 600
	var year: int = world.call("franchise_year")

	# Contracts for everyone: founders on equity, the rest 1-20 years.
	for key in fr["companies"]:
		for e in fr["companies"][key]["staff"]:
			var c: Dictionary = e.get("contract", {})
			if c.is_empty() or not e.has("persona") or not e.has("bio"):
				_fail("%s on %s has no contract or profile" % [String(e["name"]), String(key)])
				return
			if bool(e.get("founder", false)):
				if float(c["salary"]) != 0.0:
					_fail("founders should be on equity")
					return
			elif int(c["years"]) < 1 or int(c["years"]) > 20 or int(c["end"]) < year:
				_fail("bad contract %s" % str(c))
				return

	# Talent buys years: an elite young engineer can get far longer than a marginal one.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var star := FStaff.generate(rng, 9001, year, "electrical", 25, 0.9)
	for a in star["attrs"]:
		star["attrs"][a] = 90
	star["pot"] = 97
	var scrub := FStaff.generate(rng, 9002, year, "electrical", 25, 0.1)
	for a in scrub["attrs"]:
		scrub["attrs"][a] = 45
	scrub["pot"] = 50
	if FContracts.market_max_years(star) < 15 or FContracts.market_max_years(scrub) > 3:
		_fail("term by talent: star %d, scrub %d" % [FContracts.market_max_years(star), FContracts.market_max_years(scrub)])
		return
	var vet := star.duplicate(true)
	vet["age"] = 60
	if FContracts.market_max_years(vet) > 4:
		_fail("a 60-year-old should not get a long deal (%d)" % FContracts.market_max_years(vet))
		return
	star["persona"] = "security"
	var sec := FContracts.term_range(star)
	star["persona"] = "prove_it"
	var pro := FContracts.term_range(star)
	if sec.x <= pro.y:
		_fail("security seekers want longer deals than prove-it types (%s vs %s)" % [str(sec), str(pro)])
		return

	# Unique scouting reports.
	var pool: Array = fr["prospects"]
	if pool.size() < FContracts.FA_POOL_MIN:
		_fail("free-agent market should hold at least %d" % FContracts.FA_POOL_MIN)
		return
	var seen := {}
	for e in pool:
		var rep: Array = world.call("franchise_report", int(e["id"]))
		if rep.size() < 5:
			_fail("report too short")
			return
		var text := "\n".join(rep)
		if seen.has(text):
			_fail("two identical scouting reports")
			return
		seen[text] = true

	# A competing offer raises the ask.
	var agent: Dictionary = pool[0]
	var id := int(agent["id"])
	var years := int(world.call("franchise_default_years", agent))
	(agent["fa"] as Dictionary)["offers"] = []
	var ask0 := float(world.call("franchise_ask", id, years)["salary"])
	var rich := FContracts.market_salary(agent, years) * 1.5
	(agent["fa"] as Dictionary)["offers"] = [{"key": "r0", "company": "Rival", "salary": rich, "years": years, "day": 0.0, "need": 0.5}]
	var ask1 := float(world.call("franchise_ask", id, years)["salary"])
	if ask1 <= ask0:
		_fail("a rival offer should raise the ask (%.0f -> %.0f)" % [ask0, ask1])
		return

	# Face to face: the negotiation screen opens with the agent's own voice.
	var msg: String = world.call("franchise_negotiate", id, years)
	await process_frame
	var nm: Node = world.get("negotiation_manager")
	var ctx: Dictionary = nm.call("debug_snapshot")["context"]
	if String(ctx.get("deal_type", "")) != "franchise_contract" or (ctx.get("lines", {}) as Dictionary).is_empty() or (ctx.get("opening_notes", []) as Array).is_empty():
		_fail("contract talks should open the negotiation screen: %s" % msg)
		return
	var staff: Array = fr["companies"]["player"]["staff"]
	var n0 := staff.size()
	world.call("_on_negotiation_resolved", {"success": true, "outcome": "counter_accepted", "final_cost_usd": ask1, "deal_type": "franchise_contract"})
	nm.call("close_active")
	await process_frame
	if staff.size() != n0 + 1 or int(staff[-1]["contract"]["years"]) != years or float(staff[-1]["contract"]["salary"]) != round(ask1 / 100.0) * 100.0:
		_fail("a closed deal should sign the agent at the agreed terms")
		return
	for i in range(4):
		await process_frame
	if not bool(world.call("franchise_open")):
		_fail("the hub should reopen after talks")
		return
	world.call("close_top_screen")

	# Rival bidding: agents sign elsewhere on their decision day.
	var target: Dictionary = pool[0]
	target["fa"]["decide"] = float(world.get("elapsed_campaign_days"))
	target["fa"]["offers"] = [FContracts.rival_offer(target, world.call("_fr_ctx", target, "r1"), "r1", rng, float(world.get("elapsed_campaign_days")))]
	var tid := int(target["id"])
	world.call("_fr_market_tick", 1.0)
	var landed := false
	for e in fr["companies"]["r1"]["staff"]:
		landed = landed or int(e["id"]) == tid
	if not landed or (fr["prospects"] as Array).size() < FContracts.FA_POOL_MIN:
		_fail("an agent with an offer should sign with the rival on decision day, and the market refill")
		return

	# Extensions in the last two years; expired deals go to the market.
	var hire: Dictionary = staff[-1]
	hire["contract"]["end"] = year
	var ext_years := 6
	world.call("franchise_negotiate", int(hire["id"]), ext_years)
	await process_frame
	world.call("_on_negotiation_resolved", {"success": true, "outcome": "counter_accepted", "final_cost_usd": 40000.0, "deal_type": "franchise_contract"})
	nm.call("close_active")
	if int(hire["contract"]["end"]) != year + ext_years - 1 or String(hire["contract"]["kind"]) != "extension":
		_fail("extension should replace the contract: %s" % str(hire["contract"]))
		return
	for i in range(4):
		await process_frame
	world.call("close_top_screen")
	hire["contract"]["end"] = year
	world.call("_fr_expire_contracts", "player", year + 1)
	var gone := true
	for e in staff:
		gone = gone and int(e["id"]) != int(hire["id"])
	var on_market: Dictionary = world.call("franchise_person", int(hire["id"]))
	if not gone or on_market.is_empty() or String(on_market["where"]) != "market" or String(on_market["emp"].get("from_key", "")) != "player":
		_fail("an expired contract should put the employee on the market, remembering you")
		return

	# The draft: class on 1 March, live on 1 June, worst record first.
	var dates: Dictionary = world.call("franchise_draft_dates", -1)
	world.set("elapsed_campaign_days", float(dates["announce"]) + 0.5)
	world.call("_fr_draft_tick")
	var d: Dictionary = fr["draft"]
	if String(d.get("state", "")) != "scouting" or (d["class"] as Array).size() < (d["order"] as Array).size() or not (d["order"] as Array).has("player"):
		_fail("draft class should be announced on 1 March")
		return
	for e in d["class"]:
		if not e.has("school") or int(e["experience"]) != 0 or int(e["age"]) > 23:
			_fail("draftees should be new graduates")
			return
	var first: Dictionary = (d["class"] as Array)[0]
	var smsg: String = world.call("franchise_scout_person", int(first["id"]))
	if not bool(first.get("scouted", false)) or int(first["pot_hi"]) - int(first["pot_lo"]) > 2:
		_fail("a scouting visit should narrow the range: " + smsg)
		return
	var bolt: Dictionary = fr.get("bolt_pending", {})
	if not bolt.is_empty() and String(bolt["id"]) != "draft_class":
		_fail("BOLT should announce the class")
		return
	world.set("elapsed_campaign_days", float(dates["draft"]) + 0.5)
	world.call("_fr_draft_tick")
	var guard := 0
	var drafted := 0
	while String(d["state"]) == "live" and guard < 10:
		guard += 1
		if String(world.call("franchise_draft_on_clock")) != "player":
			_fail("draft should stop on your pick")
			return
		var before := staff.size()
		if drafted == 0:
			var avail: Array = world.call("franchise_draft_available")
			world.call("franchise_draft_pick", int(avail[0]["id"]))
		else:
			world.call("franchise_draft_auto")
		if staff.size() != before + 1:
			_fail("a pick should add a rookie (%d / %d)" % [staff.size(), int(world.call("franchise_roster_cap"))])
			return
		drafted += 1
		var rookie: Dictionary = staff[-1]
		if String(rookie["contract"]["kind"]) != "rookie" or int(rookie["contract"]["years"]) < 3 or not rookie.has("drafted"):
			_fail("rookies sign rookie-scale deals")
			return
	if String(d["state"]) != "done" or drafted != 2 or (d["picks"] as Array).size() != (d["order"] as Array).size():
		_fail("two rounds should complete (%s, %d picks)" % [String(d["state"]), (d["picks"] as Array).size()])
		return
	var undrafted := 0
	for e in fr["prospects"]:
		if String(e["fa"]["origin"]) == "undrafted graduate":
			undrafted += 1
	if undrafted < 1 or not bool(fr.get("draft_summary_pending", false)):
		_fail("undrafted graduates should become free agents and a summary should follow")
		return

	# BOLT can say a script and report back.
	var bot: Node = world.get("tutorial_bot")
	bot.call("start_script", "franchise_intro", ["One.", "Two."])
	if not bool(bot.call("is_talking")):
		_fail("BOLT should talk a script")
		return
	bot.call("finish")
	if not bool(player.get("franchise_intro_done", false)) or not bool(world.call("franchise_open")):
		_fail("finishing the tour should open the hub")
		return
	for t in ["free_agency", "draft", "roster"]:
		world.call("open_franchise", t)
		await process_frame
	world.call("close_top_screen")

	# v0.209 Contracts carry a dollar value, and every term 1-20 can be asked.
	var deal := FContracts.make_contract(15700.0, 5, 2027, "signed", 4000.0)
	if absf(float(deal["total"]) - (15700.0 * 5.0 + 4000.0)) > 0.5 or absf(FContracts.total_of({"salary": 1000.0, "years": 3, "bonus": 500.0}) - 3500.0) > 0.5:
		_fail("contract total should be salary x years + bonus (%s)" % str(deal))
		return
	if not FContracts.deal_text(15700.0, 5, 4000.0, func(v: float) -> String: return "$%d" % int(v)).begins_with("5 yrs, $82500"):
		_fail("deal text should lead with the term and total: " + FContracts.deal_text(15700.0, 5, 4000.0, func(v: float) -> String: return "$%d" % int(v)))
		return
	if not (fr["prospects"] as Array).is_empty():
		var fa_id := int((fr["prospects"] as Array)[0]["id"])
		for yrs in [1, FContracts.MAX_YEARS]:
			var a: Dictionary = world.call("franchise_ask", fa_id, yrs)
			if int(a["years"]) != yrs or absf(float(a["total"]) - FContracts.contract_total(float(a["salary"]), yrs, float(a["bonus"]))) > 0.5:
				_fail("a %d-year ask should stay %d years with its total (%s)" % [yrs, yrs, str(a)])
				return
	print("FRONT OFFICE PASS: %d free agents, %d draft picks, %d undrafted, contracts 1-%d years" % [(fr["prospects"] as Array).size(), (d["picks"] as Array).size(), undrafted, FContracts.MAX_YEARS])
	quit(0)
