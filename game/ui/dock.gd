class_name Dock extends Control
## The menu: one icon for each page down the left edge, in the order of the number keys. An icon appears when its page means something, and shines a little the first time.

const WIDE := 88.0
static var TALL := 79.0 if Phone.on else 80.0
static var TOP := 1.0 if Phone.on else 8.0
signal chosen(k: String)
var items := {}
var motion := true
var settled := false                 # from now on a new icon is news
const LOW := 62.0                    # on a phone held upright it lies along the foot, and this is how tall it is


func setup(motion_: bool) -> void:
	motion = motion_; mouse_filter = MOUSE_FILTER_STOP; var n := 1
	for q: Array in Hud.words.dock: var b := Item.new(q[0], q[1], Phone.word("%s  (%d)" % [q[2], n])); b.dock = self; b.visible = false; b.pressed.connect(func() -> void: b.fresh = 0.0; chosen.emit(q[0])); items[q[0]] = b; add_child(b); n += 1


## Puts the icon there or takes it away. True if it is there for the first time.
func offer(k: String, yes: bool) -> bool:
	var b: Item = items[k]; if b.visible == yes: return false
	b.visible = yes; place()
	if not yes or not settled: return false
	if Phone.tall_: b.shine(); return true
	b.shine(); if motion: b.position.x = -WIDE; b.create_tween().tween_property(b, "position:x", Phone.edge.x, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return true
## Under each other at the left, or side by side along the foot. On a phone that is turned round the camera hole is on the other side.
func place() -> void:
	var there: Array = items.values().filter(func(x: Item) -> bool: return x.visible); var y := TOP; var wide := minf(130.0, size.x / maxf(1.0, there.size())); var left := (size.x - wide * there.size()) / 2.0
	for i in there.size():
		var x: Item = there[i]; if Phone.tall_: x.fit(Vector2(wide, LOW)); x.position = Vector2(left + wide * i, 0)
		else: x.fit(Vector2(WIDE, TALL)); x.position = Vector2(Phone.edge.x, y); y += TALL
	queue_redraw()
func any() -> bool: return items.values().any(func(b: Item) -> bool: return b.visible)


func _draw() -> void:
	if Phone.tall_: draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([Color("1d284c"), Color("1d284c"), Color("0c1224"), Color("0c1224")])); draw_rect(Rect2(0, 0, size.x, 1), Color(Pal.GOLD, 0.65)); return
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([Color("1b2546"), Color("1b2546"), Color("0e1529"), Color("0e1529")])); draw_rect(Rect2(size.x - 1, 0, 1, size.y), Color(Pal.GOLD, 0.65))


