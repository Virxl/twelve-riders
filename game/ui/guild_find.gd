class_name GuildFind extends HBoxContainer
## The first thing you see without a clan: the clans of other players, a field to search them, and beside it who has invited you, whom you have asked and whom you have blocked.
## Everything here comes from the link. Without online play there is nothing, and the page says so and leads to a clan of your own.

var page: GuildPage; var guild: Guild; var link: GuildLink; var u: Dictionary; var field: LineEdit; var owes: VBoxContainer; var hold: VBoxContainer; var side: VBoxContainer; var was := ""; var found: Array = []; var asked_for := false; var z := Vector2.ZERO


func setup(p: GuildPage, room: Vector2) -> void:
	page = p; guild = p.guild; link = guild.link; u = p.u; z = room; add_theme_constant_override("separation", 12); custom_minimum_size.y = z.y; var w := clampf(z.x * 0.29, 270.0, 360.0); var v := Kit.col(10); v.custom_minimum_size.x = z.x - w - 12.0; add_child(v)
	var h := Kit.row(8); v.add_child(h); field = GuildBits.field(int(GuildState.num.name_length), u.find_field, 16, 42.0); field.text = GuildPage.typed.get("find", ""); field.text_changed.connect(func(x: String) -> void: GuildPage.keep("find", x)); field.text_submitted.connect(func(_s: String) -> void:
		if Phone.tall_: field.release_focus()
		look()); h.add_child(field); var b := Kit.button(u.find_go, "soft", 16); b.custom_minimum_size = Vector2(110, Phone.tall(42.0)); b.pressed.connect(look); h.add_child(b); owes = Kit.col(0); v.add_child(owes); hold = Kit.col(8); hold.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(hold)
	side = Kit.col(12)
	if Phone.tall_:
		custom_minimum_size.y = 0; v.custom_minimum_size.x = 0; GuildBits.wide(v); v.add_child(side); v.move_child(side, hold.get_index())
		b.custom_minimum_size = Vector2(100, 48)
	else: side.custom_minimum_size.x = w; add_child(side)
	link.changed.connect(_more); look()


func look() -> void: found = link.search(GuildState.clean(field.text)); was = ""; if is_inside_tree(): refresh()
func _more() -> void: if is_inside_tree() and not is_queued_for_deletion(): look.call_deferred()
func refresh(_first := false) -> void:
	var calls := guild.invitations(); var mine := link.requests(); var s := str([found, calls, mine, link.online(), guild.waiting.size(), guild.muted]); if s == was: return
	was = s; for v: Control in [owes, hold, side]: for c in v.get_children(): v.remove_child(c); c.queue_free()
	if not guild.waiting.is_empty(): _owed()
	if found.is_empty(): _none()
	else:
		var v := Kit.col(8); hold.add_child(GuildBits.scroll(page.panels, v)); var asked := mine.map(func(c: Dictionary) -> String: return c.id)
		for c: Dictionary in found: v.add_child(Clan.new(self, c, c.id in asked))
		if link.online():        # what to do if none of them is right
			var h := Kit.row(12); hold.add_child(GuildBits.pane(h, 14, 7)); h.add_child(GuildBits.middle(GuildBits.wide(Kit.wrap(u.find_fit, 14, Pal.CREAM)))); var b := Kit.button(u.create, "soft", 15); b.custom_minimum_size.y = Phone.tall(34.0); b.pressed.connect(page.turn.bind("create")); h.add_child(GuildBits.middle(b))
	if Phone.tall_: _shortcuts(calls, mine); return
	_list(u.invites, u.invites_none, calls, true); _list(u.requests, u.requests_none, mine, false)
	if guild.muted.is_empty(): return
	var v := Kit.col(6); var box := GuildBits.pane(v, 14, 9); side.add_child(box); v.add_child(Kit.text(u.blocked, 16, Pal.CREAM, "bold")); var list := Kit.col(4); var tall := GuildBits.scroll(page.panels, list); tall.size_flags_vertical = SIZE_FILL; tall.custom_minimum_size.y = 34.0 * mini(2, guild.muted.size()); v.add_child(tall)
	for x: String in guild.muted: var h := Kit.row(8); list.add_child(h); h.add_child(GuildBits.middle(GuildBits.wide(RaidBits.short(Kit.text(guild.muted[x], 14, Pal.MUTED))))); var b := Kit.button(u.unblock, "soft", 14); b.custom_minimum_size.y = Phone.tall(28.0); b.pressed.connect(func() -> void: guild.mute(x, false); refresh()); h.add_child(b)


