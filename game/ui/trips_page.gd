class_name TripsPage extends Control
## The expeditions, the second part of the tab Pets. On top the expeditions that can be on the way at the same time, below them the places. A click on a place shows it large: how long, who goes, what it brings, and one button to send them.

const GAP := 10.0
static var SLOT := 108.0 if not Phone.on else 104.0
const LEAST := 92.0                  # how tall a place is, at the least and at the most
const MOST := 190.0
var f: Trips
var panels: Panels
var slots: Array[Slot] = []
var tiles: Array[Place] = []
var grid := PageBits.Tiles.new(3, LEAST)
var main_ := Kit.col(int(GAP))       # both lists
var large: Large                     # one place, chosen
var large_sheet: Panels
var got := {}                        # slot: what has just been collected


func _notification(what: int) -> void: if what == NOTIFICATION_PREDELETE: for c: Node in [grid, main_]: if is_instance_valid(c) and c.get_parent() == null: c.free()


func setup(of: Trips, p: Panels, z: Vector2) -> void:
	f = of; panels = p; custom_minimum_size = z
	if Phone.tall_: _setup_tall(z); return
	add_child(main_); main_.size = z; main_.custom_minimum_size = z; var h := Kit.row(int(GAP)); main_.add_child(h)
	for i in f.out.size(): var s := Slot.new(); s.setup(self, i); h.add_child(s); slots.append(s)
	var tall := z.y - SLOT - GAP; grid.tall = clampf(floorf((tall - GAP) / 2.0), LEAST, MOST); var bar := p._scroll(grid, tall); bar.get_v_scroll_bar().custom_minimum_size.x = 5; main_.add_child(bar); bar.get_child(0).add_theme_constant_override("margin_right", 10 if grid.tall * 2.0 + GAP > tall + 1.0 else 0)
	for q: Dictionary in Trips.places: var t := Place.new(); t.setup(self, q); tiles.append(t)
	var list: Array[Control] = []; list.assign(tiles); grid.put(list); f.known.seen = true; refresh()


## Upright: stacked active slots above a 1- or 2-col lair grid; tapping a place opens the planner sheet.
func _setup_tall(z: Vector2) -> void:
	var v := Kit.col(8); v.size_flags_horizontal = SIZE_EXPAND_FILL
	var help := Kit.wrap(Trips.ui.help, 14, Pal.MUTED); v.add_child(help)
	var slot_grid := GridContainer.new(); slot_grid.columns = 2 if z.x >= 640.0 else 1; slot_grid.add_theme_constant_override("h_separation", 8); slot_grid.add_theme_constant_override("v_separation", 8); v.add_child(slot_grid)
	for i in f.out.size(): var s := Slot.new(); s.setup(self, i); slot_grid.add_child(s); slots.append(s)
	grid.cols = 3 if z.x >= 640.0 else 2 if z.x >= 440.0 else 1; grid.tall = 126.0
	for q: Dictionary in Trips.places: var t := Place.new(); t.setup(self, q); tiles.append(t)
	var list: Array[Control] = []; list.assign(tiles); grid.put(list); v.add_child(grid)
	var bar := panels._scroll(v, maxf(180.0, z.y)); bar.get_child(0).add_theme_constant_override("margin_right", 6); add_child(bar); bar.set_anchors_and_offsets_preset(PRESET_FULL_RECT); f.known.seen = true; refresh()


func refresh() -> void:
	for s in slots: if is_instance_valid(s): s.show_()
	for t in tiles: if is_instance_valid(t): t.show_()
	if is_instance_valid(large): large.show_()


func choose(p: Dictionary) -> void:
	if Phone.tall_ and panels.pop != null:
		if p.is_empty():
			if is_instance_valid(large_sheet): large_sheet.shut()
			_put_away(); refresh(); return
		if not panels.pop.closed.is_connected(_put_away): panels.pop.closed.connect(_put_away)
		panels.pop.sheet(str(p.name), "", func(col: VBoxContainer, sheet: Panels) -> void:
			large_sheet = sheet; var l := Large.new(); large = l; col.add_child(l); l.setup_tall(self, p, sheet.page); sheet.live.append(func() -> void: if is_instance_valid(l): l.show_()))
		return
	if large: large.queue_free(); remove_child(large); large = null
	main_.visible = p.is_empty(); if p.is_empty(): refresh(); return
	large = Large.new(); add_child(large); large.setup(self, p, custom_minimum_size)
