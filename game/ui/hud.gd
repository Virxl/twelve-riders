class_name Hud
## What is always on screen in the full window: the bar on top, the quests, and the sign on the treasure chest. All words are in hud.json.

static var words: Dictionary = Phone.read("res://ui/hud.json")


static func _bare(b: Button) -> void:
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for s in ["normal", "pressed", "hover", "disabled"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	var ring := Kit.flat(Color(0, 0, 0, 0), 5, Pal.CREAM); ring.draw_center = false; b.add_theme_stylebox_override("focus", ring)
	for s: Signal in [b.mouse_entered, b.mouse_exited]: s.connect(b.queue_redraw)


## The small jobs: how many wait and what they pay, or how long until the next one. There is always something about to happen.
class Job extends Button:
	var a := ""; var b := ""; var v := 0.0; var n := 0; var small := false
	func _init(strip := false) -> void: small = strip; Hud._bare(self); size_flags_vertical = SIZE_SHRINK_CENTER; custom_minimum_size = Vector2(212, 32) if small else Vector2(176, 56)
	func put(g: Game) -> void:
		var tip: String = Hud.words.job_help % int(g.rules.shift_room); if tip != tooltip_text: tooltip_text = tip
		var r := g.rules; var c := int(r.charges); var left := (1.0 - fmod(r.charges, 1.0)) * Rules.JOB_HERE / g.job_speed(); var pays := Kit.cash(r.rate() * Rules.JOB_PAYS * r.shift_factor); var w := Hud.words
		var one: String = w.job if c < 2 else w.jobs % c; var two: String = (w.each % pays if c > 1 else "+" + pays) if c > 0 else w.wait % Game.span(ceilf(left)); var x := snappedf(1.0 if c > 0 else fmod(r.charges, 1.0), 0.004)
		if one == a and two == b and x == v and c == n: return
		a = one; b = two; v = x; n = c; mouse_default_cursor_shape = CURSOR_POINTING_HAND if n > 0 else CURSOR_ARROW; queue_redraw()
	func _draw() -> void:
		var yes := n > 0; draw_style_box(Kit.over_town(yes and is_hovered(), yes), Rect2(Vector2.ZERO, size)); var rad := 9.0 if small else 15.0; var m := Vector2(rad + 12, size.y / 2)
		draw_circle(m, rad, Pal.DEEP, true, -1, true); draw_arc(m, rad, 0, TAU, 40, Pal.LINE, 2.4, true); draw_arc(m, rad, -PI / 2, -PI / 2 + TAU * v, 48, Pal.EMBER, 2.8, true); var k := rad / 15.0
		if yes: Kit.coin(self, m, 9.0 * k)
		else: draw_line(m, m + Vector2(0, -8) * k, Pal.MUTED, 1.8, true); draw_line(m, m + Vector2(5.4, 3) * k, Pal.MUTED, 1.8, true)
		var x := m.x + rad + 11; var c1 := Pal.CREAM if yes else Pal.MUTED; var c2 := Pal.EMBER if yes else Pal.MUTED
		if small: draw_string(Kit.sans(true), Vector2(x, size.y / 2 + 5), a, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c1); draw_string(Kit.sans(), Vector2(0, size.y / 2 + 5), b, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 10, 14, c2); return
		draw_string(Kit.sans(true), Vector2(x, 24), a, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, c1); draw_string(Kit.sans(), Vector2(x, 43), b, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c2)


## The sign over the strongbox: it can always be clicked, and this is what a click earns.
class Tap extends Button:
	var worth := ""; var big := false; var t := 0.0; var motion := true; var tip := 38.0
	func _init() -> void: Hud._bare(self); focus_mode = FOCUS_NONE; size = Vector2(76, 26)
	func put(s: String, first_: bool) -> void:
		if first_: s = Hud.words.tap
		if s == worth and first_ == big: return
		worth = s; big = first_; size = Vector2(44.0 + Kit.sans(true).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18 if big else 14).x, 34 if big else 27); queue_redraw()
	func _process(d: float) -> void: if visible and big and motion: t += d; queue_redraw()
	func _draw() -> void:
		var o := Vector2(0, -3.0 - 3.0 * sin(t * 4.0)) if big else Vector2.ZERO; draw_set_transform(o); var hot := is_hovered() or big; var x := clampf(tip, 12.0, size.x - 12.0); var edge := Pal.EMBER if hot else Pal.GOLD
		draw_style_box(Kit.flat(Color(Pal.PANEL, 0.96), 6, edge), Rect2(Vector2.ZERO, size)); draw_colored_polygon(PackedVector2Array([Vector2(x - 6, size.y - 1), Vector2(x + 6, size.y - 1), Vector2(x, size.y + 6)]), edge); draw_colored_polygon(PackedVector2Array([Vector2(x - 4.4, size.y - 1.4), Vector2(x + 4.4, size.y - 1.4), Vector2(x, size.y + 4.2)]), Pal.PANEL)
		Hud.hand(self, Vector2(17, size.y / 2), 0.95, Pal.CREAM); draw_string(Kit.sans(true), Vector2(31, size.y / 2 + (6 if big else 5)), worth, HORIZONTAL_ALIGNMENT_LEFT, -1, 18 if big else 14, Pal.EMBER if hot else Pal.CREAM)


