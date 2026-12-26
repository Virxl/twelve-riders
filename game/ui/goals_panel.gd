class_name GoalsPanel extends VBoxContainer
## The page Goals. It has six tabs: the goals, the collection log (ui/log_page.gd), with the first pet the pets (ui/pets_page.gd), from the fifth prestige on the mastery (ui/mastery_page.gd), the achievements (ui/achieve_page.gd), and the statistics (ui/stats_page.gd).
## The three goals that come first are large cards: what is done, then what is nearest. The others are short rows below them. While you look they stay where they are: only one that is done or collected changes places with another, so that the finished ones are always first.

const FIRST := 3                     # how many are large
const WIDE := 430.0                  # about how wide a row is
var goals: Goals
var panels: Panels
var rows: Array[Row] = []            # in the order they are shown
var grid := Board.new()
var all := All.new()
var sub: Label
var shown := ""
var bar: ScrollContainer
var strip: PageBits.Strip
var half := 0
static var tab := 0                  # the one you looked at last: goals, log, pets, achievements
static var on_log: bool:
	get: return tab == 1
	set(x): tab = int(x)
var tabs: Array[Tab] = []
var log_: LogPage
var found: Collection
var pets: Pets
var pets_: PetsPage
var achieve_: AchievePage
var stats_: StatsPage
var skill: Improve                   # the fourth tab, from the fifth prestige on: ui/mastery_page.gd
var skill_: MasteryPage


func setup(g: Goals, p: Panels) -> void:
	goals = g; panels = p; add_theme_constant_override("separation", 12); p._head(g.ui.title, " "); var head := p.body.get_child(-1); p.body.move_child(head, 0); sub = head.get_child(0).get_child(1); sub.add_theme_font_size_override("font_size", 15)
	head.add_child(all); head.move_child(all, 1); all.pressed.connect(func() -> void: take("", all)); grid.cols = clampi(int((p.page.x + 10.0) / WIDE), 1, 4); bar = p._scroll(grid, 100.0); add_child(bar); bar.get_v_scroll_bar().custom_minimum_size.x = 5
	var two := Kit.row(30 if p.page.x > 900.0 else 20); var names := head.get_child(0); names.get_child(0).queue_free(); names.add_child(two); names.move_child(two, 0); found = g.game.feature("collection"); pets = g.game.feature("pets"); skill = g.game.feature("improve"); if (tab == 2 and pets.have.is_empty()) or (tab == 3 and not skill.mastery_open()): tab = 0
	if on_log and not found.mark("goals") and g.mark("goals"): on_log = false
	if Phone.tall_: _phone_chrome(head, two)
	elif Phone.on: add_theme_constant_override("separation", 6); two.custom_minimum_size.y = 44; two.add_theme_constant_override("separation", 24); all.size_flags_horizontal = SIZE_SHRINK_END
	for i in 6:
		var t := Tab.new([g.ui.title, Collection.ui.tab, Pets.ui.tab, Improve.mastery.ui.tab, Achieve.ui.tab, Stats.data.tab][i], tab == i)
		if Phone.tall_: t.custom_minimum_size.y = 44.0
		t.pressed.connect(func() -> void: show_tab(i)); two.add_child(t); tabs.append(t)
	log_ = LogPage.new(); log_.visible = false; add_child(log_); pets_ = PetsPage.new(); pets_.visible = false; add_child(pets_); skill_ = MasteryPage.new(); skill_.visible = false; add_child(skill_); achieve_ = AchievePage.new(); achieve_.visible = false; add_child(achieve_); stats_ = StatsPage.new(); stats_.visible = false; add_child(stats_); show_tab(tab)
	if Phone.tall_: add_child(all)


## Portrait: sub-tabs live in a sideways Strip at the top, and Collect all stays pinned at the foot.
func _phone_chrome(head: Control, two: HBoxContainer) -> void:
	add_theme_constant_override("separation", 8); two.add_theme_constant_override("separation", 22); two.custom_minimum_size.y = 44
	two.get_parent().remove_child(two); head.remove_child(all); head.visible = false
	strip = PageBits.Strip.new(two, Pal.PAGE); strip.custom_minimum_size.y = 44; add_child(strip); move_child(strip, 0)
	grid.cols = 2 if panels.page.x >= 640.0 else 1; all.size_flags_horizontal = SIZE_EXPAND_FILL
	var scroll_pad: MarginContainer = bar.get_child(0); scroll_pad.add_theme_constant_override("margin_right", 6)


