extends SceneTree
# Live probe: stand the player next to every character on the map and try to
# walk away in all four directions. A spot where no direction moves the player
# is a "stuck" spot. Prints WALK NEAR CHARACTERS PASS/FAIL.
var failures: Array[String] = []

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
	for _i in range(40):
		await process_frame
	var entities: Array = scene.get("entities")
	var checked := 0
	var stuck := 0
	for raw in entities:
		var e: Dictionary = raw
		var kind := String(e.get("kind", ""))
		if kind != "partner_rep" and kind != "rival_rep":
			continue
		var anchor: Vector2 = e["pos"]
		for offset in [Vector2(0, 40), Vector2(0, -40), Vector2(40, 0), Vector2(-40, 0), Vector2(0, 0), Vector2(20, 20)]:
			checked += 1
			var start: Vector2 = anchor + offset
			var best := 0.0
			for code in [KEY_RIGHT, KEY_LEFT, KEY_DOWN, KEY_UP]:
				scene.set("rep_pos", start)
				scene.call("_clear_nav_path")
				await process_frame
				var before: Vector2 = scene.get("rep_pos")
				_key(code, true)
				for _f in range(12):
					await process_frame
				_key(code, false)
				await process_frame
				best = maxf(best, Vector2(scene.get("rep_pos")).distance_to(before))
			if best < 4.0:
				stuck += 1
				failures.append("%s @ %s: no direction moves the player (best %.1f px)" % [String(e.get("name", "?")), str(start), best])
	# Talk to every character, close the dialog with Esc and with the X button,
	# then walk away. Nothing may be left open and the player must move.
	var dialogs := 0
	for i in range(entities.size()):
		var e: Dictionary = entities[i]
		var kind := String(e.get("kind", ""))
		if kind != "partner_rep" and kind != "rival_rep":
			continue
		for close_with in ["esc", "x"]:
			await _close_surprise_negotiation(scene)
			scene.call("_stop_walking")
			scene.set("rep_pos", scene.call("_entity_interaction_point", i))
			await process_frame
			_key(KEY_E, true)
			await process_frame
			_key(KEY_E, false)
			for _f in range(3):
				await process_frame
			var panel: Control = scene.get("dialog_panel")
			if not (is_instance_valid(panel) and panel.visible):
				failures.append("%s: E next to the character did not open its dialog (negotiation=%s nearest=%s/%d open=%s)" % [String(e.get("name", "?")), str(scene.call("_negotiation_is_active")), str(scene.call("_nearest_entity")), i, _open_layers(scene)])
				continue
			dialogs += 1
			if close_with == "esc":
				_key(KEY_ESCAPE, true)
				await process_frame
				_key(KEY_ESCAPE, false)
			else:
				var x := panel.get_node_or_null("V196CloseButton") as Button
				if x == null:
					failures.append("%s: dialog has no X button" % String(e.get("name", "?")))
					continue
				x.emit_signal("pressed")
			for _f in range(3):
				await process_frame
			if panel.visible:
				failures.append("%s: %s did not close the dialog" % [String(e.get("name", "?")), close_with])
			var before: Vector2 = scene.get("rep_pos")
			var best := 0.0
			for code in [KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_UP]:
				_key(code, true)
				for _f in range(15):
					await process_frame
				_key(code, false)
				for _f in range(5):
					await process_frame
				best = maxf(best, Vector2(scene.get("rep_pos")).distance_to(before))
			if best < 20.0:
				failures.append("%s: could not walk away after closing the dialog (%.1f px)" % [String(e.get("name", "?")), best])
	print("WALK NEAR CHARACTERS: opened and closed %d dialogs, closed %d surprise negotiations" % [dialogs, _surprise_closes])
	print("WALK NEAR CHARACTERS: checked %d spots, %d stuck" % [checked, stuck])
	for f in failures:
		print("  STUCK ", f)
	print("WALK NEAR CHARACTERS PASS" if failures.is_empty() else "WALK NEAR CHARACTERS FAIL")
	quit(0 if failures.is_empty() else 1)

func _open_layers(scene: Node) -> String:
	var out: Array[String] = []
	for c in scene.get_children():
		if (c is CanvasLayer and (c as CanvasLayer).visible):
			for g in c.get_children():
				if g is Control and (g as Control).visible and (g is Panel or g is PanelContainer):
					out.append("%s/%s" % [c.name, g.name])
	return ",".join(out)

## Surprise supplier offers open a negotiation by themselves. Close it the way a
## player would (alternating Esc and the X button) and require that it closes.
var _surprise_closes := 0
func _close_surprise_negotiation(scene: Node) -> void:
	if not bool(scene.call("_negotiation_is_active")):
		return
	var manager: Object = scene.get("negotiation_manager")
	var active: Node = manager.get("active_scene")
	_surprise_closes += 1
	if _surprise_closes % 2 == 0:
		var x := active.get_node_or_null("V197CloseButton") as Button
		if x == null:
			failures.append("negotiation screen has no X button")
			return
		x.emit_signal("pressed")
	else:
		_key(KEY_ESCAPE, true)
		await process_frame
		_key(KEY_ESCAPE, false)
	for _f in range(4):
		await process_frame
	if bool(scene.call("_negotiation_is_active")):
		failures.append("negotiation screen did not close")
