class_name RaidBits
## The pieces of the Raid page and of the card after a raid: the wide picture with the boss, the bars, the posters and the buttons that go on while they are held. The picture itself is RaidPic.

const GOLD := Color("f0cf73")
const DONE := Color("79c07c")        # a bar that is full
const MINE := Color("7fb2f5")        # your part of a bar
const THEIRS := Color("4a63a8")      # what the others brought
const EDGE := Color("46557d")
const ICONS: Array[String] = ["guns", "tools", "horses"]
static var u: Dictionary = GuildState.data.raid


## The word is cut off with dots when it is too long for its place.
static func short(l: Label, w := 0.0) -> Label: l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; l.clip_text = true; l.custom_minimum_size.x = w; return l
static func shade(l: Label) -> Label: l.add_theme_color_override("font_shadow_color", Color(0.03, 0.05, 0.11, 0.8)); l.add_theme_constant_override("shadow_offset_x", 0); l.add_theme_constant_override("shadow_offset_y", 1); l.add_theme_constant_override("shadow_outline_size", 4); return l
static func grow(c: Control) -> Control: c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return c
static func say(l: Label, s: String) -> void: if l.text != s: l.text = s
static func times(x: float) -> String: return ("%.2f" % x).rstrip("0").rstrip(".")


# ---- what the pages ask about a boss

static func size_of(raid: Raid) -> int: var g := raid.state(); return 1 if g == null else int(g.raid.size) if not g.raid.is_empty() else g.recent(raid.guild().now())
## All the gold of a raid: the three parts on the way and the one at the end.
static func gold(raid: Raid, n: int) -> float: return raid.pay(n) * (1.0 + 3.0 * float(GuildState.num.quarter))
static func weak(n: int) -> Array: return GuildState.num.weak[GuildState.boss(n).weak]
static func best(n: int) -> int: var w := weak(n); return w.find(w.max())
static func won(raid: Raid, n: int) -> int: var g := raid.state(); return int(g.won.get(str(n), 0)) if g else 0
## How many attacks each member who plays has to make, going by how strong each of them is.
static func each(raid: Raid, n: int, hp: float) -> int:
	var g := raid.state(); var now := raid.guild().now(); var sum := raid.damage(n)
	for x: String in g.members: if x != raid.guild().link.me and now - float(g.members[x].seen) < float(GuildState.num.recent): sum += GuildState.damage_of(g.members[x].power, n) * g.bonus(int(GuildState.num.yard))
	return ceili(hp / maxf(1.0, sum * (1.0 + float(GuildState.num.critical) * (float(GuildState.num.critical_times) - 1.0))))
## How many attacks as strong as yours it takes. Critical hits are counted in.
static func attacks(raid: Raid, n: int, hp: float) -> int: return ceili(hp / maxf(1.0, raid.damage(n) * (1.0 + float(GuildState.num.critical) * (float(GuildState.num.critical_times) - 1.0))))


static func _index(v: Variant, most: int) -> int: return clampi(int(GuildState._n(v)), 0, most)
## A member of the guild, ready for Kit.Face and for the picture. You come from your own game, so your looks are never old.
static func person(raid: Raid, id: String) -> Dictionary:
	var mine := id == raid.guild().link.me; var m: Dictionary = raid.game.members()[0] if mine else raid.game.person(id, raid.state().members[id]); m.ours = mine; m.i = 0; return m
## Who stands in front of the boss: you and the others of your clan.
static func people(raid: Raid) -> Array: return raid.game.members().slice(0, 12)
## Everybody in here, the one who gave most first: [[id, how much], ...]
static func ranked(by: Dictionary, g: GuildState) -> Array:
	var out := []; for id: String in by: if g.members.has(id): out.append([id, by[id]])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1]); return out


## What each strength is: a sword, a staff, a shield.
class Sign extends Control:
	var kind := ""; var c := Pal.CREAM; var k := 1.0
	func _init(what: String, z := 38.0, col := Pal.CREAM) -> void: kind = what; c = col; k = z / 38.0; custom_minimum_size = Vector2(z, z); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func tint(x: Color) -> void: if x != c: c = x; queue_redraw()
	func _draw() -> void: Kit.emblem(self, {guns = "sword", tools = "staff", horses = "shield"}.get(kind, kind), size / 2, k * 1.12, c)


