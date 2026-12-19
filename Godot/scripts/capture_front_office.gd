extends SceneTree

const FContracts = preload("res://systems/franchise_contracts.gd")

# Front office proof (v0.202): the draft class on scouting day, draft day on
# the clock, free agency with competing offers, a face-to-face contract talk
# on the negotiation screen, a contract extension, and BOLT's tour.
#   xvfb-run -a godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_front_office.gd

const OUT := "res://../visual-proof/"

func _initialize() -> void:
	call_deferred("_run")

func _shot(name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path(OUT + name)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	root.get_texture().get_image().save_png(path)

func _fail(message: String) -> void:
	push_error("FRONT OFFICE PROOF FAIL: " + message)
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
	change_scene_to_file("res://scenes/world.tscn")
	for i in range(12):
		await process_frame
	var world := current_scene
	var player: Dictionary = world.get("player")
	player["cash"] = float(player["cash"]) + 2000000.0
	player["machines"] = 480
	player["franchise_intro_done"] = false
	var fr: Dictionary = world.get("franchise")

	# BOLT's front-office tour (F7 the first time).
	world.call("franchise_request_open", "leaders")
	for i in range(240):
		await process_frame
		if String(world.get_meta("hashrace_tutorial_state", "")) == "talk":
			break
	for i in range(90):
		await process_frame
	await _shot("front-office-bolt-tour.png")
	world.get("tutorial_bot").call("finish")
	world.call("close_top_screen")

	# Market activity: a month of bidding.
	world.call("settle_days", 20.0)
	await process_frame

	# Free agency with offers on the table.
	var pool: Array = fr["prospects"]
	var pick: Dictionary = pool[0]
	for e in pool:
		if (e["fa"]["offers"] as Array).size() > (pick["fa"]["offers"] as Array).size():
			pick = e
	var panel: Node = world.get("franchise_panel")
	world.call("open_franchise", "free_agency")
	panel.set("selected_fa", int(pick["id"]))
	panel.call("refresh")
	await _shot("front-office-free-agency.png")

	# Face to face.
	var years: int = world.call("franchise_default_years", pick)
	var msg: String = world.call("franchise_negotiate", int(pick["id"]), years)
	await process_frame
	var nm: Node = world.get("negotiation_manager")
	var scene: Node = nm.get("active_scene")
	if scene == null:
		_fail("contract talks did not open: " + msg)
		return
	for i in range(150):
		await process_frame
	scene.call("debug_force_open")
	# v0.210 The term is set at the table: one more year, and the ask follows.
	scene.call("change_term", 1)
	scene.call("_negotiate")
	for i in range(90):
		await process_frame
	await _shot("front-office-negotiation.png")
	scene.call("close_screen")
	for i in range(6):
		await process_frame
	world.call("close_top_screen")

	# Extension: a founder can't, so sign someone and put them in a contract year.
	var staff: Array = fr["companies"]["player"]["staff"]
	var n_before := staff.size()
	var hmsg := ""
	for idx in range((fr["prospects"] as Array).size()):
		hmsg = world.call("franchise_hire", idx)
		if staff.size() > n_before:
			break
	if staff.size() == n_before:
		_fail("could not sign anyone: " + hmsg)
		return
	var signed: Dictionary = staff[-1]
	signed["contract"]["end"] = int(world.call("franchise_year"))
	world.call("open_franchise", "roster")
	panel.set("selected_emp", int(signed["id"]))
	panel.call("refresh")
	await _shot("front-office-extension.png")
	world.call("close_top_screen")

	# v0.210 A rival tries to poach them: the roster shows the bid.
	signed["contract"]["end"] = int(world.call("franchise_year")) + 3
	var prng := RandomNumberGenerator.new()
	prng.seed = 11
	var now := float(world.get("elapsed_campaign_days"))
	var poffer: Dictionary = FContracts.poach_offer(signed, world.call("_fr_ctx", signed, "r1"), "r1", prng, now)
	fr["poach"] = [{"emp_id": int(signed["id"]), "offer": poffer, "day": now, "decide": now + 10.0}]
	world.call("open_franchise", "roster")
	panel = world.get("franchise_panel")
	panel.set("selected_emp", int(signed["id"]))
	panel.call("refresh")
	await _shot("front-office-poach.png")
	world.call("close_top_screen")
	# v0.213 The inbox: the poach first, then everything else waiting on you.
	world.call("open_franchise", "inbox")
	await _shot("front-office-inbox.png")
	world.call("close_top_screen")
	var rmsg: String = world.call("franchise_negotiate", int(signed["id"]), 4)
	await process_frame
	var rscene: Node = nm.get("active_scene")
	if rscene == null:
		_fail("retention talks did not open: " + rmsg)
		return
	for i in range(150):
		await process_frame
	rscene.call("debug_force_open")
	for i in range(30):
		await process_frame
	await _shot("front-office-retention.png")
	rscene.call("close_screen")
	for i in range(6):
		await process_frame
	world.call("close_top_screen")
	fr["poach"] = []

	# v0.211 The RIVALS tab: lure someone away from a rival.
	world.call("open_franchise", "rivals")
	var rk := ""
	var rid := -1
	var rbest := -1
	for i in range((world.get("rivals") as Array).size()):
		var k := "r%d" % i
		for e in fr["companies"].get(k, {}).get("staff", []):
			var c: Dictionary = e.get("contract", {})
			if not bool(e.get("founder", false)) and int(c.get("start", 9999)) < int(world.call("franchise_year")) and int(e["ovr"] if e.has("ovr") else 0) >= 0:
				var o: int = load("res://systems/franchise_staff.gd").overall(e)
				if o > rbest:
					rbest = o
					rk = k
					rid = int(e["id"])
	if rid >= 0:
		panel.set("rival_key", rk)
		panel.set("selected_rival_emp", rid)
		panel.call("refresh")
	await _shot("front-office-rivals.png")
	world.call("close_top_screen")

	# v0.212 Payroll: the cap bar, commitments and who earns what; one unhappy.
	if signed.has("contract") and not bool(signed.get("founder", false)):
		signed["contract"]["salary"] = FContracts.market_salary(signed, 3) * 0.7
		signed["morale"] = 41
		signed["morale_why"] = "underpaid"
	world.call("open_franchise", "payroll")
	await _shot("front-office-payroll.png")
	world.call("open_franchise", "roster")
	panel.set("selected_emp", int(signed["id"]))
	panel.call("refresh")
	await _shot("front-office-morale.png")
	world.call("close_top_screen")

	# The draft: scouting season, then draft day on the clock.
	var dates: Dictionary = world.call("franchise_draft_dates", -1)
	world.set("elapsed_campaign_days", float(dates["announce"]) + 0.5)
	world.call("_fr_draft_tick")
	fr["bolt_pending"] = {}
	var d: Dictionary = fr["draft"]
	world.call("franchise_scout_person", int(d["class"][0]["id"]))
	world.call("franchise_scout_person", int(d["class"][2]["id"]))
	world.call("open_franchise", "draft")
	await _shot("front-office-draft-board.png")
	world.call("close_top_screen")
	world.set("elapsed_campaign_days", float(dates["draft"]) + 0.5)
	world.call("_fr_draft_tick")
	for i in range(4):
		await process_frame
	if String(world.call("franchise_draft_on_clock")) != "player" or not bool(world.call("franchise_open")):
		_fail("draft day should open the hub with you on the clock")
		return
	await _shot("front-office-draft-day.png")
	world.call("franchise_draft_auto")
	while String(world.call("franchise_draft_on_clock")) == "player":
		world.call("franchise_draft_auto")
	world.call("close_top_screen")
	for i in range(6):
		await process_frame
	await _shot("front-office-draft-results.png")
	print("FRONT OFFICE PROOF PASS")
	quit(0)
