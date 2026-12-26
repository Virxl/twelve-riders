class_name LogPage extends VBoxContainer
## The collection log. On top how much has been found and the next milestone. At the left the pages, by group; at the right the chosen one: what is on it, and the reward for finding it all.

static var HEAD := 62.0 if not Phone.on else 48.0
const LEFT := 268.0
const FOOT := 60.0
static var at := ""                  # the page you looked at last
var log_: Collection
var panels: Panels
var room := Vector2.ZERO
var group := ""
var on := {}                         # the page that is shown
var new_: Array = []                 # what was new on it when you opened it
var head: Control
var groups: Array[Group] = []
var list: VBoxContainer
var edge: MarginContainer             # room beside the list for its scroll bar, when it needs one
var rows: Array[Row] = []
var board: VBoxContainer
var tiles: Array[Tile] = []
var foot: Foot
var open_sheet: Panels


func setup(c: Collection, p: Panels, z: Vector2) -> void:
	log_ = c; panels = p; room = z; add_theme_constant_override("separation", 10 if not Phone.on else 8)
	if Phone.tall_: _setup_tall(c, p, z); return
	head = Top.new(); head.setup(self); add_child(head)
	var h := Kit.row(14); add_child(h); var left := Kit.col(8); left.custom_minimum_size.x = LEFT; h.add_child(left); var tabs := Kit.row(4); left.add_child(tabs); var tall := room.y - HEAD - 10.0
	for g: Dictionary in c.data.groups:
		if not c.sets().any(func(s: Dictionary) -> bool: return s.group == g.id): continue
		var b := Group.new(g.id, g.name); b.pressed.connect(func() -> void: _first(b.id)); tabs.add_child(b); groups.append(b)
	list = Kit.col(2); var bar := p._scroll(list, tall - (42.0 if not Phone.on else 48.0)); bar.get_v_scroll_bar().custom_minimum_size.x = 5; edge = bar.get_child(0); left.add_child(bar)
	var right := PageBits.box(Kit.col(10), 16, 12); right.size_flags_horizontal = SIZE_EXPAND_FILL; right.custom_minimum_size.y = tall; h.add_child(right); board = right.get_child(0); _first("", true)


## Upright: progress and milestones on top, group tabs, full-width set list; tapping a set opens its detail sheet.
func _setup_tall(c: Collection, p: Panels, z: Vector2) -> void:
	var t := TopTall.new(); t.setup(self); head = t; add_child(t)
	var tabs := Kit.row(6); add_child(tabs)
	for g: Dictionary in c.data.groups:
		if not c.sets().any(func(s: Dictionary) -> bool: return s.group == g.id): continue
		var b := Group.new(g.id, g.name); b.custom_minimum_size.y = 44.0; b.pressed.connect(func() -> void: _first(b.id)); tabs.add_child(b); groups.append(b)
	list = Kit.col(6); var used := (136.0 if not c.titles().is_empty() else 96.0) + 44.0 + 24.0
	var bar := p._scroll(list, maxf(180.0, z.y - used)); bar.size_flags_vertical = SIZE_EXPAND_FILL; bar.get_v_scroll_bar().custom_minimum_size.x = 5; edge = bar.get_child(0); edge.add_theme_constant_override("margin_right", 6); add_child(bar)
	_first("", true, false)


## Where to begin: a page whose reward waits, then the one you looked at last, then one with something new, then the first that is not complete.
func _first(g: String, start := false, open_it := false) -> void:
	var all := log_.sets().filter(func(s: Dictionary) -> bool: return g == "" or s.group == g); var pick := {}
	for f: Callable in [func(s: Dictionary) -> bool: return log_.ready(s.id), func(s: Dictionary) -> bool: return start and s.id == at, log_.news, func(s: Dictionary) -> bool: return not log_.full(s)]:
		if pick.is_empty(): for s: Dictionary in all: if f.call(s): pick = s; break
	if pick.is_empty() and not all.is_empty(): pick = all[0]
	if not pick.is_empty(): show_set(pick, open_it)


