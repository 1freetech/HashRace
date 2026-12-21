extends SceneTree

# v0.224 Logos (48 marks, 16 palettes), choosing one, brand reputation and
# its effects (market cap, hiring), and logos on the HQ sign and the boards.

const Logo = preload("res://systems/logo_art.gd")

var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	if failed:
		return
	failed = true
	push_error("V224 FAIL: " + message)
	quit(1)

class Canvas extends Control:
	var ids: Array = []
	func _draw() -> void:
		for i in ids:
			Logo.draw(self, Vector2(40 + (int(i) % 8) * 80, 40 + (int(i) / 8) * 80), 32.0, int(i), Color.WHITE, Color.BLACK, "Joule Street Hash")

func _run() -> void:
	if Logo.COUNT < 25 or Logo.NAMES.size() != Logo.COUNT or Logo.PALETTES.size() < 8:
		_fail("logo catalog")
		return
	if Logo.initials("Joule Street Hash") != "JS" or Logo.initials("The Nova Co.") != "N":
		_fail("initials %s %s" % [Logo.initials("Joule Street Hash"), Logo.initials("The Nova Co.")])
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
	# Every logo draws without errors.
	var canvas := Canvas.new()
	canvas.size = Vector2(700, 520)
	for i in range(Logo.COUNT):
		canvas.ids.append(i)
	root.add_child(canvas)
	await process_frame
	await process_frame
	canvas.queue_free()
	var player: Dictionary = world.get("player")
	var rivals: Array = world.get("rivals")
	player["cash"] = 5000000.0
	var cur := int(world.call("brand_logo"))
	if cur < 0 or cur >= Logo.COUNT:
		_fail("default logo")
		return
	# Every rival has a logo, with its own color.
	for i in range(rivals.size()):
		var lg: Dictionary = world.call("company_logo", i)
		if int(lg["id"]) < 0 or int(lg["id"]) >= Logo.COUNT or Color(lg["p"]) != Color(world.call("company_color", i)):
			_fail("rival logo %d" % i)
			return
	# Colors only: free, keeps reputation.
	var rep0 := float(world.call("brand_rep"))
	var cash := float(player["cash"])
	var msg := String(world.call("brand_set_logo", cur, 4))
	if not msg.begins_with("NEW COLORS") or float(player["cash"]) != cash or int(world.call("brand_palette")) != 4 or float(world.call("brand_rep")) != rep0:
		_fail("palette change: %s" % msg)
		return
	# A new logo: costs, trims reputation, hits the wire.
	var pick := (cur + 5) % Logo.COUNT
	msg = String(world.call("brand_set_logo", pick, 2))
	if not msg.begins_with("NEW LOGO") or int(world.call("brand_logo")) != pick:
		_fail("logo change: %s" % msg)
		return
	if not is_equal_approx(cash - float(player["cash"]), float(world.call("logo_change_cost"))):
		_fail("logo cost")
		return
	if not is_equal_approx(float(world.call("brand_rep")), rep0 * float(world.get("LOGO_CHANGE_KEEP"))):
		_fail("logo reputation")
		return
	var found := false
	for raw in world.call("wire", "REBRANDS"):
		if String((raw as Dictionary)["text"]).contains("unveils a new logo"):
			found = true
	if not found:
		_fail("no logo headline")
		return
	# Reputation builds with standing and is worth market cap.
	var st: Dictionary = world.call("brand_state")
	st["rep"] = 0.0
	var mcap0 := float((world.call("val_company", -1) as Dictionary)["mcap"])
	st["rep"] = 100.0
	var mcap1 := float((world.call("val_company", -1) as Dictionary)["mcap"])
	if not is_equal_approx(mcap1 / mcap0, 1.05):
		_fail("rep value %f" % (mcap1 / mcap0))
		return
	if not is_equal_approx(float(world.call("brand_hire_mult")), 0.92):
		_fail("hire mult")
		return
	st["rep"] = 50.0
	var o: Dictionary = world.call("brand_rep_outlook")
	world.call("_brand_rep_month")
	if not is_equal_approx(float(world.call("brand_rep")), clampf(50.0 + float(o["delta"]), 0.0, 100.0)):
		_fail("monthly rep")
		return
	# A rename keeps 60%.
	st["rep"] = 50.0
	msg = String(world.call("brand_rename", "Joule Street Hash"))
	if not is_equal_approx(float(world.call("brand_rep")), 30.0):
		_fail("rename rep: %s %f" % [msg, float(world.call("brand_rep"))])
		return
	# Logos show on the HQ sign (owner lookup) and headlines.
	if int(world.call("logo_owner", "Joule Street Hash")) != -1 or int(world.call("logo_owner", String(rivals[1]["name"]))) != 1 or int(world.call("logo_owner", "Nobody Inc")) != -99:
		_fail("logo owner")
		return
	if int(world.call("headline_owner", "%s buys 5%% of %s stock" % [String(rivals[2]["name"]), String(player["name"])])) != 2:
		_fail("headline owner")
		return
	# The BRAND tab and the leaderboard draw.
	world.call("open_news_desk", "brand", "")
	await process_frame
	var desk: CanvasLayer = world.get("news_desk")
	desk.call("_pick_logo", 40)
	desk.call("_pick_pal", 9)
	await process_frame
	desk.call("_do_logo")
	if int(world.call("brand_logo")) != 40 or int(world.call("brand_palette")) != 9:
		_fail("desk apply: %s" % (desk.get("status") as Label).text)
		return
	desk.call("set_tab", "news")
	await process_frame
	desk.call("close")
	world.call("open_leaderboard")
	await process_frame
	await process_frame
	print("V224 PASS")
	quit(0)
