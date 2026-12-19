extends SceneTree

# v0.214 proof: MENU > UNITS, and the vehicle dealer and HUD in metric and
# in imperial.
#   xvfb-run -a godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_units.gd

const OUT := "res://../visual-proof/"
const Units = preload("res://systems/units.gd")

var shots: Array = []

func _initialize() -> void:
	call_deferred("_run")

func _settle(frames: int = 8) -> void:
	for _i in range(frames):
		await process_frame
	await create_timer(0.15).timeout

func _shot(name: String) -> void:
	var path := ProjectSettings.globalize_path(OUT + "units-%s.png" % name)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	root.get_texture().get_image().save_png(path)
	shots.append(path)

func _run() -> void:
	set_meta("hashrace_campaign_years", 12)
	set_meta("hashrace_company_idx", 0)
	set_meta("hashrace_tutorial", false)
	set_meta("hashrace_campaign_regression", true)
	change_scene_to_file("res://scenes/world.tscn")
	await _settle(12)
	var world := current_scene
	var player: Dictionary = world.get("player")
	player["cash"] = 400000.0
	world.call("vehicle_buy", "suv")
	player["vehicle_km"] = 412.0

	world.call("units_set_imperial", false, false)
	world.call("_toggle_drawer")
	await _settle(6)
	_shot("menu-metric")
	world.call("units_set_imperial", true, false)
	await _settle(6)
	_shot("menu-imperial")
	world.call("_toggle_drawer")

	for mode in [false, true]:
		world.call("units_set_imperial", mode, false)
		world.call("open_vehicle_shop")
		await _settle(5)
		_shot("dealer-%s" % ("imperial" if mode else "metric"))
		(world.get("vehicle_shop") as CanvasLayer).visible = false

	Units.set_imperial(false, false)
	for p in shots:
		print("UNITS PROOF SHOT ", p)
	print("UNITS PROOF PASS")
	quit(0)