## The trophy of a first win.
class Cup extends Control:
	var c := RaidBits.GOLD
	func _init(z := 22.0, col := RaidBits.GOLD) -> void: c = col; custom_minimum_size = Vector2(z, z); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func _draw() -> void:
		var k := custom_minimum_size.x / 24.0; draw_set_transform(size / 2, 0.0, Vector2(k, k)); var d := c.darkened(0.38)
		for x: float in [-1.0, 1.0]: draw_arc(Vector2(5.6 * x, -5.0), 3.9, -PI * 0.6 if x > 0 else PI * 0.4, PI * 0.6 if x > 0 else PI * 1.6, 16, d, 1.9, true)
		var v := PackedVector2Array([Vector2(-6.4, -10), Vector2(6.4, -10)]); for i in 9: v.append(Vector2(0, -5.0) + Vector2.from_angle(i * PI / 8.0) * Vector2(6.4, 8.0))
		draw_colored_polygon(v, c); draw_rect(Rect2(-1.4, 2.0, 2.8, 4.6), d); draw_colored_polygon(PackedVector2Array([Vector2(-3.6, 6.0), Vector2(3.6, 6.0), Vector2(5.8, 10.0), Vector2(-5.8, 10.0)]), c); draw_line(Vector2(-3.2, -8.0), Vector2(-2.6, -2.4), Color(1, 1, 1, 0.6), 1.6, true); draw_set_transform(Vector2.ZERO)


## A bar that slides to where it belongs. Blue while something is missing, green when it is full. mine is the part of it that is yours.
class Track extends Control:
	var v := 0.0; var to := 0.0; var mine := 1.0; var flash := 0.0; var glint := -1.0; var thirds := false
	func _init(h: float) -> void: custom_minimum_size = Vector2(0, h); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_horizontal = SIZE_EXPAND_FILL; size_flags_vertical = SIZE_SHRINK_CENTER; resized.connect(queue_redraw)
	func put(x: float, now: bool, own := 1.0) -> void:
		x = clampf(x, 0.0, 1.0); if x == to and own == mine and (not now or v == x): return
		if x >= 1.0 and to < 1.0 and not now: glint = 0.0
		to = x; mine = own; if now: v = x
		queue_redraw()
	func _process(d: float) -> void:
		if absf(v - to) < 0.0005 and flash <= 0.0 and glint < 0.0: return
		v = to if absf(v - to) < 0.0015 else lerpf(v, to, 1.0 - exp(-d * 10.0)); flash = maxf(0.0, flash - d * 1.9); if glint >= 0.0 and v > 0.98: glint += d * 1.3; if glint > 1.0: glint = -1.0
		queue_redraw()
	func _draw() -> void:
		var z := size; var r := int(z.y / 2); draw_style_box(Kit.flat(Color("0b1020"), r, RaidBits.EDGE), Rect2(Vector2.ZERO, z)); var w := (z.x - 4) * v
		if w >= 2.0:
			var lit := func(c: Color) -> Color: return c.lerp(Color("eaf3ff"), flash * 0.75)
			var full := v >= 0.999; var b := Rect2(2, 2, maxf(w, z.y - 4), z.y - 4); var part := b.size.x * mine
			if flash > 0.0: draw_style_box(Kit.flat(Color(0.55, 0.75, 1.0, 0.18 * flash), r + 4), b.grow(5.0 * flash))
			draw_style_box(Kit.flat(lit.call(RaidBits.DONE if full else RaidBits.MINE if mine >= 1.0 else RaidBits.THEIRS), maxi(1, r - 2)), b)
			if mine < 1.0 and part > 1.0 and not full: var s := Kit.flat(lit.call(RaidBits.MINE), maxi(1, r - 2)); s.corner_radius_top_right = 0; s.corner_radius_bottom_right = 0; draw_style_box(s, Rect2(b.position, Vector2(part, b.size.y))); draw_rect(Rect2(b.position.x + part - 1.0, b.position.y, 2.0, b.size.y), Color("0b1020"))
			if z.y > 8: var h := maxf(1.5, z.y * 0.14); draw_style_box(Kit.flat(Color(1, 1, 1, 0.26), int(h / 2)), Rect2(2 + r * 0.7, 2 + z.y * 0.10, maxf(0.0, b.size.x - r * 1.4), h)); draw_style_box(Kit.flat(Color(0.02, 0.05, 0.2, 0.18), int(h)), Rect2(2 + r * 0.7, z.y - 2 - z.y * 0.24, maxf(0.0, b.size.x - r * 1.4), z.y * 0.20))
			if not full and b.size.x > 14: draw_style_box(Kit.flat(Color(1.0, 0.93, 0.74, 0.85), 1), Rect2(b.end.x - r * 0.55 - 1.5, 4, 2, z.y - 8))        # its end is bright, so that you see where it is
			if glint >= 0.0: var x := glint * (z.x + 90.0) - 60.0; if x > 16.0 and x < z.x - 40.0: draw_colored_polygon(PackedVector2Array([Vector2(x, 3), Vector2(x + 34, 3), Vector2(x + 22, z.y - 3), Vector2(x - 12, z.y - 3)]), Color(1, 1, 1, 0.45))
		if thirds: for i in range(1, 10): draw_line(Vector2(z.x * i / 10.0, 4), Vector2(z.x * i / 10.0, z.y - 4), Color(0.03, 0.05, 0.12, 0.45), 1.0)


