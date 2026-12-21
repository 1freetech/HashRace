extends SceneTree

# v0.219 proof: compare, the site plan, the used market, delivery and
# finance, per-site quotes, price trends and next-step advice.
#   xvfb-run -a godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_v219.gd

const OUT := "res://../visual-proof/"
const CatalogArt = preload("res://scripts/catalog_art.gd")

var shots: Array = []

class Gallery extends Control:
	const Art = preload("res://scripts/catalog_art.gd")
	var entries: Array = []
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("10141a"))
		var font := ThemeDB.fallback_font
		var cols := 8
		var cell := Vector2(size.x / cols, 140.0)
		for i in range(entries.size()):
			var e: Dictionary = entries[i]
			var r := Rect2(Vector2(float(i % cols) * cell.x, float(i / cols) * cell.y), cell)
			draw_rect(r.grow(-3.0), Color("1a2026"))
			Art.draw_item(self, Rect2(r.position + Vector2(6.0, 6.0), Vector2(cell.x - 12.0, 106.0)), e, 0.7)
			draw_string(font, r.position + Vector2(8.0, 128.0), String(e["name"]), HORIZONTAL_ALIGNMENT_LEFT, cell.x - 14.0, 12, Color("cfd6dc"))

func _initialize() -> void:
	call_deferred("_run")

func _settle(frames: int = 8) -> void:
	for _i in range(frames):
		await process_frame
	await create_timer(0.15).timeout

func _shot(name: String) -> void:
	var path := ProjectSettings.globalize_path(OUT + "v219-%s.png" % name)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	root.get_texture().get_image().save_png(path)
	shots.append(path)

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
	player["cash"] = 30000000.0
	# A few months of market so prices have a trend.
	for d in range(36):
		world.call("settle_days", 5.0)
		player["shop_price_hist_day"] = -1000.0
		world.call("shop_entries")
	world.call("shop_buy", "item:gas_turbine", "item_finance", 1)
	world.call("shop_buy", "item:switchgear", "item_expedite", 1)

	world.call("open_shop_catalog", "MINERS")
	await _settle(6)
	var shop: CanvasLayer = world.get("shop_catalog")
	for e in shop.get("shown"):
		if bool(e.get("recommend", false)):
			shop.call("select", String(e["key"]))
	await _settle(10)
	_shot("miners-trend")
	var keys: Array = []
	for e in shop.get("shown"):
		if String(e["lock"]) == "" and keys.size() < 3 and String(e["art"]) == "asic_air":
			keys.append(String(e["key"]))
	keys = [keys[0], keys[-1]]
	for e in shop.get("shown"):
		if String(e["art"]) == "asic_immersion":
			keys.append(String(e["key"]))
			break
	for k in keys:
		shop.call("toggle_pin", k)
	shop.call("open_compare")
	await _settle(10)
	_shot("compare")
	shop.call("close_overlays")
	shop.call("cycle_quote")
	await _settle(4)
	_shot("quote-site")
	shop.call("set_category", "ENERGY")
	shop.call("select", "item:hydro_turbine")
	await _settle(8)
	_shot("delivery-finance")
	shop.call("set_category", "USED")
	await _settle(8)
	_shot("used")
	shop.call("set_category", "COOLING")
	shop.call("select", "item:dry_cooler")
	await _settle(4)
	shop.call("open_plan", "item:dry_cooler")
	await _settle(12)
	_shot("site-plan")
	for p in shots:
		print("V219 PROOF SHOT ", p)
	print("V219 PROOF PASS")
	quit(0)
