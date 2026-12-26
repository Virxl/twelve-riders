class_name GuildMembers extends HBoxContainer
## The tab Members of the Clan page: everybody who belongs to the clan with what they have given, who would like to join, and beside them the profile of the one you have clicked, with what the leader and the officers can do.
## As long as you are alone it says that others can join later. It never shows anybody who is not there.

const TALL := 54.0
const COLS: Array[String] = ["week", "all", "damage"]
var page: GuildPage; var guild: Guild; var u: Dictionary; var room := Vector2.ZERO; var me := ""; var rows := {}; var was := ""; var opened := ""; var version := -1; var minute := -1; var left: VBoxContainer; var profile: Profile; var records: GuildRecords; var inviting := false; var list: ScrollContainer


func setup(p: GuildPage, z: Vector2) -> void:
	page = p; guild = p.guild; u = p.u; room = z; custom_minimum_size.y = z.y; me = guild.link.me; opened = me; add_theme_constant_override("separation", 12); var w := floorf(clampf(z.x * 0.33, 312.0, 420.0))
	if Phone.tall_: custom_minimum_size.y = 0; left = Kit.col(9); add_child(GuildBits.wide(left)); return
	left = Kit.col(8); left.custom_minimum_size = Vector2(z.x - w - 12.0, z.y); add_child(left); profile = Profile.new(self, Vector2(w, z.y)); add_child(profile)


## What the rows are built from: anything else only changes words in them.
func _shape() -> String:
	var g := guild.state(); var a := []; for x: String in _sorted(): var m: Dictionary = g.members[x]; a.append([x, m.name, m.rank, m.role, m.look, m.title])
	return str([a, guild.asking().keys(), guild.link.seen_as, "" if Phone.tall_ else opened, inviting, g.members[me].rank, guild.link.online(), guild.link.can_move()])
## Who has done most this week stands first.
func _sorted() -> Array:
	var g := guild.state(); var all: Array = g.members.keys(); all.sort_custom(func(a: String, b: String) -> bool:
		var p: Dictionary = g.members[a]; var q: Dictionary = g.members[b]
		return p.week_points > q.week_points if p.week_points != q.week_points else p.points > q.points if p.points != q.points else a < b)
	return all


func refresh(first := false) -> void:
	var g := guild.state(); var at := int(page.guild.now() / 20.0) * 2 + int(guild.link.online()); if g.version == version and at == minute and not first: return
	version = g.version; minute = at; if not g.members.has(opened): opened = me
	var s := _shape(); if s != was or first: was = s; _build()
	for x: String in rows: if g.members.has(x): (rows[x] as Row).refresh(g.members[x])
	if not Phone.tall_: profile.refresh(first)
	records.refresh()


