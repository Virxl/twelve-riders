class_name GuildHome extends HBoxContainer
## The first tab of the Clan page, everything about the clan at a glance: this week's raid, the three clan tasks, the notice, the weekly chest and what has happened lately.

const GAP := 12.0
const RAID_LEAST := 132.0            # so high is the raid at least, or its button lies over the name of the boss. With large words on a phone the page scrolls for it
var page: GuildPage; var u: Dictionary; var raid: RaidBlock; var cards: Array[Task] = []; var more: Button; var notice: Notice; var chest: Chest; var log_: GuildLog


func setup(p: GuildPage, z: Vector2) -> void:
	page = p; u = p.u; add_theme_constant_override("separation", int(GAP)); var side := clampf(z.x * 0.31, 290.0, 400.0); var w := z.x - side - GAP; var low := clampf((z.y - 26.0 - GAP) * 0.34, 150.0, 160.0); var head := 26.0; if Phone.on: head = 34.0; low = clampf(z.y * 0.38, 114.0, 160.0)
	if Phone.tall_: _upright(p, z); return
	var to: Container = self; var need := RAID_LEAST + low + head + GAP
	if z.y < need: custom_minimum_size.y = z.y; w -= 10.0; to = Kit.row(int(GAP)); add_child(GuildBits.scroll(p.panels, to)); z.y = need
	var v := Kit.col(0); v.custom_minimum_size = Vector2(w, z.y); to.add_child(v)
	raid = RaidBlock.new(p, Vector2(w, z.y - low - head - GAP)); v.add_child(raid); v.add_child(Kit.gap(0, int(GAP) - 4))
	var h := Kit.row(8); h.custom_minimum_size.y = head; h.tooltip_text = u.goal_tip; v.add_child(h); h.add_child(GuildBits.middle(Kit.text(u.tasks, Kit.HEAD, Pal.CREAM, "serif"))); h.add_child(Kit.push()); more = Kit.button("", "pay", 14); more.custom_minimum_size.y = head; for s in ["normal", "hover", "pressed"]: more.add_theme_stylebox_override(s, Kit.body("pay", s).pad(12, 1))
	more.pressed.connect(collect); h.add_child(more); v.add_child(Kit.gap(0, 4)); var row := Kit.row(10); v.add_child(row)
	for i in int(GuildState.num.goals_at_once): var c := Task.new(self, i, Vector2(floorf((w - 20.0) / 3.0), low)); cards.append(c); row.add_child(c)
	v = Kit.col(int(GAP)); v.custom_minimum_size = Vector2(side, z.y); to.add_child(v); notice = Notice.new(p); v.add_child(notice); chest = Chest.new(p); v.add_child(chest); log_ = GuildLog.new(p, u.lately, u.quiet); var box := GuildBits.pane(log_, 14, 9); box.add_theme_stylebox_override("panel", Kit.level("off", 14, 9)); box.size_flags_vertical = SIZE_EXPAND_FILL; box.clip_contents = true; v.add_child(box)


func _upright(p: GuildPage, z: Vector2) -> void:
	var v := Kit.col(9); add_child(GuildBits.scroll(p.panels, v)); p.head.reparent(v, false)
	raid = RaidBlock.new(p, Vector2(z.x - 20, 208)); v.add_child(raid)
	var h := Kit.row(8); h.tooltip_text = u.goal_tip; v.add_child(h); h.add_child(Kit.text(u.tasks, Kit.HEAD, Pal.CREAM, "serif")); h.add_child(Kit.push()); p.coins(h)
	more = Kit.button("", "pay", 15); more.custom_minimum_size.y = 52; more.pressed.connect(collect); v.add_child(more)
	for i in int(GuildState.num.goals_at_once):
		var c := Task.new(self, i, Vector2(0, 84)); cards.append(c); v.add_child(c)
	chest = Chest.new(p); v.add_child(chest); notice = Notice.new(p); v.add_child(notice)
	log_ = GuildLog.new(p, u.lately, u.quiet); v.add_child(GuildBits.pane(log_))


func collect() -> void:
	page.panels.wants.emit("guild_collect", null); page.refresh()
	if Phone.tall_: Phone.buzz("good")