## However the sheet was closed: pulled down, with the back button or by sending them off.
func _put_away() -> void: large = null; large_sheet = null
func collect(i: int) -> void:
	var x := f.collect(i); if x.is_empty(): return
	Phone.buzz("good"); got[i] = Trips.ui.got % f.says(x); panels.wants.emit("sound", "goal"); panels.wants.emit("save", null)
	if x.has("rare"):
		var map: bool = x.rare.id == "map"; var name_: String = Trips.ui.found_map % str(Trips.place(f.last[i].place).name) if map else Trips.ui.chest % Kit.num(x.rare.gold); got[i] += ", " + (Trips.ui.map if map else name_.left(1).to_lower() + name_.substr(1)); f._news(Trips.ui.found % name_, Trips.ui.found_line % int(Trips.data.map) if map else Trips.ui.found_more)
	refresh(); slots[i].flash()
func gone(ok: bool, i: int) -> void:
	if not ok: return
	got.erase(i); panels.wants.emit("sound", "tick"); panels.wants.emit("save", null); refresh()


# ---- pictures

## A place as a picture: painted once for each size and kept. pets stand in it.
class View extends TextureRect:
	static var made := {}
	var n := 0; var z := Vector2.ZERO; var land: SubViewport
	func _init(lair: int, size_: Vector2) -> void: n = lair; expand_mode = EXPAND_IGNORE_SIZE; stretch_mode = STRETCH_KEEP_ASPECT_COVERED; mouse_filter = MOUSE_FILTER_IGNORE; texture_filter = TEXTURE_FILTER_LINEAR; z = Vector2(snappedf(size_.x, 40.0), snappedf(size_.y, 20.0)).max(Vector2(80, 80))
	func _ready() -> void:
		var id_ := [n, z]; if made.has(id_): texture = made[id_]; return
		var h := z.y / RaidPic.TALL; var half := ceilf(z.x / 2.0 / h / 10.0) * 10.0; var y := roundf(z.y * 0.88); var fine := 2.0 if z.x < 700.0 else 1.5; land = SubViewport.new(); land.disable_3d = true; land.size = Vector2i(z * fine); var root := Node2D.new(); root.scale = Vector2.ONE * fine; land.add_child(root); add_child(land)
		if Lair.SKY.has(n): var sky := ColorRect.new(); var m := ShaderMaterial.new(); var u := 265.0 / y; sky.size = Vector2(z.x, y + 4.0); m.shader = load("res://shaders/vista.gdshader"); m.set_shader_parameter("motion", 0.0); m.set_shader_parameter("land", Lair.SKY[n]); m.set_shader_parameter("size", sky.size * u); m.set_shader_parameter("origin", Vector2(300 + 90 * (n % 5), 170)); m.set_shader_parameter("moon", Vector2(-900, 100)); sky.material = m; root.add_child(sky)
		var lair := Lair.of(Lair.key(n, half, 0.0, 55.0, z.y < 150.0)); var back := MeshInstance2D.new(); back.mesh = lair[0]; var air := Lair.Air.new(); var front := MeshInstance2D.new(); front.mesh = lair[1]; var over := Lair.Air.new()
		for q: Node2D in [back, air, front, over]: q.position = Vector2(z.x / 2.0, y); q.scale = Vector2.ONE * h; root.add_child(q)
		front.position.y = z.y + 1.0; air.put(lair[2], z.y < 150.0); over.put(lair[3], z.y < 150.0); land.render_target_update_mode = SubViewport.UPDATE_ONCE; texture = land.get_texture(); if DisplayServer.get_name() == "headless": return
		await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
		if not is_instance_valid(land): return
		var im := land.get_texture().get_image(); if im == null or im.is_empty(): return
		if made.size() > 24: made.clear()
		texture = ImageTexture.create_from_image(im); made[id_] = texture; land.queue_free()


