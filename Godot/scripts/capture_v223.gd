extends SceneTree

# v0.223 proof: the HASHWIRE desk (headlines by category, your name with a
# live read, every name change) and the inbox sorted by category.
#   xvfb-run -a godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_v223.gd

const OUT := "res://../visual-proof/"

func _initialize() -> void:
	call_deferred("_run")

func _settle(frames: int = 8) -> void:
	for _i in range(frames):
		await process_frame
	await create_timer(0.15).timeout

func _shot(name: String) -> void:
	var path := ProjectSettings.globalize_path(OUT + "v223-%s.png" % name)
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
	# A few months of a living market, then some name changes.
	world.call("debug_v193_run_market_months", 3)
	world.call("stock_ipo", 1)
	world.call("stock_buy_stake", 2, 1)
	world.call("acq_buyout", 0)
	world.call("brand_rename", "Joule Street Hash")
	world.call("rival_rename", 4, "Nova Hash", "to leave its troubles behind")
	world.set("brand_roll_override", 0.0)
	world.call("rgn_rival_takeover", 6, 7)
	world.set("brand_roll_override", -1.0)
	world.call("open_news_desk", "news", "ALL")
	await _settle(8)
	_shot("headlines")
	var desk: CanvasLayer = world.get("news_desk")
	desk.call("set_cat", "REBRANDS")
	await _settle(6)
	_shot("rebrands")
	desk.call("set_tab", "name")
	await _settle(4)
	var rivals: Array = world.get("rivals")
	desk.set("draft", String(rivals[2]["name"]) + " Mining")
	desk.call("refresh")
	await _settle(8)
	_shot("your-name")
	world.call("brand_rename", String(rivals[2]["name"]) + " Mining")
	desk.call("set_tab", "names")
	await _settle(8)
	_shot("name-changes")
	desk.call("close")
	world.call("open_franchise", "inbox")
	await _settle(4)
	var fp: Node = world.get("franchise_panel")
	fp.set("inbox_cat", "CORPORATE")
	fp.call("refresh")
	await _settle(8)
	_shot("inbox-corporate")
	quit(0)
