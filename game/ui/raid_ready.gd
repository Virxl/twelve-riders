class_name RaidReady extends VBoxContainer
## Gathering supplies: the boss that waits, and the three supplies everybody brings together. When all are full the fight starts.

var raid: Raid; var panels: Panels; var hero: RaidBits.Hero; var bar: RaidBits.Track; var num: Label; var cash: Label; var cards: Array[Supply] = []; var quest: Button; var quest_wait: Label; var u: Dictionary = GuildState.data.raid


func _init(r: Raid, p: Panels, room: Vector2, small: bool) -> void:
	raid = r; panels = p; var gap := 12 if not small else 8; add_theme_constant_override("separation", gap); var n := raid.target(); var foot := 48.0 if not small else 40.0; var card := clampf(floorf(room.y * 0.34), (150.0 if not Phone.on else 156.0) if small else 196.0, 236.0); var last := 58.0 if not small else 44.0; var tall := room.y - card - last - gap * 2.0
	if Phone.tall_: _upright(room, n); return
	hero = RaidBits.Hero.new(raid, n, Vector2(room.x, tall), 400.0, foot, RaidBits.people(raid)); add_child(hero); hero.weakness(raid, n); cash = hero.line(Kit.Coin.new(20.0), "", RaidBits.GOLD, 20); if not raid.beaten(n) and not (Phone.on and raid.role() != int(raid.game.me.role)): hero.line(RaidBits.Cup.new(22.0), u.trophy % roundi(Rules.TOOL_BONUS * 100.0), RaidBits.GOLD)
	RaidPanel.kept(raid, hero)
	var l := Kit.row(14); l.mouse_filter = MOUSE_FILTER_IGNORE; l.set_anchors_preset(PRESET_FULL_RECT); hero.band.add_child(l); num = Kit.text("", 19 if not small else 16, Pal.CREAM, "bold"); num.size_flags_vertical = SIZE_SHRINK_CENTER; num.custom_minimum_size.x = 132 if not small else 112; l.add_child(num); bar = RaidBits.Track.new(22.0 if not small else 18.0); bar.thirds = true; l.add_child(bar)
	var h := Kit.row(gap); add_child(h); for b in Raid.BARS: var c := Supply.new(raid, b, card); c.buy.act.connect(_bring.bind(c)); h.add_child(c); cards.append(c)
	_quests(last, small); _live(true); panels.live.append(_live)


func _upright(room: Vector2, n: int) -> void:
	size_flags_vertical = SIZE_EXPAND_FILL; add_theme_constant_override("separation", 8)
	var high := clampf(room.y - 545, 118, 220 if room.x < 640 else 420)
	hero = RaidBits.Hero.new(raid, n, Vector2(room.x, high), 178, 0, RaidBits.people(raid) if high >= 160.0 else []); add_child(hero)        # in a low picture they would stand on the words
	hero.weakness(raid, n); cash = hero.line(Kit.Coin.new(18), "", RaidBits.GOLD)
	if not raid.beaten(n): hero.line(RaidBits.Cup.new(18), u.trophy % roundi(Rules.TOOL_BONUS * 100.0), RaidBits.GOLD)
	if raid.role() != int(raid.game.me.role): add_child(Kit.wrap(u.role_kept, 14, Pal.MUTED))
	var progress := Kit.row(12); add_child(progress); num = Kit.text("", 16, Pal.CREAM, "bold"); progress.add_child(num)
	bar = RaidBits.Track.new(18); bar.thirds = true; progress.add_child(bar)
	var list := Kit.col(9); var scroll := panels._scroll(list, 0); scroll.size_flags_vertical = SIZE_EXPAND_FILL; add_child(scroll)
	for b in Raid.BARS:
		var c := Supply.new(raid, b, 128); c.buy.act.connect(_bring.bind(c)); list.add_child(c); cards.append(c)
	var row := Kit.row(10); add_child(PageBits.box(row, 10, 6)); row.add_child(PageBits.Medal.new("jobs", 32))
	var line := Kit.wrap(u.quests, 15); line.size_flags_vertical = SIZE_SHRINK_CENTER; row.add_child(RaidBits.grow(line))
	quest_wait = Kit.text("", 14, Pal.MUTED); quest_wait.size_flags_vertical = SIZE_SHRINK_CENTER; row.add_child(quest_wait)
	quest = Kit.button("", "soft", 16); quest.custom_minimum_size.y = 50; row.add_child(quest)
	quest.pressed.connect(func() -> void: panels.wants.emit("shifts", null); panels.refresh())
	_live(true); panels.live.append(_live)


