class_name GuildChat extends HBoxContainer
## The tab Chat of the Clan page: the last messages with what has happened between them, a field to write in, and beside them who is here and whom you have blocked.
## Every message is plain text in a Label, so nothing in it is ever read as formatting.

var online: Button
var page: GuildPage; var guild: Guild; var u: Dictionary; var list: VBoxContainer; var hold: ScrollContainer; var field: LineEdit; var send_: Button; var side: VBoxContainer; var empty: Label; var rows := {}; var version := -1; var minute := -1; var was := ""; var follow := true; var wide := 0.0; var quick := false; var bar: HBoxContainer; var hush: PanelContainer; var hush_says: Label


func setup(p: GuildPage, z: Vector2) -> void:
	page = p; guild = p.guild; u = p.u; add_theme_constant_override("separation", 12); custom_minimum_size.y = z.y; var w := clampf(z.x * 0.25, 230.0, 320.0); wide = z.x - w - 12.0; var v := Kit.col(8); v.custom_minimum_size.x = wide; add_child(v)
	if Phone.tall_:
		custom_minimum_size.y = 0; v.custom_minimum_size.x = 0; GuildBits.wide(v)
		online = Kit.button("", "soft", 15); online.custom_minimum_size.y = 46; online.pressed.connect(_people); v.add_child(online)
	list = Kit.col(0); var inner := Kit.col(8); inner.add_child(PageBits.down()); inner.size_flags_vertical = SIZE_EXPAND_FILL; empty = PageBits.centred(Kit.wrap("", 15, Pal.FAINT)); inner.add_child(empty); inner.add_child(list); hold = GuildBits.scroll(page.panels, inner); (hold.get_child(0) as Control).size_flags_vertical = SIZE_EXPAND_FILL
	var box := GuildBits.pane(hold, 12, 8); box.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(box); hold.get_v_scroll_bar().changed.connect(func() -> void: if follow: hold.scroll_vertical = int(hold.get_v_scroll_bar().max_value))
	hold.get_v_scroll_bar().value_changed.connect(func(x: float) -> void: var b := hold.get_v_scroll_bar(); follow = x >= b.max_value - b.page - 30.0)
	hush_says = PageBits.centred(Kit.wrap("", 15, GuildBits.BAD)); hush = GuildBits.pane(hush_says, 12, 9); hush.visible = false; v.add_child(hush)
	var h := Kit.row(8); bar = h; v.add_child(h); field = GuildBits.field(int(GuildState.num.text), u.chat_hint, 16, 42.0); field.keep_editing_on_text_submit = true; field.text_submitted.connect(func(_s: String) -> void: _send()); h.add_child(field); send_ = Kit.button(u.chat_send, "wait", 16); send_.custom_minimum_size = Vector2(110, Phone.tall(42.0)); send_.pressed.connect(_send); h.add_child(send_); field.text = GuildPage.typed.get("say", ""); field.text_changed.connect(func(_s: String) -> void: _paint()); _paint()
	if Phone.tall_: send_.custom_minimum_size = Vector2(88, 52); return
	side = Kit.col(8); var q := GuildBits.pane(side, 14, 10); q.custom_minimum_size.x = w; q.clip_contents = true; add_child(q)


func _people() -> void:
	page.sheet(u.chat_here, func(v: VBoxContainer, _pop: Panels) -> void:
		side = Kit.col(8); v.add_child(side); _side(guild.state(), _here(guild.state())))


func _paint() -> void: GuildPage.keep("say", field.text); var ok := GuildState.plain(field.text, 200) != ""; if ok != quick: quick = ok; Kit.paint(send_, "go" if ok else "wait")
func _send() -> void:
	if GuildState.plain(field.text, 200) == "": field.grab_focus(); return
	follow = true; if page.ask("say", {text = field.text}): field.text = ""; _paint(); page.refresh()
	field.grab_focus()


func refresh(first := false) -> void:
	guild.read(); var g := guild.state(); var no: Array = guild.hushed(); bar.visible = no[0] == ""; hush.visible = no[0] != ""; if no[0] != "": GuildBits.say(hush_says, u.chat_quiet[no[0]] % Game.span(no[1]))
	var at := int(page.guild.now() / 20.0); if g.version == version and at == minute and not first: return
	version = g.version; minute = at; var keep := {}; var i := 0; var before := {}; var all := guild.messages(); var talk := all.any(func(e: Dictionary) -> bool: return e.what == GuildState.SAY); empty.visible = not talk or page.alone(); GuildBits.say(empty, (u.chat_alone_on if guild.link.online() else u.chat_alone) if page.alone() else u.chat_empty)
	for e: Dictionary in all:
		var id := int(e.id); var joined: bool = not before.is_empty() and before.what == GuildState.SAY and e.what == GuildState.SAY and before.who == e.who and float(e.at) - float(before.at) < 300.0; var key := "%d %s %d" % [id, joined, [e.what, e.who, e.name, e.rank, e.text].hash()]        # several in a row by the same person stand under one name
		var r: Row = rows.get(key); if r == null: r = Row.new(self, e, joined); list.add_child(r)
		keep[key] = r; r.put(e); if r.get_index() != i: list.move_child(r, i)
		i += 1; before = e
	for key: String in rows: if not keep.has(key): list.remove_child(rows[key]); rows[key].queue_free()
	rows = keep; var here := _here(g); var s := str([here, guild.muted]); if s != was:
		was = s
		if Phone.tall_: online.text = "%s   %d" % [u.chat_here, here.size()] + ("     ·     %s   %d" % [u.blocked, guild.muted.size()] if not guild.muted.is_empty() else "")
		if not Phone.tall_ or (is_instance_valid(side) and side.is_visible_in_tree()): _side(g, here)
