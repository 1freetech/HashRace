extends SceneTree

# v0.225 proof: the vehicle dealer (luxury cars locked, work vehicles in
# fleets), the career screen (scorecard, milestones, fleet companies), the
# stock desk under a hostile bid with an activist fund, the new vehicles on
# the map, and the scorecard after a takeover.
#   xvfb-run -a godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_v225.gd

const Legacy = preload("res://systems/legacy.gd")
const OUT := "res://../visual-proof/"
const PROFILE := "user://capture_v225_legacy.json"

func _initialize() -> void:
	call_deferred("_run")

func _settle(frames: int = 8) -> void:
	for _i in range(frames):
		await process_frame
	await create_timer(0.15).timeout

func _shot(name: String) -> void:
	var path := ProjectSettings.globalize_path(OUT + "v225-%s.png" % name)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	root.get_texture().get_image().save_png(path)
	print("shot ", path)

func _run() -> void:
	Legacy.path_override = PROFILE
	if FileAccess.file_exists(PROFILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PROFILE))
	set_meta("hashrace_campaign_years", 12)
	set_meta("hashrace_company_idx", 0)
	set_meta("hashrace_run_goal", "survive")
	set_meta("hashrace_run_market", "bull")
	set_meta("hashrace_run_power", "market")
	set_meta("hashrace_run_region", "center")
	set_meta("hashrace_tutorial", false)
	set_meta("hashrace_campaign_regression", true)
	change_scene_to_file("res://scenes/world.tscn")
	await _settle(14)
	var world := current_scene
	world.call("legacy_reload")
	var player: Dictionary = world.get("player")
	var rivals: Array = world.get("rivals")
	# Money unlocks vehicles: a starting purse, then a big quarter.
	player["cash"] = 90000.0
	world.call("vehicle_unlock_check", false)
	player["cash"] = 400000.0
	world.call("vehicle_unlock_check")
	await _settle(8)
	_shot("unlock-alert")

	# The dealer: NEW tags on what the cash just unlocked, the hypercar locked.
	world.call("vehicle_buy", "van")
	world.call("vehicle_buy", "boxtruck")
	world.call("vehicle_buy", "boxtruck")
	world.call("open_vehicle_shop")
	await _settle(6)
	var shop: CanvasLayer = world.get("vehicle_shop")
	var sc: ScrollContainer = null
	for c in (shop.get("panel") as Panel).get_children():
		if c is ScrollContainer:
			sc = c
	_shot("dealer")
	sc.scroll_vertical = 2000
	await _settle(6)
	_shot("dealer-work")
	shop.visible = false
	player["cash"] = 3000000.0

	# The box truck on the map.
	world.call("vehicle_ride", "boxtruck")
	world.set("rep_facing", "right")
	await _settle(6)
	_shot("boxtruck-map")
	world.call("vehicle_dismount")

	# Career: fleet companies before and after founding.
	world.call("open_career_desk", "fleet")
	await _settle(6)
	_shot("fleet-before")
	world.call("vehicle_buy", "boxtruck")
	player["runs_done"] = 14
	var fr: Dictionary = world.get("franchise")
	(fr["companies"]["player"] as Dictionary)["facility"] = 2
	world.call("fleet_found", "logistics")
	world.call("fleet_found", "repair")
	for i in range(3):
		world.call("_fleet_month")
	(world.get("career_desk") as CanvasLayer).call("refresh")
	await _settle(6)
	_shot("fleet-after")
	world.call("_legacy_check")
	(world.get("career_desk") as CanvasLayer).call("set_tab", "milestones")
	await _settle(6)
	_shot("milestones")
	(world.get("career_desk") as CanvasLayer).call("close")

	# The stock desk: an activist fund and a hostile bid.
	player["cash"] = 80000000.0
	world.call("stock_ipo", 3)
	var st: Dictionary = world.call("stock_state")
	world.set("activist_roll_override", 0.0)
	world.call("_activist_month")
	world.set("activist_roll_override", 0.99)
	var raider := 1
	rivals[raider]["cash"] = 900000000.0
	st["holders"]["r%d" % raider] = float(world.call("stock_shares")) * 0.24
	st["bid"] = {"idx": raider, "start": 0.0, "deadline": float(world.get("elapsed_campaign_days")) + 22.0, "tender": float(world.call("stock_price")) * 1.3}
	world.call("open_stock_desk", "stock")
	await _settle(8)
	_shot("bid")
	(world.get("stock_desk") as CanvasLayer).call("close")

	# Losing it: the founders sold down and the offer closes.
	st["insider"] = float(world.call("stock_shares")) * 0.28
	st["holders"]["r%d" % raider] = float(world.call("stock_shares")) * 0.34
	st["bid"]["deadline"] = float(world.get("elapsed_campaign_days")) - 1.0
	st["bid"]["tender"] = float(world.call("stock_price")) * 1.6
	world.call("_stock_resolve_bid")
	await _settle(10)
	_shot("taken-over")
	Legacy.path_override = ""
	print("V225 PROOF PASS")
	quit(0)