func _quests(tall: float, small: bool) -> void:
	var p := PageBits.box(Kit.row(14), 16, 6 if not small else 3); p.custom_minimum_size.y = tall; add_child(p); var h: HBoxContainer = p.get_child(0); h.add_child(PageBits.Medal.new("jobs", 38.0 if not small else 30.0)); var l := RaidBits.grow(Kit.text(u.quests, 16, Pal.CREAM)); l.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(l)
	quest_wait = Kit.text("", 15, Pal.MUTED); quest_wait.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(quest_wait); quest = Kit.button("", "soft", 16); quest.custom_minimum_size = Vector2(170, 38 if not small or Phone.on else 34); quest.size_flags_vertical = SIZE_SHRINK_CENTER; quest.pressed.connect(func() -> void: panels.wants.emit("shifts", null); panels.refresh()); h.add_child(quest)


func _live(first := false) -> void:
	if raid.phase() != "prepare": return
	var x := raid.share(); var g := raid.state(); var all := 0; var mine := 0; for b in Raid.BARS: all += g.part(b); mine += int(g.raid.parts[b].get(raid.guild().link.me, 0))
	RaidBits.say(num, u.gathered % int(x * 100.0)); bar.put(x, first or not raid.game.settings.motion, minf(1.0, mine / maxf(1.0, all))); hero.pic.put(x); var n := raid.target(); RaidBits.say(cash, u.gives % [Kit.cash(RaidBits.gold(raid, n)), int(GuildState.boss(n).renown)]); for c in cards: c.live(first)
	var r := raid.game.rules; var many := int(r.charges); quest.visible = many > 0; quest_wait.visible = many < 1; quest.text = u.quest_do if many == 1 else u.quest_many % many; if many < 1: RaidBits.say(quest_wait, u.quest_wait % Game.span(ceilf((1.0 - fmod(r.charges, 1.0)) * Rules.JOB_HERE / raid.game.job_speed())))


func _bring(c: Supply) -> void:
	raid.game.touch(); if not raid.can_supply(c.b): return
	var had := raid.state().part(c.b); panels.wants.emit("supply", c.b); if raid.phase() != "prepare": panels.refresh(); return        # the last one: the fight begins
	var now := raid.state().part(c.b); if now > had: c.pop(now - had); if raid.game.settings.motion: bar.flash = 1.0
	if raid.supply_full(c.b): panels.wants.emit("sound", "goal")
	panels.refresh()