func _build() -> void:
	var g := guild.state(); var top := list.scroll_vertical if list and is_instance_valid(list) else 0
	for c in left.get_children(): left.remove_child(c); c.queue_free()
	rows.clear(); var h := Kit.row(8); h.custom_minimum_size.y = Phone.tall(34.0); left.add_child(h); h.add_child(GuildBits.middle(Kit.text(u.count % [g.members.size(), g.room()], 16, Pal.CREAM, "bold"))); h.add_child(Kit.push())
	if inviting:
		var f := GuildBits.field(int(GuildState.num.name_length), u.invite_hint, 15, 34.0); f.custom_minimum_size.x = 200; f.size_flags_horizontal = SIZE_SHRINK_END; h.add_child(f); var no := Kit.button(u.cancel, "soft", 14); no.pressed.connect(_invite.bind(false)); h.add_child(no); var b := Kit.button(u.invite_go, "go", 14); h.add_child(b)
		var send := func(_s := "") -> void: if page.ask("invite", {name = f.text}): _invite(false); if guild.answer.ok: page.tell(u.invite_done % GuildState.clean(f.text))
		b.pressed.connect(send); f.text_submitted.connect(send); f.grab_focus.call_deferred()
	elif g.officer(me): var b := Kit.button(u.invite, "soft", 14); b.custom_minimum_size.y = Phone.tall(34.0); b.pressed.connect(_invite.bind(true)); h.add_child(b)
	if not Phone.tall_: h = Kit.row(0); left.add_child(Kit.pad(h, 12, 0, 22, 0)); h.add_child(GuildBits.wide(Kit.text(u.cols.member, 14, Pal.FAINT))); for k in COLS: var l := _cell(u.cols[k], Pal.FAINT); l.mouse_filter = MOUSE_FILTER_PASS; l.tooltip_text = u.cols_tip[k]; h.add_child(l)
	if guild.link.seen_as != "": left.add_child(Kit.wrap(u.seen_as % guild.link.seen_as, 14, GuildBits.BAD))
	var v := Kit.col(6); list = GuildBits.scroll(page.panels, v); left.add_child(list)
	var asking := guild.asking() if g.officer(me) else {}
	if not asking.is_empty():
		v.add_child(Kit.text(u.asks if asking.size() == 1 else u.asks_many % asking.size(), 15, GuildBits.YOU, "bold")); for x: String in asking: v.add_child(Asks.new(self, x, asking[x]))
		v.add_child(Kit.gap(0, 2))
	for x: String in _sorted(): var r := Row.new(self, x, g.members[x]); rows[x] = r; v.add_child(r)
	if Phone.tall_ and g.members.size() == 1: _alone(v)
	elif g.members.size() == 1: list.size_flags_vertical = SIZE_FILL; list.custom_minimum_size.y = TALL + (0.0 if asking.is_empty() else (TALL + 12.0) * mini(3, asking.size()) + 32.0); _alone()
	records = GuildRecords.new(page); (v if Phone.tall_ or (Phone.on and g.members.size() > 1) else left).add_child(records)        # on a phone the list needs the room, and it stands at its end
	v.add_child(Kit.gap(0, 4)); if top > 0: list.set_deferred("scroll_vertical", top)
func _cell(s: String, c := Pal.CREAM) -> Label: var l := RaidBits.short(Kit.text(s, 14, c)); l.custom_minimum_size.x = 84; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; l.size_flags_vertical = SIZE_SHRINK_CENTER; return l


## What there will be to do together.
func _alone(parent: Control = null) -> void:
	var side := Kit.col(0); var box := GuildBits.pane(side, 20, 14); box.size_flags_vertical = SIZE_EXPAND_FILL; (parent if parent else left).add_child(box); if Phone.tall_: side.add_theme_constant_override("separation", 6)
	side.add_child(Kit.text(u.alone, 20, Pal.CREAM, "serif")); side.add_child(Kit.wrap(u.move_sub if guild.link.can_move() else u.alone_on if guild.link.online() else u.alone_sub, 15, Pal.CREAM))
	if guild.link.can_move(): side.add_child(Kit.gap(0, 8)); var b := Kit.button(u.move, "go", 16); b.custom_minimum_size.y = 44; b.pressed.connect(func() -> void: page.ask("move")); side.add_child(b)
	side.add_child(PageBits.down()); var th := Vector2(68, 50) if room.y < 460.0 else Vector2(104, 77)
	for e: Array in u.alone_list: var r := Kit.row(14); var t := Thumb.new(e[0], th); t.radius = 5.0; t.size_flags_vertical = SIZE_SHRINK_CENTER; r.add_child(t); var c := GuildBits.pair(Kit.text(e[1], 16, Pal.CREAM, "bold"), Kit.wrap(e[2], 14, Pal.MUTED)); r.add_child(GuildBits.wide(c)); side.add_child(r); side.add_child(PageBits.down())


func _invite(on: bool) -> void:
	if not Phone.tall_: inviting = on; version = -1; refresh(); return
	page.sheet(u.invite, func(v: VBoxContainer, pop: Panels) -> void:
		var error := Kit.wrap("", 14, GuildBits.BAD); error.hide(); v.add_child(error)
		var h := Kit.row(10); v.add_child(h); var f := GuildBits.field(int(GuildState.num.name_length), u.invite_hint, 16, 54); h.add_child(f)
		var b := Kit.button(u.invite_go, "go", 16); b.custom_minimum_size = Vector2(100, 54); h.add_child(b)
		var no := Kit.button(u.cancel, "quiet"); no.custom_minimum_size.y = 46; no.pressed.connect(pop.shut); v.add_child(no)
		var send := func(_s := "") -> void:
			if not page.ask("invite", {name = f.text}): error.text = page.told.text; error.show(); return
			pop.shut()
			if guild.answer.ok: page.tell(u.invite_done % GuildState.clean(f.text))
		b.pressed.connect(send); f.text_submitted.connect(send); f.grab_focus.call_deferred())