func show_set(s: Dictionary, open_it := true) -> void:
	on = s; at = s.id; new_ = log_.seen(s)
	if s.group != group:
		group = s.group; rows.clear(); for c in list.get_children(): list.remove_child(c); c.queue_free()
		var of := log_.sets().filter(func(x: Dictionary) -> bool: return x.group == group); var tall := 52.0 if Phone.tall_ else clampf(floorf((room.y - HEAD - 52.0 + 2.0) / of.size()) - 2.0, 24.0 if not Phone.on else 44.0, 38.0 if not Phone.on else 46.0)
		if not Phone.tall_: edge.add_theme_constant_override("margin_right", 9 if of.size() * (tall + 2.0) - 2.0 > room.y - HEAD - 52.0 else 0)
		for x: Dictionary in of: var r := Row.new(); r.setup(x, tall); r.pressed.connect(func() -> void: show_set(x, true); panels.wants.emit("sound", "tick")); list.add_child(r); rows.append(r)
	if Phone.tall_:
		if open_it: _open_sheet()
		refresh(); return
	_board(); refresh()


func _open_sheet() -> void:
	if panels.pop == null: return
	panels.pop.sheet(str(on.name), str(on.about), _fill_sheet); open_sheet = panels.pop


func _fill_sheet(col: VBoxContainer, sheet: Panels) -> void:
	board = col; tiles.clear(); var wide := sheet.page.x; var tall := maxf(240.0, sheet.page.y - 160.0)
	if on.boss >= 0:
		var high := 128.0; var pic := RaidPic.new(log_.game.content.weeks[on.boss], on.boss, Vector2(wide, high), false, not log_.has(on.entries[0]), 0.0); col.add_child(pic); tall -= high + 10.0
	var cols := 3 if wide >= 600.0 else 2; var each := floorf((wide - 8.0 * (cols - 1) - 6.0) / cols); var high_t := 126.0
	var two: bool = on.entries.any(func(e: Dictionary) -> bool: return Tile.wide(e.name) > each - 10.0)
	var grid := GridContainer.new(); grid.columns = cols; grid.add_theme_constant_override("h_separation", 8); grid.add_theme_constant_override("v_separation", 8)
	for e: Dictionary in on.entries: var t := Tile.new(); t.setup(log_, e, Vector2(each, high_t), e.key in new_, two); grid.add_child(t); tiles.append(t)
	var rows_n := ceili(on.entries.size() / float(cols)); var need := rows_n * (high_t + 8.0) - 8.0
	var bar := sheet._scroll(grid, clampf(need, high_t, maxf(high_t, tall))); (bar.get_child(0) as MarginContainer).add_theme_constant_override("margin_right", 6 if need > tall else 0); col.add_child(bar)
	foot = Foot.new(); foot.setup(self); col.add_child(foot); sheet.live.append(refresh); refresh()