## A button that goes on while it is held down. act is emitted each time.
class Held extends Button:
	signal act
	var can := false; var held := -1.0; var pace := 0.12; var first := 0.36
	var ran := false        # it has gone on while it was held
	func _init() -> void:
		mouse_default_cursor_shape = CURSOR_POINTING_HAND; button_down.connect(_press); button_up.connect(func() -> void: held = -1.0); visibility_changed.connect(func() -> void: held = -1.0)
		if Phone.on: pressed.connect(func() -> void: if can and not ran: act.emit())        # a finger that comes down may be about to scroll, so a tap counts when it leaves
	func _press() -> void: ran = false; if can: held = 0.0; if not Phone.on: act.emit()
	func _process(d: float) -> void:
		if held < 0.0: return
		if not can or not is_visible_in_tree(): held = -1.0; return
		held += minf(d, 0.1); if held > first + pace: held -= pace; ran = true; act.emit()


## Brings supplies: how many on the left, what they cost on the right. While you cannot pay, a thin line shows how near you are.
class Buy extends Held:
	var a := ""; var b := ""; var near := 0.0
	func _init(h := 46.0) -> void: super(); custom_minimum_size = Vector2(120, h); size_flags_horizontal = SIZE_EXPAND_FILL; Kit.paint(self, "wait")
	func put(word: String, price: String, ok: bool, share: float) -> void:
		share = snappedf(clampf(share, 0.0, 1.0), 0.01); if word == a and price == b and ok == can and share == near: return
		if ok != can: Kit.paint(self, "go" if ok else "wait")
		a = word; b = price; can = ok; near = share; mouse_default_cursor_shape = CURSOR_POINTING_HAND if ok else CURSOR_ARROW; queue_redraw()
	func _draw() -> void:
		var c := Pal.ON if can else Pal.MUTED; var y := size.y / 2 + 6; var z := 17 if size.y > 40.0 else 16; draw_string(Kit.sans(true), Vector2(16, y), a, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c); Kit.priced(self, Vector2(size.x - 16, y), b, z, c, 1.0 if can else 0.6)
		if not can: draw_rect(Rect2(8, size.y - 6, size.x - 16, 2), Color("0b1020")); draw_rect(Rect2(8, size.y - 6, (size.x - 16) * near, 2), MINE)


