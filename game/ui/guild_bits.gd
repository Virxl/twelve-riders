class_name GuildBits
## Small pieces the tabs of the Clan page share: faces, times, the bar in two tones, the clan coin, a field to write in, and a button that asks twice.

const YOU := Color("f3dda8")          # your part
const THEY := Color("6f9cf0")         # and everybody else's
const COIN := Color("a9c8ff")         # clan coins
const BAD := Color("ff9d8c")


static func words() -> Dictionary: return GuildState.data.ui
static func say(l: Label, s: String) -> void: if l.text != s: l.text = s
static func middle(c: Control) -> Control: c.size_flags_vertical = Control.SIZE_SHRINK_CENTER; return c
static func wide(c: Control) -> Control: c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return c
static func pane(inner: Control, px := 14, py := 11) -> PanelContainer: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Kit.level("card", px, py)); p.mouse_filter = Control.MOUSE_FILTER_PASS; p.add_child(inner); return p
## A line above and a smaller one below it.
static func pair(a: Control, b: Control) -> VBoxContainer: var v := Kit.col(-1); v.size_flags_vertical = Control.SIZE_SHRINK_CENTER; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(a); v.add_child(b); return v
static func scroll(p: Panels, inner: Control) -> ScrollContainer: var s := p._scroll(inner, 0.0); s.size_flags_vertical = Control.SIZE_EXPAND_FILL; s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return s


static func ago(at: float, now: float) -> String:
	var u := words(); var s := maxf(0.0, now - at); return u.now if s < 60.0 else str(u.ago[0]) % int(s / 60.0) if s < 3600.0 else str(u.ago[1]) % int(s / 3600.0) if s < 86400.0 else str(u.ago[2]) % int(s / 86400.0)
static func seen(m: Dictionary, me: bool, now: float) -> String: return words().seen_now if me or now - float(m.seen) < 180.0 else words().seen % ago(m.seen, now)


## A field for one line of text.
static func field(most: int, hint := "", z := 16, tall := 40.0) -> LineEdit:
	var f := LineEdit.new(); f.max_length = most; f.placeholder_text = hint; f.custom_minimum_size.y = Phone.tall(tall); f.context_menu_enabled = false; f.add_theme_font_override("font", Kit.sans()); f.add_theme_font_size_override("font_size", z); f.add_theme_color_override("font_color", Pal.CREAM); f.add_theme_color_override("font_placeholder_color", Pal.FAINT); f.add_theme_color_override("caret_color", Pal.EMBER)
	f.add_theme_stylebox_override("normal", Kit.flat(Pal.DEEP, 7, Color("6f7fa8"), 12, 4)); var ring := Kit.flat(Color(0, 0, 0, 0), 7, Pal.EMBER, 12, 4); ring.draw_center = false; f.add_theme_stylebox_override("focus", ring); return wide(f)


## The clan coin: blue and silver, with a banner on it, so that nobody takes it for gold.
static func coin(on: CanvasItem, m: Vector2, r: float, a := 1.0) -> void:
	on.draw_circle(m + Vector2(0, r * 0.10), r, Color(0.10, 0.14, 0.30, a), true, -1, true); on.draw_circle(m, r * 0.94, Color(0.80, 0.87, 0.98, a), true, -1, true); on.draw_circle(m, r * 0.74, Color(0.30, 0.44, 0.80, a), true, -1, true)
	var k := r * 0.42; on.draw_colored_polygon(PackedVector2Array([m + Vector2(-k, -k * 1.1), m + Vector2(k, -k * 1.1), m + Vector2(k, k * 1.2), m + Vector2(0, k * 0.55), m + Vector2(-k, k * 1.2)]), Color(0.95, 0.97, 1.0, a)); on.draw_arc(m, r * 0.84, PI * 1.05, PI * 1.60, 12, Color(1, 1, 1, a * 0.9), maxf(1.0, r * 0.13), true)
