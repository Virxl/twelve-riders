class_name AwayPage
## The page after being away: how long, the gold counted up, what waits for you, what your clan did meanwhile, and up to three ways to go on. "Continue" collects what waits.
## All of it fits on one screen, also on a phone. What it says is worked out in play/stats.gd.

const MOST := 4                      # lines in a column

## Adds the page to a panel. a: {hours, supplies}.
static func build(game: Game, p: Panels, a: Dictionary) -> void:
	var w: Dictionary = Stats.data.away; var body := p.body; var win := p.get_window().size / p.get_window().content_scale_factor; var low := win.y < 600.0; var tall := Phone.tall_
	var wide := p.page.x if tall else clampf(win.x - 60.0, 560.0, 680.0) if not Phone.on else clampf(win.x - Phone.edge.x - Phone.edge.z - 60.0, 480.0, 740.0)
	p.custom_minimum_size.x = 0.0 if tall else (wide + 50.0 if not Phone.on else 0.0); body.custom_minimum_size.x = wide if not tall else 0.0; body.add_theme_constant_override("separation", 0)
	if tall:
		_build_tall(game, p, a, wide, win.y); return
	if low: body.add_child(Kit.gap())
	else: var frame := PanelContainer.new(); frame.add_theme_stylebox_override("panel", Kit.flat(Pal.DEEP, 2, Pal.LINE, 1, 1)); frame.add_child(PageBits.Homecoming.new(game, Vector2(wide - 2.0, 132))); body.add_child(Kit.pad(frame, 0, 0, 0, 12))
	# how long, and the gold
	var h := Kit.row(14); var v := Kit.col(-1); v.size_flags_vertical = Control.SIZE_SHRINK_CENTER; v.add_child(Kit.text(game.content.ui.away_title, 28 if not Phone.on else 24, Pal.CREAM, "serif")); v.add_child(Kit.text(Hud.words.away.sub % Perks.about(a.hours * 3600.0), 15, Pal.MUTED)); h.add_child(v); h.add_child(Kit.push()); body.add_child(h)
	v = Kit.col(-3); v.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(v); var sum := Kit.text("+" + Kit.cash(a.supplies), 30 if not Phone.on else 26, Pal.EMBER, "bold"); sum.name = "Sum"; var from := Kit.text(w.gold, 14, Pal.MUTED); v.add_child(sum); v.add_child(from); for l: Label in [sum, from]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if a.hours > game.rules.full_hours + 0.1: body.add_child(Kit.text(w.slow % Perks.about(game.rules.full_hours * 3600.0), 14, Pal.FAINT))
	var parts := Parts.new(game, p, wide); body.add_child(parts); body.add_child(Kit.gap(0, 12 if not low else 8))
	var b := Kit.button(Hud.words.away.next, "go", 17); b.name = "Return"; b.custom_minimum_size.y = 46; b.pressed.connect(func() -> void: p.shut(); p.wants.emit("return", "")); body.add_child(b); p.live.append(parts.refresh)
	if not game.settings.motion: return
	sum.custom_minimum_size.x = sum.get_minimum_size().x; sum.text = "+" + Kit.cash(0.0); var t := sum.create_tween(); t.tween_interval(0.3); t.tween_method(func(x: float) -> void: sum.text = "+" + Kit.cash(x), 0.0, float(a.supplies), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT); t.tween_callback(func() -> void: p.wants.emit("sound", "coin"))


## Upright phone sheet: single column, full width, gold bar never clips at 412 wide.
static func _build_tall(game: Game, p: Panels, a: Dictionary, wide: float, win_y: float) -> void:
	var w: Dictionary = Stats.data.away; var body := p.body; body.add_theme_constant_override("separation", 10)
	if win_y >= 760.0:
		var frame := PanelContainer.new(); frame.add_theme_stylebox_override("panel", Kit.flat(Pal.DEEP, 6, Pal.LINE, 1, 1)); frame.add_child(PageBits.Homecoming.new(game, Vector2(wide - 2.0, 110))); body.add_child(frame)
	var top := Kit.col(0); top.add_child(Kit.text(game.content.ui.away_title, 24, Pal.CREAM, "serif")); top.add_child(Kit.text(Hud.words.away.sub % Perks.about(a.hours * 3600.0), 14, Pal.MUTED)); body.add_child(top)
	var gold_row := Kit.row(8); var from := Kit.text(w.gold, 14, Pal.MUTED); from.size_flags_vertical = Control.SIZE_SHRINK_CENTER; gold_row.add_child(from); gold_row.add_child(Kit.push())
	var sum := Kit.text("+" + Kit.cash(a.supplies), 24, Pal.EMBER, "bold"); sum.name = "Sum"; gold_row.add_child(sum)
	body.add_child(PageBits.box(gold_row, 14, 10))
	if a.hours > game.rules.full_hours + 0.1: body.add_child(Kit.wrap(w.slow % Perks.about(game.rules.full_hours * 3600.0), 14, Pal.FAINT))
	var parts := Parts.new(game, p, wide); body.add_child(parts)
	var b := Kit.button(Hud.words.away.next, "go", 17); b.name = "Return"; b.custom_minimum_size.y = 56; b.pressed.connect(func() -> void: p.shut(); p.wants.emit("return", "")); body.add_child(b); p.live.append(parts.refresh)
	if not game.settings.motion: return
	sum.custom_minimum_size.x = sum.get_minimum_size().x; sum.text = "+" + Kit.cash(0.0); var t := sum.create_tween(); t.tween_interval(0.3); t.tween_method(func(x: float) -> void: sum.text = "+" + Kit.cash(x), 0.0, float(a.supplies), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT); t.tween_callback(func() -> void: p.wants.emit("sound", "coin"))