func _shortcuts(calls: Array, mine: Array) -> void:
	side.visible = not (calls.is_empty() and mine.is_empty() and guild.muted.is_empty())
	if not side.visible: return
	var row := Kit.row(8); side.add_child(PageBits.Strip.new(row))
	for k: String in ["invites", "requests", "blocked"]:
		var n: int = calls.size() if k == "invites" else mine.size() if k == "requests" else guild.muted.size()
		if n == 0: continue
		var b := Kit.button("%s  %d" % [u[k], n]); b.custom_minimum_size.y = 46; row.add_child(b)
		b.pressed.connect(func() -> void: page.sheet(u[k], _details.bind(k)))


func _details(v: VBoxContainer, pop: Panels, k: String) -> void:
	if k == "blocked":
		for x: String in guild.muted:
			var h := Kit.row(8); v.add_child(h); h.add_child(GuildBits.middle(GuildBits.wide(RaidBits.short(Kit.text(guild.muted[x], 15)))))
			var b := Kit.button(u.unblock); b.custom_minimum_size.y = 46; b.pressed.connect(func() -> void: pop.shut(); guild.mute(x, false); refresh()); h.add_child(b)
	else:
		_entries(v, guild.invitations() if k == "invites" else link.requests(), k == "invites")
		for b: Button in v.find_children("*", "Button", true, false): b.pressed.connect(pop.shut)


## What the last clan still owed you.
func _owed() -> void:
	var h := Kit.row(12); var box := GuildBits.pane(h, 14, 8); owes.add_child(box); h.add_child(PageBits.Medal.new("bags", 34.0)); h.add_child(GuildBits.middle(GuildBits.wide(GuildBits.pair(RaidBits.short(Kit.text(u.left, 15, Pal.CREAM, "bold")), Kit.text("+" + Kit.cash(guild.waits()), 14, Pal.GOOD)))))
	var b := Kit.button(u.collect, "go", 15); b.custom_minimum_size = Vector2(112, Phone.tall(36.0)); b.pressed.connect(func() -> void: page.panels.wants.emit("guild_collect", null); refresh(); if Phone.tall_: Phone.buzz("good")); h.add_child(GuildBits.middle(b))


## Nothing to show: why, and what you can do now.
func _none() -> void:
	if Phone.tall_: _empty(); return
	var wall := GuildForm.Wall.new(Vector2(10, 10)); wall.size_flags_vertical = SIZE_EXPAND_FILL; hold.add_child(wall); var v := Kit.col(8); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.set_anchors_and_offsets_preset(PRESET_FULL_RECT); v.offset_left = 30; v.offset_right = -30; wall.add_child(v); var on := link.online(); var g := page.game.me; var tall := z.y < 430.0
	v.add_child(GuildCrest.new(Vector2(50, 72) if Phone.on else Vector2(70, 100) if tall else Vector2(104, 150), GuildCrest.COLOURS[0], [2, 3, 0][clampi(g.role, 0, 2)], page.motion())); v.add_child(Kit.gap(0, 2)); v.add_child(PageBits.centred(RaidBits.shade(Kit.text((u.find_nobody if GuildState.clean(field.text) == "" else u.find_none) if on else u.find_lost_title if link is OnlineGuild else u.find_offline_title, 26, Pal.CREAM, "serif")))); if not on: v.add_child(PageBits.centred(RaidBits.shade(Kit.wrap(u.find_lost if link is OnlineGuild else u.find_offline, 16)))); v.add_child(PageBits.centred(RaidBits.shade(Kit.wrap(u.find_nobody_sub if on else u.find_offline_sub, 15, Pal.MUTED))))
	v.add_child(Kit.gap(0, 6)); var b := Kit.button(u.find_create, "go", 18); b.custom_minimum_size = Vector2(260, 48); b.size_flags_horizontal = SIZE_SHRINK_CENTER; b.pressed.connect(page.turn.bind("create")); v.add_child(b)