class Token extends Control:
	func _init(z := 18.0) -> void: custom_minimum_size = Vector2(z, z); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func _draw() -> void: GuildBits.coin(self, size / 2, custom_minimum_size.x / 2 - 0.5)


## The name of a title, or "".
static func title(m: Dictionary) -> String: return str(GuildState.item(str(m.get("title", ""))).get("name", ""))
## The sign of a leader or an officer, or null.
static func tag(rank: String) -> Tag: return Tag.new(words().ranks[rank], YOU if rank == GuildState.LEADER else Pal.BEST) if rank in [GuildState.LEADER, GuildState.OFFICER] else null


## What Person and Kit.Face need to draw a member. A look comes from another player's game, so nothing in it is taken for granted.
static func person(m: Dictionary) -> Dictionary:
	var l: Dictionary = m.look if m.get("look") is Dictionary else {}; var n := func(k: String, other: int, most: int) -> int: return clampi(int(GuildState._n(l.get(k), other)), 0, most)
	return {name = m.name, cloak = Pal.CLOAKS[n.call("cloak", 0, 11)], flame = Pal.FLAMES[n.call("flame", 0, 11)], i = 0, look = {skin = n.call("skin", 1, Pal.SKINS.size() - 1), hair = n.call("hair", 1, 6), tint = n.call("tint", 1, Pal.HAIRS.size() - 1), hat = n.call("hat", 0, 4), beard = n.call("beard", 0, 2), role = clampi(int(m.get("role", 0)), 0, 2)}}
## The face of a member, or only a shape when they are no longer here.
static func face(m: Dictionary, z: float) -> Control:
	if m.is_empty(): var c := PageBits.Medal.new("gang", z, Pal.FAINT); return c
	return Kit.Face.new(person(m), z)
## The same by id. Your own wears your equipment; what others wear is not known here.
static func face_of(guild: Guild, id: String, z: float) -> Control: return Kit.Face.new(guild.game.members()[0], z) if id == guild.link.me else face(guild.state().members.get(id, {}), z)


## A small round spot in the color of a share.
class Spot extends Control:
	var c := Color.WHITE
	func _init(col: Color) -> void: c = col; custom_minimum_size = Vector2(10, 10); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER
	func _draw() -> void: draw_circle(size / 2, 5.0, c, true, -1, true)
static func told(to: Control, c: Color, s := "") -> Label: to.add_child(Spot.new(c)); var l := Kit.text(s, 14, Pal.CREAM); to.add_child(l); return l


## What has been done, your part and the others' in two tones, with the count on it.
class Shares extends Control:
	var a := 0.0; var b := 0.0; var a_to := 0.0; var b_to := 0.0; var says := ""; var flash := 0.0
	func _init(h: float) -> void: custom_minimum_size = Vector2(0, h); mouse_filter = MOUSE_FILTER_IGNORE; set_process(false)
	func put(x: float, y: float, s: String, now: bool) -> void:
		if x == a_to and y == b_to and s == says and not now: return
		a_to = x; b_to = y; says = s; if now or x + y < a + b: a = x; b = y
		set_process(true); queue_redraw()
	func _process(d: float) -> void:
		var f := 1.0 - exp(-d * 9.0); a = lerpf(a, a_to, f); b = lerpf(b, b_to, f); flash = maxf(0.0, flash - d * 2.4); queue_redraw()
		if absf(a - a_to) + absf(b - b_to) < 0.002 and flash <= 0.0: a = a_to; b = b_to; set_process(false)
	func _draw() -> void:
		var r := int(size.y / 2.0); draw_style_box(Kit.flat(Pal.DEEP, r, Pal.LINE), Rect2(Vector2.ZERO, size)); var w := size.x - 4.0; var h := size.y - 4.0; var both := minf(1.0, a + b)
		if both > 0.0: draw_style_box(Kit.flat(GuildBits.THEY, r - 2), Rect2(2, 2, maxf(h, w * both), h))
		if a > 0.0:
			var s := Kit.flat(GuildBits.YOU.lerp(Color.WHITE, flash), r - 2); if b > 0.0 and w * a < w * both - h: s.corner_radius_top_right = 0; s.corner_radius_bottom_right = 0
			draw_style_box(s, Rect2(2, 2, maxf(h if b <= 0.0 else 6.0, w * a), h))
		var f := Kit.sans(true); var y := size.y / 2.0 + 5.0; var half := f.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x / 2.0 + 3.0; var on_you := w * minf(a, 1.0) > size.x / 2.0 + half        # dark words where your part lies under all of them
		if not on_you: draw_string_outline(f, Vector2(0, y), says, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, 6, Pal.DEEP)
		draw_string(f, Vector2(0, y), says, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Pal.ON if on_you else Pal.CREAM)


