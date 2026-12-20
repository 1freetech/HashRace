extends SceneTree

# v0.223 Renaming your company at any time, the reactions, trademark claims,
# rival rebrands (mergers, distress), the categorized HASHWIRE and inbox.

const Brand = preload("res://systems/brand_names.gd")

var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	if failed:
		return
	failed = true
	push_error("V223 FAIL: " + message)
	quit(1)

func _run() -> void:
	# Pure rules.
	if Brand.categorize("Neon Halo ACQUIRES 40 miners for $2M") != "DEALS" or Brand.categorize("Arclight buys 5.0% of Zerohour stock") != "STOCK" \
			or Brand.categorize("REBRAND: Arclight renames itself Nova Hash") != "REBRANDS" or Brand.categorize("Parallax poaches Ana from Arclight: $90K") != "STAFF" \
			or Brand.categorize("Zerohour beats estimates; raises prices") != "MARKETS":
		_fail("categorize")
		return
	if not Brand.similar("Parallax Mining", "Parallax") or not Brand.similar("Paralax", "Parallax") or Brand.similar("Nova Hash", "Parallax"):
		_fail("similar")
		return
	var a := Brand.assess("Joule Street Hash", "Old Co", {}, [], 0)
	var b := Brand.assess("Quantum AI Moon", "Old Co", {}, [], 0)
	var c := Brand.assess("Joule Street Hash", "Old Co", {}, [], 2)
	if not bool(a["ok"]) or int(a["score"]) < 2 or not bool(b["hype"]) or int(c["score"]) >= int(a["score"]):
		_fail("assess %s %s %s" % [a, b, c])
		return
	if bool(Brand.assess("ab", "Old", {}, [], 0)["ok"]) or bool(Brand.assess("Old", "Old", {}, [], 0)["ok"]):
		_fail("bad names allowed")
		return
	if Brand.sentiment(5, false, 0.0) <= 1.0 or Brand.sentiment(5, true, 120.0) >= 1.0:
		_fail("sentiment curve")
		return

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
	var rivals: Array = world.get("rivals")
	player["cash"] = 5000000.0
	var old := String(player["name"])

	# A clean rename: costs, renames everywhere, posts, staff react.
	var q: Dictionary = world.call("brand_preview", "Joule Street Hash")
	if not bool(q["ok"]):
		_fail("preview: %s" % q["why"])
		return
	var price0 := float((world.call("val_company", -1) as Dictionary)["price"])
	var cash := float(player["cash"])
	var msg := String(world.call("brand_rename", "Joule Street Hash"))
	if String(player["name"]) != "Joule Street Hash" or not msg.begins_with("RENAMED"):
		_fail("rename: %s" % msg)
		return
	if not is_equal_approx(cash - float(player["cash"]), float(q["cost"])):
		_fail("rename cost")
		return
	var price1 := float((world.call("val_company", -1) as Dictionary)["price"])
	if price1 <= price0 * 0.999:
		_fail("good name should lift the price %f -> %f" % [price0, price1])
		return
	var franchise: Dictionary = world.get("franchise")
	if not franchise.is_empty() and String(((franchise["companies"] as Dictionary)["player"] as Dictionary)["name"]) != "Joule Street Hash":
		_fail("front office kept the old name")
		return
	var ents: Array = world.get("entities")
	for raw in ents:
		if String((raw as Dictionary).get("name", "")) == old:
			_fail("map still shows the old name")
			return
	if (world.call("former_names", "p") as Array) != [old]:
		_fail("former names %s" % [world.call("former_names", "p")])
		return
	var rebrands: Array = world.call("wire", "REBRANDS")
	var headline := false
	for raw in rebrands:
		if String((raw as Dictionary)["text"]).contains("is now Joule Street Hash"):
			headline = true
	if not headline or (world.call("wire", "MARKETS") as Array).is_empty():
		_fail("no rebrand headline")
		return
	var counts: Dictionary = world.call("wire_counts")
	if int(counts["REBRANDS"]) < 1 or int(counts["ALL"]) < int(counts["REBRANDS"]):
		_fail("wire counts %s" % counts)
		return
	# Renaming again soon brings fatigue.
	var q2: Dictionary = world.call("brand_preview", "Joule Hash Works")
	if int(q2["score"]) >= int(q["score"]):
		_fail("no rebrand fatigue")
		return

	# A look-alike: trademark claim, inbox item, settle.
	var target := -1
	for i in range(rivals.size()):
		if not bool(rivals[i].get("merged", false)) and int(rivals[i].get("acquired_by", -1)) < 0:
			target = i
			break
	var copy := String(rivals[target]["name"]) + " Mining"
	msg = String(world.call("brand_rename", copy))
	var d: Dictionary = (world.call("brand_state") as Dictionary)["dispute"]
	if d.is_empty() or int(d["idx"]) != target:
		_fail("no trademark claim: %s" % msg)
		return
	var inbox: Array = world.call("franchise_inbox")
	var found := false
	for raw in inbox:
		if String((raw as Dictionary)["kind"]) == "TRADEMARK" and String((raw as Dictionary)["cat"]) == "CORPORATE":
			found = true
	if not found:
		_fail("trademark not in the inbox")
		return
	for raw in inbox:
		if not (raw as Dictionary).has("cat"):
			_fail("inbox item without a category")
			return
	cash = float(player["cash"])
	msg = String(world.call("brand_settle"))
	if not msg.begins_with("SETTLED") or not is_equal_approx(cash - float(player["cash"]), float(d["settle"])):
		_fail("settle: %s" % msg)
		return

	# Ignore a claim: the court sends you back and fines you.
	var lookalike := String(rivals[target]["name"]) + " Group"
	world.call("brand_rename", lookalike)
	d = (world.call("brand_state") as Dictionary)["dispute"]
	if d.is_empty():
		_fail("second claim missing")
		return
	world.set("elapsed_campaign_days", float(d["deadline"]) + 1.0)
	cash = float(player["cash"])
	world.call("_brand_check_dispute")
	if String(player["name"]) != String(d["revert"]) or float(player["cash"]) >= cash - float(d["settle"]) * 1.5:
		_fail("court order: %s, cash %f -> %f" % [player["name"], cash, float(player["cash"])])
		return

	# Rival rebrands keep the share count, rename everywhere, log the old name.
	var shares0 := float(world.call("val_rival_shares", target))
	var rold := String(rivals[target]["name"])
	world.call("rival_rename", target, "Nova Hash", "to leave its troubles behind")
	if String(rivals[target]["name"]) != "Nova Hash" or not is_equal_approx(float(world.call("val_rival_shares", target)), shares0):
		_fail("rival rename / shares")
		return
	if not franchise.is_empty() and String(((franchise["companies"] as Dictionary)["r%d" % target] as Dictionary)["name"]) != "Nova Hash":
		_fail("rival front office kept old name")
		return
	if not (world.call("former_names", "r%d" % target) as Array).has(rold):
		_fail("rival former names")
		return
	found = false
	for raw in world.call("corp_inbox"):
		if String((raw as Dictionary)["kind"]) == "REBRAND" and String((raw as Dictionary)["text"]).contains("Nova Hash"):
			found = true
	if not found:
		_fail("rival rebrand not in the inbox")
		return

	# A merger can rename the buyer.
	var buyer := -1
	var victim := -1
	for i in range(rivals.size()):
		if i == target or bool(rivals[i].get("merged", false)) or int(rivals[i].get("acquired_by", -1)) >= 0:
			continue
		if buyer < 0:
			buyer = i
		elif victim < 0:
			victim = i
	world.set("brand_roll_override", 0.0)
	var bold := String(rivals[buyer]["name"])
	world.call("rgn_rival_takeover", buyer, victim)
	if String(rivals[buyer]["name"]) == bold:
		_fail("merger did not rename the buyer")
		return
	world.set("brand_roll_override", -1.0)

	# The desk opens on every tab.
	world.call("open_news_desk", "news", "REBRANDS")
	await process_frame
	var desk: CanvasLayer = world.get("news_desk")
	if desk == null or not desk.visible:
		_fail("desk did not open")
		return
	for t in ["name", "names", "news"]:
		desk.call("set_tab", t)
		await process_frame
	desk.call("close")
	print("V223 PASS")
	quit(0)
