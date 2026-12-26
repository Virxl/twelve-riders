class_name Start extends Control
## Everything before the guild town: choosing a character, making a new one, and a few lines about why you came.

signal darkness                                   # the moment in the opening when the storm closes in
signal chosen(what: String, who: Dictionary)      # "play", "new", "keep", "deleted" or "quit"; who.slot says which character

var game: Game
var words: Dictionary
var who := {}
var page := ""
var stage := Control.new()          # 1280 by 720, kept in the middle
var veil := ColorRect.new()
var cast: Array = []                # the characters there are, null where there is room
var slot := 0                       # the one being made
var keep := false                   # an older town without a face: make the character, keep the town
var looks: Array[Dictionary] = []   # the six people to choose from
var picked := 0
var people: Array[Little] = []
var littles: Array[Role] = []        # the three classes
var view_: Person.Portrait
const GOLD := Color("e3b65a")
var name_edit: LineEdit
var go: Button
var line_n := 0
var told: Label
var busy := false
var telling: Tween
var no_: Button                      # the way out of the question whether to delete
var back_: Button; var again_: Button
var low := false                     # the screen of a phone, sideways: everything stands closer, and the stage is as wide as the glass
var card := Vector2(300, 420); var high := 196.0        # how large a character stands on its card


func _exit_tree() -> void:
	for g: Game in cast: if g: g.let_go()
func setup(g: Game, all: Array) -> void:
	game = g; cast = all; words = g.first; set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_STOP
	veil.set_anchors_preset(PRESET_FULL_RECT); veil.mouse_filter = MOUSE_FILTER_IGNORE; veil.color = Color(0.025, 0.045, 0.11, 0.0); add_child(veil); stage.size = Vector2(1280, 720); stage.mouse_filter = MOUSE_FILTER_PASS; add_child(stage); resized.connect(_fit)


func _fit() -> void:
	low = Phone.on and size.y < 700.0; var z := Vector2(1280, 720); var e := Phone.edge; if low: z = Vector2(size.x - maxf(16.0, e.x) - maxf(16.0, e.z), size.y - e.y - e.w)
	if Phone.tall_: low = true; z = Vector2(minf(size.x - 32.0, 560.0), size.y - e.y - e.w - 20.0)
	var other := z != stage.size; stage.size = z; card = Vector2(300, 420); high = 196.0; if low: card = Vector2(minf(300.0, floorf((z.x - 32.0) / 3.0)), z.y - 168.0); high = z.y - 372.0
	stage.position = (((size - z) / 2) if not low else Vector2(maxf(16.0, e.x), e.y) if not Phone.tall_ else Vector2((size.x - z.x) / 2, e.y + 10.0)).round(); stage.queue_redraw(); if other and not busy and page in ["title", "maker", "opening", "account", "form", "spare", "bring"]: _build()


func open(p: String) -> void:
	page = p; busy = true
	if stage.get_child_count() > 0: var t := create_tween(); t.tween_property(stage, "modulate:a", 0.0, 0.22); await t.finished
	page = ""; _fit(); page = p; busy = false; _build()
	create_tween().tween_property(veil, "color:a", {title = 0.30, maker = 0.50, opening = 0.62}.get(p, 0.55), 0.5); create_tween().tween_property(stage, "modulate:a", 1.0, 0.35)


func _build() -> void:
	for c in stage.get_children(): stage.remove_child(c); c.queue_free()
	match page:
		"title": _title()
		"account":
			if Account.one == null or Account.one.user == "": form = "login"; _enter()
			else: _account()
		"form": _enter()
		"spare": _spare()
		"bring": _bring()
		"maker": _maker()
		"opening": _opening()


func _at(c: Control, x: float, y: float, w := 0.0, h := 0.0) -> Control:
	stage.add_child(c); c.position = Vector2(x, y); if w > 0: c.custom_minimum_size = Vector2(w, h); c.size = Vector2(w, h)
	return c


# ---- your characters