## The big button of the fight. Without attacks it fills up again until the next one is there.
class Hit extends Held:
	var word := ""; var line := ""; var v := 0.0; var t := 0.0; var moves := true; var down := 0.0
	func _init(h: float) -> void:
		super(); pace = 0.30; first = 0.30; word = RaidBits.u.attack; custom_minimum_size = Vector2(0, h); size_flags_horizontal = SIZE_EXPAND_FILL; resized.connect(func() -> void: pivot_offset = size / 2); for q in ["normal", "hover", "pressed", "disabled"]: add_theme_stylebox_override(q, StyleBoxEmpty.new())
		var ring := Kit.flat(Color(0, 0, 0, 0), 8, Pal.CREAM); ring.draw_center = false; ring.set_border_width_all(2); ring.set_expand_margin_all(3.0); add_theme_stylebox_override("focus", ring); mouse_entered.connect(queue_redraw); mouse_exited.connect(queue_redraw)
	func put(ok: bool, under: String, share: float, motion: bool) -> void:
		share = snappedf(share, 0.002); if ok == can and under == line and share == v and motion == moves: return
		can = ok; line = under; v = share; moves = motion; mouse_default_cursor_shape = CURSOR_POINTING_HAND if ok else CURSOR_ARROW; queue_redraw()
	func bump() -> void: if moves: down = 1.0; queue_redraw()
	func _process(d: float) -> void: super(d); if can and moves or down > 0.0: t += d; down = maxf(0.0, down - d * 6.0); queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2(0, 3.0 * down), size - Vector2(0, 3.0 * down)); var mid := HORIZONTAL_ALIGNMENT_CENTER; var f := Kit.sans(true); var y := size.y / 2 + 3.0 * down
		if not can:
			draw_style_box(Kit.flat(Color("111829"), 8, RaidBits.EDGE), r); if v > 0.0: draw_style_box(Kit.flat(Color("2a3862"), 6), Rect2(3, 3, maxf(12.0, (size.x - 6) * v), size.y - 6))
			if Phone.tall_ and f.get_string_size(line, mid, -1, 16).x > size.x - 12:
				draw_multiline_string(f, Vector2(6, y - 3), line, mid, size.x - 12, 15, 2, Pal.CREAM); return
			draw_string(f, Vector2(0, y + 7), line, mid, size.x, 16 if Phone.tall_ else 20, Pal.CREAM); return
		var g := 0.5 - 0.5 * cos(t * 2.8) if moves else 0.6; for i in 4: draw_style_box(Kit.flat(Color(1.0, 0.68, 0.28, 0.045 + 0.05 * g), 10 + i * 3), r.grow(2.0 + i * 3.0))
		var s := Kit.flat((Color("ffd884") if is_hovered() else Color("f7b63e").lerp(Color("ffcc66"), g)).lerp(Color("fff4d8"), down * 0.7), 8, Color("8a5c14")); s.border_width_bottom = 4; draw_style_box(s, r); draw_rect(Rect2(8, r.position.y + 1, size.x - 16, 1.4), Color(1, 0.95, 0.82, 0.75))
		if moves: var x := fmod(t, 3.4) / 0.9 * (size.x + 160.0) - 110.0; if x < size.x - 60.0: draw_colored_polygon(PackedVector2Array([Vector2(maxf(4, x + 26), 5), Vector2(maxf(5, x + 76), 5), Vector2(maxf(5, x + 50), size.y - 5), Vector2(maxf(4, x), size.y - 5)]), Color(1, 1, 1, 0.20))
		var z := 30 if size.y > 74.0 else 24; var w := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; var up := size.y * 0.115; draw_string(f, Vector2(0, y - up + z * 0.33), word, mid, size.x, z, Color("231a05")); draw_string(f, Vector2(0, y - up + z * 0.33 + 22), line, mid, size.x, 16, Pal.ON_2)
		if size.x > w + z * 3.4: for x: float in [-1.0, 1.0]: Kit.emblem(self, "sword", Vector2(size.x / 2 + x * (w / 2 + z * 1.1), y - up), z / 34.0, Color("7a4c10"))


