class_name PageBits
## The pieces the pages and the floating panels are laid out with: a grid of cards that slide to their places, bars, medals and settings.

const BOARD := Pal.CARD
const EDGE := Pal.SOFT
const GOLD := Pal.GOLD_L
const DEEP := Pal.DEEP


static func board(px := 16, py := 14, bg := BOARD, edge := EDGE) -> StyleBoxFlat: return Kit.flat(bg, 8, edge, px, py)
## The same as a plate with soft light on it.
static func lit(px := 16, py := 14, bg := BOARD, edge := EDGE) -> Kit.Plate: var s := Kit.level("card", px, py); s.bg = bg; s.frame = edge; return s
static func box(inner: Control, px := 16, py := 14) -> PanelContainer: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", lit(px, py)); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(inner); return p
static func down() -> Control: var c := Kit.gap(); c.size_flags_vertical = Control.SIZE_EXPAND_FILL; return c
static func centred(l: Label) -> Label: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; return l
## Clicks go through everything in here to the card it lies on.
static func through(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for x in c.get_children(): if x is Control and not x is BaseButton: through(x)
## A whole card that can be clicked, with something in it.
static func fill(b: Button, inner: Control, x := 16, y := 14) -> void: var m := Kit.pad(inner, x, y, x, y); m.set_anchors_preset(Control.PRESET_FULL_RECT); b.add_child(m); through(m)


## The line at the foot of a card that can be chosen: a small plate that says what a click does, or a tick on the one you have.
static func mark(word: String, on := false, warm := false) -> Control:
	var h := Kit.row(8); h.alignment = BoxContainer.ALIGNMENT_CENTER; if on: h.add_child(Kit.Tick.new())
	h.add_child(Kit.text(word, 14, Pal.ON if warm else Pal.CREAM, "bold")); var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Kit.body("go").pad(10, 6) if warm else Kit.body("quiet").pad(10, 6) if on else Kit.body("soft").pad(10, 6)); p.add_child(h); return p


## Cards in columns, all of one size. When their order changes they slide to their new places.
class Tiles extends Control:
	var cols := 3; var tall := 120.0; var gap := 10.0; var least := 0.0; var order: Array[Control] = []
	func _init(columns: int, height: float, space := 10.0) -> void: cols = columns; tall = height; gap = space; mouse_filter = MOUSE_FILTER_PASS; size_flags_horizontal = SIZE_EXPAND_FILL; resized.connect(_lay.bind(false))
	func put(all: Array[Control], slide := false) -> void:
		for c in order: if is_instance_valid(c) and c not in all: remove_child(c); c.queue_free()
		for c in all: if c.get_parent() == null: add_child(c); c.set_meta("new", true); c.minimum_size_changed.connect(_fit.bind(c), CONNECT_DEFERRED)
		order = all; _lay(slide)
	func _fit(c: Control) -> void: if is_instance_valid(c) and c in order: c.size = Vector2(floorf((size.x - gap * (cols - 1)) / cols), tall)        # words that wrap ask for too much room until they know how wide they are
	func rows() -> int: return ceili(order.size() / float(cols))
	func _lay(slide: bool) -> void:
		var w := (size.x - gap * (cols - 1)) / cols; custom_minimum_size.y = maxf(0.0, rows() * (tall + gap) - gap)
		if w <= 1.0: return
		for i in order.size():
			var c := order[i]; var to := Vector2((i % cols) * (w + gap), floorf(float(i) / cols) * (tall + gap)).round(); c.size = Vector2(floorf(w), tall)
			if c.has_meta("way"): (c.get_meta("way") as Tween).kill(); c.remove_meta("way")
			if slide and not c.has_meta("new") and c.position != to: var t := c.create_tween(); t.tween_property(c, "position", to, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); c.set_meta("way", t)
			else: c.position = to
			c.remove_meta("new")