func _title() -> void:
	if Phone.tall_: _title_tall(); return
	var mid := stage.size.x / 2; var big := 76 if not low else 40
	var back := Shade.new(); back.mouse_filter = MOUSE_FILTER_IGNORE; _at(back, -700, -20, 2680, 210 if not low else 130)
	var t := Kit.text("Guildmoor", big, Color("fff3d6"), "serif"); var wide := Kit.serif().get_string_size(t.text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x; var x := mid - wide / 2; t.add_theme_color_override("font_shadow_color", Color(0.02, 0.04, 0.12, 0.75)); t.add_theme_constant_override("shadow_outline_size", 3); t.add_theme_constant_override("shadow_offset_y", 3); t.add_theme_constant_override("shadow_offset_x", 0); _at(t, x, 14 if not low else 5)
	_at(Rule.new(), mid - 200, 114 if not low else 52, 400, 16)
	var here := range(cast.size()).filter(func(i: int) -> bool: return cast[i] != null); here.sort_custom(func(a: int, b: int) -> bool: return cast[a].last_seen > cast[b].last_seen)        # played last comes first
	var sub := Kit.text("%s  ·  %s" % [words.title.choose, words.title.count % [here.size(), cast.size()]] if not here.is_empty() else words.title.none, 19 if not low else 16, Pal.CREAM); if _broken(): sub.text = words.title.broken; sub.add_theme_color_override("font_color", Pal.EMBER)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _at(sub, mid - 400, 140 if not low else 68, 800, 28)
	var n := here.size() + int(here.size() < cast.size()); var gap := 24.0 if not low else 16.0; var left := mid - (n * card.x + (n - 1) * gap) / 2; var first_: Button
	if here.size() < cast.size(): first_ = _new_card(left); left += card.x + gap
	for k in here.size(): var b := _card(here[k], left); left += card.x + gap; if k == 0: first_ = b
	var q := Kit.button(words.title.quit, "soft", 15); q.pressed.connect(func() -> void: chosen.emit("quit", {})); _at(q, mid - 50, 632 if not low else stage.size.y - 48, 100, Phone.tall(38.0)); var ver := Kit.text((Hud.words.update.done if Updater.just_done() else Hud.words.update.here) % Updater.now_(), 14, Pal.GOOD if Updater.just_done() else Pal.MUTED); ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _at(ver, mid - 200 if not low else 0.0, 682 if not low else stage.size.y - 36, 400 if not low else 260, 22); if low: ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_who_am_i()
	if first_: _take.call_deferred(first_)


## The same on a phone held upright: the name in the sky, the town in the middle, and your characters below each other where the thumb is. Android has its own way out, so there is no button for it.
func _title_tall() -> void:
	var z := stage.size; var back := Shade.new(); back.mouse_filter = MOUSE_FILTER_IGNORE; _at(back, -700, -20, 2680, 250); var big := 58; var t := Kit.text("Guildmoor", big, Color("fff3d6"), "serif"); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; t.add_theme_color_override("font_shadow_color", Color(0.02, 0.04, 0.12, 0.75)); t.add_theme_constant_override("shadow_outline_size", 3); t.add_theme_constant_override("shadow_offset_y", 3); t.add_theme_constant_override("shadow_offset_x", 0); _at(t, 0, 58, z.x, 74); _at(Rule.new(), z.x / 2 - 170, 138, 340, 16)
	var here := range(cast.size()).filter(func(i: int) -> bool: return cast[i] != null); here.sort_custom(func(a: int, b: int) -> bool: return cast[a].last_seen > cast[b].last_seen)
	var sub := Kit.text(words.title.choose if not here.is_empty() else words.title.none, 17, Pal.CREAM); if _broken(): sub.text = words.title.broken; sub.add_theme_color_override("font_color", Pal.EMBER)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _at(sub, 0, 158, z.x, 28)
	var ver := Kit.text((Hud.words.update.done if Updater.just_done() else Hud.words.update.here) % Updater.now_(), 14, Pal.GOOD if Updater.just_done() else Pal.CREAM); ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; ver.add_theme_color_override("font_shadow_color", Color(0.02, 0.04, 0.12, 0.8)); ver.add_theme_constant_override("shadow_outline_size", 4); _at(ver, 0, z.y - 24, z.x, 22)
	var y := z.y - 36.0; var first_: Button
	if here.size() < cast.size(): y -= 58.0; first_ = Kit.button(words.title["new"], "go" if here.is_empty() else "soft", 18); first_.pressed.connect(_new); _at(first_, 0, y, z.x, 58); y -= 12.0
	here.reverse(); for i: int in here: y -= 132.0; var b := _row(i, y); y -= 12.0; if i == here[-1]: first_ = b
	_who_am_i()
	if first_: _take.call_deferred(first_)


## One character as a row: a small picture, who it is, and the way in. A tap anywhere on it plays.
func _row(i: int, y: float) -> Button:
	var g: Game = cast[i]; var act := func() -> void: _play(i)
	var z := Vector2(stage.size.x, 132); var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", board()); _at(p, 0, y, z.x, z.y); p.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventMouseButton and not e.pressed and e.button_index == MOUSE_BUTTON_LEFT and Rect2(Vector2.ZERO, p.size).has_point(e.position): act.call())
	var h := Kit.row(14); h.mouse_filter = MOUSE_FILTER_IGNORE; var m := Kit.pad(h, 11, 11, 12, 11); m.mouse_filter = MOUSE_FILTER_IGNORE; p.add_child(m); var s := Vector2(104, 110); var stand := Control.new(); stand.custom_minimum_size = s; stand.clip_contents = true; stand.mouse_filter = MOUSE_FILTER_IGNORE; h.add_child(stand); var land := Vale.new(); land.size = s; stand.add_child(land)
	var pic := Person.Portrait.new(s, 2.6, Vector2(s.x / 2 - 2.0, 101.0)); pic.size = s; stand.add_child(pic); pic.show_person(Person.new().setup("", Pal.CLOAKS[g.me.cloak], Pal.FLAMES[g.me.flame], 0, g.members()[0].look).armed(), 0.0, false); stand.add_child(edge_(s, Color("a5854a")))
	var v := Kit.col(1); v.mouse_filter = MOUSE_FILTER_IGNORE; v.size_flags_horizontal = SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(v); var n := Kit.text(g.me.name if g.made else words.title.unnamed, 22, Pal.CREAM, "serif"); n.clip_text = true; n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; v.add_child(n)
	var was := Kit.row(6); was.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(was); if g.made: was.add_child(Kit.Mark.new(words.maker.classes[g.me.role].emblem, GOLD, 18))
	was.add_child(Kit.text(words.maker.classes[g.me.role].name if g.made else words.title.unnamed_help, 15, Pal.CREAM)); var foe := Kit.text(Hud.words.title.next % g.week_info((g.feature("raid") as Raid).target()).tower, 14, Pal.MUTED); foe.clip_text = true; foe.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; v.add_child(foe); var wins := g.road.size(); if wins > 0: v.add_child(Kit.text(Hud.words.title.raid if wins == 1 else Hud.words.title.raids % wins, 14, Pal.MUTED))
	var w := Kit.col(6); w.mouse_filter = MOUSE_FILTER_IGNORE; w.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(w); var b := Kit.button(words.title.play if g.made else words.title.finish, "go", 17); b.custom_minimum_size = Vector2(104, 54); b.pressed.connect(act); w.add_child(b); var d := Kit.button(words.title.delete, "quiet", 14); d.custom_minimum_size = Vector2(104, 46); d.pressed.connect(func() -> void: _sure(i)); w.add_child(d); return b


## A panel that can be clicked anywhere; the button on it does the same.
func _frame(x: float, act: Callable) -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", board(false)); p.mouse_default_cursor_shape = CURSOR_POINTING_HAND; _at(p, x, 186 if not low else 104, card.x, card.y); p.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: act.call())
	for over in [true, false]: (p.mouse_entered if over else p.mouse_exited).connect(func() -> void: p.add_theme_stylebox_override("panel", board(over)))
	return p


## Deep navy in a thin gold edge.
static func board(over := false, a := 0.95) -> StyleBoxFlat:
	var s := Kit.flat(Color(Color("222c50") if over else Color("182040"), a), 10, GOLD if over else Color("a5854a")); s.set_border_width_all(2 if over else 1); s.shadow_color = Color(0.0, 0.01, 0.05, 0.45); s.shadow_size = 16; s.shadow_offset = Vector2(0, 5); return s


## The sky behind the title, a little darker, so that the letters stand out.
class Shade extends Control:
	func _draw() -> void: var c := Color(0.03, 0.06, 0.16, 0.62); draw_rect(Rect2(0, -900, size.x, 900), c); var o := Color(c, 0.0); draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([c, c, o, o]))


## A thin gold line with a diamond in the middle.
class Rule extends Control:
	func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var m := size / 2; var o := Color(GOLD, 0.0)
		for d: float in [-1.0, 1.0]: draw_polyline_colors(PackedVector2Array([m + Vector2(14 * d, 0), m + Vector2(m.x * d, 0)]), PackedColorArray([GOLD, o]), 1.6, true)
		draw_colored_polygon(PackedVector2Array([m + Vector2(-6, 0), m + Vector2(0, -6), m + Vector2(6, 0), m + Vector2(0, 6)]), GOLD)


