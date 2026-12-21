extends SceneTree

# v0.203/v0.204 proof: every lot business, the training facility included,
# stands on a lot the company owns and grows in place as far as the lot has
# room. Shots at several levels on lots of different sizes, upgrades going
# up, and lot menus with the next level (or the lots it would fit on).
#   xvfb-run -a godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_lot_levels.gd

const LotCatalog = preload("res://scripts/lot_catalog.gd")
const OUT := "res://../visual-proof/"

# [region, lot, business, level, construction progress, open the lot menu]
const SHOTS := [
	["south", "S2", "training", 1, 1.0, true],
	["northwest", "NW3", "training", 3, 1.0, true],
	["southeast", "SE2", "training", 4, 0.45, false],
	["southeast", "SE1", "training", 4, 1.0, false],
	["northeast", "NE2", "training", 5, 1.0, true],
	["east", "E1", "diner", 3, 1.0, true],
	["east", "E2", "freight", 2, 1.0, false],
	["east", "E3", "repair", 3, 1.0, false],
	["north", "N1", "diner", 1, 1.0, true],
	["north", "N3", "office", 3, 0.4, true],
	["northwest", "NW1", "greenhouse", 3, 1.0, false],
	["northeast", "NE2", "ai", 3, 1.0, true],
	["southeast", "SE2", "solar", 5, 1.0, false],
	["southeast", "SE3", "hosting", 5, 1.0, false],
	["southeast", "SE1", "battery", 4, 1.0, false],
	["southwest", "SW1", "solar", 1, 1.0, true],
]

func _initialize() -> void:
	call_deferred("_run")

func _settle(frames: int = 8) -> void:
	for _i in range(frames):
		await process_frame
	await create_timer(0.15).timeout

func _run() -> void:
	set_meta("hashrace_campaign_years", 12)
	set_meta("hashrace_company_idx", 0)
	set_meta("hashrace_tutorial", false)
	set_meta("hashrace_campaign_regression", true)
	change_scene_to_file("res://scenes/world.tscn")
	await _settle(12)
	var world := current_scene
	world.call("franchise_ensure")
	root.remove_child(world)
	var shots: Array = []
	for spec in SHOTS:
		var id := String(spec[1])
		var biz := String(spec[2])
		var level := int(spec[3])
		var progress := float(spec[4])
		var days := float(LotCatalog.level_spec(biz, level)["days"])
		if not LotCatalog.level_fits(LotCatalog.lot(id), biz, level):
			push_error("LOT LEVELS PROOF FAIL: %s Lv%d does not fit %s" % [biz, level, id])
			quit(1)
			return
		world.set("rgn_lots", {id: {"biz": biz, "level": level, "days_left": days * (1.0 - progress), "paid": 100000.0, "built": 0.0}})
		world.call("_fr_sync_facility")
		var want := level if progress >= 1.0 else level - 1
		if int(world.call("rgn_lot_running_level", id)) != want:
			push_error("LOT LEVELS PROOF FAIL: %s Lv%d on %s runs at Lv%d" % [biz, level, id, int(world.call("rgn_lot_running_level", id))])
			quit(1)
			return
		if biz == "training" and int(world.get("franchise")["companies"]["player"]["facility"]) != want:
			push_error("LOT LEVELS PROOF FAIL: training on %s runs at %s" % [id, str(world.get("franchise")["companies"]["player"]["facility"])])
			quit(1)
			return
		set_meta("hashrace_region_id", String(spec[0]))
		set_meta("hashrace_region_world", world)
		var region := (load("res://scenes/region.tscn") as PackedScene).instantiate()
		root.add_child(region)
		current_scene = region
		region.set("gate_cooldown", 9999.0)
		await _settle(6)
		var r: Rect2 = LotCatalog.lot(id)["rect"]
		region.call("set_zoom_index", 2)
		region.set("rep_pos", Vector2(r.get_center().x, r.end.y + 70.0))
		region.set("facing", "down")
		region.set("hover_pinned", true)
		region.set("hover_ref", {})
		(region.get("codex") as Control).visible = false
		await _settle(8)
		var path := ProjectSettings.globalize_path(OUT + "lot-%s-%s-lv%d.png" % [id.to_lower(), biz, level])
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		root.get_texture().get_image().save_png(path)
		shots.append(path)
		if bool(spec[5]):
			for bd in region.get("buildings"):
				if String((bd as Dictionary).get("id", "")) == "lot_%s" % id:
					region.call("_open", bd)
					await _settle(3)
					path = ProjectSettings.globalize_path(OUT + "lot-%s-%s-menu.png" % [id.to_lower(), biz])
					root.get_texture().get_image().save_png(path)
					shots.append(path)
					region.call("_close_panel")
					break
		root.remove_child(region)
		region.queue_free()
		await _settle(2)
	root.add_child(world)
	world.queue_free()
	print("LOT LEVELS PROOF PASS: %d shots" % shots.size())
	quit(0)