## What "Continue" collects: [[sign, words, gold], ...].
static func rewards(game: Game) -> Array:
	var w: Dictionary = Hud.words.away; var goals: Goals = game.feature("goals"); var guild: Guild = game.feature("guild"); var out := []; var n := int(game.rules.charges)
	if n > 0 and game.quests_open(): out.append(["jobs", w.quest if n == 1 else w.quests % n, "+" + Kit.num(game.rules.rate() * Rules.JOB_PAYS * game.rules.shift_factor * n)])
	n = goals.ready().size(); if n > 0: out.append(["upgrades", w.goal if n == 1 else w.goals % n, "+" + goals.reward_text(goals.all_pay()).trim_prefix("+").get_slice(", ", 0).trim_suffix(" gold")])
	for chest: bool in [true, false]:
		var l := guild.waiting.filter(func(m: Dictionary) -> bool: return (m.kind == "chest") == chest); n = l.size()
		if n > 0: out.append(["bags" if chest else "gang", w.chest if chest else w.guild_one if n == 1 else w.guild % n, "+" + Kit.num(l.reduce(func(x: float, m: Dictionary) -> float: return x + guild.goal_gold(m.minutes), 0.0))])
	return out


## Everything that can still change while the page is open: online the clan is only known a moment later.
class Parts extends VBoxContainer:
	var game: Game; var p: Panels; var wide := 600.0; var shown := ""; var chests_ := 0
	func _init(g: Game, of: Panels, w: float) -> void: game = g; p = of; wide = w; mouse_filter = MOUSE_FILTER_IGNORE; add_theme_constant_override("separation", 8 if Phone.on else 10); refresh()
	func refresh() -> void:
		var w: Dictionary = Stats.data.away; var s: Stats = game.feature("stats"); var pay := AwayPage.rewards(game); var guild: Guild = game.feature("guild"); var news := s.news(AwayPage.MOST) if guild.has() else []; var ways := s.ways()
		if pay.any(func(x: Array) -> bool: return x[0] == "gang"): news = news.filter(func(x: Array) -> bool: return x[0] != "jobs")        # the finished tasks stand under the rewards
		var key := str([pay.map(func(x: Array) -> String: return x[1]), news, ways.map(func(x: Array) -> String: return x[0] + x[2])]); if key == shown: return
		shown = key; for c in get_children(): remove_child(c); c.queue_free()
		add_child(Kit.gap(0, 2)); var two: BoxContainer = Kit.col(10) if Phone.tall_ else Kit.row(12); add_child(two)
		if not pay.is_empty(): two.add_child(_part(w.waits, w.waits_line, pay))
		if guild.has(): two.add_child(_part(w.guild, "", news if not news.is_empty() else [["gang", w.quiet, ""]]))
		two.visible = two.get_child_count() > 0; if ways.is_empty(): return
		add_child(Kit.text(w.ready, 15, Pal.MUTED)); var row: BoxContainer = Kit.col(8) if Phone.tall_ else Kit.row(10); add_child(row)
		for q: Array in ways: var b := Way.new(q); b.pressed.connect(func() -> void: p.shut(); p.wants.emit("return", q[0])); row.add_child(b)
	func _part(title: String, line: String, rows: Array) -> Control:
		var v := Kit.col(5); var top := Kit.row(8); v.add_child(top); top.add_child(Kit.text(title, 17, Pal.CREAM, "serif"))
		if line != "" and not Phone.tall_: var l := Kit.text(line, 14, Pal.FAINT); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; top.add_child(GuildBits.wide(RaidBits.short(l)))
		for q: Array in rows:
			var h := Kit.row(9); h.add_child(PageBits.Medal.new(q[0], 26.0)); var l := RaidBits.short(Kit.text(q[1], 15)); l.tooltip_text = q[1]; l.mouse_filter = MOUSE_FILTER_PASS; h.add_child(GuildBits.wide(GuildBits.middle(l))); if q[2] != "": h.add_child(GuildBits.middle(Kit.text(q[2], 15, Pal.EMBER, "bold")))
			v.add_child(h)
		if line != "" and Phone.tall_: v.add_child(Kit.wrap(line, 14, Pal.FAINT))
		var b := PageBits.box(v, 14, 9 if not Phone.on else 7); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.size_flags_stretch_ratio = 1.0; b.custom_minimum_size.x = 0.0 if Phone.tall_ else floorf((wide - 12.0) / 2.0); return b


## One way to go on: its sign, what it is, and a line about it.
class Way extends Button:
	var sign_: PageBits.Medal; var a := ""; var b := ""
	func _init(q: Array) -> void:
		name = "Way_" + str(q[0]); a = q[2]; b = q[3]; Kit.paint(self, "soft"); Kit.give(self); custom_minimum_size = Vector2(0, 54); size_flags_horizontal = SIZE_EXPAND_FILL; mouse_default_cursor_shape = CURSOR_POINTING_HAND; tooltip_text = "%s\n%s" % [a, b]
		sign_ = PageBits.Medal.new(q[1], 32.0); sign_.position = Vector2(10, 11); add_child(sign_)
	func _draw() -> void:
		var w := size.x - 50.0 - 8.0
		draw_string(Kit.sans(true), Vector2(50, 24), Kit.cut(a, w, 15, true), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Pal.CREAM); draw_string(Kit.sans(), Vector2(50, 43), Kit.cut(b, w, 14), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Pal.MUTED)