## The valley behind somebody: sky, mountains, a far castle and grass to stand on. low is how much of it is grass.
class Vale extends Control:
	var low := 0.16; var plain := false
	func _init(low_ := 0.16, plain_ := false) -> void: low = low_; plain = plain_; mouse_filter = MOUSE_FILTER_IGNORE; clip_contents = true
	func _p(a: Array, c: Color) -> void:
		var v := PackedVector2Array(); for i in range(0, a.size(), 2): v.append(Vector2(a[i] * size.x, a[i + 1] * size.y))
		draw_colored_polygon(v, c)
	func _draw() -> void:
		var z := size; var top := Color("5b9bd0"); var sky := Color("cfe6ef"); draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(z.x, 0), z, Vector2(0, z.y)]), PackedColorArray([top, top, sky, sky]))
		if plain: draw_texture_rect(Pal.glow_tex(), Rect2(-z.x * 0.2, z.y * 0.3, z.x * 1.4, z.y * 1.2), false, Color(1, 1, 0.94, 0.5)); return
		var g := 1.0 - low; draw_texture_rect(Pal.glow_tex(), Rect2(z.x * 0.45, z.y * 0.05, z.x * 0.9, z.x * 0.9), false, Color(1.0, 0.95, 0.76, 0.75))
		_p([0, g - 0.16, 0.12, g - 0.34, 0.20, g - 0.26, 0.34, g - 0.46, 0.50, g - 0.22, 0.64, g - 0.36, 0.80, g - 0.20, 0.90, g - 0.28, 1, g - 0.18, 1, 1, 0, 1], Color("93b3cd")); _p([0.34, g - 0.46, 0.28, g - 0.375, 0.32, g - 0.39, 0.35, g - 0.37, 0.40, g - 0.375], Color("eef6fa")); _p([0.12, g - 0.34, 0.085, g - 0.287, 0.12, g - 0.297, 0.155, g - 0.302], Color("eef6fa"))
		var k := Color("7f98b8"); for q: Array in [[0.80, 0.035, 0.20], [0.845, 0.05, 0.27], [0.90, 0.035, 0.21]]: _p([q[0], g - 0.08, q[0], g - q[2], q[0] + q[1], g - q[2], q[0] + q[1], g - 0.08], k); _p([q[0] - 0.008, g - q[2], q[0] + q[1] / 2, g - q[2] - 0.075, q[0] + q[1] + 0.008, g - q[2]], Color("4d74a6"))
		_p([0, g - 0.08, 0.2, g - 0.13, 0.45, g - 0.07, 0.72, g - 0.12, 1, g - 0.09, 1, 1, 0, 1], Color("86b56e")); _p([0, g - 0.02, 0.3, g - 0.05, 0.65, g - 0.015, 1, g - 0.04, 1, 1, 0, 1], Color("6aa256")); _p([0, g + 0.04, 0.5, g + 0.015, 1, g + 0.04, 1, 1, 0, 1], Color("558d49"))


static func edge_(z: Vector2, c := GOLD, w := 1.5) -> Control: var e := Control.new(); e.size = z; e.mouse_filter = MOUSE_FILTER_IGNORE; e.draw.connect(func() -> void: e.draw_rect(Rect2(Vector2.ONE * w / 2, z - Vector2.ONE * w), c, false, w)); return e


func _new_card(x: float) -> Button:
	var act := func() -> void: _new()
	var p := _frame(x, act); var v := Kit.col(12); v.mouse_filter = MOUSE_FILTER_IGNORE; v.alignment = BoxContainer.ALIGNMENT_CENTER; var m := Kit.pad(v, 20, 20 if not low else 12, 20, 20 if not low else 12); m.mouse_filter = MOUSE_FILTER_IGNORE; p.add_child(m); v.add_child(Kit.push()); v.get_child(0).size_flags_vertical = SIZE_EXPAND_FILL
	var plus := Control.new(); plus.custom_minimum_size = Vector2(0, 96); plus.mouse_filter = MOUSE_FILTER_IGNORE; plus.draw.connect(func() -> void: var c := plus.size / 2; plus.draw_circle(c, 40, Color(GOLD, 0.10), true, -1, true); plus.draw_arc(c, 40, 0, TAU, 64, GOLD, 1.8, true); plus.draw_line(c - Vector2(14, 0), c + Vector2(14, 0), Pal.CREAM, 2.8, true); plus.draw_line(c - Vector2(0, 14), c + Vector2(0, 14), Pal.CREAM, 2.8, true)); v.add_child(plus)
	var t := Kit.text(words.title["new"], 24, Pal.CREAM, "serif"); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(t); var fill := Kit.gap(); fill.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(fill)
	var b := Kit.button(words.title.create, "go", 16); b.custom_minimum_size.y = 42; b.pressed.connect(act); v.add_child(b); return b


func _card(i: int, x: float) -> Button:
	var g: Game = cast[i]; var act := func() -> void: _play(i)
	var p := _frame(x, act); var v := Kit.col(2); v.mouse_filter = MOUSE_FILTER_IGNORE; var y := 18 if not low else 12; var z := Vector2(card.x - 36.0, high); var m := Kit.pad(v, 18, y, 18, y); m.mouse_filter = MOUSE_FILTER_IGNORE; p.add_child(m); var fire := Pal.FLAMES[g.me.flame]
	var stand := Control.new(); stand.custom_minimum_size = z; stand.clip_contents = true; stand.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(stand)
	var land := Vale.new(); land.size = z; stand.add_child(land)
	var pic := Person.Portrait.new(z, 4.7 * high / 196.0, Vector2(z.x / 2 - 4.0, high * 182.0 / 196.0)); pic.size = z; stand.add_child(pic); pic.show_person(Person.new().setup("", Pal.CLOAKS[g.me.cloak], fire, 0, g.members()[0].look).armed(), 0.0, false)
	stand.add_child(edge_(z, Color("a5854a")))
	v.add_child(Kit.gap(0, 3))
	v.add_child(Kit.text(g.me.name if g.made else words.title.unnamed, 25 if not low else 21, Pal.CREAM, "serif")); var was := Kit.row(7); was.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(was)
	if g.made: was.add_child(Kit.Mark.new(words.maker.classes[g.me.role].emblem, GOLD, 19))
	was.add_child(Kit.text(words.maker.classes[g.me.role].name if g.made else words.title.unnamed_help, 16, Pal.CREAM))
	var raid: Raid = g.feature("raid"); var wins := g.road.size(); v.add_child(Kit.gap(0, 1)); v.add_child(Kit.text(Hud.words.title.next % g.week_info(raid.target()).tower, 15, Pal.MUTED))
	if wins > 0: var h_ := Kit.row(6); h_.mouse_filter = MOUSE_FILTER_IGNORE; h_.add_child(Kit.Mark.new("star", GOLD, 17)); h_.add_child(Kit.text(Hud.words.title.raid if wins == 1 else Hud.words.title.raids % wins, 15, Pal.MUTED)); v.add_child(h_)
	var fill := Kit.gap(); fill.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(fill); var h := Kit.row(8); h.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(h)
	var b := Kit.button(words.title.play if g.made else words.title.finish, "go", 16); b.custom_minimum_size.y = 42; b.size_flags_horizontal = SIZE_EXPAND_FILL; b.pressed.connect(act); h.add_child(b); var d := Kit.button(words.title.delete, "quiet", 14); d.pressed.connect(func() -> void: _sure(i)); h.add_child(d); return b


func _play(i: int) -> void:
	if page != "title" or busy: return
	slot = i
	if cast[i].made: page = "gone"; chosen.emit("play", {slot = i})
	else: keep = true; who = {}; open("maker")


## The first free place, but rather one with nothing in it at all than one with a file that could not be read.
func _new() -> void:
	if page != "title" or busy or cast.count(null) == 0: return
	if Account.one and Account.one.user != "" and not Account.one.linked: _tell("no_connection"); return        # its place has to be free on every device
	keep = false; who = {}; slot = cast.find(null)
	for i in cast.size(): if cast[i] == null and not FileAccess.file_exists(Game.slot_path(_base(), i)): slot = i; break
	open("maker")


## A place that looks empty, but has a file that cannot be read. Nobody should think that their character was never there.
func _broken() -> bool: return range(cast.size()).any(func(i: int) -> bool: var p := Game.slot_path(_base(), i); return cast[i] == null and (FileAccess.file_exists(p) or FileAccess.file_exists(p + ".bak")))
func _base() -> String: return (get_parent() as Node).get("base")


