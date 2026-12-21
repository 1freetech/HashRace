extends SceneTree

# v0.218 proof: the picture shop catalog in HQ City (all items, miners,
# energy, cooling, vehicles), a gallery of every picture, the MENU button,
# and the catalog over a region map.
#   xvfb-run -a godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_v218.gd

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
	var path := ProjectSettings.globalize_path(OUT + "v218-%s.png" % name)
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
	player["cash"] = 25000000.0
	world.call("vehicle_buy", "suv")
	world.call("shop_buy", "item:thermal_camera", "item_deploy_buy", 1)

	world.call("_toggle_drawer")
	await _settle(6)
	_shot("menu")
	world.call("_toggle_drawer")

	world.call("open_shop_catalog", "ALL")
	await _settle(6)
	_shot("all")
	var shop: CanvasLayer = world.get("shop_catalog")
	shop.call("set_category", "MINERS")
	for e in shop.get("shown"):
		if String(e["art"]) == "asic_hydro":
			shop.call("select", String(e["key"]))
			break
	await _settle(10)
	_shot("miners-hydro")
	for e in shop.get("shown"):
		if String(e["art"]) == "asic_air":
			shop.call("select", String(e["key"]))
	await _settle(10)
	_shot("miners-air")
	shop.call("set_category", "ENERGY")
	shop.call("select", "item:wind_farm")
	await _settle(10)
	_shot("energy")
	shop.call("set_category", "COOLING")
	shop.call("select", "item:immersion_tank")
	await _settle(10)
	_shot("cooling")
	shop.call("set_category", "VEHICLES")
	shop.call("select", "vehicle:sports")
	await _settle(10)
	_shot("vehicles")
	shop.call("set_category", "MAINTENANCE")
	shop.call("select", "item:repair_lab")
	await _settle(10)
	shop.call("act", "item:repair_lab", "item_deploy_buy", 1)
	await _settle(6)
	_shot("maintenance-bought")
	shop.call("close_catalog")

	# Every picture at once.
	var layer := CanvasLayer.new()
	layer.layer = 90
	var gallery := Gallery.new()
	gallery.size = Vector2(1440.0, 900.0)
	var all: Array = []
	for e in world.call("shop_entries"):
		if String(e["kind"]) != "vehicle":
			all.append(e)
	var page1: Array = []
	var page2: Array = []
	for i in range(all.size()):
		(page1 if i < 48 else page2).append(all[i])
	gallery.entries = page1
	layer.add_child(gallery)
	root.add_child(layer)
	await _settle(4)
	_shot("gallery-1")
	gallery.entries = page2
	gallery.queue_redraw()
	await _settle(4)
	_shot("gallery-2")
	layer.queue_free()

	world.call("rgn_travel_to", "east")
	await _settle(40)
	var region := current_scene
	region.call("open_shop_catalog", "POWER")
	await _settle(10)
	_shot("region")
	for p in shots:
		print("V218 PROOF SHOT ", p)
	print("V218 PROOF PASS")
	quit(0)
