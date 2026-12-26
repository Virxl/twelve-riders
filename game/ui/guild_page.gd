class_name GuildPage extends VBoxContainer
## The page Clan. Without a clan it has two tabs: GuildFind and the form to create one. After that a header that is always there, and five tabs: GuildHome, GuildHall, GuildMembers, GuildChat and GuildShop.
## A tab has two functions: setup(page, room) once, and refresh(first) four times a second.

const TABS: Array[String] = ["clan", "hall", "members", "chat", "ranking", "shop"]
const DOORS: Array[String] = ["find", "create"]
static var last := ""; static var last_at := -9999      # the tab you were on, so that a page that is built again stays where it was
static var last_edit := false; static var typed := {}    # and what you were writing on it, on a phone: turning it builds the page again
var guild: Guild; var hall: Hall; var game: Game; var panels: Panels; var u := GuildBits.words()
var tab := ""; var editing := false; var had := false
var strip: PageBits.Strip
var head: Head; var words: Dictionary = {}; var bar: HBoxContainer; var body: Control; var purse: Label; var told: Label; var told_for := 0


func setup(g: Guild, p: Panels) -> void:
	guild = g; panels = p; game = g.game; hall = game.feature("hall"); size_flags_horizontal = SIZE_EXPAND_FILL; if Time.get_ticks_msec() - last_at < 700: tab = last; editing = Phone.on and last_edit and g.has() and g.state().leads(g.link.me)
	else: typed.clear()
	_build(); p.live.append(refresh); g.news.connect(_news)


static func keep(k: String, x: Variant) -> void: if Phone.on: typed[k] = x
func motion() -> bool: return game.settings.motion
func alone() -> bool: return guild.state().members.size() == 1
func me() -> String: return guild.link.me
## The room below the edge of the page.
func room() -> Vector2: return panels.page if Phone.tall_ else panels.page - Vector2(0, 18.0 if panels.fixed != Vector2.ZERO else 0.0)
func tight() -> bool: return room().y < 540.0


func _build() -> void:
	for c in get_children(): remove_child(c); c.queue_free()
	if Phone.tall_: size_flags_vertical = SIZE_EXPAND_FILL
	bar = null; told = null; had = guild.has()        # before the rules, too: otherwise refresh sees a change four times a second, and builds them again under the finger
	if _rules_first(): return
	if had and not editing: typed.erase("form")
	head = null; body = null; words.clear(); add_theme_constant_override("separation", 10 if tight() else 12); if Phone.on: add_theme_constant_override("separation", 6)
	if editing: var g := guild.state(); var z := room() - Vector2(0 if panels.fixed != Vector2.ZERO else 72, 0); body = _form(g, {name = g.name, colour = g.colour, crest = g.crest}, z); if panels.fixed == Vector2.ZERO: _close(body)
	if editing: return
	if had: head = Head.new(self); add_child(head)
	if Phone.tall_:
		bar = Kit.row(16 if had else 8); bar.custom_minimum_size.y = 46; GuildBits.wide(bar)
		strip = PageBits.Strip.new(bar); add_child(strip)
		told = PageBits.centred(Kit.wrap("", 14)); told.hide(); add_child(told)
		var tabs := _tabs(); _open(tab if tab in tabs else tabs[0]); return
	bar = Kit.row(28); bar.custom_minimum_size.y = Phone.tall(32.0); add_child(bar); if had and Phone.on: move_child(bar, 0)        # there the header is only on the first tab
	var all := _tabs(); _open(tab if tab in all else all[0])


