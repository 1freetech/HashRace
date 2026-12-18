extends SceneTree

# v0.203 proof: the training facility stands on a lot the company owns and
# grows in place. Shots of it at several levels on lots of different sizes,
# one mid-upgrade, and the lot menu with the next level (or the lots it
# would fit on).
#   xvfb-run -a godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_training_lot.gd

const LotCatalog = preload("res://scripts/lot_catalog.gd")
const OUT := "res://../visual-proof/"

# [region, lot, level, construction progress, open the lot menu]
const SHOTS := [
	["south", "S2", 1, 1.0, true],
	["northwest", "NW3", 3, 1.0, true],
	["southeast", "SE2", 4, 0.45, false],
	["northeast", "NE2", 5, 1.0, true],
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
		var level := int(spec[2])
		var progress := float(spec[3])
		var days := float(LotCatalog.training_spec(level)["days"])
		if not LotCatalog.training_fits(LotCatalog.lot(id), level):
			push_error("TRAINING LOT PROOF FAIL: Lv%d does not fit %s" % [level, id])
			quit(1)
			return
		world.set("rgn_lots", {id: {"biz": "training", "level": level, "days_left": days * (1.0 - progress), "paid": 100000.0, "built": 0.0}})
		world.call("_fr_sync_facility")
		var want := level if progress >= 1.0 else level - 1
		if int(world.get("franchise")["companies"]["player"]["facility"]) != want:
			push_error("TRAINING LOT PROOF FAIL: %s Lv%d runs at %s" % [id, level, str(world.get("franchise")["companies"]["player"]["facility"])])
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
		var path := ProjectSettings.globalize_path(OUT + "training-lot-%s-lv%d.png" % [id.to_lower(), level])
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		root.get_texture().get_image().save_png(path)
		shots.append(path)
		if bool(spec[4]):
			for bd in region.get("buildings"):
				if String((bd as Dictionary).get("id", "")) == "lot_%s" % id:
					region.call("_open", bd)
					await _settle(3)
					path = ProjectSettings.globalize_path(OUT + "training-lot-%s-menu.png" % id.to_lower())
					root.get_texture().get_image().save_png(path)
					shots.append(path)
					region.call("_close_panel")
					break
		root.remove_child(region)
		region.queue_free()
		await _settle(2)
	root.add_child(world)
	world.queue_free()
	print("TRAINING LOT PROOF PASS: %d shots" % shots.size())
	quit(0)