func _empty() -> void:
	var wall := GuildForm.Wall.new(Vector2(0, 0)); wall.size_flags_vertical = SIZE_EXPAND_FILL; hold.add_child(wall)
	var v := Kit.col(10); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.size_flags_vertical = SIZE_EXPAND_FILL
	var scroll := GuildBits.scroll(page.panels, v); wall.add_child(scroll); scroll.set_anchors_and_offsets_preset(PRESET_FULL_RECT); scroll.offset_left = 22; scroll.offset_right = -12; scroll.offset_top = 12; scroll.offset_bottom = -12; (scroll.get_child(0) as Control).size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(GuildCrest.new(Vector2(84, 120), GuildCrest.COLOURS[0], [2, 3, 0][clampi(page.game.me.role, 0, 2)], page.motion()))
	var on := link.online(); var title: String = (u.find_nobody if GuildState.clean(field.text) == "" else u.find_none) if on else u.find_lost_title if link is OnlineGuild else u.find_offline_title
	v.add_child(PageBits.centred(RaidBits.shade(Kit.wrap(title, 23, Pal.CREAM, "serif"))))
	if not on: v.add_child(PageBits.centred(RaidBits.shade(Kit.wrap(u.find_lost if link is OnlineGuild else u.find_offline, 16))))
	v.add_child(PageBits.centred(RaidBits.shade(Kit.wrap(u.find_nobody_sub if on else u.find_offline_sub, 15, Pal.MUTED))))
	var b := Kit.button(u.find_create, "go", 18); b.custom_minimum_size.y = 56; b.pressed.connect(page.turn.bind("create")); hold.add_child(b)


func _list(title: String, none: String, all: Array, call_: bool) -> void:
	var v := Kit.col(8); var box := GuildBits.pane(v, 14, 11); box.size_flags_vertical = SIZE_EXPAND_FILL; side.add_child(box); v.add_child(Kit.text(title, 16, Pal.CREAM, "bold")); if all.is_empty(): v.add_child(Kit.wrap(none, 14, Pal.FAINT)); return
	var list := Kit.col(10); v.add_child(GuildBits.scroll(page.panels, list))
	_entries(list, all, call_)


func _entries(list: VBoxContainer, all: Array, call_: bool) -> void:
	for c: Dictionary in all:
		var h := Kit.row(10); list.add_child(h); h.add_child(GuildCrest.new(Vector2(28, 40), int(c.colour), int(c.crest), false, str(c.get("pattern", "")))); h.add_child(GuildBits.wide(GuildBits.pair(RaidBits.short(Kit.text(c.name, 15, Pal.CREAM, "bold")), RaidBits.short(Kit.text(u.invited_by % c.get("by", "") if call_ else u.asked, 14, Pal.MUTED)))))
		if not call_: _small(h, u.take_back, "soft", "cancel", c.id); continue
		h = Kit.row(8); list.add_child(h); for q: Array in [[u.refuse, "soft", "refuse"], [u.take, "go", "join"]]: GuildBits.wide(_small(h, q[0], q[1], q[2], c.id))
		if str(c.get("by_id", "")) != "": var b := Kit.button(u.block, "quiet", 14); b.custom_minimum_size.y = Phone.tall(32.0); b.tooltip_text = u.block_tip % c.by; b.pressed.connect(func() -> void: guild.mute(c.by_id, true, c.by); refresh()); h.add_child(GuildBits.middle(b))
func _small(to: Control, s: String, kind: String, op: String, id: String) -> Button: var b := Kit.button(s, kind, 14); b.custom_minimum_size.y = Phone.tall(32.0); GuildBits.middle(b); b.pressed.connect(ask.bind(op, id)); to.add_child(b); return b
func ask(op: String, id: String) -> void:
	page.ask(op, {id = id}); if page.guild.has(): page.refresh()
	else: look()


## When somebody of it last played, from the card: says it, and in which color. An older server does not know.
static func lately(c: Dictionary) -> Array:
	var u := GuildBits.words(); if not c.has("ago"): return ["", Pal.MUTED]
	var d := int(GuildState._n(c.ago) / 86400.0); return [u.find_on, Pal.GOOD] if GuildState._n(c.get("on")) > 0.0 else [u.find_today, Pal.GOOD] if d < 1 else [u.find_day, Pal.CREAM] if d == 1 else [u.find_days % d, Pal.CREAM if d < 7 else Pal.MUTED] if d < 14 else [u.find_quiet % d, GuildBits.BAD]