func refresh(first := false) -> void:
	raid.refresh(first); notice.refresh(); chest.refresh(first); log_.refresh(first); var shown := 0
	for c in cards: c.refresh(first); shown += int(c.pays.visible)
	var n := page.guild.waiting.size() - shown; more.visible = n > 0
	if n > 0: var sum: float = page.guild.waiting.reduce(func(x: float, m: Dictionary) -> float: return x + page.guild.goal_gold(m.minutes), 0.0); var s := "%s: +%s" % [u.waiting if n == 1 else u.waiting_many % n, Kit.cash(sum)]; if more.text != s: more.text = s
## Where a task is done.
static func lead(p: GuildPage, kind: String) -> void:
	match kind:
		"donate": p.turn("hall")
		"supply", "hit": p.panels.wants.emit("page", "raid")
		"upgrade": p.panels.wants.emit("page", "yard")
		"craft": p.panels.wants.emit("page", "gear")
		"goal": p.panels.wants.emit("page", "goals")


## This week's raid: the boss, how far it is, what you have given, and the way there.
class RaidBlock extends Control:
	var page: GuildPage; var raid: Raid; var was := ""; var bars: Array = []; var line: Label; var gave: Label; var left: Label; var boost: Label; var go: Button; var blood: Blood; var high := 0.0; var wide := 0.0
	func _init(p: GuildPage, z: Vector2) -> void: page = p; raid = p.game.feature("raid"); wide = z.x; high = floorf(z.y); custom_minimum_size = Vector2(z.x, high); clip_contents = true; mouse_filter = MOUSE_FILTER_PASS
	func _phase(g: GuildState) -> String: return str(g.raid.stage) if not g.raid.is_empty() else "pick" if g.next_raid(page.guild.now()) <= 0.0 else "wait" if g.raid_won() else "off"        # off: it was called off
	func _build(g: GuildState, how: String) -> void:
		for c in get_children(): remove_child(c); c.queue_free()
		bars.clear(); blood = null; var u := page.u; var n := int(g.last_raid.get("n", 0)) if how == "wait" else raid.target(); var tight := high < 190.0 or Phone.tall_; var w := page.game.week_info(n); var foot := 38.0 if how == "prepare" else 26.0 if how == "fight" else 0.0; var low := 44.0 if how in ["prepare", "fight"] else 0.0
		var pic := RaidPic.new(w, n, Vector2(wide, high), how == "wait", false, wide * 0.38, foot, RaidBits.people(raid), false); pic.lit = how != "wait"; pic.moves = page.motion(); add_child(pic); pic.set_anchors_preset(PRESET_FULL_RECT); pic.put(1.0)
		var v := Kit.col(1 if tight else 3); v.position = Vector2(16, 9 if tight else 13); v.custom_minimum_size.x = wide * 0.5; v.mouse_filter = MOUSE_FILTER_IGNORE; add_child(v); if high >= 175.0 or not Phone.on: v.add_child(RaidBits.shade(Kit.text(u.raid, 15, GuildBits.YOU, "bold")))
		v.add_child(RaidBits.shade(Kit.text(u.raid_won % w.tower if how == "wait" else w.tower, 24 if tight else 36, Pal.CREAM, "serif")))
		line = RaidBits.shade(Kit.text("", 15 if tight else 16, Pal.CREAM, "bold")); v.add_child(line); gave = RaidBits.shade(Kit.text("", 14, Pal.CREAM)); v.add_child(gave); boost = RaidBits.shade(Kit.text("", 14, Pal.GOOD, "bold")); v.add_child(boost)
		left = Kit.text("", 14, Pal.CREAM); left.add_theme_stylebox_override("normal", Kit.flat(Color(Pal.DEEP, 0.84), 6, Color.TRANSPARENT, 9, 2)); add_child(left); left.grow_horizontal = GROW_DIRECTION_BEGIN; left.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT); left.offset_right = -10; left.offset_top = 10
		var may := g.may_start(page.me(), page.guild.now()); go = Kit.button({pick = u.raid_pick_go if may else u.raid_see, prepare = u.raid_supplies_go, fight = u.raid_fight_go, wait = u.raid_won_go, off = u.raid_see}[how], "go" if how in ["prepare", "fight"] or (how == "pick" and may) else "soft", 17); add_child(go); go.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT); go.offset_left = 16; go.offset_right = 206; go.offset_bottom = -(14 if not Phone.on or low == 0.0 else 4) - low; go.offset_top = go.offset_bottom - (46 if not tight else 40 if not Phone.on else 44); go.pressed.connect(func() -> void: page.panels.wants.emit("page", "raid"))
		if Phone.tall_: go.offset_top = go.offset_bottom - 52; v.add_theme_constant_override("separation", 0)
		if low > 0.0:
			var h := Kit.row(12); add_child(h); h.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); h.offset_left = 14; h.offset_right = -14; h.offset_top = -38; h.offset_bottom = -11
			if how == "fight": blood = Blood.new(); GuildBits.wide(blood); h.add_child(blood)
			else: for b in GuildState.BARS: var x := GuildBits.Shares.new(24.0); GuildBits.wide(x); h.add_child(x); bars.append(x)
			if Phone.tall_: h.add_theme_constant_override("separation", 5)
		var rim := Control.new(); rim.set_anchors_preset(PRESET_FULL_RECT); rim.mouse_filter = MOUSE_FILTER_IGNORE; add_child(rim); rim.draw.connect(_rim.bind(rim)); move_child(rim, 1)
	## Dark towards the edges, so that the light falls on the boss.
	func _rim(rim: Control) -> void:
		var z := rim.size; var e := Color(0.02, 0.03, 0.09, 0.62); var n := Color(e, 0.0)
		for q: Array in [[Vector2(0, z.y), z, z - Vector2(0, 74), Vector2(0, z.y - 74)], [Vector2(z.x, 0), z, z - Vector2(110, 0), Vector2(z.x - 110, 0)], [Vector2.ZERO, Vector2(z.x, 0), Vector2(z.x, 44), Vector2(0, 44)]]: rim.draw_polygon(PackedVector2Array(q), PackedColorArray([e, e, n, n]))
		var s := Kit.flat(Color(0, 0, 0, 0), 8, Pal.GOLD); s.draw_center = false; rim.draw_style_box(s, Rect2(Vector2.ZERO, z))
	func refresh(first := false) -> void:
		var g := page.guild.state(); var how := _phase(g); var key := str([how, g.raid.get("n", raid.target()), g.may_start(page.me(), page.guild.now()), RaidBits.people(raid).size()]); var fresh := key != was; if fresh: was = key; _build(g, how)
		var u := page.u; var now := page.guild.now(); var x := ""; var mine := g.gave(page.me()); var full: bool = high >= 170.0
		match how:
			"pick": x = u.raid_pick if g.may_start(page.me(), page.guild.now()) else u.raid_pick_wait
			"wait": x = u.raid_won_sub % Perks.about(g.next_raid(now)); mine = g.last_raid.get("gave", {}).get(page.me(), mine)
			"off": x = GuildState.data.raid.next_in % Perks.about(g.next_raid(now))
			"prepare":
				x = u.raid_supplies; var need := float(g.raid.need); for b in GuildState.BARS: var own := int(g.raid.parts[b].get(page.me(), 0)); var all := g.part(b); (bars[b] as GuildBits.Shares).put(own / need, (all - own) / need, "%s  %d / %d" % [GuildState.data.supplies[b].name, all, int(need)], first or fresh or not page.motion())
			"fight": x = u.raid_fight; blood.put(float(g.raid.hp) / float(g.raid.most), u.raid_health % ceili(100.0 * float(g.raid.hp) / float(g.raid.most)))
		GuildBits.say(line, x); left.visible = how not in ["wait", "off"]; GuildBits.say(left, u.raid_left % Perks.about(GuildState.week_left(now))); var did: bool = int(mine.supplies) + int(mine.attacks) > 0; gave.visible = did or how == "fight"; var n := raid.hits() if how == "fight" else 0
		GuildBits.say(gave, (u.raid_hit if n == 1 else u.raid_hits % n if n > 0 else u.raid_hits_none % Game.span(ceilf(raid.next_hit()))) if how == "fight" and (n > 0 or not did or not full) else u.raid_you % [mine.supplies, mine.attacks]); boost.visible = g.raid_bonus() > 0.0; GuildBits.say(boost, u.raid_boost % roundi(g.raid_bonus() * 100.0)); if Phone.tall_:
			line.visible = how not in ["prepare", "fight"]; gave.visible = gave.visible or how == "prepare"
		elif Phone.on and high < 210.0: gave.visible = false; boost.visible = boost.visible and high >= 175.0; line.visible = high >= 160.0 or how in ["pick", "wait", "off"]


