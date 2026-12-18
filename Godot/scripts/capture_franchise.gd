extends SceneTree

# Franchise proof: plays one season, then captures every tab of the
# franchise hub and the HQ trophy case.
#   xvfb-run -a godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_franchise.gd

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
	player["cash"] = float(player["cash"]) + 400000.0
	world.call("franchise_hire", 0)
	world.call("franchise_hire", 0)
	world.call("rgn_buy_lot", "N2")
	world.call("franchise_upgrade_facility")
	var guard := 0
	var start: int = world.call("franchise_year")
	while int(world.call("franchise_year")) == start and guard < 20:
		guard += 1
		world.call("settle_days", 30.0)
		await process_frame
		# Draft day stops on your pick: let the scouts choose.
		if String(world.call("franchise_draft_on_clock")) == "player":
			world.call("franchise_draft_auto")
			world.call("close_top_screen")
		await process_frame
	for i in range(4):
		await process_frame
	await _shot("franchise-ceremony.png")
	world.call("close_top_screen")
	var staff: Array = world.get("franchise")["companies"]["player"]["staff"]
	if not staff.is_empty():
		staff[0]["xp"] = int(staff[0]["xp"]) + 400
	for t in ["leaders", "awards", "roster", "free_agency", "draft", "training", "records"]:
		world.call("open_franchise", t)
		await _shot("franchise-%s.png" % t)
	world.call("close_top_screen")
	var cam: Camera2D = world.get("camera")
	cam.position = world.call("franchise_hq_anchor") + Vector2(-120, -40)
	world.set("rep_pos", world.call("franchise_hq_anchor") + Vector2(-60, 40))
	cam.reset_smoothing()
	for i in range(6):
		await process_frame
	await _shot("franchise-hq-trophies.png")
	print("FRANCHISE PROOF PASS")
	quit(0)