static func word(on: CanvasItem, at: Vector2, s: String, z: int, c: Color, bold := false, w := -1.0, right := false) -> void:
	on.draw_string_outline(Kit.sans(bold), at, s, HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT, w, z, 4, Color(0.03, 0.05, 0.11, 0.85)); on.draw_string(Kit.sans(bold), at, s, HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT, w, z, c)
static func wide(s: String, z: int, bold := false) -> float: return Kit.sans(bold).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x


# ---- one expedition

class Slot extends Control:
	const SIDE := 12.0
	var page: TripsPage; var i := 0; var state := ""; var title := ""; var line := ""; var small := ""; var who := []; var pics: Array[Pet.Portrait] = []; var meter := PageBits.Meter.new(8.0); var button := Kit.button("", "go", 15); var shine := 0.0
	func setup(of: TripsPage, k: int) -> void:
		page = of; i = k; custom_minimum_size.y = TripsPage.SLOT; size_flags_horizontal = SIZE_EXPAND_FILL; mouse_filter = MOUSE_FILTER_PASS; add_child(meter); meter.motion = page.f.game.settings.motion; add_child(button); button.pressed.connect(_press); resized.connect(_fit); set_process(false)
	func _press() -> void:
		if page.f.ready(i): page.collect(i)
		else: page.gone(page.f.again(i), i)
	func _fit() -> void:
		var tall := Phone.tall(34.0, 40.0); button.size = Vector2(size.x - SIDE * 2.0, tall); button.position = Vector2(SIDE, size.y - tall - SIDE); meter.size = Vector2(size.x - SIDE * 2.0, 8); meter.position = Vector2(SIDE, size.y - 22.0)
		for k in pics.size(): pics[k].position = Vector2(size.x - 8.0 - (pics.size() - k) * 30.0, 8.0)
		queue_redraw()
	func show_() -> void:
		var f := page.f; var t: Dictionary = f.out[i]; var u: Dictionary = Trips.ui; var now_ := [state, title, line, small]; var team := []
		if not f.slot_open(i): var x := f.slot_needs(i); state = "shut"; title = u.slots[i]; line = x[2]; small = u.of % [x[0], x[1]]; meter.put(x[0] / float(maxi(1, x[1])), now_[0] == "")
		elif t.is_empty():
			state = "again" if f.can_again(i) else "free"; title = u.free if not f.home().is_empty() else u.nobody; line = page.got.get(i, u.choose); small = ""
			if state == "again": var s: String = u.again % [Trips.place(f.last[i].place).name, Trips.times[f.last[i].time].name]; if button.text != s: button.text = s
		else:
			var p := Trips.place(t.place); team = t.pets; title = p.name; line = f.says(f.pay(t)); state = "back" if t.left <= 0.0 else "way"; small = "" if t.left <= 0.0 else u.left % Game.span(t.left); var all := float(Trips.times[t.time].seconds); meter.put(1.0 - t.left / all, now_[0] != "way")
			if state == "back" and button.text != u.collect: button.text = u.collect
		if team != who:
			who = team.duplicate(); for c in pics: c.queue_free()
			pics.clear(); for q: String in who: var c := Pet.Portrait.new(q, Vector2(30, 30)); add_child(c); pics.append(c)
			_fit()
		if now_ == [state, title, line, small]: return
		if Phone.tall_: custom_minimum_size.y = 108.0 if state in ["back", "again"] else 60.0 if state == "free" else 96.0        # as much as is in it: the button needs its own line
		button.visible = state in ["back", "again"]; meter.visible = state in ["way", "shut"]; meter.tint(Pal.FAINT if state == "shut" else Pal.GOLD); if state != now_[0]: Kit.paint(button, "go" if state == "back" else "soft")
		tooltip_text = line if state == "again" or state == "free" else ""; queue_redraw()
	func flash() -> void: if page.f.game.settings.motion: shine = 1.0; set_process(true)
	func _process(d: float) -> void: shine = maxf(0.0, shine - d / 0.8); queue_redraw(); if shine <= 0.0: set_process(false)
	func room() -> float: return size.x - SIDE * 2.0
	func _draw() -> void:
		draw_style_box(Kit.level({back = "hot", way = "raised", shut = "off"}.get(state, "card")), Rect2(Vector2.ZERO, size)); var w := room()
		draw_string(Kit.sans(true), Vector2(SIDE, 26 if not Phone.on else 23), title, HORIZONTAL_ALIGNMENT_LEFT, w - pics.size() * 30.0, 16, Pal.MUTED if state == "shut" else Pal.CREAM); var z := 14; var s := Kit.cut(line, w, z)
		draw_string(Kit.sans(true), Vector2(SIDE, 49 if not Phone.on else 43), s, HORIZONTAL_ALIGNMENT_LEFT, w, z, PageBits.GOLD if state in ["back", "way"] or page.got.has(i) and state != "shut" else Pal.MUTED)
		if small != "": draw_string(Kit.sans(), Vector2(SIDE, size.y - 30.0), small, HORIZONTAL_ALIGNMENT_LEFT, w, 14, Pal.CREAM if state == "way" else Pal.FAINT)
		if shine > 0.0: draw_style_box(Kit.flat(Color(1.0, 0.78, 0.38, 0.40 * shine), 8, Color(1.0, 0.88, 0.60, shine)), Rect2(Vector2.ZERO, size))


