extends SceneTree

# v0.224 proof: the BRAND & LOGO tab (48 logos, 16 palettes, reputation),
# logos on HASHWIRE, the leaderboard and the HQ sign.
#   xvfb-run -a godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_v224.gd

const OUT := "res://../visual-proof/"

func _initialize() -> void:
	call_deferred("_run")

func _settle(frames: int = 8) -> void:
	for _i in range(frames):
		await process_frame
	await create_timer(0.15).timeout

func _shot(name: String) -> void:
	var path := ProjectSettings.globalize_path(OUT + "v224-%s.png" % name)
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
	player["cash"] = 20000000.0
	world.call("debug_v193_run_market_months", 2)
	(world.call("brand_state") as Dictionary)["rep"] = 46.0
	world.call("open_news_desk", "brand", "")
	await _settle(10)
	_shot("logos")
	var sc: ScrollContainer = (world.get("news_desk") as CanvasLayer).get("scroll")
	sc.scroll_vertical = 400
	await _settle(6)
	_shot("logos-more")
	sc.scroll_vertical = 0
	var desk: CanvasLayer = world.get("news_desk")
	desk.call("_pick_logo", 41)
	desk.call("_pick_pal", 1)
	await _settle(6)
	_shot("preview")
	desk.call("_do_logo")
	desk.call("_pick_pal", 9)
	desk.call("_do_logo")
	desk.call("set_tab", "news")
	await _settle(8)
	_shot("wire")
	desk.call("close")
	world.call("open_leaderboard")
	await _settle(10)
	_shot("leaderboard")
	var lb: CanvasLayer = world.get("leaderboard")
	lb.call("close")
	await _settle(10)
	_shot("hq-sign")
	quit(0)
