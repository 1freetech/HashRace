extends SceneTree

# v0.227 From chip to machine to brand: build a machine around a shipped
# chip (parts, name, engineering), rename it, launch a miner brand, and
# sell against the established makers (value-based market share, capacity,
# backlog and cancellations, warranty claims, trust, rival buyers).

const Maker = preload("res://systems/miner_maker.gd")

var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	if failed:
		return
	failed = true
	push_error("V227 FAIL: " + message)
	quit(1)

func _run() -> void:
	# --- rules ---
	var offers := Maker.shares([{"maker": "A", "value": 1.0, "trust": 1.0}, {"maker": "B", "value": 1.2, "trust": 1.0}])
	if float(offers[1]["share"]) <= float(offers[0]["share"]) or absf(float(offers[0]["share"]) + float(offers[1]["share"]) - 1.0) > 0.0001:
		_fail("better value should win share, and shares should sum to 1")
		return
	offers = Maker.shares([{"maker": "A", "value": 1.0, "trust": 1.0, "lead": 1.0}, {"maker": "B", "value": 1.0, "trust": 1.0, "lead": 3.0}])
	if float(offers[1]["share"]) >= float(offers[0]["share"]):
		_fail("a long wait should lose share")
		return
	var die := {"th": 230.0, "kw": 2.5}
	var base := Maker.machine_spec(die, {"boards": "standard", "tune": "stock", "psu": "standard", "thermal": "standard", "firmware": "stock"})
	var eco := Maker.machine_spec(die, {"boards": "standard", "tune": "eco", "psu": "titanium", "thermal": "standard", "firmware": "autotune"})
	var dense := Maker.machine_spec(die, {"boards": "dense", "tune": "turbo", "psu": "standard", "thermal": "standard", "firmware": "stock"})
	if float(eco["jth"]) >= float(base["jth"]) or float(dense["th"]) <= float(base["th"]) or float(dense["jth"]) <= float(base["jth"]):
		_fail("machine parts should trade hashrate for efficiency: %s %s %s" % [str(base), str(eco), str(dense)])
		return
	if float(eco["nre"]) <= float(base["nre"]) or float(eco["appeal"]) <= 1.0:
		_fail("autotune firmware should cost engineering and win buyers")
		return
	if Maker.valid_name("X") or not Maker.valid_name("Thunder 1"):
		_fail("machine names: 2 to 24 characters")
		return

	# --- the world ---
	set_meta("hashrace_campaign_years", 12)
	set_meta("hashrace_company_idx", 0)
	set_meta("hashrace_run_goal", "survive")
	set_meta("hashrace_run_market", "bull")
	set_meta("hashrace_run_power", "market")
	set_meta("hashrace_run_region", "center")
	set_meta("hashrace_tutorial", false)
	set_meta("hashrace_campaign_regression", true)
	var world := (load("res://scenes/world.tscn") as PackedScene).instantiate()
	root.add_child(world)
	current_scene = world
	for i in range(10):
		await process_frame
	var player: Dictionary = world.get("player")
	world.set("maker_events_off", true)
	player["cash"] = 2.0e8
	world.call("chip_found")
	if not String(world.call("chip_start", "3nm", "efficiency", "standard", "thorough", "air", "X")).contains("name"):
		_fail("a one-letter chip name should be refused")
		return
	world.call("chip_start", "3nm", "efficiency", "standard", "thorough", "air", "Falcon")
	var p: Dictionary = world.call("chip_project")
	if String(p.get("name", "")) != "Falcon":
		_fail("the chip should take the name you give it")
		return
	world.call("chip_rename_project", "Falcon X1")
	if String(p["name"]) != "Falcon X1":
		_fail("renaming before tape-out should be free and work")
		return
	world.call("_chip_advance", float(p["design_days"]) + 1.0)
	world.call("chip_tapeout")
	world.set("chip_roll_override", 0.0)
	world.call("_chip_advance", 91.0)
	var chips: Array = world.call("chip_models")
	var dies: Array = world.call("machine_dies")
	if chips.size() != 1 or dies.size() != 1:
		_fail("a shipped chip should give a die and a reference machine")
		return
	var die_id := String((dies[0] as Dictionary)["id"])
	if String((dies[0] as Dictionary)["name"]) != "Falcon X1" or String((chips[0] as Dictionary)["name"]) != "Falcon X1":
		_fail("the shipped chip and its reference machine should carry your name: %s / %s" % [str(dies[0]["name"]), str(chips[0]["name"])])
		return
	var cash_r := float(player["cash"])
	world.call("chip_rename", die_id, "Falcon X1b")
	if String((world.call("machine_die", die_id) as Dictionary)["name"]) != "Falcon X1b" or absf(cash_r - float(player["cash"]) - 100000.0) > 1.0:
		_fail("renaming a shipped chip should work and cost $100K")
		return

	# Build a machine around the chip.
	var choice := {"boards": "standard", "tune": "eco", "psu": "titanium", "thermal": "premium", "firmware": "autotune"}
	var mpv: Dictionary = world.call("machine_preview", die_id, choice)
	var ref: Dictionary = chips[0]
	if float(mpv["jth"]) >= float(ref["jth"]) or float(mpv["cost"]) <= 0.0 or float(mpv["market"]) <= float(mpv["cost"]):
		_fail("the eco machine should beat the reference on J/TH and sell above cost: %s" % str(mpv))
		return
	if not String(world.call("machine_start", die_id, choice, "X")).contains("name"):
		_fail("a one-letter name should be refused")
		return
	if not String(world.call("machine_start", die_id, choice, String(ref["name"]))).contains("already"):
		_fail("a duplicate name should be refused")
		return
	var cash0 := float(player["cash"])
	var msg := String(world.call("machine_start", die_id, choice, "Thunder 1"))
	if not is_equal_approx(cash0 - float(player["cash"]), float(mpv["nre"])) or (world.call("machine_projects") as Array).size() != 1:
		_fail("engineering should start and cost the NRE: " + msg)
		return
	world.call("_chip_advance", 61.0)
	var thunder: Dictionary = {}
	for m in world.call("chip_models"):
		if String(m["name"]) == "Thunder 1":
			thunder = m
	if thunder.is_empty() or absf(float(thunder["jth"]) - float(mpv["jth"])) > 0.001:
		_fail("the machine should join the product line with its previewed spec")
		return
	var tid := String(thunder["id"])
	if absf(float(world.call("chip_unit_cost", tid)) - float(mpv["cost"])) > 0.01:
		_fail("its build cost should match the preview")
		return
	world.call("machine_rename", tid, "Thunder X")
	if String((world.call("chip_model", tid) as Dictionary)["name"]) != "Thunder X":
		_fail("rename")
		return
	# It installs in your own racks like any machine.
	world.call("chip_state")["auto_install"] = false
	world.call("chip_order", tid, 100)
	world.call("_chip_advance", 61.0)
	if int(world.call("chip_warehouse", tid)) != 100:
		_fail("a batch of your machine should reach the warehouse")
		return

	# Launch the brand and sell.
	player["cash"] = 1000000.0
	if not String(world.call("maker_launch")).contains("costs"):
		_fail("launching should need cash")
		return
	player["cash"] = 2.0e8
	world.call("maker_launch")
	if not bool(world.call("maker_launched")):
		_fail("launch")
		return
	var cheap: Dictionary = world.call("maker_preview", tid, {"price": 0.8})
	var dear: Dictionary = world.call("maker_preview", tid, {"price": 1.2})
	if float(cheap["share"]) <= float(dear["share"]) or float(cheap["share"]) <= 0.0:
		_fail("a lower price should win share: %s vs %s" % [str(cheap), str(dear)])
		return
	world.call("maker_set", tid, "price", 0.8)
	world.call("maker_set", tid, "capacity", 1000)
	world.call("maker_set", String(ref["id"]), "active", false)
	var trust0 := float((world.call("maker_state") as Dictionary)["trust"])
	cash0 = float(player["cash"])
	world.call("_maker_month")
	var l: Dictionary = world.call("maker_listing", tid)
	var last: Dictionary = l["last"]
	if float(last["ship"]) <= 0.0 or float(last["ship"]) > 1100.0 or int(world.call("chip_warehouse", tid)) != 0:
		_fail("it should ship the warehouse first, then at most its capacity: %s" % str(last))
		return
	if absf((float(player["cash"]) - cash0) - float(last["profit"])) > 1.0:
		_fail("the month's profit should reach cash")
		return
	var hist: Array = (world.call("maker_state") as Dictionary)["history"]
	var total := 0.0
	for k in (hist[0] as Dictionary):
		total += float(hist[0][k])
	if hist.size() != 1 or absf(total - 1.0) > 0.01 or not (hist[0] as Dictionary).has("You"):
		_fail("market share history should include you and sum to 1: %s" % str(hist))
		return
	# Too little capacity: the backlog grows, buyers cancel, trust falls.
	for i in range(3):
		world.call("_maker_month")
	if float((world.call("maker_state") as Dictionary)["trust"]) >= trust0 or not String(((world.call("maker_state") as Dictionary)["news"] as Array)[0]).contains("cancelled"):
		_fail("a long backlog should cost orders and trust")
		return
	# Enough capacity: on-time months build trust back.
	world.call("maker_set", tid, "capacity", 20000)
	var trust1 := float((world.call("maker_state") as Dictionary)["trust"])
	for i in range(3):
		world.call("_maker_month")
	if float((world.call("maker_state") as Dictionary)["trust"]) <= trust1:
		_fail("shipping on time should build trust")
		return
	# Warranty claims come in for machines in the field.
	if float(((world.call("maker_listing", tid) as Dictionary)["last"] as Dictionary)["claims"]) <= 0.0:
		_fail("machines in the field should bring warranty claims")
		return
	# Rival companies buy your machines into their fleets.
	world.set("maker_events_off", false)
	var rivals: Array = world.get("rivals")
	for r in rivals:
		r["cash"] = 5.0e9
	for i in range(3):
		world.call("_maker_month")
	if ((world.call("maker_state") as Dictionary)["customers"] as Dictionary).is_empty():
		_fail("rival companies should buy your machines")
		return
	var brand_cards := 0
	for e in world.call("shop_entries"):
		if String(e["key"]).begins_with("brand:"):
			brand_cards += 1
	if brand_cards != 2:
		_fail("both machines should be in the shop under your brand, got %d" % brand_cards)
		return
	if float(world.call("maker_value")) <= 0.0:
		_fail("a profitable brand should add to company value")
		return
	print("maker ok: share %.1f%%, trust %.2f" % [float(((world.call("maker_state") as Dictionary)["last"] as Dictionary)["share"]) * 100.0, float((world.call("maker_state") as Dictionary)["trust"])])
	for t in ["design", "machines", "production", "sales", "how"]:
		world.call("open_chip_lab", t)
		await process_frame
	var desk: CanvasLayer = world.get("chip_lab")
	if desk == null or not desk.visible:
		_fail("the chip lab should open")
		return
	print("V227 PASS")
	quit(0)
