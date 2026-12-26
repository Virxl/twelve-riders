class_name PrestigePage extends VBoxContainer
## Prestige: your badge now, the next one, what it gives, what starts again and what stays. One button, and it asks once more.
## Moment is the short scene when it happens. All words are in hud.json ("prestige") and perks.json ("ranks").

var game: Game
var panels: Panels
var words: Dictionary = Hud.words.prestige
var foot := Kit.col(10)
var asks := false                # "Prestige" was pressed once
var shown := ""
var missing: Label               # what is still to earn, kept up to date in place: built anew every time, the window would jump
var have: Label
var way: Control


static func rank_(g: Game, n: int) -> Dictionary: return {} if n < 1 else (g.feature("perks") as Perks).data.ranks[mini(n, 8) - 1]
static func rank_name(g: Game, n: int) -> String: return Hud.words.prestige.none if n < 1 else rank_(g, n).name
static func times(x: float) -> String: return Hud.words.prestige.times % Kit.num(x)
static func more(g: Game) -> String: return Hud.words.prestige.more % Kit.cost(maxf(0.0, g.prestige_need() - g.rules.life))


func setup(g: Game, to: Panels) -> void:
	game = g; panels = to; if not Phone.tall_: to.custom_minimum_size.x = 760
	to._head(words.title); var head := to.body.get_child(-1); to.body.move_child(head, 0); add_theme_constant_override("separation", 16); var big := 158.0; if Phone.tall_: add_theme_constant_override("separation", 12); to.body.add_theme_constant_override("separation", 8)
	elif Phone.on: big = 118.0; add_theme_constant_override("separation", 10); to.body.add_theme_constant_override("separation", 8)
	if game.prestige_need() < 0.0 and not game.can_prestige(): _top(); return
	var give := game.prestige_gain(); var next: Dictionary = rank_(g, give.rank)
	if Phone.tall_: _stage_tall(g, give, next); return
	# from the badge you have to the one you get
	var stage := Stage.new(give.rank, game.can_prestige()); add_child(stage); var h := Kit.row(0); h.set_anchors_preset(Control.PRESET_FULL_RECT); stage.add_child(h)
	h.add_child(Kit.gap(26)); h.add_child(_badge(g.rules.rank, 76.0, words.now if g.rules.rank > 0 else "", rank_name(g, g.rules.rank))); h.add_child(Kit.gap(16)); h.add_child(Way.new()); h.add_child(Kit.gap(14)); h.add_child(Badge.new(give.rank, big)); h.add_child(Kit.gap(24))
	var v := Kit.col(2); v.size_flags_vertical = SIZE_SHRINK_CENTER; v.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(v); h.add_child(Kit.gap(20)); v.add_child(Kit.text(words.rank % next.name, 34 if not Phone.on else 26, Pal.CREAM, "serif"))
	v.add_child(Kit.text(times(give.times), 19, Pal.EMBER, "bold")); v.add_child(Kit.text(words.points % int(give.points), 16, Pal.CREAM, "bold")); v.add_child(Kit.gap(0, 7 if not Phone.on else 3)); v.add_child(Kit.text(words.new % next.title, 16, Pal.GOLD_L, "bold")); v.add_child(Kit.wrap(next.says, 15, Pal.MUTED))
	if int(give.rank) > g.rules.rank + 1: v.add_child(Kit.wrap(words.also % ", ".join(range(g.rules.rank + 1, int(give.rank)).map(func(n: int) -> String: return rank_(g, n).title)), 14, Pal.MUTED))
	# what starts again, and what stays
	var two := Kit.row(14); add_child(two)
	for q: Array in [[words.again, words.again_list, false], [words.stays, words.stays_list, true]]: two.add_child(_list(q[0], q[1], q[2]))
	foot.add_theme_constant_override("separation", 10 if not Phone.on else 4); add_child(foot); refresh(); to.live.append(refresh)


