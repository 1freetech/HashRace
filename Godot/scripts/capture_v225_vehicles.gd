extends SceneTree

# v0.225 proof: the new vehicles (luxury grand tourer, hypercar, cargo van,
# heavy-duty crew truck, box truck) drawn side, front and back on one sheet.
#   xvfb-run -a godot --path Godot --rendering-method gl_compatibility --script res://scripts/capture_v225_vehicles.gd

const Art = preload("res://scripts/vehicle_art.gd")
const Vehicles = preload("res://systems/vehicles.gd")
const OUT := "res://../visual-proof/"

class Sheet extends Node2D:
	var kinds: Array = []
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, Vector2(1920, 1080)), Color("3c4a3f"), true)
		for i in range(kinds.size()):
			var k := String(kinds[i])
			var y := 120.0 + float(i) * 180.0
			draw_rect(Rect2(Vector2(0, y - 6), Vector2(1920, 30)), Color("4a4e52"), true)
			var col := Color(Vehicles.info(k)["color"])
			var x := 160.0
			for f in ["right", "left", "down", "up"]:
				Art.draw_ride(self, Vector2(x, y), k, f, col, 0.3, false, null, {"skin": Color("c58c62"), "hair": Color("2b1d14"), "suit": Color("ff7a1a"), "lens": Color("52e7ff")})
				x += 430.0 if f in ["right", "left"] else 300.0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var sheet := Sheet.new()
	sheet.kinds = ["grand", "hyper", "van", "heavy", "boxtruck"]
	root.add_child(sheet)
	for _i in range(6):
		await process_frame
	var path := ProjectSettings.globalize_path(OUT + "v225-vehicles.png")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	root.get_texture().get_image().save_png(path)
	print("V225 VEHICLES PROOF PASS: ", path)
	quit(0)