## The page itself: its name, the pictures, and the reward at the foot.
func _board() -> void:
	tiles.clear(); for c in board.get_children(): board.remove_child(c); c.queue_free()
	var wide := room.x - LEFT - 14.0 - 34.0; var tall := room.y - HEAD - 10.0 - 26.0 - FOOT - 10.0; var name_ := Kit.text(on.name, 22, Pal.CREAM, "serif"); var about := Kit.text(on.about, 14, Pal.MUTED); RaidBits.short(about)
	if on.boss >= 0 and tall > 270.0:        # the boss in its own country, a dark shape until it is beaten
		var high := clampf(tall - 180.0, 92.0, 440.0); var pic := RaidPic.new(log_.game.content.weeks[on.boss], on.boss, Vector2(wide, high), false, not log_.has(on.entries[0]), 330.0); var over := Kit.col(2); over.alignment = BoxContainer.ALIGNMENT_CENTER; over.position = Vector2(18, 0); over.size = Vector2(250, high); over.mouse_filter = MOUSE_FILTER_IGNORE
		about = Kit.wrap(on.about, 14, Pal.MUTED); about.custom_minimum_size.x = 250; name_.add_theme_font_size_override("font_size", 26); over.add_child(name_); over.add_child(about); pic.add_child(over); board.add_child(pic); tall -= high + 10.0
	else: var top := Kit.col(0); top.add_child(name_); top.add_child(about); board.add_child(top); tall -= 60.0
	var n: int = on.entries.size(); var cols := 0; var most := maxi(1, int((wide + 8.0) / 120.0)); var each := 0.0; var high := 0.0        # as many columns as make the tiles largest
	for k in range(1, mini(n, most) + 1): var h := minf(210.0, floorf((tall + 8.0) / ceili(n / float(k))) - 8.0); var w := minf(290.0, floorf((wide + 8.0) / k) - 8.0); if h >= 78.0 and w * h > each * high: cols = k; each = w; high = h
	if cols > 0: each = minf(400.0, floorf((wide + 8.0) / cols) - 8.0)
	else: cols = mini(n, most); high = 92.0; each = floorf((wide - 4.0) / cols) - 8.0
	var two: bool = high > 98.0 and on.entries.any(func(e: Dictionary) -> bool: return Tile.wide(e.name) > each - 10.0)
	var grid := GridContainer.new(); grid.columns = cols; grid.add_theme_constant_override("h_separation", 8); grid.add_theme_constant_override("v_separation", 8)
	for e: Dictionary in on.entries: var t := Tile.new(); t.setup(log_, e, Vector2(each, high), e.key in new_, two); grid.add_child(t); tiles.append(t)
	var bar := panels._scroll(grid, tall); bar.get_v_scroll_bar().custom_minimum_size.x = 5; (bar.get_child(0) as MarginContainer).add_theme_constant_override("margin_right", 0); bar.size_flags_vertical = SIZE_EXPAND_FILL; board.add_child(bar); foot = Foot.new(); foot.setup(self); board.add_child(foot)


func refresh() -> void:
	if on.is_empty(): return
	if log_.news(on):        # found while you look at it
		var late := log_.seen(on); new_.append_array(late)
		if Phone.tall_:
			for t in tiles: if is_instance_valid(t) and t.e.key in late: t.fresh = true; t.flash()
		elif on.boss >= 0 and on.entries[0].key in late: _board()
		else: for t in tiles: if t.e.key in late: t.fresh = true; t.flash()
	if is_instance_valid(head): head.call("show_")
	if is_instance_valid(foot): foot.show_()
	for t in tiles: if is_instance_valid(t): t.show_()
	for r in rows: if is_instance_valid(r): r.put(log_, r.s.id == on.id)
	for g in groups: if is_instance_valid(g): g.put(g.id == group, log_.sets().any(func(s: Dictionary) -> bool: return s.group == g.id and log_.ready(s.id)))


func collect(id_: String) -> void:
	if not log_.collect(id_): return
	Phone.buzz("good"); panels.wants.emit("sound", "goal"); panels.wants.emit("save", null); refresh()
	if id_ == on.id and is_instance_valid(foot): foot.flash()
	elif is_instance_valid(head): head.call("flash")


# ---- the pieces

## A group of pages.
class Group extends Button:
	var id := ""; var on := false; var mark := false
	func _init(k: String, s: String) -> void: id = k; text = s; custom_minimum_size = Vector2(0, Phone.tall(34.0, 40.0)); size_flags_horizontal = SIZE_EXPAND_FILL; mouse_default_cursor_shape = CURSOR_POINTING_HAND; add_theme_font_override("font", Kit.sans(true)); add_theme_font_size_override("font_size", 14); _look()
	func _look() -> void:
		for n in ["normal", "hover", "pressed"]: add_theme_stylebox_override(n, Kit.flat(Pal.HOVER if on else Color(0.75, 0.84, 1.0, 0.12 if n == "hover" else 0.05), 7, Pal.GOLD if on else Pal.LINE, 4, 4))
		for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: add_theme_color_override(n, Pal.CREAM if on or n == "font_hover_color" else Pal.MUTED)
		var ring := Kit.flat(Color(0, 0, 0, 0), 7, Pal.CREAM); ring.draw_center = false; add_theme_stylebox_override("focus", ring)
	func put(active: bool, m: bool) -> void:
		if active != on: on = active; _look()
		if m != mark: mark = m; queue_redraw()
	func _draw() -> void: if mark: draw_circle(Vector2(size.x - 8, 8), 3.5, Pal.EMBER, true, -1, true)