## The X on the corner of a page.
class Close extends Button:
	func _init() -> void: Hud._bare(self); focus_mode = FOCUS_NONE; size = Vector2(38, 38); tooltip_text = Hud.words.close
	func _draw() -> void:
		var m := size / 2; draw_circle(m, 18.0, Color("33457f") if is_hovered() else Color("1b2546"), true, -1, true); draw_arc(m, 17.0, 0, TAU, 44, Pal.GOLD, 1.6, true); for x: float in [-1.0, 1.0]: draw_line(m + Vector2(-5.5 * x, -5.5), m + Vector2(5.5 * x, 5.5), Pal.CREAM, 2.6, true)


## A pointing hand, as the mouse pointer shows it. About 16 high.
static func hand(on: CanvasItem, m: Vector2, k: float, c: Color) -> void:
	var v := PackedVector2Array()
	for q: Array in [[-2.6, -8], [-0.6, -8], [-0.6, -2], [1.4, -2.4], [1.6, -1.6], [3.4, -2], [3.8, -1.2], [5.4, -1.2], [6, 0], [5.8, 4.4], [4.6, 8], [-2.2, 8], [-5.8, 2.2], [-5.2, 0.8], [-2.6, 2.6]]: v.append(m + Vector2(q[0], q[1]) * k)
	on.draw_colored_polygon(v, c)
	for x: float in [0.6, 2.6]: on.draw_line(m + Vector2(x, 0.6) * k, m + Vector2(x, 4.2) * k, Pal.PANEL, 0.9 * k)


## Coins that fly from where they were earned to your cash.
class Coins extends Control:
	var all: Array[Dictionary] = []
	func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE; set_process(false)
	func fly(from: Vector2, to: Vector2, many: int) -> void:
		for i in many: all.append({t = -0.035 * i, a = from + Vector2(randf_range(-26, 26), randf_range(-8, 8)), b = to, up = randf_range(60, 190), side = randf_range(-90, 90)})
		set_process(true)
	func _process(d: float) -> void:
		for c in all: c.t += d / 0.75
		all.assign(all.filter(func(c: Dictionary) -> bool: return c.t < 1.0)); queue_redraw(); if all.is_empty(): set_process(false)
	func _draw() -> void:
		for c in all:
			if c.t < 0.0: continue
			var u: float = c.t * c.t * (3.0 - 2.0 * c.t); var p: Vector2 = (c.a as Vector2).lerp(c.b, u) + Vector2(c.side * sin(PI * u), -c.up * sin(PI * u) * (1.0 - u)); var squeeze := absf(cos(c.t * 11.0)) * 0.75 + 0.25
			draw_set_transform(p, 0.0, Vector2(squeeze, 1.0)); Kit.coin(self, Vector2.ZERO, 7.5); draw_set_transform(Vector2.ZERO)


