extends SceneTree

# v0.228 proof: the new-campaign screen with typed names, BOLT's welcome and
# talk menu using them, and the negotiation BOLT opens.

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	push_error("V228 PROOF FAIL: " + message)
	quit(1)

func _shot(name: String) -> void:
	for i in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../visual-proof/v228-%s.png" % name))

func _wait_state(world: Node, wanted: String, seconds: float) -> bool:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame
		if String(world.get_meta("hashrace_tutorial_state", "")) == wanted:
			return true
	return false

func _run() -> void:
	var setup := (load("res://scenes/campaign_setup.tscn") as PackedScene).instantiate()
	root.add_child(setup)
	current_scene = setup
	await process_frame
	await _shot("setup-blank")
	(setup.get("company_edit") as LineEdit).text = "Sunrise Hashworks"
	(setup.get("person_edit") as LineEdit).text = "Riley Stone"
	setup.call("_check_names")
	setup.call("_on_character_changed", 0)
	await _shot("setup-names")
	setup.call("start_campaign")
	for i in range(10):
		await process_frame
	var world := current_scene
	if not await _wait_state(world, "talk", 20.0):
		_fail("BOLT never arrived")
		return
	var bot: Node2D = world.get("tutorial_bot")
	bot.set("shown", 999.0)
	bot.call("_refresh_text")
	await _shot("bolt-welcome")
	bot.set("page", 5)
	bot.set("shown", 999.0)
	bot.call("_refresh_text")
	await _shot("bolt-blocks")
	bot.call("finish")
	bot.call("park", world.call("tutorial_park_spot"))
	world.set("rep_pos", bot.position + Vector2(44.0, 6.0))
	bot.call("open_menu")
	await _shot("bolt-menu")
	var p: Dictionary = world.get("player")
	p["machines"] = 0
	p["cash"] = 900000.0
	bot.call("choose", "negotiate")
	for i in range(90):
		await process_frame
	if not bool(world.call("_negotiation_is_active")):
		_fail("BOLT did not open talks")
		return
	await _shot("bolt-negotiation")
	print("V228 PROOF PASS")
	quit(0)