func show_tab(k: int) -> void:
	tab = k; bar.visible = k == 0; sub.visible = k == 0 and not Phone.on; log_.visible = k == 1; pets_.visible = k == 2; skill_.visible = k == 3; achieve_.visible = k == 4; stats_.visible = k == 5; if k == 2: pets.ask = false
	var z := Vector2(panels.page.x - 10.0, panels.page.y - 60.0 - (16.0 if panels.fixed != Vector2.ZERO else 0.0)); if Phone.tall_: z = Vector2(panels.page.x, panels.page.y - 54.0)
	elif Phone.on: z.y = panels.page.y - 58.0
	for i in tabs.size(): tabs[i].turn(k == i)
	if strip and k < tabs.size(): strip.see(tabs[k])
	if k == 1 and log_.log_ == null: log_.setup(found, panels, z)
	if k == 2 and pets_.pets == null: pets_.setup(pets, panels, z)
	if k == 4 and achieve_.of == null: achieve_.setup(goals.game.feature("achieve"), panels, z)
	if k == 5 and stats_.of == null: stats_.setup(goals.game.feature("stats"), panels, z)
	if k == 3 and skill_.f == null: skill_.setup(skill, panels, z)
	refresh()


func take(id_: String, from: Control) -> void:
	panels.wants.emit("goal", id_); var main: Node = panels; while main and not main.has_method("_do"): main = main.get_parent()
	if main and GoalsCoins.take(main, id_, from.get_global_rect().get_center()).steps > 0:
		if id_ != "": Phone.buzz("good")
		for r in rows: if id_ == r.t.id or (id_ == "" and r.g.done): r.flash()
		refresh()


func refresh() -> void:
	if pets.ask: show_tab(2); return        # the note about a new pet was clicked
	tabs[0].put(tab != 0 and goals.mark("goals")); tabs[1].visible = found.open(); tabs[1].put(tab != 1 and found.mark("goals")); tabs[2].visible = not pets.have.is_empty(); tabs[2].put(tab != 2 and (not pets.fresh.is_empty() or goals.game.feature("trips").mark("goals"))); tabs[3].visible = skill.mastery_open(); tabs[3].put(tab != 3 and skill.news)
	tabs[4].put(tab != 4 and not (goals.game.feature("achieve") as Achieve).fresh.is_empty())
	if tab == 4: all.visible = false; achieve_.refresh(); return
	if tab == 5: all.visible = false; stats_.refresh(); return
	if tab == 1: all.visible = false; log_.refresh(); return
	if tab == 2: all.visible = false; pets_.refresh(); return
	if tab == 3: all.visible = false; skill_.refresh(); return
	var now_ := goals.list(); var done := now_.filter(func(g: Dictionary) -> bool: return g.done).size(); var fresh := false; var key := "%d %d %d" % [goals.serial, done, now_.size()]
	var s: String = goals.ui.raised % goals.income() if goals.income() > 0 else str(goals.ui.head); if sub.text != s: sub.text = s
	if key != shown:
		var first := shown == ""; fresh = true; shown = key; var cards: Array[Control] = []; var next: Array[Row] = rows.filter(func(r: Row) -> bool: return now_.any(func(g: Dictionary) -> bool: return g.id == r.t.id))
		for g: Dictionary in now_:
			if next.any(func(r: Row) -> bool: return r.t.id == g.id): continue
			var r := Row.new(); r.setup(goals, g.t); r.collect.connect(func() -> void: take(r.t.id, r.button)); next.append(r)
		var at := next.size() - 1
		for k in done:
			if goals.done(next[k].t): continue
			while not goals.done(next[at].t): at -= 1
			var r := next[k]; next[k] = next[at]; next[at] = r
		cards.assign(next)
		rows = next; var tall := panels.page.y - 62.0 - 12.0 - (16.0 if panels.fixed != Vector2.ZERO else 0.0)
		if Phone.tall_: tall = panels.page.y - 54.0 - (64.0 if done > 1 else 0.0)
		elif Phone.on: tall = panels.page.y - 58.0
		grid.room = tall; bar.custom_minimum_size.y = tall; bar.get_child(0).add_theme_constant_override("margin_right", 10 if grid.need(rows.size()) > tall + 1.0 else 0); grid.put(cards, not first and goals.game.settings.motion)
	var was_all := all.visible; all.visible = done > 1
	if Phone.tall_ and all.visible != was_all:
		var tall := panels.page.y - 54.0 - (64.0 if all.visible else 0.0); grid.room = tall; bar.custom_minimum_size.y = tall; bar.get_child(0).add_theme_constant_override("margin_right", 10 if grid.need(rows.size()) > tall + 1.0 else 0)
	if done > 1 and (fresh or half == 0): all.put(goals.ui.collect_all, goals.reward_text(goals.all_pay(now_.filter(func(g: Dictionary) -> bool: return g.done))), panels.page.x if Phone.tall_ else panels.page.x - (330.0 if not Phone.on else 580.0))
	half = 1 - half; for i in rows.size(): if fresh or i % 2 == half: rows[i].quiet = done > 1; rows[i].show_goal()        # half of them at a time