## Asks before a character is deleted. Nothing else can be pressed meanwhile.
func _sure(i: int) -> void:
	var over := ColorRect.new(); over.color = Color(0.025, 0.045, 0.11, 0.62); var wide := minf(440.0, stage.size.x); var at := (stage.size - Vector2(wide, 160)) / 2; over.position = -stage.position; over.size = size; stage.add_child(over)
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Kit.panel()); var v := Kit.col(10); p.add_child(Kit.pad(v, 26, 22, 26, 22)); p.add_child(Kit.Trim.new()); v.add_child(Kit.text(words.title.sure % (cast[i].me.name if cast[i].made else words.title.this), 22, Pal.CREAM, "serif")); v.add_child(Kit.wrap(w_().lost if Account.owns(cast[i].path) else words.title.lost, 15, Pal.CREAM)); v.add_child(Kit.gap(0, 4)); var h := Kit.row(10); v.add_child(h); h.add_child(Kit.push())
	var no := Kit.button(words.title.no, "soft", 15); no.pressed.connect(func() -> void: p.queue_free(); over.queue_free(); no_ = null); no_ = no; h.add_child(no)
	var yes := Kit.button(words.title.delete, "go", 15); yes.pressed.connect(func() -> void:
		if Account.owns(cast[i].path):
			yes.disabled = true; var r := await Account.one.drop(i, (cast[i].feature("guild") as Guild).link.me); if not r.ok: no.pressed.emit(); _tell(r.why); return
		if cast[i].remove(): page = "gone"; chosen.emit("deleted", {})
		else: OS.alert(words.title.stuck, "Guildmoor"))
	h.add_child(yes); _at(p, at.x, at.y, wide, 0); (func() -> void: p.size = Vector2(wide, 0)).call_deferred(); no.grab_focus.call_deferred()


# ---- a new character

## Six people to choose from, as different as they can be. Shuffle draws six others. What they wear is up to the class.
func shuffle(first_time := false) -> void:
	var r := RandomNumberGenerator.new(); r.randomize(); looks.clear(); var skins := range(Pal.SKINS.size()); var hairs := range(1, 7); var cloaks := range(12); var hats := range(5); hats.append(r.randi_range(1, 4)); var tints := range(8)
	for a: Array in [skins, hairs, cloaks, hats, tints]: a.shuffle()
	for i in 6: looks.append({skin = skins[i], hair = hairs[i], tint = tints[i], hat = hats[i], beard = r.randi_range(1, 2) if hairs[i] in [1, 2] and r.randf() < 0.75 else 0, cloak = cloaks[i], flame = r.randi_range(0, 11)})
	if first_time: who = {name = words.names.given[r.randi() % words.names.given.size()], company = "", role = 0}; picked = 0


## One of the six, as a small picture.
class Little extends Button:
	const Z := Vector2(98, 112)
	var on := false; var pic: Person.Portrait; var rim := Control.new()
	func _init() -> void:
		custom_minimum_size = Z; mouse_default_cursor_shape = CURSOR_POINTING_HAND; clip_contents = true
		for n in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(n, StyleBoxEmpty.new())
		var land := Vale.new(0.16, true); land.size = Z; add_child(land); pic = Person.Portrait.new(Z, 3.9, Vector2(48, 144)); pic.size = Z; add_child(pic); rim.size = Z; rim.mouse_filter = MOUSE_FILTER_IGNORE; add_child(rim)
		rim.draw.connect(func() -> void: var w := 3.0 if on else 2.0 if is_hovered() or has_focus() else 1.0; rim.draw_rect(Rect2(Vector2.ONE * w / 2, Z - Vector2.ONE * w), Pal.EMBER if on else Pal.CREAM if w > 1.0 else Color("6f7fa8"), false, w); if on and has_focus(): rim.draw_rect(Rect2(Vector2.ONE * 4, Z - Vector2.ONE * 8), Pal.CREAM, false, 1.0))
		for sig: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]: sig.connect(rim.queue_redraw)
	func put(yes: bool) -> void: on = yes; pic.modulate = Color.WHITE if yes else Color(0.90, 0.92, 0.96); rim.queue_redraw()


## One class: its sign, its name, and the two things it is good for.
class Role extends Button:
	const Z := Vector2(203, 164); var z := Z
	var on := false; var label: Label; var mark_: Kit.Mark
	func _init(c: Dictionary, size_ := Z) -> void:
		z = size_; custom_minimum_size = z; mouse_default_cursor_shape = CURSOR_POINTING_HAND
		for n in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(n, StyleBoxEmpty.new())
		mark_ = Kit.Mark.new(c.emblem, Pal.MUTED, 30); mark_.position = Vector2(z.x / 2 - 15, 14); add_child(mark_); label = Kit.text(c.name, 23, Pal.CREAM, "serif"); label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; label.position = Vector2(0, 48); label.size = Vector2(z.x, 32); add_child(label)
		var l := Kit.wrap("%s\n%s" % [c.raid, c.daily], 14, Pal.CREAM); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_constant_override("line_spacing", 5); l.position = Vector2(6, 88); l.size = Vector2(z.x - 12, 60); add_child(l)
		if z.y < 150.0: mark_.position = Vector2(10, 6); mark_.scale = Vector2(0.8, 0.8); label.position = Vector2(12, 2); l.position.y = 36        # on a short phone the sign stands beside the name
		for sig: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]: sig.connect(queue_redraw)
	## Three beside each other on a phone held upright: the sign and the name small, the words in as many lines as they need.
	func narrow() -> void: mark_.position = Vector2(z.x / 2 - 12, 6); mark_.scale = Vector2(0.8, 0.8); label.position.y = 28; label.add_theme_font_size_override("font_size", 19); var l: Label = get_child(2); l.position = Vector2(4, 58); l.size = Vector2(z.x - 8, z.y - 60); l.add_theme_constant_override("line_spacing", 0)
	func put(yes: bool) -> void: on = yes; label.add_theme_color_override("font_color", Pal.EMBER if yes else Pal.CREAM); mark_.c = Pal.EMBER if yes else Pal.MUTED; mark_.queue_redraw(); queue_redraw()
	func _draw() -> void:
		var near := is_hovered() or has_focus(); var s := Kit.flat(Color("2c3a68") if on else Color("263258") if near else Color("1f2849"), 8, Pal.EMBER if on else Pal.CREAM if near else Color("55659a")); if on: s.set_border_width_all(2)
		draw_style_box(s, Rect2(Vector2.ZERO, size))


