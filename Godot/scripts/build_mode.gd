extends CanvasLayer

# v0.220 Build mode: pick up, drag, rotate and store campus buildings,
# 2D and top-down. The world owns the rules (world_v165 build_*); this layer
# draws the HUD and the ghost the pointer carries.

const GREEN := Color("64ff8c")
const RED := Color("ff5a5a")
const AMBER := Color("ffb347")
const INK := Color("0b0f14")

class Ghost extends Node2D:
	var world: Node2D
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		if world != null and world.get("build_active"):
			queue_redraw()

	func _draw() -> void:
		if world == null or not bool(world.get("build_active")):
			return
		var font := ThemeDB.fallback_font
		var lot: Rect2 = world.call("build_lot")
		_dashed_rect(lot, Color(0.39, 1.0, 0.55, 0.55), 3.0, 22.0)
		draw_string(font, lot.position + Vector2(10.0, 24.0), "YOUR CAMPUS LOT", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.39, 1.0, 0.55, 0.8))
		var held := String(world.get("build_held"))
		var hover := String(world.get("build_hover"))
		for raw in world.call("build_placed"):
			var id := String(raw)
			var rect: Rect2 = world.call("build_rect", id, world.call("build_pad", id))
			if id == held:
				draw_rect(rect, Color(0.0, 0.0, 0.0, 0.45), true)
				_dashed_rect(rect, Color(1, 1, 1, 0.7), 2.0, 10.0)
				draw_string(font, rect.get_center() + Vector2(-34.0, 6.0), "MOVING", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.85))
			elif id == hover:
				var pulse := 0.65 + 0.35 * sin(t * 6.0)
				draw_rect(rect.grow(3.0), Color(1.0, 0.85, 0.3, pulse), false, 3.0)
				_tag(rect.position + Vector2(rect.size.x * 0.5, -10.0), String(world.call("build_name", id)) + "  ·  drag to move", AMBER)
			else:
				draw_rect(rect, Color(0.39, 1.0, 0.55, 0.35), false, 1.5)
		if held == "":
			return
		var base: Vector2 = world.get("build_ghost")
		var check: Dictionary = world.get("build_check")
		var ok := bool(check.get("ok", false))
		var tint := GREEN if ok else RED
		var dest: Rect2 = world.call("build_rect", held, base)
		var foot: Rect2 = world.call("build_foot", held, base)
		# Grid around the pointer, like a build-mode floor plan.
		var step := 48.0
		var gc := Vector2(floor(dest.get_center().x / step), floor(dest.get_center().y / step)) * step
		for i in range(-6, 7):
			var a := 0.16 * (1.0 - absf(i) / 7.0)
			draw_line(gc + Vector2(i * step, -6 * step), gc + Vector2(i * step, 6 * step), Color(1, 1, 1, a), 1.0)
			draw_line(gc + Vector2(-6 * step, i * step), gc + Vector2(6 * step, i * step), Color(1, 1, 1, a), 1.0)
		draw_ellipse_shadow(base)
		draw_rect(foot, Color(tint.r, tint.g, tint.b, 0.38), true)
		draw_rect(foot, tint, false, 2.0)
		var tex: Texture2D = world.call("build_texture", held, int(world.get("build_facing")))
		if tex != null:
			draw_texture_rect(tex, dest, false, Color(1, 1, 1, 0.78).lerp(tint, 0.28))
		draw_rect(dest, Color(tint.r, tint.g, tint.b, 0.9), false, 2.0)
		var line := String(world.call("build_name", held)) + "  ·  " + String(check.get("reason", ""))
		_tag(dest.position + Vector2(dest.size.x * 0.5, -12.0), line, tint)

	func draw_ellipse_shadow(at: Vector2) -> void:
		var pts := PackedVector2Array()
		for i in range(20):
			var a := TAU * float(i) / 20.0
			pts.append(at + Vector2(cos(a) * 60.0, sin(a) * 9.0))
		draw_colored_polygon(pts, Color(0, 0, 0, 0.3))

	func _tag(center_bottom: Vector2, text: String, color: Color) -> void:
		var font := ThemeDB.fallback_font
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 18.0
		var box := Rect2(center_bottom - Vector2(w * 0.5, 24.0), Vector2(w, 24.0))
		draw_rect(box, Color(0.04, 0.06, 0.08, 0.92), true)
		draw_rect(box, color, false, 2.0)
		draw_string(font, box.position + Vector2(9.0, 17.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)

	func _dashed_rect(r: Rect2, color: Color, width: float, dash: float) -> void:
		var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for i in range(4):
			var a: Vector2 = corners[i]
			var b: Vector2 = corners[(i + 1) % 4]
			var length := a.distance_to(b)
			var dir := (b - a) / maxf(length, 0.001)
			var d := 0.0
			while d < length:
				draw_line(a + dir * d, a + dir * minf(d + dash, length), color, width)
				d += dash * 2.0

var world: Node2D
var ghost: Ghost
var banner: Panel
var status_label: Label
var hint_label: Label
var tray: Panel
var tray_row: HBoxContainer
var status_time := 0.0

func setup(owner_world: Node2D) -> void:
	world = owner_world
	layer = 58
	visible = false
	ghost = Ghost.new()
	ghost.world = world
	ghost.z_index = 60
	ghost.name = "BuildGhost"
	world.add_child(ghost)
	banner = _panel(Vector2(320.0, 10.0), Vector2(800.0, 86.0))
	var title := _label(banner, Vector2(16.0, 8.0), Vector2(300.0, 28.0), 22, GREEN)
	title.text = "BUILD MODE"
	hint_label = _label(banner, Vector2(16.0, 38.0), Vector2(640.0, 20.0), 13, Color("cfd6dc"))
	hint_label.text = "Drag a building to move it  ·  R rotate  ·  X store  ·  right-click cancel  ·  WASD pan  ·  Esc done"
	status_label = _label(banner, Vector2(16.0, 60.0), Vector2(640.0, 20.0), 14, AMBER)
	var done := Button.new()
	done.text = "DONE  [U]"
	done.position = Vector2(670.0, 12.0)
	done.size = Vector2(116.0, 40.0)
	done.focus_mode = Control.FOCUS_NONE
	done.pressed.connect(func() -> void: world.call("build_exit"))
	banner.add_child(done)
	tray = _panel(Vector2(120.0, 766.0), Vector2(1200.0, 124.0))
	var tray_title := _label(tray, Vector2(14.0, 4.0), Vector2(600.0, 20.0), 13, GREEN)
	tray_title.text = "YOUR BUILDINGS  —  click one to pick it up, or place one from storage"
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(10.0, 26.0)
	scroll.size = Vector2(1180.0, 94.0)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tray.add_child(scroll)
	tray_row = HBoxContainer.new()
	tray_row.add_theme_constant_override("separation", 8)
	scroll.add_child(tray_row)

func _panel(pos: Vector2, size: Vector2) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = size
	p.set_meta("neon_skip", true)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.03, 0.05, 0.07, 0.93)
	box.border_color = GREEN
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	p.add_theme_stylebox_override("panel", box)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(p)
	return p

