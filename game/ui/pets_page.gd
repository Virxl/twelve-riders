class_name PetsPage extends VBoxContainer
## The pets, a tab of the page Goals, and as its second part the expeditions (ui/trips_page.gd). A card for each: its picture, its level, what it gives, and one button to take it along. One you do not have is a dark shape, with how to get it.

static var HEAD := 50.0 if not Phone.on else 38.0
const LEAST := 150.0                 # how tall a card is, at the least and at the most
const MOST := 214.0
const WIDE := 290.0                  # and about how wide
static var part := 0                 # 1: the expeditions
var pets: Pets
var panels: Panels
var trips: Trips
var trips_: TripsPage                # made when somebody looks at it
var both: Array[GoalsPanel.Tab] = []
var mine: Array[Control] = []        # what belongs to the first part
var help_ := Kit.text(Trips.ui.help, 14, Pal.MUTED)
var grid := PageBits.Tiles.new(4, LEAST)
var cards: Array[Card] = []
var many := Kit.text("", 20, Pal.CREAM, "serif")
var sum := Kit.text("", 15, Pal.GOLD_L, "bold")
## The page Goals makes this one every time, and mostly nobody looks at it: then its parts are in nothing that would free them.
func _notification(what: int) -> void: if what == NOTIFICATION_PREDELETE: for c: Node in [grid, many, sum, help_]: if is_instance_valid(c) and c.get_parent() == null: c.free()


func setup(of: Pets, p: Panels, z: Vector2) -> void:
	pets = of; panels = p; add_theme_constant_override("separation", 10 if not Phone.tall_ else 8)
	var h := Kit.row(20 if not Phone.tall_ else 12); h.custom_minimum_size.y = 44.0 if Phone.tall_ else HEAD; add_child(h); _switch(h)
	var a := Kit.col(0); a.alignment = ALIGNMENT_CENTER; a.size_flags_horizontal = SIZE_EXPAND_FILL; if not Phone.tall_: a.add_child(many)
	var help := Kit.text(Pets.ui.help, 14, Pal.MUTED); RaidBits.short(help); help.tooltip_text = Pets.ui.help; a.add_child(help)
	sum.size_flags_vertical = SIZE_SHRINK_CENTER
	if Phone.tall_:
		var row1 := Kit.row(8); row1.add_child(many); many.size_flags_horizontal = SIZE_EXPAND_FILL
		sum.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; sum.size_flags_vertical = SIZE_SHRINK_CENTER; row1.add_child(sum)
		var top_info := Kit.col(2); top_info.add_child(row1)
		var wrap_help := Kit.wrap(Pets.ui.help, 14, Pal.MUTED); top_info.add_child(wrap_help)
		a.free(); add_child(top_info); move_child(top_info, 1 if not both.is_empty() else 0); h.visible = not both.is_empty()
		if not both.is_empty(): var pad_h := Kit.pad(h, 0, 0, 14, 0); h.reparent(pad_h); add_child(pad_h); move_child(pad_h, 0)
		grid.cols = 2 if z.x >= 640.0 else 1; grid.tall = 146.0
		var tall_ := z.y - (52.0 if not both.is_empty() else 0.0) - 66.0 - 8.0
		var bar := p._scroll(grid, maxf(160.0, tall_)); add_child(bar); mine = [top_info, bar]; bar.get_v_scroll_bar().custom_minimum_size.x = 5; bar.get_child(0).add_theme_constant_override("margin_right", 6)
		for q: Dictionary in Pets.all: var c := Card.new(); c.setup(self, q, grid.tall); cards.append(c)
		var list: Array[Control] = []; list.assign(cards); grid.put(list)
		if trips.open(): show_part(1 if trips.ask else part)
		else: refresh()
		return
	h.add_child(a); h.add_child(sum)
	grid.cols = clampi(int((z.x + 10.0) / WIDE), 2, 4); var rows := ceilf(Pets.all.size() / float(grid.cols)); var tall := z.y - HEAD - 10.0; grid.tall = clampf(floorf((tall - grid.gap * (rows - 1.0)) / rows), LEAST, MOST)
	var bar := p._scroll(grid, tall); add_child(bar); mine = [a, sum, bar]; bar.get_v_scroll_bar().custom_minimum_size.x = 5; bar.get_child(0).add_theme_constant_override("margin_right", 10 if rows * (grid.tall + grid.gap) - grid.gap > tall + 1.0 else 0)
	for q: Dictionary in Pets.all: var c := Card.new(); c.setup(self, q, grid.tall); cards.append(c)
	var list: Array[Control] = []; list.assign(cards); grid.put(list); if trips.open(): show_part(1 if trips.ask else part)
	else: refresh()