## One of the three supplies: how much there is, who brought it, and the button that brings more.
class Supply extends PanelContainer:
	var raid: Raid; var b := 0; var small := false; var thumb: Thumb; var num: Label; var track: RaidBits.Track; var from: HBoxContainer; var buy: RaidBits.Buy; var full: Control; var glow := 0.0; var was := false; var who := []
	func _init(r: Raid, bar: int, tall: float) -> void:
		raid = r; b = bar; small = tall < 180.0; custom_minimum_size = Vector2(0, tall); RaidBits.grow(self); mouse_filter = MOUSE_FILTER_PASS; var w: Dictionary = GuildState.data.supplies[b]; var u: Dictionary = RaidBits.u; var own: bool = raid.role() == b; var y := 13 if not small else 8
		var v := Kit.col(0); add_child(Kit.pad(v, 14, y, 14, y)); var h := Kit.row(12); v.add_child(h)
		var frame := PanelContainer.new(); frame.add_theme_stylebox_override("panel", Kit.flat(Color("111829"), 5, RaidBits.EDGE, 1, 1)); thumb = Thumb.new(w.pic, Vector2(84, 63) if not small else Vector2(56, 42)); thumb.radius = 4.0; frame.add_child(thumb); h.add_child(frame)
		var t := RaidBits.grow(Kit.col(1)); t.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(t); var top := Kit.row(6); t.add_child(top); top.add_child(RaidBits.grow(Kit.text(w.name, 20 if not small else 17, Pal.CREAM, "bold"))); num = Kit.text("", 22 if not small else 18, Pal.CREAM, "bold"); top.add_child(num)
		var times := int(GuildState.num.supply_own); t.add_child(RaidBits.short(Kit.text(u.my_class % times if own else u.own_class % [w["class"], times], 14, Pal.BEST if own else Pal.MUTED, "bold" if own else "sans")))
		v.add_child(PageBits.down()); track = RaidBits.Track.new(16.0 if not small else 12.0); v.add_child(track); v.add_child(Kit.gap(0, 5 if not small else 3)); from = Kit.row(8); from.custom_minimum_size.y = 28 if not small else 22; v.add_child(from); v.add_child(PageBits.down())
		var place := Control.new(); place.custom_minimum_size.y = 48 if not small else 38 if not Phone.on else 42; v.add_child(place); buy = RaidBits.Buy.new(place.custom_minimum_size.y); buy.set_anchors_preset(PRESET_FULL_RECT); place.add_child(buy)
		if Phone.tall_:
			place.custom_minimum_size.y = 46; buy.custom_minimum_size.y = 46
			var pair := Kit.row(10); v.add_child(pair); from.reparent(pair, false); place.reparent(pair, false)
			from.size_flags_vertical = SIZE_SHRINK_CENTER; place.size_flags_horizontal = SIZE_EXPAND_FILL
			from.add_theme_constant_override("separation", 4); place.custom_minimum_size.x = 200
		full = Kit.row(9); full.alignment = BoxContainer.ALIGNMENT_CENTER; full.set_anchors_preset(PRESET_FULL_RECT); full.resized.connect(func() -> void: full.pivot_offset = full.size / 2); full.add_child(RaidBoard.tick()); var l := Kit.text(u.full, 18, Pal.GOOD, "bold"); l.size_flags_vertical = SIZE_SHRINK_CENTER; full.add_child(l); place.add_child(full); PageBits.through(self); mouse_filter = MOUSE_FILTER_PASS
	func _look() -> void: var s := PageBits.lit(0, 0, (Pal.CARD if not was else Color("1d3337")).lerp(Color("4a5a88"), glow * 0.45), (Pal.LINE if not was else Color("5f9a6a")).lerp(Color("ffe2a0"), glow)); add_theme_stylebox_override("panel", s)
	func live(first := false) -> void:
		var g := raid.state(); var need := int(g.raid.need); var x := g.part(b); var mine := int(g.raid.parts[b].get(raid.guild().link.me, 0)); var u: Dictionary = RaidBits.u; var now: bool = first or not raid.game.settings.motion; var ok := x >= need
		RaidBits.say(num, "%d / %d" % [x, need]); track.put(x / float(need), now, minf(1.0, mine / maxf(1.0, x))); var by := RaidBits.ranked(g.raid.parts[b], g); if by != who or first: who = by; _from(by, mine, g)
		if ok != was or first:
			was = ok; buy.visible = not ok; full.visible = ok; num.add_theme_color_override("font_color", Pal.GOOD if ok else Pal.CREAM); _look(); if ok and not now: full.scale = Vector2.ONE * 0.5; full.create_tween().tween_property(full, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var cost := raid.supply_price(b); buy.put(u.bring % mini(raid.supply_count(b), maxi(1, need - x)), Kit.cost(cost), raid.can_supply(b), raid.game.rules.bank / maxf(cost, 0.01))
	## Who brought what: you in words, the others with their faces.
	func _from(by: Array, mine: int, g: GuildState) -> void:
		for c in from.get_children(): from.remove_child(c); c.queue_free()
		var one := g.members.size() < 2; var u: Dictionary = RaidBits.u; var l := Kit.text(u.you_brought % mine if one else u.you % mine, 15, RaidBits.MINE if mine > 0 else Pal.MUTED, "bold"); l.size_flags_vertical = SIZE_SHRINK_CENTER; from.add_child(l); if one: return
		var others := by.filter(func(q: Array) -> bool: return q[0] != raid.guild().link.me); var room := 1 if Phone.tall_ else 3
		for q: Array in others.slice(0, room): from.add_child(Kit.Face.new(RaidBits.person(raid, q[0]), 26.0 if not small else 22.0)); var k := Kit.text(str(int(q[1])), 14, Pal.MUTED, "bold"); k.size_flags_vertical = SIZE_SHRINK_CENTER; from.add_child(k)
		if others.size() > room: var m := Kit.text("+%d" % (others.size() - room), 14, Pal.MUTED); m.size_flags_vertical = SIZE_SHRINK_CENTER; from.add_child(m)
		tooltip_text = "\n".join(by.map(func(q: Array) -> String: return "%s: %d" % [g.members[q[0]].name, int(q[1])]))
	## What was just brought: the card lights up, and the number rises from the bar.
	func pop(count: int) -> void:
		if not raid.game.settings.motion: return
		track.flash = 1.0; glow = 1.0; num.pivot_offset = num.size * Vector2(1.0, 0.5); num.scale = Vector2.ONE * 1.28; num.create_tween().tween_property(num, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		thumb.pivot_offset = thumb.size / 2; thumb.scale = Vector2.ONE * 1.09; thumb.create_tween().tween_property(thumb, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var l := RaidBits.shade(Kit.text("+%d" % count, 24, Color("ffe2ac"), "bold")); track.add_child(l); l.position = Vector2(clampf(track.size.x * track.to - 12.0, 0.0, track.size.x - 50.0), -26); var t := l.create_tween().set_parallel(); t.tween_property(l, "position:y", -58.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT); t.tween_property(l, "modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); t.chain().tween_callback(l.queue_free)
	func _process(d: float) -> void:
		if glow > 0.0: glow = maxf(0.0, glow - d * 2.6); _look()
		thumb.hot = maxf(glow, 0.6 if buy.can and buy.is_hovered() and not was else 0.0)
