class_name Kit
## The building blocks of the interface. Few of them, on purpose: deep navy panels with thin gold edges and a soft light inside, and one bright gold button.

const BRASS := Pal.GOLD
const PAPER := Color("243157")        # a card somebody stands on or a print hangs on: once paper, now a lighter blue
const PRINT := Pal.CREAM              # the words on it
const PRINT_2 := Pal.MUTED            # and the smaller ones

# four sizes of words: the name of a page, a heading, a number that matters, and everything else. Nothing is smaller than NOTE
const TITLE := 28
const HEAD := 19
const VALUE := 17
const NOTE := 14

static var motion := true             # the setting Animations. Whatever moves in the menus asks here
static var _serif: Font
static var _sans: Font
static var _bold: Font


## Windows has the fonts the game is drawn for. Linux and phones have not, so two that are just as wide come with the game.
static func _own() -> bool: return OS.get_name() == "Linux" or Phone.on or "--own-fonts" in OS.get_cmdline_user_args()
static func _font(names: Array, file: String, weight := 400) -> Font:
	var f: Font
	if _own(): f = load("res://fonts/" + file)
	else: f = SystemFont.new(); f.font_names = PackedStringArray(names); f.font_weight = weight
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY; f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_ONE_QUARTER; return f

static func serif() -> Font:
	if _serif == null: _serif = _font(["Palatino Linotype", "Book Antiqua", "Palatino", "Georgia", "serif"], "texgyrepagella-regular.otf")
	return _serif
static func sans(bold := false) -> Font:
	if _sans == null:
		var names := ["Segoe UI Variable Text", "Segoe UI", "Noto Sans", "sans-serif"]; _sans = _font(names, "selawk.ttf"); _bold = _font(names, "selawksb.ttf", 600)
	return _bold if bold else _sans


static func text(s: String, size := 14, c := Pal.CREAM, kind := "sans") -> Label:
	var l := Label.new(); l.text = s; l.add_theme_font_override("font", serif() if kind == "serif" else sans(kind == "bold")); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l


