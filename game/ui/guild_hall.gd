class_name GuildHall extends HBoxContainer
## The tab Hall of the Clan page: six buildings everybody donates to, and beside them who has donated lately.
## It is built once. After that only the words and bars that have changed are.

const GAP := 12.0
var page: GuildPage; var hall: Hall; var u: Dictionary
var cards: Array[Card] = []; var total: Label; var parts: Control; var log_: GuildLog


func setup(p: GuildPage, room: Vector2) -> void:
	page = p; hall = p.hall; u = p.u; add_theme_constant_override("separation", int(GAP) + 2); var tall := clampf(floorf((room.y - GAP) / 2.0), 150.0, 400.0); var side := 250.0 if room.x < 980.0 else clampf(room.x * 0.27, 270.0, 360.0)
	if Phone.tall_:
		_upright(room); _watch(); return
	var grid := PageBits.Tiles.new(3, tall, GAP); add_child(grid); var all: Array[Control] = []; var wide := floorf((room.x - side - GAP * 3.0 - 2.0) / 3.0)
	for k in Hall.N: var c := Card.new(self, k, Vector2(wide, tall)); cards.append(c); all.append(c)
	grid.put(all); add_child(_side(Vector2(side, tall * 2.0 + GAP))); _watch()


func _upright(room: Vector2) -> void:
	var v := Kit.col(10); add_child(GuildBits.scroll(page.panels, v))
	var h := Kit.row(8); v.add_child(h); h.add_child(Kit.text(u.together, 20, Pal.CREAM, "serif")); h.add_child(Kit.push()); total = Kit.text("", 16, GuildBits.YOU, "bold"); h.add_child(GuildBits.middle(total))
	parts = Kit.row(8); h.add_child(parts); GuildBits.told(parts, GuildBits.YOU, u.yours_part); GuildBits.told(parts, GuildBits.THEY, u.others_part)
	var grid := GridContainer.new(); grid.columns = 2 if room.x >= 640 else 1; grid.add_theme_constant_override("h_separation", 10); grid.add_theme_constant_override("v_separation", 10); v.add_child(grid)
	for k in Hall.N:
		var c := Card.new(self, k, Vector2.ZERO); cards.append(c); grid.add_child(GuildBits.wide(c))
	log_ = GuildLog.new(page, u.lately_hall, u.quiet_hall, ["gave", "built"]); v.add_child(GuildBits.pane(log_))


func _watch() -> void:
	hall.raised.connect(_raised); var up := hall.fresh(); hall.shown()
	for k: int in up: cards[k].rise.call_deferred(up.size() < 3)


## How far the hall is, and the last donations.
func _side(z: Vector2) -> Control:
	var v := Kit.col(int(GAP)); v.custom_minimum_size = z; var a := Kit.col(4); v.add_child(GuildBits.pane(a, 14, 8)); var h := Kit.row(8); a.add_child(h); h.add_child(Kit.text(u.together, 16, Pal.CREAM, "bold")); h.add_child(Kit.push()); total = Kit.text("", 16, GuildBits.YOU, "bold"); h.add_child(total)
	parts = Kit.row(8); a.add_child(parts); GuildBits.told(parts, GuildBits.YOU, u.yours_part); parts.add_child(Kit.gap(6)); GuildBits.told(parts, GuildBits.THEY, u.others_part)
	log_ = GuildLog.new(page, u.lately_hall, u.quiet_hall, ["gave", "built"]); var box := GuildBits.pane(log_, 14, 9); box.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(box); return v


func _raised(k: int) -> void: if is_inside_tree() and not is_queued_for_deletion(): hall.shown(); cards[k].refresh(); cards[k].rise()


## One donation. Main does it and plays the coin. False when there is no gold for it, or when the building has a new level, so that a held button stops there.
func donate(k: int) -> bool:
	if not hall.can_pay(k): return false
	var was := hall.level(k); var gold := page.game.rules.bank; page.panels.wants.emit("donate", k)
	if hall.level(k) == was and page.game.rules.bank < gold: cards[k].pop()
	refresh(); return hall.level(k) == was and page.game.rules.bank < gold