# ---- one place in the list

class Place extends Button:
	var page: TripsPage; var p := {}; var view: View; var top := Control.new(); var mat_: GearIcon; var was := []; var open := false; var pics: Array[Pet.Portrait] = []; var pay := ""; var need := []; var clock := ""
	func setup(of: TripsPage, q: Dictionary) -> void:
		page = of; p = q; clip_contents = true; mouse_default_cursor_shape = CURSOR_POINTING_HAND; for s in ["normal", "hover", "pressed", "focus", "disabled"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
		view = View.new(int(p.lair), Vector2(360, 160) if not Phone.on else Vector2(280, 120)); view.set_anchors_preset(PRESET_FULL_RECT); add_child(view); top.set_anchors_preset(PRESET_FULL_RECT); top.mouse_filter = MOUSE_FILTER_IGNORE; top.draw.connect(_over); add_child(top)
		mat_ = GearIcon.new(p.mat, 26.0); top.add_child(mat_); for x: String in p.good: var c := Pet.Portrait.new(x, Vector2(30, 30)); top.add_child(c); pics.append(c)
		resized.connect(_fit); pressed.connect(func() -> void: page.choose(p)); for e: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited, button_down, button_up]: e.connect(top.queue_redraw)
	func _fit() -> void:
		mat_.position = Vector2(8, size.y - 32.0); mat_.size = Vector2(26, 26); for k in pics.size(): pics[k].position = Vector2(size.x - 6.0 - (pics.size() - k) * 30.0, size.y - 34.0)
		top.queue_redraw()
	func show_() -> void:
		var f := page.f; need = f.place_needs(p); open = f.place_open(p); pay = Trips.some(p.mat, f.many(p, f.time, f.team(p))); clock = Trips.times[f.time].name; var x := [open, need, pay, clock, f.maps.has(p.id), pics.map(func(c: Pet.Portrait) -> bool: return f.pets().has(c.kind))]; if x == was: return
		was = x; disabled = not open; mouse_default_cursor_shape = CURSOR_POINTING_HAND if open else CURSOR_ARROW; view.modulate = Color.WHITE if open else Color("3a4160"); mat_.visible = open; for c in pics: c.visible = open; c.missing(not f.pets().has(c.kind))
		tooltip_text = "" if not open else "%s\n%s" % [page.note(p), Trips.ui.has_map % int(Trips.data.map) if f.maps.has(p.id) else ""]; tooltip_text = tooltip_text.strip_edges(); top.queue_redraw()
	func _over() -> void:
		var r := Rect2(Vector2.ZERO, size); var c := Color(0.045, 0.065, 0.13); var y := size.y - 58.0; var hot := open and (is_hovered() or has_focus(true))
		top.draw_polygon(PackedVector2Array([Vector2(0, y), Vector2(size.x, y), Vector2(size.x, size.y - 34.0), Vector2(0, size.y - 34.0)]), PackedColorArray([Color(c, 0.0), Color(c, 0.0), Color(c, 0.88), Color(c, 0.88)])); top.draw_rect(Rect2(0, size.y - 34.0, size.x, 34.0), Color(c, 0.88))
		TripsPage.word(top, Vector2(10, 24), p.name, 17, Pal.CREAM if open else Pal.MUTED, true)
		if open: TripsPage.word(top, Vector2(0, 24), clock, 14, Pal.CREAM, false, size.x - 10.0, true); TripsPage.word(top, Vector2(40, size.y - 13.0), pay, 15, PageBits.GOLD, true)
		else: TripsPage.word(top, Vector2(10, size.y - 13.0), need[2], 14, Pal.MUTED); TripsPage.word(top, Vector2(0, size.y - 13.0), Trips.ui.of % [need[0], need[1]], 14, Pal.MUTED, false, size.x - 10.0, true)
		if page.f.maps.has(p.id) and open: TripsPage.word(top, Vector2(10, 44), Trips.ui.has_map % int(Trips.data.map), 14, Pal.GOOD)
		var b := Kit.flat(Color(0, 0, 0, 0), 8, Pal.GOLD if hot else Pal.SOFT); b.draw_center = false; b.set_border_width_all(2 if hot else 1); top.draw_style_box(b, r)