## One page in the list: its name and how much of it you have. A tick when it is complete.
class Row extends Button:
	var s := {}; var on := false; var n := -1; var waits := false; var news := false
	func setup(of: Dictionary, tall: float) -> void:
		s = of; custom_minimum_size = Vector2(0, tall); size_flags_horizontal = SIZE_EXPAND_FILL; mouse_default_cursor_shape = CURSOR_POINTING_HAND; for q in ["normal", "hover", "pressed"]: add_theme_stylebox_override(q, StyleBoxEmpty.new())
		var ring := Kit.flat(Color(0, 0, 0, 0), 6, Pal.CREAM); ring.draw_center = false; add_theme_stylebox_override("focus", ring); mouse_entered.connect(queue_redraw); mouse_exited.connect(queue_redraw)
	func put(c: Collection, active: bool) -> void:
		var x := [active, c.count(s), c.ready(s.id), c.news(s)]; if x == [on, n, waits, news]: return
		on = x[0]; n = x[1]; waits = x[2]; news = x[3]; queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size); var most: int = s.entries.size(); var done := n >= most; var y := size.y / 2 + 5.0
		draw_style_box(Kit.flat(Pal.HOVER if on else Color("22305a") if is_hovered() else Color(Pal.CARD, 0.65), 6, Pal.GOLD if on else Color.TRANSPARENT), r)
		draw_string(Kit.sans(on), Vector2(12, y), s.name, HORIZONTAL_ALIGNMENT_LEFT, size.x - 66.0, 14, Pal.GOOD if done else Pal.CREAM if on or n > 0 else Pal.MUTED); var x := size.x - 12.0
		if done: draw_polyline(PackedVector2Array([Vector2(x - 12, y - 5), Vector2(x - 8, y - 1), Vector2(x, y - 10)]), Pal.GOOD, 2.0, true); x -= 22.0
		else: var w := "%d/%d" % [n, most]; var z := Kit.sans().get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x; draw_string(Kit.sans(), Vector2(x - z, y), w, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.CREAM if on else Pal.FAINT); x -= z + 10.0
		if waits or news: draw_circle(Vector2(x, size.y / 2), 3.5, Pal.EMBER if waits else Pal.BEST, true, -1, true)