func _maker() -> void:
	if who.is_empty(): shuffle(true)
	if Phone.tall_: _maker_tall(); return
	if low: _maker_low(); return
	var m: Dictionary = words.maker; var mine: Dictionary = Hud.words.maker; var top := Shade.new(); top.mouse_filter = MOUSE_FILTER_IGNORE; _at(top, -700, -20, 2680, 150)
	var t := Kit.text(m.title, 40, Color("fff3d6"), "serif"); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _at(t, 340, 30, 600, 52)
	var p := Panel.new(); p.add_theme_stylebox_override("panel", board()); p.mouse_filter = MOUSE_FILTER_IGNORE; _at(p, 130, 104, 1020, 528)
	# on the left, whoever is chosen, and the name
	var z := Vector2(300, 372); var stand := Control.new(); stand.clip_contents = true; stand.mouse_filter = MOUSE_FILTER_IGNORE; _at(stand, 156, 130, z.x, z.y); var land := Vale.new(0.18); land.size = z; stand.add_child(land); var sh := Pal.shadow(Vector2(146, 346), 170, 34, 0.5); sh.show_behind_parent = false; stand.add_child(sh); view_ = Person.Portrait.new(z, 7.6, Vector2(142, 344)); view_.size = z; stand.add_child(view_); stand.add_child(edge_(z, Color("a5854a")))
	_at(Kit.text(m.name, 15, Pal.MUTED, "bold"), 156, 516); var e := LineEdit.new(); name_edit = e; e.text = who.name; e.max_length = 16; e.add_theme_font_override("font", Kit.serif()); e.add_theme_font_size_override("font_size", 23); e.add_theme_color_override("font_color", Pal.CREAM); e.add_theme_color_override("caret_color", Pal.EMBER)
	e.add_theme_stylebox_override("normal", Kit.flat(Color("0f1530"), 6, Color("6f7fa8"), 14, 4)); e.add_theme_stylebox_override("focus", Kit.flat(Color(0, 0, 0, 0), 6, Pal.EMBER, 14, 4)); e.text_changed.connect(func(s: String) -> void: who.name = s; _ready_()); e.text_submitted.connect(func(_s: String) -> void: if not go.disabled: _set_out()); _at(e, 156, 546, 300, 54)
	# on the right, the six and the three classes
	_at(Kit.text(m.get("look", "Look"), 18, Pal.CREAM, "bold"), 486, 136); var again := Kit.button(mine.shuffle, "soft", 14); again.pressed.connect(func() -> void: shuffle(); _dress(true)); _at(again, 984, 128, 140, 36)
	people.clear(); for i in 6: var b := Little.new(); b.pressed.connect(func() -> void: picked = i; _dress()); _at(b, 486 + i * 108, 174, Little.Z.x, Little.Z.y); people.append(b)
	_at(Kit.text(m.get("role", "Class"), 18, Pal.CREAM, "bold"), 486, 302)
	littles.clear(); for i in 3: var b := Role.new(m.classes[i]); b.pressed.connect(func() -> void: who.role = i; _dress(true)); _at(b, 486 + i * 217.5, 338, Role.Z.x, Role.Z.y); littles.append(b)
	var back := Kit.button(m.back, "soft", 16); back_ = back; again_ = again; back.pressed.connect(func() -> void: open("title")); _at(back, 486, 546, 140, 54); go = Kit.button(m.go, "go", 20); go.pressed.connect(_set_out); _at(go, 824, 546, 300, 54); _dress(true)


## The same on a phone: the person and the name on the left, everything there is to choose on the right.
func _maker_low() -> void:
	var m: Dictionary = words.maker; var s := stage.size; var p := Panel.new(); p.add_theme_stylebox_override("panel", board()); p.mouse_filter = MOUSE_FILTER_IGNORE; _at(p, 0, 8, s.x, s.y - 16.0); var x := 262.0; var w := s.x - x - 16.0; var foot := s.y - 70.0
	var z := Vector2(230, foot - 122.0); var stand := Control.new(); stand.clip_contents = true; stand.mouse_filter = MOUSE_FILTER_IGNORE; _at(stand, 16, 24, z.x, z.y); var land := Vale.new(0.18); land.size = z; stand.add_child(land); var k := z.y / 372.0; view_ = Person.Portrait.new(z, 7.6 * k, Vector2(110, 344.0 * k)); view_.size = z; stand.add_child(view_); stand.add_child(edge_(z, Color("a5854a")))
	_at(Kit.text(m.name, 15, Pal.MUTED, "bold"), 16, foot - 90.0); var e := GuildBits.field(16, "", 20, 48.0); name_edit = e; e.text = who.name; e.text_changed.connect(func(t: String) -> void: who.name = t; _ready_()); e.text_submitted.connect(func(_s: String) -> void: if not go.disabled: _set_out()); _at(e, 16, foot - 66.0, 230, 48)
	_at(Kit.text(m.get("look", "Look"), 17, Pal.CREAM, "bold"), x, 28); var again := Kit.button(Hud.words.maker.shuffle, "soft", 14); again.pressed.connect(func() -> void: shuffle(); _dress(true)); _at(again, s.x - 156.0, 18, 140, 42)
	var f := minf(1.0, (w - 40.0) / 6.0 / Little.Z.x); people.clear(); for i in 6: var b := Little.new(); b.pressed.connect(func() -> void: picked = i; _dress()); _at(b, x + i * (w + 8.0) / 6.0, 68, Little.Z.x, Little.Z.y); b.scale = Vector2(f, f); people.append(b)
	var y := 68.0 + Little.Z.y * f + 10.0; _at(Kit.text(m.get("role", "Class"), 17, Pal.CREAM, "bold"), x, y); y += 28.0
	littles.clear(); for i in 3: var b := Role.new(m.classes[i], Vector2(floorf((w - 20.0) / 3.0), minf(164.0, foot - 12.0 - y))); b.pressed.connect(func() -> void: who.role = i; _dress(true)); _at(b, x + i * (w + 10.0) / 3.0, y, b.z.x, b.z.y); littles.append(b)
	var back := Kit.button(m.back, "soft", 16); back_ = back; again_ = again; back.pressed.connect(func() -> void: open("title")); _at(back, 16, foot, 140, 48); go = Kit.button(m.go, "go", 20); go.pressed.connect(_set_out); _at(go, s.x - 316.0, foot, 300, 48); _dress(true)


## And held upright: the person on top, then the name, the look and the class, and the way on at the foot. The person gets whatever height is left.
func _maker_tall() -> void:
	var m: Dictionary = words.maker; var s := stage.size; var x := 14.0; var w := s.x - x * 2.0; var top := Shade.new(); top.mouse_filter = MOUSE_FILTER_IGNORE; _at(top, -700, -20, 2680, 120)
	var t := Kit.text(m.title, 28, Color("fff3d6"), "serif"); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _at(t, 0, 0, s.x, 40); var p := Panel.new(); p.add_theme_stylebox_override("panel", board()); p.mouse_filter = MOUSE_FILTER_IGNORE; _at(p, 0, 46, s.x, s.y - 46.0)
	var f := (w - 30.0) / 6.0 / Little.Z.x; var foot := s.y - 70.0; var role := 158.0; var y := foot - 14.0 - role; var at_role := y; y -= 28.0; _at(Kit.text(m.get("role", "Class"), 17, Pal.CREAM, "bold"), x, y); y -= Little.Z.y * f + 12.0; var at_look := y; y -= 48.0; var at_shuffle := y; y -= 60.0; var at_name := y
	var z := Vector2(w, maxf(110.0, at_name - 72.0)); var stand := Control.new(); stand.clip_contents = true; stand.mouse_filter = MOUSE_FILTER_IGNORE; _at(stand, x, 60, z.x, z.y); var land := Vale.new(0.18); land.size = z; stand.add_child(land); var k := minf(1.0, z.y / 372.0); view_ = Person.Portrait.new(z, 7.6 * k, Vector2(z.x / 2 - 6.0, z.y - 28.0 * k)); view_.size = z; stand.add_child(view_); stand.add_child(edge_(z, Color("a5854a")))
	var e := GuildBits.field(16, "", 20, 50.0); name_edit = e; e.text = who.name; e.text_changed.connect(func(n: String) -> void: who.name = n; _ready_()); e.text_submitted.connect(func(_s: String) -> void: e.release_focus()); var l := Kit.text(m.name, 15, Pal.MUTED, "bold"); _at(l, x, at_name + 14.0); var lw := l.get_minimum_size().x + 12.0; _at(e, x + lw, at_name, w - lw, 50)
	_at(Kit.text(m.get("look", "Look"), 17, Pal.CREAM, "bold"), x, at_shuffle + 11.0); var again := Kit.button(Hud.words.maker.shuffle, "soft", 14); again.pressed.connect(func() -> void: Phone.buzz("turn"); shuffle(); _dress(true)); _at(again, s.x - x - 140.0, at_shuffle, 140, 44)
	people.clear(); for i in 6: var b := Little.new(); b.pressed.connect(func() -> void: Phone.buzz("turn"); picked = i; _dress()); _at(b, x + i * (w + 6.0) / 6.0, at_look, Little.Z.x, Little.Z.y); b.scale = Vector2(f, f); people.append(b)
	littles.clear(); for i in 3: var b := Role.new(m.classes[i], Vector2(floorf((w - 16.0) / 3.0), role)); b.pressed.connect(func() -> void: Phone.buzz("turn"); who.role = i; _dress(true)); _at(b, x + i * (w + 8.0) / 3.0, at_role, b.z.x, b.z.y); b.narrow(); littles.append(b)
	var back := Kit.button(m.back, "soft", 16); back_ = back; again_ = again; back.pressed.connect(func() -> void: open("title")); _at(back, x, foot, 116, 56); go = Kit.button(m.go, "go", 19); go.pressed.connect(_set_out); _at(go, x + 126.0, foot, w - 126.0, 56); _dress(true)


