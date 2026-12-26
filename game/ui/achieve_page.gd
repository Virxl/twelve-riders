class_name AchievePage extends VBoxContainer
## The achievements, a tab of the page Goals: a card for each, with its sign, what to do and how far you are. What is still open comes first, then what you have.

static var HEAD := 50.0 if not Phone.on else 38.0
const TALL := 92.0
const WIDE := 330.0                  # how wide a card is at least
var of: Achieve
var grid := PageBits.Tiles.new(3, TALL)
var cards: Array[Card] = []
var many := Kit.text("", 20, Pal.CREAM, "serif")
var _shown := -1
var _half := 0
## The page Goals makes this one every time, and mostly nobody looks at it: then its parts are in nothing that would free them.
func _notification(what: int) -> void: if what == NOTIFICATION_PREDELETE: for c: Node in [grid, many]: if is_instance_valid(c) and c.get_parent() == null: c.free()


func setup(a: Achieve, p: Panels, z: Vector2) -> void:
	of = a; add_theme_constant_override("separation", 10 if not Phone.tall_ else 8); var v := Kit.col(0); v.custom_minimum_size.y = 0 if Phone.tall_ else HEAD; v.alignment = ALIGNMENT_CENTER; add_child(v); v.add_child(many); var help := Kit.wrap(Achieve.ui.help, 14, Pal.MUTED) if Phone.tall_ else Kit.text(Achieve.ui.help, 14, Pal.MUTED); if not Phone.tall_: RaidBits.short(help)
	v.add_child(help)
	grid.cols = (2 if z.x >= 640.0 else 1) if Phone.tall_ else clampi(int((z.x + 10.0) / WIDE), 2, 4); var head_h := 56.0 if Phone.tall_ else HEAD
	var bar := p._scroll(grid, maxf(160.0, z.y - head_h - 10.0)); bar.size_flags_vertical = SIZE_EXPAND_FILL; add_child(bar); bar.get_v_scroll_bar().custom_minimum_size.x = 5; bar.get_child(0).add_theme_constant_override("margin_right", 6 if Phone.tall_ else 10)
	for q: Dictionary in Achieve.all: var c := Card.new(); c.setup(of, q); cards.append(c)
	refresh()


func refresh() -> void:
	if of.serial != _shown:
		_shown = of.serial; many.text = Achieve.ui.count % [of.count(), Achieve.all.size()]; var list: Array[Control] = []
		for got in [false, true]: list.append_array(cards.filter(func(c: Card) -> bool: return of.has(c.a) == got))
		grid.put(list, grid.order.size() > 0 and of.game.settings.motion); for c in cards: c.show_()
		of.fresh.clear(); return
	_half = 1 - _half; for i in cards.size(): if i % 2 == _half: cards[i].show_()        # half of them at a time


class Card extends Control:
	const LEFT := 76.0
	var of: Achieve; var a := {}; var has := false; var new_ := false; var says := ""; var medal: PageBits.Medal; var meter := PageBits.Meter.new(8.0)
	func setup(x: Achieve, q: Dictionary) -> void: of = x; a = q; new_ = x.fresh.has(q.id); mouse_filter = MOUSE_FILTER_PASS; medal = PageBits.Medal.new(q.sign, 50.0, Pal.FAINT); add_child(medal); medal.position = Vector2(14, 21); add_child(meter); meter.motion = x.game.settings.motion; resized.connect(_fit)
	func _fit() -> void: meter.position = Vector2(LEFT, 70); meter.size = Vector2(maxf(40.0, size.x - LEFT - 24.0 - Kit.sans().get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x), 8); queue_redraw()
	func show_() -> void:
		var now_ := of.progress(a); var got := of.has(a); if now_ == says and got == has: return
		new_ = new_ or of.fresh.has(a.id); says = now_; has = got; meter.visible = not got; medal.tint(PageBits.GOLD if got else Pal.FAINT); meter.put(of.share(a)); _fit()
	func _draw() -> void:
		var w := size.x - LEFT - 12.0; var l := HORIZONTAL_ALIGNMENT_LEFT; draw_style_box(PageBits.board(0, 0, PageBits.BOARD if has else Color("151e37"), Pal.GOLD_D if has else Pal.LINE), Rect2(Vector2.ZERO, size))
		draw_string(Kit.sans(true), Vector2(LEFT, 28), a.name, l, w, 16, Pal.CREAM); draw_string(Kit.sans(), Vector2(LEFT, 50), a.says, l, w, 14, Pal.MUTED)
		if has: draw_string(Kit.sans(), Vector2(LEFT, 76), says, l, w, 14, Pal.GOOD)
		else: draw_string(Kit.sans(), Vector2(0, 79), says, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 14.0, 14, Pal.MUTED)
		if new_ and has: var z := Kit.sans(true).get_string_size(Pets.ui.new, l, -1, 14).x; draw_style_box(Kit.flat(Pal.BEST, 5), Rect2(size.x - z - 20, 10, z + 12, 20)); draw_string(Kit.sans(true), Vector2(size.x - z - 14, 25), Pets.ui.new, l, -1, 14, Pal.INK)
