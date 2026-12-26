class_name GuildForm extends HBoxContainer
## The name, the color and the crest of a clan, beside a large picture of its banner. Used to create one, and by its leader to change it.

signal saved(what: Dictionary)
signal left

var room_for_keys: Control; var scroll: ScrollContainer
var name_ := ""; var colour := 0; var crest := 0; var entry := "open"; var pattern := ""; var new_ := true; var ready_ := true
var field: LineEdit; var banner: GuildCrest; var under: Label; var go: RaidBits.Go; var wrong: Label; var spots: Array[Swatch] = []; var signs: Array[Sign] = []; var doors: Array[Button] = []; var about: LineEdit; var cuts: Array[Button] = []; var motion := true; var u := GuildBits.words()


## g is null for a new clan.
func setup(g: GuildState, first: Dictionary, room: Vector2, moves: bool, may := true) -> void:
	new_ = g == null; motion = moves; ready_ = may; name_ = first.name; colour = first.colour; crest = first.crest; if g: entry = g.entry; pattern = g.pattern
	if Phone.tall_: _upright(g, room); return
	set_process(false)
	add_theme_constant_override("separation", 34); alignment = ALIGNMENT_CENTER; custom_minimum_size.y = room.y; var tight := room.y < 520.0; var tall := minf(room.y, 620.0); var wide := clampf(room.x * 0.34, 270.0, 420.0)
	# the banner on a wall, in the evening light
	var wall := Wall.new(Vector2(wide, tall)); wall.size_flags_vertical = SIZE_SHRINK_CENTER; add_child(wall); var high := tall - 104.0; var w := minf(high * 0.64, wide - 70.0); banner = GuildCrest.new(Vector2(w, minf(high, w * 1.62)), colour, crest, motion, pattern); wall.add_child(banner); banner.size = banner.custom_minimum_size; banner.position = Vector2((wide - w) / 2.0, 26.0 + (high - banner.size.y) / 2.0)
	under = PageBits.centred(Kit.text("", 28, Pal.CREAM, "serif")); wall.add_child(under); under.position = Vector2(12, tall - 62.0); under.size = Vector2(wide - 24.0, 40); under.clip_text = true
	var v := Kit.col(0); v.custom_minimum_size.x = minf(560.0, room.x - wide - 34.0); v.size_flags_vertical = SIZE_SHRINK_CENTER; add_child(v)
	var gap := (8 if new_ else 6) if tight else 18; var all := v; if Phone.on and tight: v = _phone(v, room.y)
	else: v.add_child(Kit.text(u.make if new_ else u.edit_title, 32 if tight else 36, Pal.CREAM, "serif")); if new_: v.add_child(Kit.wrap(u.make_sub, 16, Pal.MUTED))
	if all == v: v.add_child(Kit.gap(0, gap))
	_fields(v, all, g, tight, gap)


func _upright(g: GuildState, room: Vector2) -> void:
	var all := Kit.col(9); add_child(GuildBits.wide(all))
	var v := Kit.col(0); scroll = ScrollContainer.new(); scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scroll.size_flags_vertical = SIZE_EXPAND_FILL; scroll.resized.connect(_see_field)
	scroll.add_child(GuildBits.wide(v)); all.add_child(scroll)
	if not new_: v.add_child(Kit.text(u.edit_title, 23, Pal.CREAM, "serif")); v.add_child(Kit.gap(0, 8))
	var wall := Wall.new(Vector2(0, 134)); v.add_child(wall)
	banner = GuildCrest.new(Vector2(58, 82), colour, crest, motion, pattern); wall.add_child(banner); banner.size = banner.custom_minimum_size; banner.set_anchors_and_offsets_preset(PRESET_CENTER_TOP); banner.position.y = 5
	under = PageBits.centred(RaidBits.short(Kit.text("", 22, Pal.CREAM, "serif"))); wall.add_child(under); under.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); under.offset_left = 12; under.offset_right = -12; under.offset_top = -40; under.offset_bottom = -5
	if new_: v.add_child(Kit.gap(0, 8)); v.add_child(Kit.wrap(u.make_sub, 15, Pal.MUTED))
	v.add_child(Kit.gap(0, 12)); _fields(v, all, g, false, 12)
	wall.resized.connect(_show)
	var bar := scroll.get_v_scroll_bar(); bar.add_theme_stylebox_override("scroll", StyleBoxEmpty.new())
	for n in ["grabber", "grabber_highlight", "grabber_pressed"]: bar.add_theme_stylebox_override(n, Kit.flat(Pal.LINE, 3, Color.TRANSPARENT, 3, 0))
	if room.x < 426:
		var width := floorf((room.x - 30) / 4)
		for b in spots: b.custom_minimum_size.x = width
	room_for_keys = Kit.gap(); room_for_keys.hide(); all.add_child(room_for_keys)
	field.focus_entered.connect(_see_field)
	if about: about.focus_entered.connect(_see_field)


