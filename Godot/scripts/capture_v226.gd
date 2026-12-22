extends SceneTree

# v0.226 proof: the mining pool desk (setup choices, a running pool with
# its luck chart, the settings with a live preview, how pools work) and the
# chip lab (the design wizard, a project in design, a bring-up decision,
# production).
#   xvfb-run -a godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_v226.gd

const OUT := "res://../visual-proof/"

func _initialize() -> void:
	call_deferred("_run")

func _settle(frames: int = 8) -> void:
	for _i in range(frames):
		await process_frame
	await create_timer(0.15).timeout

func _shot(name: String) -> void:
	var path := ProjectSettings.globalize_path(OUT + "v226-%s.png" % name)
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
	world.set("pool_own_override", 60000.0)
	player["cash"] = 3000000.0

	# The pool: three setups to choose from.
	world.call("open_pool_desk", "pool")
	await _settle(6)
	_shot("pool-setup")
	world.call("pool_found", "starter")
	var rng: RandomNumberGenerator = world.get("pool_rng")
	rng.seed = 2026
	world.set("pool_events_off", true)
	for m in range(9):
		world.call("_pool_month")
	world.set("pool_events_off", false)
	var st: Dictionary = world.call("pool_state")
	(st["events"] as Array).push_front("A hosting firm, Two Rivers Hosting, points 3.4 PH/s at the pool.")
	world.call("open_pool_desk", "pool")
	await _settle(6)
	_shot("pool")
	world.call("open_pool_desk", "settings")
	await _settle(6)
	_shot("pool-settings")
	world.call("open_pool_desk", "how")
	await _settle(6)
	_shot("pool-how")
	(world.get("pool_desk") as CanvasLayer).call("close")

	# The pool market: a few months of hashrate moving, from the shop and the desk.
	world.call("pool_shut_down")
	(world.get("pm_rng") as RandomNumberGenerator).seed = 7
	for m in range(6):
		world.call("_pm_month")
	world.call("open_shop_catalog", "POOLS")
	await _settle(6)
	var shop: CanvasLayer = world.get("shop_catalog")
	shop.call("select", "pool:stratum9")
	await _settle(8)
	_shot("pool-market-shop")
	shop.call("close_catalog")
	world.call("open_pool_desk", "market")
	await _settle(6)
	_shot("pool-market")
	(world.get("pool_desk") as CanvasLayer).call("close")

	# The chip lab: the design wizard, a project, a bring-up call, production.
	player["cash"] = 2.0e8
	world.call("chip_found")
	world.call("open_chip_lab", "design")
	await _settle(6)
	_shot("chip-design")
	world.call("chip_start", "3nm", "efficiency", "standard", "thorough", "air")
	var p: Dictionary = world.call("chip_project")
	world.call("_chip_advance", float(p["design_days"]) * 0.45)
	world.call("open_chip_lab", "design")
	await _settle(6)
	_shot("chip-project")
	world.call("_chip_advance", float(p["design_days"]))
	world.call("chip_tapeout")
	world.set("chip_roll_override", 0.99)
	world.set("chip_roll2_override", 0.1)
	world.call("_chip_advance", 91.0)
	world.call("open_chip_lab", "design")
	await _settle(6)
	_shot("chip-bringup")
	world.call("chip_choose", "metal")
	world.set("chip_roll_override", 0.0)
	world.call("_chip_advance", 61.0)
	var chips: Array = world.call("chip_models")
	if chips.is_empty():
		push_error("V226 PROOF FAIL: no chip shipped")
		quit(1)
		return
	var id := String((chips[0] as Dictionary)["id"])
	world.call("chip_state")["auto_install"] = false
	world.call("chip_order", id, 2000)
	world.call("_chip_advance", 61.0)
	world.call("chip_order", id, 500)
	world.call("chip_install", id, 150)
	world.call("open_chip_lab", "production")
	await _settle(6)
	_shot("chip-production")
	world.call("open_chip_lab", "how")
	await _settle(6)
	_shot("chip-how")
	(world.get("chip_lab") as CanvasLayer).call("close")
	print("V226 PROOF PASS")
	quit(0)
