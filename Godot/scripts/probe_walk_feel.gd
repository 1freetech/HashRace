extends SceneTree
# Live walk probe: hold a direction key and log, per rendered frame, the
# player's on-screen foot position (relative to the camera centre), the walk
# pose and world position. Saves frames 0-119 into the PROBE_SAVE folder when it is set.
const Sheet = preload("res://scripts/default_player_sprite_sheet.gd")
var SAVE_DIR := OS.get_environment("PROBE_SAVE")
var SAVE := SAVE_DIR != ""
func _initialize() -> void:
	call_deferred("_run")
func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)
func _run() -> void:
	var scene: Node = (load("res://scenes/world.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	for _i in range(30):
		await process_frame
	var camera: Camera2D = scene.get("camera")
	var dir := OS.get_environment("PROBE_DIR")
	var code := KEY_RIGHT if dir == "" or dir == "right" else (KEY_LEFT if dir == "left" else (KEY_DOWN if dir == "down" else KEY_UP))
	_key(code, true)
	for f in range(120):
		await process_frame
		var rp: Vector2 = scene.get("rep_pos")
		var cc := camera.get_screen_center_position()
		var moving := not String(scene.get("rep_animation_state")).ends_with("_idle")
		var pose := Sheet.walk_frame(moving, float(scene.get("rep_step_phase")))
		var r: Rect2 = scene.get_meta("hashrace_player_draw_rect", Rect2())
		print("PROBE %d pos=%.2f,%.2f cam=%.2f,%.2f draw=%.2f,%.2f pose=%d" % [f, rp.x, rp.y, cc.x, cc.y, (r.position.x - cc.x) * camera.zoom.x, (r.position.y - cc.y) * camera.zoom.y, pose])
		if SAVE:
			root.get_texture().get_image().save_png(SAVE_DIR.path_join("f%03d.png" % f))
	_key(code, false)
	quit(0)
