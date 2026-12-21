extends SceneTree

# Suit secondary colour: the white armour plates and the headphone ear cups
# take a chosen colour (eye whites stay white), it is picked on the setup
# screen, carried into the world, changeable in the wardrobe, and saved.

const CC = preload("res://scripts/character_customization.gd")
const CV = preload("res://scripts/character_variants.gd")

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	push_error("SUIT SECONDARY FAIL: " + message)
	quit(1)

func _reddish(c: Color) -> bool:
	return c.a > 0.5 and c.r > 0.45 and c.r > c.g * 1.8 and c.r > c.b * 1.8

func _run() -> void:
	# Look resolution.
	if Color(CC.look_for({})["armor"]) != Color("f4f6f7"):
		_fail("default armour should stay the white outfit armour")
		return
	var red_idx := -1
	for i in range(CC.SUIT_SECONDARY_COLORS.size()):
		if String(CC.SUIT_SECONDARY_COLORS[i]["id"]) == "red":
			red_idx = i
	if red_idx < 1 or CC.SUIT_SECONDARY_COLORS.size() < 8:
		_fail("expected a palette of secondary colours with red in it")
		return
	if Color(CC.look_for({"suit_secondary_idx": red_idx})["armor"]) != Color(CC.SUIT_SECONDARY_COLORS[red_idx]["color"]):
		_fail("chosen secondary colour should drive the armour")
		return
	if Color(CC.look_for({"outfit_idx": 2, "suit_secondary_idx": 0})["armor"]) != CC.outfit_armor(2):
		_fail("secondary 0 should keep the outfit's own armour colour")
		return
	if CC.look_key({}) == CC.look_key({"suit_secondary_idx": red_idx}):
		_fail("look key must change with the secondary colour")
		return

	# Sprite: ear cups recolour, eye whites do not. Down-facing frame 0.
	var red := CV.build_compact_image(CC.look_for({"suit_secondary_idx": red_idx}))
	if red == null:
		_fail("compact sprite did not build")
		return
	var ear := 0
	for y in range(86, 109):
		for x in range(34, 44):
			if _reddish(red.get_pixel(x, y)):
				ear += 1
	var eye := 0
	for y in range(93, 108):
		for x in range(57, 64):
			if _reddish(red.get_pixel(x, y)):
				eye += 1
	if ear < 40:
		_fail("ear cup should turn red (only %d red pixels)" % ear)
		return
	if eye > 2:
		_fail("eye white should stay white (%d red pixels)" % eye)
		return
	var chest := 0
	for y in range(130, 200):
		for x in range(40, 120):
			if _reddish(red.get_pixel(x, y)):
				chest += 1
	if chest < 200:
		_fail("white chest armour should turn red (%d red pixels)" % chest)
		return

	# Setup screen: option exists and drives the preview.
	change_scene_to_file("res://scenes/campaign_setup.tscn")
	for i in range(8):
		await process_frame
	var setup := current_scene
	var option: OptionButton = setup.get("suit_secondary_option")
	if option == null or option.item_count != CC.SUIT_SECONDARY_COLORS.size():
		_fail("setup screen is missing the SUIT 2ND COLOR option")
		return
	option.select(red_idx)
	option.item_selected.emit(red_idx)
	await process_frame
	if int(setup.call("debug_character_preview_suit_secondary")) != red_idx:
		_fail("setup preview did not pick up the secondary colour")
		return

	# World: meta carries in, wardrobe changes it, the sprite rebuilds.
	for key in ["hashrace_campaign_years", "hashrace_company_idx"]:
		set_meta(key, 12 if key == "hashrace_campaign_years" else 0)
	set_meta("hashrace_run_goal", "survive")
	set_meta("hashrace_run_market", "bull")
	set_meta("hashrace_run_power", "market")
	set_meta("hashrace_run_region", "center")
	set_meta("hashrace_tutorial", false)
	set_meta("hashrace_character_suit_secondary", red_idx)
	change_scene_to_file("res://scenes/world.tscn")
	for i in range(10):
		await process_frame
	var world := current_scene
	if int(world.call("debug_character_suit_secondary")) != red_idx:
		_fail("world did not read the chosen secondary colour")
		return
	var key_before := String(world.get("v165_player_look_key"))
	world.call("set_suit_secondary", 3)
	for i in range(4):
		await process_frame
	if int(get_meta("hashrace_character_suit_secondary", -1)) != 3:
		_fail("wardrobe change should update the saved character meta")
		return
	var key_after := String(world.get("v165_player_look_key"))
	if key_after == key_before or key_after == "":
		_fail("player sprite did not rebuild after the wardrobe change")
		return
	var button: Button = world.get("suit_secondary_button")
	if button == null or not button.text.begins_with("SUIT 2ND"):
		_fail("wardrobe is missing the SUIT 2ND button")
		return
	print("SUIT SECONDARY PASS ear=%d eye=%d chest=%d" % [ear, eye, chest])
	quit(0)
