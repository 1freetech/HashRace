extends SceneTree

# v0.221 proof: land listings, companies for sale and the financial leaderboard.
#   xvfb-run -a godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_v221.gd

const OUT := "res://../visual-proof/"

func _initialize() -> void:
	call_deferred("_run")

func _settle(frames: int = 8) -> void:
	for _i in range(frames):
		await process_frame
	await create_timer(0.15).timeout

func _shot(name: String) -> void:
	var path := ProjectSettings.globalize_path(OUT + "v221-%s.png" % name)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	root.get_texture().get_image().save_png(path)
	print("shot ", path)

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
	await _settle(14)
	var world := current_scene
	var player: Dictionary = world.get("player")
	player["cash"] = 60000000.0
	# A year of market so every company has a trend line.
	for m in range(12):
		world.call("settle_days", 30.0)
		world.call("val_sample", true)
	player["cash"] = 60000000.0
	world.call("rgn_buy_lot", "E2")
	world.call("open_shop_catalog", "LAND")
	await _settle(6)
	var shop: CanvasLayer = world.get("shop_catalog")
	for e in shop.get("shown"):
		if String(e["kind"]) == "land" and int(e["owned_count"]) == 0:
			shop.call("select", String(e["key"]))
			break
	await _settle(10)
	_shot("land")
	shop.call("select", "lot:E2")
	await _settle(8)
	_shot("lot")
	shop.call("set_category", "COMPANIES")
	await _settle(6)
	var pick := ""
	for e in shop.get("shown"):
		if pick == "":
			pick = String(e["key"])
	shop.call("select", pick)
	await _settle(10)
	_shot("companies")
	var idx := int(pick.get_slice(":", 1))
	shop.call("act", pick, "acq_buyout", 0)
	await _settle(6)
	_shot("bought")
	world.call("open_leaderboard")
	await _settle(8)
	_shot("leaderboard")
	var board: CanvasLayer = world.get("leaderboard")
	board.call("set_tab", "financials")
	await _settle(6)
	_shot("financials")
	board.call("set_tab", "deals")
	await _settle(6)
	_shot("deals")
	quit(0)