## Upright phone sheet: badges sit centred above the text so nothing clips at 412 wide.
func _stage_tall(g: Game, give: Dictionary, next: Dictionary) -> void:
	var stage := Stage.new(give.rank, game.can_prestige()); stage.custom_minimum_size.y = 0; add_child(stage)
	var sv := Kit.col(6); sv.size_flags_horizontal = SIZE_EXPAND_FILL; stage.add_child(Kit.pad(sv, 12, 8, 12, 8))
	var badges := Kit.row(10); badges.alignment = BoxContainer.ALIGNMENT_CENTER; sv.add_child(badges)
	badges.add_child(_badge(g.rules.rank, 56.0, words.now if g.rules.rank > 0 else "", rank_name(g, g.rules.rank))); badges.add_child(Way.new()); badges.add_child(Badge.new(give.rank, 92.0))
	sv.add_child(PageBits.centred(Kit.text(words.rank % next.name, 24, Pal.CREAM, "serif")))
	sv.add_child(PageBits.centred(Kit.wrap(times(give.times), 16, Pal.EMBER, "bold")))
	sv.add_child(PageBits.centred(Kit.wrap(words.points % int(give.points), 15, Pal.CREAM, "bold")))
	sv.add_child(PageBits.centred(Kit.wrap(words.new % next.title, 15, Pal.GOLD_L, "bold")))
	sv.add_child(PageBits.centred(Kit.wrap(next.says, 14, Pal.MUTED)))
	if int(give.rank) > g.rules.rank + 1: sv.add_child(PageBits.centred(Kit.wrap(words.also % ", ".join(range(g.rules.rank + 1, int(give.rank)).map(func(n: int) -> String: return rank_(g, n).title)), 14, Pal.MUTED)))
	var two: BoxContainer = Kit.row(10) if panels.page.x >= 600.0 else Kit.col(8); add_child(two)
	for q: Array in [[words.again, words.again_list, false], [words.stays, words.stays_list, true]]: two.add_child(_list(q[0], q[1], q[2]))
	foot.add_theme_constant_override("separation", 8); add_child(foot); refresh(); panels.live.append(refresh)


func _badge(n: int, z: float, above: String, below: String) -> Control:
	var v := Kit.col(4); v.size_flags_vertical = SIZE_SHRINK_CENTER; v.custom_minimum_size.x = 96; if above != "": v.add_child(PageBits.centred(Kit.text(above, 14, Pal.MUTED)))
	v.add_child(RankBadge.new(n, z)); v.add_child(PageBits.centred(Kit.text(below, 15, Pal.CREAM, "bold"))); return v


func _list(title: String, lines: Array, good: bool) -> Control:
	var v := Kit.col(5); v.add_child(Kit.text(title, 16, Pal.GOOD if good else Pal.CREAM, "bold")); var grid := GridContainer.new(); grid.columns = 2 if good else 1; if Phone.tall_: grid.columns = 2
	elif Phone.on: grid.columns = 3 if good else 2
	grid.add_theme_constant_override("h_separation", 14 if Phone.tall_ else 18); grid.add_theme_constant_override("v_separation", 5 if Phone.tall_ else 4); v.add_child(grid)
	for s: String in lines: var h := Kit.row(8); h.size_flags_horizontal = SIZE_EXPAND_FILL if Phone.tall_ else SIZE_FILL; h.add_child(Sign.new(good)); h.add_child(Kit.text(s, 14 if Phone.tall_ else 15, Pal.CREAM)); grid.add_child(h)
	var b := PageBits.box(v, 14 if Phone.tall_ else 16, 10 if Phone.tall_ else 12 if not Phone.on else 7); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.size_flags_stretch_ratio = 1.35 if good else 1.0; return b


## Everyone has a last rank.
func _top() -> void:
	var v := Kit.col(6); v.add_child(Kit.gap(0, 6)); v.add_child(Badge.new(game.rules.rank, 158.0)); v.add_child(PageBits.centred(Kit.text(words.rank % rank_name(game, game.rules.rank), 34, Pal.CREAM, "serif"))); v.add_child(PageBits.centred(Kit.wrap(words.last, 16, Pal.MUTED))); add_child(v)


