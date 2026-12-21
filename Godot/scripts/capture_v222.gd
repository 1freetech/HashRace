extends SceneTree

# v0.222 proof: the stock desk (IPO, holders and a hostile bid, the rival
# stock market) and subsidiaries.
#   xvfb-run -a godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_v222.gd

const OUT := "res://../visual-proof/"

func _initialize() -> void:
	call_deferred("_run")

func _settle(frames: int = 8) -> void:
	for _i in range(frames):
		await process_frame
	await create_timer(0.15).timeout

func _shot(name: String) -> void:
	var path := ProjectSettings.globalize_path(OUT + "v222-%s.png" % name)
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
	var rivals: Array = world.get("rivals")
	player["cash"] = 60000000.0
	world.call("open_stock_desk", "stock")
	await _settle(8)
	_shot("ipo")
	world.call("stock_ipo", 2)
	world.call("stock_buy_stake", 1, 1)
	world.call("stock_buy_stake", 1, 1)
	world.call("stock_buy_stake", 5, 0)
	var st: Dictionary = world.call("stock_state")
	st["holders"]["r6"] = float(world.call("stock_shares")) * 0.21
	st["holders"]["r3"] = float(world.call("stock_shares")) * 0.04
	st["bid"] = {"idx": 6, "start": 0.0, "deadline": float(world.get("elapsed_campaign_days")) + 24.0}
	var desk: CanvasLayer = world.get("stock_desk")
	desk.call("refresh")
	await _settle(8)
	_shot("listed-bid")
	desk.call("set_tab", "market")
	await _settle(8)
	_shot("market")
	world.call("acq_buyout", 0)
	world.call("acq_buyout", 2)
	var subs: Array = world.call("subs")
	world.call("sub_rename", int(subs[0]["id"]), "Northwind Mining")
	desk.call("set_tab", "subs")
	await _settle(8)
	_shot("subs")
	quit(0)