## Two words on the left, once there are expeditions.
func _switch(h: Control) -> void:
	trips = pets.game.feature("trips"); if not trips.open(): return
	for i in 2:
		var t := GoalsPanel.Tab.new([Trips.ui.pets, Trips.ui.tab][i], false); t.add_theme_font_size_override("font_size", 18 if not Phone.tall_ else 16); t.size_flags_vertical = SIZE_SHRINK_CENTER; if Phone.tall_: t.custom_minimum_size.y = 44.0; t.size_flags_horizontal = SIZE_EXPAND_FILL
		elif Phone.on: t.custom_minimum_size.y = HEAD
		h.add_child(t); t.pressed.connect(show_part.bind(i)); both.append(t)
	if Phone.tall_: return
	h.add_child(Kit.gap(4)); RaidBits.short(help_); help_.size_flags_horizontal = SIZE_EXPAND_FILL; help_.size_flags_vertical = SIZE_SHRINK_CENTER; help_.tooltip_text = Trips.ui.help; help_.mouse_filter = MOUSE_FILTER_PASS; h.add_child(help_)
func show_part(i: int) -> void:
	part = i; trips.ask = false; for k in 2: both[k].turn(k == i)
	for c in mine: c.visible = i == 0
	help_.visible = i == 1 and not Phone.tall_; if i == 1 and trips_ == null: trips_ = TripsPage.new(); add_child(trips_); trips_.setup(trips, panels, Vector2(panels.page.x if Phone.tall_ else panels.page.x - 10.0, panels.page.y - 108.0 if Phone.tall_ else grid.get_parent().get_parent().custom_minimum_size.y))
	if trips_: trips_.visible = i == 1
	refresh()


func refresh() -> void:
	if not both.is_empty():
		if trips.ask and part == 0: show_part(1); return        # the note about an expedition was clicked
		both[1].put(part == 0 and trips.mark("goals")); both[0].put(part == 1 and not pets.fresh.is_empty()); if part == 1: trips_.refresh(); return
	var s: String = Pets.ui.count % [pets.have.size(), Pets.all.size()]; if many.text != s: many.text = s
	s = Pets.ui.all % pets.sum(); if sum.text != s: sum.text = s
	for c in cards: c.show_()
	pets.fresh.clear()


func take(id_: String) -> void: pets.take(id_); panels.wants.emit("sound", "tick"); panels.wants.emit("save", null); refresh()