## The foot: the button, or what is still missing. Built again only when that changes.
func refresh() -> void:
	if missing: missing.text = more(game); have.text = words.have % [Kit.cost(game.rules.life), Kit.cost(game.prestige_need())]; way.queue_redraw()
	var key := "%s %s" % [game.can_prestige(), asks]; if key == shown: return
	missing = null; shown = key; for c in foot.get_children(): foot.remove_child(c); c.queue_free()
	if not game.can_prestige():
		var v := Kit.col(8); foot.add_child(v); var l := Kit.row(8); v.add_child(l); missing = Kit.text(more(game), 19, Pal.CREAM, "bold"); l.add_child(missing); l.add_child(Kit.push()); have = Kit.text(words.have % [Kit.cost(game.rules.life), Kit.cost(game.prestige_need())], 15, Pal.MUTED); l.add_child(have)
		var bar := Control.new(); way = bar; bar.custom_minimum_size.y = 16; bar.draw.connect(func() -> void: PageBits.bar(bar, Rect2(Vector2.ZERO, bar.size), game.prestige_share(), Pal.GOLD)); v.add_child(bar); v.add_child(Kit.wrap(words.where, 15, Pal.MUTED))
	elif not asks:
		var b := Kit.button(words.go, "go", 20); b.custom_minimum_size.y = 56 if Phone.tall_ else 54 if not Phone.on else 48; b.pressed.connect(func() -> void: asks = true; panels.wants.emit("sound", "tick"); refresh()); foot.add_child(b); var l := PageBits.centred(Kit.wrap("", 14, Pal.MUTED)); l.visible = false; foot.add_child(l); _way_back(l)
		var p: Button; if game.rules.begun_again(): p = Kit.button(Hud.words.move.perks, "quiet", 14); p.custom_minimum_size.y = Phone.tall(44.0) if Phone.tall_ else p.custom_minimum_size.y; p.size_flags_horizontal = SIZE_EXPAND_FILL if Phone.tall_ else SIZE_SHRINK_CENTER; p.pressed.connect(func() -> void: panels.open("perks"))
		if game.rules.begun_again() and Phone.on and not Phone.tall_: var h := Kit.row(8); foot.add_child(h); foot.move_child(h, 0); b.reparent(h); b.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(p)        # beside it, to save a line
		elif p: foot.add_child(p)
	else:
		var owed := (game.feature("guild") as Guild).waits(); if owed > 0.0: foot.add_child(PageBits.centred(Kit.wrap(words.sure_guild % [Kit.cash(owed), Kit.cash(game.rules.start_supplies())], 15, Pal.MUTED)))
		foot.add_child(PageBits.centred(Kit.wrap(words.sure, 16, Pal.CREAM))); var h := Kit.row(12); foot.add_child(h); var no := Kit.button(words.no, "soft", 17); no.pressed.connect(func() -> void: asks = false; refresh()); var yes := Kit.button(words.yes, "go", 18); yes.pressed.connect(func() -> void: panels.wants.emit("rebuild", 0))
		for b: Button in [no, yes]: b.custom_minimum_size.y = 54 if not Phone.on or Phone.tall_ else 48; b.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(b)
		yes.size_flags_stretch_ratio = 1.6


## How soon you earn as much again. Worked out a moment later, so that opening the page never stutters.
func _way_back(l: Label) -> void:
	var tree := panels.get_tree(); await tree.process_frame; await tree.process_frame; if not is_instance_valid(l): return

	var t := (game.feature("perks") as Perks).way_back(); l.text = words.back % Perks.about(maxf(60.0, t)) if t >= 0.0 and t < 86400.0 else ""; l.visible = l.text != ""


## The box the badges stand in: light falls from behind the new one.
class Stage extends PanelContainer:
	var lit := false
	func _init(_r: int, ready_: bool) -> void: lit = ready_; custom_minimum_size.y = 214 if not Phone.on else 168; mouse_filter = MOUSE_FILTER_IGNORE; add_theme_stylebox_override("panel", PageBits.lit(0, 12, Color("18234a"), Pal.GOLD if lit else Pal.GOLD_D)); clip_contents = true


## An arrow from now to next.
class Way extends Control:
	func _init() -> void: custom_minimum_size = Vector2(44, 40); size_flags_vertical = SIZE_SHRINK_CENTER; mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var y := size.y / 2; draw_polygon(PackedVector2Array([Vector2(0, y - 3), Vector2(28, y - 3), Vector2(28, y + 3), Vector2(0, y + 3)]), PackedColorArray([Color(Pal.GOLD, 0), Pal.GOLD_L, Pal.GOLD_L, Color(Pal.GOLD, 0)])); draw_colored_polygon(PackedVector2Array([Vector2(26, y - 12), Vector2(43, y), Vector2(26, y + 12)]), Pal.GOLD_L)


## The large badge with soft rays behind it.
class Badge extends Control:
	func _init(r: int, z: float) -> void: custom_minimum_size = Vector2(z, z); size_flags_vertical = SIZE_SHRINK_CENTER; size_flags_horizontal = SIZE_SHRINK_CENTER; mouse_filter = MOUSE_FILTER_IGNORE; add_child(RankBadge.new(r, z))
	func _draw() -> void: PrestigePage.rays(self, size / 2, size.x * 0.95, 0.12, 0.15)
static func rays(on: CanvasItem, m: Vector2, r: float, turn: float, a: float) -> void:
	on.draw_texture_rect(Pal.glow_tex(), Rect2(m - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.0, 0.80, 0.42, minf(1.0, a * 2.4)))
	for i in 16: var q := turn + i * TAU / 16.0; var l := r * (1.0 if i % 2 == 0 else 0.78); on.draw_polygon(PackedVector2Array([m, m + Vector2.from_angle(q - 0.075) * l, m + Vector2.from_angle(q + 0.075) * l]), PackedColorArray([Color(1.0, 0.86, 0.52, a), Color(1.0, 0.80, 0.42, 0.0), Color(1.0, 0.80, 0.42, 0.0)]))