func refresh(first := false) -> void:
	for c in cards: c.refresh(first)
	var n := hall.levels(); GuildBits.say(total, u.level_one if n == 1 else u.levels % n); parts.visible = not page.alone(); log_.refresh(first)


## The button: the word and the price. Held down it goes on, until a level is reached.
class Give extends Button:
	signal gave
	var word := ""; var cost := ""; var can := false; var near := 0.0; var held := -1.0; var ran := false
	func _init(h: float, w: String) -> void: word = w; custom_minimum_size = Vector2(0, h); mouse_default_cursor_shape = CURSOR_POINTING_HAND; Kit.paint(self, "wait"); button_down.connect(func() -> void: held = 0.0; ran = false; if not Phone.on: gave.emit()); button_up.connect(func() -> void: held = -1.0); if Phone.on: pressed.connect(func() -> void: if not ran: gave.emit())        # there a tap counts when the finger leaves: it may be about to scroll
	func put(price: String, ok: bool, share: float) -> void:
		share = snappedf(clampf(share, 0.0, 1.0), 0.01); if price == cost and ok == can and share == near: return
		if ok != can: Kit.paint(self, "pay" if ok else "wait")
		cost = price; can = ok; near = share; queue_redraw()
	func _process(d: float) -> void:
		if held < 0.0: return
		if not is_visible_in_tree(): held = -1.0; return
		held += minf(d, 0.1); if held > 0.45: held -= 0.16; ran = true; gave.emit()
	func _draw() -> void:
		var c := Pal.CREAM if can else Pal.MUTED; var y := size.y / 2 + 5.5; draw_string(Kit.sans(true), Vector2(13, y), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, c); Kit.priced(self, Vector2(size.x - 13, y), cost, 15, c, 1.0 if can else 0.7)
		if not can: draw_rect(Rect2(5, size.y - 5, size.x - 10, 2), Pal.DEEP); draw_rect(Rect2(5, size.y - 5, (size.x - 10) * near, 2), GuildBits.YOU)


