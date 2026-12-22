extends SceneTree

# v0.227 proof: from chip to machine to brand. The machine builder, your
# machines in production, the miner sales desk with market share, and your
# machine in the shop.
#   xvfb-run -a godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_v227.gd

const OUT := "res://../visual-proof/"

func _initialize() -> void:
	call_deferred("_run")

func _settle(frames: int = 8) -> void:
	for _i in range(frames):
		await process_frame
	await create_timer(0.15).timeout

func _shot(name: String) -> void:
	var path := ProjectSettings.globalize_path(OUT + "v227-%s.png" % name)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	root.get_texture().get_image().save_png(path)
	print("shot ", path)

func _scroll(world: Node, y: int) -> void:
	for c in (world.get("chip_lab") as Node).find_children("*", "ScrollContainer", true, false):
		(c as ScrollContainer).scroll_vertical = y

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
	player["cash"] = 2.0e8
	world.call("chip_found")
	world.call("open_chip_lab", "design")
	await _settle(6)
	_scroll(world, 400)
	await _settle(6)
	_shot("chip-name")
	world.call("chip_start", "3nm", "efficiency", "standard", "thorough", "air", "Falcon X1")
	var p: Dictionary = world.call("chip_project")
	world.call("_chip_advance", float(p["design_days"]) + 1.0)
	world.call("chip_tapeout")
	world.set("chip_roll_override", 0.0)
	world.call("_chip_advance", 91.0)
	world.set("chip_roll_override", -1.0)

	# The machine builder.
	world.call("open_chip_lab", "machines")
	await _settle(8)
	_shot("machine-builder")
	var die := String((world.call("machine_dies")[0] as Dictionary)["id"])
	world.call("machine_start", die, {"boards": "standard", "tune": "eco", "psu": "titanium", "thermal": "premium", "firmware": "autotune"}, "Thunderhead T1")
	world.call("open_chip_lab", "machines")
	await _settle(6)
	_scroll(world, 600)
	await _settle(6)
	_shot("machine-engineering")
	world.call("_chip_advance", 61.0)

	# The brand: launch, then a year of sales.
	world.call("open_chip_lab", "sales")
	await _settle(6)
	_shot("brand-launch")
	world.call("maker_launch")
	var chips: Array = world.call("chip_models")
	world.call("maker_set", String((chips[0] as Dictionary)["id"]), "active", false)
	var tid := String((chips[chips.size() - 1] as Dictionary)["id"])
	world.call("maker_set", tid, "capacity", 8000)
	(world.get("chip_rng") as RandomNumberGenerator).seed = 11
	var rivals: Array = world.get("rivals")
	for r in rivals:
		r["cash"] = maxf(float(r.get("cash", 0.0)), 2.0e8)
	for m in range(9):
		world.call("_maker_month")
	world.call("open_chip_lab", "sales")
	await _settle(8)
	_shot("miner-sales")
	var desk: CanvasLayer = world.get("chip_lab")
	var scroll: ScrollContainer = null
	for c in desk.find_children("*", "ScrollContainer", true, false):
		scroll = c
	if scroll != null:
		scroll.scroll_vertical = 640
		await _settle(6)
		_shot("miner-sales-settings")
	desk.call("close")

	world.call("open_shop_catalog", "MINERS")
	await _settle(6)
	var shop: CanvasLayer = world.get("shop_catalog")
	shop.call("select", "brand:" + tid)
	await _settle(8)
	_shot("shop-your-machine")
	print("V227 PROOF PASS")
	quit(0)