## Whoever plays with real people first says yes to the rules, once. Google Play asks for it, and it is right on a PC too.
func _rules_first() -> bool:
	if game.settings.rules or not guild.link is OnlineGuild or OnlineGuild.address == "": return false
	head = null; body = null; words.clear(); var r: Dictionary = GuildState.data.rules; var z := room(); var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.size_flags_vertical = SIZE_EXPAND_FILL; s.custom_minimum_size.y = z.y - Phone.tall(48.0) - 14.0
	var v := Kit.col(10); v.size_flags_horizontal = SIZE_EXPAND_FILL; s.add_child(v); add_child(s); v.add_child(Kit.wrap(r.title, 26, Pal.CREAM, "serif")); v.add_child(Kit.wrap(r.line, 15, Pal.MUTED)); for l: String in r.list: v.add_child(Kit.wrap("•  " + l, 16, Pal.CREAM))
	var h: BoxContainer = Kit.col(9) if Phone.tall_ else Kit.row(12); add_child(h); var all := Kit.button(r.all, "soft", 15); all.pressed.connect(func() -> void: OS.shell_open(Panels.SITE + "rules.html")); var yes := Kit.button(r.yes, "go", 17); yes.name = "RulesYes"
	for b: Button in [all, yes]: b.custom_minimum_size = Vector2(170, Phone.tall(44.0)); h.add_child(b)
	if Phone.tall_: s.custom_minimum_size.y = 0; yes.custom_minimum_size.y = 56; all.custom_minimum_size.y = 48
	if panels.fixed == Vector2.ZERO: h.add_child(Kit.push()); _close(h)
	yes.pressed.connect(func() -> void: game.settings.rules = true; game.save(); _build(); refresh(true)); return true


func _form(g: GuildState, first: Dictionary, z: Vector2) -> GuildForm:
	var f := GuildForm.new(); if Phone.tall_: f.size_flags_vertical = SIZE_EXPAND_FILL
	add_child(f); var d: Dictionary = typed.get("form", {}); f.setup(g, first, z, motion(), guild.open()); if d.get("new_") == (g == null): f.take_up(d)
	f.saved.connect(_saved); f.left.connect(func() -> void: editing = false; typed.erase("form"); _build()); return f
## In the strip a page is a floating panel, and has to say how to close it.
func _close(to: Control) -> void: var x := Kit.Icon.new("close", "Close"); x.size_flags_vertical = SIZE_SHRINK_BEGIN; x.pressed.connect(panels.shut); to.add_child(x)


func _saved(what: Dictionary) -> void:
	if not had: guild.answer = {}; panels.wants.emit("found", [what.name, what.colour, what.crest]); refresh(); if not guild.has() and guild.answer.has("why"): tell(GuildState.data.why[guild.answer.why], guild.answer.why == "wait")
	if not had: return
	if ask("edit", what): editing = false; typed.erase("form"); _build()
	elif body is GuildForm: (body as GuildForm).no(str(GuildState.data.why.get(guild.answer.get("why", ""), GuildState.data.why.unknown)))        # the form stays, with what you have changed


## Ask the clan for something. Says in a line why not, if it does not work.
func ask(op: String, a := {}) -> bool:
	guild.answer = {}; panels.wants.emit("guild", [op, a]); var out := guild.answer; if out.is_empty(): return false
	if not out.ok: tell(str(GuildState.data.why.get(out.why, GuildState.data.why.unknown)), out.why == "wait")
	return out.ok or (out.why == "wait" and op == "invite")        # the answer comes in a moment: _news
## A short line beside the tabs, for a few seconds.
func tell(s: String, good := true) -> void: if is_instance_valid(told): told.text = s; told.add_theme_color_override("font_color", Pal.GOOD if good else GuildBits.BAD); told_for = Time.get_ticks_msec() + 5000


## An older server, and a guild that is not online, have no ranking.
func _tabs() -> Array: return DOORS if not had else TABS if guild.link.can("ranking") else TABS.filter(func(k: String) -> bool: return k != "ranking")
func turn(to: String) -> void:
	if guild.has() != had: refresh(); return        # removed or let in a moment ago: these tabs are no longer the right ones
	if to != tab: panels.wants.emit("sound", "page"); _open(to)