## The special attack of your class, beside the big button: its sign and name, what it does, and one mark for every attack that has charged it. Blue and lit when it can be used.
class Skill extends Held:
	var role := 0; var n := 0; var most := 5; var t := 0.0; var moves := true; var down := 0.0
	func _init(h: float) -> void:
		super(); first = INF; custom_minimum_size = Vector2(150, h); size_flags_horizontal = SIZE_EXPAND_FILL; for q in ["normal", "hover", "pressed", "disabled"]: add_theme_stylebox_override(q, StyleBoxEmpty.new())
		var ring := Kit.flat(Color(0, 0, 0, 0), 8, Pal.CREAM); ring.draw_center = false; ring.set_border_width_all(2); ring.set_expand_margin_all(3.0); add_theme_stylebox_override("focus", ring); mouse_entered.connect(queue_redraw); mouse_exited.connect(queue_redraw); act.connect(func() -> void: if moves: down = 1.0)
	func put(which: int, ok: bool, have: int, room: int, motion: bool) -> void:
		if which == role and ok == can and have == n and room == most and motion == moves and tooltip_text != "": return
		role = which; can = ok; n = have; most = room; moves = motion; tooltip_text = RaidBits.u.skills[role].tip % most; mouse_default_cursor_shape = CURSOR_POINTING_HAND if ok else CURSOR_ARROW; queue_redraw()
	func _process(d: float) -> void: super(d); if can and moves or down > 0.0: t += d; down = maxf(0.0, down - d * 5.0); queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2(0, 3.0 * down), size - Vector2(0, 3.0 * down)); var f := Kit.sans(true); var tall := size.y > 74.0; var w: Dictionary = RaidBits.u.skills[role]; var full := n >= most; var g := 0.5 - 0.5 * cos(t * 2.8) if moves else 0.6
		if can: for i in 3: draw_style_box(Kit.flat(Color(0.45, 0.72, 1.0, 0.05 + 0.06 * g), 10 + i * 3), r.grow(2.0 + i * 3.0))
		var s := Kit.flat((Color("3f74c4") if is_hovered() else Color("2f5da8").lerp(Color("3a6cbc"), g)).lerp(Color("bcdcff"), down * 0.7) if can else Color("111829"), 8, Color("9fccff") if can else RaidBits.EDGE); s.border_width_bottom = 3 if can else 1; draw_style_box(s, r)
		var c := Color.WHITE if can else Pal.CREAM if full else Pal.MUTED; var z := 18 if tall else 16; var y := r.position.y + (28.0 if tall else 22.0); var wide := f.get_string_size(w.name, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; var from := (size.x - wide - z - 6.0) / 2.0
		Kit.emblem(self, ["bow", "staff", "shield"][role], Vector2(from + z * 0.5, y - z * 0.34), z / 30.0, c); draw_string(f, Vector2(from + z + 6.0, y), w.name, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c); draw_string(Kit.sans(), Vector2(0, y + (21.0 if tall else 18.0)), w.says, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color("dcebff") if can else Pal.MUTED)
		var gap := 4.0; var room := minf(size.x - 24.0, 150.0); var one := (room - gap * (most - 1)) / most; var h := 8.0 if tall else 7.0
		for i in most: draw_style_box(Kit.flat(Color("a9d4ff") if i < n else Color("0b1020"), 3, Color.TRANSPARENT if i < n else RaidBits.EDGE), Rect2((size.x - room) / 2.0 + i * (one + gap), size.y - (17.0 if tall else 13.0), one, h))


## The weak spot on the boss: a mark that is easy to hit and stays for some seconds. The line around it runs out; without moving pictures it stays until you attack it.
class Spot extends Button:
	const LONG := 7.0
	var left := LONG; var moves := true; var t := 0.0
	func _init(motion: bool) -> void: moves = motion; size = Vector2(92, 92); custom_minimum_size = size; pivot_offset = size / 2; mouse_default_cursor_shape = CURSOR_POINTING_HAND; tooltip_text = RaidBits.u.spot_tip % int(GuildState.num.spot_more); for q in ["normal", "hover", "pressed", "disabled", "focus"]: add_theme_stylebox_override(q, StyleBoxEmpty.new())
	func _process(d: float) -> void:
		if not moves: return
		t += d; left -= d; queue_redraw(); if left <= 0.0: queue_free()
	func _draw() -> void:
		var m := size / 2; var g := 0.5 - 0.5 * cos(t * 4.0) if moves else 0.5; var a := clampf(left * 2.0, 0.0, 1.0); var c := Color("ffd35c", a); var r := 27.0 + 2.5 * g
		draw_circle(m, r + 8.0, Color(1.0, 0.72, 0.25, (0.16 + 0.14 * g) * a), true, -1, true); draw_circle(m, r, Color(0.08, 0.05, 0.10, 0.42 * a), true, -1, true); draw_arc(m, r, -PI / 2, -PI / 2 + TAU * (left / LONG if moves else 1.0), 48, c, 4.0, true); draw_circle(m, 6.0, c, true, -1, true)
		for i in 4: var q := Vector2.from_angle(i * PI / 2); draw_line(m + q * 13.0, m + q * (r + 6.0), c, 3.0, true)
		var f := Kit.sans(true); var s := "+%d%%" % int(GuildState.num.spot_more); var at := Vector2(0, size.y - 1.0); draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, 7, Color("1a1020", 0.9 * a)); draw_string(f, at, s, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, c)


## Your attacks: one mark each. The next one fills while it comes back.
class Pips extends Control:
	var n := 0; var most := 10; var v := 0.0
	func _init(h := 20.0) -> void: custom_minimum_size = Vector2(0, h); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_horizontal = SIZE_EXPAND_FILL
	func put(have: int, room: int, next: float) -> void: next = snappedf(next, 0.01); if have != n or room != most or next != v: n = have; most = room; v = next; queue_redraw()
	func _draw() -> void:
		var gap := 5.0; var w := (size.x - gap * (most - 1)) / most
		for i in most:
			var r := Rect2(i * (w + gap), 0, w, size.y); draw_style_box(Kit.flat(Color("0b1020"), 4, RaidBits.EDGE), r)
			if i < n: draw_style_box(Kit.flat(Color("f4b540"), 3), r.grow(-2.0)); draw_rect(Rect2(r.position + Vector2(4, 3), Vector2(w - 8, 2)), Color(1, 1, 1, 0.45))
			elif i == n and v > 0.0: draw_style_box(Kit.flat(Color("7a6233"), 3), Rect2(r.position + Vector2(2, 2), Vector2(maxf(4.0, (w - 4) * v), size.y - 4)))


