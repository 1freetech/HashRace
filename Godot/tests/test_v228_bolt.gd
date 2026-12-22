extends SceneTree

# v0.228 Talk to BOLT (advice, negotiate for me, sales calls, tutorial) and
# screened supplier calls: a supplier only rings when the deal fits.

var failed := false

func _fail(message: String) -> void:
	failed = true
	push_error("V228 FAIL: " + message)
	quit(1)

func _key(code: Key) -> void:
	var down := InputEventKey.new()
	down.keycode = code
	down.pressed = true
	Input.parse_input_event(down)
	var up := InputEventKey.new()
	up.keycode = code
	up.pressed = false
	Input.parse_input_event(up)

func _initialize() -> void:
	call_deferred("_run")

## Typed names win, blank boxes use the preset, rivals' names are refused.
func _setup_names() -> bool:
	var setup := (load("res://scenes/campaign_setup.tscn") as PackedScene).instantiate()
	root.add_child(setup)
	await process_frame
	var ce: LineEdit = setup.get("company_edit")
	var pe: LineEdit = setup.get("person_edit")
	if String(setup.call("chosen_company")) != "Vantablock" or String(setup.call("chosen_person")) == "":
		_fail("blank names should fall back to the presets")
		return false
	ce.text = "Neon  Halo"
	if String(setup.call("_check_names")) == "":
		_fail("a rival's name should be refused")
		return false
	ce.text = " Café [Hash]  Works "
	pe.text = "José"
	if String(setup.call("_check_names")) != "" or String(setup.call("chosen_company")) != "Café Hash Works" or String(setup.call("chosen_person")) != "José":
		_fail("typed names: %s / %s" % [setup.call("chosen_company"), setup.call("chosen_person")])
		return false
	set_meta("hashrace_company_name", String(setup.call("chosen_company")))
	set_meta("hashrace_player_name", String(setup.call("chosen_person")))
	setup.queue_free()
	await process_frame
	return true