## The same words, cut short with dots where there is no room for all of them.
static func cut(s: String, w: float, z := 14, bold := false) -> String:
	var f := sans(bold); if f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x <= w: return s
	while s != "" and f.get_string_size(s + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > w: s = s.left(-1)
	return s.strip_edges() + "…"


static func wrap(s: String, size := 14, c := Pal.CREAM, kind := "sans") -> Label:
	var l := text(s, size, c, kind); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return l


static func flat(bg: Color, radius := 8, border := Color.TRANSPARENT, px := 0, py := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = bg; s.set_corner_radius_all(radius); s.anti_aliasing_size = 0.6
	if border.a > 0: s.set_border_width_all(1); s.border_color = border
	s.content_margin_left = px; s.content_margin_right = px; s.content_margin_top = py; s.content_margin_bottom = py; return s


## An amount of gold in a sentence: "1.20k gold". On a button it is a coin and the bare number: cost for a price (rounded up, so that it is never more than it says), num for anything else.
static func cash(x: float) -> String: return num(x) + " gold"
static func cost(x: float) -> String: return Game.price(x).replace(" K", "k").replace(" ", "")
static func num(x: float) -> String: return Game.fmt(x).replace(" K", "k").replace(" ", "")


## The coin beside an amount.
static func coin(on: CanvasItem, m: Vector2, r: float, a := 1.0) -> void:
	on.draw_circle(m + Vector2(0, r * 0.10), r, Color(0.36, 0.22, 0.05, a), true, -1, true); on.draw_circle(m, r * 0.94, Color(0.97, 0.76, 0.31, a), true, -1, true); on.draw_circle(m, r * 0.70, Color(0.82, 0.57, 0.17, a), true, -1, true); on.draw_circle(m + Vector2(0, r * 0.07), r * 0.62, Color(0.93, 0.69, 0.25, a), true, -1, true)
	on.draw_colored_polygon(star(m + Vector2(0, r * 0.04), r * 0.46, 0.45), Color(1.0, 0.92, 0.66, a)); on.draw_arc(m, r * 0.82, PI * 1.05, PI * 1.60, 12, Color(1.0, 0.95, 0.76, a), maxf(1.0, r * 0.13), true)
## An amount with its coin, ending at the right. Returns where it begins.
static func priced(on: CanvasItem, right: Vector2, s: String, z := 14, c := Pal.CREAM, a := 1.0) -> float:
	var x := right.x - sans(true).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; on.draw_string(sans(true), Vector2(x, right.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c); var r := z * 0.46; coin(on, Vector2(x - r - 4.0, right.y - z * 0.34), r, a); return x - r * 2.0 - 4.0


## The coin as a thing of its own.
class Coin extends Control:
	func _init(z := 18.0) -> void: custom_minimum_size = Vector2(z, z); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func _draw() -> void: Kit.coin(self, size / 2, custom_minimum_size.x / 2 - 0.5)


## An amount that can stand in a row: the coin and the number.
static func amount(s: String, z := 16, c := Pal.CREAM) -> HBoxContainer: var h := row(5); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(Coin.new(z * 1.05)); h.add_child(text(s, z, c, "bold")); return h


## kind: "go" (bright gold, the one main action), "soft" (outlined), "quiet" (text only), "wait" (not yet); "print" and "note" are older names for "go" and "quiet"
static func button(s: String, kind := "soft", size := 14) -> Button:
	var b := Button.new(); b.text = s; b.focus_mode = Control.FOCUS_ALL; b.add_theme_font_override("font", sans(true)); b.add_theme_font_size_override("font_size", size); b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if Phone.on: b.custom_minimum_size.y = 40.0        # at least what a finger needs
	paint(b, kind); give(b); return b


## It gives a little under the mouse button. Only the picture of it: its place and its size stay.
static func give(b: BaseButton, much := 0.965) -> void:
	b.offset_transform_visual_only = true; b.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	b.button_down.connect(func() -> void: if motion: b.offset_transform_enabled = true; b.create_tween().tween_property(b, "offset_transform_scale", Vector2.ONE * much, 0.05))
	b.button_up.connect(func() -> void: if b.offset_transform_enabled and b.is_inside_tree(): var t := b.create_tween(); t.tween_property(b, "offset_transform_scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_callback(func() -> void: b.offset_transform_enabled = false))
## Something new comes in from a little below. after: seconds until it starts.
static func arrive(c: Control, after := 0.0, from := 10.0) -> void:
	if not motion: return
	c.offset_transform_visual_only = true; c.offset_transform_enabled = true; c.offset_transform_position = Vector2(0, from); c.modulate.a = 0.0; var t := c.create_tween().set_parallel(); t.tween_property(c, "offset_transform_position", Vector2.ZERO, 0.16).set_delay(after).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); t.tween_property(c, "modulate:a", 1.0, 0.12).set_delay(after); t.chain().tween_callback(func() -> void: c.offset_transform_enabled = false)


static func paint(b: Button, kind: String) -> void:
	if kind == "print": kind = "go"
	if kind == "note": kind = "quiet"
	var fg := Pal.ON
	for n in ["normal", "hover", "pressed", "disabled"]: b.add_theme_stylebox_override(n, plate(kind, n))
	match kind:
		"soft", "pay": fg = Pal.CREAM
		"quiet": fg = Pal.MUTED
		"wait": fg = Pal.FAINT
	var ring := flat(Color(0, 0, 0, 0), 8, Pal.CREAM); ring.draw_center = false; ring.set_border_width_all(2); ring.set_expand_margin_all(3.0 if kind == "go" else 0.0); b.add_theme_stylebox_override("focus", ring)
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: b.add_theme_color_override(n, fg if kind != "quiet" or n == "font_color" else Pal.CREAM)
	b.add_theme_color_override("font_disabled_color", Pal.FAINT)


## The body of a button in one of its states. Made once, and shared.
static var _plates := {}
static func plate(kind: String, state := "normal") -> Plate:
	var id := kind + state; if not _plates.has(id): _plates[id] = body(kind, state)
	return _plates[id]
static func body(kind: String, state := "normal") -> Plate:
	var s := Plate.new(); s.shade = 0; s.radius = 7; s.pad(14, 6); s.up = Color(1, 1, 1, 0.0); s.frame = Color.TRANSPARENT; s.bg = Color.TRANSPARENT
	match kind:
		"go":
			s.bg = Color("ffd067") if state == "hover" else Color("d99a2e") if state == "pressed" else Color("f4b540"); s.frame = Color("ffe3a0") if state != "pressed" else Color("b57f24"); s.up = Color(1.0, 0.97, 0.80, 0.42 if state != "pressed" else 0.0); s.down = Color(0.62, 0.32, 0.02, 0.30); s.shade = 5 if state != "pressed" else 0; s.shadow = Color(0.0, 0.0, 0.02, 0.38)
		"soft": s.bg = Pal.HOVER if state == "hover" else Pal.PANEL if state == "pressed" else Color("243157"); s.frame = Pal.GOLD if state == "hover" else Color("586899"); s.up = Color(0.72, 0.82, 1.0, 0.11 if state != "pressed" else 0.0)
		"pay": s.bg = Color("4a5488") if state == "hover" else Color("262f56") if state == "pressed" else Color("36406f"); s.frame = Pal.EMBER if state == "hover" else Pal.GOLD; s.up = Color(1.0, 0.86, 0.55, 0.20 if state != "pressed" else 0.0)        # you can pay, one of several on the page
		"quiet": if state != "normal": s.bg = Color(0.75, 0.84, 1.0, 0.09)
		"wait": s.bg = Color(0.04, 0.06, 0.12, 0.45); s.frame = Color(Pal.LINE, 0.55)
	if state == "disabled": s.bg = Color("171f36"); s.frame = Color("333f63"); s.up = Color(1, 1, 1, 0); s.down = Color(0, 0, 0, 0); s.shade = 0
	return s


## Light that falls on the upper part of a plate, and shade at its foot.
static func light(ci: RID, r: Rect2, up: Color, down := Color(0, 0, 0, 0), share := 0.62) -> void:
	r = r.grow(-1.6); var m := r.position.y + r.size.y * share; var n := Color(up, 0.0); var o := Color(down, 0.0)
	if up.a > 0.0: RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x, m), Vector2(r.position.x, m)]), PackedColorArray([up, up, n, n]))
	if down.a > 0.0: m = r.end.y - r.size.y * share; RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([Vector2(r.position.x, m), Vector2(r.end.x, m), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([o, o, down, down]))


## A plate of deep blue in a thin edge, lit softly from above. Panels, tabs, cards and buttons are all made of it.
class Plate extends StyleBox:
	var bg := Color(Pal.PANEL, 0.985); var frame := Pal.GOLD_D; var shade := 18; var radius := 9; var up := Color(0.55, 0.68, 1.0, 0.10); var down := Color(0, 0, 0, 0); var shadow := Color(0.0, 0.01, 0.04, 0.50); var reach := 150.0; var thick := 1; var lip := Color(0, 0, 0, 0)        # lip: a fine bright line along the upper edge, for what stands out
	func pad(x: float, y: float) -> Plate: content_margin_left = x; content_margin_right = x; content_margin_top = y; content_margin_bottom = y; return self
	func _draw(ci: RID, r: Rect2) -> void:
		var s := Kit.flat(bg, radius)
		if shade > 0: s.shadow_color = shadow; s.shadow_size = shade; s.shadow_offset = Vector2(0, 4 if shade > 8 else 2)
		if bg.a > 0.0: s.draw(ci, r)
		if up.a > 0.0 or down.a > 0.0: Kit.light(ci, r, up, down, minf(0.62, reach / maxf(1.0, r.size.y)))
		if frame.a > 0.0: var e := Kit.flat(Color(0, 0, 0, 0), radius, frame); e.draw_center = false; e.set_border_width_all(thick); e.draw(ci, r)
		if lip.a > 0.0: var y := r.position.y + thick + 0.5; RenderingServer.canvas_item_add_line(ci, Vector2(r.position.x + radius, y), Vector2(r.end.x - radius, y), lip, 1.0)


## A lighter card with a gold edge: somebody stands on it on the first screen.
class Sheet extends StyleBox:
	var c := Kit.PAPER; var edge := Pal.GOLD; var seed_ := 1.0; var shade := 12
	func _draw(ci: RID, r: Rect2) -> void: var p := Plate.new(); p.bg = c; p.frame = edge; p.shade = shade; p.up = Color(0.62, 0.76, 1.0, 0.16); p._draw(ci, r)


## The look of everything that lies on top of the picture. over is for something you can click, under the mouse.
static func panel(over := false) -> Plate:
	var s := Plate.new()
	if over: s.bg = Color("202c50", 0.99); s.frame = Pal.GOLD
	return s


## A box that lies over the town: light, so that the town is seen through it a little. waits: gold round it, something can be collected.
static func over_town(hover: bool, waits := false) -> Plate:
	var s := Plate.new(); s.radius = 10; s.shade = 6; s.shadow = Color(0, 0, 0.03, 0.28); s.bg = Color(Pal.RAISED if hover else Pal.PAGE, 0.90 if hover else 0.80); s.frame = (Pal.EMBER if hover else Pal.GOLD) if waits else Pal.GOLD if hover else Color("7f8cb4", 0.55); s.up = Color(1.0, 0.82, 0.45, 0.20) if waits else Color(0.62, 0.76, 1.0, 0.10); s.lip = Color(1, 1, 1, 0.14); return s
static func tab(over: int) -> Plate: var s := Plate.new(); s.shade = 8; s.radius = 8; s.bg = Color(Pal.PANEL, 0.95) if over == 0 else Color(Pal.HOVER, 0.97); s.frame = Pal.GOLD_D if over == 0 else Pal.GOLD; return s


## How far something stands out from its page, from the lowest to the highest:
## "inset" is cut into a card, "off" is what you do not have yet, "card" is anything, "raised" is what comes first or what you have chosen, and "hot" is what waits for a click.
static func level(kind: String, px := 0.0, py := 0.0) -> Plate:
	var s := Plate.new(); s.radius = 8; s.shade = 0; s.pad(px, py)
	match kind:
		"inset": s.bg = Pal.INSET; s.frame = Color("2a3559"); s.up = Color(0, 0, 0, 0.30); s.reach = 14.0; s.radius = 7
		"off": s.bg = Color("151d35"); s.frame = Color(Pal.SOFT, 0.75); s.up = Color(0.6, 0.74, 1.0, 0.03)
		"raised": s.bg = Pal.RAISED; s.frame = Pal.GOLD; s.up = Color(0.66, 0.78, 1.0, 0.17); s.down = Color(0.02, 0.03, 0.10, 0.22); s.lip = Color(0.85, 0.91, 1.0, 0.24); s.shade = 9; s.shadow = Color(0, 0, 0.03, 0.42)
		"hot": s.bg = Color("37447a"); s.frame = Pal.EMBER; s.up = Color(1.0, 0.86, 0.55, 0.20); s.down = Color(0.02, 0.03, 0.10, 0.22); s.lip = Color(1.0, 0.94, 0.78, 0.35); s.shade = 10; s.shadow = Color(0, 0, 0.03, 0.42)
		_: s.bg = Pal.CARD; s.frame = Pal.SOFT; s.up = Color(0.60, 0.74, 1.0, 0.10); s.lip = Color(0.75, 0.84, 1.0, 0.13); s.shade = 5; s.shadow = Color(0, 0, 0.03, 0.30)
	return s


## A choice made of a whole card.
static func card(b: Button, on: bool) -> void:
	for n in ["normal", "hover", "pressed"]:
		var s := level("raised" if on else "card"); s.thick = 2 if on else 1; b.add_theme_stylebox_override(n, s)
		if not on: s.bg = Color("293764") if n == "hover" else Pal.PANEL if n == "pressed" else Pal.CARD; s.frame = Pal.GOLD if n == "hover" else Pal.LINE
	var ring := flat(Color(0, 0, 0, 0), 8, Pal.CREAM); ring.draw_center = false; ring.set_border_width_all(2); b.add_theme_stylebox_override("focus", ring)


static func tips() -> Theme:
	var t := Theme.new(); t.set_stylebox("panel", "TooltipPanel", flat(Color("0d1428"), 7, Pal.GOLD_D, 11, 6)); t.set_font("font", "TooltipLabel", sans()); t.set_font_size("font_size", "TooltipLabel", 14); t.set_color("font_color", "TooltipLabel", Pal.CREAM); return t


## A plain text button that lines up with the text around it.
static func link(s: String) -> Button:
	var b := button(s, "quiet"); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; b.custom_minimum_size.y = 0.0
	for n in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(n, flat(Color(1, 1, 1, 0), 6, Color.TRANSPARENT, 0, 4))
	return b


static func row(gap := 8) -> HBoxContainer: var h := HBoxContainer.new(); h.add_theme_constant_override("separation", gap); return h
static func col(gap := 8) -> VBoxContainer: var v := VBoxContainer.new(); v.add_theme_constant_override("separation", gap); return v
static func gap(w := 0, h := 0) -> Control: var c := Control.new(); c.custom_minimum_size = Vector2(w, h); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c
static func push() -> Control: var c := gap(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return c
static func rule() -> ColorRect: var r := ColorRect.new(); r.color = Pal.LINE; r.custom_minimum_size = Vector2(0, 1); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; return r
static func pad(c: Control, l: int, t: int, r: int, b: int) -> MarginContainer:
	var m := MarginContainer.new(); m.add_theme_constant_override("margin_left", l); m.add_theme_constant_override("margin_top", t); m.add_theme_constant_override("margin_right", r); m.add_theme_constant_override("margin_bottom", b); m.add_child(c); return m


## A button with a word on the left and its price on the right, so prices line up down a list. gold: the price is in gold, so a coin stands before it.
class Buy extends Button:
	var a := ""; var b := ""; var kind := ""; var gold := false
	func _init() -> void: custom_minimum_size = Vector2(162, 40); size_flags_vertical = SIZE_SHRINK_CENTER; mouse_default_cursor_shape = CURSOR_POINTING_HAND; put("", "", "wait")
	func put(word: String, cost: String, k: String, in_gold := false) -> void:
		if word == a and cost == b and k == kind and in_gold == gold: return
		if k != kind: Kit.paint(self, k); kind = k
		a = word; b = cost; gold = in_gold; queue_redraw()
	func _draw() -> void:
		var c := Pal.ON if kind == "go" else (Pal.CREAM if kind == "soft" else Pal.FAINT); var y := size.y / 2 + 5
		draw_string(Kit.sans(), Vector2(13, y), a, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c)
		if gold: Kit.priced(self, Vector2(size.x - 13, y), b, 14, c, 1.0 if kind != "wait" else 0.6)
		else: draw_string(Kit.sans(true), Vector2(0, y), b, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 13, 14, c)


## A small tick, so a choice is never shown by colour alone.
class Tick extends Control:
	func _init() -> void: custom_minimum_size = Vector2(16, 14); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func _draw() -> void: draw_polyline(PackedVector2Array([Vector2(2, 7), Vector2(6, 11), Vector2(14, 2)]), Pal.CREAM, 2.0, true)


## A thin progress line.
class Thin extends Control:
	var v := 0.0; var c := Pal.EMBER; var back := Pal.DEEP
	func _init(h := 3.0, col := Pal.EMBER) -> void: custom_minimum_size = Vector2(0, h); c = col; mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func put(x: float) -> void:
		x = clampf(x, 0, 1)
		if absf(x - v) > 0.002: v = x; queue_redraw()
	func _draw() -> void: var k := int(size.y / 2.0); draw_style_box(Kit.flat(back, k), Rect2(Vector2.ZERO, size)); if v > 0.0: draw_style_box(Kit.flat(c, k), Rect2(0, 0, maxf(size.y, size.x * v), size.y))


## Five points, the first one straight up.
static func star(m: Vector2, r: float, inner := 0.42) -> PackedVector2Array:
	var v := PackedVector2Array()
	for i in 10: v.append(m + Vector2.from_angle(-PI / 2 + i * TAU / 10) * (r if i % 2 == 0 else r * inner))
	return v


## A member's scarf, in their colour.
class Dot extends Control:
	var c := Color.WHITE; var z := 1.0
	func _init(col: Color, big := 1.0) -> void: c = col; z = big; custom_minimum_size = Vector2(12, 14) * z; mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func _draw() -> void:
		draw_set_transform(size / 2 + Vector2(0, 1), 0.0, Vector2(z, z)); draw_colored_polygon(PackedVector2Array([Vector2(-6, -4.6), Vector2(6, -4.6), Vector2(5.4, -1.6), Vector2(1.6, 2.2), Vector2(0, 6), Vector2(-1.6, 2.2), Vector2(-5.4, -1.6)]), c); draw_colored_polygon(PackedVector2Array([Vector2(-6, -4.6), Vector2(6, -4.6), Vector2(5.7, -2.9), Vector2(-5.7, -2.9)]), c.darkened(0.28))


## The small line icons on the bar.
class Icon extends Button:
	var kind := ""; var on := false; var mark := false; var word := ""; var main := false; var hue := Color(0, 0, 0, 0)        # main is for the one that matters most, hue for its own colour
	func _init(k: String, tip: String) -> void:
		kind = k; tooltip_text = tip; custom_minimum_size = Vector2(38, 32); size_flags_vertical = SIZE_SHRINK_CENTER; mouse_default_cursor_shape = CURSOR_POINTING_HAND
		var none := StyleBoxEmpty.new()
		for s in ["normal", "pressed"]: add_theme_stylebox_override(s, none)
		add_theme_stylebox_override("hover", Kit.flat(Color(0.75, 0.84, 1.0, 0.10), 8)); var ring := Kit.flat(Color(0, 0, 0, 0), 8, Pal.CREAM); ring.draw_center = false; add_theme_stylebox_override("focus", ring)
		mouse_entered.connect(queue_redraw); mouse_exited.connect(queue_redraw)
	func _draw() -> void:
		var c := hue if hue.a > 0.0 else Pal.EMBER if on else (Pal.CREAM if main else Pal.CREAM if is_hovered() else Pal.MUTED); var o := size / 2 - Vector2(0, 11 if word != "" else 0); var w := 1.7; var big := 1.25 if word != "" else 1.0
		if word != "": draw_string(Kit.sans(true), Vector2(0, size.y - 11), word, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Pal.EMBER if on else Pal.CREAM)
		draw_set_transform(o - o * big, 0.0, Vector2(big, big))
		match kind:
			"raid":        # two crossed swords
				for s: float in [-1.0, 1.0]:
					var q := func(x: float, y: float) -> Vector2: return o + Vector2(x * s, y)
					if s > 0: draw_line(q.call(-4.6, 4.6), q.call(8.4, -8.4), Pal.PANEL, 6.0)
					draw_colored_polygon(PackedVector2Array([q.call(-4.6, 2.9), q.call(6.6, -8.3), q.call(9.4, -9.4), q.call(8.3, -6.6), q.call(-2.9, 4.6)]), c); draw_line(q.call(-7.4, 1.6), q.call(-1.6, 7.4), c, 1.9, true); draw_line(q.call(-4.6, 4.6), q.call(-7.6, 7.6), c, 1.9, true); draw_circle(q.call(-8.2, 8.2), 1.5, c, true, -1, true)
			"yard":        # an arrow up, twice: what gets better
				for y: float in [-7.0, 0.6]: draw_polyline(PackedVector2Array([o + Vector2(-7.4, y + 7.2), o + Vector2(0, y), o + Vector2(7.4, y + 7.2)]), c, 2.6, true)
			"company":        # a banner
				draw_colored_polygon(PackedVector2Array([o + Vector2(-6.6, -9.4), o + Vector2(6.6, -9.4), o + Vector2(6.6, 9.2), o + Vector2(0, 4.6), o + Vector2(-6.6, 9.2)]), c); draw_line(o + Vector2(-9, -9.4), o + Vector2(9, -9.4), c, 2.2, true); draw_colored_polygon(Kit.star(o + Vector2(0, -2.2), 4.4, 0.45), Pal.PANEL)
			"gear":        # a helmet
				draw_colored_polygon(PackedVector2Array([o + Vector2(-7.4, 1), o + Vector2(-7, -4), o + Vector2(-4, -8.2), o + Vector2(0, -9.6), o + Vector2(4, -8.2), o + Vector2(7, -4), o + Vector2(7.4, 1), o + Vector2(7.4, 8.6), o + Vector2(2, 8.6), o + Vector2(2, 1.6), o + Vector2(-2, 1.6), o + Vector2(-2, 8.6), o + Vector2(-7.4, 8.6)]), c); draw_line(o + Vector2(-6.4, -0.8), o + Vector2(6.4, -0.8), Pal.PANEL, 1.8, true)
			"team":        # three of them
				for x: float in [-7.6, 7.6, 0.0]:
					var m := o + Vector2(x, 1.0 if x != 0 else 0.0); var z := 0.82 if x != 0 else 1.0; var v := PackedVector2Array(); for i in 13: v.append(m + Vector2(0, 8.6) + Vector2.from_angle(PI + i * PI / 12) * Vector2(5.6, 7.2) * z)
					if x == 0: draw_circle(m + Vector2(0, -3.4), 5.0, Pal.PANEL, true, -1, true); draw_circle(m + Vector2(0, 7.4), 7.6, Pal.PANEL, true, -1, true); draw_rect(Rect2(m + Vector2(-8, 8.8), Vector2(16, 7)), Pal.PANEL)
					draw_circle(m + Vector2(0, -3.4), 3.5 * z, c, true, -1, true); draw_colored_polygon(v, c)
			"goals":        # a badge with a tick
				draw_circle(o + Vector2(0, -2), 7.4, c, false, w, true); draw_polyline(PackedVector2Array([o + Vector2(-3.2, -2), o + Vector2(-0.8, 0.6), o + Vector2(3.6, -4.6)]), c, w, true); draw_polyline(PackedVector2Array([o + Vector2(-4.2, 4.6), o + Vector2(-5.6, 9.6), o + Vector2(-0.4, 7.4)]), c, w, true); draw_polyline(PackedVector2Array([o + Vector2(4.2, 4.6), o + Vector2(5.6, 9.6), o + Vector2(0.4, 7.4)]), c, w, true)
			"settings":
				for i in 3: var y := -5.0 + i * 5; draw_line(o + Vector2(-8, y), o + Vector2(8, y), c, 1.5, true); draw_circle(o + Vector2([3, -4, 1][i], y), 2.6, Pal.INK); draw_circle(o + Vector2([3, -4, 1][i], y), 2.2, c, true, -1, true)
			"fold": draw_polyline(PackedVector2Array([o + Vector2(-5, -2), o + Vector2(0, 3), o + Vector2(5, -2)] if not on else [o + Vector2(-5, 2), o + Vector2(0, -3), o + Vector2(5, 2)]), c if not on else Pal.MUTED, w, true)
			"close": draw_line(o + Vector2(-4, -4), o + Vector2(4, 4), c, w, true); draw_line(o + Vector2(4, -4), o + Vector2(-4, 4), c, w, true)
		draw_set_transform(Vector2.ZERO)
		if on and kind != "fold": draw_rect(Rect2(o.x - 9, size.y - 2, 18, 2) if word == "" else Rect2(0, 10, 2, size.y - 20), Pal.EMBER)
		if mark: draw_circle(o + Vector2(12, -9) if word == "" else Vector2(size.x - 14, 14), 3 if word == "" else 4, Pal.EMBER, true, -1, true)


## The suggested buy. It fills with gold as you earn, so waiting is visible.
class Pill extends Button:
	var v := 0.0; var a := ""; var b := ""; var cost := ""; var ready_ := false; var fs := 14; var held := -1.0
	func _init() -> void:
		custom_minimum_size = Vector2(376, 32); size_flags_vertical = SIZE_SHRINK_CENTER; mouse_default_cursor_shape = CURSOR_POINTING_HAND
		for s in ["normal", "pressed", "hover"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
		var ring := Kit.flat(Color(0, 0, 0, 0), 7, Pal.CREAM); ring.draw_center = false; add_theme_stylebox_override("focus", ring); mouse_entered.connect(queue_redraw); mouse_exited.connect(queue_redraw)
	func put(name_: String, what: String, price: String, share: float, can: bool) -> void:
		share = snappedf(clampf(share, 0, 1), 0.004)
		if name_ == a and what == b and price == cost and share == v and can == ready_: return
		a = name_; b = what; cost = price; v = share; ready_ = can; queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size); var px := 16.0 + (fs - 13) * 3.0
		if ready_: draw_style_box(Kit.plate("go", "hover" if is_hovered() else "normal"), r)
		else: draw_style_box(Kit.flat(Pal.PANEL, 7, Pal.LINE), r); draw_rect(Rect2(6, size.y - 4, (size.x - 12) * v, 2), Pal.EMBER)
		var c1 := Pal.ON if ready_ else Pal.CREAM; var c2 := Pal.ON_2 if ready_ else Pal.MUTED; var y := size.y / 2 + fs * 0.35
		var f := Kit.sans(true); var long := f.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if Phone.tall_ and px * 2.0 + long + f.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + fs * 1.4 + 10.0 > size.x:        # no room side by side: the price goes under the name
			draw_string(f, Vector2(12, 18), a, HORIZONTAL_ALIGNMENT_CENTER, size.x - 24.0, 13, c1); var in_ := f.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 18.0
			Kit.priced(self, Vector2((size.x + in_) / 2.0, 34), cost, 13, c1); return
		if Phone.tall_ and px * 2.0 + long + Kit.sans().get_string_size(b, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 8.0 + f.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + fs * 1.4 + 10.0 > size.x: c2 = Color(c2, 0.0)
		draw_string(Kit.sans(true), Vector2(px, y), a, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c1); var x := px + Kit.sans(true).get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 8
		draw_string(Kit.sans(), Vector2(x, y), b, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c2); Kit.priced(self, Vector2(size.x - px, y), cost, fs, c1)


## The gold corners of a panel: a second fine line inside its edge, brighter at each corner. Lies over its content and takes no clicks.
class Trim extends Control:
	func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE; resized.connect(queue_redraw)
	func _draw() -> void:
		var e := Kit.flat(Color(0, 0, 0, 0), 6, Color(Pal.GOLD, 0.20)); e.draw_center = false; draw_style_box(e, Rect2(Vector2(4, 4), size - Vector2(8, 8))); var on := Pal.GOLD_L; var off := Color(Pal.GOLD, 0.0); var mid := Pal.GOLD
		for sx in [0, 1]:
			for sy in [0, 1]:
				draw_set_transform(Vector2(size.x * sx, size.y * sy), 0.0, Vector2(1 - 2 * sx, 1 - 2 * sy)); var v := PackedVector2Array([Vector2(0.5, 46), Vector2(0.5, 9)]); var c := PackedColorArray([off, mid])
				for i in range(1, 6): v.append(Vector2(9, 9) + Vector2.from_angle(PI + i * PI / 12) * 8.5); c.append(on)
				v.append_array([Vector2(9, 0.5), Vector2(46, 0.5)]); c.append_array([mid, off]); draw_polyline_colors(v, c, 1.7, true); draw_colored_polygon(PackedVector2Array([Vector2(9, 5.6), Vector2(12.4, 9), Vector2(9, 12.4), Vector2(5.6, 9)]), mid)
		draw_set_transform(Vector2.ZERO)


## Twelve small stars in a row, one for each rider. lit of them are filled.
class Flourish extends Control:
	var lit := 12
	func _init(w: float, n := 12) -> void: custom_minimum_size = Vector2(w, 16); mouse_filter = MOUSE_FILTER_IGNORE; lit = n
	func _draw() -> void:
		for i in 12:
			var m := Vector2(8 + i * (size.x - 16) / 11.0, size.y / 2 + 0.5); var v := Kit.star(m, 5.6)
			if i < lit: draw_colored_polygon(v, Pal.GOLD_L)
			else: v.append(v[0]); draw_polyline(v, Color(Pal.FAINT, 0.7), 1.0, true)


## A step of stone for somebody to stand on.
class Ledge extends Control:
	func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		for r in 2:
			var h := size.y * (0.56 if r == 0 else 0.44); var y := 0.0 if r == 0 else size.y * 0.56; var c := Color("6f7ca3").darkened(0.34 * r); draw_rect(Rect2(0, y, size.x, h), c); draw_rect(Rect2(0, y, size.x, 1.6), Pal.GOLD if r == 0 else c.lightened(0.18)); draw_rect(Rect2(0, y + h - 1.2, size.x, 1.2), c.darkened(0.40)); var x := 30.0 + 34.0 * r; var i := 0
			while x < size.x - 10.0: draw_rect(Rect2(x, y + 2, 1.2, h - 3), c.darkened(0.32)); x += 58.0 + 26.0 * Pal.hash1(i * 3.1 + r); i += 1


## A small arrow to step through choices.
class Arrow extends Button:
	var d := 1
	func _init(way: int) -> void: d = way; custom_minimum_size = Vector2(34, 32) if not Phone.on else Vector2(44, 40); mouse_default_cursor_shape = CURSOR_POINTING_HAND; Kit.card(self, false); tooltip_text = "Next" if way > 0 else "Previous"
	func _draw() -> void: var m := size / 2; draw_polyline(PackedVector2Array([m + Vector2(-2.5 * d, -5), m + Vector2(3 * d, 0), m + Vector2(-2.5 * d, 5)]), Pal.CREAM if is_hovered() else Pal.MUTED, 1.9, true)


## The signs of the classes and of the raid gear: "bow", "staff", "shield" and "sword". Drawn in a box 32 wide and 32 high.
static func emblem(on: CanvasItem, kind: String, m: Vector2, k: float, c: Color) -> void:
	var p := func(a: Array) -> PackedVector2Array:
		var v := PackedVector2Array(); for i in range(0, a.size(), 2): v.append(m + Vector2(a[i], a[i + 1]) * k)
		return v
	var dark := c.darkened(0.55)
	match kind:
		"bow":
			var v := PackedVector2Array(); for i in 21: var a := lerpf(-1.28, 1.28, i / 20.0); v.append(m + (Vector2(-7.6, 0) + Vector2.from_angle(a) * Vector2(15.4, 13.8)).rotated(-PI / 4) * k)
			on.draw_polyline(v, c, 3.0 * k, true); on.draw_line(v[0], v[20], c, 1.2 * k, true); var q := Vector2.from_angle(-PI / 4) * k; var n := q.orthogonal()
			on.draw_line(m - q * 12.5, m + q * 9.5, c, 1.9 * k, true); on.draw_colored_polygon(PackedVector2Array([m + q * 15.6, m + q * 8.6 + n * 3.7, m + q * 8.6 - n * 3.7]), c)
			for i in 3: for s: float in [-1.0, 1.0]: on.draw_line(m - q * (8.6 + i * 2.2), m - q * (11.2 + i * 2.2) + n * 2.9 * s, c, 1.4 * k, true)
		"staff":
			on.draw_line(m + Vector2(-9.6, 13.4) * k, m + Vector2(3.4, -3.8) * k, c, 3.0 * k, true); on.draw_circle(m + Vector2(6.0, -7.2) * k, 4.3 * k, c, true, -1, true); on.draw_circle(m + Vector2(4.9, -8.4) * k, 1.3 * k, dark, true, -1, true)
			on.draw_arc(m + Vector2(6.0, -7.2) * k, 7.0 * k, PI * 0.12, PI * 1.38, 20, c, 1.9 * k, true)
			for s: Array in [[-7.6, -7.6, 3.9], [11.6, 5.6, 3.1]]: on.draw_colored_polygon(p.call([s[0], s[1] - s[2], s[0] + s[2] * 0.26, s[1] - s[2] * 0.26, s[0] + s[2], s[1], s[0] + s[2] * 0.26, s[1] + s[2] * 0.26, s[0], s[1] + s[2], s[0] - s[2] * 0.26, s[1] + s[2] * 0.26, s[0] - s[2], s[1], s[0] - s[2] * 0.26, s[1] - s[2] * 0.26]), c)
		"shield":
			on.draw_colored_polygon(p.call([0, -14, 4.6, -11.8, 11.4, -11, 11.6, -1.4, 9.6, 5.2, 5.8, 10, 0, 14, -5.8, 10, -9.6, 5.2, -11.6, -1.4, -11.4, -11, -4.6, -11.8]), c)
			on.draw_line(m + Vector2(0, -10.6) * k, m + Vector2(0, 10.2) * k, dark, 2.6 * k, true); on.draw_line(m + Vector2(-8.4, -3.2) * k, m + Vector2(8.4, -3.2) * k, dark, 2.6 * k, true)
		"sword":
			on.draw_colored_polygon(p.call([13.6, -13.6, 12.4, -7.8, -2.8, 7.0, -7.0, 2.8, 7.8, -12.4]), c); on.draw_line(m + Vector2(-8.6, -1.4) * k, m + Vector2(1.4, 8.6) * k, c, 3.0 * k, true)
			on.draw_line(m + Vector2(-4.6, 4.6) * k, m + Vector2(-10.6, 10.6) * k, c, 2.8 * k, true); on.draw_circle(m + Vector2(-11.8, 11.8) * k, 2.4 * k, c, true, -1, true); on.draw_line(m + Vector2(-3.4, 3.4) * k, m + Vector2(9.6, -9.6) * k, dark, 1.0 * k, true)


## An emblem as a thing of its own.
class Mark extends Control:
	var kind := ""; var c := Color.WHITE; var k := 1.0
	func _init(what: String, col: Color, z := 24.0) -> void: kind = what; c = col; k = z / 32.0; custom_minimum_size = Vector2(z, z); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func _draw() -> void: Kit.emblem(self, kind, size / 2, k, c)


## A small heap of gold coins: what gold looks like.
class Bundle extends Control:
	var z := 1.0
	func _init(big := 1.0) -> void: z = big; custom_minimum_size = Vector2(44, 34) * z; mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(z, z)); draw_circle(Vector2(22, 30), 3, Color(0, 0, 0, 0))
		for q: Array in [[9.5, 30.0, 3], [34.0, 30.0, 4]]:        # two stacks behind
			for i in int(q[2]): var m := Vector2(q[0], q[1] - i * 4.2); _disc(m)
		Kit.coin(self, Vector2(21.5, 20.5), 12.6)
	func _disc(m: Vector2) -> void:
		var v := PackedVector2Array(); var w := PackedVector2Array(); for i in 20: var d := Vector2.from_angle(i * TAU / 20) * Vector2(9.0, 3.5); v.append(m + d + Vector2(0, 1.6 if d.y > 0 else -1.6)); w.append(m + d + Vector2(0, -1.6))
		draw_colored_polygon(v, Color("a8701e")); draw_colored_polygon(w, Color("f8c65a")); w.append(w[0]); draw_polyline(w, Color("7d5113", 0.8), 0.8, true)


## Somebody's face, small, like a photograph in a frame of their own colour. There is room for the widest hat.
class Face extends Control:
	func _init(m: Dictionary, z := 44.0) -> void:
		custom_minimum_size = Vector2(z, z); mouse_filter = MOUSE_FILTER_IGNORE; clip_contents = true; size_flags_vertical = SIZE_SHRINK_CENTER; var k := z / 20.6; var p := Person.Portrait.new(Vector2(z, z), k, Vector2(z * 0.485, 33.6 * k)); add_child(p); p.show_person(Person.new().setup(m.name, m.cloak, m.flame, m.get("i", 0), m.get("look", {}))); p.who.lamp.visible = false; var c: Color = m.flame; var frame := Control.new(); frame.set_anchors_preset(PRESET_FULL_RECT); frame.mouse_filter = MOUSE_FILTER_IGNORE; add_child(frame)
		draw.connect(func() -> void: draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([Color("35508a"), Color("35508a"), Color("86a6cf"), Color("86a6cf")])))
		frame.draw.connect(func() -> void: frame.draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), Pal.INK, false, 2.0); frame.draw_rect(Rect2(Vector2(0.75, 0.75), size - Vector2(1.5, 1.5)), c.lerp(Pal.GOLD, 0.35), false, 1.5))