func _here(g: GuildState) -> Array: var now := page.guild.now(); var all: Array = g.members.keys().filter(func(x: String) -> bool: return x == page.me() or now - float(g.members[x].seen) < 180.0); all.sort_custom(func(a: String, b: String) -> bool: return a == page.me() or (b != page.me() and str(g.members[a].name).naturalnocasecmp_to(g.members[b].name) < 0)); return all
func _side(g: GuildState, here: Array) -> void:
	for c in side.get_children(): side.remove_child(c); c.queue_free()
	var h := Kit.row(8); side.add_child(h); h.add_child(Kit.text(u.chat_here, 16, Pal.CREAM, "bold")); h.add_child(Kit.push()); h.add_child(Kit.text("%d" % here.size(), 16, Pal.GOOD, "bold")); var v := Kit.col(10 if Phone.tall_ else 8); side.add_child(v if Phone.tall_ else GuildBits.scroll(page.panels, v)); if Phone.tall_: h.hide()
	for x: String in here: var m: Dictionary = g.members[x]; var r := Kit.row(9); r.add_child(GuildBits.face_of(guild, x, 32.0)); var n := RaidBits.short(Kit.text(m.name, 15, GuildBits.YOU if x == page.me() else Pal.CREAM)); r.add_child(GuildBits.middle(GuildBits.wide(n))); v.add_child(r)
	if guild.muted.is_empty(): return
	v.add_child(Kit.gap(0, 4)); v.add_child(Kit.text(u.blocked, 15, Pal.MUTED, "bold")); for x: String in guild.muted: var r := Kit.row(8); r.add_child(GuildBits.middle(GuildBits.wide(RaidBits.short(Kit.text(guild.muted[x], 14, Pal.MUTED))))); var b := Kit.button(u.unblock, "soft", 14); b.custom_minimum_size.y = Phone.tall(28.0); b.pressed.connect(_mute.bind(x, false)); r.add_child(b); v.add_child(r)
func _mute(x: String, on: bool) -> void: guild.mute(x, on); version = -1; refresh()