func _run() -> void:
	set_meta("hashrace_campaign_years", 12)
	set_meta("hashrace_company_idx", 0)
	set_meta("hashrace_run_goal", "survive")
	set_meta("hashrace_run_market", "bull")
	set_meta("hashrace_run_power", "market")
	set_meta("hashrace_run_region", "center")
	if not await _setup_names():
		return
	var world := (load("res://scenes/world.tscn") as PackedScene).instantiate() as Node2D
	root.add_child(world)
	current_scene = world
	for i in range(240):
		await process_frame
		if bool(world.get("run_ready")) and world.get("tutorial_bot") != null:
			break
	await process_frame
	var p: Dictionary = world.get("player")
	var bot: Node2D = world.get("tutorial_bot")
	if bot == null:
		_fail("no BOLT")
		return
	if String(p["name"]) != "Café Hash Works" or String(p.get("person_name", "")) != "José":
		_fail("the campaign should use the typed names (%s, %s)" % [p["name"], p.get("person_name", "")])
		return
	if not String(world.call("bolt_welcome")).contains("Hi José") or not String(world.call("bolt_greeting")).contains("Café Hash Works"):
		_fail("BOLT should use both names")
		return
	var pages := " ".join(PackedStringArray(bot.get("PAGES")))
	if not pages.contains("every 10 minutes") or not pages.contains("every 10 seconds"):
		_fail("BOLT should explain the scaled block time")
		return
	# Sales call settings: screened by default, cycle all -> off -> screened.
	if String(world.call("bolt_calls_mode")) != "screened":
		_fail("calls should start screened")
		return
	world.call("bolt_cycle_calls")
	if String(world.call("bolt_calls_mode")) != "all":
		_fail("cycle should go to all")
		return
	world.call("bolt_cycle_calls")
	if String(world.call("bolt_calls_mode")) != "off" or float(world.get("computer_offer_next_seconds")) < 1.0e8:
		world.call("_schedule_next_computer_offer", false)
		if float(world.get("computer_offer_next_seconds")) < 1.0e8:
			_fail("held calls should never ring")
			return
	if world.call("_launch_computer_company_offer") != null:
		_fail("held calls should not launch an offer")
		return
	world.call("bolt_cycle_calls")
	# Screened: no rack room or no cash -> no call.
	var cash0 := float(p["cash"])
	p["cash"] = 1000.0
	if world.call("_launch_computer_company_offer") != null:
		_fail("a supplier called although you can't pay")
		return
	p["cash"] = 5.0e6
	var room := int(world.call("rgn_miner_room"))
	var fit := int(world.call("_v228_fitting_supplier", true))
	if room >= 8 and fit < 0:
		_fail("with room %d and cash a supplier should fit" % room)
		return
	if fit >= 0:
		var sc: Node = world.call("_launch_computer_company_offer")
		if sc == null:
			_fail("a fitting supplier should call")
			return
		sc.queue_free()
		await process_frame
		await process_frame
		if world.call("_launch_computer_company_offer") != null:
			_fail("a second call right away should be screened out")
			return
		world.set("elapsed_campaign_days", float(world.get("elapsed_campaign_days")) + 21.0)
		var other := int(world.call("_v228_fitting_supplier", true))
		if other == fit:
			_fail("the same supplier should wait 45 days")
			return
	# Nobody gets cut off: no call while a character is talking, and the
	# call rings back about 20 seconds after.
	world.set("elapsed_campaign_days", float(world.get("elapsed_campaign_days")) + 200.0)
	var dp: Control = world.get("dialog_panel")
	if dp != null:
		dp.visible = true
		world.call("bolt_cycle_calls")  # all: would always ring
		if world.call("_launch_computer_company_offer") != null:
			_fail("a sales call cut into a conversation")
			return
		world.call("_schedule_next_computer_offer", false)
		if float(world.get("computer_offer_next_seconds")) > 21.0:
			_fail("a held call should ring back soon after the talk")
			return
		dp.visible = false
		world.call("bolt_cycle_calls")
		world.call("bolt_cycle_calls")
	# Advice reads the company.
	var adv: Array = world.call("bolt_advice")
	if adv.is_empty() or not String(adv[0]).contains("month"):
		_fail("advice should open with the monthly result: %s" % str(adv))
		return
	# Menu from the parked robot.
	world.set("rep_pos", bot.position + Vector2(40.0, 0.0))
	_key(KEY_E)
	await process_frame
	if String(world.get_meta("hashrace_tutorial_state", "")) != "menu":
		_fail("E next to BOLT should open the menu")
		return
	if not bool(world.call("tutorial_talking")):
		_fail("the menu should hold the clock")
		return
	_key(KEY_3)
	await process_frame
	if String(world.call("bolt_calls_mode")) != "all":
		_fail("3 should cycle the call setting")
		return
	world.call("bolt_cycle_calls")
	world.call("bolt_cycle_calls")
	_key(KEY_1)
	for i in range(240):
		await process_frame
		if String(world.get_meta("hashrace_tutorial_state", "")) == "talk":
			break
	if String(bot.get("script_id")) != "advice":
		_fail("1 should have BOLT give advice")
		return
	_key(KEY_ESCAPE)
	for i in range(600):
		await process_frame
		if String(world.get_meta("hashrace_tutorial_state", "")) == "parked":
			break
	world.set("rep_pos", bot.position + Vector2(40.0, 0.0))
	_key(KEY_E)
	await process_frame
	# Empty racks and plenty of cash: a supplier fits, so 2 must open talks.
	p["machines"] = 0
	p["cash"] = 5.0e6
	if int(world.call("_v228_fitting_supplier", false)) < 0:
		_fail("empty racks and cash should fit a supplier (room %d)" % int(world.call("rgn_miner_room")))
		return
	_key(KEY_2)
	for i in range(30):
		await process_frame
	var nm: Node = world.get("negotiation_manager")
	var active: Variant = nm.get("active_scene") if nm != null else null
	if not (active is Node and is_instance_valid(active)):
		_fail("2 should open the negotiation")
		return
	var base_lev := int((world.call("_player_offer_profile") as Dictionary)["leverage"])
	if int((active as Node).get("player_leverage")) != mini(100, base_lev + 10):
		_fail("BOLT's homework should add 10 leverage (%d vs %d)" % [int((active as Node).get("player_leverage")), base_lev])
		return
	if String(((active as Node).get("player_name_label") as Label).text) != "José":
		_fail("the negotiation should show your name")
		return
	(active as Node).queue_free()
	p["cash"] = cash0
	print("V228 PASS: BOLT menu (advice, negotiate with +10 leverage, calls, tutorial); typed names; calls screened by room, cash and 20/45-day gaps, never mid-conversation")
	quit(0)