## Reserve room under Save as well as the field while the keyboard is up.
func _process(_d: float) -> void:
	if not room_for_keys or go.button_pressed: return
	var w := get_window(); var keys := DisplayServer.virtual_keyboard_get_height() if Phone.real and Phone.keys == 0 else Phone.keys
	var height := clampf(get_global_rect().end.y - (w.size.y - keys) / w.content_scale_factor, 0.0, maxf(0, size.y - 190))
	if room_for_keys.custom_minimum_size.y == height: return
	room_for_keys.custom_minimum_size.y = height; room_for_keys.visible = height > 0


func _see_field() -> void:
	var f := get_viewport().gui_get_focus_owner()
	if f is LineEdit and scroll.is_ancestor_of(f): scroll.ensure_control_visible.call_deferred(f)


func _choices() -> Container:
	if not Phone.tall_: return Kit.row(8)
	var h := HFlowContainer.new(); h.add_theme_constant_override("h_separation", 7); h.add_theme_constant_override("v_separation", 7); return h


func _fields(v: VBoxContainer, all: VBoxContainer, g: GuildState, tight: bool, gap: int) -> void:
	_title(v, u.make_name); field = LineEdit.new(); field.text = name_; field.max_length = int(GuildState.num.name_length); field.custom_minimum_size.y = Phone.tall(42.0) if tight else 48; field.add_theme_font_override("font", Kit.serif()); field.add_theme_font_size_override("font_size", 22); field.add_theme_color_override("font_color", Pal.CREAM); field.add_theme_color_override("caret_color", Pal.EMBER)
	field.add_theme_stylebox_override("normal", Kit.flat(Pal.DEEP, 7, Color("6f7fa8"), 14, 4)); var ring := Kit.flat(Color(0, 0, 0, 0), 7, Pal.EMBER, 14, 4); ring.draw_center = false; field.add_theme_stylebox_override("focus", ring); field.text_changed.connect(func(_s: String) -> void: _show()); field.text_submitted.connect(func(_s: String) -> void: if not go.disabled: _save()); v.add_child(field)
	v.add_child(Kit.gap(0, gap)); _title(v, u.make_colour); var row := _choices(); v.add_child(row); var cols := GuildCrest.COLOURS.duplicate(); if colour not in cols: cols.append(colour)
	for c: int in cols: var b := Swatch.new(c, Phone.tall(40.0) if tight else 46.0); b.pressed.connect(func() -> void: colour = c; _show()); row.add_child(b); spots.append(b)
	v.add_child(Kit.gap(0, gap)); _title(v, u.make_crest); row = _choices(); v.add_child(row)
	for i: int in GuildState.data.crests.size(): var b := Sign.new(i, 54.0 if Phone.tall_ else 46.0 if tight else 60.0); b.pressed.connect(func() -> void: crest = i; _show()); row.add_child(b); signs.append(b)
	if not new_:
		if not g.patterns.is_empty():
			if Phone.tall_: v.add_child(Kit.gap(0, gap)); _title(v, u.edit_pattern); row = _choices(); v.add_child(row)
			else: row.add_child(Kit.gap(10))
			for k: String in [""] + g.patterns: var b := Cut.new(k, 46.0 if tight else 60.0, self); b.tooltip_text = u.pattern_plain if k == "" else GuildState.item(k).name; b.pressed.connect(func() -> void: pattern = k; _show()); row.add_child(b); cuts.append(b)
		v.add_child(Kit.gap(0, gap)); _title(v, u.edit_about); about = GuildBits.field(int(GuildState.num.about), u.edit_about_hint, 15, 36.0 if tight else 42.0); about.text = g.about; about.text_changed.connect(func(_s: String) -> void: _keep()); v.add_child(about)
		v.add_child(Kit.gap(0, gap)); _title(v, u.entry); row = Kit.row(8); v.add_child(row)
		for k: String in ["open", "ask", "closed"]: var b := Kit.button(u.entries[k], "soft", 15); b.custom_minimum_size.y = Phone.tall(38.0); b.set_meta("k", k); b.pressed.connect(func() -> void: entry = k; _show()); row.add_child(b); doors.append(b); if Phone.tall_: GuildBits.wide(b); b.custom_minimum_size.y = 48
	v = all
	if not Phone.tall_: v.add_child(Kit.gap(0, 14 if tight and all.get_child_count() > 1 else 26 if not tight else 8))
	row = Kit.row(14); v.add_child(row)
	if not new_: var no := Kit.button(u.cancel, "soft", 16); no.custom_minimum_size = Vector2(130, 0); no.pressed.connect(left.emit); row.add_child(no)
	go = RaidBits.Go.new(u.make_go if new_ else u.save, 52.0 if tight else 58.0); go.pressed.connect(_save); row.add_child(go); wrong = Kit.wrap("", 15, GuildBits.BAD); wrong.visible = false
	if Phone.tall_: v.add_child(wrong); v.move_child(wrong, row.get_index())
	else: row.add_child(GuildBits.middle(wrong))
	_show()