## The place of every goal: the first ones large and side by side, the rest in rows. When their order changes they slide.
class Board extends PageBits.Tiles:
	const BIG := 164.0; const MOST := 200.0; const LOW := 46.0; const HIGH := 60.0; const HEAD := 42.0
	const P_BIG := 130.0; const P_ROW := 74.0
	var room := 400.0; var large := BIG; var small := LOW; var head := Kit.text(Hud.words.goals.more, Kit.HEAD, Pal.CREAM, "serif")
	func _init() -> void: super(2, 0.0, 12.0); add_child(head); head.visible = false
	func _fit(c: Control) -> void: if is_instance_valid(c) and c in order: _lay(false)
	func lines(n: int) -> int: return ceili(maxi(0, n - GoalsPanel.FIRST) / float(cols))
	## How tall all of it is, with rows and cards as tall as there is room for.
	func need(n: int) -> float:
		if Phone.tall_:
			var top_n := mini(n, GoalsPanel.FIRST); var top_rows := ceili(top_n / float(cols)); var low_rows := lines(n)
			return top_rows * (P_BIG + 10.0) - (10.0 if top_rows > 0 else 0.0) + ((HEAD + low_rows * (P_ROW + 8.0) - 8.0) if low_rows > 0 else 0.0) + 6.0
		var l := lines(n); if l == 0: large = minf(MOST, room); return large
		small = clampf(floorf((room - BIG - HEAD + 8.0) / l) - 8.0, LOW if not Phone.on else 54.0, HIGH); large = clampf(room - HEAD - l * (small + 8.0) + 8.0, BIG, MOST); return large + HEAD + l * (small + 8.0) - 8.0
	func _lay(slide: bool) -> void:
		var n := order.size(); custom_minimum_size.y = need(n); if size.x <= 1.0: return
		if Phone.tall_: _lay_tall(n, slide); return
		var k := clampi(n, 1, GoalsPanel.FIRST); var w := floorf((size.x - gap * (k - 1)) / k); var v := floorf((size.x - gap * (cols - 1)) / cols); head.visible = n > GoalsPanel.FIRST; head.position = Vector2(1, large + 12.0)
		for i in n:
			var c: Row = order[i]; var first := i < GoalsPanel.FIRST; var j := i - GoalsPanel.FIRST; var to := Vector2(i * (w + gap), 0) if first else Vector2((j % cols) * (v + gap), large + HEAD + floorf(j / float(cols)) * (small + 8.0)).round(); var z := Vector2(w, large) if first else Vector2(v, small)
			if c.big != first: c.big = first; c.size = z; c._fit()
			c.size = z
			if c.has_meta("way"): (c.get_meta("way") as Tween).kill(); c.remove_meta("way")
			if slide and not c.has_meta("new") and c.position != to: var t := c.create_tween(); t.tween_property(c, "position", to, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); c.set_meta("way", t)
			else: c.position = to
			c.remove_meta("new")
	## Upright: top goals stack in 1 column (2 on tablets) instead of squeezing 3 side by side.
	func _lay_tall(n: int, slide: bool) -> void:
		var top_n := mini(n, GoalsPanel.FIRST); var top_rows := ceili(top_n / float(cols)); var w := floorf((size.x - gap * (cols - 1)) / cols)
		var more_y := top_rows * (P_BIG + 10.0) - (10.0 if top_rows > 0 else 0.0); head.visible = n > GoalsPanel.FIRST; head.position = Vector2(1, more_y + 12.0)
		for i in n:
			var c: Row = order[i]; var first := i < GoalsPanel.FIRST; var j := i - GoalsPanel.FIRST
			var to := Vector2((i % cols) * (w + gap), floorf(i / float(cols)) * (P_BIG + 10.0)).round() if first else Vector2((j % cols) * (w + gap), more_y + HEAD + floorf(j / float(cols)) * (P_ROW + 8.0)).round()
			var z := Vector2(w, P_BIG if first else P_ROW)
			if c.big != first: c.big = first; c.size = z; c._fit()
			c.size = z
			if c.has_meta("way"): (c.get_meta("way") as Tween).kill(); c.remove_meta("way")
			if slide and not c.has_meta("new") and c.position != to: var t := c.create_tween(); t.tween_property(c, "position", to, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); c.set_meta("way", t)
			else: c.position = to
			c.remove_meta("new")