## One clan: its banner, how large it is, what it says about itself, and the button to join.
class Clan extends PanelContainer:
	func _init(of: GuildFind, c: Dictionary, asked: bool) -> void:
		var u := of.u; add_theme_stylebox_override("panel", PageBits.lit(12, 8)); mouse_filter = MOUSE_FILTER_PASS; var all := Kit.col(6); all.mouse_filter = MOUSE_FILTER_PASS; add_child(all); var h := Kit.row(14); h.mouse_filter = MOUSE_FILTER_PASS; all.add_child(h); h.add_child(GuildCrest.new(Vector2(42, 60), int(c.colour), int(c.crest), false, str(c.get("pattern", "")))); var v := Kit.col(0); h.add_child(GuildBits.middle(GuildBits.wide(v))); var entry := str(c.entry) if str(c.entry) in GuildState.ENTRY else "closed"
		var top := Kit.row(12); v.add_child(top); var n := RaidBits.short(Kit.text(c.name, 18, Pal.CREAM, "serif")); top.add_child(GuildMarks.Name.new(n, c.get("medals"))); var a: Container = Kit.row(12)
		if Phone.on: a = HFlowContainer.new(); a.add_theme_constant_override("h_separation", 12); a.add_theme_constant_override("v_separation", 0)        # with large text it takes a second line
		v.add_child(a); a.add_child(Kit.text(u.level % int(c.level), 14, GuildBits.YOU, "bold")); a.add_child(Kit.text(u.count % [int(c.members), int(c.get("room", GuildState.num.members))], 14, Pal.CREAM)); a.add_child(Kit.text(u.find_doors[entry], 14, Pal.GOOD if entry == "open" else Pal.MUTED))
		var when := GuildFind.lately(c); if when[0] != "": (a if Phone.tall_ else top).add_child(GuildBits.middle(Kit.text(when[0], 14, when[1])))
		if str(c.get("about", "")) != "": v.add_child(Kit.wrap(c.about, 14, Pal.MUTED) if Phone.tall_ else RaidBits.short(Kit.text(c.about, 14, Pal.MUTED)))
		if Phone.tall_:
			h = Kit.row(8); all.add_child(h)
			if of.link.can("report"):
				var report := Kit.button(u.report, "quiet"); report.custom_minimum_size.y = 46; h.add_child(report); report.pressed.connect(GuildReport.sheet.bind(of.page, "clan", c.id, c.name))
			h.add_child(Kit.push())
		elif of.link.can("report"):        # only while the mouse is on the clan
			if not Phone.on: a.add_child(Kit.push())
			var b := Kit.button(u.report, "quiet", 14); b.add_theme_stylebox_override("normal", Kit.flat(Color(0, 0, 0, 0), 5, Color.TRANSPARENT, 8, 0)); b.add_theme_stylebox_override("hover", Kit.flat(Color(0.75, 0.84, 1.0, 0.09), 5, Color.TRANSPARENT, 8, 0)); b.mouse_filter = MOUSE_FILTER_PASS; b.modulate.a = 0.0 if not Phone.on else 0.8; a.add_child(b); if not Phone.on: mouse_entered.connect(func() -> void: b.modulate.a = 1.0); mouse_exited.connect(func() -> void: b.modulate.a = 0.0)
			b.pressed.connect(func() -> void: if all.get_child_count() == 1: var r := GuildReport.new(of.page, "clan", c.id); all.add_child(r); r.closed.connect(r.queue_free))
		if float(c.get("barred", 0.0)) > 0.0:
			var l := Kit.text(u.find_barred % Game.span(float(c.barred)), 14, Pal.MUTED); l.tooltip_text = GuildState.data.why.barred; l.mouse_filter = MOUSE_FILTER_PASS; h.add_child(GuildBits.middle(l)); if Phone.on: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 120.0; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			return
		var full: bool = int(c.members) >= int(c.get("room", GuildState.num.members)); if entry == "closed" and not asked: return
		if asked:
			var l := Kit.text(u.asked, 14, Pal.MUTED); h.add_child(GuildBits.middle(l)); if Phone.on: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 84.0; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			of._small(h, u.take_back, "soft", "cancel", c.id).custom_minimum_size = Vector2(112, Phone.tall(38.0)); return
		var b := of._small(h, u.find_full if full else u.join if entry == "open" else u.ask, "wait" if full else "go" if entry == "open" else "soft", "join" if entry == "open" else "ask", c.id); b.custom_minimum_size = Vector2(112, Phone.tall(38.0)); b.disabled = full