## One message, or one line about something that has happened. While the mouse is on it a button leads to what you can do about it, which then stands below it.
class Row extends PanelContainer:
	var tab: GuildChat; var when: Label; var does: HBoxContainer; var id := 0; var over := false; var who := ""; var name_ := ""; var under: VBoxContainer; var more: Control
	func _init(of: GuildChat, e: Dictionary, joined: bool) -> void:
		tab = of; id = int(e.id); who = e.who; name_ = e.name; mouse_filter = MOUSE_FILTER_PASS; add_theme_stylebox_override("panel", Kit.flat(Color(0, 0, 0, 0), 6, Color.TRANSPARENT, 8, 1 if joined else 4)); var u := of.u; var g := of.guild.state(); when = Kit.text("", 14, Pal.FAINT)
		if e.what != GuildState.SAY:
			var h := Kit.row(10); h.alignment = BoxContainer.ALIGNMENT_CENTER; add_child(h); var l := Kit.text(GuildLog.line(of.page, e), 14, Pal.GOOD if e.what in ["won", "level", "chest"] else Pal.MUTED); h.add_child(l); h.add_child(when)
			if Phone.tall_: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; GuildBits.wide(l); GuildBits.middle(when); h.custom_minimum_size.y = 32; GuildBits.middle(l)
			return
		var h := Kit.row(10); add_child(h); var m: Dictionary = g.members.get(e.who, {}); if joined: h.add_child(Kit.gap(36)); when.visible = false
		else: var f := GuildBits.face_of(of.guild, e.who, 36.0); f.size_flags_vertical = SIZE_SHRINK_BEGIN; h.add_child(f)
		var v := Kit.col(0); h.add_child(GuildBits.middle(GuildBits.wide(v)))
		if not joined:
			var a := Kit.row(8); v.add_child(a); a.add_child(Kit.text(e.name, 15, GuildBits.YOU if e.who == of.page.me() else GuildBits.COIN, "bold"))
			if Phone.tall_: GuildBits.wide(RaidBits.short(a.get_child(0)))
			var t := GuildBits.tag(e.rank); if t: a.add_child(t)
			var s := GuildBits.title(m); if s != "": (v if Phone.tall_ else a).add_child(GuildBits.middle(Kit.text(s, 14, Pal.MUTED)))
			a.add_child(GuildBits.middle(when))
		var says := Kit.wrap(e.text, 15, Pal.CREAM); says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(says); does = Kit.row(4); does.size_flags_vertical = SIZE_SHRINK_BEGIN; does.modulate.a = 0.0 if not Phone.on else 0.8; h.add_child(does); var mine: bool = e.who == of.page.me()
		under = v
		if Phone.tall_:
			var b := Kit.button("···", "quiet", 20); b.tooltip_text = u.chat_more; b.custom_minimum_size = Vector2(46, 46); b.pressed.connect(_more); does.add_child(b)
			custom_minimum_size.y = 53; return
		if mine: _delete(does, "quiet", Phone.tall(24.0, 42.0))
		else: var b := Kit.button(u.chat_more, "quiet", 14); b.custom_minimum_size.y = Phone.tall(24.0, 42.0); b.pressed.connect(_turn); does.add_child(b)
	func _delete(to: Control, kind: String, tall: float) -> void: var b := GuildBits.Sure.new(tab.u.chat_delete, tab.u.chat_delete + "?", kind); b.custom_minimum_size.y = tall; to.add_child(b); b.yes.connect(func() -> void: tab.page.ask("unsay", {id = id}); tab.version = -1; tab.refresh())
	func _turn() -> void:
		if more: _less()
		else: _more()
	func _less() -> void: if more: under.remove_child(more); more.queue_free(); more = null
	func _below(c: Control) -> void:
		if Phone.tall_ and c is GuildReport:
			tab.page.sheet(tab.u.report, func(v: VBoxContainer, pop: Panels) -> void: v.add_child(c); c.closed.connect(pop.shut), name_)
			return
		_less(); more = c; under.add_child(c); tab.hold.ensure_control_visible.call_deferred(self)
	func _options(v: VBoxContainer, pop: Panels) -> void:
		var u := tab.u; var guild := tab.guild; var g := guild.state(); var me := tab.page.me()
		if who == me or g.officer(me): _delete(v, "soft", 48); (v.get_child(-1) as GuildBits.Sure).yes.connect(pop.shut)
		if who != me:
			if guild.link.can("mute") and g.may_mute(me, who):
				var off := g.quiet_left(who, guild.now()) > 0.0
				var mute := GuildBits.action(u.unmute if off else u.mute, "soft", func() -> void: pop.shut(); tab.page.ask("unmute" if off else "mute", {who = who}))
				mute.custom_minimum_size.y = 48; v.add_child(mute)
			var block := GuildBits.action(u.block, "soft", func() -> void: pop.shut(); tab._mute(who, true)); block.custom_minimum_size.y = 48; block.tooltip_text = u.block_tip % name_; v.add_child(block)
			if guild.link.can("report"):
				var report := Kit.button(u.report); report.custom_minimum_size.y = 48; report.pressed.connect(func() -> void: _below(GuildReport.new(tab.page, "line", str(id)))); v.add_child(report)
		var no := Kit.button(u.cancel, "quiet"); no.custom_minimum_size.y = 48; no.pressed.connect(pop.shut); v.add_child(no)
		tab.page.watch_sheet(self, v)
	func _more() -> void:
		if Phone.tall_: tab.page.sheet(tab.u.chat_more, _options, name_); return
		var u := tab.u; var guild := tab.guild; var g := guild.state(); var me := tab.page.me(); var h := HFlowContainer.new(); h.add_theme_constant_override("h_separation", 6); h.add_theme_constant_override("v_separation", 6); var add := func(s: String, tip: String, does_: Callable) -> void: var b := Kit.button(s, "soft", 14); b.custom_minimum_size.y = Phone.tall(28.0); b.tooltip_text = tip; b.pressed.connect(does_); h.add_child(b)
		if guild.link.can("report"): add.call(u.report, "", func() -> void: var r := GuildReport.new(tab.page, "line", str(id)); r.closed.connect(_less); _below(r))
		add.call(u.block, u.block_tip % name_, func() -> void: tab._mute(who, true))
		if guild.link.can("mute") and g.may_mute(me, who): var off := g.quiet_left(who, guild.now()) > 0.0; add.call(u.unmute if off else u.mute, "" if off else u.mute_tip % name_, func() -> void: _less(); tab.page.ask("unmute" if off else "mute", {who = who}))
		if g.officer(me): _delete(h, "soft", Phone.tall(28.0))
		add.call(u.chat_less, "", _less); _below(h)
	func put(e: Dictionary) -> void: GuildBits.say(when, GuildBits.ago(e.at, tab.page.guild.now()))
	func _process(_d: float) -> void:
		if does == null or Phone.on: return        # without a mouse the button is always there
		var on := is_visible_in_tree() and get_global_rect().has_point(get_global_mouse_position()) and tab.hold.get_global_rect().has_point(get_global_mouse_position()); if on == over: return
		over = on; does.modulate.a = 1.0 if on else 0.0; add_theme_stylebox_override("panel", Kit.flat(Color(0.75, 0.84, 1.0, 0.06 if on else 0.0), 6, Color.TRANSPARENT, 8, get_theme_stylebox("panel").content_margin_top))