func _open(to: String) -> void:
	if Phone.tall_ and head and head.get_parent() != self: head.reparent(self, false)
	tab = to; if body: remove_child(body); body.queue_free(); body = null
	for c in bar.get_children(): bar.remove_child(c); c.queue_free()
	words.clear(); for k: String in _tabs(): var t := GuildBits.Tab.new(u[k], k == tab); t.pressed.connect(turn.bind(k)); bar.add_child(t); words[k] = t
	if Phone.tall_:
		for t: GuildBits.Tab in words.values():
			t.add_theme_font_size_override("font_size", 18); t.custom_minimum_size = Vector2(54, 46); GuildBits.wide(t)
		if had: bar.add_child(Kit.gap(2))
		strip.see(words[tab]); told.text = ""; told.hide(); purse = null
	else:
		told = RaidBits.short(Kit.text("", 14)); told.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; bar.add_child(GuildBits.middle(GuildBits.wide(told)))
	told_for = 0
	if had and not Phone.tall_: var h := Kit.row(6); h.mouse_filter = MOUSE_FILTER_STOP; h.tooltip_text = u.coins_tip; bar.add_child(h); h.add_child(GuildBits.Token.new(20)); purse = GuildBits.middle(Kit.text("", 17, Pal.CREAM, "bold")); h.add_child(purse); h.add_child(GuildBits.middle(Kit.text(str(u.coins).to_lower(), 14, Pal.MUTED)))
	elif panels.fixed == Vector2.ZERO: _close(bar)
	var z := room() - Vector2(0, bar.custom_minimum_size.y + get_theme_constant("separation")); if head and Phone.on: head.visible = tab == "clan"
	if head and head.visible: z.y -= head.custom_minimum_size.y + get_theme_constant("separation")
	match tab:
		"clan": body = GuildHome.new()
		"hall": body = GuildHall.new()
		"members": body = GuildMembers.new()
		"chat": body = GuildChat.new()
		"ranking": body = GuildRanking.new()
		"shop": body = GuildShop.new()
		"find": body = GuildFind.new()
		"create":
			var n: String = game.me.name.strip_edges(); var suggested: String = u.own_name % n if n != "" else str(u.no_name)
			if Phone.tall_ and suggested.length() > int(GuildState.num.name_length): suggested = n
			body = _form(null, {name = suggested, colour = GuildCrest.COLOURS[0], crest = [2, 3, 0][clampi(game.me.role, 0, 2)]}, z); refresh(true); return
	if Phone.tall_: body.size_flags_vertical = SIZE_EXPAND_FILL
	add_child(body); body.call("setup", self, z); refresh(true)


func refresh(first := false) -> void:
	last = tab; last_at = Time.get_ticks_msec(); last_edit = editing
	if guild.has() != had: editing = false; tab = ""; _build(); return
	if editing or bar == null: return
	if had and words.has("ranking") != guild.link.can("ranking"): var line := told.text; var col := told.get_theme_color("font_color"); var until := told_for; _open(tab if tab in _tabs() else "clan"); told.text = line; told.add_theme_color_override("font_color", col); told_for = until; return        # connected now, or no longer. What was just said stays
	if told_for > 0 and Time.get_ticks_msec() > told_for: told_for = 0; told.text = ""
	if told_for == 0 and guild.link is OnlineGuild: var on := guild.link as OnlineGuild; var s: String = "" if not on.remote or on.there else GuildState.data.why[on.why] if GuildState.data.why.has(on.why) else u.lost; if told.text != s: told.text = s; told.add_theme_color_override("font_color", GuildBits.BAD)
	if Phone.tall_: told.visible = told.text != ""
	if not body is GuildForm: body.call("refresh", first)
	if not had: (words.find as GuildBits.Tab).put(tab != "find" and not (guild.invitations().is_empty() and guild.waiting.is_empty())); return
	head.refresh(first); if purse: GuildBits.say(purse, Kit.num(guild.coins()))
	var on := {clan = guild.chests() > 0 or not guild.waiting.is_empty(), hall = not hall.fresh().is_empty(), members = guild.state().officer(me()) and not guild.asking().is_empty(), chat = guild.unread() > 0}; for k: String in on: (words[k] as GuildBits.Tab).put(tab != k and on[k])
	var l := guild.state().level(); if l != guild.log_seen: var was := guild.log_seen; guild.log_seen = l; if was > 0 and l > was: head.rise(l, was)