## Show who is chosen. again also draws the six again, in the clothes of the class.
func _dress(again := false) -> void:
	for k: String in looks[picked]: who[k] = looks[picked][k]
	for i in people.size():
		people[i].put(i == picked); if again: people[i].pic.show_person(_person(looks[i].merged({role = who.role})), 0.0, false)
	for i in littles.size(): littles[i].put(i == who.role)
	view_.show_person(_person(who).armed(), 0.0, false); _ready_()


func _person(q: Dictionary) -> Person: return Person.new().setup("", Pal.CLOAKS[q.cloak], Pal.FLAMES[q.flame], 0, q)
func _ready_() -> void: go.disabled = GuildState.clean(who.name) == ""        # signs that cannot be seen are no name


func _set_out() -> void:
	if page != "maker" or busy or go.disabled: return
	who.name = GuildState.clean(who.name)
	who.slot = slot
	if keep: page = "gone"; chosen.emit("keep", who)
	else: open("opening")


# ---- why you came

func _opening() -> void:
	line_n = -1; told = Kit.wrap("", 27, Color("fff3d6"), "serif"); told.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; told.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.06, 0.8)); told.add_theme_constant_override("shadow_outline_size", 8); told.modulate.a = 0; var s := stage.size; _at(told, 120 if not low else 30, 250 if not low else s.y / 2 - 80.0, s.x - (240 if not low else 60), 120)
	var next := Kit.text(words.ui.next, 14, Pal.MUTED); next.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _at(next, s.x / 2 - 200, 640 if not low else s.y - 34, 400, 22); var skip := Kit.button(words.ui.skip, "quiet", 14); skip.pressed.connect(_leave); _at(skip, 1130 if not low else s.x - 110.0, 632 if not low else s.y - 52.0, 0.0 if not low else 100.0, 44.0); _say_next()


func _say_next() -> void:
	if busy: if telling and telling.is_valid(): telling.kill(); told.modulate.a = 1.0; busy = false        # a click while a line fades in goes on at once
	line_n += 1
	if line_n >= words.opening.size(): _leave(); return
	if line_n == 1: darkness.emit()
	busy = true; var t := create_tween(); telling = t; if told.modulate.a > 0.0: t.tween_property(told, "modulate:a", 0.0, 0.25)
	t.tween_callback(func() -> void: told.text = str(words.opening[line_n]).replace("{name}", who.name)); t.tween_property(told, "modulate:a", 1.0, 0.6); t.tween_callback(func() -> void: busy = false)


func _leave() -> void:
	if page == "gone": return
	page = "gone"; chosen.emit("new", who)


func _gui_input(e: InputEvent) -> void:
	if page == "opening" and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _say_next(); accept_event()


## Enter goes on, whatever was clicked last: only Back and Shuffle keep it for themselves. Space picks a look or a class.
func _input(e: InputEvent) -> void:
	if page != "maker" or not (e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER, KEY_KP_ENTER]) or get_viewport().gui_get_focus_owner() in [back_, again_]: return
	_set_out(); get_viewport().set_input_as_handled()
func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo(): return
	if page == "opening":
		if e.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]: _say_next(); get_viewport().set_input_as_handled()
		elif e.keycode == KEY_ESCAPE: _leave(); get_viewport().set_input_as_handled()
	elif page == "title" and e.keycode == KEY_ESCAPE and is_instance_valid(no_): no_.pressed.emit(); get_viewport().set_input_as_handled()
	elif page in ["account", "form", "bring"] and e.keycode == KEY_ESCAPE: _back_from(); get_viewport().set_input_as_handled()
	elif page == "maker" and e.keycode == KEY_ESCAPE: open("title"); get_viewport().set_input_as_handled()


# ---- your account: the same characters on every device

static var first := "title"          # the page this opens with
var seen_ := false                   # the password is shown
var form := "login"                  # or signup, recover, pass, unmake
var typed := {}                      # what stands in the fields, also after the window has changed its size
var wrong := ""; var waits := false; var code_ := ""; var err: Label; var main_: Button; var over_: Control


## The keyboard goes to c, unless the page has been built again meanwhile.
static func _take(c: Control) -> void: if is_instance_valid(c) and c.is_inside_tree(): c.grab_focus()
static func w_() -> Dictionary: return Hud.words.account
## Other characters on this device, or another state of the connection.
func again(all: Array) -> void:
	for g: Game in cast: if g: g.let_go()
	cast = all; if page == "title" and not busy and not is_instance_valid(no_) and not is_instance_valid(over_): _build()


## On the title, in the corner: log in, or who is.
func _who_am_i() -> void:
	var a := Account.one; if a == null: return
	var b := Kit.button(w_().login if a.user == "" else a.shown, "soft", 15); b.pressed.connect(func() -> void: open("account")); var z := Vector2(150, Phone.tall(38.0)); if Phone.tall_: z.x = minf(200.0, maxf(110.0, b.get_minimum_size().x)); b.clip_text = true
	_at(b, stage.size.x - z.x - (24.0 if not low else 0.0), 24 if not low else 8, z.x, z.y)
	if a.user == "": return
	var t := Kit.text(w_().fetching if a.fetching else w_().linked if a.linked else w_().unlinked, 13 if not Phone.tall_ else 14, Pal.CREAM); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; if Phone.tall_: _at(t, 0, 20, stage.size.x - z.x - 12.0, 20); return
	_at(t, stage.size.x - 224.0 - (24.0 if not low else 0.0), (24 if not low else 8) + z.y + 4.0, 224, 20)