## The health of the boss.
class Blood extends Control:
	var v := 1.0; var says := ""
	func _init() -> void: custom_minimum_size.y = 27; mouse_filter = MOUSE_FILTER_IGNORE
	func put(x: float, s: String) -> void: x = snappedf(x, 0.001); if x != v or s != says: v = x; says = s; queue_redraw()
	func _draw() -> void:
		draw_style_box(Kit.flat(Color(Pal.INK, 0.86), 7, Color("c79a45")), Rect2(Vector2.ZERO, size)); var w := size.x - 6.0; if v > 0.0: draw_style_box(Kit.flat(Color("c23a3f"), 4), Rect2(3, 3, maxf(4.0, w * v), size.y - 6)); draw_rect(Rect2(5, 4, maxf(0.0, w * v - 4), (size.y - 6) * 0.34), Color(1, 1, 1, 0.18))
		var f := Kit.sans(true); draw_string_outline(f, Vector2(0, size.y / 2 + 5), says, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, 5, Color("1a0a10", 0.85)); draw_string(f, Vector2(0, size.y / 2 + 5), says, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Pal.CREAM)


## One clan task: what to do, how far everybody is, what it gives each helper and the clan, and the way to it. When it is done, the reward.
class Task extends PanelContainer:
	var flat := false; var tab: GuildHome; var i := 0; var z := Vector2.ZERO; var kind := ""; var says: Label; var bar: GuildBits.Shares; var gold: Label; var token: Label; var bonus: Label; var pays: Button; var go: Button; var over: Label; var medal: PageBits.Medal; var version := -1; var fits := ""
	func _init(of: GuildHome, n: int, size_: Vector2) -> void: tab = of; i = n; z = size_; custom_minimum_size = z; mouse_filter = MOUSE_FILTER_PASS; clip_contents = true; flat = z.y < 148.0        # no room for what else it gives: that is in the tip
	func _build(g: Dictionary) -> void:        # three places, always at the same height: what to do, the bar or the button, the reward
		for c in get_children(): remove_child(c); c.queue_free()
		if Phone.tall_: _upright(g); return
		fits = ""; kind = g.kind; var u := tab.u; add_theme_stylebox_override("panel", Kit.level("card", 12, 9 if not flat else 6)); var v := Kit.col(0); add_child(v); var h := Kit.row(9); h.custom_minimum_size.y = 40; v.add_child(h); medal = PageBits.Medal.new(GuildState.data.goals[kind].icon, 32.0); h.add_child(medal); says = Kit.wrap("", 15, Pal.CREAM, "bold"); says.add_theme_constant_override("line_spacing", -3); h.add_child(GuildBits.middle(says))
		v.add_child(PageBits.down()); var place := Control.new(); place.custom_minimum_size.y = 30 if not Phone.on else 36; v.add_child(place); bar = GuildBits.Shares.new(18.0); place.add_child(bar); bar.set_anchors_and_offsets_preset(PRESET_HCENTER_WIDE); bar.offset_top = -9; bar.offset_bottom = 9
		pays = Kit.button(u.collect, "pay", 15); for s in ["normal", "hover", "pressed"]: pays.add_theme_stylebox_override(s, Kit.body("pay", s).pad(12, 1))
		pays.pressed.connect(tab.collect); over = Kit.text("", 14, Pal.MUTED); over.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; for c: Control in [pays, over]: place.add_child(c); c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		v.add_child(PageBits.down()); h = Kit.row(5); h.custom_minimum_size.y = 22; v.add_child(h); h.add_child(Kit.Coin.new(16)); gold = Kit.text("", 15, GuildBits.YOU, "bold"); h.add_child(gold); h.add_child(Kit.gap(4)); h.add_child(GuildBits.Token.new(16)); token = Kit.text("", 15, GuildBits.COIN, "bold"); h.add_child(token); h.add_child(Kit.push())
		go = Kit.link(u.goal_go.get(kind, "")); for s in ["normal", "hover", "pressed"]: go.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		go.size_flags_vertical = SIZE_SHRINK_CENTER; go.pressed.connect(func() -> void: GuildHome.lead(tab.page, kind)); h.add_child(go)
		bonus = Kit.wrap("", 14, Pal.GOOD); bonus.add_theme_constant_override("line_spacing", -3); bonus.custom_minimum_size.y = 38; v.add_child(bonus); bonus.visible = not flat; PageBits.through(v)
	func _upright(g: Dictionary) -> void:
		kind = g.kind; flat = false; var u := tab.u; add_theme_stylebox_override("panel", Kit.level("card", 11, 8))
		var v := Kit.col(4); add_child(v); var h := Kit.row(7); v.add_child(h)
		medal = PageBits.Medal.new(GuildState.data.goals[kind].icon, 32.0); h.add_child(medal)
		says = Kit.wrap("", 15, Pal.CREAM, "bold"); h.add_child(GuildBits.middle(says))
		h.add_child(Kit.Coin.new(16)); gold = Kit.text("", 15, GuildBits.YOU, "bold"); h.add_child(GuildBits.middle(gold))
		h.add_child(GuildBits.Token.new(16)); token = Kit.text("", 15, GuildBits.COIN, "bold"); h.add_child(GuildBits.middle(token))
		h = Kit.row(10); v.add_child(h); var info := Kit.col(4); h.add_child(GuildBits.middle(GuildBits.wide(info)))
		bar = GuildBits.Shares.new(19); info.add_child(bar); over = Kit.wrap("", 14, Pal.MUTED); info.add_child(over)
		bonus = Kit.wrap("", 14, Pal.GOOD); info.add_child(bonus)
		pays = Kit.button(u.collect, "pay", 15); pays.pressed.connect(tab.collect)
		go = Kit.button(u.goal_go_short if u.goal_go.has(kind) else "", "soft", 15); go.tooltip_text = u.goal_go.get(kind, ""); go.pressed.connect(func() -> void: GuildHome.lead(tab.page, kind))
		for b: Button in [pays, go]: b.custom_minimum_size = Vector2(90, 46); h.add_child(GuildBits.middle(b))
		PageBits.through(v)
	## Next to large numbers there is only room for a short word. A card that asks for more than its place would push the page off the screen.
	func _short() -> void:
		var key := "%s %s %s" % [kind, gold.text, token.text]; if key == fits or not go.visible: return
		fits = key; go.text = tab.u.goal_go.get(kind, ""); if go.text == "": return
		go.tooltip_text = go.text; if get_combined_minimum_size().x > z.x: go.text = tab.u.goal_go_short
	func refresh(first := false) -> void:
		_fill(first); if go and not Phone.tall_: _short()
	func _fill(first: bool) -> void:
		var p := tab.page; var s := p.guild.state(); if i >= s.goals.size(): return
		var g: Dictionary = s.goals[i]; var fresh: bool = g.kind != kind; if fresh: _build(g)
		var u := tab.u; var done: bool = g.done > 0.0; var due := done and p.guild.waiting.any(func(m: Dictionary) -> bool: return m.kind == kind and absf(float(m.at) - float(g.done)) < 2.0); GuildBits.say(gold, Kit.num(p.guild.goal_gold())); pays.visible = due; over.visible = not due and (done or go.text == ""); go.visible = not done and go.text != ""; bar.visible = not done
		if done and not due: GuildBits.say(over, u.goal_next % Game.span(ceilf(maxf(0.0, float(GuildState.num.goal_rest) - (p.guild.now() - float(g.done))))))
		elif not done: GuildBits.say(over, "")
		if Phone.tall_: over.visible = done and not due
		if version == s.version and not fresh and not first: return
		version = s.version; var n := float(g.need); var mine := int(g.by.get(p.me(), 0)); var all := GuildState.total(g.by); GuildBits.say(says, GuildState.data.goals[kind].says % int(n) if not done else str(u.goal_done)); bar.put(mine / n, (all - mine) / n, u.of % [all, int(n)], fresh or first or not p.motion()); var num := GuildState.num; var k: String = g.bonus; GuildBits.say(token, "%d" % (int(num.coins.goal) + (int(num.bonus.coins) if k == "coins" else 0)))
		GuildBits.say(bonus, "" if k == "" else GuildState.data.bonus[k] % (int(num.bonus.supplies) * (int(s.raid.size) if not s.raid.is_empty() else s.recent(p.guild.now())) if k == "supplies" else int(num.bonus[k]))); medal.tint(Pal.GOOD if done else PageBits.GOLD); modulate = Color(0.84, 0.86, 0.93) if done and not due else Color.WHITE
		if Phone.tall_: bonus.visible = bonus.text != ""
		var who: Array = g.by.keys().filter(func(x: String) -> bool: return s.members.has(x)); who.sort_custom(func(a: String, b: String) -> bool: return int(g.by[a]) > int(g.by[b])); tooltip_text = "%s\n%s\n%s" % [GuildState.data.goals[kind].says % int(n), u.goal_tip, (bonus.text + "\n" if flat and bonus.text != "" else "") + (u.nobody if who.is_empty() else u.helped + "\n" + "\n".join(who.slice(0, 8).map(func(x: String) -> String: return "%s: %s" % [u.you if x == p.me() else s.members[x].name, Kit.num(int(g.by[x]))])))]