## The health all share, and the gold on the way: at 75, 50 and 25 percent, and when it falls.
class Health extends Control:
	var v := 1.0; var late := 1.0; var words := ""; var gold: Array[String] = ["", "", "", ""]; var done := 0; var jolt := 0.0; var pop := 0.0; var popped := -1; var tall := 26.0; var moves := true
	func _init(bar_h: float) -> void: tall = bar_h; custom_minimum_size = Vector2(0, bar_h + 26); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_horizontal = SIZE_EXPAND_FILL
	func put(x: float, line: String, pays: Array[String], got: int, now: bool) -> void:
		if x == v and line == words and pays == gold and got == done and not now: return
		if got > done and not now and moves: popped = got - 1; pop = 1.0
		if x < v and not now: jolt = 1.0
		v = x; words = line; gold = pays; done = got; if now or not moves: late = v; jolt = 0.0
		queue_redraw()
	func fill() -> void: var to := v; late = 0.0; var t := create_tween(); t.tween_method(func(x: float) -> void: v = x * to; late = v; queue_redraw(), 0.0, 1.0, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	func _process(d: float) -> void:
		if late <= v and jolt <= 0.0 and pop <= 0.0: return
		late = maxf(v, late - d * (0.10 + (late - v) * 1.6)); jolt = maxf(0.0, jolt - d * 4.0); pop = maxf(0.0, pop - d * 0.8); queue_redraw()
	func _draw() -> void:
		var z := size.x; var r := Rect2(0, 0, z, tall); var f := Kit.sans(true); draw_style_box(Kit.flat(Color("0b1020", 0.95), 6, Color("c79a45")), r); var w := z - 6.0
		if late > v: draw_style_box(Kit.flat(Color("f3d9a6"), 4), Rect2(3, 3, maxf(4.0, w * late), tall - 6))
		if v > 0.0: draw_style_box(Kit.flat(Color("c23a3f").lerp(Color("ff9a86"), jolt * 0.7), 4), Rect2(3, 3, maxf(4.0, w * v), tall - 6)); draw_rect(Rect2(5, 4, maxf(0.0, w * v - 4), (tall - 6) * 0.34), Color(1, 1, 1, 0.20))
		draw_string_outline(f, Vector2(0, tall / 2 + 6), words, HORIZONTAL_ALIGNMENT_CENTER, z, 16, 5, Color("1a0a10", 0.85)); draw_string(f, Vector2(0, tall / 2 + 6), words, HORIZONTAL_ALIGNMENT_CENTER, z, 16, Pal.CREAM)
		for i in 4:
			var x := z * (0.75 - 0.25 * i); var got := i < done; var hot := pop if popped == i else 0.0; var c := Pal.GOOD if got else GOLD; var s: String = "%d%%" % (75 - 25 * i) if i < 3 else RaidBits.u.at_win; var wide := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + f.get_string_size(gold[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 30.0
			if i < 3: for y: Array in [[2.0, 7.0], [tall - 7.0, tall + 5.0]]: draw_line(Vector2(x, y[0]), Vector2(x, y[1]), GOLD if not got else Pal.GOOD, 2.0)
			var at := Vector2(x - wide / 2 if i < 3 else 0.0, tall + 21)
			if Phone.tall_: at.x = (3 - i) * z * 0.25 + maxf(0, (z * 0.25 - wide) / 2)
			if hot > 0.0: draw_style_box(Kit.flat(Color(1.0, 0.8, 0.4, 0.5 * hot), 8), Rect2(at.x - 8, tall + 5, wide + 16, 21))
			draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.MUTED); at.x += f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 8
			if got: draw_polyline(PackedVector2Array([at + Vector2(1, -6), at + Vector2(6, -1), at + Vector2(14, -11)]), c, 2.2, true)
			else: Kit.coin(self, at + Vector2(7, -5), 7.0)
			draw_string(f, at + Vector2(19, 0), gold[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, c)


## The boss, wide, with room for words on the left (left) and a dark band below (under) for a bar. words and band are to be filled.
class Hero extends Control:
	var pic: RaidPic; var words: VBoxContainer; var band: Control; var small := false; var hot := false
	func _init(raid: Raid, n: int, z: Vector2, left: float, under: float, who: Array, dark := false) -> void:
		custom_minimum_size = z; clip_contents = true; small = z.y < 290.0; var w := raid.game.week_info(n); size_flags_horizontal = SIZE_EXPAND_FILL
		pic = RaidPic.new(w, n, z, false, dark, left, under * 0.5 if under > 60.0 else under, who, true); pic.lit = true; pic.set_anchors_preset(PRESET_FULL_RECT); pic.moves = raid.game.settings.motion; add_child(pic)
		words = Kit.col(6 if not small else 3); words.position = Vector2(24, 18 if not small else 10); words.mouse_filter = MOUSE_FILTER_IGNORE; add_child(words); words.add_child(RaidBits.shade(Kit.text(w.tower, 36 if not small else 27, Pal.CREAM, "serif")))
		if Phone.tall_:
			words.position = Vector2(12, 8); words.get_child(0).add_theme_font_size_override("font_size", 22)
		band = Control.new(); band.mouse_filter = MOUSE_FILTER_IGNORE; add_child(band); band.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); band.offset_left = 24; band.offset_right = -24; band.offset_top = -under; band.offset_bottom = 0
		var rim := Control.new(); rim.set_anchors_preset(PRESET_FULL_RECT); rim.mouse_filter = MOUSE_FILTER_IGNORE; add_child(rim); rim.draw.connect(func() -> void: var s := Kit.flat(Color(0, 0, 0, 0), 6, Color("8c7641")); s.draw_center = false; rim.draw_style_box(s, Rect2(Vector2.ZERO, rim.size)))
	## One line: a sign and words.
	func line(sign_: Control, s: String, c := Pal.CREAM, z := 17) -> Label:
		var h := Kit.row(9); h.mouse_filter = MOUSE_FILTER_IGNORE; words.add_child(h); return add_to(h, sign_, s, c, z)
	func add_to(h: Control, sign_: Control, s: String, c := Pal.CREAM, z := 17) -> Label:
		if sign_: var hold := CenterContainer.new(); hold.custom_minimum_size.x = 26; hold.mouse_filter = MOUSE_FILTER_IGNORE; hold.add_child(sign_); h.add_child(hold)
		var l := RaidBits.shade(Kit.text(s, z if not small else mini(z, 15), c, "bold")); l.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(l); return l
	## What it is weak to, in one line.
	func weakness(raid: Raid, n: int) -> void: var b := RaidBits.best(n); line(RaidBits.Sign.new(ICONS[b], 24.0, Pal.BEST), RaidBits.u.weak % raid.words.bars[b].name, Pal.BEST)
	## A dark plate behind the words, where the picture itself is not dark.
	func plate() -> void:
		var p := Panel.new(); p.mouse_filter = MOUSE_FILTER_IGNORE; p.add_theme_stylebox_override("panel", Kit.flat(Color(Pal.INK, 0.66), 8)); add_child(p); move_child(p, words.get_index()); words.position = Vector2(24, 14 if not small else 12)
		words.resized.connect(func() -> void: p.position = words.position - Vector2(12, 4); p.size = words.size + Vector2(26, 10))
	## Words that rise from a place on the picture and fade.
	func pop(s: String, at: Vector2, z: int, c: Color, kind := "bold", under := "") -> void:
		var dark := func(l: Label) -> Label: l.add_theme_constant_override("outline_size", 9); l.add_theme_color_override("font_outline_color", Color("1a1020", 0.92)); return PageBits.centred(l)
		var v := Kit.col(-6); v.mouse_filter = MOUSE_FILTER_IGNORE; add_child(v); v.add_child(dark.call(Kit.text(s, z, c, kind))); if under != "": v.add_child(dark.call(Kit.text(under, 20, c, "bold")))
		v.reset_size(); v.pivot_offset = v.size / 2; v.position = (at - v.size / 2).clamp(Vector2(4, 4), size - v.size - Vector2(4, 4)); var t := v.create_tween().set_parallel(); v.scale = Vector2.ONE * 0.5; t.tween_property(v, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(v, "position:y", v.position.y - 58.0, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT); t.tween_property(v, "modulate:a", 0.0, 0.45).set_delay(0.5); t.chain().tween_callback(v.queue_free)


## A plain board with a soft edge for everything under the picture.
static func board(gap := 6, small := false) -> Array: var v := Kit.col(gap); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; var p := PageBits.box(v, 16 if not small else 12, 13 if not small else 9); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return [p, v]


## One of the two words at the top of the panel.
class Tab extends Button:
	var on := false; var mark := false
	func _init(s: String, active: bool) -> void:
		on = active; text = s; mouse_default_cursor_shape = CURSOR_POINTING_HAND; add_theme_font_override("font", Kit.serif()); add_theme_font_size_override("font_size", 22)
		for n in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(n, Kit.flat(Color(0, 0, 0, 0), 0, Color.TRANSPARENT, 0, 4))
		for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: add_theme_color_override(n, Pal.CREAM if on or n == "font_hover_color" else Pal.FAINT)
	func put(m: bool) -> void: if m != mark: mark = m; queue_redraw()
	func _draw() -> void:
		if on: draw_rect(Rect2(0, size.y - 2, size.x, 2), Pal.EMBER)
		elif has_focus(true): draw_rect(Rect2(0, size.y - 2, size.x, 2), Pal.CREAM)
		if mark: draw_circle(Vector2(size.x + 9, 11), 3, Pal.EMBER, true, -1, true)


## The button of the guild pages.
class Go extends Button:
	var word := ""; var why := ""; var t := 0.0; var moves := true; var lit := 0.0
	func _init(s: String, h := 64.0) -> void:
		word = s; custom_minimum_size = Vector2(0, h); disabled = true; size_flags_horizontal = SIZE_EXPAND_FILL; resized.connect(func() -> void: pivot_offset = size / 2)
		for q in ["normal", "hover", "pressed", "disabled"]: add_theme_stylebox_override(q, StyleBoxEmpty.new())
		var ring := Kit.flat(Color(0, 0, 0, 0), 6, Pal.CREAM); ring.draw_center = false; ring.set_border_width_all(2); ring.set_expand_margin_all(3.0); add_theme_stylebox_override("focus", ring); mouse_entered.connect(queue_redraw); mouse_exited.connect(queue_redraw)
	func put(ok: bool, line: String, motion: bool, first := false) -> void:
		if ok != disabled and line == why and moves == motion: return
		if ok and disabled and motion and not first: t = 0.0; lit = 1.0; scale = Vector2(1.03, 1.12); create_tween().tween_property(self, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		disabled = not ok; why = line; moves = motion; mouse_default_cursor_shape = CURSOR_POINTING_HAND if ok else CURSOR_ARROW; queue_redraw()
	func _process(d: float) -> void: if not disabled and moves: t += d; lit = maxf(0.0, lit - d * 1.6); queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size); var m := size.x / 2; var mid := HORIZONTAL_ALIGNMENT_CENTER
		if disabled: draw_style_box(Kit.flat(Color("111829"), 5, Color("46557d")), r); draw_string(Kit.sans(true), Vector2(0, size.y / 2 - 5), word, mid, size.x, 18, Pal.FAINT); draw_string(Kit.sans(true), Vector2(0, size.y / 2 + 18), why, mid, size.x, 16, Pal.CREAM); return
		var g := 0.5 - 0.5 * cos(t * 2.8) if moves else 0.6
		for i in 4: draw_style_box(Kit.flat(Color(1.0, 0.68, 0.28, 0.045 + 0.05 * g), 8 + i * 3), r.grow(2.0 + i * 3.4))
		var s := Kit.flat((Color("ffd884") if is_hovered() else Color("f7b63e").lerp(Color("ffcc66"), g)).lerp(Color("fff4d8"), lit), 6, Color("8a5c14")); s.border_width_bottom = 4; draw_style_box(s, r)
		if moves:        # a light runs over it now and then
			var x := fmod(t, 3.4) / 0.9 * (size.x + 160.0) - 110.0
			if x < size.x - 60.0: draw_colored_polygon(PackedVector2Array([Vector2(maxf(4, x + 26), 2), Vector2(maxf(5, x + 76), 2), Vector2(maxf(5, x + 50), size.y - 5), Vector2(maxf(4, x), size.y - 5)]), Color(1, 1, 1, 0.20))
		draw_rect(Rect2(6, 1, size.x - 12, 1.4), Color(1, 0.95, 0.82, 0.75)); var z := 27 if size.y > 56.0 else 22; var w := Kit.sans(true).get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; draw_string(Kit.sans(true), Vector2(0, size.y / 2 + z * 0.33), word, mid, size.x, z, Color("231a05"))
		for x: float in [-1, 1]: draw_colored_polygon(Kit.star(Vector2(m + x * (w / 2 + 30), size.y / 2), z * 0.36), Color("7a4c10")); draw_colored_polygon(Kit.star(Vector2(m + x * (w / 2 + 56), size.y / 2), z * 0.24), Color("7a4c10", 0.7))