## Gets the newest state of a character before you play it. False if you cannot play it now.
func fetch_one(i: int) -> bool:
	var a := Account.one; over_ = ask_over(w_().loading, "", []); add_child(over_); if cast[i]: cast[i].let_go(); cast[i] = null
	var r := await a.open(i); if not is_inside_tree(): return false
	over_.free()
	if r.how == "choose":
		var g := Game.new(game.content); g.path = a.path(i); g.load_save(); var here := short(g); g.let_go(); var said := []
		over_ = ask_over(w_().two, w_().two_line, [[w_().keep_here % here, func() -> void: said.append(true)], [w_().keep_there % short_of(r.r, game.content), func() -> void: said.append(false)]]); add_child(over_)
		while said.is_empty() and is_inside_tree(): await get_tree().process_frame
		if said.is_empty(): return false
		over_.queue_free(); if a.choose(i, r.r, said[0]): return true
		page = "title"; again(Game.characters(_base(), game.content)); _tell("disk"); return false
	if r.how in ["ok", "newer"] or r.how == "offline" and not a.local(i).is_empty(): return true
	page = "title"; again(Game.characters(_base(), game.content)); _tell("no_connection" if r.how == "offline" else r.how); return false


## How far a character is, in a few words.
static func short(g: Game) -> String:
	var ago := maxf(0.0, g.now() - g.last_touch); var w := w_(); var n := int(ago / 60.0); var s: String = w.just_now if n < 2 else w.minutes % n if n < 120 else w.hours % (n / 60) if n < 2880 else w.days % (n / 1440)
	return w.short % [g.upgrades(), s]
static func short_of(r: Dictionary, content: Dictionary) -> String:
	var p := "user://look_%d.json" % Time.get_ticks_usec(); if not Account._put_file(p, str(r.get("data", ""))): return ""
	var g := Game.new(content); g.path = p; g.load_save(); var s := short(g); g.let_go(); DirAccess.remove_absolute(p); return s


## A question over everything else. ways: what stands on each button, and what it does.
static func ask_over(title: String, line: String, ways: Array) -> Control:
	var o := ColorRect.new(); o.color = Color(0.025, 0.045, 0.11, 0.72); o.set_anchors_preset(PRESET_FULL_RECT); o.z_index = 50; o.mouse_filter = MOUSE_FILTER_STOP; var c := CenterContainer.new(); c.set_anchors_preset(PRESET_FULL_RECT); o.add_child(c)
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Kit.panel()); p.custom_minimum_size.x = 460 if not Phone.tall_ else _glass() - 24.0; c.add_child(p); var v := Kit.col(12); p.add_child(Kit.pad(v, 26, 22, 26, 22)); p.add_child(Kit.Trim.new())
	var t := Kit.wrap(title, 23, Pal.CREAM, "serif"); v.add_child(t); if line != "": v.add_child(Kit.wrap(line, 15, Pal.MUTED))
	for i in ways.size(): var b := Kit.button(ways[i][0], "go" if i == 0 and ways.size() == 1 else "soft", 15); b.custom_minimum_size.y = Phone.tall(42.0); b.pressed.connect(ways[i][1]); v.add_child(b); if i == 0: _take.call_deferred(b)
	return o
static func _glass() -> float: var w := (Engine.get_main_loop() as SceneTree).root; return minf(584.0, w.size.x / w.content_scale_factor)
func _tell(why: String) -> void:
	if is_instance_valid(over_): over_.queue_free()
	over_ = ask_over(w_().why.get(why, w_().why.unknown), "", [[w_().ok, func() -> void: over_.queue_free(); over_ = null]]); add_child(over_)


## A sheet in the middle, with a title. Everything goes below each other.
func _sheet(title: String, wide_ := 460.0) -> VBoxContainer:
	var c := CenterContainer.new(); c.mouse_filter = MOUSE_FILTER_IGNORE; _at(c, 0, 0, stage.size.x, stage.size.y); var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", board()); p.custom_minimum_size.x = wide_ if not Phone.tall_ else stage.size.x; c.add_child(p)
	var v := Kit.col(8 if low else 10); var y := 24 if not low or Phone.tall_ else 14; var side := 28 if not Phone.tall_ else 20; p.add_child(Kit.pad(v, side, y, side, y)); v.add_child(Kit.text(title, 28 if low else 32, Color("fff3d6"), "serif")); return v
func _line(v: Control, k: String, name_: String, most: int, secret := false) -> LineEdit:
	v.add_child(Kit.text(name_, 14, Pal.MUTED, "bold")); var f := GuildBits.field(most, "", 18, 42.0); f.secret = secret and not seen_; f.text = typed.get(k, ""); f.caret_column = f.text.length(); f.size_flags_horizontal = SIZE_EXPAND_FILL; f.text_changed.connect(func(s: String) -> void: typed[k] = s; _can_go()); f.text_submitted.connect(func(_s: String) -> void:
		if form == "unmake": f.release_focus()        # nobody deletes everything with Enter
		elif not main_.disabled: _send())
	if secret:        # what you type can be looked at
		var h := Kit.row(8); v.add_child(h); h.add_child(f); var b := Kit.button(w_().hide if seen_ else w_().show, "quiet", 14); b.focus_mode = FOCUS_NONE; b.custom_minimum_size = Vector2(64, Phone.tall(42.0)); h.add_child(b)
		b.pressed.connect(func() -> void: seen_ = not seen_; f.secret = not seen_; b.text = w_().hide if seen_ else w_().show)
	else: v.add_child(f)
	if v.get_meta("first", true) and (f.text == "" or secret): v.set_meta("first", false); if not Phone.on: _take.call_deferred(f)        # the first one that is still empty
	return f
func _can_go() -> void: main_.disabled = waits or not {"login": ["name", "pass"], "signup": ["name", "pass"], "recover": ["name", "code", "pass"], "pass": ["old", "pass"], "unmake": ["pass"]}[form].all(func(k: String) -> bool: return str(typed.get(k, "")).strip_edges() != "")
func _go_form(f: String) -> void:
	form = f; wrong = ""; for k in ["pass", "old", "code"]: typed.erase(k)
	page = "form"; _build()
func _back_from() -> void:
	if waits: return
	wrong = ""; var name_: String = typed.get("name", ""); typed = {name = name_}
	if page == "form" and form in ["pass", "unmake"]: page = "account"; _build()
	elif page == "form" and form != "login": _go_form("login")
	else: open("title")