func open_(x: String) -> void:
	opened = x
	if Phone.tall_:
		page.sheet(u.cols.member, func(v: VBoxContainer, pop: Panels) -> void:
			profile = Profile.new(self, Vector2(pop.page.x - 12, 0)); v.add_child(profile); profile.refresh(true)
			pop.live.append(func() -> void:
				if not guild.has() or not guild.state().members.has(x) or opened != x: pop.shut(false); return
				profile.refresh()))
		return
	version = -1; refresh()
	if rows.has(x): list.ensure_control_visible.call_deferred(rows[x])
func _ask(op: String, x: String) -> void: page.ask(op, {who = x} if x != "" else {}); version = -1; page.refresh()
static func number(n: int) -> String: return "%d,%03d" % [n / 1000, n % 1000] if n >= 1000 and n < 1000000 else Kit.num(n)


static func class_line(to: Control, m: Dictionary) -> void: var c: Dictionary = GuildMembers.classes()[clampi(int(m.role), 0, 2)]; to.add_child(Kit.Mark.new(c.emblem, PageBits.GOLD, 17)); to.add_child(GuildBits.middle(Kit.text(c.name, 14, Pal.MUTED)))
static var _classes: Array = []
static func classes() -> Array:
	if _classes.is_empty(): _classes = Phone.read("res://first.json").maker.classes
	return _classes


## Somebody who would like to join.
class Asks extends PanelContainer:
	func _init(tab: GuildMembers, x: String, m: Dictionary) -> void:
		add_theme_stylebox_override("panel", Kit.flat(Color("2b3a68"), 8, Pal.GOLD_D, 10, 5)); custom_minimum_size.y = GuildMembers.TALL; var h := Kit.row(12); add_child(h); h.add_child(GuildBits.face(m, 42.0)); var c := Kit.row(6); GuildMembers.class_line(c, m); var n := RaidBits.short(Kit.text(m.name, 16, Pal.CREAM, "bold")); var v := Kit.col(0); v.add_child(n); v.add_child(c); h.add_child(GuildBits.middle(GuildBits.wide(v)))
		if Phone.tall_:
			var stack := Kit.col(6); remove_child(h); add_child(stack); stack.add_child(h); h = Kit.row(8); stack.add_child(h)
		var full := tab.guild.state().members.size() >= tab.guild.state().room()
		for q: Array in [["decline", "soft"], ["accept", "go" if not full else "wait"]]: var b := Kit.button(tab.u[q[0]], q[1], 15); b.custom_minimum_size = Vector2(90, Phone.tall(36.0)); GuildBits.middle(b); b.disabled = full and q[0] == "accept"; b.tooltip_text = GuildState.data.why.no_room if b.disabled else ""; b.pressed.connect(tab._ask.bind(q[0], x)); h.add_child(b)
		var no := Kit.button(tab.u.block, "quiet", 14); no.tooltip_text = tab.u.block_tip % m.name; no.pressed.connect(func() -> void: tab.guild.mute(x, true, m.name); tab.version = -1; tab.page.refresh()); h.add_child(GuildBits.middle(no)); h.move_child(no, 2)
		if Phone.tall_:
			for b: Button in h.get_children(): GuildBits.wide(b); b.custom_minimum_size.y = 46