## On a phone the page has said already what this is, and what does not fit scrolls. The buttons stay below it.
func _phone(v: VBoxContainer, high: float) -> VBoxContainer:
	var inner := Kit.col(0); var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.custom_minimum_size.y = high - 62.0; s.add_child(GuildBits.wide(inner)); v.add_child(s); var bar := s.get_v_scroll_bar(); bar.add_theme_stylebox_override("scroll", StyleBoxEmpty.new()); for n in ["grabber", "grabber_highlight", "grabber_pressed"]: bar.add_theme_stylebox_override(n, Kit.flat(Pal.LINE, 3, Color.TRANSPARENT, 3, 0))
	return inner
func _title(v: Control, s: String) -> void: v.add_child(Kit.text(s, 15, Pal.MUTED, "bold")); v.add_child(Kit.gap(0, 5))
func _save() -> void: saved.emit({name = name_, colour = colour, crest = crest, entry = entry} if new_ else {name = name_, colour = colour, crest = crest, entry = entry, pattern = pattern, about = about.text})
## What was being written when the phone was turned.
func take_up(d: Dictionary) -> void:
	field.text = d.name; colour = d.colour; crest = d.crest; entry = d.entry; pattern = d.pattern; if about: about.text = d.about
	_show()
func _keep() -> void: GuildPage.keep("form", {new_ = new_, name = field.text, colour = colour, crest = crest, entry = entry, pattern = pattern, about = about.text if about else ""})
## Why it could not be saved, beside the button, until something is changed.
func no(why: String) -> void: wrong.text = why; wrong.visible = true
func _show() -> void:
	wrong.visible = false
	name_ = GuildState.clean(field.text); banner.put(colour, crest, pattern); under.text = name_; var z := 22 if Phone.tall_ else 28; while z > 17 and Kit.serif().get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > under.size.x: z -= 1
	under.add_theme_font_size_override("font_size", z); for b in spots: b.put(b.c == colour)
	for b in signs: b.put(b.n == crest)
	for b: Cut in cuts: b.queue_redraw(); Kit.card(b, b.cut == pattern)
	for b in doors: Kit.card(b, b.get_meta("k") == entry); for n in ["normal", "hover", "pressed"]: (b.get_theme_stylebox(n) as Kit.Plate).pad(10 if Phone.tall_ else 16, 6)
	go.put(name_ != "" and ready_, str(GuildState.data.why.no_name) if name_ == "" else "" if ready_ else str(Hud.words.gang_help), motion, true); _keep()


