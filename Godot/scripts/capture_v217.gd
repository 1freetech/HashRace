extends SceneTree

# v0.217 proof: the difficulty presets and sliders (setup screen and MENU),
# the market desk (hashprice chart, hedges, fire sale), the service board,
# and a parts run at the Supply Port with the cargo HUD.
#   xvfb-run -a godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_v217.gd

const OUT := "res://../visual-proof/"
const Difficulty = preload("res://systems/difficulty.gd")
const ServiceRuns = preload("res://systems/service_runs.gd")

var shots: Array = []

func _initialize() -> void:
	call_deferred("_run")

func _settle(frames: int = 8) -> void:
	for _i in range(frames):
		await process_frame
	await create_timer(0.15).timeout

func _shot(name: String) -> void:
	var path := ProjectSettings.globalize_path(OUT + "v217-%s.png" % name)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	root.get_texture().get_image().save_png(path)
	shots.append(path)

func _run() -> void:
	change_scene_to_file("res://scenes/campaign_setup.tscn")
	await _settle(10)
	_shot("setup")
	var setup := current_scene
	setup.call("_open_difficulty")
	(setup.get("difficulty_panel") as CanvasLayer).call("_pick_preset", "hard")
	await _settle(4)
	_shot("setup-difficulty-hard")

	set_meta("hashrace_campaign_years", 12)
	set_meta("hashrace_company_idx", 0)
	set_meta("hashrace_run_goal", "survive")
	set_meta("hashrace_run_market", "bull")
	set_meta("hashrace_run_power", "market")
	set_meta("hashrace_run_region", "center")
	set_meta("hashrace_tutorial", false)
	set_meta("hashrace_campaign_regression", true)
	set_meta("hashrace_run_difficulty", Difficulty.preset("hard"))
	change_scene_to_file("res://scenes/world.tscn")
	await _settle(14)
	var world := current_scene
	var player: Dictionary = world.get("player")
	player["cash"] = 60000000.0
	var sites: Array = world.get("rgn_sites")
	for i in [0, 2]:
		var s: Dictionary = sites[i]
		s["claimed"] = true
		s["modules"] = [{"mw": 4.0, "style": "hall", "use": "self", "days_left": 0.0, "label": "Hall"}]
	player["mw"] = float(player.get("mw", 0.0)) + 8.0
	player["machine_capacity"] = int(player.get("machine_capacity", 0)) + 8000
	world.call("rgn_buy_miners", 2400)
	world.set("runs_roll_override", 0.99)
	# Four months of market so the chart has a line.
	for d in range(40):
		world.call("settle_days", 3.0)
	world.call("hp_sign_swap", 0.25, 180.0)
	world.call("hp_sign_floor", 0.8, 0.25, 90.0)
	var rivals: Array = world.get("rivals")
	var model: Dictionary = world.call("_asic_buy_model")
	player["fire_sales"] = [{"id": "F1", "rival": 1, "name": String(rivals[1]["name"]), "model": model, "count": 640,
		"unit": float(world.call("_asic_list_price", model)) * 0.3, "used": float(world.call("_asic_list_price", model)) * 0.62,
		"until": float(world.get("elapsed_campaign_days")) + 18.0}]

	world.call("_toggle_drawer")
	await _settle(6)
	_shot("menu")
	world.call("_toggle_drawer")
	world.call("open_difficulty")
	await _settle(5)
	_shot("difficulty-ingame")
	(world.get("difficulty_panel") as CanvasLayer).visible = false

	world.call("open_ops_desk", "market")
	await _settle(6)
	_shot("market-desk")

	var now := float(world.get("elapsed_campaign_days"))
	world.call("_runs_add", ServiceRuns.make_fault("pump", 2, now, 4.0, [0.6, 0.5]))
	var hb: Dictionary = world.call("_runs_add", ServiceRuns.make_fault("hashboards", 0, now - 3.0, 4.0, [0.4, 0.6]))
	hb["crew_until"] = now + 2.0
	var model2: Dictionary = world.call("_asic_buy_model")
	world.call("_runs_add", ServiceRuns.make_pickup(model2, 96, float(world.call("_asic_list_price", model2)) * 0.75, now))
	world.call("open_ops_desk", "service")
	await _settle(6)
	_shot("service-board")
	(world.get("ops_desk") as CanvasLayer).visible = false

	# A parts run: the pickup truck at the Supply Port.
	world.call("vehicle_buy", "pickup")
	world.call("rgn_travel_to", "east")
	await _settle(40)
	var region := current_scene
	var target: Dictionary = {}
	for b in region.get("buildings"):
		if String((b as Dictionary).get("kind", "")) == "asic_market":
			target = b
	region.call("_open", target)
	await _settle(6)
	_shot("supply-port-load")
	var jobs: Array = world.call("runs_jobs")
	world.call("runs_load", String(jobs[0]["id"]))
	world.call("runs_motion", 500.0, 10.0)
	region.call("_close_panel")
	await _settle(30)
	_shot("cargo-hud")
	for p in shots:
		print("V217 PROOF SHOT ", p)
	print("V217 PROOF PASS")
	quit(0)