## A bar with rounded ends that runs to its new value.
class Meter extends Control:
	var v := 0.0; var now_ := 0.0; var c := Pal.GOLD; var motion := true
	func _init(h := 8.0, col := Pal.GOLD) -> void: custom_minimum_size = Vector2(0, h); c = col; mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER; set_process(false)
	func put(x: float, at_once := false) -> void:
		x = clampf(x, 0.0, 1.0); if x == v and not at_once: return
		v = x; if at_once or not motion or v < now_: now_ = v
		else: set_process(true)
		queue_redraw()
	func tint(col: Color) -> void: if col != c: c = col; queue_redraw()
	func _process(d: float) -> void: now_ = lerpf(now_, v, 1.0 - exp(-d * 8.0)); if absf(now_ - v) < 0.002: now_ = v; set_process(false)
	func _notification(what: int) -> void: if what == NOTIFICATION_PROCESS: queue_redraw()
	func _draw() -> void: PageBits.bar(self, Rect2(Vector2.ZERO, size), now_, c)
static func bar(on: CanvasItem, r: Rect2, v: float, c: Color) -> void:
	var rad := int(r.size.y / 2.0); on.draw_style_box(Kit.flat(DEEP, rad, Pal.SOFT), r)
	if v > 0.0: on.draw_style_box(Kit.flat(c, rad), Rect2(r.position + Vector2(1, 1), Vector2(maxf(r.size.y - 2.0, (r.size.x - 2.0) * v), r.size.y - 2.0)))
	if v > 0.0 and r.size.y >= 7.0: var w := maxf(r.size.y - 2.0, (r.size.x - 2.0) * v) - rad; if w > rad: on.draw_line(r.position + Vector2(rad, 2.0 + r.size.y * 0.14), r.position + Vector2(w, 2.0 + r.size.y * 0.14), Color(1, 1, 1, 0.34), maxf(1.0, r.size.y * 0.15))        # a little light on it


## One choice out of a few, side by side in one frame.
class Choice extends PanelContainer:
	func _init(names: Array, on: int, act: Callable) -> void:
		add_theme_stylebox_override("panel", Kit.flat(PageBits.DEEP, 8, Pal.LINE, 3, 3)); size_flags_vertical = SIZE_SHRINK_CENTER; var h := Kit.row(2); add_child(h)
		for i in names.size():
			var b := Kit.button(names[i], "soft" if i == on else "quiet", 14); b.custom_minimum_size = Vector2(58, Phone.tall(32.0, 38.0)); h.add_child(b); b.pressed.connect(func() -> void: act.call(i))
			for s in ["normal", "hover", "pressed"]: var z := Kit.flat(Pal.HOVER if i == on else Color(0.75, 0.84, 1.0, 0.10 if s == "hover" else 0.0), 6, Pal.GOLD if i == on else Color.TRANSPARENT, 12, 4); b.add_theme_stylebox_override(s, z)


## A slider from 0 to 100. The arrow keys move it too.
class Slide extends HSlider:
	var held := false
	func _init(x: int) -> void:
		max_value = 100; step = 1; page = 0; value = x; custom_minimum_size = Vector2(120, Phone.tall(30.0)); size_flags_horizontal = SIZE_EXPAND_FILL; size_flags_vertical = SIZE_SHRINK_CENTER; scrollable = false; mouse_default_cursor_shape = CURSOR_POINTING_HAND
		var im := Image.create_empty(20, 20, false, Image.FORMAT_RGBA8); var none := ImageTexture.create_from_image(im); for k in ["grabber", "grabber_highlight", "grabber_disabled"]: add_theme_icon_override(k, none)
		for k in ["slider", "grabber_area", "grabber_area_highlight", "focus"]: add_theme_stylebox_override(k, StyleBoxEmpty.new())
		value_changed.connect(func(_x: float) -> void: queue_redraw()); for e: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]: e.connect(queue_redraw)
	func knob() -> Vector2: return Vector2(10.0 + (size.x - 20.0) * value / 100.0, size.y / 2.0)
	func _draw() -> void:
		var m := knob(); PageBits.bar(self, Rect2(4, m.y - 4, size.x - 8, 8), value / 100.0, Pal.GOLD); var on := held or has_focus() or Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
		draw_circle(m + Vector2(0, 1), 10, Color(0, 0, 0, 0.35), true, -1, true); draw_circle(m, 9, Pal.CREAM if on else Pal.GOLD, true, -1, true); draw_circle(m, 4, PageBits.DEEP, true, -1, true)


