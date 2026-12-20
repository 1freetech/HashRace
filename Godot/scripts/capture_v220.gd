extends SceneTree

# v0.220 proof: build mode with buildings picked up and dragged.
#   xvfb-run -a godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_v220.gd

const OUT := "res://../visual-proof/"

func _initialize() -> void:
	call_deferred("_run")

func _settle(frames: int = 8) -> void:
	for _i in range(frames):
		await process_frame
	await create_timer(0.15).timeout

func _shot(name: String) -> void:
	var path := ProjectSettings.globalize_path(OUT + "v220-%s.png" % name)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	root.get_texture().get_image().save_png(path)
	print("shot ", path)

func _spot(world: Node, id: String) -> Vector2:
	var lot: Rect2 = world.call("build_lot")
	var here: Vector2 = world.call("build_pad", id)
	var rep: Vector2 = world.get("rep_pos")
	var best := here + Vector2(96, 0)
	var best_d := INF
	for y in range(int(lot.position.y), int(lot.end.y), 48):
		for x in range(int(lot.position.x), int(lot.end.x), 48):
			var base: Vector2 = world.call("build_snap", Vector2(x, y))
			var d := base.distance_to(here)
			if d < 200.0 or d > best_d:
				continue
			if bool((world.call("build_can_place", id, base, true) as Dictionary).get("ok", false)):
				best = base
				best_d = d
	return best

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
	player["cash"] = 90000000.0
	var inv = world.get("infrastructure_inventory")
	for id in ["dry_cooler", "electrical_substation", "lpg_generator", "backup_gen", "fuel_tank"]:
		inv.purchase_and_deploy(id, player, 1)
	inv.purchase("hydro_loop", player, 1)
	# Stand the rep in the middle of the campus so the view takes it in.
	world.set("rep_pos", world.call("build_pad", "dry_cooler") + Vector2(-60, 150))
	await _settle(10)
	world.call("build_enter")
	var cooler_rect: Rect2 = world.call("build_rect", "dry_cooler", world.call("build_pad", "dry_cooler"))
	world.call("build_hold_at", cooler_rect.get_center())
	await _settle(10)
	_shot("hover")
	var id := "lpg_generator"
	var from: Vector2 = world.call("build_pad", id)
	var rect: Rect2 = world.call("build_rect", id, from)
	world.call("build_pick", id)
	await _settle(6)
	var good := _spot(world, id)
	world.set("build_pan", (good + from) * 0.5 - Vector2(world.get("rep_pos")))
	world.call("build_hold_at", good + rect.get_center() - from)
	world.call("build_rotate")
	await _settle(10)
	_shot("drag-ok")
	var bad: Vector2 = from + Vector2(96, 0)
	world.call("build_hold_at", bad + rect.get_center() - from)
	await _settle(10)
	_shot("drag-blocked")
	world.call("build_hold_at", good + rect.get_center() - from)
	(world.get("build_layer") as CanvasLayer).call("set_status", String(world.call("build_drop")))
	await _settle(10)
	_shot("dropped")
	world.call("build_exit")
	world.call("_toggle_drawer")
	await _settle(8)
	_shot("menu")
	quit(0)