## What the leader or an officer wants everybody to know. They can change it right here.
class Notice extends PanelContainer:
	var page: GuildPage; var was := "-"; var writing := false; var field: LineEdit; var by: Label
	func _init(p: GuildPage) -> void: page = p; add_theme_stylebox_override("panel", Kit.level("off", 14, 9)); mouse_filter = MOUSE_FILTER_PASS
	func _build(g: GuildState, may: bool) -> void:
		for c in get_children(): remove_child(c); c.queue_free()
		var u := page.u; by = null; visible = may or not g.notice.is_empty(); var v := Kit.col(3); add_child(v)
		if writing:
			field = GuildBits.field(int(GuildState.num.notice), u.notice_hint, 15, 36.0); field.text = g.notice.get("text", ""); v.add_child(field); v.add_child(Kit.gap(0, 3)); var h := Kit.row(8); v.add_child(h); h.add_child(Kit.push())
			for q: Array in [[u.cancel, "soft", func() -> void: _write(false)], [u.save, "go", _save]]: var b := Kit.button(q[0], q[1], 14); b.custom_minimum_size = Vector2(80, Phone.tall(32.0)); b.pressed.connect(q[2]); h.add_child(b)
			field.text_submitted.connect(func(_s: String) -> void: _save()); field.grab_focus.call_deferred(); field.set_deferred("caret_column", field.text.length()); return
		var h := Kit.row(8); v.add_child(h); h.add_child(GuildBits.middle(Kit.text(u.notice, 14, Pal.MUTED, "bold"))); if not g.notice.is_empty(): by = RaidBits.short(Kit.text("", 14, Pal.MUTED)); h.add_child(GuildBits.middle(GuildBits.wide(by)))
		else: h.add_child(Kit.push())
		if may: var b := Kit.link(u.notice_change if not g.notice.is_empty() else u.notice_write); b.size_flags_horizontal = SIZE_SHRINK_END; b.pressed.connect(_write.bind(true)); h.add_child(b)
		if Phone.tall_ and may: (h.get_child(-1) as Button).custom_minimum_size.y = 46
		if not g.notice.is_empty():
			var t := Kit.wrap(g.notice.text, 15, Pal.CREAM)
			if not Phone.tall_: t.max_lines_visible = 4 if not Phone.on else 2; t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			t.tooltip_text = g.notice.text; t.mouse_filter = MOUSE_FILTER_PASS; v.add_child(t)
	func _write(on: bool) -> void:
		if not Phone.tall_: writing = on; was = "-"; refresh(); return
		page.sheet(page.u.notice, func(v: VBoxContainer, pop: Panels) -> void:
			var error := Kit.wrap("", 14, GuildBits.BAD); error.hide(); v.add_child(error)
			var h := Kit.row(10); v.add_child(h); field = GuildBits.field(int(GuildState.num.notice), page.u.notice_hint, 16, 54); field.text = page.guild.state().notice.get("text", ""); h.add_child(field)
			var yes := Kit.button(page.u.save, "go", 16); yes.custom_minimum_size = Vector2(90, 54); h.add_child(yes)
			var no := Kit.button(page.u.cancel, "quiet"); no.custom_minimum_size.y = 46; no.pressed.connect(pop.shut); v.add_child(no)
			var save := func(_s := "") -> void:
				if page.ask("edit", {notice = field.text}): pop.shut()
				else: error.text = page.told.text; error.show()
			yes.pressed.connect(save); field.text_submitted.connect(save); field.grab_focus.call_deferred(); field.set_deferred("caret_column", field.text.length()))
	func _save() -> void: if page.ask("edit", {notice = field.text}): _write(false)
	func refresh() -> void:
		var g := page.guild.state(); var may := g.officer(page.me()); if not may: writing = false
		var key := str([g.notice, may, writing]); if key != was and not (writing and was != "-" and field and is_instance_valid(field)): was = key; _build(g, may)
		if by: GuildBits.say(by, page.u.notice_by % [g.notice.name, GuildBits.ago(g.notice.at, page.guild.now()).to_lower()])


