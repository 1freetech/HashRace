extends SceneTree

# v0.206 Review shots of the vehicle and building art (art_gallery.gd):
# visual-proof/art-vehicles.png, art-riders.png, art-buildings.png and
# (v0.208) art-buildings2.png.
#   xvfb-run -a godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_art_gallery.gd

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	# The player's display atlas for the riders.
	set_meta("hashrace_campaign_years", 12)
	set_meta("hashrace_tutorial", false)
	set_meta("hashrace_campaign_regression", true)
	change_scene_to_file("res://scenes/world.tscn")
	for _i in range(12):
		await process_frame
	var world := current_scene
	root.remove_child(world)
	set_meta("hashrace_region_id", "north")
	set_meta("hashrace_region_world", world)
	var region := (load("res://scenes/region.tscn") as PackedScene).instantiate()
	root.add_child(region)
	for _i in range(4):
		await process_frame
	var figure: Texture2D = region.get("player_texture")
	root.remove_child(region)
	region.queue_free()
	var board := Node2D.new()
	board.set_script(load("res://scripts/art_gallery.gd"))
	board.set("figure", figure)
	root.add_child(board)
	var cam := Camera2D.new()
	cam.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	board.add_child(cam)
	cam.make_current()
	for page in ["vehicles", "riders", "cars", "buildings", "buildings2"]:
		board.set("page", page)
		cam.zoom = Vector2.ONE * (2.0 if page == "riders" else (0.8 if page == "buildings2" else 1.0))
		board.set("t", 0.4)
		board.queue_redraw()
		for _i in range(4):
			await process_frame
		await create_timer(0.1).timeout
		var path := ProjectSettings.globalize_path("res://../visual-proof/art-%s.png" % page)
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		root.get_texture().get_image().save_png(path)
	root.add_child(world)
	world.queue_free()
	board.queue_free()
	print("ART GALLERY PASS")
	quit(0)