class Card extends Control:
	const SIDE := 12.0
	var page: PetsPage; var p := {}; var was := []; var says := ""; var level := ""; var new_ := false; var has := false; var on := false; var gone := false; var lines: PackedStringArray = []; var pic: Pet.Portrait; var meter := PageBits.Meter.new(8.0); var button := Kit.button(Pets.ui.take, "soft", 14)
	func setup(of: PetsPage, pet: Dictionary, tall: float) -> void:
		page = of; p = pet; mouse_filter = MOUSE_FILTER_PASS; pic = Pet.Portrait.new(p.id, Vector2(100, tall - SIDE * 2.0)); add_child(pic); add_child(meter); meter.motion = page.pets.game.settings.motion; add_child(button); button.pressed.connect(func() -> void: page.take(p.id)); resized.connect(_fit)
	func _left() -> float: return pic.size.x + SIDE * 2.0
	func _fit() -> void:
		if Phone.tall_:
			pic.position = Vector2(SIDE, SIDE); pic.size = Vector2(minf(104.0, size.y - SIDE * 2.0), size.y - SIDE * 2.0); var x := _left(); var w := size.x - x - SIDE
			button.size = Vector2(w, 44.0); button.position = Vector2(x, size.y - 44.0 - SIDE); meter.size = Vector2(w, 7); meter.position = Vector2(x, 53.0 if has else size.y - 42.0); lines = _broken(page.pets.how(p), w); queue_redraw(); return
		pic.position = Vector2(SIDE, SIDE); pic.size = Vector2(minf(size.y - SIDE * 2.0, roundf(size.x * 0.385)), size.y - SIDE * 2.0); var x := _left(); var w := size.x - x - SIDE; var tall := Phone.tall(34.0, 40.0); button.size = Vector2(w, tall); button.position = Vector2(x, size.y - tall - SIDE); meter.size = Vector2(w, 8); meter.position = Vector2(x, 62.0 if has else size.y - 42.0); lines = _broken(page.pets.how(p), w); queue_redraw()
	static func _broken(s: String, w: float) -> PackedStringArray:
		var out: PackedStringArray = []; var now_ := ""
		for q in s.split(" "):
			var next := q if now_ == "" else now_ + " " + q
			if now_ != "" and Kit.sans().get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x > w: out.append(now_); now_ = q
			else: now_ = next
		out.append(now_); return out
	func show_() -> void:
		var f := page.pets; var n := f.level(p.id); var c := mini(f.count(p), Pets.goal(p)); if f.fresh.has(p.id): new_ = true
		meter.put(f.share(p.id) if n > 0 else c / float(Pets.goal(p)), was.is_empty()); var x := [n, f.with == p.id, new_, c if n == 0 else 0, page.trips.away(p.id)]; if x == was: return
		has = n > 0; on = x[1]; gone = x[4]; was = x; pic.missing(not has); button.visible = has and not on and not gone; meter.tint(Pal.GOOD if n >= Pets.top() else Pal.GOLD if has else Pal.FAINT); meter.modulate.a = 1.0 if has else 0.8
		if has: level = Pets.ui.level % n; says = f.says(p)
		else: level = ""; says = f.latest(p) if Pets.find(p) else Pets.ui.of % [Goals.count(c), Goals.count(Pets.goal(p))]
		_fit()
	func _get_tooltip(_at: Vector2) -> String:
		var f := page.pets; var n := f.level(p.id); if n == 0: return "%s\n%s" % [f.tip(p), f.says(p, 1)]
		if n >= Pets.top(): return "%s\n%s" % [Pets.ui.full, f.says(p)]
		return Pets.ui.next_tip % [n + 1, Perks.about(f.left(p.id) * 60.0), f.says(p, n + 1)]
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size); var x := _left(); var w := size.x - x - SIDE; var mid := HORIZONTAL_ALIGNMENT_LEFT
		draw_style_box(Kit.level("raised" if on else "card" if has else "off"), r); var frame := Rect2(pic.position, pic.size); draw_style_box(Kit.flat(Color("31426f") if has else Color("10172b"), 7, Pal.GOLD_D if has else Color(Pal.LINE, 0.5)), frame)
		if has: draw_texture_rect(Pal.glow_tex(), frame.grow_individual(-2, -4, -2, 0), false, Color(0.62, 0.78, 1.0, 0.34)); draw_texture_rect(Pal.glow_tex(), Rect2(frame.position.x + 8.0, frame.get_center().y + minf(frame.size.x, frame.size.y) * 0.26, frame.size.x - 16.0, 26.0), false, Color(0.02, 0.03, 0.08, 0.75))
		draw_string(Kit.sans(true), Vector2(x, 30), p.name, mid, w, 17, Pal.CREAM if has else Pal.MUTED)
		if has:
			var sy := 78.0 if Phone.tall_ else 92.0
			draw_string(Kit.sans(), Vector2(x, 46 if Phone.tall_ else 51), level, mid, w, 14, Pal.MUTED); if page.pets.level(p.id) >= Pets.top(): draw_string(Kit.sans(), Vector2(x, 46 if Phone.tall_ else 51), Pets.ui.full, HORIZONTAL_ALIGNMENT_RIGHT, w, 14, Pal.GOOD)
			draw_string(Kit.sans(true), Vector2(x, sy), says, mid, w, 14, PageBits.GOLD)
			if gone: draw_string(Kit.sans(true), Vector2(x, size.y - SIDE - 12.0), Trips.ui.on_way, mid, w, 14, Pal.MUTED)
			elif on: var y := size.y - SIDE - 12.0; draw_polyline(PackedVector2Array([Vector2(x, y - 5), Vector2(x + 4, y - 1), Vector2(x + 12, y - 10)]), Pal.GOOD, 2.0, true); draw_string(Kit.sans(true), Vector2(x + 20, y), Pets.ui.with, mid, w - 20, 15, Pal.GOOD)
		else:
			for i in lines.size(): draw_string(Kit.sans(), Vector2(x, 54 + i * 19), lines[i], mid, w, 15, Pal.CREAM)
			draw_string(Kit.sans(), Vector2(x, size.y - SIDE - 4.0), says, mid, w, 14, Pal.FAINT)
		if new_: var z := Kit.sans(true).get_string_size(Pets.ui.new, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x; draw_style_box(Kit.flat(Pal.BEST, 5), Rect2(size.x - z - 20, 10, z + 12, 20)); draw_string(Kit.sans(true), Vector2(size.x - z - 14, 25), Pets.ui.new, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.INK)