## The weekly chest: the chest itself, how far it is to the next one, and the button when one waits.
class Chest extends PanelContainer:
	var page: GuildPage; var count: Label; var line: Label; var open_: Button; var road: Road; var pic: Box
	func _init(p: GuildPage) -> void:
		page = p; var u := p.u; add_theme_stylebox_override("panel", Kit.level("card", 12, 10)); mouse_filter = MOUSE_FILTER_PASS; var all := Kit.row(12); add_child(all); pic = Box.new(); all.add_child(pic); var v := GuildBits.wide(Kit.col(3)); all.add_child(v); var h := Kit.row(8); v.add_child(h); h.add_child(Kit.text(u.chest, 17, Pal.CREAM, "serif")); h.add_child(Kit.push()); count = GuildBits.middle(Kit.text("", 14, Pal.MUTED, "bold")); h.add_child(count)
		road = Road.new(p); v.add_child(road); var foot := Kit.col(0); foot.custom_minimum_size.y = 34; foot.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(foot); line = Kit.wrap("", 14, Pal.MUTED); line.add_theme_constant_override("line_spacing", -3); foot.add_child(line); open_ = Kit.button(u.chest_open, "pay", 15); open_.custom_minimum_size.y = 50.0 if Phone.tall_ else Phone.tall(32.0, 38.0); open_.pressed.connect(func() -> void: if page.ask("chest"): page.panels.wants.emit("sound", "bag"); page.refresh()); foot.add_child(open_)
	func refresh(first := false) -> void:
		var g := page.guild.state(); var u := page.u; var steps: Array = GuildState.num.chest; var n := int(g.chest.n); var due := g.chests(page.me()); var last := int(steps[-1].need); GuildBits.say(count, u.chest_count % [mini(n, last), last]); open_.visible = due > 0; line.visible = due < 1; road.put(n, g.chest_steps(), due, first or not page.motion()); pic.put(due > 0, g.chest_steps() >= steps.size() and due < 1)
		GuildBits.say(line, u.chest_sub if g.chest_steps() < steps.size() or due > 0 else "%s. %s" % [u.chest_all, u.chest_new])


