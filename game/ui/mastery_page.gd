class_name MasteryPage extends VBoxContainer
## Mastery, a tab of the page Goals from the fifth prestige on: a card for each business with its picture, its mastery level, what that gives, and one button to put it in training. The rules are in play/improve.gd.

static var HEAD := 50.0 if not Phone.on else 38.0
static var TALL := 118.0 if not Phone.on else 126.0
const WIDE := 320.0                  # how wide a card is at least
var f: Improve
var panels: Panels
var grid := PageBits.Tiles.new(4, TALL)
var cards: Array[Card] = []
var many := Kit.text("", 20, Pal.CREAM, "serif")
var sum := Kit.text("", 15, Pal.GOLD_L, "bold")
## The page Goals makes this one every time, and mostly nobody looks at it: then its parts are in nothing that would free them.
func _notification(what: int) -> void: if what == NOTIFICATION_PREDELETE: for c: Node in [grid, many, sum]: if is_instance_valid(c) and c.get_parent() == null: c.free()


func setup(of: Improve, p: Panels, z: Vector2) -> void:
	f = of; panels = p; add_theme_constant_override("separation", 10 if not Phone.tall_ else 8); var u: Dictionary = Improve.mastery.ui
	if Phone.tall_:
		var a := Kit.col(2); a.size_flags_horizontal = SIZE_EXPAND_FILL; add_child(a); a.add_child(many)
		var help := Kit.wrap(u.help, 14, Pal.MUTED); a.add_child(help)
		sum.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; a.add_child(sum)
		grid.cols = 2 if z.x >= 640.0 else 1; grid.tall = 120.0
		var bar := p._scroll(grid, maxf(160.0, z.y - 104.0)); bar.size_flags_vertical = SIZE_EXPAND_FILL; add_child(bar); bar.get_v_scroll_bar().custom_minimum_size.x = 5; bar.get_child(0).add_theme_constant_override("margin_right", 6)
		for k in range(Rules.STATIONS - 1, -1, -1): var c := Card.new(); c.setup(self, k); cards.append(c)
		var list: Array[Control] = []; list.assign(cards); grid.put(list); refresh(); return
	var h := Kit.row(20); h.custom_minimum_size.y = HEAD; add_child(h); var a := Kit.col(0); a.alignment = ALIGNMENT_CENTER; a.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(a); a.add_child(many)
	var help := Kit.text(u.help, 14, Pal.MUTED); RaidBits.short(help); help.tooltip_text = u.help; a.add_child(help); sum.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(sum)
	grid.cols = clampi(int((z.x + 10.0) / WIDE), 2, 5); var bar := p._scroll(grid, z.y - HEAD - 10.0); add_child(bar); bar.get_v_scroll_bar().custom_minimum_size.x = 5; bar.get_child(0).add_theme_constant_override("margin_right", 10)
	for k in range(Rules.STATIONS - 1, -1, -1): var c := Card.new(); c.setup(self, k); cards.append(c)        # the newest business first: it earns most
	var list: Array[Control] = []; list.assign(cards); grid.put(list); refresh()


func refresh() -> void:
	var u: Dictionary = Improve.mastery.ui; var s: String = u.count % [f.stars(), Rules.STATIONS * Improve.top()]; if many.text != s: many.text = s
	s = u.sum % (f.finished() * int(Improve.mastery.all)) if f.finished() > 0 else ""; if sum.text != s: sum.text = s
	for c in cards: c.show_()
	f.news = false


func take(k: int) -> void: if f.teach(k): panels.wants.emit("sound", "tick"); panels.wants.emit("save", null); refresh()


class Card extends Control:
	const SIDE := 10.0
	const PIC := 84.0
	var page: MasteryPage; var k := 0; var was := []; var n := 0; var on := false; var known := false; var line := ""; var pic: Thumb; var meter := PageBits.Meter.new(6.0); var button := Kit.button(Improve.mastery.ui.take, "soft", 14)
	func setup(of: MasteryPage, station: int) -> void:
		page = of; k = station; mouse_filter = MOUSE_FILTER_PASS; var ph := 120.0 if Phone.tall_ else MasteryPage.TALL; pic = Thumb.new("s%d" % k, Vector2(PIC, ph - SIDE * 2.0)); pic.position = Vector2(SIDE, SIDE); pic.mouse_filter = MOUSE_FILTER_IGNORE; add_child(pic); add_child(meter); meter.motion = page.f.game.settings.motion; add_child(button); button.pressed.connect(func() -> void: page.take(k)); resized.connect(_fit)
	func _left() -> float: return PIC + SIDE * 2.0 + 2.0
	func _fit() -> void:
		var x := _left(); var w := size.x - x - SIDE
		if Phone.tall_: meter.position = Vector2(x, 58); meter.size = Vector2(w, 6); button.size = Vector2(w, 44.0); button.position = Vector2(x, size.y - 50.0); queue_redraw(); return
		meter.position = Vector2(x, 64); meter.size = Vector2(w, 6); var tall := Phone.tall(30.0, 40.0); button.size = Vector2(w, tall); button.position = Vector2(x, size.y - tall - (SIDE if not Phone.on else 6.0)); queue_redraw()
	func show_() -> void:
		var i := page.f; var u: Dictionary = Improve.mastery.ui; n = i.star(k); on = i.training == k and n < Improve.top(); known = i.can_learn(k) or n >= Improve.top(); var s: String = u.next % Perks.about(i.star_left(k) * 60.0) if on else u.full if n >= Improve.top() else u.later if not known else ""
		var share := i.star_share(k); meter.put(share, was.is_empty()); meter.tint(Pal.GOOD if n >= Improve.top() else Pal.GOLD); var x := [n, on, known, s]; if x == was: return
		was = x; line = s; button.visible = known and not on and n < Improve.top(); modulate.a = 1.0 if known else 0.55; queue_redraw()
	func _get_tooltip(_at: Vector2) -> String: return Improve.mastery.ui.tip % [int(Improve.mastery.gain), Improve.top(), int(Improve.mastery.all)]
	func _draw() -> void:
		var u: Dictionary = Improve.mastery.ui; var x := _left(); var w := size.x - x - SIDE; var mid := HORIZONTAL_ALIGNMENT_LEFT; draw_style_box(PageBits.board(0, 0, Pal.HOVER if on else PageBits.BOARD, Pal.GOLD if on else Pal.LINE), Rect2(Vector2.ZERO, size))
		draw_string(Kit.sans(true), Vector2(x, 27), page.f.game.content.stations[k].name, mid, w, 16, Pal.CREAM); draw_string(Kit.sans(true), Vector2(x, 27), "", mid, w, 14)
		draw_string(Kit.sans(true), Vector2(x, 51), u.gives % (n * int(Improve.mastery.gain)) if n > 0 else u.each % int(Improve.mastery.gain), mid, w, 14, PageBits.GOLD if n > 0 else Pal.MUTED)
		for j in Improve.top(): draw_circle(Vector2(size.x - SIDE - 5.0 - (Improve.top() - 1 - j) * 13.0, 46), 4.0, Pal.GOLD if j < n else Pal.LINE)
		if line != "": draw_string(Kit.sans(on), Vector2(x, size.y - SIDE - 9.0), line, mid, w, 14, Pal.GOOD if n >= Improve.top() else Pal.CREAM if on else Pal.FAINT)