func coins(to: Control) -> void:
	var h := Kit.row(5); h.tooltip_text = u.coins_tip; h.mouse_filter = MOUSE_FILTER_STOP; to.add_child(h)
	h.add_child(GuildBits.Token.new(20)); purse = GuildBits.middle(Kit.text("", 16, GuildBits.COIN, "bold")); h.add_child(purse); h.add_child(GuildBits.middle(Kit.text(str(u.coins).to_lower(), 14, Pal.MUTED)))


## A guild change can replace the page while the player is looking at a member or a message.
func sheet(title: String, make: Callable, sub := "") -> void:
	var owner := body
	panels.sheet(title, sub, func(v: VBoxContainer, pop: Panels) -> void:
		watch_sheet(owner, v)
		make.call(v, pop))


func watch_sheet(owner: Control, v: VBoxContainer) -> void:
	if owner.tree_exiting.is_connected(close_sheet): owner.tree_exiting.disconnect(close_sheet)
	owner.tree_exiting.connect(close_sheet.bind(v.get_instance_id()), CONNECT_ONE_SHOT)


func close_sheet(id: int) -> void:
	var pop := panels.pop
	if is_instance_valid(pop) and pop.visible and is_instance_valid(pop.body) and pop.body.get_instance_id() == id: pop.shut(false)


func _news(what: String, arg: Variant) -> void:
	if not is_inside_tree() or is_queued_for_deletion() or (head == null and what != "told"): return
	match what:
		"level": refresh()
		"told": if arg.why != "" or u.done.has(arg.what): tell(u.done[arg.what] if arg.why == "" else str(GuildState.data.why.get(arg.why, GuildState.data.why.unknown)), arg.why == "")
		"rank": tell(u.rank_got % [GuildMarks.place(int(arg.n)), int(arg.coins)])
		"chest":
			if Phone.tall_: Phone.buzz("good")
			tell(u.chest_got % [Kit.cash(arg.gold), arg.mats, Armory.name_of(arg.mat).to_lower(), arg.coins])
		"shop": tell(u.shop_got[arg.id] % ([arg.mats, Armory.name_of(arg.mat).to_lower()] if arg.id == "materials" else [Kit.num(arg.gold)]))