## Who is good there, in words.
func note(p: Dictionary) -> String:
	var l: Array = p.good.map(func(x: String) -> String: return Pets.pet(x).name); for i in range(1, l.size()): l[i] = str(l[i]).to_lower()
	return Trips.ui.note % [", ".join(l), int(Trips.data.good), int(Trips.data.other)]


# ---- one place, large

class Large extends HBoxContainer:
	var page: TripsPage; var p := {}; var who: Array = []; var free := -1; var key := []; var stand := Control.new(); var clocks: Array[Button] = []; var chips: Array[Chip] = []; var hint: Label; var pay: Label; var gold: Label; var luck: Label; var go: Button; var back: Button; var tall_ := false; var stand_w := 0.0; var stand_h := 0.0
	func setup(of: TripsPage, q: Dictionary, z: Vector2) -> void:
		page = of; p = q; who = of.f.team(p); size = z; custom_minimum_size = z; add_theme_constant_override("separation", 16); var w := floorf(z.x * (0.42 if not Phone.on else 0.34)); var pic := Control.new(); pic.custom_minimum_size = Vector2(w, z.y); pic.clip_contents = true; add_child(pic)
		var view := View.new(int(p.lair), Vector2(w, z.y)); view.set_anchors_preset(PRESET_FULL_RECT); pic.add_child(view); stand.set_anchors_preset(PRESET_FULL_RECT); stand.mouse_filter = MOUSE_FILTER_IGNORE; pic.add_child(stand); stand.draw.connect(_frame)
		var v := Kit.col(8 if Phone.on else 12); v.size_flags_horizontal = SIZE_EXPAND_FILL; add_child(v); var h := Kit.row(8); v.add_child(h)
		for k in Trips.times.size(): var b := Kit.button(Trips.times[k].name, "soft", 15); b.custom_minimum_size = Vector2(60, Phone.tall(38.0, 40.0)); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.pressed.connect(func() -> void: page.f.time = k; page.panels.wants.emit("sound", "tick"); show_()); h.add_child(b); clocks.append(b)
		var mine: Array = Pets.all.filter(func(x: Dictionary) -> bool: return page.f.pets().has(x.id)); mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.id in p.good and b.id not in p.good) if (a.id in p.good) != (b.id in p.good) else Pets.all.find(a) < Pets.all.find(b)); var room := z.x - w - 16.0; var cols := maxi(3, mini(6, int((room + 6.0) / 72.0))); var rows := ceili(mine.size() / float(cols)); var t := PageBits.Tiles.new(cols, 64.0 if not Phone.on else 50.0, 6.0); var list: Array[Control] = []
		var rest := 236.0 if not Phone.on else 196.0        # what everything else needs
		for x: Dictionary in mine: var c := Chip.new(); c.setup(self, x.id); chips.append(c); list.append(c)
		if rows * (t.tall + 6.0) - 6.0 > z.y - rest: var s := page.panels._scroll(t, maxf(60.0, z.y - rest)); s.get_v_scroll_bar().custom_minimum_size.x = 5; v.add_child(s)
		else: v.add_child(t)
		t.put(list); hint = Kit.wrap("", 14, Pal.MUTED) if not Phone.on else RaidBits.short(Kit.text("", 14, Pal.MUTED)); v.add_child(hint); var more := Kit.row(8); v.add_child(more); more.add_child(GearIcon.new(p.mat, 28.0)); pay = Kit.text("", 17, PageBits.GOLD, "bold"); more.add_child(pay); more.add_child(Kit.gap(6)); more.add_child(Kit.Coin.new(18.0)); gold = Kit.text("", 17, PageBits.GOLD, "bold"); more.add_child(gold)
		luck = Kit.wrap("", 14, Pal.CREAM) if not Phone.on else RaidBits.short(Kit.text("", 14, Pal.CREAM)); v.add_child(luck); v.add_child(PageBits.down()); var foot := Kit.row(8); v.add_child(foot); back = Kit.button(Trips.ui.back, "soft", 15); back.custom_minimum_size = Vector2(96, Phone.tall(42.0, 42.0)); back.pressed.connect(func() -> void: page.choose({})); foot.add_child(back)
		go = Kit.button("", "go", 17); go.custom_minimum_size.y = Phone.tall(42.0, 42.0); go.size_flags_horizontal = SIZE_EXPAND_FILL; go.pressed.connect(_send); foot.add_child(go); show_()
	## Upright planner inside a bottom sheet: compact lair banner on top, thumb-friendly Send at the foot.
	func setup_tall(of: TripsPage, q: Dictionary, z: Vector2) -> void:
		tall_ = true; page = of; p = q; who = of.f.team(p); size_flags_horizontal = SIZE_EXPAND_FILL; stand_w = z.x; stand_h = 128.0
		var v := Kit.col(10); v.size_flags_horizontal = SIZE_EXPAND_FILL; add_child(v)
		var pic := Control.new(); pic.custom_minimum_size = Vector2(z.x, stand_h); pic.clip_contents = true; v.add_child(pic)
		var view := View.new(int(p.lair), Vector2(z.x, stand_h)); view.set_anchors_preset(PRESET_FULL_RECT); pic.add_child(view); stand.set_anchors_preset(PRESET_FULL_RECT); stand.mouse_filter = MOUSE_FILTER_IGNORE; pic.add_child(stand); stand.draw.connect(_frame)
		var h := Kit.row(6); v.add_child(h)
		for k in Trips.times.size(): var b := Kit.button(Trips.times[k].name, "soft", 15); b.custom_minimum_size = Vector2(56, 44); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.pressed.connect(func() -> void: page.f.time = k; page.panels.wants.emit("sound", "tick"); show_()); h.add_child(b); clocks.append(b)
		var mine: Array = Pets.all.filter(func(x: Dictionary) -> bool: return page.f.pets().has(x.id)); mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.id in p.good and b.id not in p.good) if (a.id in p.good) != (b.id in p.good) else Pets.all.find(a) < Pets.all.find(b))
		var cols := maxi(4, mini(6, int((z.x + 6.0) / 76.0))); var t := PageBits.Tiles.new(cols, 62.0, 6.0); var list: Array[Control] = []
		for x: Dictionary in mine: var c := Chip.new(); c.setup(self, x.id); chips.append(c); list.append(c)
		t.put(list); v.add_child(t)
		hint = Kit.wrap("", 14, Pal.MUTED); v.add_child(hint)
		var more := Kit.row(8); v.add_child(more); more.add_child(GearIcon.new(p.mat, 28.0)); pay = Kit.text("", 17, PageBits.GOLD, "bold"); more.add_child(pay); more.add_child(Kit.gap(8)); more.add_child(Kit.Coin.new(18.0)); gold = Kit.text("", 17, PageBits.GOLD, "bold"); more.add_child(gold)
		luck = Kit.wrap("", 14, Pal.CREAM); v.add_child(luck)
		go = Kit.button("", "go", 17); go.custom_minimum_size.y = 56; go.size_flags_horizontal = SIZE_EXPAND_FILL; go.pressed.connect(_send); v.add_child(go); show_()
	func turn(id_: String) -> void:
		if id_ in who: who.erase(id_)
		elif who.size() < int(Trips.data.most): who.append(id_)
		else: hint.text = Trips.ui.full % int(Trips.data.most); return
		page.panels.wants.emit("sound", "tick"); show_()
	func _send() -> void:
		var i := page.f.free_slot(); if page.f.send(i, p.id, page.f.time, who): page.choose({}); page.gone(true, i)
	func show_() -> void:
		var f := page.f; var u: Dictionary = Trips.ui; who = who.filter(func(x: String) -> bool: return not f.away(x)); free = f.free_slot(); var cash := Kit.num(f.gold(p, f.time, who)); var now_ := [f.time, who.duplicate(), free, cash, f.serial]; if now_ == key: return
		var fresh: bool = key.is_empty() or key[1] != who; key = now_; for k in clocks.size(): Kit.paint(clocks[k], "pay" if k == f.time else "soft"); clocks[k].add_theme_color_override("font_color", Pal.CREAM if k == f.time else Pal.MUTED)
		for c in chips: c.show_()
		var with: String = f.pets().with; hint.text = u.nobody if f.home().is_empty() else u.none if who.is_empty() else u.with % Pets.pet(with).name if with in who else page.note(p); pay.text = Trips.some(p.mat, f.many(p, f.time, who)); gold.text = cash
		var one := roundi(1.0 / float(Trips.times[f.time].rare)); var x := f.rare(p); luck.text = u.rare_map % [one, int(Trips.data.map)] if x.id == "map" else u.rare % [one, Kit.num(x.gold)]
		go.disabled = free < 0 or who.is_empty(); go.text = u.busy if free < 0 else u.send % Trips.times[f.time].name
		if fresh:
			for c in stand.get_children(): c.queue_free()
			var sw := stand_w if tall_ else (stand.size.x if stand.size.x > 1.0 else page.custom_minimum_size.x * 0.34); var sh := stand_h if tall_ else page.custom_minimum_size.y
			var z := minf(sh * 0.56, sw / 3.4) if tall_ else minf(sw, 480.0) / 3.4; var w: float = sw if tall_ else floorf(page.custom_minimum_size.x * (0.42 if not Phone.on else 0.34))
			for i in who.size(): var c := Pet.Portrait.new(who[i], Vector2(z, z)); c.position = Vector2(w * 0.5 + (i - who.size() * 0.5) * z * 1.02, sh * 0.93 - z * 0.87 - (6.0 if i % 2 == 1 else 0.0)); stand.add_child(c)
	func _frame() -> void:
		var b := Kit.flat(Color(0, 0, 0, 0), 8, Pal.GOLD_D); b.draw_center = false; stand.draw_style_box(b, Rect2(Vector2.ZERO, stand.size))
		if not tall_: TripsPage.word(stand, Vector2(14, 30), p.name, 20, Pal.CREAM, true)
		if page.f.maps.has(p.id): TripsPage.word(stand, Vector2(14, 30 if tall_ else 52), Trips.ui.has_map % int(Trips.data.map), 14, Pal.GOOD)