## The chest, large: dull while it fills, in the light when it can be opened, with the lid up when all of it is taken.
class Box extends Control:
	var due := false; var empty := false
	func _init() -> void: custom_minimum_size = Vector2(88, 0); mouse_filter = MOUSE_FILTER_IGNORE; clip_contents = true; resized.connect(queue_redraw)
	func put(d: bool, e: bool) -> void: if d != due or e != empty: due = d; empty = e; queue_redraw()
	func _draw() -> void:
		draw_style_box(Kit.level("inset"), Rect2(Vector2.ZERO, size)); var m := size / 2 + Vector2(0, 4); var c := Color.WHITE if due else Color(0.80, 0.84, 0.96)
		if due: PrestigePage.rays(self, m, minf(size.x, size.y) * 0.62, 0.12, 0.26)
		draw_texture_rect(Pal.glow_tex(), Rect2(m + Vector2(-40, 14), Vector2(80, 20)), false, Color(0, 0, 0.03, 0.9)); var wood := Color("9c5f2e") * c; var dark := Color("5c3318") * c; var gold := Color("f0bf55") * c; var k := m + Vector2(-30, -26)
		draw_style_box(Kit.flat(wood.darkened(0.12), 3, dark), Rect2(k + Vector2(0, 20), Vector2(60, 28)))
		for y: float in [29.0, 38.5]: draw_rect(Rect2(k + Vector2(2, y), Vector2(56, 1.2)), Color(dark, 0.8))
		if empty: draw_style_box(Kit.flat(Color("2b1709"), 3, dark), Rect2(k + Vector2(2, 12), Vector2(56, 10))); var up := Kit.flat(wood, 7, dark); up.corner_radius_bottom_left = 1; up.corner_radius_bottom_right = 1; draw_style_box(up, Rect2(k + Vector2(0, -1), Vector2(60, 14)))
		else: var lid := Kit.flat(wood.lightened(0.10), 11, dark); lid.corner_radius_bottom_left = 1; lid.corner_radius_bottom_right = 1; draw_style_box(lid, Rect2(k, Vector2(60, 21))); draw_rect(Rect2(k + Vector2(9, 3), Vector2(42, 2)), Color(1, 0.9, 0.7, 0.28 * c.r))
		for x: float in [6.0, 48.0]: draw_rect(Rect2(k + Vector2(x, 1), Vector2(6, 46)), gold.darkened(0.10)); draw_rect(Rect2(k + Vector2(x, 1), Vector2(1.6, 46)), gold.lightened(0.35))
		draw_rect(Rect2(k + Vector2(0, 19), Vector2(60, 3.4)), gold.darkened(0.05)); draw_style_box(Kit.flat(gold.lightened(0.12), 3, dark), Rect2(k + Vector2(23, 15), Vector2(14, 15))); draw_circle(k + Vector2(30, 21), 2.2, dark, true, -1, true); draw_rect(Rect2(k + Vector2(29.2, 21), Vector2(1.6, 5)), dark)