## Banner, name, level and what it gives, the next boss, how many you are.
class Head extends PanelContainer:
	var page: GuildPage; var banner: GuildCrest; var name_: Label; var marks: GuildMarks; var level: Label; var bar: PageBits.Meter; var renown: Label; var gives: Label; var for_: Label; var boss: Label; var opens: Label; var pic_box: Control; var pic_n := -9; var many: Label; var edit: Button; var up: Up; var version := -1
	func _init(p: GuildPage) -> void:
		if Phone.tall_: _upright(p); return
		page = p; var small := p.tight(); var u := p.u; custom_minimum_size.y = 56 if Phone.on else 74 if small else 88; var s := PageBits.lit(0, 0); s.frame = Pal.GOLD_D; add_theme_stylebox_override("panel", s); clip_contents = true; var h := Kit.row(14); add_child(Kit.pad(h, 12, 6 if not Phone.on else 3, 12 if not Phone.on else 7, 6 if not Phone.on else 3)); mouse_filter = MOUSE_FILTER_PASS
		banner = GuildCrest.new(Vector2(35, 48) if Phone.on else Vector2(44, 60) if small else Vector2(52, 74)); h.add_child(banner); var v := Kit.col(2 if not Phone.on else -3); v.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(GuildBits.wide(v)); name_ = RaidBits.short(Kit.text("", 20 if Phone.on else 24 if small else 26, Pal.CREAM, "serif")); var title := GuildMarks.Name.new(name_, null, 20.0); marks = title.marks; v.add_child(title)
		var row := Kit.row(10); v.add_child(row); level = Kit.text("", 16, GuildBits.YOU, "bold"); row.add_child(level); bar = PageBits.Meter.new(11.0, GuildBits.YOU); bar.motion = p.motion(); GuildBits.wide(bar); bar.custom_minimum_size.x = 60; row.add_child(bar); renown = GuildBits.middle(Kit.text("", 14, Pal.MUTED)); row.add_child(renown); v.tooltip_text = u.level_tip % roundi((float(GuildState.num.level_times) - 1.0) * 100.0); v.mouse_filter = MOUSE_FILTER_PASS
		gives = Kit.text("", 17, Pal.GOOD, "bold"); for_ = Kit.text("", 14, Pal.MUTED); h.add_child(_line()); h.add_child(GuildBits.pair(gives, for_)); h.add_child(_line())
		var b := Kit.row(10); h.add_child(b); pic_box = Kit.gap(); pic_box.size_flags_vertical = SIZE_SHRINK_CENTER; b.add_child(pic_box); boss = Kit.text("", 16, Pal.CREAM, "bold"); opens = Kit.text("", 14, Pal.MUTED); b.add_child(GuildBits.pair(boss, opens)); h.add_child(_line())
		many = Kit.text("", 17, Pal.CREAM, "bold"); many.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; h.add_child(GuildBits.pair(many, Kit.text(u.count_word, 14, Pal.MUTED)))
		edit = Kit.button(u.edit, "soft", 15); edit.custom_minimum_size = Vector2(64, Phone.tall(36.0)); GuildBits.middle(edit); edit.pressed.connect(func() -> void: page.editing = true; page._build()); h.add_child(edit)
		if p.panels.fixed == Vector2.ZERO: page._close(h)
		up = Up.new(); add_child(up)
	func _upright(p: GuildPage) -> void:
		page = p; var s := PageBits.lit(12, 8); s.frame = Pal.GOLD_D; add_theme_stylebox_override("panel", s)
		var v := Kit.col(4); add_child(v); var h := Kit.row(10); v.add_child(h)
		banner = GuildCrest.new(Vector2(42, 60)); h.add_child(banner)
		var info := Kit.col(3); h.add_child(GuildBits.middle(GuildBits.wide(info)))
		name_ = RaidBits.short(Kit.text("", 21, Pal.CREAM, "serif")); var title := GuildMarks.Name.new(name_); marks = title.marks; info.add_child(title)
		var row := Kit.row(8); info.add_child(row); level = Kit.text("", 15, GuildBits.YOU, "bold"); row.add_child(level)
		bar = PageBits.Meter.new(11.0, GuildBits.YOU); bar.motion = p.motion(); row.add_child(GuildBits.wide(bar))
		renown = Kit.text("", 14, Pal.MUTED); row.add_child(GuildBits.middle(renown))
		info.tooltip_text = p.u.level_tip % roundi((float(GuildState.num.level_times) - 1.0) * 100.0)
		edit = Kit.button(p.u.edit, "soft", 15); edit.custom_minimum_size = Vector2(66, 46); h.add_child(GuildBits.middle(edit)); edit.pressed.connect(func() -> void: page.editing = true; page._build())
		row = Kit.row(8); v.add_child(row); gives = Kit.text("", 15, Pal.GOOD, "bold"); row.add_child(gives); for_ = Kit.wrap("", 14, Pal.MUTED); row.add_child(for_)
		many = Kit.text("", 14, Pal.CREAM, "bold"); many.tooltip_text = p.u.count_word; many.mouse_filter = MOUSE_FILTER_PASS; row.add_child(many)
		row = Kit.row(8); v.add_child(row); pic_box = Kit.gap(); row.add_child(pic_box); boss = Kit.text("", 14, Pal.CREAM, "bold"); opens = Kit.text("", 14, Pal.MUTED); row.add_child(boss); row.add_child(opens)
		up = Up.new(); add_child(up)
	func _line() -> ColorRect: var r := ColorRect.new(); r.color = Color(Pal.LINE, 0.8); r.custom_minimum_size = Vector2(1, 44); r.mouse_filter = MOUSE_FILTER_IGNORE; r.size_flags_vertical = SIZE_SHRINK_CENTER; return r
	func refresh(first := false) -> void:
		var g := page.guild.state(); var more := g.bonus_income(page.guild.now()); var left := g.income_until - page.guild.now(); GuildBits.say(for_, page.u.level_more % [roundi(more * 100.0), Game.span(ceilf(left / 60.0) * 60.0)] if more > 0.0 else page.u.level_for if g.level() > 1 else page.u.level_first); for_.add_theme_color_override("font_color", Pal.GOOD if more > 0.0 else Pal.MUTED); if g.version == version and not first: return
		version = g.version; var u := page.u; var l := g.level(); var top := l >= int(GuildState.num.level_most); banner.put(g.colour, g.crest, g.pattern); GuildBits.say(name_, g.name); name_.tooltip_text = g.name; marks.put(g.medals); (name_.get_parent() as Container).queue_sort(); GuildBits.say(level, u.level % l); bar.put(g.level_share(), first); GuildBits.say(renown, u.renown_top if top else u.renown % [g.renown - GuildState.renown_for(l), GuildState.renown_for(l + 1) - GuildState.renown_for(l)])
		GuildBits.say(gives, u.level_gives % percent(maxi(l, 2))); gives.add_theme_color_override("font_color", Pal.GOOD if l > 1 else Pal.CREAM); edit.visible = g.leads(page.guild.link.me); GuildBits.say(many, u.count_short % [g.members.size(), g.room()])
		var n := next_boss(g); if n == pic_n: return
		pic_n = n; for c in pic_box.get_children(): pic_box.remove_child(c); c.queue_free()
		if n < 0: GuildBits.say(boss, u.opens_all); opens.visible = false; pic_box.visible = false; return
		var w := page.game.week_info(n); GuildBits.say(boss, w.tower); GuildBits.say(opens, u.opens % int(GuildState.boss(n).level))
		if Phone.tall_: pic_box.hide(); return
		var z := Vector2(74, 48) if page.tight() else Vector2(86, 58); pic_box.custom_minimum_size = z; pic_box.visible = page.panels.page.x > 930.0 and not Phone.on; var pic := RaidPic.new(w, n, z, false, true); pic_box.add_child(pic); pic.size = z
	static func percent(l: int) -> int: return roundi((pow(float(GuildState.num.level_times), l - 1) - 1.0) * 100.0)
	## The weakest boss the guild is not strong enough for yet.
	static func next_boss(g: GuildState) -> int:
		for n in GuildState.bosses(): if not g.unlocked(n): return n
		return -1
	func rise(l: int, was: int) -> void:
		var u := page.u; var s: String = u.level_up_line % percent(l); for n in GuildState.bosses(): if int(GuildState.boss(n).level) > was and int(GuildState.boss(n).level) <= l: s += "  ·  " + u.level_up_boss % page.game.week_info(n).tower; break
		page.panels.wants.emit("sound", "rank"); up.say(u.level_up % l, s, page.motion()); if page.motion(): banner.shine()


## Lies over the header for a moment when the guild has a new level.
class Up extends PanelContainer:
	var a: Label; var b: Label; var way: Tween
	func _init() -> void: visible = false; mouse_filter = MOUSE_FILTER_IGNORE; var s := Kit.Plate.new(); s.shade = 0; s.radius = 7; s.bg = Color("2a427f"); s.frame = GuildBits.YOU; s.up = Color(1.0, 0.92, 0.7, 0.22); s.pad(14, 4); add_theme_stylebox_override("panel", s); a = PageBits.centred(Kit.text("", 28, GuildBits.YOU, "serif")); b = PageBits.centred(RaidBits.short(Kit.text("", 16, Pal.CREAM, "bold"))); var v := Kit.col(-2); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(a); v.add_child(b); v.mouse_filter = MOUSE_FILTER_IGNORE; add_child(v)
	func say(s: String, line: String, motion: bool) -> void:
		a.text = s; b.text = line; visible = true; modulate.a = 1.0; if way: way.kill()
		way = create_tween(); if motion: modulate.a = 0.0; way.tween_property(self, "modulate:a", 1.0, 0.15)
		way.tween_interval(4.0); if motion: way.tween_property(self, "modulate:a", 0.0, 0.5)
		way.tween_callback(hide)