## A round dark plate with a sign on it.
class Medal extends Control:
	var kind := ""; var c := PageBits.GOLD; var plate := true
	func _init(what: String, z := 46.0, col := PageBits.GOLD, disc := true) -> void:
		kind = what; c = col; plate = disc; custom_minimum_size = Vector2(z, z); size = custom_minimum_size; mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER; size_flags_horizontal = SIZE_SHRINK_CENTER
		if what in ["guns", "tools", "horses"]: var s := RaidBits.Sign.new(what, z * (0.62 if disc else 1.0), col); add_child(s); s.position = (custom_minimum_size - s.custom_minimum_size) / 2; s.size = s.custom_minimum_size
	## After its size has changed.
	func fit() -> void: if get_child_count() > 0: var s: RaidBits.Sign = get_child(0); var z := custom_minimum_size.x * (0.62 if plate else 1.0); s.k = z / 38.0; s.custom_minimum_size = Vector2(z, z); s.size = s.custom_minimum_size; s.position = (custom_minimum_size - s.size) / 2; s.queue_redraw()
	func tint(col: Color) -> void:
		if col == c: return
		c = col; queue_redraw(); if get_child_count() > 0: (get_child(0) as RaidBits.Sign).tint(col)
	func _draw() -> void:
		var m := size / 2; var r := size.x / 2 - 1.0
		if plate: draw_circle(m, r, PageBits.DEEP, true, -1, true); draw_circle(m + Vector2(0, r * 0.12), r * 0.86, Pal.CARD, true, -1, true); draw_arc(m, r, 0, TAU, 48, c.lerp(Pal.LINE, 0.45), 1.6, true)
		if get_child_count() > 0: return
		if kind.begins_with("e:"): Kit.emblem(self, kind.trim_prefix("e:"), m, size.x / (54.0 if plate else 32.0), c)
		else: PageBits.glyph(self, kind, m, size.x / (54.0 if plate else 34.0), c)