## One of the words that lead to the tabs. A dot says that something waits there.
class Tab extends Button:
	var on := false; var mark := false
	func _init(s: String, active: bool) -> void:
		on = active; text = s; mouse_default_cursor_shape = CURSOR_POINTING_HAND; add_theme_font_override("font", Kit.serif()); add_theme_font_size_override("font_size", 21); size_flags_vertical = SIZE_SHRINK_CENTER; if Phone.on: custom_minimum_size.y = 44.0
		for n in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(n, Kit.flat(Color(0, 0, 0, 0), 0, Color.TRANSPARENT, 0, 3))
		for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: add_theme_color_override(n, Pal.CREAM if on or n == "font_hover_color" else Pal.FAINT)
	func put(m: bool) -> void: if m != mark: mark = m; queue_redraw()
	func _draw() -> void:
		if on: draw_rect(Rect2(0, size.y - (2 if not Phone.on else 5), size.x, 2), Pal.GOLD)
		elif has_focus(true): draw_rect(Rect2(0, size.y - 2, size.x, 2), Pal.CREAM)
		if mark: draw_circle(Vector2(size.x + 8, 10), 4, Pal.EMBER, true, -1, true)


## On a phone an action in the member sheet is easy to brush by mistake.
static func action(word: String, kind: String, do_it: Callable) -> Button:
	if Phone.tall_:
		var ask := Sure.new(word, word + "?", kind); ask.yes.connect(do_it); return ask
	var b := Kit.button(word, kind); b.pressed.connect(do_it); return b


## For what cannot be taken back: the first click asks, the second does it.
class Sure extends Button:
	signal yes
	var word := ""; var ask := ""; var kind := "soft"; var left := 0.0
	func _init(s: String, question: String, k := "soft") -> void:
		word = s; ask = question; kind = k; text = s; focus_mode = FOCUS_ALL; mouse_default_cursor_shape = CURSOR_POINTING_HAND; add_theme_font_override("font", Kit.sans(true)); add_theme_font_size_override("font_size", 14); Kit.paint(self, k); set_process(false); pressed.connect(_press)
	func _press() -> void:
		if left > 0.0: calm(); yes.emit(); return
		left = 4.0; text = ask; var s := Kit.flat(Color("5a2430"), 7, Color("e08a7c"), 14, 6); for n in ["normal", "hover", "pressed"]: add_theme_stylebox_override(n, s)
		for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: add_theme_color_override(n, Pal.CREAM)
		set_process(true)
	func calm() -> void: left = 0.0; text = word; Kit.paint(self, kind); set_process(false)
	func _process(d: float) -> void: left -= d; if left <= 0.0: calm()


## What somebody is: the leader or an officer.
class Tag extends PanelContainer:
	func _init(s: String, c: Color) -> void: mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER; add_theme_stylebox_override("panel", Kit.flat(Color(c, 0.14), 6, Color(c, 0.7), 7, 0)); add_child(Kit.text(s, 14, c, "bold"))