## A pet that can go: its picture and what it adds here.
class Chip extends Button:
	var of: Large; var id := ""; var pic: Pet.Portrait; var says := ""; var on := false; var good := false
	func setup(l: Large, pet: String) -> void:
		of = l; id = pet; good = id in l.p.good; mouse_default_cursor_shape = CURSOR_POINTING_HAND; pic = Pet.Portrait.new(id, Vector2(40, 40)); add_child(pic); resized.connect(_fit); pressed.connect(func() -> void: of.turn(id)); tooltip_text = Pets.pet(id).name
	func _fit() -> void: var z := minf(size.y - 20.0, size.x - 8.0); pic.custom_minimum_size = Vector2(z, z); pic.size = Vector2(z, z); pic.position = Vector2((size.x - z) / 2.0, 2.0); queue_redraw()
	func show_() -> void:
		var out: bool = of.page.f.away(id); on = id in of.who; disabled = out; says = Trips.ui.away if out else "+%d%%" % Trips.adds(of.p, id); pic.modulate = Color(1, 1, 1, 0.4) if out else Color.WHITE; Kit.card(self, on); queue_redraw()
	func _draw() -> void: draw_string(Kit.sans(good), Vector2(0, size.y - 5.0), says, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Pal.FAINT if disabled else Pal.GOOD if good else Pal.MUTED)