func _enter() -> void:
	page = "form"; var w := w_(); var v := _sheet(w.forms[form])
	if form in ["login", "signup"] and (not low or Phone.tall_): v.add_child(Kit.wrap(w.lines[form], 15, Pal.MUTED))
	if form == "unmake": v.add_child(Kit.wrap(w.lines.unmake, 15, Pal.EMBER))
	if form in ["login", "signup", "recover"]: _line(v, "name", w.name, Login.NAME_MOST)
	if form == "recover": _line(v, "code", w.code, 24)
	if form == "pass": _line(v, "old", w.old, 200, true)
	_line(v, "pass", w.new_pass if form in ["recover", "pass"] else w["pass"], 200, true)
	err = Kit.wrap(w.why.get(wrong, w.why.unknown) if wrong != "" else w.short_pass if form in ["signup", "recover", "pass"] else "", 14, Pal.EMBER if wrong != "" else Pal.MUTED); err.visible = err.text != ""; v.add_child(err)
	var h := Kit.row(10); v.add_child(h); var back := Kit.button(w.back, "soft", 15); back.custom_minimum_size = Vector2(110, Phone.tall(44.0)); back.pressed.connect(_back_from); back.disabled = waits; h.add_child(back)
	main_ = Kit.button(w.waits if waits else w.goes[form], "go", 17); main_.custom_minimum_size.y = Phone.tall(44.0); main_.size_flags_horizontal = SIZE_EXPAND_FILL; main_.pressed.connect(_really if form == "unmake" else _send); h.add_child(main_); _can_go()
	if form == "signup":
		h = Kit.row(4); var say := Kit.text(w.accept, 14, Pal.MUTED); say.size_flags_vertical = SIZE_SHRINK_CENTER; if Phone.tall_: v.add_child(say); v.add_child(h)
		else: v.add_child(h); h.add_child(say)
		for q: Array in [[w.rules, "rules.html"], [w.privacy, "privacy.html"]]: var b := Kit.button(q[0], "quiet", 14); b.custom_minimum_size.y = Phone.tall(38.0); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.pressed.connect(func() -> void: OS.shell_open(Panels.SITE + q[1])); h.add_child(b)
	if form != "login": return
	h = Kit.row(10); v.add_child(h)
	for q: String in ["signup", "recover"]: var b := Kit.button(w.links[q], "quiet", 15); b.custom_minimum_size.y = Phone.tall(38.0); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.pressed.connect(_go_form.bind(q)); h.add_child(b)


## Once more before an account is deleted.
func _really() -> void:
	over_ = ask_over(w_().sure, w_().lines.unmake, [[w_().keep, func() -> void: over_.queue_free(); over_ = null], [w_().unmake, func() -> void: over_.queue_free(); over_ = null; _send()]]); add_child(over_)
## Checks what can be checked here, and then asks the server.
func _send() -> void:
	if waits or page != "form": return
	var a := Account.one; var n: String = str(typed.get("name", "")).strip_edges() if form in ["login", "signup", "recover"] else a.user; var p: String = typed.get("pass", ""); wrong = ""
	if form == "signup": wrong = Login.name_wrong(n)
	if wrong == "" and form in ["signup", "recover", "pass"]: wrong = Login.pass_wrong(n, p)
	if wrong != "": _build(); return
	waits = true; _build(); var r: Dictionary
	match form:
		"pass": r = await a.new_pass(typed.get("old", ""), p)
		"unmake": r = await a.unmake(p)
		_: r = await a.enter(form, n, p, typed.get("code", ""))
	if r.ok and form in ["login", "signup", "recover"]: await a.fetch()
	waits = false; if not is_inside_tree(): return
	if not r.ok: wrong = {"pass": "wrong_old", "unmake": "wrong_pass"}.get(form, "wrong") if r.why == "wrong" else r.why; typed.erase("pass"); _build(); return
	typed.clear(); seen_ = false
	if form == "unmake": open("title"); return
	if form == "pass": page = "account"; _build(); _tell("pass_changed"); return
	code_ = str(r.get("spare", "")); if code_ != "": page = "spare"; _build()
	else: _on_from_here()
func _on_from_here() -> void:
	if mine().is_empty() or Account.one.chars.count(null) == 0: open("title")
	else: page = "bring"; _build()


## The only way back in without the password. It is shown once.
func _spare() -> void:
	var w := w_(); var v := _sheet(w.spare, 520.0); v.add_child(Kit.wrap(w.spare_line, 15, Pal.CREAM)); var t := Kit.text(code_, 26, Pal.EMBER, "bold"); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(Kit.gap(0, 4)); v.add_child(t); v.add_child(Kit.gap(0, 4)); var h := Kit.row(10); v.add_child(h)
	var c := Kit.button(w.copy, "soft", 15); c.custom_minimum_size = Vector2(130, Phone.tall(44.0)); c.pressed.connect(func() -> void: DisplayServer.clipboard_set(code_); c.text = w.copied); h.add_child(c)
	var b := Kit.button(w.noted, "go", 16); b.custom_minimum_size.y = Phone.tall(44.0); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.pressed.connect(func() -> void: code_ = ""; _on_from_here()); h.add_child(b)


## The characters that are on this device and in no account.
func mine() -> Array:
	var out := []
	for g: Game in Game.characters(Account.one.plain, game.content):
		if g == null: continue
		if g.made: out.append({path = g.path, name = g.me.name, short = short(g)})
		g.let_go()
	return out
func _bring() -> void:
	var w := w_(); var all := mine(); var room := Account.one.chars.count(null); var v := _sheet(w.bring); v.add_child(Kit.wrap(w.bring_line, 15, Pal.MUTED)); v.add_child(Kit.gap(0, 2))
	for x: Dictionary in all: var h_ := Kit.row(10); v.add_child(h_); h_.add_child(Kit.text(x.name, 19, Pal.CREAM, "serif")); h_.add_child(Kit.push()); h_.add_child(Kit.text(x.short, 14, Pal.MUTED))
	if all.size() > room: v.add_child(Kit.wrap(w.bring_room % room, 14, Pal.EMBER))
	if wrong != "": v.add_child(Kit.wrap(w.why.get(wrong, w.why.unknown), 14, Pal.EMBER))
	var h := Kit.row(10); v.add_child(h); var no := Kit.button(w.not_now, "soft", 15); no.custom_minimum_size = Vector2(130, Phone.tall(44.0)); no.disabled = waits; no.pressed.connect(func() -> void: wrong = ""; open("title")); h.add_child(no)
	var yes := Kit.button(w.waits if waits else w.bring_go, "go", 16); yes.custom_minimum_size.y = Phone.tall(44.0); yes.size_flags_horizontal = SIZE_EXPAND_FILL; yes.disabled = waits; yes.pressed.connect(func() -> void:
		waits = true; wrong = ""; _build()
		for x: Dictionary in all.slice(0, room): var r := await Account.one.add(Account.one.chars.find(null), x.path); if not r.ok: wrong = r.why
		waits = false; if not is_inside_tree(): return
		cast = Game.characters(_base(), game.content); if wrong == "": open("title")
		else: _build())
	h.add_child(yes)


func _account() -> void:
	var a := Account.one; var w := w_(); var v := _sheet(a.shown); v.add_child(Kit.wrap(w.yours, 15, Pal.MUTED)); if not a.linked: v.add_child(Kit.text(w.why.no_connection, 14, Pal.EMBER))
	var g := GridContainer.new(); g.columns = 2 if not Phone.tall_ else 1; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10); v.add_child(g); var ways := [[w.out_here, func() -> void: await a.logout(); open("title")], [w.out_others, _out_others], [w.forms["pass"], _go_form.bind("pass")], [w.forms.unmake, _go_form.bind("unmake")]]
	if not mine().is_empty() and a.chars.count(null) > 0: ways.append([w.bring_short, func() -> void: page = "bring"; _build()])
	for i in ways.size(): var b := Kit.button(ways[i][0], "soft", 15); b.custom_minimum_size.y = Phone.tall(42.0); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.disabled = i > 0 and not a.linked; b.pressed.connect(ways[i][1]); g.add_child(b)
	var back := Kit.button(w.back, "go", 16); back.custom_minimum_size.y = Phone.tall(44.0); back.pressed.connect(_back_from); v.add_child(back)
func _out_others() -> void: var r := await Account.one.ask("others"); _tell("others_out" if r.ok else r.why)