## One of the two words on top. This one can be turned on and off.
class Tab extends RaidBits.Tab:
	func turn(x: bool) -> void:
		on = x; for n in ["font_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: add_theme_color_override(n, Pal.CREAM if on else Pal.FAINT)
		queue_redraw()


## Take everything at once, and what that is.
class All extends Button:
	var a := ""; var b := ""
	func _init() -> void: Kit.paint(self, "go"); Kit.give(self); size_flags_vertical = SIZE_SHRINK_CENTER; mouse_default_cursor_shape = CURSOR_POINTING_HAND; visible = false
	func put(word: String, pay: String, most: float) -> void:
		var f := Kit.sans(); var cut_pay := pay
		while f.get_string_size(cut_pay, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > most - 32.0 and cut_pay.contains(", "): cut_pay = cut_pay.left(cut_pay.rfind(", "))
		if Phone.tall_: cut_pay = Kit.cut(cut_pay, most - 28.0, 14)
		if word == a and cut_pay == b: return
		a = word; b = cut_pay; custom_minimum_size = Vector2(most if Phone.tall_ else maxf(200.0 if not Phone.on else 150.0, 32.0 + f.get_string_size(b, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x), 56 if Phone.tall_ else 54 if not Phone.on else 44); queue_redraw()
	func _draw() -> void:
		if Phone.tall_: draw_string(Kit.sans(true), Vector2(0, 23), a, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Pal.ON); draw_string(Kit.sans(), Vector2(12, 43), b, HORIZONTAL_ALIGNMENT_CENTER, size.x - 24, 14, Pal.ON_2); return
		if Phone.on: draw_string(Kit.sans(true), Vector2(0, 19), a, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Pal.ON); draw_string(Kit.sans(), Vector2(0, 36), b, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Pal.ON_2); return
		draw_string(Kit.sans(true), Vector2(0, 23), a, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Pal.ON); draw_string(Kit.sans(), Vector2(0, 42), b, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Pal.ON_2)


## What to do, how far you are, and what it pays: as a large card, or as a row.
class Row extends Control:
	signal collect
	const ASK := 104.0
	var goals: Goals; var t: Dictionary; var g := {}; var pay := ""; var button := Kit.button("", "go", 15); var medal: PageBits.Medal; var meter := PageBits.Meter.new(8.0); var shine := 0.0
	var big := false; var quiet := false; var kind := ""        # quiet: there is one button for all, so this one is not bright
	func setup(of: Goals, track: Dictionary) -> void:
		goals = of; t = track; mouse_filter = MOUSE_FILTER_PASS; set_process(false); medal = PageBits.Medal.new(t.id, 60.0); add_child(medal); add_child(meter); meter.motion = goals.game.settings.motion
		button.text = goals.ui.collect; button.pressed.connect(func() -> void: collect.emit()); add_child(button); resized.connect(_fit)
	func left() -> float: return (58.0 if Phone.tall_ else 90.0 if not Phone.on else 72.0) if big else (58.0 if Phone.tall_ else 54.0)
	func _fit() -> void:
		if Phone.tall_:
			var z := 42.0 if big else 36.0; medal.custom_minimum_size = Vector2(z, z); medal.size = medal.custom_minimum_size; medal.position = Vector2(12, 12 if big else (size.y - z) / 2.0).round(); medal.fit(); medal.queue_redraw()
			meter.visible = big or not g.get("done", false); meter.size = Vector2(size.x - 24.0, 10) if big else Vector2(maxf(40.0, size.x - left() - 12.0), 7); meter.position = Vector2(12, 64) if big else Vector2(left(), size.y - 15.0)
			button.size = Vector2(96.0, 44.0); button.position = Vector2(size.x - 108.0, size.y - 52.0 if big else (size.y - 44.0) / 2.0).round(); queue_redraw(); return
		var z := (60.0 if not Phone.on else 46.0) if big else minf(34.0, size.y - 12.0); medal.custom_minimum_size = Vector2(z, z); medal.size = medal.custom_minimum_size; medal.position = Vector2(16, 16) if big else Vector2(11, (size.y - z) / 2.0).round(); medal.fit(); medal.queue_redraw()
		meter.visible = big or not g.get("done", false); meter.size = Vector2(size.x - 32.0, 12) if big else Vector2(_long(), 8); meter.position = Vector2(16, 92) if big else Vector2(left(), size.y - 18.0); var tall := 38.0 if big else 32.0; if Phone.on: tall = 42.0
		button.size = Vector2(ASK, tall); button.position = Vector2(size.x - ASK - (16.0 if big else 8.0), size.y - 16.0 - tall if big else (size.y - tall) / 2.0).round(); queue_redraw()
	static func wide(s: String, z := 14, bold := true) -> float: return Kit.sans(bold).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
	## The bar of a row leaves room for the count beside it.
	func _long() -> float: return maxf(40.0, size.x - left() - 14.0 - (0.0 if g.is_empty() else wide(goals.progress(g), 14, false) + 12.0))
	## The room for what the goal says, and for what it pays.
	func room() -> float: return size.x - left() - 14.0 if big else size.x - left() - (ASK + 18.0 if g.done else wide(pay) + 28.0)
	func pay_room() -> float: return size.x - 32.0 - (ASK + 14.0 if g.done else 0.0) if big else size.x - left() - (ASK + 18.0 if g.done else 14.0)
	func paid() -> String:
		var a := pay.split(", "); if not big or a.size() < 2 or wide(pay, 16) <= pay_room(): return pay
		if a.size() == 2: return "\n".join(a)
		var best := ""; var low := INF
		for i in range(1, a.size()): var x := ", ".join(a.slice(0, i)) + ","; var y := ", ".join(a.slice(i)); var w := maxf(wide(x, 16), wide(y, 16)); if w < low: low = w; best = x + "\n" + y
		return best
	## Whether all of its words have room. dev/goalsclick.gd asks every one of them.
	func fits() -> bool: return wide(g.says, fit(g.says, room(), most())) <= room() and Array(paid().split("\n")).all(func(s: String) -> bool: return wide(s, fit(s, pay_room(), 16 if big else 14)) <= pay_room())
	func most() -> int: return 18 if big else 15
	## How large the letters can be. Every goal there is fits at 14.
	static func fit(says: String, wide_: float, z := 16) -> int:
		while z > 14 and wide(says, z) > wide_: z -= 1
		return z
	func show_goal() -> void:
		var x := goals.goal(t); var p := goals.reward_text(goals.reward(t)); button.visible = x.done; var k := "soft" if quiet else "go"; if k != kind: kind = k; Kit.paint(button, k)
		if p == pay and x.hash() == g.hash(): return
		var other: bool = g.is_empty() or x.goal != g.goal; g = x; pay = p; meter.tint(Pal.EMBER if x.done else Color("7da6ec")); medal.tint(Pal.EMBER if x.done else PageBits.GOLD); _fit(); meter.put(x.share, other)
	func flash() -> void: if goals.game.settings.motion: shine = 1.0; set_process(true); z_index = 1
	func _process(d: float) -> void: shine = maxf(0.0, shine - d / 0.8); queue_redraw(); if shine <= 0.0: set_process(false); z_index = 0
	func _draw() -> void:
		if g.is_empty(): return
		if Phone.tall_: _draw_tall(); return
		var r := Rect2(Vector2.ZERO, size); var way := HORIZONTAL_ALIGNMENT_LEFT; var x := left(); draw_style_box(Kit.level("hot" if g.done and big else "raised" if g.done else "card"), r); var z := fit(g.says, room(), most()); var gold := PageBits.GOLD
		if big:
			if wide(g.says, z) <= room() + 1.0: draw_string(Kit.sans(true), Vector2(x, 41), g.says, way, -1, z, Pal.CREAM)
			else: draw_multiline_string(Kit.sans(true), Vector2(x, 27), g.says, way, room(), 15, 2, Pal.CREAM)        # on a phone the cards are narrow
			draw_string(Kit.sans(true), Vector2(x, 65), goals.progress(g), way, -1, 16, Pal.EMBER if g.done else Color("a9c6f7"))
			var y := size.y - 20.0; var two := paid().split("\n"); var most_ := 16; for s in two: most_ = mini(most_, fit(s, pay_room(), 16))
			if y - 21.0 * two.size() > 117.0: draw_string(Kit.sans(), Vector2(16, y - 21.0 * two.size()), goals.ui.pays, way, -1, 14, Pal.MUTED if g.done else Pal.FAINT)        # with two lines there may be no room for the word
			for i in two.size(): draw_string(Kit.sans(true), Vector2(16, y - 21.0 * (two.size() - 1 - i)), two[i], way, -1, most_, gold)
		else:
			var y := size.y / 2.0; draw_string(Kit.sans(true), Vector2(x, y - 4.0), g.says, way, -1, z, Pal.CREAM)
			if g.done: draw_string(Kit.sans(true), Vector2(x, y + 15.0), pay, way, pay_room(), 14, gold)
			else: draw_string(Kit.sans(true), Vector2(0, y - 4.0), pay, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 14.0, 14, gold); draw_string(Kit.sans(), Vector2(0, size.y - 9.0), goals.progress(g), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 14.0, 14, Pal.MUTED)
		if shine > 0.0: draw_style_box(Kit.flat(Color(1.0, 0.78, 0.38, 0.45 * shine), 8, Color(1.0, 0.88, 0.60, shine)), r)
	func _draw_tall() -> void:
		var r := Rect2(Vector2.ZERO, size); var way := HORIZONTAL_ALIGNMENT_LEFT; var x := left(); var gold := PageBits.GOLD
		draw_style_box(Kit.level("hot" if g.done and big else "raised" if g.done else "card"), r)
		if big:
			var rw := size.x - x - 12.0; var z := fit(g.says, rw, 17); draw_string(Kit.sans(true), Vector2(x, 31), Kit.cut(g.says, rw, z, true), way, -1, z, Pal.CREAM)
			draw_string(Kit.sans(true), Vector2(x, 51), goals.progress(g), way, -1, 14, Pal.EMBER if g.done else Color("a9c6f7"))
			var pw := size.x - (124.0 if g.done else 24.0)
			if wide(pay, 14) <= pw: draw_string(Kit.sans(true), Vector2(12, size.y - 24.0), pay, way, pw, 14, gold)
			else: draw_multiline_string(Kit.sans(true), Vector2(12, size.y - 34.0), pay, way, pw, 14, 2, gold)
		else:
			var w := size.x - x - (116.0 if g.done else 12.0)
			draw_string(Kit.sans(true), Vector2(x, 25), Kit.cut(g.says, w, 15, true), way, -1, 15, Pal.CREAM)
			if g.done: draw_string(Kit.sans(true), Vector2(x, 48), Kit.cut(pay, w, 14, true), way, -1, 14, gold)
			else:
				var prog := goals.progress(g); var pw := wide(prog, 14, false)
				draw_string(Kit.sans(true), Vector2(x, 48), Kit.cut(pay, maxf(40.0, w - pw - 10.0), 14, true), way, -1, 14, gold)
				draw_string(Kit.sans(), Vector2(size.x - 12.0 - pw, 48), prog, way, -1, 14, Pal.MUTED)
		if shine > 0.0: draw_style_box(Kit.flat(Color(1.0, 0.78, 0.38, 0.45 * shine), 8, Color(1.0, 0.88, 0.60, shine)), r)