## Small signs, drawn in a box 32 wide and 32 high.
static func glyph(on: CanvasItem, kind: String, m: Vector2, k: float, c: Color) -> void:
	on.draw_set_transform(m, 0.0, Vector2(k, k)); var d := Pal.INK; var c2 := c.darkened(0.32)
	var p := func(a: Array) -> PackedVector2Array:
		var v := PackedVector2Array(); for i in range(0, a.size(), 2): v.append(Vector2(a[i], a[i + 1]))
		return v
	var shop := func(o: Vector2, z: float) -> void:
		on.draw_set_transform(m + o * k, 0.0, Vector2(k, k) * z); on.draw_rect(Rect2(-11, -4, 22, 15), c); on.draw_rect(Rect2(2, 1, 6, 10), d); on.draw_rect(Rect2(-8, 1, 7, 5), d)
		on.draw_colored_polygon(p.call([-11, -12, 11, -12, 14, -3, -14, -3]), c2); for i in 3: var x := -9.4 + i * 9.4; on.draw_colored_polygon(p.call([x * 0.85 - 1.8, -12, x * 0.85 + 1.8, -12, x * 1.08 + 2.3, -3, x * 1.08 - 2.3, -3]), c)
		on.draw_set_transform(m, 0.0, Vector2(k, k))
	match kind:
		"open": shop.call(Vector2.ZERO, 1.0)
		"level": for i in 3: on.draw_polyline(p.call([-10, 10.5 - i * 8, 0, 1.5 - i * 8, 10, 10.5 - i * 8]), c if i == 2 else c.darkened(0.18 * (2 - i)), 3.8, true)
		"upgrades": on.draw_line(Vector2(-10, 12), Vector2(3, -3), c2, 4.4, true); on.draw_colored_polygon(p.call([-7, -6, 1, -13.5, 6.5, -12, 13, -4.5, 9.5, -1, 5.5, -3.5, 0.5, 2]), c)
		"jobs":        # a scroll with a seal
			on.draw_rect(Rect2(-8, -11, 16, 22), c); for y: float in [-11.5, 11.5]: on.draw_line(Vector2(-9.5, y), Vector2(9.5, y), d, 7.4, true); on.draw_line(Vector2(-10.5, y), Vector2(10.5, y), c, 4.6, true)
			for y: float in [-5.0, -1.2]: on.draw_line(Vector2(-4.8, y), Vector2(4.8, y), d, 1.7, true)
			on.draw_circle(Vector2(0, 4.0), 2.6, d, true, -1, true)
		"clicks":
			Hud.hand(on, Vector2(0, 2.5), 1.35, c)
			for a: float in [-2.5, -1.95, -1.4]: on.draw_line(Vector2(-2.2, -7) + Vector2.from_angle(a) * 4.6, Vector2(-2.2, -7) + Vector2.from_angle(a) * 8.6, c, 1.8, true)
		"crowbar":        # a key-like pick on a ring
			on.draw_arc(Vector2(-7.4, 7.4), 5.0, 0, TAU, 28, c, 3.0, true); on.draw_line(Vector2(-3.8, 3.8), Vector2(11, -11), c, 3.2, true); for q: Array in [[11, -11, 14.4, -7.6], [6.6, -6.6, 10.2, -3.0]]: on.draw_line(Vector2(q[0], q[1]), Vector2(q[2], q[3]), c, 3.2, true)
		"luck":        # four leaves
			on.draw_polyline(p.call([0, 1, 2.4, 8, 6.4, 14]), c2, 2.4, true); for i in 4: var a := i * PI / 2 + PI / 4; var q := Vector2(0, -1.5) + Vector2.from_angle(a) * 7.4; on.draw_circle(q + Vector2.from_angle(a + PI / 2) * 2.5, 4.4, c, true, -1, true); on.draw_circle(q - Vector2.from_angle(a + PI / 2) * 2.5, 4.4, c, true, -1, true); on.draw_line(Vector2(0, -1.5), q, c, 6.0, true)
			on.draw_circle(Vector2(0, -1.5), 1.5, d, true, -1, true)
		"cash":        # coins
			for q: Vector2 in [Vector2(-7, 6.5), Vector2(8, 6.5), Vector2(0, -5.5)]: on.draw_circle(q, 9.4, d, true, -1, true); on.draw_circle(q, 8.0, c, true, -1, true); on.draw_arc(q, 5.4, 0, TAU, 28, c2, 1.5, true)
		"stars": on.draw_colored_polygon(Kit.star(Vector2(0, 1), 14.5), c)
		"three": for o: Vector2 in [Vector2(0, -6.5), Vector2(-8.6, 6.5), Vector2(8.6, 6.5)]: on.draw_colored_polygon(Kit.star(o, 8.2), c)
		"bags":
			on.draw_colored_polygon(p.call([-4, -6, 4, -6, 9.5, 0, 12, 7, 9.5, 12, 4, 13.5, -4, 13.5, -9.5, 12, -12, 7, -9.5, 0]), c); on.draw_colored_polygon(p.call([-3.6, -7, 3.6, -7, 6.5, -13, 2, -11.4, -2, -13, -6.5, -12]), c2); on.draw_line(Vector2(-4.4, -6.6), Vector2(4.4, -6.6), d, 1.8, true); on.draw_circle(Vector2(0, 4.4), 4.0, c2, true, -1, true)
		"gang":        # somebody, and two behind
			for x: float in [-9.4, 9.4]: on.draw_circle(Vector2(x, -3.0), 3.8, c2, true, -1, true); on.draw_colored_polygon(p.call([x - 6.2, 9.4, x - 4.6, 4.2, x - 1.8, 2.4, x + 1.8, 2.4, x + 4.6, 4.2, x + 6.2, 9.4]), c2)
			on.draw_circle(Vector2(0, -5.6), 5.8, c, true, -1, true); on.draw_colored_polygon(p.call([-10.4, 13, -8.4, 5.6, -4, 2.4, 4, 2.4, 8.4, 5.6, 10.4, 13]), c)
		"wins", "guns":        # two swords crossed
			for x: float in [-1.0, 1.0]: on.draw_line(Vector2(-9.0 * x, 9.0), Vector2(9.5 * x, -11.5), c if x > 0.0 else c2, 3.4, true); on.draw_line(Vector2(-9.6 * x, 3.4), Vector2(-3.4 * x, 9.6), c, 2.8, true); on.draw_circle(Vector2(-10.6 * x, 10.6), 2.2, c, true, -1, true)
		"bosses":        # a skull with horns
			for x: float in [-1.0, 1.0]: on.draw_colored_polygon(p.call([4.0 * x, -8.0, 9.6 * x, -3.0, 13.6 * x, -13.0]), c2)
			on.draw_circle(Vector2(0, -2.5), 9.4, c, true, -1, true); on.draw_rect(Rect2(-5.4, 3.0, 10.8, 8.6), c); for x: float in [-3.8, 3.8]: on.draw_circle(Vector2(x, -1.6), 2.5, d, true, -1, true)
			for x: float in [-1.8, 1.8]: on.draw_line(Vector2(x, 7.6), Vector2(x, 11.6), d, 1.4, true)
		"paw":
			on.draw_colored_polygon(p.call([0, -1.6, 4.4, 0.6, 8.4, 6.0, 8.0, 10.4, 4.2, 11.8, 0, 10.2, -4.2, 11.8, -8.0, 10.4, -8.4, 6.0, -4.4, 0.6]), c); for q: Array in [[-10.2, -1.6, 3.0], [-4.2, -8.0, 3.5], [4.2, -8.0, 3.5], [10.2, -1.6, 3.0]]: on.draw_circle(Vector2(q[0], q[1]), q[2], c, true, -1, true)
		"moves":        # the shield of a rank
			on.draw_colored_polygon(p.call([0, -14, 5, -11.4, 11.5, -10.4, 11.5, 0, 8.6, 7.4, 0, 14, -8.6, 7.4, -11.5, 0, -11.5, -10.4, -5, -11.4]), c); for y: float in [-3.5, 3.0]: on.draw_polyline(p.call([-6, y + 4, 0, y - 0.6, 6, y + 4]), d, 2.8, true)
	on.draw_set_transform(Vector2.ZERO)