## One thing: its picture, its name, and below that how to get it or how often you have. A dark shape while it is missing.
class Tile extends Control:
	var log_: Collection; var e := {}; var has := false; var fresh := false; var says := ""; var lines: PackedStringArray; var pic: LogIcon; var shine := 0.0; var over := false
	func setup(c: Collection, of: Dictionary, z: Vector2, new_: bool, two: bool) -> void:
		log_ = c; e = of; fresh = new_; custom_minimum_size = z; mouse_filter = MOUSE_FILTER_PASS; set_process(false); lines = _broken(e.name, z.x - 10.0) if two else PackedStringArray([e.name]); var high := z.y - (68.0 if two else 50.0); pic = LogIcon.new(_what(), Vector2(minf(z.x - 20.0, high * 1.5), high), true); pic.position = Vector2((z.x - pic.size.x) / 2.0, 7.0); add_child(pic); mouse_entered.connect(func() -> void: over = true; queue_redraw()); mouse_exited.connect(func() -> void: over = false; queue_redraw())
	static func wide(s: String) -> float: return Kit.sans(true).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	## A long name on two lines, cut where they come out most alike.
	static func _broken(s: String, z: float) -> PackedStringArray:
		if wide(s) <= z: return [s]
		var w := s.split(" "); var best: PackedStringArray = [s]; var least := INF
		for i in range(1, w.size()): var a := " ".join(w.slice(0, i)); var b := " ".join(w.slice(i)); var x := maxf(wide(a), wide(b)); if x < least: least = x; best = [a, b]
		return best
	func _what() -> String:
		match e.kind:
			"beat": return "boss:%d" % e.n
			"item", "mat": return "gear:" + e.id
			"quest", "chest": return "find:" + e.id
			"fest": return "find:fest_" + e.id
			"open": return "s%d" % e.n
			"hall": return str(GuildState.data.buildings[e.n].pic)
		return e.kind
	func show_() -> void:
		var h := log_.has(e); var s := log_.short(e); if s == says and h == has: return
		if h != has: has = h; pic.put(not has)
		says = s; queue_redraw()
	func _get_tooltip(_at: Vector2) -> String: return "%s: %s\n%s" % [e.name, says, log_.where(e)]
	func flash() -> void: if log_.game.settings.motion: shine = 1.0; set_process(true)
	func _process(d: float) -> void: shine = maxf(0.0, shine - d / 0.9); queue_redraw(); if shine <= 0.0: set_process(false)
	func _line(s: String, y: float, bold: bool, c: Color) -> void:
		var z := size.x - 8.0; var f := Kit.sans(bold); var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x; if w <= z: draw_string(f, Vector2((size.x - w) / 2.0, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c); return
		while s.length() > 3 and f.get_string_size(s + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > z: s = s.left(-1)
		s = s.strip_edges() + "…"; draw_string(f, Vector2((size.x - f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x) / 2.0, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c)
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size); var s := Kit.level("card" if has else "off"); if over: s.frame = Pal.GOLD
		draw_style_box(s, r)
		if has: draw_texture_rect(Pal.glow_tex(), Rect2(size.x / 2 - 62, pic.position.y + pic.size.y / 2 - 44, 124, 88).intersection(r), false, Color(0.55, 0.70, 1.0, 0.28))
		for i in lines.size(): _line(lines[i], size.y - 25.0 - 17.0 * (lines.size() - 1 - i), true, Pal.CREAM if has else Pal.MUTED)
		_line(says, size.y - 8.0, false, Pal.GOOD if has else Pal.FAINT)
		if fresh: var w := Kit.sans(true).get_string_size(Collection.ui.new, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x; draw_style_box(Kit.flat(Pal.BEST, 5), Rect2(6, 6, w + 12, 20)); draw_string(Kit.sans(true), Vector2(12, 21), Collection.ui.new, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.INK)
		if shine > 0.0: draw_style_box(Kit.flat(Color(0.6, 0.8, 1.0, 0.45 * shine), 7), r)


## The foot of a page: what you get for all of it.
class Foot extends PanelContainer:
	var page: LogPage; var gives := Kit.text("", 16, Pal.GOLD_L, "bold"); var state := Kit.text("", 14, Pal.MUTED); var tick := Kit.Tick.new(); var go := Kit.button(Collection.ui.collect, "go", 16); var use := Kit.button("", "soft", 14); var was := []
	func setup(p: LogPage) -> void:
		page = p; custom_minimum_size.y = LogPage.FOOT; var h := Kit.row(10); add_child(h); var v := Kit.col(-1); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.size_flags_horizontal = SIZE_EXPAND_FILL; v.add_child(Kit.text(Collection.ui.reward, 14, Pal.MUTED)); RaidBits.short(gives); v.add_child(gives); h.add_child(v)
		tick.modulate = Pal.GOOD; h.add_child(tick); state.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(state); use.custom_minimum_size = Vector2(130, Phone.tall(36.0, 42.0)); go.custom_minimum_size = Vector2(130, Phone.tall(38.0, 42.0))
		for b: Button in [use, go]: b.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(b)
		go.pressed.connect(func() -> void: page.collect(page.on.id)); use.pressed.connect(func() -> void: page.log_.wear("" if page.log_.worn == page.on.id else page.on.id); page.panels.wants.emit("sound", "tick"); page.refresh())
	func show_() -> void:
		var c := page.log_; var s := page.on; var ready_ := c.ready(s.id); var got: bool = c.taken.has(s.id); var left: int = s.entries.size() - c.count(s); var x := [s.id, ready_, got, left, c.worn]; if x == was: return
		was = x; var u: Dictionary = Collection.ui; gives.text = "  ·  ".join(Collection.gives(s.id)); gives.tooltip_text = gives.text; go.visible = ready_; tick.visible = got; use.visible = got and c.titled(s.id); use.text = u.in_use if c.worn == s.id else u.use
		state.visible = not ready_ and not use.visible; state.text = u.received if got else u.left_one if left == 1 else u.left % left; state.add_theme_color_override("font_color", Pal.GOOD if got else Pal.MUTED); add_theme_stylebox_override("panel", Kit.level("hot" if ready_ else "inset", 14, 6))
	func flash() -> void: if page.log_.game.settings.motion: modulate = Color(1.7, 1.55, 1.2); create_tween().tween_property(self, "modulate", Color.WHITE, 0.9)


## How much of everything there is, the four milestones on the bar, what the next one gives, and the title you show.
class Top extends HBoxContainer:
	var page: LogPage; var sum := Kit.text("", 20, Pal.CREAM, "serif"); var bar := Bar.new(); var when := Kit.text("", 14, Pal.MUTED); var gives := Kit.text("", 14, Pal.GOLD_L, "bold"); var go := Kit.button(Collection.ui.collect, "go", 15); var pick := Kit.col(0); var title := PageBits.centred(Kit.text("", 15, Pal.CREAM, "bold")); var was := []
	func setup(p: LogPage) -> void:
		page = p; add_theme_constant_override("separation", 18); custom_minimum_size.y = LogPage.HEAD; var a := Kit.col(6 if not Phone.on else 0); a.alignment = ALIGNMENT_CENTER; a.size_flags_horizontal = SIZE_EXPAND_FILL; sum.mouse_filter = MOUSE_FILTER_PASS; a.add_child(sum); bar.page = p; a.add_child(bar); add_child(a)
		var b := Kit.col(0); b.alignment = ALIGNMENT_CENTER; b.custom_minimum_size.x = 210; b.add_child(when); b.add_child(gives); add_child(b); go.custom_minimum_size = Vector2(104, Phone.tall(36.0, 40.0)); go.size_flags_vertical = SIZE_SHRINK_CENTER; go.pressed.connect(func() -> void: page.collect("m%d" % page.log_.milestone())); add_child(go)
		pick.alignment = ALIGNMENT_CENTER; pick.add_child(PageBits.centred(Kit.text(Collection.ui.pick, 14, Pal.MUTED))); var h := Kit.row(4); title.custom_minimum_size.x = 158; title.size_flags_vertical = SIZE_SHRINK_CENTER; title.tooltip_text = Collection.ui.shown; title.mouse_filter = MOUSE_FILTER_PASS
		for way in [-1, 1]: var x := Kit.Arrow.new(way); x.pressed.connect(func() -> void: page.log_.turn(way); page.panels.wants.emit("sound", "tick"); page.refresh()); h.add_child(x)
		h.add_child(title); h.move_child(title, 1); pick.add_child(h); add_child(pick)
	func show_() -> void:
		var c := page.log_; var x := [c.serial, c.total_found(), c.total(), c.waiting()]; if x == was: return
		was = x; var u: Dictionary = Collection.ui; sum.text = u.count % [x[1], x[2]]; var b := c.bonuses(); sum.tooltip_text = u.bonus % "\n".join(b) if not b.is_empty() else u.bonus_none; bar.queue_redraw(); var m := c.milestone(); go.visible = m >= 0 and c.ready("m%d" % m)
		when.text = u.next % c.milestone_at(m) if m >= 0 else u.all; gives.text = "\n".join(Collection.gives("m%d" % m)) if m >= 0 else ""; gives.visible = m >= 0; pick.visible = not c.titles().is_empty(); title.text = c.title() if c.title() != "" else u.none
	func flash() -> void: if page.log_.game.settings.motion: modulate = Color(1.7, 1.55, 1.2); create_tween().tween_property(self, "modulate", Color.WHITE, 0.9)


## Upright summary card: count + Collect button, milestone bar, next milestone reward, and optional title picker.
class TopTall extends PanelContainer:
	var page: LogPage; var sum := Kit.text("", 18, Pal.CREAM, "serif"); var bar := Bar.new(); var when := Kit.text("", 14, Pal.MUTED); var gives := Kit.text("", 14, Pal.GOLD_L, "bold"); var go := Kit.button(Collection.ui.collect, "go", 15); var pick := Kit.row(6); var title := PageBits.centred(Kit.text("", 14, Pal.CREAM, "bold")); var was := []
	func setup(p: LogPage) -> void:
		page = p; add_theme_stylebox_override("panel", PageBits.lit(12, 10)); var v := Kit.col(6); add_child(v)
		var r1 := Kit.row(8); r1.add_child(sum); sum.size_flags_horizontal = SIZE_EXPAND_FILL; sum.size_flags_vertical = SIZE_SHRINK_CENTER; go.custom_minimum_size = Vector2(96, 44); go.pressed.connect(func() -> void: page.collect("m%d" % page.log_.milestone())); r1.add_child(go); v.add_child(r1)
		bar.page = p; v.add_child(bar)
		var r3 := Kit.row(8); r3.add_child(when); r3.add_child(Kit.push()); r3.add_child(gives); v.add_child(r3)
		pick.add_child(Kit.text(Collection.ui.pick, 14, Pal.MUTED)); (pick.get_child(0) as Control).size_flags_vertical = SIZE_SHRINK_CENTER; pick.add_child(Kit.push())
		var prev := Kit.Arrow.new(-1); prev.custom_minimum_size = Vector2(44, 44); prev.pressed.connect(func() -> void: page.log_.turn(-1); page.panels.wants.emit("sound", "tick"); page.refresh()); pick.add_child(prev)
		title.custom_minimum_size.x = 128; title.size_flags_vertical = SIZE_SHRINK_CENTER; RaidBits.short(title, 128); pick.add_child(title)
		var nxt := Kit.Arrow.new(1); nxt.custom_minimum_size = Vector2(44, 44); nxt.pressed.connect(func() -> void: page.log_.turn(1); page.panels.wants.emit("sound", "tick"); page.refresh()); pick.add_child(nxt)
		v.add_child(pick)
	func show_() -> void:
		var c := page.log_; var x := [c.serial, c.total_found(), c.total(), c.waiting(), c.title()]; if x == was: return
		was = x; var u: Dictionary = Collection.ui; sum.text = u.count % [x[1], x[2]]; bar.queue_redraw(); var m := c.milestone(); go.visible = m >= 0 and c.ready("m%d" % m)
		when.text = u.next % c.milestone_at(m) if m >= 0 else u.all; gives.text = ", ".join(Collection.gives("m%d" % m)) if m >= 0 else ""; gives.visible = m >= 0; pick.visible = not c.titles().is_empty(); title.text = c.title() if c.title() != "" else u.none
	func flash() -> void: if page.log_.game.settings.motion: modulate = Color(1.7, 1.55, 1.2); create_tween().tween_property(self, "modulate", Color.WHITE, 0.9)


class Bar extends Control:
	var page: LogPage
	func _init() -> void: custom_minimum_size = Vector2(0, 18); mouse_filter = MOUSE_FILTER_PASS
	func _x(i: int) -> float: return (size.x - 9.0) * page.log_.milestone_at(i) / maxf(1.0, page.log_.total())
	func _get_tooltip(at_: Vector2) -> String:
		for i in Collection.data.milestones.size(): if absf(at_.x - _x(i)) < 14.0: return "%s\n%s" % [Collection.ui.next % page.log_.milestone_at(i), "\n".join(Collection.gives("m%d" % i))]
		return ""
	func _draw() -> void:
		var c := page.log_; PageBits.bar(self, Rect2(0, 4, size.x, 10), c.total_found() / maxf(1.0, c.total()), Pal.GOLD)
		for i in Collection.data.milestones.size():        # a small diamond for each: grey, bright when it can be collected, green when it is yours
			var m := Vector2(_x(i), 9); var k := "m%d" % i; var col := Pal.GOOD if c.taken.has(k) else Pal.EMBER if c.ready(k) else Pal.FAINT
			for q: Array in [[9.0, Pal.INK], [6.5, col]]: draw_colored_polygon(PackedVector2Array([m - Vector2(0, q[0]), m + Vector2(q[0], 0), m + Vector2(0, q[0]), m - Vector2(q[0], 0)]), q[1])