## A wall of stone behind the banner.
class Wall extends Control:
	func _init(z: Vector2) -> void: custom_minimum_size = z; clip_contents = true; mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		draw_style_box(Kit.flat(Color("1b2442"), 10), Rect2(Vector2.ZERO, size)); var h := 38.0; var row := 0; var y := 0.0
		while y < size.y:
			var x := -70.0 * Pal.hash1(row * 3.7); var i := 0
			while x < size.x:
				var w := 62.0 + 46.0 * Pal.hash1(row * 7.1 + i * 2.3); var r := Rect2(x + 1.5, y + 1.5, w - 3.0, h - 3.0).intersection(Rect2(2, 2, size.x - 4, size.y - 4))
				if r.size.x > 3.0 and r.size.y > 3.0: draw_style_box(Kit.flat(Color("26325a").lerp(Color("303e6c"), Pal.hash1(row * 1.9 + i * 5.3)), 4), r)
				x += w; i += 1
			y += h; row += 1
		draw_texture_rect(Pal.glow_tex(), Rect2(Vector2(size.x * 0.5 - size.y * 0.55, -size.y * 0.10), Vector2.ONE * size.y * 1.1), false, Color(1.0, 0.80, 0.50, 0.20)); var a := Color(0.03, 0.05, 0.12, 0.0); var b := Color(0.03, 0.05, 0.12, 0.92); var m := size.y - 130.0; draw_polygon(PackedVector2Array([Vector2(0, m), Vector2(size.x, m), Vector2(size.x, size.y - 50), Vector2(0, size.y - 50)]), PackedColorArray([a, a, b, b])); draw_rect(Rect2(0, size.y - 50, size.x, 50), b)
		var e := Kit.flat(Color(0, 0, 0, 0), 10, Pal.GOLD_D); e.draw_center = false; draw_style_box(e, Rect2(Vector2.ZERO, size))


## One color to choose.
class Swatch extends Button:
	var c := 0; var on := false
	func _init(n: int, z: float) -> void:
		c = n; custom_minimum_size = Vector2(z, z); mouse_default_cursor_shape = CURSOR_POINTING_HAND; for s in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
		for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]: s.connect(queue_redraw)
	func put(x: bool) -> void: if x != on: on = x; queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size).grow(-4); draw_style_box(Kit.flat(GuildCrest.cloth(c), 8, Color(1, 1, 1, 0.22)), r); Kit.light(get_canvas_item(), r, Color(1, 1, 1, 0.16))
		if on or is_hovered() or has_focus(true): var e := Kit.flat(Color(0, 0, 0, 0), 11, Pal.GOLD_L if on else Pal.FAINT); e.draw_center = false; e.set_border_width_all(2); draw_style_box(e, Rect2(Vector2.ZERO, size))
		if on: var m := size / 2; draw_polyline(PackedVector2Array([m + Vector2(-7, 0), m + Vector2(-2, 5), m + Vector2(8, -6)]), Color(0, 0, 0, 0.45), 5.0, true); draw_polyline(PackedVector2Array([m + Vector2(-7, 0), m + Vector2(-2, 5), m + Vector2(8, -6)]), Pal.CREAM, 2.8, true)


## One crest to choose.
class Sign extends Button:
	var n := 0; var on := false
	func _init(i: int, z: float) -> void: n = i; custom_minimum_size = Vector2(z, z); mouse_default_cursor_shape = CURSOR_POINTING_HAND; Kit.card(self, false)
	func put(x: bool) -> void: if x != on: on = x; Kit.card(self, x); queue_redraw()
	func _draw() -> void: GuildCrest.sign_on(self, n, size / 2, size.x * 0.58 / 32.0, Color("fbeecb") if on else Pal.MUTED)


## One pattern to choose, on the banner as it is.
class Cut extends Button:
	var cut := ""; var form: GuildForm
	func _init(k: String, z: float, of: GuildForm) -> void: cut = k; form = of; custom_minimum_size = Vector2(z * 0.76, z); mouse_default_cursor_shape = CURSOR_POINTING_HAND; Kit.card(self, false)
	func _draw() -> void: var h := size.y - 14.0; GuildCrest.paint(self, Rect2((size.x - h * 0.70) / 2.0, 7, h * 0.70, h), form.colour, form.crest, 0.0, cut)