class Road extends Control:
	var page: GuildPage; var n := 0.0; var to := 0.0; var got := 0; var due := 0
	func _init(p: GuildPage) -> void: page = p; custom_minimum_size.y = 38; mouse_filter = MOUSE_FILTER_PASS; set_process(false)
	func put(x: int, steps: int, wait: int, now: bool) -> void:
		if x == to and steps == got and wait == due and not now: return
		to = x; got = steps; due = wait; if now: n = x
		set_process(page.motion() and n != to); queue_redraw()
	func _process(d: float) -> void: n = lerpf(n, to, 1.0 - exp(-d * 6.0)); if absf(n - to) < 0.02: n = to; set_process(false)
	func _notification(what: int) -> void: if what == NOTIFICATION_PROCESS: queue_redraw()
	func _at(k: int) -> float: return (size.x - 10.0) * float(GuildState.num.chest[k].need) / float(GuildState.num.chest[-1].need)
	func _get_tooltip(at: Vector2) -> String:
		var k := 0; for i in GuildState.num.chest.size(): if absf(at.x - _at(i)) < absf(at.x - _at(k)): k = i
		var c: Dictionary = GuildState.num.chest[k]; return page.u.chest_tip % [k + 1, int(c.need), int(GuildState.num.chest_raid), Kit.cash(page.guild.goal_gold(c.minutes)), int(c.mats), int(c.coins)]
	func _draw() -> void:
		var last := float(GuildState.num.chest[-1].need); var y := 11.0; PageBits.bar(self, Rect2(0, y - 4, size.x, 8), (minf(n, last) / last) * (size.x - 10.0) / size.x if n < last else 1.0, GuildBits.YOU)
		for k in GuildState.num.chest.size():
			var m := Vector2(_at(k), y); var full: bool = k < got; var wait: bool = full and k >= got - due; var c := Pal.EMBER if wait else Pal.GOOD if full else Color("7f8cb4"); draw_circle(m, 9.0, Pal.INK, true, -1, true); draw_circle(m, 7.5, c if full else Pal.CARD, true, -1, true); draw_arc(m, 7.5, 0, TAU, 28, c, 1.6, true)
			if full: draw_polyline(PackedVector2Array([m + Vector2(-3.4, 0.2), m + Vector2(-0.8, 2.8), m + Vector2(3.8, -2.8)]), Pal.INK, 1.8, true)
			var t := str(int(GuildState.num.chest[k].need)); draw_string(Kit.sans(true), Vector2(m.x - 20, 34), t, HORIZONTAL_ALIGNMENT_CENTER, 40, 14, c if full else Pal.MUTED)