## One member. A click opens the profile.
class Row extends Button:
	var tab: GuildMembers; var id := ""; var cells: Array[Label] = []; var last: Label
	func _init(of: GuildMembers, x: String, m: Dictionary) -> void:
		tab = of; id = x; var you := x == of.me; custom_minimum_size.y = GuildMembers.TALL; mouse_default_cursor_shape = CURSOR_POINTING_HAND; Kit.card(self, you if Phone.tall_ else of.opened == x); if you and of.opened != x: var s := Kit.Plate.new(); s.shade = 0; s.radius = 8; s.bg = Color("2b3a68"); s.frame = Pal.GOLD_D; add_theme_stylebox_override("normal", s)
		var h := Kit.row(0); PageBits.fill(self, h, 12, 4); h.add_child(GuildBits.face_of(of.guild, x, 44.0)); h.add_child(Kit.gap(10)); var t := Kit.col(-1); h.add_child(GuildBits.middle(GuildBits.wide(t))); var a := Kit.row(8); t.add_child(a); var n := RaidBits.short(Kit.text(m.name if not you else "%s (%s)" % [m.name, of.u.you], 16, Pal.CREAM, "bold")); n.size_flags_horizontal = SIZE_EXPAND_FILL
		if Phone.tall_: custom_minimum_size.y = 68
		var g := GuildBits.tag(m.rank); if g and not Phone.tall_: n.size_flags_horizontal = SIZE_FILL; n.custom_minimum_size.x = minf(Kit.sans(true).get_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 2.0, maxf(80.0, of.left.custom_minimum_size.x - 440.0))
		a.add_child(n); if g: a.add_child(g)
		var c := Kit.row(6); t.add_child(c); GuildMembers.class_line(c, m); last = RaidBits.short(Kit.text("", 14, Pal.FAINT)); c.add_child(GuildBits.middle(GuildBits.wide(last)))
		if Phone.tall_:
			var week := of._cell("", GuildBits.YOU); week.add_theme_font_size_override("font_size", 16); cells.append(week)
			var word := of._cell(of.u.cols.week, Pal.MUTED); var num := GuildBits.pair(week, word); num.tooltip_text = of.u.cols_tip.week; h.add_child(num)
		else: for i in 3: var l := of._cell("", GuildBits.YOU if i == 0 else Pal.CREAM); cells.append(l); h.add_child(l)
		PageBits.through(h); pressed.connect(of.open_.bind(x))
	func refresh(m: Dictionary) -> void:
		GuildBits.say(cells[0], GuildMembers.number(int(m.week_points))); if not Phone.tall_: GuildBits.say(cells[1], GuildMembers.number(int(m.points))); var d := float(tab.guild.state().last_raid.get("gave", {}).get(id, {}).get("damage", 0.0)); GuildBits.say(cells[2], Kit.num(d) if d > 0.0 else "–")
		GuildBits.say(last, "·  " + GuildBits.seen(m, id == tab.me, tab.page.guild.now())); last.add_theme_color_override("font_color", Pal.GOOD if last.text.ends_with(tab.u.seen_now) else Pal.FAINT)