## One building: what it gives everybody now and next, who has given how much, and the button.
class Card extends PanelContainer:
	var tab: GuildHall; var hall: Hall; var k := 0; var big := true; var low := false; var glow := 0.0; var version := -1; var last := -1
	var thumb: Thumb; var level: Label; var now_: Label; var next: Label; var bar: GuildBits.Shares; var share: Control; var you: Label; var they: Control; var others: Label; var give: Give; var full: Control; var plate: Up
	func _init(of: GuildHall, n: int, z: Vector2) -> void:
		tab = of; hall = of.hall; k = n; var pic_h := z.y - 180.0 - (0.0 if of.page.alone() else 24.0); big = pic_h >= 60.0; low = z.y < 200.0; clip_contents = true; mouse_filter = MOUSE_FILTER_PASS; set_process(false); _look(); var u := of.u; var v := Kit.col(0); add_child(v); var px := 12 if big else 10; var pic: String = Hall.data.buildings[k].pic
		var t := RaidBits.short(Kit.text(Hall.name_(k), 17 if big else 15, Pal.CREAM, "bold")); t.size_flags_horizontal = SIZE_EXPAND_FILL; level = Kit.text("", 14, GuildBits.YOU, "bold"); level.size_flags_vertical = SIZE_SHRINK_CENTER; now_ = Kit.wrap("", 15 if big else 14, Pal.CREAM); next = Kit.wrap("", 14, Pal.MUTED); for l: Label in [now_, next]: l.add_theme_constant_override("line_spacing", -3)
		var w := Kit.col(0); w.size_flags_vertical = SIZE_EXPAND_FILL; var h := Kit.row(9)
		if Phone.tall_:
			low = false; thumb = Thumb.new(pic, Vector2(78, 62)); thumb.radius = 5.0
			var top := Kit.row(10); w.add_child(top); top.add_child(GuildBits.middle(thumb)); var info := Kit.col(0); top.add_child(GuildBits.wide(info)); h.add_child(t); h.add_child(level); info.add_child(h)
			t.add_theme_font_size_override("font_size", 17); info.add_child(now_); info.add_child(next); w.add_child(Kit.gap(0, 6))
		elif big: thumb = Thumb.new(pic, Vector2(z.x - 2.0, minf(pic_h, 200.0))); thumb.radius = 6.0; thumb.round_bottom = false; v.add_child(thumb); h.add_child(t); h.add_child(level); w.add_child(h); w.add_child(Kit.gap(0, 3))
		else: thumb = Thumb.new(pic, Vector2(52, 39)); thumb.radius = 4.0; h.add_child(thumb); h.add_child(GuildBits.wide(GuildBits.pair(t, level))); w.add_child(h); w.add_child(Kit.gap(0, 4 if not low else 2))
		v.add_child(Kit.pad(w, px, 8 if not low else 7, px, px if not low else 8)); (v.get_child(-1) as Control).size_flags_vertical = SIZE_EXPAND_FILL
		if not Phone.tall_: w.add_child(now_); w.add_child(next)
		w.add_child(PageBits.down()); bar = GuildBits.Shares.new(20.0 if not low else 18.0); w.add_child(bar)
		share = Kit.row(6); share.custom_minimum_size.y = 24; w.add_child(share); you = GuildBits.told(share, GuildBits.YOU); share.add_child(Kit.gap(6)); they = Kit.row(6); share.add_child(they); others = GuildBits.told(they, GuildBits.THEY); w.add_child(Kit.gap(0, 5))
		var tall := 48.0 if Phone.tall_ else 42.0 if Phone.on else 38.0 if big else 34.0 if not low else 32.0; give = Give.new(tall, u.donate); give.gave.connect(_give); w.add_child(give); full = PageBits.mark(u.full, true); full.custom_minimum_size.y = tall; w.add_child(full); PageBits.through(v); plate = Up.new(self, z); add_child(plate)
	func _look() -> void: var s := PageBits.lit(1, 1, Pal.CARD.lerp(Color("4a5f9c"), glow * 0.6), Pal.LINE.lerp(Color("ffe2a0"), glow)); add_theme_stylebox_override("panel", s)
	func _give() -> void: if not tab.donate(k): give.held = -1.0
	func refresh(first := false) -> void:
		var g := hall.state(); var top := hall.full(k)
		if version != g.version or first:
			version = g.version; var l := hall.level(k); var u := tab.u; var n := hall.need(k); var a := hall.mine(k); var b := hall.others(k); var one := tab.page.alone() and b == 0
			GuildBits.say(level, u.level % l if l > 0 else "" if big else str(u.nothing)); level.add_theme_color_override("font_color", GuildBits.YOU if l > 0 else Pal.FAINT); GuildBits.say(now_, hall.now_(k)); now_.visible = l > 0 or big; now_.add_theme_color_override("font_color", Pal.CREAM if l > 0 else Pal.FAINT); GuildBits.say(next, hall.then_(k)); next.visible = not top; give.visible = not top; full.visible = top; bar.visible = not top
			bar.put(a / float(n), b / float(n), u.of % [a + b, n], first or not motion() or l != last); GuildBits.say(you, u.you_gave % a); GuildBits.say(others, u.others_gave % b); share.visible = not top and not low and not one
			tooltip_text = u.tip_full % Hall.name_(k) if top else u.tip % [l + 1, n]; last = l
		if not top: var p := hall.price(k); give.put(Kit.cost(p), hall.can_pay(k), hall.game.rules.bank / p)
	func motion() -> bool: return tab.page.motion()
	## Your donation lands on the bar.
	func pop() -> void:
		if not motion(): return
		bar.flash = 1.0; bar.set_process(true); var l := RaidBits.shade(Kit.text("+1", 20, GuildBits.YOU, "bold")); add_child(l); l.top_level = true; var at := bar.get_global_rect(); l.global_position = Vector2(at.position.x + clampf(at.size.x * bar.a_to, 8.0, at.size.x - 24.0), at.position.y - 24.0)
		var t := l.create_tween().set_parallel(); t.tween_property(l, "global_position:y", at.position.y - 54.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT); t.tween_property(l, "modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN); t.chain().tween_callback(l.queue_free)
	## A new level: the card lights up and says what everybody has now.
	func rise(tell := true) -> void:
		give.held = -1.0; if tell: tab.page.panels.wants.emit("sound", "cheer"); plate.say(hall.level(k), hall.now_(k), motion())
		if motion(): glow = 1.0; set_process(true); thumb.pivot_offset = thumb.size * Vector2(0.5, 1.0); thumb.scale = Vector2.ONE * 1.12; thumb.create_tween().tween_property(thumb, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	func _process(d: float) -> void: glow = maxf(0.0, glow - d * 0.9); thumb.hot = glow; _look(); if glow <= 0.0: set_process(false)


## Lies over a card for a moment when its building has a new level. The button stays free, and so does a large picture.
class Up extends Control:
	var a: Label; var b: Label; var c: Label; var way: Tween; var card: Card; var turn := 0.0; var top := 0.0; var foot := 0.0
	func _init(of: Card, z: Vector2) -> void:
		card = of; visible = false; mouse_filter = MOUSE_FILTER_IGNORE; clip_contents = true; top = of.thumb.custom_minimum_size.y + 1.0 if of.big else 1.0; foot = of.give.custom_minimum_size.y + (14.0 if of.big else 11.0); var v := Kit.col(-2 if not of.big else 0); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.set_anchors_preset(PRESET_FULL_RECT); v.offset_left = 8; v.offset_right = -8; v.offset_top = top; v.offset_bottom = -foot; v.mouse_filter = MOUSE_FILTER_IGNORE; add_child(v)
		a = PageBits.centred(Kit.text("", 32 if of.big else 26, GuildBits.YOU, "serif")); b = PageBits.centred(RaidBits.short(Kit.text("", 14, Pal.CREAM))); c = PageBits.centred(Kit.wrap("", 18 if of.big else 16, Color.WHITE, "bold")); c.custom_minimum_size.x = 0 if Phone.tall_ else z.x - 24.0; for l: Label in [a, b, c]: v.add_child(l)
	func say(l: int, s: String, motion: bool) -> void:
		var u := card.tab.u; a.text = u.level % l; b.text = u.up_alone if card.tab.page.alone() else u.up; b.visible = not card.tab.page.alone(); c.text = s; visible = true; modulate.a = 1.0; if way: way.kill()
		way = create_tween(); if motion: modulate.a = 0.0; way.tween_property(self, "modulate:a", 1.0, 0.12); a.pivot_offset = Vector2(card.size.x / 2.0 - 8.0, 20); a.scale = Vector2.ONE * 1.5; a.create_tween().tween_property(a, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		way.tween_interval(2.4); if motion: way.tween_property(self, "modulate:a", 0.0, 0.4)
		way.tween_callback(hide)
	func _process(d: float) -> void: if visible and card.motion(): turn += d * 0.25; queue_redraw()
	func _draw() -> void:
		var z := Vector2(size.x, size.y - foot - top); draw_set_transform(Vector2(0, top)); draw_style_box(Kit.flat(Color("223a78"), 6, GuildBits.YOU), Rect2(Vector2.ZERO, z)); var m := z * Vector2(0.5, 0.42); var far := z.length()
		for i in 12: var q := turn + i * TAU / 12.0; var p := Geometry2D.intersect_polygons(PackedVector2Array([m, m + Vector2.from_angle(q) * far, m + Vector2.from_angle(q + 0.24) * far]), PackedVector2Array([Vector2(2, 2), Vector2(z.x - 2, 2), z - Vector2(2, 2), Vector2(2, z.y - 2)])); if not p.is_empty(): draw_colored_polygon(p[0], Color(1.0, 0.9, 0.6, 0.07))