## One page: its picture, its name, and how things stand there: a few letters, or a dot when something can be done.
class Item extends Button:
	var dock: Dock; var kind := ""; var word := ""; var status := ""; var lit := false; var on := false; var mark := false; var fresh := 0.0; var icon_: Kit.Icon
	func _init(k: String, w: String, tip: String) -> void:
		kind = k; name = k; word = w; tooltip_text = tip; Hud._bare(self); size = Vector2(Dock.WIDE, Dock.TALL); custom_minimum_size = size; focus_mode = FOCUS_NONE; set_process(false)
		icon_ = Kit.Icon.new(k, ""); icon_.mouse_filter = MOUSE_FILTER_IGNORE; icon_.size = icon_.custom_minimum_size; icon_.scale = Vector2(1.35, 1.35); icon_.position = Vector2(Dock.WIDE / 2 - 19 * 1.35, 13); add_child(icon_)
	func fit(z: Vector2) -> void:
		if size == z: return
		custom_minimum_size = z; size = z; var k := 1.2 if Phone.tall_ else 1.35; icon_.scale = Vector2(k, k); icon_.position = Vector2(z.x / 2 - 19 * k, 5.0 if Phone.tall_ else 13.0); queue_redraw()
	## hot: something is waiting there.
	func say(s: String, hot := false) -> void: if s != status or hot != lit: status = s; lit = hot; queue_redraw()
	func dot(yes: bool) -> void: if yes != mark: mark = yes; queue_redraw()
	func shine() -> void: fresh = 9.0; set_process(dock.motion); queue_redraw()
	func _process(d: float) -> void: fresh = maxf(0.0, fresh - d); queue_redraw(); if fresh <= 0.0: set_process(false)
	func _draw() -> void:
		if Phone.tall_: _low(); return
		var over := is_hovered(); icon_.main = on or over or fresh > 0.0; icon_.hue = Pal.area(kind).lerp(Pal.CREAM, 0.30) if on else Color("ffe2a0") if fresh > 0.0 else Color(0, 0, 0, 0); icon_.queue_redraw(); var r := Rect2(6, 3, size.x - 12, size.y - 6)
		if fresh > 0.0 and not on:        # new: a gold frame with light inside, which comes and goes slowly
			var u := 0.5 + 0.5 * sin(fresh * 4.0) if dock.motion else 1.0; var s := Kit.level("raised"); s.radius = 9; s.shade = 0; s.thick = 2; s.bg = Pal.HOVER; s.frame = Pal.GOLD.lerp(Color("ffe6a4"), u); s.up = Color(1.0, 0.84, 0.45, 0.20 + 0.20 * u); draw_style_box(s, r)
		if on: var s := Kit.level("raised"); s.radius = 9; s.shade = 0; s.frame = Color(Pal.GOLD, 0.65); s.bg = Pal.HOVER.lerp(Pal.area(kind), 0.10); draw_style_box(s, r)
		elif over: draw_style_box(Kit.flat(Color(Pal.HOVER, 0.55), 9), r)
		if on: draw_style_box(Kit.flat(Pal.EMBER, 1), Rect2(1, 14, 3, size.y - 28))
		draw_string(Kit.sans(true), Vector2(0, size.y - 11), word, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Pal.CREAM if on or over or fresh > 0.0 else Pal.MUTED)
		if status != "":
			var tw := Kit.sans(true).get_string_size(status, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x; var b := Rect2(size.x - tw - 15, 1, tw + 12, 19); draw_style_box(Kit.flat(Pal.EMBER if lit else Pal.DEEP, 9, Pal.ON_2 if lit else Pal.LINE), b); draw_string(Kit.sans(true), Vector2(b.position.x + 6, 16), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.ON if lit else Pal.CREAM)
		elif mark: draw_circle(Vector2(size.x - 14, 12), 6.5, Pal.INK, true, -1, true); draw_circle(Vector2(size.x - 14, 12), 5.0, Pal.EMBER, true, -1, true)
	## A tab at the foot of a phone: the picture, the name under it, and what waits at its shoulder.
	func _low() -> void:
		var hot := on or fresh > 0.0 or button_pressed; icon_.main = hot; icon_.hue = Pal.area(kind).lerp(Pal.CREAM, 0.30) if on else Color("ffe2a0") if fresh > 0.0 else Color(0, 0, 0, 0); icon_.queue_redraw(); var m := size.x / 2
		if on: draw_style_box(Kit.flat(Color(Pal.area(kind), 0.22), 15), Rect2(m - 29, 5, 58, 32)); draw_style_box(Kit.flat(Pal.EMBER, 1), Rect2(m - 18, 0, 36, 3))
		elif fresh > 0.0: var u := 0.5 + 0.5 * sin(fresh * 4.0) if dock.motion else 1.0; draw_style_box(Kit.flat(Color(1.0, 0.84, 0.45, 0.10 + 0.14 * u), 15, Pal.GOLD.lerp(Color("ffe6a4"), u)), Rect2(m - 29, 5, 58, 32))
		draw_string(Kit.sans(true), Vector2(0, size.y - 8), Hud.words.phone.tabs.get(kind, word), HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Pal.CREAM if hot else Pal.MUTED)
		if status != "":
			var tw := Kit.sans(true).get_string_size(status, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x; var b := Rect2(minf(m + 9.0, size.x - tw - 12.0), 2, maxf(19.0, tw + 11.0), 19); draw_style_box(Kit.flat(Pal.EMBER if lit else Pal.DEEP, 9, Pal.ON_2 if lit else Pal.LINE), b); draw_string(Kit.sans(true), Vector2(b.position.x, 17), status, HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 14, Pal.ON if lit else Pal.CREAM)
		elif mark: draw_circle(Vector2(m + 20, 9), 6.5, Pal.INK, true, -1, true); draw_circle(Vector2(m + 20, 9), 5.0, Pal.EMBER, true, -1, true)