## The valley on a clear afternoon, with you and your clan in it.
class Homecoming extends Control:
	func _init(g: Game, z: Vector2) -> void:
		custom_minimum_size = z; clip_contents = true; mouse_filter = MOUSE_FILTER_IGNORE; var all := g.members().slice(0, 7); var who: Array = range(1, all.size()); var mid: int = who.size() / 2; who.insert(mid, 0); var step := minf(62.0, (z.x - 120.0) / who.size())
		for i in who.size():
			var m: Dictionary = all[who[i]]; var h := z.y - 8.0; var k := 2.35 + (0.22 if who[i] == 0 else 0.0); var p := Person.Portrait.new(Vector2(84, h), k, Vector2(42, h - 8.0)); add_child(p); p.show_person(Person.new().setup(m.name, m.cloak, m.flame, who[i], m.get("look", {}))); p.who.lamp.visible = false; p.size = Vector2(84, h); p.position = Vector2(z.x / 2 + (i - (who.size() - 1) / 2.0) * step - 42.0, 4.0 + (3.0 if who[i] == 0 else 0.0)); if i > mid: p.flip_h = true
	func _draw() -> void:
		var z := size; var g := z.y - 24.0; var a := Color("3f86cf"); var b := Color("cfe9f2"); draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(z.x, 0), Vector2(z.x, g), Vector2(0, g)]), PackedColorArray([a, a, b, b])); var sun := Vector2(z.x * 0.80, 34.0)
		draw_texture_rect(Pal.glow_tex(), Rect2(sun - Vector2(130, 110), Vector2(260, 220)), false, Color(1.0, 0.96, 0.78, 0.75)); draw_circle(sun, 15, Color("fff6d6"), true, -1, true)
		for i in 3: var m := Vector2(z.x * [0.14, 0.45, 0.93][i], 26.0 + 14.0 * i); for q: Array in [[0, 0, 11], [13, 3, 8], [-13, 3, 8]]: draw_circle(m + Vector2(q[0], q[1]), q[2], Color(1, 1, 1, 0.55), true, -1, true)
		for layer in 3:        # mountains, then two rows of green hills
			var v := PackedVector2Array([Vector2(0, g)]); var x := 0.0; var c: Color = [Color("8fb3d6"), Color("7cb27e"), Color("559a5c")][layer]; var top: float = [64.0, 38.0, 20.0][layer]
			while x <= z.x + 12.0: var h := absf(fposmod(x / 88.0 + 0.3, 2.0) - 1.0) * 0.8 + 0.25 * sin(x * 0.051) if layer == 0 else 0.62 + 0.38 * sin(x * (0.013 + 0.006 * layer) + layer * 2.0); v.append(Vector2(x, g - top * maxf(h, 0.03))); x += 8.0
			v.append(Vector2(z.x + 12.0, g)); draw_colored_polygon(v, c)
		draw_rect(Rect2(0, g, z.x, z.y - g), Color("6fb05c")); draw_rect(Rect2(0, g, z.x, 2), Color("a9d977"))


