class_name PerksPanel extends VBoxContainer
## The perks you can get, as cards. A card stays where it is while you choose, also when it is finished; new ones come at the end.

const TALL := 168.0
var perks: Perks
var panels: Panels
var cards: Array[Card] = []
var grid := PageBits.Tiles.new(3, TALL)
var bar: ScrollContainer
var sub: Label
var refund: Button
var ready_ := false


func setup(p: Perks, to: Panels) -> void:
	perks = p; panels = to; var w: Dictionary = p.data.words; var mine: Dictionary = Hud.words.move; add_theme_constant_override("separation", 12 if not Phone.tall_ else 10); if not Phone.tall_: to.custom_minimum_size.x = 920
	to._head(mine.perk_head, " "); var head := to.body.get_child(-1); to.body.move_child(head, 0); sub = head.get_child(0).get_child(1)
	if Phone.tall_: grid.cols = 2 if to.page.x >= 640.0 else 1; grid.tall = 174.0
	bar = to._scroll(grid, 0.0); add_child(bar); ready_ = p.game.can_prestige(); var h := Kit.row(8); add_child(h)
	if ready_: var back := Kit.button(w.back_rebuild, "soft", 14); back.custom_minimum_size.y = 44 if Phone.tall_ else 36; back.pressed.connect(func() -> void: to.open("rebuild")); h.add_child(back)
	h.add_child(Kit.push()); refund = Kit.button("", "quiet", 14); if Phone.tall_: refund.custom_minimum_size.y = 44
	refund.pressed.connect(func() -> void: if perks.refund(): refresh()); h.add_child(refund); h.visible = ready_
	refresh(); to.live.append(refresh)


## Cards for what is open now. What was finished before you came stays out of the way.
func refresh() -> void:
	var w: Dictionary = Hud.words.move; var d := perks.data; var s: String = w.perk_sub % perks.left() if perks.can_spend() else w.perk_none % [perks.left(), int(d.points)]; if sub.text != s: sub.text = s
	var order: Array = d.perks; var new_: Array = order.filter(func(p: Dictionary) -> bool: return perks.open(p) and not perks.full(p) and not cards.any(func(c: Card) -> bool: return c.p == p)); new_.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return perks.price(a) < perks.price(b) or (perks.price(a) == perks.price(b) and order.find(a) < order.find(b)))
	for p: Dictionary in new_: cards.append(Card.new(self, p))
	var gone := cards.filter(func(c: Card) -> bool: return not perks.open(c.p)); for c: Card in gone: cards.erase(c)
	if not new_.is_empty() or not gone.is_empty(): var all: Array[Control] = []; all.assign(cards); grid.put(all, perks.game.settings.motion); _room()
	refund.visible = perks.can_refund(); if refund.visible: refund.text = d.words.refund % perks.spent()
	for c in cards: c.refresh()
	if perks.game.can_prestige() != ready_: ready_ = not ready_; panels.open.call_deferred("perks")


func _room() -> void:
	var w := get_window() if is_inside_tree() else panels.get_window(); var most := panels.page.y - (130.0 if ready_ else 80.0) if Phone.tall_ else w.size.y / w.content_scale_factor - (112.0 if perks.game.settings.strip else 44.0) - 142.0; var need := grid.rows() * (grid.tall + grid.gap) - grid.gap; bar.custom_minimum_size.y = minf(need, maxf(160.0, most)); bar.get_child(0).add_theme_constant_override("margin_right", 6 if Phone.tall_ else (10 if need > most else 0))


class Card extends PanelContainer:
	var page: PerksPanel; var p: Dictionary; var pips: Pips; var line: Label; var buy := Kit.Buy.new(); var done: Control; var had := -1; var shine := 0.0
	func _init(of: PerksPanel, perk: Dictionary) -> void:
		page = of; p = perk; set_process(false); mouse_filter = MOUSE_FILTER_PASS; add_theme_stylebox_override("panel", Kit.level("card", 12, 11)); var v := Kit.col(0); add_child(v); var h := Kit.row(11); v.add_child(h); var pic := Thumb.new(p.id, Vector2(72, 54)); pic.radius = 3.0; h.add_child(pic)
		var t := Kit.col(4); t.size_flags_horizontal = SIZE_EXPAND_FILL; t.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(t); var name_ := Kit.wrap(p.name, 15, Pal.CREAM, "bold"); name_.add_theme_constant_override("line_spacing", -2); t.add_child(name_); pips = Pips.new(p.price.size()); t.add_child(pips); v.add_child(Kit.gap(0, 7)); line = Kit.wrap("", 14, Pal.MUTED); line.add_theme_constant_override("line_spacing", -1); v.add_child(line); v.add_child(PageBits.down())
		buy.custom_minimum_size = Vector2(0, 44 if Phone.tall_ else 34); buy.size_flags_horizontal = SIZE_EXPAND_FILL; v.add_child(buy); done = PageBits.mark(Hud.words.move.perk_spent, true); v.add_child(done); buy.pressed.connect(_take)
	func _take() -> void:
		if not page.perks.learn(p.id): return
		Phone.buzz("good"); page.panels.wants.emit("sound", "goal"); if page.perks.game.settings.motion: shine = 1.0; set_process(true)
		page.refresh()
	func refresh() -> void:
		var perks := page.perks; var w: Dictionary = perks.data.words; var n := int(perks.levels[p.id]); var full := perks.full(p); var can := perks.can_buy(p)
		if n != had: had = n; pips.put(n); line.text = perks.says(p); buy.visible = not full; done.visible = full
		if full: return
		buy.put(w.learn if n == 0 else w.more, w.cost % perks.price(p), "go" if can else "wait"); var tip: String = "" if can else w.short % (perks.price(p) - perks.left()); if buy.tooltip_text != tip: buy.tooltip_text = tip
	func _process(d: float) -> void: shine = maxf(0.0, shine - d / 0.8); queue_redraw(); if shine <= 0.0: set_process(false)
	func _draw() -> void: if shine > 0.0: draw_style_box(Kit.flat(Color(1.0, 0.75, 0.35, 0.34 * shine), 4, Color(1.0, 0.85, 0.55, shine)), Rect2(Vector2.ZERO, size))


## How many of its levels you have.
class Pips extends Control:
	var many := 3; var n := 0
	func _init(m: int) -> void: many = m; custom_minimum_size = Vector2(m * 20.0, 6); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_horizontal = SIZE_SHRINK_BEGIN
	func put(x: int) -> void: n = x; queue_redraw()
	func _draw() -> void: for i in many: draw_style_box(Kit.flat(PageBits.GOLD if i < n else PageBits.DEEP, 3, PageBits.GOLD if i < n else Pal.LINE), Rect2(i * 20.0, 0, 16, 6))
