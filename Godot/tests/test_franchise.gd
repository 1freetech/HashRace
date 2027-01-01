extends SceneTree

# Franchise system (v0.201): rosters for every company, bounded staff effects
# on the simulation, player development (XP, attribute points, training,
# facilities), a full season closing into awards, records, careers and
# aging, the league leaders table, the save, and the hub panel.

const FStaff = preload("res://systems/franchise_staff.gd")
const FLeague = preload("res://systems/franchise_league.gd")
const RunSave = preload("res://systems/campaign_save.gd")

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	push_error("FRANCHISE FAIL: " + message)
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
	if fr.is_empty():
		_fail("franchise state was not created")
		return
	var companies: Dictionary = fr["companies"]
	if companies.size() != 10:
		_fail("expected 10 companies, got %d" % companies.size())
		return
	var me: Dictionary = companies["player"]
	if (me["staff"] as Array).size() != 3 or (fr["prospects"] as Array).size() < 6:
		_fail("founding crew of 3 and 6 prospects expected")
		return
	for key in companies:
		if (companies[key]["staff"] as Array).is_empty():
			_fail("%s has no roster" % key)
			return

	# Payroll: founders work for equity; a signing joins payroll and costs profit.
	var player: Dictionary = world.get("player")
	player["cash"] = 5000000.0
	var before: Dictionary = world.call("_scaled_financial_preview", 1.0)
	if float(before.get("payroll", -1.0)) != 0.0:
		_fail("founders should cost no payroll (%s)" % str(before.get("payroll")))
		return
	var msg: String = world.call("franchise_hire", 0)
	if (me["staff"] as Array).size() != 4:
		_fail("hire failed: " + msg)
		return
	var after: Dictionary = world.call("_scaled_financial_preview", 1.0)
	if float(after["payroll"]) <= 0.0 or float(after["profit"]) >= float(before["profit"]):
		_fail("payroll should reduce daily profit (%s -> %s)" % [str(before["profit"]), str(after["profit"])])
		return

	# Development: XP buys points at 100 each up to potential; training and facilities.
	var emp: Dictionary = (me["staff"] as Array)[0]
	emp["xp"] = 1000
	var attr := String(FStaff.SPECIALTIES[String(emp["specialty"])]["primary"])
	var v0 := int(emp["attrs"][attr])
	if not bool(world.call("franchise_upgrade", int(emp["id"]), attr)) or int(emp["attrs"][attr]) != v0 + 1:
		_fail("attribute upgrade failed")
		return
	var cash0 := float(player["cash"])
	var xp0 := int(emp["xp"])
	world.call("franchise_train", int(emp["id"]))
	if int(emp["xp"]) <= xp0 or float(player["cash"]) >= cash0:
		_fail("training should cost cash and grant XP")
		return
	var again: String = world.call("franchise_train", int(emp["id"]))
	if not again.contains("still applying"):
		_fail("training should have a cooldown")
		return
	# The facility stands on a lot you own and opens when it's built.
	var no_lot: String = world.call("franchise_upgrade_facility")
	if int(me["facility"]) != 0 or not no_lot.contains("lot"):
		_fail("a facility needs a lot: " + no_lot)
		return
	world.call("rgn_buy_lot", "N2")
	var started: String = world.call("franchise_upgrade_facility")
	if int(me["facility"]) != 0 or String(world.call("franchise_facility_lot")) != "N2":
		_fail("Training Room should be under construction on N2: " + started)
		return
	world.call("_rgn_advance", 30.0)
	if int(me["facility"]) != 1:
		_fail("Training Room should open once built")
		return
	if float(world.call("franchise_xp_mult", "player")) <= 0.9:
		_fail("facility should lift the XP multiplier")
		return
	# The panel has room for 15 lots, so yours lead the list: even the smallest
	# one, and ahead of bigger ones that are for sale.
	world.call("rgn_buy_lot", "SW3")
	var first := []
	for site in (world.call("franchise_facility_sites") as Array).slice(0, 2):
		first.append(String(site["id"]))
	if not (first.has("N2") and first.has("SW3")):
		_fail("your own lots should lead the facility list: %s" % str(first))
		return

	# Bounded effects: an elite electrical + mechanical team cuts faults, an
	# elite ops team lifts uptime, never past the caps.
	var base_up: float = world.call("_uptime")
	var elite := []
	for spec in ["electrical", "mechanical", "mining_ops", "semiconductor"]:
		var e := FStaff.generate(RandomNumberGenerator.new(), 9000 + elite.size(), 2027, spec, 35, 0.9)
		for a in FStaff.ATTRIBUTES:
			e["attrs"][a] = 96
		elite.append(e)
	(me["staff"] as Array).append_array(elite)
	world.call("_fr_refresh_fx")
	var fx: Dictionary = world.call("franchise_effects", "player")
	if float(world.call("franchise_fault_mult")) > 0.7 or float(fx["uptime_bonus"]) > 0.025 or float(fx["power_mult"]) < 0.96:
		_fail("effects out of bounds: %s" % str(fx))
		return
	if float(world.call("_uptime")) <= base_up:
		_fail("elite staff should lift uptime")
		return
	for e in elite:
		(me["staff"] as Array).erase(e)
	world.call("_fr_refresh_fx")

	# A full season: settle month by month past 1 January.
	var start_year: int = world.call("franchise_year")
	var ages := {}
	for e in me["staff"]:
		ages[int(e["id"])] = int(e["age"])
	var guard := 0
	while int(world.call("franchise_year")) == start_year and guard < 20:
		guard += 1
		world.call("settle_days", 30.0)
		await process_frame
	fr = world.get("franchise")
	if (fr["history"] as Array).size() != 1:
		_fail("season %d did not close (history %d)" % [start_year, (fr["history"] as Array).size()])
		return
	var season: Dictionary = fr["history"][0]
	if (season["awards"] as Array).size() != FLeague.AWARDS.size():
		_fail("expected %d awards, got %d" % [FLeague.AWARDS.size(), (season["awards"] as Array).size()])
		return
	if (season["staff_awards"] as Array).is_empty() or (fr["records"] as Dictionary).size() < 20:
		_fail("staff awards and records should exist")
		return
	var trophies := 0
	for key in fr["companies"]:
		trophies += (fr["companies"][key]["trophies"] as Array).size()
	if trophies != FLeague.AWARDS.size():
		_fail("every award should become a trophy (%d)" % trophies)
		return
	var aged := false
	for e in fr["companies"]["player"]["staff"]:
		if ages.has(int(e["id"])) and int(e["age"]) == ages[int(e["id"])] + 1:
			aged = true
	if not aged:
		_fail("employees should age at the new year")
		return
	# Statistics: live, last season, career, records.
	for scope in ["season", "last", "career", "records"]:
		var rows: Array = world.call("franchise_leaders", "total_hash", scope)
		if rows.is_empty():
			_fail("no leaders for scope %s" % scope)
			return
	var last: Array = world.call("franchise_leaders", "fleet_jth", "last")
	if float(last[0]["value"]) > float(last[-1]["value"]):
		_fail("J/TH should sort lowest first")
		return
	var rev: Array = world.call("franchise_leaders", "revenue", "last")
	if float(rev[0]["value"]) <= 0.0:
		_fail("season revenue should accumulate")
		return

	# Save carries the franchise.
	if not bool(world.call("_run_save")):
		_fail("save failed")
		return
	var saved := RunSave.read(RunSave.slot(self))
	if not saved.has("franchise") or ((saved["franchise"] as Dictionary)["history"] as Array).size() != 1:
		_fail("save should include the franchise history")
		return
	if not (saved["rgn_lots"] as Dictionary).has("SW3"):
		_fail("save should keep every lot you bought")
		return

	# The hub: every tab builds; it holds the clock; Esc closes it.
	world.call("_open_message", "x", "y")
	world.call("close_top_screen")
	for t in ["leaders", "awards", "roster", "prospects", "training", "records"]:
		world.call("open_franchise", t)
		await process_frame
	if not bool(world.call("franchise_open")) or bool(world.call("_clock_can_run")):
		_fail("hub should be open and hold the clock")
		return
	world.call("close_top_screen")
	if bool(world.call("franchise_open")):
		_fail("close_top_screen should close the hub")
		return
	print("FRANCHISE PASS: %d companies, season %d closed with %d awards, %d records, %d staff awards" % [
		companies.size(), start_year, (season["awards"] as Array).size(), (fr["records"] as Dictionary).size(), (season["staff_awards"] as Array).size()])
	quit(0)