## A row of tabs or chips that is wider than a phone held upright: a finger pulls it sideways, and its end fades where there is more.
class Strip extends ScrollContainer:
	var row: Container; var over := Control.new(); var back := Pal.PAGE
	func _init(of: Container, bg := Pal.PAGE) -> void:
		row = of; back = bg; vertical_scroll_mode = SCROLL_MODE_DISABLED; horizontal_scroll_mode = SCROLL_MODE_SHOW_NEVER; size_flags_horizontal = SIZE_EXPAND_FILL; add_child(of); over.mouse_filter = MOUSE_FILTER_IGNORE; add_child(over, false, Node.INTERNAL_MODE_BACK); over.top_level = false; over.draw.connect(_edge); get_h_scroll_bar().value_changed.connect(func(_v: float) -> void: over.queue_redraw())
	func _notification(what: int) -> void: if what == NOTIFICATION_SORT_CHILDREN: over.position = Vector2.ZERO; over.size = size; over.queue_redraw()
	func _edge() -> void:
		var b := get_h_scroll_bar(); var none := Color(back, 0.0); var h := size.y; var w := size.x
		if b.value < b.max_value - b.page - 2.0: over.draw_polygon(PackedVector2Array([Vector2(w - 34, 0), Vector2(w, 0), Vector2(w, h), Vector2(w - 34, h)]), PackedColorArray([none, back, back, none]))
		if b.value > 2.0: over.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(34, 0), Vector2(34, h), Vector2(0, h)]), PackedColorArray([back, none, none, back]))
	## Bring this one into sight, with a bit of its neighbour.
	func see(c: Control) -> void:
		for i in 2: if is_inside_tree(): await get_tree().process_frame
		if not is_instance_valid(c) or not is_inside_tree() or not is_ancestor_of(c): return
		var x := c.position.x; var p := c.get_parent(); while p != row and p is Control: x += (p as Control).position.x; p = p.get_parent()
		scroll_horizontal = int(clampf(scroll_horizontal, x + c.size.x + 40.0 - size.x, x - 40.0) if x - 40.0 >= x + c.size.x + 40.0 - size.x else x - 40.0)