## Who somebody is, what they wear and have given, and what you may do about them.
class Profile extends PanelContainer:
	var tab: GuildMembers; var z := Vector2.ZERO; var was := ""; var lines := {}; var hushed: Label
	func _init(of: GuildMembers, size_: Vector2) -> void: tab = of; z = size_; custom_minimum_size = z; clip_contents = true; add_theme_stylebox_override("panel", PageBits.lit(0, 0))
	func refresh(first := false) -> void:
		var g := tab.guild.state(); var x := tab.opened; var m: Dictionary = g.members[x]; var key := str([x, m.name, m.rank, m.role, m.look, m.title, m.owned, m.power, m.worn, g.members[tab.me].rank, g.members.size() > 1, g.quiet.has(x), tab.guild.muted.has(x), tab.guild.link.can("mute"), tab.guild.link.can("report"), g.colour, g.crest, g.pattern]); if key != was or first: was = key; _build(g, x, m)
		var u := tab.u; GuildBits.say(lines.week, GuildMembers.number(int(m.week_points))); GuildBits.say(lines.all, GuildMembers.number(int(m.points))); var d: Dictionary = g.last_raid.get("gave", {}).get(x, {}); GuildBits.say(lines.raid, u.p_raid_none if d.is_empty() else Kit.num(d.damage)); (lines.raid as Label).tooltip_text = "" if d.is_empty() else u.p_raid_line % [Kit.num(d.damage), d.attacks, d.supplies]
		if hushed: GuildBits.say(hushed, u.muted_for % Game.span(ceilf(g.quiet_left(x, tab.page.guild.now()) / 60.0) * 60.0))
		var on := Time.get_date_dict_from_unix_time(int(m.joined)); GuildBits.say(lines.joined, "%s %d, %d" % [u.months[on.month - 1], on.day, on.year])
	func _build(g: GuildState, x: String, m: Dictionary) -> void:
		for c in get_children(): remove_child(c); c.queue_free()
		var u := tab.u; var you := x == tab.me; var may := not you and GuildState.RANKS.find(g.members[tab.me].rank) > GuildState.RANKS.find(m.rank); var v := Kit.col(0); add_child(v); var high := 142.0 if Phone.tall_ else 88.0 if Phone.on and z.y < 430.0 else 112.0 if z.y < 430.0 else clampf(z.y * 0.40, 130.0, 300.0); var wall := GuildForm.Wall.new(Vector2(z.x, high)); v.add_child(wall)
		for q: float in [0.15, 0.85]: var b := GuildCrest.new(Vector2(high * 0.34, high * 0.52), g.colour, g.crest, false, g.pattern); wall.add_child(b); b.size = b.custom_minimum_size; b.position = Vector2(z.x * q - b.size.x / 2.0, 12)
		var tall := high - 48.0; var pic := Person.Portrait.new(Vector2(z.x, tall), tall / 44.0, Vector2(z.x * 0.5, tall - 2.0)); wall.add_child(pic); pic.size = Vector2(z.x, tall); pic.position.y = 4.0; var p: Dictionary = GuildBits.person(m) if not you else tab.guild.game.members()[0]; pic.show_person(Person.new().setup(p.name, p.cloak, p.flame, 0, p.look).armed()); pic.who.lamp.visible = false
		var n := PageBits.centred(RaidBits.short(Kit.text(m.name, 22, Pal.CREAM, "serif"))); wall.add_child(n); n.position = Vector2(10, high - 42.0); n.size = Vector2(z.x - 20.0, 32)
		var w := Kit.col(0); var pad := Kit.pad(w, 16, 7, 16, 12); pad.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(pad if Phone.tall_ or not Phone.on else GuildBits.scroll(tab.page.panels, pad)); var h := Kit.row(8); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.custom_minimum_size.y = 24; w.add_child(h); var t := GuildBits.tag(m.rank); if t: h.add_child(t)
		GuildMembers.class_line(h, m); var s := GuildBits.title(m); if s != "": h.add_child(GuildBits.middle(Kit.text("·  " + s, 14, GuildBits.YOU)))
		w.add_child(Kit.gap(0, 6)); h = Kit.row(8); w.add_child(h)
		for b in 3: var c := Kit.row(7); c.alignment = BoxContainer.ALIGNMENT_CENTER; c.add_child(RaidBits.Sign.new(RaidBits.ICONS[b], 24.0, Pal.GOLD_L)); c.add_child(GuildBits.pair(Kit.text(Kit.num(int(m.power[b])), 17, Pal.CREAM, "bold"), Kit.text(u.worn_bars[b], 14, Pal.MUTED))); var q := GuildBits.pane(c, 4, 4); q.tooltip_text = u.worn_tip % [u.worn_bars[b], int(m.power[b]), int(m.worn[b])]; h.add_child(GuildBits.wide(q))
		w.add_child(Kit.gap(0, 6)); lines.clear(); for k: String in ["week", "all", "raid", "joined"]: h = Kit.row(8); w.add_child(h); h.add_child(Kit.text(u["p_" + k], 14, Pal.MUTED)); h.add_child(Kit.push()); var l := Kit.text("", 14, Pal.CREAM, "bold"); l.mouse_filter = MOUSE_FILTER_PASS; h.add_child(l); lines[k] = l
		hushed = null; if g.quiet.has(x) and (you or may): hushed = Kit.text("", 14, GuildBits.BAD, "bold"); w.add_child(PageBits.centred(hushed))
		if Phone.tall_: w.add_theme_constant_override("separation", 4); w.add_child(Kit.gap(0, 6))
		w.add_child(PageBits.down())
		var flow := HFlowContainer.new(); flow.add_theme_constant_override("h_separation", 8); flow.add_theme_constant_override("v_separation", 6); w.add_child(flow); var small := func(b: Button) -> void: b.custom_minimum_size.y = 48 if Phone.tall_ else Phone.tall(32.0); flow.add_child(b)
		if Phone.tall_: flow.add_theme_constant_override("v_separation", 9)
		if you: var last: bool = g.members.size() == 1; var b := Kit.button(u.disband if last else u.leave, "soft", 14); b.tooltip_text = u.disband_tip if last else u.leave_tip; b.pressed.connect(_part.bind(w, flow, last)); small.call(b)
		if you: if not g.leads(x) and tab.guild.link.can("report"): var b := Kit.button(u.report_clan, "quiet", 14); b.pressed.connect(_why.bind(w, flow, "clan", "")); small.call(b)
		if you: return
		if g.leads(tab.me):
			var up: String = "demote" if m.rank == GuildState.OFFICER else "promote"; var b := GuildBits.action(u[up], "soft", tab._ask.bind(up, x)); b.tooltip_text = u.officers; small.call(b)
			var c := GuildBits.Sure.new(u.hand_over, u.hand_over_sure); c.yes.connect(tab._ask.bind("hand_over", x)); small.call(c)
		if may: var no := GuildBits.Sure.new(u.remove, u.remove_sure); no.yes.connect(tab._ask.bind("remove", x)); small.call(no)
		if tab.guild.link.can("mute") and g.may_mute(tab.me, x): var off := g.quiet.has(x); var b := GuildBits.action(u.unmute if off else u.mute, "soft", tab._ask.bind("unmute" if off else "mute", x)); b.tooltip_text = "" if off else u.mute_tip % m.name; small.call(b)
		var shut: bool = tab.guild.muted.has(x); var c := GuildBits.action(u.unblock if shut else u.block, "quiet", func() -> void: tab.guild.mute(x, not shut, m.name); tab.version = -1; tab.refresh()); c.tooltip_text = "" if shut else u.block_tip % m.name; small.call(c)
		if tab.guild.link.can("report"): var b := Kit.button(u.report, "quiet", 14); b.pressed.connect(_why.bind(w, flow, "player", x)); small.call(b)
	## The buttons make room for the reasons of a report.
	func _why(w: Control, flow: Control, kind: String, id: String) -> void:
		if Phone.tall_: GuildReport.sheet(tab.page, kind, id, tab.guild.state().name if kind == "clan" else tab.guild.state().members[id].name); return
		flow.visible = false; var r := GuildReport.new(tab.page, kind, id); w.add_child(r); r.closed.connect(func() -> void: r.queue_free(); flow.visible = true)
	## Leaving takes coins and titles for good, so it is asked in full, and with a way back. Cancel stands where the first button was, so that a second tap in the same place does nothing.
	func _part(w: Control, flow: Control, last: bool) -> void:
		var u := tab.u; flow.visible = false; var v := Kit.col(8); w.add_child(v); v.add_child(Kit.wrap(u.disband_sure if last else u.leave_sure, 15, Pal.CREAM)); var h := Kit.row(8); v.add_child(h)
		var no := Kit.button(u.cancel, "soft", 14); no.pressed.connect(func() -> void: v.queue_free(); flow.visible = true); var yes := Kit.button(u.disband if last else u.leave, "soft", 14); for n in ["normal", "hover", "pressed"]: yes.add_theme_stylebox_override(n, Kit.flat(Color("5a2430"), 7, Color("e08a7c"), 14, 6))
		yes.pressed.connect(tab._ask.bind("leave", "")); for b: Button in [no, yes]: b.custom_minimum_size = Vector2(120, Phone.tall(34.0)); h.add_child(b)
		for i in 2: await get_tree().process_frame
		var up: Node = w; while up and not up is ScrollContainer and (Phone.tall_ or up != self): up = up.get_parent()
		if up is ScrollContainer and is_instance_valid(v): (up as ScrollContainer).ensure_control_visible(v)