## A tick for what stays, an arrow round for what starts again.
class Sign extends Control:
	var good := false
	func _init(yes: bool) -> void: good = yes; custom_minimum_size = Vector2(15, 15); size_flags_vertical = SIZE_SHRINK_CENTER; mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		if good: draw_polyline(PackedVector2Array([Vector2(1.5, 8), Vector2(5.5, 12), Vector2(13.5, 3)]), Pal.GOOD, 2.2, true); return
		draw_arc(Vector2(7.5, 7.5), 5.4, -0.2, PI * 1.55, 20, Pal.MUTED, 1.9, true); draw_colored_polygon(PackedVector2Array([Vector2(6.4, -1.0), Vector2(12.0, 2.2), Vector2(6.6, 5.6)]), Pal.MUTED)


## The badge beside your name. It opens the page.
class Mine extends Button:
	var badge := RankBadge.new(0, 42.0)
	func _init() -> void: Hud._bare(self); focus_mode = FOCUS_NONE; custom_minimum_size = Vector2(44, 44); size = custom_minimum_size; badge.position = Vector2(1, 1); add_child(badge)
	func put(g: Game) -> void:
		var w: Dictionary = Hud.words.prestige; visible = g.prestige_shown(); badge.put(g.rules.rank); var need := g.prestige_need(); var s: String = w.go if g.can_prestige() else w.last if need < 0 else PrestigePage.more(g)
		tooltip_text = "%s\n%s" % [PrestigePage.rank_name(g, g.rules.rank), s]
	func _draw() -> void: if is_hovered(): draw_style_box(Kit.flat(Color(0.75, 0.84, 1.0, 0.12), 8), Rect2(Vector2.ZERO, size))


## A new rank: light, the badge, its name and what it gives. A click goes on.
class Moment extends Control:
	signal done
	var t := 0.0; var motion := true; var rank := 1; var a := ""; var b := ""; var c := ""; var over := false; var badge: RankBadge; var bits: Array[Dictionary] = []; const LONG := 4.6
	func _init(r: int, title: String, gives: String, unlock: String, moves: bool) -> void:
		rank = r; a = title; b = gives; c = unlock; motion = moves; mouse_filter = MOUSE_FILTER_STOP; badge = RankBadge.new(r, 230.0); add_child(badge); badge.pivot_offset = Vector2(115, 115); if not motion: t = 1.4
		for i in 60: var q := randf() * TAU; bits.append({v = Vector2.from_angle(q) * randf_range(120.0, 460.0), r = randf_range(1.5, 4.0), life = randf_range(0.9, 1.8), c = [Pal.GOLD_L, Pal.EMBER, Color.WHITE][i % 3]})
	func _process(d: float) -> void:
		t += minf(d, 0.05); badge.position = size / 2 - Vector2(115, 215); var u := clampf((t - 0.35) / 0.45, 0.0, 1.0); badge.scale = Vector2.ONE * (0.2 + 0.8 * u + 0.22 * sin(u * PI)) if motion else Vector2.ONE; badge.modulate.a = clampf((t - 0.35) / 0.2, 0.0, 1.0)
		if t > LONG and not over: finish()
		queue_redraw()
	func finish() -> void:
		if over: return
		over = true; if not motion: _go(); return
		create_tween().tween_property(self, "modulate:a", 0.0, 0.35).finished.connect(_go)
	func _go() -> void: done.emit(); queue_free()
	func _gui_input(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed: accept_event(); if t > 0.8: finish()
	func _draw() -> void:
		var m := size / 2 - Vector2(0, 100); draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.09, 0.965 * clampf(t / 0.3, 0.0, 1.0))); var u := clampf((t - 0.45) / 0.6, 0.0, 1.0)
		if u > 0.0: PrestigePage.rays(self, m, lerpf(120.0, maxf(420.0, size.y * 0.62), 1.0 - pow(1.0 - u, 3.0)), t * 0.12 if motion else 0.1, 0.20 * u + 0.35 * maxf(0.0, 1.0 - absf(t - 0.7) / 0.4))
		if motion and t > 0.55:
			for e in bits: var k: float = (t - 0.55) / e.life; if k < 1.0: draw_circle(m + e.v * (1.0 - pow(1.0 - k, 2.0)) + Vector2(0, 90.0 * k * k), e.r * (1.0 - 0.6 * k), Color(e.c, 1.0 - k * k), true, -1, true)
		var y := size.y / 2 + 78.0
		for q: Array in [[a, 54, Pal.CREAM, true, 0.9, 0.0], [b, 22, Pal.EMBER, false, 1.15, 42.0], [c, 18, Pal.CREAM, false, 1.4, 74.0]]:
			var k := clampf((t - float(q[4])) / 0.35, 0.0, 1.0); if k > 0.0: draw_string(Kit.serif() if q[3] else Kit.sans(true), Vector2(0, y + float(q[5]) + 10.0 * (1.0 - k)), q[0], HORIZONTAL_ALIGNMENT_CENTER, size.x, q[1], Color(q[2], k))
