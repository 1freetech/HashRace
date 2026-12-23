extends SceneTree

# v0.229 proof: the operations manager walking up with a report (a person,
# then a robot), the operations desk and the ROBOTS market page.

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	push_error("V229 PROOF FAIL: " + message)
	quit(1)

func _shot(name: String) -> void:
	for i in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../visual-proof/v229-%s.png" % name))

func _wait(world: Node, wanted: String, seconds: float) -> bool:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame
		if String(world.get_meta("hashrace_om_state", "")) == wanted:
			return true
	return false

func _report(world: Node, name: String) -> bool:
	var npc: Node2D = world.get("om_npc")
	world.call("om_call_over")
	for i in range(25):
		await process_frame
	await _shot(name + "-walk")
	if not await _wait(world, "talk", 30.0):
		_fail("the manager never arrived")
		return false
	npc.set("page", 1)
	npc.set("shown", 999.0)
	npc.call("_refresh_text")
	await _shot(name + "-report")
	npc.call("finish")
	npc.call("park", world.call("om_park_spot"))
	return true

func _run() -> void:
	set_meta("hashrace_campaign_years", 12)
	set_meta("hashrace_company_idx", 0)
	set_meta("hashrace_run_goal", "survive")
	set_meta("hashrace_run_market", "bull")
	set_meta("hashrace_run_power", "market")
	set_meta("hashrace_run_region", "center")
	set_meta("hashrace_tutorial", false)
	var world := (load("res://scenes/world.tscn") as PackedScene).instantiate()
	root.add_child(world)
	current_scene = world
	for i in range(20):
		await process_frame
	world.call("clock_set_speed", 0)
	var p: Dictionary = world.get("player")
	p["person_name"] = "Riley Stone"
	p["cash"] = 4.2e6
	world.call("rgn_buy_miners", 60)
	world.call("open_om_desk", "manager")
	await _shot("desk-candidates")
	(world.get("om_desk") as CanvasLayer).call("close")
	world.call("om_appoint", "person", int((world.call("om_candidates") as Array)[0]["id"]))
	world.call("_om_log", "Sent a crew to fix the blown transformer at Home Campus for $9,350.")
	world.call("_om_log", "Changed the run schedule to smart (only profitable hours): about $212 a day better.")
	world.call("om_state")["last_report"] = float(world.get("elapsed_campaign_days")) - 30.0
	world.call("om_state")["report_cash"] = 4.0e6
	var grid: Object = world.get("grid_nav")
	world.set("rep_pos", grid.call("cell_to_world", grid.call("nearest_open", grid.call("world_to_cell", world.call("tutorial_park_spot") + Vector2(180.0, 70.0)))))
	for i in range(80):
		await process_frame
	if not await _report(world, "person"):
		return
	world.call("open_om_desk", "manager")
	await _shot("desk-manager")
	world.call("open_om_desk", "rules")
	await _shot("desk-rules")
	(world.get("om_desk") as CanvasLayer).call("close")
	world.call("open_franchise", "roster")
	await _shot("roster")
	(world.get("franchise_panel") as Node).call("close")
	world.call("open_shop_catalog", "ROBOTS")
	(world.get("shop_catalog") as Node).call("select", "robot:overseer")
	await _shot("robots-market")
	(world.get("shop_catalog") as Node).call("select", "robot:patch")
	await _shot("robots-patch")
	(world.get("shop_catalog") as Node).call("close_catalog")
	for id in ["patch", "steward", "overseer"]:
		world.call("robot_buy", id, id == "steward")
	world.call("open_shop_catalog", "ROBOTS")
	(world.get("shop_catalog") as Node).call("select", "robot:patch")
	await _shot("robots-owned")
	(world.get("shop_catalog") as Node).call("close_catalog")
	world.call("open_om_desk", "robots")
	await _shot("desk-robots")
	(world.get("om_desk") as CanvasLayer).call("close")
	world.call("om_appoint", "robot", 3)
	if not await _report(world, "robot"):
		return
	world.set("rep_pos", (world.get("om_npc") as Node2D).position + Vector2(-46.0, 4.0))
	(world.get("om_npc") as Node2D).call("open_menu")
	await _shot("robot-menu")
	print("V229 PROOF PASS")
	quit(0)