## The bar on top of the window: who you are, your rank, your gold and what comes in, and the settings.
class Bar extends Control:
	static var TALL := 48.0 if Phone.on else 56.0
	const LOW := 56.0        # on a phone held upright: the gold with what comes in under it, and the picture without the name
	var stack: Control; var upright := false
	var game: Game; var cash := Kit.text("0", 36, Color("fff0c8"), "serif"); var rate := Kit.text("", 18, Pal.EMBER, "bold"); var purse := Kit.row(9); var who := Button.new(); var badge := PrestigePage.Mine.new(); var settings: Kit.Icon; var was := ""; var shut := false        # shut: the x of a page stands in the corner
	func setup(g: Game) -> void:
		game = g; mouse_filter = MOUSE_FILTER_STOP; Hud._bare(who); who.focus_mode = FOCUS_NONE; who.tooltip_text = Hud.words.class_page.change; who.position = Vector2(8, 0 if Phone.on else 4); add_child(who); add_child(badge); badge.position.y = 2 if Phone.on else 6; badge.visible = false
		purse.add_child(Kit.Bundle.new(1.0)); purse.add_child(cash); purse.add_child(rate); add_child(purse); for c: Control in [cash, rate]: c.size_flags_vertical = SIZE_SHRINK_CENTER
		settings = Kit.Icon.new("settings", Phone.word("Settings  (6)")); settings.focus_mode = FOCUS_NONE; settings.scale = Vector2(1.2, 1.2); settings.size = settings.custom_minimum_size; add_child(settings); resized.connect(_fit)
	## Turned from one way to the other the same things stand in another order.
	func turn() -> void:
		if upright == Phone.tall_: return
		upright = Phone.tall_; if stack == null: stack = Kit.col(-7); stack.size_flags_vertical = SIZE_SHRINK_CENTER; purse.add_child(stack)
		var to: Control = stack if upright else purse
		for c: Control in [cash, rate]: c.get_parent().remove_child(c); to.add_child(c); c.size_flags_vertical = SIZE_SHRINK_CENTER
		cash.add_theme_font_size_override("font_size", 28 if upright else 36); rate.add_theme_font_size_override("font_size", 14 if upright else 18); was = ""
	func _fit() -> void:
		if upright: var y := Phone.edge.y; who.position = Vector2(8, y + 4); badge.position = Vector2(60, y + 6); purse.position = Vector2(110.0 if badge.visible else 66.0, y + 1); purse.size = Vector2(0, 54); settings.position = Vector2(size.x - 54.0, y + 8); return
		settings.position = Vector2(size.x - 60.0, 9); if Phone.on: settings.position = Vector2(size.x - Phone.edge.z - (106.0 if shut else 54.0), 5); who.position = Vector2(Phone.edge.x + 8.0, 0 if Phone.on else 4); badge.position.y = 2 if Phone.on else 6
		purse.position = Vector2(who.position.x + who.size.x + (58.0 if badge.visible else 16.0), 2 if Phone.on else 6); purse.size = Vector2(0, 44); badge.position.x = who.position.x + who.size.x + 6.0
	## Where the free part of the bar begins: right of the gold, and always the same while the numbers run.
	func end() -> float: return purse.position.x + maxf(350.0, purse.size.x) + 18.0
	func put(g: Game) -> void:
		var f := g.feature("collection"); var title: String = str(f.call("title")) if f and f.has_method("title") else ""; var had := badge.visible; badge.put(g); var key := "%s %s" % [g.me, title]; if key == was: if had != badge.visible: _fit()
		if key == was: return
		was = key; for c in who.get_children(): who.remove_child(c); c.queue_free()
		var m: Dictionary = g.members()[0]; m.i = 0; who.add_child(Kit.Face.new(m, 46)); (who.get_child(0) as Control).position = Vector2(3, 1); (who.get_child(0) as Control).size = Vector2(46, 46)
		var name_: String = str(g.me.name) if g.me.name != "" else "You"; var under: String = title if title != "" else g.role_name(g.me.role); var wide := 0.0
		if upright: who.size = Vector2(52, 48); who.queue_redraw(); _fit(); return
		for q: Array in [[name_, 16, Pal.CREAM, "bold", 3], [under, 14, PageBits.GOLD if title != "" else Pal.MUTED, "sans", 24]]: var l := Kit.text(q[0], q[1], q[2], q[3]); l.position = Vector2(58, q[4]); who.add_child(l); wide = maxf(wide, l.get_minimum_size().x)
		for l: Node in who.get_children().slice(1): (l as Label).clip_text = true; (l as Label).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; (l as Label).size = Vector2(minf(wide, 170.0) + 2.0, 22)
		who.size = Vector2(66.0 + minf(wide, 170.0), 48); who.queue_redraw(); _fit()
	func _draw() -> void:
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([Color("24315a"), Color("24315a"), Color("18213e"), Color("18213e")])); draw_rect(Rect2(0, size.y - 1, size.x, 1), Color(Pal.GOLD, 0.75))