func _label(parent: Control, pos: Vector2, size: Vector2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.set_meta("neon_skip", true)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.clip_text = true
	parent.add_child(l)
	return l

func open() -> void:
	visible = true
	status_label.text = "Pick up any building on your lot."
	refresh()

func close() -> void:
	visible = false
	if is_instance_valid(ghost):
		ghost.queue_redraw()

func set_status(line: String) -> void:
	status_label.text = line
	status_label.add_theme_color_override("font_color", RED if line.begins_with("Can't") else AMBER)

func refresh() -> void:
	if not visible:
		return
	for c in tray_row.get_children():
		c.queue_free()
	var held := String(world.get("build_held"))
	for raw in world.call("build_placed"):
		tray_row.add_child(_card(String(raw), false, String(raw) == held))
	for raw in world.call("build_stored"):
		tray_row.add_child(_card(String(raw), true, false))
	if tray_row.get_child_count() == 0:
		var none := Label.new()
		none.text = "No campus buildings yet. Generators, coolers, substations and tanks bought from the shop [B] show up here."
		none.add_theme_font_size_override("font_size", 14)
		tray_row.add_child(none)
	if held != "":
		var check: Dictionary = world.get("build_check")
		var ok := bool(check.get("ok", false))
		status_label.text = "Placing %s: %s  Click to drop." % [String(world.call("build_name", held)), String(check.get("reason", ""))]
		status_label.add_theme_color_override("font_color", GREEN if ok else RED)
	if is_instance_valid(ghost):
		ghost.queue_redraw()

func _card(id: String, stored: bool, held: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(178.0, 88.0)
	b.focus_mode = Control.FOCUS_NONE
	b.set_meta("neon_skip", true)
	b.set_meta("build_id", id)
	b.clip_contents = true
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.1, 0.13) if not held else Color(0.1, 0.22, 0.12)
	box.border_color = AMBER if stored else GREEN
	box.set_border_width_all(2 if not held else 3)
	box.set_corner_radius_all(5)
	b.add_theme_stylebox_override("normal", box)
	var hover := box.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.12, 0.17, 0.2)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = world.call("build_texture", id, int(world.call("build_facing_of", id)))
	icon.custom_minimum_size = Vector2(80.0, 80.0)
	icon.position = Vector2(4.0, 4.0)
	icon.size = Vector2(80.0, 80.0)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(icon)
	var name_label := _label(b, Vector2(86.0, 8.0), Vector2(88.0, 52.0), 12, Color("e8eef2"))
	name_label.clip_text = false
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.text = String(world.call("build_name", id))
	var tag := _label(b, Vector2(86.0, 64.0), Vector2(88.0, 18.0), 11, AMBER if stored else GREEN)
	tag.text = "IN STORAGE" if stored else ("IN HAND" if held else "ON CAMPUS")
	if stored:
		b.pressed.connect(_place_stored.bind(id))
	else:
		b.pressed.connect(_pick.bind(id))
	return b

func _pick(id: String) -> void:
	world.call("build_pick", id)
	world.call("build_hold_at", world.get_global_mouse_position())

func _place_stored(id: String) -> void:
	if world.call("build_place_from_storage", id):
		set_status("Placed from storage. Move it where you like, then click to drop.")
